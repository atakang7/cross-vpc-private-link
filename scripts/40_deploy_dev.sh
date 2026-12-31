#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=common.sh
source scripts/common.sh

DEV_PROFILE=${DEV_PROFILE:-dev}
SERVER_ARN=${1:-${SERVER_ARN:-}}
CA_ARN=${2:-${CA_ARN:-}}
SERVICE_NAME=${3:-${SERVICE_NAME:-}}

[[ -f envs/dev/backend.hcl ]] || die "Configure envs/dev/backend.hcl first."
for value in "$SERVER_ARN" "$CA_ARN" "$SERVICE_NAME"; do
  [[ -n "$value" ]] || die "Required: SERVER_ARN, CA_ARN and SERVICE_NAME (or 3 arguments)."
done

tofu_stack dev "$DEV_PROFILE" init -backend-config=backend.hcl
tofu_stack dev "$DEV_PROFILE" apply \
  -var "vpn_server_cert_arn=$SERVER_ARN" \
  -var "vpn_root_ca_arn=$CA_ARN" \
  -var "privatelink_service_name=$SERVICE_NAME"
