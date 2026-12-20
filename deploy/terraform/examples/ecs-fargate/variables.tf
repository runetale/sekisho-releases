# Copyright (c) 2026 Runetale Inc & AUTHORS
# SPDX-License-Identifier: AGPL-3.0-only

variable "region" {
  type    = string
  default = "ap-northeast-1"
}

variable "vpc_id" {
  description = "The VPC the database is in."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets with a NAT gateway."
  type        = list(string)
}

variable "remote" {
  description = "The store's gateway, as the Runetale dashboard's PAM page shows it."
  type        = string
}

variable "anchor" {
  description = "The anchor `sekisho init` printed."
  type        = string
}

variable "database_security_group_id" {
  description = "The RDS instance's security group, to let the node in; null to do it yourself."
  type        = string
  default     = null
}
