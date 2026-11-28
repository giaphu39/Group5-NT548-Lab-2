# Câu 2 — Giải thích code CloudFormation và từng bước demo

**Bước 1 dựng bộ công cụ của pipeline trên AWS. Bước 2 gửi mã lên CodeCommit. Trong bước 3, Build dựng hạ tầng thử rồi Deploy dựng hạ tầng để bạn demo.** Cả hai lần dựng ở bước 3 đều diễn ra trên AWS, nhưng chúng thuộc hai stack khác nhau.

Ví dụ, khi bạn gõ `git push` trên máy Windows, Git gửi commit lên CodeCommit. Sau đó CodePipeline tự gọi CodeBuild và CloudFormation. Các dịch vụ này tiếp tục chạy trên AWS, còn bạn theo dõi kết quả trong Console. Các mục dưới đây đi theo [guide Câu 2](../guide/2_CLOUDFORMATION-CODEPIPELINE.md).

## 0. Chuẩn bị AWS, Git và CodeCommit helper

- **Ý nghĩa.** Chuẩn bị máy Windows để gọi đúng tài khoản AWS và gửi đúng commit lên CodeCommit.
- **Chạy ở đâu.** PowerShell, Git và Python chạy trên máy bạn. AWS CLI hỏi AWS để xác nhận Account ID và key pair đã có. Khối chuẩn bị lấy IP public hiện tại để tính CIDR SSH `/32`.
- **Xong bước này.** Cửa sổ hiện tại có các biến AWS và tìm thấy `git-remote-codecommit` trong `PATH`. Bạn xác định được SHA của `master`. Lệnh kiểm tra ở đây chỉ đọc thông tin AWS.

`python -m pip show git-remote-codecommit` kiểm tra gói Python đã cài. `Get-Command git-remote-codecommit` kiểm tra PowerShell có thể gọi chương trình từ `PATH` hay chưa. Nếu chỉ có kết quả từ pip, thêm thư mục Python Scripts vào `$env:Path` theo guide. Helper lấy thông tin xác thực từ AWS profile trong URL remote. Khi phiên hết hạn, dùng `aws login --profile lab2-signin --region $Region` rồi tiếp tục dùng `lab2-personal`.

## 1. Tạo stack pipeline

- **Ý nghĩa.** Dựng sẵn nơi chứa mã và các dịch vụ sẽ lấy mã, kiểm tra rồi triển khai.
- **Chạy ở đâu.** Bạn gõ `aws cloudformation deploy` trên PowerShell. AWS CloudFormation thực hiện việc tạo hoặc cập nhật tài nguyên theo [pipeline.yaml](../../cloudformation/pipeline.yaml).
- **Xong bước này.** AWS có stack `nt548-lab2-pipeline`, repo CodeCommit, CodeBuild, CodePipeline, bucket S3 artifact và các IAM role. Khi chạy lần đầu, VPC và EC2 để demo sẽ xuất hiện ở bước Deploy.

`BranchName=master` xác định nhánh CodeCommit dùng làm nguồn. `AdminSSHLocation` và `KeyName` được chuyển tiếp cho cả Taskcat và stage Deploy. Trong chế độ mặc định, stack cũng tạo quy tắc EventBridge để theo dõi thay đổi của nhánh.

| Stack | Khi nào xuất hiện? | Quản lý gì? |
| --- | --- | --- |
| `nt548-lab2-pipeline` | Sau bước 1 | Repo CodeCommit, CodeBuild, CodePipeline, bucket artifact và các role cùng quy tắc EventBridge trong chế độ mặc định. |
| `tCaT-nt548-lab2-…` | Trong stage Build | Stack mạng tạm do Taskcat tạo để thử template. Taskcat dọn stack này sau kiểm thử. |
| `nt548-lab2-network` | Khi stage Deploy chạy thành công | VPC, subnet, route, gateway, security group và hai EC2 dùng cho demo. |

