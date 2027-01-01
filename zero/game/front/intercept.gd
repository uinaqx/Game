## The final run across the slip. The simulation owns the airframe, launch
## points and contact test; both local views render the same state.
extends RefCounted
const Arsenal=preload("res://combat/arsenal.gd")
const UP:=Vector3.UP
const EXIT:=12.4
const LIMIT:=16.6
const ANSWER:=1.34
const ENTRY:=[Vector3(-142.,36.,-169.),Vector3(-104.,30.,-158.),
	Vector3(-76.,23.,-141.),Vector3(-56.,18.,-131.),Vector3(-45.,13.8,-128.),
	Vector3(-40.,12.,-123.),Vector3(-39.,11.,-117.),Vector3(-41.,12.,-111.),
	Vector3(-44.,12.8,-103.),Vector3(-47.,13.,-96.),Vector3(-49.,12.,-88.),
	Vector3(-50.,12.,-80.),Vector3(-51.,12.,-74.),Vector3(-52.,12.,-67.),
	Vector3(-54.,12.,-59.),Vector3(-58.,12.,-51.),Vector3(-65.,12.,-44.),
	Vector3(-85.,16.,-35.),Vector3(-118.,22.,-23.),Vector3(-162.,31.,-11.)]
const HARDPOINT:=Vector3(.0,.446,1.167)
const LENGTH:=1.872
const PRESSURE:={"sniper":.64,"rifle":.157,"lmg":.205,"shotgun":.29,"smg":.107,"pistol":.13}
var clock:=.0
var hp:=1.
var mark:=-1.
var exit_at:=-1.
var route:=""
var target:=Vector3.ZERO
var incoming:=.0
var flash:=.0
var fire:=-1
var support:=false
var _rotor:=false
var _found:=false
var _impact:=.0
var _air:Transform3D
var _recharge:=.0
var _shoots:=0
var _half:=false
var _last_round:=false
var supporting_hits:=0
const LAST_VOLLEY:=10.36
const SPRAY:=Vector3(-78.,-2.12,-115.)

func can_hit()->bool:return clock>.04 and exit_at<.0 and clock<EXIT
func pictured()->bool:return clock>.0 and (clock-exit_at<4.6 if exit_at>=.0 else clock<LIMIT)
func resolved()->bool:return clock>=11.8 and exit_at>=.0 and (route!="missed" or clock>=15.1)
func progress()->float:
	# The boat starts the turn at the same time on both paths. A near miss
	# slows only the end of the turn and must not rewind the HUD.
	const TURN:=11.26
	if clock<=TURN:return .9*clock/TURN
	var end:=15.1 if route=="missed" else 11.8
	return minf(1. if resolved() else .985,.9+.1*(clock-TURN)/(end-TURN))

static func path(at:float)->Vector3:
	var t:=clampf(at,.0,16.99)
	var i:=mini(16,floori(t))
	return ENTRY[i+1].cubic_interpolate(ENTRY[i+2],ENTRY[i],ENTRY[i+3],t-i)

func sample(at:float)->Vector3:
	if exit_at<.0 or at<=exit_at:return path(at)
	var span:=minf(at-exit_at,5.)
	var pivot:=path(exit_at)
	var vel:=(path(exit_at+.03)-path(exit_at-.03))/.06
	var rise:=Vector3(-7.4,3.2,2.4) if route!="missed" else Vector3(-5.9,2.6,1.32)
	return pivot+vel*span+rise*span*span

func _pose()->void:
	var at:=sample(clock)
	var course:=sample(clock+.1)-sample(maxf(.0,clock-.1))
	if course.length_squared()<.000001:course=Vector3(-1.,.52,.4)
	var arc:=smoothstep(.0,1.37,clock-exit_at) if exit_at>=.0 else .0
	var focus:=at.direction_to(Vector3(-22.,1.,-108.))
	var nose:=course.normalized().slerp(focus,smoothstep(.05,3.,clock)*(1.-arc))
	var yaw:=atan2(nose.x,nose.z)
	var roll:=.076*sin(clock*1.28)+.087*smoothstep(3.9,8.2,clock)+arc*.382
	var pitch:=.087+.061*cos(.47*clock)-arc*.29
	_air=Transform3D(Basis(UP,yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll),at)

func center()->Vector3:return _air*Vector3(0.,1.91,-.12)
func pose(steady:bool)->Transform3D:
	if not steady:return _air
	var t:=_air
	t.basis=t.basis.orthonormalized()
	var front:=t.basis.z
	var right:=UP.cross(front).normalized()
	t.basis=Basis(right,front.cross(right),front)
	t.origin=center()-t.basis*Vector3(0.,1.91,-.12)
	return t

func bearing()->Vector3:
	return target if incoming>.0 or flash>.0 or (_last_round and exit_at<.0) else Vector3(-22.,1.,-108.)

func restore(data:Dictionary)->void:
	clock=data.get("route_time",.0)
	route=data.get("intercept","")
	# An old checkpoint from a completed sailing cannot start a second raid.
	if route=="" and clock>=11.8:route="covered"
	hp=clampf(float(data.get("hull",1.)),.0,1.)
	if route!="":
		exit_at=data.get("escape",.0)
	_last_round=clock>=LAST_VOLLEY
	if _last_round:target=SPRAY
	_rotor=clock>.2
	_found=clock>1.
	_shoots=int(clock>=4.4)+int(clock>=8.4)
	_pose()

