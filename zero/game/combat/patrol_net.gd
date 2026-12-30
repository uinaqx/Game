## A patrol shares events, not the player's transform. Discovery, identifying
## a threat and committing the reserve are three different decisions.
extends RefCounted

const RADII:=[9.2,10.8,12.45]
const DELAY:=[1.72,1.34,1.08]
var caller:=-1
var body:=-1
var source:=Vector3.INF
var remaining:=.0
var window:=.0
var last_body:=.0
var _pass:=0
var _think:=.0
var _scan:=.0
var _sign:=1.
var _members:Array[int]=[]
var _assigned:Array[Vector3]=[]

func clear_call()->void:
	caller=-1;body=-1;remaining=.0;source=Vector3.INF

static func _investigate(f:Dictionary,where:Vector3,seconds:float,certainty:float)->void:
	f.dwell=.0;f.listen=seconds;f.check_pos=where;f.nav_left=.0
	f.notice=maxf(f.notice,certainty)
	f.start_heading=atan2(f.pos.x-where.x,f.pos.z-where.z)
	f.heard=true

# A near miss / clang can lure a guard away from his route. A direct hit
# that does not put the target down is a positive threat identification.
func shot(sim,hit:Dictionary)->void:
	sim.stats.masked+=1
	var at:Vector3=hit.point
	var origin:Vector3=hit.origin
	if hit.target>=0 and not hit.killed:
		sim._trigger()
		return
	if sim.alert and not sim._searching:return
	var near:float=[3.15,4.1,4.83][sim.difficulty]
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if f.hp<=0. or f.entry>=0 or f.stun>0. or i==sim.knock or i==caller:continue
		var ear:Vector3=f.pos+Vector3.UP*1.42
		var d:=ear.distance_to(origin)
		if d<near and sim.space.can_shoot(f.pos,origin):
			_investigate(f,Vector3(origin.x,0.,origin.z),3.33,.28)
		elif hit.zone!="miss" and ear.distance_to(at)<near*(.72 if hit.target>=0 else 1.46):
			if sim.space.cast(ear,at.move_toward(ear,.18)).zone!="miss":continue
			_investigate(f,Vector3(at.x,0.,at.z),2.9,.219)

func _see(sim,f:Dictionary,fallen:Dictionary)->bool:
	var offset:Vector3=fallen.pos-f.pos
	var d:=offset.length()
	if d>float(RADII[sim.difficulty]):return false
	if d>1.34 and sim.forward(f).dot(offset/d)<(.48 if f.listen>.0 else .645):return false
	var low:Vector3=fallen.pos+Vector3.UP*(.50 if fallen.action=="dragged" else .25)
	return sim.space.cast(f.pos+Vector3.UP*1.53,low).zone=="miss"

func _scan_bodies(sim)->void:
	if sim.kills<1:return
	for j in sim.foes.size():
		var fallen:Dictionary=sim.foes[j]
		if fallen.hp>.0 or fallen.reported or fallen.death_age<.49 or fallen.get("archived",false):continue
		for i in sim.foes.size():
			var f:Dictionary=sim.foes[i]
			if f.hp<=0. or f.entry>=0 or f.stun>0. or i==sim.knock:continue
			if not _see(sim,f,fallen):continue
			source=fallen.pos;caller=i;body=j
			window=DELAY[sim.difficulty];remaining=window
			_investigate(f,source,4.74,.43)
			sim.stats.bodies+=1
			sim.cue.emit("net_up" if sim.power!=1 else "gear",.63,.98)
			return

func _relay(sim)->void:
	var found:Dictionary=sim.foes[body]
	found.reported=true
	last_body=2.1
	var who:Dictionary=sim.foes[caller]
	var at:=source
	clear_call()
	if sim.power==1:
		# No radio. A shout may still reach one patrol on this side of a wall.
		var gap:=7.7
		var local:Dictionary={}
		for f in sim.foes:
			if f.hp<=0. or f.uid==who.uid or f.entry>=0:continue
			var d:float=who.pos.distance_to(f.pos)
			if d<gap and sim.space.can_shoot(who.pos,f.pos):gap=d;local=f
		if not local.is_empty():_investigate(local,at,4.2,.37)
		_investigate(who,at,5.1,.43)
		return
	sim.stats.reports+=1
	sim.cue.emit("net_reply",.79,1.)
	sim._investigate_body(at)
	split(sim,at)

func tick(sim,dt:float)->void:
	last_body=move_toward(last_body,.0,dt)
	if sim.alert:
		clear_call()
		if not sim._searching:
			_think-=dt
			if _think<=0.:
				_orders(sim)
				_think=2.53 if sim.difficulty==2 else 3.14
		return
	_think=.22
	if caller>=0:
		var who:Dictionary=sim.foes[caller]
		if who.hp<=0. or who.stun>.0 or caller==sim.knock or who.entry>=0:
			clear_call();_scan=.275
			return
		remaining-=dt
		if remaining<=.0:_relay(sim)
		return
	_scan-=dt
	if _scan<=.0:
		_scan+=.16
		_scan_bodies(sim)

