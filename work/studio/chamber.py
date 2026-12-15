"""Small acoustic ensemble for the courier, practice room and eclipse scores.

The instruments and the room are generated in memory. Events and reflections
wrap around the loop, so a phrase may start on a pickup or cross the seam.
"""
import subprocess
import numpy as np
from scipy import signal
from instruments import R, tau, times, mix, hz, out


def ramp(v):
    x = np.clip(v, 0, 1)
    return x * x * (3 - 2 * x)


def band(rng, t, lo, hi):
    b = signal.butter(2, [lo, hi], btype='bandpass', fs=R, output='sos')
    v = signal.sosfilt(b, rng.standard_normal(len(t), dtype=np.float32))
    return (v / max(.00001, np.std(v))).astype(np.float32)


def phase(t, note, cents):
    # Integrate frequency rather than moving the waveform when bending pitch.
    freq = hz(note) * np.exp2(cents / 1200)
    return (np.cumsum(freq, dtype=np.float64) * (tau / R)).astype(np.float32)


def string(rng, instrument, pitch, duration, bend):
    """Plucked silk, stopped qin, natural harmonic or a pair of struck wires."""
    qin = instrument == 'qin'
    wire = instrument == 'yangqin'
    harmonic = instrument == 'harmonic'
    short = instrument == 'pipa'
    length = duration + (.29 if short else .73 if qin else 1.21)
    t = times(length)
    # A left-hand press blooms after the attack and releases with the fingertip.
    press = ramp((t - .076) / .19) * (1 - ramp((t - duration * .67) / .29))
    wobble = np.sin(t * rng.uniform(26, 35)) * ramp((t - .16) / .24)
    cents = bend * (press + wobble * .24) + rng.uniform(-2.4, 2.4)
    p = phase(t, pitch, cents + (8 if wire else 17) * np.exp(-t * 34))
    f = hz(pitch)
    z = np.zeros_like(t)
    # Pluck position, stiffness and high-frequency damping differentiate the
    # soundboard of the long zither from the short-necked lute and dulcimer.
    point = rng.uniform(.21, .299) if qin else rng.uniform(.108, .156)
    stiffness = .000023 if qin else .000119 if wire else .000058
    loss = 1.09 if qin else 1.37 if harmonic else 1.77 if wire else 3.4
    power = 0
    for k in range(1, min(22, int(10700 / f))):
        a = np.sin(np.pi * k * point) / k ** (1.34 if qin else 1.06)
        if harmonic:
            a = 1 / k ** 2.31
        if wire:
            a *= np.exp(-k * .073)
        body = 1 + .54 * np.exp(-((f * k - 661) / 209) ** 2)
        a *= body
        power += a * a
        ph = p * (k * (1 + stiffness * k * k))
        partial = np.sin(ph + .13 * k)
        if wire:
            partial = .59 * partial + .47 * np.sin(ph * 1.0029 + .12)
        z += a * np.exp(-t * (loss + (k - 1) * (.341 if wire else .69))) * partial
    z /= max(.2, np.sqrt(power))
    z += band(rng, t, 1390 if wire else 748, 6930) * np.exp(-t * 85) * (.045 if harmonic else .141)
    if qin:
        z += .094 * np.sin(t * tau * 213) * np.exp(-t * 12)
        z += .023 * band(rng, t, 425, 1871) * np.abs(bend) / 53 * press * np.exp(-t * 2.8)
    tail = 1 - ramp((t - duration) / (length - duration))
    return z * ramp(t / (.0015 if wire else .0041)) * tail


