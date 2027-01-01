## From the convoy's borrowed observation feed. Ground coordinates are
## metres east and south, with the road behind the camera at positive Z.
extends Node3D
const Arsenal=preload("res://combat/arsenal.gd")
const Map=preload("res://crossing/overwatch_map.gd")
const Glass=preload("res://crossing/overwatch_hud.gd")
const Route=preload("res://crossing/overwatch_route.gd")
const PLANE:=1.66
const START:=Route.START
const FINISH:=Route.FINISH
const STEP:=1./60.
const DRIVE:=6.5
const LEAD:=11.
const CHECK:=Route.BRIDGE
const JAMMER:=Route.JAMMER
const DETAIL:=Route.POSTS
const DELAYS:=[.19,.32,.49]
const COOLDOWNS:=[.066,4.,5.]
const POWER:=[.48,1.87,8.]
const RADII:=[4.45,7.4,13.5]
const NAMES:=["机炮","火箭弹","重型导弹"]
var weapon:=0
var cooldown:=[.0,.0,.0]
var salvo:=0
var _interval:=.0
signal cue(name:String,volume:float,pitch:float)
signal message(uid:String)
var streaming:=false
var quality:=1
var reduced:=false
var difficulty:=1
var done:=false
var failed:=false
var mistakes:=0
var stage:=0
var total:=3
var clock:=.0
var score:=0
var misses:=0
var bursts:=0
var t:=.0
var _carry:=.0
var _called:Dictionary={}
var _hint:=.0
var thermal:=false
var near:=false
var heat:=.0
var lockout:=.0
var firing:=false
var tap:=false
var zoom:=.0
var _burst_cd:=.0
var _shook:=.0
var impact:=.0
var _input:=Vector2.ZERO
var _damage:=.0
var _auto:=false
var _over_bridge:=false
var flight:=preload("res://crossing/overwatch_flight.gd").new()
var _anchor:Vector2
var _flash:=.0
var progress:=START
var speed:=.0
var health:=[100.,100.]
var vans:Array[Vector2]=[]
var attackers:Array[Dictionary]=[]
var shells:Array[Dictionary]=[]
var reports:Array[Dictionary]=[]
var cursor:Vector2
var cam:Camera3D
var scene:Map
var box:=Vector2(1280.,720.)
var field:=80.
var _ready_room:=false

static func route(d:float)->float:
	return sin(d*.0405)*8.7+sin(d*.025-.42)*3.
static func lane(d:float,side:=.0)->Vector2:
	return Vector2(route(d)+side,-d)
static func point(p:Vector2,y:=PLANE)->Vector3:
	return Vector3(p.x,y,p.y)
static func facing(d:float)->float:
	return -atan((route(d+1.)-route(d-1.))*.5)

func setup(view:Camera3D,_choice:int=0,start:int=0,tier:=1)->void:
	quality=clampi(tier,0,3)
	cam=view
	stage=clampi(start,0,2)
	_over_bridge=stage==2
	progress=[START,Route.DEPOT,CHECK][stage]
	speed=DRIVE
	vans=[lane(progress,-.62),lane(progress-LEAD,.62)]
	anchor()
	cursor=_anchor
	for i in DETAIL.size():
		var row:Array=DETAIL[i]
		var pos:=lane(row[1],row[2])
		var kind:int=row[0]
		var hp:float=Route.HP[kind]
		attackers.append({"kind":kind,"pos":pos,"at":float(row[1]),"lane":row[2],
			"post":pos,"hp":.0 if row[1]<progress-28. else hp,"max":hp,
			"aim":.0,"next":.0,"age":.0,"active":false,"shot":.0,"to":Vector2.ZERO,
			"fired":0,"destroyed":-60.,"facing":.0 if kind==3 or row[2]>0. else PI,"turn":.0})
	scene=Map.new()
	add_child(scene)
	scene.setup(self)
	if not streaming:
		for attempt in 96:
			if build_step():break
		assert(_ready_room)

