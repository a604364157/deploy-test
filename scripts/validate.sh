#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
tf="${TF_BIN:-$(command -v terraform)}"
mirror="$(cd "${TF_PROVIDER_MIRROR:?Set TF_PROVIDER_MIRROR to a local provider filesystem mirror}" && pwd -P)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/home" "$tmp/check"
export CHECKPOINT_DISABLE=1

case "$(uname -s)" in
  Darwin) isolation=(sandbox-exec -p '(version 1) (allow default) (deny network*) (allow network* (local unix-socket)) (allow network-outbound (remote unix-socket))') ;;
  Linux)
    if unshare --user --map-root-user --net -- true 2>/dev/null; then
      isolation=(unshare --user --map-root-user --net --)
    else
      isolation=(sudo -n unshare --net --)
      "${isolation[@]}" true || { echo "Network isolation is required" >&2; exit 1; }
    fi ;;
  *) echo "No supported no-network runner for this platform" >&2; exit 1 ;;
esac

python3 - "$tmp/terraform.rc" "$mirror" <<'PY'
import json, pathlib, sys
pathlib.Path(sys.argv[1]).write_text(
    f'disable_checkpoint = true\nprovider_installation {{\n  filesystem_mirror {{ path = {json.dumps(sys.argv[2])} }}\n}}\n'
)
PY
tf_offline() {
  "${isolation[@]}" env -i HOME="$tmp/home" PATH=/usr/bin:/bin TMPDIR="$tmp" \
    CHECKPOINT_DISABLE=1 TF_IN_AUTOMATION=1 TF_CLI_CONFIG_FILE="$tmp/terraform.rc" \
    VOLCENGINE_ACCESS_KEY=offline-fake VOLCENGINE_SECRET_KEY=offline-fake \
    VOLCENGINE_REGION=cn-beijing VOLCENGINE_CC_ENDPOINT=127.0.0.1:1 \
    "$tf" "$@"
}
tf_offline version -json | python3 -c 'import json,sys; assert json.load(sys.stdin)["terraform_version"] == "1.5.7"'
tf_offline -chdir="$root" fmt -check -recursive
python3 "$root/tests/check-layout.py"
for script in "$root/scripts/validate.sh" "$root/tests/validate.sh"; do bash -n "$script"; done

tar -C "$root" --exclude=.git --exclude=.terraform --exclude=.terraform.lock.hcl \
  --exclude='*.tfstate*' --exclude='*.tfplan' --exclude='*.tfvars' --exclude='*.tfvars.json' \
  --exclude='*.backend.hcl' --exclude='*_override.tf' --exclude='override.tf' \
  -cf - . | tar -C "$tmp/check" -xf -
python3 "$root/tests/plan-fixtures.py" prepare "$tmp"

for directory in . examples/basic examples/complete tests/lifecycle; do
  echo "Checking $directory"
  tf_offline -chdir="$tmp/check/$directory" init -no-color -input=false -backend=false
  tf_offline -chdir="$tmp/check/$directory" validate -no-color
  case "$directory" in
    .|examples/basic|tests/lifecycle) sample=two ;;
    examples/complete) sample=one ;;
  esac
  phase_file="$tmp/$sample.tfvars.json"
  if [[ "$directory" == "." ]]; then phase_file="$tmp/root.tfvars.json"; fi
  tf_offline -chdir="$tmp/check/$directory" plan -no-color -refresh=false -lock=false -input=false \
    -var-file="$phase_file" -out="$tmp/$sample.tfplan"
  tf_offline -chdir="$tmp/check/$directory" show -json "$tmp/$sample.tfplan" > "$tmp/$sample.plan.json"
  if [[ "$directory" != "." ]]; then
    python3 "$root/scripts/check-plan.py" allocate "$tmp/$sample.plan.json" "$tmp/$sample.receipt.json"
  fi
done

