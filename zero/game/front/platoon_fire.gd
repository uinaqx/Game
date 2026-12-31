## Both operators and both rifle sections share one threat model. The
## original combat clock owns enemy fire orders, shot rays and recovery.
extends RefCounted
const Support=preload("res://front/mate_fire.gd")
const Audio=preload("res://combat/soundscape.gd")
const UP:=Vector3.UP
const RANGE:={"smg":23.,"rifle":44.,"lmg":49.}
const POWER:={"smg":7.4,"rifle":10.5,"lmg":11.7}
var rounds:Array[Dictionary]=[]
var shots:=0
var replies:=0
var wounds:=0
var kills:=0
var damage:=.0
var _aim:=Support.Targets.new()
var _support:=Support.new()
var _clock:=.0
var _space:=.0

func tick(dt:float)->void:
	_clock+=dt
	for j in range(rounds.size()-1,-1,-1):
		rounds[j].age+=dt
		if rounds[j].age>.142:rounds.remove_at(j)

func _visible(sim,a:Vector3,b:Vector3)->bool:
	return sim.space.can_shoot(a,b) and not sim.smoke.blocks(a,b)

func _active(f:Dictionary)->bool:
	return f.hp>.0 and not f.get("standby",false) and not f.get("pending",false)

func select(sim,a:Dictionary)->int:
	var best:=INF
	var target:=-1
	var reach:float=RANGE[a.hand]
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if not _active(f):continue
		var gap:float=a.pos.distance_to(f.pos)
		if gap>reach or gap<1.3:continue
		var score:=gap
		if a.target==i:score-=3.
		if f.get("aim_section",-1)==a.slot:score-=6.
		if f.in_cover:score+=5.
		if score<best and _visible(sim,a.pos,f.pos):
			best=score
			target=i
	return target

# Equal base weight. An exposed soldier firing from the leading edge or
# an operator breaking cover will naturally draw more of the return fire.
# Tied candidates rotate through the list, independent of the player's UID.
func choose(sim,troops:Array[Dictionary],at:Vector3,reach:float,seed_no:int,vehicle:=false)->Dictionary:
	var best:=INF
	var winner:Dictionary={}
	var count:=troops.size()+2
	for n in count:
		var slot:=(n+seed_no)%count
		var c:Dictionary=sim.player if slot==0 else sim.ally if slot==1 else troops[slot-2]
		if c.hp<=.0 or c.get("down",false):continue
		var dist:=at.distance_to(c.pos)
		if dist>reach:continue
		var cost:=dist
		if c.action=="shoot":cost-=5.
		if c.get("in_cover",false):cost+=10.
		var along:Vector3=c.pos-at
		if along.length_squared()<81.:cost-=2.4
		if cost>best+5.:continue
		if vehicle:
			if not sim.battle.visible(sim,at,c.pos+UP*.94):continue
		elif not _visible(sim,at,c.pos):continue
		# A second gun can provide suppression, but simultaneous volleys
		# favour an unengaged rifleman over everyone aiming at one person.
		for other in sim.foes:
			if other.hp>.0 and other.warning!="" and other.get("assigned_uid",-1)==c.uid:
				cost+=6.5
		if cost<best:
			best=cost
			winner=c
	return winner

func assign(sim,troops:Array[Dictionary],f:Dictionary,reach:float,dt:float)->void:
	f.reconsider-=dt
	if f.warning!="" or f.rush_left>.0:return
	var previous:Dictionary=sim.Tactics.Special.target(sim,f)
	if f.reconsider>.0 and previous.hp>.0 and not previous.get("down",false):return
	f.reconsider=.4+.047*(f.uid%5)
	var mark:=choose(sim,troops,f.pos,reach,f.uid+f.attacks)
	if mark.is_empty():
		# Beyond weapon range, advance on the visible line, irrespective of
		# identity. Without sight of anyone, keep searching the last fix.
		if f.has("assigned_uid") and previous.hp>.0 and not previous.get("down",false):return
		mark=choose(sim,troops,f.pos,155.,f.uid+f.attacks)
		if mark.is_empty():return
	if mark.uid==f.get("assigned_uid",-1):return
	f.assigned_uid=mark.uid
	f.aim_ally=mark.uid==sim.ally.uid
	f.aim_section=mark.get("slot",-1)
	f.sight=.0
	f.lane_blocked=.0
	f.nav_left=.0
	f.memory=mark.pos
	f.memory_time=.62
	f.seek_time=.0
	f.bound_time=.0
	f.duck=.0
	f.depth=.0
	f.in_cover=false

