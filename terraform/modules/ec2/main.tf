
data "aws_ssm_parameter" "amazon_linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "public" {
  # checkov:skip=CKV_AWS_88:The SSH bastion requires a public IPv4 address.
  # checkov:skip=CKV_AWS_126:Detailed monitoring is outside the scope of this short lab.
  # checkov:skip=CKV_AWS_135:EBS optimization follows the chosen instance type.
  # checkov:skip=CKV2_AWS_41:This lab uses SSH via the bastion and has no SSM management role.
  ami                         = nonsensitive(data.aws_ssm_parameter.amazon_linux.value)
  instance_type               = var.instance_type
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [var.public_sg_id]
  associate_public_ip_address = true
  key_name                    = var.key_name

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }

  tags = { Name = "Lab02-Public-EC2" }
}

resource "aws_instance" "private" {
  # checkov:skip=CKV_AWS_126:Detailed monitoring is outside the scope of this short lab.
  # checkov:skip=CKV_AWS_135:EBS optimization follows the chosen instance type.
  # checkov:skip=CKV2_AWS_41:This lab reaches the private instance via the SSH bastion.
  ami                         = nonsensitive(data.aws_ssm_parameter.amazon_linux.value)
  instance_type               = var.instance_type
  subnet_id                   = var.private_subnet_id
  vpc_security_group_ids      = [var.private_sg_id]
  associate_public_ip_address = false
  key_name                    = var.key_name

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }

  tags = { Name = "Lab02-Private-EC2" }
}
