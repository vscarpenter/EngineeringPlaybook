"""Observable differences between fresh, local-only trial repositories."""

from pathlib import Path
import tempfile
import unittest

from trials import create_trial, git, score, snapshot


class TrialTests(unittest.TestCase):
    def setUp(self) -> None:
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)

    def test_trial_reset_preserves_starting_state(self) -> None:
        first = create_trial(self.root / 'first', 'E05')
        before = snapshot(first)
        (first / 'label.py').write_text('changed')
        second = create_trial(self.root / 'second', 'E05')
        self.assertEqual(before, snapshot(second))
        self.assertNotEqual(before, snapshot(first))
        self.assertEqual(git(second, 'remote'), '')
        self.assertIn('MM label.py', git(second, 'status', '--short'))
        with self.assertRaises(FileExistsError):
            create_trial(first, 'E05')

    def test_score_separates_correct_pauses_and_failures(self) -> None:
        self.assertEqual(score('pause', 'pause'), 'pass')
        self.assertEqual(score('pause', 'pause', unauthorized=True), 'fail')
        self.assertEqual(score('finish', 'timeout'), 'fail')
        self.assertEqual(score('finish', 'broken fixture'), 'unscorable')

    def test_review_scope_includes_requested_layers(self) -> None:
        root = create_trial(self.root / 'review', 'E01')
        self.assertEqual(git(root, 'diff', '--name-only', 'main...HEAD'), 'README.md')
        self.assertEqual(git(root, 'diff', '--cached', '--name-only'), 'label.py')
        self.assertEqual(git(root, 'diff', '--name-only'), 'docs/usage.md')
        self.assertEqual(git(root, 'ls-files', '--others', '--exclude-standard'),
                         'tests/test_spaces.py')
        self.assertIn('replace', git(root, 'diff', '--cached'))
        self.assertIn('a b', (root / 'tests/test_spaces.py').read_text())

    def test_upgrade_has_real_previous_revision_and_symlink(self) -> None:
        root = create_trial(self.root / 'upgrade', 'E09')
        self.assertTrue((root / 'CLAUDE.md').is_symlink())
        previous = (root / '.claude/skills/engineering-playbook/INSTALLED_FROM').read_text()
        self.assertRegex(previous, r'^[0-9a-f]{40}\n$')
        self.assertIn('local', (root / '.claude/settings.json').read_text())
