## 岬湾公路 / 白塔渡场. This platoon has no player collision bodies, tickets
## or lock-on IDs. Only the combat clock orders bounds, shots and aid.
extends RefCounted

const March=preload("res://front/platoon_march.gd")
const Fire=preload("res://front/platoon_fire.gd")
const Reaction=preload("res://combat/reaction.gd")
const UP:=Vector3.UP
var troops:Array[Dictionary]=[]
var march:=March.new()
var fire:=Fire.new()
var clock:=.0

func setup(sim,checkpoint:Dictionary={})->void:
	clock=.0
	troops.clear()
	fire=Fire.new()
	if sim.index not in [21,22]:return
	march.setup(sim,troops)
	for i in troops.size():
		var a:=troops[i]
		a.merge({"slot":i,"in_cover":false,"down":false,"treated":false,"kind":"sentry","armor":.0,"target":-1,"check":i*.042,
			"delay":.25+fposmod(i*.47,1.42),"kick":.0,"rounds":0,
			"ammo":18+i%4,"load_time":.0,"pressure":.0,"cover":false,
			"treat":-1,"medic":-1,"aid":.0,"bandage":.0,
			"scan":.0,"low":.0})
		a.action="carry"
		a.walk=fposmod(.46*i,1.)
		if sim.space.crouchable(a.pos) and i%3!=1:
			a.action="cover"
			a.phase=.95
			a.amount=.0
			a.low=.95

		var health:Array=checkpoint.get("section",[])
		if health.size()==troops.size():
			a.hp=clampf(float(health[i])*.1,.0,a.max_hp)
			if a.hp<=.0:
				a.down=true
				a.action="death"
				a.death_age=9.
				a.phase=1.
	march.friend_z=march._friendly_edge(troops)

func save_health()->Array:
	# Integer tenths preserve exact cloud round-trips. Zero always means
	# dead, even when all twelve riflemen were lost at the previous rally.
	var result:=[]
	for a in troops:result.append(maxi(1,roundi(a.hp*10.)) if a.hp>.0 else 0)
	return result

func _hit(sim,a:Dictionary,origin:Vector3,point:Vector3,power:float)->void:
	if a.hp<=.0 or power<=.0:return
	a.hit=.17
	a.hp=maxf(.0,a.hp-power*float([.85,1.,1.12][sim.difficulty]))
	a.delay=.53
	a.rounds=0
	a.pressure=1.13
	a.shelter=march.shelter(sim,a,origin)
	var axis:=origin.direction_to(point)
	Reaction.start(a,point-a.pos,axis,"body",.78)
	if a.hp>.0:return
	fire.wounds+=1
	a.down=true
	a.action="death"
	a.in_cover=false
	a.vel=Vector3.ZERO
	a.stride=Vector2.ZERO
	a.fall_axis=Reaction.fall_axis(sim.space,a,axis)
	a.death_age=.0
	a.phase=.0
	a.amount=1.
	a.low=.0
	a.target=-1
	a.kick=.0
	if a.treat>=0:troops[a.treat].medic=-1
	if a.medic>=0:troops[a.medic].treat=-1
	a.treat=-1
	a.medic=-1

func incoming(sim,target:Dictionary,muzzle:Vector3,stop:Vector3,power:float)->void:
	fire.replies+=1
	if power>.0:_hit(sim,target,muzzle,stop,power)
	elif target.hp>.0 and target.pos.distance_squared_to(stop)<6.25:
		# A close strike on the outside of a divider keeps its occupant
		# down, even when the concrete stopped the shot at the far lip.
		target.pressure=maxf(target.pressure,.53)
		target.delay=maxf(target.delay,.49)
	for a in troops:
		if a.hp<=.0:continue
		var chest:Vector3=a.pos+UP*(1.25-.47*a.low)
		var near:=Geometry3D.get_closest_point_to_segment(chest,muzzle,stop)
		if near.distance_squared_to(chest)>1.72:continue
		a.pressure=maxf(a.pressure,.62)
		a.delay=maxf(a.delay,.74)

