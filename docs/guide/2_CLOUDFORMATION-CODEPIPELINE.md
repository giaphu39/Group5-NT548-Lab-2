# Câu 2 · CloudFormation, CodeCommit và CodePipeline

Dùng file này từ lúc chuẩn bị mã đến lúc dọn AWS. Câu 2 tạo riêng pipeline, repo CodeCommit và stack workload. Nếu Câu 1 đang chạy trên cùng tài khoản, hoàn tất lưu ảnh và dọn hạ tầng Câu 1 trước khi dựng Câu 2. Điền kết quả vào phần Câu 2 của [bản nháp báo cáo](../BAO-CAO-LAB2.md) ngay tại mỗi điểm dừng.

## 0. Chuẩn bị PowerShell, Git và CodeCommit helper

**Thông tin cần có** — Profile `lab2-personal`, Account ID, key pair và file `.pem`, commit trên nhánh `master` và Git CodeCommit helper.

**Lấy ở đâu** — AWS và key pair ở [checklist AWS cá nhân](KIEM-TRA-AWS-CA-NHAN.md). Cách cài helper ở [mục 3 của hướng dẫn cài công cụ](HUONG-DAN-CAI-CONG-CU.md#3-cài-cầu-nối-git-cho-codecommit-khi-làm-câu-2).

~~~powershell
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
~~~

Dừng nếu Account ID khác AWS Console hoặc lệnh EC2 chưa trả đúng tên key. Nếu bạn dùng tên key khác, sửa `$KeyName`. Ghi lại CIDR đúng lúc deploy để dùng khi dọn. Nếu phiên đăng nhập CLI hết hạn, đăng nhập lại theo [mục 2.2 của checklist](KIEM-TRA-AWS-CA-NHAN.md#22-nếu-hiện-chỉ-có-email-root).

Kiểm tra Git và chương trình trợ giúp CodeCommit:

~~~powershell
git rev-parse --show-toplevel
git rev-parse --short master
python -m pip show git-remote-codecommit
Get-Command git-remote-codecommit -ErrorAction SilentlyContinue
~~~

Nếu pip tìm thấy gói nhưng PowerShell chưa tìm thấy chương trình, nạp đường dẫn Scripts cho cửa sổ đang dùng:

~~~powershell
$LabPythonScripts = python -c "import sysconfig; print(sysconfig.get_path('scripts', 'nt_user'))"
$env:Path = "$LabPythonScripts;$env:Path"
Get-Command git-remote-codecommit
~~~

Nếu pip báo gói chưa cài, cài bằng `python -m pip install --user --no-cache-dir git-remote-codecommit` rồi kiểm tra lại PATH. Nếu làm Câu 2 trước và `LAB2` chưa có repo Git riêng, khởi tạo Git tại gốc `LAB2`, stage và xem danh sách trước khi commit.

~~~powershell
git init -b master
git add .
git diff --cached --name-only
~~~

Khi danh sách đúng và đã bỏ các file thông tin đăng nhập, khóa hoặc ảnh cá nhân nếu có, chạy `git commit -m "Add NT548 Lab 2"`. Nếu repo Git đã có, xác nhận gốc repo là `LAB2` và commit cần demo nằm trên nhánh `master`. Giữ bản mã nguồn local hoặc trên GitHub sau buổi demo.

## 1. Tạo stack pipeline và lấy tên

**Thông tin cần có** — `$Region`, `$SshCidr` và `$KeyName` từ mục 0.

**Lấy ở đâu** — Các biến trong PowerShell và tên key đối chiếu tại **EC2 → Key Pairs**.

Trước khi deploy, bảo đảm nhánh `master` có các bản sửa cho tham số IAM role, dependency của Taskcat và quyền `DescribeStacks` của CodeBuild. Có thể đối chiếu bằng `git log -3 --oneline master`. Khối dưới dùng để tạo stack mới hoặc cập nhật stack đang có. Nếu vừa sửa IAM trong `pipeline.yaml`, chờ CloudFormation cập nhật stack xong rồi mới push mã hoặc chạy lại pipeline.

~~~powershell
aws cloudformation deploy --template-file cloudformation/pipeline.yaml --stack-name nt548-lab2-pipeline --capabilities CAPABILITY_IAM --region $Region --parameter-overrides "AdminSSHLocation=$SshCidr" "KeyName=$KeyName" "BranchName=master" --no-fail-on-empty-changeset
if ($LASTEXITCODE -ne 0) { throw 'Mo tab Events cua stack nt548-lab2-pipeline de xem loi.' }
aws cloudformation describe-stacks --stack-name nt548-lab2-pipeline --region $Region --query 'Stacks[0].Outputs' --output table --no-cli-pager
~~~

Khi thấy `Successfully created/updated stack - nt548-lab2-pipeline`, lưu `PipelineName` để tìm đúng pipeline và `ArtifactBucketName` để kiểm tra khi dọn. Nếu terminal hiện `-- More --`, nhấn `q` để về dấu nhắc PowerShell. Có thể lấy lại các giá trị trong **CloudFormation → Stacks → nt548-lab2-pipeline → Outputs**.

**Dừng và chụp C2-00.** Chụp PowerShell thấy dòng tạo stack thành công và bảng có `PipelineName`, `ArtifactBucketName` và `DeployedStackName`. Nếu đã cuộn mất log, chụp tab **Outputs** của stack `nt548-lab2-pipeline` trên AWS Console. **Chú thích hình:** *Hình C2-00. Stack `nt548-lab2-pipeline` đã tạo và xuất tên pipeline [tên pipeline].*

**Word — 2.1 Dựng quy trình triển khai.** Chèn **C2-00** rồi điền câu sau: *Nhóm dùng `cloudformation/pipeline.yaml` để tạo CodeCommit, CodeBuild, CodePipeline, S3 artifact và EventBridge. Stack `nt548-lab2-pipeline` tạo pipeline [PipelineName] và bucket [ArtifactBucketName]. Pipeline sẽ triển khai hạ tầng vào stack `nt548-lab2-network`.*

## 2. Push mã và xác nhận Source

**Thông tin cần có** — `PipelineName` đã ghi và commit trên nhánh `master`.

**Lấy ở đâu** — Outputs ở mục 1 và lệnh `git rev-parse --short master`.

~~~powershell
$CodeCommitUrl = "codecommit::${Region}://$($env:AWS_PROFILE)@nt548-lab2"
if ((git remote) -contains 'codecommit') {
    if ((git remote get-url codecommit) -ne $CodeCommitUrl) {
        throw 'Remote codecommit khac voi dia chi cua bai. Kiem tra truoc khi push.'
    }
} else {
    git remote add codecommit $CodeCommitUrl
    if ($LASTEXITCODE -ne 0) { throw 'Khong them duoc remote codecommit.' }
}
$CodeCommitGitConfig = "credential.https://git-codecommit.${Region}.amazonaws.com.helper="
git -c $CodeCommitGitConfig push codecommit master
if ($LASTEXITCODE -ne 0) { throw 'Push CodeCommit chua thanh cong.' }
git rev-parse --short master
~~~

Nếu remote `codecommit` đã có, xem `git remote get-url codecommit`. Nếu địa chỉ khác, chạy `git remote set-url codecommit $CodeCommitUrl` rồi chạy lại lệnh push trong khối trên. Nếu Git báo thiếu `remote-codecommit`, quay lại bước nạp PATH ở mục 0. [Cách Git xác thực vào CodeCommit](https://docs.aws.amazon.com/codecommit/latest/userguide/setting-up-git-remote-codecommit.html)

Tùy chọn `-c $CodeCommitGitConfig` bỏ qua Git Credential Manager cho host CodeCommit trong lần gọi này. `git-remote-codecommit` xác thực bằng phiên AWS của profile `lab2-personal`. Nếu phiên hết hạn, chạy `aws login --profile lab2-signin --region $Region`, rồi tiếp tục dùng `lab2-personal`. Nếu lệnh push cũ in `Failed to write item to store [0x6c6]` rồi vẫn hiện `master -> master`, đối chiếu SHA trên CodeCommit bằng `git -c $CodeCommitGitConfig ls-remote codecommit refs/heads/master`.

1. Vào **CodeCommit → Repositories → nt548-lab2 → Commits**, chọn `master` và tìm commit vừa push.
2. Vào **CodePipeline → Pipelines**, mở pipeline theo `PipelineName`. Đối chiếu commit ở Source với commit vừa push. Nếu chưa có execution cho commit đó sau khi làm mới, bấm **Release change** một lần. Ghi cách kích hoạt thực tế và execution ID.

**Dừng và chụp C2-01.** Chụp trang commit CodeCommit thấy repo `nt548-lab2`, nhánh `master` và commit ID. Có thể dùng ảnh PowerShell thấy kết quả `git push codecommit master` và dòng SHA do `git rev-parse --short master` in ra. **Chú thích hình:** *Hình C2-01. Commit [SHA] trên nhánh `master` được đưa lên CodeCommit làm nguồn cho CodePipeline.* Lưu execution ID và cách kích hoạt thực tế để điền ở mục Word 2.2.

## 3. Kiểm tra log Build và Deploy

**Thông tin cần có** — Execution ID, log CodeBuild và tên workload stack.

**Lấy ở đâu** — Execution trong CodePipeline, **Details** của action Build và **CloudFormation → Stacks**.

1. Đợi **Build** hoàn thành. Mở **Details** của action Build, vào trang CodeBuild → **Build logs**. Tìm bước chạy cfn-lint và Taskcat. Nếu cfn-lint không in lỗi, chụp dòng lệnh cùng trạng thái build. Với Taskcat, ghi kết quả thử và tình trạng dọn stack thử theo log hoặc CloudFormation Events nếu có.
2. Khi **Source, Build, Deploy** đều **Succeeded**, mở đúng execution và chụp cả ba stage.
3. Vào **CloudFormation → Stacks → nt548-lab2-network**, kiểm tra trạng thái `CREATE_COMPLETE` hoặc `UPDATE_COMPLETE`, mở **Outputs** và ghi tên/ID tài nguyên cần kiểm tra. Lệnh xem output tương đương:

~~~powershell
aws cloudformation describe-stacks --stack-name nt548-lab2-network --region $Region --query 'Stacks[0].{Stack:StackName,Status:StackStatus,Outputs:Outputs}' --output json --no-cli-pager
~~~

Nếu Build hoặc Deploy lỗi, lưu lỗi đầu tiên từ CodeBuild Logs hoặc CloudFormation Events, ghi cách xử lý và chạy lại. Các thông tin thường cần đối chiếu là quyền, key pair, region và quota tài nguyên. Chỉ sang SSH/NAT khi stack workload đã triển khai thành công.

### Các lỗi đã gặp khi chạy demo

| Dòng lỗi trong Build logs | Cách xử lý |
| --- | --- |
| `cfn-lint` báo `E3703` hoặc `W1030` ở `Existing*RoleArn` | Dùng bản `pipeline.yaml` đã sửa giá trị mặc định của các tham số role. Commit và push bản sửa lên CodeCommit để CodeBuild lint đúng phiên bản. |
| Taskcat báo `ModuleNotFoundError: No module named 'pkg_resources'` | Dùng bản `buildspec.yml` cài `taskcat==0.9.58` cùng `setuptools<82` trong môi trường riêng. Commit và push bản sửa. Dòng cảnh báo `pkg_resources is deprecated` có thể vẫn hiện khi Taskcat chạy. |
| Taskcat báo `AccessDenied` cho `cloudformation:DescribeStacks` | Dùng bản `pipeline.yaml` đã bổ sung quyền đọc theo region cho role CodeBuild. **Chạy lại bước 1 và chờ stack cập nhật xong**, rồi mới push bản sửa theo bước 2. Nếu CodeCommit đã có đúng commit, bấm **Release change** một lần sau khi stack cập nhật xong. |

Với lượt chạy lại, đối chiếu **Source revision** với SHA mới nhất đã push. Dùng log và ảnh của lượt đó khi cả ba stage thành công.

**Dừng và chụp hai ảnh chính.** Nếu muốn minh họa thêm trạng thái stack, dùng ảnh C2-04.

| Ảnh | Chụp gì | Chú thích có thể dùng |
| --- | --- | --- |
| **C2-02** | **CodeBuild → Build logs**, chụp phần tổng kết Taskcat. Giữ thêm dòng chạy `cfn-lint` nếu hai phần vừa một khung hình. | **Hình C2-02.** Kết quả kiểm thử template CloudFormation trên CodeBuild. |
| **C2-03** | **CodePipeline → Execution details**, chụp cả ba stage **Source, Build, Deploy** và trạng thái **Succeeded** của cùng một execution. | **Hình C2-03.** Ba stage của execution [ID] hoàn thành thành công. |
| **C2-04 (nếu cần)** | **CloudFormation → nt548-lab2-network → Outputs** hoặc kết quả lệnh PowerShell ở trên. | **Hình C2-04.** Stack `nt548-lab2-network` ở trạng thái [trạng thái] sau Deploy. |

**Word — 2.2 Kiểm tra và triển khai.** Chèn **C2-01, C2-02 và C2-03**. Điền đoạn ngắn theo lượt chạy của bạn. *Execution [ID] lấy commit [SHA] trên `master` qua [EventBridge hoặc Release change]. CodeBuild chạy cfn-lint và Taskcat [kết quả]. Stage Deploy tạo hoặc cập nhật stack `nt548-lab2-network`, đạt trạng thái [trạng thái].*

## 4. Thử SSH và NAT

**Thông tin cần có** — Stack `nt548-lab2-network` đã triển khai thành công, các biến ở bước 0 và file `.pem` của key pair đã chọn.

**Dán cả khối vào PowerShell.** Lệnh lấy IP trực tiếp từ **Outputs** của CloudFormation rồi tạo file cấu hình SSH tạm. Nếu PowerShell hỏi đường dẫn file `.pem`, dán đường dẫn đến key đã dùng khi triển khai.

~~~powershell
$StackOutputsJson = aws cloudformation describe-stacks --stack-name nt548-lab2-network --region $Region --query 'Stacks[0].Outputs' --output json --no-cli-pager
if ($LASTEXITCODE -ne 0) { throw 'Khong doc duoc stack nt548-lab2-network.' }
$StackOutputs = $StackOutputsJson | ConvertFrom-Json -ErrorAction Stop
$BastionIp = ($StackOutputs | Where-Object OutputKey -eq 'PublicEC2PublicIP').OutputValue
$PrivateIp = ($StackOutputs | Where-Object OutputKey -eq 'PrivateEC2PrivateIP').OutputValue
$NatIp = ($StackOutputs | Where-Object OutputKey -eq 'NatGatewayPublicIP').OutputValue
if (!$BastionIp -or !$PrivateIp -or !$NatIp) { throw 'Kiem tra stage Deploy va Outputs cua stack.' }

$Pem = Join-Path $env:USERPROFILE "ssh-keys/$KeyName.pem"
if (!(Test-Path -LiteralPath $Pem -PathType Leaf)) {
    $Pem = (Read-Host 'Dan duong dan toi file .pem').Trim().Trim('"')
}
if (!(Test-Path -LiteralPath $Pem -PathType Leaf)) { throw 'Khong tim thay file .pem.' }
$IdentityFile = (Resolve-Path -LiteralPath $Pem).Path.Replace('\', '/')
$SshConfig = Join-Path ([System.IO.Path]::GetTempPath()) 'lab2-c2.sshconfig'

$SshSettings = @"
Host lab2-bastion
  HostName $BastionIp
  User ec2-user
  IdentityFile "$IdentityFile"
  IdentitiesOnly yes

Host lab2-private
  HostName $PrivateIp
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
Write-Host "IP NAT Gateway: $NatIp"
if ($OutboundIp.Trim() -ne $NatIp) { throw 'IP outbound khong khop IP NAT Gateway.' }
Write-Host 'Ket qua: IP trung khop.'
~~~

Khi OpenSSH hỏi xác nhận host lần đầu, đối chiếu địa chỉ với Outputs, rồi nhập `yes` để tiếp tục. Nếu SSH timeout, đợi EC2 sẵn sàng rồi kiểm tra IPv4 `/32` của mạng hiện tại và security group. Nếu gặp `UNPROTECTED PRIVATE KEY FILE`, dùng [các lệnh sửa quyền file .pem ở Câu 1](1_TERRAFORM-GITHUB-ACTIONS.md#sửa-quyền-file-pem-trên-windows) với biến `$Pem` rồi chạy lại từ dòng `Write-Host 'Bastion:'`.

**Dừng và chụp C2-05.** Chụp PowerShell từ phần hai hostname đến dòng `Ket qua: IP trung khop.` *Hình C2-05. Kiểm tra SSH qua bastion và xác nhận EC2 private truy cập Internet qua NAT Gateway.*

**Word — 2.3 Kiểm thử.** Chèn **C2-05** sau câu: *SSH vào bastion trả về hostname [hostname bastion]. SSH qua bastion vào EC2 private trả về [hostname private]. IP outbound [IP từ curl] [khớp hoặc không khớp] với IP NAT Gateway [IP từ Outputs].*

## 5. Dọn AWS và hoàn tất phần Câu 2

**Thông tin cần có** — Ảnh demo đã lưu, commit, execution ID và tên bucket artifact. Giữ thêm log nếu cần bàn giao cho người viết báo cáo.

**Lấy ở đâu** — Pipeline, build logs và Outputs của stack pipeline.

Chờ pipeline chạy xong, lưu bằng chứng rồi chạy lệnh xem trước. Lệnh có `-Apply` sẽ xóa cả repo CodeCommit do stack tạo. Xác nhận bạn đã giữ bản mã nguồn và đang dọn đúng tài khoản, region và stack.

~~~powershell
$Cleanup = @{ Profile = $env:AWS_PROFILE; AccountId = $AccountId; Region = $Region }
.\ops\cleanup-aws.ps1 @Cleanup -Part CloudFormation
.\ops\cleanup-aws.ps1 @Cleanup -Part CloudFormation -Apply
~~~

Kiểm tra stack test còn sót, `nt548-lab2-network`, `nt548-lab2-pipeline`, S3 artifact và CloudWatch log group của CodeBuild. Vào đúng region để kiểm tra **EC2 → Instances** đã terminated, **VPC → NAT gateways** đã deleted, **EC2 → Elastic IPs** đã release IP của bài và **EC2 → Volumes** đã dọn volume của bài. Tìm theo ID hoặc tên đã ghi lúc demo.

**Dừng và chụp C2-06.** Chụp PowerShell sau khi lệnh có `-Apply` trả về `Cleanup complete for the resources identified above.` Giữ các dòng tên stack và bucket nếu cùng nằm trong khung hình. **Chú thích hình:** *Hình C2-06. Kết quả dọn stack workload, stack pipeline và tài nguyên AWS của Câu 2.*

**Word — 2.4 Dọn và kết luận.** Chèn **C2-06** rồi điền: *Sau khi lưu ảnh demo, nhóm chạy script dọn và xác nhận [các stack, bucket và tài nguyên đã dọn]. Tài nguyên còn lại sau khi đối chiếu AWS Console: [không còn hoặc tên và trạng thái tài nguyên].* Thay mọi ô `[...]` bằng giá trị đã quan sát và che thông tin xác thực khỏi ảnh.
