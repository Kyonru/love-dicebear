"""Summarize the current release using its catalog and notable commits."""
import argparse
from pathlib import Path
import re
import subprocess

from package_release import SEMVER

ROOT = Path(__file__).resolve().parents[1]
STABLE_TAG = re.compile(r'v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)')
CHANGE = re.compile(r'(feat|fix|perf)(?:\(([^)]+)\))?(!)?: (.+)')


def git(root, *args):
    return subprocess.check_output(['git', '-C', str(root), *args], text=True).strip()


def existing_styles(root, ref):
    paths = git(root, 'ls-tree', '-r', '--name-only', ref, '--', 'vendor').splitlines()
    return {Path(path).stem for path in paths if re.fullmatch(r'vendor/[a-z0-9-]+\.json', path)}


def summarize(root, tag, repository, ref='HEAD'):
    if not re.fullmatch('v' + SEMVER, tag):
        raise ValueError('Expected a vMAJOR.MINOR.PATCH release tag')
    version = tuple(map(int, tag[1:].split('-', 1)[0].split('.')))
    tags = git(root, 'tag', '--merged', ref, '--list', 'v*').splitlines()
    stable = [tuple(map(int, match.groups())) for name in tags if (match := STABLE_TAG.fullmatch(name))]
    previous_version = max((candidate for candidate in stable if candidate < version), default=None)
    previous = 'v' + '.'.join(map(str, previous_version)) if previous_version else None

    catalog = git(root, 'show', f'{ref}:vendor/dicebear-styles.version')
    pin = git(root, 'show', f'{ref}:vendor/dicebear-styles.commit')
    notes = [f'Bundles [DiceBear styles v{catalog}](https://github.com/dicebear/styles/tree/{pin}).']
    changes = []
    if previous:
        old_styles, styles = existing_styles(root, previous), existing_styles(root, ref)
        for verb, names in [('Added', styles - old_styles), ('Removed', old_styles - styles)]:
            if names:
                listed = ', '.join(f'`{name}`' for name in sorted(names)[:8])
                if len(names) > 8:
                    listed += f', and {len(names) - 8} more'
                changes.append(f'{verb} {listed}.')

    breaking, highlights = [], []
    subject_range = f'{previous}..{ref}' if previous else ref
    for subject in git(root, 'log', '--no-merges', '--format=%s', subject_range).splitlines():
        match = CHANGE.fullmatch(subject)
        if not match:
            continue
        _, scope, is_breaking, title = match.groups()
        if not is_breaking and scope in {'docs', 'readme', 'ci'}:
            continue
        title = title[0].upper() + title[1:]
        if title[-1] not in '.!?':
            title += '.'
        if is_breaking:
            breaking.append(f'**Breaking change** — {title}')
        else:
            highlights.append(title)

    bullets = list(dict.fromkeys(breaking + changes + highlights))[:5]
    if bullets:
        notes.append('\n'.join(f'- {line}' for line in bullets))
    if previous:
        notes.append(f'[Full changelog]({repository.rstrip("/")}/compare/{previous}...{tag})')
    return '\n\n'.join(notes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tag', required=True)
    parser.add_argument('--repository', required=True, help='Repository URL for the comparison link')
    parser.add_argument('--ref', default='HEAD', help='Source commit or tag to summarize')
    args = parser.parse_args()
    print(summarize(ROOT, args.tag, args.repository, args.ref))


if __name__ == '__main__':
    main()
