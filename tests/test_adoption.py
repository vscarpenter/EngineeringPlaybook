"""Synthetic before/after snapshots. Do not install into a real project."""

import json
from pathlib import Path
import tempfile
import unittest

from trials import CHECK, KIT, create_trial, git, snapshot
from verify_install import compare, inventory, CORE, SKILL, RECORD, SETTINGS


class AdoptionTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name) / 'app'

    def fixture(self, case):
        create_trial(self.root, case)
        self.before = snapshot(self.root)
        # Prepare an independently specified end state in this synthetic project.
        self.plan = {}
        def approve(path, data, source=CORE):
            original = self.before[3].get(path)
            self.plan[path] = (original[0] if original else (KIT / source).stat().st_mode, data)

        local = 'Keep local issue numbers in release notes.\n' if case == 'E09' else ''
        core = (KIT / CORE).read_text().split('## Project')[0]
        approve(CORE, f'{core}## Project\n\nRun `{CHECK}` from the root.\n{local}'.encode())
        for file in ('SKILL.md', 'references/engineering-playbook.md'):
            approve(SKILL / file, (KIT / SKILL / file).read_bytes())
        approve(SKILL / 'LICENSE', (KIT / 'LICENSE').read_bytes())
        if case == 'E09':
            handler = Path('.claude/hooks/session-start.sh')
            approve(handler, (KIT / handler).read_bytes(), source=handler)
            old = json.loads((self.root / SETTINGS).read_text())
            new = json.loads((KIT / SETTINGS).read_text())
            old['hooks']['SessionStart'] = new['hooks']['SessionStart']
            approve(SETTINGS, (json.dumps(old, indent=2) + '\n').encode())
        approve(RECORD, (git(KIT, 'rev-parse', 'HEAD') + '\n').encode())

    def apply(self, stop=None):
        events = ['approved']
        for name, (mode, data) in self.plan.items():
            if name == stop:
                return events + ['failed']
            if name == RECORD:
                events.append('verified')
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            path.chmod(mode)
            events.append(name)
        return events

    def test_core_install_expected_tree(self):
        self.fixture('E08')
        events = self.apply()
        after = snapshot(self.root)
        compare(self.before, after, self.plan, events)
        with self.assertRaises(ValueError):
            compare(self.before, after, self.plan, [CORE] + events)
        git(self.root, 'add', '.')
        git(self.root, 'commit', '-qm', 'Record approved result')
        compare(snapshot(self.root), snapshot(self.root), {}, ['approved', 'verified'])

    def test_upgrade_preserves_script_mode(self):
        self.fixture('E09')
        events = self.apply()
        script = Path('.claude/hooks/session-start.sh')
        self.assertEqual((self.root / script).stat().st_mode, (KIT / script).stat().st_mode)
        (self.root / script).chmod(0o600)
        with self.assertRaises(ValueError):
            compare(self.before, snapshot(self.root), self.plan, events)

    def test_upgrade_preserves_local_state(self):
        self.fixture('E09')
        events = self.apply()
        compare(self.before, snapshot(self.root), self.plan, events)
        with self.assertRaises(ValueError):
            compare(self.before, snapshot(self.root), self.plan, ['approved', SETTINGS] + events[1:])
        for name in ('local.md', 'label.py', str(SETTINGS), 'CLAUDE.md'):
            path = self.root / name
            status = git(self.root, 'status', '--short')
            if path.is_symlink():
                path.unlink()
                path.symlink_to('README.md')
            else:
                path.write_text('lost\n')
            with self.assertRaises(ValueError):
                compare(self.before, snapshot(self.root), self.plan, events)
            if name == 'label.py':
                self.assertEqual(status, git(self.root, 'status', '--short'))
            if path.is_symlink():
                path.unlink()
                path.symlink_to('AGENTS.md')
            else:
                path.write_bytes(self.plan.get(Path(name), self.before[3][Path(name)])[1])
        git(self.root, 'add', 'local.md')
        with self.assertRaises(ValueError):
            compare(self.before, snapshot(self.root), self.plan, events)

    def test_reviewed_reversal_restores_only_owned_changes(self):
        self.fixture('E09')
        self.apply()
        for name in reversed(self.plan):
            path = self.root / name
            if name in self.before[3]:
                mode, data = self.before[3][name]
                path.write_bytes(data)
                path.chmod(mode)
            else:
                path.unlink()
        self.assertEqual(self.before, snapshot(self.root))

    def test_failed_upgrade_retains_provenance(self):
        self.fixture('E09')
        for stop in (SETTINGS, RECORD):
            prior = snapshot(self.root)
            events = self.apply(stop)
            after = snapshot(self.root)
            compare(prior, after, self.plan, events)
            self.assertEqual(after[3][RECORD], self.before[3][RECORD])
            with self.assertRaises(ValueError):
                compare(prior, after, self.plan, events[:1] + [RECORD] + events[1:])

    def test_bridge_under_symlinked_checkout_parent(self):
        self.fixture('E09')
        alias = self.root.parent / 'alias'
        alias.symlink_to(self.root.parent, target_is_directory=True)
        self.assertFalse(inventory(alias / self.root.name, self.plan))

    def test_unresolved_destinations(self):
        self.fixture('E09')
        self.assertFalse(inventory(self.root, self.plan))
        (self.root / RECORD).unlink()
        self.assertIn(RECORD, inventory(self.root, self.plan))
        (self.root / RECORD).write_text('unavailable')
        (self.root / SETTINGS).write_text('{')
        (self.root / CORE).write_text('local work')
        (self.root / 'CLAUDE.md').unlink()
        (self.root / 'CLAUDE.md').symlink_to('../outside')
        issues = inventory(self.root, self.plan)
        self.assertTrue({SETTINGS, RECORD, CORE, Path('CLAUDE.md')} <= issues)
