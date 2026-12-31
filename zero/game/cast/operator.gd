## Joint-space character for the combat, traversal and cinematic cameras.
## All animation is posed explicitly. Root movement belongs to the simulation.
extends Node3D

const Armory=preload("res://cast/armory.gd")
static var _equipment:=[{},{}]
const Motion=preload("res://cast/op_motion.gd")
const Reaction=preload("res://combat/reaction.gd")
const Portrait=preload("res://cast/face.gd")
const Surface=preload("res://cast/op_field.gdshader")
# Store paths in the catalogue. The active rigs share loaded meshes through
# ResourceLoader, and their inactive costumes can leave memory on a cut.
const BODIES={
	"hero":"res://cast/op_hero.res", "bare":"res://cast/op_hero.res",
	"guard":"res://cast/op_guard.res", "heavy":"res://cast/op_heavy.res",
	"chief":"res://cast/op_chief.res", "doctor":"res://cast/op_doctor.res",
	"home":"res://cast/op_home.res", "commander":"res://cast/op_commander.res",
	"civil":"res://cast/op_civil.res"
}
const WEAPONS={"rifle":"res://cast/op_rifle.res","knife":"res://cast/op_knife.res",
	"pistol":"res://cast/op_pistol.res"}
const LOW_BODIES={
	"hero":"res://cast/op_hero_low.res","bare":"res://cast/op_hero_low.res",
	"guard":"res://cast/op_guard_low.res", "heavy":"res://cast/op_heavy_low.res",
	"chief":"res://cast/op_chief_low.res"
}
const LOW_WEAPONS={"rifle":"res://cast/op_rifle_low.res","knife":"res://cast/op_knife_low.res",
	"pistol":"res://cast/op_pistol_low.res"}
const BARRIER="res://cast/op_shield.res"
const SHOULDER_Y:=.465
const SHOULDER_X:=.208
const UPPER_ARM:=.308
const LOWER_ARM:=.264
const THIGH:=.448
const SHIN:=.442
const HIP_X:=.092
const ANKLE:=.084
const ATLAS:=Vector3(0,.607,-.016)
const INDEX:=[
	"hip","chest","head",
	"shoulder_l","elbow_l","wrist_l","fingers_l","tips_l","thumb_l",
	"shoulder_r","elbow_r","wrist_r","fingers_r","tips_r","thumb_r",
	"thigh_l","knee_l","foot_l","thigh_r","knee_r","foot_r",
	"coat_l","coat_r","weapon","magazine","slide","shield"
]
var face
var bones:Dictionary={}
var role:="hero"
var quality:=1
var loadout:="none"
var head_turn:=Vector3.ZERO
var chest_turn:=Vector3.ZERO
var blink:=0.
var mood:=""
var gaze:=Vector2.ZERO
var flash:=0.
var charging:=.0
var rapid_fire:=false
var corner_weight:=.0
var cover_depth:=.0
var chain_pull:=.0
var brace_normal:=Vector3.ZERO
var brace_fold:=false
var shell_cast:=-1.
var combat_pose:Dictionary={}
var stain:=.0:
	set(v):
		stain=clampf(v,0.,1.)
		if _material:_material.set_shader_parameter("stain",stain)
var cutline:=2.:
	set(v):
		cutline=v
		if _material:_material.set_shader_parameter("cutline",v)
		if face!=null:face.cutline=v
var reveal_from:=-2.:
	set(v):
		reveal_from=v
		if _material:_material.set_shader_parameter("reveal_from",v)
		if face!=null:face.reveal_from=v
var _art:MeshInstance3D
var _shield:MeshInstance3D
var _gun:MeshInstance3D
var _material:ShaderMaterial
var _skin:=PackedVector4Array()
var _targets:Dictionary={}
var _m:=Motion.new()
var _character_scale:=1.
var _low:=false
var _action:=""
var _previous_weapon:=""
var _swap_from:=""
var _swap_pose:Dictionary={}
var _draw_time:=.0
const SWAP_SPAN:=.22
const READY:=["carry","idle","stand","aim","run","back","strafe_l","strafe_r","sprint"]
const MOVES:=["run","back","strafe_l","strafe_r"]
var _support_origin:=Vector3.ZERO
var _progress:=.0
var _next_dt:=-1.
var _blend_time:=.0
var _blend_span:=.0
var _blend_start:Dictionary={}
var _hip:=Transform3D.IDENTITY
var _arms:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var _frame:=Transform3D.IDENTITY
var _rig:Array[Transform3D]=[]
var _origins:Array[Vector3]=[]

