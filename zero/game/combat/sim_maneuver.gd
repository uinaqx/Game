## Movement and reactions for the deck encounters. All decisions use the
## fixed-step clock, the survey and the actual path of a round already fired.
extends RefCounted

const RIFLES:=["sentry","marksman","grenadier","smg","shotgun"]
const UP:=Vector3.UP
const Special=preload("res://combat/specialists.gd")
# Leave room for the crouching rifle, which extends a metre from the root.
const LIP_GAP:=1.18

static func prepare(sim,f:Dictionary)->void:
	# A tank blast or a retreat order can pin a reserve before its first
	# tick. Use a private timer as the guard. merge() preserves any
	# suppression the actor has already received.
	if f.has("respond_cd"):return
	f.merge({
		"pressure":0.,"respond_in":0.,"respond_cd":0.,"sidestep":0.,"flinch":0.,
		"shot_seen":0 if sim.elapsed<.5 else sim.stats.shot,"last_hp":f.max_hp,"last_plate":f.max_armor,"sight":0.,
		"avoid_full":maxf(.01,f.avoid),"memory":f.get("memory",sim.player.pos),"memory_time":.04,"last_action":"","slam_cd":0.,
		"shelter":Vector3.INF,"seek_time":0.,"look_for_cover":0.,"rise_cd":0.,"depth":0.,
		"prev_pos":f.pos,"clear_step":Vector3.ZERO,"free_time":0.
	})

## A nearby strike on the far side of a wall does not reveal the player's
## aim. Only a round passing by, or a direct impact, prompts the reaction.
static func _nearby(sim,f:Dictionary)->float:
	if f.shot_seen==sim.stats.shot:return 0.
	f.shot_seen=sim.stats.shot
	var shot:Dictionary=sim.last_shot
	if shot.is_empty() or shot.seq!=f.shot_seen:return 0.
	var point:Vector3=shot.point
	var start:Vector3=shot.origin
	if start.distance_squared_to(point)<.001:return 0.
	var chest:Vector3=f.pos+UP*(1.21-.5*f.depth)
	var pass_by:=Geometry3D.get_closest_point_to_segment(chest,start,point)
	var gap:=pass_by.distance_to(chest)
	if gap>1.57 or not sim.space.can_shoot(start,f.pos):return 0.
	if f.respond_cd<=0. and f.sidestep<=0.:
		var side:Vector3=(sim.player.pos-f.pos).normalized().cross(UP)
		var away:float=(chest-pass_by).dot(side)
		if absf(away)>.21:f.off=signf(away)
	return .22+.45*(1.-smoothstep(.4,1.57,gap))

static func observe(sim,f:Dictionary,dt:float,visible:bool)->void:
	prepare(sim,f)
	f.pressure=maxf(0.,f.pressure-dt*.76)
	f.respond_cd=maxf(0.,f.respond_cd-dt)
	f.sidestep=maxf(0.,f.sidestep-dt)
	f.slam_cd=maxf(0.,f.slam_cd-dt)
	f.look_for_cover=maxf(0.,f.look_for_cover-dt)
	f.rise_cd=maxf(0.,f.rise_cd-dt)
	f.free_time=maxf(0.,f.free_time-dt)
	f.seek_time=maxf(0.,f.seek_time-dt)
	if visible:
		f.sight+=dt
		f.memory=Special.target(sim,f).pos
		f.memory_time=.52
	else:
		f.sight=0.
		f.memory_time-=dt
		if f.memory_time<=0. or f.pos.distance_squared_to(f.memory)<.4:
			f.memory=sim._contact if f.has("sector") and sim._contact.is_finite() else Special.target(sim,f).pos
			f.memory_time=.38
	var struck:bool=f.hp<f.last_hp or f.armor<f.last_plate
	var impulse:=_nearby(sim,f)
	f.last_hp=f.hp
	f.last_plate=f.armor
	if struck:impulse=.74
	if impulse>0.:
		var sudden:bool=f.pressure<.31
		f.pressure=minf(1.,f.pressure+impulse)
		# A committed tell, a parry stagger and the opening story beat take
		# precedence. Repeated impacts cannot reset their clocks.
		if f.respond_cd<=0. and f.respond_in<=0. and f.avoid<=0. and not f.misfire and f.stun<=0.:
			f.respond_in=float([.16,.112,.086][sim.difficulty])
			if sudden and struck and f.warning=="" and f.rush_left<=0. and f.recovery<=0. and f.depth<=0. and f.armor<=0.:
				f.flinch=.085 if f.boss else .11
	f.respond_in=maxf(0.,f.respond_in-dt)
	if f.stun>0.:
		f.depth=0.;f.flinch=0.;f.sidestep=0.;f.seek_time=0.
		f.shelter=Vector3.INF

