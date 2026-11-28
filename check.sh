#!/usr/bin/env bash
# Lint, format check and tests for the project language.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

lang=$(ap_language)
type_=$(ap_type)

mkdocs=false
[ "$type_" = "docs" ] && [ -f mkdocs.yml ] && mkdocs=true

if [ -z "${AP_CHECK:-}" ] && [ -z "$lang" ] && [ "$mkdocs" = false ]; then
  echo "no language in platform.toml and no mkdocs.yml: nothing to check"
  exit 0
fi

if [ -n "${AP_CHECK:-}" ]; then
  cmds=("$AP_CHECK")
elif [ "$mkdocs" = true ]; then
  cmds=('poetry run mkdocs build --strict')
else
case "$lang" in
  python)
    cmds=('poetry run ruff check .' 'poetry run ruff format --check .')
    [ -f .code_quality/mypy.ini ] && cmds+=('poetry run mypy --config-file .code_quality/mypy.ini .')
    cmds+=('poetry run pytest')
    ;;
  go)     cmds=('go vet ./...' 'test -z "$(gofmt -l .)"' 'go test ./...') ;;
  node)   cmds=('npm run lint' 'npm test') ;;
  php)    cmds=('composer lint' 'composer analyse' 'composer test') ;;
  java|kotlin)
    if [ "$(ap_jvm_build)" = gradle ]; then cmds=("$(ap_gradle) check"); else cmds=('mvn -B verify'); fi
    ;;
  rust)   cmds=('cargo fmt --check' 'cargo clippy -- -D warnings' 'cargo test') ;;
  ruby)   cmds=('bundle exec rubocop' 'bundle exec rspec') ;;
  csharp) cmds=('dotnet format --verify-no-changes' 'dotnet build --no-restore' 'dotnet test --no-build') ;;
  elixir)
    cmds=('mix format --check-formatted')
    grep -q ':credo' mix.exs 2>/dev/null && cmds+=('mix credo --strict')
    cmds+=('mix test')
    ;;
  swift)
    cmds=('swift build')
    [ -f .swift-format ] && cmds+=('swift format lint --strict --recursive .')
    cmds+=('swift test')
    ;;
  scala)  cmds=('sbt -batch scalafmtCheckAll' 'sbt -batch test') ;;
  *)      echo "error: no checks for language $lang" >&2; exit 1 ;;
esac
fi

for cmd in "${cmds[@]}"; do
  echo "+ $cmd"
  bash -c "$cmd"
done
