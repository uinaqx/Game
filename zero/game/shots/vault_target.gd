## One cinematic variant of the shared military rig. The right thumb presses
## the raised trigger rather than curling around the grip of a rifle.
extends "res://cast/operator.gd"

const OFFSET:=Vector3(-.015,-.023,-.013)
const MAGNIFICATION:=1.226
const SWITCH_Y:=.091
const PAD_REST:=Vector3(.002,-.074,.005)
const PAD_RADIUS:=.009
var _thumb:int=INDEX.find("thumb_r")
var _wrist:int=INDEX.find("wrist_r")

func _arm(side:int,s:float)->void:
	super._arm(side,s)
	if side!=1:return
	var pad:=OFFSET+Vector3.UP*(SWITCH_Y*MAGNIFICATION+PAD_RADIUS)
	var aim:Vector3=_arms[1]*pad
	var delta:Vector3=_rig[_wrist].basis.inverse()*(aim-_rig[_thumb].origin)
	_relative(_thumb,_wrist,Basis(Quaternion(PAD_REST.normalized(),delta.normalized())))

# Both versions of the doorway use the same footwork and hand gesture.
# Blend the last fraction of a stride back to the authored standing stance
# before the locomotion speed crosses the rig's idle threshold.
static func ease_stride(m:Motion)->void:
	if not m.gait.moving:return
	var speed:=m.travel.length()
	if speed>=.648:return
	var raised:=m._action=="hold_up"
	var amount:=smoothstep(.067,.648,speed)
	m.hip=Vector3(0.,.951 if raised else .919+.0025*m._breath,0.).lerp(m.hip,amount)
	m.pelvis=Basis.IDENTITY.slerp(m.pelvis,amount)
	for i in 2:
		var s:=float(2*i-1)
		var p:=Vector3(.146*s,.084,.08*s) if raised else Vector3(.159*s,.084,.104*s)
		var flat:=Transform3D(Basis(Vector3.UP,.1 if i==0 else -.18),p-m.hip)
		m.feet[i]=flat.interpolate_with(m.feet[i],amount)
		m.knees[i]=Vector3(.195*s,.0,-1.).lerp(m.knees[i],amount)

static func reach_out(m:Motion,time:float)->void:
	if time<.0:return
	var ready:=smoothstep(.445,.96,time)*(1.-smoothstep(.96,1.374,time))
	var lead:=smoothstep(.921,1.492,time)*(1.-smoothstep(1.492,2.071,time))
	var turn:=smoothstep(1.516,2.153,time)*(1.-smoothstep(2.153,2.551,time))
	var offer:=smoothstep(1.817,2.396,time)
	var soften:=smoothstep(2.443,2.818,time)
	var linger:=smoothstep(2.887,3.294,time)
	m.hands[1].origin+=Vector3(.035*lead,.024*turn-.018*soften+.007*linger,.046*ready-.055*lead-.032*offer)
	m.hands[1].basis*=Basis.from_euler(Vector3(.117*lead-.043*turn,-.154*turn,.12*ready+.045*offer))
	m.poles[1]+=Vector3(.176*lead,-.127*turn,.22*offer)
	m.hands[0].origin+=Vector3(-.032*lead,.046*ready-.084*offer,-.069*ready+.048*offer)
	m.hands[0].basis*=Basis.from_euler(Vector3(.16*ready,-.104*lead,.167*offer))
	m.curls[0]=.234-.178*ready+.079*offer

var offering:=-1.

func _mix()->void:
	super._mix()
	ease_stride(_m)
	if _action=="hold_up":reach_out(_m,offering)
	if _action!="collapse":return
	# The torso is arrested by the knees, then the shoulders strike the
	# floor. Let the head and free forearm lag each of those two stops.
	var f:=_progress
	var flinch:=smoothstep(.0,.074,f)*(1.-smoothstep(.074,.286,f))
	var knee:=smoothstep(.342,.446,f)*(1.-smoothstep(.446,.596,f))
	var shoulder:=smoothstep(.787,.909,f)*(1.-smoothstep(.909,.987,f))
	var lag:=smoothstep(.186,.422,f)*(1.-smoothstep(.422,.838,f))
	_m.chest*=Basis.from_euler(Vector3(.108*flinch-.049*knee,.068*flinch,.066*lag))
	_m.head*=Basis.from_euler(Vector3(-.117*flinch+.112*knee-.064*shoulder,.047*lag,-.086*lag))
	_m.hands[0].origin+=Vector3(-.092*lag,.067*lag-.041*knee,-.131*lag)
	_m.hands[1].origin+=Vector3(.037*lag,.105*lag,-.028*lag)
	_m.hip.y-=.022*knee
	for i in 2:_m.feet[i].origin+=Vector3.UP*.022*knee
