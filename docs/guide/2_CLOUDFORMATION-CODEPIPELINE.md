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

~~~powershell
aws cloudformation deploy --template-file cloudformation/pipeline.yaml --stack-name nt548-lab2-pipeline --capabilities CAPABILITY_IAM --region $Region --parameter-overrides "AdminSSHLocation=$SshCidr" "KeyName=$KeyName" "BranchName=master" --no-fail-on-empty-changeset
if ($LASTEXITCODE -ne 0) { throw 'Mo tab Events cua stack nt548-lab2-pipeline de xem loi.' }
aws cloudformation describe-stacks --stack-name nt548-lab2-pipeline --region $Region --query 'Stacks[0].Outputs' --output table
~~~

Đợi stack thành công. Ghi `PipelineName` để tìm đúng pipeline và `ArtifactBucketName` để kiểm tra khi dọn. Có thể lấy lại trong **CloudFormation → Stacks → nt548-lab2-pipeline → Outputs**.

**Word — 2.1 Dựng quy trình triển khai.** Ghi `pipeline.yaml` tạo CodeCommit, CodeBuild, CodePipeline, S3 artifact và EventBridge trong chế độ mặc định của lab. Ghi tên pipeline thực tế. Giữ riêng hai tên stack `nt548-lab2-pipeline` dùng cho quy trình và `nt548-lab2-network` dùng cho hạ tầng.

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
git push codecommit master
if ($LASTEXITCODE -ne 0) { throw 'Push CodeCommit chua thanh cong.' }
git rev-parse --short master
~~~

