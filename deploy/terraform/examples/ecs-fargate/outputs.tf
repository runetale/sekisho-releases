# Copyright (c) 2026 Runetale Inc & AUTHORS
# SPDX-License-Identifier: AGPL-3.0-only

output "compose_key_secret" {
  value = aws_secretsmanager_secret.compose_key.name
}

output "identity_secret" {
  value = aws_secretsmanager_secret.identity.name
}

output "log_group" {
  value = module.sekishod.log_group_name
}

output "security_group_id" {
  value = module.sekishod.security_group_id
}
