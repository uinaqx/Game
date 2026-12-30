## Render a small ballistic range with no game state, audio, or player saves.
## godot --path game --resolution 960x540 --script ../tests/impact_frames.gd -- /path/to/frames
extends SceneTree
const Impact=preload("res://combat/impact.gd")
var effects
var stage:Node3D
var cam:Camera3D
var folder:String
var lamps:Array[OmniLight3D]=[]
var team:Dictionary={}
var targets:Array[Dictionary]=[]
var hero:Dictionary={}
var cuts:=0

class Rig extends Node3D:
	var blade:=Vector3(0.,.17,-.2)
	var arm:=Vector3(.3,1.17,-.46)
	func point(key:String) -> Vector3:
		match key:
			"muzzle":return to_global(Vector3(.18,1.34,-.68))
			"chest":return to_global(Vector3(.0,1.26,0.))
			"hand_r":return to_global(arm)
			"blade":return to_global(arm+blade)
		return global_position

func _initialize()->void:start.call_deferred()

func brick(parent:Node3D,at:Vector3,size:Vector3,hex:String) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	node.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.roughness=.48
	mat.metallic=.31
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	return node

func rig(at:Vector3,uid:int,theta:float) -> Dictionary:
	var actor:=Rig.new()
	stage.add_child(actor)
	actor.position=at
	actor.rotation.y=theta
	brick(actor,Vector3(0,1.17,0), Vector3(.56,.61,.32),"223844")
	brick(actor,Vector3(0,1.63,0),Vector3(.26,.28,.28),"222e37")
	brick(actor,Vector3(0,1.67,-.148),Vector3(.27,.088,.04),"4f6f79")
	brick(actor,Vector3(.18,1.34,-.36),Vector3(.07,.1,.54),"45515a")
	brick(actor,Vector3(.18,1.34,-.628),Vector3(.035,.038,.12),"20262f")
	for x in [-.167,.167]:
		brick(actor,Vector3(x,.45,.0),Vector3(.2,.9,.25),"303844")
		brick(actor,Vector3(x*1.9,1.25,-.03),Vector3(.13,.24,.25),"323d46")
		for z in [-1.,1.]:
			brick(actor,Vector3(x,1.16,z*.18),Vector3(.22,.25,.08),"44515a")
			brick(actor,Vector3(x,1.36,z*.18),Vector3(.21,.026,.015),"ffaa48" if uid else "a6dacf")
	team[uid]=actor
	return {"uid":uid,"hp":100.,"action":"idle","warning":"","pos":at,"yaw":theta,"hand":"rifle"}

func scene()->void:
	stage=Node3D.new()
	root.add_child(stage)
	cam=Camera3D.new()
	stage.add_child(cam)
	cam.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("88a7bd")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c1d3de")
	env.ambient_light_energy=.58
	cam.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43.,22.,32.)
	sun.light_color=Color("dbe8ff")
	sun.light_energy=.79
	sun.shadow_enabled=true
	stage.add_child(sun)
	brick(stage,Vector3(0.,-.13,-3.),Vector3(40.,.25,30.),"3a4d56")
	for i in range(-5,6):
		brick(stage,Vector3(i*3.,-.005,0.),Vector3(.024,.022,29.),"24353c")
		brick(stage,Vector3(.0,-.005,i*3.),Vector3(34.,.022,.024),"24353c")
		brick(stage,Vector3(i*3.,1.,-12.),Vector3(2.94,3.,2.8),"607078")
		brick(stage,Vector3(i*3.,3.5,-12.),Vector3(2.94,2.,2.8),"434f57")
	for i in [-1,1]:
		brick(stage,Vector3(i*6.,.73,-2.),Vector3(.25,1.56,21.),"576375")
		brick(stage,Vector3(i*6.,1.51,-2.),Vector3(.26,.077,21.),"da9f48")
		brick(stage,Vector3(i*5.31,.005,-2.),Vector3(.068,.003,19.),"dab980")
	hero=rig(Vector3(0.,0.,1.16),0,.0)
	targets=[
		rig(Vector3(-3.,0.,-3.15),1,PI-.41),
		rig(Vector3(2.57,0.,-6.38),2,PI+.32),
		rig(Vector3(.08,0.,-1.46),3,PI),
		rig(Vector3(2.3,0.,-2.48),4,PI+.4)
	]
	effects=Impact.new()
	stage.add_child(effects)
	effects.setup(2,false)
	attach()

