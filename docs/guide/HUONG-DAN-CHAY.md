# Hướng dẫn chạy và làm báo cáo NT548 Lab 2

Chọn file của câu bạn đang làm. Mỗi file có lệnh khởi chạy, điểm dừng, ảnh cần chụp, chú thích và khung nội dung Word.

- [Câu 1 · Terraform, GitHub Actions và Checkov](1_TERRAFORM-GITHUB-ACTIONS.md)
- [Câu 2 · CloudFormation, CodeCommit và CodePipeline](2_CLOUDFORMATION-CODEPIPELINE.md)
- [Câu 3 · Jenkins, SonarQube và Kubernetes local](3_JENKINS-SONARQUBE-KUBERNETES.md)

## 0. Chuẩn bị một lần

[Chuẩn bị AWS và repo GitHub](1_TERRAFORM-GITHUB-ACTIONS.md#0-chuẩn-bị-aws-và-repo-github).

### 1.2. Tạo GitHub variables rồi chạy `plan`

[Tạo variables và chạy plan](1_TERRAFORM-GITHUB-ACTIONS.md#1-dựng-bootstrap-và-điền-github-variables).

### 2.1. Tạo pipeline và lấy tên

[Tạo pipeline và lấy tên](2_CLOUDFORMATION-CODEPIPELINE.md#1-tạo-stack-pipeline-và-lấy-tên).

### 2.2. Push mã nguồn và theo dõi execution

[Push mã và xác nhận Source](2_CLOUDFORMATION-CODEPIPELINE.md#2-push-mã-và-xác-nhận-source).

## 3. Câu 3 · Jenkins, SonarQube và Kubernetes local

[Chuẩn bị Linux và chạy Câu 3](3_JENKINS-SONARQUBE-KUBERNETES.md).

### 4.1. Dọn Câu 1

[Dọn AWS Câu 1](1_TERRAFORM-GITHUB-ACTIONS.md#5-dọn-aws-và-hoàn-tất-phần-câu-1).

### 4.2. Dọn Câu 2

[Dọn AWS Câu 2](2_CLOUDFORMATION-CODEPIPELINE.md#5-dọn-aws-và-hoàn-tất-phần-câu-2).

### 4.3. Dọn Câu 3

[Dừng môi trường local](3_JENKINS-SONARQUBE-KUBERNETES.md#5-dừng-local-và-hoàn-tất-phần-câu-3).
