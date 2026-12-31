## Crossfire between the two flanks and active defenders. The crew's shots
## cannot wake a post, finish an objective or spend a player's combat RNG.
extends RefCounted
const Support=preload("res://front/mate_fire.gd")
const AI=preload("res://combat/sim_ai.gd")
const UP:=Vector3.UP
const SUPPORT_SHARE:=.145
const WEAPONS:={"sentry":34.,"smg":20.,"shotgun":12.,"grenadier":22.}
var rounds:Array[Dictionary]=[]
var shots:=0
var replies:=0
var wounds:=0
var spent:Dictionary={}
var _aim:=Support.Targets.new()
var _support:=Support.new()
var _clock:=.0
var _report:=.0
var _space:=.0
var _next:=.24
var _duels:Dictionary={}
var _rest:Dictionary={}

func tick(dt:float)->void:
	_clock+=dt
	for j in range(rounds.size()-1,-1,-1):
		rounds[j].age+=dt
		if rounds[j].age>.142:rounds.remove_at(j)
	for uid in _duels.keys():
		if _duels[uid].end<=_clock:_duels.erase(uid)

func _visible(sim,a:Vector3,b:Vector3)->bool:
	return sim.space.can_shoot(a,b) and not sim.smoke.blocks(a,b)

func _active(f:Dictionary)->bool:
	return f.hp>.0 and not f.get("standby",false) and not f.get("pending",false)

func select(sim,a:Dictionary)->int:
	var best:=INF
	var target:=-1
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if not _active(f):continue
		var gap:float=a.pos.distance_to(f.pos)
		if gap>49. or gap<1.3:continue
		var score:=gap
		if a.target==i:score-=3.
		if _duels.has(f.uid):score-=5.
		if spent.get(f.uid,.0)>=f.max_hp*SUPPORT_SHARE-.01:score+=9.
		if score<best and _visible(sim,a.pos,f.pos):
			best=score
			target=i
	return target

func _operator_crossing(sim,start:Vector3,end:Vector3)->bool:
	for p:Vector3 in [sim.player.pos,sim.ally.pos]:
		var mark:=p+UP*1.24
		if Geometry3D.get_closest_point_to_segment(mark,start,end).distance_squared_to(mark)<.47:return true
	return false

func _trace(sim,group:Array,a:Dictionary,b:Dictionary,back:bool)->Dictionary:
	if not _visible(sim,a.pos,b.pos):return {}
	var muzzle:Vector3=a.pos+Support.Sight.muzzle(a.hand,a.pitch).rotated(UP,a.yaw)
	var stock:Vector3=a.pos+UP*1.41
	if sim.space.cast(stock,muzzle).zone!="miss":return {}
	_aim.clear()
	var chest:Vector3=_aim.pose(b).sternum
	if _operator_crossing(sim,stock,chest):return {}
	var axis:=muzzle.direction_to(chest)
	var spread:=.009 if back else .021
	var cone:=Support.Ballistics.pattern(shots+replies,.35,spread)
	axis=(axis+axis.cross(UP).normalized()*cone.x+UP*cone.y).normalized()
	var end:=muzzle+axis*(muzzle.distance_to(chest)+3.8)
	var hit:=_aim.trace(sim.space,group,muzzle,end)
	if muzzle.distance_squared_to(hit.point)<.18:return {}
	hit.origin=muzzle
	hit.age=.0
	hit.back=back
	hit.source=a.uid
	rounds.append(hit)
	if _report<=_clock:
		var distance:float=sim.player.pos.distance_to(muzzle)
		if distance<40.:
			var gain:=lerpf(.36,.075,smoothstep(2.,34.,distance))
			sim.cue.emit(("compact" if back else "carbine")+str(1+(shots+replies)%3),gain,.96 if back else 1.13)
			_report=_clock+(.17 if back else .29)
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
		if friend.uid==a.uid:continue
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
	if _report<=_clock and sim.player.pos.distance_squared_to(muzzle)<1600.:
		sim.cue.emit(["carbine1","carbine2","carbine3"][a.uid%3],.22,1.04)
		_report=_clock+.28
	craft.cover_fire(sim,hit.point)

func shoot(sim,troops:Array[Dictionary],a:Dictionary,f:Dictionary)->void:
	if _clock<_space:return
	a.delay=.34
	if not _active(f):return
	# Hold fire if a friendly section bounds across this lane.
	var from:Vector3=a.pos+UP*1.43
	var to:Vector3=f.pos+UP*1.25
	for b in troops:
		if b.uid==a.uid:continue
		var chest:Vector3=b.pos+UP*(1.27-.47*b.low)
		if Geometry3D.get_closest_point_to_segment(chest,from,to).distance_squared_to(chest)<.22:return
	var hit:=_trace(sim,sim.foes,a,f,false)
	if hit.is_empty():return
	_space=_clock+.061
	shots+=1
	a.ammo-=1
	a.kick=.15
	if a.rounds==0:a.rounds=2+int(a.uid%3==0)
	a.rounds-=1
	a.delay=.157 if a.rounds>0 else 1.68+fposmod(a.uid*.714+shots*.23,1.61)
	if hit.target<0:return
	var struck:Dictionary=sim.foes[hit.target]
	if not _active(struck) or struck.boss:return
	# The whole platoon shares one cap per defender. Count armour wear
	# against the same allowance, even when the vest stops most damage.
	var cost:float=spent.get(struck.uid,.0)
	var power:=minf(4.4,minf(struck.hp-6.,struck.max_hp*SUPPORT_SHARE-cost))
	if power<.05:return
	if hit.zone=="head":hit.zone="body"
	_support.resolve(sim,hit,power,power*.67,false)
	spent[struck.uid]=cost+power

