"""Conform the exported pier heads and navigation inlays to the walkable ramps.

The source files remain editable. This bake only changes Y and the flat normal
of the affected faces. Both LODs come from the same world-space coordinates.
"""
import math
import re
import struct

_XYZ = struct.Struct('<fff')
_Y = struct.Struct('<f')
_NORMAL = struct.Struct('<bbb')
_ROAD = re.compile(r'(?:distant_)?road(\d+)_(\d+)$')
_EPS = .00025  # exported float32 world coordinates, including the east islands


def _normal(vertices, offset):
    ax, ay, az = _XYZ.unpack_from(vertices, offset)
    bx, by, bz = _XYZ.unpack_from(vertices, offset + 20)
    cx, cy, cz = _XYZ.unpack_from(vertices, offset + 40)
    u, v, w = bx - ax, by - ay, bz - az
    a, b, c = cx - ax, cy - ay, cz - az
    x, y, z = v*c - w*b, w*a - u*c, u*b - v*a
    length = math.hypot(x, y, z)
    if length > 1e-10:
        n = _NORMAL.pack(*(round(127*t/length) for t in (x, y, z)))
        for k in (12, 32, 52):
            vertices[offset+k:offset+k+3] = n


def _conform(vertices, offset, count, islands, i, j):
    ax, ay, az, ar = islands[i][:4]
    bx, by, bz, br = islands[j][:4]
    if ay == by:
        return
    length = math.hypot(bx-ax, bz-az)
    ux, uz = (bx-ax)/length, (bz-az)/length
    start, finish = ar-.82, length-br+.82
    span, rise = finish-start, by-ay
    slope = rise / span
    # Match the lathed octagons and inlay layout from kingdom.py,
    # studio/archipelago.py and studio/archive_sea.py respectively.
    if max(i, j) < 16:
        stations, radius, drop = (1/6, 1/2, 5/6), 4.47, .62
        tips = ()
    elif max(i, j) < 32:
        stations = () if j == 31 else (.165, .488, .821)
        radius, drop = 3.83, 1.2
        n, first, step, tips, level = max(9, round(span / 1.17)), 3, 8, (.29, 1.71), .053
    else:
        stations, radius, drop = (.11, .43, .78), 3.35, .98
        n, first, step, tips, level = round(span / 1.53), 2, 4, (.771, .92), .043
    # Leave every already recessed support alone. The cylinder centre stays
    # fixed; shear just its top ring so the deck and cap remain parallel.
    heads = []
    if abs(slope)*radius > drop-.05:
        for u in stations:
            heads.append((span*u, ay+rise*u-drop))
    if not heads and not tips:
        return
    changed = set()
    for at in range(offset, offset+count*20, 20):
        x, y, z = _XYZ.unpack_from(vertices, at)
        along = (x-ax)*ux + (z-az)*uz - start
        side = (z-az)*ux - (x-ax)*uz
        target = y
        for where, height in heads:
            if abs(y-height) < _EPS and abs(math.hypot(along-where, side)-radius) < _EPS:
                target = ay + along*slope - drop
                break
        # Only the two tips leave the marker's station. LOD reduction can
        # change its material byte, so key on geometry rather than pigment.
        if tips and abs(side) < _EPS:
            for tip in tips:
                idx = round((along-tip)*n/span)
                if (0 <= idx < n and idx % step == first and
                        abs(along-tip-span*idx/n) < _EPS and
                        abs(y-(ay+level+rise*idx/n)) < _EPS):
                    target = ay + max(0, min(span, along))*slope + level
                    break
        if abs(y-target) > _EPS:
            _Y.pack_into(vertices, at+4, target)
            changed.add(at - (at-offset) % 60)
    for at in changed:
        _normal(vertices, at)


def settle_piers(layout, entries, raw):
    """Return an interleaved geometry chunk, preserving names and all offsets."""
    out = None
    offset = 0
    for name, (count, *_rest) in entries.items():
        match = _ROAD.fullmatch(name)
        if match:
            if out is None:
                out = bytearray(raw)
            _conform(out, offset, count, layout[0], *map(int, match.groups()))
        offset += count*20
    return raw if out is None else bytes(out)
