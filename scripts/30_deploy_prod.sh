#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=common.sh
source scripts/common.sh

PROD_PROFILE=${PROD_PROFILE:-prod}
DEV_PROFILE=${DEV_PROFILE:-dev}

[[ -f envs/prod/backend.hcl ]] || die "Configure envs/prod/backend.hcl first."
DEV_ACCOUNT_ID=$(consumer_account_id "$DEV_PROFILE")

tofu_stack prod "$PROD_PROFILE" init -backend-config=backend.hcl
tofu_stack prod "$PROD_PROFILE" apply \
  -var "dev_account_root_arn=arn:aws:iam::${DEV_ACCOUNT_ID}:root"
tofu_stack prod "$PROD_PROFILE" output -raw hello_world_service_name
