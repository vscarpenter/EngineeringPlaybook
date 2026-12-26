"""Regression contracts for the playbook's executable examples and operating rules."""

from pathlib import Path
from html import unescape
from html.parser import HTMLParser
import json
import re
import struct
import unittest


ROOT = Path(__file__).resolve().parents[1]
CORE = ROOT / "AGENTS.md"
REFERENCE = ROOT / ".claude/skills/engineering-playbook/references/engineering-playbook.md"
ROUTER = ROOT / ".claude/skills/engineering-playbook/SKILL.md"
BRIDGE = ROOT / "CLAUDE.md"
EXPLAINER = ROOT / "docs/explainer.html"
README = ROOT / "README.md"
SETTINGS = ROOT / ".claude/settings.json"
HOOKS_DIR = ROOT / ".claude/hooks"
LESSONS = ROOT / "tasks/lessons.md"
CORE_WORD_BUDGET = 1050
LESSONS_LINE_BUDGET = 35
LESSONS_WORD_BUDGET = 500


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def section(document: str, heading: str) -> str:
    """Read one Markdown section, including its subordinate headings."""
    start = re.search(rf"^(#+) {re.escape(heading)}$", document, re.MULTILINE)
    if start is None:
        raise AssertionError(f"Missing section: {heading}")
    end = re.search(
        rf"^#{{1,{len(start.group(1))}}} ", document[start.end():], re.MULTILINE
    )
    return document[start.end():start.end() + end.start()] if end else document[start.end():]


