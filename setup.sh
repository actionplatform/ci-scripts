#!/usr/bin/env bash
# Install dependencies for the project language. The toolchain itself comes from
# the CI image (GitLab/Bitbucket/Jenkins) or from setup-* actions (GitHub).
set -euo pipefail
. "$(dirname "$0")/lib.sh"

install_composer() {
  if command -v apt-get >/dev/null && [ "$(id -u)" = 0 ]; then
    command -v git >/dev/null && command -v unzip >/dev/null || { apt-get update -qq && apt-get install -y -qq git unzip >/dev/null; }
  fi
  local bin=/usr/local/bin
  [ -w "$bin" ] || { bin="$HOME/.local/bin"; mkdir -p "$bin"; }
  local url=https://getcomposer.org/download/latest-stable/composer.phar
  curl -fsSL "$url" -o "$bin/composer"
  echo "$(curl -fsSL "$url.sha256")  $bin/composer" | sha256sum -c -
  chmod +x "$bin/composer"
  case ":$PATH:" in *":$bin:"*) ;; *) export PATH="$bin:$PATH" ;; esac
}

lang=$(ap_language)
install="${AP_INSTALL:-true}"
echo "language=${lang:-none} install=$install"
[ "$install" = "true" ] || exit 0
[ -n "$lang" ] || { echo "no language (set AP_LANGUAGE): nothing to install"; exit 0; }

case "$lang" in
  python)
    command -v poetry >/dev/null || pip install "poetry>=1.8.0" poetry-plugin-export
    poetry install --with dev,code-quality 2>/dev/null || poetry install
    ;;
  go)   go mod download ;;
  node) if [ -f package-lock.json ]; then npm ci; else npm install; fi ;;
  php)
    have=$(php -r 'echo PHP_MAJOR_VERSION . "." . PHP_MINOR_VERSION;')
    want=$(ap_php_pinned)
    echo "php: project needs ${want:-nothing pinned}, runtime is $have"
    if [ -n "$want" ] && ! ap_version_ge "$have" "$want"; then
      echo "error: PHP $have is older than $want (.php-version or composer.json): use PHP $want, e.g. the image php:$want-cli" >&2
      exit 1
    fi
    command -v composer >/dev/null || install_composer
    composer install --no-interaction --prefer-dist
    ;;
  java|kotlin)
    if [ "$(ap_jvm_build)" = gradle ]; then $(ap_gradle) dependencies >/dev/null; else mvn -B -q dependency:resolve; fi
    ;;
  rust)
    if command -v rustup >/dev/null; then rustup component add rustfmt clippy >/dev/null; fi
    cargo fetch
    ;;
  ruby) bundle install --jobs 4 ;;
  csharp) dotnet restore ;;
  elixir)
    mix local.hex --force
    mix local.rebar --force
    mix deps.get
    ;;
  swift) swift package resolve ;;
  scala) sbt -batch update ;;
  *)    echo "error: unknown language $lang" >&2; exit 1 ;;
esac
