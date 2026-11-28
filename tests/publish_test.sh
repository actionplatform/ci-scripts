#!/usr/bin/env bash
set -euo pipefail
publish="$(cd "$(dirname "$0")/.." && pwd)/publish.sh"

fail=0
case_() {
  local what="$1" want_status="$2" want_out="$3" dir out status
  shift 3
  dir=$(mktemp -d)
  out=$(cd "$dir" && env "$@" "$publish" 2>&1) && status=0 || status=$?
  rm -rf "$dir"
  if [ "$status" = "$want_status" ] && printf '%s' "$out" | grep -q -- "$want_out"; then
    echo "ok   $what"
  else
    echo "FAIL $what: status $status, output: $out"
    fail=1
  fi
}

case_ "swift says registries are not supported" 0 "not supported" AP_LANGUAGE=swift AP_VERSION=1.2.3
case_ "php needs no upload" 0 "Packagist" AP_LANGUAGE=php AP_VERSION=1.2.3
case_ "elixir needs HEX_API_KEY" 1 "HEX_API_KEY" AP_LANGUAGE=elixir AP_VERSION=1.2.3 HEX_API_KEY=
case_ "unknown language fails" 1 "no publish step" AP_LANGUAGE=cobol AP_VERSION=1.2.3
case_ "AP_VERSION is required" 1 "AP_VERSION" AP_LANGUAGE=php AP_VERSION=

exit $fail
