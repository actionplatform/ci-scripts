<p align="center">
  <img src="https://raw.githubusercontent.com/actionplatform/action-platform/master/docs/assets/icon.svg" alt="Action Platform" width="120">
</p>

<h1 align="center">ci-scripts</h1>

<p align="center">
  <strong>One implementation of every CI step — setup, check, release, publish, commit lint — run unchanged by every CI.</strong>
</p>

<p align="center">
  <a href="https://github.com/actionplatform/ci-scripts/releases"><img alt="release" src="https://img.shields.io/github/v/release/actionplatform/ci-scripts?style=flat-square&logo=github&label=release&color=2ea44f"></a>
  <a href="https://github.com/actionplatform/ci-scripts/actions/workflows/test.yml"><img alt="test" src="https://img.shields.io/github/actions/workflow/status/actionplatform/ci-scripts/test.yml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=test"></a>
</p>

---

Every CI system re-implements the same steps: install the toolchain, lint, test, check commit messages, bump the version on a tag, publish to a registry. Each copy drifts, and a fix has to be made four times. **ci-scripts** is the one implementation: plain Bash, no dependencies beyond the language toolchain, run unchanged by GitHub Actions, GitLab CI, Bitbucket Pipelines and Jenkins. Fix it here, move the `v1` tag, and every project picks it up.

## What you get

