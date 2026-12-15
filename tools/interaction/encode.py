"""Render the 24 s UI film from an unmodified game build and its capture log."""
import argparse
import base64
import hashlib
import json
import shutil
import subprocess
from functools import lru_cache
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[2]
FPS, HZ, LENGTH = 24, 48000, 24
FF = ["ffmpeg", "-nostdin", "-y", "-v", "error", "-threads", "2"]


def mix(html, directory):
    # Use the exact Ogg streams packed into the filmed build. The optional
    # legacy recording pack is intentionally never decoded by this mixer.
    @lru_cache(maxsize=12)
    def sound(name):
        marker = ('"' + name + '":"T2dnUw').encode("ascii")
        start = html.index(marker) + len(marker) - 6
        ogg = base64.b64decode(html[start:html.index(b'"', start)], validate=True)
        if not ogg.startswith(b"OggS"):
            raise ValueError(f"Not an Ogg stream: {name}")
        result = subprocess.run(FF + ["-f", "ogg", "-i", "pipe:0", "-ar", str(HZ),
                                      "-ac", "2", "-f", "f32le", "pipe:1"],
                                input=ogg, stdout=subprocess.PIPE, check=True)
        return np.frombuffer(result.stdout, "<f4").reshape(-1, 2)

    output = np.zeros((LENGTH * HZ, 2), np.float32)

    def play(name, frame, volume, start=0, stop=None, speed=1, pan=0,
             fade=(.002, .025), delay=0):
        at = round((frame / FPS + delay) * HZ)
        source = sound(name)[round(start * HZ):round(stop * HZ) if stop else None]
        if speed != 1:
            x = np.arange(len(source))
            y = np.arange(0, len(source), speed)
            source = np.column_stack([np.interp(y, x, ch) for ch in source.T])
        length = min(len(output) - at, len(source))
        t = np.arange(length, dtype=np.float32) / HZ
        edge = np.minimum(t / fade[0], (length / HZ - t) / fade[1])
        amp = np.sin(.5 * np.pi * np.clip(edge, 0, 1)) ** 2 * volume
        balance = np.sqrt(np.array([1 - pan, 1 + pan], np.float32))
        output[at:at+length] += source[:length] * balance * amp[:, None]

    # A single uninterrupted closing phrase resolves as the camera withdraws.
    play("quietcourt", 0, .93, 67.68, fade=(.31, 1.57))
    play("air_ridge", 36, .36, 1, 5.07, fade=(.58, .88))
    play("air_ridge", 456, .35, 9.5, fade=(.97, .82))
    cues = json.loads((directory / "cues.json").read_text(encoding="utf8"))
    # Several Escape presses on one output frame can collapse to one exit.
    # Keep only the final action and attenuate the coincident pointer focus.
    by_frame = {}
    for event in cues["tones"]:
        if event["key"] != "ink_ui":
            raise ValueError("Unexpected gesture bank")
        which = "focus" if event["from"] < 2.4 else "action"
        by_frame.setdefault(event["frame"], {})[which] = event
    for frame, group in by_frame.items():
        for which, item in group.items():
            gain = item["gain"] * (.92 if which == "focus" and len(group) > 1 else 1.49)
            play("ink_ui", frame, gain, item["from"], item["to"], item["rate"],
                 item["pan"], delay=item["delay"])

    # Subtle in-world foley for the cut to the Cape, cloth, footfalls, pages
    # and lens. Trim the individual takes before changing their playback rate.
    play("ink_silk", 41, .26, .84, 1.26, .94)
    play("ink_silk", 65, .33, .42, .84, 1.04, -.13)
    play("ink_silk", 98, .30, 1.26, 1.68, .98, .12)
    play("ink_stepStone", 100, .39, .36, .72, .92, -.12)
    play("ink_stepStone", 106, .36, 1.08, 1.44, .96, .12)
    for frame, speed in [(215, 1.11), (369, .91), (396, 1.06), (422, .97)]:
        play("ink_paper", frame, .147, speed=speed, pan=.18)
    play("ink_silk", 483, .22, 0, .42, .91)
    play("ink_silk", 548, .24, .84, 1.26, .86)

    if not np.all(np.isfinite(output)):
        raise ValueError("Non-finite audio")
    rms = np.sqrt(np.mean(output ** 2))
    peak = np.max(np.abs(output))
    gain = min(.80 / peak, .136 / rms)
    print(f"{len(by_frame)} sound gestures, peak {20*np.log10(gain*peak):.1f} dBFS, "
          f"RMS {20*np.log10(gain*rms):.1f} dBFS")
    wav = directory / "mix.wav"
    subprocess.run(FF + ["-f", "f32le", "-ar", str(HZ), "-ac", "2", "-i", "pipe:0",
                         "-c:a", "pcm_s24le", str(wav)],
                   input=(gain * output).astype("<f4").tobytes(), check=True)
    return wav


