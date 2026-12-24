#!/usr/bin/env bash
set -euo pipefail
src=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
guard="$src/tests/lifecycle/plan-contract.jq"
tf=$(command -v "${TERRAFORM_BIN:-terraform}")
jq_bin=$(command -v jq)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir "$scratch/home" "$scratch/repo"
if [[ -n ${TF_CLI_CONFIG_FILE:-} ]]; then
  cp "$TF_CLI_CONFIG_FILE" "$scratch/tfrc"
else
  : > "$scratch/tfrc"
fi
tf_run() {
  env -i PATH="$PATH" HOME="$scratch/home" CHECKPOINT_DISABLE=1 TF_IN_AUTOMATION=1 \
    TF_CLI_CONFIG_FILE="$scratch/tfrc" \
    VOLCENGINE_REGION=cn-beijing VOLCENGINE_ACCESS_KEY=offline-placeholder \
    VOLCENGINE_SECRET_KEY=offline-placeholder VOLCENGINE_CC_ENDPOINT=https://127.0.0.1:1 \
    VOLCENGINE_STS_ENDPOINT=https://127.0.0.1:1 "$tf" "$@"
}
[[ $(tf_run version -json | "$jq_bin" -r '.terraform_version') == 1.5.7 ]]
tf_run -chdir="$src" fmt -check -recursive

# Copy Terraform source only; never copy customer variables, credentials or State.
while IFS= read -r -d '' file; do
  rel=${file#"$src"/}
  mkdir -p "$scratch/repo/$(dirname "$rel")"
  cp "$file" "$scratch/repo/$rel"
done < <(find "$src" \( -name .git -o -name .terraform \) -prune -o -type f -name '*.tf' -print0)

registry='terraform-volcenginecc-modules/ecs-instance-eip-binding/volcenginecc'
candidate='1.0.0'
for example in basic complete; do
  f="$scratch/repo/examples/$example/main.tf"
  grep -Fq "\"$registry\"" "$f"
  grep -Eq "^[[:space:]]*version[[:space:]]*=[[:space:]]*\"${candidate//./\\.}\"[[:space:]]*$" "$f"
  cmp "$guard" "$src/examples/$example/plan-contract.jq"
  awk -v source="$registry" -v version="$candidate" '
    $1=="source" && $2=="=" && $3=="\"" source "\"" {print "  source = \"../..\""; countSource++; next}
    $1=="version" && $2=="=" && $3=="\"" version "\"" {countVersion++; next}
    {print}
    END {if (countSource != 1 || countVersion != 1) exit 1}
  ' "$f" > "$scratch/main.tf"
  mv "$scratch/main.tf" "$f"
done

cd "$scratch/repo"
target=i-offlinefixture
base=(-var "target_resource_id=$target" -var project_name=fixture -var bandwidth_mbps=1 -var billing_mode=pay_by_traffic)
plan=(-refresh=false -input=false -lock=false -no-color)
for dir in . examples/basic examples/complete tests/lifecycle; do
  case "$dir" in
    .) vars=(-var cloud_control_endpoint=https://127.0.0.1:1); address=volcenginecc_vpc_eip.eip ;;
    *) vars=(-var region=cn-beijing); address=module.remediation.volcenginecc_vpc_eip.eip ;;
  esac
  tf_run -chdir="$dir" init -backend=false -input=false -no-color
  tf_run -chdir="$dir" validate -no-color
  tf_run -chdir="$dir" plan "${plan[@]}" "${base[@]}" "${vars[@]}" -var deployment_phase=allocate -out="$scratch/offline.tfplan"
  tf_run -chdir="$dir" show -json "$scratch/offline.tfplan" | "$jq_bin" -e \
    --arg stage allocate --arg address "$address" --arg target "$target" --arg eip_id "" -f "$guard"
done

# A binding plan against empty State can propose creation and must be rejected.
tf_run -chdir=tests/lifecycle plan "${plan[@]}" "${base[@]}" -var region=cn-beijing \
  -var deployment_phase=bind -out="$scratch/offline.tfplan"
tf_run -chdir=tests/lifecycle show -json "$scratch/offline.tfplan" > "$scratch/bind.json"
if "$jq_bin" -e --arg stage bind --arg address "$address" --arg target "$target" \
    --arg eip_id eip-fixture -f "$guard" "$scratch/bind.json"; then
  echo "Binding guard accepted empty State" >&2
  exit 1
fi

expect_invalid() {
  local message=$1
  shift
  if tf_run plan "${plan[@]}" "${base[@]}" -var deployment_phase=allocate -var cloud_control_endpoint=https://127.0.0.1:1 "$@" >"$scratch/negative.log" 2>&1; then
    cat "$scratch/negative.log" >&2
    echo "Unexpected successful plan: $message" >&2
    exit 1
  fi
  if ! grep -F "$message" "$scratch/negative.log"; then
    cat "$scratch/negative.log" >&2
    exit 1
  fi
}
expect_invalid "remediation_strategy must be create_and_bind" -var remediation_strategy=reuse
expect_invalid "deployment_phase must be allocate or bind" -var deployment_phase=unknown
expect_invalid "target_resource_id must be a nonempty ECS" -var target_resource_id=
expect_invalid "pay_by_traffic requires bandwidth_mbps" -var bandwidth_mbps=201
expect_invalid "bandwidth_mbps must be an integer" -var bandwidth_mbps=1.5
expect_invalid "project_name must be nonempty" -var project_name=

address=module.remediation.volcenginecc_vpc_eip.eip
target=i-fixture
eip=eip-fixture

# Synthetic plan JSON tests exercise the reviewer contract, not Provider CRUD.
probe() {
  local stage=$1 actions=$2 prior=$3 dest=$4
  jq -n --arg stage "$stage" --arg address "$address" --arg target "$target" \
    --arg eip "$eip" --arg prior "$prior" --arg dest "$dest" --argjson actions "$actions" \
    '{variables:{deployment_phase:{value:"bind"},target_resource_id:{value:$target}},
      resource_changes:[{mode:"managed",type:"volcenginecc_vpc_eip",address:$address,
      change:{actions:$actions,before:{id:$prior,allocation_id:$prior,instance_id:null},
      after:{id:$prior,allocation_id:$prior,instance_type:"EcsInstance",instance_id:$dest}}}]}' |
    jq -e --arg stage "$stage" --arg address "$address" --arg target "$target" --arg eip_id "$eip" -f "$guard"
}
probe bind '["update"]' "$eip" "$target"
probe steady '["no-op"]' "$eip" "$target"
probe cleanup '["delete"]' "$eip" "$target"
for case in replacement wrong_eip wrong_target; do
  case "$case" in
    replacement) actions='["delete","create"]'; prior=$eip; dest=$target ;;
    wrong_eip) actions='["update"]'; prior=eip-other; dest=$target ;;
    wrong_target) actions='["update"]'; prior=$eip; dest=i-other ;;
  esac
  if probe bind "$actions" "$prior" "$dest"; then
    echo "Binding guard accepted $case" >&2
    exit 1
  fi
done
