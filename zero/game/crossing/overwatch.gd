## From the convoy's borrowed observation feed. Ground coordinates are
## metres east and south, with the road behind the camera at positive Z.
extends Node3D
const Map=preload("res://crossing/overwatch_map.gd")
const Glass=preload("res://crossing/overwatch_hud.gd")
const UP:=Vector3.UP
const VERTICAL:=.89334
const PLANE:=1.66
const FINISH:=353.
const STEP:=1./60.
const DRIVE:=6.5
const DELAY:=.32
const FLOW:=.119
const LEAD:=11.
const CHECK:=173.
const JAMMER:=5
# Vehicle type / progress when the convoy crosses its line / road shoulder.
# Positions exist before the gimbal begins to move.
const DETAIL:=[
	[0,37.,-21.],[1,69.,21.],[0,98.,-20.],
	[0,118.,20.],[1,144.,-23.],[2,204.,20.],
	[0,220.,-19.],[0,242.,19.],[1,261.,-23.],
	[0,282.,19.],[0,302.,-20.],[1,323.,22.]]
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
var total:=2
var clock:=.0
var score:=0
var misses:=0
var bursts:=0
var t:=.0
var _carry:=.0
var _called:Dictionary={}
var _hint:=.0
var _note:=""
var _note_time:=.0
var thermal:=true
var scanned:=false
var near:=false
var exposure:=.0
var heat:=.0
var lockout:=.0
var firing:=false
var tap:=false
var zoom:=.0
var _cd:=.0
var _burst_cd:=.0
var _shook:=.0
var impact:=.0
var _input:=Vector2.ZERO
var _damage:=.0
var _signal:=.0
var _driver_signal:=.0
var _flashed:=-1
var _auto:=false
var _over_bridge:=false
var _manual_pan:=.0
var _anchor:Vector2
var _flash:=.0
var progress:=.0
var speed:=.0
var health:=[100.,100.]
var vans:Array[Vector2]=[]
var attackers:Array[Dictionary]=[]
var shells:Array[Dictionary]=[]
var reports:Array[Dictionary]=[]
var cursor:Vector2
var cam:Camera3D
var scene:Map
var bounds:=Vector2(43.,32.)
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
	stage=clampi(start,0,1)
	_over_bridge=stage==1
	scanned=stage>0
	thermal=stage==0
	progress=CHECK if scanned else .0
	vans=[lane(progress),lane(progress-LEAD)]
	anchor()
	cursor=_anchor+Vector2(8.5,3.2) if not scanned else _anchor
	for i in DETAIL.size():
		var row:Array=DETAIL[i]
		var pos:=lane(row[1],row[2])
		var kind:int=row[0]
		var hp:float=[2.,4.,3.][kind]
		attackers.append({"kind":kind,"pos":pos,"at":float(row[1]),"lane":row[2],
			"post":pos,"hp":.0 if stage==1 and i<JAMMER else hp,"max":hp,
			"aim":.0,"next":.0,"age":.0,"active":false,"shot":.0,"to":Vector2.ZERO,
			"fired":0,"destroyed":-60.,"facing":PI if row[2]<0. else .0,"turn":.0})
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

# Store a compact snapshot when the vans reach the bridge. Kills, hits
# and wear belong to that run. Re-entering the second leg cannot erase
# the first half of a score or lose a perfectly defended van.
func bridge_state()->Dictionary:
	if stage!=1:return {}
	var snapshot:={"hits":mistakes,"van7":health[0],"van12":health[1],"guns":[]}
	for unit in attackers:snapshot.guns.append(unit.hp)
	return snapshot

func resume_bridge(state:Dictionary)->void:
	if stage!=1 or state.is_empty():return
	mistakes=state.hits
	health=[float(state.van7),float(state.van12)]
	score=0
	for i in attackers.size():
		var unit:=attackers[i]
		unit.hp=float(state.guns[i])
		if unit.hp<=.0:score+=1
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

func _warn(s:String,seconds:=1.45)->void:
	if s==_note and _note_time>.33:return
	_note=s
	_note_time=seconds

func _view(dt:float)->void:
	if not is_instance_valid(cam):return
	box=cam.get_viewport().get_visible_rect().size.max(Vector2(1,1))
	var inverse:=maxf(1.,box.y/box.x)
	field=lerpf(80.,28.,zoom)*inverse
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.near=3.
	cam.far=320.
	cam.size=field
	var center:=point(cursor)
	if not reduced:center+=Vector3(sin(clock*67.3),.0,cos(clock*64.1))*_shook*.147
	cam.look_at_from_position(center+Vector3(0,137.,69.),center,UP)
	if scene and _ready_room:scene.sync(self,dt)

