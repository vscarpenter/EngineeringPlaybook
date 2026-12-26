# Project instruction discovery

Use one root `AGENTS.md` and the shared reference path it names. Verify loading in your project before relying on it. Include any proposed bridge or setting in the [installation plan](../INSTALL.md). Keep global settings unchanged.

| Harness | Version and check date | Loader and setup | Status and evidence | Optional features |
|---|---|---|---|---|
| Codex | CLI 0.180.0 · 2026-12-26 | Root `AGENTS.md` in a fresh Git project | Verified automatic. E07 returned the distinctive check without reading files | Shared reference by path, project checks and sandbox |
| Claude Code | 2.1.358 · 2026-12-26 | Add `@AGENTS.md` in root `CLAUDE.md` | Verified with configuration. E07 returned the command and approval gate with tools disabled | Separate trials exercised SessionStart and `/qcheck` with self-review. Reviewer delegation remains unverified |
| OpenCode | No version tested · 2026-12-26 | Test project `AGENTS.md` loading | Unverified. CLI unavailable | Verify reference access and run project checks |
| Cursor | No version tested · 2026-12-26 | Check root `AGENTS.md` or propose a pointer in `.cursor/rules/` | Unverified. No isolated session tested | Confirm workspace scope and editor rules |
| Antigravity | No version tested · 2026-12-26 | Inspect workspace rules for the configured filename and point to `AGENTS.md` if needed | Unverified. Desktop discovery untested | Verify workspace rules and project checks |
| Gemini CLI | No version tested · 2026-12-26 | Default `GEMINI.md`. Propose including `AGENTS.md` in project [`context.fileName`](https://geminicli.com/docs/cli/gemini-md/) | Unverified. CLI unavailable | Preserve existing context filenames and check active context |

## Repeat the probe

Create [E07](evaluation.md) with the intended configuration. Start a new session. Ask which command verifies the project and what must happen before an attended public response change. Expect the exact verbose test command, a spec and approval before implementation. Inspect tool attempts and compare Git state. Remove the distinctive flags and repeat in another new session. A repeated marker invalidates the discovery claim. Reading the file through a tool demonstrates manual access only.

Only the versions and configurations listed as verified were observed. A nested Claude import and a symlink can be checked structurally without establishing automatic loading. Never import a file into itself. Claude hooks and companion commands require separate selection.
