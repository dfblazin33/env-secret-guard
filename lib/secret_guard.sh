# shellcheck shell=bash

# Scanner core for the env secret guard. This file is sourced by the hook and tests.

SECRET_GUARD_VERSION="0.1.0"

PATTERN_NAMES=(
  "aws_access_key_id"
  "private_key_block"
  "slack_token"
  "generic_assignment"
)

PATTERN_REGEX=(
  'AKIA[0-9A-Z]{16}'
  '-----BEGIN [A-Z ]*PRIVATE KEY-----'
  'xox[baprs]-[0-9A-Za-z-]{10,}'
  '(api[_-]?key|secret|token|password)[[:space:]]*[:=].*[A-Za-z0-9_./+=-]{12,}'
)

should_scan() {
  local file="${1:-}"
  case "$file" in
    *.env|*.env.*|*.sh|*.bash|*.json|*.toml|*.yml|*.yaml|*.conf|*.ini|*.py|*.js|*.ts|*.go|*.rs|*.sol)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

is_allowed_line() {
  local line="${1:-}"
  local allow="${2:-}"
  local lower token
  if [[ -z "$allow" ]]; then
    return 1
  fi
  lower=$(printf '%s' "$line" | tr '[:upper:]' '[:lower:]')
  for token in ${allow//,/ }; do
    [[ -z "$token" ]] && continue
    token=$(printf '%s' "$token" | tr '[:upper:]' '[:lower:]')
    if [[ "$lower" == *"$token"* ]]; then
      return 0
    fi
  done
  return 1
}

scan_text() {
  local label="${1:-stdin}"
  local content="${2:-}"
  local allow="${3:-}"
  local line_no=0
  local line pattern name status=0
  local i
  while IFS= read -r line || [[ -n "$line" ]]; do
    line_no=$((line_no + 1))
    if is_allowed_line "$line" "$allow"; then
      continue
    fi
    for i in "${!PATTERN_NAMES[@]}"; do
      name="${PATTERN_NAMES[$i]}"
      pattern="${PATTERN_REGEX[$i]}"
      if printf '%s\n' "$line" | grep -E -i -q -e "$pattern"; then
        printf '%s:%d: %s\n' "$label" "$line_no" "$name" >&2
        status=1
      fi
    done
  done <<< "$content"
  return "$status"
}

scan_file() {
  local file="${1:-}"
  local allow="${2:-}"
  local content
  if [[ ! -f "$file" ]]; then
    return 0
  fi
  content=$(cat -- "$file") || return 0
  scan_text "$file" "$content" "$allow"
}

scan_staged_file() {
  local file="${1:-}"
  local allow="${2:-}"
  local content
  content=$(git show ":$file" 2>/dev/null) || return 0
  scan_text "$file" "$content" "$allow"
}

print_usage() {
  cat <<'USAGE'
Usage: hooks/pre-commit [--help] [--version] [--staged]

Environment:
  SECRET_GUARD_MODE=block|warn   default: block
  SECRET_GUARD_ALLOW=word,word   skip lines containing a word
USAGE
}

print_version() {
  printf 'secret-guard %s\n' "$SECRET_GUARD_VERSION"
}
