#!/bin/zsh
set -euo pipefail

project_dir="$(cd "$(dirname "$0")/.." && pwd)"
source_path="$project_dir/Resources/AppIconSource.png"
iconset_path="$project_dir/Resources/AppIcon.iconset"
output_path="$project_dir/Resources/AppIcon.icns"

if [[ ! -f "$source_path" ]]; then
  echo "Missing icon source: $source_path" >&2
  exit 1
fi

mkdir -p "$iconset_path"
sips -z 16 16 "$source_path" --out "$iconset_path/icon_16x16.png" >/dev/null
sips -z 32 32 "$source_path" --out "$iconset_path/icon_16x16@2x.png" >/dev/null
sips -z 32 32 "$source_path" --out "$iconset_path/icon_32x32.png" >/dev/null
sips -z 64 64 "$source_path" --out "$iconset_path/icon_32x32@2x.png" >/dev/null
sips -z 128 128 "$source_path" --out "$iconset_path/icon_128x128.png" >/dev/null
sips -z 256 256 "$source_path" --out "$iconset_path/icon_128x128@2x.png" >/dev/null
sips -z 256 256 "$source_path" --out "$iconset_path/icon_256x256.png" >/dev/null
sips -z 512 512 "$source_path" --out "$iconset_path/icon_256x256@2x.png" >/dev/null
sips -z 512 512 "$source_path" --out "$iconset_path/icon_512x512.png" >/dev/null
sips -z 1024 1024 "$source_path" --out "$iconset_path/icon_512x512@2x.png" >/dev/null

iconutil --convert icns --output "$output_path" "$iconset_path"
echo "$output_path"
