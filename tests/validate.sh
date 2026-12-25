#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
address='module.remediation.volcenginecc_iam_user.target["verified"]'
args=(--preview --strategy attach_existing --user-name offline-user --verified-user-name offline-user \
  --import-id offline-user --address "$address" --verified-address "$address")
preview() { python3 "$root/scripts/preview-user-import.py" "${args[@]}" "$@"; }
result="$(preview --ownership unmanaged)"
grep -F "to = $address" <<<"$result"
grep -F 'id = "offline-user"' <<<"$result"
[[ -z "$(preview --ownership current)" ]]
reject() {
  local expected="$1" output
  shift
  if output="$(preview "$@" 2>&1)"; then
    echo "Preview unexpectedly accepted: $*" >&2
    exit 1
  fi
  grep -F "$expected" <<<"$output"
}
reject "ownership conflict" --ownership other
reject "ownership conflict" --ownership unknown
reject 'must match the account' --ownership unmanaged --verified-user-name wrong-user
reject "must equal the verified UserName" --ownership unmanaged --import-id 123456
reject "must be the verified" --ownership unmanaged --address 'volcenginecc_iam_user.other'
reject "must be the verified" --ownership unmanaged --address $'volcenginecc_iam_user.target\nid = "bad"'
