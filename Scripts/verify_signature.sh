#!/bin/zsh
set -euo pipefail

project_dir="$(cd "$(dirname "$0")/.." && pwd)"
app_path="$project_dir/.build/ibar_new.app"
expected_authority='Authority=ibar_new Local Development'

codesign --verify --deep --strict "$app_path"
signature_details="$(codesign -dv --verbose=4 "$app_path" 2>&1)"
actual_requirement="$(codesign -dr - "$app_path" 2>&1 | tail -1)"

if [[ "$signature_details" != *"$expected_authority"* ]]; then
  echo "FAIL: expected local development signing authority" >&2
  exit 1
fi

if [[ "$actual_requirement" == *"cdhash"* ]]; then
  echo "FAIL: designated requirement is tied to a binary hash" >&2
  exit 1
fi

echo "PASS: stable certificate-backed signature"
