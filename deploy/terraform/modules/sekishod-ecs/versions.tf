# Copyright (c) 2026 Runetale Inc & AUTHORS
# SPDX-License-Identifier: AGPL-3.0-only

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}