func splash(sim,point:Vector3,radius:float,power:float,origin:Vector3)->void:
	var from:=point+UP*.21+point.direction_to(origin)*.13
	for a in troops:
		if a.hp<=.0:continue
		var gap:float=point.slide(UP).distance_to(a.pos)
		if gap>=radius:continue
		var chest:Vector3=a.pos+UP*.87
		if sim.space.cast(from,chest).zone!="miss":continue
		_hit(sim,a,origin,chest,power*(1.-.53*smoothstep(radius*.38,radius,gap)))

# A living, badly wounded soldier can use one dressing. Zero health is
# final. No self-revive timer, and casualties no longer advance or shoot.
func _rescue(sim,i:int,dt:float)->void:
	var a:=troops[i]
	a.vel=Vector3.ZERO
	a.stride=Vector2.ZERO
	a.action="kneel"
	a.amount=move_toward(a.amount,1.,dt*3.8)
	a.phase=fposmod(clock*.68,1.)
	a.low=a.amount
	a.bandage+=dt
	if a.medic<0 and a.bandage>.38 and a.bandage<3.8 and a.check<=.0:
		a.check=.42
		var best:=9.5
		for j in troops.size():
			var b:=troops[j]
			if b.hp<=25. or b.treat>=0 or b.pressure>.5:continue
			var d:float=a.pos.distance_to(b.pos)
			if d>=best or not sim.space.can_run(b.pos,a.pos):continue
			best=d
			a.medic=j
		if a.medic>=0:
			var b:=troops[a.medic]
			b.treat=i
			b.rounds=0
			b.depart=.0
	if a.medic>=0:
		var b:=troops[a.medic]
		if b.hp<=25. or b.pos.distance_squared_to(a.pos)>130.:
			b.treat=-1
			a.medic=-1
		elif b.pos.distance_squared_to(a.pos)<1.24 and sim.space.can_run(b.pos,a.pos):
			a.aid+=dt
			# Offer the left shoulder. Facing the medic squarely brings
			# two leaning helmets into the same space.
			sim.orient(a,(b.pos-a.pos).rotated(UP,-1.04),4.2,dt)
	if a.aid<1.48 and a.bandage<6.6:return
	if a.medic>=0:troops[a.medic].treat=-1
	a.medic=-1
	a.hp=minf(a.max_hp,a.hp+(21. if a.aid>=1.48 else 9.))
	a.treated=true
	a.delay=.81
	a.bandage=.0
	a.aid=.0
	a.shelter=Vector3.INF

func _assist(sim,a:Dictionary,dt:float)->void:
	var b:=troops[a.treat]
	var away:Vector3=a.pos-b.pos
	var at:Vector3=b.pos+away.normalized()*.94
	a.target=-1
	a.pitch=.0
	if away.length_squared()>1.1 or not sim.space.can_run(a.pos,b.pos):
		march.walk(sim,troops,a,at if sim.space.clear(at) else b.pos,dt)
		sim.orient(a,a.vel,8.6,dt)
		a.action="carry"
		a.phase=a.walk
		a.amount=1.
		a.low=.0
	else:
		a.vel=Vector3.ZERO
		sim.orient(a,-away,8.4,dt)
		a.action="kneel"
		a.phase=fposmod(clock*.93,1.)
		a.amount=1.
		a.low=1.
	sim._stride(a,dt)

