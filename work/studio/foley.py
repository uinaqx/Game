"""Produce the interactive Foley banks with NumPy, SciPy and FFmpeg.

Each Ogg contains isolated takes of equal length. The game cuts on the silent
boundaries and selects a different performance for each contact. No audio
samples, voices, commercial packs or network access are used by this script.
"""
import hashlib
import subprocess
from instruments import R, out, times, tau, np, signal, mix


def filtered(t, low, high):
    b = signal.butter(2, (low, high), btype='bandpass', fs=R, output='sos')
    v = signal.sosfilt(b, rng.standard_normal(len(t)))
    return v / max(.001, np.std(v))


def ring(t, hz, modes, decay, bend=0):
    """Modes are (frequency ratio, initial pressure), decay is the 1/e time."""
    z = np.zeros_like(t)
    phase = tau * hz * (t - bend * np.exp(-t * 49))
    for ratio, pressure in modes:
        partial = np.sin(phase * ratio + rng.uniform(-.2, .2))
        z += pressure * partial * np.exp(-t * (.74 + ratio * .26) / decay)
    return z * np.minimum(1, t * 800)


def bristle(t, low, high, attack, release):
    return filtered(t, low, high) * np.minimum(1, t / attack) ** 1.5 * np.exp(-t / release)


def scatter(w, n, span, grain, volume, pan=0, delay=0):
    # Cluster the attacks around first contact, leaving a few late grains.
    for _ in range(n):
        freq = rng.uniform(.77, 1.37)
        t = times(rng.uniform(.027, .074))
        when = rng.random() ** 1.66
        if grain == 'pebbles':
            z = ring(t, 928 * freq, ((1, .93), (1.691, .42)), .0067)
        elif grain == 'snow':
            z = bristle(t, 1051 * freq, 5386 * freq, .0005, .0027)
        elif grain == 'spark':
            z = bristle(t, 316 * freq, 4350 * freq, .0003, .0038)
        else:
            # Air bubbles tighten, then disappear at the surface.
            deep = grain == 'foam'
            f = rng.uniform(318, 925) if deep else rng.uniform(976, 3161)
            z = np.sin(tau * f * (t + t * t * 2.37)) * np.exp(-t * 147) * np.minimum(1, t * 1000)
            z = .76 * z + .48 * bristle(t, f * .71, f * 2.8, .0014, .007)
        mix(w, z, delay + span * when, volume * (1 - .77 * when) * rng.uniform(.42, 1),
            rng.uniform(-pan, pan), False)


def footsteps(w, material, take):
    # Sole, heel and toe roll are separate impulses. The resonating surface
    # and the particles displaced on release make the material identifiable.
    t = times(.32)
    scale = (1.033 if take % 2 else .973) * rng.uniform(.97, 1.03)
    body = ring(t, 92 * scale, ((1, .94), (1.71, .21)), .031, .012)
    body += bristle(t, 78, 287, .0035, .043) * .79
    mix(w, body, .004, .49 if material == 'Frost' else .73, loop=False)
    late = rng.uniform(.034, .062)
    mix(w, bristle(t, 182, 1051, .006, .023), late, .33, loop=False)
    mix(w, bristle(t, 914, 3371, .002, .017), .003, .176, loop=False)
    if material == 'Stone':
        tone = ring(t, 658 * scale, ((1, .58), (1.729, .28), (2.747, .18)), .026)
        mix(w, tone, .003, .625, loop=False)
        mix(w, bristle(t, 471, 3238, .002, .009), .002, .525, loop=False)
        scatter(w, 12, .128, 'pebbles', .211, delay=late)
    elif material == 'Wood':
        board = ring(t, 164 * scale, ((1, 1), (2.181, .673), (3.712, .489), (5.62, .18)), .066)
        mix(w, board, .003, .88, loop=False)
        mix(w, board, late, .398, loop=False)
        mix(w, bristle(t, 283, 1393, .002, .014), .008, .793, loop=False)
    elif material == 'Leaf':
        mix(w, bristle(t, 681, 6186, .019, .053), .012, .433, loop=False)
        mix(w, bristle(t, 1216, 8505, .014, .047), late, .227, loop=False)
        scatter(w, 44, .179, 'spark', .428, delay=.018)
    elif material == 'Frost':
        mix(w, bristle(t, 432, 2566, .026, .049), .003, .527, loop=False)
        mix(w, bristle(t, 2731, 9671, .031, .05), .043, .197, loop=False)
        scatter(w, 68, .184, 'snow', .769, delay=.011)
    elif material == 'Rain':
        mix(w, bristle(t, 533, 5378, .012, .043), .006, .36, loop=False)
        scatter(w, 21, .192, 'drip', .47, delay=.014)
        scatter(w, 5, .154, 'foam', .34, delay=late)
    elif material == 'Deep':
        mix(w, bristle(t, 89, 581, .016, .062), .013, .58, loop=False)
        scatter(w, 13, .254, 'foam', .689, delay=.032)
        mix(w, ring(t, 237, ((1, 1), (1.922, .31)), .064, -.011), late, .62, loop=False)


