## Outdoor fire teams. Sector activation belongs to the operation. The
## original combat clock still owns shots, warning lanes, parries and falls.
extends RefCounted

const AI=preload("res://combat/sim_ai.gd")
const Move=AI.Move
const Special=AI.Special
const RANGES:={"marksman":120.,"gunner":52.,"grenadier":20.,"sentry":30.,"smg":18.,"shotgun":11.}
const STRIKE_RANGE:=2.44

func _visible(sim,at:Vector3,mark:Vector3)->bool:
	if not sim.space.can_shoot(at,mark):return false
	var smoke=sim.get("smoke")
	return smoke==null or not smoke.blocks(at,mark)

## Break off the order, leaving any already released shells on their own
## trajectories. A new target always receives a fresh warning.
func _break_off(f:Dictionary)->void:
	f.warning="";f.wind=.0;f.pattern="";f.warning_left=.0
	f.sweep=false;f.locked=false;f.rush_left=.0
	f.wait=maxf(f.wait,.43+.11*(f.uid%3))
	f.bound_time=.0

func _post(sim,f:Dictionary)->void:
	Move.prepare(sim,f)
	f.merge({"age_on_post":.0,"reconsider":.0,"aim_ally":false,"blind":.0,
			"lane_blocked":.0,"shift_cd":.0,"bound":Vector3.INF,"bound_time":.0,
			"aim_scale":1.22 if f.kind=="marksman" else 1.09,
			"ballistic_reach":float(RANGES[f.kind])+2.})
	# A late-arriving team has its own reaction time, independent of the
	# index of its spawn point in the complete map.
	f.wait=minf(f.wait,1.02+.17*(f.uid%4))
	if f.kind=="marksman":f.wait=minf(f.wait,.85+.17*(f.uid%3))
	elif f.kind=="gunner":f.wait=maxf(f.wait,1.48)
	if f.kind in ["sentry","smg"]:
		# One rifle per sector takes the outside route. A second rifle can
		# immediately cover the movement from the original line.
		for other in sim.foes:
			if other.uid==f.uid:break
			if other.hp>0. and other.get("sector_id",0)==f.get("sector_id",0) and other.kind in ["sentry","smg"]:return
		if not f.has("aim_section"):_flank(sim,f,sim.player.pos)

## Choose a lane on the defender's own side of the advance. Sample the
## playable floor and prefer a view past the edge of the target's cover.
func _flank(sim,f:Dictionary,at:Vector3)->void:
	var distance:float=f.pos.distance_to(at)
	if distance<7.:return
	var post:Vector3=f.get("post",f.pos)
	var side:=signf(post.x-at.x)
	if side==.0:side=f.off
	var best:=-INF
	var center:Vector3=f.pos.lerp(at,clampf(1.-10./distance,.32,.68))
	for offset:float in [8.,12.,5.,-7.]:
		var point:=Vector3(at.x+side*offset,.0,center.z)
		if not sim.space.clear(point) or point.distance_squared_to(f.pos)<6.:continue
		if Move._taken(sim,f,point):continue
		var score:float=(1. if offset>0. else -1.)-.08*point.distance_to(f.pos)-.2*absf(8.-absf(offset))
		if sim.space.can_run(f.pos,point):score+=1.4
		if _visible(sim,point,at):
			score+=2.
			if not sim.space.shield_from(point,at).is_finite():score+=2.5
		if score>best:
			best=score
			f.bound=point
	if f.bound.is_finite():
		f.nav_left=.0
		f.bound_time=clampf(f.pos.distance_to(f.bound)/f.speed+.55,1.,4.6)

## Try a short displacement before giving up a firing position. The new
## angle must clear both the obstacle and the target's low cover.
func _shift(sim,f:Dictionary,at:Vector3,dir:Vector3)->void:
	f.shift_cd=1.2
	var side:Vector3=dir.cross(Vector3.UP)*f.off
	for offset:float in [2.7,-2.7,5.2,-5.2]:
		var point:Vector3=f.pos+side*offset+dir*1.1
		if not sim.space.clear(point) or not sim.space.can_run(f.pos,point):continue
		if not _visible(sim,point,at) or sim.space.shield_from(point,at).is_finite():continue
		if Move._taken(sim,f,point):continue
		f.nav_left=.0
		f.bound=point
		f.bound_time=absf(offset)/f.speed+.55
		return

