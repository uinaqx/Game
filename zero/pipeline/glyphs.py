#!/usr/bin/env python3
"""Build the single-mask HUD atlas. All geometry is in the 48-unit optical grid.

Rendering uses a 96 px cell on disk, which makes the 24 px HUD a clean mip
level. Four grid units normally become a two-pixel stroke. Keep a gutter on
every side of the live area, including at the ends of projecting strokes.
"""
from pathlib import Path
import argparse
import math

UI = Path(__file__).resolve().parents[1] / "game" / "ui"
GRID = 48
TILE = 96
COLUMNS = 10


def ink(path):
    return f'<path d="{path}"/>'


def line(path, width=4):
    return f'<path fill="none" stroke="#fff" stroke-width="{width}" d="{path}"/>'


def disk(x, y, r):
    return f'<circle cx="{x}" cy="{y}" r="{r}"/>'


def ring(x, y, r, w=4):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="#fff" stroke-width="{w}"/>'


def teeth():
    # A single outline, to avoid bright seams between teeth at small sizes.
    points = []
    for i in range(8):
        for d, r in ((-17, 16), (-11, 21), (11, 21), (17, 16)):
            a = math.radians(i * 45 + d)
            points.append(f"{24+r*math.cos(a):.2f} {24+r*math.sin(a):.2f}")
    return ink("M" + " ".join(points) + "Z M16 24a8 8 0 1 1 16 0a8 8 0 1 1 -16 0Z")


