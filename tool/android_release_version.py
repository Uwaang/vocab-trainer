"""Map a vMAJOR.MINOR.PATCH release tag to Android versionName/versionCode.

versionCode = MAJOR * 10,000,000 + MINOR * 10,000 + PATCH, so every later
stable tag installs over the previous one. Pre-1.0 tags such as v0.1.0 are
allowed (versionCode 10000); v0.0.0 is rejected because Android needs a
versionCode of at least 1.
"""

import argparse
import re
from pathlib import Path

MAX_ANDROID_VERSION_CODE = 2_100_000_000


def parse_release_tag(tag: str) -> tuple[str, int]:
    match = re.fullmatch(r'v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)', tag)
    if match is None:
        raise ValueError('Use a plain stable tag vMAJOR.MINOR.PATCH, such as v1.0.1')
    major, minor, patch = map(int, match.groups())
    if minor >= 1000 or patch >= 10000:
        raise ValueError('MINOR must be < 1000 and PATCH must be < 10000')
    version_code = major * 10_000_000 + minor * 10_000 + patch
    if version_code < 1:
        raise ValueError('v0.0.0 has no valid Android versionCode; start at v0.0.1 or later')
    if version_code > MAX_ANDROID_VERSION_CODE:
        raise ValueError('Android versionCode exceeds the supported limit')
    return f'{major}.{minor}.{patch}', version_code


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('tag', help='Git tag of the form v1.0.1')
    parser.add_argument('--github-output', type=Path)
    args = parser.parse_args()
    version_name, version_code = parse_release_tag(args.tag)
    print(f'Android version: {version_name}+{version_code}')
    if args.github_output:
        with args.github_output.open('a', encoding='utf-8') as file:
            file.write(f'name={version_name}\ncode={version_code}\n')


if __name__ == '__main__':
    main()