func _draw_node(n:String)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.name=n
	obj.material_override=_material
	# The GPU moves the bind-pose vertices a metre above their imported
	# bounds and rotates the body onto the floor in scripted shots.
	obj.custom_aabb=AABB(Vector3(-1.16,-.24,-1.41),Vector3(2.32,2.53,2.79))
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	add_child(obj)
	return obj

func setup(id:String,level:int=1)->void:
	combat_pose={}
	cover_depth=.0;corner_weight=.0;brace_normal=Vector3.ZERO;brace_fold=false
	_m.mount=1.
	role=id if BODIES.has(id) else "hero"
	quality=clampi(level,0,2)
	_low=quality==0 or (quality==1 and role in ["guard","heavy"])
	_action=""
	_next_dt=-1.
	_blend_start.clear()
	_character_scale=.941 if role in ["doctor","home"] else 1.
	_m.character_scale=_character_scale
	_m.empty=false
	_m.banked=.0
	_m.live_ammo=false
	_m.gait.reset()
	_swap_from=""
	_swap_pose.clear()
	_previous_weapon=""
	_targets.clear()
	head_turn=Vector3.ZERO
	chest_turn=Vector3.ZERO
	blink=0.
	flash=0.
	charging=.0
	rapid_fire=false
	locomotion(Vector2.ZERO,.0)
	shield(false)
	mood=""
	if _art==null:
		_material=ShaderMaterial.new()
		_material.shader=Surface
		_art=_draw_node("Uniform")
		_gun=_draw_node("Equipment")
		_rig.resize(INDEX.size())
		_skin.resize(INDEX.size()*3)
		_bind()
	_material.set_shader_parameter("cutline",cutline)
	_material.set_shader_parameter("reveal_from",reveal_from)
	_material.set_shader_parameter("stain",stain)
	_material.set_shader_parameter("detail",float(clampi(level,0,3)))
	_material.set_shader_parameter("cloth_dye",Portrait.dye(role))
	_material.set_shader_parameter("omit_right_hand",false)
	_art.mesh=load(LOW_BODIES[role] if _low and LOW_BODIES.has(role) else BODIES[role])
	if face!=null:face.free()
	face=null
	face=Portrait.new()
	add_child(face)
	face.setup("bare" if role=="civil" else role,level)
	face.cutline=cutline
	face.reveal_from=reveal_from
	weapon("rifle" if role in ["hero","guard","heavy","chief"] else "none")
	pose("idle",0.)
	# Assigning the initial equipment is not a drawn weapon change.
	_previous_weapon=""

func _bind()->void:
	_origins.resize(INDEX.size())
	_origins.fill(Vector3.ZERO)
	_origins[2]=ATLAS
	for side in 2:
		var s:=float(2*side-1)
		var j:=3+6*side
		var x:=SHOULDER_X*s
		_origins[j]=Vector3(x,SHOULDER_Y,0)
		_origins[j+1]=Vector3(x,SHOULDER_Y-UPPER_ARM,0)
		_origins[j+2]=Vector3(x,SHOULDER_Y-UPPER_ARM-LOWER_ARM,0)
		_origins[j+3]=Vector3(x,-.192,0)
		_origins[j+4]=Vector3(x,-.236,0)
		_origins[j+5]=Vector3(x-.022*s,-.16,-.041)
		var k:=15+3*side
		_origins[k]=Vector3(s*HIP_X,0,0)
		_origins[k+1]=Vector3(s*HIP_X,-THIGH,0)
		_origins[k+2]=Vector3(s*HIP_X,-THIGH-SHIN,0)
		_origins[21+side]=_origins[k]

func weapon(kind:String)->void:
	loadout=kind if WEAPONS.has(kind) or Motion.Sight.is_long(kind) else "none"
	if _gun==null:return
	_show_weapon(loadout)

func _show_weapon(kind:String)->void:
	_gun.visible=kind!="none"
	if not _gun.visible:return
	if WEAPONS.has(kind):
		_gun.mesh=load(LOW_WEAPONS[kind] if _low else WEAPONS[kind])
		return
	var models:Dictionary=_equipment[int(_low)]
	if not models.has(kind):models[kind]=Armory.new().bake_weapon(kind,_low)
	_gun.mesh=models[kind]

