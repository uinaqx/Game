## godot --path game --resolution 512x420 --script ../tests/stunt_proof.gd -- path [series...]
extends SceneTree
const Operator=preload("res://cast/operator.gd")
var camera:Camera3D
var body:Operator
var out:String
var picks:PackedStringArray
var failed:=false

func _initialize()->void:
	_start.call_deferred()

func _line(key:String,actions:Array,headings:Array,focus:Vector3,size:float,role:String="hero",detail:int=2)->void:
	if failed or (not picks.is_empty() and key not in picks):return
	body.setup(role,detail)
	body.shield(key in ["shield","sidearm","fallen"])
	camera.size=size
	var dim:=Vector2i(root.get_visible_rect().size)
	var sheet:=Image.create_empty(dim.x*actions.size(),dim.y*headings.size(),false,Image.FORMAT_RGB8)
	for y in headings.size():
		var angle:float=headings[y]
		for x in actions.size():
			var a:Array=actions[x]
			var pitch:float=a[3] if a.size()>3 else 0.
			var amount:float=a[4] if a.size()>4 else 1.
			if a[1]=="draw":
				var knife:bool=a[0]=="knife"
				body.weapon("rifle" if knife else "knife")
				body.pose("aim" if knife else "idle",.0)
				body.weapon(a[0])
				for k in maxi(1,roundi(a[2]*30.)):
					body.blend_step(1./120.)
					body.pose("idle" if knife else "aim",.0)
			elif key.ends_with("_bank"):
				body.weapon(a[0])
				body.magazine(true,.0)
				body.pose("reload",.357)
				body.magazine(true,.357)
				for k in roundi(a[2]*33.):
					body.blend_step(1./60.)
					if k<22:body.pose("dodge",k/22.)
					else:body.pose("reload",.357+(k-22)/66.)
			else:
				body.weapon(a[0])
				if key.ends_with("_empty") or key.ends_with("_partial"):
					body.magazine(key.ends_with("_empty"),.0)
				body.pose(a[1],a[2],amount,pitch)
			var eye:=Vector3(sin(angle)*4.,.25,-cos(angle)*4.)+focus
			if angle>7.:eye=focus+Vector3(.0,4.,.01)
			camera.look_at_from_position(eye,focus,Vector3.UP)
			await RenderingServer.frame_post_draw
			var view:=root.get_texture().get_image()
			view.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(view,Rect2i(Vector2i.ZERO,dim),Vector2i(dim.x*x,dim.y*y))
	if sheet.save_png(out+"/"+key+".png")!=OK:
		push_error("Failed to save "+key)
		failed=true
		return
	print("Rendered ",key)

func _seq(w:String,action:String,phases:Array,amount:=1.)->Array:
	var result:Array=[]
	for t in phases:result.append([w,action,t,0.,amount])
	return result

