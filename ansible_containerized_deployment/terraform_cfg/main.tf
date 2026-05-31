locals {
  ansible_bootstrap = <<-EOF
    #!/bin/bash
    sudo dnf update -y
    sudo dnf install ansible-core -y

    # Set up the SSH directory
    mkdir -p /home/ec2-user/.ssh

    cat << 'EKEY' > /home/ec2-user/.ssh/id_rsa
    ${trimspace(file("${path.module}/private_key"))}
    EKEY

    # Set strict mandatory Linux file permissions for the private key
    chmod 400 /home/ec2-user/.ssh/id_rsa
    chown -R ec2-user:ec2-user /home/ec2-user/.ssh
  EOF
}


resource "aws_instance" "server" {
  count                  = 2
  ami                    = var.ami
  instance_type          = var.instance_type
  key_name               = aws_key_pair.web_server.key_name
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  user_data              = count.index == 0 ? local.ansible_bootstrap : null

  tags = {
    Name = count.index == 0 ? "Ansible-Controller" : "Managed-Node"
  }
}

resource "aws_key_pair" "web_server" {
  key_name   = "ssh_key"
  public_key = file("${path.module}/public_key.pub")
}

# 1. Fetch your region's default VPC dynamically
data "aws_vpc" "default" {
  default = true
}

resource "aws_security_group" "web_sg" {
  name        = var.security_group_name
  description = "Security group for public web servers"
  vpc_id      = data.aws_vpc.default.id # <-- Clean, explicit reference
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_http_https" {
  security_group_id = aws_security_group.web_sg.id
  for_each          = toset(var.ports)

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = each.value
  ip_protocol = "tcp"
  to_port     = each.value
}

resource "aws_vpc_security_group_egress_rule" "Allow_all_traffic" {
  security_group_id = aws_security_group.web_sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1" # semantically equivalent to all ports
}

output "security_group_id" {
  value = aws_security_group.web_sg.id
}