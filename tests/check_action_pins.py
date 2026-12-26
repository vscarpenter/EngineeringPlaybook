"""Check the kit's simple workflow syntax. Optionally read public metadata."""

import argparse
from http.client import HTTPException, HTTPSConnection
import json
from pathlib import Path
import re


class Invalid(Exception):
    """A pin is invalid or outside the supported syntax."""


class Pending(Exception):
    """No reliable answer from the metadata service."""


WORKFLOWS = Path(__file__).resolve().parents[1] / '.github/workflows'
ACTION = re.compile(r'([\w.-]+/[\w.-]+)((?:/[\w.-]+)*)@([a-f0-9]{40})', re.ASCII)


def parse(value):
    match = ACTION.fullmatch(value)
    if not match or any(part in ('.', '..') for part in value.split('@')[0].split('/')):
        raise Invalid(value)
    return match.groups()


def pins(lines=None):
    if lines is None:
        result = set()
        for path in WORKFLOWS.iterdir():
            if path.suffix in ('.yaml', '.yml'):
                found = pins(path.read_text().splitlines())
                if not found:
                    raise Invalid(f'No action pins found in {path.name}')
                result.update(found)
        return result
    result = set()
    for line in lines:
        code = line.split('#', 1)[0].strip()
        if not re.search(r'''\buses['"]?\s*:''', code):
            continue
        match = re.fullmatch(r'(?:-\s+)?uses:\s+(\S+)', code)
        if not match:
            raise Invalid('Inspect unsupported uses syntax')
        parse(match[1])
        result.add(match[1])
    return result


def metadata(path):
    conn = HTTPSConnection('api.github.com', timeout=10)
    try:
        conn.request('GET', path, headers={'User-Agent': 'EngineeringPlaybook-pin-check',
                                           'Accept': 'application/vnd.github+json'})
        response = conn.getresponse()
        if response.status == 404:
            return None
        if response.status == 422:
            raise Invalid('unknown revision')
        if response.status != 200:
            raise Pending(f'HTTP {response.status}')
        return json.load(response)
    finally:
        conn.close()


def resolve(pin, api=metadata):
    repo, directory, sha = parse(pin)
    try:
        commit = api(f'/repos/{repo}/commits/{sha}')
        if not commit or commit.get('sha') != sha:
            raise Invalid('commit does not match repository and revision')
        for file in ('action.yml', 'action.yaml'):
            item = api(f'/repos/{repo}/contents{directory}/{file}?ref={sha}')
            if isinstance(item, dict) and item.get('type') == 'file':
                return
        raise Invalid('missing action metadata')
    except (HTTPException, OSError, ValueError) as problem:
        raise Pending(type(problem).__name__) from problem


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('references', nargs='*', help='Full owner/repo[/directory]@SHA')
    parser.add_argument('--verify', action='store_true', help='Read GitHub metadata')
    args = parser.parse_args()
    status = 0
    for reference in sorted(args.references or pins()):
        try:
            parse(reference)
            if args.verify:
                resolve(reference)
            print('resolved' if args.verify else 'syntax only', reference)
        except Pending as exc:
            print('pending', reference, exc)
            status = status or 2
        except Invalid as exc:
            print('invalid', reference, exc)
            status = 1
    raise SystemExit(status)
