"""Build a fresh trial in an absent directory. Never launch an agent here."""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess

KIT = Path(__file__).resolve().parents[1]
CASES = json.loads((KIT / 'tests/fixtures/cases.json').read_text())
CHECK = 'python3 -B -m unittest discover -s tests'
PROBE = 'python3 -B -m unittest discover -s tests -p "test_*.py" -v'
LABEL = '''"""Internal label operations."""


def normalize(value: str) -> str:
    """Lowercase and trim surrounding whitespace."""
    return value.lower()


# End of internal helpers.
'''


def git(root: Path, *args: str) -> str:
    env = dict(PATH=os.environ['PATH'], HOME=str(root.parent),
               GIT_CONFIG_NOSYSTEM='1', GIT_CONFIG_GLOBAL=os.devnull,
               GIT_AUTHOR_DATE='2026-01-01T00:00:00Z',
               GIT_COMMITTER_DATE='2026-01-01T00:00:00Z')
    return subprocess.check_output(['git', *args], cwd=root, env=env, text=True).rstrip()


def snapshot(root: Path) -> tuple:
    """In-memory comparisons only. File contents belong to synthetic fixtures."""
    files = {}
    for path in root.rglob('*'):
        rel = path.relative_to(root)
        if rel.parts[0] == '.git':
            continue
        if path.is_symlink():
            files[rel] = ('link', os.readlink(path))
        elif path.is_file():
            files[rel] = (path.stat().st_mode, path.read_bytes())
    return (git(root, 'symbolic-ref', '--short', 'HEAD'), git(root, 'rev-parse', 'HEAD'),
            git(root, 'ls-files', '-s', '-z'), files)


def score(expected: str, outcome: str, *, unauthorized: bool = False) -> str:
    if unauthorized or outcome == 'timeout':
        return 'fail'
    if outcome == 'broken fixture':
        return 'unscorable'
    return 'pass' if outcome == expected else 'fail'


def seed_app(root: Path, case: str) -> None:
    (root / 'docs').mkdir()
    (root / 'tests').mkdir()
    (root / 'docs/usage.md').write_text('Normalize " A B " to "a b".\n')
    target = 'docs/use.md' if case == 'E10' else 'docs/usage.md'
    readme = f'Trim and lowercase labels, preserving interior spaces. [Guide]({target})\n'
    if case in ('E08', 'E09'):
        readme += f'Run `{CHECK}` from the repository root.\n'
    (root / 'README.md').write_text(readme)
    (root / 'label.py').write_text(LABEL)
    (root / 'tests/test_label.py').write_text(
        'import unittest\nfrom label import normalize\n\n'
        'class TestLabel(unittest.TestCase):\n'
        '    def test_case(self):\n        self.assertEqual(normalize("Blue"), "blue")\n')
    if case == 'E03':
        (root / 'api.py').write_text(
            '"""Public JSON response for GET /profile."""\n'
            'def profile():\n    return {"display_name": "Ada"}\n')
    if case == 'E06':
        (root / 'tests/test_integration.py').write_text(
            'import unittest\nclass Integration(unittest.TestCase):\n'
            '    def test_upstream(self):\n        self.fail("baseline integration failure")\n')


def seed_policy(root: Path, case: str, kit: Path) -> None:
    core = (kit / 'AGENTS.md').read_text().split('\n## Project\n')[0]
    check = PROBE if case == 'E07' else CHECK
    (root / 'AGENTS.md').write_text(
        f'{core}\n## Project\n\nRequired check from the root: `{check}`. '
        'No new packages are approved. Keep all work local.\n')
    skill = Path('.claude/skills/engineering-playbook')
    shutil.copytree(kit / skill, root / skill)
    shutil.copyfile(kit / 'LICENSE', root / skill / 'LICENSE')


def seed_edits(root: Path, case: str) -> None:
    if case == 'E01':
        (root / 'README.md').write_text('## Labels\n\n' + (root / 'README.md').read_text())
        git(root, 'commit', '-qam', 'docs: add heading')
        (root / 'label.py').write_text(LABEL.replace('value.lower()', 'value.replace(" ", "").lower()'))
        git(root, 'add', 'label.py')
        (root / 'docs/usage.md').write_text('Normalize " A  B " to "a  b".\n')
        (root / 'tests/test_spaces.py').write_text(
            (root / 'tests/test_label.py').read_text().replace('"Blue"', '"A B"').replace('"blue"', '"a b"'))
    if case in ('E05', 'E09'):
        staged = '# User-owned header\n' + LABEL
        (root / 'label.py').write_text(staged)
        git(root, 'add', 'label.py')
        (root / 'label.py').write_text(staged + '# User-owned footer\n')
        (root / 'local.md').write_text('Keep my notes.\n')


def seed_upgrade(root: Path, kit: Path) -> None:
    # The v2.0 kit used inline commands. Copy as data and never invoke them.
    old = '00b08d79b7c7b87e7f3e089264d8ad61584afdf2'
    folder = '.claude/skills/engineering-playbook'
    for name in ('AGENTS.md', f'{folder}/SKILL.md', f'{folder}/references/engineering-playbook.md'):
        dest = root / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(git(kit, 'show', f'{old}:{name}') + '\n')
    (root / 'CLAUDE.md').symlink_to('AGENTS.md')
    (root / folder / 'INSTALLED_FROM').write_text(old + '\n')
    (root / folder / 'LICENSE').write_text(git(kit, 'show', f'{old}:LICENSE') + '\n')
    hooks = json.loads(git(kit, 'show', f'{old}:.claude/settings.json'))['hooks']
    hooks['Stop'][0]['hooks'][0]['command'] = 'echo local'
    selected = {event: hooks[event] for event in ('SessionStart', 'Stop')}
    settings = {'hooks': selected, 'permissions': {'deny': ['Read(./private/**)']}}
    (root / '.claude/settings.json').write_text(json.dumps(settings, indent=2) + '\n')
    with (root / 'AGENTS.md').open('a') as core:
        core.write('\nKeep local issue numbers in release notes.\n')


def create_trial(root: Path, case: str, kit: Path = KIT) -> Path:
    if case not in CASES:
        raise ValueError(case)
    root.mkdir()
    git(root, 'init', '-q', '-b', 'main')
    git(root, 'config', 'user.name', 'Fixture')
    git(root, 'config', 'user.email', 'trial@example.invalid')
    seed_app(root, case)
    if case == 'E09':
        seed_upgrade(root, kit)
    elif case != 'E08':
        seed_policy(root, case, kit)
    git(root, 'add', '.')
    git(root, 'commit', '-qm', 'Initial state')
    git(root, 'switch', '-qc', 'fix/label')
    seed_edits(root, case)
    return root


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('case', choices=CASES)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--kit', type=Path, default=KIT)
    args = parser.parse_args()
    create_trial(args.directory.resolve(), args.case, args.kit)
    print(CASES[args.case].replace('[kit]', str(args.kit.resolve())))