static func recoil(sim,f:Dictionary,dt:float)->bool:
	if f.flinch<=0.:return false
	f.flinch=maxf(0.,f.flinch-dt)
	f.action="hurt"
	f.phase=1.-f.flinch/.125
	f.amount=.45 if f.boss else .89
	f.vel=f.vel.move_toward(Vector3.ZERO,dt*37.)
	f.pos=sim.space.slide(f.pos,f.vel*dt)
	return true

## Do not crowd a partner's chosen position, even before they get there.
static func _taken(sim,f:Dictionary,point:Vector3)->bool:
	for partner in sim.foes:
		if partner.uid==f.uid or partner.hp<=0.:continue
		if partner.pos.distance_squared_to(point)<2.6:return true
		if partner.get("seek_time",0.)>0. and partner.shelter.distance_squared_to(point)<2.6:return true
	return false

## Find a reachable place along the back edge of a low object. The line to
## the player must be clear standing up AND protected once the actor ducks.
static func _shelter(sim,f:Dictionary,limit:float)->Vector3:
	var best:=limit*limit
	var found:=Vector3.INF
	var eye:Vector3=Special.target(sim,f).pos
	for r:Rect2 in sim.space.low:
		var center:=r.get_center()
		var to:=center-Vector2(eye.x,eye.z)
		var where:=Vector3(clampf(f.pos.x,r.position.x+.31,r.end.x-.31),0.,
			clampf(f.pos.z,r.position.y+.31,r.end.y-.31))
		if absf(to.y)*r.size.x>absf(to.x)*r.size.y:
			where.z=center.y+signf(to.y)*(r.size.y*.5+LIP_GAP)
		else:
			where.x=center.x+signf(to.x)*(r.size.x*.5+LIP_GAP)
		var cost:=where.distance_squared_to(f.pos)
		if cost>=best or where.distance_squared_to(eye)<18.:continue
		if not sim.space.clear(where) or not sim.space.can_run(f.pos,where):continue
		if not sim.space.can_shoot(eye,where) or not sim.space.shield_from(eye,where).is_finite():continue
		if _taken(sim,f,where):continue
		best=cost
		found=where
	return found

static func _use_cover(sim,f:Dictionary,dt:float,d:float,pressured:bool)->bool:
	var enemy:Vector3=Special.target(sim,f).pos
	var sheltered:bool=d>2.75 and sim.space.shield_from(enemy,f.pos).is_finite()
	var may_hide:bool=(f.kind!="shotgun" or pressured) and f.rise_cd<=0. and f.reserves<2 and f.flank<.85
	var arrived:bool=f.seek_time>0. and f.pos.distance_squared_to(f.shelter)<.011
	if not sheltered:f.duck=0.
	if f.depth<=0. and sheltered and may_hide and (pressured or arrived):
		var front:Vector3=f.pos+(enemy-f.pos).normalized()*1.07
		if sim.space.can_cut(f.pos,front):
			f.reserves+=1
			f.duck=.63 if f.kind=="marksman" else .52
			f.seek_time=0.;f.sidestep=0.
			f.shelter=Vector3.INF
	if f.duck>0. or f.depth>0.:
		f.duck=maxf(0.,f.duck-dt)
		f.depth=move_toward(f.depth,1. if f.duck>0. else 0.,dt*(7.6 if f.duck>0. else 5.6))
		f.vel=Vector3.ZERO
		f.in_cover=sheltered and f.depth>.66
		f.action="cover"
		f.phase=f.depth
		f.amount=float(f.off)*(.32+.61*(1.-f.depth))
		sim.orient(f,enemy-f.pos,6.,dt)
		if f.depth<=0.:
			# Leave the head and shoulders exposed after rising to fire.
			f.rise_cd=1.27
			f.wait=maxf(f.wait,.105)
		return true
	if not may_hide or d<4.3:
		f.seek_time=0.
		return false
	if f.seek_time>0.:
		if not arrived and sim.space.shield_from(enemy,f.shelter).is_finite():return false
		f.seek_time=0.
	if not pressured:
		if sheltered or f.look_for_cover>0. or f.wait<.22 and d<13.6:return false
		if Special.target(sim,f).hand=="knife":return false
	f.look_for_cover=.68
	f.shelter=_shelter(sim,f,4.5 if pressured else (3.95 if f.kind=="marksman" else 3.1))
	if f.shelter.is_finite():
		f.seek_time=1.26
		f.sidestep=0.;f.nav_left=0.
	return false

