"""Make Godot's single-threaded Web audio loop on the browser's audio clock.

Run on the exported game JS (not a worklet), before any minification:
    python pipeline/post_sound_web.py dist/index.js

Godot 4.7.2 sends each new SampleNode a full private copy of the decoded PCM
and starts it over on the main thread's 'ended' event. Two equal-length music
parts then drift apart if two restarts take different amounts of time. Our game
never writes to an AudioBuffer. Each source may share the original and, for
zero-offset/full-length forward loops, let Web Audio repeat it sample-accurately.
Keep pause assignments idempotent. Reapplying "playing" at the next cut
must not orphan an AudioBufferSourceNode or restart a continuing score.
Preserve the playback offset and pitch across real pause/resume cycles.
"""
import argparse
from pathlib import Path
import re


class UnknownAudioTemplate(RuntimeError):
    """A changed export template needs its sample API checked by a human."""


_ASSIGNMENT = re.compile(rb'\bthis\._source\.buffer\s*=\s*this\.getSample\(\)\.getAudioBuffer\(\)\s*;')
_SIGNATURES = (b'this._audioBuffer', b'this.loopBegin', b'this.loopEnd',
               b'this.loopMode', b'this._duplicateAudioBuffer()', b'self.getSample().loopMode')
_PATCHED = (b'this._source.buffer=this.getSample()._audioBuffer;'
            b'this._source.loop=this.loopMode==="forward"'
            b'&&!this.getSample().loopBegin&&!this.getSample().loopEnd;')

# Each before/after string belongs to the project's bundled 4.7.2 template.
# Fail without writing anything if the upstream implementation changes.
_PAUSE = (
    (b'pause(enable=true){if(enable){this._pause();return}this._unpause()}',
     b'pause(enable=true){if(this.isCanceled||this.isPaused===!!enable)return;'
     b'if(enable){this._pause();return}this._unpause()}'),
    (b'_restart(){if(this._source!=null){this._source.disconnect()}',
     b'_restart(){if(this._source!=null){this._source.removeEventListener("ended",this._onended);'
     b'this._source.disconnect()}'),
    (b'this._addEndedListener();const pauseTime=this.isPaused?this.pauseTime:0;',
     b'this._addEndedListener();this._syncPlaybackRate();const pauseTime=this.isPaused?this.pauseTime:0;'),
    (b'_pause(){if(!this.isStarted){return}this.isPaused=true;'
     b'this.pauseTime=(GodotAudio.ctx.currentTime-this._sourceStartTime)/this.getPlaybackRate();'
     b'this._source.stop()}_unpause(){this._restart();this.isPaused=false;this.pauseTime=0}',
     b'_pause(){if(!this.isStarted){return}this.isPaused=true;'
     b'this.pauseTime+=Math.max(0,GodotAudio.ctx.currentTime-this._sourceStartTime)*this._source.playbackRate.value;'
     b'if(this._source.loop&&this._source.buffer.duration>0)this.pauseTime%=this._source.buffer.duration;'
     b'this._source.stop()}_unpause(){this._resetSourceStartTime();this._restart();this.isPaused=false}'),
)


def verify(data: bytes) -> None:
    if data.count(_PATCHED) != 2 or any(data.count(after) != 1 for _, after in _PAUSE):
        raise UnknownAudioTemplate('Web Audio 循环或暂停处理缺失，请重新导出 Web 版本。')


def patch(path: str | Path) -> bool:
    """Return True if changed, False if already patched. Reject unknown input."""
    file = Path(path)
    data = file.read_bytes()
    original_count = len(_ASSIGNMENT.findall(data))
    patched_count = data.count(_PATCHED)
    missing = [token.decode() for token in _SIGNATURES if token not in data]
    if missing or (original_count, patched_count) not in ((0, 2), (2, 0)):
        raise UnknownAudioTemplate(
            f"{file}: 无法识别 Web 音频模板，文件未改动。"
            f"找到原始赋值 {original_count} 处，已处理 {patched_count} 处，"
            f"缺少特征 {missing}。请核对 Godot 模板的 Sample 和 SampleNode 实现。"
        )
    changed = _ASSIGNMENT.sub(_PATCHED, data)
    for before, after in _PAUSE:
        if changed.count(after) == 1 and before not in changed:
            continue
        if changed.count(before) != 1 or after in changed:
            raise UnknownAudioTemplate(f'{file}: 暂停逻辑与当前引擎模板不符，文件未改动。')
        changed = changed.replace(before, after)
    verify(changed)
    if changed == data:
        return False
    file.write_bytes(changed)
    return True


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("js", type=Path)
    args = parser.parse_args()
    try:
        print("Web Audio · 已处理" if patch(args.js) else "Web Audio · 已是最新")
    except UnknownAudioTemplate as exc:
        parser.exit(1, f"{exc}\n")
