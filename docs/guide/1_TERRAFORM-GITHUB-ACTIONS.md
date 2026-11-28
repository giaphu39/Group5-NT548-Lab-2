# Câu 1 – Terraform, GitHub Actions và Checkov

Dán từng khối lệnh vào **PowerShell trên máy bạn**, tại thư mục `LAB2`. Dùng cùng cửa sổ từ bước 0 đến bước 5 để giữ các biến. Nếu đã kiểm tra Account ID, CIDR và key pair ở bước 0, sang mục **0.2** để kiểm tra repo rồi làm bước 1.

Khi gặp mục **Chụp báo cáo**, lưu ảnh theo mã C1-01 đến C1-07 rồi ghi kết quả thực tế vào [bản nháp báo cáo](../BAO-CAO-LAB2.md). Trình duyệt dùng để đăng nhập khi cần, xem log workflow và chụp AWS Console.

## 0. Chuẩn bị AWS và GitHub

### 0.1 Kiểm tra AWS

**Dán vào PowerShell** nếu bạn chưa chạy phần này hoặc đã mở cửa sổ mới. Chuẩn bị profile `lab2-personal` và file `.pem` theo [checklist AWS cá nhân](KIEM-TRA-AWS-CA-NHAN.md). Cần AWS CLI, Git, GitHub CLI (`gh`), Terraform và OpenSSH. Xem [hướng dẫn cài công cụ](HUONG-DAN-CAI-CONG-CU.md) nếu thiếu.

```powershell
Set-Location 'D:\01_Study\01_UIT\HK5\NT548\LAB_TH\LAB2'
$env:AWS_PROFILE = 'lab2-personal'
$Region = 'us-east-1'
$env:AWS_REGION = $Region
$env:AWS_PAGER = ''
$KeyName = 'nt548-lab2'

$AccountId = aws sts get-caller-identity --query Account --output text
if ($LASTEXITCODE -ne 0) { throw 'Kiem tra phien AWS CLI cua lab2-personal.' }
$SshCidr = ((Invoke-RestMethod 'https://checkip.amazonaws.com').Trim()) + '/32'
$AccountId
$SshCidr
aws ec2 describe-key-pairs --region $Region --key-names $KeyName --query 'KeyPairs[].KeyName' --output text
```

Tiếp tục khi Account ID trùng với AWS Console, IP có đuôi `/32` và lệnh EC2 in đúng tên key pair. Nếu dùng key khác, sửa `$KeyName` rồi chạy lại khối trên.

### 0.2 Kiểm tra repo GitHub

**Dán vào PowerShell.** Nếu chưa đăng nhập, chạy `gh auth login --hostname github.com --git-protocol https --web` rồi làm theo yêu cầu trên trình duyệt. Dùng tài khoản có quyền quản trị repo để đặt repository variables.

```powershell
gh auth status --hostname github.com
git rev-parse --show-toplevel
git status --short
git remote -v
```

Dòng đầu ra của `git rev-parse` phải trỏ tới `LAB2`. Repo của bạn đã có `origin`. Kiểm tra URL đó là repo dự định dùng cho demo. Nếu bắt đầu từ một repo Git local đã có commit và chưa có remote, có thể tạo repo riêng bằng `gh repo create nt548-lab2 --private --source . --remote origin`.

**Dán khối sau vào PowerShell** để lấy tên repo từ `origin` và kiểm tra workflow trên `master`.

```powershell
$Origin = git remote get-url origin
if ($LASTEXITCODE -ne 0 -or $Origin -notmatch 'github\.com[/:](?<Repo>[\w.-]+/[\w.-]+?)(?:\.git)?$') {
    throw 'Kiem tra lai URL GitHub cua origin.'
}
$Repo = $Matches.Repo
$Repo
gh workflow view deploy.yaml --repo $Repo --ref master --yaml | Select-String -SimpleMatch 'refs/heads/master'
```

Nếu lệnh trên in ra điều kiện `refs/heads/master`, workflow trên GitHub đã dùng đúng nhánh. Nếu workflow chưa có hoặc điều kiện nhánh chưa khớp, xem `git status --short` và commit các thay đổi dùng cho demo trên `master` local. Sau đó **dán hai lệnh sau vào PowerShell** để đẩy nhánh này lên GitHub. Nếu repo đã cấu hình `AWS_ROLE_ARN` từ lần trước, việc push thay đổi workflow có thể tự kích hoạt apply.

