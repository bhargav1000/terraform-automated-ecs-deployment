# ECR Repository
resource "aws_ecr_repository" "repo" {
  name = var.ecr_repo_name
}

# Custom Security Group
resource "aws_security_group" "custom" {
  name   = var.custom_security_group_name
  vpc_id = var.vpc_id

  ingress {
    from_port   = var.target_port
    to_port     = var.target_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port = var.target_port
    to_port   = var.target_port
    protocol  = "tcp"
    self      = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ECS Cluster
resource "aws_ecs_cluster" "cluster" {
  name = var.cluster_name
}

# Locals for awslogs defaults
locals {
  awslogs_group_name = var.awslogs_group_name != "" ? var.awslogs_group_name : "/ecs/${var.cluster_name}"
  awslogs_region     = var.awslogs_region != "" ? var.awslogs_region : var.region
}

# IAM Role for ECS Task Execution
resource "aws_iam_role" "ecs_execution_role" {
  name = "ecs_execution_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_execution_role_policy" {
  role       = aws_iam_role.ecs_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# ECS Task Definition
resource "aws_ecs_task_definition" "task" {
  family                   = var.task_family
  requires_compatibilities = ["FARGATE"]
  task_role_arn = var.task_role_arn
  network_mode             = "awsvpc"
  cpu                      = "256"
  enable_fault_injection = var.enable_fault_injection
  memory                   = "512"
  # Use provided execution role ARN if set; otherwise use the locally-created role
  execution_role_arn       = var.task_execution_role_arn != "" ? var.task_execution_role_arn : aws_iam_role.ecs_execution_role.arn
  runtime_platform {
    cpu_architecture        = var.runtime_cpu_architecture
    operating_system_family = var.runtime_operating_system_family
  }

  container_definitions = jsonencode([
    merge({
      name  = var.container_name
      image = "${aws_ecr_repository.repo.repository_url}:latest"
      essential = true
      portMappings = [
        {
          containerPort = var.target_port
          hostPort      = var.target_port
          name          = "${var.container_name}-tcp-${var.target_port}"
          appProtocol   = var.app_protocol
        }
      ]
      logConfiguration = {
        logDriver = var.awslogs_log_driver
        options = {
          "awslogs-group"         = local.awslogs_group_name
          "awslogs-create-group"  = tostring(var.awslogs_create_group)
          "awslogs-region"        = local.awslogs_region
          "awslogs-stream-prefix" = var.awslogs_stream_prefix
        }
      }
    }, length(var.health_check_command) > 0 ? {
      healthCheck = {
        command = var.health_check_command
      }
    } : {})
  ])
  tags = {
    registeredBy = var.registered_by
  }
}

// Ensure CloudWatch Log Group exists so awslogs can write to it (avoids "log group doesn't exist" errors)
resource "aws_cloudwatch_log_group" "ecs" {
  name              = local.awslogs_group_name
  retention_in_days = var.awslogs_retention_in_days
}

# Application Load Balancer
resource "aws_lb" "alb" {
  name               = var.alb_name
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.default_security_group_id, aws_security_group.custom.id]
  subnets            = var.subnet_ids
}

// Allow all inbound on the default security group attached to the ALB
resource "aws_security_group_rule" "alb_allow_all_inbound_default" {
  type              = "ingress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  ipv6_cidr_blocks  = ["::/0"]
  security_group_id = var.default_security_group_id
  description       = "Allow all inbound traffic to ALB default security group"
}

// Allow all inbound on the custom security group created for ECS/ALB
resource "aws_security_group_rule" "alb_allow_all_inbound_custom" {
  type              = "ingress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  ipv6_cidr_blocks  = ["::/0"]
  security_group_id = aws_security_group.custom.id
  description       = "Allow all inbound traffic to ALB custom security group"
}

# Target Group
resource "aws_lb_target_group" "tg" {
  name        = var.target_group_name
  port        = var.target_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"
}

# ALB Listener
resource "aws_lb_listener" "listener" {
  load_balancer_arn = aws_lb.alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg.arn
  }
}

# ECS Service
resource "aws_ecs_service" "service" {
  name            = var.service_name
  cluster         = aws_ecs_cluster.cluster.id
  task_definition = aws_ecs_task_definition.task.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [aws_security_group.custom.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.tg.arn
    container_name   = var.container_name
    container_port   = var.container_port
  }
}