# The icon identifiers are also the lookup table used by Godot.
# Silhouettes, cutouts, and sight lines use the same white mask.
ART = {
    # Close combat and firearms
    "knife": ink("M15 20L31 4 44 4 42 14 24 29Z M19 20L30 9 36 9 22 23Z"
                 " M8 21L11 18 30 37 27 40 22 35 13 44H8L4 40V36L13 27Z"),
    "rifle": ('<g transform="rotate(-25 24 24)">' +
              ink("M3 19H12L15 16H18V12H27V16H33V14H36V19H45V23H36V25H28L32 33 26 35 22 25H19L16 34H11L14 24H10L6 29H3Z"
                  " M27 19V22H33V19Z M9 20H15V23H9Z") + '</g>'),
    "pistol": ink("M4 12L8 9H41L44 12V21H31L28 30H19L16 40H4L10 22H4Z"
                  " M21 21L19.5 26H25L27 21Z M9 13H12V17H9Z M15 13H18V17H15Z"),
    "attack": ink("M6 37Q13 16 43 4Q29 13 13 38Z M15 44Q24 22 43 14Q32 23 23 40Z"
                  " M29 41Q35 28 44 25L36 38Z"),
    "heavy": ink("M9 16L21 4 32 15 29 18 44 33 38 39 23 24 19 28 22 31 16 37 3 24 9 18 12 21 14 19Z"
                 " M4 33L11 40H4Z M16 41L30 36 28 43H16Z"),
    "reload": line("M11 15A16 16 0 1 1 8 27", 5)
              + ink("M4 7L19 20H4Z M20 35V21L24 15 28 21V35Z"),
    "guard": ink("M24 3L42 10V20Q42 35 24 45Q6 35 6 20V10Z M24 9L11 14V21Q11 31 24 39Q37 31 37 21V14Z")
             + ink("M15 21L24 14 33 21V27L24 20 15 27Z M21 25H27V32H21Z"),
    "dodge": ink("M4 10H14L27 24 14 38H4L17 24Z M21 10H31L44 24 31 38H21L34 24Z"),
    "skill": ink("M24 4H34L27 19H42L15 44 21 28H9Z M5 12H15L13 16H5Z M3 21H11L9 25H3Z"),
    "ultimate": ink("M23 3H26L30 17 44 22V26L30 30 26 45H22L18 30 4 26V22L18 17Z"
                    " M24 16L17 24 24 32 31 24Z M6 6L16 9 10 15Z M42 6L32 9 38 15Z"
                    " M6 42L16 39 10 33Z M42 42L32 39 38 33Z"),

    # Traversal and status
    "switch": ink("M5 12H30V5L44 15 30 25V18H5Z M43 30H18V23L4 33 18 43V36H43Z"),
    "target": ring(24, 24, 15) + line("M24 2V16M24 32V46M2 24H16M32 24H46") + disk(24, 24, 3),
    "heal": ink("M8 16H14V9L18 5H30L34 9V16H40L44 20V38L40 42H8L4 38V20Z"
                " M19 10V16H29V10Z M21 20V26H15V32H21V38H27V32H33V26H27V20Z"),
    "aim": line("M5 18V5H18M30 5H43V18M5 30V43H18M30 43H43V30", 5)
           + ink("M24 14L34 24 24 34 14 24Z M24 20L20 24 24 28 28 24Z"),
    "jump": ink("M6 21L24 4 42 21H30V34H18V21Z M7 39H41V44H7Z"),
    "run": disk(32, 8, 5)
           + ink("M6 21L14 12 26 13 34 20H44L42 25H31L27 22 24 28 32 33V44H26V37L15 31 20 18H16L10 25Z"
                 " M11 30L16 34 11 41H3V36H8Z"),
    "med": ink("M4 29L29 4H36L44 12V19L19 44H12L4 36Z"
               " M24 13L13 24 24 35 35 24Z") + line("M18 24H30M24 18V30"),
    "shield": ink("M24 3L42 10V20Q42 35 24 45Q6 35 6 20V10Z M24 9V39Q37 31 37 21V14Z"),
    "bolt": ink("M26 3H38L29 19H43L13 45 20 28H5Z"),
    "plus": ink("M19 5H29V19H43V29H29V43H19V29H5V19H19Z"),

    # Playback and common controls
    "pause": ink("M9 7H20V41H9Z M28 7H39V41H28Z"),
    "play": ink("M11 5L42 24 11 43Z"),
    "gear": teeth(),
    "back": ink("M23 6L5 24 23 42 28 37 18 27H43V21H18L28 11Z"),
    "close": line("M8 8L40 40M40 8L8 40", 6),
    "check": line("M5 24L18 37 43 10", 6),
    "sound": ink("M4 17H12L24 7V41L12 31H4Z")
             + line("M29 15Q37 24 29 33M35 8Q50 24 35 40"),
    "mute": ink("M4 17H12L24 7V41L12 31H4Z") + line("M29 16L44 32M44 16L29 32", 5),
    "eye": line("M4 24Q24 -5 44 24Q24 53 4 24Z") + disk(24, 24, 8),
    "expand": line("M5 18V5H18M30 5H43V18M5 30V43H18M30 43H43V30", 5),

    # Recovery and navigation
    "skip": ink("M5 8L21 21V8L39 24 21 40V27L5 40Z M39 9H44V39H39Z"),
    "retry": line("M13 12A16 16 0 1 1 10 33", 5) + ink("M4 6V23H21Z"),
    "exit": line("M24 12V6H6V42H24V36", 5) + ink("M29 12L44 24 29 36V27H14V21H29Z"),
    "save": ink("M5 5H35L43 13V43H5Z M13 9V19H33V9Z M12 25V39H36V25Z")
            + ink("M24 10H29V17H24Z M16 30H32V34H16Z"),
    "cloud": line("M14 38H12C2 38 1 23 10 21C11 7 31 3 36 19C47 19 47 38 37 38H34")
             + ink("M24 18L13 29H21V41H27V29H35Z"),
    "journal": ink("M9 5H33L41 13V43H9V37H5V32H9V26H5V21H9V15H5V10H9Z"
                   " M14 10V38H36V16L30 10Z") + line("M18 19H32M18 27H29"),
    "route": line("M11 15V24H37V33") + ring(11, 10, 6) + disk(37, 38, 6)
             + line("M24 24V10H36") + ink("M34 4L44 10 34 16Z"),
    "timer": ring(24, 27, 16) + ink("M16 3H32V8H16Z M34 11L39 6 43 10 38 15Z M21 16H26V25L33 30 30 34 21 28Z"),
    "memory": line("M14 6H42V34H14Z M6 14V42H34") + disk(33, 15, 3.5)
              + ink("M14 32L23 19 30 27 35 23 42 32Z"),
    "lamp": line("M18 33V29C3 19 12 5 24 5S45 19 30 29V33Z") + ink("M20 38H28V44H20Z M22 32V24L16 18 20 15 24 19 28 15 32 18 26 24V32Z"),
    # Operation and evidence markers
    "gates": line("M6 43V6H42V43M24 6V43", 5)
             + ink("M11 34V18L20 26Z M37 34V18L28 26Z"),
    "boat": ink("M4 25L43 18 35 33H12Z M8 21L13 13H19L21 6H26L25 13H30L34 16Z")
            + line("M5 41L12 38 20 41 28 38 36 41 43 38"),
    "crane": ink("M5 42V37H12V18H4V13H12L18 5H24L41 13V18H18V37H25V42Z"
                 " M18 13H31L21 9Z") + line("M35 16V29L31 34Q31 43 41 39L43 36")
             + ink("M30 24H40V31H30Z"),
    "roof": ink("M3 24H20V43H3Z M28 33H35V24H40V33H45V43H28Z M7 28V33H12V28Z"
                 " M30 5L43 10 34 21 33 16Q19 10 9 20Q16 5 31 10Z"),
    "signal": disk(24, 24, 5) + line("M10 8Q-3 24 10 40M38 8Q51 24 38 40M16 14Q7 24 16 34M32 14Q41 24 32 34"),
    "mirror": ink("M8 38L37 9 41 13 12 42Z M4 22H16V12H12L19 3 26 12H22V23L17 28H4Z"
                  " M26 42V36L32 30 43 42Z"),
    "pigeon": ink("M3 11L21 17 25 13 31 17Q34 11 39 15L45 19 39 21Q38 35 22 35L9 42 4 39 14 29 9 27 7 23 16 25 6 19Z"
                  " M19 4L29 11 24 13 18 11Z M35 16H38V19H35Z"),
    "difficulty": ink("M5 32L24 19 43 32V40L24 27 5 40Z M5 16L24 3 43 16V24L24 11 5 24Z"),
    "headphones": line("M7 27V21A17 17 0 0 1 41 21V27", 5)
                  + ink("M4 24H16V41H9L4 36Z M44 24H32V41H39L44 36Z"),
    "caption": line("M6 9H42V39H6Z") + ink("M11 21H19V25H11Z M23 21H37V25H23Z M11 29H28V33H11Z M32 29H37V33H32Z"),

    # Diagnostics
    "chip": line("M10 10H38V38H10Z M16 3V10M24 3V10M32 3V10M16 38V45M24 38V45M32 38V45"
                 " M3 16H10M3 24H10M3 32H10M38 16H45M38 24H45M38 32H45")
            + ink("M17 17H31V31H17Z"),
    "light": ink("M3 19H9V15H15V19H17L23 14H27V34H23L17 29H3Z"
                 " M32 15L44 8V40L32 33Z"),
    "archive": ink("M4 6H44V18H41V42H7V18H4Z M12 20V37H36V20Z M9 11V14H39V11Z")
               + line("M18 26H30"),
    "wave": line("M3 23H11L16 9 24 40 31 15 36 27H45"),
    "info": ring(24, 24, 19) + disk(24, 15, 3) + ink("M21 21H27V36H21Z"),
    "arrow": ink("M25 6L43 24 25 42 20 37 30 27H5V21H30L20 11Z"),
    "warning": ink("M21 5H27L45 40 43 43H5L3 40Z M21 17V29H27V17Z M21 33V38H27V33Z"),
    "up": ink("M6 25L24 7 42 25 37 30 27 20V42H21V20L11 30Z"),
    "down": ink("M6 23L24 41 42 23 37 18 27 28V6H21V28L11 18Z"),
    "scan": line("M6 19V6H19M29 6H42V19M6 29V42H19M29 42H42V29M3 24H45", 5) + line("M14 15H34M14 33H34"),

    # Story and field equipment
    "flag": line("M8 44V5H40L32 15 40 25H10", 5) + ink("M13 8H20V23H13Z"),
    "lock": line("M13 20V15A11 11 0 0 1 35 15V20", 5)
            + ink("M9 18H39L41 20V41L39 43H9L7 41V20Z M21 31A5 5 0 1 1 27 31V37H21Z"),
    "waypoint": ink("M24 45L11 29C3 19 9 4 24 4S45 19 37 29Z M17 20a7 7 0 1 1 14 0a7 7 0 1 1 -14 0Z"),
    "horn": ink("M4 16H16L36 6V38L16 28H14L18 41H10L7 28H4Z M20 20V24L31 30V14Z")
            + line("M40 15Q46 22 40 29"),
    "lighter": ink("M14 21H39V43H14Z M17 15L10 20 3 9 12 4 18 13H25V9H34V18H17Z"
                   " M19 26H34V30H19Z M19 35H26V39H19Z"),
    "map": line("M5 12L18 5 31 12 43 5V36L31 43 18 36 5 43Z M18 5V36M31 12V43"),
    "ammo": ink("M6 37V16L13 6 20 16V37Z M28 37V16L35 6 42 16V37Z M6 40H20V44H6Z M28 40H42V44H28Z"
                " M11 20H15V31H11Z M33 20H37V31H33Z"),
    "terminal": line("M5 8H43V40H5Z M12 16L20 24 12 32M25 31H36"),
    "blade_flash": ink("M4 40Q9 13 44 5Q17 17 14 38Z M20 38L27 32 28 23 33 30 43 31 36 36 36 44 30 39Z"),
    "medal": ink("M6 4H17L24 15 20 21Z M31 4H42L30 21 25 15Z") + ring(24, 31, 11) + disk(24, 31, 4),

    # Additional controls
    "home": ink("M3 22L24 4 45 22 42 26 39 24V43H28V29H20V43H9V24L6 26Z"),
    "menu": ink("M5 8H43V14H5Z M5 21H36V27H5Z M5 34H43V40H5Z"),
    "keyboard": line("M5 10H43V38H5Z") + ink("M10 16H14V20H10Z M18 16H22V20H18Z M26 16H30V20H26Z M34 16H38V20H34Z"
                     " M10 23H14V27H10Z M18 23H22V27H18Z M26 23H30V27H26Z M34 23H38V27H34Z M15 30H33V34H15Z"),
    "gamepad": line("M14 11H34Q39 11 40 17L44 34Q42 43 31 31H17Q6 43 4 34L8 17Q9 11 14 11Z"
                    " M10 21H22M16 15V27") + disk(29, 23, 2.5) + disk(34, 18, 2.5),
    "hint": ring(24, 24, 19) + line("M17 18A7 6 0 1 1 27 24L24 26V29", 5) + disk(24, 35, 3),
    "heart": ink("M24 43L8 27C-4 14 12 -2 24 11C36 -2 52 14 40 27Z M9 22H17L21 15 26 25 29 21H39V25H31L25 33 21 24 19 27H9Z"),
    "key": line("M20 28L37 11M30 18L37 25M35 13L42 20", 5) + ring(14, 34, 9, 5),
    "user": ring(24, 14, 9, 5) + line("M7 43V38Q7 29 16 29H32Q41 29 41 38V43", 5),
    "chat": line("M5 7H43V34H24L14 42V34H5Z") + line("M12 16H36M12 24H28"),
    "options": line("M6 11H15M25 11H42M6 24H25M35 24H42M6 37H11M21 37H42") + ring(20, 11, 5) + ring(30, 24, 5) + ring(16, 37, 5),
}