func _operator_crossing(sim,start:Vector3,end:Vector3)->bool:
	for p:Vector3 in [sim.player.pos,sim.ally.pos]:
		var mark:=p+UP*1.24
		if Geometry3D.get_closest_point_to_segment(mark,start,end).distance_squared_to(mark)<.47:return true
	return false

func _trace(sim,group:Array,a:Dictionary,b:Dictionary)->Dictionary:
	if not _visible(sim,a.pos,b.pos):return {}
	var muzzle:Vector3=a.pos+Support.Sight.muzzle(a.hand,a.pitch).rotated(UP,a.yaw)
	var stock:Vector3=a.pos+UP*1.41
	if sim.space.cast(stock,muzzle).zone!="miss":return {}
	_aim.clear()
	var chest:Vector3=_aim.pose(b).sternum
	if _operator_crossing(sim,stock,chest):return {}
	var axis:=muzzle.direction_to(chest)
	var spread:=.028 if a.hand=="smg" else .022
	var cone:=Support.Ballistics.pattern(shots,.35,spread)
	axis=(axis+axis.cross(UP).normalized()*cone.x+UP*cone.y).normalized()
	var end:=muzzle+axis*(muzzle.distance_to(chest)+3.8)
	var hit:=_aim.trace(sim.space,group,muzzle,end)
	if muzzle.distance_squared_to(hit.point)<.18:return {}
	hit.origin=muzzle
	hit.age=.0
	hit.back=false
	hit.source=a.uid
	hit.weapon=a.hand
	rounds.append(hit)
	Audio.platoon_report(sim,a.hand,false,muzzle,shots)
	return hit

func air_cover(sim,troops:Array[Dictionary],a:Dictionary)->void:
	if _clock<_space:return
	a.delay=.18
	var craft=sim.battle.flight
	var muzzle:Vector3=a.pos+Support.Sight.muzzle(a.hand,a.pitch).rotated(UP,a.yaw)
	var stock:Vector3=a.pos+UP*1.41
	var to:Vector3=craft.center()
	if _operator_crossing(sim,stock,to) or sim.space.cast(stock,muzzle).zone!="miss":return
	for friend in troops:
		if friend.uid==a.uid or friend.hp<=.0:continue
		var p:Vector3=friend.pos+UP*(1.27-.47*friend.low)
		if Geometry3D.get_closest_point_to_segment(p,muzzle,to).distance_squared_to(p)<.24:return
	var hit:Dictionary=_aim.trace(sim.space,[],muzzle,to)
	if not hit.get("airframe",false):return
	hit.origin=muzzle
	hit.age=.0
	hit.back=false
	hit.source=a.uid
	rounds.append(hit)
	_space=_clock+.081
	a.kick=.15
	a.ammo-=1
	a.rounds=1 if a.rounds==0 else 0
	a.delay=.157 if a.rounds>0 else 2.23+fposmod(a.uid*.33,1.21)
	Audio.platoon_report(sim,a.hand,false,muzzle,shots+a.uid)
	craft.cover_fire(sim,hit.point)

func shoot(sim,troops:Array[Dictionary],a:Dictionary,f:Dictionary)->void:
	if _clock<_space:return
	a.delay=.34
	if not _active(f):return
	# Hold fire if a friendly section bounds across this lane.
	var from:Vector3=a.pos+UP*1.43
	var to:Vector3=f.pos+UP*1.25
	for b in troops:
		if b.uid==a.uid or b.hp<=.0:continue
		var chest:Vector3=b.pos+UP*(1.27-.47*b.low)
		if Geometry3D.get_closest_point_to_segment(chest,from,to).distance_squared_to(chest)<.22:return
	var hit:=_trace(sim,sim.foes,a,f)
	if hit.is_empty():return
	_space=_clock+.061
	shots+=1
	a.ammo-=1
	a.kick=.15
	if a.rounds==0:a.rounds=4 if a.hand=="lmg" else 3 if a.hand=="smg" else 2
	a.rounds-=1
	a.delay=(.093 if a.hand=="smg" else .129) if a.rounds>0 else 1.47+fposmod(a.uid*.714+shots*.23,1.43)
	if hit.target<0:return
	var struck:Dictionary=sim.foes[hit.target]
	if not _active(struck) or struck.boss:return
	# Resolve against the actual struck body and armour. A section may
	# finish a defender. Its kills count for the objective but cannot
	# inflate the player's damage, streak or hit-confirm feedback.
	var power:float=POWER[a.hand]*sim.Arsenal.falloff(a.hand,hit.origin.distance_to(hit.point))
	var before:float=struck.hp
	_support.resolve(sim,hit,power,power*.75,false)
	damage+=before-struck.hp
	if struck.hp<=.0:kills+=1
