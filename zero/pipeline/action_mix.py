"""Offline editorial pass for 1.5. Inputs are the five original Sound tracks,
the deckA take and the approved 1.4 score masters (the latter already mixed).
Original masters stay private. The export pipeline uses finished game/sound/.
"""
from pathlib import Path
import argparse
import subprocess as sp
import numpy as np
from scipy.io import wavfile
from scipy import signal
import score

FIGHTS = {'duel': ('redline',156,80,.19,1.51,-17.75,32),
          'pressure': ('vigil',148,88,.21,1.32,-17.85,34),
          'warden': ('impact',164,96,.08,1.64,-17.85,32),
          'riser': ('davit',160,80,.26,1.52,-18.45,35)}
BLENDS = {'forge':.38,'rotor':.40,'breakwater':.31,'sightline':.31,'closing':.40,
          'hoist':.37,'breach':.37,'conduit':.42,'guns':.30}

def wave(path):
    rate,x=wavfile.read(path)
    assert rate==48000 and x.shape[1]==2
    return x.astype(np.float64)/32768.

def read(path):
    raw=sp.check_output(['ffmpeg','-nostdin','-v','error','-i',str(path),'-ar','32000','-ac','2','-f','f32le','pipe:1'])
    return np.frombuffer(raw,'<f4').reshape(-1,2).astype(np.float64)

def store(path,x,loudness= -17.8,quality=2.0):
    x=x*10**(loudness/20.)/(np.mean(x*x)**.5)
    # Tame the very loudest transients only. Leave attack and drum contrast.
    x=np.sign(x)*np.where(np.abs(x)>.76,.76+.15*np.tanh((np.abs(x)-.76)/.15),np.abs(x))
    sp.run(['ffmpeg','-nostdin','-v','error','-y','-f','f32le','-ar','32000','-ac','2','-i','pipe:0',
            '-c:a','libvorbis','-q:a',str(quality),'-map_metadata','-1',str(path)],input=x.astype('<f4').tobytes(),check=True)
    y=read(path)
    print(path.name,len(y)/32000,'rms %.2f dB'% (20*np.log10(np.mean(y*y)**.5)),'peak %.3f'%abs(y).max(),
          'seam %.5f'%abs(y[0]-y[-1]).max())

def belt(take,out):
    # 44 real, successive reports; warp between the measured transients
    # instead of retriggering a single loud attack over and over.
    raw=wave(take/'deckA.wav')
    x=signal.sosfilt(signal.butter(2,41,'highpass',fs=48000,output='sos'),raw,axis=0)
    z=np.abs(signal.stft(x.mean(1),48000,nperseg=960,noverlap=864)[2])
    flux=np.maximum(np.diff(z),0).sum(0)
    hits=signal.find_peaks(flux,distance=21,prominence=.2*flux.max())[0]*96
    assert len(hits)>=56
    frames=3008 # .094 seconds
    anchors=hits[7:53]
    count=44*frames
    pad=384
    sample=np.arange(count+2*pad)-pad
    where=np.interp(sample,np.arange(-1,45)*frames+512,anchors)
    loop=np.column_stack([np.interp(where,np.arange(len(x)),chan) for chan in x.T])
    t=.5-.5*np.cos(np.linspace(0,np.pi,2*pad)[:,None])
    join=(1.-t)*loop[count:]+t*loop[:2*pad]
    loop=np.concatenate((join[pad:],loop[2*pad:count],join[:pad]))
    loop=np.roll(loop,-218,axis=0)
    # The real end of the last report contains the receiver clack. Omit
    # the attack itself, otherwise releasing the trigger adds a round.
    start=hits[-1]+round(.043*48000)
    tail=signal.resample_poly(x[start:start+26400],2,3,axis=0)
    tail[:196]*=np.linspace(0,1,196)[:,None]
    tail[-2304:]*=np.linspace(1,0,2304)[:,None]
    store(out/'deckshot.ogg',loop,-16.75,5.)
    store(out/'deckstop.ogg',tail,-24.7,3.)

def beats(path,source,out):
    # The master is trimmed on the bar. Refit a four-bar snare ostinato
    # to each original groove and infer the downbeat from its bass attacks.
    raw=wave(path/'drumrush.wav')
    x=signal.sosfilt(signal.butter(2,82,'highpass',fs=48000,output='sos'),raw,axis=0)
    size=320000
    drum=x[80000:80000+size].copy()
    amt=3000
    ramp=.5-.5*np.cos(np.linspace(0.,np.pi,amt)[:,None])
    drum[:amt]=drum[:amt]*ramp+x[80000+size:80000+size+amt]*(1.-ramp)
    for name,ratio in BLENDS.items():
        old=read(source/('score_'+name+'.ogg'))
        n=len(old)
        pulses=score.TRACKS[name][1]
        length=round(n*16/pulses)
        stem=signal.resample(drum,length,axis=0)
        segment=np.tile(stem,(pulses//16+1,1))[:n].copy()
        # All arrangements end at a whole four-bar or two-bar boundary.
        if pulses%16:
            t=np.linspace(0.,1.,2000)[:,None]
            segment[:2000]=segment[:2000]*t+stem[length//2:length//2+2000]*(1.-t)
        def attacks(buf):
            env=signal.sosfilt(signal.butter(3,128,fs=32000,output='sos'),buf.mean(1))
            env=np.mean(np.abs(env[:n//160*160].reshape(-1,160)),axis=1)
            return np.maximum(.0,np.diff(env)-.0001)
        cc=signal.correlate(attacks(old),attacks(segment),mode='same',method='fft')
        mid=len(cc)//2
        search=round(n/(pulses*160)*.51)
        lag=np.argmax(cc[mid-search:mid+search])-search
        segment=np.roll(segment,int(160*lag),axis=0)
        scale=(np.mean(old**2)/np.mean(segment**2))**.5
        # The first and final pulse meet at the original loop seam.
        mixed=old+ratio*segment*scale
        valley=np.abs(np.diff(mixed[:720],axis=0)).sum(1)+.08*np.abs(mixed[:719]).sum(1)
        index=np.argmin(valley[3::4])*4+4
        mixed=np.roll(mixed,-index,axis=0)
        store(out/('score_'+name+'.ogg'),mixed)

def main():
    p=argparse.ArgumentParser()
    p.add_argument('takes',type=Path)
    p.add_argument('originals',type=Path)
    p.add_argument('output',type=Path)
    a=p.parse_args()
    a.output.mkdir(exist_ok=True,parents=True)
    score.DEST=a.output
    belt(a.takes,a.output)
    for key,(take,*spec) in FIGHTS.items():
        score.loop(a.takes,take,spec)
        (a.output/f'score_{take}.ogg').replace(a.output/f'score_{key}.ogg')
    beats(a.takes,a.originals,a.output)

if __name__=='__main__':main()
