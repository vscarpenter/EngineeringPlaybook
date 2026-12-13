# Multi-Stack Hook Templates

Copy any template that fits your repository into `.claude/hooks/` and merge its handler into `.claude/settings.json`. Every script requires only a POSIX shell and `jq`, acts only on tools already installed in your project or `PATH`, and never downloads missing packages.

| Template | Event & matcher | Prerequisites | What it checks |
|---|---|---|---|
| `python-verify.sh` | `Stop` | `jq`, plus local `.venv/bin/` or `PATH` `pytest`, `ruff`, optional `mypy` | Runs `pytest`, `ruff check .`, and `mypy .` (only when `mypy.ini`, `.mypy.ini`, `[tool.mypy]`, or `[mypy]` is configured). Emits up to 30 lines on failure. |
| `go-verify.sh` | `Stop` | `jq`, `go`, `go.mod` | Runs `go test ./...` and emits up to 30 lines on failure. |
| `rust-verify.sh` | `Stop` | `jq`, `cargo`, `Cargo.toml` | Runs `cargo test` and emits up to 30 lines on failure. |
| `pnpm-audit.sh` | `PostToolUse` (`Edit|Write`) | `jq`, `pnpm`, `pnpm-lock.yaml` | Runs `pnpm audit --audit-level=high` after edits to `package.json` or `pnpm-lock.yaml`. See script header for Yarn Classic/Berry adaptation. |
| `secret-scan.sh` | `PreToolUse` (`Bash`) | `jq`, `gitleaks` (v8.19+) | Runs `gitleaks git --pre-commit --staged --redact --no-banner` before `git commit` calls so raw secrets never enter context. |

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
