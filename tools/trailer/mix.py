"""Mix and encode the 24 fps teaser from shoot.cjs. Uses in-game voices and studio sounds only."""
from pathlib import Path
from functools import lru_cache
from subprocess import run, PIPE
import argparse, json
import numpy as np
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import resample_poly
from fractions import Fraction

ROOT=Path(__file__).resolve().parents[2]
RATE=48000
LENGTH=60
FPS=24
COUNT=RATE*LENGTH
SHOTS=FPS*LENGTH
ap=argparse.ArgumentParser()
ap.add_argument('captures', type=Path)
ap.add_argument('--audio-only',action='store_true')
ap.add_argument('--output',type=Path,default=ROOT/'outputs'/'AshenMoon-Teaser.mp4')
args=ap.parse_args()
data=json.loads((args.captures/'sound.json').read_text())
wave=args.captures/'sound.wav'
n=np.arange(COUNT,dtype=np.float32)/RATE
voices=np.zeros((COUNT,2),np.float32)
music=np.zeros_like(voices); fx=np.zeros_like(voices)
duck=np.ones(COUNT,np.float32)

@lru_cache(maxsize=45)
def read(file):
    src=run(['ffmpeg','-v','error','-i',str(file),'-ar',str(RATE),'-ac','2','-f','f32le','-'],stdout=PIPE,check=True)
    return np.frombuffer(src.stdout,'<f4').reshape((-1,2)).copy()

def add(layer,name,time,gain=1,pan=0,pace=1,trim=0,duration=None,fade_in=.004,fade_out=.037,reverse=False):
    group='voices' if layer is voices else 'orchestra'
    z=read(ROOT/'work'/group/(name+'.ogg'))
    # The Foley artist stores several individually gated gestures per file.
    # Cut the chosen take before varispeed so a single step never replays a whole bank.
    banks={'ink_stepWood':(.36,4),'ink_stepStone':(.36,4),'ink_silk':(.42,4),'ink_jade':(.72,3),
           'ink_impact':(.56,3),'ink_gust':(2.86,2),'ink_wings':(.92,2)}
    if name in banks:
        length,k=banks[name]
        take=int(time*17.735)%k
        z=z[round(take*length*RATE):round((take+1)*length*RATE)]
    if reverse:z=z[::-1]
    if pace!=1:
        s=Fraction(1/pace).limit_denominator(42);z=resample_poly(z,s.numerator,s.denominator,axis=0)
    start=round(RATE*time)
    if start>=COUNT:return
    cut=round(RATE*trim)
    end=min(len(z),cut+COUNT-start,cut+round((duration or LENGTH)*RATE))
    amp=np.sqrt(np.array([1-pan,1+pan],np.float32))*gain
    t=np.arange(end-cut,dtype=np.float32)/RATE
    span=(end-cut)/RATE
    fade=np.clip(np.minimum(t/max(.0001,fade_in),(span-t)/max(.0001,fade_out)),0,1)
    layer[start:start+len(fade)] += z[cut:end]*amp*fade[:,None]
    return span

for when,tag in data['lines']:
    duration=add(voices,tag,when,gain=1.38,pan=-.036 if tag in ('pro3','whale3') else .021)
    ramp=np.clip(np.minimum((n-when+.271)/.291,(when+duration+.281-n)/.74),0,1)
    duck=np.minimum(duck,1-.562*ramp)
