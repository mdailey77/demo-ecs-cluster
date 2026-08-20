variable "aws_region" {
  type        = string
  default     = "us-east-2"
  description = "The AWS region where the resources will be deployed."
}

variable "aws_profile" {
  description = "AWS SSO profile to use"
  type        = string
}

variable "cluster_name" {
  type        = string
  default     = "demo-ecs-cluster"
  description = "The name of the ECS (EC2 launch type) cluster."
}

variable "key_name" {
  type        = string
  default     = null
  description = "Optional EC2 key pair name to associate with the instances for SSH (Linux) / RDP (Windows) access."
}

variable "admin_cidr_blocks" {
  type        = list(string)
  default     = []
  description = "CIDR blocks allowed to reach the instances over SSH (22, Linux) and RDP (3389, Windows). Leave empty to disable remote administrative access."
}

variable "ec2_instances" {
  type = map(object({
    os            = string # "linux" or "windows"
    instance_type = string
  }))
  description = "Map of ECS container instances to create, keyed by instance name. `os` must be `linux` or `windows`."

  default = {
    "linux-1"   = { os = "linux", instance_type = "t3.micro" }
    "linux-2"   = { os = "linux", instance_type = "t3.small" }
    "linux-3"   = { os = "linux", instance_type = "t3.medium" }
    "linux-4"   = { os = "linux", instance_type = "t3.large" }
    "linux-5"   = { os = "linux", instance_type = "t3.xlarge" }
    "windows-1" = { os = "windows", instance_type = "t3.large" }
    "windows-2" = { os = "windows", instance_type = "t3.xlarge" }
  }

  validation {
    condition     = length([for k, v in var.ec2_instances : v if v.os == "linux"]) == 5 && length([for k, v in var.ec2_instances : v if v.os == "windows"]) == 2
    error_message = "ec2_instances must contain exactly 5 instances with os = \"linux\" and 2 instances with os = \"windows\"."
  }
}
