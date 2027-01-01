## Rehearse the first contacts in a private, tiny world. This viewport has no
## audio, input, save, physics or link to the live camera. Each submitted pose
## gets its own draw before resources can be changed or released. Shared meshes
## survive, but never a rehearsal scene, an actor, a clip, or a combat timer.
extends RefCounted
const Fx=preload("res://combat/impact.gd")
const Practice=preload("res://combat/range_sim.gd")
const Targets=preload("res://combat/range_carriers.gd")
const Operator=preload("res://cast/operator.gd")
const Can=preload("res://cast/quiet_attachment.gd")
const Stores=preload("res://combat/supply_props.gd")
const Debris=preload("res://combat/battery_fx.gd")
const Fabric=preload("res://world/fabric.gd")
const DRILL:=["rifle","smg","pistol","lmg","shotgun","extract","sniper","extract",
	"reload","cover","peek","dodge","slide","guard","slash","parry","carry","sprint"]
var _steps:=3+DRILL.size()

# These textures are held by the session HUD. Build the optic coating and
# warning crosses before the first blink, then draw them off the main screen.
class Mask extends "res://ui/console.gd":
	func _draw()->void:
		var sight=g.hud._sights
		sight.flash(self,Vector2(20.,24.),false,.15,12.)
		sight.flash(self,Vector2(50.,24.),true,.20,12.)
		draw_texture_rect(sight._optic._lens(),Rect2(72.,2.,32.,32.),false)
		for edge:bool in [false,true]:
			draw_texture_rect(g.hud._feather(edge),Rect2(40.*int(edge),34.,40.,18.),false)
		mono("0123456789",2.,43.,16)
		txt("换弹",86.,42.,15,WHITE,0,.0,4)
		sight._ricochet(self,Vector2(105.,13.),{"material":"steel"},.05,1.)
		sight._confirm(self,Vector2(111.,31.),{"zone":"head","killed":true,"armor":false,"broken":false},.06,.7)
		var x:=9.
		for hand in Practice.Arsenal.WEAPONS:
			g.hud._arms.glyph(self,hand,Vector2(x,60.),17.,WHITE,hand=="pistol")
			x+=18.

var _port:SubViewport
var _actor:Operator
var _guard:Operator
var _gun_can:Can
var _plates:Targets
var _sim:Practice
var _bursts:Fx
var _debris:Debris
var _profile:=-1
var _complete:=0
var _lighting:=0
var _family:=0
var _relight:=false
var _position:=0
var _frame:=-1
var _pending:=0
var _retained:Dictionary={}

func progress()->float:
	return 1. if _profile<0 else clampf(float(_position)/_steps,.0,1.)

func close()->void:
	_dispose()
	_retained.clear()
	_complete=0
	_lighting=0

func _dispose()->void:
	if is_instance_valid(_port):_port.free()
	_port=null
	_actor=null
	_guard=null
	_gun_can=null
	_plates=null
	_sim=null
	_bursts=null
	_debris=null
	_frame=-1
	_pending=0
	_position=0
	_profile=-1

func step(g,preview=null)->bool:
	var live=preview if preview!=null else g.fight
	if not is_instance_valid(live) or not live.sparks or DisplayServer.get_name()=="headless" or not RenderingServer.is_render_loop_enabled():
		if _profile>=0:_dispose()
		return true
	return _submit(g,Engine.get_frames_drawn(),live)

func _submit(g,frame:int,live=null)->bool:
	if live==null:live=g.fight
	var tier:int=live.tier
	if _profile>=0 and _profile!=tier:_dispose()
	if _profile<0:
		# Per room: preallocate only that room's fixed presentation budget.
		live.sparks.reserve()
		# Decks with two local fills and the outdoor campaign each introduce
		# a distinct light pass. Only the first visit needs a brief flash.
		var setting:=2 if live.is_operation else 1 if live.scene.has_node("PortFill") else 0
		_family=1<<(3*tier+setting)
		if _lighting&_family:return true
		_relight=bool(_complete&(1<<tier))
		_steps=(3 if tier>=2 else 2) if _relight else 3+DRILL.size()
		_profile=tier
		_open(g,live)
	if _frame==frame:
		# A minimized or explicitly stepped scene can keep running while
		# presentation stops. Never mark an undrawn profile as resident.
		_pending+=1
		if _pending<12:return false
		_dispose()
		return true
	if _position>=_steps:
		_complete|=1<<tier
		_lighting|=_family
		_dispose()
		return true
	_frame=frame
	_pending=0
	if _relight:_light_pass()
	else:_rehearse()
	_position+=1
	_port.render_target_update_mode=SubViewport.UPDATE_ONCE
	return false

