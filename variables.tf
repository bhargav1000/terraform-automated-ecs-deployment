variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "ecr_repo_name" {
  description = "Name of the ECR repository"
  type        = string
}

variable "cluster_name" {
  description = "Name of the ECS cluster"
  type        = string
}

variable "service_name" {
  description = "Name of the ECS service"
  type        = string
}

variable "alb_name" {
  description = "Name of the Application Load Balancer"
  type        = string
}

variable "target_group_name" {
  description = "Name of the target group"
  type        = string
}

variable "task_family" {
  description = "Family name for the ECS task definition"
  type        = string
}

variable "container_name" {
  description = "Name of the container in the task definition"
  type        = string
}

variable "container_port" {
  description = "Port the container listens on"
  type        = number
  default     = 80

  validation {
    condition     = var.container_port == var.target_port
    error_message = "container_port must equal target_port when using awsvpc network mode in Fargate."
  }
}

variable "target_port" {
  description = "Target port for the container"
  type        = number
  default     = 80
}

variable "health_check_command" {
  description = "Health check command for the container"
  type        = list(string)
  default     = []
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs"
  type        = list(string)
}

variable "security_group_ids" {
  description = "List of security group IDs"
  type        = list(string)
  default     = []
}

variable "custom_security_group_name" {
  description = "Name for the custom security group"
  type        = string
}

variable "default_security_group_id" {
  description = "ID of the default security group to attach to ALB"
  type        = string
}

variable "runtime_cpu_architecture" {
  description = "CPU architecture for the runtime platform (e.g. ARM64 or X86_64)"
  type        = string
  default     = "ARM64"

  validation {
    condition     = contains(["ARM64", "X86_64"], upper(var.runtime_cpu_architecture))
    error_message = "runtime_cpu_architecture must be either 'ARM64' or 'X86_64'."
  }
}

variable "runtime_operating_system_family" {
  description = "Operating system family for the runtime platform (e.g. LINUX)"
  type        = string
  default     = "LINUX"

  validation {
    condition     = upper(var.runtime_operating_system_family) == "LINUX"
    error_message = "runtime_operating_system_family must be 'LINUX'."
  }
}

variable "task_execution_role_arn" {
  description = "ARN of the IAM role to use as the ECS task execution role"
  type        = string
  default     = "arn:aws:iam::283141160241:role/ecsTaskExecutionRole"
}

variable "task_role_arn" {
  description = "ARN of the IAM role to use as the ECS task role (taskRoleArn). If empty, not set." 
  type        = string
  default     = "arn:aws:iam::283141160241:role/ecsTaskExecutionRole"
}

variable "awslogs_group_name" {
  description = "Name of the CloudWatch Logs group to use for awslogs. If empty, defaults to '/ecs/<cluster_name>'."
  type        = string
  default     = ""
}

variable "awslogs_region" {
  description = "Region to use for awslogs (defaults to provider region)"
  type        = string
  default     = ""
}

variable "awslogs_create_group" {
  description = "Whether to set awslogs-create-group to true"
  type        = bool
  default     = true
}

variable "awslogs_stream_prefix" {
  description = "Stream prefix for awslogs"
  type        = string
  default     = "ecs"
}

variable "awslogs_log_driver" {
  description = "Log driver to use for container logging"
  type        = string
  default     = "awslogs"
}

variable "awslogs_retention_in_days" {
  description = "CloudWatch Logs retention in days for the log group. Use 0 for never expire."
  type        = number
  default     = 14
}

variable "registered_by" {
  description = "Identifier/ARN to mark who registered the task (used as a tag 'registeredBy' on the task definition)"
  type        = string
  default     = "arn:aws:iam::283141160241:user/github-actions"
}

variable "app_protocol" {
  description = "Application protocol for the container port mapping (e.g. http)"
  type        = string
  default     = "http"
}

variable "enable_fault_injection" {
  description = "Enable Fault Injection setting for the task definition (true/false)"
  type        = bool
  default     = false
}