## Select one side per step. Count usable floor, line of sight and partners,
## instead of changing direction every frame when wedged against a wall.
static func _choose_side(sim,f:Dictionary,dir:Vector3,flanking:bool=false)->void:
	var best:=-INF
	var side:Vector3=dir.cross(UP)
	for sign_side:float in [1.,-1.]:
		var point:Vector3=sim.space.first_hit(f.pos,f.pos+side*sign_side*(4.8 if flanking else 2.6),true)
		var score:=point.distance_to(f.pos)
		if sign_side==f.off:score+=.32
		if not sim.space.can_shoot(point,Special.target(sim,f).pos):score-=1.4
		if flanking and not sim.space.shield_from(point,Special.target(sim,f).pos).is_finite():score+=3.
		for partner in sim.foes:
			if partner.uid==f.uid or partner.hp<=0.:continue
			score-=maxf(0.,3.4-point.distance_to(partner.pos))
		if score>best:
			best=score
			f.off=sign_side
	f.move_cd=sim.rng.randf_range(.73,1.26)

static func react(sim,f:Dictionary,dt:float,d:float,dir:Vector3)->bool:
	var response:bool=f.respond_in<=0. and f.respond_cd<=0. and f.pressure>.21
	if response:f.respond_cd=1.12
	if f.kind in RIFLES and _use_cover(sim,f,dt,d,response):return true
	if response and f.armor<=0. and f.seek_time<=0. and d>2.8:
		f.sidestep=.32 if f.kind=="blade" else .43
		_choose_side(sim,f,dir)
	return false

## Distance to the first partner in a proposed firing or charge lane.
static func partner_in_lane(sim,f:Dictionary,dir:Vector3,d:float,rush:bool=false)->float:
	var first:=INF
	for other in sim.foes:
		if other.uid==f.uid or other.hp<=0. or other.in_cover and not rush:continue
		var gap:Vector3=other.pos-f.pos
		var along:=gap.dot(dir)
		if along<.15 or along>d-.2:continue
		var width:=.86 if rush else (.57 if other.role=="heavy" else .44)
		if (gap-dir*along).length_squared()<width*width:first=minf(first,along)
	return first

static func _separate(sim,f:Dictionary,velocity:Vector3,dir:Vector3)->Vector3:
	var adjust:=Vector3.ZERO
	for partner in sim.foes:
		if partner.uid==f.uid or partner.hp<=0.:continue
		var away:Vector3=f.pos-partner.pos
		var dist:=away.length()
		if dist<1.98:
			adjust+=away.normalized()*minf(2.35,(1.98-dist)*2.15)
		if partner.warning=="" or partner.pattern not in ["shot","charge"]:continue
		var aim:Vector3=partner.shoot_dir
		var along:=away.dot(aim)
		if along<0. or along>partner.reach:continue
		var side:=away-aim*along
		var width:=1.32 if partner.pattern=="charge" else .85
		if side.length()>=width:continue
		if side.length()<.08:side=dir.cross(UP)*float(f.off)
		adjust+=side.normalized()*2.18
	return (velocity+adjust).limit_length(velocity.length())

