"""Compile the coastal cues, the drone feed and the knocks on the steel rail.
Usage: python pipeline/coast_sound.py <directory containing the source WAVs>.
Use original 48 kHz stereo recordings. Runtime only needs the resulting Oggs.
"""
import argparse
import subprocess
import wave
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parents[1]
RATE = 48000

def wave_source(path):
    with wave.open(str(path),'rb') as src:
        assert (src.getsampwidth(),src.getframerate(),src.getnchannels())==(2,RATE,2)
        return np.frombuffer(src.readframes(src.getnframes()),'<i2').reshape(-1,2).astype(float)/32768

def between(data,lo,hi):
    return data[int(lo*RATE):int(hi*RATE)].copy()

def meet(data,seconds):
    # A circular overlap keeps the opening attack without an artificial fade-in.
    n=round(seconds*RATE)
    phase=np.linspace(0,np.pi/2,n)[:,None]
    return np.concatenate((data[-n:]*np.cos(phase)+data[:n]*np.sin(phase),data[n:-n]))

def mix(audio):
    def source(name):return wave_source(audio/f'{name}.wav')
    def save(name,data,db,fx=False):
        gain=min(.826/max(.001,np.abs(data).max()),10**(db/20)/(np.mean(data**2)**.5+.000001))
        data=data*gain
        assert len(data)>128
        print(name,len(data)/RATE,round(20*np.log10(max(np.abs(data).max(),1.e-6)),2),round(10*np.log10(np.mean(data**2)+1.e-10),2))
        subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(RATE),'-ac','2','-i','pipe:0','-map_metadata','-1','-ac','2','-ar','32000' if fx else '36000','-codec:a','libvorbis','-q:a','4.3' if fx else '3.2',str(ROOT/'game'/'sound'/(name+'.ogg'))],input=np.ascontiguousarray(data,dtype='<f4').tobytes(),check=True)
    def effect(name,data,db,lead=0.001,tail=.17):
        n=max(2,round(lead*RATE))
        data[:n]*=np.linspace(0,1,n)[:,None]
        m=min(round(tail*RATE),len(data)//2)
        data[-m:]*=np.linspace(1,0,m)[:,None]
        save(name,data,db,True)
    # Reinforce the quiet two knocks by preserving the original attack and echo.
    tap=between(source('knuckle'),.625,.921)
    effect('knuckle',tap,-22.5,tail=.083)
    effect('tankshot',between(source('gun19'),.0,3.67),-21.8,lead=.00015)
    effect('siren07',between(source('siren07'),.635,4.73),-20.8,lead=.04,tail=.25)
    jets=source('overflight')
    overlay=np.zeros_like(jets[:round(1.03*RATE)])
    jets=np.concatenate((overlay,jets))
    second=round(.59*RATE)
    jets[second:]+=jets[:-second,::-1].copy()*.50
    effect('overflight',jets,-23.5,tail=.37)
    save('tracks19',meet(source('track19'),.445),-20.6)
    save('score_sweep',meet(between(source('sweep'),.0,43.89),.316),-19.3)
    save('score_advance',meet(source('advance'),.33),-18.95)
    # Twenty bars at 108 BPM. Join matching rim strokes in the quiet bed.
    save('score_seaglass',meet(between(source('seaglass'),0.,45.0),.55556),-19.35)
    # The solo call waits until the ship is pulling away.
    tide=source('last_boat')
    save('score_last_boat',meet(between(tide,14.34,57.85),.78),-18.56)
    save('score_wake_water',meet(between(tide,0.,14.32),.72),-21.28)
if __name__=='__main__':
    cmd=argparse.ArgumentParser(description=__doc__)
    cmd.add_argument('audio',type=Path)
    mix(cmd.parse_args().audio)
