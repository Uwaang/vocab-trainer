import tempfile
import unittest
from pathlib import Path
from unittest import mock

import android_release_version
from android_release_version import parse_release_tag


class AndroidReleaseVersionTest(unittest.TestCase):
    def test_first_release_matches_pubspec_build_number(self):
        self.assertEqual(parse_release_tag('v0.1.0'), ('0.1.0', 10_000))

    def test_pre_1_0_tags_upgrade_into_1_0(self):
        codes = [parse_release_tag(tag)[1] for tag in ['v0.0.1', 'v0.1.0', 'v0.999.9999', 'v1.0.0']]
        self.assertEqual(codes, sorted(codes))
        self.assertEqual(len(set(codes)), len(codes))
        self.assertEqual(parse_release_tag('v1.0.0'), ('1.0.0', 10_000_000))

    def test_later_tags_increase_version_code(self):
        codes = [parse_release_tag(tag)[1] for tag in ['v1.0.0', 'v1.0.1', 'v1.1.0', 'v1.999.9999', 'v2.0.0']]
        self.assertEqual(codes, sorted(codes))
        self.assertEqual(len(set(codes)), len(codes))
        self.assertEqual(parse_release_tag('v1.2.3'), ('1.2.3', 10_020_003))

    def test_rejects_non_stable_or_malformed_tags(self):
        for tag in ['1.0.0', 'v0.0.0', 'v00.1.0', 'v1.0', 'v1.0.0-rc1', 'v01.0.0', 'v1.01.0', 'v1.0.0-release', 'latest']:
            with self.subTest(tag=tag), self.assertRaises(ValueError):
                parse_release_tag(tag)

    def test_rejects_components_that_would_collide_or_overflow(self):
        for tag in ['v1.1000.0', 'v1.0.10000', 'v211.0.0']:
            with self.subTest(tag=tag), self.assertRaises(ValueError):
                parse_release_tag(tag)

    def test_writes_github_outputs(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / 'github_output'
            with mock.patch('sys.argv', ['android_release_version.py', 'v1.2.3', '--github-output', str(output)]):
                android_release_version.main()
            self.assertEqual(output.read_text(encoding='utf-8'), 'name=1.2.3\ncode=10020003\n')


if __name__ == '__main__':
    unittest.main()
