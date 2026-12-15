"""Offline Mandarin production. Uses stock Kokoro v1.1 zh speakers, never a voice clone.
Run python work/studio/dub.py /path/to/kokoro-multi-lang-v1_1
"""
from pathlib import Path
import json, argparse, hashlib, subprocess, struct, tempfile
import numpy as np
from scipy import signal
import sherpa_onnx as so
root=Path(__file__).resolve().parents[1]
dest=root/'voices'
# speaker, pace, final pitch, room send, lower double, high-shelf presence
cast={
 '绡':(19,.985,1.028,.212,.029,.169),'拓':(87,.901,.892,.223,.151,.172),
 '小篆':(24,.98,1.013,.11,.015,.179),'砚':(80,.95,.929,.237,.181,.164),
 '渡鸦':(34,.975,1.016,.134,.026,.184),'潮声':(57,.851,1.015,.278,.09,.164),
 '晦':(101,.937,.934,.283,.172,.177),'凛':(68,.892,.963,.221,.119,.173),
 '归火者':(81,.936,1.01,.122,.031,.143),'弦':(13,.906,1.002,.245,.087,.142),
 '守塔人':(71,.891,.947,.197,.082,.227),'小满':(25,.969,.974,.116,.018,.173),
 '童年':(31,.992,1.109,.209,.0,.084),'铎':(62,.928,.874,.201,.196,.213),
 '缄':(46,.993,1.059,.182,.094,.19),'翎':(30,.887,.972,.21,.117,.185),
 '朔':(100,.793,.877,.332,.219,.132),'辛娘':(57,1.003,.951,.104,.0,.129),
 '申伯':(76,.881,.897,.104,.02,.133),'阿霁':(6,1.014,1.021,.13,.02,.161)
}
# Kokoro's Mandarin lexicon is a longest-match dictionary. These are its own
# phoneme symbols (including tone numbers), not extra text for the captions.
# e.g. 还没落下来 must not be tokenised as 还 / 没落, and 得 in 也得 is děi.
readings={
    '还没落':'ㄏ ㄞ 2 ㄇ ㄟ 2 ㄌ 我 4', '砣落了':'ㄊ 我 2 ㄌ 我 4 ㄌ ㄜ 5',
    '一了':'ㄧ 1 ㄌ ㄜ 5', '也得':'ㄝ 2 ㄉ ㄟ 3', '先得':'ㄒ 言 1 ㄉ ㄟ 3',
    '又得':'又 4 ㄉ ㄟ 3', '得当面':'ㄉ ㄟ 3 ㄉ ㄤ 1 ㄇ 言 4',
    '背上来':'ㄅ ㄟ 1 ㄕ ㄤ 4 ㄌ ㄞ 5', '你数':'ㄋ ㄧ 2 ㄕ ㄨ 3',
    '数清':'ㄕ ㄨ 3 ㄑ 应 1', '量一量':'ㄌ 阳 2 ㄧ 5 ㄌ 阳 2',
    '有只':'又 3 ㄓ 十 1', '半只':'ㄅ ㄢ 4 ㄓ 十 1', '这只':'ㄓ ㄜ 4 ㄓ 十 1',
    '只手':'ㄓ 十 1 ㄕ ㄡ 3', '船只管':'ㄔ 万 2 ㄓ 十 2 ㄍ 万 3',
    '空位':'ㄎ 中 4 为 4', '唱曲':'ㄔ ㄤ 4 ㄑ ㄩ 3',
    '刨子削':'ㄅ ㄠ 4 ㄗ ㄭ 5 ㄒ 要 1',
}
def script():
    for raw in (root/'chapters/voices.txt').read_text('utf-8').splitlines():
        if not raw or raw.startswith('#'):continue
        name,who,caption,text,speed=(raw.split('|')+['',''])[:5]
        key='童年' if name in ('pro3','pro5') else who
        sid,pace,*effects=cast[key]
        line=(text or caption).replace('《','').replace('》','')
        # Resolve homographs in the performance copy without altering the printed dialogue.
        for original,spoken in {
          '哥，咱们':'哥！咱们','回来还我':'回来环我',
          '长夜':'常夜','路这么长':'路这么常','长街':'常街','一行':'一航',
          '空着':'控着','墨干':'墨甘','解缆':'姐揽','系舟市':'寄舟市',
          '背在身上':'杯在身上','焚尽':'焚进','找不着':'找不招','还可以慢慢地还':'还可以慢慢地环',
          '应。':'硬。','空出':'控出','空着吧':'控着吧','折成':'哲成','账上':'帐上','抬头':'台头','摔着':'摔招','字还没干':'字还没甘','什么都背':'什么都杯','系着':'寄着',
          '长这么高':'掌这么高','草长得':'草掌得','有多重':'有多众',
          '折的吧':'哲的吧','烧尽':'烧进','把明天还给':'把明天环给'
        }.items():line=line.replace(original,spoken)
        yield name,who,caption,line,sid,float(speed or pace),effects
def take_key(rec):
    relevant=[(w,r) for w,r in readings.items() if w in rec[3]]
    payload='4'+repr(rec)+(repr(relevant) if relevant else '')
    return hashlib.sha256(payload.encode('utf-8')).hexdigest()[:16]
