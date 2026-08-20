output "cluster_name" {
  value       = aws_ecs_cluster.this.name
  description = "Name of the ECS cluster"
}

output "cluster_arn" {
  value       = aws_ecs_cluster.this.arn
  description = "ARN of the ECS cluster"
}

output "instances" {
  description = "Details of each EC2 container instance"
  value = {
    for name, inst in aws_instance.ecs : name => {
      instance_id   = inst.id
      instance_type = inst.instance_type
      os            = var.ec2_instances[name].os
      public_ip     = inst.public_ip
      private_ip    = inst.private_ip
    }
  }
}