func gunning()->bool:return true

func input(cmd:String)->void:
	if done or failed:return
	match cmd:
		"swap":
			thermal=not thermal
			_flash=.18
			cue.emit("detent",.53,1.23 if thermal else .84)
			_note_time=.0
		"attack","ok":tap=true
		"hint":_hint=6.
		"aim":_hint=0.

func control(_axis0:Vector2,delta:Vector2,attack:bool,aim:bool,demo:bool)->void:
	_auto=demo
	firing=attack
	near=aim
	var span:=field/maxf(1.,box.y)
	if delta.is_finite() and not demo:
		_input+=delta*Vector2(1.,1./VERTICAL)*span
		if delta.length_squared()>.01:_manual_pan=.9

func anchor()->void:
	_anchor=lane(progress+(10. if scanned else .0))

func jammed()->bool:
	return stage==1 and attackers[JAMMER].hp>.0 and progress>=179.

func threatened(i:int)->bool:
	var unit:=attackers[i]
	if not scanned or unit.hp<=.0 or unit.at<progress-28.:return false
	if unit.kind==2:return stage==1
	return unit.at<progress+42. and (i<JAMMER or stage==1)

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

func _tutor(dt:float)->void:
	if not scanned:
		if thermal:input("swap")
		near=true
		_input=cursor.direction_to(vans[0])*minf(dt*26.,cursor.distance_to(vans[0]))
		firing=false
		return
	near=false
	var id:=choose()
	firing=false
	if id<0:
		_input=cursor.direction_to(_anchor)*minf(dt*23.,cursor.distance_to(_anchor))
		return
	var goal:Vector2=attackers[id].pos
	var v:Vector2=(goal-cursor).limit_length(dt*40.)
	_input=v
	firing=cursor.distance_to(goal)<1.6 and heat<.82

func _camera_step(dt:float)->void:
	anchor()
	if _auto:_tutor(dt)
	zoom=move_toward(zoom,1. if near else .0,dt*4.4)
	var auto_home:=_manual_pan<=.0 and not firing and not near and scanned
	if auto_home and not _auto:
		# A damped traverse, never a switch to an individual target.
		cursor=cursor.move_toward(_anchor,minf(8.,cursor.distance_to(_anchor)*.78)*dt)
	cursor+=_input
	_input=Vector2.ZERO
	cursor=cursor.clamp(_anchor-bounds,_anchor+bounds)
	_manual_pan=maxf(.0,_manual_pan-dt)
	_examine(dt)

func _examine(dt:float)->void:
	if scanned:return
	var gap:=cursor.distance_to(vans[0]+Vector2(0.,.73))
	var clean:=near and zoom>.82 and not thermal and gap<3.05
	exposure=move_toward(exposure,1. if clean else .0,dt*(1.03 if clean else 1.48))
	if exposure>=1.:
		scanned=true
		t=.0
		_manual_pan=.74
		_flash=.21
		_note_time=.0
		_signal=.96
		cue.emit("net_reply",.79,.91)
		# A fast operator can identify the car before the scheduled call.
		_say("eye_open")
		_say("eye_sheet")
		_say("eye_clear")
		return
	if firing or tap:
		tap=false
		_warn("先确认车顶的白布")
	if near and not thermal and cursor.distance_to(vans[1])<3.1:_warn("这是十二号。找它前面那辆。",1.2)

func _shot(dt:float)->void:
	_cd=maxf(.0,_cd-dt)
	lockout=maxf(.0,lockout-dt)
	_burst_cd=maxf(.0,_burst_cd-dt)
	heat=maxf(.0,heat-dt*(.48 if lockout>.0 else .195))
	if not (firing or tap) or _cd>.0 or lockout>.0 or not scanned:return
	tap=false
	_cd=FLOW
	var at:=cursor
	for p in vans:
		if at.distance_to(p)<5.6:
			_warn("车队太近，停火")
			return
	# The centre of the sight is an actual point, sampled once at release.
	# A moving target can leave the radius before a round arrives.
	shells.append({"from":cursor+Vector2(-42.,28.),"to":at,"left":DELAY})
	heat+=.121
	bursts+=1
	if heat>=1.:
		lockout=1.79
		heat=1.
		cue.emit("latch",.47,.72)
	_shook=.66
	cue.emit("tankshot" if bursts%7==1 else "lightmg"+str(1+(bursts%3)),.42 if bursts%7==1 else .51,1.21 if bursts%7==1 else .92)