Đọc Outputs để lấy `PipelineName` và `ArtifactBucketName`. Nếu đã thấy `DeployedStackName = nt548-lab2-network`, đó là **tên stack mà Deploy sẽ dùng**. Muốn xác nhận stack workload đã được tạo, mở mục **Stacks** và tìm chính stack đó với trạng thái `CREATE_COMPLETE` hoặc `UPDATE_COMPLETE`.

## 2. Push lên CodeCommit và xác nhận Source

- **Ý nghĩa.** Đưa bản mã đã commit lên AWS để pipeline có đầu vào và bạn biết chính xác nó đang kiểm tra bản nào.
- **Chạy ở đâu.** Git và helper chạy ở máy Windows. AWS CodeCommit nhận commit. EventBridge trên AWS phát hiện thay đổi nhánh và khởi chạy CodePipeline theo cấu hình mặc định.
- **Xong bước này.** CodeCommit có commit trên `master` và bạn có thể đối chiếu SHA với **Source revision** của execution. Lượt chạy có thể đã chuyển sang Build trong lúc bạn chụp C2-01.

URL `codecommit::<region>://<profile>@nt548-lab2` bảo Git dùng helper và AWS profile để gửi commit. Tùy chọn `-c $CodeCommitGitConfig` bỏ qua Git Credential Manager cho riêng host CodeCommit trong lượt gọi đó. CodePipeline sẽ đọc bản đã commit mà `master` trỏ tới, vì vậy các thay đổi còn nằm trong working tree cần được commit trước khi push.

Nếu chưa có execution cho commit đó, guide dùng **Release change** để khởi chạy. Nếu PowerShell in lỗi ghi kho lưu trữ `0x6c6` rồi hiện `master -> master`, có thể dùng `ls-remote` trong guide để xác nhận SHA trên remote.

## 3. Đọc CodeBuild, Taskcat và Deploy

- **Ý nghĩa.** Cho template qua kiểm tra mã và thử triển khai trước khi dựng hạ tầng dùng để demo.
- **Chạy ở đâu.** Ba stage chạy trên AWS. Bạn dùng Console để theo dõi, lấy log và chụp ảnh, hoặc dùng AWS CLI trên máy để đọc trạng thái.
- **Xong bước này.** Nếu cả ba stage thành công, stack `nt548-lab2-network` có VPC và hai EC2 dùng để demo. Stack Taskcat là tài nguyên thử và thường đã được dọn khi Build kết thúc.

| Chặng | Code chạy ở đâu? | Tác động trên AWS |
| --- | --- | --- |
| **Source** | Action CodeCommit trong CodePipeline lấy commit. | Đóng gói mã thành artifact `SourceCode` trên S3 và chuyển cho Build. |
| **Build — cfn-lint** | CodeBuild cài và chạy cfn-lint theo [buildspec.yml](../../cloudformation/buildspec.yml). | Đọc ba template để kiểm tra cấu trúc và thuộc tính. Nếu lint lỗi, Build dừng ở đây trước khi tạo stack thử. |
| **Build — Taskcat** | CodeBuild chạy `taskcat test run`. Taskcat gọi CloudFormation. | AWS dựng một stack mạng thử thật. Taskcat kiểm tra rồi dọn stack thử. Khi Build đạt, CodeBuild bàn giao artifact `ValidatedTemplate` có file `template.yaml`. |
| **Deploy** | Action CloudFormation đọc file `ValidatedTemplate::template.yaml`. | Dùng `CREATE_UPDATE` để tạo hoặc cập nhật stack `nt548-lab2-network` với CIDR SSH và key pair đã chọn. Stack này được giữ lại để thử SSH/NAT. |

[prepare_taskcat.py](../../cloudformation/prepare_taskcat.py) chạy trong CodeBuild, chép [template workload](../../cloudformation/template.yaml) vào thư mục tạm và sinh `.taskcat.yml`. File này nêu region, CIDR, tên key pair và bucket để Taskcat dùng. Số build giúp phân biệt tên các stack thử. Khi Build lỗi, xem **Build logs** của đúng SHA và đọc dòng lỗi ngay sau lệnh đang chạy. Khi Build và Deploy xanh, ảnh log kiểm thử và ảnh ba stage là hai bằng chứng chính.

