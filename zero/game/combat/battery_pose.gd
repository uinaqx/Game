## Sample before recoil and IK. These are hip-relative targets. A short
## follow-through keeps the wrist moving after the simulation lets go.
extends RefCounted
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const Sight=preload("res://cast/op_sight.gd")

static func adjust(m,f:Dictionary)->void:
	if f.get("hp",.0)<=.0:return
	if f.get("descending",false):
		_rappel(m)
		return
	if f.has("perch") and f.get("fixed",false) and f.get("attacks",0)==0 and f.get("wait",.0)>.41:
		# First entry from behind the rail. Keep the planted boots and all
		# hit volumes in register while rising into the sight picture.
		var sink:=.417*smoothstep(.41,1.07,f.wait)
		m.hip.y-=sink
		for side in 2:m.feet[side].origin.y+=sink
		m.chest=Basis(X,-.26*sink)*m.chest
		return
	if f.get("kind","")=="gunner" and f.get("fixed",false):
		if f.action in ["idle","guard","run","hesitate","aim","hurt","reload"]:
			m._fire(1.,.0,.0)
		if f.action in ["idle","guard","run","hesitate","aim","hurt","shoot","reload"]:
			# The elevation screw travels inside the fork. Both hands stay
			# on the receiver as it pivots around the trunnions.
			var pivot:=Vector3(.145,.465,-.414)
			m.hands[1].origin=pivot+m.hands[1].basis*Vector3(0.,-.069,.0)
			m.hands[0]=m.hands[1]*Transform3D(m._rot(-.2,-.3,1.27),Vector3(-.012,.014,-.21))
			m.chest=Basis(X,-.066)*m.chest
			if f.action=="reload":
				# Keep the right hand on the traversing grip. Pop the top
				# cover with the other hand, then press the belt into place.
				var reach:=smoothstep(.0,.34,f.phase)*(1.-smoothstep(.71,1.,f.phase))
				var lift:=sin(PI*smoothstep(.21,.76,f.phase))
				var feed:=Transform3D(m._rot(-.61,.44,1.05),Vector3(.089,.592+lift*.082,-.48))
				m.hands[0]=m.hands[0].interpolate_with(feed,reach)
				m.curls[0]=.88-.53*reach
		return
	if f.get("pattern","")=="grenade":
		if f.action=="aim" and (f.phase<1. or f.get("cast_age",.0)<=f.get("release",.0)+.39*maxi(0,f.get("volley",0)-1)+.018):
			_throw(m,f.phase,.0)
		elif f.action=="shoot":
			_throw(m,1.,f.phase)
	elif f.get("pattern","")=="rocket" and f.action in ["aim","shoot"]:
		var t:=smoothstep(.0,.38,f.phase) if f.action=="aim" else 1.
		var recoil:=sin(PI*sqrt(f.phase)) if f.action=="shoot" else .0
		var rotation:=Basis(X,m._pitch+.092*recoil)
		var grip:=Sight.grip("rifle",m._pitch)+Z*.048*recoil
		var handle:=Transform3D(rotation,grip)
		var rest:=Transform3D(m._rot(-.503,-.165,-.06),Vector3(.238,.28,-.297))
		m._brace(rest.interpolate_with(handle,t))
		m.chest=m._rot(-.13+.104*recoil,-.28,.014)
		m.head_shift=Vector3(-.047,.0,.026)
		m.head=m._rot(-.064+m._pitch,.087,.165)
		m.poles[1]=Vector3(.73,-.86,.19)

static func _throw(m,t:float,release:float)->void:
	var load:=smoothstep(.0,.24,t)
	var lift:=smoothstep(.16,.69,t)
	var send:=smoothstep(.711,1.038,t)
	var linger:=smoothstep(.0,.32,release)
	var w:=1.-smoothstep(.21,.97,release)
	# The empty glove crosses the vest before the next throw. Phase is
	# per grenade, independent of the duration of this particular volley.
	var p:=Vector3(-.26,.651,-.42).lerp(Vector3(-.16,.24,-.25),load)
	p=p.lerp(Vector3(-.426,.83,.137),lift)
	p=p.lerp(Vector3(-.254,.646,-.439),send)
	p=p.lerp(Vector3(-.221,.393,-.54),linger)
	var left:Basis=m._rot(1.35*lift-.97*send-.6*linger,.24,.55)
	m.hands[0]=m.hands[0].interpolate_with(Transform3D(left,p),w)
	var tuck:=Transform3D(m._rot(-.76,-.126,-.23),Vector3(.273,.194,-.313))
	m.hands[1]=m.hands[1].interpolate_with(tuck,w)
	m.curls[0]=lerpf(m.curls[0],.075+.89*load*(1.-smoothstep(.947,1.,t)),w)
	m.poles[0]=m.poles[0].lerp(Vector3(-1.,-.245,.38),w)
	m.poles[1]=m.poles[1].lerp(Vector3(.68,-.85,.34),w)
	var pitch:=.164*lift-.335*send
	m.chest=m.chest.slerp(m._rot(pitch,.47*lift-.86*send,-.13*lift+.224*send),w)
	m.head=m.head.slerp(m._rot(m._pitch-.033,.02,.029),w)
	m.head_shift*=1.-w

static func _rappel(m)->void:
	m.chest=m._rot(.092,.14,-.063)
	m.head_shift=Vector3.ZERO
	m.head=m._rot(-.29,.0,.067)
	m._pose(0,Vector3(-.268,.83,-.226),m._rot(1.,.04,.41),.93)
	m._pose(1,Vector3(.303,.251,-.29),m._rot(-.81,-.27,-.206),.94)
	m.poles[0]=Vector3(-1.,-.37,.22)
	m.poles[1]=Vector3(.55,-1.,.3)
	m._foot(0,Vector3(-.19,-.635,-.391),.34)
	m._foot(1,Vector3(.24,-.813,-.182),.19)
