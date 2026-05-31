variable "instance_type" {
  type        = string
  description = "EC2 instance type for the web server"
  default     = "t2.micro"
}

variable "ami" {
  type        = string
  description = "AMI ID to create an EC2 instance for web server"
}

variable "security_group_name" {
  type        = string
  description = "Security group name"
}

variable "ports" {
  type        = list(string)
  description = "Ports used for security group ingress and egress rules"
}