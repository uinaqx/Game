## Pump gallery. The line advances by itself. A three-position differential
## moves the cage fore/aft relative to the line, then switches to inching at
## the far landing. The pilot and human controls share the same input path.
extends Node3D

signal cue(name:String, volume:float, pitch:float)

const Track=preload("res://crossing/gondola_rig.gd")
const Gallery=preload("res://crossing/gondola_gallery.gd")
const Indicators=preload("res://crossing/gondola_panel.gd")
const Ambush=preload("res://crossing/gondola_ambush.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const TETHER:=3.98
const PIVOT:=.66
const BASE:=1.17
const DOWN:=1.32
const RELEASE:=2.52
const DISCOVERY:=1.35
const STOPS:=["主泵房","干船坞","升降台"]
const SIGHTS:=[2.74,6.25,9.34,11.83,14.52,17.43,19.90]
const APPROACH:=24.2
const RAMP:=1.08
const DECEL:=2.64
const STEP:=3.86
const DANGER:=2.09
const END:=6.15
const WINDOW:=.19
const TRIM:=.36
const ZERO_POINT:=2.04

var streaming:=false
var done:=false
var failed:=false
var stage:=0
var total:=1
var mistakes:=0
var score:=0
var reduced:=false
var difficulty:=1
var first_contact:=false
var exposed:=false

var camera:Camera3D
var works:Track
var room:Gallery
var fire:Ambush
var quality:=1
var side:=0
var leg:=0
var clock:=0.
var cart:=.0
var speed:=0.
var swing:=0.
var omega:=0.
var brake:=false
var secured:=false
var lowering:=false
var drop:=0.
var lift:=0.
var lead:=0.
var table:=Vector2.ZERO
var side_delta:=0.
var docking:=false
var adjusted:=false
var order:=0.
var line_x:=0.
var hp:=3
var max_hp:=3
var volley:=-1
var targets:Array[int]=[]
var launched:=false
var in_flight:=false
var warnings:=0
var strikes:=0
var hit_at:=-100.
var burst:=Vector3.ZERO
var feedback:=""
var feedback_left:=0.
var _notified:=false
var _incoming:=false
var _shift:=0.
var _travel:=0.
var _settle:=0.
var _camera_x:=0.
var _was_wide:=-1.
var _bearing:=0.
var _incline:=0.


func setup(view:Camera3D,route:int,_start_stage:int=0,fidelity:int=1)->void:
	camera=view
	side=clampi(route,0,1)
	quality=clampi(fidelity,0,3)
	difficulty=clampi(difficulty,0,2)
	max_hp=[4,3,2][difficulty]
	hp=max_hp
	table=Vector2(stop(),Track.rail(stop())-8.24)
	side_delta=table.x
	if camera:refresh_detail(quality)


## Retry retains the lit gallery, passenger, prepared launcher meshes and the
## selected weapon. A failed transport must not replay an earlier discovery.
func rewind(contact:bool)->void:
	done=false
	failed=false
	mistakes=0
	score=0
	first_contact=contact
	exposed=false
	leg=0
	clock=.0
	cart=.0
	speed=.0
	swing=.0
	omega=.0
	brake=false
	secured=false
	lowering=false
	drop=.0
	lift=.0
	lead=.0
	side_delta=table.x
	docking=false
	adjusted=false
	order=.0
	line_x=.0
	hp=max_hp
	volley=-1
	targets.clear()
	launched=false
	in_flight=false
	warnings=0
	strikes=0
	hit_at=-100.
	burst=Vector3.ZERO
	feedback=""
	feedback_left=.0
	_notified=false
	_incoming=false
	_shift=.0
	_travel=.0
	_settle=.0
	_was_wide=-1.
	if camera:_view(.0)


func refresh_detail(q:int)->void:
	if not camera:return
	if room and q==quality and room._low==reduced:return
	quality=clampi(q,0,3)
	var shared:=is_instance_valid(works) and works.shared_light
	var occupied:=works.into_cage if shared else 1.
	var hand:=works.rider.loadout if is_instance_valid(works) and is_instance_valid(works.rider) else "rifle"
	if works:works.free()
	if fire:fire.free()
	if room:room.free()
	room=Gallery.new()
	add_child(room)
	if streaming:
		room.prepare(self)
		return
	room.setup(self)
	_mount_cage()
	if shared:works.boarding(occupied,hand)
	elif hand!="rifle":works.equip(hand)


func build_step()->bool:
	if not streaming:return true
	if not works:
		if not room.build_step():return false
		works=Track.new()
		add_child(works)
		return false
	if not works.build_step(self):return false
	streaming=false
	_mount_lookouts()
	return true


func _mount_cage()->void:
	works=Track.new()
	add_child(works)
	works.setup(self)
	_mount_lookouts()

func _mount_lookouts()->void:
	fire=Ambush.new()
	add_child(fire)
	fire.setup(self)
	_view(0.)


func stop()->float:return Track.post(3)
func window()->float:return WINDOW

func ready_to_lock()->bool:
	return docking and adjusted and _settle<=0. and absf(_travel)<.001 and absf(order-cart)<.001 and absf(side_delta)<=WINDOW

func ready_to_lower()->bool:
	return not (lowering or failed or done) and ready_to_lock()


## Continuous speed at both ramp boundaries. This is also used to calculate
## a fixed point of impact when the turret first gets a lock.
func track_x(time:float)->float:
	var rate:=(stop()-ZERO_POINT)/(APPROACH-.5*(RAMP+DECEL))
	if time<RAMP:return rate*time*time*.5/RAMP
	if time<APPROACH-DECEL:return rate*(time-.5*RAMP)
	return stop()-ZERO_POINT-.5*rate*pow(maxf(.0,APPROACH-time),2.)/DECEL


func delay(i:int)->float:
	return [.54,.47,.46,.38,.49,.39,.49][i]


func flight(i:int)->float:
	var adjust:float=[.19,.0,-.11][difficulty]
	return adjust+[1.44,1.22,1.05,.97,1.08,.97,1.11][i]


func impact(i:int)->float:
	return SIGHTS[i]+delay(i)+flight(i)


func remaining()->float:
	return maxf(.0,impact(volley)-clock) if in_flight else .0


func salvo(i:int)->bool:
	return i==6 or (i==4 and difficulty>0) or (i==2 and difficulty==2)


func target_position(i:int)->Vector3:
	var x:=track_x(impact(volley))+targets[i]*STEP
	# The predicted point is on the outer crash bar, clear of the passenger.
	return Vector3(x,Track.rail(x)-PIVOT-TETHER-BASE+1.26,-1.05)


func threatened(x:float)->bool:
	if not in_flight:return false
	for lane in targets:
		if absf(x-STEP*lane)<=DANGER:return true
	return false


func escape()->int:
	if not in_flight or not threatened(order):return 0
	var n:=roundi(order/STEP)
	var dir:=1 if (side+(volley>>1))%2==0 else -1
	if absi(n+dir)>1 or (n+dir) in targets:dir=-dir
	return dir


func _aim(i:int)->void:
	volley=i
	launched=false
	in_flight=true
	_incoming=false
	feedback_left=.0
	var risk:=clampi(roundi((lead-line_x)/STEP),-1,1)
	targets.assign([risk])
	if salvo(i):
		# At least one adjacent position remains clear, even at the end stops.
		targets.append(-risk if risk!=0 else (-1 if (side+(i>>1))%2==0 else 1))
		targets.sort()
	warnings+=targets.size()
	cue.emit("warn",.81,1.06+.022*i)


func _fire_control()->void:
	if not exposed and clock>=DISCOVERY:
		exposed=true
		if first_contact:cue.emit("alarm",.72,1.03)
	if volley+1<SIGHTS.size() and clock>=SIGHTS[volley+1]:_aim(volley+1)
	if not in_flight:return
	if not launched and clock>=SIGHTS[volley]+delay(volley):
		launched=true
		cue.emit("launch",.91,.91+float(volley%4)*.05)
	if not _incoming and remaining()<.31:
		_incoming=true
		cue.emit("inbound_r" if lead<target_position(0).x else "inbound_l",.61,1.03)
	if remaining()>.0:return
	# Test the visible cage in the world, including swing, exactly once.
	strikes+=targets.size()
	for i in targets.size():
		var at:=target_position(i)
		if absf(lead-at.x)>DANGER:continue
		if not Arsenal.god_mode:hp-=1
		mistakes+=1
		hit_at=clock
		burst=at
		omega+=.49 if lead>at.x else -.49
		cue.emit("blast",1.,.89)
		cue.emit("metal",.7,.91)
		break
	in_flight=false
	if clock>hit_at+.01:cue.emit("passing_l",.73,.89)


func _say(msg:String)->void:
	feedback=msg
	feedback_left=.88


func _shift_by(direction:int)->void:
	var previous:=order
	if docking:
		# Coarse and fine detents, both set by the player's command. No clamp
		# to the yellow lines and no magnetic correction while lowering.
		var amount:=.97 if absf(order-table.x)>1.41 else TRIM
		order=clampf(order+direction*amount,table.x-END,table.x+END)
		adjusted=true
		_settle=.23
		brake=false
	else:
		order=clampf(order+direction*STEP,-STEP,STEP)
	if is_equal_approx(previous,order):
		cue.emit("pad_deny",.43,.96)
		return
	feedback_left=0.
	cue.emit("detent" if docking else "motor",.63,.96+.097*direction)


func input(cmd:String)->void:
	if done or lowering or hp<=0 or cmd.is_empty():return
	match cmd.trim_prefix("job_"):
		"left","down","rewind","1":_shift_by(-1)
		"right","up","run","2":_shift_by(1)
		"ok","lower","4":
			if not docking:return
			if not ready_to_lower():
				_say("等吊台停稳。" if absf(side_delta)<=WINDOW else "白线还在外面，再挪一点。")
				cue.emit("pad_deny",.66,.87)
				return
			lowering=true
			secured=true
			feedback_left=.0
			cue.emit("winch",.9,.91)


func _lower(dt:float)->void:
	var at:=drop
	drop+=dt
	if at<DOWN and drop>=DOWN:
		cue.emit("perfect",.64,.98)
		cue.emit("gate_rise",.73,.96)
	var cushion:=sin(clampf((drop-DOWN)/.26,.0,1.)*PI)*.044
	lift=smoothstep(.02,DOWN,drop)*(Track.rail(cart)-PIVOT-TETHER-BASE-table.y)+cushion
	if drop>=RELEASE:
		done=true
		score=int(mistakes==0)


func _advance(dt:float)->void:
	var dir:=signf(order-_shift)
	var gap:=absf(order-_shift)
	var power:=28. if docking else 42.
	var limit:=minf(3.4 if docking else 10.8,sqrt(2.*power*gap))
	_travel=move_toward(_travel,dir*limit,power*dt)
	if gap<=absf(_travel*dt) and dir*_travel>=0.:
		_shift=order
		_travel=.0
	else:
		_shift+=_travel*dt
	var last:=cart
	if not docking:
		line_x=track_x(clock)
		cart=maxf(.0,line_x+_shift)
		leg=mini(2,int(line_x/Track.SPAN))
		if clock>=APPROACH:
			docking=true
			line_x=stop()-ZERO_POINT
			order+=line_x
			_shift=cart
			brake=true
			cue.emit("brake",.78,.96)
	else:
		cart=clampf(_shift,table.x-END,table.x+END)
		if cart!=_shift:
			_travel=.0
			_shift=cart
		if _travel==.0:
			_settle=maxf(.0,_settle-dt)
			brake=true
	var accel:=(cart-last)/dt-speed
	speed=(cart-last)/dt
	# Four-point suspension with an anti-sway brake at low approach speed.
	var drag:=3.36 if not docking else 12.
	omega-=clampf(accel,-.58,.58)*(.078 if not docking else .048)
	omega-=dt*(9.81*sin(swing)/TETHER+drag*omega)
	swing=clampf(swing+omega*dt,-.285,.285)
	if docking:
		swing*=exp(-dt*12.)
		if _settle<=0. and brake:
			swing=.0
			omega=.0
	lead=cart+TETHER*sin(swing)
	side_delta=table.x-lead
	var ready:=ready_to_lower()
	if not _notified and ready:cue.emit("tone",.73,1.15)
	_notified=ready


func tick(dt:float)->void:
	var rest:=maxf(0.,dt)
	while rest>.000001 and not done and not failed:
		var delta:=minf(rest,1./120.)
		if clock==.0:cue.emit("cable",.87,.97)
		clock+=delta
		feedback_left=maxf(.0,feedback_left-delta)
		if lowering:
			_lower(delta)
		else:
			_advance(delta)
			if hp<=0:failed=clock-hit_at>=.83
			else:_fire_control()
		rest-=delta
	if camera:_view(maxf(dt,0.))


## The coach only demonstrates evasion. Automated input tests can also
## exercise the manual arrival using the same public keys as the player.
func pilot(include_dock:bool=true)->String:
	if done or lowering or hp<=0:return ""
	if docking:
		if not include_dock:return ""
		if ready_to_lower():return "ok"
		if absf(order-table.x)>WINDOW:return "up" if order<table.x else "down"
		return ""
	if in_flight and clock-SIGHTS[volley]>.37:
		var dir:=escape()
		if dir!=0:return "up" if dir>0 else "down"
	return ""


func spotted()->bool:return first_contact and exposed and clock<DISCOVERY+1.89


func instruction()->String:
	if done:return "门开了，可以离开吊台了。"
	if first_contact and not exposed:return "吊台正开往出口。"
	if hp<=0:return "吊台撑不住了。"
	if lowering:return "吊台正在下降。" if drop<DOWN else "到站了，等门打开。"
	if docking:
		if ready_to_lower():return "对准了，按下放。"
		if feedback_left>0.:return feedback
		if absf(order-table.x)<=WINDOW:return "等吊台停稳。"
		return "点按前进，把白线移进黄线。" if order<table.x else "点按后退，把白线移进黄线。"
	if in_flight:
		var dir:=escape()
		if dir==0:return "留在这里，等火箭弹飞过去。"
		if targets.size()==1 and absf(order)<.1:return "火箭弹来了！前进或后退躲开。"
		return "快往前开！" if dir>0 else "快往后退！"
	if clock-hit_at<.84:return "吊台中弹了！"
	if volley==SIGHTS.size()-1:return "快到出口了，准备对齐黄线。"
	return "看准红框，前后移动躲开火箭弹。"


func _view(dt:float)->void:
	if not camera or not camera.is_inside_tree():return
	var ratio:=camera.get_viewport().get_visible_rect().size.aspect()
	var narrow:=clampf((1.38-ratio)/.86,0.,1.)
	var blend:=smoothstep(APPROACH-2.16,APPROACH+.56,clock)
	var close:=smoothstep(.12,RELEASE,drop)
	var lag:=1.-exp(-dt*6.9)
	if _was_wide<0. or absf(_was_wide-ratio)>.001:lag=1.
	_was_wide=ratio
	var aim:=line_x+lerpf(2.57,1.96,narrow)+clampf(cart-line_x,-STEP,STEP)*(.15+.46*narrow)
	aim=lerpf(aim,lerpf(cart,table.x,.52),blend)
	_camera_x=lerpf(_camera_x,aim,lag)
	var pitch:=.095+blend*.051+.113*close
	var yaw:=.128-.202*blend-.527*close-.58*narrow*(1.-blend)
	if not reduced:
		yaw+=.073*sin(.359*clock)*(1.-blend)
		pitch+=.056*sin(PI*line_x/stop())
	_bearing=lerpf(_bearing,yaw,lag)
	_incline=lerpf(_incline,pitch,lag)
	# On near-square screens the controls and the scale occupy two rows.
	# Lower the aim so both edges of the physical guide stay visible.
	var tablet:=smoothstep(.55,.85,ratio)*(1.-smoothstep(1.,1.26,ratio))
	var tilt_down:=(1.08+(1.06+.62*tablet)*(1.-close))*blend+lift*.56
	var subject:=Vector3(_camera_x,Track.rail(line_x)-4.81-tilt_down,-1.37*close)
	var span:=maxf(.32,minf(1.,ratio/(1.02-.15*blend)))
	var fov:=45.+14.*narrow
	var height:=(13.69+.53*narrow-.77*blend+.69*close)/span
	var dist:=height/(tan(deg_to_rad(fov)*.5)*2.)
	var eye:=subject+Vector3(sin(_bearing)*cos(_incline),sin(_incline),cos(_bearing)*cos(_incline))*dist
	var age:=clock-hit_at
	if not reduced and age<.46:
		subject+=Vector3(sin(77.*age),cos(58.*age),.0)*.26*(1.-smoothstep(.0,.46,age))
	camera.fov=fov
	camera.look_at_from_position(eye,subject,Vector3.UP)
	works.animate(self)
	room.animate(self)
	fire.animate(self)


func paint(ui,b:Rect2)->void:
	Indicators.paint(self,ui,b)
