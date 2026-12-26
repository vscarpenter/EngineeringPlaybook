# Engineering Playbook v2.2 handoff

The requested deliverable is a [proposed release spec](spec.md). Implementation awaits approval.

## Starting state

- Attended session on `main` at `599c659`. The index and tracked files were unchanged.
- The existing untracked `docs/review-report.html` belongs to the user and stays outside this work.
- Draft branch is `docs/playbook-v2-2-spec`. Release work is high-risk because it affects agent authority, local hooks, adopter settings and CI.

## Plan

- [x] Map all nine review recommendations to acceptance criteria and verification steps.
- [ ] Obtain approval for the proposed scope and defaults before changing shipped files.
- [ ] Phase 1 (AC01-AC02). Record the baseline, including all ten cases and scoring rules.
- [ ] Phase 2 (AC03-AC07). Verify review boundaries and consistent policy decisions.
- [ ] Phase 3 (AC08-AC10). Exercise payment recovery and the routine worked example.
- [ ] Phase 4 (AC11-AC16). Check hook consent, output limits, event routing and action pins.
- [ ] Phase 5 (AC17-AC21). Verify installation, interrupted upgrades and harness discovery.
- [ ] Phase 6 (AC22-AC26). Verify the explainer, compare matched trials and collect release evidence.

## Assumptions

The reviewed revision is the comparison baseline. The six phases can span multiple focused PRs. The trial counts, payment fixture, diagnostic bound and TypeScript behavior are proposals for owner review.

## Review

Self-review of the documentation covered the nine findings, proposed defaults, phase dependencies, verification steps and recovery paths. Clarified the differences between attended and unattended blocker decisions. Independent review of the implementation remains pending.

- `bash tests/test_hooks.sh` passed 87 cases under the default shell.
- `python3 -B -m unittest discover -s tests -p 'test_*.py'` passed 57 tests.
- A separate local check resolved the document links, compared all seven panel IDs against the explainer and verified that the nine findings, ten scenarios, 26 criteria and six phases map consistently.
- `git diff --check` and `git diff --cached --check` passed. The draft changes only Markdown. Executable red/green cycles begin with implementation.

## Resuming From Here

- **Completed** Drafted the spec and decomposed the work. No implementation or behavioral trials have started.
- **Last verified state** The local checks above cover this documentation change on `docs/playbook-v2-2-spec`. All v2.2 implementation criteria remain pending.
- **Open decision** Owner approval of the proposed spec is outstanding.
- **Next action** After approval, record the decision and begin phase 1 on a task branch. Freeze the prompts, fixture contents and scoring rules before changing the policies being measured.
