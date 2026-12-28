# Development

## Setup

- Turn on the pre-push hook once per clone with `git config core.hooksPath .githooks`, unless the machine's own pre-push hook already runs `scripts/check`.

## Checks

- `scripts/check` runs the toolkit's shared module check. The pre-push hook and CI run the same.

## Development commands

- `/grabomatic help` lists them.
- `/boltgrip log` shows each addon's lines this session, and `log all` the saved sessions too. `log clear` removes the saved sessions and keeps this session's first line. A working build then writes its `builds` line again. The log is saved at `/reload` or logout.

## Release

- Follow "Release" and "Project page" (toolkit `docs/rules.md`).
