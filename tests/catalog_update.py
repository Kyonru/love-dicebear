"""Exercise tagged catalog updates and independent library versions offline."""
import importlib.util
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('update_catalog', ROOT / 'scripts/update_catalog.py')
catalog = importlib.util.module_from_spec(spec)
spec.loader.exec_module(catalog)


class CatalogTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name) / 'project'
        self.upstream = Path(self.temp.name) / 'upstream'
        for name in ['vendor', 'love_dicebear', 'scripts']:
            shutil.copytree(ROOT / name, self.root / name)
        for name in ['README.md', 'THIRD_PARTY.md']:
            shutil.copyfile(ROOT / name, self.root / name)
        self.init = self.root / 'love_dicebear/init.lua'
        self.init.write_text("local M = {version = '2.3.7'}\n")
        self.version = self.root / 'vendor/dicebear-styles.version'
        self.pin = self.root / 'vendor/dicebear-styles.commit'
        self.src = self.upstream / 'src'
        self.src.mkdir(parents=True)
        (self.src / '.gitkeep').touch()
        for path in (ROOT / 'vendor').glob('*.json'):
            shutil.copyfile(path, self.src / path.name)
        self.git('init', '-q')
        self.git('config', 'user.name', 'Catalog Test')
        self.git('config', 'user.email', 'catalog-test@example.invalid')
        self.current_tag = 'v' + self.version.read_text().strip()
        original_pin = self.pin.read_text().strip()
        initial_pin = self.commit(self.current_tag)
        self.pin.write_text(initial_pin + '\n')
        notices = self.root / 'THIRD_PARTY.md'
        notices.write_text(notices.read_text().replace(original_pin, initial_pin))

    def git(self, *args):
        return subprocess.check_output(['git', '-C', str(self.upstream), *args], text=True).strip()

    def commit(self, tag=None):
        self.git('add', 'src')
        self.git('-c', 'commit.gpgSign=false', 'commit', '-qm', tag or 'Unreleased styles', '--allow-empty')
        if tag:
            self.git('-c', 'tag.gpgSign=false', 'tag', tag)
        return self.git('rev-parse', 'HEAD')

    def test_ignores_untagged_changes_and_prereleases(self):
        before = {path: path.read_bytes() for path in [self.init, self.pin, self.version, self.root / 'README.md']}
        (self.src / 'cats.json').unlink()
        self.commit('v99.0.0-rc.1')
        self.commit()
        self.assertIsNone(catalog.update(self.root, self.upstream))
        for path, expected in before.items():
            self.assertEqual(path.read_bytes(), expected)

    def test_imports_newest_stable_tag_and_updates_display(self):
        major, minor, patch = catalog.version_key(self.current_tag[1:])
        newest = f'{major}.{minor}.{patch + 10}'
        older = f'{major}.{minor}.{patch + 9}'
        (self.src / 'cats.json').unlink()
        data = (self.src / 'bottts.json').read_bytes() + b'\n'
        (self.src / 'bottts.json').write_bytes(data)
        (self.src / 'new-style.json').write_bytes(data)
        pin = self.commit(f'v{newest}')
        (self.src / 'new-style.json').unlink()
        self.commit(f'v{older}')
        self.assertEqual(catalog.update(self.root, self.upstream), (f'v{newest}', 'v2.3.8', 'patch'))
        self.assertIn("'2.3.8'", self.init.read_text())
        self.assertEqual(newest + '\n', self.version.read_text())
        self.assertEqual(pin + '\n', self.pin.read_text())
        readme = (self.root / 'README.md').read_text()
        self.assertIn(f'DiceBear%20styles-v{newest}-blue', readme)
        self.assertIn(f'https://github.com/dicebear/styles/tree/v{newest})', readme)
        self.assertEqual(data, (self.root / 'vendor/new-style.json').read_bytes())
        self.assertFalse((self.root / 'love_dicebear/styles/cats.lua').exists())
        self.assertFalse((self.root / 'vendor/cats.json').exists())
        self.assertTrue((self.root / 'love_dicebear/styles/new-style.lua').exists())
        registry = (self.root / 'love_dicebear/styles/registry.lua').read_text()
        self.assertIn('new-style', registry)
        self.assertNotIn('"cats"', registry)
        self.assertIn(pin, (self.root / 'STYLES.md').read_text())
        self.assertIn(pin, (self.root / 'THIRD_PARTY.md').read_text())
        self.assertIsNone(catalog.update(self.root, self.upstream))
        self.assertIn("'2.3.8'", self.init.read_text())

    def test_minor_and_major_tags_reset_lower_library_components(self):
        major, minor, _ = catalog.version_key(self.current_tag[1:])
        minor_tag = f'v{major}.{minor + 1}.3'
        self.commit(minor_tag)
        self.assertEqual(catalog.update(self.root, self.upstream), (minor_tag, 'v2.4.0', 'minor'))
        major_tag = f'v{major + 1}.2.3'
        self.commit(major_tag)
        self.assertEqual(catalog.update(self.root, self.upstream), (major_tag, 'v3.0.0', 'major'))
        self.assertIn("'3.0.0'", self.init.read_text())

    def test_rejects_moved_release_tag(self):
        self.commit()
        self.git('-c', 'tag.gpgSign=false', 'tag', '-f', self.current_tag)
        with self.assertRaisesRegex(ValueError, 'already uses'):
            catalog.update(self.root, self.upstream)

    def test_rejects_empty_or_invalid_catalog_before_writing(self):
        before = self.init.read_bytes()
        for path in self.src.glob('*.json'):
            path.unlink()
        major, _, _ = catalog.version_key(self.current_tag[1:])
        self.commit(f'v{major + 1}.0.0')
        with self.assertRaisesRegex(ValueError, 'catalog is empty'):
            catalog.update(self.root, self.upstream)
        (self.src / 'broken.json').write_text('{}')
        self.commit(f'v{major + 1}.0.1')
        with self.assertRaisesRegex(ValueError, 'Missing definition or license'):
            catalog.update(self.root, self.upstream)
        self.assertEqual(before, self.init.read_bytes())


if __name__ == '__main__':
    unittest.main()