func _open(g,live)->void:
	_port=SubViewport.new()
	_port.name="FirstContact"
	_port.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_port.size=Vector2i(128,72)
	_port.msaa_3d=g.get_viewport().msaa_3d
	_port.gui_disable_input=true
	_port.handle_input_locally=false
	_port.world_3d=World3D.new()
	_port.process_mode=Node.PROCESS_MODE_DISABLED
	g.add_child(_port)
	var camera:=Camera3D.new()
	_port.add_child(camera)
	camera.environment=live.camera.environment
	camera.current=true
	camera.look_at_from_position(Vector3(3.,2.1,5.3),Vector3(.0,.96,1.28),Vector3.UP)
	# Preserve the actual key, shadow splits and fill configuration. Concrete
	# under flash uses a different lighting variant in the GL renderer.
	var scene=live.scene
	for light in scene.get_children():
		if light is Light3D:
			var copy:=light.duplicate(0) as Light3D
			_port.add_child(copy)
			copy.transform=light.global_transform
	var mat=scene.get("_paint")
	if mat:
		var kit:=Fabric.new()
		kit.box(Vector3(.0,.6,2.),Vector3(2.,1.2,.42),"747669",Fabric.Finish.STEEL)
		kit.text("07",Vector3(.0,.66,2.22),.38,"ffffff")
		var scene_mesh:=Node3D.new()
		_port.add_child(scene_mesh)
		kit.flush(scene_mesh,mat,scene.get("_print") if scene.get("_print") else scene.get("_ink"))
		for surface in scene_mesh.get_children():surface.layers=2
	if scene.get("_ground"):
		var floor_mesh:=MeshInstance3D.new()
		var slab:=PlaneMesh.new()
		slab.size=Vector2(12.,14.)
		floor_mesh.mesh=slab
		floor_mesh.material_override=scene._ground
		floor_mesh.layers=2
		floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_port.add_child(floor_mesh)
	if _relight:return
	var mask:=Mask.new()
	mask.name="SightGlass"
	mask.g=g
	_port.add_child(mask)

func _hero()->void:
	_actor=Operator.new()
	_port.add_child(_actor)
	_actor.setup("hero",_profile)
	_actor.position=Vector3(.0,.0,4.2)

func _light_pass()->void:
	if _position==0:
		_hero()
		_bursts=Fx.new()
		_port.add_child(_bursts)
		_bursts.setup(_profile,false)
		_bursts.bind_actor(0,_actor)
		_wall_shot()
	else:
		# The impact light expires before the rifle flash. Draw brass in
		# both the intermediate and ambient passes on the high profiles.
		_bursts.tick(.06 if _profile>=2 else .08)

func _wall_shot()->void:
	# Both lamps reach the SAME piece of scenery on a point-blank shot.
	# This is a different light combination from a plate seven metres away.
	_actor.brace_normal=Vector3.BACK
	_actor.corner_weight=1.
	_actor.cover_depth=.6
	_actor.pose("shoot",.09)
	_actor.brace_normal=Vector3.ZERO
	_actor.corner_weight=.0
	_actor.cover_depth=.0
	var origin:=_actor.point("muzzle")
	var end:=Vector3(.5,.8,2.22)
	_bursts.fx("shot",origin,end)
	_bursts.fx("metal",end,origin)
	_bursts.shot({"origin":origin,"point":end,"normal":Vector3.BACK,"weapon":"rifle",
		"material":"steel","zone":"cover","target":-1,"exact":true})
	_bursts.tick(.08)

