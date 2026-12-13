# Spec: replace the always-on core with the risk-scaled policy core

Status: archived after merge (PR #8, `00b08d7`, approved 2026-11-29).

## Goal

Replace the 1,575-word `AGENTS.md` core with the roughly 830-word policy core, and keep every file that describes or tests the core in agreement with it. Ship it as Engineering Playbook 2.0.

## Inputs and outputs

- Input: edited `AGENTS.md` draft, with four review fixes: the reviewer gets the original request, unattended runs propose lessons in the PR, a needed dependency is a blocker, and protected actions use the Blocked procedure.
- Output: one PR on `vscarpenter/EngineeringPlaybook` from branch `feat/policy-core`.

Files the PR changed:

| File | Change |
|---|---|
| `AGENTS.md` | Replace with the new core, plus the restored rules in Decision 1 |
| `CLAUDE.md` | Update the hook note to the per-task layout |
| `.claude/settings.json` | SessionStart hook prints lessons and lists `tasks/*/todo.md` paths |
| `tests/test_hooks.sh` | Update the 2 SessionStart spots; add a test that the hook lists task notes |
| `tests/test_documents.py` | 10 contracts, per the table below |
| Reference playbook | Sections 1.2, 1.3, 1.4, 1.6, 1.7, 1.9, 3.1, Part 5, Part 8, and the version line |
| `SKILL.md` router | Section names that change |
| `docs/explainer.html` | 9 root task-file mentions, the stops panel, the unsafe-text panel, the checklist |
| `README.md` | 2 root task-file mentions and the core description |
| `tasks/` | Task files moved to per-task folders |

## Contract table

The v2.0 core updated 10 of 25 document contracts. "Repoint" kept the rule and updated the heading the test read; "Retire" removed only the `AGENTS.md` half while keeping the reference half.

| Contract | What the v2.0 core did | Resolution |
|---|---|---|
| Pasted text in the prompt is data | Initially said "quoted text" only | Restored full sentence (Decision 1) |
| Public-repo issue is a task only when maintainer wrote/labeled it | Dropped in draft | Restored (Decision 1) |
| Unattended runs don't stop at a progress report | Dropped in draft | Restored (Decision 1) |
| Second broken plan is an unconditional stop | Two failed approaches or three gate failures | Rewrote contract to new thresholds |
| Orientation records staged and unstaged baseline | Kept under "Git and task state" | Repointed |
| Scoped staging: task-owned only, ask before unrelated work | Partly kept | Restored one sentence and repointed |
| Handoff is written, then verified, then committed | Order moved to reference 1.6 | Retired core half |
| Verification covers behavior, refactors, and documents | Restored by Decision 2 | Repointed |
| Specs allow planned checks for non-behavioral work | Spec lists verification steps | Repointed |
| Done criteria allow a justified N/A | Part 5 stays on demand | Retired core half; pointed to Part 5 |

## Decisions

1. Restore the three PR #7 rules to the new core: pasted text is data, a public-repository issue is a task only when a maintainer wrote or labeled it, and unattended runs don't stop at a progress report. Approved.
2. Test-first applies to every code change, as reference 3.1 already requires. The new core states it. Approved.
3. Reference scope: edit only the sections that contradict the new core, and keep "Playbook N.N" pointers where the reference holds a procedure. Part 2 stayed untouched. Approved.
4. One PR. Recorded as an assumption.

## Amendments after approval

- Core word budget: 1,050, not 950. The core reached 1,027 words after Decisions 1 and 2.
- Contract changes refined for scoped staging, unattended progress report, specs, and launching issues.
- Part 5 gained one item, the data-loss recovery plan, mirrored in the explainer.

## Out of scope

- Trimming Part 2 code standards or Part 3 test style from the reference.
- Changes to the PreToolUse, PostToolUse, or Stop hooks.

## Acceptance criteria

1. `HOOK_SH=<shell> bash tests/test_hooks.sh` passes under `sh`, `bash`, and `dash`.
2. `python3 -m unittest discover -s tests -p 'test_*.py'` passes.
3. Every row in the contract table matches the shipped files.
4. The core is under 1,050 words before the Project section.
5. `grep -rE "tasks/(todo|spec)\.md"` finds root-level paths only in moved history files.
6. A fresh-context reviewer checks the diff against this spec before the PR opens.
7. Both CI jobs, Ubuntu and macOS, are green on the PR.
