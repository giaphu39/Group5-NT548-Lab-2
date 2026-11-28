# Báo cáo thực hành NT548 – Lab 2

| Thông tin | Nội dung |
| --- | --- |
| Học phần | NT548 |
| Chủ đề | Triển khai hạ tầng AWS và ứng dụng microservices bằng CI/CD |
| Nhóm, lớp | Điền thông tin nhóm thực hiện |
| Thành viên, MSSV và phân công | Điền theo từng thành viên |
| Thời gian thực hiện | Điền theo thực tế |
| Repository và commit demo | Điền sau khi đưa mã nguồn lên GitHub |
| Điểm tự đánh giá | Điền sau khi hoàn tất kiểm thử ba câu |

## Câu 1 (3 điểm) – Terraform, GitHub Actions và Checkov

Module `vpc` dựng VPC, public subnet, private subnet và hai đường ra Internet. Public subnet đi qua Internet Gateway. Private subnet đi qua NAT Gateway đặt trong public subnet. Module `security_groups` giới hạn SSH vào bastion theo IPv4 /32 và giới hạn SSH vào private EC2 theo security group của bastion. Module `ec2` tạo hai máy EC2 trong các subnet tương ứng.

Workflow `Terraform Lab 2` chạy kiểm tra định dạng, validate và Checkov. Job triển khai trên `master` nhận quyền AWS ngắn hạn qua OIDC, lưu state trên S3 và chạy plan trước khi apply.

| Kiểm tra | Kết quả hoặc bằng chứng cần bổ sung |
| --- | --- |
| `terraform -chdir=terraform fmt -check -recursive` | Pass với Terraform 1.16.2 trên Windows. |
| `terraform -chdir=terraform validate -no-color` | Lần rà soát cục bộ chưa vượt qua bước nạp schema AWS provider. Điền trạng thái bước `terraform validate` từ GitHub Actions sau khi chạy thật. |
| Checkov, plan và apply | Chưa chạy. Ghi URL workflow run và đính kèm kết quả scan, plan, apply. |
| SSH vào bastion, SSH vào private qua bastion, kiểm tra NAT | Chưa chạy. Đối chiếu `public_ec2_ip`, `private_ec2_ip` và `nat_public_ip` với kết quả demo. |

## Câu 2 (3 điểm) – CloudFormation và AWS CodePipeline

Template `cloudformation/pipeline.yaml` khai báo CodeCommit, CodeBuild, CodePipeline và EventBridge. Khi có commit trên `master`, CodePipeline lấy source. CodeBuild chạy cfn-lint và dùng Taskcat để tạo rồi dọn stack thử nghiệm. Stage Deploy nhận `template.yaml` từ build artifact và tạo hoặc cập nhật stack `nt548-lab2-network`. Stack này tạo một bộ VPC và EC2 riêng cho Câu 2.

| Kiểm tra | Kết quả hoặc bằng chứng cần bổ sung |
| --- | --- |
| Cú pháp YAML | Đọc thành công template workload, pipeline, bootstrap và buildspec bằng trình phân tích hỗ trợ các thẻ CloudFormation. |
| cfn-lint, Taskcat, Source → Build → Deploy | Chưa chạy. Ghi commit CodeCommit, pipeline execution ID và log CodeBuild. |
| Stack workload và kết nối AWS | Chưa chạy. Ghi trạng thái stack, kiểm thử SSH qua bastion và đối chiếu IP outbound của private EC2 với `NatGatewayPublicIP`. |

## Câu 3 (4 điểm) – Jenkins, Docker, SonarQube và Kubernetes

Catalog cung cấp danh sách ba mặt hàng. Gateway gọi Catalog qua Service `catalog` và trả kết quả ở `/api/summary`. Jenkins build hai image theo commit, chạy unit test và thu coverage, đợi SonarQube Quality Gate, sau đó triển khai vào cluster kind và chạy smoke test.

| Kiểm tra | Kết quả hoặc bằng chứng cần bổ sung |
| --- | --- |
| `python -B -m unittest discover -s app/tests -v` | 7/7 pass. Bao gồm health check, route thiếu, kết quả tổng hợp, dữ liệu Catalog sai và Catalog không sẵn sàng. |
| Cú pháp mã nguồn | Đọc thành công 13 tệp YAML và phân tích cú pháp 6 tệp Python. |
| Deployment và Service | Selector, cổng `http` và health probe khớp. `kubectl set image --local` thay tag được ở cả hai Deployment. |
| HTTP Gateway → Catalog trong bộ nhớ | Handler trả HTTP 200 và `count=3`. Khi mô phỏng Catalog không truy cập được, Gateway trả HTTP 502. Kiểm thử TCP qua loopback bị chặn với `WinError 10013`. |
| Build Docker, SonarQube Quality Gate, rollout và smoke test trên kind | Chưa chạy. Phiên hiện tại chưa kết nối được Docker Engine Linux và WSL trả `E_ACCESSDENIED`. Ghi URL Jenkins build, kết quả Quality Gate, trạng thái Pod/Service và phản hồi API khi chạy demo thật. |

## Hoàn tất demo và nộp bài

1. Mở file của câu tương ứng để chuẩn bị và chạy: [Câu 1](guide/1_TERRAFORM-GITHUB-ACTIONS.md), [Câu 2](guide/2_CLOUDFORMATION-CODEPIPELINE.md) hoặc [Câu 3](guide/3_JENKINS-SONARQUBE-KUBERNETES.md).
2. Tại mỗi điểm dừng trong file, chụp ảnh theo mã, điền mục **Word**, gắn ảnh và log với commit đã chạy, rồi ghi kết quả dọn.
3. Chuyển nội dung sang báo cáo Word theo mẫu đề, điền thông tin nhóm, thời gian, phân công và tự đánh giá theo kết quả thực tế.
