"""Ink brush, rolled paper, wooden slips and porcelain for the interface.

One compact Ogg contains 18 isolated gestures. Five steps of a pentatonic
scale identify focus. The other actions have their own articulation, with
opposite pitch contours for open/close and for switching an option on/off.
"""
from chamber import np, tau, R, times, hz, ramp, band, mix, master


SPAN = .48
NAMES = ['focus'] * 5 + ['open', 'back', 'accept', 'on', 'off', 'adjust',
                         'page', 'locked', 'pin', 'pause', 'resume', 'media', 'count']


def porcelain(rng, t, frequency, length, open_rim=False):
    """Two coupled low rim modes and rapidly damped inharmonic overtones."""
    modes = [(1, .78), (1.0096, .38), (1.866, .254), (2.537, .183), (3.811, .079)]
    if open_rim:
        modes += [(1.435, .122), (2.981, .073), (4.317, .034)]
    p = tau * frequency * (t - .000193 * np.exp(-t * 77))
    z = np.zeros_like(t)
    for k, amp in modes:
        ph = p * k + rng.uniform(-.36, .36)
        z += amp * np.sin(ph) * np.exp(-(2.08 + k*1.29) * t / length)
    return z * ramp(t / .0034) * ramp((length - t) / .043)


def bristles(rng, t, length, dry=.34):
    """A brush catches individual fibres as it presses and lifts."""
    u = t / length
    speed = .68 + .32 * np.sin(np.pi * np.minimum(1, u))
    at = np.arange(0, t[-1]+.016, .009)
    grain = np.interp(t, at, rng.uniform(.24, 1.18, len(at)))
    z = .76 * band(rng,t,311,983) + .71 * speed * band(rng,t,953,2410)
    z += dry * speed**2 * band(rng,t,2214,5160) * (1 + .23*np.sin(311*t*speed))
    return z * (.23+.77*grain) * ramp(u/.219) * ramp((1-u)/.72)


def wood(rng, t, f):
    z = band(rng, t, 291, 1273) * .49 * np.exp(-t*119)
    for k, amp in [(1,.81),(1.69,.348),(2.84,.192),(4.166,.103)]:
        ph = tau * f * k * (t-.00091*np.exp(-t*114))
        z += amp * np.sin(ph) * np.exp(-t*(43+17*k))
    return z * ramp(t/.0021)


def paper(rng, t, length):
    # A corner folds first. The slower, broader sound is the sheet settling.
    z = .46 * bristles(rng, t, length, .732)
    z += .278 * band(rng,t,236,766) * np.exp(-t*47) * ramp(t*391)
    for _ in range(32):
        start=int(rng.uniform(.002,.78*length)*R)
        m=times(.014)
        v=band(rng,m,711,4116)*np.exp(-m*424)*ramp(m*1693)
        z[start:start+len(m)] += v * rng.uniform(.221,.814)
    return z


def gesture(name, slot):
    rng = np.random.default_rng(70791 + slot)
    t = times(SPAN)
    w = np.zeros((len(t), 2), np.float32)

    def add(z, at, level, pan):
        mix(w, z, at, level, pan, False)

    def chime(m, at, length, level, pan=0, bell=False):
        add(porcelain(rng,t,hz(m),length,bell),at,level,pan)

    def tap(f, at, level, pan=0):
        add(wood(rng,t,f),at,level,pan)

    def brush(at, length, level, pan=0, dry=.34):
        add(bristles(rng,t,length,dry),at,level,pan)

    if name == 'focus':
        note = [67, 69, 72, 74, 76][slot]
        brush(.001, .089, .174, -.129)
        brush(.023, .068, .073, .137, .51)
        chime(note, .009, .147, .323)
        tap(hz(note - 7), .003, .239)
    if name in ('open', 'back'):
        up = name == 'open'
        direction = 1 if up else -1
        tap(316, .002, .383, -.11)
        add(paper(rng,t,.199),.006,.372,-.29*direction)
        brush(.065,.178,.102,.35*direction,.28)
        chime(62 if up else 69, .021, .301, .39, -.14 * direction)
        chime(69 if up else 62, .097, .371, .548, .23 * direction, True)
    if name == 'accept':
        tap(275, .002, .688)
        brush(.016,.102,.132)
        chime(74, .031, .21, .529, -.084, True)
    if name in ('on', 'off'):
        up = name == 'on'
        tap(348 if up else 472, .001, .622)
        tap(647 if up else 299, .042, .358)
        chime(76 if up else 67, .044, .171, .436, .113 if up else -.113)
        brush(.001, .094, .117)
    if name == 'adjust':
        tap(436, .002, .714)
        tap(581, .028, .276)
        brush(.016, .088, .174)
    if name == 'page':
        add(paper(rng,t,.177),.002,.66,-.367)
        add(paper(rng,t,.162),.097,.394,.399)
        tap(213,.135,.137)
    if name == 'locked':
        tap(268, .003, .762, -.07)
        tap(211, .077, .651, .07)
        brush(.003, .142, .118)
    if name == 'pin':
        tap(179, .002, .861)
        brush(.008,.064,.211)
        chime(69, .016, .311, .53, -.14, True)
        chime(81, .096, .296, .287, .184, True)
    if name in ('pause', 'resume'):
        stop = name == 'pause'
        brush(0, .239, .105, .146 if stop else -.147)
        brush(.068, .197, .064, -.213 if stop else .213, .52)
        chime(67 if stop else 62, .004, .272, .438)
        chime(62 if stop else 67, .094, .308, .415, -.175 if stop else .175)
    if name == 'media':
        # A different, unpitched touch for the listening room. Avoid implying
        # a key or covering the first note of a newly selected recording.
        brush(.002, .116, .191, -.126)
        brush(.019, .129, .131, .176, .56)
    if name == 'count':
        tap(369, .003, .792)
        chime(74, .01, .214, .613, 0, True)
    for ms, g in [(13, .08), (29, .057), (53, .032)]:
        n = round(ms * .001 * R)
        w[n:] += g * w[:-n, ::-1]
    w *= ramp((SPAN - t) / .04)[:, None]
    assert np.std(w) > .001, name
    # Use the loudest 40 ms instead of the entire cell so a momentary tap
    # never becomes disproportionately loud beside a longer breath.
    windows = w.reshape(12, -1, 2)
    scale = max(np.sqrt(np.mean(windows ** 2, axis=(1,2))))
    w *= min(.167 / scale, .614 / np.max(abs(w)))
    return w


if __name__ == '__main__':
    pieces = np.concatenate([gesture(name, i) for i, name in enumerate(NAMES)])
    master('ink_ui', pieces, float(np.std(pieces)), '112k', loop=False)
