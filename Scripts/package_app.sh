#!/bin/zsh
set -euo pipefail

project_dir="$(cd "$(dirname "$0")/.." && pwd)"
app_path="$project_dir/.build/ibar_new.app"
dist_dir="$project_dir/Dist"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$project_dir/Resources/Info.plist")"
architecture="$(uname -m)"
base_name="ibar_new-${version}-macos-${architecture}"
dmg_path="$dist_dir/${base_name}.dmg"
zip_path="$dist_dir/${base_name}.zip"
staging_dir="$(mktemp -d "${TMPDIR:-/tmp}/ibar-package.XXXXXX")"

cleanup() {
  rm -rf "$staging_dir"
}
trap cleanup EXIT INT TERM

mkdir -p "$dist_dir"
"$project_dir/Scripts/build_app.sh" release >/dev/null
"$project_dir/Scripts/verify_signature.sh" >/dev/null

cp -R "$app_path" "$staging_dir/ibar_new.app"
ln -s /Applications "$staging_dir/Applications"

ditto -c -k --sequesterRsrc --keepParent "$app_path" "$zip_path"
hdiutil create \
  -volname "ibar_new ${version}" \
  -srcfolder "$staging_dir" \
  -ov \
  -format UDZO \
  "$dmg_path" >/dev/null

codesign --verify --deep --strict "$app_path"
echo "$dmg_path"
echo "$zip_path"