func _start()->void:
	picks=OS.get_cmdline_user_args()
	if picks.is_empty() or DisplayServer.get_name()=="headless":
		print("Pass an output directory and use a graphical display")
		quit(1)
		return
	out=picks[0]
	picks.remove_at(0)
	DirAccess.make_dir_recursive_absolute(out)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	var world:=Environment.new()
	world.background_mode=Environment.BG_COLOR
	world.background_color=Color("657583")
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color=Color("ccdeea")
	world.ambient_light_energy=.63
	camera.environment=world
	root.add_child(camera)
	for i in 3:
		var lamp:=DirectionalLight3D.new()
		lamp.light_color=[Color("ffeada"),Color("b9daf2"),Color("fff4eb")][i]
		lamp.light_energy=[1.28,.66,.58][i]
		root.add_child(lamp)
		lamp.rotation_degrees=[Vector3(-45,-145,5),Vector3(-18,25,35),Vector3(-11,85,0)][i]
	body=Operator.new()
	root.add_child(body)
	await RenderingServer.frame_post_draw
	var high:=Vector3(0.,1.356,-.338)
	var center:=Vector3(0.,.878,-.12)
	var angles:=[-1.53,.45,1.53,2.73]
	var dual:=[-1.55,2.69]
	await _line("aim",[["rifle","idle",.1],["rifle","aim",0.],["pistol","idle",.4],["pistol","aim",0.]],angles,high,1.159)
	await _line("rail",[["rifle","aim",.0],["rifle","shoot",.19],["pistol","aim",.0],["pistol","shoot",.19]],[-1.23,.08,1.26,8.],Vector3(.075,1.483,-.417),.677)
	for w in ["rifle","pistol"]:
		var views:=[]
		for p in [-1.03,-.49,.0,.43,.91]:views.append([w,"aim",0.,p])
		await _line(w+"pitch",views,[-1.53,.32,2.59],Vector3(.0,1.343,-.282),1.995)
		await _line(w+"reload",_seq(w,"reload",[.0,.19,.31,.48,.61,.72,.84,.96]),dual,Vector3(.0,1.31,-.289),1.008)
		for style in ["_empty","_partial"]:
			await _line(w+style,_seq(w,"reload",[.0,.22,.32,.477,.616,.71,.78,.827,.9,.991]),dual,Vector3(0.,1.359,-.343),1.134)
		await _line(w+"_bank",_seq(w,"dodge",[.0,.05,.147,.331,.578,.715,.853,1.]),[-1.43,.31],center,1.963)
		await _line(w+"recoil",_seq(w,"shoot",[.0,.12,.25,.41,.64,.84,1.]),dual,high,1.1)
		await _line(w+"guard",[[w,"guard",.75],[w,"parry",.31],[w,"cover",.5],[w,"cover",1.],[w,"cover",1.,.0,-1.]],[-1.41,.2,2.78],center,1.953)
	for w in ["knife","rifle","pistol"]:
		await _line(w+"dodge",_seq(w,"dodge",[.0,.18,.36,.56,.76,1.]),dual,center,1.93)
		await _line(w+"hurt",_seq(w,"hurt",[.0,.18,.36,.56,.76,1.]),dual,center,1.93)
	await _line("knife",[["knife","idle",.13],["knife","guard",.75],["knife","parry",.32],["knife","slash",.34],["knife","heavy",.51]],angles,center,1.96)
	await _line("draw",_seq("rifle","draw",[.0,.13,.24,.33,.47,.59,.74,1.]),dual,center,1.96)
	await _line("sling",_seq("knife","draw",[.0,.13,.24,.33,.47,.59,.74,1.]),dual,center,1.96)
	await _line("loose",[["rifle","aim",.0,.0,.65],["rifle","aim",.0],["pistol","aim",.0,.0,.65],["pistol","aim",.0]],angles,high,1.159)
	await _line("fallen",_seq("pistol","death",[.0,.17,.33,.54,.76,1.]),[-1.45,1.31,8.],Vector3(.0,.728,0.),2.28,"heavy")
	await _line("death",_seq("rifle","death",[.0,.17,.33,.54,.76,1.]),[-1.45,1.31,8.],Vector3(.0,.728,0.),2.28)
	await _line("shield",[["knife","idle",.13],["knife","guard",.75],["knife","parry",.32],["knife","slash",.34],["knife","heavy",.51]],angles,center,1.96,"heavy")
	await _line("sidearm",[["pistol","idle",.13],["pistol","guard",.75],["pistol","charge",.32],["pistol","aim",.34],["pistol","shoot",.21]],angles,center,1.96,"heavy")
	for kind in ["slash","heavy","special","finisher"]:
		var phases:Array={"slash":[.0,.17,.25,.34,.49,.65,.85,1.],"heavy":[.0,.19,.34,.51,.69,.83,1.],"special":[.0,.16,.268,.45,.53,.653,.77,.88,1.],"finisher":[.0,.17,.274,.43,.551,.67,.779,.89,1.]}[kind]
		await _line(kind,_seq("knife",kind,phases),[-1.51,.12,2.65],center,1.96)
	await _line("reverse",_seq("knife","slash",[.0,.17,.25,.34,.49,.65,.85,1.],.82),[-1.51,.12,2.65],center,1.96)
	await _line("stand",[["none","stand",.0],["none","stand",.33],["none","stand",.66]],[.0,1.54],Vector3(0.,.91,0.),1.953,"home")
	body.free()
	quit(1 if failed else 0)