func magazine(empty:bool,banked:float)->void:
	_m.empty=empty
	_m.banked=banked
	_m.live_ammo=true

func shoulder(weight:float)->void:
	_m.mount=clampf(weight,-1.,1.)

func settled()->bool:
	return _blend_start.is_empty() and _swap_from.is_empty() and _progress>=1. and _action in ["death","down"]

func shield(active:bool)->void:
	_m.shield=active
	if active and _shield==null:
		_shield=_draw_node("BallisticPlate")
		_shield.mesh=load(BARRIER)
	if _shield:_shield.visible=active

func locomotion(local_velocity:Vector2,phase:float,compression:float=.0,platform:Vector3=Vector3.ZERO)->void:
	_support_origin=platform
	_m.compression=clampf(compression,.0,1.)
	_m.travel=local_velocity
	_m.travel_time=fposmod(phase,1.)

func _world()->Transform3D:
	return global_transform if is_inside_tree() else transform

func point(key:String)->Vector3:
	var local:Transform3D=bones.get(key,Transform3D.IDENTITY)
	return _world()*local.origin

## Optional pole is a world direction, not a point. Useful when a sleeve
## must pass a prop on one particular side in a close-up.
func grip(left:bool,target:Transform3D,closure:float=1.,pole:Vector3=Vector3.ZERO)->void:
	_targets[0 if left else 1]=[target,clampf(closure,0.,1.),pole]

func release_grip(left:bool)->void:
	_targets.erase(0 if left else 1)

func _bone(j:int,b:Basis,p:Vector3)->void:
	_rig[j]=Transform3D(b,p)

func _relative(j:int,parent:int,rotation:Basis)->void:
	var r:=_rig[parent]
	_rig[j]=Transform3D(r.basis*rotation,r*(_origins[j]-_origins[parent]))

## Two-bone analytical IK in hip space. Bend plane follows a pole rather
## than clamping elbow/knee angles, preserving planting and prop contacts.
func _limb(j:int,a:Vector3,end:Vector3,pole:Vector3,la:float,lb:float)->Vector3:
	var d:=end-a
	var reach:=d.length()
	var dir:=d/reach if reach>.00001 else Vector3.DOWN
	reach=clampf(reach,absf(la-lb)+.002,la+lb-.00015)
	var arc:=(la*la-lb*lb+reach*reach)/(2.*reach)
	var normal:=pole-dir*pole.dot(dir)
	if normal.length_squared()<.000001:
		normal=dir.cross(Vector3.UP if absf(dir.y)<.97 else Vector3.RIGHT)
	var joint:=a+dir*arc+normal.normalized()*sqrt(maxf(.00001,la*la-arc*arc))
	var tip:=a+dir*reach
	_bone(j,Basis(Quaternion(Vector3.DOWN,(joint-a).normalized())),a)
	_bone(j+1,Basis(Quaternion(Vector3.DOWN,(tip-joint).normalized())),joint)
	return tip

func _leg(side:int)->void:
	var j:=15+3*side
	var socket:=_m.pelvis*_origins[j]
	var heel:Transform3D=_m.feet[side]
	var ankle:=_limb(j,socket,heel.origin,_m.knees[side],THIGH,SHIN)
	if _m.gait.moving:
		# Project the lateral axis onto each segment. This keeps the knee
		# armour facing forward as the shin passes through horizontal.
		var axis:=Vector3(1.,0.,_m.knees[side].x).normalized()
		for k in [j,j+1]:
			var y:=_rig[k].basis.y
			var z:=axis.cross(y).normalized()
			_rig[k].basis=Basis(y.cross(z),y,z)
	_bone(j+2,heel.basis,ankle)
	_bone(21+side,_rig[j].basis,socket)