brass = ((1, .86), (1.012, .39), (1.95, .319), (2.74, .22), (4.12, .157))
wood = ((1, .98), (1.78, .573), (3.19, .362), (5.131, .16))


def action(w, name, take):
    t = times(len(w) / R)
    def add(z, at=0, gain=1, pan=0):
        mix(w, z, at, gain, pan, False)
    if name == 'silk':
        # A sliding sleeve folds back against the sash on the second impulse.
        add(bristle(t, 432, 1576, rng.uniform(.018, .038), .066), .001, .77)
        add(bristle(t, 1540, 6165, .046, .059), .014, .32)
        add(bristle(t, 681, 3905, .013, .061), rng.uniform(.091, .161), .27)
    if name == 'jade':
        for i, (freq, delay) in enumerate([(1867, 0), (2420, .047), (2103, .101)]):
            add(ring(t, freq * (1 + take * .021), brass, .085), delay * rng.uniform(.81, 1.18), .67 ** i)
    if name == 'stamp':
        add(ring(t, 165, wood, .041, .0067))
        add(bristle(t, 612, 4681, .0021, .019), .003, .32)
        add(ring(t, 454, wood, .019), .028, .53)
        add(bristle(t, 734, 3175, .017, .048), .114, .17)
        scatter(w, 22, .121, 'spark', .21, .29, .122)
    if name == 'impact':
        add(ring(t, (74, 103, 84)[take], wood, .057, .022))
        add(bristle(t, 143, 671, .002, .029), .006, .67)
        add(bristle(t, 1635, 5461, .002, .017), .006, .317)
        scatter(w, 9, .169, 'pebbles', .231, .46, .031)
    if name == 'moonReady':
        # A porcelain double tap; the longer brass parry cue sits an octave lower.
        add(ring(t, 1479.98, brass, .033), .002)
        add(ring(t, 1975.53, brass, .046), .063, .832)
        add(bristle(t, 1870, 4510, .001, .007), .002, .118)
    if name == 'moonBreak':
        add(ring(t, 62, wood, .139, .044))
        add(bristle(t, 75, 670, .004, .092), .007, .58)
        add(bristle(t, 1814, 5800, .002, .021), .004, .39)
        add(ring(t, 294, brass, .296), .026, .46, -.31)
        add(ring(t, 441, brass, .266), .053, .29, .32)
        scatter(w, 32, .373, 'foam', .417, .77, .033)
    if name == 'weave':
        # Two brush strokes crossing, followed by a single shared harmonic.
        for side in (-1, 1):
            env = np.sin(np.pi * np.minimum(1, t / .36)) ** 2
            pitch = 659 * t + 187 * side * t * (1 - t / .36)
            add(np.sin(tau * pitch) * env, 0, .24, side * .52)
            add(bristle(t, 540, 4620, .073, .112), .043 if side < 0 else 0, .33, side * .6)
        add(ring(t, 987.76, brass, .119), .204, .54)


