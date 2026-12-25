#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
actual=$(mktemp)
reset_actual=$(mktemp)
offset_actual=$(mktemp)
cache=$(mktemp -d)
trap 'rm -f "$actual" "$reset_actual" "$offset_actual"; rm -rf "$cache"' EXIT
now=1767225600
jq -r --argjson now "$now" --argjson offset 0 -f usage.jq tests/fixtures/usage.json >"$actual"
cmp tests/expected.tsv "$actual"
jq -r --argjson now "$now" --argjson offset 0 -f usage.jq tests/fixtures/resets.json >"$reset_actual"
cmp tests/expected_resets.tsv "$reset_actual"
jq -r --argjson now "$now" --argjson offset 3600 -f usage.jq tests/fixtures/resets.json >"$offset_actual"
cmp tests/expected_resets_utc_plus_one.tsv "$offset_actual"
printf 'usage fixture tests passed\n'
if command -v lua >/dev/null 2>&1; then
  lua tests/selection_test.lua
  TEST_CACHE="$cache" TEST_PACKAGE="$PWD" TEST_JQ="$(command -v jq)" lua tests/runtime_test.lua
else
  printf 'selection tests skipped (Lua CLI not installed; run tests/selection_test.lua with Lua 5.4)\n'
fi
