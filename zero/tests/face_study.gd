## Three-view sculpt check. Render with the GL Compatibility driver.
## godot --path game --resolution 1560x680 --script ../tests/face_study.gd -- <out> [roles] [sets] [quality]
extends SceneTree

const Actor=preload("res://cast/operator.gd")
const SHOTS={
	"shape":[[0.,0.,"neutral",0.,0.],[33.,0.,"neutral",0.,0.],[-85.,0.,"neutral",0.,0.]],
	"eyes":[[-22.,0.,"alert",.03,.08],[0.,0.,"stern",0.,.03],[24.,0.,"closed",0.,1.]],
	"dialogue":[[-28.,14.,"hope",.41,0.],[7.,-7.,"smile",.27,.04],[35.,-1.,"fear",.78,.1]],
	"grief":[[-16.,-16.,"sad",.25,.13],[0.,4.,"anguish",.65,.59],[14.,-22.,"anguish",1.,.99]],
	"micro":[[0.,-2.,"neutral",0.,0.],[49.,3.,"neutral",0.,0.],[-19.,13.,"fear",.29,0.]],
}
var studio:Node3D
var lens:Camera3D
var quality:=2

func _initialize()->void:run.call_deferred()

func light(origin:Vector3,tone:Color,power:float)->void:
	var lamp:=DirectionalLight3D.new()
	studio.add_child(lamp)
	lamp.light_color=tone
	lamp.light_energy=power
	lamp.look_at_from_position(origin,Vector3.ZERO,Vector3.UP)

func place(role:String,entry:Array,offset:float,center:float)->Node3D:
	var actor:=Actor.new()
	studio.add_child(actor)
	actor.setup(role,quality)
	actor.weapon("none")
	actor.mood=entry[2]
	actor.blink=entry[4]
	actor.gaze=Vector2(.1,.01)
	actor.rotation.y=deg_to_rad(entry[0])
	actor.pose("idle",.217,1.,0.,entry[3])
	actor.face.rotation=Vector3(deg_to_rad(entry[1]),0.,0.)
	actor.face.tears=.937 if entry[2]=="anguish" else 0.
	var target:Vector3=actor.face.to_global(Vector3(0.,center,-.019))
	actor.position+=Vector3(offset,0.,0.)-target
	return actor

func run()->void:
	if DisplayServer.get_name()=="headless":
		print("Run face_study.gd with a graphics device.")
		quit()
		return
	var args:=OS.get_cmdline_user_args()
	var out:=args[0] if not args.is_empty() else "user://sculpts"
	DirAccess.make_dir_recursive_absolute(out)
	var roles:=args[1].split(",") if args.size()>1 else PackedStringArray(["bare","doctor","commander","chief"])
	var shots:=args[2].split(",") if args.size()>2 else PackedStringArray(SHOTS.keys())
	if args.size()>3:quality=clampi(int(args[3]),0,2)
	studio=Node3D.new()
	root.add_child(studio)
	var world:=WorldEnvironment.new()
	studio.add_child(world)
	var env:=Environment.new()
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("22303c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cad9e7")
	env.ambient_light_energy=.81
	light(Vector3(4.,3.,-4.6),Color("ffdfc6"),1.81)
	light(Vector3(-4.,2.,-3.),Color("a7c5f1"),.47)
	light(Vector3(-3.,2.,4.),Color("aedcfa"),1.87)
	lens=Camera3D.new()
	studio.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_WIDTH
	lens.near=.045
	lens.far=4.
	lens.look_at_from_position(Vector3(0.,0.,-1.),Vector3.ZERO)
	lens.current=true
	root.msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	var errors:=0
	for role in roles:
		for shot in shots:
			var micro:=shot=="micro"
			var spacing:=.578 if not micro else .529
			lens.size=3.*spacing
			var group:=[]
			for i in 3:
				group.append(place(role,SHOTS[shot][i],(1-i)*spacing,.091 if micro else .114))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var target:=out.path_join(role+"_"+shot+".png")
			if root.get_texture().get_image().save_png(target)!=OK:errors+=1
			print("Face study ",target)
			for actor in group:actor.free()
	studio.free()
	quit(int(errors>0))
