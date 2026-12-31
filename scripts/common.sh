#!/usr/bin/env bash
# Shared helpers for the deploy and destroy scripts. Source it from the
# repository root; it only defines functions and runs nothing.

# Prints a message to stderr and stops the script.
die() {
  echo "$*" >&2
  exit 1
}

# Refuses to run as root, so generated certificates and state stay owned by
# the operator.
require_regular_user() {
  if (( EUID == 0 )); then
    die "Run as a regular user, not root/sudo."
  fi
}

# Prints the AWS account ID behind a CLI profile.
aws_account_id() {
  aws sts get-caller-identity --profile "$1" --query Account --output text
}

# Prints the consumer (dev) account ID, or stops if it is not a valid ID.
consumer_account_id() {
  local account_id
  account_id=$(aws_account_id "$1") || exit
  [[ "$account_id" =~ ^[0-9]{12}$ ]] || die "Invalid consumer AWS account."
  printf '%s\n' "$account_id"
}

# Runs OpenTofu in one stack (envs/<stack>) with that stack's AWS profile.
#   tofu_stack <stack> <profile> <tofu arguments...>
tofu_stack() {
  local stack=$1 profile=$2
  shift 2
  AWS_PROFILE="$profile" tofu -chdir="envs/$stack" "$@"
}
