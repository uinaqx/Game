## The fire order is interruptible. Once clear of the hand or launcher each
## round owns its own clock, including when the shooter has since fallen.
extends RefCounted
const Sight=preload("res://cast/op_sight.gd")
const LAUNCH:=Vector3(.082,.121,.038)
const HAND:=Vector3(-.26,1.57,-.42)
const GAP:=.39
const BURST:=9
const PERIOD:=.105
const HEIGHT:=1.32
const BLAST:=Color("ff9847")

static func setup(f:Dictionary)->void:
	f.fixed=f.kind=="gunner" and f.entry<0
	f.seat_yaw=f.yaw
	f.sweep=false
	f.munitions=[]
	f.ordnance_cd=0.
	if f.fixed:f.wait=maxf(f.wait,1.66)

static func muzzle(f:Dictionary)->Vector3:
	var extra:=Vector3.ZERO
	if f.kind=="marksman":extra.z=-.36
	elif f.kind=="gunner":extra.z=-.56
	elif f.pattern=="rocket":extra=LAUNCH
	var local:=Sight.muzzle(f.hand,f.pitch)+extra.rotated(Vector3.RIGHT,f.pitch)
	return f.pos+local.rotated(Vector3.UP,f.yaw)

# A scoped weapon sights down onto the lower floor. Solve the actual bore
# including the stock pivot, rather than measuring pitch at the feet.
static func sight(f:Dictionary,target:Vector3)->void:
	var delta:Vector3=target-f.pos
	var flat:=Vector2(delta.x,delta.z).length()
	var offset:=(.145+LAUNCH.x if f.pattern=="rocket" else .145)
	var yaw:=atan2(-delta.x,-delta.z)
	f.yaw=yaw+asin(clampf(offset/maxf(.25,flat),-.67,.67))
	f.pitch=atan2(delta.y-1.46,flat)
	for _n in 2:
		var line:=target-muzzle(f)
		f.pitch=clampf(atan2(line.y,maxf(.22,Vector2(line.x,line.z).length())),-1.25,1.25)

## A field rifleman commits to one target for the entire order. Never
## replace sim.player, even temporarily: a parry or an impact can re-enter.
static func target(sim,f:Dictionary)->Dictionary:
	var slot:int=f.get("aim_section",-1)
	if slot>=0:return sim.battle.platoon.troops[slot]
	return sim.ally if f.get("aim_ally",false) else sim.player

static func visible(sim,f:Dictionary)->bool:
	var point:Vector3=target(sim,f).pos
	if f.pos.y<.1:return sim.space.can_shoot(f.pos,point)
	return sim.space.cast(f.pos+Vector3.UP*1.44,point+Vector3.UP*HEIGHT).zone=="miss"

static func can_bear(sim,f:Dictionary)->bool:
	var delta:Vector3=target(sim,f).pos-f.pos
	if f.kind=="gunner":
		# The carriage cannot be turned through its rear braces.
		return delta.length()>1.65 and Vector3.FORWARD.rotated(Vector3.UP,f.seat_yaw).dot(delta.normalized())>.26
	return delta.slide(Vector3.UP).length()>=maxf(2.4,f.pos.y*.91)

static func _lean_out(sim,f:Dictionary)->bool:
	if f.get("descending",false):return true
	if sim.foes.size()-sim.kills>1 or not sim._reinforcements.is_empty():return false
	f.descending=true
	f.descent=.0
	f.edge=Vector3.BACK if sim.index in [7,10] else Vector3.RIGHT*-signf(f.pos.x)
	return true

# Overwatch has a blind spot directly underneath. If the floor team falls,
# rappel past the railing so a knife-only run never needs a ranged kill.
static func descend(sim,f:Dictionary,dt:float)->bool:
	if not f.has("perch") or not f.fixed or not _lean_out(sim,f):return false
	f.descent+=dt
	var before:Vector3=f.pos
	var t:=clampf((f.descent-.24)/(f.perch.y/5.9),.0,1.)
	f.pos=f.perch+f.edge*(1.08*smoothstep(.0,.24,f.descent))
	f.pos.y=f.perch.y*(1.-smoothstep(.0,1.,t))
	f.vel=(f.pos-before)/dt
	f.action="guard";f.phase=.75;f.pitch=.0
	if t>=1.:
		f.fixed=false;f.descending=false
		f.vel=Vector3.ZERO
		f.wait=.56;f.nav_left=.0;f.prev_pos=f.pos
	return true

