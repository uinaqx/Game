"""Reproducible Chromium regression suites. Use --html to test an immutable alternate build."""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import time

ROOT=Path(__file__).resolve().parents[1]
SUITES={
    'smoke':['ship','navigation','focus','preferences','systems','refraction','work/ui'],
    'controls':['pointer-lock','pointer-recovery','flow','compass','first-fight','onboarding','first-route','pad-travel','pad-input','device-labels'],
    'world':['story','continuity','ledger','footpaths','work/journey','sea','maps','map-air','book','cuts','keepsakes','citizens','fieldguide','honors'],
    'combat':['meter','impact','balance','modifiers','styles','kata','recovery','flourish','guardians','work/roll','work/parry','work/aegis','work/cancel','work/tempest','work/combat','work/stress'],
    'modes':['voyage','tides','passage','work/hunt','eclipse','eclipse-route','courier','courier-camera'],
    'sound':['audio','audio-ui','audio-air','audio-score','audio-levels','subtitles','work/tuning'],
    'display':['render-range','artstyle','layout','comfort','courier-layout','kata-layout','eclipse-layout','sightline','scene-cost','linework','fieldguide-output','work/locomotion','work/cloth','light','weather','photography','depth','work/qa','work/rays'],
}
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('group',nargs='*',help=', '.join(SUITES)+', all, or one test name')
    parser.add_argument('--html',type=Path,default=ROOT/'outputs'/'烬月.html')
    parser.add_argument('--logs',type=Path,default=ROOT/'outputs'/'tests'/'verify')
    parser.add_argument('--clean-audio',action='store_true',help='Use only on an --original-only build')
    parser.add_argument('--strict-ui',action='store_true')
    args=parser.parse_args()
    html=args.html.resolve()
    if not html.is_file():parser.error('Build the game first with python work/build.py')
    logs=args.logs.resolve()
    logs.mkdir(parents=True,exist_ok=True)
    names=[]
    for group in args.group or ['smoke']:
        for item in (list(SUITES) if group=='all' else [group]):
            for name in SUITES.get(item,[item]):
                if name not in names:names.append(name)
    hash0=hashlib.sha256(html.read_bytes()).hexdigest()
    summary=logs/'report.txt'
    summary.write_text('HTML SHA256 '+hash0+'\n',encoding='utf8')
    print('Testing',html,len(names),'files',flush=True)
    bad=[]
    for item in names:
        script=ROOT/((item if item.startswith('work/') else 'tests/'+item)+'.cjs')
        if not script.is_file():parser.error('Unknown test '+item)
        width,height=560,315
        if item in ['work/aegis','work/cancel','work/tuning','work/tempest']:width,height=916,515
        if item=='work/rays':width,height=372,240
        if item in ['flow','first-fight','compass','artstyle','layout','preferences','refraction','courier-layout','citizens','navigation','eclipse',
                    'focus','systems','onboarding','first-route','pad-travel','pad-input','device-labels','balance','recovery',
                    'map-air','ledger','flourish','honors','sightline','subtitles','continuity','eclipse-layout']:
            width,height=960,540
        if item in ['fieldguide','fieldguide-output']:width,height=800,450
        if item=='linework':width,height=1152,648
        name=item.replace('/','-')
        start=time.monotonic()
        log=logs/(name+'.log')
        env=dict(os.environ,HTML=str(html),WIDTH=str(width),HEIGHT=str(height),DETAIL='1' if item=='linework' else '0',
                 STRICT_UI='1' if args.strict_ui else '0',LEGACY_FX='0' if args.clean_audio else '1',
                 CAPTURES=str(logs/'pictures'/name))
        if item=='scene-cost':env.setdefault('SCENE_PIXELS','1')
        with log.open('wb') as out:
            result=subprocess.run(['node','tests/run.cjs',str(script)],cwd=ROOT,env=env,stdout=out,stderr=subprocess.STDOUT)
        elapsed=round(time.monotonic()-start,2)
        line=f'{"FAIL" if result.returncode else "PASS"}  {item}  {elapsed}s'
        print(line,flush=True)
        with summary.open('a',encoding='utf8') as f:f.write(line+'\n')
        if result.returncode:
            bad.append(item)
            print(log.read_text(encoding='utf8',errors='replace')[-900:],flush=True)
    if hashlib.sha256(html.read_bytes()).hexdigest()!=hash0:raise RuntimeError('HTML changed during tests')
    if bad:
        print('Failed:',', '.join(bad))
        return 1
    print(len(names),'passed',summary)
    return 0
if __name__=='__main__':sys.exit(main())
