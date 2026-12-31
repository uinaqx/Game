## 邵宁's field kit. Geometry shares the cast's expression and joint shaders.
## Only the companion instance wears these meshes. Never edit a loaded patrol mesh.
extends RefCounted

var _interact_pose:=preload("res://front/joint_action.gd").new()
const Jacket=preload("res://cast/quiet_attachment.gd")
var _jacket:Jacket
const Actor=preload("res://cast/operator.gd")
const Fabric=preload("res://world/fabric.gd")
const IVORY:="f8edca"
const INK:="1a282d"
const SEA:="527e76"
const BIND:="375752"
const HAIR:="332825"
const SKIN:="d79a74"
const EAR:=1
const CROP:=2
const PAD:=4
const METAL:=5
const WOOL:=8
const EYE:=11
const MOUTH:=12
const LASH:=13
const BROW:=14
const MARK:=15
const CANVAS:=6
const TAPE:=7
const SHOT_TINT:=Color("70b2ae")

const SECOND_LAYER:=1<<11
var _layer:=0
var _tier:=-1
var _old_mask:=true
var _split:=false
var actor:Actor
var _faces:Dictionary={}
var _coats:Dictionary={}
var _k:Fabric
var _face:=false
var _low:=false

# Millimetres from hip (cloth) or neck (head). Body UVs store joint indices,
# portrait UVs store facial features and side. Alpha stores the fabric finish.
func _part(tag:int,p:Vector3,size:Vector3,tint:String,edge:float=.0,twist:float=.0,detail:int=0)->void:
	var sheet:=_k.layer
	var start:=sheet.points.size()
	_k.orient(p*.001,Basis(Vector3.BACK,twist))
	_k.box(Vector3.ZERO,size*.001,tint,0 if _face else detail*16,edge*.001 if not _low or edge>6. else .0)
	_k.pop()
	var uv:=Vector2(tag,detail if _face else tag)
	for i in range(start,sheet.points.size()):
		sheet.uv[i]=uv

# The guard's stock boom is shaped for a mask. Bend Shao's microphone
# around the exposed cheek, leaving his mouth clear in dialogue shots.
func _headset()->void:
	for s in [-1,1]:
		_part(PAD,Vector3(s*181,167,-6),Vector3(23,94,46),INK,4.)
		_part(METAL,Vector3(s*186,169,-6),Vector3(21,46,28),"778886",3.)
		_part(PAD,Vector3(s*192,96,-12),Vector3(36,96,86),"0e151e",7.)
		_part(METAL,Vector3(s*211,93,-12),Vector3(22,77,66),"465761",3.)
		_part(PAD,Vector3(s*223,98,-12),Vector3(9,51,46),INK,3.)
		_part(7,Vector3(s*228,102,-12),Vector3(3,8,22),"87d9b9",1.)
		if not _low:
			for z in [-23,-12,-1]:
				_part(PAD,Vector3(s*228,87,z),Vector3(3,11,5),"0e151e",1.)
	var sheet:=_k.layer
	var start:=sheet.points.size()
	_k.beam(Vector3(.206,.066,-.038),Vector3(.185,.048,-.163),.013,.013,"344756")
	_k.beam(Vector3(.19,.048,-.158),Vector3(.105,.029,-.172),.013,.013,"344756")
	for i in range(start,sheet.points.size()):
		sheet.uv[i]=Vector2(METAL,0)
	_part(PAD,Vector3(206,66,-44),Vector3(23,24,26),INK,4.)
	_part(PAD,Vector3(91,28,-172),Vector3(53,25,26),INK,5.)
	if not _low:
		_part(METAL,Vector3(116,29,-172),Vector3(7,20,22),"647775",1.)
		for x in [80,90,100]:
			_part(PAD,Vector3(x,28,-185),Vector3(5,11,3),"0e151e")

