"""Rebuild the private album from project sources into a fresh scratch directory."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def run(session,game,rate,core):
    session=session.resolve()
    if session.exists() and any(session.iterdir()):
        raise ValueError('Choose a fresh directory for intermediate renders')
    session.mkdir(exist_ok=True,parents=True)
    if hasattr(os,'nice'):
        os.nice(8)
    if core is not None:
        os.sched_setaffinity(0,{core})
    env=dict(os.environ, OPENBLAS_NUM_THREADS='1', MKL_NUM_THREADS='1', OMP_NUM_THREADS='1',
             PYTHONDONTWRITEBYTECODE='1', PLAY_RATE=str(rate), WIDTH='800', HEIGHT='450', DETAIL='2',
             PLATE_SIZE='2160', CAPTURES=str(session), LIVE='0')
    def step(*args):
        print('>',*args,flush=True)
        subprocess.run(list(map(str,args)),check=True,cwd=ROOT,env=env)
    py=sys.executable
    step(py,HERE/'score.py',session/'tapes')
    step(py,HERE/'master.py',session)
    if game is None:
        game=session/'game.html'
        step(py,'work/build.py','--original-only','--output',game)
    env['HTML']=str(game.resolve())
    step('node','tests/run.cjs',HERE/'plate.cjs')
    step('node',HERE/'cover.cjs',session)
    step(py,HERE/'edition.py',session,'encode','verify','layout')
    step('node',HERE/'listen.cjs',session)
    step(py,HERE/'edition.py',session,'package')
    step(py,HERE/'proof.py',session)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('session',type=Path,help='New scratch directory, outside the source tree')
    p.add_argument('--game',type=Path,help='Optional existing game HTML to render the cover')
    p.add_argument('--rate',type=int,choices=(0,1,2,4),default=4,
                   help='Chromium audition rate. 0 seeks to each tail for a quick smoke check')
    if hasattr(os,'sched_setaffinity'):
        p.add_argument('--core',type=int,help='Optional Linux CPU affinity for a shared render host')
    x=p.parse_args()
    run(x.session,x.game,x.rate,getattr(x,'core',None))