func _arm(side:int,s:float)->void:
	var j:=3+6*side
	var shoulder:=_rig[1]*_origins[j]
	var handle:Transform3D=_m.hands[side]
	var curl:float=_m.curls[side]
	var pole:Vector3=_m.poles[side]
	if side==1 and _m.bolt_hand>.0:
		handle=_m.lever_grip()
		curl=1.-.27*_m.bolt_hand-.43*sin(_m.bolt_hand*PI)
	if _targets.has(side):
		var obj:Transform3D=_targets[side][0]
		var local:=(_world()*_frame*_hip).affine_inverse()
		handle=local*obj
		var guide:Vector3=_targets[side][2]
		if not guide.is_zero_approx():pole=local.basis*guide
		handle.basis=handle.basis.orthonormalized()
		curl=_targets[side][1]
	var offset:=handle.basis*Vector3(s*.034,0,.077)
	var wrist:=_limb(j,shoulder,handle.origin+offset,pole,UPPER_ARM,LOWER_ARM)
	var palm:=handle.basis*Basis(Vector3.RIGHT,PI*.5)
	_bone(j+2,palm,wrist)
	_relative(j+3,j+2,Basis(Vector3.BACK,-s*curl*1.17))
	_relative(j+4,j+3,Basis(Vector3.BACK,-s*curl*1.38))
	_relative(j+5,j+2,Basis.from_euler(Vector3(-.35*curl+.22,-.13*s,s*(.11-.51*curl))))
	handle.origin=wrist-offset
	_arms[side]=handle

func _publish()->void:
	var xf:=_frame*_hip
	for j in INDEX.size():
		var xform:=xf*_rig[j]
		bones[INDEX[j]]=xform
		var b:=xform.basis
		var d:=xform.origin-b*_origins[j]
		var k:=j*3
		_skin[k]=Vector4(b.x.x,b.y.x,b.z.x,d.x)
		_skin[k+1]=Vector4(b.x.y,b.y.y,b.z.y,d.y)
		_skin[k+2]=Vector4(b.x.z,b.y.z,b.z.z,d.z)
	_material.set_shader_parameter("joints",_skin)
	var trigger:=loadout=="pistol" or Motion.Sight.is_long(loadout)
	_material.set_shader_parameter("trigger",_m.curls[1]*(1.-_m.bolt_hand) if trigger and not _targets.has(1) else .0)
	_material.set_shader_parameter("flash",clampf(flash,0.,1.))
	bones.hand_l=xf*_arms[0]
	bones.hand_r=xf*_arms[1]
	bones.neck=bones.head
	bones.eyes=bones.head*Transform3D(Basis.IDENTITY,Motion.EYE_LINE)
	bones.chest=bones.chest*Transform3D(Basis.IDENTITY,Vector3(0,.359,-.018))
	var tip:=Motion.Sight.tip(loadout)
	bones.muzzle=bones.weapon*Transform3D(Basis.IDENTITY,tip)
	bones.blade=bones.weapon*Transform3D(Basis.IDENTITY,Vector3(0,.271,0))

## Optional at run time, explicitly disabled for direct seeking/snapping in
## cinematic shots. Interpolate targets BEFORE IK so wrists keep their reach
## and the rifle never drifts away from the firing hand.
func blend_step(delta:float)->void:
	_next_dt=clampf(delta,0.,.125)

func _transition(action:String,p:float,amount:float)->void:
	var timed:=_next_dt>=0.
	var cycle:=action in READY or action in ["guard","sit","cover","drag","dragged"]
	var changed:=_previous_weapon!="" and _previous_weapon!=loadout
	var change:=(action!=_action and not (action in MOVES and _action in MOVES)) or (not cycle and p+.25<_progress) or changed
	if action in ["carry","aim","guard","idle","reload","cover"] and action==_action:
		change=change or ((_m.travel.length_squared()>.0043)!=_m.gait.moving)
	if not _swap_from.is_empty() and (not timed or action not in READY or changed):
		_swap_from=""
		_swap_pose.clear()
		_show_weapon(loadout)
	if timed and changed and action in READY and _previous_weapon!="none" and loadout!="none":
		_swap_from=_previous_weapon
		_swap_pose=_m.capture()
		_draw_time=.0
		_show_weapon(_swap_from)
	if timed and change and not _action.is_empty():
		_blend_start=_m.capture()
		_blend_time=0.
		_blend_span=.121 if action in READY and action!="stand" else .085
		if _m.gait.moving and _m.travel.length_squared()<=.0043 and action in READY:_blend_span=.194
		if _action=="sprint" and action=="aim" and amount>.95:_blend_span=.072
		if action in ["hurt","parry","dodge","slide"]:_blend_span=.046
		if action in ["fall","land"]:_blend_span=.071
		if action=="jump":_blend_span=.128
		if _action in ["jump","fall","land"] and action in MOVES:_blend_span=.068
	if not timed or _previous_weapon.is_empty() or action=="shoot" or not _swap_from.is_empty():_blend_start.clear()
	_action=action
	_progress=p
	_previous_weapon=loadout

