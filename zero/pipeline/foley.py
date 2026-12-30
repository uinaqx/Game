"""Edit the modern props, action, vehicle and arcade Sound takes.

Run with private WAV directory and an output directory (default game/sound).
The three retained cues are never read or created by this editor. Interactive
edits use the original recorded transient or a physical blend of several.
"""
from pathlib import Path
import argparse, functools, subprocess
import numpy as np
from scipy.io import wavfile
from scipy import signal
from release import ROOT

sr=32000
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('directory',type=Path)
p.add_argument('--out',type=Path,default=ROOT/'game'/'sound')
a=p.parse_args()
a.out.mkdir(exist_ok=True,parents=True)
@functools.lru_cache(maxsize=12)
def take(name):
    hz,x=wavfile.read(a.directory/(name+'.wav'))
    return signal.resample_poly(x.mean(axis=1)/32768.,sr,hz)
def fade(x,attack=.002,release=.025):
    x=x.copy()
    for dt,step in ((attack,1),(release,-1)):
        n=min(round(dt*sr),len(x)//2)
        if n:x[::step][:n]*=np.sin(np.linspace(0,np.pi/2,n))**2
    return x
def part(src,at,end,speed=1.,low=56,high=14300,edge=.025):
    x=take(src)[round(at*sr):round(end*sr)]
    if speed!=1.:x=signal.resample(x,round(len(x)/speed))
    x=signal.sosfilt(signal.butter(2,(low,high),fs=sr,btype='bandpass',output='sos'),x)
    x=fade(x,release=edge)
    return x/max(np.max(np.abs(x)),1e-7)
def mix(*pieces):
    offsets=[round(s*sr) for x,g,s in pieces]
    out=np.zeros(max(offset+len(x) for offset,(x,_,_) in zip(offsets,pieces)))
    for offset,(x,g,s) in zip(offsets,pieces):out[offset:offset+len(x)]+=x*g
    return out
def tone(x,pace=1.):return fade(signal.resample(x,round(len(x)/pace)))
def rms(x):return np.sqrt(np.mean(np.square(x)))
def edit(name,sound,strength=1.,release=.035):
    assert name not in ('parry','charge','red') and name not in assets
    x=sound-np.mean(sound)
    # Limit an individual effect even before the 12-channel runtime mixer.
    x=fade(np.tanh(x*min(1.57/max(abs(x)),.238/rms(x)))*.858*strength,release=release)
    assert max(abs(x))<.91 and rms(x)>.003
    out=a.out/(name+'.ogg')
    cmd=['ffmpeg','-nostdin','-hide_banner','-loglevel','error','-y','-f','f32le','-ac','1','-ar',str(sr),'-i','pipe:0','-map_metadata','-1','-threads','1','-c:a','libvorbis','-q:a','4.5',str(out)]
    subprocess.run(cmd,input=x.astype('<f4').tobytes(),check=True)
    print(name,'%.3fs rms %.3f peak %.3f'%(len(x)/sr,rms(x),max(abs(x))))
    assets.append(name)

assets=[]
# Material pairs. The blade or cloth crosses the listener first, then the
# impact cue is separately dispatched by the combat contact window.
nylon=part('dash',.202,.706,1.02,103)
arc=part('dash',2.011,2.367,1.,90)
sweep=part('dash',4.131,4.53,.89,65)
wide=part('dash',6.382,6.914,.8,91)
back=part('dash',8.852,9.511,.96,109)
palm=part('plates',.108,.442,.94,36)
hard=part('plates',2.318,2.629,.94,580)
torso=part('plates',4.297,4.69,1.11,32)
score=part('plates',6.149,6.458,1.04,220)
plate=part('plates',8.389,9.493,1.06,50)
snap=part('service',4.547,4.978,1.03,254)
latch=part('service',8.391,8.843,1.,96)
tab=part('service',.547,1.212,1.03,291)
hinge=part('service',2.464,2.817,1.,158)
buckle=part('service',6.755,7.02,.91,276)
high=part('meter',.127,.397,.91,440,6200)
keys=part('meter',2.041,3.398,1.,331,5200,.152)
ack=part('meter',5.846,6.678,.78,420,8000,.114)
reject=part('meter',8.019,8.452,.91,149,8700)
relay=part('meter',4.641,5.29,1.04,115)
tink=part('pigeon2',8.645,8.989,1.06,480)
flap=part('pigeon2',.303,1.452,1.43,78)
air=part('pigeon2',2.423,3.354,1.07,115)
buffet=part('pigeon2',4.329,5.33,1.,85)
chime=part('pigeon2',6.246,7.798,.97,440,11900,.09)
rattle=part('portlift',8.521,9.546,1.15,198,9350)
close=part('portlift',10.497,11.01,.87,120,9500)

edit('light',mix((arc,1.,0),(tone(nylon,1.24),.36,.016),(score,.22,.073)))
edit('heavy',mix((sweep,1.,0),(tone(wide,.91),.68,0),(tone(torso,.76),.33,.143),(tone(snap,.84),.14,.095)))
edit('cut',mix((score,1.,.01),(tone(torso,1.36),.48,.026),(tone(nylon,.95),.6,0)))
edit('hit',mix((palm,.96,0),(hard,.5,.004),(tone(buckle,.83),.19,.046)))
edit('hurt',mix((torso,1.,0),(tone(score,.88),.48,0),(back,.44,.005),(tone(buckle,.83),.12,.04)))
edit('guard',mix((tone(latch,.72),.96,0),(tone(hard,.88),.59,.011),(tone(tink,.57),.21,.034),(palm,.53,.026)))
edit('dodge',mix((tone(back,1.22),.65,0),(tone(nylon,.992),.7,.0),(tone(flap,1.27),.18,.013)))
edit('special',mix((tone(sweep,.79),.91,0),(tone(nylon,.7),.37,.11),(tone(buckle,.73),.25,.081),(tone(wide,.84),.7,.141),(tone(keys,.827),.13,.074)),.94)
edit('ultimate',mix((tone(keys,.5),.18,.006),(tone(snap,.86),.42,0),(tone(plate,.67),.86,.082),(tone(sweep,.61),.82,.077),(tone(wide,.68),.52,.263),(tone(back,.71),.71,.434),(tone(ack,.42),.11,.13)),1.)
edit('heal',mix((tab,.78,0),(tone(keys,1.23),.4,.097),(tone(air,.83),.12,.01)),.8)
edit('warn',mix((tone(high,.73),.85,.0),(tone(tink,.66),.62,.0),(tone(snap,1.05),.63,.0)),.87)
edit('perfect',mix((tone(ack,1.13),.52,.023),(tone(chime,.84),.25,0),(tone(flap,1.46),.39,.015),(tone(nylon,1.36),.71,0)),.84)
edit('fail',mix((tone(plate,.82),.94,.0),(tone(reject,.74),.54,.049),(tone(buffet,.69),.42,.09),(tone(keys,.37),.18,.034)),.89)
edit('card',mix((hinge,.86,.005),(tone(nylon,.85),.33,.0),(tone(tink,1.14),.34,.045)))
edit('switch',mix((tone(snap,.97),.71,0),(tone(relay,1.82),.38,.0)))
edit('win',mix((ack,.31,.052),(tone(keys,1.04),.45,0),(tone(snap,1.26),.46,0),(tone(chime,.79),.24,.026)),.93)
# Lift and service panel.
edit('brake',mix((part('portlift',4.204,4.815,.94,124),.77,.026),(tone(air,1.45),.32,0),(tone(latch,.68),.32,.043)),.98,.114)
edit('cable',mix((fade(part('portlift',.162,4.05,1.03,131,6000,.44),.092,.61),.78,0),(close,.63,.0),(rattle,.12,.166)),.88,.175)
edit('can',mix((tone(latch,.74),.67,0),(tone(rattle,.77),.38,0),(tone(close,1.17),.27,.073)))
edit('winch',mix((fade(part('portlift',5.21,8.39,1.35,138,7300,.28),.031,.4),.41,.0),(tone(close,.76),.59,0),(tone(buckle,.67),.33,.048)),.9)
edit('glass',mix((tink,.91,0),(tone(hard,1.2),.38,0),(tone(chime,1.17),.13,.044)),.86)
# Water and enclosed motor. The horn ends naturally well before the spray.
engine=fade(part('river',.072,4.224,1.,48,11100),.035,.44)
t=np.arange(len(engine))/sr
q=np.interp(t,[0.,.39,1.32,3.61,4.16],[.86,1.,.92,.805,.79])
v=np.cumsum(q)
engine=np.interp(v,np.arange(len(engine)),engine)
edit('motor',engine,.91,.62)
edit('horn',part('river',4.464,5.995,1.31,163,4780,.095),.73,.089)
edit('splash',mix((part('river',9.077,10.726,1.06,72),1.,0),(part('river',7.104,7.793,1.16,247,14900,.15),.33,.073)),1.,.23)
edit('wind',mix((tone(air,.79),1.,0),(tone(buffet,1.21),.48,.146)),.92,.125)
# Optional side game.
edit('bell',tone(chime,.855),.91)
edit('chime',mix((tone(keys,1.4),.57,0),(tone(chime,1.11),.18,.013)),.74)
edit('mail',mix((tone(buffet,1.52),.54,.0),(tone(hinge,.86),.47,.13),(tone(buckle,.94),.48,.193)),.86)
edit('wing',mix((flap,.74,.0),(tone(flap,1.36),.64,.15),(tone(air,1.98),.29,.013)),.81)
assert len(set(assets))==29
# Private audition of the files as decoded by the player.
checks=[]
for key in assets:
    raw=subprocess.check_output(['ffmpeg','-nostdin','-loglevel','error','-i',str(a.out/(key+'.ogg')),'-ar',str(sr),'-ac','1','-f','f32le','pipe:1'])
    track=np.frombuffer(raw,'<f4')
    assert np.max(np.abs(track))<1.07,(key,np.max(np.abs(track)))
    checks.extend([track,np.zeros(7560)])
wavfile.write(a.directory/'props-edit.wav',sr,np.int16(np.clip(np.concatenate(checks),-.999,.999)*32767))
