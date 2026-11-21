[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Profile,
    [Parameter(Mandatory)] [ValidatePattern('^\d{12}$')] [string] $AccountId,
    [string] $Region = 'us-east-1',
    [ValidateSet('All', 'Terraform', 'CloudFormation')] [string] $Part = 'All',
    [string] $AdminSshCidr,
    [string] $KeyName,
    [switch] $Apply
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$awsCli = (Get-Command aws -CommandType Application).Source
$awsOptions = @('--profile', $Profile, '--region', $Region, '--no-cli-pager', '--output', 'json')

function Invoke-LabAws {
    param([Parameter(Mandatory)] [string[]] $Arguments, [string] $NotFoundCode)

    $result = & $awsCli @awsOptions @Arguments 2>&1
    $exitCode = $LASTEXITCODE
    $body = $result -join "`n"
    if ($exitCode -ne 0) {
        if ($NotFoundCode -and $body -match "\($NotFoundCode\)") { return }
        throw "AWS CLI failed for $($Arguments[0]) $($Arguments[1]): $body"
    }
    if ($body) { $body | ConvertFrom-Json }
}

function Get-LabStack {
    param([string] $Name, [switch] $IncludeDeleted)

    $matchesByName = @($stackSummaries | Where-Object StackName -eq $Name | Sort-Object CreationTime -Descending)
    $summary = $matchesByName | Where-Object StackStatus -ne 'DELETE_COMPLETE' | Select-Object -First 1
    if (!$summary -and $IncludeDeleted) { $summary = $matchesByName | Select-Object -First 1 }
    if ($summary) {
        (Invoke-LabAws @('cloudformation', 'describe-stacks', '--stack-name', $summary.StackId)).Stacks[0]
    }
}

function Get-LabStackOutput {
    param($Stack, [string] $Key)
    ($Stack.Outputs | Where-Object OutputKey -eq $Key | Select-Object -First 1).OutputValue
}

function Get-LabBucketName {
    param($Stack, [string] $OutputKey, [string] $LogicalId)
    if (!$Stack) { return }

    $bucket = Get-LabStackOutput $Stack $OutputKey
    if ($bucket) { return $bucket }
    $resource = Invoke-LabAws @('cloudformation', 'describe-stack-resource', '--stack-name', $Stack.StackId, '--logical-resource-id', $LogicalId) 'ValidationError'
    $resource.StackResourceDetail.PhysicalResourceId
}

function Remove-LabStack {
    param($Stack)
    if (!$Stack -or $Stack.StackStatus -eq 'DELETE_COMPLETE') { return }

    Write-Host "Deleting stack $($Stack.StackName)"
    if ($Stack.StackStatus -ne 'DELETE_IN_PROGRESS') {
        Invoke-LabAws @('cloudformation', 'delete-stack', '--stack-name', $Stack.StackId)
    }
    Invoke-LabAws @('cloudformation', 'wait', 'stack-delete-complete', '--stack-name', $Stack.StackId)
}

function Test-LabBucket {
    param([string] $Bucket)
    if (!$Bucket) { return $false }

    $result = & $awsCli @awsOptions s3api head-bucket --bucket $Bucket --expected-bucket-owner $AccountId 2>&1
    if ($LASTEXITCODE -eq 0) { return $true }
    if (($result -join "`n") -match '\((404|NoSuchBucket|NotFound)\)') { return $false }
    throw "Cannot verify bucket $Bucket in account ${AccountId}: $($result -join ' ')"
}

function Remove-LabBucket {
    param([string] $Bucket)
    if (!(Test-LabBucket $Bucket)) { return }

    Write-Host "Emptying and deleting S3 bucket $Bucket"
    $bucketArgs = @('--bucket', $Bucket, '--expected-bucket-owner', $AccountId)
    do {
        # Removing the first page repeatedly also handles versioned objects and delete markers.
        $page = Invoke-LabAws (@('s3api', 'list-object-versions', '--no-paginate') + $bucketArgs)
        $entries = @($page.Versions) + @($page.DeleteMarkers) | Where-Object { $null -ne $_ }
        foreach ($entry in $entries) {
            Invoke-LabAws (@('s3api', 'delete-object', "--key=$($entry.Key)", "--version-id=$($entry.VersionId)") + $bucketArgs) | Out-Null
        }
    } while ($entries)

    do {
        $page = Invoke-LabAws (@('s3api', 'list-objects-v2', '--no-paginate') + $bucketArgs)
        foreach ($entry in $page.Contents) {
            Invoke-LabAws (@('s3api', 'delete-object', "--key=$($entry.Key)") + $bucketArgs) | Out-Null
        }
    } while ($page.Contents)
    Invoke-LabAws (@('s3api', 'delete-bucket') + $bucketArgs)
}

function Remove-LabTerraform {
    param([string] $Bucket)

    $terraform = (Get-Command terraform -CommandType Application).Source
    $terraformDir = Join-Path $PSScriptRoot '../terraform'
    $oldProfile = $env:AWS_PROFILE
    $oldWorkspace = $env:TF_WORKSPACE
    try {
        $env:AWS_PROFILE = $Profile
        $env:TF_WORKSPACE = 'default'
        & $terraform "-chdir=$terraformDir" init -reconfigure -input=false -lockfile=readonly "-backend-config=bucket=$Bucket" "-backend-config=region=$Region"
        if ($LASTEXITCODE -ne 0) { throw 'Terraform init failed. The state bucket was kept.' }

        & $terraform "-chdir=$terraformDir" destroy -input=false -auto-approve -lock-timeout=60s "-var=aws_region=$Region" "-var=admin_ssh_cidr=$AdminSshCidr" "-var=key_name=$KeyName"
        if ($LASTEXITCODE -ne 0) { throw 'Terraform destroy failed. The state bucket was kept.' }
    } finally {
        $env:AWS_PROFILE = $oldProfile
        $env:TF_WORKSPACE = $oldWorkspace
    }
}

$identity = Invoke-LabAws @('sts', 'get-caller-identity')
if ($identity.Account -ne $AccountId) {
    throw "Profile $Profile resolved to account $($identity.Account), expected $AccountId."
}
Write-Host "AWS account $AccountId | region $Region | part $Part"

$stackSummaries = (Invoke-LabAws @('cloudformation', 'list-stacks')).StackSummaries
$hasStateBucket = $false
$runningPipeline = $false

if ($Part -in 'All', 'Terraform') {
    $githubStack = Get-LabStack 'nt548-lab2-github' -IncludeDeleted
    $stateBucket = Get-LabBucketName $githubStack 'StateBucketName' 'StateBucket'
    Write-Host "Terraform bootstrap $($githubStack.StackStatus) | S3 state $stateBucket"
    $hasStateBucket = Test-LabBucket $stateBucket
}

if ($Part -in 'All', 'CloudFormation') {
    $pipelineStack = Get-LabStack 'nt548-lab2-pipeline' -IncludeDeleted
    $artifactBucket = Get-LabBucketName $pipelineStack 'ArtifactBucketName' 'Artifacts'
    $workloadName = Get-LabStackOutput $pipelineStack 'DeployedStackName'
    if (!$workloadName) { $workloadName = 'nt548-lab2-network' }
    $workload = Get-LabStack $workloadName
    $testStacks = @($stackSummaries | Where-Object {
        $_.StackName -like 'tCaT-nt548-lab2-*' -and $_.StackStatus -ne 'DELETE_COMPLETE'
    })
    $logGroup = '/aws/codebuild/nt548-lab2-pipeline-validate'
    $logs = (Invoke-LabAws @('logs', 'describe-log-groups', '--log-group-name-prefix', $logGroup)).logGroups
    $hasLogGroup = $logGroup -cin $logs.logGroupName
    $pipelineName = Get-LabStackOutput $pipelineStack 'PipelineName'
    if ($pipelineName -and $pipelineStack.StackStatus -ne 'DELETE_COMPLETE') {
        $executions = Invoke-LabAws @('codepipeline', 'list-pipeline-executions', '--pipeline-name', $pipelineName) 'PipelineNotFoundException'
        $runningPipeline = [bool]($executions.pipelineExecutionSummaries | Where-Object { $_.status -in 'InProgress', 'Stopping' })
    }

    Write-Host "Workload $workloadName $($workload.StackStatus) | pipeline bootstrap $($pipelineStack.StackStatus) | S3 artifact $artifactBucket"
    foreach ($stack in $testStacks) { Write-Host "Taskcat $($stack.StackName) $($stack.StackStatus)" }
    if ($hasLogGroup) { Write-Host "CloudWatch $logGroup" }
    if ($runningPipeline) { Write-Warning 'The pipeline is still running. Wait for it to finish before applying cleanup.' }
}

if (!$Apply) {
    Write-Host 'Preview complete. No AWS resources were deleted. Run again with -Apply to delete the listed resources.'
    return
}

if ($runningPipeline) { throw 'Wait for the pipeline to finish before cleanup.' }
if ($hasStateBucket) {
    if (!$AdminSshCidr -or !$KeyName) { throw 'Supply the deploy values for -AdminSshCidr and -KeyName.' }
    if ($env:AWS_ACCESS_KEY_ID -or $env:AWS_SECRET_ACCESS_KEY -or $env:AWS_SESSION_TOKEN -or $env:AWS_DEFAULT_PROFILE) {
        throw 'Open a fresh PowerShell without AWS credentials in environment variables. Use only the selected named profile.'
    }
}

if ($Part -in 'All', 'Terraform') {
    if ($hasStateBucket) { Remove-LabTerraform $stateBucket }
    Remove-LabStack $githubStack
    Remove-LabBucket $stateBucket
}

if ($Part -in 'All', 'CloudFormation') {
    foreach ($stack in $testStacks) { Remove-LabStack $stack }
    Remove-LabStack $workload
    Remove-LabStack $pipelineStack
    Remove-LabBucket $artifactBucket
    if ($hasLogGroup) {
        Invoke-LabAws @('logs', 'delete-log-group', '--log-group-name', $logGroup) 'ResourceNotFoundException'
    }
}

Write-Host 'Cleanup complete for the resources identified above. Check the AWS Console for resources created outside these stacks.'