func save(state:Dictionary)->void:
	state.hull=hp
	if exit_at>=.0:
		state.intercept=route
		state.escape=exit_at

func pointed(s,eye:Vector3,ray:Vector3)->bool:
	if not can_hit() or not eye.is_finite() or not ray.is_finite():return false
	var along:=ray.dot(center()-eye)
	if along<=.0 or along>150.:return false
	var miss:Vector3=eye+along*ray-center()
	return miss.length()<3.24+along*.018 and s.battle.visible(s,eye,center())

func command(s,seat:int,eye:Vector3,ray:Vector3)->bool:
	if not pointed(s,eye,ray):return false
	if mark>=.0:return true
	if seat>0 and (not s.partner.local or not s.partner.is_up(s)):return false
	mark=clock
	support=true
	s.cue.emit("net_reply",.86,1.17)
	s.event.emit("tagged")
	return true

func _break_off(s,method:String)->void:
	if exit_at>=.0:return
	route=method
	exit_at=clock
	hp=.0
	mark=-1.
	incoming=.0
	if method!="missed":
		s.battle.blast.emit(center()+_air.basis.x*.76,3.21,"strike")
		s.cue.emit("blast",.8,1.02)
		s.event.emit("repel")
	else:
		s.event.emit("grazed")
		s.battle.blast.emit(SPRAY,6.5,"water")
		s.cue.emit("blast",.96,.78)
	s.stats.air_defense=int(method!="missed")

# The flank teams can chip away at a quarter of the armour. The pilot
# only breaks off after a player's own hit or the shore battery responds.
func cover_fire(s,point:Vector3)->void:
	if not can_hit():return
	supporting_hits+=1
	if hp>.76:hp=maxf(.76,hp-.032)
	if _impact<=.0:
		s.battle.blast.emit(point,.42,"hit")
		_impact=.08

func contact(s,shot:Dictionary)->void:
	if not can_hit() or not shot.get("airframe",false) or shot.target>=0:return
	var power:float=hp if Arsenal.one_shot else PRESSURE.get(shot.get("weapon",""),.0)
	if power<=.0:return
	hp=maxf(.0,hp-power)
	if _impact<=.0:
		s.battle.blast.emit(shot.point,.81,"hit")
		s.cue.emit("hardplate",.52,1.16)
		_impact=.086
	if hp<=.001:_break_off(s,"guns")

func _launch(s)->void:
	var at:=_air*HARDPOINT
	var end:Vector3=target
	var hit:Dictionary=s.space.cast(at,end)
	if hit.zone!="miss":end=hit.point
	var start:=at+at.direction_to(end)*LENGTH
	var span:=maxf(.43,start.distance_to(end)/54.)
	s.battle.shells.append({"origin":start,"at":end,"time":span,"span":span,"slot":-1,"radius":4.3,"power":26.})
	s.cue.emit("launch",.81,.88)
	flash=.13
	fire+=1

func tick(s,dt:float)->void:
	clock=s.battle.route_time
	_pose()
	flash=maxf(.0,flash-dt)
	_impact=maxf(.0,_impact-dt)
	if not _rotor:
		_rotor=true
		s.cue.emit("rotorpass",.79,.94)
	if exit_at>=.0:
		if route!="missed" and clock-exit_at<2.9:
			_recharge-=dt
			if _recharge<=.0:
				_recharge=.43
				s.battle.blast.emit(_air*Vector3(1.02,2.51,-1.4),1.24,"smoke")
		return
	if not _found and clock>1.:
		_found=true
		if mark<.0:s.event.emit("rotor")
	if mark>=.0:
		if not _half and clock-mark>.36:
			_half=true
			s.cue.emit("launch",.66,1.23)
		if clock-mark>=ANSWER:
			_break_off(s,"signal")
			return
	elif clock>=11.26:
		_break_off(s,"missed")
		return
	elif not _last_round and clock>=LAST_VOLLEY:
		_last_round=true
		flash=.15
		fire+=1
		target=SPRAY
		s.cue.emit("launch",.64,1.05)
	if incoming>.0:
		incoming=maxf(.0,incoming-dt)
		if incoming<=.0:_launch(s)
	elif _shoots<2 and clock>=[3.,7.][_shoots]:
		var flyer:=_air*HARDPOINT
		var team=s.battle.platoon
		var unit:Dictionary=team.fire.choose(s,team.troops,flyer,106.,_shoots,true)
		_shoots+=1
		if not unit.is_empty():target=unit.pos+UP*.16
		if not unit.is_empty() and s.battle.visible(s,flyer,target+UP):
			s.cue.emit("warn",.47,.85)
			incoming=[1.83,1.43,1.11][s.difficulty]
		else:
			# Smoke and a concrete roof both break the sightline.
			s.battle.blast.emit(flyer.lerp(Vector3(-30.,-.25,-109.),.978),1.82,"water")
