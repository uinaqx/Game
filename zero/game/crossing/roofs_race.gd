## Local personal best for the stand-alone time trial. Only transforms are
## replayed. The runner is a visual with no physics, input or checkpoints.
extends RefCounted
const Rig=preload("res://cast/operator.gd")
const Player=preload("res://crossing/roofs_motion.gd")
const PacePaint=preload("res://crossing/roofs_pace.gdshader")
const GATES=[4,7,17,20]
const SECTION=["港北货运站","第一条近路","冷库机械层","第二条近路","冲线"]
const TARGET:=48
const STRIDE:=9
const EVERY:=10 # One sample every ten 120 Hz movement steps.
const HZ:=12
const MAX_TIME:=240
const POSE=["idle","run","jump","fall","land","hidden"]

var marks:Array=[]
var live:=PackedByteArray()
var prior:=PackedByteArray()
var best:Dictionary={}
var enabled:=true
var showing:=false
var gap:=0.
var cue:=""
var fade:=0.
var _actor
var _body:ShaderMaterial
var _head:ShaderMaterial
var _tick:=0
var _bits:=0
var _beam:=0
var _clean:=true
var _passed:=0

# A beam is counted only on its far landing. Touching the first metre
# and turning back does not complete the two-beam challenge.
func _track(a:Player)->void:
	if a.mistakes>0:
		_clean=false
	if not a.grounded or not a.support:return
	var id:=a.support.id
	if id==25 and _passed==0:_beam=1
	elif id==26 and _passed==1:_beam=2
	elif id==7 and _passed==0:
		if _beam==1:_bits|=1
		_passed=1
		_beam=0
	elif id==20 and _passed==1:
		if _beam==2:_bits|=2
		_passed=2
		_beam=0
	elif id in [4,5,6,17,18,19]:
		_beam=0

func beams()->int:
	return int(bool(_bits&1))+int(bool(_bits&2))

func eligible(time:float)->bool:
	return enabled and _clean and time<=TARGET+.00001 and beams()>=_passed

static func awarded(time:float,route:int,falls:int)->bool:
	return is_finite(time) and time>0. and time<=TARGET+.00001 and route==3 and falls==0
var _since:=.0

static func clock(t:float)->String:
	var v:=maxi(0,roundi(t*100.+.0001))
	return "%02d:%02d.%02d"%[v/6000,(v/100)%60,v%100]

static func diff(t:float)->String:
	return ("%+.2f"%t) if absf(t)>=.005 else "0.00"

static func _time(v)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>0. and v<1.e7

static func checked(obj)->Dictionary:
	if not obj is Dictionary or obj.get("rev")!=1 or not _time(obj.get("time")):return {}
	if not obj.get("splits") is Array or obj.splits.size()!=5:return {}
	# JSON numbers are floats even when the original mask was an integer.
	if typeof(obj.get("route")) not in [TYPE_INT,TYPE_FLOAT]:return {}
	if not is_finite(obj.route) or obj.route<0 or obj.route>3 or obj.route!=int(obj.route):return {}
	var last:=.0
	for v in obj.splits:
		if not _time(v) or v<=last:return {}
		last=v
	if absf(last-obj.time)>.001:return {}
	var tape=obj.get("tape","")
	if not tape is String or tape.length()>35000:return {}
	if tape!="":
		if obj.time>MAX_TIME+.1 or tape.length()%4!=0:return {}
		for j in tape.length():
			var a:int=tape.unicode_at(j)
			if a not in [43,47,61] and (a<48 or a>57) and (a<65 or a>90) and (a<97 or a>122):return {}
		var frames:=Marshalls.base64_to_raw(tape)
		if frames.size()%STRIDE!=0 or absf(frames.size()/STRIDE-obj.time*HZ)>1.5:return {}
		for i in range(0,frames.size(),STRIDE):
			if frames[i+7]>=192:return {}
			if abs(frames.decode_s16(i))>2900 or abs(frames.decode_s16(i+2))>1300:return {}
	return {"rev":1,"time":float(obj.time),"splits":obj.splits.duplicate(),"route":int(obj.route),"tape":tape}

func setup(parent:Node3D,record:Dictionary,visible:bool)->void:
	best=checked(record)
	showing=visible
	if best.is_empty() or best.tape=="":return
	prior=Marshalls.base64_to_raw(best.tape)
	if not parent:return
	_actor=Rig.new()
	parent.add_child(_actor)
	_actor.setup("hero",0)
	_actor.name="PersonalBest"
	_actor.weapon("knife")
	_body=_actor._material
	_body.shader=PacePaint
	_body.set_shader_parameter("skin",true)
	_head=ShaderMaterial.new()
	_head.shader=PacePaint
	for mesh in _actor.face.get_children():
		if mesh is MeshInstance3D:
			mesh.material_override=_head
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_actor._art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_actor._gun.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_actor.visible=false

