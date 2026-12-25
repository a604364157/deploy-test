#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tf="$(command -v terraform)"
mirror="$(cd "${1:?Usage: bash scripts/validate.sh /path/to/local/provider-mirror}" && pwd -P)"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
mkdir "$work/home"
cp -R "$repo" "$work/repo"
python3 - "$work/offline.tfrc" "$mirror" <<'PY'
import json, sys
from pathlib import Path
Path(sys.argv[1]).write_text("disable_checkpoint = true\nprovider_installation {\n"
    "  filesystem_mirror {\n    path = " + json.dumps(sys.argv[2]) + "\n  }\n}\n")
PY

isolation=()
if [[ "$(uname -s)" == Darwin ]]; then
  isolation=(sandbox-exec -p '(version 1) (allow default) (deny network-outbound (remote ip))')
elif [[ "${IAM_TEST_NETWORK_ISOLATED:-}" != 1 ]]; then
  echo "Run this check inside an isolated network namespace." >&2
  exit 1
fi

offline() {
  env -i PATH="$PATH" HOME="$work/home" TF_IN_AUTOMATION=1 \
    VOLCENGINE_ACCESS_KEY=offline-test VOLCENGINE_SECRET_KEY=offline-test \
    VOLCENGINE_REGION=cn-beijing \
    TF_CLI_CONFIG_FILE="$work/offline.tfrc" "${isolation[@]}" "$tf" "$@"
}

