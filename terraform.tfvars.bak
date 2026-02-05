region = "ap-southeast-1"

ecr_repo_name = "test-deploy-repo"

cluster_name = "test-deploy-cluster"

service_name = "test-deploy-service"

alb_name = "test-deploy-alb"

target_group_name = "test-deploy-tg"

task_family = "test-deploy-task"

container_name = "test-deploy-container"

container_port = 5000

target_port = 5000

health_check_command = ["CMD-SHELL", "curl -f http://localhost:5000/ || exit 1"]

vpc_id = "vpc-0fb7ff5557e2b97d1"

subnet_ids = ["subnet-0a00c475237a80384", "subnet-02f1f454e8589219e", "subnet-0fef341a2cc82f561"]

default_security_group_id = "sg-01b8df696ab085036"

custom_security_group_name = "test-deploy-sg"

# Runtime platform (optional; defaults in variables.tf)
runtime_cpu_architecture = "ARM64"
runtime_operating_system_family = "LINUX"

# Task execution role to use for ECS tasks
task_execution_role_arn = "arn:aws:iam::283141160241:role/ecsTaskExecutionRole"

# CloudWatch Logs (awslogs) settings — leave awslogs_group_name empty to default to '/ecs/<cluster_name>'
awslogs_group_name = ""
awslogs_region = ""
awslogs_create_group = true
awslogs_stream_prefix = "ecs"
awslogs_log_driver = "awslogs"

# Who registered the task (used as a tag on the task definition)
registered_by = "arn:aws:iam::283141160241:user/github-actions"

# Optional IAM role to attach to the task as taskRoleArn. Leave empty to not set.
task_role_arn = "arn:aws:iam::283141160241:role/ecsTaskExecutionRole"

# CloudWatch Logs retention (days). 0 = never expire
awslogs_retention_in_days = 14

# Application protocol to include in portMappings.appProtocol
app_protocol = "http"

# Enable fault injection
enable_fault_injection = false

