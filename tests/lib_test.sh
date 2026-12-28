#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../lib.sh"

fail=0
expect() {
  local want="$1" got="$2" what="$3"
  if [ "$want" = "$got" ]; then echo "ok   $what"; else echo "FAIL $what: want '$want', got '$got'"; fail=1; fi
}

php_case() {
  local dir file="$1" content="$2"
  dir=$(mktemp -d)
  [ -n "$file" ] && printf '%s\n' "$content" > "$dir/$file"
  (cd "$dir" && ${fn:-ap_php_version})
  rm -rf "$dir"
}

expect 8.4 "$(php_case .php-version 8.4.1)" "php from .php-version"
expect 8.3 "$(php_case composer.json '{"require": {"php": "^8.2"}, "config": {"platform": {"php": "8.3.0"}}}')" "php from config.platform.php"
expect 8.2 "$(php_case composer.json '{"require": {"php": "^8.2 || ^8.3"}}')" "php from the lower bound of require.php"
expect 8.3 "$(php_case composer.json '{"require": {"php": ">=8.3"}}')" "php from a >= constraint"
expect 8.6 "$(php_case composer.json '{"require": {"ext-json": "*"}}')" "php default without a constraint"
expect 8.6 "$(php_case '' '')" "php default without files"

expect "" "$(fn=ap_php_pinned php_case composer.json '{"require": {"ext-json": "*"}}')" "php pins nothing without a constraint"
expect 8.3 "$(fn=ap_php_pinned php_case composer.json '{"require": {"php": ">=8.3"}}')" "php pinned by require.php"

ap_version_ge 8.6 8.3 && echo "ok   8.6 >= 8.3" || { echo "FAIL 8.6 >= 8.3"; fail=1; }
ap_version_ge 8.2 8.3 && { echo "FAIL 8.2 >= 8.3"; fail=1; } || echo "ok   8.2 < 8.3"
ap_version_ge 8.10 8.9 && echo "ok   8.10 >= 8.9" || { echo "FAIL 8.10 >= 8.9"; fail=1; }

value_case() {
  local fn="$1" dir
  shift
  dir=$(mktemp -d)
  [ -n "${file:-}" ] && printf '%s\n' "$file" > "$dir/platform.toml"
  (cd "$dir" && export "$@" && "$fn")
  rm -rf "$dir"
}

project=$'[project]\ntype = "web"\nlanguage = "node"'

expect go "$(value_case ap_language AP_LANGUAGE=go)" "language from AP_LANGUAGE without a file"
expect docs "$(value_case ap_type AP_TYPE=docs)" "type from AP_TYPE without a file"
expect "" "$(value_case ap_language AP_LANGUAGE=)" "no language without a file or a variable"
expect go "$(file=$project value_case ap_language AP_LANGUAGE=go)" "AP_LANGUAGE wins over the file"
expect node "$(file=$project value_case ap_language AP_LANGUAGE=)" "an older app keeps the language of its file"
expect web "$(file=$project value_case ap_type AP_TYPE=)" "an older app keeps the type of its file"

exit $fail
