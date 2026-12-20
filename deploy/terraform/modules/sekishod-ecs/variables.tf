# Copyright (c) 2026 Runetale Inc & AUTHORS
# SPDX-License-Identifier: AGPL-3.0-only

variable "name" {
  description = "A name for the service and everything made for it; also the node's name on the mesh unless hostname says otherwise."
  type        = string
  default     = "sekishod"
}

variable "image" {
  description = "The sekisho image. Pin a version: the admins' sekisho and the nodes keep to the same store format."
  type        = string
  default     = "ghcr.io/runetale/sekisho:0.2.0"
}

variable "cluster_arn" {
  description = "An ECS cluster to run in. Null makes one."
  type        = string
  default     = null
}

variable "vpc_id" {
  description = "The VPC with the targets (RDS, EC2) the node relays to."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets for the task. They need a way out to the internet (a NAT gateway, or public subnets with assign_public_ip): the node reaches Runetale's control plane and relays from there, and nothing reaches it from the internet."
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Give the task a public IP, for public subnets without a NAT gateway."
  type        = bool
  default     = false
}

variable "remote" {
  description = "The store's gateway, https://sekisho.<tenant>.rune.host (the Runetale dashboard's PAM page shows it)."
  type        = string
}

variable "anchor" {
  description = "The store's anchor, the 64 hex digits `sekisho init` printed. It comes from the admins, never from Runetale."
  type        = string
  validation {
    condition     = can(regex("^[0-9a-f]{64}$", var.anchor))
    error_message = "anchor is 64 lowercase hex digits."
  }
}

variable "compose_key_secret_arn" {
  description = "A Secrets Manager secret holding the compose key that puts the node on the mesh (its value, the whole string). Needed until the node is registered; with persistent_state the registration is kept."
  type        = string
}

variable "identity_secret_arn" {
  description = "A Secrets Manager secret holding the node's age key (AGE-SECRET-KEY-1..., from `sekishod keygen --identity FILE`). The admins encrypt the store to its recipient."
  type        = string
}

variable "kms_key_arn" {
  description = "The KMS key the two secrets are encrypted with, when it is not the AWS managed one."
  type        = string
  default     = null
}

variable "postgres_port" {
  description = "The port on the node's mesh address for Postgres sessions; null for none."
  type        = number
  default     = 5432
}

variable "ssh_port" {
  description = "The port on the node's mesh address for SSH sessions; null for none. Not 22: where the tenant allows Runetale SSH, the runetaled beside sekishod answers 22 itself."
  type        = number
  default     = 2222
}

variable "hostname" {
  description = "The node's name on the mesh. Defaults to name."
  type        = string
  default     = null
}

variable "server_url" {
  description = "The Runetale control plane, for a deployment other than Runetale's own."
  type        = string
  default     = null
}

variable "persistent_state" {
  description = "Keep the node's state (its mesh registration, the store's head) on EFS across tasks. Without it each task registers anew with the compose key, which must then be reusable."
  type        = bool
  default     = true
}

variable "cpu" {
  description = "Task CPU units."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Task memory, MiB."
  type        = number
  default     = 512
}

variable "cpu_architecture" {
  description = "ARM64 or X86_64; the image has both."
  type        = string
  default     = "ARM64"
}

variable "log_retention_days" {
  description = "How long CloudWatch keeps the node's log."
  type        = number
  default     = 30
}

variable "security_group_ids" {
  description = "More security groups for the task, beside the one made for it."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags for everything made."
  type        = map(string)
  default     = {}
}