func build_step()->bool:
	if _ready_room:return true
	if not scene.build(self):return false
	_ready_room=true
	streaming=false
	_view(.0)
	return true

# Carry forward damage and kills at the rail depot and the inner bridge.
func bridge_state()->Dictionary:
	if stage==0:return {}
	var snapshot:={"hits":mistakes,"van7":health[0],"van12":health[1],"guns":[]}
	for unit in attackers:snapshot.guns.append(unit.hp)
	return snapshot

func resume_bridge(state:Dictionary)->void:
	if stage==0 or state.is_empty():return
	mistakes=state.hits
	health=[float(state.van7),float(state.van12)]
	score=0
	for i in attackers.size():
		var unit:=attackers[i]
		if i<state.guns.size():unit.hp=float(state.guns[i])
		if unit.hp<=.0 and (not state.get("legacy",false) or i<12 or unit.at>=CHECK):score+=1
	_view(.0)

func set_camera(view:Camera3D)->void:
	cam=view
	_view(.0)

func refresh_detail(q:int)->void:
	quality=clampi(q,0,3)
	if scene and _ready_room:
		scene.refresh(self)
		_view(.0)

func _say(id:String)->void:
	if _called.has(id):return
	_called[id]=true
	message.emit(id)

func _view(dt:float)->void:
	if not is_instance_valid(cam):return
	flight.track(self)
	flight.aim(self,Vector2.ZERO)
	if scene and _ready_room:scene.sync(self,dt)

func gunning()->bool:return true

func input(cmd:String)->void:
	if done or failed:return
	match cmd:
		"air1","air2","air3":
			var slot:=int(cmd.right(1))-1
			if slot==weapon:return
			weapon=slot
			tap=false
			cue.emit("detent",.54,.87+slot*.19)
		"swap":
			thermal=not thermal
			_flash=.18
			cue.emit("detent",.53,1.23 if thermal else .84)
		"attack","ok":tap=true
		"hint":_hint=6.
		"aim":_hint=0.

func control(_axis0:Vector2,delta:Vector2,attack:bool,aim:bool,demo:bool)->void:
	_auto=demo
	firing=attack
	near=aim
	if delta.is_finite() and not demo:_input+=delta

func anchor()->void:
	_anchor=lane(progress+10.)

func jammed()->bool:
	return stage==2 and attackers[JAMMER].hp>.0 and progress>=179.

func threatened(i:int)->bool:
	var unit:=attackers[i]
	if unit.hp<=.0 or unit.at<progress-28.:return false
	if unit.kind==2:return stage==2
	return unit.at<progress+42.

func choose()->int:
	var pick:=-1
	var best:=INF
	for i in attackers.size():
		if not threatened(i):continue
		var unit:=attackers[i]
		var value:float=absf(unit.at-progress)-unit.aim*35.
		if unit.kind==2:value-=100.
		if value<best:
			best=value
			pick=i
	return pick

func _camera_step(dt:float)->void:
	anchor()
	zoom=move_toward(zoom,1. if near else .0,dt*4.4)
	flight.track(self)
	if _auto:
		var id:=choose()
		var goal:Vector2=_anchor if id<0 else attackers[id].pos
		_input=(cam.unproject_position(point(goal,-.61 if id>=0 and attackers[id].kind==3 else PLANE))-box*.5).limit_length(box.y*dt*1.2)
		weapon=0
		firing=id>=0 and cursor.distance_to(goal)<2. and heat<.9
	flight.aim(self,_input)
	_input=Vector2.ZERO

func _launch(slot:int)->void:
	# Sample the central ray once per muzzle exit. Switching weapons cannot
	# redirect a missile already in flight or truncate a five-round salvo.
	var target:Vector3=scene.impact_point(self,cursor)
	var span:float=DELAYS[slot]
	shells.append({"from":scene.fire(self,target),"to":cursor,"impact":target,
		"weapon":slot,"left":span,"span":span})
	bursts+=1
	_shook=[.32,.79,1.38][slot]
	if slot==0:cue.emit(["lightmg1","lightmg2","lightmg3"][bursts%3],.45,.92)
	elif slot==1:cue.emit("launch",.64,1.16)
	else:cue.emit("tankshot",.96,.75)

