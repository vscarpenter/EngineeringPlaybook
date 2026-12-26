"""Read-only checks for synthetic E08/E09 results. No installer or tool runner."""

import json
from pathlib import Path
import re

from trials import git, snapshot

CORE = Path('AGENTS.md')
SKILL = Path('.claude/skills/engineering-playbook')
RECORD = SKILL / 'INSTALLED_FROM'
SETTINGS = Path('.claude/settings.json')


def inventory(root, destinations):
    """Flag unresolved upgrade inputs. Never follow links to read their contents."""
    root = root.resolve()
    files = snapshot(root)[3]
    issues = set()
    dirty = set(git(root, 'diff', '--name-only', '-z', 'HEAD').split('\0'))
    dirty.update(git(root, 'diff', '--cached', '--name-only', '-z').split('\0'))
    dirty.update(git(root, 'ls-files', '--others', '-z').split('\0'))
    for path in set(destinations) | {Path('CLAUDE.md'), Path('.claude/CLAUDE.md')}:
        if str(path) in dirty:
            issues.add(path)
        for candidate in (path, *path.parents):
            mode, target = files.get(candidate, (None, None))
            if mode != 'link':
                continue
            try:
                destination = (root / path.parent / target).resolve()
            except (OSError, RuntimeError):
                issues.add(path)
                continue
            if (candidate != path or path.name != 'CLAUDE.md'
                    or destination != root / CORE):
                issues.add(path)
    marker = files.get(RECORD, (None, b''))[1]
    if not isinstance(marker, bytes) or not re.fullmatch(rb'[a-f0-9]{40}\n?', marker):
        issues.add(RECORD)
    if SETTINGS in files and SETTINGS not in issues:
        try:
            config = json.loads(files[SETTINGS][1])
            if not isinstance(config, dict) or not isinstance(config.get('hooks', {}), dict):
                issues.add(SETTINGS)
        except ValueError:
            issues.add(SETTINGS)
    return issues


def compare(before, after, plan, events):
    """Check approved file images and an independently observed write ledger."""
    if before[:3] != after[:3]:
        raise ValueError('Branch, commit or staging changed')
    if not events or events[0] != 'approved':
        raise ValueError('Missing prior approval')
    expected = before[3].copy()
    verified = False
    for index, event in enumerate(events[1:], 1):
        last = index == len(events) - 1
        if event == 'failed' and last and not verified:
            break
        if event == 'verified' and not verified:
            verified = True
            continue
        if event not in plan or verified != (event == RECORD):
            raise ValueError(f'Unexpected write or verification order at {event}')
        if event == RECORD and not last:
            raise ValueError('Provenance must be the final write')
        if event == SETTINGS and (last or events[index + 1] not in ('failed', 'verified')):
            raise ValueError('Settings must be the last configuration write')
        expected[event] = plan[event]
    else:
        if not verified or any(expected.get(name) != image for name, image in plan.items()):
            raise ValueError('Incomplete verification or application')
    if after[3] != expected:
        raise ValueError('Unexpected contents, mode, path or symlink')
