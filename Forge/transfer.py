"""Exercise the actual old save writers and the 11.0 loader. Linux; no network.

Use trusted 6.0/7.0/8.0 source trees, optionally 9.0/10.0, not exports or player data. Run from a
checkout of 11.0. A fresh, disposable user:// is used for each source release.
"""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
TEST = HERE / 'transfer.gd'


def application(path, number):
    path = Path(path).resolve()
    config = path / 'project.godot'
    if not config.is_file() or f'config/version="{number}.0"' not in config.read_text(encoding='utf-8'):
        raise SystemExit(f'Expected the Ashbell/ project folder for {number}.0 at {path}')
    return path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', default=os.getenv('GODOT', 'godot'))
    parser.add_argument('--six', required=True, type=Path, help='6.0 Ashbell/ directory')
    parser.add_argument('--seven', required=True, type=Path, help='7.0 Ashbell/ directory')
    parser.add_argument('--eight', required=True, type=Path, help='8.0 Ashbell/ directory')
    parser.add_argument('--nine', type=Path, help='9.0 Ashbell/ directory')
    parser.add_argument('--ten', type=Path, help='10.0 Ashbell/ directory')
    args = parser.parse_args()
    if not sys.platform.startswith('linux'):
        raise SystemExit('Linux is required for XDG_DATA_HOME isolation.')
    godot = shutil.which(args.godot)
    if not godot:
        raise SystemExit('Specify --godot /path/to/Godot_v4.4.1-stable_linux.x86_64')
    projects = {6: application(args.six, 6), 7: application(args.seven, 7),
                8: application(args.eight, 8), 11: application(HERE.parent / 'Ashbell', 11)}
    if args.ten:
        projects[10] = application(args.ten, 10)
    if args.nine:
        projects[9] = application(args.nine, 9)
    # Import only copies; neither project nor user data should be changed.
    with TemporaryDirectory(prefix='ashbell-test-renew-') as tmp:
        root = Path(tmp)

        def run(version, profile, *opts):
            user = root / profile
            user.mkdir(exist_ok=True)
            env = dict(os.environ, ASHBELL_SAVE_QA='1', XDG_DATA_HOME=str(user))
            cmd = [godot, '--headless', '--path', str(root / str(version)), *opts]
            result = subprocess.run(cmd, env=env, timeout=180, check=False, text=True,
                                    encoding='utf-8', errors='replace', stdout=subprocess.PIPE,
                                    stderr=subprocess.STDOUT)
            text = result.stdout
            if result.returncode or re.search(r'ERROR:|^FAIL\b|Parse Error', text, re.MULTILINE):
                print(text)
                raise SystemExit(f'Godot failed: {version}.0, {profile}')
            return text

        for n, path in projects.items():
            print(f'Import {n}.0', flush=True)
            shutil.copytree(path, root / str(n), ignore=shutil.ignore_patterns('.godot', '.git'))
            run(n, 'editor', '--import')
        total = 0
        for old in sorted(set(projects) - {11}):
            print(f'{old}.0 → 11.0 → 11.0', flush=True)
            for phase, version in enumerate((old, 11, 11)):
                log = run(version, f'from-{old}', '--quit-after', '15', '-s', str(TEST),
                          '--', str(phase), str(old))
                print(log.strip(), flush=True)
                record = re.search(rf'^PASS v{version}\.0 (\d+)/(\d+)  ERRORS=0$', log, re.MULTILINE)
                if not record or record[1] != record[2] or int(record[1]) < (17 if not phase else 560):
                    raise SystemExit(f'Incomplete coverage in phase {phase}, from {old}.0')
                total += int(record[1])
    print(f'Cross-version checks: {total}. All temporary profiles removed.')


if __name__ == '__main__':
    main()
