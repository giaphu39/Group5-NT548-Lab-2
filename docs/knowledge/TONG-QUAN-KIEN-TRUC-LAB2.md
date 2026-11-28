# Kiến trúc và thứ tự thực hiện NT548 Lab 2

**Có thể thực hiện độc lập cả ba câu.** Câu 1 và Câu 2 triển khai hai bộ hạ tầng riêng trên AWS bằng hai cách khác nhau. Câu 3 triển khai ứng dụng microservice lên Kubernetes local. Thứ tự **Câu 1 → Câu 2 → Câu 3** giúp dễ học và gom bằng chứng. Điều kiện để bắt đầu mỗi câu nằm ở mục Thứ tự cài đặt và thực hiện.

## Đọc bảng theo cách dễ nhất

**Pipeline** là một chuỗi bước tự động. **Nguồn mã** là nơi pipeline lấy bản mã của một commit. **Stage** là một chặng trong chuỗi, ví dụ lấy mã, kiểm tra hoặc triển khai. Mỗi lần chạy cả chuỗi gọi là một **execution** hoặc **workflow run**. **CI/CD** ở bài này là tự động kiểm tra khi có thay đổi rồi triển khai bản đã qua các bước kiểm tra. [Các khái niệm của AWS CodePipeline](https://docs.aws.amazon.com/codepipeline/latest/userguide/concepts.html)

| Câu | Khi bắt đầu, hệ thống đọc gì? | Ai điều phối? Ai làm việc chính? | Kết quả nhìn thấy khi demo |
| --- | --- | --- | --- |
| **1. Dựng hạ tầng bằng Terraform** | Các file `.tf` trong repo GitHub, nhánh `master` | **GitHub Actions** chạy các bước. **Checkov** rà cấu hình. **Terraform** tạo hạ tầng AWS. | Log Checkov, danh sách thay đổi trong `plan`, hai máy EC2 và kết quả thử SSH/NAT. |
| **2. Dựng hạ tầng bằng CloudFormation** | Các file YAML trong repo CodeCommit, nhánh `master` | **CodePipeline** điều phối. **CodeBuild** chạy kiểm tra. **CloudFormation** tạo hạ tầng AWS. | Ba stage Source, Build, Deploy. Stack `nt548-lab2-network` và kết quả thử SSH/NAT. |
| **3. Đưa ứng dụng vào chạy** | Mã Python và `Jenkinsfile` trong repo GitHub | **Jenkins** điều phối. **Docker** đóng gói. **SonarQube** đánh giá chất lượng. **Kubernetes** chạy ứng dụng. | Hai Pod ứng dụng chạy trong cluster kind. Gọi `/api/summary` thấy dữ liệu Catalog. |

Theo cách chuẩn bị trong guide, Câu 1 và Câu 2 có thể **dùng lại tài khoản AWS, region, key pair, CIDR SSH và bản mã nguồn trên máy**. Câu 3 có thể dùng chung repo GitHub với Câu 1. Terraform state và VPC của Câu 1 thuộc riêng Câu 1. CodeCommit, artifact và stack workload của Câu 2 thuộc riêng Câu 2. Jenkins và kind dùng Docker Engine trên Linux.

## Kiến trúc mạng giống nhau ở Câu 1 và Câu 2

Mỗi câu tự tạo một VPC, gồm public subnet cho **bastion EC2** và NAT Gateway, private subnet cho **private EC2**. Public route table gửi route mặc định qua Internet Gateway. Private route table gửi route mặc định qua NAT Gateway có Elastic IP.

```mermaid
flowchart TB
    PC["Máy Windows"] -->|SSH| Bastion["Bastion EC2 trong public subnet"]
    Bastion -->|SSH qua IP riêng| Private["Private EC2 trong private subnet"]
    Private -->|HTTPS outbound| NAT["NAT Gateway trong public subnet"]
    NAT -->|Internet Gateway| Internet["Internet"]
```

| Thuật ngữ mạng | Hiểu theo bài lab |
| --- | --- |
| **VPC / subnet** | VPC là mạng riêng của bài trên AWS. Subnet là một phần mạng trong VPC để đặt máy và tài nguyên. |
| **EC2 / bastion** | EC2 là máy ảo AWS. Bastion là EC2 ở public subnet mà bạn SSH vào trước để đi tiếp tới EC2 private qua IP riêng. |
| **Route table / security group** | Route table quyết định gói tin đi theo đường nào. Security group lọc lưu lượng nào được phép tới hoặc đi từ tài nguyên. Trong bài, bastion chỉ mở SSH từ CIDR quản trị đã cấu hình. |
| **Internet Gateway / NAT Gateway** | Internet Gateway nối VPC với Internet. NAT Gateway cho máy private chủ động truy cập Internet và nhận phản hồi cho kết nối đó. |
| **Elastic IP** | Địa chỉ IPv4 công khai gắn cho NAT Gateway trong bài. Khi máy private gọi dịch vụ kiểm tra IP, kết quả mong đợi là IP này. |

Bastion là điểm vào để kiểm thử SSH đến máy private. NAT Gateway là đường ra Internet của máy private. Sau khi deploy, kiểm tra hostname của hai EC2 qua SSH, sau đó chạy `curl` trên máy private và đối chiếu IP trả về với IP public của NAT trong output. Đây là phép thử chung cho cả hai cách dựng hạ tầng.

## Câu 1 — Terraform, GitHub Actions và Checkov

| Công nghệ | Dùng để làm gì trong Câu 1? |
| --- | --- |
| **GitHub / GitHub Actions** | GitHub giữ repo. GitHub Actions đọc file workflow rồi chạy các lệnh kiểm tra và Terraform trên **runner**, tức máy thực thi của lượt chạy. |
| **Terraform / Infrastructure as Code (IaC)** | Viết hạ tầng thành mã `.tf`. Terraform đọc mô tả đó để tính tài nguyên cần tạo, sửa hoặc xóa. `plan` cho xem trước các thay đổi, `apply` thực hiện chúng. |
| **Checkov** | Đọc mã hạ tầng để kiểm tra chính sách. Ví dụ, kiểm tra cấu hình có mở SSH quá rộng hay có để máy trong private subnet tự nhận public IP hay không. |
| **S3 state** | S3 giữ file state dùng chung giữa các lượt chạy. State ghi mối liên hệ giữa tài nguyên trong mã Terraform và tài nguyên thực tế, ví dụ EC2 nào tương ứng với một khai báo trong `.tf`. |
| **IAM role / OIDC** | IAM role chứa quyền được phép dùng trên AWS. OIDC giúp AWS xác minh lượt chạy GitHub đến từ repo và nhánh đã cấu hình để cấp quyền ngắn hạn cho runner. |
| **Bootstrap** | Bước chuẩn bị làm trước để có bucket state và role. Sau đó workflow mới có nơi lưu state và quyền dựng VPC/EC2. |

Ví dụ, nếu muốn sửa cách mở cổng SSH, nhóm chỉnh mã Terraform, chạy **Checkov và plan** để xem kết quả, rồi mới chạy **apply** nếu đạt.

**Luồng.** Dùng AWS CLI tạo stack `nt548-lab2-github` từ [bootstrap/github-terraform.yaml](../../bootstrap/github-terraform.yaml). Stack chuẩn bị bucket S3 cho Terraform state và IAM role để GitHub Actions nhận quyền AWS qua OIDC. Sau khi điền repository variables, chạy workflow [deploy.yaml](../../.github/workflows/deploy.yaml) bằng `plan` để xem thay đổi. Khi đã kiểm tra và lưu ảnh của plan, chạy lại workflow với `apply`. Lượt apply tự tạo plan của lượt đó rồi thi hành và in output.

**Trong pipeline.** Job `validate` kiểm tra định dạng, cấu hình Terraform và chính sách Checkov. Khi validate đạt, job `deploy` nhận quyền AWS bằng OIDC, mở state trên S3 và thực hiện operation đã chọn. [terraform/main.tf](../../terraform/main.tf) ghép module VPC, Security Groups và EC2. VPC ID được đưa vào module Security Groups, còn subnet ID và security group ID được đưa vào module EC2.

**Ý nghĩa.** Câu này minh họa cách xem trước thay đổi bằng `plan`, chặn lỗi cấu hình và chính sách trước khi triển khai, rồi dùng state để Terraform theo dõi tài nguyên qua các lượt chạy. Thứ tự dọn là destroy tài nguyên Terraform trước, sau đó dọn bootstrap và bucket state.

## Câu 2 — CloudFormation, CodeCommit và CodePipeline

| Công nghệ | Dùng để làm gì trong Câu 2? |
| --- | --- |
| **CodeCommit** | Kho Git trên AWS giữ mã nguồn. Khi bạn push `master`, commit đó trở thành đầu vào của stage Source. |
| **EventBridge** | Nhận sự kiện thay đổi nhánh CodeCommit và kích hoạt một lượt chạy CodePipeline theo cấu hình mặc định của bài. |
| **CodePipeline** | Điều phối ba chặng **Source → Build → Deploy**. Nó chuyển đầu ra giữa các chặng và ghi trạng thái, để bạn biết commit đang ở bước nào hoặc lỗi ở đâu. |
| **CodeBuild** | Môi trường thực thi lệnh ở chặng Build. Nó đọc `buildspec.yml` để biết cần cài công cụ nào, chạy kiểm tra nào và bàn giao file gì. |
| **cfn-lint / Taskcat** | cfn-lint kiểm tra file YAML và thuộc tính tài nguyên. Taskcat tiến thêm một bước bằng cách yêu cầu AWS dựng stack thử từ template để kiểm tra khả năng triển khai. |
| **S3 artifact** | Nơi giữ các gói file được chuyền giữa các stage. Ở đây, Build bàn giao `template.yaml` đã qua kiểm tra cho Deploy qua artifact. |
| **CloudFormation / template / stack** | Template YAML mô tả tài nguyên. CloudFormation đọc template và tạo hoặc cập nhật một **stack**, tức nhóm tài nguyên AWS được quản lý cùng nhau. Bài có stack dựng công cụ pipeline và stack workload `nt548-lab2-network` dựng VPC/EC2. |

Ví dụ, sau khi bạn push một commit, **CodeCommit** giữ commit đó, **CodePipeline** gọi **CodeBuild** để kiểm tra và chờ kết quả. Nếu cfn-lint hoặc Taskcat lỗi, stage Build báo lỗi và lượt chạy dừng ở đó. Khi Build đạt, **CloudFormation** nhận template và dựng stack workload. [Cách CodePipeline khai báo các stage và action](https://docs.aws.amazon.com/codepipeline/latest/userguide/reference-pipeline-structure.html)

**Luồng.** Dùng AWS CLI deploy [cloudformation/pipeline.yaml](../../cloudformation/pipeline.yaml) để tạo stack `nt548-lab2-pipeline`. Stack tạo CodeCommit, CodeBuild, CodePipeline, S3 artifact và cấu hình EventBridge trong chế độ mặc định của guide. Push `master` sang CodeCommit để pipeline lấy commit. Nếu cần, có thể bấm **Release change** theo guide.

| Stage | Việc thực hiện |
| --- | --- |
| **Source** | Lấy đúng commit từ CodeCommit và chuyển source cho Build |
| **Build** | Chạy [buildspec.yml](../../cloudformation/buildspec.yml). `cfn-lint` kiểm tra template, Taskcat tạo stack thử kiểm tra khả năng triển khai và dọn stack thử sau kiểm thử. Build tạo artifact chứa `template.yaml` |
| **Deploy** | Dùng [template.yaml](../../cloudformation/template.yaml) từ artifact để tạo hoặc cập nhật stack `nt548-lab2-network` |

**Ý nghĩa.** Câu này minh họa việc kiểm tra template theo hai mức. `cfn-lint` rà cấu trúc và thuộc tính, còn Taskcat thử triển khai trên AWS. S3 của Câu 2 lưu dữ liệu đi qua các stage. CloudFormation quản lý tài nguyên theo stack. Sau demo, dọn stack thử còn sót và workload trước khi dọn stack pipeline.

## Câu 3 — Jenkins, SonarQube và Kubernetes local

| Công nghệ | Dùng để làm gì trong Câu 3? |
| --- | --- |
| **Jenkins / Jenkinsfile** | Jenkins lấy mã từ GitHub và lần lượt chạy các stage. Jenkinsfile là file khai báo thứ tự và lệnh của các stage đó. |
| **Docker / image / container** | Docker đóng gói mã và môi trường chạy thành **image**. **Container** là một phiên đang chạy từ image. Bài tạo một image cho Catalog và một image cho Gateway. |
| **Docker Compose** | Khởi động các container công cụ Jenkins và SonarQube từ `ops/compose.yaml`. Hai container ứng dụng được đưa lên kind ở bước deploy của Jenkins. |
| **Unit test / coverage** | Unit test chạy mã Python với các tình huống đặt trước và so kết quả mong đợi. Coverage cho biết phần mã nào đã được bài test chạy qua. Jenkins ghi báo cáo này vào `coverage.xml`. |
| **SonarQube / Quality Gate** | SonarQube phân tích mã nguồn và đọc báo cáo coverage. **Quality Gate** là bộ tiêu chí quyết định kết quả phân tích đạt hay không. Jenkins chờ kết quả này trước khi triển khai. |
| **Kubernetes / kind** | Kubernetes quản lý các container ứng dụng đang chạy. kind tạo một cụm Kubernetes local, dùng Docker container làm máy trong cụm. |
| **Deployment / Pod / Service** | Deployment mô tả ứng dụng cần chạy image nào và bao nhiêu bản. Pod chứa container đang chạy. Service cấp tên mạng ổn định, để Gateway gọi Catalog qua tên `catalog`. |
| **kubectl / smoke test** | kubectl gửi cấu hình cho Kubernetes và xem Pod, Service hoặc log. Smoke test là phép thử nhanh sau deploy để xác nhận ứng dụng thực sự phản hồi và hai dịch vụ giao tiếp được. |

Ví dụ, unit test có thể chạy đạt nhưng kết quả phân tích vẫn có thể trượt tiêu chí Quality Gate đã cấu hình. Khi đó **Jenkins dừng trước Deploy**. Khi Deploy đạt, phép thử `GET /api/summary` mới xác nhận **Gateway gọi được Catalog trong cluster**. [Cách SonarQube đánh giá Quality Gate](https://docs.sonarsource.com/sonarqube-server/2025.2/quality-standards-administration/managing-quality-gates/introduction-to-quality-gates)

**Luồng CI/CD.** Docker Compose chạy Jenkins và SonarQube trong môi trường Linux. Jenkins đọc [Jenkinsfile](../../Jenkinsfile) từ GitHub rồi thực hiện:

1. **Build.** Tạo hai image Catalog và Gateway, dùng tag theo commit.
2. **Test.** Chạy unit test của Python và tạo `coverage.xml`.
3. **SonarQube Quality Gate.** Phân tích mã và kết quả coverage. Pipeline tiếp tục tới deploy khi Quality Gate đạt.
4. **Deploy to Kubernetes.** [ops/deploy.sh](../../ops/deploy.sh) nạp trực tiếp hai image vào kind, áp dụng manifest trong [k8s/](../../k8s/) và đợi hai Deployment rollout.
5. **Smoke test.** Kiểm tra từ trong cluster xem Gateway gọi được Catalog. Khi demo có thể dùng port-forward để gọi API từ terminal.

**Luồng request.** Khi gọi `GET /api/summary`, [Gateway](../../app/gateway.py) gọi `GET /items` của [Catalog](../../app/catalog.py) tại `http://catalog:8080`. Tên `catalog` trỏ tới Service trong Kubernetes. Gateway dùng dữ liệu nhận được để trả JSON tổng hợp cho người gọi.

**Ý nghĩa.** Câu này minh họa cách từ một commit đi đến ứng dụng đang chạy. Unit test kiểm tra hành vi ở mức mã, Quality Gate kiểm tra tiêu chí chất lượng, còn smoke test kiểm tra hai dịch vụ giao tiếp được sau deploy.

## Thứ tự cài đặt và thực hiện

| Khi nào | Chuẩn bị | Sau đó làm gì |
| --- | --- | --- |
| **Trước khi làm phần AWS** | Trên Windows kiểm tra AWS CLI v2, Git, Terraform, OpenSSH và Python. Cấu hình profile AWS, region, EC2 key pair và CIDR SSH. | Dùng [kiểm tra AWS cá nhân](../guide/KIEM-TRA-AWS-CA-NHAN.md). Mọi lệnh AWS cho Câu 1–2 đều chạy từ gốc `LAB2` theo guide. |
| **Khi chọn Câu 1** | Cài `gh`, đăng nhập GitHub, đưa mã lên nhánh `master`, rồi làm bootstrap OIDC và S3 state. | `plan` → chụp Checkov và plan → `apply` → kiểm thử SSH/NAT → dọn Câu 1. |
| **Khi chọn Câu 2** | Cài `git-remote-codecommit` bằng Python. Chuẩn bị nhánh `master` trong repo Git local. | Tạo stack pipeline → thêm remote và push CodeCommit → mở log của từng stage → thử SSH/NAT → dọn Câu 2. Có thể bắt đầu bước này khi AWS đã sẵn sàng, kể cả khi chưa chạy Câu 1. |
| **Khi chọn Câu 3** | Chuẩn bị Linux x86_64, Docker Engine, Docker Compose, kind và kubectl. Dùng mã đã đưa lên GitHub để Jenkins checkout. | Tạo cluster kind → khởi động Jenkins/SonarQube → cấu hình job và token trong Jenkins → build → kiểm tra API và chụp ảnh → dọn local. |

Lệnh cài từng công cụ nằm ở [hướng dẫn cài công cụ](../guide/HUONG-DAN-CAI-CONG-CU.md). Lệnh thực hiện nằm ở [hướng dẫn chạy](../guide/HUONG-DAN-CHAY.md). Khi demo, mở [kịch bản chụp ảnh](../guide/HUONG-DAN-DEMO.md) và [bản nháp báo cáo](../BAO-CAO-LAB2.md). Điền kết quả ngay tại mỗi điểm dừng. Nếu làm cả hai câu AWS trong cùng buổi, dọn xong câu vừa chạy trước khi tạo hạ tầng của câu còn lại.
