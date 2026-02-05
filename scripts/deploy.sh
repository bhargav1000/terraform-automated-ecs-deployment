#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TFVARS_FILE="$ROOT_DIR/terraform.tfvars"

echo "-- Terraform ECS quick deploy --"

read -rp $'Project prefix (short, alphanumeric, e.g. myproj): ' PROJECT_PREFIX
if [[ -z "$PROJECT_PREFIX" ]]; then
  echo "Project prefix is required." >&2
  exit 1
fi

read -rp $'Target port (leave blank for default 5000): ' TARGET_PORT
TARGET_PORT=${TARGET_PORT:-5000}

echo
echo "I'll generate $TFVARS_FILE with names prefixed by: $PROJECT_PREFIX and port: $TARGET_PORT"
read -rp $'Proceed? [y/N]: ' PROCEED
PROCEED=${PROCEED:-N}
if [[ ! "$PROCEED" =~ ^[Yy]$ ]]; then
  echo "Aborted by user."; exit 0
fi

# Helper to read existing value from terraform.tfvars if present
get_existing() {
  local key="$1"
  if [[ -f "$TFVARS_FILE" ]]; then
    awk -F= -v k="$key" '$1 ~ k {gsub(/^[ \t]+|[ \t]+$/,"",$2); print $2; exit}' "$TFVARS_FILE" | sed 's/^ *"\?//; s/"\? *$//'
  fi
}

REGION=$(get_existing region)
REGION=${REGION:-ap-southeast-1}
# strip any surrounding quotes and whitespace
REGION=${REGION//\"/}
REGION=$(echo "$REGION" | xargs)

VPC_ID=$(get_existing vpc_id)
VPC_ID=${VPC_ID//\"/}
VPC_ID=$(echo "$VPC_ID" | xargs)
if [[ -z "$VPC_ID" ]]; then
  read -rp $'VPC ID (e.g. vpc-xxxx) [required]: ' VPC_ID
  if [[ -z "$VPC_ID" ]]; then echo "VPC ID is required."; exit 1; fi
fi

SUBNETS_RAW=$(get_existing subnet_ids)
if [[ -z "$SUBNETS_RAW" ]]; then
  read -rp $'Subnet IDs (comma separated, e.g. subnet-aaa,subnet-bbb) [required]: ' SUBNETS_RAW
  if [[ -z "$SUBNETS_RAW" ]]; then echo "Subnet IDs are required."; exit 1; fi
fi
# normalize to Terraform list
IFS=',' read -r -a SUBNETS_ARR <<< "${SUBNETS_RAW//[\[\]\"]}"
SUBNETS_TF="["
for i in "${!SUBNETS_ARR[@]}"; do
  s=$(echo "${SUBNETS_ARR[i]}" | xargs)
  SUBNETS_TF+='"'$s'"'
  if [[ $i -lt $((${#SUBNETS_ARR[@]}-1)) ]]; then SUBNETS_TF+=", "; fi
done
SUBNETS_TF+="]"

DEFAULT_SG=$(get_existing default_security_group_id)
DEFAULT_SG=${DEFAULT_SG//\"/}
DEFAULT_SG=$(echo "$DEFAULT_SG" | xargs)
if [[ -z "$DEFAULT_SG" ]]; then
  read -rp $'Default security group ID to attach to ALB (e.g. sg-xxxx) [required]: ' DEFAULT_SG
  if [[ -z "$DEFAULT_SG" ]]; then echo "Default security group ID is required."; exit 1; fi
fi

TASK_EXEC_ROLE=$(get_existing task_execution_role_arn)
TASK_EXEC_ROLE=${TASK_EXEC_ROLE:-arn:aws:iam::283141160241:role/ecsTaskExecutionRole}
# strip quotes and whitespace
TASK_EXEC_ROLE=${TASK_EXEC_ROLE//\"/}
TASK_EXEC_ROLE=$(echo "$TASK_EXEC_ROLE" | xargs)

# Build names using prefix
ECR_REPO_NAME="${PROJECT_PREFIX}-repo"
CLUSTER_NAME="${PROJECT_PREFIX}-cluster"
SERVICE_NAME="${PROJECT_PREFIX}-service"
ALB_NAME="${PROJECT_PREFIX}-alb"
TG_NAME="${PROJECT_PREFIX}-tg"
TASK_FAMILY="${PROJECT_PREFIX}-task"
CONTAINER_NAME="${PROJECT_PREFIX}-container"
CUSTOM_SG_NAME="${PROJECT_PREFIX}-sg"

# Compose health check command
HEALTH_CHECK_CMD=("CMD-SHELL" "curl -f http://localhost:${TARGET_PORT}/ || exit 1")

cat > "$TFVARS_FILE" <<EOF
region = "$REGION"

ecr_repo_name = "$ECR_REPO_NAME"

cluster_name = "$CLUSTER_NAME"

service_name = "$SERVICE_NAME"

alb_name = "$ALB_NAME"

target_group_name = "$TG_NAME"

task_family = "$TASK_FAMILY"

container_name = "$CONTAINER_NAME"

container_port = $TARGET_PORT

target_port = $TARGET_PORT

health_check_command = ["${HEALTH_CHECK_CMD[0]}", "${HEALTH_CHECK_CMD[1]}"]

vpc_id = "$VPC_ID"

subnet_ids = $SUBNETS_TF

default_security_group_id = "$DEFAULT_SG"

custom_security_group_name = "$CUSTOM_SG_NAME"

# Runtime platform (optional; defaults in variables.tf)
runtime_cpu_architecture = "ARM64"
runtime_operating_system_family = "LINUX"

# Task execution role to use for ECS tasks
task_execution_role_arn = "$TASK_EXEC_ROLE"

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

EOF

echo "Written $TFVARS_FILE with project prefix $PROJECT_PREFIX and port $TARGET_PORT"

cd "$ROOT_DIR"
echo "Running: terraform init"
terraform init

echo "Running: terraform plan"
terraform plan

read -rp $'Apply changes now? [y/N]: ' DO_APPLY
DO_APPLY=${DO_APPLY:-N}
if [[ "$DO_APPLY" =~ ^[Yy]$ ]]; then
  terraform apply -auto-approve
else
  echo "Skipping apply. Review 'terraform.tfvars' and run 'terraform apply' when ready.";
fi

echo "Done."
