#!/usr/bin/env bash
set -euo pipefail

ap_language() {
  local lang="${AP_LANGUAGE:-}"
  if [ -z "$lang" ] && [ -f platform.toml ]; then
    lang=$(sed -n 's/^language = "\(.*\)"/\1/p' platform.toml | head -1)
  fi
  printf '%s' "$lang"
}

ap_type() {
  local type_="${AP_TYPE:-}"
  if [ -z "$type_" ] && [ -f platform.toml ]; then
    type_=$(sed -n 's/^type = "\(.*\)"/\1/p' platform.toml | head -1)
  fi
  printf '%s' "$type_"
}

ap_version_ge() {
  [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]
}

ap_php_pinned() {
  local constraint="" version=""
  if [ -f .php-version ]; then
    version=$(grep -oE '[0-9]+\.[0-9]+' .php-version | head -1 || true)
  elif [ -f composer.json ]; then
    if command -v jq >/dev/null 2>&1; then
      constraint=$(jq -r '.config.platform.php // .require.php // ""' composer.json)
    elif command -v php >/dev/null 2>&1; then
      constraint=$(php -r '$j = json_decode(file_get_contents("composer.json"), true); echo $j["config"]["platform"]["php"] ?? $j["require"]["php"] ?? "";')
    fi
    version=$(printf '%s' "$constraint" | grep -oE '[0-9]+\.[0-9]+' | head -1 || true)
  fi
  printf '%s' "$version"
}

ap_php_version() {
  local pinned
  pinned=$(ap_php_pinned)
  printf '%s' "${pinned:-${AP_PHP_DEFAULT:-8.6}}"
}

ap_jvm_build() {
  if [ -f pom.xml ]; then
    printf maven
  elif [ -f build.gradle.kts ] || [ -f build.gradle ] || [ -f settings.gradle.kts ] || [ -f settings.gradle ]; then
    printf gradle
  else
    printf maven
  fi
}

ap_gradle() {
  if [ -x ./gradlew ]; then printf './gradlew --no-daemon'; else printf 'gradle --no-daemon'; fi
}