# Legacy names accepted by the shared view helpers or practice activities.
# The old pictograms themselves are never needed in the new game.
ALIASES = {
    "blade": "knife", "sword": "knife", "hammer": "heavy", "slash": "attack",
    "special": "skill", "finisher": "ultimate", "gun": "rifle", "fire": "attack",
    "roll": "dodge", "parry": "guard", "sprint": "run", "boot": "run", "bottle": "med",
    "next": "arrow", "left": "back", "right": "arrow", "return": "back", "cross": "close",
    "refresh": "retry", "cycle": "retry", "swap": "switch", "clock": "timer",
    "book": "journal", "copy": "archive", "box": "archive", "boss": "difficulty",
    "spark": "blade_flash", "port": "boat", "tea": "crane", "rain": "roof",
    "sun": "light", "bell": "signal", "danger": "warning", "feather": "pigeon",
    "wing": "pigeon", "plane": "pigeon", "mail": "journal", "ticket": "journal",
    "stamp": "scan", "paw": "eye", "leaf": "flag", "train": "crane", "cup": "medal",
    "whale": "boat", "soda": "med", "skiff": "boat", "gondola": "crane", "roofs": "roof",
    "bells": "signal", "mirrors": "mirror", "settings": "gear", "audio": "sound",
    "map_pin": "waypoint", "record": "terminal", "badge": "medal", "intel": "journal",
    "diagnostic": "scan", "guide": "hint", "action": "attack", "flash": "light",
    "compass": "route", "speed": "run", "scope": "target", "objective": "waypoint", "health": "heart",
}


