# Câu 1 — Giải thích code Terraform và từng bước demo

**AWS bắt đầu có tài nguyên của bài ở bước 1**, khi tạo bucket S3 và role IAM để chuẩn bị. **VPC và EC2 được dựng ở bước 3**, khi Terraform chạy Apply. Ở bước 2, bạn có thể thấy job tên `deploy` đã xanh dù lượt đó mới chạy Plan.

Hãy phân biệt **nơi bạn gõ lệnh** với **nơi xử lý lệnh**. Ví dụ, bạn gõ `Start-Lab2Workflow apply` ở PowerShell. Lệnh này yêu cầu GitHub Actions chạy. Máy thực thi của GitHub, gọi là **runner**, mới chạy Terraform và gửi yêu cầu tạo tài nguyên đến AWS. Các mục dưới đây đi theo [guide Câu 1](../guide/1_TERRAFORM-GITHUB-ACTIONS.md).

## 0. Chuẩn bị AWS và GitHub

- **Ý nghĩa.** Kiểm tra trước mình đang trỏ đúng tài khoản AWS, region, key pair và repo GitHub để những bước triển khai sau dùng đúng nơi.
- **Chạy ở đâu.** PowerShell trên máy bạn. Git đọc repo local. AWS CLI hỏi AWS về tài khoản và key pair. GitHub CLI hỏi GitHub về repo và workflow.
- **Xong bước này.** Cửa sổ hiện tại đã có các biến chuẩn bị. Các lệnh kiểm tra AWS ở bước 0 chỉ đọc thông tin. Nếu guide yêu cầu push workflow vì GitHub còn thiếu bản mới, thao tác đó cập nhật mã trên GitHub.

`aws sts get-caller-identity` trả Account ID của profile `lab2-personal`. `describe-key-pairs` tìm **key pair đã có** trong `$Region`. Guide lấy IP public của mạng hiện tại rồi thêm `/32` để sau này bastion chỉ nhận SSH từ một IPv4. Ở phần GitHub, `git remote get-url origin` cho biết repo cần dùng và `gh workflow view` kiểm tra workflow trên nhánh `master`. Giữ cùng cửa sổ PowerShell để dùng lại các biến này.

## 1. Tạo bootstrap và đặt GitHub Variables

- **Ý nghĩa.** Chuẩn bị hai thứ Terraform sẽ cần ở các lượt chạy sau gồm quyền gọi AWS và chỗ lưu Terraform state dùng chung.
- **Chạy ở đâu.** Bạn gọi `aws cloudformation deploy` từ PowerShell. Dịch vụ AWS CloudFormation đọc template rồi tạo tài nguyên trên AWS. Sau đó `gh variable set` từ máy bạn ghi cấu hình lên GitHub.
- **Xong bước này.** AWS có stack bootstrap `nt548-lab2-github`, bucket S3 và role IAM. GitHub có sáu repository variables để runner tìm đúng role, bucket và thông số triển khai. Hạ tầng mạng sẽ được dựng ở bước Apply.

[bootstrap/github-terraform.yaml](../../bootstrap/github-terraform.yaml) là bản khai báo cho stack bootstrap. Nó dùng lại GitHub OIDC provider đã có hoặc tạo provider khi cần. **OIDC** là cách runner chứng minh lượt chạy đến từ repo và nhánh được phép. GitHub phát token, AWS đối chiếu `aud` và `sub` trong trust policy rồi cấp quyền tạm thời qua role. Guide chọn dạng `sub` phù hợp với repo, trong cả hai trường hợp đều kiểm tra nhánh `master`.

Script đọc `GitHubRoleArn` và `StateBucketName` từ Outputs rồi dùng `gh variable set` để cung cấp sáu giá trị cho workflow.

| GitHub Variable | Workflow dùng vào việc gì? |
| --- | --- |
| `AWS_AUTH_MODE` | Chọn cách runner xác thực với AWS. Guide AWS cá nhân đặt `oidc`. |
| `AWS_ROLE_ARN` | Chỉ định IAM role mà runner sẽ nhận quyền. |
| `AWS_REGION` | Chọn region cho Terraform và backend. |
| `TF_STATE_BUCKET` | Chỉ định bucket S3 chứa state. |
| `ADMIN_SSH_CIDR` | Truyền vào biến Terraform `admin_ssh_cidr` để giới hạn SSH vào bastion. |
| `EC2_KEY_NAME` | Truyền vào biến Terraform `key_name` để chọn key pair cho hai EC2. |

Tên key pair là cấu hình. File `.pem` được dùng bởi OpenSSH trên máy bạn ở bước 4.

## 2. Chạy plan và đọc Checkov

- **Ý nghĩa.** Kiểm tra mã và xem trước Terraform dự kiến tạo, sửa hoặc xóa những gì trước khi cho phép triển khai.
- **Chạy ở đâu.** PowerShell gửi yêu cầu chạy `operation=plan`. Runner của GitHub Actions lấy mã trên `master` và chạy cả hai job. Terraform trên runner có thể đọc dữ liệu từ AWS và dùng backend S3.
- **Xong bước này.** Bạn có kết quả Checkov và danh sách thay đổi dự kiến. Lượt Plan giữ nguyên VPC, subnet và EC2 của bài. Nếu đây là lần chạy đầu, những tài nguyên mạng đó vẫn chưa được tạo.

[deploy.yaml](../../.github/workflows/deploy.yaml) quy định hai job của lượt chạy.

