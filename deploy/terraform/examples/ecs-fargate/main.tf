# Copyright (c) 2026 Runetale Inc & AUTHORS
# SPDX-License-Identifier: AGPL-3.0-only
#
# A sekishod node on ECS Fargate in front of an RDS for PostgreSQL, the
# way Border0's connector sits in a VPC: see README.md.

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# The two secrets are made empty here, and their values put in by hand
# (README.md), so that neither is ever in Terraform's state or plan.
resource "aws_secretsmanager_secret" "compose_key" {
  name_prefix = "sekishod/compose-key-"
  description = "The Runetale compose key that puts sekishod on the mesh"
}

resource "aws_secretsmanager_secret" "identity" {
  name_prefix = "sekishod/age-identity-"
  description = "sekishod's age key (AGE-SECRET-KEY-1...)"
}

module "sekishod" {
  source = "../../modules/sekishod-ecs"
  # From elsewhere:
  # source = "github.com/runetale/sekisho-releases//deploy/terraform/modules/sekishod-ecs?ref=v0.2.0"

  name                   = "sekishod"
  vpc_id                 = var.vpc_id
  subnet_ids             = var.subnet_ids
  remote                 = var.remote
  anchor                 = var.anchor
  compose_key_secret_arn = aws_secretsmanager_secret.compose_key.arn
  identity_secret_arn    = aws_secretsmanager_secret.identity.arn
  ssh_port               = null # Postgres only here
}

# Let the node into the database. The rule goes on the database's
# security group; nothing is opened on the node's.
resource "aws_vpc_security_group_ingress_rule" "postgres_from_sekishod" {
  count                        = var.database_security_group_id == null ? 0 : 1
  security_group_id            = var.database_security_group_id
  referenced_security_group_id = module.sekishod.security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "sekishod relays Postgres sessions"
}
