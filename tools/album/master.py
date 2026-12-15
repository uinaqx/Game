"""Level finite music takes and compare them to the game's eleven original cues.

All audio delivered by this script comes from score.py. Read the game encodes
only for timing, loudness and independent time-aligned spectrum checks.
"""
import argparse
import ast
import hashlib
import json
from pathlib import Path
import re
import subprocess
import numpy as np
from scipy import signal
from score import ROOT, RATE, PIECES

BOOK = ROOT/'work'/'book.js'
# Quiet courtyard and archive vs. drums, ~1 LU difference in either direction.
TARGET = (-18.6,-18.0,-17.5,-17.4,-17.3,-18.4,-18.4,-17.6,-17.5,-18.9,-17.6)
FFMPEG = ['ffmpeg', '-hide_banner', '-nostdin', '-nostats', '-filter_threads', '1', '-threads', '1']
F32 = ['-ac', '2', '-ar', str(RATE), '-f', 'f32le', '-']


def require(value, message):
    if not value:
        raise ValueError(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def inventory():
    match = re.search(r'const trackList\s*=\s*(\[.*?\n\]);', BOOK.read_text('utf-8-sig'), re.S)
    rows = ast.literal_eval(match[1])
    require(tuple(x[0] for x in rows) == PIECES, 'Unexpected game soundtrack list, review score definitions')
    return [dict(id=k, title=name.replace('\u3000',''), scene=scene, number=i+1,
                 ogg='work/' + ('sound' if k in ('estuary','pursuit','coronation') else 'orchestra') + '/' + k + '.ogg')
            for i,(k,name,scene,art) in enumerate(rows)]


def ffprobe(path):
    return json.loads(subprocess.check_output(['ffprobe', '-v', 'error', '-show_streams',
        '-show_format', '-of', 'json', str(path)]))


def weight():
    def section(f,q,shelf=False):
        k = np.tan(np.pi*f/RATE)
        a0 = 1 + k/q + k*k
        den = [1, 2*(k*k-1)/a0, (1-k/q+k*k)/a0]
        if not shelf:
            return [1,-2,1,*den]
        v = 10**(3.999843853973347/20)
        b = v**.4996667741545416
        return [(v+b*k/q+k*k)/a0, 2*(k*k-v)/a0, (v-b*k/q+k*k)/a0, *den]
    return np.array([section(1681.974450955533,.7071752369554196,True),
                     section(38.13547087602444,.5003270373238773)])


def lufs(audio):
    # ITU-R BS.1770 stereo. Use 400 ms blocks with 75% overlap and two gates.
    y = signal.sosfilt(weight(), audio, axis=0)
    hop = RATE//10
    power = (y[:len(y)//hop*hop].reshape(-1,hop*2)**2).sum(axis=1)/hop
    energy = np.convolve(power, np.ones(4)*.25, 'valid')
    gated = energy[energy>10**((-70+.691)/10)]
    keep = gated[gated>gated.mean()*.1]
    return float(-.691 + 10*np.log10(keep.mean()))


def reference(row, tape, start, nominal):
    path = ROOT / row['ogg']
    streams = ffprobe(path)['streams']
    require(len(streams) == 1 and streams[0]['codec_name']=='opus' and
            streams[0]['channels']==2, 'Unexpected original '+row['id'])
    ref = subprocess.check_output([*FFMPEG, '-loglevel', 'error', '-i', str(path), *F32])
    z = np.frombuffer(ref,dtype='<f4').reshape(-1,2)
    require(abs(len(z)-nominal)<=2,'Timing does not match game cue '+row['id'])
    # Ignore the pickup and release. Compare half-second Hann windows, one
    # per second. Smooth into bands to tolerate re-rendered detuning, noise
    # and reflections, while still rejecting a different tune.
    n = RATE//2
    seconds = range(2, nominal//RATE-2)
    def spectrum(a):
        x = np.stack([a[i*RATE:i*RATE+n].mean(axis=1) for i in seconds])
        p = np.abs(np.fft.rfft(x*np.hanning(n), axis=1)[:,:3000])
        bands = np.sqrt((p.reshape(len(x),-1,6)**2).sum(axis=2))
        return bands/np.linalg.norm(bands,axis=1,keepdims=True)
    a,b = spectrum(z),spectrum(tape[start:])
    paired = float((a*b).sum(axis=1).mean())
    baseline = float((a@b.T).mean())
    print(row['id'],'reference',len(z)/RATE,'cosines',round(paired,3),round(baseline,3),flush=True)
    require(paired>.73 and paired>baseline+.15, 'Check source match '+row['id'])
    return dict(ogg_sha256=sha(path.read_bytes()),game_rate=int(streams[0]['sample_rate']),
                game_lufs=round(lufs(z),2),game_32k_frames=len(z),
                paired_cosine=round(paired,4),all_pairs_cosine=round(baseline,4))


def level(tape, target, seed):
    # The low D is at 36.7 Hz. Trim subsonics well below that note.
    y = signal.sosfilt(signal.butter(2, 24, 'highpass', fs=RATE, output='sos'),tape,axis=0)
    y *= 10**((target-lufs(y))/20)
    # Keep both channels linked. No noise gate or wide-band compressor.
    peaks = np.max(abs(y),axis=1)
    knee, ceiling = .60, .744
    hot = peaks>knee
    r = peaks[hot]
    y[hot] *= ((knee+(ceiling-knee)*np.tanh((r-knee)/(ceiling-knee)))/r)[:,None]
    # Keep the noise floor quiet before the pickup and after the hall.
    # Dither only at final quantisation. Leave digital silence at the splice.
    rng = np.random.default_rng(seed)
    y = y*32768 + rng.random(y.shape,dtype=np.float32) - rng.random(y.shape,dtype=np.float32)
    n = round(.017*RATE)
    taper = np.sin(np.linspace(0,np.pi/2,n))**2
    y[:n] *= taper[:,None]
    y[-n:] *= taper[::-1,None]
    pcm = np.rint(y).astype('<i2')
    require(np.max(abs(pcm[:24]))==0 and np.max(abs(pcm[-24:]))==0, 'Nonzero splice')
    return pcm,round(float(hot.mean()*100),5)


def make(dest):
    folder = dest/'master'
    folder.mkdir(parents=True,exist_ok=True)
    report = []
    for row,target in zip(inventory(),TARGET,strict=True):
        name = row['id']
        with np.load(dest/'tapes'/(name+'.npz'),allow_pickle=False) as f:
            tape,nominal,offset = f['audio'],int(f['nominal']),float(f['offset'])
        require(tape.dtype==np.float32 and tape.shape[1]==2 and np.isfinite(tape).all(), 'Invalid tape')
        check = reference(row,tape,round(offset*RATE),nominal)
        pcm,hot = level(tape,target,106713+row['number'])
        print(name,'above knee',hot,'target',target,'peak',round(float(20*np.log10(np.max(abs(pcm))/32768)),3),flush=True)
        data = pcm.tobytes()
        report.append({**row,**check,'nominal_frames':nominal,'pickup_offset':offset,
                       'frames':len(pcm),'target_lufs':target,'knee_percent':hot,
                       'pcm_sha256':sha(data)})
        (folder/(name+'.pcm')).write_bytes(data)
    (dest/'masters.json').write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n','utf-8')


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('session',type=Path)
    make(p.parse_args().session)