def solo(rng, instrument, pitch, duration, slide):
    """Breath, membrane and bow vary throughout a note, with a separate release."""
    bow, flute = instrument == 'erhu', instrument == 'dizi'
    release = .114 if flute else .189 if bow else .221
    attack = min(duration * .44, .067 if flute else .131 if bow else .159)
    t = times(duration + release)
    rate = rng.uniform(29, 37) if bow else rng.uniform(25, 32)
    swell = ramp((t - .103) / (.228 if bow else .431))
    vibrato = np.sin(t * rate + .49 * np.sin(t * 5.6)) * swell
    # A note does not sustain at a fixed pressure. The irregular amplitude
    # envelope also modulates embouchure and the strength of the upper partials.
    drift = .64 * np.sin(t * 6.21 + rate) + .36 * np.sin(t * 10.19 + pitch)
    pressure = .78 + .145 * np.sin(np.pi * t / duration) + .074 * drift
    cents = (22 if bow else 9 if flute else 6) * vibrato
    cents += 4 * np.sin(t * rng.uniform(5.2, 8.1)) + rng.uniform(-2.1, 2.1) + 4.2 * drift
    cents += (100 * slide if slide else -29) * (1 - ramp(t / max(.021, attack * 1.12)))
    cents -= (8 if bow else 22) * ramp((t - duration) / release)
    ph = phase(t, pitch, cents)
    f = hz(pitch)
    z = np.zeros_like(t)
    for k in range(1, min(18, int(10900 / f))):
        if bow:
            a = (.34 + 1.051 * np.exp(-((k * f - 903) / 258) ** 2) +
                 .57 * np.exp(-((k * f - 2198) / 411) ** 2)) / k ** .94
        elif flute:
            a = (1, .321, .189, .117, .049, .037)[k-1] if k <= 6 else 0
        else:
            a = (1, .184, .11, .048, .016)[k-1] if k <= 5 else 0
        if a:
            z += a * np.sin(ph * k + .33 * k + .067 * k * np.sin(9.84 * t)) * pressure ** min(3, k)
    if bow:
        z *= 1.33 - .266 * ramp((f - 593) / 249)
    breath = band(rng, t, 1090 if bow else 701, 4435) * (.031 if bow else .046 if flute else .052)
    z += breath * (.92 + .28 * drift)
    z += band(rng, t, 2021, 7261) * .063 * np.exp(-t * 17)
    env = ramp(t / attack) * (1 - ramp((t - duration) / release))
    return z * env * (1 + vibrato * .035)


def body(rng, pitch, duration):
    """Quiet bowed fifths and an octave bass, well below the lead players."""
    t = times(duration + .48)
    level = ramp(t / min(.42, duration * .4)) * (1 - ramp((t - duration) / .48))
    z = np.zeros_like(t)
    for detune in [-2.7, 3.4]:
        ph = phase(t, pitch, detune + np.sin(t * 4.1 + detune) * 3.4)
        for k in range(1, 9):
            z += np.sin(ph * k + .54 * k * detune) / (2 * k ** 1.43)
    return z * level * (.88 + .098 * np.sin(t * 4.2 + rng.uniform(0, tau)))


def skin(rng, pitch, size=1):
    t = times(.88 * size)
    z = np.zeros_like(t)
    for k, amplitude in [(1, 1), (1.586, .43), (2.127, .32), (2.81, .174), (3.652, .106)]:
        ph = tau * (t * pitch * k - .93 * np.exp(-t * 52) / k)
        z += amplitude * np.sin(ph) * np.exp(-(4.16 + 2 * k) * t / size)
    z += .43 * band(rng, t, 97, 658) * np.exp(-t * 21 / size)
    z += .16 * band(rng, t, 974, 4240) * np.exp(-t * 52 / size)
    return z * ramp(t * 692) * ramp((.88 * size - t) / .043)


def tick(rng, pitch):
    t = times(.186)
    tone = np.sin(tau * pitch * t) + .68 * np.sin(tau * 1.73 * pitch * t)
    return (tone + .68 * band(rng, t, 1190, 3161)) * np.exp(-t * 34) * ramp(t * 900)


def shimmer(rng, duration, reverse=False):
    t = times(duration)
    z = band(rng, t, 3144, 10210) + .49 * band(rng, t, 779, 3317)
    for k in range(13):
        z += .14 * np.sin(t * tau * rng.uniform(2391, 7115))
    z *= np.exp(-t * 5.1 / duration) * ramp(t * 233) * ramp((duration - t) / .04)
    return z[::-1] if reverse else z


def bronze(rng, f, duration):
    t = times(duration)
    z = np.zeros_like(t)
    for k, width in [(1, .87), (1.008, .43), (1.814, .34), (2.654, .23),
                     (3.763, .21), (4.15, .169), (5.87, .134), (8.213, .079)]:
        ph = tau * f * k * (t + .00113 * np.exp(-t * 31.73))
        z += width * np.sin(ph + rng.uniform(-.061, .061)) * np.exp(-t * (3.8 + k * .83) / duration)
    return z * ramp(t * 282) * ramp((duration - t) / .06)


