## Render the in-engine stills for the squad directory. Optionally list only
## the sites to refresh after the destination, e.g. from the repository root:
## godot --path game --resolution 832x468 --script ../pipeline/front_cards.gd -- res://front/cards pilotage foreshore whitecap
extends SceneTree
const Site=preload("res://front/field_scene.gd")
const Routes=preload("res://front/routes.gd")
const Motor=preload("res://front/motor_pool.gd")
const Front=preload("res://front/warfront.gd")
const FRAME:=[
 [Vector3(2.4,2.35,5.6),Vector3(-3.7,3.18,-16.),53.,1.623],
 [Vector3(.45,2.1,3.),Vector3(.4,4.16,-25.),53.,1.623],
 [Vector3(-1.75,2.17,4.),Vector3(-3.28,1.78,-16.),55.,1.623],
 [Vector3(.38,1.86,4.6),Vector3(1.11,2.88,-18.),54.,1.623],
 [Vector3(-.89,1.89,3.8),Vector3(.36,2.68,-19.),53.,1.623],
 [Vector3(-.06,2.52,5.),Vector3(-3.6,6.73,-45.),39.,1.623],
 [Vector3(-3.14,2.85,-57.6),Vector3(6.91,5.34,-79.4),42.,4.67],
 [Vector3(.76,2.47,8.75),Vector3(-6.4,5.18,-27.),44.,2.56],
 [Vector3(-23.,6.15,-8.),Vector3(-22.,17.,-57.),49.,1.306]]

func _initialize():_run.call_deferred()

# Standalone surveys have no game director. Drive the actual vehicle and
# artillery views from a single fixed time rather than waiting for live play.
func _convoy(world:Site,site:int,t:float)->void:
	var traffic:={"tanks":[],"ambulance_z":-91.5 if site==20 else -34.}
	var sim:={"index":site,"task":1 if site==20 else 0,"_stage_time":t,"battle":traffic}
	var stage:={"data":world.plan,"scene":world,"sim":sim,"tier":world.quality,"reduced":false}
	var motor:=Motor.new()
	world.add_child(motor)
	motor.setup(stage)
	if site==20:
		world.react(1,false)
	else:
		var front:=Front.new()
		world.add_child(front)
		front.setup(stage)
		front.sync(stage,t)

func _run():
	var args:=OS.get_cmdline_user_args()
	var path:=args[0] if args.size()>0 else "res://front/cards"
	DirAccess.make_dir_recursive_absolute(path)
	root.msaa_3d=Viewport.MSAA_4X
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.near=.078
	cam.far=430.
	cam.current=true
	for i in Routes.IDS.size():
		if args.size()>1 and not args.slice(1).has(Routes.IDS[i]):continue
		var world:=Site.new()
		var site:=Routes.FIRST+i
		var t:float=FRAME[i][3]
		root.add_child(world)
		world.setup(site,3)
		cam.environment=world.environment()
		cam.look_at_from_position(FRAME[i][0],FRAME[i][1],Vector3.UP)
		cam.fov=FRAME[i][2]
		if site>=20:_convoy(world,site,t)
		world.seek(t)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		var file=path.path_join(Routes.IDS[i]+".webp")
		if not img or img.save_webp(file,true,.89 if site>=20 else .91)!=OK:
			push_error("Could not render "+file)
			quit(1)
			return
		print(file)
		world.free()
	cam.free()
	quit()