def weather(w, name, take):
    t = times(len(w) / R)
    def add(z, at, gain, pan):
        mix(w, z, at, gain, pan, False)
    if name == 'eaves':
        for n in range(3 + take):
            f = (739.99, 880, 1108.73, 1318.51, 1479.98)[(n * 2 + take) % 5]
            add(ring(t, f, brass, .296), n * .28 + rng.uniform(0, .13), .82 ** n, rng.uniform(-.49, .49))
    if name == 'drips':
        for n in range(3):
            scatter(w, 5, .131, 'drip', .65, .6, .013 + .27 * n)
            add(bristle(t, 2353, 7192, .0023, .031), .029 + .27 * n, .136, rng.uniform(-.57, .57))
    if name == 'foam':
        scatter(w, 31, .97, 'foam', .481, .7)
        for s in [-1, 1]:
            add(bristle(t, 85, 573, .153, .193), .093 + s * .063, .176, .55 * s)
    if name == 'embers':
        for i in range(6):
            scatter(w, 7, .093, 'spark', .59, .29, i * .193 + rng.uniform(0, .147))
        add(bristle(t, 80, 588, .212, .487), 0, .14, 0)
    if name == 'gust':
        for side in [-1, 1]:
            swell = np.sin(np.pi * t * R / len(w)) ** 2
            buffeting = .77 + .23 * np.sin(6.13 * t + take + .73 * side)
            z = filtered(t, 131, 659) + filtered(t, 794, 2823) * .36
            add(swell * buffeting * z, 0, .64, .66 * side)
    if name == 'wings':
        for i in range(4):
            add(bristle(t, 137, 883, .037, .045), i * .204, .76, (i - 1.5) * .3)
            add(bristle(t, 847, 4926, .026, .051), i * .204 + .032, .37, (i - 1.5) * .3)
    if name == 'pier':
        # A mooring line pulls the boat against two planks.
        for i in range(2):
            add(ring(t, 132 + 27 * i, wood, .116), .014 + i * .283, .647, -.3 + .56 * i)
        wobble = np.sin(36.37 * t) * .0018 + np.sin(65 * t) * .00052
        flex = np.sin(tau * (212 + take * 24) * (t + wobble + .086 * np.sin(2.17 * t)))
        add(flex * np.exp(-((t - .41) / .28) ** 2), .028, .29, .17)
        add(bristle(t, 163, 2137, .188, .371), .122, .183, -.36)
        scatter(w, 24, .514, 'foam', .29, .71, .534)
    for lag, level in ((.041, .139), (.113, .091), (.197, .057)):
        i = round(lag * R)
        w[i:] += level * w[:-i, ::-1]


def plucked(t, pitch, strength, press):
    # A string stopped just past the bridge. The plucking point suppresses
    # every few partials. Pressure bends the long notes up after the attack.
    f = 440 * 2 ** ((pitch - 69) / 12)
    attack = np.minimum(1, t * 403)
    bend = np.maximum(0, t - .141)
    phase = tau * f * (t - .000149 * np.exp(-34 * t) +
                      press * (.00172 * np.tanh(4.1 * bend) + .000114 * np.sin(31 * bend)))
    z = bristle(t, 880, 6360, .001, .012) * .137
    point = rng.uniform(.145, .194)
    for partial in range(1, 19):
        stiffness = .000078 * partial ** 2
        power = np.sin(point * np.pi * partial) / partial ** 1.12
        life = np.exp(-(1.29 + .66 * partial) * t / strength)
        z += np.sin((1 + stiffness) * partial * phase) * power * life
    return z * attack


