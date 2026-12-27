#!/usr/bin/env bash
# Fail when a commit in the range does not follow Conventional Commits 1.0.0.
#   AP_BASE=<sha|ref> AP_TYPES="feat|fix|..." scripts/conventional-commit.sh
set -euo pipefail

base="${AP_BASE:?set AP_BASE (base ref or sha)}"
types="${AP_TYPES:-feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert}"
pattern="^(${types})(\([a-z0-9._/-]+\))?!?: .+"
ai_pattern='(claude|codex|gemini|chatgpt|copilot|openai|anthropic|generated (with|by)|ai[- ]assisted|co-authored-by:.*(\bai\b|bot\b))'
ai_address_pattern='(^|[^[:alnum:]._%+-])((noreply|no-reply)@([a-z0-9-]+\.)*(anthropic|openai)\.com|cursoragent@cursor\.com|([0-9]+\+)?(claude|copilot|codex|cursor|gemini-code-assist|chatgpt-codex-connector|devin-ai-integration|google-labs-jules)(\[bot\])?@users\.noreply\.github\.com)($|[^[:alnum:]_-])'
email_pattern="[[:alnum:]._%+'-]+(\[bot\])?@([[:alnum:]_-]+\.)+[[:alpha:]]{2,}"
dependabot_trailer='Co-authored-by: dependabot[bot] <49699333+dependabot[bot]@users.noreply.github.com>'
bad=0

while IFS= read -r line; do
  [ -z "$line" ] && continue
  printf '%s' "$line" | grep -Eq '^Merge ' && continue
  if ! printf '%s' "$line" | grep -Eq "$pattern"; then
    echo "::error::not a conventional commit: $line" >&2
    bad=1
  fi
done < <(git log --format=%s "${base}..HEAD")

while IFS= read -r sha; do
  [ -z "$sha" ] && continue
  message=$(git show -s --format=%B "$sha" | grep -Fvx -e "$dependabot_trailer" || true)

  words=$(sed -E "s/${email_pattern}/ /g" <<<"$message")

  if grep -Eiq "$ai_address_pattern" <<<"$message" || grep -Eiq "$ai_pattern" <<<"$words"; then
    echo "::error::commit ${sha:0:7} mentions AI or an AI tool or carries an AI Co-Authored-By trailer; remove it" >&2
    bad=1
  fi
done < <(git log --format=%H "${base}..HEAD")

exit $bad
