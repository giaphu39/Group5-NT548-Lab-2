# Câu 3 · Jenkins, SonarQube và Kubernetes local

Làm trong **Bash trên Linux x86_64**, dùng WSL2 với Docker Engine trong distro hoặc Linux VM theo guide. Câu này có thể chạy riêng khi đã có repo và môi trường Linux. Ghi kết quả vào phần Câu 3 của [bản nháp báo cáo](../BAO-CAO-LAB2.md) theo từng điểm dừng.

## 0. Chuẩn bị repo và kiểm tra Linux

**Thông tin cần có** — URL GitHub, commit trên `master`, Docker Engine, Docker Compose, kind và kubectl.

**Lấy ở đâu** — URL tại **GitHub → Code → HTTPS**. Công cụ Linux ở [mục 4 của hướng dẫn cài](HUONG-DAN-CAI-CONG-CU.md#4-chuẩn-bị-linux-cho-câu-3-khi-cần). Dự trù khoảng 8 GB RAM cho môi trường demo.

Dùng repo riêng cho thư mục `LAB2`, với `Jenkinsfile`, `app/`, `ops/` và `k8s/` nằm ở gốc. Đẩy commit dùng cho demo lên `master` trên GitHub trước khi chạy Jenkins. Nếu cần tạo repo hoặc cấu hình GitHub, xem [mục kiểm tra repo GitHub](1_TERRAFORM-GITHUB-ACTIONS.md#02-kiểm-tra-repo-github). Sau đó clone vào filesystem Linux:

~~~bash
cd ~
git clone --branch master https://github.com/OWNER/REPO.git nt548-lab2
cd nt548-lab2
git branch --show-current
git rev-parse --short HEAD
ls Jenkinsfile app ops k8s
docker info
docker compose version
kind version
kubectl version --client
~~~

Thay `OWNER/REPO` bằng URL thật. Với repo private, đăng nhập GitHub bằng công cụ Git đang dùng trong Linux hoặc dùng thông tin xác thực có quyền đọc. Nếu đã clone sẵn, vào repo, chạy `git fetch origin`, `git switch master` rồi `git pull --ff-only origin master`. Ghi link repo, commit và ngày làm.

## 1. Tạo kind và bật Jenkins/SonarQube

**Thông tin cần có** — Bash đang ở gốc repo Linux và Docker Engine hoạt động.

**Lấy ở đâu** — Kiểm tra `pwd`, `docker info` và file `ops/kind.yaml`.

~~~bash
kind create cluster --config ops/kind.yaml --name nt548 --image kindest/node:v1.32.2 --wait 120s
kind get kubeconfig --name nt548 > ops/nt548.kubeconfig
chmod 600 ops/nt548.kubeconfig
sudo chown 1000 ops/nt548.kubeconfig
export DOCKER_GID="$(stat -c %g /var/run/docker.sock)"
sudo sysctl -w vm.max_map_count=524288
docker compose -f ops/compose.yaml up -d --build
docker compose -f ops/compose.yaml ps
kubectl --context kind-nt548 get nodes
~~~

Nếu cluster `nt548` đã tồn tại và là cluster của bài, chạy tiếp từ dòng lấy kubeconfig sau khi kiểm tra `kind get clusters` và `kubectl --context kind-nt548 get nodes`. Khi Compose chưa khởi động được, xem `docker compose -f ops/compose.yaml logs --tail=80` trong Bash đã export `DOCKER_GID`.

Mở Jenkins ở **http://127.0.0.1:8080** và SonarQube ở **http://127.0.0.1:9000**. Nếu chạy Linux VM và muốn mở giao diện từ Windows, giữ một terminal Windows riêng để chuyển tiếp cổng sau khi thay `USER@VM_IP`:

~~~powershell
ssh -N -L 8080:127.0.0.1:8080 -L 9000:127.0.0.1:9000 USER@VM_IP
~~~

**Word — 3.1 Môi trường.** Ghi Linux VM hoặc WSL2, cluster kind `nt548` và namespace ứng dụng `nt548-lab2`. Nêu Docker Compose dùng để bật Jenkins và SonarQube.

## 2. Tạo SonarQube project, Jenkins credential và job

**Thông tin cần có** — Project key `nt548-lab2`, token phân tích và URL GitHub có quyền đọc.

**Lấy ở đâu** — Tạo token trong SonarQube. Lấy URL tại GitHub. Lấy mật khẩu khởi tạo Jenkins bằng lệnh dưới.

1. **SonarQube:** mở cổng 9000. Lần đầu đăng nhập `admin/admin`, đổi mật khẩu. Tạo project local/manual với **Project key** `nt548-lab2`, tên hiển thị có thể dùng cùng tên và nhánh `master`. Tạo token có quyền **Execute Analysis** cho project. Lưu token để nhập vào Jenkins.
2. **Jenkins:** mở cổng 8080. Lần đầu lấy mật khẩu khởi tạo trong Bash và hoàn tất màn hình thiết lập trước khi tạo job.

~~~bash
docker compose -f ops/compose.yaml exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
~~~

3. Trong **Manage Jenkins → Credentials → System → Global credentials → Add Credentials**, thêm **Secret text**. Điền token SonarQube vào ô Secret và **ID** `nt548-sonar-token`. Với repo private, tạo thêm credential loại **Username with password**, username GitHub và token có quyền đọc repo ở ô Password. Chỉ nhập mật khẩu và token trực tiếp vào giao diện cần dùng.
4. Từ trang chính Jenkins, chọn **New Item → Pipeline**, đặt tên `nt548-lab2` → **OK**. Trong phần **Pipeline**, chọn **Definition → Pipeline script from SCM → Git**. Điền URL HTTPS, chọn credential GitHub nếu repo private, **Branch Specifier** `*/master` và **Script Path** `Jenkinsfile`. Nếu job đã có, vào **Configure → Pipeline** để cập nhật Branch Specifier. Bấm **Save**.

## 3. Build và ghi kết quả Jenkins/SonarQube

**Thông tin cần có** — Job `nt548-lab2` đã cấu hình và SonarQube project sẵn sàng.

**Lấy ở đâu** — Trang job Jenkins và trang project SonarQube.

1. Bấm **Build Now**. Mở build vừa chạy rồi mở **Console Output**. Stage **Checkout** lấy mã theo cấu hình Git của job. Đối chiếu commit checkout với commit trên `master` dùng cho demo. Pipeline build hai image `catalog` và `gateway` theo tag commit, chạy unit test, tạo `coverage.xml`, chạy SonarQube Quality Gate, deploy rồi smoke test.
2. Ghi build number, link build, commit và số test thực tế từ Console Output. Nếu có `coverage.xml` trong Artifacts, ghi tên file và lưu khi cần.
3. Mở **SonarQube → nt548-lab2**. Xem **Quality Gate** và số liệu như coverage đang hiển thị. Nếu Quality Gate trượt, mở điều kiện bị lỗi, lưu ảnh và log, rồi xử lý trước khi chạy lại. Nếu Jenkins lỗi Docker socket hoặc kubeconfig, kiểm tra `DOCKER_GID`, đúng Docker Engine và quyền đọc file kubeconfig của UID 1000.

**Dừng và ghi báo cáo.**

| Ảnh | Chụp gì | Chú thích có thể dùng |
| --- | --- | --- |
| **C3-01** | Pipeline stages hoặc Console Output thấy tên build, hai image và kết quả unit test. Có thể lưu hai ảnh cùng mã nếu log dài. | **Hình C3-01.** Jenkins build [số build] tạo image Catalog/Gateway và chạy unit test tại commit [SHA]. |
| **C3-02** | Trang project SonarQube thấy trạng thái Quality Gate và số liệu hiển thị. | **Hình C3-02.** Kết quả Quality Gate và chỉ số phân tích của project `nt548-lab2`. |

**Word — 3.2 Build, test và chất lượng.** Viết Catalog ở `app/catalog.py`, Gateway ở `app/gateway.py`, Jenkins dùng commit để gắn tag image. Ghi số test, coverage thực tế và Quality Gate. Dùng kết quả của lượt Jenkins đã chụp để điền.

## 4. Kiểm tra Kubernetes và gọi API

**Thông tin cần có** — Cùng build Jenkins đã qua bước deploy và smoke test, cluster `nt548` còn chạy.

**Lấy ở đâu** — **Jenkins → Console Output**, Bash Linux và kết quả `kubectl`.

~~~bash
kubectl --context kind-nt548 -n nt548-lab2 get deployments,pods,svc
kubectl --context kind-nt548 -n nt548-lab2 port-forward svc/gateway 18080:8080
~~~

Giữ terminal đang chạy port-forward. Mở **terminal Linux thứ hai** ở cùng môi trường chạy kind:

~~~bash
curl -fsS http://127.0.0.1:18080/api/summary
~~~

Kết quả mong đợi theo mã là JSON có `count: 3`. Đối chiếu log Jenkins, ở stage **Smoke test** có dòng `Gateway -> Catalog OK: 3 items` khi kiểm thử đạt. Ghi đúng kết quả bạn quan sát.

**Dừng và ghi báo cáo.**

| Ảnh | Chụp gì | Chú thích có thể dùng |
| --- | --- | --- |
| **C3-03** | Output `kubectl get deployments,pods,svc` có hai Deployment, Pod và Service trong namespace `nt548-lab2`. | **Hình C3-03.** Trạng thái Deployment, Pod và Service của Catalog và Gateway trên kind. |
| **C3-04a / C3-04b** | Dòng smoke test trong Jenkins và kết quả JSON khi gọi `/api/summary`. | **Hình C3-04a.** Kết quả smoke test Gateway gọi Catalog. **Hình C3-04b.** JSON trả về từ `/api/summary` qua port-forward. |

**Word — 3.3 Deploy và thử ứng dụng.** Viết Jenkins nạp hai image vào kind, áp manifest Kubernetes và chờ rollout. Gateway gọi Catalog qua Service `catalog`. Ghi trạng thái Pod/Deployment, endpoint thử, số mặt hàng thực tế và kết quả smoke test.

## 5. Dừng local và hoàn tất phần Câu 3

**Thông tin cần có** — C3-01 đến C3-04, log Jenkins và JSON đã lưu.

**Lấy ở đâu** — Jenkins, SonarQube và hai terminal ở mục 4.

Bấm **Ctrl+C** trong terminal đang port-forward. Sau đó chạy trong Bash ở gốc repo:

~~~bash
export DOCKER_GID="$(stat -c %g /var/run/docker.sock)"
docker compose -f ops/compose.yaml down
kind delete cluster --name nt548
~~~

Lệnh giữ volume Jenkins và SonarQube để có thể mở lại cấu hình. Nếu đang dùng SSH chuyển tiếp cổng từ Windows, bấm **Ctrl+C** ở terminal chuyển tiếp sau khi dùng xong.

**Word — 3.4 Kết luận.** Điền theo sườn **môi trường → build/test → Quality Gate → Pod/Service → smoke test và API → dừng local**. Thay các ô `[...]` bằng kết quả đã quan sát. Chỉ chèn ảnh sau khi đã che mật khẩu và token.