def cadence(w, name, take):
    # All three cues share the score's ferry call. Notes are MIDI pitch,
    # onset, pressure, sustain and the amount of left-hand pitch bend.
    t = times(len(w) / R)
    notes = {
        'hearth': [(50, .013, .62, 1.18, 0), (57, .127, .52, 1.08, 0),
                   (62, .234, .62, 1.15, 0), (67, .395, .36, .94, .2),
                   (69, .591, .71, 1.32, .77), (74, .909, .41, 1.19, .19)],
        'homecoming': [(38, .02, .86, 1.34, 0), (50, .037, .67, 1.42, 0),
                       (57, .163, .52, 1.1, 0), (62, .239, .59, 1.18, 0),
                       (69, .386, .91, 1.12, .39), (72, .621, .55, 1.02, 0),
                       (74, .844, .71, 1.61, .77), (57, .87, .59, 1.36, .11),
                       (76, 1.363, .47, 1.21, .18), (69, 1.563, .52, .95, .09),
                       (62, 1.841, .64, 1.36, 0), (74, 1.86, .81, 1.56, .56)],
        'ashfall': [(50, .02, .82, 1.46, 0), (69, .133, .57, .96, -.36),
                    (67, .424, .39, 1.09, -.57), (65, .71, .62, 1.28, -.77),
                    (50, 1.111, .817, 1.55, 0), (62, 1.132, .67, 1.57, -.38)]
    }[name]
    for pitch, when, pressure, sustain, bend in notes:
        pan = (pitch - 57) * .021
        z = plucked(t, pitch, sustain, bend)
        mix(w, z, when, pressure, pan, False)
        mix(w, z, when + .089, pressure * .118, -pan, False)
    if name == 'homecoming':
        mix(w, ring(t, 73.42, wood, .171, .011), 0, .462, 0, False)
        mix(w, ring(t, 587.33, brass, .614), 1.866, .179, -.21, False)
    elif name == 'ashfall':
        mix(w, ring(t, 73.42, brass, .61, .008), 0, .317, 0, False)
        mix(w, bristle(t, 77, 331, .064, .237), .005, .239, .12, False)
    else:
        mix(w, ring(t, 880, brass, .308), .806, .13, -.26, False)
        scatter(w, 17, .47, 'spark', .071, .46, .017)
    for ch in (0, 1):
        impulse = filtered(t, 141, 4500) * np.exp(-5.23 * t) * np.clip((t - .027) * 32, 0, 1)
        impulse /= np.linalg.norm(impulse)
        w[:, ch] += .228 * signal.fftconvolve(w[:, ch], impulse)[:len(w)]


def bank(name, length, count, level, maker):
    # Per-bank seeds keep the other performances identical after a retake.
    global rng
    rng = np.random.default_rng(int(hashlib.sha256(name.encode()).hexdigest()[:8], 16))
    takes = []
    for i in range(count):
        w = np.zeros((round(R * length), 2), np.float32)
        maker(w, name, i)
        assert np.std(w) > .001, name
        w = signal.sosfilt(signal.butter(2, 46, btype='highpass', fs=R, output='sos'), w, axis=0)
        w *= min(level / np.std(w), .84 / np.max(abs(w)))
        w[:40] *= np.linspace(0, 1, 40)[:, None]
        w[-1440:] *= np.linspace(1, 0, 1440)[:, None]
        takes.append(np.tanh(w))
    audio = np.concatenate(takes).astype('<f4')
    mono = np.array_equal(audio[:, 0], audio[:, 1])
    if mono:
        audio = audio[:, 0]
    path = out / ('ink_' + name + '.ogg')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(R),
                    '-ac', '1' if mono else '2', '-i', '-', '-c:a', 'libopus',
                    '-b:a', '72k' if mono else '96k', '-application', 'audio', str(path)],
                   input=audio.tobytes(), check=True)
    print(name, count, 'x', length, 's', path.stat().st_size)


if __name__ == '__main__':
    for material in ['Stone', 'Wood', 'Leaf', 'Frost', 'Rain', 'Deep']:
        bank('step' + material, .36, 4, .099, lambda w, name, i: footsteps(w, name[4:], i))
    for config in [('silk', .42, 4, .084), ('jade', .72, 3, .082), ('impact', .56, 3, .13),
                   ('stamp', .54, 1, .122), ('moonReady', .24, 1, .121),
                   ('moonBreak', 1.53, 1, .144), ('weave', .86, 1, .106)]:
        bank(*config, action)
    for config in [('eaves', 2.53, 3), ('drips', .94, 3), ('foam', 1.36, 3),
                   ('embers', 1.33, 3), ('gust', 2.86, 2), ('wings', .92, 2), ('pier', 2.12, 2)]:
        bank(*config, .075, weather)
    for name, length in [('hearth', 2.64), ('homecoming', 3.89), ('ashfall', 3.31)]:
        bank(name, length, 1, .114, cadence)