func _offset(sim,at:Vector3,aim:Vector3)->Vector3:
	# A cut-off position must have room for a standing guard and cannot
	# overlap a partner's search sector.
	for shift:float in [.0,.61,-.61,1.28,-1.28,PI]:
		var test:=at+aim.rotated(Vector3.UP,shift)
		if not sim.space.clear(test):continue
		var free:=true
		for placed in _assigned:
			if placed.distance_squared_to(test)<2.:free=false;break
		if free:return test
	return at

func split(sim,where:Vector3)->void:
	_members.clear();_assigned.clear()
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		f.plan="";f.until=.0
		if f.hp>.0 and f.entry<0:_members.append(i)
	_members.sort_custom(func(a:int,b:int)->bool:
		return sim.foes[a].pos.distance_squared_to(where)<sim.foes[b].pos.distance_squared_to(where))
	var approach:=Vector3.FORWARD
	if not _members.is_empty():
		approach=sim.foes[_members[0]].pos.direction_to(where)
		if approach.is_zero_approx():approach=Vector3.FORWARD
	var right:=approach.cross(Vector3.UP)
	for n in _members.size():
		var f:Dictionary=sim.foes[_members[n]]
		var at:=where
		# The closest patrol checks, partners sweep opposite shoulders,
		# rear elements watch exits. They never read a hidden player here.
		if n==1:at=_offset(sim,where,right*3.35+approach*1.46)
		elif n==2:at=_offset(sim,where,-right*3.35+approach*1.46)
		elif n>2:at=_offset(sim,where,approach*(4.68 if n%2 else -4.5)+right*(n-4)*1.6)
		f.sector=at
		f.plan="check" if n==0 else "sweep" if n<3 else "watch"
		f.listen=.0
		_assigned.append(at)

func probe(sim,where:Vector3)->void:
	# While a lockdown is in force, keep searching even after the patrol
	# would have called off the first sweep. Rotate around the last known
	# position and inspect the adjacent lane, never a hidden target's root.
	_pass+=1
	_assigned.clear()
	var scout:=0
	for f in sim.foes:
		if f.hp<=.0 or f.entry>=0 or f.saw or f.warning!="":continue
		if f.reserve_guard and not f.released:continue
		var axis:=Vector3.FORWARD.rotated(Vector3.UP,(float(scout)*2.37+_pass*1.56))
		var dest:=where
		if scout>0 or f.pos.distance_squared_to(where)<3.:
			dest=_offset(sim,where,axis*(2.8+1.24*float((scout+_pass)%4)))
		f.memory=dest;f.memory_time=2.16;f.nav_left=.0
		_assigned.append(dest)
		scout+=1

func _orders(sim)->void:
	var fire:=-1
	var runner:=-1
	var score:=-INF
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		f.plan="";f.until=.0
		if f.hp<=0. or f.entry>=0 or f.stun>0. or not f.saw or f.kind not in ["marksman","sentry","warden"]:continue
		var d:float=f.pos.distance_to(sim._contact)
		if d>4. and d<19. and d+(5. if f.kind=="marksman" else .0)>score:
			fire=i;score=d+(5. if f.kind=="marksman" else .0)
	if fire<0:return
	score=INF
	var flank:=Vector3.INF
	var anchor:Dictionary=sim.foes[fire]
	var to:Vector3=anchor.pos.direction_to(sim._contact)
	var across:=to.cross(Vector3.UP)*_sign
	for i in sim.foes.size():
		if i==fire:continue
		var f:Dictionary=sim.foes[i]
		if f.hp<=0. or f.entry>=0 or f.stun>0. or f.boss or f.warning!="" or f.rush_left>.0:continue
		var d:float=f.pos.distance_to(sim._contact)
		if d<4.7 or d>17. or (f.reserve_guard and not f.released):continue
		if sim.power==1 and (f.pos.distance_to(anchor.pos)>7.6 or not sim.space.can_shoot(f.pos,anchor.pos)):continue
		for offset in [across*4.35,-across*4.35,across*2.86,-across*2.86]:
			var p:Vector3=sim._contact+offset-to*1.57
			if not sim.space.clear(p) or not sim.space.can_shoot(p,sim._contact):continue
			var path:float=f.pos.distance_to(p)
			if path<1.25:continue
			var cost:=path+(1.7 if f.kind=="marksman" else .0)+(.79 if offset.dot(across)<0. else .0)
			if cost<score:score=cost;runner=i;flank=p
	if runner<0:return
	anchor.plan="cover";anchor.until=sim.elapsed+1.68
	anchor.wait=minf(anchor.wait,.24)
	var mate:Dictionary=sim.foes[runner]
	mate.plan="flank";mate.sector=flank;mate.until=sim.elapsed+2.02
	mate.nav_left=.0
	_sign=-_sign
	sim.stats.flanks+=1
	if sim.stats.flanks==1 and sim.power!=1:sim.cue.emit("net_reply",.44,.91)
