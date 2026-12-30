"""Field props for the cast, authored in millimetres around the hand socket.

X is the actor's right, Y is up. On the page the side elevation runs towards
the muzzle, i.e. along -Z. The front/rear elevations use X, Y. Names passed to
part() survive as editable islands in the Blender source. All islands for a
prop share one indexed surface and the existing operator joint palette.
"""
import math
import numpy as np

RUBBER, STEEL, GLASS, BRASS, WEB, REFLECT, PAINT = 1, 2, 4, 5, 6, 7, 12
FRAME, MAG, SLIDE, SHIELD = 23, 24, 25, 26
# Blue-black polymer, phosphate steel, rubbed high spots and enamel marks.
VOID = '0e1419'
SEAL = '192126'
INK = '233038'
GRIP = '2b3439'
GUN = '354149'
OXIDE = '465459'
IRON = '647174'
LIGHT = '899498'
EDGE = 'a5aca8'
BONE = 'dad6be'
COPPER = 'b9834d'
AMBER = 'eea352'
ORANGE = 'd27340'
RED = 'a44531'
X, Y, Z = range(3)
# Columns U, V and outward normal for each drawing plane. U x V = normal.
_PLANE = (
    np.array(((0, 0, 1), (0, 1, 0), (-1, 0, 0)), float),
    np.array(((1, 0, 0), (0, 0, 1), (0, -1, 0)), float),
    np.eye(3),
)


def _cross(a, b):
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


def _profile(points):
    p = np.array(points, dtype=float)
    if np.sum(_cross(p, np.roll(p, -1, 0))) < 0:
        p = p[::-1]
    return p


def _cap(p):
    """Ear clip small contours, including the indents in grips and guards."""
    remaining = list(range(len(p)))
    result = []
    while len(remaining) > 3:
        for k, i in enumerate(remaining):
            a, b, c = remaining[k-1], i, remaining[(k+1) % len(remaining)]
            u, v, w = p[a], p[b], p[c]
            if _cross(v-u, w-v) < 1.e-6:
                continue
            q = p[[n for n in remaining if n not in (a, b, c)]]
            if np.any((_cross(v-u, q-u) > -1.e-6) &
                      (_cross(w-v, q-v) > -1.e-6) &
                      (_cross(u-w, q-w) > -1.e-6)):
                continue
            result.append((a, b, c))
            remaining.pop(k)
            break
        else:
            raise ValueError('Invalid prop outline', p)
    return np.asarray(result + [tuple(remaining)])


def _shape(u0, v0, u1, v1, cut=0.):
    if not cut:
        return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
    r = min(cut, .49*(u1-u0), .49*(v1-v0))
    return [(u0+r, v0), (u1-r, v0), (u1, v0+r), (u1, v1-r),
            (u1-r, v1), (u0+r, v1), (u0, v1-r), (u0, v0+r)]


def _spin(axis, angle):
    c, s = math.cos(angle), math.sin(angle)
    u, v = (axis+1) % 3, (axis+2) % 3
    b = np.eye(3)
    b[u, u] = b[v, v] = c
    b[u, v], b[v, u] = -s, s
    return b


def _circle(n, start=0.):
    angles = np.arange(n)*(2.*math.pi/n) + start
    return np.column_stack((np.cos(angles), np.sin(angles)))