class Ensemble:
    def __init__(self, beats, bars, seed):
        self.beats = beats
        self.bars = np.asarray(bars)
        self.cue = np.cumsum([0, *bars])
        self.rng = np.random.default_rng(seed)
        self.mix = np.zeros((round(R * self.cue[-1]), 2), np.float32)
        self.send = np.zeros_like(self.mix)

    def time(self, bar, beat):
        n, unit = divmod(beat, self.beats)
        cycles, idx = divmod(bar + int(n), len(self.bars))
        return cycles * self.cue[-1] + self.cue[idx] + self.bars[idx] * unit / self.beats

    def add(self, z, bar, beat, gain, pan, room=.45, lag=0):
        when = self.time(bar, beat) + lag
        mix(self.mix, z, when, gain, pan)
        if room:
            mix(self.send, z, when, gain * room, pan * .47)

    def note(self, instrument, bar, beat, pitch, units, gain, pan=0, bend=0, lag=0):
        duration = self.time(bar, beat + units) - self.time(bar, beat)
        v = self.rng.uniform(.937, 1.057)
        if instrument in ('dizi', 'erhu', 'xiao'):
            z = solo(self.rng, instrument, pitch, duration, bend)
            room = .74
        elif instrument == 'bow':
            z = body(self.rng, pitch, duration)
            room = .56
        elif instrument == 'bell':
            z = bronze(self.rng, hz(pitch), duration)
            room = .82
        else:
            z = string(self.rng, instrument, pitch, duration, bend)
            room = .381 if instrument == 'pipa' else .612
        jitter = self.rng.uniform(-.0071, .0086)
        self.add(z, bar, beat, gain * v, pan, room, lag + jitter)

    def hall(self, decay, wet):
        t = times(decay)
        for side in (0, 1):
            impulse = band(self.rng, t, 129, 4991) * np.exp(-t * 6.06 / decay)
            impulse *= ramp((t - .024) / .047)
            impulse /= np.linalg.norm(impulse)
            for k, g in [(.039, .347), (.071, .291), (.112, .231), (.174, .114), (.311, .092)]:
                impulse[round(R * (k + .011 * side))] += g
            trail = signal.oaconvolve(self.send[:, side], impulse)
            n = len(self.mix)
            self.mix[:, side] += trail[:n] * wet
            self.mix[:len(trail) - n, side] += trail[n:] * wet


def master(name, audio, rms, rate='136k', loop=True):
    # Run the filter through a preroll from the previous cycle. Only the
    # sub-4 ms codec boundary is tapered; the musical tails wrap at full level.
    if not np.isfinite(audio).all() or np.std(audio) < .00001:
        raise ValueError('Empty or invalid score ' + name)
    prefix = min(len(audio), int(.31 * R))
    b = signal.butter(2, 33, fs=R, btype='highpass', output='sos')
    tail = audio[-prefix:] if loop else np.zeros_like(audio[:prefix])
    v = signal.sosfilt(b, np.vstack((tail, audio)), axis=0)[prefix:].astype(np.float32)
    v *= rms / max(.00001, np.sqrt(np.mean(v * v)))
    v = .94 * np.tanh(v / .94)
    n = 105 if loop else 930
    v[:89] *= ramp(np.arange(89) / 88)[:, None]
    v[-n:] *= ramp(np.arange(n)[::-1] / (n - 1))[:, None]
    dest = out / (name + '.ogg')
    temp = dest.with_suffix('.ogg.new')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-threads', '1', '-f', 'f32le',
                    '-ar', str(R), '-ac', '2', '-i', '-', '-c:a', 'libopus', '-ar', '48000',
                    '-application', 'audio', '-b:a', rate, '-f', 'ogg', str(temp)],
                   input=v.astype('<f4').tobytes(), check=True)
    temp.replace(dest)
    print(name, round(len(v)/R, 3), 'seconds, peak', round(float(abs(v).max()), 3),
          'RMS', round(float(np.std(v)), 3), dest.stat().st_size, 'bytes', flush=True)
