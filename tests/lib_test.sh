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

exit $fail
