"""Portable Godot project including the prebuilt template and two Blender files.
From zero/: python pipeline/source_package.py [--out DIRECTORY] [--check DIR]
"""
import argparse
from pathlib import Path
import hashlib
import stat
import subprocess
import sys
import zipfile
from release import ROOT, OUT, MTIME, PAGE, ASSETS, THE_ZIP

FILES = {
    'game': {'.import','.ogg','.uid','.gd','.res','.gdshader','.gdshaderinc','.png','.json','.otf','.svg','.godot','.cfg','.tscn','.webp','.scn','.ttf'},
    'pipeline': {'.csv','.py','.gd','.md','.blend','.html','.asf','.amc','.nsi','.ico'},
    'web': {'.js','.html','.svg','.css','.txt'},
    'tests': {'.gd','.py','.cjs'},
}
DOCS = ('.gitignore','README.md','B站发布说明.md','制作与校验.md','剧情核对.md')
NAME = '零点二秒-Godot工程.zip'

def inventory():
    files = {}
    for name,ext in FILES.items():
        for f in sorted((ROOT/name).rglob('*')):
            rel=f.relative_to(ROOT)
            if any(k.startswith('.') or k in ('__pycache__','node_modules') for k in rel.parts):continue
            if f.is_symlink():raise ValueError(f'Unexpected link {rel}')
            if not f.is_file() or (f.suffix not in ext and str(rel)!='pipeline/post8-web.zip'):continue
            if f.name in ('export_credentials.cfg','editor_settings.cfg') or f.suffix=='.cfg' and f.name!='export_presets.cfg':continue
            if f.name=='post8-web.zip' and zipfile.ZipFile(f).testzip() is not None:raise RuntimeError('Broken template')
            files[rel.as_posix()]=f
    for name in DOCS:
        f=ROOT/name
        if not f.is_file():raise FileNotFoundError(name)
        files[name]=f
    essential={'game/main.tscn','game/export_presets.cfg','game/project.godot','game/story/route.json',
               'game/voice/index.json','pipeline/post8-web.zip','pipeline/operator_cast.blend','pipeline/cab_studio.blend',
               'tests/check.py','pipeline/release.py','web/notices.txt',
               'pipeline/blocks.py','pipeline/face.py','pipeline/face_hair.py','pipeline/operator_bake.py',
               'pipeline/windows/build.py','pipeline/windows/app.ico','pipeline/windows/setup.nsi',
               'game/shots/vault_print.webp','game/cast/face.gdshader',
               'pipeline/route_card.html','pipeline/route_card.py','pipeline/survey.gd','tests/line.gd','tests/card.cjs',
               'tests/roof_tracks.gd','tests/roof_browser.cjs','tests/web.cjs',
               'pipeline/motion/09.asf','pipeline/motion/run01.amc','pipeline/motion/capture.py',
               'game/cast/op_run.gd','game/cast/op_stride.gd','game/combat/sim_ballistics.gd',
               'game/voice/articulation.json','pipeline/articulation.py','game/combat/soundscape.gd',
               'game/combat/range_sim.gd','game/combat/range_light.png','pipeline/shot_sound.py',
               'game/world/inspection.png','game/combat/inspection_graph.res','pipeline/inspection_graph.gd',
               'game/world/surveillance.gd','game/combat/infiltration.gd','pipeline/score.py','pipeline/yard_reel.gd',
               'tests/sneak_check.gd','tests/score_check.gd','tests/infiltration_driver.gd',
               'game/combat/wall_cover.gd','game/combat/patrol_net.gd','game/combat/haul.gd','game/combat/bunker_routes.gd',
               'game/world/link_walk.gd','game/world/link_works.gd','game/world/link_weather.gd','game/world/link_runner.gd',
               'game/world/link_works.gdshader','game/world/threshold.gd','game/combat/impact_deflect.gd',
               'tests/lockdown.gd','tests/doorway.gd','tests/deflect.gd','pipeline/recording_list.py','pipeline/配音台本.csv',
               'pipeline/fortress_sound.py','game/world/lockport_water.gdshader',
               'pipeline/lockdown_reel.gd','pipeline/link_gallery.gd','tests/script_check.py',
               'pipeline/post_sound_web.py','tests/web_audio.cjs','game/story/line_motion.gd',
               'game/cast/quiet_attachment.gd','game/cast/drag_motion.gd','pipeline/hush_foley.py','pipeline/bunker_reel.gd',
               'game/sound/muffled.ogg','game/sound/net_up.ogg','game/sound/net_reply.ogg','game/sound/presswall.ogg',
               'game/sound/haul_grip.ogg','game/sound/haul_lay.ogg','game/sound/haul_slide.ogg',
               'tests/bunker_input.gd','tests/bunker_paths.gd','tests/bunker_campaign.gd','tests/fieldcraft.gd',
               'tests/zone_cache.gd','tests/trigger.gd','tests/range_tape.gd','tests/cover.gd'}
    essential.update({
        'game/ui/combat_meters.gd', 'game/world/travel_weapon.gd', 'game/world/boarding.gd', 'game/world/branch_line.gd',
        'game/world/cross_dry.gd', 'game/world/cross_skiff.gd', 'game/world/cross_rail.gd', 'game/world/cross_terminal.gd',
        'game/world/passage_clinic.gd', 'game/world/passage_decks.gd', 'game/world/shaft_atrium_roof.gd',
        'game/combat/specialists.gd', 'game/crossing/gondola_gallery.gd', 'game/crossing/gondola_ambush.gd',
        'game/crossing/gondola_rig.gd', 'game/crossing/gondola_panel.gd', 'game/sound/deckshot.ogg','game/sound/deckstop.ogg',
        'tests/promenade.gd', 'tests/gondola_input.gd', 'tests/cage_hud.gd', 'tests/continuity.gd', 'tests/belt_feed.gd',
        'tests/campaign_keys.gd', 'tests/cab_arms.gd', 'tests/people_check.gd', 'tests/perch_recovery.gd',
        'pipeline/action_mix.py','pipeline/field_sheet.py','pipeline/小队通话.csv',
        'pipeline/field_sound.py','pipeline/front_cards.gd','game/front/field_script.json',
        'game/combat/arsenal.gd','game/front/field_sky.gdshader','game/front/field_surface.gdshader',
        'game/front/field_ink.gdshader','game/front/field_weather.gdshader',
        'game/world/travel_surface.gd','game/world/passage_build.gd','tests/walk_stream.gd',
        'tests/team_circuit.gd','tests/team_residency.gd','pipeline/field_keyart.gd'
    })
    sites = ('runway','span','market','freight','garden','radar','pilotage','foreshore','whitecap')
    essential.update(f'game/front/{i}.gd' for i in sites + (
        'operation','board','routes','radio','field_scene','field_light','field_weather','split','split_hud',
        'partner','wingman','opposition','smokes','smoke_view','sortie','escort','joint_action','mate_kit',
        'command_hud','coach_rescue','span_rescue','garden_aid','mate_fire'))
    essential.update(f'game/front/cards/{i}.webp' for i in sites)
    essential.update(f'game/front/routes_{i}.res' for i in range(14,23))
    essential.update(f'game/front/{i}.gd' for i in (
        'coast','coast_hud','coast_view','foreshore_props','foreshore_kit','foreshore_coast',
        'intercept','intercept_view','road_aid','road_aid_view','platoon','platoon_march','platoon_fire','platoon_kit','platoon_view',
        'warfront','warfront_units','whitecap_ferry','motor_armor','motor_fabric','motor_pool','motor_coach'))
    essential.update(f'game/crossing/overwatch{i}.gd' for i in ('','_map','_port','_hud'))
    essential.update({'game/crossing/overwatch_ink.gdshader','game/story/coast_lines.json',
                      'game/front/coast_channels.json','game/shots/relay.gd','game/shots/relay_cage.gd',
                      'pipeline/coast_sound.py','pipeline/小队通话.csv','game/front/field_script.json'})
    essential.update(f'tests/{i}19.gd' for i in ('board','air_driver','overwatch','motor','relay',
                         'intercept','tandem','observer','pilotage','whitecap','warfront','platoon','foreshore','rescue','rescue_route'))
    essential.update(f'game/sound/{i}.ogg' for i in (
        'knuckle','tracks19','tankshot','siren07','overflight',
        'score_advance','score_last_boat','score_wake_water','score_sweep','score_seaglass'))
    essential.update(f'game/sound/{i}.ogg' for i in (
        'sniper','shotgun','compact1','compact2','compact3','lightmg1','lightmg2','lightmg3',
        'boltup','boltlock','pump','beltlock','smokecan','pintab','rotorpass','score_switchyard',
        'score_overture','score_suspension','score_awning','score_hothouse','score_headland'))
    essential.update({
        'tests/arm_inputs.gd','tests/arsenal.gd','tests/smokes.gd','tests/convoy.gd','tests/field_gallery.gd',
        'tests/wing_arms.gd','tests/joint_action.gd','tests/sortie.gd','tests/split.gd','tests/rescue.gd'
    })
    essential.update(f'game/world/light_{i}.png' for i in range(12))
    essential.update(f'game/combat/garrison_{i:02}.res' for i in range(12))
    essential.update({'game/story/comic_lines.json', 'game/story/interlude.gd', 'game/ui/interlude_view.gd',
                      'game/sound/voice_pack.gd','game/sound/voice_pack.json','pipeline/voice_import.py',
                      'pipeline/voice_addendum.py','tests/voice_delivery20.py','tests/voice_pack20.gd','tests/voice_assets20.gd',
                      'tests/voice_route20.gd','tests/voice_cache20.gd','tests/arrival20.gd',
                      'tests/comic_route20.gd','tests/cancel20.gd','tests/warmup20.gd'})
    import json
    bank=json.loads(files['game/voice/index.json'].read_text(encoding='utf-8'))
    essential.update('game/voice/v'+key+'.ogg' for key in bank)
    essential.update('game/story/panels/'+key+'.webp' for key in
                     'runway apron flyover lookout market quay escape yard green recognition rally air landing climb'.split())
    assert essential<=set(files),essential-set(files)
    assert {f'web/{k}' for k in PAGE}<=set(files)
    return files

