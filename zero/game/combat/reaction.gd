## Impact direction is stored in actor space. Both the rig and the body
## volumes consume this impulse. No extra navigation or damage state.
extends RefCounted
const SpecialistPose=preload("res://combat/battery_pose.gd")
const Y:=Vector3.UP
const SPAN:=.32
const ANGLES:=[.0,-.38,.38,-.79,.79,-1.21,1.21,-1.61,1.61,-2.24,2.24,PI]

static func fall_axis(space,unit:Dictionary,line:Vector3)->float:
	# The fall must fit a clear strip about a metre on either side of
	# the hips. Favour the received momentum and avoid turning in place.
	var stance:=Vector3.BACK.rotated(Y,unit.yaw)
	var travel:Vector3=line.slide(Y).normalized()
	var best_cost:=INF
	var winner:=.0
	var at:Vector3=unit.pos
	for r in ANGLES:
		var forward:=stance.rotated(Y,r)
		var trust:=1.-forward.dot(travel)
		var loss:=trust*.74+absf(r)*.345
		if loss>=best_cost:continue
		var crown:=at+forward*.92
		var feet:=at-forward*1.03
		if not space.clear(crown) or not space.can_run(at,crown):loss+=2.7
		if not space.clear(feet) or not space.can_run(at,feet):loss+=2.1
		if loss<best_cost:
			best_cost=loss
			winner=r
	return winner

static func start(unit:Dictionary,local_hit:Vector3,away:Vector3,zone:String,strength:float)->void:
	var yaw:float=unit.yaw
	var axis:=away.rotated(Y,-yaw)
	var offset:=local_hit.rotated(Y,-yaw)
	var side:=clampf(offset.x*3.9,-1.,1.)
	var twist:float=clampf((offset.z*axis.x-offset.x*axis.z)*3.4,-1.,1.)
	if zone=="leg" and absf(side)<.18:side=1. if unit.uid%2 else -1.
	# x = backward impulse, y = roll, z = twist, w = limb emphasis.
	var gain:=clampf(strength,.11,1.14)
	unit.impact=Vector4(axis.z,-axis.x*.85-side*.19,twist,side)*gain
	unit.region=zone
	unit.impulse_left=SPAN

static func decay(unit:Dictionary,dt:float)->void:
	if unit.impulse_left>.0:unit.impulse_left=maxf(.0,unit.impulse_left-dt)

static func pose(rig,unit:Dictionary)->void:
	SpecialistPose.adjust(rig,unit)
	apply(rig,unit.get("impact",Vector4.ZERO),unit.get("region",""),unit.get("impulse_left",.0),unit.get("fall_axis",.0))

static func apply(m,impulse:Vector4,region:String,left:float,rotation:float)->void:
	var dying:bool=m._action=="death"
	if dying and rotation!=.0:
		# Rotate all joints, including the shield and the equipment, around
		# the vertical. Ground heights remain exact throughout the turn.
		m.rotation=Basis(Y,rotation*smoothstep(.02,.69,m._p))*m.rotation
	if left<=.0 or m._action in ["down","parry","dodge","reload","finisher","special"]:return
	var t:float=1.-left/SPAN
	var force:=smoothstep(.0,.205,t)*(1.-smoothstep(.205,.912,t))
	var late:=smoothstep(.073,.343,t)*(1.-smoothstep(.343,1.,t))
	var release:=smoothstep(.484,.76,t)*(1.-smoothstep(.76,1.,t))
	if dying:
		force*=1.-smoothstep(.09,.42,m._p)
		late*=1.-smoothstep(.13,.48,m._p)
		release=.0
	var chest:=force-.157*release
	var neck:=late-.18*release
	var leg:=region=="leg"
	var skull:=region=="head"
	var arm:=region=="arm"
	# A committed swing or a braced rifle keeps its exact strike line.
	# Absorb some of the energy in the upper neck and opposite shoulder.
	var locked:bool=m._action in ["shoot","slash","heavy","charge"]
	if locked or m.shield:chest*=.29
	if leg:chest*=.5
	var roll:=impulse.y+.23*impulse.w
	var recoil:=Basis.from_euler(Vector3(.154*impulse.x,(.229 if arm else .155)*impulse.z,.132*roll)*chest)
	m.chest=recoil*m.chest
	var lift:=.293 if skull else (.085 if leg else .149)
	var tilt:=Vector3(impulse.x*lift,.16*impulse.z,.18*impulse.y)*neck
	m.head=Basis.from_euler(tilt)*m.head
	m.head_shift+=Vector3(-impulse.y*.023,.0,impulse.x*.025)*neck
	if not (locked or dying or m.shield):
		var brace:bool=m._weapon in ["pistol","rifle"]
		var centre:=Vector3(.0,.27,.0)
		var sink:=Vector3(.0,-.024*absf(impulse.w),.026*impulse.x)*force
		for side in 2:
			var hand:Transform3D=m.hands[side]
			hand.origin=centre+recoil*(hand.origin-centre)+sink
			hand.basis=recoil*hand.basis
			if arm:
				var hit_side:=maxf(.0,(2*side-1)*impulse.w)*force
				m.poles[side]+=Vector3(.29*signf(impulse.w),-.29,.25)*hit_side
				if not brace:hand.origin+=Vector3(.035*impulse.w,-.086,.038)*hit_side
			m.hands[side]=hand
		if leg:
			var bend:=.064*late*absf(impulse.w)
			m.hip.y-=bend
			for side in 2:
				m.feet[side].origin.y+=bend
				m.knees[side].x+=.368*impulse.w*late
