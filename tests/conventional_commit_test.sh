#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/conventional-commit.sh"
fail=0

run_case() {
  local want="$1" what="$2" message="$3" dir got
  dir=$(mktemp -d)

  (
    cd "$dir"
    git init -q
    git config user.email t@example.com
    git config user.name t
    git commit -q --allow-empty -m "chore: base"
    git commit -q --allow-empty -m "$message"
    AP_BASE=HEAD~1 "$script" >/dev/null 2>&1
  ) && got=0 || got=1
  rm -rf "$dir"

  if [ "$want" = "$got" ]; then echo "ok   $what"; else echo "FAIL $what: want $want, got $got"; fail=1; fi
}

run_case 0 "clean commit passes" "feat: add login"
run_case 1 "ai tool name fails" "feat: add login with Claude"
run_case 1 "generated with fails" $'feat: add login\n\nGenerated with a tool'
run_case 1 "ai co-author trailer fails" $'feat: add login\n\nCo-Authored-By: Helper <noreply@anthropic.com>'
run_case 0 "human co-author passes" $'feat: add login\n\nCo-Authored-By: Maria <maria@example.com>'
dependabot='Co-authored-by: dependabot[bot] <49699333+dependabot[bot]@users.noreply.github.com>'
run_case 0 "dependabot co-author passes" "ci: bump actions/checkout"$'\n\n'"$dependabot"
run_case 1 "ai co-author beside dependabot fails" "ci: bump actions/checkout"$'\n\n'"$dependabot"$'\nCo-authored-by: Copilot <175728472+Copilot@users.noreply.github.com>'
run_case 1 "dependabot name with another email fails" $'ci: bump actions/checkout\n\nCo-authored-by: dependabot[bot] <bot@example.com>'
run_case 1 "other bot co-author fails" $'ci: bump actions/checkout\n\nCo-authored-by: helper[bot] <1+helper[bot]@users.noreply.github.com>'
run_case 1 "text after dependabot trailer fails" "ci: bump actions/checkout"$'\n\n'"$dependabot and Claude"
run_case 1 "non conventional fails" "added login"

exit $fail
