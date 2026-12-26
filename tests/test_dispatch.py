"""Exercise event routing as well as the installed handler strings."""

import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
HOOKS = json.loads((ROOT / '.claude/settings.json').read_text())['hooks']


def select(hooks: dict, event: str, target: str) -> list[str]:
    return [handler['command'] for group in hooks.get(event, [])
            if re.search(group.get('matcher', ''), target)
            for handler in group['hooks']]


class DispatchTests(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.project = Path(temp.name).resolve() / 'sample repo'
        self.bin = self.project / 'bin'
        self.bin.mkdir(parents=True)
        scripts = self.project / '.claude/hooks'
        shutil.copytree(ROOT / '.claude/hooks', scripts)
        for path in (ROOT / 'examples/hooks').glob('*.sh'):
            shutil.copyfile(path, scripts / path.name)
        for name in ('jq', 'grep', 'cat', 'tail'):
            (self.bin / name).symlink_to(shutil.which(name))
        for name in ('git', 'npm', 'pnpm', 'go', 'cargo', 'pytest', 'gitleaks',
                     'node_modules/.bin/biome'):
            tool = self.bin / name if '/' not in name else self.project / name
            tool.parent.mkdir(parents=True, exist_ok=True)
            tool.write_text('#!/bin/sh\nprintf "%s %s|%s\\n" "${0##*/}" "$*" "$PWD" >> "$CLAUDE_PROJECT_DIR/log"\n')
            tool.chmod(0o700)
        (self.project / 'tasks/demo').mkdir(parents=True)
        (self.project / 'tasks/demo/todo.md').touch()
        (self.project / 'tasks/lessons.md').write_text('fixture lesson\n')
        self.log = self.project / 'log'
        (self.project / 'package.json').write_text('{"scripts":{"test":"stub"}}')
        for name in ('go.mod', 'Cargo.toml', 'pytest.ini', 'package-lock.json', 'pnpm-lock.yaml'):
            (self.project / name).touch()

    def dispatch(self, hooks: dict, event: str, target: str, active: bool = False) -> list[str]:
        self.log.write_text('')
        payload = dict(hook_event_name=event, source=target, tool_name=target,
                       tool_input=dict(command='git commit -m demo',
                                       file_path=str(self.project / 'package.json')),
                       stop_hook_active=active)
        env = dict(PATH=str(self.bin), CLAUDE_PROJECT_DIR=str(self.project))
        for handler in select(hooks, event, target):
            result = subprocess.run(['/bin/sh', '-c', handler], env=env, cwd=self.bin, input=json.dumps(payload),
                           text=True, check=True, capture_output=True, timeout=10)
            if event == 'SessionStart':
                self.assertEqual(result.stdout.splitlines(),
                                 ['## tasks/lessons.md', 'fixture lesson', 'Task notes: tasks/demo/todo.md'])
        entries = [line.rsplit('|', 1) for line in self.log.read_text().splitlines()]
        for command, cwd in entries:
            expected = self.bin if command.startswith('git -C ') else self.project
            self.assertEqual(cwd, str(expected))
        return [name.strip() for name, _ in entries]

    def test_hook_event_dispatch(self) -> None:
        for source in ('startup', 'resume', 'compact'):
            self.assertEqual(self.dispatch(HOOKS, 'SessionStart', source), ['git log --oneline -5'])
        self.assertFalse(select(HOOKS, 'SessionStart', 'clear'))
        for tool in ('Edit', 'Write'):
            self.assertCountEqual(self.dispatch(HOOKS, 'PostToolUse', tool), [
                'biome format --write ' + str(self.project / 'package.json'),
                'npm audit --audit-level=high'])
        for event in ('PreToolUse', 'PostToolUse'):
            self.assertFalse(select(HOOKS, event, 'Read'))
        self.assertEqual(len(select(HOOKS, 'PreToolUse', 'Bash')), 1)
        self.assertIn('guard-bash.sh', select(HOOKS, 'PreToolUse', 'Bash')[0])
        self.assertEqual(self.dispatch(HOOKS, 'PreToolUse', 'Bash'),
                         [f'git -C {self.project} symbolic-ref --short HEAD'])
        self.assertFalse(select(HOOKS, 'PostToolUse', 'Bash'))
        self.assertEqual(self.dispatch(HOOKS, 'Stop', ''), ['npm test'])
        self.assertFalse(self.dispatch(HOOKS, 'Stop', '', True))

    def test_declined_effects_do_not_run(self) -> None:
        review = {event: HOOKS[event] for event in ('PreToolUse', 'SessionStart')}
        for plan in ({}, review):
            self.assertFalse(self.dispatch(plan, 'PostToolUse', 'Edit'))
            self.assertFalse(self.dispatch(plan, 'Stop', ''))
        # Keep the local formatter but omit registry access.
        formatter = {'PostToolUse': [
            dict(group, hooks=[item for item in group['hooks']
                               if 'format-biome.sh' in item['command']])
            for group in HOOKS['PostToolUse']
        ]}
        self.assertEqual(self.dispatch(formatter, 'PostToolUse', 'Edit'),
                         ['biome format --write ' + str(self.project / 'package.json')])
        (self.project / 'node_modules/.bin/biome').unlink()
        self.assertFalse(self.dispatch(formatter, 'PostToolUse', 'Write'))

    def test_example_handler_strings(self) -> None:
        readme = (ROOT / 'examples/hooks/README.md').read_text()
        recipes = [json.loads(item)['hooks'] for item in re.findall(
            r'```json\n(.*?)```', readme, re.S)]
        observed = []
        for hooks in recipes:
            event, = hooks
            target = {'Stop': '', 'PreToolUse': 'Bash', 'PostToolUse': 'Write'}[event]
            if event == 'PreToolUse':
                hooks[event] = HOOKS[event] + hooks[event]
            observed.extend(self.dispatch(hooks, event, target))
            if event == 'Stop':
                self.assertFalse(self.dispatch(hooks, event, target, True))
            else:
                self.assertFalse(select(hooks, event, 'Read'))
        self.assertCountEqual(observed, [
            'pytest', 'go test ./...', 'cargo test', 'pnpm audit --audit-level=high',
            f'git -C {self.project} symbolic-ref --short HEAD',
            'gitleaks git --pre-commit --staged --redact --no-banner'])