static func _step(sim,f:Dictionary,dt:float,desired:Vector3,dir:Vector3,chasing:bool)->void:
	if f.free_time>0.:desired=f.clear_step
	elif f.seek_time<=0.:desired=_separate(sim,f,desired,dir)
	var before:Vector3=f.pos
	# Follow the graph tightly at a corner. Ease into and out of open steps.
	if chasing and f.nav_left>0.:
		f.vel=desired.limit_length(before.distance_to(f.nav_point)/dt)
	else:
		f.vel=f.vel.move_toward(desired,dt*(22. if f.role=="heavy" else 31.))
	f.pos=sim.space.slide(before,f.vel*dt)
	f.vel=(f.pos-before)/dt
	# Compare actual displacement across ticks, including crowd resolution.
	# A short sidestep clears a doorway without a position teleport.
	if f.pos.distance_squared_to(f.prev_pos)<dt*dt*.32 and desired.length_squared()>.9:
		f.stopped+=dt
		if f.stopped>.26:
			f.nav_left=0.;f.seek_time=0.;f.move_cd=0.
			_choose_side(sim,f,dir)
			f.clear_step=dir.cross(UP)*float(f.off)*f.speed*.89
			f.free_time=.26;f.stopped=0.
	else:f.stopped=0.
	f.prev_pos=f.pos

static func move(sim,f:Dictionary,dt:float,d:float,dir:Vector3,mode:String,pursue:bool,crossed:bool)->void:
	var speed:float=f.speed*(1.18 if f.aggressive else 1.)
	var melee:=mode not in ["shot","rocket","grenade"]
	var flanking:bool=f.flank>.95
	var pressured:bool=f.sidestep>0.
	var brace:bool=f.armor>0. and f.pressure>.32 and f.role=="heavy"
	var desired:=Vector3.ZERO
	if f.move_cd<=0. and not pursue and f.seek_time<=0.:
		if not flanking and sim.rng.randf()<.42:f.off=-f.off
		_choose_side(sim,f,dir,flanking)
	var side:Vector3=dir.cross(UP)*float(f.off)
	if f.seek_time>0.:
		var to_lip:Vector3=f.shelter-f.pos
		desired=to_lip.normalized()*minf(speed*1.22,sqrt(55.*to_lip.length()))
	elif pressured:
		desired=(side+dir*(.72 if melee else -.18)).normalized()*speed*1.19
	elif f.get("plan","")=="flank" and sim.elapsed<f.until and d>3.45 and f.pos.distance_squared_to(f.sector)>.71:
		desired=sim.steer(f,f.sector,dt)*speed*1.16
	elif f.get("plan","")=="cover" and sim.elapsed<f.until and not pursue and not crossed and d>4.:
		desired=side*speed*.116
	elif pursue:
		var course:Vector3=sim.steer(f,f.memory,dt)
		if f.nav_left<=0. and d>3.1:
			var bias:=.26 if f.kind=="blade" else .18
			if f.kind=="chief":bias=.4
			var arc:Vector3=(course+side*bias*smoothstep(3.,6.4,d)).normalized()
			if sim.space.can_run(f.pos,f.pos+arc*1.13):course=arc
		desired=course*speed*(1.24 if melee and d>8. else 1.)
	elif flanking or crossed:
		desired=(side+dir*(.38 if d>4. else -.22)).normalized()*speed
	elif d<1.12 or not melee and d<3.3:
		desired=(side*.62-dir*.79)*speed*.74
	else:
		var ratio:=.39 if melee else (.42 if f.kind=="marksman" else .62)
		if f.kind=="chief":ratio=.76
		desired=side*speed*ratio
		if f.kind=="shotgun" and d>4.3:desired+=dir*2.2
		elif d>9. and f.kind!="marksman":desired+=dir*.79
		if f.wary and f.wait>.46:desired*=.61
	if sim.index<6 and melee and d>3.3 and not f.boss:
		# The second attacker screens a side while the first occupies
		# blade range. Keep a way out even in a narrow opening.
		for partner in sim.foes:
			if partner.uid==f.uid or partner.hp<=0. or partner.kind not in ["blade","shield","chief"]:continue
			if partner.pos.distance_to(sim.player.pos)<minf(d-.25,3.9):
				desired=desired*.34+side*speed*.21
				break
	if brace:desired*=.7
	_step(sim,f,dt,desired,dir,pursue)
	var looking:Vector3=dir if f.sight>0. else (f.memory-f.pos).normalized()
	if f.sight<=0. and f.vel.length_squared()>1.:looking=f.vel.normalized()
	sim.orient(f,looking,5.6 if f.role=="heavy" else 8.9,dt)
	if brace and f.kind=="shield":
		f.action="guard";f.phase=.65;f.amount=1.
	elif not melee and f.sight>.08 and not pursue and not pressured and f.seek_time<=0.:
		f.action="aim";f.phase=.71;f.amount=1.
	else:sim.gait(f,dt)
