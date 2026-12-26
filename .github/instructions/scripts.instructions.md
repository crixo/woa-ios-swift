---
name: Shell scripts
description: Rules for build, test, release and deploy scripts
applyTo: "woa-ios-swift/scripts/**/*.sh,scripts/**/*.sh"
---

# Scripts

- Start with `#!/usr/bin/env bash` and `set -euo pipefail`.
- Work from any directory: resolve the repo root from the script's location.
- One job per script. Put shared settings (project, scheme, paths) in one sourced file.
- Quote variables. Print what is happening and fail with a clear message.
- Support `--help`.
- Never hard-code or print secrets. Load them from a git-ignored file such as `scripts/.env`, and keep `scripts/.env.example` up to date.
- Release and deploy actions must not run unless the user asks for them.
- When a script changes, update its usage in `README.md`.