fixture="$tmp/check/tests/lifecycle"
tf_offline -chdir="$fixture" providers schema -json > "$tmp/schema.json"
plan_fixture() {
  local label="$1" state="$2"
  shift 2
  tf_offline -chdir="$fixture" plan -no-color -refresh=false -lock=false -input=false \
    -state="$state" -out="$tmp/$label.tfplan" "$@" > "$tmp/$label.log" 2>&1 ||
    { cat "$tmp/$label.log" >&2; return 1; }
  tf_offline -chdir="$fixture" show -json "$tmp/$label.tfplan" > "$tmp/$label.plan.json"
}
python3 "$root/tests/plan-fixtures.py" seed "$tmp"
plan_fixture already "$tmp/nonexistent.tfstate" -var-file="$tmp/already.tfvars.json"
python3 "$root/scripts/check-plan.py" allocate "$tmp/already.plan.json" "$tmp/already.receipt.json"
plan_fixture bind "$tmp/allocated.tfstate" -var-file="$tmp/two.tfvars.json" -var=deployment_phase=bind
python3 "$root/scripts/check-plan.py" bind "$tmp/bind.plan.json" "$tmp/bind.receipt.json"
plan_fixture retry "$tmp/partial.tfstate" -var-file="$tmp/two.tfvars.json" -var=deployment_phase=bind
python3 "$root/scripts/check-plan.py" bind "$tmp/retry.plan.json" "$tmp/bind.receipt.json"
plan_fixture repeat "$tmp/bound.tfstate" -var-file="$tmp/two.tfvars.json" -var=deployment_phase=bind
python3 "$root/scripts/check-plan.py" bind "$tmp/repeat.plan.json" "$tmp/bind.receipt.json"
plan_fixture cleanup "$tmp/bound.tfstate" -var-file="$tmp/two.tfvars.json" -var=deployment_phase=bind -destroy
python3 "$root/scripts/check-plan.py" cleanup "$tmp/cleanup.plan.json" "$tmp/cleanup.receipt.json"
plan_fixture lost "$tmp/nonexistent.tfstate" -var-file="$tmp/two.tfvars.json" -var=deployment_phase=bind
plan_fixture shrink "$tmp/partial.tfstate" -var-file="$tmp/shrink.tfvars.json" -var=deployment_phase=bind
for label in lost shrink; do
  if python3 "$root/scripts/check-plan.py" bind "$tmp/$label.plan.json" "$tmp/bind.receipt.json"; then
    echo "Unexpected approval: $label" >&2; exit 1
  fi
done
python3 "$root/tests/plan-fixtures.py" assert "$tmp"

negative() {
  local label="$1" expected="$2" var_file="$3"
  shift 3
  local options=()
  if [[ -n "$var_file" ]]; then options=(-var-file="$var_file"); fi
  if tf_offline -chdir="$fixture" plan -no-color -refresh=false -lock=false -input=false \
    "${options[@]+"${options[@]}"}" "$@" >"$tmp/$label.log" 2>&1; then
    echo "Unexpected success: $label" >&2; exit 1
  fi
  if ! grep -Fq "$expected" "$tmp/$label.log"; then cat "$tmp/$label.log" >&2; exit 1; fi
  echo "Rejected: $label"
}
negative strategy 'remediation_strategy must be create_and_bind' "$tmp/two.tfvars.json" -var=remediation_strategy=reuse
negative phase 'deployment_phase must be allocate or bind' "$tmp/two.tfvars.json" -var=deployment_phase=other
negative empty-target 'target_resource_id must be a nonempty ECS' "$tmp/two.tfvars.json" -var=target_resource_id=
negative wrong-target 'Every EcsInstance endpoint must reference target_resource_id' "$tmp/two.tfvars.json" -var=target_resource_id=i-other
negative duplicate 'must use a different private IPv4 address' "$tmp/duplicate.tfvars.json"
negative not-ipv4 'Provide at most two stable endpoint keys' "$tmp/not-ipv4.tfvars.json"
negative rate 'supports bandwidth_mbps of at most 200' "$tmp/two.tfvars.json" -var=bandwidth_mbps=201
negative bad-billing 'billing_mode must be pay_by_bandwidth or pay_by_traffic' "$tmp/two.tfvars.json" -var=billing_mode=monthly
negative bad-region 'region must be a nonempty region code' "$tmp/two.tfvars.json" -var=region=
negative empty-project 'project_name must be nonempty' "$tmp/two.tfvars.json" -var=project_name=
negative missing-bandwidth 'variable "bandwidth_mbps" is not set' "$tmp/no-bandwidth.tfvars.json"
negative missing-billing 'variable "billing_mode" is not set' "$tmp/no-billing.tfvars.json"
echo "Offline Terraform validation completed."
