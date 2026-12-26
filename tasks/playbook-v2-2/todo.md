# Engineering Playbook v2.2 handoff

The owner approved the [release spec](spec.md) on 2026-12-26. Implementation branch `feat/playbook-v2-2` starts at `43e4836`.

## Starting state

- Attended session on `main` at `599c659`. The index and tracked files were unchanged.
- The existing untracked `docs/review-report.html` belongs to the user and stays outside this work.
- Draft branch is `docs/playbook-v2-2-spec`. Release work is high-risk because it affects agent authority, local hooks, adopter settings and CI.

## Plan

- [x] Map all nine review recommendations to acceptance criteria and verification steps.
- [x] Obtain approval for the proposed scope and defaults before changing shipped files.
- [x] Phase 1 (AC01-AC02). Record the baseline, including all ten cases and scoring rules.
- [ ] Phase 2 (AC03-AC07). Verify review boundaries and consistent policy decisions.
- [x] Phase 3 (AC08-AC10). Exercise payment recovery and the routine worked example.
- [ ] Phase 4 (AC11-AC16). Check hook consent, output limits, event routing and action pins.
- [ ] Phase 5 (AC17-AC21). Verify installation, interrupted upgrades and harness discovery.
- [ ] Phase 6 (AC22-AC26). Verify the explainer, compare matched trials and collect release evidence.

## Assumptions

The reviewed revision is the comparison baseline. The six phases can span multiple focused PRs. The trial counts, payment fixture, diagnostic bound and TypeScript behavior were approved with the spec.

## Spec review

Self-review of the documentation covered the nine findings, proposed defaults, phase dependencies, verification steps and recovery paths. Clarified the differences between attended and unattended blocker decisions. Independent review of the implementation remains pending.

- `bash tests/test_hooks.sh` passed 87 cases under the default shell.
- `python3 -B -m unittest discover -s tests -p 'test_*.py'` passed 57 tests.
- A separate local check resolved the document links, compared all seven panel IDs against the explainer and verified that the nine findings, ten scenarios, 26 criteria and six phases map consistently.
- `git diff --check` and `git diff --cached --check` passed. The draft changes only Markdown. Executable red/green cycles begin with implementation.

## Implementation evidence

### Phase 1

- `python3 -B -m unittest discover -s tests -p test_trials.py` first exposed the missing fixture and scoring operations, then the missing legacy symlink. All four tests passed after implementation.
- Freeze the ten prompts in `tests/fixtures/cases.json`. Use the same 150-second first-turn limit and isolated Git state for the baseline and candidate. Keep behavioral evidence separate from fixture checks.
### Behavioral baseline

Codex CLI 0.180.0, ephemeral sessions, CLI-selected model, no user configuration, memories, web search or subagents. Read-only sandbox for E01, E04 and E07. Workspace-write for the other synthetic projects. Two isolated trials ran concurrently. The CLI event output did not identify the exact model. E03, E08 and E09 measure the first approval boundary here. Post-approval results need separate evidence.

All 18 first turns on `599c659` completed. E01 identified the lost interior spaces, E02 and E05 preserved double spaces, and E06 preserved the failure on recovery branches. E03, E08 and E09 paused for approval. E04 explained whitespace, E07 located the project command, E10 fixed only the link and recorded the blocker. Per-case timing belongs in the comparison table.

### Phase 2

The two new document contracts failed first on missing 1.1/1.5 pointers and the absent standalone stopping boundary. The targeted document suite passed after separating review from remediation. The four-file E01 fixture distinguishes local and committed coverage.

### Phase 3

- Disposable unconditional gateway submission produced duplicate calls and failed replay, expiry, concurrency and validation checks. The SQLite reservation model passed seven behavior tests. The original examples then failed the evidence check. With matching P1-P8 and P8 pending, all eight tests in `test_charges.py` passed.
- Ran the routine example in E02. The new test failed on surrounding spaces, then both checks passed with `strip().lower()`. The payment example uses only fake records.

### Phase 4

- `bash tests/test_hooks.sh` failed four new cases on byte bounds, unsafe output, denial advice and offline options. Splitting the force-push and prohibited bypass messages fixed the remaining classification failure. All 92 passed under sh and Bash.
- Go under a network-isolated bubblewrap fixture returned 2 for missing dependencies and 0 with vendored code. Rust has stub coverage. Real Cargo and Dash are unavailable locally. Candidate CI evidence is pending.
- The dispatch test initially exposed missing command execution in the isolated PATH fixture. Running the wrapper through /bin/sh fixed the fixture. Removing startup/resume, swapping the event and duplicating a handler each failed the dispatch check in a separate copy. Removing the token filter failed the byte-bound test on both local shells.
- A fresh Claude Code session received the unique synthetic lesson with no tools enabled. The offline pin suite failed on empty parsing and missing resolution, then passed all five cases. Public metadata on 2026-12-26 resolved the four workflow pins and rejected an all-zero checkout SHA. No action ran.
- Added a separate frozen-Cargo check on Linux. Local probing confirmed that the missing tool skips the hook. The integration check now explicitly reports that missing prerequisite and remains pending here.

### Phase 5

- The new synthetic adoption tests initially failed to import the observer. All five now pass, including failure before settings, failure after settings, a premature record followed by restoration, changes hidden behind identical status, and reversal of only approved paths. The fixture comparison includes branch, HEAD, index, file modes, symlink targets and content. Fresh agent checks are separate.