Ba lỗi đã gặp giúp xác định cần sửa ở đâu khi Build thất bại.

| Dấu hiệu | Cần đọc hoặc cập nhật ở đâu? |
| --- | --- |
| `E3703` hoặc `W1030` ở tham số role | Các giá trị mặc định và nhánh `RoleMode` trong template pipeline. Bản sửa dùng giá trị mặc định đúng dạng ARN cho chế độ `create`. Chế độ `existing` yêu cầu ARN thật. |
| Taskcat báo thiếu `pkg_resources` | Môi trường Python của Taskcat trong buildspec. Bản sửa cài `setuptools<82` cùng Taskcat `0.9.58`. CodeBuild lấy buildspec mới từ commit mới. |
| Taskcat bị từ chối `cloudformation:DescribeStacks` | Policy của role CodeBuild. Bản sửa cấp quyền đọc thông tin stack theo region. **Chạy lại bước 1 để cập nhật role trên AWS**, sau đó mới chạy lại pipeline. |

Trong `template.yaml`, **Parameters** nhận cấu hình đầu vào, **Resources** khai báo hạ tầng và **Outputs** trả giá trị đã triển khai. Ví dụ, `!Ref VPC` truyền ID VPC vào subnet, `!GetAtt PublicEC2Instance.PublicIp` lấy IP public, và `DependsOn` đợi route cùng liên kết subnet sẵn sàng trước khi tạo EC2. Public subnet đi Internet qua Internet Gateway, private subnet đi qua NAT Gateway. Bastion nhận SSH từ CIDR quản trị và EC2 private nhận SSH từ security group của bastion.

## 4. Thử SSH và NAT

- **Ý nghĩa.** Chứng minh stack đã triển khai dùng được. Bạn vào được bastion, vào được EC2 private qua bastion và thấy EC2 private đi Internet qua NAT Gateway.
- **Chạy ở đâu.** PowerShell đọc CloudFormation Outputs và tạo file cấu hình SSH trên Windows. OpenSSH kết nối vào hai EC2. `hostname` chạy trên mỗi máy từ xa, còn `curl` chạy bên trong EC2 private.
- **Xong bước này.** Hạ tầng vẫn là stack `nt548-lab2-network` đã dựng. C2-05 ghi lại hai hostname và IP outbound trùng IP public của NAT Gateway.

`PublicEC2PublicIP` và `PrivateEC2PrivateIP` được đưa vào file SSH tạm làm địa chỉ kết nối. `ProxyJump lab2-bastion` chỉ định đường vào máy private. `NatGatewayPublicIP` là giá trị để so với IP từ `curl`. File `.pem` ở máy bạn phục vụ cả hai kết nối.

## 5. Dọn AWS

- **Ý nghĩa.** Thu hồi hạ tầng và công cụ của Câu 2 sau khi lưu ảnh, SHA và execution ID.
- **Chạy ở đâu.** [cleanup-aws.ps1](../../ops/cleanup-aws.ps1) chạy trong PowerShell. Lượt xem trước chỉ hỏi AWS về những tài nguyên sẽ dọn. Lượt có `-Apply` gửi các yêu cầu xóa đến AWS sau khi pipeline kết thúc.
- **Xong bước này.** Script dọn stack Taskcat còn sót, stack workload, stack pipeline, bucket artifact và log group CodeBuild. Repo CodeCommit của bài cũng được dọn khi stack pipeline bị xóa. Kiểm tra lại AWS Console theo đúng region và lưu ảnh C2-06.

Lưu log Build và ảnh pipeline trước khi dọn, vì S3 artifact và CloudWatch log phục vụ buổi demo sẽ bị xóa.

**Tự kiểm tra.** Vì sao push bản sửa buildspec có thể đổi cách Build chạy ngay, còn sửa IAM role đòi hỏi cập nhật stack ở bước 1? Buildspec được đọc từ commit. Quyền thực tế của CodeBuild nằm trong role đã triển khai trên AWS.
