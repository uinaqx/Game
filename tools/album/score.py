"""Render finite album takes straight from this game's scores, before any codec.

Only the musical functions and notation are selected.  Foley calls, sample
readers, legacy dialogue, writers and all runtime audio assets are outside the
signal path.  The game sources themselves are never rewritten.
"""
import ast
from pathlib import Path
import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
STUDIO = ROOT / 'work' / 'studio'
RATE = 32000
LEAD, TAIL = 3, 12
PIECES = ('estuary', 'harbor', 'pursuit', 'tempest', 'coronation', 'letters',
          'subsea', 'undertow', 'cloudpost', 'quietcourt', 'sunward')


def notation(path, names, namespace=None):
    """Evaluate named definitions/values from trusted, versioned score sources.

    Several old generators write their .ogg on import.  Never import those
    modules verbatim, and make no subprocess or output path available here.
    """
    target = dict(np=np, signal=signal, R=RATE, tau=np.pi * 2, pi=np.pi)
    if namespace:
        target.update(namespace)
    nodes = ast.parse(path.read_text('utf-8-sig'), path).body
    selected = []
    for n in nodes:
        if isinstance(n, (ast.FunctionDef, ast.ClassDef)) and n.name in names:
            selected.append(n)
        if isinstance(n, ast.Assign) and all(isinstance(t, ast.Name) and t.id in names for t in n.targets):
            selected.append(n)
    exec(compile(ast.Module(body=selected, type_ignores=[]), path, 'exec'), target)
    missing = set(names) - set(target)
    if missing:
        raise ValueError(f'Unexpected score format, missing {missing} in {path}')
    return target


def instruments():
    return notation(STUDIO/'instruments.py',
                    'rng times hz noise echo mix pluck wind bell drum'.split())


class Tape:
    """Room for a real pickup and decay in place of a game loop's modulo bus."""
    def __init__(self, emit):
        self.emit = emit
        self.reset()

    def reset(self):
        self.active = None
        self.first = None
        self.last = None
        self.delays = None

    def cue(self, frames):
        if self.active is not None:
            if self.nominal != frames:
                raise ValueError('Two scores are sharing a bus')
            return
        self.nominal = frames
        self.active = np.zeros((frames + (LEAD + TAIL)*RATE, 2), dtype=np.float32)
        self.first = len(self.active)
        self.last = 0

    def put(self, z, start, gain, pan=0):
        i = LEAD*RATE + round(start*RATE)
        end = i + len(z)
        if i < 0 or end > len(self.active) - 3*RATE:
            raise ValueError('Phrase extends past the tape')
        self.first = min(i, self.first)
        self.last = max(end, self.last)
        self.active[i:end] += z[:, None] * (np.sqrt([1-pan, 1+pan])*gain)

    def mix(self, w, z, time, v, pan=0, loop=True):
        self.cue(len(w))
        self.put(z, time, v, pan)

    def close(self, name, y):
        # Preserve pickups and let the last reflection fall into silence.
        start = max(0, self.first - round(.061*RATE))
        y = y[start:].copy()
        active = np.flatnonzero(np.max(abs(y), axis=1) > np.max(abs(y)) * 7.5e-5)
        end = min(len(y), active[-1] + round(.37 * RATE))
        y = y[:end]
        if name not in PIECES or not np.isfinite(y).all() or len(y) < self.nominal - .5*RATE:
            raise ValueError(f'Incomplete print for {name}')
        self.emit(name, y.astype(np.float32), self.nominal, (LEAD*RATE-start)/RATE)
        self.reset()


