"""Prepare the original Sound recordings as stereo looping cues offline.
Run `python pipeline/score.py private_wav_folder`. Shipped Ogg files are the
masters used by Godot. No private recording is needed to rebuild the game.
"""
from pathlib import Path
import argparse
import subprocess
import numpy as np
from scipy import signal as dsp
from scipy.io import wavfile

DEST=Path(__file__).resolve().parents[1]/'game'/'sound'
# Tempo, number of beats in one cycle, entry, overlap, desired loudness
# (in dB RMS) and low cut. Choose related passages in the source. A short
# correlation search locks the seam to the actual performance, not a clock.
TRACKS={
 'forge':(144,72,.48,1.53,-18.4,29),
 'rotor':(132,72,1.48,1.75,-18.4,31),
 'riser':(82,48,.53,1.9,-20.7,36),
 'sightline':(155,80,2.03,1.66,-18.4,28),
 'closing':(126,88,.56,1.85,-18.65,31),
 'breakwater':(108,56,2.52,1.63,-18.48,31),
 'hoist':(142,72,.55,1.31,-18.67,33),
 'conduit':(130,72,.49,1.81,-18.64,29),
 'warden':(120,72,.42,1.48,-18.6,33),
 'veil':(80,48,.16,1.5,-20.0,33),
 'breach':(144,88,.16,1.2,-18.45,29),
 'pressure':(138,80,.23,1.25,-18.3,34),
 'tide':(80,40,8.76,2.34,-21.4,40),
 'stride':(152,88,1.3,1.51,-18.8,27),
 'channel':(120,80,1.88,1.82,-19.4,27),
 'glass':(88,56,.28,2.5,-21.1,33),
 'guns':(140,88,.21,1.55,-18.3,26),
 'duel':(136,88,.11,1.58,-18.35,31),
 'cipher':(100,56,.07,1.78,-20.9,35),
 'home':(74,44,.066,1.83,-21.65,36),
 'vault':(64,40,.12,2.72,-21.,29),
 'ward':(75,52,.24,2.46,-20.3,29),
 'quarry':(112,72,.23,1.74,-18.6,33),
 'pursuit':(160,96,.38,1.67,-18.64,32),
}
def loop(path, key, detail):
 sr,x=wavfile.read(path/(key+'.wav'))
 if x.ndim==1:x=np.stack([x,x],axis=-1)
 assert sr==48000 and x.shape[1]==2
 bpm,beats,seek,fade,rms,low=detail
 x=x.astype(np.float64)/32768.
 x=dsp.sosfilt(dsp.butter(2,low,btype='highpass',output='sos',fs=sr),x,axis=0)
 ramp=int(sr*fade)
 span=round(beats*60*sr/bpm)
 # Select a potentially very quiet join. Preserve the score's dynamics
 # instead of maximizing correlation in loud hits at the cost of a click.
 step=round(sr*.117)
 mono=np.mean(x,axis=1)
 guard=round(sr*(.215 if key=='vault' else .033))
 best=-100
 for j in range(round(sr*seek),min(len(x)-span-ramp-guard,round(sr*(seek+1.36))),step):
  a=mono[j:j+ramp]
  b=mono[j+span-guard:j+span+guard+ramp]
  cc=dsp.correlate(b,a,mode='valid',method='fft')
  en=np.cumsum(b*b);en=np.r_[0,en]
  power=en[ramp:]-en[:-ramp];en=np.sum(a*a)
  score=cc/np.maximum(1e-12,np.sqrt(en*power))
  loc=np.argmax(score)
  signal=float(score[loc])-.2*abs(np.log((power[loc]+1e-9)/(en+1e-9)))
  if signal>best:
   best=signal; start=j; duration=span+loc-guard
 assert best>-100, key
 t=np.linspace(0.,1.,ramp)[:,None]
 t=t*t*(3.-2.*t)
 old=x[start+duration:start+duration+ramp]
 new=x[start:start+ramp]
 corr=np.clip(float(np.sum(old*new))/np.sqrt(np.sum(old*old)*np.sum(new*new)+1e-15),-.25,1.)
 cross=(old*(1.-t)+new*t)/np.sqrt(1.-2.*(1.-corr)*t*(1.-t))
 data=np.vstack((x[start+ramp:start+duration],cross))
 # Rotate the loop so the first full musical pulse is heard immediately.
 phase=round(60*sr/bpm)
 rotate=phase-(start+ramp)%phase
 data=np.roll(data,-rotate,axis=0)
 data*=min(10**(rms/20)/np.sqrt(np.mean(data**2)),.948/np.max(np.abs(data)))
 # Resample after the edit; circular padding preserves the endpoint.
 pad=1200
 data=dsp.resample_poly(np.vstack([data[-pad:],data,data[:pad]]),2,3,axis=0)[800:-800]
 if len(data)%4:data=data[:len(data)-len(data)%4]
 # Cut at a joint minimum in derivative and short-time energy. No mute
 # or synthetic pad is needed to bridge a pair of repeated cycles.
 h=1600
 shoulder=data[:2*h]
 slope=np.diff(shoulder,axis=0)
 loss=np.sum(slope*slope,axis=1)+.003*np.sum(shoulder[1:]**2,axis=1)
 index=4*(1+np.argmin(loss[3::4]))
 data=np.roll(data,-index,axis=0)
 target=DEST/('score_'+key+'.ogg')
 master=path/('loop_'+key+'.wav')
 wavfile.write(master,32000,np.int16(np.clip(np.rint(data*32767),-32767,32767)))
 subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(master),'-c:a','libvorbis','-q:a','2.0','-map_metadata','-1',str(target)],check=True)
 print('%10s %7.3fs  %6.2f dB   jump %7.5f   %s bytes'%(key,len(data)/32000,20*np.log10(np.sqrt(np.mean(data**2))),np.max(abs(data[0]-data[-1])),target.stat().st_size),flush=True)

if __name__=='__main__':
 p=argparse.ArgumentParser()
 p.add_argument('external',type=Path)
 p.add_argument('keys',nargs='*')
 args=p.parse_args()
 for key in args.keys or TRACKS:
  loop(args.external,key,TRACKS[key])