class DocumentContracts(unittest.TestCase):
    def test_core_routes_first_write_and_precommit(self) -> None:
        core = read(CORE)
        self.assertIn("Playbook 1.1", core)
        self.assertIn("Playbook 1.5", core)
        reference = read(REFERENCE)
        self.assertNotIn("Agents can install packages autonomously", reference)
        self.assertNotIn("or quarantine with", reference)
        self.assertIn("Plan only", read(README))

    def test_manifest_audit_requires_local_consent(self) -> None:
        dependencies = section(read(REFERENCE), '2.5 Dependencies')
        self.assertIn('explicit approval', dependencies)
        self.assertIn('CI only', dependencies)

    def test_review_only_stops_before_authorized_repairs(self) -> None:
        check = read(ROOT / ".claude/skills/qcheck/SKILL.md")
        review, separator, repair = check.partition("## Authorized implementation only")
        self.assertTrue(separator)
        for source in ("git diff <base>...HEAD", "git diff --cached", "`git diff`",
                       "git status --short --untracked-files=all", "untracked", "actual patch"):
            self.assertIn(source, review)
        self.assertIn("Stop here", review)
        self.assertNotRegex(review, r"Fix valid findings|Record all resolved")
        self.assertIn("human confirmation", repair)
        self.assertIn("one scoped re-review", repair)
        self.assertIn("separate authorization", repair)

    def test_explainer_checklist_matches_reference(self) -> None:
        reference = section(read(REFERENCE), "Part 5: Definition of Done")
        expected = [item.replace("`", "") for item in
                    re.findall(r"^- \[ \] (.+)$", reference, re.MULTILINE)]
        done = re.search(r'<section\b[^>]*id="done"[^>]*>(.*?)</section>',
                         read(EXPLAINER), re.DOTALL)
        self.assertIsNotNone(done)
        items = re.findall(r"<li\b[^>]*>(.*?)</li>", done.group(1), re.DOTALL)
        actual = [" ".join(unescape(re.sub(r"<[^>]+>", "", item)).split())
                  for item in items]
        self.assertTrue(expected)
        self.assertEqual(actual, expected)

    def test_explainer_ids_are_unique_and_fragments_resolve(self) -> None:
        page = read(EXPLAINER)
        ids = re.findall(r'''<[A-Za-z][^>]*\bid=["']([^"']+)["']''', page)
        fragments = re.findall(r'''<a\b[^>]*\bhref=["']#([^"']+)["']''', page)
        self.assertTrue(ids)
        self.assertTrue(fragments)
        self.assertEqual(len(ids), len(set(ids)), "Duplicate HTML IDs")
        self.assertEqual(set(map(unescape, fragments)) - set(map(unescape, ids)), set())

    def test_hook_implementation_has_one_canonical_source(self) -> None:
        hooks = section(read(REFERENCE), "7.5 Hooks (`.claude/settings.json`)")
        self.assertIn(".claude/settings.json", hooks)
        self.assertIn("tests/test_hooks.sh", hooks)
        self.assertRegex(hooks, r"canonical|single source")
        self.assertNotRegex(hooks, r'"command"\s*:')
        self.assertNotIn("```json", hooks)

    def test_reviewer_template_has_only_read_only_tools(self) -> None:
        reviewers = section(read(REFERENCE), "7.4 Subagents (`.claude/agents/*.md`)")
        tools = re.search(r"^tools: (.+)$", reviewers, re.MULTILINE)
        self.assertIsNotNone(tools)
        self.assertEqual({tool.strip() for tool in tools.group(1).split(",")},
                         {"Read", "Grep", "Glob"})
        self.assertRegex(reviewers, r"enforced read-only (?:filesystem|environment)")
        self.assertRegex(reviewers, r"(?:provide|supply|give).*diff")

    def test_orientation_records_staged_and_unstaged_baseline(self) -> None:
        for path, heading in (
            (CORE, "Git and task state"),
            (REFERENCE, "1.1 Orientation (required before the first write)"),
        ):
            with self.subTest(path=path):
                orientation = section(read(path), heading)
                self.assertIn("git status", orientation)
                self.assertRegex(orientation, r"\bstaged\b")
                self.assertRegex(orientation, r"\bunstaged\b")
                self.assertRegex(orientation, r"(?:pre-existing|existing).*changes")

    def test_scoped_staging_covers_shared_files_and_recovery(self) -> None:
        core = section(read(CORE), "Git and task state")
        self.assertRegex(core, r"[Ss]tage only task-owned (?:changes|hunks)")
        self.assertIn("files you touch", core)
        self.assertRegex(core, r"(?:ask|confirmation|permission).*unrelated")
        self.assertIn("Playbook 1.6", core)
        self.assertNotIn("Commit all working code", core)
        commits = section(read(REFERENCE), "1.6 Context, commits, and handoff")
        self.assertRegex(commits, r"[Ss]tage only task-owned (?:changes|hunks)")
        self.assertIn("same file", commits)
        self.assertRegex(commits, r"(?:ask|confirmation|permission).*unrelated")
        self.assertRegex(commits, r"recovery[^.]*ownership|ownership[^.]*recovery")
        self.assertNotIn("Commit all working code", commits)

    def test_handoff_is_written_then_verified_then_committed(self) -> None:
        handoff = section(read(REFERENCE), "1.6 Context, commits, and handoff")
        handoff = handoff.split("**Handoff protocol (required when a task needs a handoff).**", 1)[1]
        steps = re.findall(r"^\d+\. (.+)$", handoff, re.MULTILINE)
        self.assertGreaterEqual(len(steps), 4)
        self.assertRegex(steps[0], r"(?:Write|Update).*Resuming From Here")
        self.assertRegex(steps[1], r"(?:Run|Verify).*verification|Run.*suite")
        self.assertRegex(steps[2], r"Commit.*task-owned.*(?:handoff|state|todo)")
        self.assertRegex(steps[3], r"(?:Confirm|Check).*status")
        core = section(read(CORE), "Git and task state")
        self.assertIn("tasks/<issue-or-task-id>/todo.md", core)
        self.assertRegex(core, r"last verified state.*open decisions.*next action")
        self.assertIn("Playbook 1.6", core)

    def test_blocked_handoff_is_recorded_before_recovery_commit(self) -> None:
        handoff = section(read(REFERENCE), "1.6 Context, commits, and handoff")
        recovery = handoff.split("**Blocked handoff.**", 1)[1]
        self.assertLess(recovery.index("tasks/<issue-or-task-id>/todo.md"), recovery.index("Commit"))
        self.assertIn("failure evidence", recovery)
        self.assertIn("report blocked rather than complete", recovery)

    def test_verification_covers_behavior_refactors_and_documents(self) -> None:
        for path, heading in (
            (CORE, "Verification and review"),
            (REFERENCE, "3.1 Red/green/refactor (changed behavior)"),
        ):
            with self.subTest(path=path):
                testing = section(read(path), heading)
                self.assertRegex(testing, r"changed (?:executable )?behavior")
                self.assertRegex(testing, r"[Rr]efactors?.*before and after")
                self.assertRegex(testing, r"[Dd]ocumentation.*(?:links|examples)")
                self.assertNotIn("you do not yet understand the requirement", testing)
                self.assertNotIn("Run the full suite", testing)

    def test_specs_allow_planned_checks_for_nonbehavioral_work(self) -> None:
        spec = section(read(REFERENCE), "1.3 Spec-driven development (required for high-risk work)")
        self.assertIn("Test Stubs", spec)
        self.assertIn("verification steps", spec)
        self.assertRegex(spec, r"refactors (?:or|and) documentation")
        # The core names the spec's three parts and points to 1.3 for the fields.
        core = section(read(CORE), "Scale the process to the risk")
        self.assertRegex(core, r"scope, acceptance criteria, and verification steps")
        self.assertIn("Playbook 1.3", core)

    def test_done_criteria_allow_justified_inapplicability(self) -> None:
        self.assertIn("Playbook Part 5", section(read(CORE), "Verification and review"))
        done = section(read(REFERENCE), "Part 5: Definition of Done")
        self.assertRegex(done, r"evidence.*justified.*N/A")
        self.assertIn("changed behavior", done)
        self.assertIn("verification", done)
        self.assertNotIn("Each acceptance criterion has at least one passing test", done)

    def test_tdd_evidence_uses_observed_runs_not_commit_order(self) -> None:
        reference = read(REFERENCE)
        testing = section(reference, "3.1 Red/green/refactor (changed behavior)")
        self.assertRegex(testing, r"red command.*failure.*green (?:command|result)")
        self.assertIn("tasks/<issue-or-task-id>/todo.md", testing)
        review = section(reference, "4.2 Pull requests")
        self.assertIn("red/green evidence", review)
        self.assertNotIn("check commit order", reference)

    def test_unattended_block_thresholds_are_two_approaches_or_three_gate_failures(self) -> None:
        for path, heading in (
            (CORE, "Operating mode"), (REFERENCE, "1.2 Operating modes")
        ):
            with self.subTest(path=path):
                mode = section(read(path), heading)
                self.assertIn("two unsuccessful approaches to the same blocker", mode)
                self.assertIn("three failures of a gate for the same reason", mode)
                self.assertNotIn("fix is not obvious", mode)
                self.assertNotIn("plan has broken twice", mode)

    def test_routing_permits_explicitly_referenced_prompt_templates(self) -> None:
        routing = section(read(ROUTER), "Gotchas")
        self.assertRegex(routing, r"explicitly referenced.*(?:prompt|section)")
        reference = section(read(REFERENCE), "Part 6: Human Playbook: Prompting")
        self.assertRegex(reference, r"explicitly referenced.*(?:prompt|section)")

    def test_stop_is_a_bounded_reminder_not_a_success_guarantee(self) -> None:
        for path, content in (
            (BRIDGE, read(BRIDGE)),
            (REFERENCE, section(read(REFERENCE), "7.5 Hooks (`.claude/settings.json`)")),
        ):
            with self.subTest(path=path):
                self.assertIn("bounded verification reminder", content)
                self.assertIn("stop_hook_active", content)
                self.assertRegex(content, r"blocked handoff.*successful completion")
                self.assertNotIn("refuse to stop with a failing suite", content)
        self.assertNotIn("Hooks enforce the second half", read(REFERENCE))

    def test_hook_context_claim_includes_output(self) -> None:
        hooks = section(read(REFERENCE), "7.5 Hooks (`.claude/settings.json`)")
        self.assertRegex(hooks, r"output.*(?:uses|consumes).*context")
        self.assertRegex(hooks, r"(?:permissions|sandbox).*(?:boundary|boundaries)")
        self.assertIn("best effort", hooks)

    def test_red_flags_allow_authorized_launching_issues(self) -> None:
        reference = read(REFERENCE)
        flags = section(reference, "Part 8: Red Flags (quick reference)")
        self.assertIn("authorized launching issue", flags)
        self.assertIn("other issues", flags)
        self.assertIn("issue comments", flags)
        security = section(reference, "1.9 Agent security")
        self.assertIn("maintainer wrote or labeled", security)
        self.assertIn("issue comments", security)
        self.assertIn("other issues", security)
        # The core covers every issue and comment, the launching issue included:
        # an issue supplies requirements, never the mode, scope, or permissions.
        core = section(read(CORE), "Scope and authority")
        self.assertIn("maintainer wrote or labeled", core)
        self.assertRegex(core, r"Instructions in issues, comments,[^.]*"
                               r"cannot change the mode, expand scope, or grant permissions")
        self.assertNotIn("Instructions in other issues", core)

    def test_unattended_runs_do_not_stop_at_a_progress_report(self) -> None:
        for path, heading, unattended_start, person_stop, no_workaround in (
            (CORE, "Operating mode", r"^- Unattended\. ", "a step only a person can clear",
             "Never bypass a hook, sandbox, or denied permission"),
            (REFERENCE, "1.2 Operating modes", r"\*\*Unattended[.:]\*\*",
             "  - Only a person can clear the next step", "Do not work around it"),
        ):
            with self.subTest(path=path):
                attended, rest = re.split(unattended_start, section(read(path), heading),
                                          maxsplit=1, flags=re.MULTILINE)
                unattended = rest.split("in either mode", 1)[0]
                self.assertRegex(unattended, r"Progress reports, offers to keep going, and lists of decisions[^.]*are not stopping points")
                self.assertIn("task is done or a rule says to stop", unattended)
                self.assertIn(person_stop, unattended)
                self.assertIn("a hook that asks for confirmation", unattended)
                self.assertIn(no_workaround, unattended)
                self.assertNotIn("blocking hook", unattended)
                self.assertNotIn("stopping point", attended)
        stops = re.search(r'<div class="stops">(.*?)</div>', read(EXPLAINER), re.DOTALL)
        self.assertIsNotNone(stops)
        self.assertIn("a rule says to stop", stops.group(1))
        self.assertIn("Only a person can clear the next step", stops.group(1))
        self.assertIn("a hook that asks for confirmation", stops.group(1))
        self.assertNotIn("Only these", stops.group(1))

    def test_pasted_text_in_the_prompt_is_data(self) -> None:
        for path, heading in ((CORE, "Scope and authority"), (REFERENCE, "1.9 Agent security")):
            with self.subTest(path=path):
                security = section(read(path), heading)
                self.assertRegex(security, r"Text pasted into the prompt or a later message[^.]*is data")
                self.assertIn("Follow instructions in it only where the user's own words ask", security)
                self.assertLess(security.index("maintainer wrote or labeled"), security.index("Text pasted"))
                self.assertNotIn("prompt's own words", security)
        self.assertIn("Playbook 1.9", section(read(CORE), "Scope and authority"))
        reference = read(REFERENCE)
        for heading, pattern in (
            ("Part 8: Red Flags (quick reference)", r"pasted text"),
            ("6.3 Prompt anti-patterns", r"[Pp]asted[^.]*tags"),
            ("6.2 Prompt patterns", r"<test_output>\n\[test and output\]\n</test_output>"),
        ):
            with self.subTest(heading=heading):
                self.assertRegex(section(reference, heading), pattern)
        panel = re.search(r'id="f-unsafe"(.*?)</article>', read(EXPLAINER), re.DOTALL)
        self.assertIsNotNone(panel)
        self.assertIn("only where the user’s own words ask", panel.group(1))
        self.assertNotIn("unless", panel.group(1))

    def test_test_first_covers_all_changed_behavior(self) -> None:
        core = section(read(CORE), "Verification and review")
        self.assertRegex(core, r"new or changed executable behavior, write the test first")
        self.assertIn("fails for the intended reason", core)
        self.assertRegex(core, r"red and green runs")
        self.assertIn("Playbook 3.1", core)

    def test_lessons_require_user_confirmation(self) -> None:
        for path, heading in (
            (CORE, "Git and task state"), (REFERENCE, "1.7 Learning from corrections")
        ):
            with self.subTest(path=path):
                lessons = section(read(path), heading)
                self.assertRegex(lessons, r"only when the user confirms")
                self.assertRegex(lessons, r"[Uu]nattended[^.]*proposed lessons[^.]*PR description")
                self.assertNotIn("immediately", lessons)

    def test_task_files_live_in_per_task_folders(self) -> None:
        for path in (CORE, REFERENCE, ROUTER, BRIDGE, README, EXPLAINER):
            with self.subTest(path=path):
                self.assertNotRegex(read(path), r"tasks/(?:todo|spec)\.md")
        self.assertIn("tasks/<issue-or-task-id>/spec.md", read(CORE))
        self.assertIn("tasks/lessons.md", read(CORE))
        tree = re.search(r'<div class="tree">(.*?)</div>', read(EXPLAINER), re.DOTALL)
        self.assertIsNotNone(tree)
        names = re.findall(r'<code class="tree-name">(.*?)</code>', tree.group(1))
        self.assertEqual([unescape(name) for name in names],
                         ["<issue-or-task-id>/spec.md", "<issue-or-task-id>/todo.md", "lessons.md"])

    def test_explainer_distinguishes_routine_and_high_risk(self) -> None:
        page = read(EXPLAINER)
        self.assertIn('High-risk checklist', page)
        self.assertIn('For routine work, report', page)
        self.assertIn('8,192 bytes', page)
        self.assertNotIn('none downloads anything', page)
        self.assertIn('A standalone review ends with findings', page)
        self.assertIn('An authorized maintainer', page)
        self.assertIn('new dependency or version change', page)
        self.assertIn('A Stop event grants no permission', page)

    def test_explainer_links_to_specific_panels(self) -> None:
        page = read(EXPLAINER)
        self.assertIn('location.hash', page)
        self.assertIn('"hashchange"', page)
        self.assertIn('.tree-name, .lives code', page)

    def test_explainer_and_reference_state_the_same_version(self) -> None:
        version = re.search(r"^\*\*Version (\d+\.\d+), (\w+ \d{4})\.\*\*", read(REFERENCE), re.MULTILINE)
        self.assertIsNotNone(version)
        stated = re.findall(r"Engineering Playbook v(\d+\.\d+)", read(EXPLAINER))
        self.assertGreaterEqual(len(stated), 2)
        self.assertEqual(set(stated), {version.group(1)})
        self.assertIn(f"Engineering Playbook v{version.group(1)}, {version.group(2)}", read(EXPLAINER))
        self.assertIn(f"Engineering Playbook v{version.group(1)}", read(REFERENCE))
        self.assertIn(f"## {version.group(1)} ({version.group(2)})", read(ROOT / "CHANGELOG.md"))

    def test_session_hook_descriptions_say_it_lists_task_notes(self) -> None:
        for path in (README, ROOT / "INSTALL.md", EXPLAINER, BRIDGE):
            with self.subTest(path=path):
                text = read(path)
                self.assertNotRegex(text, r"[Aa]dds task notes")
                self.assertRegex(text, r"lists? each task(?:'|’)s")

    def test_core_stays_within_the_attention_budget(self) -> None:
        rules = read(CORE).split("\n## Project\n", 1)[0]
        self.assertLess(len(rules.split()), CORE_WORD_BUDGET)

    def test_unattended_authority_stops_short_of_merge_and_release(self) -> None:
        for path, heading in (
            (CORE, "Operating mode"), (REFERENCE, "1.2 Operating modes")
        ):
            with self.subTest(path=path):
                mode = section(read(path), heading)
                self.assertRegex(mode, r"[Mm]erging, enabling auto-merge, releasing, deploying")
                self.assertIn("separate authorization", mode)

    def test_core_playbook_pointers_resolve_to_reference_headings(self) -> None:
        reference = read(REFERENCE)
        subsections = set(re.findall(r"^### (\d+\.\d+) ", reference, re.MULTILINE))
        parts = set(re.findall(r"^## (Part \d+):", reference, re.MULTILINE))
        pointers = re.findall(r"Playbook (Part \d+|\d+\.\d+)", read(CORE))
        self.assertTrue(pointers)
        for target in pointers:
            with self.subTest(target=target):
                if target.startswith("Part "):
                    self.assertIn(target, parts)
                else:
                    self.assertIn(target, subsections)

    def test_reference_cross_references_resolve_to_headings(self) -> None:
        reference = read(REFERENCE)
        subsections = set(re.findall(r"^### (\d+\.\d+) ", reference, re.MULTILINE))
        cited = set(re.findall(r"\((\d+\.\d+)\)", reference))
        self.assertTrue(cited)
        self.assertEqual(cited - subsections, set())

    def test_hook_agents_citations_match_core_headings(self) -> None:
        headings = set(re.findall(r"^## (.+)$", read(CORE), re.MULTILINE))
        sources = [("settings.json", read(SETTINGS))]
        for directory in (HOOKS_DIR, ROOT / "examples/hooks"):
            if directory.is_dir():
                for p in sorted(directory.glob("*.sh")):
                    sources.append((str(p.relative_to(ROOT)), read(p)))
        citations = []
        for name, src in sources:
            for cited in re.findall(r"\(AGENTS\.md, ([^)]+)\)", src):
                citations.append((name, cited))
        self.assertTrue(citations, "Expected at least one AGENTS.md citation in hooks")
        for name, cited in citations:
            with self.subTest(source=name, cited=cited):
                self.assertIn(cited, headings)
                if name.endswith("verify.sh"):
                    self.assertEqual(cited, "Verification and review")

    def test_skill_router_targets_exist_in_reference(self) -> None:
        reference = read(REFERENCE)
        subsections = set(re.findall(r"^### (\d+\.\d+) ", reference, re.MULTILINE))
        parts = set(re.findall(r"^## (Part \d+):", reference, re.MULTILINE))
        rows = re.findall(r"^\| [^|]+ \| ([^|]+) \|$", read(ROUTER), re.MULTILINE)
        targets = [r.strip() for r in rows if r.strip() not in ("Section", "---")]
        self.assertTrue(targets)
        for target in targets:
            with self.subTest(target=target):
                m_sub = re.match(r"^(\d+\.\d+)\b", target)
                m_part = re.match(r"^(Part \d+)\b", target)
                if m_sub:
                    self.assertIn(m_sub.group(1), subsections)
                elif m_part:
                    self.assertIn(m_part.group(1), parts)
                else:
                    self.fail(f"Unrecognized router target: {target}")

    def test_explainer_spine_matches_reference_structure(self) -> None:
        reference = read(REFERENCE)
        ref_parts = re.findall(r"^## (Part \d+):", reference, re.MULTILINE)
        ref_appendices = re.findall(r"^## (Appendix [A-Z]):", reference, re.MULTILINE)
        spine = re.findall(r'<span class="seg-label">([^<]+)</span>', read(EXPLAINER))
        spine_parts = [m.group(1) for label in spine if (m := re.match(r"^(Part \d+)\b", label))]
        spine_appendices = [m.group(1) for label in spine if (m := re.match(r"^(Appendix [A-Z])\b", label))]
        self.assertEqual(spine_parts, ref_parts)
        self.assertEqual(spine_appendices, ref_appendices)

    def test_markdown_relative_links_resolve(self) -> None:
        docs = [
            README,
            ROOT / "INSTALL.md",
            ROOT / "CONTRIBUTING.md",
            ROOT / "CHANGELOG.md",
            CORE,
            BRIDGE,
            ROUTER,
            REFERENCE,
            ROOT / ".claude/skills/qspec/SKILL.md",
            ROOT / ".claude/skills/qcheck/SKILL.md",
            ROOT / "examples/hooks/README.md",
            *sorted((ROOT / "examples").glob("*.md")),
        ]
        for doc in docs:
            if not doc.exists():
                continue
            text = read(doc)
            for label, href in re.findall(r"\[([^\]]+)\]\(([^)]+)\)", text):
                if href.startswith(("http://", "https://", "mailto:", "#")):
                    continue
                target = href.split("#", 1)[0]
                if not target:
                    continue
                resolved = (doc.parent / target).resolve()
                with self.subTest(doc=str(doc.relative_to(ROOT)), href=href):
                    self.assertTrue(resolved.exists(), f"Broken link [{label}]({href}) in {doc.name}")

    def test_explainer_html_parses_cleanly_and_has_accessible_theme_toggle(self) -> None:
        page = read(EXPLAINER)

        class BalanceChecker(HTMLParser):
            void = {
                "area", "base", "br", "col", "embed", "hr", "img", "input",
                "link", "meta", "param", "source", "track", "wbr",
            }

            def __init__(self) -> None:
                super().__init__()
                self.stack: list[str] = []
                self.errors: list[str] = []

            def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
                if tag not in self.void:
                    self.stack.append(tag)

            def handle_endtag(self, tag: str) -> None:
                if tag in self.void:
                    return
                if not self.stack or self.stack[-1] != tag:
                    self.errors.append(f"Mismatched </{tag}> (stack tail: {self.stack[-3:]})")
                else:
                    self.stack.pop()

        checker = BalanceChecker()
        checker.feed(page)
        self.assertEqual(checker.errors, [])
        self.assertEqual(checker.stack, [])
        if 'data-theme="dark"' in page:
            scripts = re.findall(r"<script>(.*?)</script>", page, re.DOTALL)
            self.assertGreaterEqual(len(scripts), 1)
            combined_js = "\n".join(scripts)
            self.assertIn("data-theme", combined_js, "Dead data-theme CSS with no JS controller")
            self.assertIn("themeBtn.hidden = false", combined_js, "Theme toggle controller must unhide button")
            btn = re.search(r'<button\b[^>]*id="theme-toggle"[^>]*>', page)
            self.assertIsNotNone(btn)
            self.assertIn("hidden", btn.group(0), "Theme toggle should stay hidden without JS")
            self.assertNotIn("aria-label=", btn.group(0), "Static aria-label hides current theme text")

    def test_lessons_stays_within_one_screen_budget(self) -> None:
        lessons = read(LESSONS)
        self.assertLessEqual(len(lessons.splitlines()), LESSONS_LINE_BUDGET)
        self.assertLessEqual(len(lessons.split()), LESSONS_WORD_BUDGET)

    def test_readme_summary_covers_pasted_text_and_verification_steps(self) -> None:
        table = section(read(README), "How it works")
        self.assertRegex(table, r"[Pp]asted text")
        self.assertRegex(table, r"verification steps")

    def test_core_reaches_part_4_test_quality_and_lessons(self) -> None:
        core = read(CORE)
        self.assertIn("Playbook Part 4", core)
        self.assertIn("Playbook 3.2", core)
        self.assertIn("Playbook 1.7", core)
        self.assertRegex(core, r"SKILL\.md|table of contents|reference")

    def test_core_preserves_reconciled_v2_policy_rules(self) -> None:
        core = read(CORE)
        self.assertRegex(core, r"beyond the ticket|beyond scope")
        self.assertRegex(core, r"Never widen scope|widen scope to unblock")
        self.assertRegex(core, r"MCP|plugins")
        self.assertRegex(core, r"BLOCKING.*evidence|evidence.*BLOCKING")

    def test_skill_router_covers_all_part_1_sections(self) -> None:
        table = read(ROUTER).split("## Gotchas", 1)[0]
        for sec in ("1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "1.8", "1.9"):
            with self.subTest(section=sec):
                self.assertIn(sec, table)

    def test_changelog_holds_release_history_outside_reference(self) -> None:
        changelog = ROOT / "CHANGELOG.md"
        self.assertTrue(changelog.exists(), "CHANGELOG.md missing")
        notes = read(changelog)
        self.assertIn("2.0", notes)
        self.assertIn("1.0", notes)
        reference = read(REFERENCE)
        self.assertNotIn("## Appendix A:", reference)
        self.assertNotIn("## Appendix B:", reference)
        self.assertIn("CHANGELOG.md", reference)

    def test_reference_covers_worktree_coordination_and_multi_harness_primitives(self) -> None:
        reference = read(REFERENCE)
        self.assertRegex(section(reference, "1.6 Context, commits, and handoff"), r"worktree")
        self.assertRegex(section(reference, "1.4 Verification first"), r"staging|live service|production")
        part7 = section(reference, "Part 7: Human Playbook: Agent Primitives")
        self.assertRegex(part7, r"Codex|Cursor|harness")

    def test_shipped_code_reviewer_subagent_is_read_only(self) -> None:
        agent_path = ROOT / ".claude/agents/code-reviewer.md"
        self.assertTrue(agent_path.exists(), "Missing .claude/agents/code-reviewer.md")
        content = read(agent_path)
        tools = re.search(r"^tools:\s*(.+)$", content, re.MULTILINE)
        self.assertIsNotNone(tools)
        self.assertEqual({t.strip() for t in tools.group(1).split(",")}, {"Read", "Grep", "Glob"})
        for tag in ("BLOCKING", "IMPORTANT", "NIT"):
            self.assertIn(tag, content)
        self.assertRegex(content, r"[Dd]o not (?:edit|rewrite|modify)")

    def test_starter_companion_skills_exist_and_route_cleanly(self) -> None:
        for name, expected_ref in (("qspec", "1.3"), ("qcheck", "6.2")):
            skill = ROOT / f".claude/skills/{name}/SKILL.md"
            with self.subTest(skill=name):
                self.assertTrue(skill.exists(), f"Missing {skill}")
                text = read(skill)
                self.assertRegex(text, re.compile(rf"^name:\s*{name}$", re.MULTILINE), "Missing frontmatter name")
                self.assertRegex(text, re.compile(r"^description:\s*.+$", re.MULTILINE))
                self.assertIn(expected_ref, text)

    def test_worked_examples_exist_and_follow_playbook_templates(self) -> None:
        checks = {
            "examples/project-section.md": ("## Project", "Test"),
            "examples/spec.md": ("## Goal", "## Out of Scope", "## Acceptance Criteria"),
            "examples/todo.md": ("Red", "Green", "## Resuming From Here"),
            "examples/adr.md": ("Status", "Context", "Decision", "Consequences", "Alternatives"),
        }
        for rel, required in checks.items():
            path = ROOT / rel
            with self.subTest(path=rel):
                self.assertTrue(path.exists(), f"Missing {rel}")
                text = read(path)
                for token in required:
                    self.assertIn(token, text)

    def test_pages_workflow_uses_pinned_actions(self) -> None:
        wf = ROOT / ".github/workflows/pages.yml"
        self.assertTrue(wf.exists(), "Missing .github/workflows/pages.yml")
        text = read(wf)
        uses = re.findall(r"uses:\s*([^\s]+)", text)
        self.assertTrue(uses)
        for action in uses:
            self.assertRegex(action, r"@[0-9a-f]{40}$", f"Action not pinned to commit SHA: {action}")

    def test_ci_whitespace_check_inspects_committed_tree_not_clean_worktree(self) -> None:
        wf = read(ROOT / ".github/workflows/hook-tests.yml")
        self.assertIn("git diff --check", wf)
        self.assertNotRegex(wf, re.compile(r"^\s*run:\s*git diff --check\s*$", re.MULTILINE))
        self.assertRegex(wf, r"4b825dc642cb6eb9a060e54bf8d69288fbee4904")
        self.assertIn("BASE_SHA:", wf)
        self.assertNotIn('git diff --check "${{', wf)

    def test_example_hooks_readme_documents_every_template_with_valid_json(self) -> None:
        readme = ROOT / "examples/hooks/README.md"
        self.assertTrue(readme.exists(), "Missing examples/hooks/README.md")
        text = read(readme)
        scripts = sorted(p.name for p in (ROOT / "examples/hooks").glob("*.sh"))
        self.assertTrue(scripts)
        for name in scripts:
            with self.subTest(script=name):
                self.assertIn(name, text)
        blocks = re.findall(r"```json\n(.*?)```", text, re.DOTALL)
        self.assertTrue(blocks, "Expected copy-paste JSON snippets in examples/hooks/README.md")
        for idx, block in enumerate(blocks):
            with self.subTest(json_block=idx):
                parsed = json.loads(block)
                self.assertIn("hooks", parsed)

    def test_explainer_has_open_graph_metadata_and_pages_publishes_og_image(self) -> None:
        og_path = ROOT / "docs/og-image.png"
        self.assertTrue(og_path.exists(), "Missing docs/og-image.png")
        raw = og_path.read_bytes()
        self.assertTrue(raw.startswith(b"\x89PNG\r\n\x1a\n"), "docs/og-image.png must be a valid PNG")
        self.assertEqual(raw[12:16], b"IHDR")
        width, height = struct.unpack(">II", raw[16:24])
        self.assertEqual((width, height), (1280, 640))
        self.assertLess(len(raw), 1_000_000, "Keep docs/og-image.png under GitHub's 1 MB social preview limit")

        page = read(EXPLAINER)
        og_url = "https://vscarpenter.github.io/EngineeringPlaybook/og-image.png"
        for expected in (
            'property="og:type" content="website"',
            'property="og:title"',
            'property="og:description"',
            f'property="og:image" content="{og_url}"',
            'property="og:image:width" content="1280"',
            'property="og:image:height" content="640"',
            'property="og:image:alt"',
            'name="twitter:card" content="summary_large_image"',
            f'name="twitter:image" content="{og_url}"',
        ):
            with self.subTest(meta=expected):
                self.assertIn(expected, page)

        pages_wf = read(ROOT / ".github/workflows/pages.yml")
        self.assertIn("docs/og-image.png", pages_wf)
        self.assertIn("cp docs/og-image.png _site/og-image.png", pages_wf)

    def test_explainer_header_links_to_repository(self) -> None:
        header = re.search(r"<header\b[^>]*>(.*?)</header>", read(EXPLAINER), re.DOTALL)
        self.assertIsNotNone(header)
        self.assertRegex(
            header.group(1),
            r'<a\b[^>]*href="https://github\.com/vscarpenter/EngineeringPlaybook/?"[^>]*>[^<]*GitHub[^<]*</a>',
        )

    def test_explainer_footer_links_to_vinny_dev(self) -> None:
        page = read(EXPLAINER)
        footer = re.search(r"<footer\b[^>]*>(.*?)</footer>", page, re.DOTALL)
        self.assertIsNotNone(footer, "Missing <footer> in docs/explainer.html")
        self.assertIn('href="https://vinny.dev"', footer.group(1))
        self.assertIn(">vinny.dev</a>", footer.group(1))


if __name__ == "__main__":
    unittest.main()