## Choose between visible targets before beginning an attack. Never hand
## a locked shot or any of the following rounds of a burst to a new target.
func _select(sim,f:Dictionary,reach:float)->void:
	f.reconsider=.37+.064*(f.uid%3)
	var buddy:=false
	if sim.partner.is_up(sim) and f.depth<=.0:
		var pos:Vector3=sim.ally.pos
		var distance:float=f.pos.distance_to(pos)
		var player_d:float=f.pos.distance_to(sim.player.pos)
		if distance<=reach and _visible(sim,f.pos,pos):
			var first:bool=f.kind=="marksman" and f.attacks==0
			buddy=player_d>reach or not _visible(sim,f.pos,sim.player.pos)
			if not buddy and not first and player_d>3.8:
				buddy=distance+3.5<player_d or (f.uid+f.attacks)%3==0
			if buddy:
				for other in sim.foes:
					if other.uid!=f.uid and other.hp>0. and other.warning!="" and other.get("aim_ally",false):
						buddy=false
						break
	if buddy!=f.aim_ally:
		f.aim_ally=buddy
		f.sight=.0
		f.lane_blocked=.0

## Each viewport asks about its own operator. A shot at the other operator
## cannot trigger P1's perfect dodge, even if their positions overlap.
func threatens_partner(sim,f:Dictionary)->bool:
	if f.hp<=.0 or f.warning=="" or not f.get("aim_ally",false) or not sim.partner.is_up(sim):return false
	if not _visible(sim,f.pos,sim.ally.pos):return false
	if f.pattern=="shot" and sim.ally.in_cover and sim.space.shield_from(f.pos,sim.ally.pos).is_finite():return false
	return AI._danger(sim,f,sim.ally)

func _prefer_partner(sim,f:Dictionary,reach:float)->bool:
	var first:Vector3=sim.player.pos
	var second:Vector3=sim.ally.pos
	var d1:float=f.pos.distance_to(first)
	var d2:float=f.pos.distance_to(second)
	var sees_first:=_visible(sim,f.pos,first)
	var sees_second:=_visible(sim,f.pos,second)
	if sim.player.in_cover and sim.space.shield_from(f.pos,first).is_finite():sees_first=false
	if sim.ally.in_cover and sim.space.shield_from(f.pos,second).is_finite():sees_second=false
	if sees_first!=sees_second:return sees_second
	# A rifle holds its lane when both targets are in reach. Close guards
	# intercept the nearer operator, with a margin to avoid rapid switches.
	if not sees_first or f.kind=="blade" or minf(d1,d2)<5. or maxf(d1,d2)>reach:
		return d2<d1+(.85 if f.aim_ally else -.85)
	if absf(d1-d2)>5.:return d2<d1
	return (f.uid+f.attacks)%2==0

func _duo_target(sim,f:Dictionary,reach:float,rescue:bool)->void:
	var up:bool=sim.partner.is_up(sim)
	var lost_target:bool=not up if f.aim_ally else rescue
	if lost_target:_break_off(f)
	elif f.warning!="" or f.rush_left>.0 or f.reconsider>.0:return
	f.reconsider=.32+.04*(f.uid%3)
	var buddy:bool=up and (rescue or _prefer_partner(sim,f,reach))
	if buddy==f.aim_ally:return
	f.aim_ally=buddy
	f.sight=.0
	f.lane_blocked=.0
	f.nav_left=.0
	f.memory=Special.target(sim,f).pos
	f.seek_time=.0
	f.duck=.0
	f.depth=.0
	f.in_cover=false

