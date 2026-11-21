# Kiểm tra AWS cá nhân trước khi chạy Lab 2

**Bắt đầu tại đây.** Câu 1 và Câu 2 dùng cùng tài khoản AWS cá nhân và region `us-east-1`. Phần này chuẩn bị quyền truy cập và khóa SSH. Sau khi chuẩn bị xong, mở [file Câu 1](1_TERRAFORM-GITHUB-ACTIONS.md) hoặc [file Câu 2](2_CLOUDFORMATION-CODEPIPELINE.md) tùy câu bạn làm trước.

## 1. Mở AWS Console và xác định tài khoản

**Thông tin cần có** — Tài khoản AWS cá nhân và region dùng cho lab.

**Lấy ở đâu** — Đăng nhập AWS Console; Account ID ở menu tài khoản góc trên bên phải, region ở bộ chọn trên thanh điều hướng.

1. Vào [AWS Management Console](https://console.aws.amazon.com/) bằng tài khoản AWS cá nhân của bạn. Nếu dùng IAM user, chọn **IAM user** và nhập Account ID hoặc alias, username và mật khẩu. Nếu đã có AWS access portal của IAM Identity Center, mở portal đó và chọn tài khoản AWS cá nhân.
2. Bấm tên tài khoản ở góc trên bên phải. Ghi **Account ID** gồm 12 chữ số để lát nữa đối chiếu với PowerShell.
3. Bấm bộ chọn region ở thanh trên cùng, chọn **US East (N. Virginia)**. Mã của region này là `us-east-1`. Dùng region này trong các màn hình EC2, CloudFormation, CodeCommit, CodeBuild và CodePipeline của bài.

## 2. Đăng nhập AWS CLI trên Windows

**Thông tin cần có** — AWS CLI v2, tên profile `lab2-personal` và một phương thức đăng nhập.

**Lấy ở đâu** — Tải CLI từ AWS theo hướng dẫn bên dưới. Tên profile do bạn đặt trên máy. Nếu đang dùng email root, lấy Account ID ở mục 1 rồi làm mục 2.2 để tạo IAM user và đăng nhập bằng trình duyệt.

**Cài AWS CLI v2.** Tải [AWSCLIV2-User.msi cho Windows 64-bit](https://awscli.amazonaws.com/AWSCLIV2-User.msi), mở file đã tải và làm theo trình cài đặt. Bản này cài cho tài khoản Windows hiện tại và có thể cài bằng quyền người dùng thường. Sau khi cài, đóng rồi mở lại PowerShell. Nếu dùng VS Code, đóng hẳn VS Code, mở lại rồi chọn **Terminal → New Terminal** và dùng **PowerShell**. Chạy `aws --version` và kiểm tra kết quả bắt đầu bằng `aws-cli/2`. [Hướng dẫn cài AWS CLI của AWS](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)

**AWS Toolkit trong VS Code là tùy chọn.** Mở **Extensions** (`Ctrl+Shift+X`), tìm **AWS Toolkit** của **Amazon Web Services** rồi bấm **Install** nếu muốn xem tài nguyên trong **AWS Explorer**. Toolkit có thể dùng profile AWS đã cấu hình. Các lệnh `aws sts`, `aws cloudformation` và script dọn của bài vẫn gọi AWS CLI, kể cả khi chạy trong terminal VS Code. [Cài AWS Toolkit](https://docs.aws.amazon.com/toolkit-for-vscode/latest/userguide/setup-toolkit.html) · [Kết nối Toolkit với AWS](https://docs.aws.amazon.com/toolkit-for-vscode/latest/userguide/connect.html)

Dùng các lệnh sau để kiểm tra các công cụ của lab. Nếu máy thiếu `gh` hoặc bạn muốn xem dung lượng và cách cài các công cụ còn lại, mở [hướng dẫn cài công cụ](HUONG-DAN-CAI-CONG-CU.md). Terraform từ 1.10 được dùng khi dọn Câu 1. Python 3 dùng để cài cầu nối CodeCommit ở Câu 2.

~~~powershell
aws --version
git --version
gh --version
terraform version
ssh -V
python --version
~~~

### 2.1. Root, IAM user và profile khác nhau thế nào?

**Thông tin cần có** — Account ID và loại danh tính bạn đã đăng nhập.

**Lấy ở đâu** — AWS Console, ở menu tài khoản phía trên. Chế độ Root user hoặc IAM user được chọn lúc đăng nhập.

| Tên | Hiểu theo tình huống của bài |
| --- | --- |
| **Root user** | Nếu ở màn hình đăng nhập bạn chọn **Root user** và dùng email đã mở tài khoản AWS, bạn đang dùng danh tính gốc có toàn quyền trong tài khoản. Dùng root vào Console để chuẩn bị người dùng cho lab. |
| **IAM user** | Danh tính riêng bên trong cùng tài khoản AWS. Ví dụ `lab2-operator` là tên người dùng bạn tạo để chạy bài. Quyền của user này do policy cấp. Root và IAM user vẫn có cùng **Account ID**. |
| **Profile AWS CLI** | Tên một bộ cấu hình lưu trên Windows để lệnh `aws` biết dùng danh tính nào và region mặc định nào. `lab2-personal` là tên do bài quy ước. Ví dụ, `--profile lab2-personal` yêu cầu CLI chọn bộ cấu hình đó. |
| **Thông tin đăng nhập tạm thời** | AWS cấp khi bạn xác thực qua trình duyệt. CLI và công cụ của bài dùng phiên này để gọi AWS. Khi hết phiên thì đăng nhập lại. |

AWS khuyến nghị dùng thông tin đăng nhập tạm thời và giữ root cho các việc quản trị cần thiết. [Khuyến nghị dành cho root user](https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html) · [Cấu hình profile của AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html)

Nếu đã cấu hình `lab2-personal` và dùng được, chạy thẳng lệnh STS ở mục 3. Nếu hiện chỉ có email root, làm theo mục 2.2. Nếu đã có AWS access portal hoặc IAM user với access key dùng cho lab, có thể dùng mục 2.3.

### 2.2. Nếu hiện chỉ có email root

**Thông tin cần có** — Account ID, tên IAM user dự định tạo và quyền cấp cho user đó.

**Lấy ở đâu** — Account ID ở mục 1. Tên user và quyền được thiết lập trong IAM theo các bước dưới.

**A. Tạo IAM user trong Console.** Nếu đã nhìn thấy màn **Specify user details** giống ảnh, bạn đang ở bước 1. Tiếp tục ngay tại đó. Nếu đã rời màn hình, mở lại **IAM → Users → Create user** bằng phiên root.

#### Màn 1. Specify user details

| Ô trên màn hình | Chọn hoặc điền |
| --- | --- |
| **User name** | Giữ `lab2-operator`, như ảnh. |
| **Provide user access to the AWS Management Console** | Giữ dấu tích. Đây là quyền được đăng nhập Console bằng mật khẩu. |
| **I want to create an IAM user** | Chọn nếu AWS hiện lựa chọn này. Ảnh hiện tại đã ở phần đặt mật khẩu, nên tiếp tục từ dòng bên dưới. |
| **Console password** | Giữ **Autogenerated password**. AWS sẽ hiển thị mật khẩu tạm ở màn 4. |
| **Show password** | Để trống. Mục này đi với lựa chọn **Custom password**. |
| **Users must create a new password at next sign-in – Recommended** | **Tích vào**. Trong ảnh ô này đang để trống. Sau khi đăng nhập lần đầu bằng mật khẩu tạm, bạn sẽ đặt mật khẩu mới của `lab2-operator`. |

Bấm **Next** ở góc dưới bên phải. Khung thông tin màu xanh nói về access key là thông tin tham khảo. Luồng của bài sẽ đăng nhập CLI qua trình duyệt bằng IAM user vừa tạo. [Các lựa chọn khi tạo IAM user](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_users_create.html)

#### Màn 2. Set permissions

1. Ở **Permissions options**, chọn **Attach policies directly**.
2. Trong bảng **Permissions policies**, gõ chính xác `AdministratorAccess` vào ô tìm kiếm.
3. **Nếu đây là tài khoản cá nhân dành riêng cho thực hành**, tích ô bên trái của đúng dòng **AdministratorAccess**, loại **AWS managed**. Policy này có quyền quản trị rộng trên tài khoản, bao gồm các thao tác dựng và dọn tài nguyên của bài. Nếu tài khoản chứa tài nguyên dùng chung, đến màn này hãy chọn policy có phạm vi phù hợp do người quản lý cấp. Với policy giới hạn, luồng `aws login` còn cần quyền đăng nhập qua trình duyệt, ví dụ từ `SignInLocalDevelopmentAccess`.
4. Bấm **Next** ở góc dưới bên phải. [Phạm vi của AdministratorAccess](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_job-functions.html) · [Quyền đăng nhập CLI qua trình duyệt](https://docs.aws.amazon.com/aws-managed-policy/latest/reference/SignInLocalDevelopmentAccess.html)

#### Màn 3. Review and create

1. Ở **User details**, kiểm tra username là **`lab2-operator`**, Console access đã bật và phương thức mật khẩu đúng như đã chọn.
2. Ở **Permissions summary**, kiểm tra policy đã chọn ở màn 2 xuất hiện. Nếu bạn chọn đổi mật khẩu ở lần đăng nhập đầu, AWS có thể liệt kê thêm policy `IAMUserChangePassword`.
3. Phần **Tags** có thể để trống. Khi các thông tin đúng, bấm **Create user**. [Các bước tạo và xem lại IAM user](https://docs.aws.amazon.com/ivs/latest/LowLatencyUserGuide/getting-started-iam-permissions.html)

#### Màn 4. Retrieve password

1. Sao chép **Console sign-in URL** để mở trang đăng nhập IAM của đúng tài khoản. Ghi lại username **`lab2-operator`** và lấy mật khẩu tạm bằng nút **Show** hoặc nút sao chép nếu AWS hiển thị.
2. Giữ màn hình mật khẩu tạm mở cho tới khi đăng nhập lần đầu thành công. Mở URL vừa sao chép trong **cửa sổ riêng tư** hoặc một profile trình duyệt khác. Nếu được hỏi Account ID, nhập **12 chữ số** đã ghi ở mục 1. Nhập username `lab2-operator` và mật khẩu tạm. Khi được yêu cầu, đặt mật khẩu mới và hoàn tất MFA nếu AWS hiện bước đó.
3. Khi vào được AWS Console, bấm menu tài khoản ở góc trên bên phải và kiểm tra đang là **`lab2-operator`** trong đúng Account ID. Lưu mật khẩu mới trong trình quản lý mật khẩu. Giữ mật khẩu tạm và mật khẩu mới ngoài ảnh báo cáo, repo và chat.
4. Quay lại cửa sổ đang tạo user và bấm **Return to users list**. Giữ sẵn phiên Console của `lab2-operator` để qua bước **B**. [Màn hình Retrieve password](https://docs.aws.amazon.com/ivs/latest/LowLatencyUserGuide/getting-started-iam-permissions.html) · [Đăng nhập Console bằng IAM user](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_users_sign-in.html)

**B. Đăng nhập AWS CLI bằng IAM user vừa tạo.** Với AWS CLI v2.32.0 trở lên, mở PowerShell và chạy:

~~~powershell
aws login --profile lab2-signin --region us-east-1
~~~

Khi trình duyệt mở, chọn phiên **IAM user `lab2-operator`** của đúng Account ID, hoặc đăng nhập bằng mật khẩu mới của user này. Nếu tab đang mở phiên root, dùng tùy chọn đăng nhập bằng tài khoản khác hoặc mở URL mà lệnh CLI in ra trong cửa sổ riêng tư đã dùng ở màn 4. Chỉ xác nhận khi thấy đúng IAM user. Sau khi CLI báo thành công, kiểm tra:

~~~powershell
aws sts get-caller-identity --profile lab2-signin
~~~

Cần thấy `Account` đúng như Console và `Arn` chứa `:user/lab2-operator`. Nếu ARN kết thúc bằng `:root`, chạy `aws logout --profile lab2-signin` rồi đăng nhập lại bằng IAM user. [Cách dùng aws login](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html)

**C. Tạo profile mà toàn bộ guide dùng.** `lab2-signin` giữ phiên đăng nhập. `lab2-personal` trỏ tới phiên đó để cả AWS CLI, Terraform và cầu nối CodeCommit có thể dùng thông tin đăng nhập tạm thời từ CLI. Chạy đoạn dưới khi `lab2-personal` là profile mới:

~~~powershell
aws configure set region us-east-1 --profile lab2-personal
aws configure set output json --profile lab2-personal
aws configure set credential_process "aws configure export-credentials --profile lab2-signin --format process" --profile lab2-personal
aws sts get-caller-identity --profile lab2-personal
~~~

Dòng `aws configure set credential_process ...` lưu cách lấy thông tin xác thực. CLI và các công cụ sẽ tự gọi câu lệnh bên trong khi cần phiên đăng nhập. Lệnh STS cuối phải trả cùng `Account` và `Arn` như ở bước B. Khi hết phiên, chạy lại `aws login --profile lab2-signin --region us-east-1`, sau đó dùng tiếp `lab2-personal` như cũ. [Chia sẻ phiên đăng nhập với Terraform và các công cụ qua credential_process](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html)

### 2.3. Nếu đã có phương thức đăng nhập khác

**Thông tin cần có** — Thông tin SSO hoặc access key của IAM user đã được cấp quyền.

**Lấy ở đâu** — URL và region từ IAM Identity Center đã cấu hình. Với IAM user, dùng cặp khóa đã cấp và nhập trực tiếp trong PowerShell.

- **Đã có IAM Identity Center.** Chạy `aws configure sso --profile lab2-personal`. Điền session name, URL của AWS access portal và region nơi Identity Center đã được bật. Khi trình duyệt mở, đăng nhập và chọn đúng AWS Account ID và role của lab. Dùng `us-east-1` cho **default client Region**. Khi hết phiên chạy `aws sso login --profile lab2-personal`. [Cấu hình SSO cho AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)
- **Đã có access key của IAM user được cấp quyền làm lab.** Chạy `aws configure --profile lab2-personal`, nhập Access Key ID, Secret Access Key, region `us-east-1` và output `json` vào lời nhắc tại máy. Giữ thông tin xác thực trong cấu hình cục bộ. [Cấu hình CLI bằng IAM user](https://docs.aws.amazon.com/cli/latest/userguide/cli-authentication-user.html)

Sang **mục 3** để kiểm tra profile. GitHub Actions của Câu 1 sẽ dùng OIDC riêng ở lúc triển khai. Khi đến bước tạo GitHub repository variables, dùng các output và biến ghi trong hướng dẫn chạy.

## 3. Kiểm tra CLI đang trỏ đúng tài khoản

**Thông tin cần có** — Profile `lab2-personal`, region `us-east-1` và Account ID để đối chiếu.

**Lấy ở đâu** — Profile từ mục 2. Account ID và region từ AWS Console ở mục 1.

**Chạy nguyên khối dưới trong cùng cửa sổ PowerShell**, kể cả khi lệnh STS ở mục 2 đã thành công. Dòng đầu khai báo `$AwsArgs`. Khi gặp `@AwsArgs`, PowerShell truyền profile và region trong biến đó cho từng lệnh. Mỗi cửa sổ PowerShell mới cần chạy lại dòng khai báo. Nếu gặp `NoRegion` sau khi chạy riêng ba lệnh cuối, chạy lại nguyên khối này.

~~~powershell
$AwsArgs = @('--profile', 'lab2-personal', '--region', 'us-east-1', '--no-cli-pager')
aws sts get-caller-identity @AwsArgs
aws codecommit list-repositories @AwsArgs --max-items 1 --query 'length(repositories)' --output text
aws codebuild list-projects @AwsArgs --max-items 1 --query 'length(projects)' --output text
aws codepipeline list-pipelines @AwsArgs --max-items 1 --query 'length(pipelines)' --output text
~~~

Đọc trường `Account` và so với Account ID ở AWS Console. Đọc `Arn` để nhận ra IAM user hoặc role đang dùng. Chỉ sang bước tạo key pair khi tài khoản khớp.

Kết quả `0` là có thể đọc danh sách và danh sách đang trống. Nếu gặp `AccessDenied`, ghi lại tên dịch vụ và kiểm tra quyền của identity trong `Arn`. Việc liệt kê chỉ xác nhận quyền đọc. Câu 1 cần quyền dựng CloudFormation, S3 state và IAM OIDC. Câu 2 cần quyền tạo pipeline, role và hạ tầng theo template. Lỗi lúc triển khai xem ở **CloudFormation → Stacks → chọn stack → Events**.

## 4. Tạo khóa SSH và đặt cảnh báo chi phí

**Thông tin cần có** — Region, tên key pair, đường dẫn `.pem` và email nhận cảnh báo.

**Lấy ở đâu** — Region từ mục 1. Tên key pair xem tại **EC2 → Key Pairs**, file `.pem` nằm ở thư mục bạn lưu sau khi tải. Email dùng khi tạo budget.

1. Trên AWS Console, kiểm tra region **N. Virginia**. Tìm **EC2**, vào **Network & Security → Key Pairs → Create key pair**. Nhập **nt548-lab2**, chọn **RSA**, định dạng **.pem**, rồi bấm **Create key pair**. Trình duyệt tải khóa về. Chuyển file ra ngoài repo, ví dụ `%USERPROFILE%\ssh-keys\nt548-lab2.pem`. Nếu đã có key pair trong region này và vẫn giữ file `.pem` tương ứng, có thể dùng lại. [Tạo key pair cho EC2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/create-key-pairs.html)
2. Mở **Billing and Cost Management → Budgets → Create budget**. Chọn **Cost budget**, đặt ngân sách tháng phù hợp, ví dụ **1 USD** cho tài khoản dùng riêng làm lab, rồi thêm cảnh báo theo chi phí thực tế và email nhận. Cảnh báo có thể đến trễ. Sau mỗi câu AWS, dọn tài nguyên ngay sau khi đã lưu ảnh và log. [Cách AWS Budgets cập nhật và gửi cảnh báo](https://docs.aws.amazon.com/cost-management/latest/userguide/bcm-lite-view-budget.html)

| Giá trị cần mang sang hướng dẫn chạy | Lấy ở đâu |
| --- | --- |
| Profile `lab2-personal`, Account ID và region `us-east-1` | Cấu hình CLI, kết quả STS và bộ chọn region ở Console |
| Tên key pair `nt548-lab2` | Cột **Name** ở EC2 → Key Pairs. Nếu dùng key sẵn có, ghi tên thực tế |
| Đường dẫn file `.pem` | Thư mục Windows bạn đã chuyển file vào |
| `OWNER/REPO` | Lấy từ URL GitHub ở mục 0 của hướng dẫn chạy sau khi tạo repo |
| IP của mạng đang dùng, role ARN và tên bucket | Hướng dẫn chạy có lệnh lấy IP và tạo stack để trả hai output còn lại |

**Dừng ở đây** khi CLI trả đúng Account ID và bạn có tên key pair cùng file `.pem`. Mở [file Câu 1](1_TERRAFORM-GITHUB-ACTIONS.md) hoặc [file Câu 2](2_CLOUDFORMATION-CODEPIPELINE.md) cùng [bản nháp báo cáo](../BAO-CAO-LAB2.md).
