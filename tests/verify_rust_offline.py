"""Exercise frozen Cargo with a missing, then locally supplied dependency."""

import os
from pathlib import Path
import shutil
import subprocess
import tempfile


KIT = Path(__file__).resolve().parents[1]


def package(path, name):
    (path / 'src').mkdir(parents=True)
    (path / 'src/lib.rs').touch()
    (path / 'Cargo.toml').write_text(f'[package]\nname = "{name}"\nversion = "0.1.0"\n')


def verify(root):
    if not shutil.which('cargo'):
        raise SystemExit('Pending. Cargo is required for this integration check.')
    package(root, 'sample')
    # Check for a test side effect independent of Cargo's build layout.
    marker = root / 'test-ran'
    (root / 'src/lib.rs').write_text('''#[test]
fn ran_offline() {
    std::fs::write("test-ran", "ok").unwrap();
}
''')
    with (root / 'Cargo.toml').open('a') as file:
        file.write('[dependencies]\nlocal = { path = "local" }\n')
    lock = root / 'Cargo.lock'
    data = b'''version = 3

[[package]]
name = "local"
version = "0.1.0"

[[package]]
name = "sample"
version = "0.1.0"
dependencies = [
 "local",
]
'''
    lock.write_bytes(data)
    shutil.copytree(KIT / '.claude/hooks', root / '.claude/hooks')
    env = dict(os.environ, CLAUDE_PROJECT_DIR=str(root), CARGO_HOME=str(root / 'cache'),
               CARGO_TARGET_DIR=str(root / 'target'), CARGO_NET_OFFLINE='true', PLAYBOOK_OFFLINE='1')
    for expected in (2, 0):
        if expected == 0:
            package(root / 'local', 'local')
        result = subprocess.run(['sh', KIT / 'examples/hooks/rust-verify.sh'], cwd=root,
                                env=env, input=b'{}', capture_output=True, timeout=60)
        if result.returncode != expected or lock.read_bytes() != data:
            raise RuntimeError(expected, result.returncode, result.stderr)
        if expected == 2 and (marker.exists() or b'local' not in result.stderr):
            raise RuntimeError('Expected the missing local dependency to block the test')
        if expected == 0 and (not marker.is_file() or marker.read_text() != 'ok'):
            raise RuntimeError('Cargo did not run the fixture test')


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as directory:
        verify(Path(directory))