## A guard already in striking distance gets the next opening. Without
## this check a succession of rifles can keep a shield waiting indefinitely.
func _yield_to_guard(sim,f:Dictionary)->bool:
	for other in sim.foes:
		if other.uid==f.uid or other.hp<=.0 or RANGES.has(other.kind) or other.get("standby",false):continue
		if not other.get("aim_ally",false) or other.wait>.1 or other.stun>.0 or other.recovery>.0:continue
		if other.pos.distance_to(sim.ally.pos)<STRIKE_RANGE and sim.space.can_cut(other.pos,sim.ally.pos):return true
	return false

## P2 can roll but cannot parry. Give each attack its own warning and
## reaction window while the first operator is awaiting rescue.
func _warn(sim,f:Dictionary,mode:String,d:float)->bool:
	if f.wait>.0 or f.sight<.21 or not AI._open_slot(sim,f,mode):return false
	var coop:bool=sim.partner.get("local")==true or sim.player.get("down",false)
	if coop and mode=="shot" and _yield_to_guard(sim,f):return false
	var manual:bool=f.get("aim_ally",false) and coop
	if manual and mode!="shot":
		for other in sim.foes:
			if other.hp>.0 and other.warning!="" and other.get("aim_ally",false):return false
	if not AI._telegraph(sim,f,mode,d):return false
	if mode=="shot":return true
	if manual:
		f.anticipation=maxf(.82,f.anticipation)
		f.warning_left=f.anticipation
		sim.cue.emit("red" if f.warning=="red" else "warn",.79,1.07)
	sim.alert_gap=float([.68,.52,.41][sim.difficulty])
	return true

## The original rush, launcher and blast resolver are player-specific.
## Against the second operator use a guarded approach and a strike, or
## the issued sidearm/rifle while closing. Never redirect a blast.
func _intercept(sim,f:Dictionary,dt:float,clear:bool)->void:
	var at:Vector3=sim.ally.pos
	var d:float=f.pos.distance_to(at)
	var dir:Vector3=f.pos.direction_to(at)
	var heavy:bool=f.kind in ["warden","shield"]
	var swing:bool=d<STRIKE_RANGE and sim.space.can_cut(f.pos,at)
	var can_fire:bool=heavy and d>3. and d<=(23. if f.boss else 13.) and (f.boss or f.last_action!="shot")
	if not clear or not (swing or can_fire) or can_fire and Move.partner_in_lane(sim,f,dir,d)<INF:
		if d>3. and d<6.:
			for other in sim.foes:
				if other.uid!=f.uid and other.hp>.0 and other.kind in ["blade","shield","warden"] and other.pos.distance_squared_to(at)<8.:
					_hold(sim,f,dir,dt)
					return
		_advance(sim,f,at,dir,dt)
		return
	_hold(sim,f,dir,dt)
	if swing:f.action="guard"
	if sim.forward(f).dot(dir)<.94:return
	if can_fire:
		_fire(sim,f,d,false)
		return
	# A sniper may already own the red warning lane. A short cut is
	# still available if the ordinary warning slot is free.
	var slam:bool=heavy and f.armor>.0 and f.slam_cd<=.0 and _warn(sim,f,"slam",d)
	if slam or _warn(sim,f,"slash",d):
		f.late=maxf(.3,f.late)
		f.danger=24. if slam else 16.

func _advance(sim,f:Dictionary,goal:Vector3,dir:Vector3,dt:float)->void:
	var course:Vector3=sim.steer(f,goal,dt)
	Move._step(sim,f,dt,course*f.speed*1.13,dir,true)
	sim.orient(f,dir if f.sight>.0 else course,7.,dt)
	sim.gait(f,dt)

## One pursuer closes for a blade-only fight. The rest maintain their
## firing angles instead of converging on the same doorway.
func _close(sim,f:Dictionary)->bool:
	if f.get("aim_section",-1)>=0 or sim.player.hand!="knife" or f.age_on_post<4.5 or f.aim_ally:return false
	var d:float=f.pos.distance_squared_to(sim.player.pos)
	if d<2.18*2.18:return false
	for other in sim.foes:
		if other.hp<=.0 or f.uid==other.uid:continue
		if other.pos.distance_squared_to(sim.player.pos)<d:return false
	return true

