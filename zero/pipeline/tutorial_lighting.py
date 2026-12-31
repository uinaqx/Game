"""Write the drill's 20-layer lighting field from its physical geometry."""
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

import numpy as np

import location_materials as bake

GAME = Path(__file__).resolve().parents[1] / "game"


def build():
    command = [os.getenv("GODOT", "godot"), "--headless", "--path", str(GAME),
               "--quit-after", "3", "--script", "../pipeline/tutorial_probes.gd", "--"]
    with TemporaryDirectory() as tmp:
        capture = Path(tmp) / "probe.json"
        subprocess.run(command + [str(capture)], check=True, timeout=60)
        data = json.loads(capture.read_text())
        grid = bake.occupied(data["solids"], depth=64, origin=54)
        ao = bake.contact(data["blocks"], grid, origin=54)
        shadow = bake.cast(grid, data["key"])
        light = bake.volume(grid, data["lamps"], origin=54)
        floor = np.round(np.stack([ao, shadow, np.zeros_like(ao)], axis=-1) * 63.) / 63.
        atlas = np.vstack([floor, light])
        assert atlas.shape == (1152, 320, 3)
        field = Path(tmp) / "field"
        field.write_bytes(bake.byte(atlas * 255).tobytes())
        subprocess.run(command + ["save", str(field)], check=True, timeout=60)


if __name__ == "__main__":
    build()
