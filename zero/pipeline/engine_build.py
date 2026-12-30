"""Build the Godot 4.7.2 single-thread Web template used by 零点二秒.

From a shell with curl, Python 3.12, SCons and emcc on PATH:
    python engine_build.py /path/to/dedicated/build/dir --jobs 3

Tested with Emscripten 4.0.11, SCons 4.11.1 and Linux x86_64.
The build directory holds an extracted, patched copy of the engine source.
Godot's global export templates and the game project are never changed.
"""
import argparse
import hashlib
import os
import shutil
import subprocess
import tarfile
import zipfile
from pathlib import Path

VERSION = "4.7.2-stable"
SOURCE = f"godot-{VERSION}"
RELEASE = f"https://github.com/godotengine/godot/releases/download/{VERSION}"
# SHA512-SUMS.txt for the official source release.
SHA512 = (
    "15e23f8423003f5d32da07c34a8651e43af23b050cc0dea2d4fba6944ca445d0"
    "79edb52b66fdf82b6d5739bba1fe707b9e27b8836b19f09f64f313966160f8fc"
)
# Godot names the entire JS bridge "javascript_eval". Its get_interface()
# method is needed for the Toy SDK. The build disables evaluation separately.
FLAGS = """platform=web target=template_release arch=wasm32
threads=no production=yes lto=full optimize=size_extra scu_build=yes scu_limit=8
progress=no javascript_eval=yes dlink_enabled=no wasm_simd=yes initial_memory=64
disable_xr=yes disable_navigation_2d=yes disable_navigation_3d=yes
disable_physics_2d=yes disable_physics_3d=yes disable_advanced_gui=yes
minizip=no builtin_certs=no deprecated=no graphite=no
modules_enabled_by_default=no module_gdscript_enabled=yes
module_freetype_enabled=yes module_text_server_adv_enabled=yes
module_webp_enabled=yes module_ogg_enabled=yes module_vorbis_enabled=yes""".split()
FLAGS.append("linkflags=-sDYNAMIC_EXECUTION=0 -Wl,--threads=2")


def write_if_changed(path: Path, before: str, after: str) -> None:
    if before != after:
        path.write_text(after, encoding="utf-8")


def stub_js(path: Path, name: str, body: str) -> None:
    """Replace only the body, preserving Emscripten's ABI declarations."""
    text = path.read_text(encoding="utf-8")
    start = text.index("{", text.index("\t" + name + ": function (")) + 1
    end = text.index("\n\t},", start)
    write_if_changed(path, text, text[:start] + "\n\t\t" + body + text[end:])


def prepare(work: Path) -> Path:
    src, archive = work / SOURCE, work / (SOURCE + ".tar.xz")
    if not archive.exists():
        tmp = archive.with_suffix(".part")
        subprocess.run(
            ["curl", "-fsSL", "--retry", "3", "-o", str(tmp), f"{RELEASE}/{archive.name}"],
            check=True,
        )
        tmp.replace(archive)
    with archive.open("rb") as source:
        if hashlib.file_digest(source, "sha512").hexdigest() != SHA512:
            raise ValueError("Godot source archive failed the official SHA-512 check")
    if not src.exists():
        with tarfile.open(archive, "r:xz") as stream:
            stream.extractall(work, filter="data")

    web = src / "platform/web"
    lib = web / "js/libs"
    stub_js(lib / "library_godot_os.js", "godot_js_os_shell_open", "return;")
    stub_js(lib / "library_godot_os.js", "godot_js_os_download_buffer", "return;")
    stub_js(lib / "library_godot_javascript_singleton.js", "godot_js_eval", "return 0; // NIL")
    bridge = web / "javascript_bridge_singleton.cpp"
    code = bridge.read_text(encoding="utf-8")
    start = code.index("{", code.index("Variant JavaScriptBridge::eval(")) + 1
    end = code.index("\n}", start)
    write_if_changed(bridge, code, code[:start] + "\n\treturn Variant();" + code[end:])

    # Remove a documentation-only external URL from the generated client JS.
    engine = web / "js/engine/engine.js"
    code = engine.read_text(encoding="utf-8")
    reference = "\x60Promises <https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Using_promises>\x60__"
    write_if_changed(engine, code, code.replace(reference, "JavaScript Promises"))
    return src


def pack(template: Path, output: Path) -> None:
    """Check the engine payload, then normalize ZIP metadata for reuse."""
    temp = output.with_suffix(".part")
    with zipfile.ZipFile(template) as source:
        if source.testzip() is not None:
            raise ValueError("Corrupt template")
        js = source.read("godot.js")
        for forbidden in (b"window.open(", b"RTCPeerConnection(", b"eval(", b"new Function("):
            if forbidden in js:
                raise ValueError(f"Unexpected Web runtime code: {forbidden!r}")
        wasm_size = source.getinfo("godot.wasm").file_size
        with zipfile.ZipFile(temp, "w") as target:
            for name in sorted(source.namelist()):
                entry = zipfile.ZipInfo(name, date_time=(2026, 8, 17, 0, 0, 0))
                entry.create_system = 3
                entry.external_attr = 0o100644 << 16
                target.writestr(entry, source.read(name), zipfile.ZIP_DEFLATED, compresslevel=9)
    temp.replace(output)
    print(f"WebAssembly {wasm_size:,} bytes. Template ZIP {output.stat().st_size:,} bytes.")


def build(work: Path, jobs: int) -> None:
    src = prepare(work)
    env = dict(os.environ, EMCC_CORES=str(jobs), BINARYEN_CORES=str(jobs), BUILD_NAME="post8")
    subprocess.run(["scons", f"-j{jobs}", *FLAGS], cwd=src, env=env, check=True)
    raw = src / "bin/godot.web.template_release.wasm32.nothreads.zip"
    pack(raw, work / "web_nothreads_release.zip")
    for name in ("LICENSE.txt", "COPYRIGHT.txt", "AUTHORS.md"):
        shutil.copyfile(src / name, work / ("godot-" + name))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work_dir", type=Path)
    parser.add_argument("--jobs", type=int, default=2)
    args = parser.parse_args()
    if args.jobs < 1:
        parser.error("Use at least one compiler job")
    args.work_dir.mkdir(parents=True, exist_ok=True)
    build(args.work_dir.resolve(), args.jobs)
