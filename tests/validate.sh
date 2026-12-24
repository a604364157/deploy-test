#!/usr/bin/env bash
set -euo pipefail
if [[ $# != 2 ]]; then
  echo "Usage: tests/validate.sh /absolute/path/to/terraform /absolute/path/to/provider-mirror" >&2
  exit 2
fi
repo="$(cd "$(dirname "$0")/.." && pwd)"
terraform="$1"
mirror="$2"
[[ "$terraform" = /* && -x "$terraform" && "$mirror" = /* && -d "$mirror" ]]
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/home"
case "$(uname -s)" in
  Darwin) isolate=(/usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network-outbound (remote ip))(deny network-inbound (local ip))') ;;
  Linux) isolate=(unshare --user --map-root-user --net --) ;;
  *) echo "No supported network isolation; tests were not run." >&2; exit 2 ;;
esac
env -i PATH="$PATH" HOME="$tmp/home" LC_ALL=C.UTF-8 TF_IN_AUTOMATION=1 CHECKPOINT_DISABLE=1 VOLCENGINE_REGION=cn-beijing \
  VOLCENGINE_ACCESS_KEY=offline-fixture VOLCENGINE_SECRET_KEY=offline-fixture \
  "${isolate[@]}" python3 "$repo/tests/check_offline.py" "$repo" "$tmp" "$terraform" "$mirror"
