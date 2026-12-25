#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
actual=$(mktemp)
cache=$(mktemp -d)
trap 'rm -f "$actual"; rm -rf "$cache"' EXIT
jq -r -f usage.jq tests/fixtures/usage.json >"$actual"
cmp tests/expected.tsv "$actual"
printf 'usage fixture tests passed\n'
if command -v lua >/dev/null 2>&1; then
  lua tests/selection_test.lua
  TEST_CACHE="$cache" TEST_PACKAGE="$PWD" TEST_JQ="$(command -v jq)" lua tests/runtime_test.lua
else
  printf 'selection tests skipped (Lua CLI not installed; run tests/selection_test.lua with Lua 5.4)\n'
fi