offline version -json | python3 -c 'import json,sys; assert json.load(sys.stdin)["terraform_version"] == "1.5.7"'
cd "$work/repo"
python3 tests/check-layout.py
for file in scripts/*.sh; do bash -n "$file"; done
if command -v shellcheck >/dev/null; then shellcheck scripts/*.sh; fi
offline fmt -check -recursive
# Each deployment gets only the selected example's Terraform files.
for example in basic complete; do
  mkdir "$work/$example"
  cp "examples/$example/"*.tf "$work/$example/"
done
for dir in . "$work/basic" "$work/complete" tests/lifecycle; do
  offline -chdir="$dir" init -backend=false -input=false -no-color
  offline -chdir="$dir" validate -no-color
done
offline providers schema -json > "$work/schema.json"
python3 - "$work/schema.json" <<'PY'
import json, sys
resources = json.load(open(sys.argv[1]))["provider_schemas"]["registry.terraform.io/volcengine/volcengine"]["resource_schemas"]
for resource, fields in {
    "volcengine_iam_user_policy_attachment": ("user_name", "policy_name", "policy_type"),
    "volcengine_iam_policy": ("policy_name", "policy_document"),
}.items():
    attrs = resources[resource]["block"]["attributes"]
    assert all(attrs[f]["required"] for f in fields)
PY

base=("-var=target_resource_id=offline-synthetic-audit-id" "-var=target_user_name=offline-user")
region="-var=region=cn-beijing"
existing=("-var=existing_policy_name=offline-existing" "-var=existing_policy_type=System")
attach="-var=remediation_strategy=attach_existing"
create="-var=remediation_strategy=create_and_attach"
custom=("-var=custom_policy_name=offline-new" '-var=custom_policy_document={"Statement":[{"Effect":"Deny","Action":["iam:GetUser"],"Resource":["*"]}]}')
plan_rejected() {
  local name="$1" dir="$2" diagnostic="$3" log
  shift 3
  log="$work/$name.log"
  if offline -chdir="$dir" plan -input=false -refresh=false -lock=false -no-color \
      "${base[@]}" "$@" >"$log" 2>&1; then
    cat "$log"
    echo "$name unexpectedly planned successfully" >&2
    return 1
  fi
  cat "$log"
  if ! grep -F "$diagnostic" "$log" >/dev/null; then
    echo "$name did not fail at the expected guard" >&2
    return 1
  fi
}
plan_expected() {
  local name="$1" dir="$2" mode="$3" type="$4" log
  shift 4
  log="$work/$name.log"
  if ! offline -chdir="$dir" plan -input=false -refresh=false -lock=false -no-color \
      -out="$work/$name.tfplan" "${base[@]}" "$@" >"$log" 2>&1; then
    cat "$log"
    return 1
  fi
  cat "$log"
  offline -chdir="$dir" show -json "$work/$name.tfplan" > "$work/$name.json"
  python3 tests/check-plan.py "$work/$name.json" "$mode" "$type"
}
plan_expected root . "$attach" System "$attach" "${existing[@]}"
plan_expected basic "$work/basic" "$attach" System "$region" "${existing[@]}"
plan_expected complete-existing "$work/complete" "$attach" System "$region" "$attach" "${existing[@]}"
plan_expected complete-new "$work/complete" "$create" Custom "$region" "$create" "${custom[@]}"
check_moves() {
  local name="$1" dir="$2"
  shift 2
  python3 tests/seed-old-example-state.py "$work/$name.json" "$work/$name.old.tfstate"
  offline -chdir="$dir" plan -input=false -refresh=false -lock=false -no-color \
    -state="$work/$name.old.tfstate" -out="$work/$name.moved.tfplan" "${base[@]}" "$@"
  offline -chdir="$dir" show -json "$work/$name.moved.tfplan" > "$work/$name.moved.json"
  python3 - "$work/$name.json" "$work/$name.moved.json" <<'PY'
import json, sys
before, after = [json.load(open(p))["resource_changes"] for p in sys.argv[1:]]
assert {r["address"] for r in after} == {r["address"] for r in before}
assert all(r["previous_address"] == "module.remediation." + r["address"]
           and r["change"]["actions"] == ["no-op"] for r in after)
PY
}
check_moves basic "$work/basic" "$region" "${existing[@]}"
check_moves complete-existing "$work/complete" "$region" "$attach" "${existing[@]}"
check_moves complete-new "$work/complete" "$region" "$create" "${custom[@]}"
plan_expected fixture-custom-existing tests/lifecycle "$attach" Custom \
  "$region" "$attach" "${existing[@]}" "-var=existing_policy_type=Custom" "-var=custom_policy_document=not-json"
plan_expected fixture-new-inactive tests/lifecycle "$create" Custom \
  "$region" "$create" "${custom[@]}" "-var=existing_policy_type=ignored"
plan_rejected fixture-no-default tests/lifecycle "No value for required variable" "$region" "${existing[@]}"
plan_rejected fixture-mode tests/lifecycle "remediation_strategy must be" "$region" "-var=remediation_strategy=auto"
plan_rejected fixture-target tests/lifecycle "target_resource_id must not be blank" "$region" "$attach" "${existing[@]}" "-var=target_resource_id= "
plan_rejected fixture-name tests/lifecycle "attach_existing requires a valid existing_policy_name" "$region" "$attach" "-var=existing_policy_type=System"
plan_rejected fixture-type tests/lifecycle "attach_existing requires" "$region" "$attach" "${existing[@]}" "-var=existing_policy_type=Wrong"
plan_rejected fixture-document tests/lifecycle "requires IAM policy JSON" "$region" "$create" "-var=custom_policy_name=offline-new"
plan_rejected fixture-empty-statement tests/lifecycle "requires IAM policy JSON" "$region" "$create" \
  "-var=custom_policy_name=offline-new" '-var=custom_policy_document={"Statement":[]}'
plan_rejected fixture-name-width tests/lifecycle "create_and_attach requires a valid custom_policy_name" "$region" "$create" "${custom[@]}" \
  "-var=custom_policy_name=$(python3 -c 'print("a"*65)')"
plan_rejected fixture-document-width tests/lifecycle "requires IAM policy JSON" "$region" "$create" "${custom[@]}" \
  "-var=custom_policy_document=$(python3 -c 'print("{\"Statement\":[{}]}" + " "*6144)')"
plan_rejected fixture-description tests/lifecycle "custom_policy_description must not exceed" "$region" "$create" "${custom[@]}" \
  "-var=custom_policy_description=$(python3 -c 'print("a"*129)')"

echo "Offline checks passed for both IAM remediation modes."
