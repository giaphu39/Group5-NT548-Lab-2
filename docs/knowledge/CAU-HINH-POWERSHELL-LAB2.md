# Lưu và nạp cấu hình PowerShell cho LAB2

Khối đầu bước 0 của Câu 1 và Câu 2 vừa chứa các giá trị cấu hình, vừa chạy lệnh kiểm tra AWS. Cách hiện tại phù hợp khi làm demo một lần. Nếu thường xuyên mở terminal mới hoặc chạy lại cả hai câu, có thể gom các giá trị cố định vào một file `.psd1` và dùng chung một script `.ps1` để nạp cấu hình.

## Biến nào nên lưu?

| Giá trị | Nguồn | Cách dùng |
| --- | --- | --- |
| Profile, region, tên key pair | File cấu hình | Đọc lại mỗi khi mở PowerShell. |
| `$AccountId` | `aws sts get-caller-identity` | Kiểm tra danh tính AWS của phiên hiện tại rồi đối chiếu với Console. |
| `$SshCidr` | IP public hiện tại, thêm `/32` | Lấy khi chuẩn bị deploy, có thể đổi khi chuyển mạng. Ghi lại CIDR đã dùng lúc deploy để dọn Câu 1 nếu mở terminal mới. |
| `$Repo`, `$StateBucket`, `$RoleArn` | Git remote hoặc outputs của stack bootstrap | Lấy ở bước tương ứng của Câu 1. GitHub Actions nhận cấu hình qua repository variables. |

File cấu hình chứa **tên profile, region và tên key pair**. Phiên đăng nhập do AWS CLI quản lý. File khóa `.pem` nên nằm trong thư mục riêng như `$env:USERPROFILE\ssh-keys`, với quyền đọc của tài khoản Windows đang dùng.

## 1. Ví dụ file cấu hình

Nếu triển khai phương án này, đặt nội dung sau vào `ops/lab2-config.psd1`. File `.psd1` ở đây là bảng dữ liệu gồm các cặp tên và giá trị. Muốn đổi region hay key pair thì sửa giá trị tương ứng.

```powershell
@{
    AwsProfile = 'lab2-personal'
    Region     = 'us-east-1'
    KeyName    = 'nt548-lab2'
}
```

## 2. Ví dụ script nạp và kiểm tra

Đặt đoạn sau vào `ops/Initialize-Lab2Aws.ps1`. `$PSScriptRoot` là thư mục chứa script, nên script có thể tìm file cấu hình cạnh nó mà không cần ghi cứng đường dẫn ổ đĩa. Script kiểm tra phiên AWS và key pair trước khi nạp các biến mà guide đang dùng.

```powershell
$LabConfig = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot 'lab2-config.psd1') -ErrorAction Stop

$LabAccount = aws sts get-caller-identity --profile $LabConfig.AwsProfile --region $LabConfig.Region --query Account --output text --no-cli-pager
if ($LASTEXITCODE -ne 0 -or $LabAccount -notmatch '^\d{12}$') {
    throw 'Kiem tra phien AWS CLI cua profile trong file cau hinh.'
}

$LabKey = aws ec2 describe-key-pairs --profile $LabConfig.AwsProfile --region $LabConfig.Region --key-names $LabConfig.KeyName --query 'KeyPairs[0].KeyName' --output text --no-cli-pager
if ($LASTEXITCODE -ne 0 -or $LabKey -cne $LabConfig.KeyName) {
    throw 'Kiem tra key pair trong dung tai khoan va region.'
}

$LabPublicIp = (Invoke-RestMethod 'https://checkip.amazonaws.com' -ErrorAction Stop).Trim()

$env:AWS_PROFILE = $LabConfig.AwsProfile
$env:AWS_REGION = $LabConfig.Region
$env:AWS_PAGER = ''
$Region = $LabConfig.Region
$KeyName = $LabConfig.KeyName
$AccountId = $LabAccount
$SshCidr = "$LabPublicIp/32"

Write-Host "Account ID: $AccountId"
Write-Host "SSH CIDR: $SshCidr"
Write-Host "Key pair: $KeyName"
```

## 3. Cách gọi từ bước 0

Sau khi tạo hai file ví dụ, mở PowerShell tại thư mục `LAB2` và chạy:

```powershell
. .\ops\Initialize-Lab2Aws.ps1
```

Dấu chấm đầu tiên và dấu cách là cú pháp **dot-sourcing**. Nó chạy script trong phạm vi của cửa sổ hiện tại để các biến như `$AccountId`, `$Region` và `$SshCidr` dùng được ở các bước sau. Nếu gọi script bằng `&`, các biến PowerShell thông thường do script tạo nằm trong phạm vi riêng của script. Biến môi trường dạng `$env:AWS_PROFILE` có phạm vi tiến trình PowerShell.

Đối chiếu Account ID với AWS Console rồi sang bước tiếp theo trong guide của câu đang làm. File cấu hình vẫn nằm trên đĩa sau khi đóng PowerShell. Khi mở cửa sổ mới, chạy lại lệnh dot-source để nạp biến và kiểm tra phiên AWS. Guide hiện tại vẫn dùng khối lệnh dán trực tiếp ở bước 0. Hai file ở trên là ví dụ để áp dụng khi bạn muốn chuyển sang cách dùng chung cấu hình.