def atlas():
    rows = math.ceil(len(ART) / COLUMNS)
    bits = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{TILE*COLUMNS}" height="{TILE*rows}" viewBox="0 0 {GRID*COLUMNS} {GRID*rows}">',
        '  <!-- Generated from pipeline/glyphs.py. -->',
        '  <g fill="#fff" fill-rule="evenodd" stroke-linejoin="bevel" stroke-linecap="butt">',
    ]
    for index, (key, paths) in enumerate(ART.items()):
        x, y = (index % COLUMNS) * GRID, (index // COLUMNS) * GRID
        bits.append(f'    <g id="{key}" transform="translate({x} {y})">{paths}</g>')
    return "\n".join(bits + ["  </g>", "</svg>", ""])


def gdscript():
    ids = {k: n for n, k in enumerate(ART)}
    assert not (ids.keys() & ALIASES.keys())
    ids.update({key: ids[target] for key, target in ALIASES.items()})
    items = [f'"{k}": {i},' for k, i in ids.items()]
    lines = ["\t" + " ".join(items[i:i+5]) for i in range(0, len(items), 5)]
    return f'''## Generated by pipeline/glyphs.py. One tinted texture for the whole HUD.
extends RefCounted

const ART := preload("res://ui/icons.svg")
const TILE := {TILE}
const COLUMNS := {COLUMNS}
const COUNT := {len(ART)}
const INDEX := {{
{chr(10).join(lines)}
}}

static func has_icon(key: String) -> bool:
	return INDEX.has(key)

static func paint(canvas: CanvasItem, key: String, center: Vector2, d: float, tint: Color = Color.WHITE) -> void:
	if d <= 0.0 or key.is_empty():
		return
	var i: int = INDEX.get(key, INDEX["info"])
	var origin := Vector2(i % COLUMNS, floori(float(i) / COLUMNS)) * TILE
	var extent := Vector2.ONE * d
	canvas.draw_texture_rect_region(ART, Rect2(center - extent * 0.5, extent), Rect2(origin, Vector2.ONE * TILE), tint)
'''


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="validate committed files without writing")
    args = parser.parse_args()
    for name, text in (("icons.svg", atlas()), ("icons.gd", gdscript())):
        target = UI / name
        if args.check:
            if target.read_bytes() != text.encode("utf-8"):
                raise SystemExit(f"Stale {target}. Run {Path(__file__).name} to rebuild.")
        else:
            target.write_bytes(text.encode("utf-8"))
    print(len(ART), "glyphs;", len(ALIASES), "aliases;", TILE, "px tiles")
