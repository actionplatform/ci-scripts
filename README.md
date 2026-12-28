# ci-scripts

One implementation of every CI step (setup, check, release, publish, commit lint), run unchanged by every CI.

## Use

```bash
mkdir -p .ap
curl -fsSL https://github.com/actionplatform/ci-scripts/archive/refs/tags/v1.tar.gz | tar -xz -C .ap --strip-components=1
export AP_LANGUAGE=python
.ap/setup.sh && .ap/check.sh
```

| Variable | Read by | Meaning |
|---|---|---|
| `AP_LANGUAGE` | setup, check, publish | `python`, `go`, `node`, `php`, `java`, `kotlin`, `rust`, `ruby`, `csharp`, `elixir`, `swift` or `scala`. Without it setup and check do nothing |
| `AP_TYPE` | check | `docs` builds the MkDocs site when there is an `mkdocs.yml`, instead of the checks of the language |

The CI files of a generated app carry both values. A `platform.toml` that an older app still has is read only when a variable is empty.

## Commit lint

`conventional-commit.sh` checks every commit in `AP_BASE..HEAD` for Conventional Commits and fails on any commit message that mentions AI or an AI tool or carries an AI `Co-Authored-By` trailer. The trailer GitHub adds for Dependabot passes; any other bot co-author fails. Email addresses are not read for these words, so a person at a `.ai` domain passes; the known addresses AI tools sign with, such as a vendor's noreply address, still fail.