func _portrait()->ArrayMesh:
	_face=true
	_k=Fabric.new()
	_k.layer=_k.fine
	# Open face, slightly arched brow, warm cheek and two strips of tape.
	_part(0,Vector3(0,102,-4),Vector3(337,298,284),SKIN,10.)
	for s in [-1,1]:
		_part(EAR,Vector3(s*176,84,-10),Vector3(32,78,49),"bc785b",5.)
		_part(EYE,Vector3(s*68,105,-148),Vector3(66,47,5),"ede4d6",1.4,.0,s)
		_part(LASH,Vector3(s*68,127,-151),Vector3(69,6,4),HAIR,.7,.0,s)
		_part(BROW,Vector3(s*62,154,-151),Vector3(64,12,8),HAIR,1.,s*.11,s)
		_part(BROW,Vector3(s*101,155,-151),Vector3(21,9,7),HAIR,.5,-s*.15,s)
	for i in 10:
		_part(MOUTH,Vector3((i-4.5)*7.6,18,-148),Vector3(7.6,8,4),"522e2b")
	_part(MARK,Vector3(-113,55,-147),Vector3(46,14,3),"e6c496",1.,-.26)
	if not _low:
		_part(MARK,Vector3(-113,55,-149),Vector3(17,15,2),"ffe3b9",.0,-.26)
		_part(MARK,Vector3(-76,65,-147),Vector3(7,5,2),"885043")
	# Hair short at the ears and squared off at the neck, below a soft field cap.
	_part(CROP,Vector3(0,99,100),Vector3(354,263,111),HAIR,10.)
	for s in [-1,1]:
		_part(CROP,Vector3(169*s,147,-55),Vector3(21,138,150),"41322d",4.)
		_part(CROP,Vector3(171*s,88,69),Vector3(19,153,81),"463630",4.)
		_part(CROP,Vector3(140*s,188,-145),Vector3(43,53,24),"48352b",3.,s*.22)
		if not _low:
			for i in 3:
				_part(CROP,Vector3(s*(43+i*40),-18+i*4,151),Vector3(39,44,15),"3d3029",2.,-.08)
	_part(WOOL,Vector3(0,236,2),Vector3(367,114,339),BIND,16.)
	_part(WOOL,Vector3(-4,277,7),Vector3(345,54,318),SEA,18.)
	_part(WOOL,Vector3(-4,302,8),Vector3(262,13,247),SEA,5.)
	_part(WOOL,Vector3(0,217,1),Vector3(377,59,348),"619289",7.)
	_part(WOOL,Vector3(0,190,1),Vector3(377,10,350),"365651",3.)
	_part(WOOL,Vector3(0,193,-184),Vector3(356,17,100),BIND,5.)
	_part(WOOL,Vector3(0,200,-198),Vector3(340,7,80),SEA,3.)
	for s in [-1,1]:
		_part(WOOL,Vector3(s*19,222,-174),Vector3(21,37,6),IVORY,1.,-.24)
		_part(WOOL,Vector3(s*32,217,176),Vector3(35,58,6),IVORY,1.,.24)
		_part(WOOL,Vector3(s*191,217,60),Vector3(5,56,29),IVORY)
		_part(WOOL,Vector3(s*191,217,105),Vector3(5,56,29),IVORY)
	_headset()
	if not _low:
		for i in range(-4,5):
			_part(WOOL,Vector3(38*i,277,167),Vector3(5,27,5),"456962",1.)
	return _k.layer.mesh()

