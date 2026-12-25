"""Smoke-test the actual game pack. GDScript assertions can log errors and
still return exit code zero, so check diagnostics and each completion token.
"""
import argparse
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TESTS = {
    'raid': 'Raid tests OK',
    'harbor': 'Lake route OK',
    'audio': 'Audio OK',
}


def check(pack, godot):
    with tempfile.TemporaryDirectory(prefix='k98-profile-') as data_home:
        for name, token in TESTS.items():
            result = subprocess.run(
                [godot, '--headless', '--main-pack', str(pack.resolve()),
                 '--script', str(ROOT / 'tests' / (name + '.gd'))],
                timeout=120, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                encoding='utf-8', errors='replace', env=dict(os.environ,
                XDG_DATA_HOME=data_home, XDG_CONFIG_HOME=data_home, APPDATA=data_home))
            print(result.stdout, flush=True)
            if (result.returncode or token not in result.stdout
                    or re.search(r'ERROR:|Assertion failed|ObjectDB instances leaked', result.stdout)):
                raise SystemExit(f'{name} failed ({result.returncode})')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pack', type=Path, default=ROOT / 'build/Kromka98/Kromka98.pck')
    parser.add_argument('--godot', default='godot')
    args = parser.parse_args()
    check(args.pack, args.godot)
