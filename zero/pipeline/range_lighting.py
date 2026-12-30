"""Bake a single lighting state with the campaign's probe and floor sampler."""
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image

import location_materials as bake

GAME = Path(__file__).resolve().parents[1] / 'game'


def build():
    with TemporaryDirectory() as tmp:
        capture = Path(tmp) / 'probe.json'
        command = [os.getenv('GODOT', 'godot'), '--headless', '--path', str(GAME),
                   '--quit-after', '2', '--script', '../pipeline/range_probes.gd', '--', str(capture)]
        run = subprocess.run(command, check=True, timeout=60, capture_output=True, text=True)
        if 'ERROR:' in run.stderr:
            raise RuntimeError(run.stderr)
        data = json.loads(capture.read_text())
    grid = bake.occupied(data['solids'])
    ao = bake.contact(data['blocks'], grid)
    shadow = bake.cast(grid, data['key'])
    light = bake.volume(grid, data['lamps'])
    floor = np.round(np.stack([ao, shadow, np.zeros_like(ao)], axis=-1) * 63.) / 63.
    # Unused second-visit layers stay zero and compress to a few empty rows.
    atlas = np.vstack([floor, light, np.zeros_like(light)])
    target = GAME / 'combat/range_light.png'
    with TemporaryDirectory(dir=target.parent, prefix='.range-') as tmp:
        path = Path(tmp) / target.name
        Image.fromarray(bake.byte(atlas * 255)).save(path, optimize=True)
        if not target.exists() or target.read_bytes() != path.read_bytes():
            path.replace(target)
    print('Training light map', target.stat().st_size, 'bytes')


if __name__ == '__main__':
    build()
