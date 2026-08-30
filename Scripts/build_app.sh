#!/bin/zsh
set -euo pipefail

project_dir="$(cd "$(dirname "$0")/.." && pwd)"
configuration="${1:-release}"

cd "$project_dir"
"$project_dir/Scripts/build_icon.sh" >/dev/null
swift build -c "$configuration" --product ibar_new

binary_path="$(swift build -c "$configuration" --show-bin-path)/ibar_new"
app_path="$project_dir/.build/ibar_new.app"
contents_path="$app_path/Contents"

mkdir -p "$contents_path/MacOS" "$contents_path/Resources"
cp "$binary_path" "$contents_path/MacOS/ibar_new"
cp "$project_dir/Resources/Info.plist" "$contents_path/Info.plist"
cp "$project_dir/Resources/AppIcon.icns" "$contents_path/Resources/AppIcon.icns"

local_signing_identity="ibar_new Local Development"
login_keychain="$(security default-keychain -d user | tr -d ' \"')"
if [[ -n "${CODE_SIGN_IDENTITY:-}" ]]; then
  signing_identity="$CODE_SIGN_IDENTITY"
elif security find-certificate -c "$local_signing_identity" \
  "$login_keychain" >/dev/null 2>&1; then
  signing_identity="$local_signing_identity"
else
  signing_identity="-"
fi

codesign --force --deep --timestamp=none --sign "$signing_identity" \
  --entitlements "$project_dir/Resources/iBar.entitlements" \
  "$app_path"

echo "Code signing identity: $signing_identity" >&2
echo "$app_path"
