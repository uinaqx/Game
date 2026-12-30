"""Trim and equalize the four new Sound prop sessions for the infiltration kit.
Pass the private directory containing hush, presswall, haul and net stereo WAVs.
Existing dialogue, music, parry and warning samples do not participate in this edit.
"""
import argparse
from functools import lru_cache
from pathlib import Path
import subprocess
import numpy as np
from scipy.io import wavfile
from scipy import signal

SR = 32000
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("directory", type=Path)
parser.add_argument("--out", type=Path, default=Path(__file__).resolve().parents[1]/"game"/"sound")
args=parser.parse_args()
args.out.mkdir(exist_ok=True,parents=True)

@lru_cache
def source(name):
    rate, audio=wavfile.read(args.directory/(name+".wav"))
    return signal.resample_poly(audio.mean(axis=1)/32768., SR, rate)

def cut(name, tape, start, end, lo, hi, gain=.83, attack=.002, release=.043):
    x=source(tape)[round(SR*start):round(SR*end)]
    y=signal.sosfilt(signal.butter(2, (lo,hi), btype="bandpass", fs=SR,output="sos"),x)
    for fade, step in ((attack,1),(release,-1)):
        n=min(round(fade*SR), len(y)//2)
        y[::step][:n]*=np.sin(np.linspace(0,np.pi*.5,n))**2
    y*=gain/max(.00001,np.max(abs(y)))
    subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","1",
                    "-i","pipe:0","-map_metadata","-1","-c:a","libvorbis","-q:a","5",str(args.out/(name+".ogg"))],
                   input=y.astype("<f4").tobytes(), check=True)

cut("muffled","hush",2.943,3.27,72,14400,.91,.001)
cut("net_up","net",2.414,2.76,520,6900,.58)
cut("net_reply","net",3.316,3.61,420,6700,.64)
cut("presswall","presswall",.22,.79,65,11000)
cut("haul_grip","haul",.403,1.259,85,11700)
cut("haul_slide","haul",2.117,3.055,98,12500,.75,.018,.105)
cut("haul_lay","haul",5.319,6.156,58,12800,.77,.006,.085)
