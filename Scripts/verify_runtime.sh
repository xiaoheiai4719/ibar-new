#!/bin/zsh
set -euo pipefail

project_dir="$(cd "$(dirname "$0")/.." && pwd)"
app_path="$project_dir/.build/ibar_new.app"
executable_path="$app_path/Contents/MacOS/ibar_new"
temporary_dir="$(mktemp -d "${TMPDIR:-/tmp}/ibar-runtime.XXXXXX")"
probe_path="$temporary_dir/runtime-probe"
test_pid=""

cleanup() {
  local exit_code=$?
  if [[ -n "$test_pid" ]] && kill -0 "$test_pid" 2>/dev/null; then
    "$probe_path" post dev.codex.ibar_new.useNormal 2>/dev/null || true
    "$probe_path" post dev.codex.ibar_new.collapse 2>/dev/null || true
    kill "$test_pid" 2>/dev/null || true
    wait "$test_pid" 2>/dev/null || true
  fi
  rm -rf "$temporary_dir"
  return "$exit_code"
}
trap cleanup EXIT INT TERM

cd "$project_dir"
./Scripts/build_app.sh >/dev/null
swiftc Scripts/RuntimeProbe.swift -o "$probe_path"

if pgrep -f "^${executable_path} --ui-testing$" >/dev/null; then
  echo "A runtime verification instance is already running." >&2
  exit 1
fi

"$executable_path" --ui-testing >"$temporary_dir/app.log" 2>&1 &
test_pid=$!

for _ in {1..40}; do
  if ! kill -0 "$test_pid" 2>/dev/null; then
    echo "The test app exited before creating its menu bar items." >&2
    cat "$temporary_dir/app.log" >&2
    exit 1
  fi
  if "$probe_path" inspect "$test_pid" collapsed >/dev/null 2>&1; then
    break
  fi
  sleep 0.1
done

"$probe_path" post dev.codex.ibar_new.useNormal
sleep 0.15
"$probe_path" post dev.codex.ibar_new.collapse
sleep 0.15
"$probe_path" inspect "$test_pid" collapsed
"$probe_path" post dev.codex.ibar_new.toggleHidden
sleep 0.25
"$probe_path" inspect "$test_pid" hidden
"$probe_path" post dev.codex.ibar_new.toggleHidden
sleep 0.25
"$probe_path" inspect "$test_pid" collapsed
"$probe_path" post dev.codex.ibar_new.refreshLayout
sleep 0.6
"$probe_path" inspect "$test_pid" collapsed
"$probe_path" post dev.codex.ibar_new.showHidden
sleep 0.25
"$probe_path" inspect "$test_pid" hidden
"$probe_path" post dev.codex.ibar_new.showAll
sleep 0.25
"$probe_path" inspect "$test_pid" all
"$probe_path" post dev.codex.ibar_new.collapse
sleep 0.2
"$probe_path" post dev.codex.ibar_new.useAggregate
sleep 0.15
"$probe_path" post dev.codex.ibar_new.togglePrimary
sleep 0.4
"$probe_path" inspect "$test_pid" aggregate
"$probe_path" post dev.codex.ibar_new.togglePrimary
sleep 0.2
"$probe_path" inspect "$test_pid" collapsed
"$probe_path" post dev.codex.ibar_new.togglePrimary
sleep 0.3
"$probe_path" post dev.codex.ibar_new.openSelfFromBar
sleep 0.4
"$probe_path" inspect "$test_pid" settings

echo "Runtime verification passed."
