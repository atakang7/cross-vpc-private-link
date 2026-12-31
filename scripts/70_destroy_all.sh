#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=common.sh
source scripts/common.sh

DEV_PROFILE=${DEV_PROFILE:-dev}
PROD_PROFILE=${PROD_PROFILE:-prod}
REGION=${AWS_REGION:-eu-central-1}

require_regular_user
for env in dev prod; do
  [[ -f "envs/$env/backend.hcl" ]] || die "Missing envs/$env/backend.hcl."
done

if [[ "${1:-}" != "--yes" && "${1:-}" != "-y" ]]; then
  printf 'Destroy the DEV and PROD stacks (dev first)? This incurs permanent data loss.\n'
  printf 'AWS profiles: consumer=%s, provider=%s\n' "$DEV_PROFILE" "$PROD_PROFILE"
  read -r -p "Type 'destroy' to continue: " answer
  [[ "$answer" == "destroy" ]] || { echo "Aborted."; exit 1; }
fi

# Read the service name before destroying provider state. Supply SERVICE_NAME
# explicitly if the provider state has already been removed.
tofu_stack prod "$PROD_PROFILE" init -backend-config=backend.hcl
SERVICE_NAME=${SERVICE_NAME:-$(tofu_stack prod "$PROD_PROFILE" output -raw hello_world_service_name)}
[[ -n "$SERVICE_NAME" ]] || die "Missing PrivateLink service name."

# Certificate ARN input is required by the module schema even during destroy.
# Existing state contains actual resources; these placeholders are NOT applied.
PLACEHOLDER_ARN="arn:aws:acm:${REGION}:000000000000:certificate/00000000-0000-0000-0000-000000000000"
SERVER_ARN=${SERVER_ARN:-$PLACEHOLDER_ARN}
CA_ARN=${CA_ARN:-$PLACEHOLDER_ARN}

echo "[1/2] Destroying consumer resources"
tofu_stack dev "$DEV_PROFILE" init -backend-config=backend.hcl
tofu_stack dev "$DEV_PROFILE" destroy -auto-approve \
  -var "vpn_server_cert_arn=$SERVER_ARN" \
  -var "vpn_root_ca_arn=$CA_ARN" \
  -var "privatelink_service_name=$SERVICE_NAME"

DEV_ACCOUNT_ID=$(consumer_account_id "$DEV_PROFILE")

echo "[2/2] Destroying provider resources"
tofu_stack prod "$PROD_PROFILE" destroy -auto-approve \
  -var "dev_account_root_arn=arn:aws:iam::${DEV_ACCOUNT_ID}:root"

echo "Stacks removed. ACM imported certificates and remote state backends are not managed by these stacks."
