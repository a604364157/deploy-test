#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
for name in main.tf variables.tf outputs.tf versions.tf; do
  cp "$repo/$name" "$repo/deploy/$name"
done
