
variable "aws_region" {
  type    = string
  default = "ap-southeast-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  type    = string
  default = "10.0.2.0/24"
}

variable "admin_ssh_cidr" {
  description = "Public IPv4 address of the demo operator in /32 form."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.admin_ssh_cidr)) && endswith(var.admin_ssh_cidr, "/32")
    error_message = "Provide one IPv4 address with a /32 mask."
  }
}

variable "key_name" {
  description = "Name of an existing EC2 key pair in the deployment region."
  type        = string
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}
