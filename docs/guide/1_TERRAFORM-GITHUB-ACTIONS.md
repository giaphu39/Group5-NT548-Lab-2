# Câu 1 · Terraform, GitHub Actions và Checkov

Dùng file này từ lúc chuẩn bị repo đến lúc dọn AWS. Ở mỗi điểm **Dừng và ghi báo cáo**, chụp ảnh trước rồi điền kết quả thực tế vào phần Câu 1 của [bản nháp báo cáo](../BAO-CAO-LAB2.md). Các mã như `C1-01` dùng để đặt tên ảnh và tham chiếu trong Word.

## 0. Chuẩn bị AWS và repo GitHub

**Thông tin cần có** — Profile `lab2-personal`, Account ID, region, tên key pair, file `.pem`, tài khoản GitHub và URL repo.

**Lấy ở đâu** — Đối chiếu profile, tạo key pair và đặt cảnh báo trong [checklist AWS cá nhân](KIEM-TRA-AWS-CA-NHAN.md). Nếu thiếu `gh`, xem [hướng dẫn cài công cụ](HUONG-DAN-CAI-CONG-CU.md).

### Đưa mã nguồn lên GitHub

1. Trên GitHub chọn **+ → New repository**. Chọn **Private**. Nếu repo mới và bạn đưa thư mục có sẵn lên, để trống tùy chọn README, .gitignore và license.
2. Trong PowerShell, chạy các lệnh dưới. Thay `OWNER/REPO` bằng phần lấy từ URL GitHub. Nếu `gh auth status` báo chưa đăng nhập, chạy `gh auth login`, chọn **GitHub.com → HTTPS → đăng nhập qua trình duyệt** và đồng ý xác thực Git bằng tài khoản GitHub khi được hỏi.

~~~powershell
Set-Location 'D:\01_Study\01_UIT\HK5\NT548\LAB_TH\LAB2'
$Repo = 'OWNER/REPO'
gh auth status
~~~

Nếu `LAB2` chưa có repo Git riêng và repo GitHub mới đang trống, chạy:

~~~powershell
git init -b main
git add .
git diff --cached --name-only
~~~

Kiểm tra danh sách stage thấy `.github/workflows/deploy.yaml`, `terraform/` và các file của bài ở đúng gốc. Bỏ khỏi stage các file chứa thông tin đăng nhập, khóa hoặc ảnh cá nhân nếu có. Sau đó chạy:

~~~powershell
git commit -m "Add NT548 Lab 2"
git remote add origin "https://github.com/$Repo.git"
git push -u origin main
~~~

Nếu repo đã kết nối, xem `git rev-parse --show-toplevel`, `git remote -v` và `git branch --show-current` để xác nhận đúng gốc repo, URL và nhánh `main`. Commit những gì cần demo rồi push. Vào tab **Code** trên GitHub, chọn `main` và kiểm tra `.github/workflows/deploy.yaml` ở đúng đường dẫn. Ghi ngày demo, link repo và commit từ `git rev-parse --short HEAD`.

### Nạp biến PowerShell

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

## 1. Dựng bootstrap và điền GitHub Variables

**Thông tin cần có** — `$Repo`, `$Region`, GitHub CLI đã đăng nhập và ARN OIDC provider nếu đã có.

**Lấy ở đâu** — Repo và region ở mục 0. Trong AWS Console mở **IAM → Identity providers**. Nếu thấy `token.actions.githubusercontent.com`, dùng dòng chú thích trong khối dưới để tái sử dụng provider. Nếu chưa có, stack sẽ tạo.