func _coat(source:Mesh)->ArrayMesh:
	var channels:=source.surface_get_arrays(0)
	_k=Fabric.new()
	_k.layer=_k.fine
	var sheet:=_k.layer
	sheet.points=channels[Mesh.ARRAY_VERTEX]
	sheet.normals=channels[Mesh.ARRAY_NORMAL]
	sheet.uv=channels[Mesh.ARRAY_TEX_UV]
	sheet.idx=channels[Mesh.ARRAY_INDEX]
	var colors:PackedColorArray=channels[Mesh.ARRAY_COLOR]
	# Keep baked occlusion, the glove finish, steel hardware and the rifle.
	for i in colors.size():
		var c:=colors[i]
		if roundi(c.a*16.)==3:
			c*=Color(1.24,1.26,1.22)
		elif c.r>c.g*1.43:
			c=Color(Color(IVORY),c.a)
		elif c.g>c.b*1.025 and c.r>c.b*.84:
			c*=Color(.76,1.31,1.42)
		colors[i]=c
	sheet.colors=colors
	_face=false
	for s in [-1,1]:
		var arm:=3 if s<0 else 9
		# A broad cloth band below the existing thin reflective stripe.
		_part(arm,Vector3(228*s,302,0),Vector3(168,36,184),"e7e4d7",2.,0.,CANVAS)
		if not _low:
			_part(arm,Vector3(312*s,302,32),Vector3(5,36,18),"bdbdb2",1.,0.,CANVAS)
			_part(arm,Vector3(316*s,302,31),Vector3(4,24,9),"d6d3c7",1.,0.,CANVAS)
		_part(arm,Vector3(228*s,439,99),Vector3(136,71,9),BIND,3.)
		for t in [-1,1]:
			_part(arm,Vector3(228*s+23*t,439,105),Vector3(22,58,6),IVORY,1.,.28,TAPE)
	# Compact equipment bag and quick-grab strap, twin reflective tapes and
	# right-offset radio whip. All sewn to the moving rear plate, joint 1.
	_part(1,Vector3(0,310,221),Vector3(239,228,43),BIND,7.)
	_part(1,Vector3(0,310,241),Vector3(218,208,26),SEA,5.)
	_part(1,Vector3(0,351,256),Vector3(225,98,11),INK,3.)
	for s in [-1,1]:
		_part(1,Vector3(s*32,351,263),Vector3(33,78,6),IVORY,1.,.28,TAPE)
		_part(1,Vector3(s*72,452,191),Vector3(25,73,24),BIND,3.)
		_part(1,Vector3(s*74,259,256),Vector3(29,88,12),BIND,2.)
		_part(1,Vector3(s*74,259,264),Vector3(34,27,8),INK,2.)
	_part(1,Vector3(0,482,191),Vector3(161,22,24),BIND,3.)
	_part(1,Vector3(133,385,200),Vector3(49,171,56),INK,4.)
	_part(1,Vector3(136,520,211),Vector3(15,117,16),INK,2.,-.065)
	_part(1,Vector3(147,643,211),Vector3(8,151,9),INK,1.,-.09)
	_part(1,Vector3(154,717,211),Vector3(12,25,12),IVORY,2.)
	if not _low:
		_part(1,Vector3(133,475,211),Vector3(29,22,31),"566769",2.)
		_part(1,Vector3(134,488,211),Vector3(24,8,23),INK,1.)
		_part(1,Vector3(134,475,184),Vector3(20,18,18),INK,2.)
		for i in 5:
			_part(1,Vector3(135,381+i*12,229),Vector3(30,6,5),"425652",1.)
		_part(1,Vector3(134,453,229),Vector3(18,8,5),"8fe9c3",1.,0.,4)
		_part(1,Vector3(0,282,256),Vector3(103,6,4),BIND)
		_part(1,Vector3(0,254,256),Vector3(56,29,5),BIND)
		for x in [-12,12]:
			_part(1,Vector3(x,254,259),Vector3(8,14,3),IVORY)
	var result:=sheet.mesh()
	result.custom_aabb=source.custom_aabb
	return result

func _dress()->void:
	_layer=0
	_low=actor._low
	if not _coats.has(_low):
		_coats[_low]=_coat(actor._art.mesh)
		_faces[_low]=_portrait()
		_k=null
	actor._art.mesh=_coats[_low]
	actor.face.head.mesh=_faces[_low]
	actor.face.earpiece(false)
	actor.face._unmasked=true

# The switch stays fixed in world space while the head, torso and elbow
# move. The free hand keeps the barrel down and away from the cabinet.
func _operate(a:Dictionary)->void:
	actor.chest_turn=Vector3.ZERO
	if a.reach<=.0 or not a.handle.is_finite():
		actor.release_grip(true)
		actor.release_grip(false)
		return
	var w:float=a.reach
	var tilt:float=clampf(1.61-a.handle.y,.12,.62)
	actor.chest_turn.x=-.22*tilt*w
	actor.head_turn.x=-.68*tilt*w
	var root:=actor.global_transform
	var rest:=Transform3D(Basis.from_euler(Vector3(-.15,-.31,1.27)),Vector3(-.16,1.27,-.44))
	var hand:=Transform3D(root.basis*Basis.from_euler(Vector3(-.17,.12,1.38)),a.handle)
	actor.grip(true,(root*rest).interpolate_with(hand,w),.31+.47*w,root.basis*Vector3(-.93,-.88,.07))
	var gun:=Transform3D(Basis.from_euler(Vector3(-1.26,-.23,-.24)),Vector3(.284,1.14,-.198))
	actor.grip(false,root*gun,.92)