def package(directory):
    files=inventory()
    target=directory/NAME
    if ROOT/'game' in directory.parents or directory==ROOT/'game':raise ValueError('Keep output outside game/')
    directory.mkdir(parents=True,exist_ok=True)
    temp=target.with_suffix('.partial.zip')
    with zipfile.ZipFile(temp,'w',allowZip64=False) as archive:
        for name in sorted(files,key=lambda x:(x!='README.md',x)):
            payload=files[name].read_bytes()
            entry=zipfile.ZipInfo('zero/'+name,MTIME)
            entry.create_system=3
            entry.external_attr=(stat.S_IFREG|0o644)<<16
            archive.writestr(entry,payload,zipfile.ZIP_DEFLATED,compresslevel=9)
    with zipfile.ZipFile(temp) as archive:
        assert not archive.testzip()
        assert len(archive.namelist())==len(files)
        for name,src in files.items():
            assert archive.read('zero/'+name)==src.read_bytes(),name
    temp.replace(target)
    print(target,len(files),'files,',target.stat().st_size,'bytes, SHA256',hashlib.sha256(target.read_bytes()).hexdigest(),flush=True)
    return target

def rebuild(archive,dest,expected):
    if dest.exists() and any(dest.iterdir()):raise ValueError(f'Use an empty test directory: {dest}')
    dest.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(archive) as z:z.extractall(dest)
    extracted=dest/'zero'
    for args in [['pipeline/release.py'],['tests/host_check.py'],['tests/story_check.py'],
                 ['pipeline/field_sheet.py','--check'], ['tests/voice_delivery20.py'], ['tests/script_check.py','--csv','pipeline/配音台本.csv']]:
        subprocess.run([sys.executable,*args],check=True,cwd=extracted)
    built=extracted/'outputs'/THE_ZIP.name
    with zipfile.ZipFile(built) as a,zipfile.ZipFile(expected) as b:
        different=[name for name in PAGE+ASSETS if a.read(name)!=b.read(name)]
        print('Rebuilt from clean copy. Differences:',different,flush=True)
        if different:raise RuntimeError('Inconsistent distribution',different)
    assert built.read_bytes()==expected.read_bytes()
    print('Identical Toy ZIP after clean extraction',flush=True)
    standalone = '零点二秒-离线试玩.html'
    if expected.with_name(standalone).is_file():
        assert (built.parent/standalone).read_bytes() == expected.with_name(standalone).read_bytes()
        print('Identical single file after clean extraction',flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,default=OUT)
    p.add_argument('--check',type=Path,help='Rebuild in an empty folder and compare all bytes')
    p.add_argument('--toy',type=Path,default=THE_ZIP)
    o=p.parse_args()
    archive=package(o.out.resolve())
    if o.check:rebuild(archive,o.check.resolve(),o.toy.resolve())
