"""Pack only verified key art. The process has no upload, signing or account step."""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import struct
import tempfile
import zipfile

BASE = Path(__file__).resolve().parent
PROJECT = BASE.parents[1]
SIZES = {
    'store/capsule-header.png': (920, 430),
    'store/capsule-small.png': (462, 174),
    'store/capsule-main.png': (1232, 706),
    'store/capsule-vertical.png': (748, 896),
    'library/library-capsule.png': (600, 900),
    'library/library-hero.png': (3840, 1240),
    'library/library-logo.png': (1280, 720),
}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def package(folder: Path, target: Path):
    if target.exists():
        raise FileExistsError(f'Choose a new path for the new artwork edition: {target}')
    metrics = json.loads((folder/'metrics.json').read_text(encoding='utf-8'))
    expected = set(SIZES) | {'vector/AshenMoon-ivory.svg', 'vector/AshenMoon-ink.svg'}
    if set(metrics) != expected:
        raise ValueError('Unexpected artwork inventory')
    files = {}
    for key in sorted(expected):
        buff = (folder/key).read_bytes()
        if digest(buff) != metrics[key]['sha256'] or len(buff) != metrics[key]['bytes']:
            raise ValueError('Regenerate readback after the last rendering: '+key)
        if key in SIZES:
            w, h = SIZES[key]
            if struct.unpack_from('>II', buff, 16) != (w, h):
                raise ValueError('Expected another frame size for '+key)
            if key.endswith('-logo.png'):
                if metrics[key]['transparent'] < w*h*.40 or not metrics[key].get('mark'):
                    raise ValueError('Transparent mark missing')
            elif metrics[key]['opaque'] != w*h:
                raise ValueError('Unexpected transparency in '+key)
        files[key] = buff
    for name in ['proofs/contact-sheet.jpg', 'proofs/placement.jpg', 'metrics.json']:
        files[name] = (folder/name).read_bytes()
    files['画幅说明.txt'] = (BASE/'画幅说明.txt').read_bytes()
    for font, font_name in [('Title', 'ZhiMangXing'), ('Brush', 'MaShanZheng')]:
        files['licenses/'+font_name+'-OFL.txt'] = (PROJECT/'work/fonts'/(font+'.LICENSE')).read_bytes()
    files['SHA256SUMS.txt'] = ''.join(digest(val)+'  '+key+'\n' for key,val in sorted(files.items())).encode('utf-8')
    target.parent.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as temp:
        output = Path(temp)/'sheets.zip'
        with zipfile.ZipFile(output,'w') as archive:
            for key, buff in sorted(files.items()):
                z = zipfile.ZipInfo(key)
                z.external_attr = 0o100644 << 16
                z.compress_type = zipfile.ZIP_STORED if key.endswith(('.png','.jpg')) else zipfile.ZIP_DEFLATED
                archive.writestr(z, buff)
        with zipfile.ZipFile(output) as archive:
            if archive.testzip() or set(archive.namelist()) != set(files):
                raise ValueError('Corrupt archive')
            for key, buff in files.items():
                if archive.read(key) != buff:
                    raise ValueError('Content mismatch for '+key)
        output.rename(target)
    print('Verified', len(files), 'entries', digest(target.read_bytes()), target)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('plates', type=Path)
    parser.add_argument('--output', type=Path, default=PROJECT/'outputs'/'AshenMoon-Artwork.zip')
    args=parser.parse_args()
    package(args.plates.resolve(), args.output.resolve())
