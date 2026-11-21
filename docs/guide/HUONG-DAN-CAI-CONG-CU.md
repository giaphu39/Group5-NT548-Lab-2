# Cài công cụ cho NT548 Lab 2

**Việc cần làm ngay trên Windows là cài GitHub CLI (`gh`).** Cài thêm `git-remote-codecommit` khi chuẩn bị Câu 2. Docker, kind và kubectl chuẩn bị riêng cho Câu 3 trên Linux.

## 1. Kiểm tra những gì đã có

**Thông tin cần có** — Phiên bản công cụ và yêu cầu Terraform của bài.

**Lấy ở đâu** — Kết quả lệnh kiểm tra trong PowerShell và file [terraform/versions.tf](../../terraform/versions.tf).

| Công cụ | Trạng thái theo kết quả kiểm tra | Việc cần làm |
| --- | --- | --- |
| AWS CLI 2.42.1 | Đã có | Dùng tiếp. Cấu hình profile theo [checklist AWS](KIEM-TRA-AWS-CA-NHAN.md) |
| Git 2.55.0 | Đã có | Dùng tiếp |
| GitHub CLI `gh` | PowerShell chưa nhận lệnh | Cài theo mục 2 |
| Terraform 1.16.2 | Đạt yêu cầu `>= 1.10, < 2.0` của repo | Dùng bản hiện tại dù màn hình báo có bản mới |
| OpenSSH 9.5p2 | Đã có | Dùng tiếp |
| Python 3.11.9 | Đã có | Dùng để cài cầu nối CodeCommit ở mục 3 |

## 2. Cài GitHub CLI trên Windows

**Thông tin cần có** — Windows 64-bit và tài khoản GitHub của bạn.

