## Visual close-up coverage with the same actor rig as the game.
## godot --path game --resolution 1200x720 --script ../tests/face_gallery.gd -- /path/to/folder
extends SceneTree
const Actor=preload("res://cast/operator.gd")
var stage:Node3D
var cam:Camera3D
var key:DirectionalLight3D
var fill:DirectionalLight3D
var rim:DirectionalLight3D

func _initialize()->void:go.call_deferred()

func lamp(origin:Vector3,col:Color,power:float) -> DirectionalLight3D:
	var a:=DirectionalLight3D.new()
	stage.add_child(a)
	a.light_color=col
	a.light_energy=power
	a.look_at_from_position(origin,Vector3.ZERO,Vector3.UP)
	return a

func bust(role:String,pose:String,mouth:float,blink:float,angle:float,at:Vector3)->void:
	var actor:=Actor.new()
	stage.add_child(actor)
	actor.setup(role,2)
	actor.weapon("none")
	actor.mood=pose
	actor.blink=blink
	actor.gaze=Vector2(.11,.02)
	actor.rotation.y=deg_to_rad(angle)
	actor.pose("idle",.21,1.,0.,mouth)
	if pose=="anguish":actor.face.tears=.91
	actor.position+=at-actor.point("head")-Vector3.UP*(.099 if role in ["home","doctor"] else .105)
	actor.position.z+=absf(sin(deg_to_rad(angle)))*.134

func group(names:Array,poses:Array,angles:Array,mouth:Array,blink:Array,path:String)->void:
	for a in stage.get_children():
		if not (a is DirectionalLight3D or a is Camera3D or a is WorldEnvironment):a.free()
	var count:=names.size()
	var spacing:=.661
	if count==4:spacing=.568
	cam.size=spacing*count
	for i in count:
		bust(names[i],poses[i],mouth[i],blink[i],angles[i],Vector3(((count-1)/2.-i)*spacing,0.,0.))

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(path)
	print("Rendered ",path)

func go()->void:
	if DisplayServer.get_name()=="headless":
		print("Run face_gallery.gd with a graphics device.")
		quit()
		return
	var args:=OS.get_cmdline_user_args()
	var output:=args[0] if not args.is_empty() else "user://portraits"
	DirAccess.make_dir_recursive_absolute(output)
	stage=Node3D.new()
	root.add_child(stage)
	var world:=WorldEnvironment.new()
	stage.add_child(world)
	var env:=Environment.new()
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("314552")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e1ecf3")
	env.ambient_light_energy=.81
	key=lamp(Vector3(3,4,-5),Color("ffe1c5"),1.52)
	fill=lamp(Vector3(-4,2,-2),Color("9ec5f3"),.35)
	rim=lamp(Vector3(-2,3,4),Color("bcdffa"),2.4)
	cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.near=.04
	cam.far=8.
	stage.add_child(cam)
	cam.look_at_from_position(Vector3(0,-.037,-1.),Vector3(0,-.094,0),Vector3.UP)
	cam.current=true
	root.msaa_3d=Viewport.MSAA_2X
	var z:=[0.,0.,0.,0.]
	var cn:=["bare","doctor","commander","chief"]
	var all:=["neutral","neutral","neutral","neutral"]
	await group(cn,all,z,z,z,output+"/front.png")
	await group(cn,["alert","smile","smile","anguish"],[26.,-31.,-23.,21.],[.16,.18,.36,.83],z,output+"/turn.png")
	await group(cn,["neutral","neutral","neutral","closed"],[-90.,90.,-90.,-90.],z,z,output+"/profile.png")
	await group(["hero","guard","heavy","chief"],all,[36.,-35.,0.,-26.],z,z,output+"/combat.png")
	await group(["bare","bare","bare","bare"],["fear","sad","anguish","stern"],[-17.,35.,4.,-3.],[.49,.16,.82,.03],[0.,.12,.52,.09],output+"/hero.png")
	await group(["doctor","doctor","doctor","doctor"],["fear","sad","hope","closed"],[0.,-16.,-6.,8.],[.52,.12,.07,.11],[.02,.7,.06,.99],output+"/doctor.png")
	await group(cn,all,[177.,185.,179.,170.],z,z,output+"/back.png")
	cam.look_at_from_position(Vector3(0,-.012,-1.),Vector3(0,-.012,0),Vector3.UP)
	await group(["hero","bare"],["alert","numb"],[-26.,29.],[.22,.03],z,output+"/lead.png")
	await group(["bare","bare"],["anguish","anguish"],[8.,-18.],[.56,.89],[.41,.997],output+"/grief.png")
	await group(["doctor","commander"],["smile","smile"],[15.,-12.],[.3,.2],z,output+"/leaders.png")
	stage.free()
	quit()