func _hit(p:Vector2)->void:
	var connected:=false
	for unit in attackers:
		if unit.hp<=.0 or (unit.kind==2 and stage==0):continue
		var radius:float=unit.pos.distance_to(p)
		if radius>5.28:continue
		var amount:=1. if radius<3.35 else .46
		unit.hp=maxf(.0,unit.hp-amount)
		unit.shot=.14
		connected=true
		if unit.hp<=.0:
			score+=1
			unit.destroyed=clock
			unit.aim=.0
			unit.active=false
			scene.blast(point(unit.pos,1.2),4.86,"armor")
			cue.emit("blast",.69,.967)
			if unit.kind==2:
				_say("eye_jammed")
				cue.emit("net_reply",.84,1.14)
	if connected:impact=.31
	else:misses+=1
	if _burst_cd<=.0:
		_burst_cd=.118
		scene.blast(point(p,.37),1.82 if connected else 1.18,"strike")

func _enemy_fire(unit:Dictionary)->void:
	var which:=int(unit.fired+floori(unit.at/21.))%2
	var at:Vector2=vans[which]
	unit.to=at
	unit.fired+=1
	unit.aim=.0
	unit.next=[4.4,3.5,2.9][difficulty]
	var dmg:float=([9.,14.,19.][difficulty])*(1.38 if unit.kind==1 else 1.)
	reports.append({"from":unit.pos,"to":at,"car":which,"power":dmg,"left":.53})
	cue.emit("launch",.46,.88)

func _hit_car(report:Dictionary)->void:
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
			else:_hit(r.to)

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
		if unit.kind==0:
			var prev:Vector2=unit.pos
			var m:=smoothstep(.0,5.,unit.age)
			var later:=minf(maxf(.0,unit.age-3.8),3.2)
			var offset:=m*5.+later*2.6
			unit.pos=lane(unit.at+offset,unit.lane-signf(unit.lane)*m*6.1)
			var delta:Vector2=unit.pos-prev
			if delta.length_squared()>.00000001:unit.facing=rotate_toward(unit.facing,atan2(-delta.x,-delta.y),dt*3.44)
		var d:Vector2=unit.pos.direction_to(vans[int(unit.fired+floori(unit.at/21.))%2])
		unit.turn=atan2(-d.x,-d.y)
		unit.next=maxf(.0,unit.next-dt)
		if unit.next<=.0:
			unit.aim+=dt/float([2.75,2.21,1.83][difficulty])
			if unit.aim>=1.:_enemy_fire(unit)

func _radio()->void:
	if not scanned and clock>3.25:
		var blink:=fposmod(clock-3.25,4.15)
		var seq:=int((clock-3.25)/4.15)*2+(1 if blink>=.48 else 0)
		_driver_signal=1. if blink<.24 or (blink>=.48 and blink<.72) else .0
		if seq!=_flashed and _driver_signal>.0:
			cue.emit("siren07",.145,1.3)
			_flashed=seq
	else:_driver_signal=.0
	if stage==0:
		if clock>.35 and not scanned:_say("eye_open")
		if clock>3.33 and not scanned:_say("eye_sheet")
		if scanned and t>4.2:_say("eye_first")
		if progress>68.:_say("eye_van")
		if progress>86.:_say("eye_repeat")
		if progress>122.:_say("eye_cross")
	else:
		if t>.31:_say("eye_return" if _over_bridge else "eye_relay")
		if jammed() and progress>183.:_say("eye_static")
		if progress>248.:_say("eye_why")
		if progress>267.:_say("eye_reply")
		if progress>298.:_say("eye_land")
		if progress>329.:_say("eye_last")

func _physics(dt:float)->void:
	clock+=dt
	t+=dt
	_note_time=maxf(.0,_note_time-dt)
	impact=maxf(.0,impact-dt)
	_hint=maxf(.0,_hint-dt)
	_flash=maxf(.0,_flash-dt)
	_shook=maxf(.0,_shook-dt*5.2)
	_damage=maxf(.0,_damage-dt)
	_signal=maxf(.0,_signal-dt)
	_radio()
	_camera_step(dt)
	if not scanned:return
	_shot(dt)
	_enemy(dt)
	_flight(dt)
	if failed:return
	var can_run:=not jammed() or progress<196.
	speed=move_toward(speed,DRIVE if can_run else .0,dt*4.55)
	var move:=speed*dt
	var prev:=progress
	progress=minf(FINISH,progress+move)
	for i in vans.size():
		vans[i]=lane(progress-LEAD*i,-.62 if i==0 else .62)
	if not near and not firing and _manual_pan<=.0:
		cursor+=lane(progress)-lane(prev)
	if stage==0 and progress>=CHECK:
		stage=1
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