func _hold(sim,f:Dictionary,dir:Vector3,dt:float)->void:
	f.vel=Vector3.ZERO
	sim.orient(f,dir,5.1,dt)
	f.action="aim"
	f.phase=.72

func _fire(sim,f:Dictionary,d:float,grenade:bool)->bool:
	return _warn(sim,f,"grenade" if grenade else "shot",d)

## Look for a line around the cloud, using only the last sight picture.
## The two flanks sample opposite shoulders. Crossing a wall, crowding a
## partner or walking straight towards an invisible target costs the lane.
func _probe(sim,f:Dictionary,last:Vector3,dir:Vector3)->Vector3:
	var best:=.45
	var goal:Vector3=f.pos
	var side:Vector3=dir.cross(Vector3.UP)*f.off
	for step:float in [5.2,-5.2,2.6,-2.6]:
		var forward:=.65 if f.kind=="marksman" else 2.1
		var end:Vector3=f.pos+side*step+dir*forward
		var place:Vector3=sim.space.first_hit(f.pos,end,true).move_toward(f.pos,.12)
		if not sim.space.clear(place) or Move._taken(sim,f,place):continue
		var score:=place.distance_to(f.pos)
		if _visible(sim,place,last):score+=6.
		if score>best:
			best=score
			goal=place
	return goal

func _screened(sim,f:Dictionary,mark:Dictionary,dt:float)->bool:
	var smoke=sim.get("smoke")
	if smoke==null:return false
	var hidden:bool=smoke.blocks(f.pos,mark.pos)
	if f.pattern=="shot" and f.warning!="":hidden=hidden or smoke.blocks(f.pos,f.aim)
	if not hidden:
		if f.has("search"):
			f.erase("search")
			f.wait=maxf(f.wait,.24)
			f.sight=.0
			f.nav_left=.0
		return false
	if not f.has("search"):
		var burst:bool=f.sweep
		f.search={"last":f.aim if f.warning!="" else mark.pos,"age":.0,"next":.0,"point":f.pos,"arrived":false}
		_break_off(f)
		f.seek_time=.0;f.nav_left=.0;f.duck=.0;f.in_cover=false
		if burst:
			f.action="reload"
			f.recovery=1.29
			f.recovery_full=f.recovery
	var search:Dictionary=f.search
	search.age+=dt
	if AI.busy(sim,f,dt,false):return true
	f.depth=.0
	f.pitch=move_toward(f.pitch,.0,dt*1.6)
	var dir:Vector3=f.pos.direction_to(search.last)
	if dir.is_zero_approx():dir=sim.forward(f)
	if f.fixed:
		# Stay on the tripod and scan the two edges of the lost lane.
		f.memory=f.pos+dir.rotated(Vector3.UP,.26*sin(search.age*2.2))*8.
		Special.hold(sim,f,dt,false)
		return true
	var assault:bool=f.kind in ["blade","shield","warden"]
	if assault and not search.arrived:
		if f.pos.distance_squared_to(search.last)>1.6:
			_advance(sim,f,search.last,dir,dt)
			return true
		search.arrived=true
	if search.age>.3 and search.age>=search.next:
		search.next=search.age+(2.65 if f.kind=="marksman" else 1.85)
		search.point=_probe(sim,f,search.last,dir)
		f.off=-f.off
	if f.pos.distance_squared_to(search.point)>.36:_advance(sim,f,search.point,dir,dt)
	else:
		_hold(sim,f,dir,dt)
		f.action="guard"
	return true