| Script | Does | Env |
|--------|------|-----|
| `setup.sh` | install dependencies for the language | `AP_LANGUAGE` (default: `platform.toml`), `AP_INSTALL` |
| `check.sh` | lint + format + tests (`docs` type with `mkdocs.yml`: `mkdocs build --strict`; a `docs` project without it gets its language's checks, or none without a language; python adds mypy when `.code_quality/mypy.ini` exists) | `AP_LANGUAGE`, `AP_TYPE`, `AP_CHECK` (override) |
| `publish.sh` | build + publish a library for the registry the platform named (see [Publish](#publish)) | `AP_VERSION`, `AP_REGISTRY`, `AP_LANGUAGE` |
| `release.sh` | `LAST_VERSION` + version constants from a tag, commit back | `AP_TAG`, `AP_FILES`, `AP_BRANCH`, `AP_GIT_USER`, `AP_GIT_EMAIL` |
| `conventional-commit.sh` | Conventional Commits 1.0.0 on `AP_BASE..HEAD` | `AP_BASE`, `AP_TYPES` |
| `gitflow.sh` | rules: `branch`, `commit-msg`, `target`, `protect` — also sourced by the git hooks | `AP_KINDS`, `AP_TYPES`, `AP_PROTECTED` |
| `gitflow-pr.sh` | CI: head branch name + merge target | `AP_HEAD`, `AP_BASE`, `AP_HAS_DEVELOP`, `AP_DEFAULT_BRANCH` |
| `hooks/` | `pre-commit`, `commit-msg`, `pre-push` — bundled in the `action-platform` CLI, installed into `.git/hooks` by `action-platform install` | — |
| `lib.sh` | `ap_language`, `ap_type` (read `platform.toml`), `ap_php_pinned`, `ap_php_version`, `ap_version_ge`, `ap_jvm_build`, `ap_gradle` | `AP_PHP_DEFAULT` |

## Use it

Any CI that can run a shell can fetch the scripts at `v1` and call them:

```bash
mkdir -p .ap
curl -fsSL https://github.com/actionplatform/ci-scripts/archive/refs/tags/v1.tar.gz | tar -xz -C .ap --strip-components=1
.ap/setup.sh && .ap/check.sh
```

The language comes from `platform.toml`, or from `AP_LANGUAGE`. You rarely call the scripts by hand: the wrapper for your CI does it.

| CI | Wrapper |
|----|---------|
| GitHub Actions | [ci-github](https://github.com/actionplatform/ci-github) — composite actions |
| GitLab CI | [ci-gitlab](https://github.com/actionplatform/ci-gitlab) — `include: remote` job templates |
| Bitbucket Pipelines | [ci-bitbucket](https://github.com/actionplatform/ci-bitbucket) — a self-contained `bitbucket-pipelines.yml` |
| Jenkins | [ci-jenkins](https://github.com/actionplatform/ci-jenkins) — a shared library |

## Languages

`python`, `go`, `node`, `php`, `java`, `kotlin`, `rust`, `ruby`, `csharp`, `elixir`, `swift`, `scala`. The toolchain comes from the image (GitLab, Bitbucket, Jenkins) or from ci-github's setup action; the `Test` workflow runs every fixture in the image below.

| Language | `setup.sh` | `check.sh` | Tested image |
|----------|------------|------------|--------------|
| `python` | Poetry (installed when missing), `poetry install --with dev,code-quality` | `ruff check`, `ruff format --check`, `mypy` when `.code_quality/mypy.ini` exists, `pytest` | `python:3.14` |
| `node` | `npm ci` with a lockfile, else `npm install` | `npm run lint`, `npm test` | `node:26` |
| `go` | `go mod download` | `go vet`, `gofmt -l`, `go test` | `golang:1.27` |
| `php` | checks the runtime against `.php-version` / composer.json (see below), installs Composer when missing, `composer install` | `composer lint`, `composer analyse`, `composer test` | `php:8.3-cli`, `composer:2` |
| `java`, `kotlin` | Maven (`pom.xml`): `mvn dependency:resolve`; Gradle (`build.gradle[.kts]`, `./gradlew` when present): `dependencies` | `mvn verify`, or Gradle `check` | `maven:3-eclipse-temurin-25`, `gradle:9-jdk25` |
| `rust` | rustfmt and clippy through rustup when missing, `cargo fetch` | `cargo fmt --check`, `cargo clippy -- -D warnings`, `cargo test` | `rust:1` |
| `ruby` | `bundle install` | `rubocop`, `rspec` | `ruby:4.0` |
| `csharp` | `dotnet restore` | `dotnet format --verify-no-changes`, `dotnet build`, `dotnet test` | `mcr.microsoft.com/dotnet/sdk:10.0` |
| `elixir` | `mix deps.get` | `mix format --check-formatted`, `mix credo --strict` when `mix.exs` lists `:credo`, `mix test` | `elixir:1.20` |
| `swift` | `swift package resolve` | `swift build`, `swift format lint --strict --recursive .` when `.swift-format` exists, `swift test` | `swift:6.4` |
| `scala` | `sbt update` | `sbt scalafmtCheckAll`, `sbt test` | `sbtscala/scala-sbt:eclipse-temurin-25.0.5_8_1.13.1_3.10.1` |

PHP version: `.php-version`, else composer.json `config.platform.php`, else the lower bound of `require.php`. `setup.sh` fails when the runtime is older than that and names the image to use (`php:<version>-cli`); with nothing pinned it uses the PHP the runtime has. `ap_php_version` (the version a toolchain installer should ask for) falls back to 8.6 (`AP_PHP_DEFAULT`).

## Publish

`publish.sh` publishes a library to the registry the platform named in `AP_REGISTRY`, at `AP_VERSION`.

| Language | Registry | Runs | Credentials |
|----------|----------|------|-------------|
| `python` | PyPI, TestPyPI (`AP_REGISTRY=testpypi`) | `poetry build`, `poetry publish` | `PYPI_TOKEN`, else trusted publishing: a PyPI token minted from the CI's OIDC token (GitHub `id-token: write`; GitLab `id_tokens` as `PYPI_ID_TOKEN`, `aud: pypi`) |
| `node` | npm, dist-tag from `AP_REGISTRY` (`npm-next` → `next`) | `npm run build` when defined, `npm publish --provenance` | `NODE_AUTH_TOKEN`, else npm trusted publishing |
| `rust` | crates.io | `cargo publish --locked` | `CARGO_REGISTRY_TOKEN` |
| `ruby` | RubyGems | `gem build`, `gem push` | `GEM_HOST_API_KEY` |
| `java`, `kotlin` | Maven repository from the build | `mvn deploy`, or Gradle `publish -Pversion=<version>` | the build's own (`settings.xml`, Gradle properties) |
| `csharp` | NuGet (`NUGET_SOURCE`, default nuget.org) | `dotnet pack`, `dotnet nuget push` | `NUGET_API_KEY` |
| `elixir` | Hex | `mix hex.publish --yes` | `HEX_API_KEY` |
| `scala` | Maven Central | `sbt ci-release` with sbt-ci-release, `publishSigned` with sbt-pgp, else `publish` | the plugin's (`SONATYPE_*`, `PGP_*`) |
| `go` | module proxy | nothing to upload: asks proxy.golang.org for the tag | — |
| `php` | Packagist | nothing to upload: Packagist reads the tag | — |
| `swift` | — | not supported: there is no registry; Swift Package Manager resolves the tag | — |

## How it fits in Action Platform

[Action Platform](https://github.com/actionplatform/action-platform) generates projects from [templates](https://github.com/actionplatform/templates) whose CI calls these scripts, and the platform requires the checks `gitflow` and `conventional-commit` on pull requests. The same rules back the local git hooks the `action-platform` CLI installs, so a branch name or commit message is refused on your machine by the same rules CI applies. Build images that carry the toolchains live in [images-base](https://github.com/actionplatform/images-base).

## Develop

`tests/fixtures/<language>` holds a minimal project per language; `tests/*_test.sh` cover `lib.sh`, `publish.sh` and `release.sh`:

```bash
tests/lib_test.sh && tests/publish_test.sh && tests/release_test.sh
```

Tag `vX.Y.Z`; `v1` floats to the latest.

## Contributing

Read [CONTRIBUTING.md](https://github.com/actionplatform/action-platform/blob/master/CONTRIBUTING.md) in the main repository first — git-flow branches, Conventional Commits, one pull request per change. Vulnerabilities go through [SECURITY.md](https://github.com/actionplatform/action-platform/blob/master/SECURITY.md), never through a public issue.
