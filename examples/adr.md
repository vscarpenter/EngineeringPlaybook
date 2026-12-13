# ADR 0001: Extract Claude Code hooks into POSIX scripts under `.claude/hooks/`

| Field | Value |
|---|---|
| Date | 2026-12-13 |
| Status | Accepted |
| Deciders | Engineering Playbook maintainers |

## Context

Shipping five hook commands as single-line JSON strings inside `.claude/settings.json` reached 1,532 characters for `PreToolUse` alone. Double-escaped quotes and regexes made security auditing, `INSTALL.md` three-way upgrade diffs, and safe multi-stack customization difficult.

## Decision

Move hook bodies into commented POSIX `sh` scripts under `.claude/hooks/` (`guard-bash.sh`, `format-biome.sh`, `audit-npm.sh`, `session-start.sh`, `stop-verify.sh`) and dot-source them from `.claude/settings.json` using `"$CLAUDE_PROJECT_DIR/.claude/hooks/<name>.sh"`.

## Consequences

- Easier: security review, shellcheck/mutation testing, quote-aware parsing, and three-way upgrades during `INSTALL.md`.
- Harder: adopters enabling hooks copy `.claude/hooks/` alongside `.claude/settings.json` instead of editing one JSON file.
- Out of scope: changing core-only installs (which still require neither hooks nor `jq`).

## Alternatives

- **Keep inline JSON strings:** zero extra files, but unacceptable readability and high bug risk (demonstrated by the `Stop` missing-`jq` loop and `PreToolUse` quote false positives).
- **Bundle a Python/Node hook runner:** richer parsing, but introduces a runtime dependency that violates the POSIX `sh` + `jq` footprint for hooks.
