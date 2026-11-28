#!/usr/bin/env bash
set -euo pipefail
release="$(cd "$(dirname "$0")/.." && pwd)/release.sh"

dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
git init -q --bare "$dir/origin.git"
git clone -q "$dir/origin.git" "$dir/work" 2>/dev/null
cd "$dir/work"
git checkout -q -b main
printf 'version = "0.0.0"\n' > pyproject.toml
printf '0.0.0\n' > LAST_VERSION
git add . && git -c user.name=t -c user.email=t@t commit -qm "chore: init" && git push -q origin main

AP_TAG=v1.2.3 AP_FILES="pyproject.toml missing.py" AP_BRANCH=main "$release"

fail=0
[ "$(cat LAST_VERSION)" = "1.2.3" ] && echo "ok   LAST_VERSION" || { echo "FAIL LAST_VERSION"; fail=1; }
grep -q '^version = "1.2.3"' pyproject.toml && echo "ok   pyproject.toml" || { echo "FAIL pyproject.toml"; fail=1; }
[ "$(git log -1 --format=%s origin/main)" = "chore(release): 1.2.3" ] && echo "ok   pushed" || { echo "FAIL pushed"; fail=1; }
exit $fail
