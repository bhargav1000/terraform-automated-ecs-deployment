#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "-- Terraform ECS destroy helper --"

if [[ ! -f terraform.tfstate && ! -f terraform.tfstate.backup ]]; then
  echo "Warning: no local Terraform state file found. Ensure you're in the correct directory and have access to the configured backend." >&2
fi

echo
echo "This script will show a Terraform *destroy* plan for the current configuration and then optionally apply it."
echo "This is destructive and will remove cloud resources."
echo
read -rp $'Type DESTROY to continue (case-sensitive) or press Enter to abort: ' CONFIRM
if [[ "$CONFIRM" != "DESTROY" ]]; then
  echo "Abort: typed '$CONFIRM'. To proceed, re-run and type exactly DESTROY."; exit 0
fi

echo "Backing up existing terraform.tfvars (if present) to terraform.tfvars.bak"
if [[ -f terraform.tfvars ]]; then cp -f terraform.tfvars terraform.tfvars.bak; fi

echo "Running: terraform init"
terraform init

PLAN_FILE="tfplan.destroy"
echo "Generating destroy plan (this may contact the provider to refresh state)..."
terraform plan -destroy -out="$PLAN_FILE"

echo
echo "Destroy plan saved to $PLAN_FILE. Review the plan with: terraform show $PLAN_FILE"
echo
read -rp $'Apply destroy plan now? (y/N): ' DO_APPLY
DO_APPLY=${DO_APPLY:-N}
if [[ "$DO_APPLY" =~ ^[Yy]$ ]]; then
  echo "Applying destroy plan..."
  terraform apply -auto-approve "$PLAN_FILE"
  echo "Destroy complete."
else
  echo "Skipped applying destroy plan. Plan file: $PLAN_FILE"
fi

echo "Note: terraform.tfvars.bak contains a backup of your previous tfvars if it existed."
