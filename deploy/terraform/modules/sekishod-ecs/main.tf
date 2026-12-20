# Copyright (c) 2026 Runetale Inc & AUTHORS
# SPDX-License-Identifier: AGPL-3.0-only
#
# A sekishod node on ECS Fargate: one task of ghcr.io/runetale/sekisho,
# which runs runetaled with userspace networking beside sekishod, so it
# needs no privileges. Nothing reaches it from the internet: it goes out
# to Runetale's control plane and relays, and users reach it over the
# mesh. Its security group only goes out; let it into the targets'.

data "aws_region" "current" {}

locals {
  cluster_arn = var.cluster_arn != null ? var.cluster_arn : aws_ecs_cluster.this[0].arn
  hostname    = coalesce(var.hostname, var.name)
  secrets     = [var.compose_key_secret_arn, var.identity_secret_arn]

  environment = concat(
    [
      { name = "SEKISHO_REMOTE", value = var.remote },
      { name = "SEKISHO_ANCHOR", value = var.anchor },
      { name = "SEKISHO_POSTGRES_PORT", value = var.postgres_port == null ? "off" : tostring(var.postgres_port) },
      { name = "SEKISHO_SSH_PORT", value = var.ssh_port == null ? "off" : tostring(var.ssh_port) },
      { name = "RUNETALE_HOSTNAME", value = local.hostname },
    ],
    var.server_url == null ? [] : [{ name = "RUNETALE_SERVER_URL", value = var.server_url }],
  )
}

resource "aws_ecs_cluster" "this" {
  count = var.cluster_arn == null ? 1 : 0
  name  = var.name
  tags  = var.tags
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/ecs/${var.name}"
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

# ── Roles: ECS reads the two secrets into the container; the task itself
# needs nothing from AWS ──

data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "execution" {
  name_prefix        = "${var.name}-exec-"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

data "aws_iam_policy_document" "secrets" {
  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = local.secrets
  }
  dynamic "statement" {
    for_each = var.kms_key_arn == null ? [] : [var.kms_key_arn]
    content {
      actions   = ["kms:Decrypt"]
      resources = [statement.value]
    }
  }
}

resource "aws_iam_role_policy" "secrets" {
  name   = "secrets"
  role   = aws_iam_role.execution.id
  policy = data.aws_iam_policy_document.secrets.json
}

resource "aws_iam_role" "task" {
  name_prefix        = "${var.name}-task-"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

# ── Network: out only ──

resource "aws_security_group" "task" {
  name_prefix = "${var.name}-"
  description = "sekishod: goes out to Runetale and to the targets; takes nothing in (users come over the mesh)"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = var.name })

  egress {
    description      = "Runetale control plane and relays, mesh peers, and the targets"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ── The state, on EFS: the mesh registration and the store's head ──

resource "aws_efs_file_system" "state" {
  count     = var.persistent_state ? 1 : 0
  encrypted = true
  tags      = merge(var.tags, { Name = "${var.name}-state" })
}

resource "aws_security_group" "efs" {
  count       = var.persistent_state ? 1 : 0
  name_prefix = "${var.name}-efs-"
  description = "sekishod state: NFS from its task only"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name}-efs" })

  ingress {
    description     = "NFS from sekishod"
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.task.id]
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_efs_mount_target" "state" {
  for_each        = var.persistent_state ? toset(var.subnet_ids) : toset([])
  file_system_id  = aws_efs_file_system.state[0].id
  subnet_id       = each.value
  security_groups = [aws_security_group.efs[0].id]
}

resource "aws_efs_access_point" "state" {
  count          = var.persistent_state ? 1 : 0
  file_system_id = aws_efs_file_system.state[0].id
  tags           = var.tags

  # The image runs as 65532, and keeps its state owner-only.
  posix_user {
    uid = 65532
    gid = 65532
  }
  root_directory {
    path = "/sekishod"
    creation_info {
      owner_uid   = 65532
      owner_gid   = 65532
      permissions = "0700"
    }
  }
}

# ── The task ──

resource "aws_ecs_task_definition" "this" {
  family                   = var.name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn
  tags                     = var.tags

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = var.cpu_architecture
  }

  volume {
    name = "state"
    dynamic "efs_volume_configuration" {
      for_each = var.persistent_state ? [1] : []
      content {
        file_system_id     = aws_efs_file_system.state[0].id
        transit_encryption = "ENABLED"
        authorization_config {
          access_point_id = aws_efs_access_point.state[0].id
        }
      }
    }
  }

  container_definitions = jsonencode([{
    name      = "sekishod"
    image     = var.image
    essential = true
    # The entrypoint takes both out of the environment before it starts
    # runetaled and sekishod.
    secrets = [
      { name = "RUNETALE_COMPOSE_KEY", valueFrom = var.compose_key_secret_arn },
      { name = "SEKISHO_IDENTITY", valueFrom = var.identity_secret_arn },
    ]
    environment            = local.environment
    readonlyRootFilesystem = true
    mountPoints            = [{ sourceVolume = "state", containerPath = "/var/lib/sekisho" }]
    stopTimeout            = 30
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.this.name
        awslogs-region        = data.aws_region.current.region
        awslogs-stream-prefix = "sekishod"
      }
    }
  }])
}

resource "aws_ecs_service" "this" {
  name            = var.name
  cluster         = local.cluster_arn
  task_definition = aws_ecs_task_definition.this.arn
  launch_type     = "FARGATE"
  # One node: it is one mesh node with one state. A deploy stops the old
  # task before it starts the new, so two never share the state.
  desired_count                      = 1
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  enable_execute_command             = false
  propagate_tags                     = "SERVICE"
  tags                               = var.tags

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = concat([aws_security_group.task.id], var.security_group_ids)
    assign_public_ip = var.assign_public_ip
  }

  depends_on = [aws_efs_mount_target.state, aws_iam_role_policy.secrets]
}
