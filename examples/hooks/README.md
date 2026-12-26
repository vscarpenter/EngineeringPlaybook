# Multi-Stack Hook Templates

Copy the [shared diagnostics helper](../../.claude/hooks/diagnostics.inc) and the selected script into `.claude/hooks/`. Merge only the approved handler into `.claude/settings.json`. Handlers require POSIX sh, jq and installed tools. Review the [installation plan](../../INSTALL.md) before activation.

| Template | Event & matcher | Prerequisites | What it checks |
|---|---|---|---|
| `python-verify.sh` | `Stop` | `jq`, plus local `.venv/bin/` or `PATH` `pytest`, `ruff`, optional `mypy` | Runs `pytest`, `ruff check .`, and `mypy .` (only when `mypy.ini`, `.mypy.ini`, `[tool.mypy]`, or `[mypy]` is configured). Emits up to 30 lines on failure. |
| `go-verify.sh` | `Stop` | `jq`, `go`, `go.mod` | Runs `go test ./...` and emits up to 30 lines on failure. |
| `rust-verify.sh` | `Stop` | `jq`, `cargo`, `Cargo.toml` | Runs `cargo test` and emits up to 30 lines on failure. |
| `pnpm-audit.sh` | `PostToolUse` (`Edit|Write`) | `jq`, `pnpm`, `pnpm-lock.yaml` | Runs `pnpm audit --audit-level=high` after edits to `package.json` or `pnpm-lock.yaml`. See script header for Yarn Classic/Berry adaptation. |
| `secret-scan.sh` | `PreToolUse` (`Bash`) | `jq`, `gitleaks` (v8.19+) | Runs `gitleaks git --pre-commit --staged --redact --no-banner` before `git commit` calls to reduce exposure. Redaction is best effort. Omit handlers whose output cannot be safely shared. |

## Effects and offline execution

All commands run at the project root. Missing optional tools skip the check. Record any unmet requirement as pending. Stop can run even on a review turn. Review runtime, generated files, inherited configuration and external services before enabling it. Omit side-effecting checks for read-only use.

- Python imports project code and plugins. It can create bytecode, test, lint and type caches. Prefer manual checks for slow suites.
- Go and Rust can fetch dependencies and toolchains, build code and populate caches and build directories. Prefer CI for builds that need services or downloads.
- pnpm sends dependency data to the configured registry. Name that host in the plan or keep auditing in approved CI.
- Gitleaks reads the staged index and reports redacted findings. Use a separate CI scan for complete commit coverage.

For a restricted Go or Rust recipe, prefix the approved handler with `PLAYBOOK_OFFLINE=1; export PLAYBOOK_OFFLINE;` before sourcing the script. Go selects the local toolchain and disables module retrieval. Use vendored or prefilled dependencies. Rust runs `cargo test --frozen` with a prepared lockfile and installed toolchain. Test cold and warm caches with networking denied. A missing prerequisite should leave verification pending. These options cannot restrict arbitrary test code or a toolchain launcher. Keep OS network restrictions in place. Without this option normal project resolution applies.

To rehearse, use a disposable project with one synthetic dependency. With a cold cache expect exit 2 and a stage summary. Repeat with the dependency vendored or prefetched by the owner, require exit 0 and compare lockfiles before and after. On continuation set `stop_hook_active` to true and check that no command runs.

## Wiring snippets for `.claude/settings.json`

### Python (`Stop`)

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "[ -n \"$CLAUDE_PROJECT_DIR\" ] && [ -r \"$CLAUDE_PROJECT_DIR/.claude/hooks/python-verify.sh\" ] || exit 0; . \"$CLAUDE_PROJECT_DIR/.claude/hooks/python-verify.sh\""
          }
        ]
      }
    ]
  }
}
```

### Go (`Stop`)

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "[ -n \"$CLAUDE_PROJECT_DIR\" ] && [ -r \"$CLAUDE_PROJECT_DIR/.claude/hooks/go-verify.sh\" ] || exit 0; . \"$CLAUDE_PROJECT_DIR/.claude/hooks/go-verify.sh\""
          }
        ]
      }
    ]
  }
}
```

### Rust (`Stop`)

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "[ -n \"$CLAUDE_PROJECT_DIR\" ] && [ -r \"$CLAUDE_PROJECT_DIR/.claude/hooks/rust-verify.sh\" ] || exit 0; . \"$CLAUDE_PROJECT_DIR/.claude/hooks/rust-verify.sh\""
          }
        ]
      }
    ]
  }
}
```

### pnpm (`PostToolUse` on `Edit|Write`)

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "[ -n \"$CLAUDE_PROJECT_DIR\" ] && [ -r \"$CLAUDE_PROJECT_DIR/.claude/hooks/pnpm-audit.sh\" ] || exit 0; . \"$CLAUDE_PROJECT_DIR/.claude/hooks/pnpm-audit.sh\""
          }
        ]
      }
    ]
  }
}
```

### Secret scanning (`PreToolUse` on `Bash`)

Add this handler alongside `.claude/hooks/guard-bash.sh` under `PreToolUse`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "[ -n \"$CLAUDE_PROJECT_DIR\" ] && [ -r \"$CLAUDE_PROJECT_DIR/.claude/hooks/secret-scan.sh\" ] || exit 0; . \"$CLAUDE_PROJECT_DIR/.claude/hooks/secret-scan.sh\""
          }
        ]
      }
    ]
  }
}
```
