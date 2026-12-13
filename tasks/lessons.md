# Lessons

Confirmed non-automatable gotchas for this repository. Prune when it grows past a screen. (Checks enforced by `tests/` do not live here; frontend rules live in `.claude/rules/explainer.md`.)

## Hooks and testing

- Read a tool's security model before wiring it into a hook. Never wire a command that downloads packages or executes build code on audit (for example `npx` or `pip-audit -r`).
- After changing a hook, mutate it on a copy and run `tests/test_hooks.sh` (`SETTINGS=<copy>` / `HOOKS_DIR=<copy>`) across `sh`, `bash`, and `dash`. A guard no mutation breaks has no test.
- Log each stubbed argument in its own brackets (`[$arg]`) so missing quotes fail tests.
- Check `git diff --numstat` after editing `.claude/settings.json` in case a live formatter rewrote layout; `jq --indent 2 .` restores it.
- Exit code 2 blocks only on events that can block (`PreToolUse`, `Stop`); on `PostToolUse` the edit already happened and stderr is feedback only.

## Editing the kit and guides

- Presence tests pass under contradiction. Verify cross-section claims, pointer targets, and instruction order with independent review.
- Give a reviewer the owner's words and the spec, never your own summary. A reviewer handed the author's framing reviews the framing.
- Test install or upgrade guide edits with a fresh-agent dry run against clean and previously configured fixture repositories; rewriting after a dry run voids it.
- An approval gate covers only what runs after it. Check everything an agent can execute before the gate, not only file writes.
- A subagent runs under this repository's hooks even when working in a fixture directory.
- Append a short new sentence rather than lengthening an already long rule sentence.