func _layers(node:Node,mask:int)->void:
	if node is MeshInstance3D:node.layers=mask
	for child in node.get_children():_layers(child,mask)

func present(stage,dt:float,rounds:Array,local:bool=false)->void:
	var a:Dictionary=stage.sim.ally
	if not is_instance_valid(actor) or actor.get_parent()!=stage:
		_jacket=null
		actor=Actor.new()
		actor.name="ShaoNing"
		stage.add_child(actor)
		_tier=-1
	# The actor shares geometry at tiers 2 and 3 but its shader does not.
	if _tier!=stage.tier:
		_tier=stage.tier
		actor.setup("guard",_tier)
		_dress()
	if _layer==0 or not rounds.is_empty():stage.sparks.bind_actor(a.uid,actor)
	if actor.loadout!=a.hand:
		actor.weapon(a.hand)
		_layer=0
	actor.position=a.pos
	actor.rotation.y=a.yaw
	actor.flash=.0 if stage.reduced else minf(.18,a.hit*1.36)
	actor.combat_pose=a
	actor.stain=1.-a.hp/a.max_hp
	actor.mood="anguish" if a.down else "alert" if a.talk>.0 else ""
	actor.head_turn=Vector3(.0,a.scan,.0)
	actor.gaze.x=a.scan*2.3
	actor.cover_depth=1. if a.in_cover else .0
	_operate(a)
	actor.blink=1.-smoothstep(.0,.068,absf(fposmod(a.clock,3.91)-2.7))
	actor.locomotion(a.stride,a.walk)
	actor.shoulder(a.mount)
	actor.magazine(a.ammo==0,a.reload_saved)
	if dt>.0:actor.blend_step(dt)
	_interact_pose.pose(actor,stage.sim,1,dt)
	actor.pose(a.action,a.phase,a.amount,a.pitch,(.45+.25*sin(a.talk*21.)) if a.talk>.0 else .0)
	if not _jacket and a.get("suppressed",false) and a.hand=="pistol":
		_jacket=Jacket.new()
		actor.add_child(_jacket)
	if _jacket:
		_jacket.present(actor,a.get("suppressed",false),stage.tier)
		if _jacket.visible and _jacket._jacket:_jacket._jacket.layers=SECOND_LAYER if local else 1
	# Keep the player sight picture clear if the camera backs through a teammate.
	var lens:Camera3D=stage.camera
	var eye:=lens.global_position
	var chest:Vector3=a.pos+Vector3.UP*(.85 if a.down else 1.25)
	var rel:Vector3=chest-eye
	var depth:float=-rel.dot(lens.global_basis.z)
	var hero:Vector3=stage.sim.player.pos+Vector3.UP*1.4
	var closest:=Geometry3D.get_closest_point_to_segment(chest,eye,hero)
	var crosses:=depth<1.95 and closest.distance_to(chest)<.5
	if stage.sim.aiming and depth>.0 and depth<12.:
		var offset:=rel+lens.global_basis.z*depth
		crosses=crosses or (absf(offset.y)<.78 and offset.slide(Vector3.UP).length()<.46)
	# A shared visibility flag would also remove the second player's body
	# on their own screen. Clip only the first shoulder camera in split view.
	var show:=rel.length_squared()>.55 and not crosses
	var mask:=SECOND_LAYER if local else 1
	if _split!=local:
		if local:_old_mask=lens.get_cull_mask_value(12)
		else:lens.set_cull_mask_value(12,_old_mask)
		_split=local
	if _layer!=mask:
		_layers(actor,mask)
		_layer=mask
	if local:lens.set_cull_mask_value(12,show)
	actor.visible=local or show
	for hit in rounds:
		stage.sparks.fx("shot",hit.origin,hit.point,SHOT_TINT)
		if hit.get("partner",false) and stage.sparks.has_method("shot"):stage.sparks.shot(hit)
		# These two report names are reserved for player gun events on the
		# cue bus. Send only their dry reports to the shared acoustic scene.
		if hit.weapon in ["sniper","shotgun"] and "field_audio" in stage:
			stage.field_audio._sound(hit.weapon,.85,1.018)
	rounds.clear()
