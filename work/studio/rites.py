"""Eclipse percussion and ritual signs. Run with python work/studio/rites.py.

The four drum parts follow the timing of the existing battle scores. The game
aligns them to the main loop even when loaded partway through a measure.
The three short cue banks each contain stone, flame and water performances.
"""
from chamber import R, tau, np, times, mix, ramp, band, skin, tick, shimmer, bronze, string, master


def pulse(name, bpm, metres, seed):
    unit = 60 / bpm
    rng = np.random.default_rng(seed)
    w = np.zeros((round(R * unit * sum(metres)), 2), np.float32)
    high = name == 'tempest'
    sea = name == 'undertow'
    king = name == 'coronation'

    def put(z, beat, gain, pan):
        mix(w, z, (bar + beat) * unit + rng.uniform(-.005, .005), gain, pan)

    bar = 0
    for i, count in enumerate(metres):
        if sea:
            # The downbeats are already taken by the archive's heavy drum.
            accents = [(.12,.56), (1.46,.84), (4.01,.66), (5.51,.46), (6.21,.51)]
            if count == 8:
                accents += [(7.01,.74), (7.48,.54)]
        elif king:
            accents = [(0,.89), (.72,.38), (1.19,.48), (2,.72), (2.47,.37), (3.68,.39)]
        elif high:
            accents = [(.05,.73), (.79,.47), (1.26,.36), (2.21,.87), (3.1,.41), (3.51,.54)]
        else:
            accents = [(0,.77), (.94,.46), (1.75,.57), (2.94,.84), (3.47,.41)]
        for j, (at, gain) in enumerate(accents):
            size = 1.13 if not j else .79 if gain > .65 else .56
            if i == 1 and j in (2, 4):
                continue
            pitch = (64 if king else 71 if not sea else 89) * rng.uniform(.94, 1.07)
            put(skin(rng, pitch * (1 if j in (0,3) else 1.62), size), at, gain, (-1)**j*.327)
        for j in range(count):
            if (j + i) % 3 == 0:
                continue
            if king or high:
                put(tick(rng, rng.uniform(397, 619)), j + .47, .183, (-1)**j * .566)
            if sea:
                t = times(.21)
                z = np.sin(tau * rng.uniform(219,354) * (t + .91*t*t)) * np.exp(-t * 22)
                put(z * ramp(t*190), j + .83, .153, (-1)**j * .534)
            else:
                put(shimmer(rng, .163), j + .74, .05 if high else .031, (-1)**j * .66)
        if i == 0 and (sea or king):
            put(bronze(rng, 73.42, 1.43), 0, .187, -.37)
        if i == 3:
            for j in range(5):
                put(skin(rng, 134 - 7 * j, .413), count - 1.16 + j * .222, .119 + j * .057, (-1)**j*.478)
            put(shimmer(rng, .536, True), count - .536/unit, .097 if sea else .125, .378)
        bar += count
    w += .127 * np.roll(w[:, ::-1], round(.071 * R), axis=0)
    master('rite_' + name, w, .088, '96k')


def omen(name, length, seed):
    rng = np.random.default_rng(seed)
    takes = []
    for kind in range(3):
        t = times(length)
        w = np.zeros((len(t), 2), np.float32)
        pitch = (184.997, 220, 146.83)[kind]

        def put(z, at=0, volume=1, pan=0):
            mix(w, z, at, volume, pan, False)

        if name == 'omen':
            # A low double bell marks the start of the 1.2 second warning.
            # Rising pressure gives way to a gap before the red mark falls.
            put(bronze(rng, pitch, 1.17), 0, .59, -.17)
            put(bronze(rng, .748*pitch, 1.04), .157, .41, .17)
            put(skin(rng, 58, 1.11), .008, .82)
            swell = np.maximum(0, np.sin(np.pi * np.clip((t-.127)/.979, 0, 1))) ** 1.61
            z = np.sin(tau * pitch * (.39 * t + .627 * t * t))
            put((z + .52 * band(rng,t,281,1017)) * swell, 0, .27)
            put(shimmer(rng, .763, True), .311, .252, -.17)
        elif name == 'omenBeat':
            put(skin(rng, 66 + 7 * kind, .86), .002, .86)
            put(bronze(rng, pitch * 2.01, .371), .009, .314)
            put(band(rng,t,114,1373) * np.exp(-t * 27), .003, .367)
        else:
            # Rise a fourth then a fifth as the binding releases.
            for j, m in enumerate((57, 62, 69, 74)):
                put(string(rng, 'yangqin', m, .587, 0), (.01,.096,.184,.326)[j], .65 - .066*j, (j-1.5)*.281)
            put(bronze(rng, 587.33, 1.41), .26, .248)
            put(shimmer(rng, .642), .011, .167)
        if kind == 0:
            for j in range(6):
                put(tick(rng, rng.uniform(376,788)), j * .041, .213, (-1)**j*.477)
        elif kind == 1:
            z = band(rng,t,1224,6731) * ramp(t*47) * np.exp(-t*8)
            put(z, .007, .224, -.41)
            put(z, .058, .173, .44)
        else:
            for j in range(14):
                z = times(.143)
                f = rng.uniform(197,765)
                v = np.sin(tau * f * (z + 1.72*z*z)) * ramp(z*781) * np.exp(-z*51)
                put(v, rng.uniform(0, min(.475,length*.73)), .26, rng.uniform(-.68,.68))
        w[:73] *= ramp(np.arange(73) / 72)[:,None]
        w[-1120:] *= ramp(np.arange(1120)[::-1] / 1119)[:,None]
        w *= .114 / np.std(w)
        takes.append(w)
    master('ink_'+name, np.concatenate(takes), .124, '112k', False)


if __name__ == '__main__':
    pulse('pursuit', 112, [4,4,4,4], 4638)
    pulse('coronation', 136, [4,4,4,4], 2111)
    pulse('tempest', 126, [4,4,4,4], 7913)
    pulse('undertow', 204, [7,7,7,8], 9638)
    omen('omen', 1.2, 82901)
    omen('omenBeat', .61, 37281)
    omen('omenBreak', 1.79, 92234)
