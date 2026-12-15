from zipfile import ZipFile, ZIP_DEFLATED
from pathlib import Path
import hashlib,sys,subprocess,tempfile
root=Path(__file__).resolve().parent.parent
w=root/'work'
source=['lighting.js','bench.cjs','rays.cjs','mask.py','crest.py','myth.py','prepare_myth.py','export_myth.py','Skywhale.blend','myth.gz','eastern.py','inksea.js','print.css','route.cjs','cover.cjs','inspect.cjs','clearance.py','atelier.py','ruins.py','mantle.js','clash.cjs','aegis.cjs','cloth.cjs','runclip.js','capture.py','bake.cjs','run-pose.json','preview.py','RunCycle.blend','locomotion.cjs','motiontrace.cjs','analyse.py','Bestiary.blend','beasts.gz','beasts.py','fauna.js','hunt.js','stride.js','stress.cjs','hunt.cjs','tuning.cjs','frames.cjs','AshMoon.blend','Kingdom.blend','scene.bin.gz','kingdom.gz','layout.json','forge.py','kingdom.py','export_scene.py','export_kingdom.py','build.py','package.py','ui.html','main.js','game.js','audio.js','anim.js','engine.js','realm.js','arts.js','squad.js','tempest.js','tempest.cjs','score.py','lines.json','voices.ps1','test.cjs','combat.cjs','qa.cjs','parry.cjs','cancel.cjs','roll.cjs','journey.cjs','ui.cjs','film.cjs','README.txt']
target=root/'outputs'/'烬月-墨海绘卷-完整工程.zip'
game=root/'outputs'/'烬月.html'
with ZipFile(target,'w',ZIP_DEFLATED,compresslevel=6) as z:
    for name in ['09.asf','run01.amc']:z.write(root/'motion'/name,'motion/'+name)
    z.write(w/'README.txt','游玩与工程说明.txt')
    for name in source:z.write(w/name,'work/'+name)
    for s in sorted((w/'sound').iterdir()):
        if s.suffix in ('.wav','.ogg') or (s.suffix=='.mp3' and s.name.startswith('fx_')):z.write(s,'work/sound/'+s.name)
    z.write(game,'outputs/烬月.html')
with tempfile.TemporaryDirectory(dir=w) as temp:
    loc=Path(temp)
    with ZipFile(target,'r') as z:
        assert z.testzip() is None
        z.extractall(loc)
    subprocess.run([sys.executable,str(loc/'work'/'build.py')],check=True)
    assert game.read_bytes()==(loc/'outputs'/'烬月.html').read_bytes()
    print('Rebuild OK',hashlib.sha256(game.read_bytes()).hexdigest())
print(target,target.stat().st_size)

