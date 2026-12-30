## Frame-accurate effects review with the shipping rigs, levels and shader.
## godot --path game --resolution 1280x720 --script ../pipeline/impact_reel.gd -- /tmp/frames rifle,steel,glass,concrete,head,armor,shoulder,skip,brass 2
## Append comma-separated frame numbers to choose particular instants at 120 Hz.
## Named takes use controlled contacts and no player input, sound or saves.
extends SceneTree
const Site=preload("res://world/location.gd")
const Body=preload("res://cast/operator.gd")
const Impact=preload("res://combat/impact.gd")
const FRIENDLY=Color("ffe0a8")
const FINE=[0,1,2,3,4,5,6,7,8,12,18,30,54]
const TAKES={
	"rifle":1,"pistol":1,"shoulder":7,"burst":5,"brass":1,
	"steel":1,"glass":0,"concrete":0,"skip":0,
	"armor":5,"head":5,"hit":5,"break":5
}
var view:Node3D
var site:Site
var cam:Camera3D
var shooter:Body
var target:Body
var fx
var folder:String
var tier:=2
var frames:=0
var errors:=0
var plate:=""
var focus:=Vector3.ZERO
var source:=Vector3.ZERO
var surface:=""
var normal:=Vector3.BACK
var actor_hit:=false

func _initialize()->void:go.call_deferred()

func actor(id:int,role:String,gun:String,at:Vector3,yaw:float)->Body:
	var unit:=Body.new()
	view.add_child(unit)
	unit.setup(role,tier)
	unit.position=at
	unit.rotation.y=yaw
	unit.weapon(gun)
	unit.pose("aim",0.)
	fx.bind_actor(id,unit)
	return unit

func open(name_:String)->void:
	plate=name_
	view=Node3D.new()
	root.add_child(view)
	cam=Camera3D.new()
	view.add_child(cam)
	cam.current=true
	site=Site.new()
	view.add_child(site)
	site.setup(TAKES[plate],tier)
	site.combat_key()
	cam.environment=site.environment()
	fx=Impact.new()
	view.add_child(fx)
	fx.setup(tier,false)
	if fx.has_method("survey"):fx.survey(site.plan,site)
	shooter=actor(0,"hero","pistol" if plate=="pistol" else "rifle",Vector3(.0,0.,1.5),0.)
	target=actor(1,"heavy","rifle",Vector3(.13,0.,-4.4),PI)
	var hero:={"uid":0,"hp":100.,"hand":shooter.loadout,"action":"shoot","pos":shooter.position}
	var foe:={"uid":1,"hp":100.,"hand":target.loadout,"action":"idle","warning":"","pos":target.position}
	fx.mark(hero,[foe])
	source=shooter.point("muzzle")
	normal=Vector3.BACK
	focus=target.position+Vector3(.138,1.326,.178)
	surface="armor"
	actor_hit=plate in ["armor","head","hit","break","shoulder","burst"]
	target.visible=actor_hit
	cam.fov=36.
	match plate:
		"rifle","pistol":
			cam.look_at_from_position(Vector3(1.79,1.61,.66),Vector3(.08,1.39,.73),Vector3.UP)
			focus=source+Vector3.FORWARD*7.
		"brass":
			cam.fov=26.
			cam.look_at_from_position(Vector3(1.59,.22,2.83),Vector3(1.83,.10,1.36),Vector3.UP)
			focus=source+Vector3.FORWARD*7.
		"shoulder","burst":
			cam.fov=43.
			cam.look_at_from_position(Vector3(.64,1.72,2.84),Vector3(.21,1.30,-4.5),Vector3.UP)
		"armor","head","hit","break":
			if plate=="head":focus=target.point("eyes")+Vector3.BACK*.035
			if plate in ["head","hit"]:surface="flesh"
			cam.look_at_from_position(Vector3(1.1,1.58,-2.08),target.position+Vector3.UP*1.36,Vector3.UP)
		"steel","concrete","glass","skip":
			match plate:
				"steel":
					focus=Vector3(-4.43,1.051,.55)
					surface="container"
				"concrete":
					focus=Vector3(-4.04,.52,.60)
					surface="road"
				"glass":
					focus=Vector3(6.28,1.61,-4.3)
					surface="booth"
				"skip":
					focus=Vector3(.93,.035,-.41)
					surface="floor"
					normal=Vector3.UP
			shooter.visible=false
			source=focus+Vector3(-2.11,1.32-focus.y,4.5)
			var eye:=Vector3(.79,.33,1.46)
			if plate=="skip":
				eye=Vector3(1.21,.87,1.39)
				source=focus+Vector3(-3.84,1.41,-2.76)
			cam.look_at_from_position(focus+eye,focus+Vector3.UP*.056,Vector3.UP)

func fire(n:int)->void:
	var b:=focus+Vector3(.043*n,.019*n,0.)
	var zone:="body" if actor_hit else "floor" if plate=="skip" else "cover"
	if plate=="head":zone="head"
	if shooter.visible:fx.fx("shot",source,b,FRIENDLY)
	if actor_hit or not shooter.visible:fx.fx("hit" if surface=="flesh" else "metal",b,source,FRIENDLY)
	if plate=="break":fx.fx("break",b,b,FRIENDLY)
	if fx.has_method("shot") and shooter.visible:
		fx.shot({"weapon":shooter.loadout,"origin":source,"point":b,"normal":normal,
			"zone":zone if actor_hit else "miss","material":surface if actor_hit else "air",
			"target":0 if actor_hit else -1,"uid":1 if actor_hit else -1,
			"armor":actor_hit and surface=="armor","broken":plate=="break"})

func step(n:int)->void:
	var t:=float(n)/120.
	var gap:=15
	var phase:=n%gap if plate=="burst" else n
	shooter.pose("shoot" if phase<23 else "aim",minf(1.,phase/22.))
	target.pose("aim",.01)
	if phase==0:fire(n/gap)
	site.seek(2.1+t)
	fx.tick(1./120.)

func save_frame(n:int)->void:
	await RenderingServer.frame_post_draw
	var file:=folder.path_join("%s-%03d.jpg"%[plate,n])
	if root.get_texture().get_image().save_jpg(file,.97)!=OK:errors+=1
	frames+=1

func go()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():quit(1);return
	folder=args[0].simplify_path()
	DirAccess.make_dir_recursive_absolute(folder)
	var takes:=Array(args[1].split(",")) if args.size()>1 else TAKES.keys()
	if args.size()>2:tier=clampi(int(args[2]),0,2)
	for key in takes:
		if not TAKES.has(key):errors+=1;continue
		open(key)
		await RenderingServer.frame_post_draw
		var picks:=FINE
		if plate=="brass":picks=[70,74,77,80,83,87,90,94,99,105,113,121,134,145,180]
		if plate=="burst":picks=[0,1,2,3,6,11,14,15,16,18,21,25,30,31,33,39,45,46,49,55,60,63,76,85]
		if args.size()>3:
			picks=[]
			for value in args[3].split(","):picks.append(clampi(int(value),0,480))
			picks.sort()
		for i in picks[-1]+1:
			step(i)
			if i in picks:await save_frame(i)
		print(plate," ",frames)
		view.free()
	print("Impact reel ",frames," frames ",errors," issues")
	quit(1 if errors else 0)