Khối này dùng subject có owner ID và repo ID theo mặc định của repo mới trên GitHub.com. Với repo cũ vẫn dùng subject legacy, bổ sung `$Subject = ''` ngay sau dòng gán subject. [Định dạng GitHub OIDC subject](https://docs.github.com/en/actions/reference/security/oidc#immutable-subject-claims)

~~~powershell
$GitHubMeta = gh api "repos/$Repo" | ConvertFrom-Json
if (!$GitHubMeta.id -or !$GitHubMeta.owner.id) { throw 'Kiem tra $Repo va gh auth status.' }
$Subject = "repo:$($GitHubMeta.owner.login)@$($GitHubMeta.owner.id)/$($GitHubMeta.name)@$($GitHubMeta.id):ref:refs/heads/main"
$Bootstrap = @('AuthMode=oidc', "GitHubRepository=$Repo")
if ($Subject) { $Bootstrap += "GitHubSubject=$Subject" }
# Bo dau # cua dong duoi neu IAM da co GitHub OIDC provider.
# $Bootstrap += "ExistingOidcProviderArn=arn:aws:iam::${AccountId}:oidc-provider/token.actions.githubusercontent.com"

aws cloudformation deploy --template-file bootstrap/github-terraform.yaml --stack-name nt548-lab2-github --capabilities CAPABILITY_IAM --region $Region --parameter-overrides $Bootstrap
if ($LASTEXITCODE -ne 0) { throw 'Mo tab Events cua stack nt548-lab2-github de xem loi.' }
aws cloudformation describe-stacks --stack-name nt548-lab2-github --region $Region --query 'Stacks[0].Outputs' --output table
~~~

Vào repo GitHub → **Settings → Secrets and variables → Actions → Variables → New repository variable**. Tạo từng biến và dán giá trị thực.

| Name | Value |
| --- | --- |
| `AWS_AUTH_MODE` | `oidc` |
| `AWS_REGION` | `us-east-1` hoặc giá trị `$Region` đã chọn |
| `AWS_ROLE_ARN` | **OutputValue** của `GitHubRoleArn` |
| `TF_STATE_BUCKET` | **OutputValue** của `StateBucketName` |
| `ADMIN_SSH_CIDR` | Giá trị `$SshCidr` có đuôi `/32` |
| `EC2_KEY_NAME` | Giá trị `$KeyName` |

Có thể lấy lại hai output ở **AWS Console → CloudFormation → nt548-lab2-github → Outputs**.

## 2. Chạy plan và ghi kết quả kiểm tra mã

**Thông tin cần có** — Nhánh `main` và sáu repository variables ở mục 1.

**Lấy ở đâu** — GitHub → tab **Code** và **Settings → Secrets and variables → Actions → Variables**.

Vào **Actions → Terraform Lab 2 → Run workflow**. Chọn branch **main** và operation **plan**, bấm **Run workflow**, mở lượt vừa tạo và chờ job `validate` và `deploy`. Nếu `deploy` bị skip, kiểm tra branch và variables. Nếu OIDC bị từ chối, đối chiếu role ARN, repo, nhánh và subject trước khi chạy lại.

**Dừng và ghi báo cáo trước khi apply.**

| Ảnh | Dừng ở đâu và chụp gì | Chú thích có thể dùng |
| --- | --- | --- |
| **C1-01** | Job `validate` → **Checkov required lab policies**. Chụp tên bước, kết quả và trạng thái. | **Hình C1-01.** Kết quả kiểm tra các chính sách Checkov bắt buộc tại commit [SHA]. |
| **C1-02** | Job `deploy` → **Plan**. Chụp dòng tổng số tài nguyên thêm, sửa và xóa. | **Hình C1-02.** Terraform plan dự kiến [số thêm] thêm, [số sửa] sửa và [số xóa] xóa. |

**Word — 1.1 Thiết kế và kiểm tra hạ tầng.** Viết ba module Terraform là VPC, Security Groups và EC2, kế thừa cách chia từ `LAB1_REAL`. VPC ID được truyền vào module Security Groups, subnet ID và security group ID được truyền vào module EC2. Ghi kết quả Checkov và số tài nguyên đúng theo log, rồi chèn C1-01 và C1-02.

## 3. Apply và kiểm tra hạ tầng trên Console

**Thông tin cần có** — Lượt plan đã kiểm tra, commit và region AWS.

**Lấy ở đâu** — GitHub Actions của mục 2 và biến `$Region`.

1. Vào **Actions → Terraform Lab 2 → Run workflow**, chọn **main** và **apply**. Chờ **Apply the saved plan** và **Show deployment outputs**. Lưu link lượt chạy và ghi `vpc_id`, `public_ec2_ip`, `private_ec2_ip`, `nat_public_ip`. Lượt apply tạo plan của chính lượt đó rồi thực thi. Các push thay đổi `terraform/` hoặc workflow lên `main` có thể kích hoạt apply khi role đã cấu hình.
2. Trong AWS Console, chọn đúng region. Vào **VPC → Route tables**, lọc theo `vpc_id`. Mở **Routes** của `Lab02-Public-RT` và `Lab02-Private-RT` lần lượt. Ghi target của `0.0.0.0/0`.
3. Vào **EC2 → Instances**, tìm `Lab02-Public-EC2` và `Lab02-Private-EC2`. Đối chiếu đúng VPC, ghi instance ID và trạng thái. Kiểm tra cột public/private IPv4.

**Dừng và ghi báo cáo.**

| Ảnh | Chụp gì | Chú thích có thể dùng |
| --- | --- | --- |
| **C1-03** | Kết quả apply và/hoặc bước **Show deployment outputs**. | **Hình C1-03.** Kết quả Terraform apply và thông tin hạ tầng tại lượt chạy [link hoặc ID]. |
| **C1-04a / C1-04b** | Route của public subnet tới Internet Gateway và route của private subnet tới NAT Gateway. | **Hình C1-04a.** Đường mặc định của public subnet. **Hình C1-04b.** Đường mặc định của private subnet qua NAT Gateway. |
| **C1-05** | Hai EC2 cùng trạng thái và địa chỉ IPv4. | **Hình C1-05.** Hai EC2 sau triển khai, với địa chỉ IPv4 của bastion và máy private. |

**Word — 1.2 Triển khai.** Ghi commit và link lượt apply, trạng thái thực tế, cách GitHub Actions dùng OIDC để nhận quyền và dùng S3 để giữ state. Mô tả hai route theo tab Routes và ghi máy nào có public IPv4.

## 4. Thử SSH và NAT

**Thông tin cần có** — IP public của bastion, IP private của máy bên trong, IP NAT và đường dẫn file `.pem`.

**Lấy ở đâu** — Ở lượt `apply` trong **GitHub → Actions → deploy → Show deployment outputs**, lấy `public_ec2_ip`, `private_ec2_ip` và `nat_public_ip`. Dùng file `.pem` của key pair đã chọn lúc triển khai.

Mở cấu hình SSH riêng cho Câu 1 bằng PowerShell:

~~~powershell
$SshConfig = Join-Path $env:USERPROFILE 'lab2-c1.sshconfig'
notepad $SshConfig
~~~

Dán đoạn dưới. Thay `PUBLIC_EC2_IP`, `PRIVATE_EC2_IP` và sửa `IdentityFile` nếu bạn lưu file ở nơi khác. Khi lưu lần đầu, chọn **All files** và lưu đúng tên `lab2-c1.sshconfig`. Với đường dẫn có khoảng trắng, đặt đường dẫn trong dấu ngoặc kép.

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

**Dừng và ghi báo cáo — C1-06.** Chụp terminal có hai hostname và IP outbound. Chú thích **Hình C1-06. Kiểm thử SSH qua bastion và đối chiếu IP ra Internet của EC2 private với NAT Gateway.**

**Word — 1.3 Kiểm thử.** Điền kết quả SSH vào bastion, SSH qua bastion vào máy private và IP outbound [khớp/không khớp] với `nat_public_ip`.

## 5. Dọn AWS và hoàn tất phần Câu 1

**Thông tin cần có** — Đã lưu C1-01 đến C1-06, thông tin tài nguyên và các biến ở mục 0. Dùng CIDR và key của lần deploy.

**Lấy ở đâu** — Output apply, Console AWS và cửa sổ PowerShell đang dùng.

Chờ workflow chạy xong và tạm ngừng push. Chạy lệnh đầu để xem trước. Nếu đúng tài khoản, region, bootstrap và bucket state, chạy lệnh thứ hai có `-Apply`.

~~~powershell
$Cleanup = @{ Profile = $env:AWS_PROFILE; AccountId = $AccountId; Region = $Region }
.\ops\cleanup-aws.ps1 @Cleanup -Part Terraform
.\ops\cleanup-aws.ps1 @Cleanup -Part Terraform -AdminSshCidr $SshCidr -KeyName $KeyName -Apply
~~~

Script chạy Terraform destroy trước khi xóa bootstrap và bucket state. Nếu destroy lỗi, xử lý khi state còn tồn tại. Vào đúng region để kiểm tra **EC2 → Instances** đã terminated, **VPC → NAT gateways** đã deleted, **EC2 → Elastic IPs** đã release IP của bài và **EC2 → Volumes** đã dọn volume của bài. Tìm theo ID hoặc tên đã ghi lúc demo. Kiểm tra thêm stack `nt548-lab2-github` và bucket state. Khi kết thúc phần demo, vào **GitHub → Settings → Secrets and variables → Actions → Variables** và bỏ `AWS_ROLE_ARN` của lab để các push sau bỏ qua job deploy. Giữ key pair và file `.pem` nếu còn làm Câu 2.

**Dừng và ghi báo cáo — C1-07.** Chụp kết quả script hoặc màn hình xác nhận dọn. Chú thích **Hình C1-07. Kết quả hủy hạ tầng Terraform và kiểm tra tài nguyên AWS sau demo.**

**Word — 1.4 Dọn và kết luận.** Ghi kết quả dọn thực tế và tài nguyên còn sót nếu có. Hoàn thiện theo sườn **mục tiêu → thiết kế module và Checkov/plan → apply và route/EC2 → SSH/NAT → dọn**. Thay mọi ô `[...]` bằng kết quả thực tế và che token, mật khẩu hoặc khóa riêng khỏi ảnh.