class Detail:
    def __init__(self, model, origin=(0., 0., 0.), basis=None):
        self.model = model
        self.low = model.low
        self.origin = np.array(origin)
        self.basis = np.eye(3) if basis is None else basis

    def part(self, label, joint=FRAME):
        self.model.part(label, joint)

    def shifted(self, origin, axis=X, angle=0.):
        return Detail(self.model, self.origin+self.basis@origin, self.basis@_spin(axis, angle))

    def _draw(self, axis, points, faces, color, kind, normals=None, shade=1.):
        basis = self.basis@_PLANE[axis]
        p = (np.asarray(points)@basis.T+self.origin)*.001
        if normals is not None:
            normals = np.asarray(normals)@basis.T
        self.model.add(p, faces, color, kind, n=normals, occlusion=shade)

    def flat(self, axis, depth, side, points, color, kind=PAINT):
        p = _profile(points)
        f = _cap(p)
        self._draw(axis, np.column_stack((p, np.full(len(p), depth))),
                   f if side > 0 else f[:, ::-1], color, kind)

    def patch(self, axis, depth, side, bounds, color, kind=PAINT, cut=0.):
        self.flat(axis, depth, side, _shape(*bounds, cut), color, kind)

    def plate(self, axis, lo, hi, points, color, kind=PAINT, bevel=0.):
        """Machine a contour, splitting normals between the flats and edge rolls."""
        lo, hi = sorted((lo, hi))
        p = _profile(points)
        count = len(p)
        nxt = (np.arange(count)+1) % count
        edge = p[nxt]-p
        length = np.linalg.norm(edge, axis=1)
        outward = np.column_stack((edge[:, 1], -edge[:, 0])) / length[:, None]
        prev = np.roll(outward, 1, 0)
        # Leave enough of the shortest chamfer to catch a moving highlight.
        e = 0. if self.low else min(bevel, .421*(hi-lo), .41*min(length))
        inset = p-e*(prev+outward)/(1.+np.sum(prev*outward, axis=1)[:, None])
        caps = _cap(inset)
        # Lower edges sit in ambient shadow, upper lips pick up wear.
        values = .851 + .149*(inset[:, 1]-min(p[:, 1]))/max(1., np.ptp(p[:, 1]))
        full = np.ones(count)
        for side, h in [(-1, lo), (1, hi)]:
            self._draw(axis, np.column_stack((inset, full*h)),
                       caps if side > 0 else caps[:, ::-1], color, kind,
                       np.tile([0, 0, side], (count, 1)), values if axis != Y else 1.)
        # Quad strips share no normals across hard azimuths. The narrow rolls
        # interpolate into the sides while leaving the broad faces planar.
        path = [(p, lo+e, 0., .86), (p, hi-e, 0., .98)]
        if e:
            path = [(inset, lo, -.89, 1.09), (p, lo+e, -.19, .92),
                    (p, hi-e, .19, 1.), (inset, hi, .89, 1.13)]
        verts, ns, ambient, faces = [], [], [], []
        halves = 2*count
        scale = np.repeat(.95+.095*outward[:, 1], 2) if axis != Y else 1.
        for row, (q, h, tilt, light) in enumerate(path):
            vert = np.column_stack((q, full*h))
            verts.append(np.stack((vert, vert[nxt]), axis=1).reshape(-1, 3))
            ns.append(np.repeat(np.column_stack((outward*math.sqrt(1.-tilt*tilt), tilt*full)), 2, axis=0))
            ambient.append(np.full(halves, light)*scale)
            if row:
                for k in range((row-1)*halves, row*halves, 2):
                    faces.extend([(k, k+1, k+halves), (k+1, k+1+halves, k+halves)])
        self._draw(axis, np.vstack(verts), faces, color, kind, np.vstack(ns), np.hstack(ambient))

    def block(self, x0, x1, bounds, color, kind=PAINT, cut=0., bevel=0.):
        self.plate(X, x0, x1, _shape(*bounds, cut), color, kind, bevel)

    def round(self, axis, center, rows, color, kind=STEEL, seg=12, caps=True):
        """Turned profiles, with individual materials on the annuli.

        Each ring gives the distance on the axis and radius. Optional pigment
        and material belong to the strip from that ring to the next. Returning
        inside the outer shell makes a real inset around the lenses and bore.
        """
        n = max(6, seg//2) if self.low else seg
        radial = _circle(n, math.pi/n)
        faces = []
        for a in range(n):
            b = (a+1) % n
            faces.extend([(a, b, a+n), (b, b+n, a+n)])
        full = np.ones(n)
        rings = [np.column_stack((radial*r+center, full*h)) for h, r, *_ in rows]
        for i, (h, r, *meta) in enumerate(rows[:-1]):
            H, R = rows[i+1][:2]
            face_color = meta[0] if meta else color
            surface = meta[1] if len(meta) > 1 else kind
            normal = np.column_stack((radial*(H-h), full*(r-R)))/math.hypot(H-h, r-R)
            self._draw(axis, np.vstack((rings[i], rings[i+1])), faces, face_color,
                       surface, np.tile(normal, (2, 1)))
        if caps:
            cap = np.array([(0, i, i+1) for i in range(1, n-1)])
            self._draw(axis, rings[0], cap[:, ::-1], color, kind)
            self._draw(axis, rings[-1], cap, color, kind)

    def disc(self, axis, depth, side, center, radius, color, kind=STEEL, seg=10):
        n = max(5, seg//2) if self.low else seg
        p = np.column_stack((_circle(n, math.pi/n)*radius+center, np.full(n, depth)))
        f = np.array([(0, i, i+1) for i in range(1, n-1)])
        self._draw(axis, p, f if side > 0 else f[:, ::-1], color, kind)

    def bolt(self, axis, depth, side, u, v, r, color=IRON):
        """Countersunk hex socket with a contact shadow under the head."""
        self.disc(axis, depth+side*.12, side, (u, v), r*1.26, VOID, RUBBER, 8)
        self.disc(axis, depth+side*.22, side, (u, v), r, color, STEEL, 8)
        if not self.low:
            self.disc(axis, depth+side*.32, side, (u, v), r*.51, SEAL, RUBBER, 6)

    def badge(self, axis, depth, side, u, v, height, light=BONE):
        # A split insignia shared by the props. Mirror the layout for a left
        # elevation, so the enamel divider always leans the same way.
        s = side*height
        for offset, color in [(-.37, light), (.09, AMBER)]:
            self.flat(axis, depth, side, [(u+s*(x+offset), v+y*height)
                      for x, y in [(-.18, -.5), (.14, -.5), (.46, .5), (.14, .5)]],
                      color, REFLECT)

    def number(self, axis, depth, side, u, v, height, color=BONE):
        # Stencil bridges in the zero keep the counter attached. The upper
        # receiver uses the same two-digit stamp as the shield and inserts.
        top = [(-.665, .038), (-.665, .37), (-.527, .5), (-.217, .5),
               (-.079, .37), (-.079, .038), (-.222, .038), (-.222, .315),
               (-.27, .364), (-.472, .364), (-.522, .315), (-.522, .038)]
        two = [(.074, .223), (.074, .363), (.208, .5), (.523, .5), (.658, .369),
               (.658, .112), (.218, -.246), (.218, -.36), (.658, -.36),
               (.658, -.5), (.074, -.5), (.074, -.176), (.517, .179),
               (.517, .318), (.469, .364), (.264, .364), (.215, .315), (.215, .223)]
        for shape in [top, [(x, -y) for x, y in top], two]:
            self.flat(axis, depth, side, [(u+x*height*side, v+y*height)
                      for x, y in shape], color, PAINT)

    def scuffs(self, axis, depth, side, strokes, color=IRON):
        # Localised rub marks on raised shoulders and exposed corners.
        for u, v, span, rise, width in strokes:
            self.flat(axis, depth, side, [(u, v), (u+span, v+rise),
                      (u+span*.17, v+width)], color, STEEL)


def _grip(p, compact):
    # Shared hand socket. The sides are narrower at the web of the thumb.
    p.part('Grip')
    g = p.shifted((0, 0, 0), X, -.15)
    back = -69 if compact else -80
    shell = [(-25, back+5), (-21, back), (21, back), (24, back+5),
             (22, -21), (20, -13), (23, 13), (35, 24),
             (31, 32), (-34, 34), (-35, 24), (-21, 12), (-21, -29)]
    if p.low:
        shell = [shell[i] for i in (1, 2, 5, 8, 9, 11)]
    g.plate(X, -15.6, 15.6, shell, GRIP, RUBBER, 3.4)
    if not compact:
        g.block(-17.5, 17.5, (-25, back-1, 24, back+8), INK, PAINT, 2, 1.2)
    if not p.low:
        for side in (-1, 1):
            pad = [(-20, back+9), (15, back+9), (19, back+14),
                   (16, -9), (6, 4), (-17, 0)]
            g.plate(X, side*14, side*16.2, pad, INK, RUBBER, .7)
            for h in range(back+14, -9, 6):
                g.flat(X, side*16.37, side, [(-15, h), (13, h+4), (13, h+6.3), (-15, h+2.3)], GUN, RUBBER)
            g.bolt(X, 16.3*side, side, -11, back+15, 2.8)
            g.bolt(X, 16.3*side, side, -10, -6, 2.8)
    p.part('Trigger guard')
    # The bow and the curved shoe are separate silhouettes from both sides.
    tip = 69 if compact else 64
    bow = [(16, -19), (tip-17, -20), (tip-5, -17), (tip, -10),
           (tip+4, 23), (tip-5, 23), (tip-7, -7), (tip-11, -12),
           (tip-19, -14), (18, -12)]
    if p.low:
        bow = [bow[i] for i in (0, 2, 4, 5, 7, 9)]
    p.plate(X, -7.4, 7.4, bow, GUN, PAINT, 1.25)
    trigger = [(37, 24), (51, 24), (47, 16), (40, 7), (40, 2),
               (43, -4), (49, -6), (46, -9), (39, -7), (34, .5), (34, 9)]
    if p.low:
        trigger = [(36, 24), (51, 24), (40, 4), (48, -8), (35, -4)]
    p.plate(X, -4, 4, trigger, IRON, STEEL, .9)
    if not p.low:
        p.plate(X, -1.6, 1.6, [(39, 16), (47, 15), (41, 1), (36, 4)], SEAL, STEEL)


def _pistol_mag(p):
    p.part('Magazine', MAG)
    g = p.shifted((0, 0, 0), X, -.15)
    # This whole insert follows the off hand when pulled, including the
    # recessed metal body and follower above the visible polymer heel.
    g.block(-10.9, 10.9, (-17, -78, 17, 24), IRON, STEEL, 3, .9)
    g.plate(X, -17.1, 17.1, [(-27, -77), (-24, -81), (21, -81),
            (27, -76), (27, -71), (23, -68), (-23, -68), (-27, -71)], INK, RUBBER, 1.4)
    if p.low:
        return
    g.block(-14, 14, (-22, -82, 20, -79), OXIDE, PAINT, 1)
    g.block(-10.5, 10.5, (-15, 21, 13, 27), SEAL, RUBBER, 1.5)
    for side in (-1, 1):
        g.patch(X, 11.1*side, side, (-15, -66, -9, 17), GUN, STEEL, 2)
        g.patch(X, 11.1*side, side, (5, -66, 10, 19), LIGHT, STEEL, 1.6)
        for h in range(-54, 19, 16):
            g.disc(X, 11.33*side, side, (-2, h), 2.4, VOID, RUBBER, 8)
        g.patch(X, 17.26*side, side, (-19, -77, 19, -73), OXIDE, PAINT, 1.6)
        g.patch(X, 17.44*side, side, (8, -77, 18, -73), COPPER, BRASS)
    g.badge(Y, -82.3, -1, 0, 0, 13)


def _pistol_sights(p):
    p.part('Notch sights', SLIDE)
    p.block(-15, 15, (-40, 79, -23, 85), INK, STEEL, 1.6, .8)
    for side in (-1, 1):
        p.plate(Z, 27, 41, [(side*x, y) for x, y in
                [(4.5, 83), (14.5, 83), (13, 90), (10, 92), (5, 92)]], SEAL, STEEL, .8)
        p.disc(Z, 41.3, 1, (8.5*side, 88), 2.4, '8cd6c6', GLASS, 10)
    p.plate(X, -3.3, 3.3, [(128, 80), (143, 80), (141, 85), (135, 91), (128, 91)], INK, STEEL, .75)
    p.patch(Z, -127.8, 1, (-1.8, 84, 1.8, 90), AMBER, REFLECT, .8)
    if not p.low:
        p.patch(Y, 82.2, 1, (-5, 69, 5, 122), GUN, PAINT, 2)
        for t in range(76, 121, 5):
            p.patch(Y, 82.44, 1, (-4, t, 4, t+.95), INK, RUBBER)


def _pistol(p):
    _grip(p, True)
    _pistol_mag(p)
    p.part('Frame')
    p.plate(X, -16.5, 16.5, [(-45, 29), (-37, 24), (-26, 18), (13, 8),
            (25, 19), (56, 19), (69, 14), (114, 14), (126, 19),
            (126, 32), (118, 35), (-41, 35)], OXIDE, PAINT, 2)
    p.block(-14.7, 14.7, (-35, 34, 129, 40), VOID, STEEL)
    # The muzzle ring and the chamber stay anchored as the upper travels.
    p.part('Barrel')
    p.round(Z, (0, 66), [(-168, 9, IRON), (-167, 10.6, INK),
            (-160, 10.6, IRON), (-159, 10), (-36, 10)], GUN, STEEL, 18, False)
    p.round(Z, (0, 66), [(-156, 5.7), (-165, 5.7, GUN, STEEL),
            (-168, 6.2, LIGHT, STEEL), (-168, 9)], VOID, RUBBER, 16, False)
    p.disc(Z, -156, -1, (0, 66), 5.7, '050a0e', RUBBER, 16)
    p.block(-12, 13.5, (14, 51, 61, 78), LIGHT, STEEL, 3, 1.4)
    if not p.low:
        p.patch(X, 13.7, 1, (21, 58, 60, 63), GUN, STEEL, 1.)
        p.patch(X, 13.8, 1, (35, 65, 49, 67), LIGHT, STEEL)
    p.part('Slide', SLIDE)
    # Notch in the right wall. The port slides past the fixed chamber block.
    front = [(-17, 49), (17, 49), (17, 72), (10, 82), (-10, 82), (-17, 72)]
    if p.low:
        p.plate(Z, -153, 47, front, OXIDE, PAINT)
        p.patch(X, 17.15, 1, (18, 53, 57, 71), INK, STEEL, 3)
        p.patch(X, 17.26, 1, (24, 59, 55, 69), LIGHT, STEEL)
    else:
        p.plate(Z, -153, -56, front, OXIDE, PAINT, 1.8)
        p.plate(Z, -18, 47, front, OXIDE, PAINT, 1.8)
        p.plate(Z, -57, -17, [(-17, 49), (-11, 49), (-11, 78), (-17, 72)], OXIDE, PAINT)
        p.plate(X, 12, 16.8, [(13, 50), (60, 50), (60, 64),
                (51, 56), (24, 56), (13, 68)], INK, STEEL, .65)
    p.plate(X, -17.2, 17.2, [(-40, 37), (109, 37), (117, 34), (143, 34),
            (153, 43), (153, 51), (-47, 51), (-47, 45)], GUN, STEEL, 1.1)
    p.disc(Z, -153.3, -1, (0, 66), 12.4, SEAL, RUBBER, 16)
    p.disc(Z, -153.5, -1, (0, 46), 4.9, VOID, RUBBER, 12)
    p.disc(Z, -153.7, -1, (0, 46), 3.6, IRON, STEEL, 12)
    p.plate(Z, 45.8, 48, [(-10, 47), (10, 47), (12, 56), (12, 67),
            (8, 74), (-8, 74), (-12, 67), (-12, 56)], INK, STEEL, .7)
    p.disc(Z, 48.2, 1, (0, 64), 4.3, GUN, STEEL)
    p.disc(Z, 48.4, 1, (0, 64), 2.3, COPPER, BRASS)
    for side in (-1, 1):
        p.patch(X, 17.27*side, side, (65, 54, 115, 68), GUN, PAINT, 3)
        p.badge(X, 17.52*side, side, 101, 61, 8)
        p.patch(X, 17.43*side, side, (73, 60, 92, 62), LIGHT, STEEL)
        if p.low:
            for f in (-38, -29, -20, -11):
                p.flat(X, 17.42*side, side, [(f, 46), (f+4.5, 46),
                       (f+11, 70), (f+6.5, 70)], VOID, RUBBER)
            continue
        for f in [-38, -32, -26, -20, -14, 119, 125, 131, 137]:
            p.flat(X, 17.42*side, side, [(f, 44), (f+3.4, 44),
                   (f+10.2, 71), (f+6.8, 71)], VOID, RUBBER)
            p.flat(X, 17.52*side, side, [(f+2.8, 44), (f+3.7, 44),
                   (f+10.5, 71), (f+9.6, 71)], IRON, STEEL)
        p.patch(X, 17.5*side, side, (10, 42, 106, 43.6), IRON, STEEL)
        p.patch(X, 17.43*side, side, (-38, 72.1, 0, 72.9), LIGHT, STEEL)
        p.number(X, 17.65*side, side, 6.3, 61, 8, EDGE)
        p.scuffs(X, 17.75*side, side, [(-38, 48, 3, .67, .5),
                (61, 69.8, 9, .26, .66), (133., 70.3, 8, .22, .78)])
    if not p.low:
        for h in (51, 54, 57, 70):
            p.patch(Z, 48.25, 1, (-8.2, h, 8.2, h+1.35), OXIDE, PAINT)
        p.patch(Y, 82.4, 1, (-4, 2, 4, 14), INK, RUBBER)
        p.patch(Y, 82.6, 1, (-1.7, 6, 1.7, 12), ORANGE, BRASS)
    _pistol_sights(p)
    p.part('Controls')
    for side in (-1, 1):
        p.block(side*15, side*19.6, (-23, 24, 5, 32), INK, STEEL, 1.9, .8)
        p.patch(X, side*19.8, side, (-21, 26, -11, 30), COPPER, BRASS)
        if not p.low:
            for f in [-9, -6, -3, 0]:
                p.patch(X, side*19.8, side, (f, 25, f+1.5, 31), OXIDE, STEEL)
            p.bolt(X, side*16.5, side, 46, 27, 3)
            p.bolt(X, side*16.5, side, 20, 24, 2.65)
            p.disc(X, side*16.65, side, (13, 17), 4.1, VOID, RUBBER)
            p.disc(X, side*16.86, side, (13, 17), 3.2, IRON)
            for v in [15, 17, 19]:
                p.patch(X, side*17.06, side, (11, v-.5, 15, v+.5), GUN, STEEL)
    p.part('Pistol light')
    p.block(-14.7, 14.7, (74, 11, 128, 20), VOID, STEEL, 0 if p.low else 2)
    p.plate(X, -15, 15, [(70, 8), (76, -11), (91, -16), (117, -16),
            (128, -10), (128, 10), (121, 14), (80, 14)], GRIP, PAINT, 1.8)
    p.round(Z, (0, -1), [(-142, 12.2, IRON), (-140, 14, INK), (-124, 14)], INK, STEEL, 14)
    _glass(p, 0, -1, -142.25, -1, 9.7, True)
    if not p.low:
        for side in (-1, 1):
            p.patch(X, 15.3*side, side, (81, -8, 118, 8), SEAL, RUBBER, 3)
            p.bolt(X, 15.35*side, side, 109, .5, 4)
            for u in (85, 89, 93):
                p.patch(X, 15.61*side, side, (u, -5, u+2, 5), OXIDE, PAINT)
    return p.model


def _glass(p, x, y, z, side, radius, lamp=False):
    """Coated glass with a shaded recess and a bevel under the retaining ring."""
    if p.low:
        p.disc(Z, z, side, (x, y), radius, '628f99' if not lamp else 'c29465', GLASS, 20)
        return
    n = 18 if not lamp else 12
    rays = _circle(n)
    faces, vertices, pigment, normals = [], [], [], []
    for row, (scale, arc) in enumerate(((.41, .053), (.92, .018), (1., 0.))):
        uv = rays*scale
        vertices.append(np.column_stack((uv*radius+(x, y), np.full(n, z+arc*side*radius))))
        normal = np.column_stack((uv*.19, np.full(n, side)))
        normals.append(normal/np.linalg.norm(normal, axis=1)[:, None])
        sheen = np.clip(uv[:, 1]+.33*uv[:, 0], -.9, 1.)[:, None]
        if lamp:
            base = np.array([[.26, .28, .26], [.62, .51, .35], [.27, .24, .19]])[row]
            pigment.append(base+sheen*(.18, .15, .11))
        else:
            base = np.array([[.06, .17, .21], [.12, .30, .35], [.055, .105, .14]])[row]
            pigment.append(base+sheen*(.063, .091, .095))
        if row == 0:
            faces.extend((0, a, a+1) for a in range(1, n-1))
        else:
            for i in range(n):
                a, b = (row-1)*n+i, (row-1)*n+(i+1) % n
                faces.extend([(a, a+n, b), (a+n, b+n, b)])
    f = np.array(faces)
    p._draw(Z, np.vstack(vertices), f if side > 0 else f[:, ::-1],
            np.vstack(pigment), GLASS, np.vstack(normals))
    # The thin reflection is biased towards the upper left. Keep the rest
    # of the glass dark enough for the orange index on the viewing end.
    depth = z+.069*radius*side
    p.flat(Z, depth, side, [(x+radius*side*a, y+radius*b) for a, b in
           [(-.86, .27), (-.68, .58), (-.38, .8), (.03, .87), (.34, .78), (-.36, .66)]],
           'baa983' if lamp else '7aafbc', GLASS)
    if lamp:
        p.disc(Z, depth+.06*side, side, (x, y), radius*.23, BONE, GLASS, 8)
    elif side > 0:
        p.disc(Z, depth+.06*side, side, (x, y), radius*.09, AMBER, GLASS, 8)


def _rifle_mag(p):
    # This pivot and slope are shared with the hand in shots/insert.gd.
    p.part('Magazine shell', MAG)
    g = p.shifted((0, -65, -111), X, .123)
    shell = [(-33.5, -69), (-34, -38), (-33, 79), (-30, 89),
             (-20, 93), (25, 93), (32, 90), (33, 29), (34, -66), (28, -73), (-24, -73)]
    g.plate(X, -16.6, 16.6, shell, OXIDE, PAINT, 2.3)
    g.plate(X, -19, 19, [(-36.5, -67), (-36.5, -75), (-32.5, -80), (31, -80),
            (36.5, -74), (36.5, -67), (32, -64), (-33, -64)], INK, RUBBER, 1.9)
    if not p.low:
        g.block(-17.3, 17.3, (-35, -68, 35, -62), GUN, STEEL, 1.2, .7)
        g.block(-16.4, 16.4, (-32, -81, 31, -79), GUN, PAINT, 1.2)
        g.block(-15.4, 15.4, (-31, 86, 31, 95), INK, STEEL, 2, .9)
        g.block(-10, 10, (-23, 94, 21, 97), GRIP, RUBBER, .7)
        g.patch(Y, -81.24, -1, (-12, -25, 12, 26), INK, STEEL, 3)
        g.number(Y, -81.5, -1, 0, 2, 14, LIGHT)
    p.part('Magazine inlays', MAG)
    for s in (-1, 1):
        if p.low:
            g.patch(X, 16.83*s, s, (-24, -51, -14, 46), GUN, RUBBER, 2)
            g.patch(X, 16.83*s, s, (-7, -51, 19, 46), GUN, RUBBER, 2)
            g.patch(X, 16.85*s, s, (-30, -61, 30, -53), COPPER, BRASS)
            continue
        # Moulded ribs on the thumb and finger margins. The cut bevels,
        # highlight and deep central shadow remain visible in the insert.
        for u in (-24, 24):
            g.patch(X, s*16.78, s, (u-5, -57, u+5, 54), IRON, PAINT, 3.8)
            g.patch(X, s*16.96, s, (u-4.8, -56.3, u+4.8, 54), INK, RUBBER, 3.8)
            g.patch(X, s*17.16, s, (u-3.7, -55.5, u+3.7, 51.5), GUN, PAINT, 3.4)
            g.patch(X, s*17.35, s, (u-.9, -49, u+.9, 47), GRIP, RUBBER, .8)
        g.patch(X, s*16.8, s, (-14.9, -27, 14.9, 40), GUN, RUBBER, 5)
        g.patch(X, s*16.94, s, (-12.2, -24.3, 12.2, 38), SEAL, RUBBER, 3.2)
        g.patch(X, s*17.1, s, (-9, -21, 9, 37), '34454b', PAINT, 2)
        for h in (-15, -4, 7, 18, 29):
            g.disc(X, 17.3*s, s, (0, h), 3.55, INK, RUBBER)
            g.disc(X, 17.45*s, s, (0, h), 2.55, VOID, RUBBER)
            g.patch(X, 17.51*s, s, (4.4, h-.53, 7.8, h+.53), LIGHT, STEEL)
        g.plate(X, 16.23*s, 17.15*s, [(-14, -56), (-14, -36), (-9, -31),
                (14, -31), (14, -52), (10, -56)], INK, PAINT, .28)
        g.number(X, 17.37*s, s, 0, -43.5, 14, BONE)
        # Narrow enamel identification strip on the heel. Leave a polished
        # corner just above the boot, as if worn against a fabric pouch.
        g.patch(X, 17.46*s, s, (-32, -65, 32, -61), COPPER, BRASS, 1)
        g.scuffs(X, s*17.64, s, [(28, -64.1, -9, -.4, .8), (25, -62.2, -4, .26, 1.1),
                (-27, -62, 6, .5, .7)], GUN)
        g.scuffs(X, s*16.99, s, [(-30.8, -52, 1.15, 9, 5.7), (-31.1, -44, .24, 2.2, 1.8),
                (30.3, 9, -1.15, 11, 8), (25.6, -57.6, -5.1, .37, .8),
                (-18, -56.2, 3.2, -.45, .58)], LIGHT)
        g.patch(X, 19.15*s, s, (-30, -76.5, 30, -69), GUN, PAINT, 2)
        for u in range(-26, 29, 8):
            g.patch(X, 19.34*s, s, (u, -75.7, u+3.3, -70), GRIP, RUBBER)
        g.patch(X, 16.83*s, s, (-28, 62, 28, 75), GUN, STEEL, 2.9)
        g.patch(X, 17.06*s, s, (-23, 69, 20, 72), INK, STEEL)
        g.flat(X, 17.14*s, s, [(-7, 44), (0, 51), (7, 44), (3, 44),
                (0, 47), (-3, 44)], LIGHT, STEEL)


def _receiver(p):
    p.part('Upper receiver')
    p.plate(X, -23, 23, [(-69, 52), (-60, 40), (158, 40), (176, 48),
            (176, 86), (166, 96), (-54, 96), (-69, 82)], OXIDE, PAINT, 3.8)
    p.plate(X, -24, 24, [(-53, 41), (162, 41), (169, 49), (158, 51),
            (-66, 51)], GUN, STEEL, 1.8)
    p.part('Lower receiver')
    p.plate(X, -21, 21, [(-59, 40), (-55, 29), (-45, 23), (-22, 22),
            (-7, 14), (21, 14), (32, 22), (67, 22), (76, 15), (153, 13),
            (164, 23), (162, 43), (-56, 43)], GUN, PAINT, 1.6)
    p.part('Magazine well')
    p.plate(X, -25.8, 25.8, [(62, 11), (66, -2), (78, -7), (146, -11),
            (158, -4), (152, 27), (159, 43), (72, 43)], OXIDE, PAINT, 2.1)
    p.plate(X, -27, 27, [(64, 2), (67, -5), (76, -10), (147, -14),
            (158, -9), (157, -1), (145, -5), (79, -1)], GRIP, PAINT, 1.)
    for s in (-1, 1):
        if p.low:
            p.patch(X, s*26, s, (81, 8, 141, 32), GUN, PAINT)
            p.badge(X, s*26.4, s, 110, 20, 16)
            continue
        p.plate(X, s*25.4, s*27.2, [(81, 6), (135, 2), (144, 9), (144, 35),
                (90, 35), (79, 24)], GUN, PAINT, .6)
        p.patch(X, s*27.36, s, (89, 10, 138, 29), INK, RUBBER, 3)
        if s == 1:
            p.badge(X, 27.62, 1, 125, 19.5, 12, EDGE)
        else:
            # The left thumb comes to this catch at the end of a reload.
            p.block(-30.7, -27.1, (89, 10, 110, 29), OXIDE, STEEL, 3, 1.)
            for f in (92, 96, 100, 104):
                p.patch(X, -30.95, -1, (f, 13, f+2.2, 26), SEAL, RUBBER)
            p.patch(X, -27.62, -1, (130, 13, 134, 26), COPPER, BRASS)
        for u, h, w in [(-1, 21.8, 13), (3, 17.5, 19), (2, 14.7, 9)]:
            f = 113+(u-7)*s
            p.patch(X, s*27.6, s, (f-w*.5, h, f+w*.5, h+1.5), IRON, STEEL)
        p.bolt(X, 25.9*s, s, 72, 13, 3.7)
        p.patch(X, 27.15*s, s, (89, -8.6, 122, -6.7), IRON, STEEL)
        p.scuffs(X, 27.34*s, s, [(83, 6.5, 12, -.46, .77), (137., 4.6, 4, 3.6, 1.3),
                (92, -8.8, -9, .88, .77), (143, -11.9, -8, .6, .84)], LIGHT)
    p.part('Selector')
    for s in (-1, 1):
        p.disc(X, s*21.2, s, (-8, 33), 8.1, INK, RUBBER)
        p.disc(X, s*21.4, s, (-8, 33), 6.9, IRON, STEEL)
        p.plate(X, s*20., s*25.8, [(-25, 23), (-22, 21), (-5, 30), (-4, 35),
                (-9, 37), (-26, 29)], SEAL, STEEL, .8)
        p.patch(X, s*25.92, s, (-22, 25, -17, 29), ORANGE, PAINT)
        if p.low:
            continue
        p.bolt(X, s*21, s, -41, 34, 4.2)
        p.bolt(X, s*21, s, 26, 33, 3.6)
        for f, c in [(1, RED), (7, EDGE)]:
            p.patch(X, s*21.2, s, (f, 32, f+3, 37), c, PAINT)
        p.plate(X, s*19, s*24.7, [(43, 28), (57, 27), (61, 33),
                (59, 38), (47, 38), (42, 35)], INK, STEEL, .9)
        for f in (47, 51, 55):
            p.patch(X, s*24.83, s, (f, 29.8, f+1.8, 36.7), IRON, STEEL)
    p.part('Port covers')
    for s in (-1, 1):
        p.patch(X, 23.2*s, s, (-14, 54, 113, 79), INK, RUBBER, 4)
        p.patch(X, 23.4*s, s, (-11, 57, 109, 76), VOID, RUBBER, 3)
        p.patch(X, 23.2*s, s, (-48, 84, 160, 88), GUN, STEEL, 1.6)
        if p.low:
            continue
        p.patch(X, 23.42*s, s, (-38, 87, 119, 88.1), IRON, STEEL)
        p.bolt(X, 23*s, s, -50, 67, 5.6)
        p.bolt(X, 23*s, s, 157, 68, 4.6)
        p.number(X, s*23.36, s, 133, 67, 12.5, EDGE)
        p.scuffs(X, s*23.48, s, [(-46, 91.5, 20., .35, .95),
                (98, 91.6, 27, .46, .91), (127, 91.5, 4., .6, 1.2)])
        p.patch(X, 23.26*s, s, (140, 84.6, 156, 87.6), COPPER, BRASS)
        p.block(s*22, s*25.7, (-12, 78.5, 109, 82), IRON, STEEL, 1.)
    p.plate(X, -25.6, -23.3, [(-8, 57), (99, 57), (108, 63), (108, 74),
            (105, 76), (1, 76), (-8, 68)], GUN, PAINT, .6)
    if not p.low:
        p.patch(X, -25.9, -1, (8, 63, 92, 70), INK, RUBBER, 2)
        p.patch(X, -26.11, -1, (16, 65, 55, 68), OXIDE, PAINT)
        p.patch(X, -26.13, -1, (67, 65, 87, 68), IRON, STEEL)
        for f in (-28, -23):
            p.patch(X, 23.24, 1, (f, 57, f+2.2, 76), INK, PAINT)
    p.part('Moving bolt', SLIDE)
    p.plate(X, 23.5, 24.9, [(39, 57), (106, 57), (108, 61), (108, 72),
            (104, 76), (38, 76), (33, 70)], IRON, STEEL, .45)
    p.block(23, 33, (42, 61, 54, 73), GRIP, STEEL, 1.5)
    p.plate(X, 30, 36.25, [(36, 61), (39, 57), (52, 57), (56, 62),
            (55, 73), (51, 76), (39, 76), (36, 72)], INK, STEEL, 1.5)
    if not p.low:
        p.patch(X, 25.15, 1, (62, 60, 104, 66), GUN, STEEL, 1.)
        p.patch(X, 25.13, 1, (65, 70, 98, 72), LIGHT, STEEL)
        for f in (40, 45, 50):
            p.patch(X, 36.45, 1, (f, 60, f+2.4, 73), OXIDE, PAINT)


def _stock(p):
    p.part('Stock extension')
    if p.low:
        p.block(-15, 15, (-184, 38, -60, 78), GRIP, STEEL)
    else:
        p.round(Z, (0, 61), [(61, 18), (71, 22, INK), (80, 22, IRON),
                (83, 21), (83, 17), (159, 17)], GUN, STEEL)
        p.block(-8, 8, (-150, 39, -65, 55), INK, PAINT, 2)
    p.part('Cheek rest')
    p.plate(X, -20.5, 20.5, [(-249, 37), (-126, 37), (-108, 41), (-91, 50),
            (-91, 68), (-108, 79), (-224, 80), (-246, 68)], GUN, PAINT, 3.)
    p.plate(X, -24, 24, [(-236, 63), (-222, 56), (-115, 56), (-101, 67),
            (-110, 80), (-130, 87), (-229, 87), (-238, 78)], GRIP, RUBBER, 3.2)
    p.plate(X, -13, 13, [(-220, -21), (-138, 19), (-108, 40), (-135, 43),
            (-153, 30), (-220, -2)], OXIDE, PAINT, 2.4)
    p.part('Butt and sling mount')
    p.plate(X, -21, 21, [(-252, -32), (-231, -34), (-211, -25), (-198, -6),
            (-193, 41), (-226, 69), (-249, 77)], GUN, PAINT, 3)
    p.plate(X, -23, 23, [(-269, -24), (-264, -35), (-247, -35), (-244, 72),
            (-241, 86), (-253, 89), (-266, 82), (-269, 70)], SEAL, RUBBER, 2.7)
    for s in (-1, 1):
        p.patch(X, s*24.2, s, (-218, 62, -123, 70), GUN, RUBBER, 2)
        p.patch(X, s*24.4, s, (-144, 64, -129, 68), COPPER, BRASS)
        if p.low:
            continue
        p.plate(X, s*19, s*22, [(-235, -18), (-226, -19), (-214, -13),
                (-205, 25), (-210, 41), (-233, 41)], INK, PAINT, .8)
        p.patch(X, s*22.3, s, (-228, -6, -219, 28), SEAL, RUBBER, 3.8)
        p.bolt(X, 22*s, s, -218, 34, 4.8)
        p.bolt(X, 20.5*s, s, -126, 47, 4.2)
        for f in range(-211, -155, 11):
            p.patch(X, 24.56*s, s, (f, 64, f+4, 68), INK, PAINT)
    if not p.low:
        p.patch(Z, 269.15, 1, (-17, -16, 17, 61), GRIP, RUBBER, 6)
        for h in range(-12, 57, 9):
            p.patch(Z, 269.39, 1, (-14, h, 14, h+4), SEAL, RUBBER)
        p.block(-17, 17, (-181, 26, -142, 39), INK, RUBBER, 4, 1.8)

def _handguard(p):
    p.part('Handguard')
    p.plate(Z, -455, -163, [(-24.5, 43), (-13, 32), (13, 32),
            (24.5, 43), (24.5, 82), (15, 96), (-15, 96), (-24.5, 82)],
            '4a5a60', PAINT, 2.6)
    p.block(-25.7, 25.7, (163, 38, 186, 96), GRIP, STEEL, 4, 1.7)
    p.plate(Z, -459, -443, [(-26, 41), (-15, 31), (15, 31),
            (26, 41), (26, 82), (15, 97), (-15, 97), (-26, 82)], GRIP, PAINT, 2.)
    p.part('Foregrip')
    p.plate(X, -18.5, 18.5, [(190, 31), (199, 7), (209, -4), (227, 0),
            (273, 1), (291, -5), (300, 0), (307, 35), (197, 41)], INK, RUBBER, 3.6)
    if not p.low:
        p.plate(X, -19.5, 19.5, [(295, 27), (317, 38), (420, 38),
                (424, 30), (411, 24), (300, 22)], GUN, PAINT, 2.1)
        for s in (-1, 1):
            for f in range(215, 282, 10):
                p.flat(X, s*18.72, s, [(f-4, 10), (f, 5), (f+4, 5),
                        (f+4, 25), (f-4, 30)], GUN, RUBBER)
            p.bolt(X, 18.55*s, s, 205, 27, 3.)
        for f in range(317, 409, 15):
            p.block(-20, 20, (f, 22, f+7, 28), GRIP, RUBBER)
    p.part('Side slots')
    for s in (-1, 1):
        for f in (202, 250, 298, 346, 394):
            slot = [(f, 63), (f+29, 63), (f+36, 71), (f+36, 77),
                    (f+6, 77), (f, 70)]
            if not p.low:
                p.flat(X, 24.68*s, s, [(u, v-1.4) for u, v in slot], IRON, STEEL)
            p.flat(X, 24.94*s, s, slot, SEAL, RUBBER)
            if not p.low:
                p.flat(X, 25.07*s, s, [(f+3, 68), (f+27, 68), (f+32, 74),
                        (f+6, 74)], VOID, RUBBER)
        p.patch(X, s*24.86, s, (193, 48, 288, 55), INK, PAINT, 2)
        if p.low:
            continue
        p.patch(X, s*25.03, s, (196, 50, 215, 53), COPPER, BRASS)
        p.patch(X, s*25.03, s, (219, 50, 272, 53), IRON, STEEL)
        p.bolt(X, s*26, s, 451, 62, 4.)
        p.bolt(X, s*25.7, s, 175, 80, 4.2)
        p.bolt(X, s*25.7, s, 175, 52, 3.3)
        p.block(23*s, 27*s, (302, 43, 437, 58), SEAL, STEEL, 1.9, 1.)
        for f in range(309, 433, 15):
            p.block(26*s, 30*s, (f, 42, f+9, 59), GUN, PAINT)
    p.part('Lamp')
    if p.low:
        p.block(-46, -20, (322, 42, 380, 60), INK, STEEL)
        p.round(Z, (-49, 59), [(-425, 18), (-310, 16)], GRIP, STEEL)
        _glass(p, -49, 59, -425.25, -1, 13.5, True)
    else:
        # Offset light on the support side. The bracket clears the fingers.
        p.block(-46, -20, (322, 42, 380, 60), INK, STEEL, 5, 1.7)
        p.round(Z, (-49, 59), [(-425, 18, IRON), (-423, 20, INK), (-402, 20, GUN),
                (-397, 16, OXIDE), (-389, 16, IRON), (-388, 15, GRIP),
                (-330, 15, IRON), (-329, 16.4, OXIDE), (-315, 16.4, GRIP), (-310, 13)],
                SEAL, STEEL, 14)
        for z in (-418, -411, -382, -335):
            r = 20.5 if z < -400 else 15.5
            p.round(Z, (-49, 59), [(z, r), (z+2.6, r)], GUN, PAINT, 12, False)
        _glass(p, -49, 59, -425.25, -1, 14.8, True)
        p.disc(Z, -309.76, 1, (-49, 59), 9, INK, RUBBER, 12)


def _muzzle(p):
    p.part('Barrel shroud')
    if p.low:
        p.round(Z, (0, 69), [(-600.85, 21), (-530, 21), (-530, 13),
                (-451, 13)], GRIP, STEEL, 16, False)
        p.disc(Z, -600.85, -1, (0, 69), 21, IRON, STEEL, 16)
        p.disc(Z, -601, -1, (0, 69), 12.5, VOID, RUBBER, 16)
        p.round(Z, (0, 69), [(-474, 18), (-458, 18)], OXIDE, STEEL)
        return
    p.round(Z, (0, 69), [(-546, 14), (-516, 14, GRIP), (-515, 12.2), (-483, 12.2, COPPER, BRASS),
            (-481, 13.5, COPPER, BRASS), (-475, 13.5, GUN), (-475, 18, GUN),
            (-471, 21, INK), (-465, 21, IRON), (-464, 22, OXIDE), (-454, 22)], OXIDE, STEEL, 16, False)
    # Return the crown inside the sleeve to keep the end visibly open from
    # the sentry camera. The effects socket is the centre of the front ring.
    p.round(Z, (0, 69), [(-587, 9), (-597, 9, GUN, STEEL), (-601, 12, IRON, STEEL),
            (-601, 19, LIGHT, STEEL), (-598, 22, OXIDE, STEEL), (-592, 22, INK),
            (-590, 21, GUN, PAINT), (-553, 21, INK), (-552, 22, OXIDE, STEEL),
            (-541, 22, IRON, STEEL), (-538, 21, GUN, STEEL), (-531, 21, INK),
            (-527, 17), (-527, 14)], VOID, RUBBER, 18, False)
    p.disc(Z, -587, -1, (0, 69), 9.2, '070e11', RUBBER, 18)
    for i in range(9):
        face = p.shifted((0, 69, 0), Z, i*math.pi*2/9.)
        face.patch(X, 20.86, 1, (556, -3.5, 587, 3.5), VOID, RUBBER, 2.2)
        face.patch(X, 21.05, 1, (560, 1.5, 581, 2.4), SEAL, STEEL)
    p.round(Z, (0, 69), [(-524, 15.3), (-517, 15.3)], INK, STEEL, 14)


def _rail(p):
    p.part('Top rail')
    p.plate(X, -12., 12., [(-62, 94), (-62, 101), (-58, 105),
            (444, 105), (452, 96), (446, 92), (-49, 92)], SEAL, STEEL, 1.)
    if p.low:
        p.block(-15, 15, (-51, 103, 449, 109), OXIDE, STEEL)
    else:
        for f in range(-55, 441, 21):
            if -15 < f < 67 or f > 393:
                continue
            p.plate(Z, -f-13, -f, [(-12, 103), (12, 103), (16, 106),
                    (13, 110), (-13, 110), (-16, 106)], OXIDE, STEEL)
    p.part('Front post')
    p.block(-22, 22, (396, 102, 443, 119), GUN, STEEL, 4, 1.3)
    p.block(-3.25, 3.25, (413, 117, 426, 149), SEAL, STEEL)
    p.patch(Z, -412.67, 1, (-2, 142, 2, 148), AMBER, REFLECT)
    for s in (-1, 1):
        wing = [(s*x, y) for x, y in [(8, 116), (20, 110), (22, 129),
                (19, 149), (14, 156), (11, 154), (14, 132)]]
        p.plate(Z, -433, -407, wing, GRIP, STEEL, 1.1)
        if not p.low:
            p.bolt(X, s*22, s, 415, 110, 3.)
            p.patch(Z, -406.8, 1, (14*s-1.4, 144, 14*s+1.4, 151), IRON, STEEL)
    if not p.low:
        p.block(-18.4, 18.4, (123, 106, 168, 116), INK, STEEL, 2)
        p.block(-18.4, 18.4, (-57, 104, -24, 113), GUN, STEEL, 3)
        p.block(-11, 11, (-52, 112, -31, 119), INK, RUBBER, 1)


def _scope(p):
    p.part('Optic mount')
    p.plate(X, -21, 21, [(-21, 105), (-25, 112), (-12, 121),
            (5, 131), (47, 131), (69, 116), (69, 105)], GUN, PAINT, 2.5)
    if not p.low:
        for s in (-1, 1):
            p.block(s*18, s*25, (-19, 104, 63, 116), GRIP, STEEL, 2., 1.5)
            for f in (0, 47):
                p.bolt(X, s*25, s, f, 110, 4., LIGHT)
    p.part('Optic housing')
    if p.low:
        p.round(Z, (0, 149), [(-100, 30), (-61, 30), (-54, 25), (16, 25),
                (23, 31), (44, 31)], GRIP, STEEL, 20)
        _glass(p, 0, 149, -100.2, -1, 22)
        _glass(p, 0, 149, 44.2, 1, 23)
        p.block(-12, 12, (15, 170, 43, 188), GUN, PAINT)
        p.round(Z, (0, 149), [(-66, 31), (-61, 31)], COPPER, BRASS, 20, False)
        p.disc(Z, 44.5, 1, (0, 149), 2.6, AMBER, GLASS)
        return
    p.round(Z, (0, 149), [(-100, 29, IRON), (-98, 31, GUN), (-83, 31, INK),
            (-82, 30, INK), (-67, 30, OXIDE), (-59, 26, GRIP, PAINT),
            (3, 26, OXIDE), (15, 29, INK), (22, 29, GUN),
            (24, 32, GRIP, PAINT), (40, 32, IRON), (44, 30)], GRIP, STEEL, 20, False)
    p.round(Z, (0, 149), [(-93, 23), (-99, 23, GUN, STEEL), (-100, 25, GRIP, PAINT),
            (-100, 29)], SEAL, RUBBER, 20, False)
    p.round(Z, (0, 149), [(44, 30, GUN, PAINT), (44, 25, INK, STEEL),
            (42, 23), (37, 23)], SEAL, RUBBER, 20, False)
    _glass(p, 0, 149, -93.15, -1, 23.7)
    _glass(p, 0, 149, 37.15, 1, 23.7)
    for z, radius, col, width in [(-87, 31.5, INK, 4), (-63, 29.6, COPPER, 3),
                                  (-53, 28, OXIDE, 7), (-6, 28, OXIDE, 7),
                                  (16, 29.5, IRON, 2.8)]:
        p.round(Z, (0, 149), [(z, radius-3), (z+.8, radius),
                (z+width, radius), (z+width, radius-3)], col, STEEL, 12, False)
    # Raised grip on the eyepiece. On the shoulder only the silhouette and
    # a single orange registration mark need to resolve at distance.
    for i in range(10):
        rib = p.shifted((0, 149, 0), Z, math.pi*.2*i)
        rib.block(30, 32.8, (-37, -3.2, -26, 3.2), GUN, RUBBER)
    p.patch(Z, 44.2, 1, (-1.4, 174, 1.4, 178), AMBER, REFLECT)
    p.part('Turrets')
    p.round(Y, (0, 27), [(169, 14, GRIP), (177, 14, IRON), (178, 16),
            (187, 16, IRON), (189, 14)], OXIDE, STEEL)
    p.disc(Y, 189.3, 1, (0, 27), 11, INK, RUBBER, 12)
    p.patch(Y, 189.5, 1, (-8, 26, 8, 28), OXIDE, STEEL)
    p.round(X, (28, 149), [(-32, 11, GRIP), (-30, 13, GUN), (27, 13, IRON),
            (29, 16, GUN), (36, 16, IRON), (38, 14)], GRIP, PAINT, 14)
    p.disc(X, 38.25, 1, (28, 149), 11.8, INK, RUBBER, 14)
    p.disc(X, 38.54, 1, (28, 149), 8.7, GUN, STEEL, 14)
    p.patch(X, 38.8, 1, (21.5, 147.5, 34.5, 150.5), SEAL, RUBBER)
    for i in range(8):
        f = p.shifted((38.7, 149, -28), X, i*math.pi*.25)
        f.patch(X, 0, 1, (-1., 10, 1., 13), AMBER if i == 0 else LIGHT, PAINT)


def _blade(p):
    p.part('Blade facets')
    # Each section runs from the spine to the fine edge. The bevel widens
    # as it sweeps up into the point. Split the strips for a moving glint.
    stations = [
        (69, -15, 16, 4.3, .54),
        (79, -18, 18, 4.3, .76),
        (93, -18, 19, 4.2, .96),
        (164, -18, 22.5, 4.1, .83),
        (195, -18, 24, 4.0, .92),
        (218, -17, 21, 3.8, 1.),
        (240, -11, 15, 2.9, .91),
        (257, -6, 8, 1.9, .94),
        (268, -1.6, 2.1, .45, 1.),
    ]
    if p.low:
        stations = [stations[i] for i in (0, 2, 4, 5, 6, 7)]
    # Fractional width, half thickness at that ridge, pigment on the next face.
    seams = [(0, .59, '879495'), (.112, 1., '747f83'),
             (.592, 1., 'c4cecd'), (.926, .145, 'd4d9cf'), (1., 0., '')]
    if p.low:
        seams = [seams[i] for i in (0, 1, 2, 4)]
    rows = []
    for h, spine, edge, width, _ in stations:
        rows.append([(spine+t*(edge-spine), h, width*k) for t, k, _ in seams])
    for i, (_, _, col) in enumerate(seams[:-1]):
        for s in (-1, 1):
            faces, vertices, occlusion = [], [], []
            for j, row in enumerate(rows):
                vertices.extend([row[i], row[i+1]])
                occlusion.extend([stations[j][4], min(1.12, stations[j][4]*1.074)])
                a = 2*j
                if j:
                    faces.extend([(a-2, a-1, a), (a-1, a+1, a)])
            k = len(vertices)
            vertices.append((0, 271, 0))
            faces.append((k-2, k-1, k))
            occlusion.append(1.06)
            f = np.asarray(faces)
            p._draw(X, np.array(vertices)*(1, 1, s), f if s > 0 else f[:, ::-1],
                    col, REFLECT if i==3 else STEEL, shade=occlusion)
    # Close the spine from both bevels into the tip.
    spine, faces = [], []
    for row in rows:
        u, v, d = row[0]
        a = len(spine)
        spine.extend([(u, v, d), (u, v, -d)])
        if a:
            faces.extend([(a-2, a, a-1), (a-1, a, a+1)])
    k = len(spine)
    faces.append((k-2, k, k-1))
    spine.append((0, 271, 0))
    p._draw(X, spine, faces, IRON, STEEL)
    if not p.low:
        p.part('Blade fuller')
        for s in (-1, 1):
            p.flat(X, 4.39*s, s, [(-11.5, 105), (-9, 100), (-5, 100),
                    (-4.2, 185), (-8, 204), (-11.5, 206)], IRON, STEEL)
            p.flat(X, 4.54*s, s, [(-10.8, 105), (-8.4, 101), (-5.6, 101),
                    (-5.3, 184), (-8, 202), (-10.8, 204)], GUN, STEEL)
            p.flat(X, 4.73*s, s, [(-10, 104), (-8.4, 102), (-8.5, 191),
                    (-10., 200)], OXIDE, STEEL)
            p.badge(X, 4.58*s, s, -4, 89, 10, LIGHT)


def _knife(p):
    _blade(p)
    p.part('Crossguard')
    p.plate(X, -12, 12, [(-38, 65), (-38, 72), (-19, 74), (13, 75),
            (29, 79), (38, 78), (40, 72), (28, 68), (17, 61),
            (-15, 61), (-28, 63)], GUN, STEEL, 1.4)
    p.round(Y, (0, 0), [(54, 17, IRON), (56, 18), (60, 16), (65, 16)], INK, PAINT, 12)
    p.part('Knife grip')
    if p.low:
        p.round(Y, (0, 0), [(-72, 18), (58, 18)], GRIP, RUBBER, 16)
        p.round(Y, (0, 0), [(-64, 19), (-57, 19)], COPPER, BRASS, 16, False)
        return p.model
    p.round(Y, (0, 0), [(-65, 16), (-49, 17.7), (-40, 17),
            (-29, 18), (24, 18), (35, 16), (51, 17.5), (55, 17)], INK, RUBBER, 12)
    for y in range(-46, 45, 10):
        r = 18.65 if -31 <= y <= 24 else 18.
        p.round(Y, (0, 0), [(y, r-.66), (y+1.7, r), (y+4, r-.66)],
                GUN, RUBBER, 8, False)
    for s in (-1, 1):
        p.block(s*15, s*18.45, (-7, -53, 7, 50), GRIP, RUBBER, 3, .85)
        p.bolt(X, s*18.45, s, 0, 41, 3.6)
        p.bolt(X, s*18.45, s, 0, -43, 3.6)
        p.patch(X, s*18.77, s, (-3, -31, 3, 27), SEAL, RUBBER, 2.)
        p.patch(X, s*12.2, s, (-29, 66, -15, 70), IRON, STEEL, 1.)
    p.part('Pommel')
    p.round(Y, (0, 0), [(-62, 18, GUN), (-60, 18.5, COPPER, BRASS),
            (-55, 18.5, IRON), (-54, 17)], INK, PAINT, 14)
    p.plate(X, -15, 15, [(-20, -63), (-18, -70), (-12, -76),
            (16, -76), (23, -70), (20, -61), (-16, -60)], GUN, STEEL, 1.8)
    for s in (-1, 1):
        p.patch(X, 15.23*s, s, (4, -72, 16, -65), SEAL, RUBBER, 3)
        p.bolt(X, 15*s, s, -10, -67, 3.1)
    p.patch(Y, -76.28, -1, (-9, -7, 9, 11), INK, STEEL, 3)
    p.badge(Y, -76.5, -1, 0, 2, 11)
    return p.model


def barrier(m):
    """Heavy's shield. The window is open from both sides, including LOD 0."""
    p = Detail(m)
    p.part('Shield shell', SHIELD)
    p.plate(Z, -125, -84, [(-225, -461), (-184, -498), (184, -498),
            (225, -461), (225, 176), (188, 207), (-188, 207), (-225, 176)], GUN, PAINT, 8)
    p.plate(Z, -125, -84, [(-211, 291), (211, 291), (216, 382), (180, 416),
            (-180, 416), (-216, 382)], GUN, PAINT, 7)
    for s in (-1, 1):
        p.plate(Z, -126, -85, [(x*s, y) for x, y in [(122, 180), (215, 148),
                (215, 357), (122, 316)]], INK, PAINT, 5)
    p.part('Window frame', SHIELD)
    for y in (192, 306):
        p.plate(Z, -152, -118, _shape(-174, y-15, 174, y+15, 10), SEAL, RUBBER, 4.)
        p.plate(Z, -157, -148, _shape(-152, y-7, 152, y+7, 4), IRON, PAINT, 2.)
        p.plate(Z, -88, -74, _shape(-151, y-14, 151, y+14, 8), GRIP, RUBBER, 3.)
    for s in (-1, 1):
        p.plate(Z, -154, -73, [(s*x, y) for x, y in [
                (122, 201), (138, 187), (158, 187), (164, 197),
                (164, 301), (156, 311), (137, 311), (122, 296)]], INK, PAINT, 4.)
        for y in (208, 290):
            p.bolt(Z, -154, -1, 144*s, y, 6.8)
        p.patch(Z, -154.5, -1, (s*143-5, 229, s*143+5, 268), ORANGE, REFLECT, 2.)
    p.part('Crown', SHIELD)
    p.plate(Z, -142, -119, [(-186, 339), (-161, 315), (161, 315),
            (186, 339), (181, 381), (162, 396), (-162, 396), (-181, 381)], OXIDE, PAINT, 4.)
    p.plate(Z, -149, -140, _shape(-94, 335, 94, 379, 11), GRIP, RUBBER, 2.)
    p.patch(Z, -149.4, -1, (-72, 348, 72, 365), SEAL, RUBBER, 5.)
    p.patch(Z, -149.9, -1, (-59, 352, 59, 361), ORANGE, REFLECT, 2.)
    p.part('Side armor', SHIELD)
    for s in (-1, 1):
        p.bolt(Z, -142, -1, s*141, 358, 11)
        wing = p.shifted((s*215, 0, -101), Y, -.296*s)
        wing.plate(Z, -29, 26, [(s*x, y) for x, y in [
                (-32, -483), (9, -483), (46, -452), (46, 374),
                (16, 403), (-17, 403), (-32, 390)]], INK, PAINT, 8.)
        wing.plate(Z, -40, -25, [(s*x, y) for x, y in [
                (-3, -416), (24, -391), (24, 333), (5, 365), (-15, 344),
                (-15, 165), (-4, 124)]], OXIDE, PAINT, 4.)
        wing.patch(Z, -40.5, -1, (s*7-7, -259, s*7+7, 308), GRIP, RUBBER, 5)
        for y in (274, 245, -291, -320):
            wing.patch(Z, -41, -1, (s*8-11, y-9, s*8+11, y+9), ORANGE, REFLECT)
        for y in (-415, -168, 71, 344):
            wing.bolt(Z, -29, -1, s*33, y, 7.4)
    p.part('Strike face', SHIELD)
    p.plate(Z, -143, -121, [(-193, -400), (-158, -453), (158, -453),
            (193, -400), (193, 115), (154, 168), (-154, 168), (-193, 115)], GRIP, RUBBER, 7.)
    p.plate(Z, -152, -139, [(-165, 16), (-123, -22), (123, -22), (165, 16),
            (165, 113), (140, 143), (-140, 143), (-165, 113)], GUN, PAINT, 4.)
    p.plate(Z, -157, -147, [(-111, 39), (-93, 22), (93, 22), (111, 39),
            (111, 91), (97, 106), (-97, 106), (-111, 91)], SEAL, RUBBER, 3.)
    for h in (37, 59, 81):
        p.plate(Z, -162, -154, _shape(-88, h, 88, h+12, 4), OXIDE, STEEL, 2.)
    for s in (-1, 1):
        for h in (46, 95):
            p.bolt(Z, -152, -1, 138*s, h, 8)
        p.plate(Z, -151, -136, [(x*s, y) for x, y in [
                (120, -387), (156, -361), (156, -54), (142, -28), (120, -50)
                ]], GUN, PAINT, 4.)
        for h in (-334, -77):
            p.bolt(Z, -151, -1, 139*s, h, 9)
    p.part('Recognition panel', SHIELD)
    p.patch(Z, -143.7, -1, (-103, -245, 103, -75), INK, PAINT, 22)
    p.number(Z, -144.2, -1, 0, -161, 103, 'a3afaa')
    p.scuffs(Z, -144.6, -1, [(47, -152, 22, 8, 3.5), (-49, -123, 13, 2, 4),
            (-57, -126, -8, -4, 2.3), (-55, -204, 17, 6, 2.8)], GUN)
    p.patch(Z, -144.2, -1, (-84, -90, 84, -85), IRON, STEEL)
    p.patch(Z, -144.2, -1, (-84, -236, 84, -231), IRON, STEEL)
    for k in range(-2, 3):
        x = k*38
        p.flat(Z, -144., -1, [(x-28, -338), (x-3, -338), (x+31, -283), (x+6, -283)],
               ORANGE if k in (-2, 2) else OXIDE, PAINT)
    p.part('Lower bumper', SHIELD)
    p.plate(Z, -151, -82, [(-202, -464), (-174, -503), (174, -503),
            (202, -464), (184, -415), (119, -415), (82, -395), (-82, -395),
            (-119, -415), (-184, -415)], INK, RUBBER, 7.)
    for s in (-1, 1):
        p.bolt(Z, -151, -1, s*148, -456, 13)
    p.plate(Z, -159, -146, _shape(-102, -476, 102, -427, 11), GUN, PAINT, 3.)
    p.badge(Z, -159.5, -1, 0, -452, 29)
    p.scuffs(Z, -151.7, -1, [(120, -485, 38, 8, 3), (105, -490, 24, 3, 3),
            (-156, -471, -14, -4, 2), (-133, -494, 77, -1, 3)], IRON)
    p.part('Backplate', SHIELD)
    p.plate(Z, -95, -60, _shape(-110, -169, 110, 150, 29), GRIP, RUBBER, 10.)
    for s in (-1, 1):
        p.plate(Z, -91, -70, _shape(s*156-13, -369, s*156+13, 128, 8), OXIDE, PAINT, 4.)
        for h in (-339, -200, -68, 92):
            p.bolt(Z, -70, 1, s*156, h, 9.)
        p.plate(Z, -84, -66, _shape(48*s-11, -434, 48*s+11, -132, 7), INK, WEB, 4.)
    p.part('Handle', SHIELD)
    p.round(Y, (0, 0), [(-92, 13), (-74, 15), (74, 15), (92, 13)], SEAL, RUBBER, 12)
    for s in (-1, 1):
        p.plate(X, -17, 17, [(z, s*y) for z, y in [
                (-13, 78), (-5, 101), (65, 123), (72, 98), (61, 71), (11, 79)
                ]], GUN, PAINT, 3)
        p.round(Y, (0, 0), [(s*73-2, 15), (s*73+2, 15)], IRON, STEEL, 12, False)
        for x in (-72, 72):
            p.bolt(Z, -60, 1, x, s*105, 10)
    return m


def _rifle(p):
    _grip(p, False)
    _receiver(p)
    _stock(p)
    _rifle_mag(p)
    _handguard(p)
    _muzzle(p)
    _rail(p)
    _scope(p)
    return p.model


def gun(m):
    if m.name == 'pistol':
        return _pistol(Detail(m))
    if m.name == 'knife':
        return _knife(Detail(m))
    return _rifle(Detail(m))