func _soldier(sim,a:Dictionary,dt:float)->void:
	var at:Vector3=a.pos
	var dest:Vector3=a.shelter if a.pressure>.0 and a.shelter.is_finite() else a.post
	march.walk(sim,troops,a,dest,dt)
	var moving:bool=a.vel.length_squared()>.15
	if a.check<=.0:
		a.check=.32+float(a.uid%5)*.055
		a.target=fire.select(sim,a) if not moving else -1
		a.cover=not moving and sim.space.crouchable(at)
		if a.cover and a.target>=0:
			a.cover=sim.space.shield_from(sim.foes[a.target].pos,at).is_finite()
	var focus:bool=not moving and a.target>=0 and sim.foes[a.target].hp>.0
	# A rifle pair on each flank can help cover the ferry. Never reassign a
	# medic, someone under fire or a soldier covering a live ground contact.
	var anti_air:=false
	if sim.space.airborne and not (focus or moving) and a.pressure<=.0 and a.uid%3==1:
		var flight=sim.battle.flight
		anti_air=flight.clock>1.65 and sim.battle.visible(sim,at+UP*1.45,flight.center())
	var duck:bool=not moving and (a.pressure>.0 or (not anti_air and a.cover and a.delay>.53 and a.kick<=.0))
	var facing:Vector3=a.vel if moving else Vector3.FORWARD
	var pitch:=.0
	var watch:=sin(clock*1.39+a.uid)
	if focus:
		var f:Dictionary=sim.foes[a.target]
		facing=f.pos-a.pos
		var gap:=maxf(.48,facing.slide(UP).length())
		pitch=atan2(facing.y-.17-(.43 if f.in_cover else .0),gap)
		facing=facing.slide(UP).rotated(UP,asin(minf(.65,.145/gap)))
	elif anti_air:
		facing=sim.battle.flight.center()-at-UP*1.43
		pitch=atan2(facing.y,maxf(.5,facing.slide(UP).length()))
		facing=facing.slide(UP)
	elif not moving:facing.x=watch*.33
	sim.orient(a,facing,8.3,dt)
	a.pitch=move_toward(a.pitch,pitch,dt*3.1)
	a.scan=move_toward(a.scan,.0 if focus or moving or anti_air else watch*.32,dt*2.3)
	a.low=move_toward(a.low,.96 if duck else .0,dt*4.6)
	a.in_cover=a.low>.56
	if (focus or anti_air) and not duck and a.low<=.0 and a.delay<=.0 and a.hit<=.0 and a.load_time<=.0 and a.ammo>0:
		if sim.forward(a).dot(facing.normalized())>.997 and absf(a.pitch-pitch)<.04:
			if anti_air:fire.air_cover(sim,troops,a)
			else:fire.shoot(sim,troops,a,sim.foes[a.target])
	a.amount=1.
	if a.ammo<=0 and a.load_time<=.0 and a.kick<=.0:
		a.load_time=1.84
		a.rounds=0
	if a.load_time>.0:
		a.action="reload"
		a.phase=1.-a.load_time/1.84
		a.load_time=maxf(.0,a.load_time-dt)
		if a.load_time<=.0:a.ammo=22
	elif not moving and a.low>.01:
		a.action="cover"
		a.amount=.16 if a.uid%2 else -.16
		a.phase=a.low
	elif a.kick>.0 and not moving:
		a.action="shoot"
		a.phase=1.-a.kick/.15
	elif focus or anti_air:
		a.action="aim"
		a.phase=.72+.09*watch
	else:
		a.action="carry"
		a.phase=fposmod(.34*clock+a.uid*.13,1.)
		a.amount=clampf(a.vel.length()/6.,.0,1.)
	sim._stride(a,dt)

func tick(sim,dt:float)->void:
	if troops.is_empty() or dt<=.0 or sim.player.hp<=.0 or sim.lost:return
	clock+=dt
	march.orders(sim,troops,dt)
	fire.tick(dt)
	for i in troops.size():
		var a:=troops[i]
		Reaction.decay(a,dt)
		a.hit=maxf(.0,a.hit-dt)
		if a.hp<=.0:
			a.action="death"
			a.death_age+=dt
			a.phase=minf(1.,a.death_age/.69)
			continue
		a.kick=maxf(.0,a.kick-dt)
		a.delay=maxf(.0,a.delay-dt)
		a.pressure=maxf(.0,a.pressure-dt)
		a.check-=dt
		if a.hp<=23. and a.treat<0 and not a.treated:_rescue(sim,i,dt)
		elif a.treat>=0:_assist(sim,a,dt)
		else:_soldier(sim,a,dt)
	march.friend_z=march._friendly_edge(troops)
