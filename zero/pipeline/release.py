#!/usr/bin/env python3
"""Build the self-contained Toy upload and a separate single-file preview."""
from concurrent.futures import ThreadPoolExecutor
import argparse
import base64
import gzip
import hashlib
from html.parser import HTMLParser
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import zipfile

from post_sound_web import patch as loop_audio, verify as verify_audio


ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'game'
SHELL = ROOT / 'web'
DIST = ROOT / 'dist'
# The full checkout has sibling legacy projects. An extracted project does not.
WORKSPACE = ROOT.name == 'zero' and (ROOT.parent / 'toy' / 'project.godot').is_file()
OUT = (ROOT.parent if WORKSPACE else ROOT) / 'outputs'
THE_ZIP = OUT / '零点二秒-Toy.zip'
OFFLINE = OUT / '零点二秒-离线试玩.html'
ASSETS = ('post.js', 'post.pck', 'post.wasm', 'post.audio.worklet.js',
          'post.audio.position.worklet.js')
PAGE = ('index.html', 'boot.css', 'boot.js', 'bridge.js', 'lighter.svg', 'mark.svg', 'notices.txt')
ALLOWED = {'.html', '.css', '.js', '.pck', '.wasm', '.svg', '.txt'}
MTIME = (2026, 12, 26, 0, 0, 0)


