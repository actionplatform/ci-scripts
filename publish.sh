#!/usr/bin/env bash
# Build and publish a library for the registry the platform named. The platform
# dispatches the publish workflow on the release tag with AP_VERSION and
# AP_REGISTRY (the scope: pypi, testpypi, npm, npm-next…); the pipeline holds
# the credentials.
set -euo pipefail
. "$(dirname "$0")/lib.sh"

lang=$(ap_language)
version="${AP_VERSION:?AP_VERSION is the release to publish}"
registry="${AP_REGISTRY:-}"

if [ -f LAST_VERSION ] && [ "$(tr -d '[:space:]' < LAST_VERSION)" != "$version" ]; then
  echo "error: LAST_VERSION is $(cat LAST_VERSION), not $version — publish runs on the release tag" >&2
  exit 1
fi

run() { echo "+ $*"; "$@"; }

json_field() {
  python3 -c 'import json, sys; print(json.load(sys.stdin)[sys.argv[1]])' "$1"
}

pypi_oidc_token() {
  local host="$1" oidc audience
  if [ -n "${PYPI_ID_TOKEN:-}" ]; then
    oidc="$PYPI_ID_TOKEN"
  elif [ -n "${ACTIONS_ID_TOKEN_REQUEST_URL:-}" ] && [ -n "${ACTIONS_ID_TOKEN_REQUEST_TOKEN:-}" ]; then
    audience=$(curl -fsS "https://$host/_/oidc/audience" | json_field audience)
    oidc=$(curl -fsS -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=$audience" | json_field value)
  else
    return 1
  fi
  printf '{"token": "%s"}' "$oidc" | curl -fsS -X POST -H 'Content-Type: application/json' --data-binary @- "https://$host/_/oidc/mint-token" | json_field token
}

mask() {
  [ "${GITHUB_ACTIONS:-}" = true ] && echo "::add-mask::$1"
  return 0
}

case "$lang" in
  python)
    run poetry build
    case "$registry" in
      testpypi) url="https://test.pypi.org/legacy/" ;;
      *)        url="https://upload.pypi.org/legacy/" ;;
    esac
    token="${PYPI_TOKEN:-}"
    if [ -z "$token" ]; then
      oidc_host="pypi.org"
      [ "$registry" = testpypi ] && oidc_host="test.pypi.org"
      token=$(pypi_oidc_token "$oidc_host") || {
        echo "error: no PYPI_TOKEN and no OIDC token for trusted publishing (GitHub: permissions id-token: write; GitLab: id_tokens PYPI_ID_TOKEN with aud pypi)" >&2
        exit 1
      }
      mask "$token"
      echo "trusted publishing: minted a PyPI token on $oidc_host"
    fi
    run poetry config repositories.ap-target "$url"
    echo "+ poetry publish -r ap-target"
    POETRY_PYPI_TOKEN_AP_TARGET="$token" poetry publish -r ap-target --no-interaction
    ;;
  node)
    if grep -q '"build"' package.json; then run npm run build; fi
    case "$registry" in
      npm|"") tag="latest" ;;
      npm-*)  tag="${registry#npm-}" ;;
      *)      tag="$registry" ;;
    esac
    if [ -n "${NODE_AUTH_TOKEN:-}" ]; then
      npm config set "//registry.npmjs.org/:_authToken" '${NODE_AUTH_TOKEN}'
    fi
    run npm publish --provenance --access public --tag "$tag"
    ;;
  rust)
    run cargo publish --locked
    ;;
  ruby)
    run gem build
    run gem push ./*-"$version".gem
    ;;
  java|kotlin)
    if [ "$(ap_jvm_build)" = gradle ]; then
      run $(ap_gradle) publish -Pversion="$version"
    else
      run mvn -B -q -DskipTests deploy
    fi
    ;;
  csharp)
    run dotnet pack -c Release -p:Version="$version" -o dist
    source="${NUGET_SOURCE:-https://api.nuget.org/v3/index.json}"
    echo "+ dotnet nuget push dist/*.nupkg --source $source"
    dotnet nuget push "dist/*.nupkg" --api-key "${NUGET_API_KEY:?NUGET_API_KEY is the NuGet API key}" --source "$source" --skip-duplicate
    ;;
  elixir)
    : "${HEX_API_KEY:?HEX_API_KEY is the Hex API key}"
    run mix hex.publish --yes
    ;;
  scala)
    if grep -qs 'sbt-ci-release' project/plugins.sbt; then
      run sbt -batch ci-release
    elif grep -qs 'sbt-pgp' project/plugins.sbt; then
      run sbt -batch "set ThisBuild / version := \"$version\"" publishSigned
    else
      run sbt -batch "set ThisBuild / version := \"$version\"" publish
    fi
    ;;
  go)
    module=$(go list -m)
    echo "go: the tag is the release; asking the module proxy for $module@v$version"
    curl -fsS "https://proxy.golang.org/${module}/@v/v${version}.info" || echo "the proxy will pick the tag up on first request"
    ;;
  php)
    echo "php: the tag is the release; Packagist reads it from the repository"
    ;;
  swift)
    echo "swift: publishing to a registry is not supported; Swift Package Manager resolves the tag v$version from the repository"
    ;;
  *)
    echo "error: no publish step for language ${lang:-none (set AP_LANGUAGE)}" >&2
    exit 1
    ;;
esac
