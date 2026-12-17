#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=../lib/secret_guard.sh
. "$SCRIPT_DIR/../lib/secret_guard.sh"

pass=0
fail=0

ok() { pass=$((pass + 1)); printf 'ok - %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf 'not ok - %s\n' "$1" >&2; }

assert_clean() {
  local label="$1"
  local content="$2"
  if scan_text "$label" "$content" "" >/dev/null 2>&1; then
    ok "$label"
  else
    bad "$label"
  fi
}

assert_clean_allow() {
  local label="$1"
  local content="$2"
  local allow="$3"
  if scan_text "$label" "$content" "$allow" >/dev/null 2>&1; then
    ok "$label"
  else
    bad "$label"
  fi
}

assert_blocked() {
  local label="$1"
  local content="$2"
  if scan_text "$label" "$content" "" >/dev/null 2>&1; then
    bad "$label"
  else
    ok "$label"
  fi
}

test_clean_text() {
  assert_clean "clean text passes" "DEBUG=true
NAME=demo"
}

test_generic_assignment() {
  local value
  value=$(printf 'x%.0s' {1..16})
  assert_blocked "generic assignment blocks" "api_key = '$value'"
}

test_allow_token() {
  local value
  value=$(printf 'x%.0s' {1..16})
  assert_clean_allow "allow token suppresses finding" "api_key = 'example-$value'" "example"
}

test_private_key_header() {
  local header="-----BEGIN "
  header+="PRIVATE KEY-----"
  assert_blocked "private key header blocks" "$header"
}

test_should_scan() {
  if should_scan ".env"; then ok "env file is scanned"; else bad "env file is scanned"; fi
  if should_scan "config/settings.toml"; then ok "toml file is scanned"; else bad "toml file is scanned"; fi
  if should_scan "config/settings.yaml"; then ok "yaml file is scanned"; else bad "yaml file is scanned"; fi
  if should_scan "config/guard.conf"; then ok "conf file is scanned"; else bad "conf file is scanned"; fi
  if should_scan "photo.png"; then bad "png file is skipped"; else ok "png file is skipped"; fi
}

test_scan_file() {
  local tmp
  tmp=$(mktemp)
  printf '%s\n' "token = 'abcdefghijklmnop'" > "$tmp"
  if scan_file "$tmp" "" >/dev/null 2>&1; then
    bad "scan_file reads disk file"
  else
    ok "scan_file reads disk file"
  fi
  rm -f "$tmp"
}

test_is_allowed_line() {
  if is_allowed_line "token = example-value" "example"; then
    ok "allow matcher is case-insensitive"
  else
    bad "allow matcher is case-insensitive"
  fi
  if is_allowed_line "token = EXAMPLE-value" "example"; then
    ok "allow matcher lowercases input"
  else
    bad "allow matcher lowercases input"
  fi
}

main() {
  test_clean_text
  test_generic_assignment
  test_allow_token
  test_private_key_header
  test_should_scan
  test_scan_file
  test_is_allowed_line
  printf '\n%d passed, %d failed\n' "$pass" "$fail"
  if ((fail > 0)); then
    return 1
  fi
  return 0
}

main "$@"