static func hold(sim,f:Dictionary,dt:float,clear:bool)->void:
	f.vel=Vector3.ZERO
	f.action="aim";f.phase=.72
	var at:Vector3=target(sim,f).pos if clear else f.memory
	var heading:Vector3=at-f.pos
	if f.kind=="gunner":
		var yaw:=atan2(-heading.x,-heading.z)
		var angle:=clampf(angle_difference(f.seat_yaw,yaw),-1.3,1.3)
		heading=Vector3.FORWARD.rotated(Vector3.UP,f.seat_yaw+angle)
	sim.orient(f,heading,1.8 if f.kind=="gunner" else 3.1,dt)
	f.pitch=move_toward(f.pitch,atan2(heading.y,maxf(.8,heading.slide(Vector3.UP).length())),dt*2.3)

# A bounded burst sweeps from its initial bead, past the target, and back
# through the other side. Motion never samples the player after lock.
static func sweep(sim,f:Dictionary,dt:float)->void:
	if not f.sweep:
		f.sweep=true
		f.volley=0
		f.next_round=.0
		f.axis=f.shoot_dir
		f.span=minf(.215,atan2(2.41,f.pos.distance_to(f.aim)))
		f.off=-f.off
	f.next_round-=dt
	f.warning_left=maxf(.0,f.next_round)
	f.phase=clampf(1.-f.next_round/PERIOD,.0,1.)
	if f.next_round>.0:return
	var angle:float=sin(f.volley*TAU/BURST)*f.span*f.off
	f.shoot_dir=f.axis.rotated(Vector3.UP,angle)
	var at:Vector3=f.pos+f.shoot_dir*float(f.get("ballistic_reach",32.))
	f.reach=f.pos.distance_to(sim.space.first_hit(f.pos,at))
	sight(f,f.pos+f.shoot_dir*f.pos.distance_to(f.aim)+Vector3.UP*HEIGHT)
	f.action="shoot";f.phase=.0;f.volley+=1
	f.next_round+=PERIOD;f.warning_left=f.next_round
	sim.Tactics._shoot(sim,f,false,f.danger,false)
	if f.warning=="" or f.volley>=BURST:
		f.sweep=false
		if f.hp>0. and f.stun<=.0 and not sim._ending:
			f.warning="";f.pattern="";f.wind=.0;f.warning_left=.0
			f.action="reload";f.phase=.0
			f.recovery=1.25;f.recovery_full=f.recovery;f.wait=1.25

static func _arc(a:Vector3,b:Vector3,rise:float,t:float)->Vector3:
	return a.lerp(b,t)+Vector3.UP*(4.*rise*t*(1.-t))

# Resolve the parabola against the same 3-D survey as the player's shots.
# Low partitions can be cleared, ceilings and the far lip of a wall cannot.
static func _path(sim,f:Dictionary,where:Vector3)->Dictionary:
	var rocket:bool=f.pattern=="rocket"
	var start:Vector3=muzzle(f) if rocket else f.pos+HAND.rotated(Vector3.UP,f.yaw)
	if sim.space.cast(f.pos+Vector3.UP*1.42,start).zone!="miss":return {}
	var target:=where+Vector3.UP*(.68 if rocket else .083)
	var d:=target.distance_to(start)
	var flight:=clampf(d/35.,.16,.86) if rocket else clampf(.56+d*.027,.67,1.07)
	var rise:=.0 if rocket else 1.7*flight*flight
	var prev:=start
	var steps:=1 if rocket else 16
	for n in range(1,steps+1):
		var next:=_arc(start,target,rise,float(n)/steps)
		var hit:Dictionary=sim.space.cast(prev,next)
		if hit.zone!="miss":
			if not rocket:return {}
			target=hit.point+hit.normal*.045
			if start.distance_to(target)<2.75:return {}
			flight=maxf(.12,start.distance_to(target)/35.)
			break
		prev=next
	return {"kind":f.pattern,"start":start,"pos":start,"dir":start.direction_to(target),
		"target":target,"rise":rise,"flight":flight,"left":flight+(.0 if rocket else .32),
		"radius":f.radius,"power":f.danger}