Nếu remote `codecommit` đã có, xem `git remote get-url codecommit`. Nếu địa chỉ khác, chạy `git remote set-url codecommit $CodeCommitUrl` rồi push. Nếu Git báo thiếu `remote-codecommit`, quay lại bước nạp PATH ở mục 0. [Cách Git xác thực vào CodeCommit](https://docs.aws.amazon.com/codecommit/latest/userguide/setting-up-git-remote-codecommit.html)

1. Vào **CodeCommit → Repositories → nt548-lab2 → Commits**, chọn `master` và tìm commit vừa push.
2. Vào **CodePipeline → Pipelines**, mở pipeline theo `PipelineName`. Đối chiếu commit ở Source với commit vừa push. Nếu chưa có execution cho commit đó sau khi làm mới, bấm **Release change** một lần. Ghi cách kích hoạt thực tế và execution ID.

**Dừng và ghi báo cáo — C2-01.** Chụp trang commit CodeCommit thấy repo, nhánh và commit ID. Chú thích **Hình C2-01. Commit [SHA] trên nhánh master được dùng làm nguồn cho CodePipeline.** Trong Word, ghi pipeline bắt đầu bằng sự kiện push qua EventBridge hoặc bằng **Release change** theo lần chạy thực tế.

## 3. Kiểm tra log Build và Deploy

**Thông tin cần có** — Execution ID, log CodeBuild và tên workload stack.

**Lấy ở đâu** — Execution trong CodePipeline, **Details** của action Build và **CloudFormation → Stacks**.

1. Đợi **Build** hoàn thành. Mở **Details** của action Build, vào trang CodeBuild → **Build logs**. Tìm bước chạy cfn-lint và Taskcat. Nếu cfn-lint không in lỗi, chụp dòng lệnh cùng trạng thái build. Với Taskcat, ghi kết quả thử và tình trạng dọn stack thử theo log hoặc CloudFormation Events nếu có.
2. Khi **Source, Build, Deploy** đều **Succeeded**, mở đúng execution và chụp cả ba stage.
3. Vào **CloudFormation → Stacks → nt548-lab2-network**, kiểm tra trạng thái `CREATE_COMPLETE` hoặc `UPDATE_COMPLETE`, mở **Outputs** và ghi tên/ID tài nguyên cần kiểm tra. Lệnh xem output tương đương:

~~~powershell
aws cloudformation describe-stacks --stack-name nt548-lab2-network --region $Region --query 'Stacks[0].Outputs' --output table
~~~

Nếu Build hoặc Deploy lỗi, lưu lỗi đầu tiên từ CodeBuild Logs hoặc CloudFormation Events, ghi cách xử lý và chạy lại. Các thông tin thường cần đối chiếu là quyền, key pair, region và quota tài nguyên. Chỉ sang SSH/NAT khi stack workload đã triển khai thành công.

**Dừng và ghi báo cáo.**

| Ảnh | Chụp gì | Chú thích có thể dùng |
| --- | --- | --- |
| **C2-02a / C2-02b** | Dòng lệnh hoặc kết quả cfn-lint và log Taskcat. | **Hình C2-02a.** Kiểm tra template bằng cfn-lint. **Hình C2-02b.** Kết quả Taskcat triển khai stack thử. |
| **C2-03** | Source, Build và Deploy của đúng execution. | **Hình C2-03.** Trạng thái ba stage của execution [ID]. |
| **C2-04** | Tên, trạng thái và tab **Outputs** hoặc **Resources** của stack workload. | **Hình C2-04.** Stack CloudFormation `nt548-lab2-network` sau stage Deploy. |

**Word — 2.2 Kiểm tra và triển khai.** Ghi commit, execution ID, kết quả cfn-lint, kết quả Taskcat, trạng thái stack và việc CodeBuild bàn giao `template.yaml` qua S3 artifact cho CloudFormation. Đưa C2-02a/b, C2-03 và C2-04 vào phần này.

## 4. Thử SSH và NAT

**Thông tin cần có** — IP public của bastion, IP private của máy bên trong, IP NAT và đường dẫn file `.pem`.

**Lấy ở đâu** — Ở **CloudFormation → nt548-lab2-network → Outputs**, lấy `PublicEC2PublicIP`, `PrivateEC2PrivateIP` và `NatGatewayPublicIP`. Dùng file `.pem` của key pair đã chọn lúc triển khai.

Mở cấu hình SSH riêng cho Câu 2 bằng PowerShell:

~~~powershell
$SshConfig = Join-Path $env:USERPROFILE 'lab2-c2.sshconfig'
notepad $SshConfig
~~~

Dán đoạn dưới. Thay `PUBLIC_EC2_IP`, `PRIVATE_EC2_IP` và sửa `IdentityFile` nếu bạn lưu file ở nơi khác. Khi lưu lần đầu, chọn **All files** và lưu đúng tên `lab2-c2.sshconfig`. Với đường dẫn có khoảng trắng, đặt đường dẫn trong dấu ngoặc kép.

~~~sshconfig
Host lab2-bastion
  HostName PUBLIC_EC2_IP
  User ec2-user
  IdentityFile ~/ssh-keys/nt548-lab2.pem
  IdentitiesOnly yes

Host lab2-private
  HostName PRIVATE_EC2_IP
  User ec2-user
  IdentityFile ~/ssh-keys/nt548-lab2.pem
  IdentitiesOnly yes
  ProxyJump lab2-bastion
~~~

~~~powershell
ssh -F $SshConfig lab2-bastion hostname
ssh -F $SshConfig lab2-private hostname
ssh -F $SshConfig lab2-private "curl -fsS https://checkip.amazonaws.com"
~~~

Đợi EC2 sẵn sàng nếu SSH chưa phản hồi. Khi timeout, kiểm tra IPv4 `/32` của mạng hiện tại, IP của máy và security group. Kiểm thử NAT đạt khi IP ở lệnh cuối khớp IP NAT trong output. Giữ hostname hai máy và kết quả đối chiếu để ghi báo cáo.

**Dừng và ghi báo cáo — C2-05.** Chụp cả hai hostname và IP outbound trên terminal. Chú thích **Hình C2-05. Kiểm thử SSH qua bastion và đường ra Internet của EC2 private do CloudFormation triển khai.**

**Word — 2.3 Kiểm thử.** Ghi SSH trực tiếp vào bastion, SSH qua bastion và IP từ `curl` [khớp/không khớp] với `NatGatewayPublicIP`.

## 5. Dọn AWS và hoàn tất phần Câu 2

**Thông tin cần có** — C2-01 đến C2-05, commit, execution ID, log và tên bucket artifact.

**Lấy ở đâu** — Pipeline, build logs và Outputs của stack pipeline.

Chờ pipeline chạy xong, lưu bằng chứng rồi chạy lệnh xem trước. Lệnh có `-Apply` sẽ xóa cả repo CodeCommit do stack tạo. Xác nhận bạn đã giữ bản mã nguồn và đang dọn đúng tài khoản, region và stack.

~~~powershell
$Cleanup = @{ Profile = $env:AWS_PROFILE; AccountId = $AccountId; Region = $Region }
.\ops\cleanup-aws.ps1 @Cleanup -Part CloudFormation
.\ops\cleanup-aws.ps1 @Cleanup -Part CloudFormation -Apply
~~~

Kiểm tra stack test còn sót, `nt548-lab2-network`, `nt548-lab2-pipeline`, S3 artifact và CloudWatch log group của CodeBuild. Vào đúng region để kiểm tra **EC2 → Instances** đã terminated, **VPC → NAT gateways** đã deleted, **EC2 → Elastic IPs** đã release IP của bài và **EC2 → Volumes** đã dọn volume của bài. Tìm theo ID hoặc tên đã ghi lúc demo.

**Dừng và ghi báo cáo — C2-06.** Chụp kết quả dọn. Chú thích **Hình C2-06. Kết quả dọn workload, pipeline và tài nguyên AWS của Câu 2.**

**Word — 2.4 Dọn và kết luận.** Ghi kết quả thực tế theo sườn **dựng pipeline → nguồn và commit → cfn-lint/Taskcat → Deploy → SSH/NAT → dọn**. Thay mọi ô `[...]` bằng giá trị đã quan sát. Che thông tin xác thực và khóa riêng khỏi ảnh.
