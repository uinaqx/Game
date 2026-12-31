"""Regression suite. Run after import with Godot 4.7.2 in PATH.
python tests/check.py /tmp/point-two-tests
Add --quick to sample the simulation or --gpu for OpenGL integration tests.
"""
import argparse, json, os, re, subprocess, sys, time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('output',type=Path)
p.add_argument('--quick',action='store_true')
p.add_argument('--gpu',action='store_true')
p.add_argument('--no-import',action='store_true')
p.add_argument('--select',nargs='+')
opt=p.parse_args()
out=opt.output.resolve()
out.mkdir(parents=True,exist_ok=True)
results={}
engine=os.getenv('GODOT','godot')
gpu=os.getenv('GODOT_CAPTURE',engine)
H=[engine,'--headless','--path','game']
G=[gpu,'--path','game','--resolution','1040x600']
def test(label,cmd,limit=800):
    if opt.select and label not in opt.select and label!='import':return
    print('Run',label,flush=True)
    start=time.monotonic()
    try:
        resp=subprocess.run(cmd,cwd=ROOT,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=limit)
        text=resp.stdout.decode(errors='replace')
        ok=resp.returncode==0 and not re.search('SCRIPT ERROR|ERROR:|^FAIL |^FAILED |Parse Error:|^AssertionError|Orphan .* leaked|^not ok ',text,re.M)
    except subprocess.TimeoutExpired as err:
        text=(err.stdout or b'').decode(errors='replace')+'\nTimed out'
        ok=False
    elapsed=time.monotonic()-start
    (out/(label+'.log')).write_text(text)
    last=[ln for ln in text.splitlines() if ln.strip()]
    results[label]={'ok':ok,'wall_seconds':round(elapsed,2),'end':last[-1][:256] if last else ''}
    print('OK' if ok else 'ERROR',label,'%.1fs'%elapsed,results[label]['end'],flush=True)
    (out/'summary.json').write_text(json.dumps(results,indent=2,ensure_ascii=False))
    if not ok and label=='import':sys.exit(1)
if not opt.no_import:test('import',H+['--import','--quit'])
test('sound',[sys.executable,'tests/story_check.py','--decode'])
test("script_sheet",[sys.executable,'tests/script_check.py','--csv','pipeline/配音台本.csv'])
test('bridge',['node','tests/bridge.cjs'])
test('field_sheet',[sys.executable,'pipeline/field_sheet.py','--check'])
test('capture_source',[sys.executable,'pipeline/motion/capture.py','--check'])
test('speech_curves',[sys.executable,'pipeline/articulation.py','--check'])
test('voice_delivery20',[sys.executable,'tests/voice_delivery20.py'])
test('face_topology',[sys.executable,'tests/face_topology.py'])
heavy='squad_threat specialists_check outer_routes_check lockport_check storeline_check shaft_atrium_check cistern_check ringhall_check innerlab_check link_walk_check lockdown bunker_paths bunker_campaign engage_check engage_contacts roofs_views roofs_motion roofs_controls ballistics_check foes_check combat_hud stride_check'.split()
suite = '''
    voice_assets20 voice_pack20 voice_cache20 voice_route20 warmup20 ink20 comic_route20 arrival20 sprint20 arsenal_hud20 cancel20
    frontline20 partner20 span20 deck20 overflight20 lift20
    board19 rescue19 tandem19 intercept19 observer19 rescue_route19 overwatch19 relay19
    foreshore19 whitecap19 pilotage19 motor19 warfront19 platoon19
    tutorial18 tutorial_touch18 loadout18 drops18 locker18 market_gate18 cover18 enemy18 firefx18
    exposure18 radio18 radio_ui18 story18 inventory_route18 stream18
    arsenal arm_inputs weapon_art optic range_arms partner opposition new_impacts field_gallery
    wingman wing_arms rescue squad_threat split smokes smoke_view convoy joint_action sortie
    team_circuit walk_stream promenade cage_hud perch_recovery gantry_art inner_art river_art passages_expansion cross_dry_art cross_skiff_art cross_rail_art cross_terminal_art
    belt_feed continuity specialists_check people_check battery_frames operator_carry cab_arms roofs_chase rear_clearance skiff_art
    doorway deflect outer_routes_check lockport_check storeline_check shaft_atrium_check cistern_check ringhall_check innerlab_check link_walk_check lockdown
    articulation gun_mix score_check sneak_check fieldcraft bunker_paths bunker_campaign bunker_input range_check range_input range_tape hud_input input_lock shoulder_views cover
    operator_arms operator_finish stunt_checks mount reactions stride_check
    roofs_geometry hall_check ballistics_check foes_check combat_hud
    roofs_check roofs_controls roofs_touch trial archive theatre flow bonus
    locks_check gondola_input skiff_check engage_check engage_contacts
    impact_check impact_live stage operator_check face_checks
    location_clearance location_tiers zone_cache relic_check skiff_motion gondola_check
    cab_check field_check vault_check glyphs roofs_motion roofs_views layout
    campaign restore route_input navigation transfer_check pressure
'''
for name in suite.split():
    path='campaign' if name=='restore' else name
    params=[]
    if not opt.quick and name in heavy:params=['full']
    if name=='layout' and opt.quick:params=['fast']
    if name=='board19' and not opt.quick:params=['play']
    if name=='field_gallery':params=['verify']
    if name=='trial':params=[str(out)]
    if name=='campaign':params=['exact'] if not opt.quick else ['one']
    if name=='restore':params=['restore','exact'] if not opt.quick else ['restore','one']
    test(name,H+['--script',f'../tests/{path}.gd']+(['--']+params if params else []),1800 if name in heavy else 900)