def engine(p,threads):
    def loc(n):return str(p/n)
    # Leave the downloaded model and its lexicon untouched.
    with tempfile.TemporaryDirectory() as tmp:
        lex=Path(tmp)/'lexicon-zh.txt'
        original=(p/'lexicon-zh.txt').read_text('utf-8').splitlines()
        words=[row for row in original if row.split(' ',1)[0] not in readings]
        words.extend(f'{w} {r}' for w,r in readings.items())
        lex.write_text('\n'.join(words)+'\n','utf-8')
        voice=so.OfflineTtsKokoroModelConfig(model=loc('model.onnx'),voices=loc('voices.bin'),tokens=loc('tokens.txt'),lexicon=str(lex),lang='zh')
        return so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(kokoro=voice,num_threads=threads),max_num_sentences=1))
def opus_frames(path,rate):
    # Ogg Opus granules count 48 kHz samples, including the encoder's pre-skip.
    data=path.read_bytes()
    start=struct.unpack_from('<H',data,data.index(b'OpusHead')+10)[0]
    end=struct.unpack_from('<Q',data,data.rindex(b'OggS')+6)[0]
    return round((end-start)*rate/48000)
def process(z,R,fx,name,frames=None):
    pitch,room,double,lift=fx
    idx=np.where(abs(z)>.004)[0]; z=z[max(0,idx[0]-int(.052*R)):idx[-1]+int(.126*R)]
    z=signal.sosfilt(signal.butter(2,62,btype='highpass',fs=R,output='sos'),z)
    z+=lift*signal.sosfilt(signal.butter(2,2350,btype='highpass',fs=R,output='sos'),z)
    # Soft-knee levelling and de-essing. Protect initial plosives and leave breaths intact.
    smooth=lambda x:np.sqrt(np.maximum(0,signal.fftconvolve(x*x,np.ones(1056)/1056,'same')))
    z=z/((smooth(z)/.082)**.71+.739)
    sib=signal.sosfilt(signal.butter(3,5600,btype='highpass',fs=R,output='sos'),z)
    z-=sib*np.clip((smooth(sib)-.017)*17,0,.46)
    sample=np.arange(len(z))
    dur=len(z)/R/pitch+.96
    if frames is not None:
        # Only adjust the room tail. Never stretch a word or trim a final sound.
        if frames/R-len(z)/R/pitch<.42:raise ValueError(f'{name}: retake exceeds the edit')
        dur=frames/R
    t=np.arange(frames or int(dur*R))/R
    def part(delay,ratio):return np.interp((t-delay)*R*pitch*ratio,sample,z,left=0,right=0)
    lead=part(.015,1)
    rng=np.random.default_rng(int(hashlib.sha256(name.encode()).hexdigest()[:8],16))
    sides=[]
    for i in range(2):
        x=lead+double*(part(.037+i*.009,.998-i*.002)+.55*part(.078+i*.012,.831))
        tap=np.arange(round(R*1.48))/R
        ir=signal.sosfilt(signal.butter(2,[125,4121],btype='bandpass',fs=R,output='sos'),rng.normal(size=len(tap)))
        ir*=np.exp(-tap*5.43)*np.clip((tap-.027)*37,0,1)
        ir/=np.linalg.norm(ir)
        for d,g in [(.036,.418),(.057,.314),(.121,.227),(.25,.147)]:ir[int(R*(d+i*.008))]+=g
        wet=signal.fftconvolve(x,ir)[:len(x)]
        sides.append(x+room*wet)
    y=np.stack(sides,axis=1)
    y*=.144/max(.001,np.std(y[:int(len(z)/pitch)]))
    y*=np.clip((dur-t)*3,0,1)[:,None]
    out=np.tanh(y*.93)*.91
    return out
def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('model',type=Path)
    parser.add_argument('--threads',type=int,default=3)
    parser.add_argument('--force',action='store_true')
    parser.add_argument('--lock-timing',action='store_true',help='Preserve existing Opus lengths when recording pickups')
    parser.add_argument('--only',nargs='+')
    args=parser.parse_args()
    dest.mkdir(exist_ok=True)
    index=dest/'cue.json'
    existing=json.loads(index.read_text('utf-8')) if index.exists() else {}
    tts=None
    for rec in script():
        name,who,cap,line,sid,pace,fx=rec
        if args.only and name not in args.only:continue
        path=dest/(name+'.ogg')
        key=take_key(rec)
        if existing.get(name,{}).get('take')==key and path.is_file() and not args.force:continue
        if tts is None:tts=engine(args.model,args.threads)
        src=tts.generate(line,sid=sid,speed=pace)
        raw=np.array(src.samples)
        assert len(raw) and np.isfinite(raw).all() and np.std(raw)>.001,name
        frames=opus_frames(path,src.sample_rate) if args.lock_timing and path.exists() else None
        out=process(raw,src.sample_rate,fx,name,frames)
        duration=round(len(out)/src.sample_rate,3)
        print(name,who,sid,duration,cap,flush=True)
        pickup=path.with_suffix('.ogg.new')
        subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(src.sample_rate),'-ac','2','-i','-','-c:a','libopus','-b:a','72k','-application','audio','-f','ogg',str(pickup)],input=out.astype('<f4').tobytes(),check=True)
        if frames is not None:assert opus_frames(pickup,src.sample_rate)==frames,name
        pickup.replace(path)
        existing[name]={'take':key,'sid':sid,'duration':duration}
        tmp=index.with_suffix('.new');tmp.write_text(json.dumps(existing,indent=1,sort_keys=True)+'\n','utf-8');tmp.replace(index)
if __name__=='__main__':main()