def render_early(emit):
    """The three oldest, orchestral scores use a local note writer.

    Keep their original motif and rhythm functions. Replace only the recording
    bus. The original legacy voice generator is deliberately never executed.
    """
    path = ROOT/'work'/'score.py'
    ns = notation(path, ['T', 'noise', 'room', 'rng'])
    nodes = ast.parse(path.read_text('utf-8-sig'), path).body
    track = next(n for n in nodes if isinstance(n, ast.FunctionDef) and n.name == 'track')
    # Discard the circular local writer and the terminal lossy game encode.
    if not ast.unparse(track.body[-1]).startswith('save(key, room('):
        raise ValueError('Inspect changed legacy score writer before using it')
    instructions = [x for x in track.body[:-1] if getattr(x, 'name', '') != 'mix']
    # Capture the score's own note and drum functions to voice the final cadence.
    instructions.extend(ast.parse('return note, drum').body)
    track.body = instructions
    main = next(n for n in nodes if isinstance(n, ast.If) and '__main__' in ast.unparse(n.test))
    notation_rows = [x for x in main.body if isinstance(x, ast.Assign)]
    invocations = [x.value for x in main.body if isinstance(x, ast.Expr) and
                   isinstance(x.value, ast.Call) and isinstance(x.value.func, ast.Name) and x.value.func.id == 'track']
    code = ast.Module(body=[track, *notation_rows], type_ignores=[])
    exec(compile(code, path, 'exec'), ns)
    tape = Tape(emit)
    for call in invocations:
        key, tempo, harmony, melody, intensity = [eval(compile(ast.Expression(arg), path, 'eval'), ns)
                                                  for arg in call.args]
        if key not in ('estuary', 'pursuit', 'coronation'):
            raise ValueError('Unexpected suite ' + key)
        beat = 60/tempo
        tape.cue(round(len(harmony)*4*beat*RATE))
        ns['mix'] = lambda x, b, g, pan=0: tape.put(x, b*beat, g, pan)
        note, drum = ns['track'](key, tempo, harmony, melody, intensity)
        # Both chase cues loop from dominant to tonic. Complete that return,
        # instead of leaving their last quaver hanging on the dominant.
        if key in ('pursuit', 'coronation'):
            at = 4*len(harmony)
            drum(at, 1.34 if intensity == 1 else 1.57)
            note('bass', 26, at, 3.5, .48)
            note('cello', 38, at, 3.8, .43, -.22)
            for k, (n, pan) in enumerate(zip([50, 57, 65], [-.61,.47,.34])):
                note('viola', n, at+.06*k, 3.45-.06*k, .146, pan)
                note('choir', n, at+.1*k, 3.54-.05*k, .12, -pan)
            note('horn', 50, at, 2.77, .39, .09)
        y = ns['room'](tape.active, .61 if intensity else .517, loop=False)
        tape.close(key, y)


def render_middle(emit, deep=False):
    """The harbour and submerged-archive orchestrations share one palette."""
    ins = instruments()
    tape = Tape(emit)
    def write(name, w, volume=.114, room=.23, loop=False, rate='112k'):
        if name not in ('harbor', 'letters', 'tempest', 'sunward', 'subsea', 'undertow'):
            raise ValueError('Unexpected part ' + name)
        if tape.delays:
            # The underwater echo uses circular rolls. Silence on both ends
            # of the tape exceeds all three delays combined.
            tape.delays(tape.active)
        if name in ('tempest','undertow','sunward'):
            # The last off-beat of a drum cycle leads into this single held
            # sonority, made with that cue's existing drum and lead timbres.
            t = tape.nominal/RATE
            loud = name == 'tempest'
            tape.put(ins['drum'](43 if deep else 48), t, .74 if loud else .55, .07)
            tape.put(ins['pluck'](ins['hz'](38), 2.23), t+.024, .36, -.23)
            tape.put(ins['pluck'](ins['hz'](57), 1.83), t+.068, .16, .22)
            if deep:
                tape.put(ns['bowl'](38, 3.76), t, .38, .14)
                tape.put(ns['glass'](74, 3.84), t+.042, .195, -.37)
            else:
                for pitch,delay,v,pan in [(38,0,.24,-.21),(45,.066,.151,.42),(50,.092,.176,-.41)]:
                    tape.put(ins['wind'](ins['hz'](pitch), 2.72, True),t+delay,v,pan)
                tape.put(ins['bell'](ins['hz'](62),4.87),t+.014,.126,.26)
        y = ins['echo'](tape.active, room, loop=False)
        tape.close(name, y)
    ins.update(write=write, mix=tape.mix)
    if deep:
        ns = notation(STUDIO/'under_score.py',
                      'glass bowl reverseBell echoPrint shallow deep'.split(), ins)
        echoes = ns['echoPrint']
        ns['echoPrint'] = lambda w: setattr(tape,'delays',echoes)
        ns['shallow']()
        ns['deep']()
    else:
        path = STUDIO/'soundtrack.py'
        ns = notation(path, 'score ori chords song'.split(), ins)
        for x in ast.parse(path.read_text('utf-8-sig'), path).body:
            if (isinstance(x,ast.Expr) and isinstance(x.value,ast.Call) and
                isinstance(x.value.func,ast.Name) and x.value.func.id == 'score'):
                exec(compile(ast.Module(body=[x],type_ignores=[]),path,'exec'), ns)