```powershell
gh auth setup-git --hostname github.com
git push origin master
```

Nếu push báo thiếu quyền workflow, chạy `gh auth refresh --hostname github.com --scopes workflow` rồi thử lại. Nếu Git báo nhánh remote đã có commit khác, kiểm tra lịch sử `master` trước khi cập nhật. Kiểm tra nhánh mặc định bằng `gh repo view $Repo --json defaultBranchRef --jq '.defaultBranchRef.name'`. Nếu repo dành cho lab và kết quả khác `master`, chạy `gh repo edit $Repo --default-branch master` để GitHub nhận workflow dispatch từ `master`.

## 1. Tạo bootstrap và đặt GitHub Variables

**Dán cả khối dưới vào PowerShell.** Lệnh đọc thông tin repo, kiểm tra OIDC provider và tạo stack `nt548-lab2-github`. Sau đó PowerShell lấy role ARN và tên bucket trực tiếp từ CloudFormation rồi đặt đủ sáu biến cho GitHub Actions.

GitHub.com dùng subject kèm ID cho repo mới theo đợt triển khai từ 15/07/2026. Khối lệnh chọn định dạng mặc định theo ngày tạo repo. Với repo cũ đã đổi tên, chuyển chủ sở hữu hoặc bật immutable subject, bỏ dấu `#` ở dòng `$UseImmutableSubject = $true` trước khi chạy. [Định dạng OIDC subject của GitHub](https://docs.github.com/en/actions/reference/security/oidc#immutable-subject-claims)

```powershell
if (!$Repo -or !$AccountId -or !$Region -or !$SshCidr -or !$KeyName) {
    throw 'Chay xong buoc 0 trong cua so PowerShell nay.'
}
$GitHubMeta = gh api "repos/$Repo" | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or !$GitHubMeta.id -or !$GitHubMeta.owner.id) {
    throw 'Kiem tra repo va dang nhap GitHub CLI.'
}
$Repo = $GitHubMeta.full_name
$UseImmutableSubject = [datetimeoffset]$GitHubMeta.created_at -ge [datetimeoffset]'2026-07-15T00:00:00Z'
# $UseImmutableSubject = $true
$Subject = ''
if ($UseImmutableSubject) {
    $Subject = "repo:$($GitHubMeta.owner.login)@$($GitHubMeta.owner.id)/$($GitHubMeta.name)@$($GitHubMeta.id):ref:refs/heads/master"
}

$ExistingStack = aws cloudformation list-stacks --region $Region --query "StackSummaries[?StackName=='nt548-lab2-github' && StackStatus!='DELETE_COMPLETE'].StackId | [0]" --output json | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw 'Khong doc duoc danh sach stack CloudFormation.' }

$ProviderArn = ''
if ($ExistingStack) {
    $Parameters = aws cloudformation describe-stacks --stack-name $ExistingStack --region $Region --query 'Stacks[0].Parameters' --output json | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0) { throw 'Khong doc duoc tham so bootstrap.' }
    $ConfiguredRepo = ($Parameters | Where-Object ParameterKey -eq GitHubRepository).ParameterValue
    if ($ConfiguredRepo -ne $Repo) { throw 'Stack bootstrap hien tai dang dung cho cau hinh repo khac.' }
    $ProviderArn = ($Parameters | Where-Object ParameterKey -eq ExistingOidcProviderArn).ParameterValue
} else {
    $Providers = aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[].Arn' --output json | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0) { throw 'Khong doc duoc danh sach IAM OIDC provider.' }
    $ProviderArn = $Providers | Where-Object { $_ -eq "arn:aws:iam::${AccountId}:oidc-provider/token.actions.githubusercontent.com" }
}

$Bootstrap = @('AuthMode=oidc', "GitHubRepository=$Repo", "GitHubSubject=$Subject", "ExistingOidcProviderArn=$ProviderArn")
aws cloudformation deploy --template-file bootstrap/github-terraform.yaml --stack-name nt548-lab2-github --capabilities CAPABILITY_IAM --region $Region --parameter-overrides $Bootstrap --no-fail-on-empty-changeset
if ($LASTEXITCODE -ne 0) { throw 'Mo CloudFormation > nt548-lab2-github > Events de xem loi.' }

$Outputs = aws cloudformation describe-stacks --stack-name nt548-lab2-github --region $Region --query 'Stacks[0].Outputs' --output json | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw 'Khong doc duoc outputs cua bootstrap.' }
$RoleArn = ($Outputs | Where-Object OutputKey -eq GitHubRoleArn).OutputValue
$StateBucket = ($Outputs | Where-Object OutputKey -eq StateBucketName).OutputValue
if (!$RoleArn -or !$StateBucket) { throw 'Thieu GitHubRoleArn hoac StateBucketName.' }

$Variables = [ordered]@{
    AWS_AUTH_MODE   = 'oidc'
    AWS_REGION      = $Region
    TF_STATE_BUCKET = $StateBucket
    ADMIN_SSH_CIDR  = $SshCidr
    EC2_KEY_NAME    = $KeyName
    AWS_ROLE_ARN    = $RoleArn
}
foreach ($Variable in $Variables.GetEnumerator()) {
    gh variable set $Variable.Key --body $Variable.Value --repo $Repo
    if ($LASTEXITCODE -ne 0) { throw "Khong dat duoc GitHub variable $($Variable.Key)." }
}
gh variable list --repo $Repo
```

Khi terminal hiện đủ sáu tên trong khối trên, sang bước 2. Nếu GitHub trả lỗi `403`, kiểm tra tài khoản đang đăng nhập có quyền quản trị repo. Tạm dừng push các thay đổi vào `terraform/` hoặc `.github/workflows/deploy.yaml` trên `master` trong lúc demo, vì workflow có thể tự apply khi push.

## 2. Chạy plan và chụp Checkov

**Dán vào PowerShell.** Lệnh chạy workflow trên `master`, đợi đến khi xong và mở đúng lượt plan trên trình duyệt.

```powershell
function Start-Lab2Workflow {
    param([string] $Operation)

    $Run = gh api --method POST "repos/$Repo/actions/workflows/deploy.yaml/dispatches" -H 'X-GitHub-Api-Version: 2026-03-10' -f 'ref=master' -f "inputs[operation]=$Operation" | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0 -or !$Run.workflow_run_id) { throw "Kiem tra GitHub Actions cho luot $Operation." }
    gh run watch $Run.workflow_run_id --repo $Repo --compact --exit-status
    Start-Process $Run.html_url
    $Run.html_url
}
Start-Lab2Workflow plan
```

**Chụp báo cáo trên GitHub Actions.** Chỉ sang bước 3 khi job `validate` và `deploy` đều báo thành công, đồng thời bước **Plan** có kết quả. Nếu `deploy` bị skip, kiểm tra `master` và `AWS_ROLE_ARN`. Nếu lỗi ở bước OIDC, kiểm tra định dạng subject và đúng repo ở bước 1.

| Ảnh | Mở và chụp | Chú thích trong Word |
| --- | --- | --- |
| C1-01 | `validate` → **Checkov required lab policies** | Kết quả kiểm tra các chính sách Checkov bắt buộc tại commit [SHA]. |
| C1-02 | `deploy` → **Plan**, chụp dòng tổng kết | Terraform dự kiến thêm [số], sửa [số] và xóa [số] tài nguyên. |

**Word 1.1 – Thiết kế và kiểm tra.** Ghi ba module VPC, Security Groups và EC2. VPC ID được truyền cho Security Groups, còn subnet ID và security group ID được truyền cho EC2. Điền kết quả Checkov và số liệu plan rồi chèn hai ảnh.

## 3. Apply và chụp hạ tầng

**Dán vào cùng PowerShell** sau khi đã xem và chụp plan. Lệnh này tạo hạ tầng AWS. Workflow tạo plan riêng cho lượt apply rồi thực thi plan đó.

```powershell
Start-Lab2Workflow apply
```

**Chụp báo cáo.** Trong trang Actions vừa mở, kiểm tra **Apply the saved plan** và **Show deployment outputs**. Ghi link lượt chạy, commit và `vpc_id`. Sau đó mở AWS Console ở region của bước 0 và dùng `vpc_id` để đối chiếu tài nguyên.

| Ảnh | Mở và chụp | Chú thích trong Word |
| --- | --- | --- |
| C1-03 | GitHub Actions → `deploy` → **Show deployment outputs** | Kết quả Terraform apply và thông tin hạ tầng. |
| C1-04a | AWS → **VPC → Route tables → Lab02-Public-RT → Routes** | Route mặc định của public subnet trỏ tới Internet Gateway. |
| C1-04b | AWS → **VPC → Route tables → Lab02-Private-RT → Routes** | Route mặc định của private subnet trỏ tới NAT Gateway. |
| C1-05 | AWS → **EC2 → Instances**, chọn hai máy `Lab02-Public-EC2` và `Lab02-Private-EC2` | Trạng thái và địa chỉ IPv4 của hai EC2 sau triển khai. |

**Word 1.2 – Triển khai.** Ghi link chạy apply, hai route `0.0.0.0/0` và máy nào có public IPv4. Nêu GitHub Actions dùng OIDC để nhận quyền AWS và S3 để lưu Terraform state.

## 4. Thử SSH qua bastion và kiểm tra NAT

**Dán cả khối dưới vào PowerShell.** Terraform đọc IP từ state trên S3 và PowerShell tạo file cấu hình SSH tạm. Nếu được hỏi đường dẫn, dán đường dẫn file `.pem` vào chính PowerShell rồi nhấn Enter. Khi OpenSSH hỏi xác nhận host lần đầu, kiểm tra địa chỉ đang kết nối rồi nhập `yes` để tiếp tục.

```powershell
terraform -chdir=terraform init -reconfigure -input=false -lockfile=readonly "-backend-config=bucket=$StateBucket" "-backend-config=region=$Region"
if ($LASTEXITCODE -ne 0) { throw 'Kiem tra ket noi toi Terraform state tren S3.' }
$Infra = terraform -chdir=terraform output -json | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or !$Infra.public_ec2_ip.value -or !$Infra.private_ec2_ip.value -or !$Infra.nat_public_ip.value) {
    throw 'Kiem tra luot apply va outputs trong Terraform state.'
}

$Pem = Join-Path $env:USERPROFILE "ssh-keys/$KeyName.pem"
if (!(Test-Path -LiteralPath $Pem -PathType Leaf)) {
    $Pem = (Read-Host 'Dan duong dan toi file .pem').Trim().Trim('"')
}
if (!(Test-Path -LiteralPath $Pem -PathType Leaf)) { throw 'Khong tim thay file .pem.' }
$IdentityFile = (Resolve-Path -LiteralPath $Pem).Path.Replace('\', '/')
$SshConfig = Join-Path ([System.IO.Path]::GetTempPath()) 'lab2-c1.sshconfig'
$SshSettings = @"
Host lab2-bastion
  HostName $($Infra.public_ec2_ip.value)
  User ec2-user
  IdentityFile "$IdentityFile"
  IdentitiesOnly yes

Host lab2-private
  HostName $($Infra.private_ec2_ip.value)
  User ec2-user
  IdentityFile "$IdentityFile"
  IdentitiesOnly yes
  ProxyJump lab2-bastion
"@
[System.IO.File]::WriteAllText($SshConfig, $SshSettings + [Environment]::NewLine)

Write-Host 'Bastion:'
ssh -F $SshConfig lab2-bastion hostname
if ($LASTEXITCODE -ne 0) { throw 'Kiem tra SSH vao bastion.' }
Write-Host 'Private EC2 qua bastion:'
ssh -F $SshConfig lab2-private hostname
if ($LASTEXITCODE -ne 0) { throw 'Kiem tra SSH vao private EC2.' }
$OutboundIp = ssh -F $SshConfig lab2-private 'curl -fsS https://checkip.amazonaws.com'
if ($LASTEXITCODE -ne 0 -or !$OutboundIp) { throw 'Kiem tra ket noi Internet tu private EC2.' }
Write-Host "IP outbound cua private EC2: $OutboundIp"
Write-Host "IP NAT Gateway: $($Infra.nat_public_ip.value)"
if ($OutboundIp -eq $Infra.nat_public_ip.value) { Write-Host 'Ket qua: IP trung khop.' }
```

### Sửa quyền file `.pem` trên Windows

Nếu OpenSSH báo `UNPROTECTED PRIVATE KEY FILE` hoặc `Load key ...: bad permissions`, kiểm tra quyền của file `.pem`. Windows có thể cấp quyền cho những tài khoản khác qua thư mục cha, khiến OpenSSH bỏ qua key và báo `Permission denied (publickey)`.

Trong cùng cửa sổ PowerShell đang có biến `$Pem`, chạy các lệnh dưới để cấp quyền đọc cho tài khoản Windows hiện tại, bỏ quyền kế thừa và xem lại quyền trên file:

```powershell
$KeyOwner = [Security.Principal.WindowsIdentity]::GetCurrent().Name
icacls.exe $Pem /grant:r "${KeyOwner}:(R)"
if ($LASTEXITCODE -ne 0) { throw 'Khong cap duoc quyen doc file .pem.' }
icacls.exe $Pem /inheritance:r
if ($LASTEXITCODE -ne 0) { throw 'Khong bo duoc quyen ke thua cua file .pem.' }
icacls.exe $Pem
```

Nếu kết quả chỉ còn tài khoản của bạn với quyền `(R)`, chạy lại phần kiểm tra từ dòng `Write-Host 'Bastion:'` trong khối trên. Dùng lại `$SshConfig` và `$Infra` của cửa sổ hiện tại. Chụp ảnh khi cả hai lệnh `hostname` trả kết quả và IP outbound khớp với IP NAT Gateway.

Nếu SSH timeout, đợi EC2 sẵn sàng rồi kiểm tra IP mạng hiện tại có khớp CIDR đã dùng khi apply. Nếu dùng workspace Terraform khác trước đó, chọn `default` bằng `terraform -chdir=terraform workspace select default` sau khi init rồi chạy lại.

**Chụp báo cáo C1-06.** Chụp PowerShell có hai hostname, IP outbound và IP NAT. Chú thích **Kiểm tra SSH qua bastion và đường ra Internet của EC2 private**.

**Word 1.3 – Kiểm thử.** Ghi SSH vào bastion và private EC2 thành công hay thất bại, sau đó ghi hai IP có trùng nhau hay không.

## 5. Dọn AWS sau khi chụp đủ ảnh

Chờ các lượt GitHub Actions của Câu 1 chạy xong và tạm dừng push. **Dán vào PowerShell để xem trước tài nguyên cần dọn.** Dùng CIDR và key name của lần apply.

```powershell
$Cleanup = @{ Profile = $env:AWS_PROFILE; AccountId = $AccountId; Region = $Region }
.\ops\cleanup-aws.ps1 @Cleanup -Part Terraform
```

Sau khi xác nhận đúng account, region, stack và bucket, **dán khối sau vào PowerShell để dọn thật**. Lệnh gỡ biến role của lab trước khi hủy hạ tầng để chặn các lượt deploy mới. Script hủy hạ tầng Terraform trước rồi xóa bootstrap và bucket state. Nếu destroy lỗi, xử lý khi state còn tồn tại.

```powershell
$RepoVariablesJson = gh variable list --repo $Repo --json name
if ($LASTEXITCODE -ne 0) { throw 'Khong doc duoc GitHub variables.' }
if (($RepoVariablesJson | ConvertFrom-Json).name -contains 'AWS_ROLE_ARN') {
    gh variable delete AWS_ROLE_ARN --repo $Repo
    if ($LASTEXITCODE -ne 0) { throw 'Khong go duoc AWS_ROLE_ARN.' }
}
.\ops\cleanup-aws.ps1 @Cleanup -Part Terraform -AdminSshCidr $SshCidr -KeyName $KeyName -Apply
```

**Chụp báo cáo C1-07.** Chụp kết quả dọn trong PowerShell. Kiểm tra đúng region trong AWS Console. Hai EC2 phải ở trạng thái `terminated` hoặc đã biến mất, NAT Gateway đã xóa và Elastic IP cùng EBS volume của lab đã được dọn. Kiểm tra thêm stack `nt548-lab2-github` và bucket state. Giữ key pair và file `.pem` nếu còn dùng cho Câu 2.

**Word 1.4 – Dọn và kết luận.** Chèn ảnh với chú thích **Kết quả hủy hạ tầng Terraform sau demo**. Ghi tài nguyên đã dọn và tài nguyên còn sót nếu có. Điền các ô `[...]` bằng kết quả thực tế và che thông tin xác thực trong ảnh.
