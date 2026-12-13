Risk: high. Rewrites agent policy, extracts hook scripts, updates CI/install contracts, adds starter companions/examples, and deletes closed task folders.

# Todo: Engineering Playbook v2.1 refinements and layout optimization

Branch: `feat/playbook-v2-refinements`. Baseline: `00b08d7` (32 Python contracts passing, 63 Bash hook tests passing under `sh` and `bash`; untracked `docs/review-report.html` preserved outside commits).
Spec: `tasks/playbook-v2-refinements/spec.md`.

## Plan

### Phase 0: Spec approval
- [x] Create task branch `feat/playbook-v2-refinements`.
- [x] Write high-risk spec (`tasks/playbook-v2-refinements/spec.md`) and plan (`todo.md`).
- [x] Obtain user approval of `spec.md` before modifying shipped files.

### Phase 1: Critical bugs, dogfooding hygiene, and structural CI contracts
- [x] Write failing tests first (red run): `Stop` missing-`jq` test, missing-shell error test, and 8 new structural contracts in `tests/test_documents.py`.
- [x] Fix `tests/test_hooks.sh:16`, fix `Stop` missing-`jq` & stale citations in `.claude/settings.json`.
- [x] Create `.claude/rules/explainer.md`; prune `tasks/lessons.md` under 25 lines / 400 words.
- [x] Archive sanitized `tasks/policy-core/spec.md` to `docs/specs/2026-11-policy-core.md` and delete closed `tasks/policy-core/` and `tasks/unattended-and-pasted-text/`.
- [x] Fix `README.md` rows 16 & 21, `docs/explainer.html` theme toggle/links/spine, and `.gitignore` (`.blume/`).
- [x] Run green verification and commit Phase 1.

### Phase 2: Reference reachability, policy reconciliation, and modular hooks
- [x] Write failing tests first (red run) for extracted `.claude/hooks/*.sh`, bounded `Stop` diagnostics, `PreToolUse` quote/segment parsing & new guards, and updated core/router contracts.
- [x] Extract `.claude/hooks/{guard-bash,format-biome,audit-npm,session-start,stop-verify}.sh` and update `.claude/settings.json`.
- [x] Update `AGENTS.md` (< 1,050 words), `SKILL.md` (add 1.1/1.5/1.7/1.8), `engineering-playbook.md` (trim Part 2 basics, add 1.4/1.6 worktree/live-probe rules, modernize Part 7, extract Appendices A & B), and create `CHANGELOG.md`.
- [x] Run green verification + hook mutation checks and commit Phase 2.

### Phase 3: Turnkey companions, multi-stack examples, install/CI polish
- [x] Write failing tests first (red run) for companion subagent/skills, `examples/hooks/*.sh`, and `tests/test_install.py` fixture tests.
- [x] Create `.claude/agents/code-reviewer.md`, `.claude/skills/qspec/SKILL.md`, `.claude/skills/qcheck/SKILL.md`.
- [x] Create `examples/{project-section,spec,todo,adr}.md` and `examples/hooks/{python-verify,go-verify,rust-verify,pnpm-audit,secret-scan}.sh`.
- [x] Update `INSTALL.md`, `CLAUDE.md`, `README.md`, `CONTRIBUTING.md`, `docs/explainer.html`, `.github/workflows/hook-tests.yml`, and create `.github/workflows/pages.yml`.
- [x] Run full verification suites + `git diff --check` and commit Phase 3.

### Phase 4: Independent review and handoff
- [ ] Run fresh-context read-only review (`research` subagent) against the user's request, `spec.md`, full diff, and verification evidence.
- [ ] Resolve or decline (with evidence) every finding, re-run full suites, record Review and Resuming From Here below, and present summary (no push/PR without confirmation).

## Red and green evidence

### Phase 1
- Red (`bash tests/test_hooks.sh`): 63 passed, 2 failed (`should_exit_0_when_jq_is_missing_in_stop_hook` exited 2 instead of 0; `should_report_the_requested_missing_shell_name` printed `no such shell: sh`).
- Red (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 41 tests, 6 failures (`dead data-theme CSS`, missing `Appendix B` in spine, stale `Security` and `handoff` hook citations, `tasks/lessons.md` 61 > 35 lines, README missing pasted text / verification steps).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 65 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 41 tests, OK. `tasks/lessons.md` pruned to 20 lines / 276 words; explainer JS passed `node --check`; `git diff --check` clean.

### Phase 2
- Red (`bash tests/test_hooks.sh`): 65 passed, 6 failed (modular hooks missing, Stop output dropped, false positives on benign phrases, missing guards on tag/clean/branch-force/worktree/no-verify/main-branch commits).
- Red (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 46 tests, 7 failures (missing `CHANGELOG.md`, missing `AGENTS.md` pointers & reconciled rules, unrouted `1.5`/`1.7`/`1.8`, missing worktree/live-service/multi-harness content).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 71 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 46 tests, OK. `AGENTS.md` before `## Project` is 1,033 words (< 1,050); zero em/en dashes; `git diff --check` clean.
- Hook mutations tested on copies via `HOOKS_DIR=<copy>`: removing `jq` guard, dropping `tail` diagnostics, disabling `main`/`master` branch check, disabling `--no-verify`, disabling `tag -d`, and disabling `clean -f` all killed by `tests/test_hooks.sh`.

### Phase 3
- Red (`bash tests/test_hooks.sh`): 71 passed, 5 failed (all 5 missing `examples/hooks/*.sh`).
- Red (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 53 tests, 9 failures (missing `code-reviewer.md`, `qspec`, `qcheck`, 4 `examples/*.md`, `pages.yml`, and `INSTALL.md` modular-hooks/companions coverage).
- Green (`bash tests/test_hooks.sh` and `HOOK_SH=bash bash tests/test_hooks.sh`): 76 passed, 0 failed each.
- Green (`python3 -m unittest discover -s tests -p 'test_*.py' -v`): 53 tests, OK. `jq empty .claude/settings.json` exit 0; zero em/en dashes; `git diff --check` clean.

## Review

(To be recorded after independent review.)

## Resuming From Here

- Last verified state: branch `feat/playbook-v2-refinements` created from `00b08d7`; spec and plan written, awaiting user approval before editing shipped files.
- Open decisions: spec approval for `tasks/playbook-v2-refinements/spec.md`.
- Next action: upon approval, run Phase 1 red tests and implement Phases 1 through 3.
