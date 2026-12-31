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
const GUARD_BEAT:=.39
var _shelter:=.0
var _recover:=false
var _safe:=Vector3.INF
var _return:=.0
const STRAFE_INTERVAL:=1.55
const EARLY_GUARD:=.30
var _side:=1.
var _next_step:=.0
var _reacquire:=.0
var _shots:=0
var _hits:=0
var _missed:=0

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

# Cover between two exposed lanes. Score the nearest corners lower when
# several active attackers share their firing angle.
func _fallback(sim) -> Vector3:
	var best:=INF
	var result:=Vector3.INF
	var pos:Vector3=sim.player.pos
	for spot:Vector3 in sim.space.corners:
		var d:=pos.distance_to(spot)
		if d>20. or d<1.35:continue
		var cost:=d
		if not sim.space.can_run(pos,spot):cost+=3.
		for e in sim.foes:
			if e.hp<=.0:continue
			var clear:bool=sim.space.can_shoot(e.pos,spot)
			if clear:cost+=18. if e.kind!="blade" else 4.
			cost+=maxf(0.,7.-e.pos.distance_to(spot))*(2. if clear else .76)
		if cost<best:
			result=spot
			best=cost
	return result

func step(sim,dt:float) -> void:
	clock+=dt
	var p:Dictionary=sim.player
	held={"attack":true}
	movement=Vector2.ZERO
	# Draw with V before the first attack, even if a campaign has four
	# slots or the first target is still out of view. A delayed draw must
	# not fire the starting rifle, spend its ammo or earn free focus.
	if style==Style.KNIFE and p.hand!="knife" and p.gun!="":
		held={}
		if last_weapon==.0 or clock-last_weapon>.7:
			last_weapon=clock
			_button(sim,"blade_slot")
		sim.tick(dt,movement,Vector3.INF,held)
		return
	if sim.target<0 or sim.target>=sim.foes.size():
		if p.hand!="knife" and p.ammo<.55*p.capacity and p.reload<=0.:_button(sim,"reload")
		sim.tick(dt,movement,Vector3.INF,{})
		return
	var f:Dictionary=sim.foes[sim.target]
	var distance:float=p.pos.distance_to(f.pos)
	var blocked:bool=not sim.space.can_run(p.pos,f.pos)
	var in_sight:bool=sim.space.can_shoot(p.pos,f.pos)
	if p.hand!="knife" and distance>sim.Arsenal.GUNS[p.hand].reach-.9:in_sight=false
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
	if style!=Style.BASIC and not sim.loadout.is_empty() and p.gun!="":
		# The wheel cycles guns only. Select the actual slot
		# instead of repeatedly cycling to the silenced sidearm after a knife.
		var belt:Array=sim.loadout
		var preferred:String="knife"
		if want_gun:
			preferred="pistol"
			if distance<6. and "shotgun" in belt:preferred="shotgun"
			elif distance>34. and "sniper" in belt:preferred="sniper"
			else:
				for kind in ["rifle","lmg","smg"]:
					if kind in belt:
						preferred=kind
						break
		if preferred!=p.hand and clock-last_weapon>.7 and p.reload<=.0:
			last_weapon=clock
			_button(sim,"slot"+str(belt.find(preferred)+1))
	elif want_gun!=weapon and clock-last_weapon>.7 and p.reload<=0.:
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
			if e.get("aim_ally",false):continue
			# Read live ordnance even if the thrower was knocked out.
			for shell in e.get("munitions",[]):
				if shell.left<=soon and sim.Tactics.Special._exposed(sim,shell):
					threat=e
					soon=shell.left
			if e.hp>0. and e.warning in ["gold","red"] and e.pattern not in ["grenade","rocket"] and e.warning_left<=soon:
				soon=e.warning_left
				threat=e
		# Gunfire has no warning. React to the first actual flash or hit;
		# don't use an internal aim clock as a substitute for the old HUD.
		var gunfire:Dictionary={}
		if sim.dodge_cd<=.0 and p.stun<=.075 and p.action not in ["dodge","slide","parry","finisher"] and clock-last_evade>.58:
			for e in sim.foes:
				if e.hp<=.0 or e.get("aim_ally",false) or e.pattern!="shot" or e.get("volley",0)<1:continue
				if sim.Tactics.danger(sim,e):
					gunfire=e
					break
		if sim.difficulty>0 and sim.index>=1 and not weapon and not want_gun and style!=Style.BASIC:
			# Sprint in the gaps and guard on approach. A bullet deflection
			# creates the opening for a heavy counter. Flashes are observable,
			# the hidden acquisition clock of a rifle is not.
			var hazard:=false
			var fired:=false
			for e in sim.foes:
				if e.hp<=.0 or e.get("aim_ally",false) or e.kind=="blade":continue
				if not sim.space.can_shoot(e.pos,p.pos):continue
				if e.get("volley",0)>0 and e.pattern=="shot":fired=true
				hazard=true
			if fired or sim.damage_age<.14:_shelter=clock+.385
			var covered:bool=p.invulnerable>.085 or p.action in ["finisher","parry","slide","dodge","special"]
			var over:bool=sim.counter>.21 and p.action!="parry"
			var rushing:bool=not blocked and ((p.cooldown<=.0 and distance<5.42) or (p.focus>=99. and distance<5.72))
			var drift:bool=distance>2.08 or blocked
			var pause:bool=p.action in ["slash","heavy"] and p.phase>.55 and not over
			# Block after the contact frame of a light cut. Below half
			# health, plant the feet after an armour break too. Don't step
			# further into the line of fire while waiting for a counter.
			var brace:=false
			if style==Style.KNIFE and sim.difficulty==2:
				brace=p.hp<.5*p.max_hp and p.action=="heavy" and p.phase>.51
				pause=pause or brace or (p.action=="slash" and p.phase>.34)
				if brace:rushing=false
			if hazard and threat.is_empty() and not covered and not rushing and (drift or pause or (clock<_shelter and not over and p.action not in ["slash","heavy"])):
				held={"guard":true,"run":true}
				if brace:movement=Vector2.ZERO
				elif distance<3.16 and not blocked:
					var step:Vector3=(f.pos-p.pos).normalized()
					movement=Vector2(step.x,step.z)
				if clock-last_guard>GUARD_BEAT:
					last_guard=clock
					_button(sim,"guard")
				gunfire={}
			elif not blocked and distance<3.16 and distance>=2.05:
				var step:Vector3=(f.pos-p.pos).normalized()
				movement=Vector2(step.x,step.z)
				held["run"]=true
				gunfire={}
			if covered or (over and not drift):gunfire={}
		# When outnumbered, strafe across a live lane. Alternate direction
		# on hard cover, and use the reload to step further under the lip.
		if sim.index>=1 and weapon and sim.difficulty==2 and style!=Style.BASIC:
			if _shots!=sim.stats.shot:
				_missed=0 if _hits!=sim.stats.hits else _missed+1
				_hits=sim.stats.hits
				_shots=sim.stats.shot
			if _missed>=4:
				_reacquire=clock+.64
				_missed=0
			# Spend an extra input sample crossing the muzzle before
			# reversing on a high-rate pad to avoid zigzagging in place.
			var interval:=STRAFE_INTERVAL+(.045 if dt<.02 and style==Style.MIXED else .0)
			var should_move:bool=sim.damage_age<3. or p.reload>.0 or clock<_reacquire or (sim.kills>0 and sim.kills<sim.total-1)
			if movement.length_squared()<.01 and in_sight and should_move and not f.get("descending",false):
				var across:Vector3=(f.pos-p.pos).cross(Vector3.UP).normalized()
				if clock>=_next_step:
					_side=-_side
					_next_step=clock+interval
				var delta:Vector3=across*_side
				if not sim.space.can_run(p.pos,p.pos+delta*.68):
					_side=-_side
					delta=-delta
					_next_step=clock+interval*.68
				if p.reload>.0 or clock<_reacquire:
					delta=(delta+.62*p.pos.direction_to(f.pos)).normalized()
					held.erase("aim")
					held["run"]=true
				movement=Vector2(delta.x,delta.z)
		if sim.difficulty==2 and style==Style.KNIFE:
			if not _recover and p.hp<15. and _return<clock and sim.damage_age<.72 and (weapon or p.focus<98.):
				_safe=_fallback(sim)
				_recover=_safe.is_finite()
				_return=clock+12.5
			if _recover and (_return<clock or p.hp>=62.):
				_recover=false
				_return=clock+5.
			if _recover and threat.is_empty() and (distance>2.45 or blocked):
				var nearby:float=p.pos.distance_to(_safe)
				if nearby<.41:
					held={"guard":true}
					# Renew the parry when a previously safe angle opens up.
					if clock-last_guard>GUARD_BEAT:
						last_guard=clock
						_button(sim,"guard")
					movement=Vector2.ZERO
				else:
					var way:Vector3=sim.space.corner(p.pos,_safe)
					var dir:Vector3=p.pos.direction_to(way)
					movement=Vector2(dir.x,dir.z)
					held={"run":true}
				if sim.damage_age<.15 and sim.dodge_cd<.015 and nearby>2.7:
					_button(sim,"dodge")
					last_evade=clock
				gunfire={}
		if sim.difficulty==2 and style==Style.MIXED and weapon and sim.index>=6 and p.hp<55. and p.invulnerable<.05:
			# Raise a guard against a second volley while waiting for the roll.
			if threat.is_empty() and sim.damage_age<EARLY_GUARD and p.reload<=.0 and p.ammo>0 and p.action not in ["special","finisher","slide","parry","dodge"] and p.focus<99.:
				held={"guard":true}
				if clock-last_guard>.39:
					last_guard=clock
					_button(sim,"guard")
				gunfire={}
		if not threat.is_empty():
			held={}
			if threat.warning=="gold" and threat.munitions.is_empty():
				held["guard"]=true
				if clock-last_guard>.32 and p.action!="parry":
					last_guard=clock
					_button(sim,"guard")
			else:
				movement=_sidestep(sim,threat)
				if sim.dodge_cd<=0. and clock-last_evade>.37:
					last_evade=clock
					_button(sim,"dodge")
		elif not gunfire.is_empty():
			movement=_sidestep(sim,gunfire)
			held={}
			last_evade=clock
			_button(sim,"dodge")
	sim.tick(dt,movement,Vector3.INF,held)
