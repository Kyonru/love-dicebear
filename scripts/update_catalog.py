"""Sync the latest stable DiceBear catalog and record its upstream version."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
STABLE = r'(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}'
VERSION = rf"local M = \{{version = '({STABLE})'\}}"


def git(upstream, *args):
    return subprocess.check_output(['git', '-C', str(upstream), *args])


def version_key(version):
    return tuple(map(int, version.split('.')))


def bump_library_version(library_version, current, incoming):
    major, minor, patch = version_key(library_version)
    if incoming[0] != current[0]:
        return f'{major + 1}.0.0', 'major'
    if incoming[1] != current[1]:
        return f'{major}.{minor + 1}.0', 'minor'
    return f'{major}.{minor}.{patch + 1}', 'patch'


def latest_release(upstream):
    tags = git(upstream, 'tag', '--list').decode().splitlines()
    versions = [tag[1:] for tag in tags if re.fullmatch('v' + STABLE, tag)]
    if not versions:
        raise ValueError('No stable DiceBear release tags found in the upstream checkout')
    version = max(versions, key=version_key)
    pin = git(upstream, 'rev-parse', f'refs/tags/v{version}^{{commit}}').decode().strip()
    return version, pin


def read_catalog(upstream, pin):
    incoming = {}
    entries = git(upstream, 'ls-tree', '-z', f'{pin}:src').split(b'\0')
    for entry in filter(None, entries):
        info, name = entry.split(b'\t', 1)
        if not name.endswith(b'.json'):
            continue
        mode, _, blob = info.split()
        if mode not in (b'100644', b'100755') or not re.fullmatch(rb'[a-z][a-z0-9-]*\.json', name) or name == b'registry.json':
            raise ValueError(f'Invalid style path: {name!r}')
        name = name.decode('ascii')
        data = git(upstream, 'cat-file', 'blob', blob.decode('ascii'))
        definition = json.loads(data)
        if not isinstance(definition, dict) or not definition.get('meta', {}).get('license'):
            raise ValueError(f'Missing definition or license: {name}')
        incoming[name] = data
    if not incoming:
        raise ValueError('Upstream catalog is empty; refusing to remove every style')
    return incoming


def catalog_badge(version):
    return (f'[![DiceBear styles v{version}](https://img.shields.io/badge/DiceBear%20styles-v{version}-blue)]'
            f'(https://github.com/dicebear/styles/tree/v{version})')


def update(root, upstream):
    version, pin = latest_release(upstream)
    vendor = root / 'vendor'
    version_file = vendor / 'dicebear-styles.version'
    current_version = version_file.read_text().strip()
    if not re.fullmatch(STABLE, current_version):
        raise ValueError('Expected a stable DiceBear version in vendor/dicebear-styles.version')
    current_semver, upstream_semver = version_key(current_version), version_key(version)
    pin_file = vendor / 'dicebear-styles.commit'
    old_pin = pin_file.read_text().strip()
    if upstream_semver < current_semver:
        return None
    if upstream_semver == current_semver:
        if pin != old_pin:
            raise ValueError(f'DiceBear tag v{version} points to {pin}, but this version already uses {old_pin}')
        return None

    init = root / 'love_dicebear/init.lua'
    source = init.read_text()
    match = re.search(VERSION, source)
    if not match:
        raise ValueError('Expected a stable MAJOR.MINOR.PATCH library version')
    library_version, bump = bump_library_version(match[1], current_semver, upstream_semver)

    readme = root / 'README.md'
    readme_source = readme.read_text()
    old_badge = catalog_badge(current_version)
    if old_badge not in readme_source:
        raise ValueError(f'README badge does not match the recorded DiceBear version v{current_version}')

    incoming = read_catalog(upstream, pin)
    current = {p.name for p in vendor.glob('*.json')}
    for name, data in incoming.items():
        (vendor / name).write_bytes(data)
    for name in current - incoming.keys():
        (vendor / name).unlink()
        (root / 'love_dicebear/styles' / (Path(name).stem + '.lua')).unlink(missing_ok=True)
    notices = root / 'THIRD_PARTY.md'
    notices.write_text(notices.read_text().replace(old_pin, pin))
    pin_file.write_text(pin + '\n')
    subprocess.run([sys.executable, str(root / 'scripts/import_style.py')], cwd=root, check=True)
    init.write_text(source[:match.start(1)] + library_version + source[match.end(1):])
    readme.write_text(readme_source.replace(old_badge, catalog_badge(version)))
    version_file.write_text(version + '\n')
    print(f'Prepared love-dicebear v{library_version} with DiceBear styles v{version}: {len(incoming)} styles at {pin}')
    return f'v{version}', f'v{library_version}', bump


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--upstream', required=True, type=Path)
    args = parser.parse_args()
    result = update(ROOT, args.upstream.resolve())
    if result and (output := os.environ.get('GITHUB_OUTPUT')):
        tag, library_tag, bump = result
        with open(output, 'a') as stream:
            print(f'tag={tag}', file=stream)
            print(f'library_tag={library_tag}', file=stream)
            print(f'bump={bump}', file=stream)


if __name__ == '__main__':
    main()