func tick(sim,f:Dictionary,dt:float)->void:
	if f.get("standby",false):
		# Keep the original surveyed footing. Watch the assigned approach,
		# never track an unseen player's position through the walls.
		f.vel=Vector3.ZERO
		f.phase=.54+.14*sin(sim.elapsed*1.8+float(f.uid))
		f.yaw=f.seat_yaw+.19*sin(sim.elapsed*.87+float(f.uid))
		return
	var rifle:=RANGES.has(f.kind)
	var timer=sim.get("rescue_time")
	var rescue:bool=timer!=null and timer>.0
	var reach:float=RANGES.get(f.kind,23.) if f.hand!="pistol" else 15.
	if rifle and not f.has("age_on_post"):_post(sim,f)
	if f.has("aim_section"):
		sim.battle.platoon.fire.assign(sim,sim.battle.platoon.troops,f,reach,dt)
	elif rescue or sim.partner.get("local")==true:
		f.aim_ally=f.get("aim_ally",false)
		f.reconsider=f.get("reconsider",.0)-dt
		_duo_target(sim,f,reach,rescue)
	elif rifle:
		f.reconsider-=dt
		if f.warning=="" and f.reconsider<=.0:_select(sim,f,reach)
	elif f.warning=="" and f.get("aim_ally",false):f.aim_ally=false
	var mark:=Special.target(sim,f)
	if _screened(sim,f,mark,dt):return
	if f.has("aim_section") and (mark.get("down",false) or mark.hp<=.0):
		# A casualty cannot donate its last incoming volley to the player.
		# Already released ordnance continues independently in flight().
		if f.warning!="" and f.pattern not in ["grenade","rocket"]:_break_off(f)
		if not AI.busy(sim,f,dt,false):_hold(sim,f,sim.forward(f),dt)
		return
	if not rifle and f.has("aim_section") and (f.aim_section>=0 or f.aim_ally or f.pos.z>sim.battle.platoon.march.friend_z-13.):
		# Shield bearers protect the rifle line. At the boundary use the
		# sidearm rather than charging through the opposing formation.
		var facing:Vector3=f.pos.direction_to(mark.pos)
		var gap:float=f.pos.distance_to(mark.pos)
		var lane:=_visible(sim,f.pos,mark.pos)
		var blade:bool=f.aim_ally and f.pattern in ["smash","slash"] and f.warning_left<=dt and f.stun<=.0 and threatens_partner(sim,f)
		if AI.busy(sim,f,dt,lane):
			if blade and f.warning=="":sim.partner.receive(sim,f.danger,f.pos)
			return
		if Move.recoil(sim,f,dt):return
		if not lane or gap>14.:
			_advance(sim,f,mark.pos,facing,dt)
		elif gap<STRIKE_RANGE and f.aim_section<0:
			if f.aim_ally:_intercept(sim,f,dt,lane)
			else:
				_hold(sim,f,facing,dt)
				if sim.forward(f).dot(facing)>.94 and sim.space.can_cut(f.pos,mark.pos):_warn(sim,f,"slam" if f.slam_cd<=.0 else "slash",gap)
		else:
			_hold(sim,f,facing,dt)
			if sim.forward(f).dot(facing)>.96 and Move.partner_in_lane(sim,f,facing,gap)==INF:_fire(sim,f,gap,false)
		return
	if not rifle and not f.get("aim_ally",false):
		AI.tick(sim,f,dt)
		return
	if rifle:
		f.age_on_post+=dt
		f.shift_cd-=dt
	var clear:bool=Special.visible(sim,f) and (not f.aim_ally or not mark.down)
	# Sample the last locked strike before busy() consumes its footprint.
	# The shared resolver already dispatches all rifle damage itself.
	var strike:bool=not rifle and f.pattern in ["smash","slash"] and f.warning_left<=dt and f.stun<=.0 and threatens_partner(sim,f)
	if AI.busy(sim,f,dt,clear):
		if strike and f.warning=="" and mark.get("invulnerable",.0)<=.0:sim.partner.receive(sim,f.danger,f.pos)
		return
	f.pitch=move_toward(f.pitch,.0,dt*1.4)
	f.in_cover=false
	if not rifle:
		if not Move.recoil(sim,f,dt):_intercept(sim,f,dt,clear)
		return
	var d:float=f.pos.distance_to(mark.pos)
	var dir:Vector3=f.pos.direction_to(mark.pos)
	var open:bool=clear and d<=reach and (not f.fixed or Special.can_bear(sim,f))
	var screened:bool=open and mark.in_cover and sim.space.shield_from(f.pos,mark.pos).is_finite()
	var crossed:bool=open and Move.partner_in_lane(sim,f,dir,d)<INF
	var grenade:bool=f.kind=="grenadier" and (not f.aim_ally or f.has("aim_section")) and AI.Plan.style(f,d)=="grenade"
	f.blind=.0 if open else f.blind+dt
	f.lane_blocked=f.lane_blocked+dt if crossed or screened else .0
	var close:=_close(sim,f)
	if f.fixed:
		# Outflank the carriage to force the gunner off it. He leaves the
		# heavy weapon on its tripod and draws his sidearm to follow.
		if f.blind>3.6 or f.lane_blocked>4.5 or close:
			f.fixed=false
			f.kind="sentry"
			f.hand="pistol"
			f.ballistic_reach=17.
			f.wait=.8
			f.reconsider=.0
			return
		Special.hold(sim,f,dt,clear)
		if open and not crossed and sim.forward(f).dot(dir)>.985:_fire(sim,f,d,false)
		return
	if Move.recoil(sim,f,dt):return
	if f.has("aim_section") and f.pos.z>=sim.battle.platoon.march.friend_z-7.8:
		# Close the gap only as far as the next safe firing line. A blocked
		# flank repositions sideways instead of running against a boundary.
		if (not open or crossed or screened) and f.shift_cd<=.0:_shift(sim,f,mark.pos,dir)
		if f.bound_time>.0:
			f.bound_time-=dt
			f.bound.z=minf(f.bound.z,sim.battle.platoon.march.friend_z-6.5)
			if f.pos.distance_squared_to(f.bound)>.34 and sim.space.clear(f.bound):
				_advance(sim,f,f.bound,dir,dt)
				return
			f.bound_time=.0
		_hold(sim,f,dir,dt)
		if open and not crossed and sim.forward(f).dot(dir)>.95:_fire(sim,f,d,grenade)
		return
	if f.depth>.0 or not f.aim_ally and not close and (d<27. or f.pressure>.21):
		if Move.react(sim,f,dt,d,dir):return
	if f.sidestep>.0 or f.seek_time>.0:
		Move.move(sim,f,dt,d,dir,"shot",false,false)
		return
	var hold:float=2.45 if f.kind=="marksman" else .72+.19*(f.uid%3)
	var screened_out:bool=screened and f.lane_blocked>1.15 and not grenade
	if not close and f.bound_time<=.0 and d>6. and d<=reach and f.shift_cd<=.0:
		if screened_out or f.blind>hold:_shift(sim,f,mark.pos,dir)
	if f.bound_time>.0:
		f.bound_time-=dt
		if d>4.5 and f.pos.distance_squared_to(f.bound)>.44 and not close:
			_advance(sim,f,f.bound,dir,dt)
			return
		f.bound_time=.0
	# Keep a scoped rifle in place through a brief loss of contact. A
	# lasting obstruction, including a friendly crossing, costs the lane.
	if not open and f.blind<hold and d>5. and not close:
		_hold(sim,f,f.pos.direction_to(f.memory),dt)
		return
	if not open or close or screened_out:
		_advance(sim,f,mark.pos if clear or f.aim_ally else f.memory,dir,dt)
		return
	if crossed and not grenade:
		if f.lane_blocked<.38:_hold(sim,f,dir,dt)
		else:Move.move(sim,f,dt,d,dir,"shot",false,true)
		return
	if sim.forward(f).dot(dir)>.95 and _fire(sim,f,d,grenade):return
	if f.kind=="marksman" or d<2.5 or d>15. or f.wait<.36:
		_hold(sim,f,dir,dt)
	else:Move.move(sim,f,dt,d,dir,"shot",false,false)
