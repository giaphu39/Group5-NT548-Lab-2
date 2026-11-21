
output "vpc_id" {
  value = module.vpc.vpc_id
}

output "nat_public_ip" {
  value = module.vpc.nat_public_ip
}

output "public_ec2_ip" {
  value = module.ec2.public_ip
}

output "private_ec2_ip" {
  value = module.ec2.private_ip
}
