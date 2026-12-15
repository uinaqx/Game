"""Build the offline source archive. Verify a clean extraction and a byte-identical HTML rebuild."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
OUTPUTS = ROOT / 'outputs'
SOURCE = ('desktop', 'motion', 'work', 'tests', 'distribution', 'tools')
DOCUMENTS = ('.gitattributes', '.gitignore', 'README.md', '游玩与工程说明.txt', 'package.json', 'package-lock.json')
SKIP = {'.build', '.cache', '.git', '.venv', '__pycache__', 'node_modules', 'rushes', '.pytest_cache'}
STORED = {'.gz', '.webp', '.woff2', '.mp3', '.ogg', '.blend'}
INVALID = {'.pyc', '.pyo', '.log', '.tmp', '.new', '.mkv', '.exe', '.mp4', '.f32', '.zip'}

def sha256(contents):
    return hashlib.sha256(contents).hexdigest()

def source_files():
    paths = [ROOT / name for name in DOCUMENTS]
    for name in SOURCE:
        for directory, children, files in os.walk(ROOT / name, followlinks=False):
            children[:] = [s for s in children if s not in SKIP]
            for file in files:
                path = Path(directory) / file
                if file.startswith('.') or path.suffix in INVALID or path.is_symlink():
                    continue
                if '.blend' in file and path.suffix != '.blend':
                    continue
                if path.parent == ROOT / 'work' and (path.suffix in {'.jpg', '.png', '.wav'} or file.endswith('cameras.json')):
                    continue
                paths.append(path)
    return sorted(paths)

def write_entry(z, name, contents):
    entry = ZipInfo(name)
    entry.external_attr = 0o100644 << 16
    entry.compress_type = ZIP_STORED if Path(name).suffix in STORED else ZIP_DEFLATED
    z.writestr(entry, contents)

def package(destination, game):
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as td:
        temp = Path(td)
        scratch = temp / 'source.zip'
        checks = []
        with ZipFile(scratch, 'w', compression=ZIP_DEFLATED) as z:
            for src in source_files() + [game]:
                body = src.read_bytes()
                name = src.relative_to(ROOT).as_posix() if src != game else 'outputs/烬月.html'
                write_entry(z, name, body)
                checks.append(sha256(body) + '  ' + name)
            write_entry(z, 'SOURCE.sha256', ('\n'.join(checks)+'\n').encode('utf-8'))
        unpacked = temp / 'unpacked'
        with ZipFile(scratch) as z:
            z.extractall(unpacked)
        for line in checks:
            digest, name = line.split('  ', 1)
            if sha256((unpacked/name).read_bytes()) != digest:
                raise ValueError('Source archive checksum mismatch for ' + name)
        packaged = unpacked / 'outputs' / '烬月.html'
        original = sha256(packaged.read_bytes())
        packaged.unlink()
        subprocess.run([sys.executable, 'work/build.py'], cwd=unpacked, check=True)
        if sha256(packaged.read_bytes()) != original:
            raise ValueError('HTML differs after extracting. Run python work/build.py before packaging.')
        print('Verified', len(checks), 'members, rebuilt', original)
        scratch.replace(destination)
    print(destination, destination.stat().st_size, 'bytes')

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', type=Path, default=OUTPUTS/'AshenMoon-Source.zip')
    parser.add_argument('--game', type=Path, default=OUTPUTS/'烬月.html')
    args = parser.parse_args()
    package(args.output.resolve(), args.game.resolve())
