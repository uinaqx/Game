"""Edit four original Sound foley reels for the real-time shooter mix.

Use the private Sound WAVs reports, space, hardware and strikes as sources.
Every sound in this bank is a cut or mix of those four recordings. No DAW
or voice library is needed for running the game or making a Toy build.
"""
import argparse, functools, json, math, os, subprocess
from pathlib import Path
import numpy as np
from scipy.io import wavfile
from scipy import signal
ROOT=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('takes',type=Path)
p.add_argument('--out',type=Path,default=ROOT/'game'/'sound')
p.add_argument('--review',type=Path)
args=p.parse_args()
args.out.mkdir(parents=True,exist_ok=True)
SR=36000
@functools.lru_cache(maxsize=5)
def source(title):
    rate,x=wavfile.read(args.takes/(title+'.wav'))
    x=x.astype(float)/32768
    if x.ndim==1:x=np.repeat(x[:,None],2,1)
    return signal.resample_poly(x,SR,rate,axis=0)
def fade(x,fadein=.001,fadeout=.04):
    x=x.copy()
    for dt,v in [(fadein,x),(fadeout,x[::-1])]:
        n=min(len(v)//2,round(SR*dt))
        if n:v[:n]*=np.sin(np.linspace(0,math.pi/2,n))[:,None]**2
    return x
def cut(t,at,dur,speed=1.,lo=60.,hi=15600.,fadein=.001,fall=.03):
    x=source(t)[round(at*SR):round((at+dur)*SR)]
    if speed!=1.:x=signal.resample(x,round(len(x)/speed),axis=0)
    x=signal.sosfilt(signal.butter(2,(lo,hi),btype='bandpass',fs=SR,output='sos'),x,axis=0)
    x=fade(x,fadein,fall)
    return x/np.max(np.abs(x))
def pan(x,bias=0.,offset=0.):
    v=x.copy()
    v[:,0]*=math.sqrt(1.-bias)
    v[:,1]*=math.sqrt(1.+bias)
    i=0 if bias>0. else 1
    delta=round(offset*SR)
    if delta:v[delta:,i]=v[:-delta,i].copy(); v[:delta,i]=0.
    return v
def mix(*items):
    out=np.zeros((max(len(x)+round(dt*SR) for x,g,dt in items),2))
    for x,g,dt in items:
        off=round(dt*SR)
        out[off:off+len(x)]+=x*g
    return out

bank={}
def encode(name,x,power=1.35,level=.818,stereo=False):
    x=fade(x,.00055,min(.068,len(x)/SR*.2))
    x=np.tanh(power*x/(1.e-6+abs(x).max()))
    if not stereo:x=x.mean(axis=1)
    x*=level/max(.001,abs(x).max())
    # Fixed serial number. Strip recorder metadata and private paths.
    dest=args.out/(name+'.ogg')
    cmd=['ffmpeg','-nostdin','-v','error','-f','f32le','-ar',str(SR),'-ac','2' if stereo else '1','-i','-',
         '-map_metadata','-1','-c:a','libvorbis','-q:a','5','-fflags','+bitexact','-flags:a','+bitexact','-serial_offset','0',
         '-f','ogg','-']
    dest.write_bytes(subprocess.check_output(cmd,input=x.astype('<f4').tobytes()))
    raw=subprocess.check_output(['ffmpeg','-nostdin','-v','error','-i',str(dest),'-f','f32le','-ac','2','-ar',str(SR),'-'])
    x=np.frombuffer(raw,dtype='<f4').reshape(-1,2).astype(float)
    assert np.max(abs(x))<1.025 and np.mean(x**2)>.000001, name
    bank[name]=x
    print('%16s %.3fs  %5.1f peak dB %5.1f dB RMS  %s B'%(name,len(x)/SR,20*np.log10(abs(x).max()),10*np.log10(np.mean(x**2)),dest.stat().st_size))

def report_family():
    # Tight, centre channel dry shot. The low octave is actual room pressure
    # from the heavy interior take with the early decay steepened. Offset the
    # following mechanism so the initial crack remains crisp on a phone.
    for gun,at in [('sidearm',[.2915,2.891,5.591]),('carbine',[8.228,10.960,13.600])]:
        for i,onset in enumerate(at):
            long=gun=='carbine'
            snap=cut('reports',onset,.26,[.988,1.012,1.003][i]*(1.07 if long else .893),95,14900)
            body=cut('space',[.123,8.595,12.596][i],.58,1.32 if long else 1.048,56,478 if long else 322)
            body*=np.exp(-np.arange(len(body))[:,None]/SR/(.051 if long else .063))
            weight=cut('strikes',10.681 if long else 5.443,.155,.945 if long else .832,98,1250)
            mechanism=cut('hardware',13.753 if long else 13.01,.141,1.09 if long else .94,590,11570)
            ring=cut('hardware',5.544+i*.001,.171,1.21 if long else .92,960,12600)
            v=mix((snap,.93,0.),(weight,.28 if long else .414,.004),
                  (body,.52 if long else .735,.0018),(mechanism,.138,.024 if long else .045),
                  (ring,.081,.055 if long else .082))
            encode(gun+str(i+1),v,1.62 if long else 1.53,stereo=False)
    # Two independent acoustic beds. Use a real early reflection and leave
    # quiet after each one so overlapping gunfire has room to breathe.
    hangar=cut('space',8.645,2.22,1.53,99,5500,.017,.33)
    snap=cut('space',5.396,1.09,1.04,120,8750,.003,.143)
    echo=cut('space',4.725,.509,1.068,240,10500,.004,.117)
    interior=mix((pan(hangar,-.16,.0021),1.,0.),(pan(snap,.38,.0011),.51,.028),
                 (pan(echo,-.36,.0037),.21,.115))
    exterior=mix((pan(snap,-.31,.0032),.61,.037),(pan(echo,.36,.0018),.42,.112),
                 (pan(cut('space',.257,1.623,1.29,96,2200,.005,.25),.07,.0067),.42,.036))
    encode('concourse',interior,1.12,.69,True)
    encode('seawall',exterior,1.12,.64,True)

def detail():
    def part(at,span,speed=1.,low=135,high=14000):
        return cut('hardware',at,span,speed,low,high)
    def impact(at,duration,speed=1.,low=90.,high=12600.):
        return cut('strikes',at,duration,speed,low,high)
    dry=part(13.011,.143,.93)
    click=part(14.561,.169,.86)
    shift=part(5.381,.305,.921)
    snap=part(6.35,.298,.96)
    lock=part(7.782,.158,1.093,86,7300)
    screw=part(10.227,.295,1.32,131,12000)
    encode('unseat',mix((shift,.79,.0),(dry,.6,.055),(lock,.305,.004)),1.57)
    encode('insert',mix((snap,.41,.013),(lock,.89,.0),(click,.75,.034)),1.4)
    encode('closebolt',mix((screw,.66,.003),(click,.94,.004),(dry,.76,.071)),1.74)
    encode('latchback',mix((click,.87,.0),(part(6.531,.126,1.2),.63,.029)),1.75)
    encode('holdgun',mix((part(7.78,.145,.75,85,2010),.61,.0),(part(5.38,.28,.85,214,6190),.45,.033)),1.33)
    encode('case1',mix((part(.141,.253,.86,604),.79,.0),(part(.604,.323,1.27),.24,.067)),1.95)
    encode('case2',mix((part(2.781,.237,.9,741),.84,.0),(part(3.32,.411,1.09),.31,.083)),1.79)
    encode('bounce',mix((part(3.46,.348,.96),.76,0.),(part(.7,.441,1.18),.387,.031)),1.39)
    encode('clay',mix((impact(5.442,.193,.96),.72,0.),(impact(8.169,.515,.83,156,5670),.46,.036)),1.64)
    encode('hardplate',mix((impact(10.681,.349,1.02),.77,0.),(impact(13.61,.483,.64,835,8270),.42,.011)),1.73)
    encode('softplate',mix((impact(10.681,.343,.829,172,5270),.59,0.),(lock,.59,.012)),1.84)
    encode('perforate',mix((impact(13.610,.55,1.22,1410),.61,.0),(impact(8.13,.431,1.33,818),.6,.022)),1.37)
    encode('breakglass',mix((impact(8.132,.61,1.02),.76,0.),(impact(13.61,.906,.76),.43,.032)),1.23)
    encode('rail',mix((impact(2.680,.536,1.0),.79,0.),(impact(5.441,.247,.748),.54,.03)),1.4)
    encode('toll',mix((impact(13.609,.689,.95),.607,.003),(dry,.67,.0),(part(.701,.183,1.348),.336,.077)),1.5)
    encode('emptyclip',mix((part(.142,.231,.736),.37,.01),(click,1.,.0)),1.25)
    for side,offset in [('l',-.61),('r',.61),('c',.0)]:
        distant=mix((cut('space',5.401,.91,1.12,97,8204),.88,.0),
                    (cut('reports',8.229,.25,1.008,160,4340),.89,.0017),
                    (cut('space',.124,.44,1.39,71,614),.215,0.))
        encode('inbound_'+side,pan(distant,offset,.00039 if offset else 0.),1.3,.736,True)
        if offset:
            near=mix((pan(impact(.146,.598,1.29,258,10241),offset,.00035),.68,.0),
                     (pan(impact(2.753,.63,1.139,338,11940),-offset,.00028),.386,.03))
            encode('passing_'+side,near,1.194,.617,True)

report_family()
detail()
print(len(bank),'new SFX',sum((args.out/(k+'.ogg')).stat().st_size for k in bank),'bytes')
if args.review:
    args.review.mkdir(exist_ok=True,parents=True)
    out=[]
    for key,v in bank.items():
        out.append(v)
        out.append(np.zeros((SR//6,2)))
    wavfile.write(args.review/'all-edits.wav',SR,(np.vstack(out)*32767.).astype('<i2'))
