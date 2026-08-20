# ECS cluster (EC2 launch type)
resource "aws_ecs_cluster" "this" {
  name = var.cluster_name
}

# default VPC / subnets are used to keep this demo self-contained
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# ECS-optimized Amazon Linux 2023 AMI
data "aws_ami" "al2023_ecs" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-ecs-hvm-*-x86_64"]
  }
}

# ECS-optimized Windows Server 2019 AMI
data "aws_ami" "windows2019_ecs" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Windows_Server-2019-English-Full-ECS_Optimized-*"]
  }
}

# IAM role/instance profile allowing instances to register with the ECS cluster
data "aws_iam_policy_document" "ecs_instance_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ecs_instance" {
  name               = "${var.cluster_name}-ecs-instance-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_instance_assume_role.json
}

resource "aws_iam_role_policy_attachment" "ecs_instance" {
  role       = aws_iam_role.ecs_instance.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2ContainerServiceforEC2Role"
}

resource "aws_iam_instance_profile" "ecs_instance" {
  name = "${var.cluster_name}-ecs-instance-profile"
  role = aws_iam_role.ecs_instance.name
}

resource "aws_security_group" "ecs_instance" {
  name        = "${var.cluster_name}-ecs-instance-sg"
  description = "Security group for ${var.cluster_name} ECS container instances"
  vpc_id      = data.aws_vpc.default.id

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.cluster_name}-ecs-instance-sg"
  }
}

resource "aws_security_group_rule" "ssh" {
  count = length(var.admin_cidr_blocks) > 0 ? 1 : 0

  type              = "ingress"
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  cidr_blocks       = var.admin_cidr_blocks
  security_group_id = aws_security_group.ecs_instance.id
  description       = "SSH access to Linux instances"
}

resource "aws_security_group_rule" "rdp" {
  count = length(var.admin_cidr_blocks) > 0 ? 1 : 0

  type              = "ingress"
  from_port         = 3389
  to_port           = 3389
  protocol          = "tcp"
  cidr_blocks       = var.admin_cidr_blocks
  security_group_id = aws_security_group.ecs_instance.id
  description       = "RDP access to Windows instances"
}

locals {
  instance_names = keys(var.ec2_instances)

  linux_user_data = <<-EOT
    #!/bin/bash
    echo ECS_CLUSTER=${var.cluster_name} >> /etc/ecs/ecs.config
  EOT

  windows_user_data = <<-EOT
    <powershell>
    [Environment]::SetEnvironmentVariable("ECS_CLUSTER", "${var.cluster_name}", "Machine")
    Initialize-ECSAgent -Cluster '${var.cluster_name}' -EnableTaskIAMRole
    </powershell>
  EOT
}

resource "aws_instance" "ecs" {
  for_each = var.ec2_instances

  ami           = each.value.os == "windows" ? data.aws_ami.windows2019_ecs.id : data.aws_ami.al2023_ecs.id
  instance_type = each.value.instance_type
  subnet_id     = element(data.aws_subnets.default.ids, index(local.instance_names, each.key))
  key_name      = var.key_name

  iam_instance_profile        = aws_iam_instance_profile.ecs_instance.name
  vpc_security_group_ids      = [aws_security_group.ecs_instance.id]
  associate_public_ip_address = true

  user_data = each.value.os == "windows" ? local.windows_user_data : local.linux_user_data

  tags = {
    Name    = "${var.cluster_name}-${each.key}"
    Cluster = var.cluster_name
    OS      = each.value.os
  }
}
