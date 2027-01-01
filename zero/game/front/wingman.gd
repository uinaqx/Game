## Local second operator. Input is sampled by the view, but even a brief
## press survives until a fixed simulation step. No scene or pad dependency.
extends RefCounted

const Barrel=preload("res://combat/sim_ballistics.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const Support=preload("res://front/mate_fire.gd")
const WEAPONS:=["rifle","sniper","shotgun","smg","lmg","pistol"]
const REPORTS:={
	"rifle":["carbine1","carbine2","carbine3"],
	"smg":["compact1","compact2","compact3"],
	"lmg":["lightmg1","lightmg2","lightmg3"],
	"pistol":["sidearm1","sidearm2","sidearm3"]}
const LOAD_SPEED:={"rifle":.926,"pistol":1.062,"lmg":.805,"sniper":.872,"smg":1.092,"shotgun":.934}
const REACH:=75.
const DRAW:=.22
const UP:=Vector3.UP
const EDGES:=["interact","revive","reload","dodge"]

var _gun:=Barrel.new()
var _held:Dictionary={}
var _edges:Dictionary={}
var _tap:Dictionary={}
var _buffer:=.0
var _heading:=INF
var _trigger:=.0
var _ready:Dictionary={}
var _turns:=0
var _pending:=0
var _bloom:=.0
var _burst:=0
var _dash:=Vector3.ZERO
var _roll:=.0
var _span:=.36
var _reload:=false
var _swing:=.0
const SWING_SPAN:=.37

static func setup(sim)->void:
	sim.ally.merge({"capacity":Support.MAG,"reload_full":Support.LOAD,
		"magazines":{},"gun":"rifle","loadout":[],"cycles":{},"ready_at":.0,"reload_saved":.0,"switch_time":.0,"mount":1.,
		"aim_origin":Vector3.INF,"aim_contact":Vector3.INF,"aim_id":-1,"aim_zone":"miss","aim_blocked":false,
		"aiming":false,"recoil":.0,"hit_confirm":.0,"shot_age":INF,"spread":.0,
		"dodge_cd":.0,"last_shot":{}})
	for hand in WEAPONS:sim.ally.magazines[hand]=[Arsenal.MAG_SIZE[hand],.0]
	sim.stats.partner_switches=0
	sim.stats.partner_shots=0
	sim.stats.partner_hits=0
	sim.stats.partner_headshots=0
	sim.stats.partner_reloads=0
	sim.stats.partner_rolls=0

func control(held:Dictionary)->void:
	_turns+=int(held.get("cycle",false))-int(held.get("previous",false))
	for key in EDGES:
		if held.get(key,false):_edges[key]=true
	if held.get("attack",false) and not _held.get("attack",false):
		_tap=held.duplicate()
		_buffer=.16
	_held=held.duplicate()

func stop(a:Dictionary)->void:
	_held.clear()
	_edges.clear()
	_tap.clear()
	_buffer=.0
	_roll=.0
	_swing=.0
	_reload=false
	_turns=0
	_pending=0
	a.switch_time=.0
	a.mount=1.
	a.aiming=false
	a.in_cover=false
	a.spread=.0
	a.recoil=.0
	a.shot_age=INF
	a.hit_confirm=.0
	a.aim_id=-1
	a.aim_zone="miss"
	a.aim_origin=Vector3.INF
	a.aim_contact=Vector3.INF
	a.aim_blocked=false
	a.scan=.0
	a.vel=Vector3.ZERO
	a.stride=Vector2.ZERO

func _bank(a:Dictionary)->void:
	if a.hand=="knife":return
	if a.reload>.0:
		var done:float=1.-a.reload/a.reload_full
		if a.ammo==0 or done>=.22:a.reload_saved=maxf(a.reload_saved,minf(.82,done))
	a.magazines[a.hand]=[a.ammo,a.reload_saved]

func _equip(a:Dictionary,hand:String)->void:
	if not a.loadout.is_empty() and hand not in a.loadout:return
	_bank(a)
	_ready[a.hand]=a.clock+maxf(.0,_trigger)
	if a.hand in ["sniper","shotgun"] and _trigger>.0:a.cycles[a.hand]=_trigger
	_trigger=maxf(.0,_ready.get(hand,.0)-a.clock)
	if a.cycles.has(hand):
		_trigger=a.cycles[hand]
		a.cycles.erase(hand)
	a.hand=hand
	if hand!="knife":
		a.gun=hand
		a.capacity=Arsenal.MAG_SIZE[hand]
		a.ammo=a.magazines[hand][0]
		a.reload_saved=a.magazines[hand][1]
		a.reload_full=Arsenal.GUNS[hand].reload
	a.reload=.0
	a.shot_age=Arsenal.GUNS[hand].pose-_trigger if _trigger>.0 and hand in ["shotgun","sniper"] else INF
	a.recoil=.0
	a.hit_confirm=.0
	a.aim_zone="miss"
	a.aim_id=-1
	a.aim_blocked=false
	a.aim_contact=Vector3.INF
	_swing=.0
	_reload=false
	_buffer=.0
	_burst=0
	_bloom=.0

func remaining(a:Dictionary,hand:String,local:bool)->float:
	if hand==a.hand:return maxf(.0,_trigger if local else a.ready_at-a.clock)
	return a.cycles.get(hand,.0)

func replace(a:Dictionary,weapon:String,cycle:float)->void:
	var previous:String=a.hand
	a.cycles[weapon]=cycle
	_equip(a,weapon)
	_ready.erase(previous)
	a.cycles.erase(previous)
	a.switch_time=DRAW
	_pending=0
	_turns=0

func restore_kit(a:Dictionary,cycles:Dictionary,local:bool)->void:
	stop(a)
	_ready.clear()
	a.cycles=cycles
	_trigger=cycles.get(a.hand,.0)
	a.cycles.erase(a.hand)
	a.ready_at=a.clock+_trigger
	if _trigger>.0:a.shot_age=Arsenal.GUNS[a.hand].pose-_trigger
	a.reload_full=Arsenal.GUNS[a.gun].reload if local else Support.duration(a.gun)
	if a.hand!="knife" and a.reload_saved>.0:a.reload=a.reload_full*(1.-a.reload_saved)

# Local/AI handoff transfers the same actor's rounds and reload phase.
# Do not issue a new rifle after replacing it with a different primary.
func handoff(a:Dictionary,enabled:bool)->void:
	if a.loadout.is_empty() and a.hand!="rifle":_equip(a,"rifle")
	if enabled:_trigger=maxf(.0,a.ready_at-a.clock)
	else:a.ready_at=a.clock+maxf(.0,_trigger)
	if a.hand!="knife":
		if a.reload<=.0 and a.reload_saved>.0:a.reload=a.reload_full*(1.-a.reload_saved)
		var span:float=Arsenal.GUNS[a.hand].reload if enabled else Support.duration(a.hand)
		a.reload*=span/maxf(.01,a.reload_full)
		a.reload_full=span
		a.reload_saved=.0
		a.magazines[a.hand]=[a.ammo,.0]
	_heading=INF
	_burst=0
	_bloom=.0
	stop(a)
	if _trigger>.0 and a.hand in ["shotgun","sniper"]:a.shot_age=Arsenal.GUNS[a.hand].pose-_trigger

func _switch(sim)->void:
	var a:Dictionary=sim.ally
	var belt:Array=WEAPONS if a.loadout.is_empty() else a.loadout
	var hand:String=belt[posmod(belt.find(a.hand)+_pending,belt.size())]
	_pending=0
	if hand==a.hand:return
	_equip(a,hand)
	a.switch_time=DRAW
	sim.stats.partner_switches+=1
	sim.cue.emit("switch",.68,1.08)

func sample(a:Dictionary,dt:float)->Dictionary:
	a.dodge_cd=maxf(.0,a.dodge_cd-dt)
	a.hit_confirm=maxf(.0,a.hit_confirm-dt)
	a.recoil=move_toward(a.recoil,.0,9.*dt)
	a.switch_time=maxf(.0,a.switch_time-dt)
	var frame:=_held.duplicate()
	frame.turns=_turns
	_turns=0
	# A released tap keeps its original camera, but not a stale movement axis.
	if _buffer>.0 and not frame.get("attack",false):
		for key in ["eye","ray","look_yaw","look_pitch","aim","attack","mount"]:
			if _tap.has(key):frame[key]=_tap[key]
	_buffer=maxf(.0,_buffer-dt)
	for key in EDGES:frame[key]=_edges.get(key,false)
	_edges.clear()
	var move:Vector2=frame.get("move",Vector2.ZERO)
	frame.move=move.limit_length(1.) if move.is_finite() else Vector2.ZERO
	# Never feed the rifle's lateral aiming correction back into the camera.
	var yaw:float=frame.get("look_yaw",_heading)
	if is_finite(yaw):_heading=yaw
	elif not is_finite(_heading):_heading=a.yaw
	var pitch:float=frame.get("look_pitch",.0)
	frame.look_yaw=_heading
	frame.look_pitch=clampf(pitch,-1.32,1.32) if is_finite(pitch) else .0
	return frame

# Sample the pad even while operating a switch, but advance a manual
# action only on ticks when both hands are available to work the gun.
func _chamber(a:Dictionary,dt:float,frame:Dictionary)->void:
	var manual:bool=a.hand in ["sniper","shotgun"] and _trigger>.0
	var busy:bool=a.switch_time>.0 or _roll>.0 or (frame.dodge and a.dodge_cd<=.0) or _pending!=0
	if not manual or not busy:
		if manual and not is_finite(a.shot_age):
			a.shot_age=maxf(.0,Arsenal.GUNS[a.hand].pose-_trigger)
		a.shot_age+=dt
		_trigger=maxf(-dt,_trigger-dt)
	if a.hand!="knife" and a.shot_age>.105:
		_bloom=move_toward(_bloom,.0,Arsenal.GUNS[a.hand].settle*dt)
		if _bloom==.0:_burst=0

func _roll_start(sim,move:Vector3,yaw:float)->void:
	var a:Dictionary=sim.ally
	_dash=move.normalized() if move.length_squared()>.015 else Vector3.RIGHT.rotated(UP,yaw)
	var low:=_dash.dot(Vector3.FORWARD.rotated(UP,yaw))>.79
	_span=.625 if low else .36
	_roll=_span
	_bank(a)
	_swing=.0
	_buffer=.0
	_reload=false
	a.reload=.0
	a.shot_age=INF
	a.aiming=false
	a.action="slide" if low else "dodge"
	a.dodge_cd=.82
	a.invulnerable=maxf(.33,a.invulnerable)
	sim.stats.partner_rolls+=1
	sim.cue.emit("dodge",.64,1.06)

# Keep the mechanical sounds on the same phases as the receiver joints.
func _stroke(sim,a:Dictionary,dt:float)->void:
	if a.hand not in ["sniper","shotgun"] or not is_finite(a.shot_age):return
	var pose:float=Arsenal.GUNS[a.hand].pose
	var before:float=(a.shot_age-dt)/pose
	var after:float=a.shot_age/pose
	if a.hand=="sniper":
		if before<.209 and after>=.209:sim.cue.emit("boltup",.75,1.)
		if before<.635 and after>=.635:sim.cue.emit("boltlock",.82,1.)
	elif before<.24 and after>=.24:sim.cue.emit("pump",.8,1.)

func _magazine(sim,dt:float)->void:
	var a:Dictionary=sim.ally
	if a.reload>.0:
		var before:float=1.-a.reload/a.reload_full
		a.reload=maxf(.0,a.reload-dt)
		var after:float=1.-a.reload/a.reload_full
		var speed:float=LOAD_SPEED[a.hand]
		if before<.22 and after>=.22:sim.cue.emit("unseat",.58,speed)
		if a.hand=="lmg" and before<.38 and after>=.38:sim.cue.emit("beltlock",.74,.95)
		if before<.716 and after>=.716:sim.cue.emit("insert",.61,speed)
		var cock:=.928 if a.hand=="pistol" else .855
		if a.ammo==0 and before<cock and after>=cock:
			sim.cue.emit("boltlock" if a.hand=="sniper" else "pump" if a.hand=="shotgun" else "closebolt",.75,speed)
		if a.reload==.0:
			a.ammo=a.capacity
			a.reload_saved=.0
			a.magazines[a.hand]=[a.ammo,.0]
			sim.stats.partner_reloads+=1
	elif (_reload or a.ammo==0 or a.reload_saved>.0) and _trigger<=.0 and a.shot_age>=Arsenal.GUNS[a.hand].pose:
		_reload=false
		if a.ammo<a.capacity:
			a.reload=a.reload_full*(1.-a.reload_saved)
			_buffer=.0
			_bloom=.0
			_burst=0

# Resolve only the second operator's displacement. Preserve tangential motion
# on obstacles and bodies without moving the first player, even on a roll.
func _move(sim,velocity:Vector3,dt:float)->void:
	var a:Dictionary=sim.ally
	var start:Vector3=a.pos
	var at:Vector3=sim.space.slide(start,velocity*dt)
	for i in range(-1,sim.foes.size()):
		var body:Dictionary=sim.player if i<0 else sim.foes[i]
		if body.hp<=.0:continue
		var width:=.9 if body.role=="heavy" else .8
		var offset:Vector3=at-body.pos
		if offset.length_squared()>=width*width:continue
		var normal:=offset.normalized()
		if normal.is_zero_approx():normal=Vector3.RIGHT.rotated(UP,a.yaw)
		var desired:Vector3=body.pos+normal*width
		at=sim.space.slide(at,(desired-at).limit_length(dt*15.))
	a.pos=at
	a.vel=(at-start)/dt

func _sights(sim,frame:Dictionary)->void:
	var a:Dictionary=sim.ally
	var eye:Vector3=frame.get("eye",Vector3.INF)
	var ray:Vector3=frame.get("ray",Vector3.ZERO)
	if not ray.is_finite() or ray.length_squared()<.00001:
		ray=Vector3.FORWARD.rotated(Vector3.RIGHT,frame.look_pitch).rotated(UP,frame.look_yaw)
	if not eye.is_finite():eye=a.pos+UP*1.45
	# Match the first player's camera / bore solution. Only the bore checks
	# the other operator: a head behind the gun must never pull the aim back.
	_gun.targets.bystanders.clear()
	_gun.prepare(sim.space,sim.foes,a,eye,ray.normalized(),-1,Vector3.ZERO,REACH if a.hand=="rifle" else .0)
	var hero:Dictionary=sim.player.duplicate()
	hero.kind="hero"
	_gun.targets.bystanders.append(hero)
	var preview:=_gun.trace(sim.space,sim.foes)
	a.aim_origin=preview.origin
	a.aim_contact=preview.point
	a.aim_id=preview.target
	a.aim_zone="friendly" if preview.uid==0 else preview.zone
	a.aim_blocked=preview.blocked or preview.uid==0
	a.spread=Barrel.cone(a.hand,a.aiming,a.vel.length(),_bloom)

func _shoot(sim,fire:Support)->void:
	var a:Dictionary=sim.ally
	if a.aim_zone=="friendly":return
	var gun:Dictionary=Arsenal.GUNS[a.hand]
	var hits:Array[Dictionary]=[]
	if a.hand=="shotgun":
		hits=_gun.shell(sim.space,sim.foes,a.spread,sim.stats.partner_shots)
	else:
		hits.append(_gun.trace(sim.space,sim.foes,Barrel.pattern(_burst,_bloom,a.spread)))
	for hit in hits:
		if hit.uid==0:
			a.aim_blocked=true
			a.aim_zone="friendly"
			return
	var recoil:float=gun.kick*(.71 if a.aiming else 1.)*(1.+_bloom*.1)
	a.ammo-=1
	a.magazines[a.hand][0]=a.ammo
	a.yaw=_gun.yaw
	a.pitch=_gun.pitch
	a.shot_age=.0
	a.recoil=1.
	_trigger=gun.cycle+(_trigger if _burst>0 else .0)
	_bloom=minf(1.,_bloom+gun.bloom)
	_burst+=1
	_buffer=.0
	sim.stats.partner_shots+=1
	var seq:int=sim.stats.partner_shots
	var quiet:bool=a.hand=="pistol" and a.get("suppressed",false)
	if quiet:sim.cue.emit("muffled",.77,1.06)
	elif REPORTS.has(a.hand):sim.cue.emit(REPORTS[a.hand][seq%3],.79,1.073)
	for i in hits.size():
		var hit:=hits[i]
		hit.merge({"weapon":a.hand,"partner_manual":true,"armor":false,"armor_damage":.0,"damage":.0,
			"killed":false,"staggered":false,"broken":false})
		if hit.target>=0:
			var f:Dictionary=sim.foes[hit.target]
			if f.hp<=.0:continue
			if hit.zone=="shield" and f.armor<=.0:
				# Other fragments of this shell met the same intact plate.
				hit.armor=true
				continue
			var scale:=Arsenal.falloff(a.hand,hit.origin.distance_to(hit.point))
			fire.resolve_partner(sim,hit,gun.damage*scale*Arsenal.player_hit(hit.zone)*(1.09 if a.aiming else 1.),gun.plate*scale,i==0)
		elif i==0 and hit.zone!="miss":
			sim.fx.emit("metal",hit.point,hit.origin,Color("e4b575"))
	# One shell spends one cartridge, advances one sequence, recoils once
	# and counts at most once toward accuracy, even across multiple actors.
	var report:Dictionary=hits[0] if hits.size()==1 else sim._shell_report(hits)
	report.merge({"partner":true,"seq":seq,"manual":true,"ability":false,
		"suppressed":quiet,"spread":a.spread,"recoil":recoil})
	if report.target>=0:
		sim.stats.partner_hits+=1
		if report.zone=="head":sim.stats.partner_headshots+=1
		a.hit_confirm=.2
		sim.cue.emit("hardplate" if report.armor else "softplate",.64,1.04)
	if fire.rounds.size()<5:fire.rounds.append(report)
	a.last_shot=report
	a.spread=Barrel.cone(a.hand,a.aiming,a.vel.length(),_bloom)

# A second operator can switch to the same permanent blade as the hero.
# Resolve contact once at the animation's wrist crossing. The blade can
# neither cut through a crate nor award the hero firearm hit statistics.
func _knife(sim,dt:float,frame:Dictionary,move:Vector3,fire:Support)->void:
	var a:Dictionary=sim.ally
	a.aiming=false
	a.pitch=move_toward(a.pitch,.0,dt*8.)
	if frame.get("attack",false) and _swing<=.0 and a.switch_time<=.0:
		_swing=SWING_SPAN
		_buffer=.0
		sim.cue.emit("light",.69,1.02)
	var speed:=6.9 if frame.get("run",false) else 5.52
	if _swing>.0:speed*=.52
	_move(sim,a.vel.move_toward(move*speed,dt*56.),dt)
	a.yaw=rotate_toward(a.yaw,frame.look_yaw,dt*18.)
	if _swing<=.0:
		a.action="idle" if a.vel.length()<.05 else "run"
		a.phase=a.walk
		return
	var before:=1.-_swing/SWING_SPAN
	_swing=maxf(.0,_swing-dt)
	a.phase=1.-_swing/SWING_SPAN
	a.action="slash"
	if before>=.34 or a.phase<.34:return
	var forward:Vector3=sim.forward(a)
	var origin:Vector3=a.pos+UP*1.2
	sim.fx.emit("strike",origin,origin+forward*1.62,Color("70b2ae"))
	for i in sim.foes.size():
		var foe:Dictionary=sim.foes[i]
		var d:Vector3=foe.pos-a.pos
		if foe.hp<=.0 or d.length()>2.32 or forward.dot(d.normalized())<.15:continue
		if not sim.space.can_cut(a.pos,foe.pos):continue
		var shield:bool=foe.kind=="shield" and foe.armor>.0 and sim.forward(foe).dot(d.normalized())<.08
		var hit:={"target":i,"origin":origin,"point":foe.pos+UP*1.2,"weapon":"knife","zone":"shield" if shield else "body"}
		fire.resolve_partner(sim,hit,28.,18.)
		sim.cue.emit("metal" if hit.get("armor",false) else "hit",.7,1.)

func tick(sim,dt:float,frame:Dictionary,fire:Support)->void:
	var a:Dictionary=sim.ally
	var move:=Vector3(frame.move.x,.0,frame.move.y).rotated(UP,frame.look_yaw)
	a.in_cover=false
	a.amount=1.
	var mount:float=frame.get("mount",1.)
	a.mount=clampf(mount,-1.,1.) if is_finite(mount) else 1.
	_pending+=frame.turns
	_chamber(a,dt,frame)
	if frame.dodge and a.dodge_cd<=.0 and _roll<=.0:_roll_start(sim,move,frame.look_yaw)
	if _roll>.0:
		_roll=maxf(.0,_roll-dt)
		a.phase=1.-_roll/_span
		var speed:float=2.45+10.4*(1.-smoothstep(.06,.92,a.phase)) if a.action=="slide" else 5.2+(1.-a.phase)*10.8
		_move(sim,_dash*speed,dt)
		sim.orient(a,_dash,22.,dt)
		a.pitch=move_toward(a.pitch,.0,dt*8.)
		a.aim_id=-1
		a.aim_origin=Vector3.INF
		a.aim_contact=Vector3.INF
		a.aim_blocked=false
		a.aim_zone="miss"
		return
	if _pending!=0:_switch(sim)
	if a.hand=="knife":
		_knife(sim,dt,frame,move,fire)
		return
	var gun:Dictionary=Arsenal.GUNS[a.hand]
	if frame.reload and a.reload<=.0:_reload=true
	if a.switch_time<=.0:
		_stroke(sim,a,dt)
		_magazine(sim,dt)
	var ready:bool=a.reload<=.0 and a.switch_time<=.0
	a.aiming=frame.get("aim",false) and ready
	var pull:bool=frame.get("attack",false) and ready and a.ammo>0
	var run:bool=frame.get("run",false) and not a.aiming
	var speed:=6.9 if run else 5.52
	speed*=gun.ads if a.aiming else gun.walk
	if a.reload>.0:speed*=.78
	elif a.shot_age<gun.pose:speed*=.7
	_move(sim,a.vel.move_toward(move*speed,dt*56.),dt)
	_sights(sim,frame)
	if pull and _trigger<=.00001:_shoot(sim,fire)
	# Sprint carries the weapon across the chest. A tap beats the carry
	# transition immediately. Do not cut short a bolt or pump animation.
	var sprint:bool=run and ready and not pull and a.shot_age>=maxf(.18,gun.pose) \
		and move.length_squared()>.04 and a.vel.length_squared()>1.44
	var raised:bool=not sprint and (pull or a.aiming or a.shot_age<.42)
	a.yaw=rotate_toward(a.yaw,_gun.yaw if raised else frame.look_yaw,dt*18.)
	a.pitch=move_toward(a.pitch,_gun.pitch if raised else .0,dt*7.5)
	if a.reload>.0:
		a.action="reload"
		a.phase=1.-a.reload/a.reload_full
	elif a.shot_age<gun.pose and a.switch_time<=.0:
		a.action="shoot"
		a.phase=a.shot_age/gun.pose
	elif sprint:
		a.action="sprint"
		a.phase=a.walk
	elif raised:
		a.action="aim"
		a.phase=.7
	else:
		a.action="carry"
		a.amount=clampf(a.vel.length()/6.,.0,1.)
		a.phase=fposmod(a.clock*.37,1.)
