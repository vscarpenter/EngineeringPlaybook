@AGENTS.md

# Claude Code notes

Everything above comes from `AGENTS.md`, which Codex and other agents read too. Keep shared rules there; this file holds only what is Claude Code specific.

- Full reference: `/engineering-playbook`. Starter companions: `/qspec` (high-risk specs), `/qcheck` (standalone reviews end with findings, repairs require an implementation task), and the read-only `code-reviewer` subagent (`.claude/agents/code-reviewer.md`).
- Path-scoped rules live in `.claude/rules/` (for example `.claude/rules/api.md` loads only when editing matching paths).
- Hooks in `.claude/settings.json` invoke readable scripts in `.claude/hooks/` for best effort destructive-command and branch checks, task-state restoration, and installed format/audit tools. Harness permissions and sandboxing remain the security boundary. Do not edit hook configuration unless the task is about hooks.
- The `Stop` hook (`.claude/hooks/stop-verify.sh`) is a bounded verification reminder: it exits 0 when `jq` is absent or `stop_hook_active` is true to prevent loops, and prints up to 30 lines of failure output. The npm hook runs local TypeScript only after a real npm test passes. Stop, audit and scan handlers need `.claude/hooks/diagnostics.inc` and limit feedback to 8,192 bytes including the summary. Audit sends dependency data to the configured registry. Review test scripts and omit mutating checks for read-only work. A blocked handoff is not successful completion; the agent must report unresolved failures under Needs decision.
- After compaction or on resume, `.claude/hooks/session-start.sh` prints `tasks/lessons.md` and lists each task's `todo.md`. Read the notes for your task before acting.