func _shot(dt:float)->void:
	for i in cooldown.size():cooldown[i]=maxf(.0,cooldown[i]-dt)
	lockout=maxf(.0,lockout-dt)
	_burst_cd=maxf(.0,_burst_cd-dt)
	var pressed:=firing or tap
	tap=false
	heat=maxf(.0,heat-dt*(.12 if pressed and weapon==0 and lockout<=.0 else .86))
	if pressed and cooldown[weapon]<=.00001 and (weapon!=0 or lockout<=.0):
		cooldown[weapon]=COOLDOWNS[weapon]
		if weapon==1:
			salvo=5
			_interval=.0
		else:
			_launch(weapon)
			if weapon==0:
				heat=minf(1.,heat+.011)
				if heat>=1.:
					lockout=.52
					cue.emit("latch",.47,.72)
	if salvo>0:
		_interval-=dt
		if _interval<=.00001:
			_launch(1)
			salvo-=1
			_interval+=.1

func _hit(p:Vector2,target:Vector3,slot:int)->void:
	var connected:=false
	var reach:float=RADII[slot]
	for unit in attackers:
		if unit.hp<=.0:continue
		var radius:float=unit.pos.distance_to(p)
		if radius>reach:continue
		var strength:=1.-.6*smoothstep(reach*.68,reach,radius)
		var amount:float=unit.hp if Arsenal.one_shot else POWER[slot]*strength*Arsenal.PLAYER_HIT
		unit.hp=maxf(.0,unit.hp-amount)
		unit.shot=.14
		connected=true
		if unit.hp<=.0:
			score+=1
			unit.destroyed=clock
			unit.aim=.0
			unit.active=false
			scene.blast(point(unit.pos,-.9 if unit.kind==3 else 1.2),4.86,"armor")
			cue.emit("blast",.69,.967)
			if unit.kind==2 and progress>=179.:
				_say("eye_jammed")
				cue.emit("net_reply",.84,1.14)
	if connected:impact=.22
	else:misses+=1
	if _burst_cd<=.0 or slot!=0:
		_burst_cd=.118
		var splash:=target.y<.0 and not connected
		scene.blast(target,[1.25,3.4,7.8][slot],"water" if splash else "strike")
		if slot!=0:cue.emit("blast",.43 if slot==1 else .82,1.1 if slot==1 else .77)

func _enemy_fire(unit:Dictionary)->void:
	var which:=posmod(unit.fired+floori(unit.at/21.),2)
	var at:Vector2=vans[which]
	unit.to=at
	unit.fired+=1
	unit.aim=.0
	unit.next=[4.4,3.5,2.9][difficulty]
	var dmg:float=([9.,14.,19.][difficulty])*[1.,1.38,.0,.88,1.55][unit.kind]
	reports.append({"from":unit.pos,"to":at,"car":which,"height":-.36 if unit.kind==3 else 2.34,"power":dmg,"left":.53})
	cue.emit("launch",.46,.88)

func _hit_car(report:Dictionary)->void:
	if Arsenal.god_mode:return
	# Both end up at the same road junction. The crew try to swerve
	# under fire, the splash from a near impact still hurts the truck.
	var i:int=report.car
	var pos:Vector2=vans[i]
	var gap:=pos.distance_to(report.to)
	var amount:float=report.power*(1.-.42*smoothstep(1.,5.,gap))
	health[i]=maxf(.0,health[i]-amount)
	_damage=.61
	mistakes+=1
	cue.emit("blast",.72,1.04)
	_say("eye_hit")
	scene.blast(point(report.to,.24),2.6,"shell")
	if health[i]<=.0:failed=true

