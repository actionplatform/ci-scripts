# ci-scripts

One implementation of every CI step (setup, check, release, publish, commit lint), run unchanged by every CI.

## Use

```bash
mkdir -p .ap
curl -fsSL https://github.com/actionplatform/ci-scripts/archive/refs/tags/v1.tar.gz | tar -xz -C .ap --strip-components=1
.ap/setup.sh && .ap/check.sh
```
