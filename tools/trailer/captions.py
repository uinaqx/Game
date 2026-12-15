"""Write the seven spoken lines to SRT, at the same times as the in-engine capture."""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def stamp(seconds):
    ms = round(1000*seconds)
    h, ms = divmod(ms, 3600000)
    minute, ms = divmod(ms, 60000)
    sec, ms = divmod(ms, 1000)
    return f'{h:02}:{minute:02}:{sec:02},{ms:03}'


def two_lines(line):
    if len(line) <= 42:
        return line
    breaks = [i for i,c in enumerate(line) if c == ' ' and max(i,len(line)-i-1) <= 42]
    index = min(breaks, key=lambda i: abs(i*2-len(line)) - (22 if line[i-1] in ',.?!' else 0))
    return line[:index]+'\n'+line[index+1:]


def write(source, out):
    entries = json.loads((source/'sound.json').read_text('utf-8'))['lines']
    script = (ROOT/'work'/'chapters'/'voices.txt').read_text('utf-8-sig')
    chinese = {row.split('|')[0]: row.split('|')[2] for row in script.splitlines() if row and not row.startswith('#')}
    english = json.loads((ROOT/'work'/'subtitles'/'en.json').read_text('utf-8'))['lines']
    cues = json.loads((ROOT/'work'/'voices'/'cue.json').read_text('utf-8'))
    out.mkdir(parents=True, exist_ok=True)
    for lang, lines in [('zh-CN', chinese), ('en', english)]:
        prev = 0
        result = []
        for n,(begin,key) in enumerate(entries, 1):
            end = begin + cues[key]['duration'] - .215
            if not prev <= begin < end <= 60:
                raise ValueError(key)
            prev = end
            text = two_lines(lines[key]) if lang == 'en' else lines[key]
            result.append(f'{n}\n{stamp(begin)} --> {stamp(end)}\n{text}\n')
        path = out/('AshenMoon-Teaser.'+lang+'.srt')
        path.write_text('\n'.join(result), encoding='utf-8')
        print(path, len(result))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('captures', type=Path)
    parser.add_argument('--out', type=Path, default=ROOT/'outputs')
    args = parser.parse_args()
    write(args.captures, args.out)