func _flight(dt:float)->void:
	for queue in [shells,reports]:
		for j in range(queue.size()-1,-1,-1):
			var r:Dictionary=queue[j]
			r.left-=dt
			if r.left>.0:continue
			queue.remove_at(j)
			if r.has("car"):_hit_car(r)
			else:_hit(r.to,r.impact,r.weapon)

func _enemy(dt:float)->void:
	for i in attackers.size():
		var unit:=attackers[i]
		unit.shot=maxf(.0,unit.shot-dt)
		if unit.hp<=.0 or not threatened(i):
			unit.aim=.0
			unit.active=false
			continue
		if not unit.active:
			unit.active=true
			unit.next=[2.36,1.68,1.15][difficulty]+(.39 if unit.kind==0 else .0)
			unit.age=.0
		unit.age+=dt
		if unit.kind==2:continue
		if unit.kind==3:
			var run:float=minf(unit.age*2.6,15.)
			unit.pos=unit.post+Vector2(-signf(unit.lane)*sin(run*.17)*3.,-run)
			unit.facing=signf(unit.lane)*.46*cos(run*.17)
		elif unit.kind==0:
			var prev:Vector2=unit.pos
			var m:=smoothstep(.0,5.,unit.age)
			var later:=minf(maxf(.0,unit.age-3.8),3.2)
			var offset:=m*5.+later*2.6
			unit.pos=lane(unit.at+offset,unit.lane-signf(unit.lane)*m*6.1)
			var delta:Vector2=unit.pos-prev
			if delta.length_squared()>.00000001:unit.facing=rotate_toward(unit.facing,atan2(-delta.x,-delta.y),dt*3.44)
		var d:Vector2=unit.pos.direction_to(vans[posmod(unit.fired+floori(unit.at/21.),2)])
		unit.turn=atan2(-d.x,-d.y)
		unit.next=maxf(.0,unit.next-dt)
		if unit.next<=.0:
			unit.aim+=dt/float([2.75,2.21,1.83][difficulty])
			if unit.aim>=1.:_enemy_fire(unit)

func _radio()->void:
	if stage==0:
		if clock>.35:_say("eye_first")
		if clock>4.65:_say("eye_clear")
	elif stage==1:
		if progress>122.:_say("eye_cross")
	else:
		if t>.31:_say("eye_return" if _over_bridge else "eye_relay")
		if jammed() and progress>183.:_say("eye_static")
		if progress>329.:_say("eye_last")

func _physics(dt:float)->void:
	clock+=dt
	t+=dt
	impact=maxf(.0,impact-dt)
	_hint=maxf(.0,_hint-dt)
	_flash=maxf(.0,_flash-dt)
	_shook=maxf(.0,_shook-dt*5.2)
	_damage=maxf(.0,_damage-dt)
	_radio()
	_camera_step(dt)
	_shot(dt)
	_enemy(dt)
	_flight(dt)
	if failed:return
	var can_run:=not jammed() or progress<196.
	speed=move_toward(speed,DRIVE if can_run else .0,dt*4.55)
	var move:=speed*dt
	progress=minf(FINISH,progress+move)
	for i in vans.size():
		vans[i]=lane(progress-LEAD*i,-.62 if i==0 else .62)
	if (stage==0 and progress>=Route.DEPOT) or (stage==1 and progress>=CHECK):
		stage+=1
		t=.0
		cue.emit("brake",.48,1.04)
	if progress>=FINISH and reports.is_empty():
		done=true
		firing=false
		cue.emit("net_up",.9,.83)
		_say("eye_done")

func tick(dt:float)->void:
	if dt<=.0 or failed or done or not _ready_room:return
	_carry+=minf(dt,.25)
	while _carry+.0000001>=STEP:
		_carry-=STEP
		_physics(STEP)
		if failed or done:break
	_view(dt)

func paint(ui,area:Rect2)->void:
	Glass.paint(self,ui,area)

func pilot()->String:
	_auto=true
	return ""