static func aim(sim,f:Dictionary)->bool:
	var rocket:bool=f.pattern=="rocket"
	f.radius=2.24 if rocket else 2.52 if f.boss else 2.15
	f.danger=44. if rocket else 24. if f.boss else 19.
	f.aim=target(sim,f).pos
	f.shoot_dir=f.pos.direction_to(f.aim)
	f.yaw=atan2(-f.shoot_dir.x,-f.shoot_dir.z)
	if rocket:sight(f,f.aim+Vector3.UP*.68)
	var first:=_path(sim,f,f.aim)
	if first.is_empty():
		f.ordnance_cd=1.2
		return false
	f.aim=first.target.slide(Vector3.UP)
	f.salvo=[first]
	if f.boss and not rocket:
		var side:Vector3=f.shoot_dir.cross(Vector3.UP)
		for sign_x:float in [-1.,1.]:
			var end:Vector3=sim.space.slide(f.aim,side*sign_x*2.67+f.shoot_dir*.86)
			if end.distance_to(f.aim)<1.45:end=sim.space.slide(f.aim,f.shoot_dir*sign_x*2.19)
			var extra:=_path(sim,f,end)
			f.salvo.append(first.duplicate() if extra.is_empty() else extra)
	f.release=.63*float([1.19,1.,.92][sim.difficulty])
	f.anticipation=f.release+first.left
	return true

static func commit(f:Dictionary)->void:
	f.locked=true
	f.last_salvo=f.pattern
	f.ordnance_cd=(2.7 if f.aggressive else 3.33) if f.boss else 6.9
	f.cast_age=.0;f.volley=0;f.phase=.0;f.action="aim"

static func launch(sim,f:Dictionary,dt:float)->void:
	f.cast_age+=dt
	f.warning_left=maxf(.0,f.anticipation-f.cast_age)
	f.wind=1.-f.warning_left/f.anticipation
	if f.volley<f.salvo.size():
		var until:float=f.release+GAP*f.volley-f.cast_age
		f.phase=clampf(1.-until/(f.release if f.volley==0 else GAP),.0,1.)
		if until<=.0:
			var shell:Dictionary=f.salvo[f.volley]
			shell.uid=(f.uid*10000+f.attacks)*10+f.volley
			f.munitions.append(shell)
			f.volley+=1
			sim.cue.emit("blast" if f.pattern=="rocket" else "gear",.57,1.23)
			if shell.kind=="rocket":sim.cue.emit("wind",.44,1.36)
	elif not f.munitions.is_empty():
		var since:float=f.cast_age-f.release-GAP*(f.volley-1)
		f.phase=minf(1.,since/.36)
		f.action="shoot" if since<.36 else "aim"
		f.warning_left=f.munitions.front().left
	else:
		f.pattern="";f.warning="";f.wind=.0;f.warning_left=.0
		f.wait=.63 if f.boss else 1.08
		f.recovery=.38;f.recovery_full=.38
		f.action="guard";f.phase=.0

static func _exposed(sim,shell:Dictionary)->bool:
	var at:Vector3=shell.target
	var p:Vector3=sim.player.pos
	if (p-at).slide(Vector3.UP).length_squared()>shell.radius*shell.radius:return false
	return sim.space.cast(at,p+Vector3.UP*.78).zone=="miss"

static func danger(sim,f:Dictionary)->bool:
	if not f.munitions.is_empty():return _exposed(sim,f.munitions.front())
	return f.volley==0 and _exposed(sim,f.salvo[0])

static func flight(sim,f:Dictionary,dt:float)->void:
	for i in range(f.munitions.size()-1,-1,-1):
		var shell:Dictionary=f.munitions[i]
		var previous:float=shell.left
		shell.left=maxf(.0,shell.left-dt)
		# The fuse continues on the ground. Keep this separate from the
		# throwing animation: the attacker may have fallen in the meantime.
		if shell.kind=="grenade" and previous>.32 and shell.left<=.32:
			var distance:float=sim.player.pos.distance_to(shell.target)
			sim.cue.emit("bounce",clampf(1.48-distance*.106,.18,1.48),.79)
		var t:=clampf(1.-(shell.left-(.0 if shell.kind=="rocket" else .32))/shell.flight,.0,1.)
		var point:=_arc(shell.start,shell.target,shell.rise,t)
		if point.distance_squared_to(shell.pos)>.000001:shell.dir=shell.pos.direction_to(point)
		shell.pos=point
		if shell.left>.0:continue
		f.munitions.remove_at(i)
		sim.fx.emit("blast",point,point+Vector3.UP*shell.radius,BLAST)
		sim.cue.emit("blast",.97,.73 if shell.kind=="rocket" else .91)
		if sim.has_method("splash"):sim.splash(shell)
		if _exposed(sim,shell):
			var gap:float=(point-sim.player.pos).slide(Vector3.UP).length()
			var falloff:=1.-.47*smoothstep(shell.radius*.38,shell.radius,gap)
			sim.incoming(f,shell.power*falloff,true)