def render_chamber(emit):
    ins = instruments()
    chamber = notation(STUDIO/'chamber.py',
            'ramp band phase string solo body skin tick shimmer bronze Ensemble'.split(),ins)
    tape = Tape(emit)
    class LongTake(chamber['Ensemble']):
        def __init__(self, beats, bars, seed):
            super().__init__(beats,bars,seed)
            tape.cue(len(self.mix))
            self.mix=tape.active
            self.send=np.zeros_like(self.mix)
        def add(self,z,bar,beat,gain,pan,room=.45,lag=0):
            i=LEAD*RATE+round(RATE*(self.time(bar,beat)+lag))
            tape.first=min(tape.first,i)
            tape.last=max(tape.last,i+len(z))
            if i<0 or tape.last+4*RATE>len(self.mix):
                raise ValueError('Chamber tape is too short')
            super().add(z,bar,beat,gain,pan,room,lag+LEAD)
        def hall(self,decay,wet):
            if self.beats==6:
                # The airborne coda comes home from D to the G open fifth.
                self.note('qin',64,0,43,9.21,.29,-.19,6)
                self.note('harmonic',64,.061,62,8.27,.156,.36)
                self.note('bell',64,.114,67,11.04,.069,-.23)
            super().hall(decay,wet)
    def master(name,audio,rms,rate='136k',loop=True):
        if name not in ('cloudpost','quietcourt'):
            raise ValueError(name)
        tape.close(name,audio)
    chamber.update(Ensemble=LongTake,master=master)
    for name,labels in [('cloudpost','CALL FIRST SECOND GLIDE SPLIT ASCENT LAND VOICING HARMONY'),
                        ('quietcourt','QIN FLUTE')]:
        cue=notation(STUDIO/(name+'.py'), labels.split()+['score'], chamber)
        cue['score']()


def synthesize(dest):
    dest.mkdir(parents=True,exist_ok=True)
    seen=set()
    def emit(name,y,frames,offset):
        if name in seen: raise ValueError('Duplicate movement '+name)
        if np.max(abs(y[:128]))>.00005 or np.max(abs(y[-128:]))>.001:
            raise ValueError('Inadequate silence at a tape boundary: '+name)
        print(name, 'score',round(frames/RATE,4), 'lead',round(offset,4),
              'tape',round(len(y)/RATE,4),'crest',round(float(20*np.log10(np.max(abs(y))/np.std(y))),2),flush=True)
        np.savez(dest/(name+'.npz'),audio=y,nominal=frames,offset=offset)
        seen.add(name)
    render_early(emit)
    render_middle(emit)
    render_middle(emit,True)
    render_chamber(emit)
    if seen != set(PIECES): raise ValueError('Missing cue')


if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('tapes',type=Path)
    synthesize(p.parse_args().tapes)