**Lấy ở đâu** — Kiến trúc hiện tại là `AMD64` theo kết quả `aws --version`. Tài khoản ở [GitHub.com](https://github.com/).

Mở PowerShell trên Windows, có thể dùng terminal trong VS Code. Chạy:

~~~powershell
winget install --id GitHub.cli --exact --source winget
~~~

Nếu WinGet không cài được, vào [GitHub CLI Releases](https://github.com/cli/cli/releases/latest), mở **Assets**, tải file có đuôi `_windows_amd64.msi` rồi mở trình cài. Bộ cài ở cỡ **vài chục MB tải xuống**, tùy phiên bản. WinGet hiển thị dung lượng khi tải. [Cách cài chính thức trên Windows](https://github.com/cli/cli/blob/trunk/docs/install_windows.md)

Sau khi cài, mở **cửa sổ PowerShell mới**. Nếu dùng terminal VS Code, đóng hẳn và mở lại VS Code để nhận PATH. Chạy:

~~~powershell
gh --version
gh auth login
gh auth status
~~~

Khi đăng nhập, chọn **GitHub.com → HTTPS → Login with a web browser**. Nếu được hỏi có dùng đăng nhập GitHub cho Git hay không, chọn **Yes** để dùng cùng xác thực khi push bằng HTTPS. Làm theo hướng dẫn hiện trên màn hình trình duyệt. Mục này xong khi `gh --version` hiện phiên bản và `gh auth status` hiện đúng tài khoản GitHub. [Đăng nhập bằng GitHub CLI](https://docs.github.com/en/github-cli/github-cli/quickstart)

## 3. Cài cầu nối Git cho CodeCommit khi làm Câu 2

**Thông tin cần có** — Python 3, pip và đường dẫn thư mục Scripts nếu Git chưa tìm được cầu nối.

**Lấy ở đâu** — Các lệnh dưới chạy trong PowerShell Windows.

~~~powershell
python -m pip --version
python -m pip install --user --no-cache-dir git-remote-codecommit
python -m pip show git-remote-codecommit
Get-Command git-remote-codecommit -ErrorAction SilentlyContinue
~~~

Gói chính bản 1.17 trên PyPI chỉ khoảng **11 kB**. Phần tải thêm chủ yếu là các gói phụ thuộc, thường ở cỡ **vài chục MB hoặc ít hơn**, tùy Python đã có gói nào. [Thông tin gói trên PyPI](https://pypi.org/project/git-remote-codecommit/1.17/)

Nếu `pip show` tìm thấy gói mà `Get-Command` chưa trả kết quả, chạy hai dòng sau trong cửa sổ PowerShell sẽ dùng để push CodeCommit:

~~~powershell
$LabPythonScripts = python -c "import sysconfig; print(sysconfig.get_path('scripts', 'nt_user'))"
$env:Path = "$LabPythonScripts;$env:Path"
Get-Command git-remote-codecommit
~~~

Dòng này cập nhật PATH cho phiên PowerShell đang mở. Sau đó làm [mục 2 của file Câu 2](2_CLOUDFORMATION-CODEPIPELINE.md#2-push-mã-và-xác-nhận-source).

## 4. Chuẩn bị Linux cho Câu 3 khi cần

**Thông tin cần có** — Một Linux x86_64, Docker Engine, Docker Compose, kind và kubectl. Guide dùng node Kubernetes v1.32.2 và dự trù khoảng 8 GB RAM cho môi trường demo.

**Lấy ở đâu** — Dùng Ubuntu WSL2 hoặc Linux VM. Trên Windows, chạy `wsl -l -v` để xem distro đã có. Kiểm tra công cụ bên trong Bash của Linux mà bạn sẽ chạy demo.

~~~bash
uname -m
docker info
docker compose version
kind version
kubectl version --client
~~~

1. Nếu chưa có Linux dùng được, xem [cài Ubuntu trên WSL](https://learn.microsoft.com/windows/wsl/install) hoặc dùng Linux VM bạn đã có. Nếu ổ C chật, chọn vị trí lưu máy ảo hoặc distro trên ổ D khi thiết lập mới. Với WSL hiện có, kiểm tra `wsl --help` trước khi chọn tùy chọn vị trí.
2. Nếu thiếu Docker, làm phần **Install using the apt repository** trong [Docker Engine cho Ubuntu](https://docs.docker.com/engine/install/ubuntu/). Cài đủ Docker Engine, Buildx và `docker-compose-plugin`. Quay lại chạy `docker info` bằng chính user sẽ chạy lab. Nếu lỗi quyền socket, xem [cấu hình quyền Docker trên Linux](https://docs.docker.com/engine/install/linux-postinstall/), sau đó đăng nhập lại phiên Linux và kiểm tra lại trước khi chạy kind.
3. Nếu thiếu kind hoặc kubectl, tải bản Linux x86_64. Các phiên bản dưới khớp với cấu hình Jenkins của repo. Chạy từng dòng cho công cụ còn thiếu, rồi kiểm tra lại phiên bản.

~~~bash
curl -fL https://kind.sigs.k8s.io/dl/v0.27.0/kind-linux-amd64 -o /tmp/nt548-kind
sudo install -m 0755 /tmp/nt548-kind /usr/local/bin/kind
kind version
~~~

~~~bash
curl -fL https://dl.k8s.io/release/v1.32.2/bin/linux/amd64/kubectl -o /tmp/nt548-kubectl
curl -fL https://dl.k8s.io/release/v1.32.2/bin/linux/amd64/kubectl.sha256 -o /tmp/nt548-kubectl.sha256
printf '%s  %s\n' "$(cat /tmp/nt548-kubectl.sha256)" /tmp/nt548-kubectl | sha256sum --check &&
  sudo install -m 0755 /tmp/nt548-kubectl /usr/local/bin/kubectl
kubectl version --client
~~~

Xem thêm [cách cài kind](https://kind.sigs.k8s.io/docs/user/quick-start/) và [cách cài kubectl trên Linux](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/). Khi bốn công cụ đều chạy được, mở [file Câu 3](3_JENKINS-SONARQUBE-KUBERNETES.md).

## 5. Dự trù dung lượng đĩa

**Thông tin cần có** — Dung lượng trống trên ổ chứa repo Terraform và ổ lưu WSL hoặc Linux VM.

**Lấy ở đâu** — Windows **File Explorer → This PC**. Trong Linux dùng `df -h /` để xem ổ chứa hệ thống, và `docker system df` sau khi Docker chạy để xem image, volume và cache.

| Phần | Dự trù |
| --- | --- |
| GitHub CLI trên Windows | Bộ cài cỡ vài chục MB |
| CodeCommit helper trên Windows | Gói chính khoảng 11 kB, có thêm phụ thuộc Python |
| Provider Terraform khi dọn Câu 1 bằng script | Terraform lần đầu có thể tải AWS provider về `LAB2/terraform/.terraform` trên ổ D. Dành khoảng **1 GB trống trên ổ D** làm mức dự phòng cho bước này |
| Câu 3 chạy local | Dành khoảng **15–20 GB trống** trên ổ chứa Linux để dự phòng cho distro hoặc VM, image kind, Jenkins, SonarQube và cache build. Đây là mức dự trù, dung lượng thực tế phụ thuộc image và cache đã có |

Phần chiếm nhiều chỗ nhất là **Câu 3**. Image và cache đi theo nơi Docker lưu dữ liệu. Để repo ở ổ D chỉ đưa mã nguồn và các file tải trực tiếp trong repo sang ổ D.
