"""Verify the upload ZIP and single-file preview, without starting a browser."""
import argparse
import base64
import gzip
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'pipeline'))
import release


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.resources = []
        self.ids = []

    def handle_starttag(self, tag, attrs):
        assert tag not in ('a', 'iframe', 'form', 'object', 'embed', 'base'), tag
        for key, value in attrs:
            if key in ('href', 'action', 'poster', 'src', 'srcset', 'xlink:href'):
                self.resources.append(value)
            if key == 'id':
                self.ids.append(value)


def check_markup(raw):
    page = Page()
    page.feed(raw)
    page.close()
    assert len(page.ids) == len(set(page.ids)), 'duplicate IDs'
    assert set(page.ids) >= {'game', 'splash', 'step', 'ratio', 'rail', 'bar', 'retry'}
    assert '<title>零点二秒</title>' in raw
    return page


def asset(svg):
    root = ET.fromstring(svg)
    assert root.tag == '{http://www.w3.org/2000/svg}svg'
    for x in root.iter():
        assert x.tag.split('}')[-1] not in ('image', 'foreignObject', 'script', 'style', 'a')
        for key, value in x.attrib.items():
            assert not key.lower().startswith('on')
            if key.endswith('href'):
                assert value.startswith('#')
            for url in re.findall(r'url\((.*?)\)', value):
                assert url.startswith('#'), url


def check(out, dist, standalone):
    src = out / release.THE_ZIP.name
    with zipfile.ZipFile(src) as pack:
        names = pack.namelist()
        assert pack.testzip() is None
        assert len(names) == len(set(names)) == 12
        assert names[0] == 'index.html'
        assert not any('/' in name or '\\' in name or name.startswith('.') for name in names)
        files = {name: pack.read(name) for name in names}
    assert set(names) == {item.name for item in dist.iterdir()}
    for name, blob in files.items():
        assert blob == (dist/name).read_bytes(), name
        if name.endswith('.svg'):
            asset(blob)
        if name in release.PAGE:
            assert not any(word.encode() in blob for word in ('星期八邮局', '分拣信件', 'harbor.webp'))
    release.audit(files)
    shell = check_markup(files['index.html'].decode())
    assert shell.resources.count(release.TOY_SDK) == 1
    assert all(ref == release.TOY_SDK or (ref.startswith('./') and ref[2:] in files) for ref in shell.resources)
    lengths = json.loads(re.search(rb'const sizes=(\{.*?\});', files['boot.js'])[1])
    assert lengths == {'./' + k: len(files[k]) for k in ('post.wasm','post.pck')}
    assert b'const offline=false;' in files['boot.js']
    assert b'zero02-v1:' in files['bridge.js'] and b'post8_size' not in files['bridge.js']
    assert b'storageKey: storeKey' in files['bridge.js']
    assert files['post.js'].count(b'IDBFS.indexedDB().open(name+":"+window.PostOffice.storageKey,IDBFS.DB_VERSION)') == 1
    assert b'IDBFS.indexedDB().open(name,IDBFS.DB_VERSION)' not in files['post.js']
    assert b'zero02_size' in files['bridge.js'] and b'post8-v3:' not in files['bridge.js']
    assert b'__POST_FILE_SIZES__' not in files['boot.js']
    print('ZIP matches dist', hashlib.sha256(src.read_bytes()).hexdigest())
    if not standalone:
        return
    raw = (out / release.OFFLINE.name).read_text(encoding='utf8')
    page = check_markup(raw)
    assert all(ref.startswith('data:image/svg+xml;base64,') for ref in page.resources)
    assert {base64.b64decode(ref.split(',', 1)[1]) for ref in page.resources} == {
        files['mark.svg'], files['lighter.svg']}
    assert "const offline=true;" in raw and "const offline=false;" not in raw
    release.verify_audio(raw.encode('utf8'))
    for name in ('post.pck', 'post.wasm'):
        tag = f'<script type="application/x-zero02" id="{name}">'
        assert raw.count(tag) == 1
        start = raw.index(tag) + len(tag)
        block = raw[start:raw.index('</script>', start)]
        assert gzip.decompress(base64.b64decode(block,validate=True)) == files[name]
    for name in ('post.audio.worklet.js', 'post.audio.position.worklet.js'):
        assert json.dumps(files[name].decode()) in raw
    assert files['bridge.js'].decode() in raw and files['boot.css'].decode() in raw
    assert files['notices.txt'].decode().replace('</script', '< /script') in raw
    print('Single file carries matching PCK, engine, artwork, CSS, bridge, worklets and notices')


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--out', type=Path, default=release.OUT)
    cli.add_argument('--dist', type=Path, default=release.DIST)
    cli.add_argument('--toy-only', action='store_true')
    args = cli.parse_args()
    check(args.out, args.dist, not args.toy_only)