def run(*args):
    child = subprocess.run(args, cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if '--import' in args and child.returncode:
        print('Retrying interrupted resource import')
        child = subprocess.run(args, cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    errors = [line for line in child.stdout.splitlines() if
              any(word in line for word in ('ERROR:', 'Parse Error:', 'SHADER ERROR:'))]
    if child.returncode or errors:
        print('\n'.join(errors[:25]))
        raise RuntimeError(child.stdout[-3500:])


def _set_import_param(path, updates):
    text = path.read_text(encoding='utf-8')
    for key, value in updates.items():
        pattern = re.compile(rf'^{re.escape(key)}=.*$', re.M)
        line = f'{key}={value}'
        if pattern.search(text):
            text = pattern.sub(line, text)
        else:
            text = text.rstrip('\n') + '\n' + line + '\n'
    path.write_text(text, encoding='utf-8')


def _stage_compact(temp):
    """Copy game sources to temp and apply safe size optimizations without touching SRC."""
    staged = temp / 'game'
    shutil.copytree(SRC, staged)
    presets = staged / 'export_presets.cfg'
    tpl = (ROOT / 'pipeline' / 'post8-web.zip').as_posix()
    ptxt = presets.read_text(encoding='utf-8')
    ptxt = re.sub(r'custom_template/release="[^"]*"', f'custom_template/release="{tpl}"', ptxt)
    presets.write_text(ptxt, encoding='utf-8', newline='\n')

    imported = staged / '.godot' / 'imported'
    cleared_ctex = 0

    def drop_ctex(stem_name):
        nonlocal cleared_ctex
        if not imported.is_dir():
            return
        for cache in imported.glob(f'{stem_name}-*.ctex'):
            cache.unlink()
            cleared_ctex += 1

    # 1. Sky dome cloud density map: keep lossless mode=0 (no YUV channel bleed), cap to 1024px.
    clouds_imp = staged / 'world' / 'marine_clouds.png.import'
    if clouds_imp.is_file():
        _set_import_param(clouds_imp, {'process/size_limit': '1024'})
        drop_ctex('marine_clouds.png')

    # 2. Ordinary RGB instrument artwork & illustrated panels/cards: moderate lossy WebP.
    cab_imp = staged / 'shots' / 'cab_instruments.webp.import'
    if cab_imp.is_file():
        _set_import_param(cab_imp, {'compress/mode': '1', 'compress/lossy_quality': '0.84'})
        drop_ctex('cab_instruments.webp')

    for folder, quality in ((staged / 'story' / 'panels', '0.80'), (staged / 'front' / 'cards', '0.76')):
        if not folder.is_dir():
            continue
        for imp in sorted(folder.glob('*.webp.import')):
            _set_import_param(imp, {'compress/mode': '1', 'compress/lossy_quality': quality})
            drop_ctex(imp.name[:-len('.import')])

    # 3. Re-encode 24kHz mono dialogue voices from q6 (~81 kbps) to q2 (~47 kbps) in staging only.
    ffmpeg = shutil.which('ffmpeg')
    voice_dir = staged / 'voice'
    reencoded = 0
    if ffmpeg and voice_dir.is_dir():
        oggs = sorted(voice_dir.glob('v*.ogg'))

        def encode_one(src):
            out = src.with_suffix('.ogg.tmp')
            subprocess.run(
                [ffmpeg, '-nostdin', '-v', 'error', '-y', '-i', str(src),
                 '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '2', '-f', 'ogg', str(out)],
                check=True,
            )
            data = out.read_bytes()
            if len(data) < 64 or data[:4] != b'OggS':
                raise RuntimeError(f'Invalid re-encoded Ogg: {src.name}')
            out.replace(src)

        with ThreadPoolExecutor(max_workers=min(8, os.cpu_count() or 4)) as pool:
            list(pool.map(encode_one, oggs))
        reencoded = len(oggs)
        if imported.is_dir():
            for cache in imported.glob('v*.ogg-*.oggvorbisstr'):
                cache.unlink()
    elif not ffmpeg:
        print('Warning: ffmpeg not found; skipping voice bitrate compaction.')

    print(f'Staged compact build: cleared {cleared_ctex} texture caches, re-encoded {reencoded} voice clips.')
    return staged


TOY_SDK = 'https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js'
SDK_TAG = f'<script id="toy-sdk" async src="{TOY_SDK}"></script>'


class Refs(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []

    def handle_starttag(self, tag, attrs):
        assert tag not in {'a', 'iframe', 'form', 'object', 'embed', 'base'}, tag
        for attr, value in attrs:
            if attr in ('src', 'href', 'xlink:href', 'action', 'poster'):
                self.links.append(value)


def audit(files):
    assert set(files) == set(PAGE + ASSETS)
    assert len(files) < 2000
    refs = Refs()
    html = files['index.html'].decode()
    assert html.count(SDK_TAG) == 1 and SDK_TAG in html.split('</head>')[0]
    # This one audited platform script is the only non-package resource.
    refs.feed(html.replace(SDK_TAG, ''))
    refs.links.extend(re.findall(r'url\(([^)]+)\)', files['boot.css'].decode()))
    for link in refs.links:
        assert link.startswith('./') and link[2:] in files, link
    for name, raw in files.items():
        assert raw and Path(name).suffix in ALLOWED and Path(name).name == name, name
        if name.endswith(('.html', '.css', '.js', '.svg')):
            text = raw.decode()
            if name == 'index.html':
                text = text.replace(SDK_TAG, '')
            if name.endswith('.svg') or name.endswith('.html'):
                text = text.replace('http://www.w3.org/2000/svg', '')
            assert not re.search(r'''(?:https?:|wss?:)?//[a-z0-9.-]+\.(?:com|cn|org|net|cc|dev|app|io|site)\b|(?:stun|turn)s?:''', text, re.I), name
            assert not re.search(r'window\s*\.\s*open\s*\(|target\s*=\s*["\x27]_blank|new\s+RTCPeerConnection|sourceMappingURL|/assets/', text), name
    assert files['post.wasm'][:4] == b'\0asm'
    assert files['post.pck'][:4] == b'GDPC'
    verify_audio(files['post.js'])
    assert b'__POST_FILE_SIZES__' not in files['boot.js']
    with zipfile.ZipFile(ROOT / 'pipeline/post8-web.zip') as template:
        assert template.read('godot.wasm') == files['post.wasm'], 'Wrong Web template'
    print('Toy manifest checked. Local game assets plus the official Toy SDK.')
    print('  %d files | %s bytes before ZIP' % (len(files), format(sum(map(len, files.values())), ',')))


def package(folder, destination=THE_ZIP, *, toy_limit=False):
    files = {name: (folder / name).read_bytes() for name in PAGE + ASSETS}
    audit(files)
    tmp = destination.with_suffix('.zip.tmp')
    with zipfile.ZipFile(tmp, 'w') as z:
        for name, data in files.items():
            entry = zipfile.ZipInfo(name, date_time=MTIME)
            entry.external_attr = 0o100644 << 16
            z.writestr(entry, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    with zipfile.ZipFile(tmp) as z:
        assert z.testzip() is None
        assert len(z.namelist()) == len(files)
        assert all(files[k] == z.read(k) for k in z.namelist())
    if toy_limit and tmp.stat().st_size >= 50_000_000:
        size = tmp.stat().st_size
        tmp.unlink()
        raise ValueError(f'Toy ZIP must be below 50 MB, got {size:,} bytes. Previous ZIP retained.')
    tmp.replace(destination)
    print(' ', destination.name, format(destination.stat().st_size, ','), 'bytes')
    print('  SHA256', hashlib.sha256(destination.read_bytes()).hexdigest())
    return files


def single(files, destination=OFFLINE):
    def encoded(payload):
        return base64.b64encode(payload).decode('ascii')

    def script(code):
        assert '</script' not in code.lower()
        return '<script>\n' + code + '\n</script>'

    def once(source, old, new):
        assert source.count(old) == 1, old
        return source.replace(old, new)

    payload = once(files['index.html'].decode(), SDK_TAG, '')
    for filename in ('lighter.svg', 'mark.svg'):
        payload = payload.replace('./' + filename, 'data:image/svg+xml;base64,' + encoded(files[filename]))
    payload = once(payload, '<link rel="stylesheet" href="./boot.css">',
                   '<style>' + files['boot.css'].decode() + '</style>')
    payload = once(payload, '<script src="./bridge.js"></script>', script(files['bridge.js'].decode()))
    standalone = files['post.js'].decode()
    standalone = once(standalone, 'return fetch(file).then(function (response)',
                      'return localZeroAsset(file).then(function (response)')
    for name in ('audio.worklet.js', 'audio.position.worklet.js'):
        ref = 'return ' + chr(96) + '$' + '{loadPath}.' + name + chr(96) + ';'
        local = ('return URL.createObjectURL(new Blob([' +
                 json.dumps(files['post.' + name].decode()) +
                 "], {type:'application/javascript'}));")
        standalone = once(standalone, ref, local)
    bin_tags = ''
    for name in ('post.wasm', 'post.pck'):
        binary = gzip.compress(files[name], compresslevel=9, mtime=0)
        bin_tags += ('<script type="application/x-zero02" id="' + name + '">' +
                     encoded(binary) + '</script>')
    wrapper = """function localZeroAsset(file){
        const id=file.slice(file.lastIndexOf('/')+1), node=document.getElementById(id);
        if(!node || !window.DecompressionStream)return Promise.reject(new Error('Missing local data'));
        const raw=node.textContent;
        node.remove();
        let bytes;
        if (Uint8Array.fromBase64) bytes=Uint8Array.fromBase64(raw);
        else {
          const decoded=atob(raw);
          bytes=new Uint8Array(decoded.length);
          for(let i=0;i<decoded.length;i++)bytes[i]=decoded.charCodeAt(i);
        }
        const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
        return Promise.resolve(new Response(stream,{headers:{'Content-Type':id.endsWith('.wasm')?'application/wasm':'application/octet-stream'}}));
    }"""
    payload = once(payload, '<script src="./post.js"></script>', bin_tags + script(wrapper + standalone))
    boot = once(files['boot.js'].decode(), 'const offline=false;', 'const offline=true;')
    payload = once(payload, '<script src="./boot.js"></script>', script(boot))
    licenses = files['notices.txt'].decode().replace('</script', '< /script')
    payload = once(payload, '</body>', '<script type="text/plain" id="notices">' + licenses + '</script>\n</body>')
    tmp = destination.with_suffix('.html.tmp')
    tmp.write_text(payload, encoding='utf8')
    tmp.replace(destination)
    print(' ', destination.name, format(destination.stat().st_size, ','), 'bytes')


def build(args):
    out = Path(args.out).resolve()
    dist = Path(args.dist).resolve()
    if dist == out or dist in out.parents:
        raise ValueError('Use separate paths for upload files and delivery files.')
    out.mkdir(parents=True, exist_ok=True)
    dist.mkdir(parents=True, exist_ok=True)
    # Never fold an extra file from dist into the ZIP, or overwrite an unknown directory.
    foreign = {x.name for x in dist.iterdir()} - set(PAGE + ASSETS)
    if foreign:
        raise RuntimeError(f'Unexpected files in {dist}. Keep build output separate: {foreign}')
    with tempfile.TemporaryDirectory(dir=ROOT, prefix='.zero_export_') as d:
        temp = Path(d)
        if args.export_dir:
            base = args.export_dir
        else:
            base = temp
            project = SRC if args.no_compact else _stage_compact(temp)
            run(args.godot, '--headless', '--path', str(project), '--import', '--quit')
            run(args.godot, '--headless', '--path', str(project), '--export-release', 'Web', str(base / 'post.html'))
        game = temp / 'toy'
        game.mkdir()
        for name in ASSETS:
            shutil.copyfile(base / name, game / name)
        for name in PAGE:
            shutil.copyfile(SHELL / name, game / name)
        loop_audio(game / 'post.js')
        # Each fetch has one consumer. The upstream reader wraps the response
        # and then tees the entire WASM into an unused branch. Some WebViews
        # abort one branch when its owner is collected. A Blob keeps the module
        # out of the JS heap and can still be compiled via instantiateStreaming.
        boot_lib = game / 'post.js'
        js = boot_lib.read_text()
        if js.count('return tr.arrayBuffer();') != 1 or js.count('response.clone().body') != 1:
            raise RuntimeError('Review the current Godot preload implementation.')
        lo = js.index('function getTrackedResponse(')
        hi = js.index('function loadFetch(', lo)
        js = js[:lo] + js[hi:]
        lo = js.index('const tr = getTrackedResponse(response, tracker[file]);')
        hi = js.index('return tr.arrayBuffer();', lo) + len('return tr.arrayBuffer();')
        direct = """return (raw ? response.blob() : response.arrayBuffer()).then(function (payload) {
                    tracker[file].loaded = raw ? payload.size : payload.byteLength;
                    tracker[file].done = true;
                    return raw ? new Response(payload) : payload;
                });"""
        js = (js[:lo]+direct+js[hi:]).replace('response.clone().body', 'response.body')
        # All Godot Web games mount /userfs. A shared origin can host more
        # than one copy. Scope the persistent database by the bridge's
        # existing save key, leaving the engine's internal mount untouched.
        # This also prevents a fresh deployment importing an unrelated
        # checkpoint when localStorage has no value.
        shared = 'IDBFS.indexedDB().open(name,IDBFS.DB_VERSION)'
        if js.count(shared) != 1:
            raise RuntimeError('Review the current Godot IndexedDB implementation.')
        js = js.replace(shared, 'IDBFS.indexedDB().open(name+":"+window.PostOffice.storageKey,IDBFS.DB_VERSION)')
        # Web fullscreen performance: cap backing buffer long edge at 1600 px,
        # avoid 1 px CSS floor seams, and request high-performance GPU context.
        dpr_old = 'getPixelRatio:function(){return GodotDisplayScreen.hidpi?window.devicePixelRatio||1:1}'
        dpr_new = ('getPixelRatio:function(){if(!GodotDisplayScreen.hidpi)return 1;'
                   'const dpr=window.devicePixelRatio||1;'
                   'const span=Math.max(window.innerWidth||1,window.innerHeight||1);'
                   'return Math.max(0.5,Math.min(dpr,1600/span))}')
        css_old = ('if(isFullscreen||wantsFullWindow){width=Math.floor(window.innerWidth*scale);'
                   'height=Math.floor(window.innerHeight*scale)}'
                   'const csw=`${Math.floor(width/scale)}px`;const csh=`${Math.floor(height/scale)}px`;')
        css_new = ('const viewport=window.PostOffice;'
                   'if(isFullscreen||wantsFullWindow){width=Math.floor(viewport.width*scale);'
                   'height=Math.floor(viewport.height*scale)}'
                   'const csw=(isFullscreen||wantsFullWindow?viewport.width:Math.floor(width/scale))+"px";'
                   'const csh=(isFullscreen||wantsFullWindow?viewport.height:Math.floor(height/scale))+"px";')
        # All touch and mouse positions must use the same axes as the rotated canvas.
        pos_old = ('computePosition:function(evt,rect){const canvas=GodotConfig.canvas;'
                   'const rw=canvas.width/rect.width;const rh=canvas.height/rect.height;'
                   'const x=(evt.clientX-rect.x)*rw;const y=(evt.clientY-rect.y)*rh;return[x,y]}')
        pos_new = 'computePosition:function(evt,rect){return window.PostOffice.position(evt,rect,GodotConfig.canvas)}'
        # Godot also registers pointermove as a mouse event. Feeding touch twice
        # steers the camera with the movement thumb and drops the mobile HUD.
        move_old = ('function move_cb(evt){const rect=canvas.getBoundingClientRect();'
                    'const pos=GodotInput.computePosition(evt,rect);const rw=canvas.width/rect.width;'
                    'const rh=canvas.height/rect.height;const rel_pos_x=evt.movementX*rw;'
                    'const rel_pos_y=evt.movementY*rh;')
        move_new = ('function move_cb(evt){if(evt.pointerType==="touch"||evt.sourceCapabilities?.firesTouchEvents)return;'
                    'const rect=canvas.getBoundingClientRect();const pos=GodotInput.computePosition(evt,rect);'
                    'const turned=window.PostOffice.turned;'
                    'const rel_pos_x=canvas.width*(turned?evt.movementY/rect.height:evt.movementX/rect.width);'
                    'const rel_pos_y=canvas.height*(turned?-evt.movementX/rect.width:evt.movementY/rect.height);')
        button_old = 'function button_cb(p_pressed,evt){const rect=canvas.getBoundingClientRect();'
        button_new = ('function button_cb(p_pressed,evt){if(evt.sourceCapabilities?.firesTouchEvents)return;'
                      'const rect=canvas.getBoundingClientRect();')
        gpu_old = 'powerPreference:webglPowerPreferences[powerPreference]'
        gpu_new = 'powerPreference:"high-performance"'
        for old_s, new_s, label in [(dpr_old, dpr_new, 'getPixelRatio'), (css_old, css_new, 'updateSize CSS'), (gpu_old, gpu_new, 'powerPreference'),
                                   (pos_old, pos_new, 'canvas input axes'), (move_old, move_new, 'pointer motion'),
                                   (button_old, button_new, 'mouse buttons')]:
            if js.count(old_s) != 1:
                raise RuntimeError(f'Review Godot Web template patch target: {label} (count={js.count(old_s)})')
            js = js.replace(old_s, new_s)
        boot_lib.write_text(js)
        for name in ASSETS[3:]:
            # Only the URL line in a decorative comment changes. Keep the MIT license in full.
            p = game / name
            p.write_text(p.read_text().replace('https://godotengine.org', 'Godot Engine Project'))
        sizes = {'./' + name: (game / name).stat().st_size for name in ('post.wasm', 'post.pck')}
        path = game / 'boot.js'
        path.write_text(path.read_text().replace('__POST_FILE_SIZES__', json.dumps(sizes)))
        files = package(game, out / THE_ZIP.name, toy_limit=not args.no_compact)
        for name, data in files.items():
            (dist / name).write_bytes(data)
        if not args.toy_only:
            single(files, out / OFFLINE.name)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--out', type=Path, default=OUT, help='Directory for the ZIP and standalone HTML')
    cli.add_argument('--dist', type=Path, default=DIST, help='Directory for the 12 deployable static files')
    cli.add_argument('--export-dir', type=Path, help='Reuse an existing Godot post.html export for shell iteration')
    cli.add_argument('--toy-only', action='store_true')
    cli.add_argument('--no-compact', action='store_true', help='Skip staged texture/voice size compaction')
    cli.add_argument('--godot', default=os.environ.get('GODOT', 'godot'))
    build(cli.parse_args())