func _wound(sim,march,b:Dictionary,hit:Dictionary)->void:
	if b.safe>.0:return
	b.hit=.21
	b.hp=maxf(.0,b.hp-22.)
	b.delay=.79
	b.rounds=0
	b.pressure=1.9
	b.shelter=march.shelter(sim,b,hit.origin)
	sim.Reaction.start(b,hit.point-b.pos,hit.origin.direction_to(hit.point),hit.zone,.78)
	if b.hp<=.0:
		wounds+=1
		b.amount=.0
		b.treat=-1
		b.target=-1
		b.check=.34

func _reply(sim,troops:Array[Dictionary],march,f:Dictionary,b:Dictionary)->bool:
	var hit:=_trace(sim,troops,f,b,true)
	if hit.is_empty():return false
	replies+=1
	if hit.target>=0:_wound(sim,march,troops[hit.target],hit)
	# Near misses and rounds hitting the lip suppress, even on a miss.
	for a in troops:
		if a.hp<=.0:continue
		var chest:Vector3=a.pos+UP*(1.25-.47*a.low)
		var near:=Geometry3D.get_closest_point_to_segment(chest,hit.origin,hit.point)
		if near.distance_squared_to(chest)>2.3:continue
		a.pressure=maxf(a.pressure,.82)
		a.delay=maxf(a.delay,.96)
	return true

func _challenge(sim,troops:Array[Dictionary],f:Dictionary)->void:
	_rest[f.uid]=_clock+.43
	var pick:=-1
	var best:=INF
	for i in troops.size():
		var a:=troops[i]
		if a.hp<=.0 or a.safe>.0:continue
		var distance:float=a.pos.distance_to(f.pos)
		if distance<2. or distance>WEAPONS[f.kind]:continue
		# Prefer the rifle that just opened up, and a closer exposed flank.
		var score:=distance+(7. if a.low>.5 else .0)
		if a.kick>.0:score-=4.
		if a.hp<a.max_hp:score-=4.
		if score>=best or not _visible(sim,f.pos,a.pos):continue
		if _operator_crossing(sim,f.pos+UP*1.42,a.pos+UP*1.3):continue
		pick=i
		best=score
	if pick<0:return
	_duels[f.uid]={"slot":pick,"end":_clock+1.32,"next":_clock+.42,"rounds":0,"kick":.0}
	_rest[f.uid]=_clock+5.3
	_next=_clock+1.62

# Called before defence.tick. No target transfer on a warning, a rush,
# a fixed mount or a recovery. On release the normal target must be
# reacquired, including the complete telegraph for any shot at a player.
func request(sim,troops:Array[Dictionary],march,f:Dictionary,dt:float)->bool:
	if not WEAPONS.has(f.kind) or not f.has("age_on_post"):return false
	if not _duels.has(f.uid) and (_clock<_next or _clock<_rest.get(f.uid,.0)):return false
	if not _active(f) or f.fixed or f.boss or f.warning!="" or f.rush_left>.0 or f.stun>.0 or f.recovery>.0 or f.depth>.0 or f.has("search"):
		_duels.erase(f.uid)
		return false
	if minf(f.pos.distance_squared_to(sim.player.pos),f.pos.distance_squared_to(sim.ally.pos))<27.:
		_duels.erase(f.uid)
		return false
	if not _duels.has(f.uid):
		_challenge(sim,troops,f)
		if not _duels.has(f.uid):return false
	var action:Dictionary=_duels[f.uid]
	var b:=troops[action.slot]
	if b.hp<=.0 or sim.smoke.blocks(f.pos,b.pos):
		_duels.erase(f.uid)
		return false
	if AI.busy(sim,f,dt,false):return true
	f.in_cover=false
	f.vel=Vector3.ZERO
	f.wait=maxf(.34,f.wait)
	f.reconsider=.0
	f.nav_left=.0
	var dir:Vector3=b.pos-f.pos
	var distance:=maxf(.5,dir.slide(UP).length())
	var pitch:=atan2(dir.y-.17-.43*b.low,distance)
	dir=dir.slide(UP).rotated(UP,asin(minf(.65,.145/distance)))
	sim.orient(f,dir,7.3,dt)
	f.pitch=move_toward(f.pitch,pitch,dt*3.6)
	action.kick=maxf(.0,action.kick-dt)
	if action.next<=_clock and action.rounds<3 and sim.forward(f).dot(dir.normalized())>.997:
		if _reply(sim,troops,march,f,b):
			action.rounds+=1
			action.kick=.18
			action.next=_clock+.225
			if f.kind=="shotgun":action.rounds=3
		else:action.end=_clock
	f.action="shoot" if action.kick>.0 else "aim"
	f.phase=1.-action.kick/.18 if action.kick>.0 else .7
	f.amount=1.
	return true