# The five-note call starts alone. Break into the percussion on the change to the combat montage.
add(music,'letters',0,.914,duration=25.87,fade_in=1.124,fade_out=2.57)
add(music,'tempest',23.534,1.081,trim=17.6,duration=21.19,fade_in=1.67,fade_out=1.81)
add(music,'sunward',42.728,.973,trim=15.7,duration=17.27,fade_in=1.64,fade_out=1.84)
music*=duck[:,None]
add(fx,'breeze',.01,.56,fade_in=.7,fade_out=1.4)
add(fx,'ink_gust',7.07,.746,pan=.4,pace=.92)
add(fx,'ink_bell',10.89,.622,pan=-.127,pace=.811)
add(fx,'ink_wings',14.48,.465,pan=.232)
add(fx,'ink_foam',16.5,.573,fade_in=.657,fade_out=.93,duration=5.16)
add(fx,'rainfall',19.02,.657,fade_in=.62,duration=7.28,fade_out=2.5)
add(fx,'ink_paper',21.8,.316,pan=.29)
add(fx,'ink_gust',26.73,.526,pace=1.04,pan=.281)
add(fx,'ink_jade',26.91,.244,pan=-.15)
add(fx,'ink_gust',34.47,.298,pan=.413)
add(fx,'ink_wings',35.02,.436,pan=-.24)
add(fx,'ink_crush',41.617,1.061,pan=.085,pace=.727)
add(fx,'ink_impact',41.693,.94,pan=.023)
add(fx,'ink_bell',43.128,.563,pan=.18,pace=.674)
add(fx,'ink_eaves',48.12,.312,fade_in=.571,fade_out=1.46,duration=6.52)
add(fx,'ink_gust',52.28,.56,pan=.24,reverse=True,duration=1.54)
add(fx,'ink_bell',53.68,.789,pace=1.067,pan=-.17)
add(fx,'ink_stamp',54.31,.849)
add(fx,'breeze',53.56,.427,fade_in=.916,fade_out=1.58)
timings={
 'parryCue':('cue',.474,1),'parry':('parry',1.16,.97),'guard':('block',.365,.98),
 'block':('block',.631,.921),'dash':('swing',.579,1.09),'swing':('swing',.75,.953),
 'crush':('crush',1.031,.951),'hit':('hit',.713,1.078),'break':('weave',.894,.91),
 'spark':('spark',.611,1),'surging':('surge',.887,1),'launch':('surge',.784,1.325),
 'slam':('crush',1.11,.917),'shot':('shot',.972,1),'boom':('crush',.61,.687),
 'beast':('beast',.632,1.1),'enemySwing':('swing',.62,.765),'ascent':('ascent',1.029,.983),
 'shower':('shower',1.194,1),'roll':('swing',.731,.79),'damage':('hit',.738,.764)
}
prior=-1;alts=1;last={}
for time,event in data['fx']:
    if event=='step':
        alts*=-1
        add(fx,'ink_stepWood' if time>50 else 'ink_stepStone',time,.311,.13*alts,1.034+.02*alts)
        if time-prior>.43:add(fx,'ink_silk',time,.214,-.117*alts,.931);prior=time
    if event not in timings or time-last.get(event,-4)<.067:continue
    if event=='parryCue' and time>42:continue
    key,gain,pace=timings[event]
    last[event]=time
    add(fx,'ink_'+key,time,gain,pan=.18*np.sin(time*5.363),pace=pace)
    if event in ('break','parry'):add(fx,'ink_impact',time+.026,.448,.18*np.sin(time*2.316),.832)

# A linked look-ahead peak envelope keeps the panorama intact, including the quiet voice at the end.
raw=fx*.79+music*.839+voices
assert np.isfinite(raw).all()
raw*=np.clip((LENGTH-.19-n)/1.364,0,1)[:,None]
peak=maximum_filter1d(np.max(np.abs(raw),axis=1),int(.052*RATE),mode='nearest')
gain=uniform_filter1d(np.minimum(1.264,.859/(peak+.000003)),int(.024*RATE))
mix=np.tanh(raw*gain[:,None]*1.212)*.842
for name,z in [('voice',voices),('music',music),('effects',fx),('master',mix)]:
    print(name,'dBFS',round(20*np.log10(np.std(z)),2),'peak',round(np.max(abs(z)),3))
run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(RATE),'-ac','2','-i','-','-c:a','pcm_s24le',str(wave)],input=mix.astype('<f4').tobytes(),check=True)
if args.audio_only:raise SystemExit()
missing=[i for i in range(SHOTS) if not (args.captures/('%05d.jpg'%i)).exists()]
if missing:raise ValueError('Missing captured frames, starting at '+str(missing[0]))
args.output.parent.mkdir(exist_ok=True,parents=True)
run(['ffmpeg','-hide_banner','-nostdin','-v','warning','-y','-framerate',str(FPS),'-i',str(args.captures/'%05d.jpg'),'-i',str(wave),
     '-frames:v',str(SHOTS),'-c:v','libx264','-preset','slow','-crf','16','-threads','3',
     '-vf','scale=in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p',
     '-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-movflags','+faststart',
     '-metadata','title=烬月 · 墨海绘卷  /  万家灯火','-metadata','comment=游戏内场景与战斗演示，部分镜头隐藏界面',
     '-c:a','aac','-b:a','224k','-ar',str(RATE),str(args.output)],check=True)
