# Các công cụ dòng lệnh dùng trong NT548 Lab 2

Chạy các lệnh dưới trong **PowerShell trên Windows** hoặc terminal PowerShell của VS Code. Chúng kiểm tra máy có gọi được chương trình nào và phiên bản đang chạy. Việc đăng nhập AWS, đăng nhập GitHub và kiểm tra quyền được làm ở các bước riêng.

~~~powershell
aws --version
git --version
gh --version
terraform version
ssh -V
python --version
~~~

## Sáu công cụ dùng để làm gì?

| Lệnh kiểm tra | Công cụ | Công dụng trong LAB2 |
| --- | --- | --- |
| `aws --version` | **AWS CLI** | Gọi dịch vụ AWS từ PowerShell. Dùng `aws sts get-caller-identity` để đối chiếu tài khoản. Dùng `aws cloudformation deploy` để tạo bootstrap ở Câu 1 hoặc pipeline ở Câu 2. Script dọn cũng gọi AWS CLI. |
| `git --version` | **Git** | Theo dõi thay đổi, tạo commit và quản lý nhánh. `git push origin master` đưa mã lên GitHub. `git push codecommit master` đưa mã lên CodeCommit cho Câu 2. |
| `gh --version` | **GitHub CLI** | Làm việc với tài khoản và API của GitHub từ terminal. Trong Câu 1, guide dùng `gh api` để lấy GitHub owner ID và repo ID cho cấu hình OIDC. |
| `terraform version` | **Terraform CLI** | Đọc file `.tf`, tính thay đổi qua `plan`, tạo hoặc cập nhật hạ tầng qua `apply`, và xóa qua `destroy`. GitHub Actions chạy Terraform trên runner ở Câu 1. Bản trên Windows dùng khi script dọn gọi Terraform local. Repo yêu cầu `>= 1.10, < 2.0`, nên bản `1.16.2` đáp ứng. |
| `ssh -V` | **OpenSSH client** | Kiểm thử kết nối đến bastion EC2 bằng file `.pem`, rồi kết nối máy EC2 private qua bastion bằng `ProxyJump`. Dùng sau khi dựng hạ tầng ở Câu 1 hoặc Câu 2. |
| `python --version` | **Python trên Windows** | Chạy `python -m pip install --user git-remote-codecommit` để cài cầu nối dùng khi Git push sang CodeCommit ở Câu 2. Unit test ở Câu 3 chạy bằng môi trường Python trong Jenkins. |

Dòng `aws-cli/2... Python/3.14...` hiển thị phiên bản Python mà AWS CLI dùng nội bộ. Khi bạn gõ `python -m pip`, PowerShell gọi chương trình `python` trên PATH của Windows, chẳng hạn Python 3.11.9. Hai dòng kiểm tra có thể hiện hai phiên bản Python khác nhau.

## Vì sao đã có Git vẫn cài thêm `gh`?

**Git** thao tác với mã nguồn và lịch sử commit. **GitHub CLI** thao tác với dịch vụ GitHub, chẳng hạn đăng nhập tài khoản hoặc gọi API lấy thông tin repo. Lab dùng Git để **push mã** và dùng `gh` để **lấy thông tin nhận diện repo**.

| Lệnh | Đọc kết quả thế nào |
| --- | --- |
| `gh --version` | Có phiên bản nghĩa là PowerShell tìm thấy và chạy được GitHub CLI. |
| `gh auth login` | Bắt đầu đăng nhập GitHub CLI. Khi chọn đăng nhập qua trình duyệt, lấy mã một lần từ chính terminal và nhập ở trang GitHub mở ra. Chọn **Yes** ở lời nhắc xác thực Git để dùng cùng đăng nhập khi push GitHub qua HTTPS. |
| `gh auth status` | Hiển thị tài khoản GitHub đang hoạt động. Kiểm tra tài khoản đó có quyền truy cập repo Lab 2. |
| `gh api "repos/OWNER/REPO"` | Gọi API GitHub để đọc thông tin repo. Thay `OWNER/REPO` bằng tên có trong URL của repo bạn dùng cho lab. |

Ví dụ lệnh đọc thông tin theo đúng cách guide Câu 1 sử dụng:

~~~powershell
$Repo = 'OWNER/REPO'
$GitHubMeta = gh api "repos/$Repo" | ConvertFrom-Json
$GitHubMeta.owner.id
$GitHubMeta.id
~~~

`$GitHubMeta.owner.id` là ID số của chủ sở hữu repo. `$GitHubMeta.id` là ID số của chính repo. Với repo dùng định dạng OIDC có ID, guide ghép các giá trị này với tên owner, tên repo và nhánh `master` để AWS nhận diện đúng workflow được phép dùng IAM role. Vì vậy **`gh` phục vụ bước cấu hình Câu 1 trên máy bạn**. Khi workflow chạy, **GitHub Actions dùng OIDC để nhận quyền AWS**. Profile AWS CLI `lab2-personal` dùng cho các lệnh AWS chạy từ PowerShell trên máy bạn.

Đọc thêm [lệnh gh api](https://cli.github.com/manual/gh_api), [lệnh gh auth status](https://cli.github.com/manual/gh_auth_status) và [định dạng GitHub OIDC subject](https://docs.github.com/en/actions/reference/security/oidc#immutable-subject-claims).

## Công cụ và gói cài thêm khác nhau thế nào?

| Tên | Loại | Ai gọi và khi nào |
| --- | --- | --- |
| `git-remote-codecommit` | Gói cài qua pip, cung cấp chương trình trợ giúp cho Git | Git gọi khi push đến địa chỉ `codecommit::...` ở Câu 2. Cầu nối dùng thông tin xác thực AWS từ profile đã cấu hình. |
| `hashicorp/aws` | AWS provider dành cho Terraform | `terraform init` tải provider để Terraform gọi AWS. Repo khai báo provider trong [terraform/versions.tf](../../terraform/versions.tf). |
| Checkov | Công cụ kiểm tra chính sách hạ tầng | GitHub Actions cài và chạy trên runner trong Câu 1. |
| cfn-lint và Taskcat | Hai công cụ kiểm tra CloudFormation | CodeBuild cài và chạy trong Câu 2. cfn-lint kiểm tra template. Taskcat thử triển khai stack trên AWS. |

Để thực hành, mở [hướng dẫn cài công cụ](../guide/HUONG-DAN-CAI-CONG-CU.md) và [hướng dẫn chạy](../guide/HUONG-DAN-CHAY.md). Xem [tổng quan kiến trúc](TONG-QUAN-KIEN-TRUC-LAB2.md) nếu cần đặt mỗi công cụ vào đúng pipeline.
