## Alternate players for repeatable headless and camera tests. The only state
## it mutates is its own controller timers; it can only press(), then tick().
extends RefCounted

enum Style { MIXED, KNIFE, GUN, BASIC }
var style:=Style.MIXED
var last_weapon:=0.
var last_skill:=0.
var last_action:=0.
var last_evade:=0.
var last_guard:=0.
var clock:=0.
var actions:Dictionary={}
var movement:=Vector2.ZERO
var held:Dictionary={}
var _lane:=Vector3.INF

func _button(sim,key:String) -> void:
	actions[key]=int(actions.get(key,0))+1
	sim.press(key)

func _sidestep(sim,e:Dictionary) -> Vector2:
	var p:Vector3=sim.player.pos
	var dir:=Vector3(e.shoot_dir)
	var normal:=Vector3(-dir.z,0.,dir.x)
	if e.pattern in ["smash","slash"]:
		normal=(p-e.pos).normalized()
	var best:=-INF
	var result:=Vector2.ZERO
	for angle in [0.,PI,.77,-.77,PI+.73,PI-.73]:
		var arrow:=normal.rotated(Vector3.UP,angle)
		var x:Vector3=sim.space.first_hit(p,p+arrow*3.6,true)
		var value:=x.distance_to(p)
		if e.pattern=="smash":value+=x.distance_to(e.aim)
		else:value+=absf((x-e.pos).dot(normal))
		if value>best:
			result=Vector2(arrow.x,arrow.z)
			best=value
	return result

# Pick a nearby floor corner with room to aim past the lip of a walkway.
# The walkable footprint alone cannot tell us what is overhead.
func _firing_lane(sim,perch:Vector3) -> Vector3:
	var at:Vector3=sim.player.pos
	var best:=INF
	var result:=Vector3.INF
	for spot:Vector3 in sim.space.corners:
		var cost:=at.distance_to(spot)
		if cost>=best or cost<.4:continue
		var delta:=perch-spot
		# Leave a little room below the camera's .77 radian pitch limit.
		if delta.slide(Vector3.UP).length()<delta.y*1.1:continue
		if not sim.space.can_shoot(spot,perch):continue
		var shoulder:=delta.cross(Vector3.UP).normalized()*.36
		var eye:=spot+Vector3.UP*1.43
		var chest:=perch+Vector3.UP*1.32
		if sim.space.cast(eye+shoulder,chest).zone!="miss":continue
		if sim.space.cast(eye-shoulder,chest).zone!="miss":continue
		result=spot
		best=cost
	return result

func step(sim,dt:float) -> void:
	clock+=dt
	var p:Dictionary=sim.player
	held={"attack":true}
	movement=Vector2.ZERO
	if sim.target<0 or sim.target>=sim.foes.size():
		if p.hand!="knife" and p.ammo<.55*p.capacity and p.reload<=0.:_button(sim,"reload")
		sim.tick(dt,movement,Vector3.INF,{})
		return
	var f:Dictionary=sim.foes[sim.target]
	var distance:float=p.pos.distance_to(f.pos)
	var blocked:bool=not sim.space.can_run(p.pos,f.pos)
	var in_sight:bool=sim.space.can_shoot(p.pos,f.pos)
	var weapon:bool=p.hand!="knife"
	# A shoulder can still be behind a cabinet when the sight line grazes
	# its edge. An actual player moves out, instead of firing at it forever.
	if weapon and sim.aim_blocked and sim.shot_age<.42 and sim.last_shot.get("blocked",false):
		in_sight=false
	var goal:Vector3=f.pos
	if weapon and f.has("perch") and f.fixed and not f.get("descending",false) and sim.aim_blocked:
		in_sight=false
		# A clear path underneath is still out of reach for close skills.
		blocked=true
		held.erase("attack")
		if not _lane.is_finite() or p.pos.distance_to(_lane)<.4:
			_lane=_firing_lane(sim,f.pos)
		if _lane.is_finite():goal=_lane
	else:_lane=Vector3.INF
	var want_gun:bool=p.gun!="" and style!=Style.KNIFE and (
		style==Style.GUN or sim.index>=6 or distance>8.2 and in_sight)
	if style==Style.BASIC:want_gun=weapon
	if want_gun!=weapon and clock-last_weapon>.7 and p.reload<=0.:
		last_weapon=clock
		_button(sim,"switch")
	if weapon and in_sight and distance>3.5:
		held["aim"]=true
	elif not in_sight or ((not weapon or blocked) and (distance>3.15 or blocked)):
		var corner:Vector3=sim.space.corner(p.pos,goal)
		var dir:Vector3=(corner-p.pos).normalized()
		movement=Vector2(dir.x,dir.z)
		held["run"]=true
	if style!=Style.BASIC:
		if clock-last_skill>.56 and p.action not in ["parry","special","finisher","dodge"] and f.hp>0.:
			if sim.index>=3 and p.focus>=99.99 and (weapon and in_sight or not blocked and distance<=5.7):
				_button(sim,"ultimate")
				last_skill=clock
			elif sim.index>=1 and p.cooldown<=0. and (weapon and in_sight or not blocked and distance<=5.4) and (f.armor>0. or f.hp>=54.):
				_button(sim,"special")
				last_skill=clock
			elif distance<2.72 and not blocked and f.armor>0. and clock-last_action>.58:
				_button(sim,"heavy")
				last_action=clock
		var soon:=.17
		var threat:Dictionary={}
		for e in sim.foes:
			if e.hp>0. and e.warning!="" and e.warning_left<=soon:
				soon=e.warning_left
				threat=e
		if not threat.is_empty():
			held={}
			if threat.warning=="gold":
				held["guard"]=true
				if clock-last_guard>.32 and p.action!="parry":
					last_guard=clock
					_button(sim,"guard")
			else:
				movement=_sidestep(sim,threat)
				if sim.dodge_cd<=0. and clock-last_evade>.37:
					last_evade=clock
					_button(sim,"dodge")
	sim.tick(dt,movement,Vector3.INF,held)
