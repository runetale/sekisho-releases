# Copyright (c) 2026 Runetale Inc & AUTHORS
# SPDX-License-Identifier: AGPL-3.0-only

output "security_group_id" {
  description = "The task's security group: let it into the targets' security groups (Postgres 5432, SSH 22)."
  value       = aws_security_group.task.id
}

output "cluster_arn" {
  value = local.cluster_arn
}

output "service_name" {
  value = aws_ecs_service.this.name
}

output "log_group_name" {
  description = "The node's log, where it prints its recipient on first start."
  value       = aws_cloudwatch_log_group.this.name
}

output "task_role_arn" {
  value = aws_iam_role.task.arn
}