func _rehearse()->void:
	# Assembly, pose sampling and mesh uploads are separate curtain frames.
	if _position==0:
		_hero()
		_gun_can=Can.new()
		_actor.add_child(_gun_can)
		return
	if _position==1:
		_port.get_node("SightGlass").visible=false
		_guard=Operator.new()
		_port.add_child(_guard)
		_guard.setup("guard",_profile)
		_guard.position=Vector3(-1.39,0.,.0)
		_guard.rotation.y=PI
		_guard.shield(true)
		_guard.pose("guard",.75)
		_retain(_guard._shield.mesh)
		_retain(_guard._art.mesh)
		_retain(_guard._gun.mesh)
		_retain(_guard.face.head.mesh)
		_retain(_guard.face.radio.mesh)
		_plates=Targets.new()
		_port.add_child(_plates)
		_plates.setup(Practice.Survey.STATIONS.size(),true)
		return
	if _position==2:
		_sim=Practice.new()
		_sim.setup(0,1,{},Practice.map(),208)
		_bursts=Fx.new()
		_port.add_child(_bursts)
		_bursts.setup(_profile,false)
		_bursts.survey(_sim.layout)
		_bursts.bind_survey(_sim.space)
		_bursts.bind_actor(0,_actor)
		_bursts.bind_actor(42,_guard)
		_sim.fx.connect(_bursts.fx)
		_sim.shot.connect(_bursts.shot)
		_debris=Debris.new()
		_port.add_child(_debris)
		_debris.setup(_bursts._guide.material_override)
		_plates.present(_sim.foes,false)
		return
	var action:String=DRILL[_position-3]
	if action in Practice.Arsenal.GUNS:
		# A reserve weapon uses the lower-detail mesh even at maximum quality.
		Stores.prime()
		_fire(action)
	elif action=="extract":
		# Draw the flash first, then advance to the return stroke. This also
		# exercises spent cases under ambient lighting without the muzzle lamp.
		var p:=_sim.player
		p.phase=.51
		_actor.pose("shoot",p.phase,1.,p.pitch)
		_bursts.tick(.5*float(Practice.Arsenal.GUNS[p.hand].pose))
	elif action=="peek":_wall_shot()
	else:_action(action)

func _retain(mesh:Mesh)->void:
	# ResourceLoader holds weak references. Keep the small imported weapons
	# resident like the procedurally baked rifles in Operator._equipment.
	if mesh and not mesh.resource_path.is_empty():_retained[mesh.resource_path]=mesh

func _fire(hand:String)->void:
	# Exercise the usual trigger, ballistic solver and shot signals. The
	# only subscribers are this range's score sheet and local visual effects.
	_sim.equip(hand)
	var p:=_sim.player
	var f:Dictionary=_sim.foes[0]
	f.hp=f.max_hp
	f.reset=.0
	f.panel=Practice.Targets.panel(f.pos,.0)
	p.suppressed=hand=="pistol"
	var aim:Vector3=f.pos+Practice.Targets.BODY_CENTER
	var eye:Vector3=p.pos+Vector3(.52,1.7,1.18)
	_sim.set_aim_ray(eye,eye.direction_to(aim))
	_sim.press("attack")
	_sim.tick(_sim.DT,Vector2.ZERO,aim,{"aim":true})
	_actor.weapon(hand)
	_retain(_actor._gun.mesh)
	_actor.rotation.y=p.yaw
	_actor.pose("shoot",p.phase,p.amount,p.pitch)
	_gun_can.present(_actor,p.suppressed,_profile)
	_plates.present(_sim.foes,false)
	_bursts.mark(p,_sim.foes)
	_bursts.tick(.08)

func _action(action:String)->void:
	var blade:=action in ["slash","parry","guard"]
	var hand:="knife" if blade else "rifle"
	_actor.weapon(hand)
	_retain(_actor._gun.mesh)
	_actor.locomotion(Vector2(0.,-6.1) if action=="sprint" else Vector2.ZERO,.31)
	_actor.pose(action,.47)
	var unit:={"uid":0,"action":action,"hand":hand,"pos":_actor.position,"hp":100.}
	var other:={"uid":42,"action":"guard","kind":"shield","hp":90.,"hand":"rifle",
		"pattern":"charge","aim":_actor.position,"pos":_guard.position,"reach":3.3,
		"warning":"red" if blade else "","wind":.7,"trace":true}
	_bursts.mark(unit,[other])
	var a:=_actor.point("hand_r")
	var b:=_guard.point("muzzle")
	match action:
		"reload":
			_bursts.fx("metal",Vector3(.6,.0,3.3),b)
			_bursts.fx("hit",_guard.point("chest"),a)
			_bursts.fx("break",_guard.point("hand_l"),a)
		"cover":
			_bursts.fx("concrete",Vector3(-.7,.5,2.2),b)
			_bursts.fx("glass",Vector3(.82,.9,2.2),b)
			_bursts.fx("head",_guard.point("head"),a)
		"dodge","slide":
			_bursts.fx("dodge",_actor.position,_actor.position+Vector3.FORWARD*3.)
			_bursts.fx("perfect",_actor.position,_actor.position+Vector3.RIGHT)
		"guard":_bursts.fx("guard",a,b)
		"slash":_bursts.fx("parry",a,b)
		"parry":
			_bursts.incoming(b,a,Practice.ENEMY,other)
			_bursts.fx("deflect",a,b)
		"carry":
			_debris.refresh(.033,_port.get_camera_3d(),{},[],{},_profile,false)
			_debris.blast(_guard.position,1.86,Color("ffa563"),.088)
			_debris.finish()
	_bursts.tick(.061)