func _mix()->void:
	if not _swap_from.is_empty():
		var previous:=_draw_time
		_draw_time+=_next_dt/SWAP_SPAN
		if previous<.38 and _draw_time>=.38:_show_weapon(loadout)
		if _draw_time<1.:_m.switch_pose(_swap_from,_draw_time,_swap_pose)
		else:
			_swap_from=""
			_swap_pose.clear()
	elif not _blend_start.is_empty():
		_blend_time+=_next_dt
		var weight:=smoothstep(.0,_blend_span,_blend_time)
		if _action in ["slash","heavy","special","finisher"]:
			weight=maxf(weight,smoothstep(.0,.25,_progress))
		if _action in ["shoot","hurt","parry"]:
			weight=maxf(weight,smoothstep(.0,.099,_progress))
		if weight<.999:_m.mix_with(_blend_start,weight)
		else:_blend_start.clear()
	_next_dt=-1.

func pose(action:String,phase:float,amount:float=1.,pitch:float=0.,mouth:float=0.)->void:
	if _art==null:setup(role,quality)
	_transition(action,phase,amount)
	_frame=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*_character_scale),Vector3.ZERO)
	_m.gait.step((_world()*_frame).translated(-_support_origin),_next_dt)
	if _next_dt>=.0 and role=="hero" and action in ["aim","shoot"] and _m._action in ["aim","shoot"]:
		amount=move_toward(_m._a,amount,3.35*_next_dt)
	if action=="drag":
		# Bring the raised boot down on a stop, even if the distance clock
		# pauses halfway through its swing. Keep the stance foot stationary.
		var moving:=float(_m.travel.length_squared()>.0043)
		_m.drag_step=1. if _next_dt<.0 else move_toward(_m.drag_step,moving,_next_dt*8.)
	_m.rapid_fire=rapid_fire
	_m.sample(action,clampf(phase,0.,1.),amount,clampf(pitch,-1.45,1.45),loadout,role)
	if cover_depth>.0 and (action in ["guard","reload"] or (brace_normal!=Vector3.ZERO and action in ["aim","shoot"])):_m.shelter(cover_depth)
	if absf(corner_weight)>.001 and action in ["aim","shoot","guard"]:_m.peek(corner_weight)
	if shell_cast>=.0 and action!="drag":_m.throw_shell(shell_cast)
	if not combat_pose.is_empty() and action!="dragged":Reaction.pose(_m,combat_pose)
	_mix()
	if brace_fold and brace_normal!=Vector3.ZERO and action in ["guard","reload","shoot","aim"]:
		_m.fold_against_wall(brace_normal)
	_m.ammo_pose()
	if charging>.0 and loadout=="rifle":_m.slide.origin.z=.044*clampf(charging,.0,1.)
	_m.gait.finish(_m)
	if chain_pull>.0:
		# Sink the pelvis under load while both feet stay planted for IK.
		var sink:=Vector3.UP*(.084*chain_pull)
		_m.hip-=sink
		for side in 2:_m.feet[side].origin+=_m.rotation.inverse()*sink
	_hip=Transform3D(_m.rotation,_m.hip)
	_rig[0]=Transform3D(_m.pelvis,Vector3.ZERO)
	_bone(1,_m.chest*Basis.from_euler(chest_turn),Vector3.ZERO)
	_bone(2,Basis.from_euler(chest_turn)*_m.head*Basis.from_euler(head_turn),_rig[1]*ATLAS+_m.head_shift)
	_leg(0)
	_leg(1)
	_arm(0,-1.)
	_arm(1,1.)
	# During the bolt stroke the shoulder and fore-end support the rifle
	# while the firing hand follows the knob instead of carrying the stock.
	_rig[23]=_m.hands[1] if _m.bolt_hand>.0 and not _targets.has(1) else _arms[1]
	_rig[24]=_rig[23]*_m.mag
	_rig[25]=_rig[23]*_m.slide
	_rig[26]=_arms[0]
	_publish()
	if face!=null:
		face.transform=bones.head
		face.flash=flash
		face.act(mood if not mood.is_empty() else _m.mood,phase*3.,clampf(mouth,0.,1.),blink,gaze)
