"""Build native Windows x64 files with Godot's release template and NSIS 3."""
from pathlib import Path
import argparse
import filecmp
import os
import shutil
import subprocess
import struct
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = (ROOT.parent if (ROOT.parent/'toy/project.godot').is_file() else ROOT)/'outputs'
GAME = '零点二秒-Windows-x64.exe'
SETUP = '零点二秒-安装程序-x64.exe'


def run(*cmd):
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace')
    if '--import' in cmd and (proc.returncode < 0 or 'Fatal glibc error: pthread_mutex_lock.c:' in proc.stdout):
        print('Retrying interrupted font import', flush=True)
        proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace')
    problems = [s for s in proc.stdout.splitlines() if 'SCRIPT ERROR' in s or 'ERROR:' in s or 'Parse Error:' in s or 'WARNING:' in s]
    if problems:
        print('\n'.join(problems[:20]), flush=True)
    if proc.returncode or any('WARNING:' not in s for s in problems):
        raise RuntimeError(f'{proc.returncode}\n'+proc.stdout[-700:])


def check_export(exe, pack=None):
    """Check the x64 PE and Godot pack, optionally extracting it for smoke tests."""
    with exe.open('rb') as f:
        if f.read(2) != b'MZ' or exe.stat().st_size < 64:
            raise RuntimeError('Expected Windows executable')
        f.seek(60)
        f.seek(struct.unpack('<I', f.read(4))[0])
        if f.read(6) != b'PE\0\0\x64\x86':
            raise RuntimeError('Expected Windows x64 executable')
        f.seek(-12, 2)
        size, magic = struct.unpack('<Q4s', f.read(12))
        if magic != b'GDPC' or not 4 < size < f.tell() - 12:
            raise RuntimeError('Missing embedded Godot data')
        f.seek(-size-12, 2)
        if f.read(4) != b'GDPC':
            raise RuntimeError('Invalid embedded Godot pack')
        if pack is not None:
            f.seek(-4, 1)
            pack.write_bytes(f.read(size))


def export_game(godot, tmp, exe, notices):
    game = tmp/'game'
    shutil.copytree(ROOT/'game', game, ignore=shutil.ignore_patterns('.godot', '.import', '*.tmp'))
    icon = tmp/'pipeline/windows/app.ico'
    icon.parent.mkdir(parents=True)
    shutil.copy2(HERE/'app.ico', icon)
    (game/'windows-notices.txt').write_text(notices, encoding='utf-8')
    for opts in [('--import', '--quit'), ('--export-release', 'Windows', exe)]:
        run(godot, '--headless', '--path', game, *opts)
    if not exe.is_file() or exe.with_suffix('.pck').exists():
        raise RuntimeError('Expected Windows EXE with embedded data')
    pack = tmp/'desktop.pck'
    check_export(exe, pack)
    run(godot, '--headless', '--main-pack', pack, '--script', ROOT/'tests/windows_power.gd', '--quit-after', '25')


def verify_installer(seven_zip, tmp):
    check = tmp/'check'
    files = {'ZeroPointTwo.exe': 'ZeroPointTwo.exe', 'ZeroPointTwo-Notices.txt': 'Notices.txt'}
    run(seven_zip, 'e', '-y', '-o'+str(check), tmp/'Setup.exe', *files)
    for installed, source in files.items():
        if not filecmp.cmp(check/installed, tmp/source, shallow=False):
            raise RuntimeError(f'Installer payload mismatch: {installed}')
    print('Verified installer EXE and notices byte for byte', flush=True)


def build(args):
    out = args.out.resolve()
    out.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(dir=out, prefix='.zero_windows_') as scratch:
        tmp = Path(scratch)
        notices = (ROOT/'web/notices.txt').read_text(encoding='utf-8')
        # Retain the Godot and project/font notices. No web runtime is used.
        notices = notices[:notices.index('Emscripten 4.0.11')] + notices[notices.index('零点二秒\nOriginal 3D'):]
        notices = notices.replace('custom release build', 'Windows x64').replace('精简构建','本构建')
        exe = tmp/'ZeroPointTwo.exe'
        if args.from_exe:
            if args.from_exe.resolve() == (out/SETUP).resolve():
                raise ValueError('Installer output would overwrite the source EXE')
            shutil.copy2(args.from_exe, exe)
            check_export(exe)
        else:
            export_game(args.godot, tmp, exe, notices)
        if not args.portable_only:
            (tmp/'Notices.txt').write_text(notices, encoding='utf-8-sig', newline='\r\n')
            run(args.nsis, '-V3', '-INPUTCHARSET', 'UTF8', '-DBUILD='+str(tmp), HERE/'setup.nsi')
            if args.verify_with:
                verify_installer(args.verify_with, tmp)
            (tmp/'Setup.exe').replace(out/SETUP)
            print(out/SETUP, (out/SETUP).stat().st_size)
        if not args.from_exe:
            exe.replace(out/GAME)
            print(out/GAME, (out/GAME).stat().st_size)


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', default=os.getenv('GODOT','godot'))
    parser.add_argument('--nsis', default=os.getenv('MAKENSIS','makensis'))
    parser.add_argument('--out', type=Path, default=OUT)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--portable-only', action='store_true', help='Export and test the standalone EXE only')
    mode.add_argument('--from-exe', type=Path, metavar='PATH',
                      help='Build only the installer using a tested, unsigned Godot x64 export without running Godot')
    parser.add_argument('--verify-with', metavar='7Z', help='Extract with this 7-Zip executable and compare installer files')
    args = parser.parse_args()
    if args.portable_only and args.verify_with:
        parser.error('--verify-with requires an installer build')
    build(args)