func _capture(a:Player)->void:
	var i:=live.size()
	live.resize(i+STRIDE)
	live.encode_s16(i,roundi(a.pos.x*100.))
	live.encode_s16(i+2,roundi(a.pos.y*100.))
	live.encode_s16(i+4,roundi(a.pos.z*100.))
	live[i+6]=roundi(fposmod(a.face,TAU)*256./TAU)&255
	var speed:=Vector2(a.velocity.x,a.velocity.z).length()
	var kind:=0
	var u:=.0
	if a.failed:kind=5
	elif not a.grounded:
		kind=2 if a.velocity.y>-.88 else 3
		u=a.air/.456 if kind==2 else (-a.velocity.y-.88)/6.66
	elif a.landed>.0 and speed<2.67:kind=4;u=1.-a.landed/.166
	elif speed>.19:kind=1;u=a.stride
	live[i+7]=(kind<<5)|clampi(roundi(u*31.),0,31)
	live[i+8]=clampi(roundi(speed*28.),0,255)

func step(a:Player,t:float)->void:
	if not enabled:return
	if _tick%EVERY==0 and t<=MAX_TIME:_capture(a)
	_tick+=1
	fade=maxf(0.,fade-1./120.)
	_track(a)
	var j:=marks.size()
	if j>=5:return
	if j<4:
		if a.checkpoint!=GATES[j]:return
	elif not a.won:return
	marks.append(t)
	cue=SECTION[j]
	if j in [1,3]:
		var narrow:=_bits&(1 if j==1 else 2)
		cue=("窄梁" if narrow!=0 else "常规道")+"  "+str(1 if j==1 else 2)
	gap=t-best.splits[j] if not best.is_empty() else 0.
	fade=2.4

func result()->Dictionary:
	if not enabled or marks.size()!=5:return {}
	var t:float=marks[-1]
	return {"rev":1,"time":t,"route":_bits,"splits":marks.duplicate(),"tape":Marshalls.raw_to_base64(live) if t<=MAX_TIME else ""}

func _point(i:int)->Vector3:
	return Vector3(prior.decode_s16(i)*.01,prior.decode_s16(i+2)*.01,prior.decode_s16(i+4)*.01)

func flight_phase(i:int)->float:
	# The 12 Hz tape stores action progress in the five phase bits for a
	# jump, fall or landing. Use the last measured stride for the legs so
	# the lead knee does not change halfway through a replayed jump.
	var cursor:=i-STRIDE
	while cursor>=0 and i-cursor<=2*HZ*STRIDE:
		var pose:int=prior[cursor+7]>>5
		if pose==1:return float(prior[cursor+7]&31)/31.
		if pose==0 or pose==5:break
		cursor-=STRIDE
	return .0

func paint(t:float,player_pos:Vector3,dt:float)->void:
	if not _actor:return
	_actor.visible=false
	if not enabled or not showing or t<=0. or t>best.time:return
	var index:=t*HZ
	var i:=floori(index)*STRIDE
	if i+STRIDE>=prior.size():return
	var j:=i+STRIDE
	var p:=_point(i)
	var pb:=_point(j)
	if p.distance_squared_to(pb)>3.2:return
	var kind:int=prior[i+7]>>5
	if kind==5 or prior[j+7]>>5==5:return
	var fraction:=index-floorf(index)
	var at:=p.lerp(pb,fraction)
	var apart:=at.distance_to(player_pos)
	if apart<.49 or apart>44.:return
	var fade_in:=smoothstep(.49,1.67,apart)*(1.-smoothstep(29.,44.,apart))
	_actor.visible=true
	_actor.position=at
	_body.set_shader_parameter("strength",fade_in)
	_head.set_shader_parameter("strength",fade_in)
	_actor.rotation.y=lerp_angle(float(prior[i+6])*TAU/256.,float(prior[j+6])*TAU/256.,fraction)
	var u:=float(prior[i+7]&31)/31.
	if prior[j+7]>>5==kind:
		var e:=float(prior[j+7]&31)/31.
		if kind==1 and e<u:e+=1.
		u=fposmod(lerpf(u,e,fraction),1.) if kind==1 else lerpf(u,e,fraction)
	var speed:=float(prior[i+8])/28.
	var travel:=Vector2.UP*speed if kind>0 else Vector2.ZERO
	_actor.locomotion(travel,u if kind<2 else flight_phase(i))
	_actor.blend_step(dt)
	_actor.pose(POSE[kind],u,clampf(speed/4.9,.2,1.) if kind==1 else 1.)
