# Terraform ECS Setup

This Terraform configuration sets up an ECS cluster with ECR repository, task definition, service, Application Load Balancer, and target group.

## Prerequisites

- AWS CLI configured with appropriate permissions
- Terraform installed

## Usage

1. Clone or copy this directory.

2. Edit `terraform.tfvars` with your specific values.

3. Initialize Terraform:
   ```
   terraform init
   ```

4. Plan the deployment:
   ```
   terraform plan
   ```

5. Apply the configuration:
   ```
   terraform apply
   ```

## Variables

- `region`: AWS region (default: us-east-1)
- `ecr_repo_name`: Name for the ECR repository
- `cluster_name`: Name for the ECS cluster
- `service_name`: Name for the ECS service
- `alb_name`: Name for the Application Load Balancer
- `target_group_name`: Name for the target group
- `task_family`: Family name for the task definition
- `container_name`: Name of the container
- `container_port`: Port the container listens on (default: 80)
- `target_port`: Target port for the container (default: 80)
- `health_check_command`: Health check command for the container (default: [])
- `vpc_id`: ID of your VPC
- `subnet_ids`: List of subnet IDs
- `security_group_ids`: Additional security group IDs (optional, default: [])
- `custom_security_group_name`: Name for the custom security group (created and attached to ALB and ECS service)
- `default_security_group_id`: ID of the default security group (attached to ALB)
- `runtime_cpu_architecture`: CPU architecture for the task runtime (`ARM64` or `X86_64`, default `ARM64`)
- `runtime_operating_system_family`: Operating system family for the task runtime (`LINUX`, default `LINUX`)
 - `task_execution_role_arn`: ARN of the IAM role used for ECS task execution (default points at your account role `arn:aws:iam::283141160241:role/ecsTaskExecutionRole`).
 - `awslogs_group_name`: CloudWatch Logs group name to use for container logs. If empty, defaults to `/ecs/<cluster_name>`.
 - `awslogs_region`: Region for awslogs (defaults to `region` variable when empty).
 - `awslogs_create_group`: Whether to set `awslogs-create-group` to `true` (default `true`).
 - `awslogs_stream_prefix`: Stream prefix for awslogs (default `ecs`).
 - `awslogs_log_driver`: Log driver to use (default `awslogs`).
 - `awslogs_retention_in_days`: Retention in days for the CloudWatch Logs group created by Terraform (default `14`).
 - `registered_by`: Identifier or ARN to record who registered the task; set as the `registeredBy` tag on the task definition (default `arn:aws:iam::283141160241:user/github-actions`).
 - `app_protocol`: Application protocol to add to container `portMappings` as `appProtocol` (default `http`).

## Notes

- The setup creates one custom security group with inbound rules for the target port (from 0.0.0.0/0 and self-referencing).
- ALB uses the specified default security group and the custom security group.
- ECS service uses the custom security group.
- Ensure your VPC, subnets, and security groups are properly configured for ECS and ALB.
- The task definition uses FARGATE launch type with minimal CPU and memory.
- The ALB listens on port 80; you may need to add HTTPS listener separately.
- Push your Docker image to the ECR repository before deploying.

## Deploy Script

- **Location**: `scripts/deploy.sh`
- **What it does**: interactively prompts for a project prefix, target port, `vpc_id`, `subnet_ids`, and `default_security_group_id`; generates a `terraform.tfvars` file in the repository root, runs `terraform init` and `terraform plan`, and can optionally run `terraform apply`.
- **How to run**:

```bash
chmod +x scripts/deploy.sh
./scripts/deploy.sh
```

- **Quick notes**:
   - The script writes `terraform.tfvars` in this project root. You can edit that file afterwards if you need custom values.
   - If you prefer to manage `terraform.tfvars` yourself, skip the script and edit `terraform.tfvars` directly.
   - The script will request required values; keep your `vpc_id`, a comma-separated list of `subnet_ids`, and a default security group ID handy.

If you'd like, I can also add a non-interactive mode (flags) to the script so it can be used in CI or automation.

## Destroy Script

- **Location**: `scripts/destroy.sh`
- **What it does**: safely generates and (optionally) applies a Terraform destroy plan for the resources managed by this repository. The script is intentionally cautious and requires explicit typing to proceed.
- **How it protects you**:
   - You must type `DESTROY` (case-sensitive) to begin.
   - The script backs up `terraform.tfvars` to `terraform.tfvars.bak` before doing anything.
   - It generates a destroy plan file `tfplan.destroy` and shows you the plan before applying.
- **How to run**:

```bash
chmod +x scripts/destroy.sh
./scripts/destroy.sh
# Type DESTROY when prompted, review the plan, and confirm to apply the destroy.
```

- **If the destroy fails on ECR repository deletion**:
   - Terraform cannot delete an ECR repository if it still contains images. You will see an error like "RepositoryNotEmptyException".
   - Two safe ways to proceed:
      1. Manually delete images from the repository, then re-run the destroy plan apply:

```bash
# list images in the repo
aws ecr list-images --repository-name terraform-repo --region <region>

# delete all images (example deletes the 'latest' tag only; adapt as needed)
aws ecr batch-delete-image --repository-name terraform-repo --image-ids imageTag=latest --region <region>

# re-apply the saved destroy plan
terraform apply "tfplan.destroy"
```

      2. Change the Terraform config to force-delete the repository (one-time, destructive):

```hcl
# in main.tf (aws_ecr_repository.repo)
resource "aws_ecr_repository" "repo" {
   name = var.ecr_repo_name
   force_delete = true
}
```

   - Then run `terraform apply` to update and `terraform apply "tfplan.destroy"` to finish cleanup.

**Important:** The destroy operation removes cloud resources permanently. Only run it when you are sure.