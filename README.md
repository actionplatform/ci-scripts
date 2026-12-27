# ci-scripts

One implementation of every CI step (setup, check, release, publish, commit lint), run unchanged by every CI.

## Use

```bash
mkdir -p .ap
curl -fsSL https://github.com/actionplatform/ci-scripts/archive/refs/tags/v1.tar.gz | tar -xz -C .ap --strip-components=1
.ap/setup.sh && .ap/check.sh
```

## Commit lint

`conventional-commit.sh` checks every commit in `AP_BASE..HEAD` for Conventional Commits and fails on any commit message that mentions AI or an AI tool or carries an AI `Co-Authored-By` trailer. The trailer GitHub adds for Dependabot passes; any other bot co-author fails. Email addresses are not read for these words, so a person at a `.ai` domain passes; the known addresses AI tools sign with, such as a vendor's noreply address, still fail.
