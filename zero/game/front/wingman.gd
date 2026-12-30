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

static func setup(sim)->void:
	sim.ally.merge({"capacity":Support.MAG,"reload_full":Support.LOAD,
		"magazines":{},"reload_saved":.0,"switch_time":.0,"mount":1.,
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
	if a.reload>.0:
		var done:float=1.-a.reload/a.reload_full
		if a.ammo==0 or done>=.22:a.reload_saved=maxf(a.reload_saved,minf(.82,done))
	a.magazines[a.hand]=[a.ammo,a.reload_saved]

func _equip(a:Dictionary,hand:String)->void:
	_bank(a)
	_ready[a.hand]=a.clock+maxf(.0,_trigger)
	_trigger=maxf(.0,_ready.get(hand,.0)-a.clock)
	a.hand=hand
	a.capacity=Arsenal.MAG_SIZE[hand]
	a.ammo=a.magazines[hand][0]
	a.reload_saved=a.magazines[hand][1]
	a.reload_full=Arsenal.GUNS[hand].reload
	a.reload=.0
	a.shot_age=INF
	a.recoil=.0
	a.hit_confirm=.0
	_reload=false
	_buffer=.0
	_burst=0
	_bloom=.0

# The AI always carries the same service rifle. Switching controllers does
# not refill its magazine or replace the contents of a stowed weapon.
func handoff(a:Dictionary,enabled:bool)->void:
	if a.hand!="rifle":_equip(a,"rifle")
	if enabled:_trigger=maxf(.0,_ready.get("rifle",.0)-a.clock)
	else:_ready.rifle=a.clock+maxf(.0,_trigger)
	if a.reload<=.0 and a.reload_saved>.0:a.reload=a.reload_full*(1.-a.reload_saved)
	var span:float=Arsenal.GUNS.rifle.reload if enabled else Support.LOAD
	a.reload*=span/a.reload_full
	a.reload_full=span
	a.reload_saved=.0
	a.magazines.rifle=[a.ammo,.0]
	_heading=INF
	_burst=0
	_bloom=.0
	stop(a)

func _switch(sim)->void:
	var a:Dictionary=sim.ally
	var hand:String=WEAPONS[posmod(WEAPONS.find(a.hand)+_pending,WEAPONS.size())]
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
	a.shot_age+=dt
	a.switch_time=maxf(.0,a.switch_time-dt)
	_trigger=maxf(-dt,_trigger-dt)
	if a.shot_age>.105:
		_bloom=move_toward(_bloom,.0,Arsenal.GUNS[a.hand].settle*dt)
		if _bloom==.0:_burst=0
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

func _roll_start(sim,move:Vector3,yaw:float)->void:
	var a:Dictionary=sim.ally
	_dash=move.normalized() if move.length_squared()>.015 else Vector3.RIGHT.rotated(UP,yaw)
	var low:=_dash.dot(Vector3.FORWARD.rotated(UP,yaw))>.79
	_span=.625 if low else .36
	_roll=_span
	_bank(a)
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
	if REPORTS.has(a.hand):sim.cue.emit(REPORTS[a.hand][seq%3],.79,1.073)
	for i in hits.size():
		var hit:=hits[i]
		hit.merge({"weapon":a.hand,"armor":false,"armor_damage":.0,"damage":.0,
			"killed":false,"staggered":false,"broken":false})
		if hit.target>=0:
			var f:Dictionary=sim.foes[hit.target]
			if f.hp<=.0:continue
			if hit.zone=="shield" and f.armor<=.0:
				# Other fragments of this shell met the same intact plate.
				hit.armor=true
				continue
			var scale:=Arsenal.falloff(a.hand,hit.origin.distance_to(hit.point))
			fire.resolve(sim,hit,gun.damage*scale*(1.09 if a.aiming else 1.),gun.plate*scale,i==0)
		elif i==0 and hit.zone!="miss":
			sim.fx.emit("metal",hit.point,hit.origin,Color("e4b575"))
	# One shell spends one cartridge, advances one sequence, recoils once
	# and counts at most once toward accuracy, even across multiple actors.
	var report:Dictionary=hits[0] if hits.size()==1 else sim._shell_report(hits)
	report.merge({"partner":true,"seq":seq,"manual":true,"ability":false,
		"suppressed":false,"spread":a.spread,"recoil":recoil})
	if report.target>=0:
		sim.stats.partner_hits+=1
		if report.zone=="head":sim.stats.partner_headshots+=1
		a.hit_confirm=.2
		sim.cue.emit("hardplate" if report.armor else "softplate",.64,1.04)
	if fire.rounds.size()<5:fire.rounds.append(report)
	a.last_shot=report
	a.spread=Barrel.cone(a.hand,a.aiming,a.vel.length(),_bloom)

func tick(sim,dt:float,frame:Dictionary,fire:Support)->void:
	var a:Dictionary=sim.ally
	var move:=Vector3(frame.move.x,.0,frame.move.y).rotated(UP,frame.look_yaw)
	a.in_cover=false
	a.amount=1.
	var mount:float=frame.get("mount",1.)
	a.mount=clampf(mount,-1.,1.) if is_finite(mount) else 1.
	_pending+=frame.turns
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
	var gun:Dictionary=Arsenal.GUNS[a.hand]
	if frame.reload and a.reload<=.0:_reload=true
	if a.switch_time<=.0:
		_stroke(sim,a,dt)
		_magazine(sim,dt)
	var ready:bool=a.reload<=.0 and a.switch_time<=.0
	a.aiming=frame.get("aim",false) and ready
	var pull:bool=frame.get("attack",false) and ready and a.ammo>0
	var speed:=6.9 if frame.get("run",false) and not a.aiming else 5.52
	speed*=gun.ads if a.aiming else gun.walk
	if a.reload>.0:speed*=.78
	elif a.shot_age<gun.pose:speed*=.7
	_move(sim,a.vel.move_toward(move*speed,dt*56.),dt)
	_sights(sim,frame)
	if pull and _trigger<=.00001:_shoot(sim,fire)
	var raised:bool=pull or a.aiming or a.shot_age<.42
	a.yaw=rotate_toward(a.yaw,_gun.yaw if raised else frame.look_yaw,dt*18.)
	a.pitch=move_toward(a.pitch,_gun.pitch if raised else .0,dt*7.5)
	if a.reload>.0:
		a.action="reload"
		a.phase=1.-a.reload/a.reload_full
	elif a.shot_age<gun.pose:
		a.action="shoot"
		a.phase=a.shot_age/gun.pose
	elif raised:
		a.action="aim"
		a.phase=.7
	else:
		a.action="carry"
		a.amount=clampf(a.vel.length()/6.,.0,1.)
		a.phase=fposmod(a.clock*.37,1.)