test('detour19',H+['--script','../tests/rescue_route19.gd','--','detour'])
test('touch19',H+['--script','../tests/overwatch19.gd','--','touch'])
if opt.gpu:
    for case,script,args in [('gpu_touch','roofs_touch',[str(out/'touch')]),('gpu_flow','flow',[]),('bonus_gpu','bonus',[str(out/'ink')]),('locks_touch','locks_touch',[]),('render_tiers','location_tiers',[]),
                              ('residency','residency',['sweep']),('residency_roofs','residency',['race']),
                              ('views','trial',[str(out/'live'),'shots']),('film_views','archive',[str(out/'logs')])]:
        test(case,G+['--script',f'../tests/{script}.gd']+(['--']+args if args else []))
    for case,size,script,args in [
            ('gpu_split','1280x720','split',[str(out/'team'),'2','all']),
            ('gpu_split_narrow','831x688','split',[str(out/'stack'),'0']),
            ('gpu_sortie','1152x648','sortie',[str(out/'sortie')]),
            ('gpu_smoke','960x540','smoke_view',[str(out/'covering'),'2','16']),
            ('gpu_optic','1280x720','optic',[str(out/'optic')]),
            ('gpu_optic_tall','390x844','optic',[str(out/'optic_tall')]),
            ('face_lod','1280x720','face_lod',[]),
            ('gpu_bunker','1280x720','bunker_input',[str(out/'bunker'),'1']),
            ('gpu_bunker_touch','390x844','bunker_input',[str(out/'bunker_touch'),'0','touch']),
            ('gpu_cover','1280x720','cover',[str(out/'cover')]),
            ('gpu_threshold','1024x576','doorway',[str(out/'transition')]),
            ('gpu_deflect','1280x720','deflect',[str(out/'deflect')]),
            ('gpu_range','1366x768','range_input',[str(out/'range')]),
            ('gpu_range_touch','390x844','range_input',[str(out/'touch_range'),'touch']),
            ('gpu_inputs','1280x720','hud_input',[str(out/'aim')]),
            ('gpu_shoulder','1280x720','shoulder_views',[str(out/'cameras')])]:
        test(case,[gpu,'--path','game','--resolution',size,'--script',f'../tests/{script}.gd','--']+args,1600)
failed=[k for k,v in results.items() if not v['ok']]
print('Verification',len(results)-len(failed),'/',len(results),'failed',failed,flush=True)
sys.exit(int(bool(failed) or not results))
