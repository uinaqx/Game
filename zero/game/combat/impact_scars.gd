## A fixed-size ring of surface-aligned perforations. No per-mark nodes,
## timers or resubmission. Trailing slots shade feet and brass near the floor.
extends MultiMeshInstance3D

const SURFACE=preload("res://combat/impact_surface.gd")
const Cases=preload("res://combat/impact_cases.gd")
const SCAR=preload("res://combat/impact_scar.gdshader")
const CAPACITY:=[8,24,44]
const MAX_RIGS:=24
var _count:=0
var _next:=0
var _used:=0
var _positions:=PackedVector3Array()
var _contact_height:=.013

func setup(atlas:Texture2D,level:int)->void:
	if not multimesh:
		var mat:=ShaderMaterial.new()
		mat.shader=SCAR
		mat.set_shader_parameter("mask_atlas",atlas)
		material_override=mat
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		multimesh=MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data=true
		multimesh.mesh=QuadMesh.new()
	if _positions.size()!=CAPACITY[level]:
		clear()
		multimesh.instance_count=CAPACITY[level]+4*MAX_RIGS+(Cases.LIMITS[level] if level>0 else 0)
		_positions.resize(CAPACITY[level])

func place(hit:Dictionary,incoming:Vector3,serial:int,world:SURFACE,diameter:float=1.)->void:
	var p:Vector3=hit.point
	for i in _used:
		if p.distance_squared_to(_positions[i])<.00048:return
	var n:Vector3=hit.normal
	var u:=incoming.slide(n)
	if u.length_squared()<.016:u=n.cross(Vector3.UP if absf(n.y)<.95 else Vector3.RIGHT)
	u=u.normalized()
	var radial:=Basis(u,n.cross(u),n)
	var profile:int=1 if hit.key in ["concrete","skip","wet"] else 2 if hit.key=="glass" else 0
	var size:float=[.119,.193,.285][profile]*(1.+.12*sin(serial*1.94))*diameter
	if hit.key not in ["skip","wet"]:size=world.support_size(p,radial,size)
	var skew:=1.+.49*(1.-absf(incoming.dot(n)))
	var turn:=serial*2.399963
	var frame:=radial.scaled_local(Vector3(size*skew,size,1.))*Basis(Vector3.BACK,turn)
	var info:=Color(hit.paint,float(profile))
	_positions[_next]=p
	multimesh.set_instance_transform(_next,Transform3D(frame,p+n*(.008 if profile==0 else .0038)))
	multimesh.set_instance_custom_data(_next,info)
	_next=(_next+1)%_positions.size()
	_used=mini(_used+1,_positions.size())
	multimesh.visible_instance_count=_used
	visible=true

# Per-frame contacts share the free end of the same quad buffer. Keep the
# indicator lanes above the shadow layer and all occlusion below the ankles.
func _patch(at:Vector3,long:Vector3,length:float,width:float,alpha:float,height:float=-1.)->void:
	if alpha<.009 or _count>=multimesh.instance_count:return
	long.y=.0
	var u:=long.normalized() if long.length_squared()>.0001 else Vector3.RIGHT
	var frame:=Basis(u*length,Vector3.UP.cross(u)*width,Vector3.UP)
	var contact:=Vector3(at.x,_contact_height if height<0. else height,at.z)
	multimesh.set_instance_transform(_count,Transform3D(frame,contact))
	multimesh.set_instance_custom_data(_count,Color(alpha,.0,.0,3.))
	_count+=1

func _shoe(foot:Transform3D,knee:Vector3,opacity:float)->void:
	var toe:=foot*Vector3(.0,-.084,-.190)
	var heel:=foot*Vector3(.0,-.084,.088)
	var height:=maxf(.0,minf(heel.y,toe.y))
	if knee.y<.21:
		_patch(knee.lerp(heel,.5),knee-heel,.66,.31,opacity*.81)
		return
	if height>.29:return
	# The shadow moves onto the toe as the heel rolls up. The swinging shoe
	# leaves a progressively wider, fainter patch until it clears the floor.
	var pitch:=heel.y-toe.y
	var centre:=heel.lerp(toe,clampf(.5+pitch*2.64,.06,.94))
	var span:=.49-.25*smoothstep(.01,.18,absf(pitch))
	var contact:=1.-smoothstep(.008,.265,height)
	_patch(centre,toe-heel,span+height*.41,.242+height*.49,opacity*contact)

func _actor(actor:Node3D,low:bool)->void:
	if not actor.visible or not "bones" in actor:return
	var bones:Dictionary=actor.bones
	if not bones.has("foot_l") or not bones.has("foot_r") or not bones.has("hip"):return
	var root:=actor.global_transform
	var fade:=smoothstep(-.53,-.015,root.origin.y)
	if fade<=.0:return
	var hip:Vector3=root*bones.hip.origin
	var chest:Vector3=root*bones.get("chest",bones.hip).origin
	var prone:=1.-smoothstep(.19,.68,minf(chest.y,hip.y))
	var direction:=root.basis.z.lerp(chest-hip,prone)
	var centre:=hip.lerp(chest,.53*prone)
	var lift:=1.-smoothstep(1.03,1.69,hip.y)
	var amount:=(.29 if low else .164)+.19*prone
	_patch(centre,direction,1.08+prone*.56,.94,fade*lift*amount)
	if prone>.6 and bones.has("head"):
		_patch(root*bones.head.origin,direction,.52,.41,fade*prone*.32)
	var strength:=fade*(.56 if low else .43)
	_shoe(root*bones.foot_l,root*bones.get("knee_l",bones.hip).origin,strength)
	_shoe(root*bones.foot_r,root*bones.get("knee_r",bones.hip).origin,strength)

func shade(brass:Cases,actors:Dictionary,level:int,operation:bool=false)->void:
	_count=_used
	# Outdoor rails and their painted crossings reach 50 mm above grade.
	# Keep shoe contacts just above them. Brass has its own explicit offset.
	_contact_height=.057 if operation else .013
	var rigs:=0
	for uid in actors:
		if not is_instance_valid(actors[uid]):continue
		_actor(actors[uid],level==0)
		rigs+=1
		if rigs>=(MAX_RIGS if operation else 12):break
	if level>0:
		for s in brass._cases:
			if s.pos.y>.19 or s.pos.y<.0:continue
			var axis:=s.frame.z.slide(Vector3.UP)
			var lift:=maxf(s.pos.y-.008,.0)
			var width:=.039*s.size.x+lift*.36
			var length:=width+axis.length()*.071*s.size.z
			var opacity:=.68*(1.-smoothstep(.0,.19,lift))*(1.-smoothstep(s.life-.19,s.life,s.age))
			_patch(s.pos,axis,length,width,opacity,.0029)
	if multimesh.visible_instance_count!=_count:
		multimesh.visible_instance_count=_count
		visible=_count>0

func clear()->void:
	_count=0
	_next=0
	_used=0
	multimesh.visible_instance_count=0
	visible=false

# Only clear the marks on moving metal. Holes on the surrounding concrete
# and every other decal survive the lift. Keep the ring packed for reuse.
func discard_panel(panel:AABB)->void:
	var keep:=0
	for i in _used:
		if panel.has_point(_positions[i]):continue
		if keep!=i:
			_positions[keep]=_positions[i]
			multimesh.set_instance_transform(keep,multimesh.get_instance_transform(i))
			multimesh.set_instance_custom_data(keep,multimesh.get_instance_custom_data(i))
		keep+=1
	if keep!=_used:
		_used=keep
		_next=keep