func attach()->void:
	for id in team:effects.bind_actor(id,team[id])
	effects.mark(hero,targets)

func shot(i:int,who:int)->void:
	var from:Vector3=team[i].point("muzzle")
	var to:Vector3=team[who].point("chest")
	var hue:=Color("f27659") if i>0 else Color("ffe0a8")
	effects.fx("shot",from,to,hue)
	effects.fx("metal",to,from,hue)

func save_frame(title:String)->void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var result:=image.save_jpg(folder+"/"+title+".jpg",.946)
	if result!=OK:
		push_error("Cannot save "+title)
	cuts+=1

func start()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<1:quit(1);return
	folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	scene()
	cam.fov=54
	cam.look_at_from_position(Vector3(2.16,3.32,4.89),Vector3(.34,.94,-2.64),Vector3.UP)
	var i:=0
	for pattern in ["shot","charge","slash","smash"]:
		var unit:=targets[i]
		unit.warning="gold" if i%2==0 else "red"
		unit.pattern=pattern
		unit.aim=hero.pos+Vector3(1.05,0,-1.2) if pattern=="smash" else hero.pos
		unit.wind=.78
		unit.locked=true
		unit.reach=9.7 if i<2 else 2.59
		unit.radius=[.34,.82,.88,1.36][i]
		i+=1
	effects.tick(.016)
	await save_frame("01-warning")
	for unit in targets:unit.warning=""
	shot(1,0)
	effects.tick(.016)
	await save_frame("02-fire")
	effects.tick(.047)
	await save_frame("03-fire")
	effects.tick(.1)
	await save_frame("04-debris")
	effects.tick(1.2)
	cam.look_at_from_position(Vector3(.87,2.07,3.49),Vector3(-.93,1.12,-1.14),Vector3.UP)
	shot(0,1)
	effects.tick(.016)
	await save_frame("05-player")
	effects.tick(.023)
	await save_frame("06-player")
	effects.tick(.056)
	await save_frame("07-player")
	effects.tick(1.2)
	cam.look_at_from_position(Vector3(2.6,1.82,1.4),Vector3(0,1.22,.08),Vector3.UP)
	effects.fx("parry",Vector3(.03,1.32,.12),Vector3(0,1,-1.),Color("87ded0"))
	effects.tick(.016)
	await save_frame("08-parry")
	effects.tick(.042)
	await save_frame("09-parry")
	effects.tick(.118)
	await save_frame("10-parry")
	effects.tick(1.1)
	hero.hand="knife"
	hero.action="slash"
	var actor:Rig=team[0]
	for j in 12:
		var theta:float=-1.31+j*.216
		actor.arm=Vector3(-.51*sin(theta),1.22-.14*theta,-.57*cos(theta))
		actor.blade=Vector3(-.21*sin(theta),.13,-.22*cos(theta))
		effects.tick(.011)
	await save_frame("11-knife")
	cam.look_at_from_position(Vector3(.3,4.62,5.1),Vector3(.0,1.1,-2.12),Vector3.UP)
	effects.clear()
	attach()
	effects.fx("perfect",hero.pos,hero.pos,Color("87ded0"))
	effects.fx("dodge",hero.pos,hero.pos+Vector3.RIGHT*2.,Color("ffbc60"))
	effects.tick(.016)
	effects.tick(.089)
	await save_frame("12-step")
	effects.clear()
	attach()
	targets[1].warning="red"
	targets[1].wind=.59
	shot(1,0)
	effects.setup(0,true)
	effects.tick(.02)
	await save_frame("13-low")
	print("Impact frames ",cuts)
	stage.free()
	quit()