| Job | Code làm gì? |
| --- | --- |
| `validate` | `terraform fmt -check` kiểm tra định dạng. `init -backend=false` chuẩn bị module và provider cho `validate`. Checkov đọc mã để kiểm tra chính sách. Bước **Checkov full scan** có `--soft-fail` để xem toàn cảnh. Bước **Checkov required lab policies** kiểm tra tập chính sách bắt buộc và có thể chặn job. |
| `deploy` | Chờ `validate`, nhận quyền AWS qua OIDC, kết nối backend S3 rồi chạy `terraform plan`. Với input `plan`, job dừng sau khi lập kế hoạch. |

**State** ghi Terraform đang quản lý tài nguyên AWS nào. [versions.tf](../../terraform/versions.tf) đặt object state là `lab2/terraform.tfstate` và bật lock file để điều phối thao tác với state. Ví dụ, `Plan: 17 to add` nghĩa là Terraform **dự kiến** thêm 17 tài nguyên. Ảnh C1-01 ghi kết quả Checkov, còn C1-02 ghi dòng tổng kết Plan trong job `deploy`.

## 3. Apply và đọc cấu trúc Terraform

- **Ý nghĩa.** Biến cấu hình Terraform thành hạ tầng chạy thật để có thể thử kết nối.
- **Chạy ở đâu.** Bạn gọi `Start-Lab2Workflow apply` ở PowerShell. GitHub runner lập plan mới, chạy Apply và gọi AWS để tạo hoặc cập nhật tài nguyên.
- **Xong bước này.** AWS có VPC, subnet, gateway, security group và hai EC2 của Câu 1. Terraform cập nhật state trong S3. Bạn có thể mở VPC và EC2 trong AWS Console để xem tài nguyên thật.

Lượt Apply tự sinh `lab2.tfplan` và thi hành file plan của **chính lượt đó**. Workflow cũng có thể tự Apply khi push thay đổi phù hợp lên `master` với role OIDC đã cấu hình.

[main.tf](../../terraform/main.tf) nối ba module bằng output và input.

| Module | Tạo gì và truyền gì? |
| --- | --- |
| [VPC](../../terraform/modules/vpc/main.tf) | Tạo VPC, hai subnet, Internet Gateway, NAT Gateway có Elastic IP và route table. Xuất VPC ID và subnet ID cho các module sau. Route `0.0.0.0/0` của public subnet đi qua Internet Gateway, còn private subnet đi qua NAT Gateway. |
| [Security Groups](../../terraform/modules/security_groups/main.tf) | Nhận VPC ID và CIDR quản trị. Public SG mở TCP 22 từ CIDR đã chọn. Private SG chỉ nhận SSH từ public SG. |
| [EC2](../../terraform/modules/ec2/main.tf) | Nhận subnet ID, security group ID và key pair. Đọc AMI Amazon Linux 2023 từ SSM. Bastion có public IPv4 và EC2 private chỉ có IP riêng. `depends_on` đợi module VPC chuẩn bị mạng trước khi tạo hai máy. |

[outputs.tf](../../terraform/outputs.tf) xuất `vpc_id`, `public_ec2_ip`, `private_ec2_ip` và `nat_public_ip`. Dùng chúng để đối chiếu hạ tầng trong AWS Console và làm bước kiểm thử.

## 4. Thử SSH và NAT

- **Ý nghĩa.** Thử hạ tầng đã dựng bằng kết nối thật. Hai lệnh `hostname` kiểm tra đường SSH. Lệnh `curl` kiểm tra đường ra Internet của EC2 private.
- **Chạy ở đâu.** Terraform và OpenSSH bắt đầu trên máy Windows. Terraform đọc outputs từ state trên S3. `hostname` chạy trên từng EC2, còn `curl` chạy bên trong EC2 private. Kết quả hiện lại trong PowerShell.
- **Xong bước này.** Hạ tầng vẫn là bộ tài nguyên đã tạo ở bước 3. Bạn có hai hostname và IP outbound để đối chiếu với IP NAT Gateway.

PowerShell lưu kết quả `terraform output -json` vào `$Infra` rồi tạo file SSH tạm trên máy. `lab2-bastion` dùng IP public. `lab2-private` dùng IP riêng và `ProxyJump lab2-bastion` để đi qua bastion. Khi IP outbound trùng `nat_public_ip`, ảnh C1-06 cho thấy kết nối qua NAT. Nếu OpenSSH từ chối file `.pem` vì quyền đọc, sửa quyền ở Windows theo guide rồi thử lại.

## 5. Dọn AWS

- **Ý nghĩa.** Thu hồi tài nguyên đã dùng cho demo. Bucket state cần còn tồn tại trong lúc Terraform xác định tài nguyên để xóa.
- **Chạy ở đâu.** Bạn chạy [cleanup-aws.ps1](../../ops/cleanup-aws.ps1) ở PowerShell. Lượt xem trước kiểm tra đúng tài khoản, region và danh sách tài nguyên. Khi chạy với `-Apply`, Terraform và AWS CLI trên máy gửi yêu cầu xóa đến AWS.
- **Xong bước này.** Sau khi script báo dọn thành công, kiểm tra hạ tầng Terraform, stack bootstrap và bucket state đã được dọn. Chụp C1-07 để lưu kết quả.

Trước khi dọn, guide gỡ `AWS_ROLE_ARN` trên GitHub để chặn lượt deploy OIDC mới. Script dùng CIDR và key name của lần triển khai để chạy `terraform destroy` với state trên S3. Chỉ sau khi destroy thành công, script mới xóa stack `nt548-lab2-github` và dọn bucket state, kể cả các phiên bản object.

**Tự kiểm tra.** Vì sao job `deploy` xanh trong lượt `plan` mà EC2 chưa được tạo? Vì sao cần giữ bucket state đến sau destroy? Câu trả lời nằm ở input `operation` và vai trò của Terraform state.