def encode(directory, size, soundtrack, output):
    width, height = size["width"], size["height"]
    if height < 720 or width * 9 != height * 16:
        raise ValueError("Capture must be 16:9, at least 1280x720")
    for frame in range(FPS * LENGTH):
        name = directory / f"{frame:05d}.jpg"
        with name.open("rb") as file:
            file.seek(-2, 2)
            if file.read() != b"\xff\xd9":
                raise ValueError(f"Incomplete frame {frame}")
    video = directory / "candidate.mp4"
    convert = "scale=in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p"
    subprocess.run(FF + ["-xerror", "-framerate", str(FPS), "-i", str(directory / "%05d.jpg"),
                         "-i", str(soundtrack), "-t", str(LENGTH), "-vf", convert,
                         "-c:v", "libx264", "-preset", "medium", "-threads", "2", "-crf", "17",
                         "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709",
                         "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart",
                         "-metadata", "title=烬月 · 墨海绘卷 | 从落日岬到月下留影", str(video)],
                   check=True)
    probe = subprocess.check_output(["ffprobe", "-v", "error", "-show_streams", "-of", "json", str(video)])
    v, a = json.loads(probe)["streams"]
    if (v["codec_name"], v["width"], v["height"], v["pix_fmt"], v["avg_frame_rate"],
        int(v["nb_frames"])) != ("h264", width, height, "yuv420p", f"{FPS}/1", FPS * LENGTH):
        raise ValueError("Unexpected video properties")
    if (a["codec_name"], a["channels"], int(a["sample_rate"])) != ("aac", 2, HZ):
        raise ValueError("Unexpected audio format")
    if any(abs(float(s["duration"]) - LENGTH) > .001 for s in (a, v)):
        raise ValueError("Stream duration mismatch")
    subprocess.run(FF + ["-xerror", "-i", str(video), "-f", "null", "-"], check=True)
    shutil.move(video, output)
    print(f"{output}    {output.stat().st_size/2**20:.2f} MiB    {FPS*LENGTH} frames    {LENGTH} s")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("frames", type=Path)
    parser.add_argument("--html", type=Path, default=ROOT / "outputs" / "烬月.html")
    parser.add_argument("--output", type=Path, default=ROOT / "outputs" / "AshenMoon-Interface.mp4")
    parser.add_argument("--audio-only", action="store_true")
    args = parser.parse_args()
    meta = json.loads((args.frames / "take.json").read_text(encoding="utf8"))
    html = args.html.read_bytes()
    if hashlib.sha256(html).hexdigest() != meta["htmlHash"]:
        raise ValueError("Game build differs from the captured version")
    if (meta["fps"], meta["total"]) != (FPS, FPS * LENGTH):
        raise ValueError("Wrong capture length or frame rate")
    if meta["proof"] and not args.audio_only:
        raise ValueError("Proof runs contain only selected frames")
    wav = mix(html, args.frames)
    if not args.audio_only:
        encode(args.frames, meta["size"], wav, args.output)


if __name__ == "__main__":
    main()
