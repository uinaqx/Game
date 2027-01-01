## Distances and offsets here use the exact harbour spline rendered by the boat.
## Phase 0 leaves the pier. Phases 1 and 2 are hand steered. In 3 and 4
## the pilot follows the fairway while the player operates the bow station.
extends Node3D
const Harbor=preload("res://crossing/skiff_harbor.gd")
const Cannon=preload("res://crossing/deck_fire.gd")
const Dial=preload("res://crossing/skiff_hud.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const BEGIN:=[0.,287.,471.,646.,829.]
const END:=1121.6
const GAPS:=[
	[327.,-3.7,4.98],[362.,3.7,4.72],[394.,.61,4.24],[425.,-4.,4.42],[454.,2.3,4.52],
	[502.,-3.5,4.54],[532.,2.9,4.21],[561.,-3.6,4.27],[589.,3.91,4.46],[613.,.03,4.11],[637.,-2.9,4.4]]
const SIDES:=10.09
const HULL_RADIUS:=1.58
const WIDTH:=SIDES-HULL_RADIUS
signal cue(name:String,volume:float,pitch:float)
var difficulty:=1
var streaming:=false
var reduced:=false
var taught:Dictionary={}
var stage:=0
var total:=5
var mistakes:=0
var score:=0
var done:=false
var failed:=false
var started:=true
var view:Harbor
var cannon:=Cannon.new()
var clock:=.0
var racing:=.0
var course:=.0
var x:=.0
var velocity:=.0
var speed:=.0
var throttle:=.0
var fallen:=.0
var rise:=.0
var airtime:=.0
var hp:=100.
var max_hp:=100.
var damage_flash:=.0
var steer:=Vector2.ZERO
var next:=0
var leave_at:=-1.
var fade:=.0
var teach_id:=""
var teach_time:=.0
var zoom:=.0
var _cam:Camera3D
var _axis:=Vector2.ZERO
var _look:=Vector2.ZERO
var _firing:=false
var _aim:=false
var _motor_at:=.0
var _bump_at:=-3.
var _wall_at:=-2.
var _approach:=.0
var _watermark:=.0
var _hit_gate:=-1
var _initial:=true
var _tutor:=false
var _initial_speed:=.0

func setup(camera:Camera3D,_side:int,start_stage:int=0,quality:int=1)->void:
	stage=clampi(start_stage,0,4)
	max_hp=float([158.,120.,96.][difficulty])
	hp=max_hp
	course=BEGIN[stage]
	speed=.0 if stage==0 else (9.85 if stage<3 else 10.72)
	next=0
	while next<GAPS.size() and GAPS[next][0]<course:next+=1
	_cam=camera
	if stage>=3:x=downriver()
	cannon.lock_camera(self)
	cannon.install(self)
	if not _cam:return
	view=Harbor.new()
	add_child(view)
	view.begin(self,_cam,clampi(quality,0,3))
	if not streaming:
		while not build_step():pass

func build_step()->bool:
	if not view or view.ready_to_run:return true
	if not view.build_step(self):return false
	streaming=false
	view.update(self,.0)
	return true

func refresh_detail(q:int)->void:
	q=clampi(q,0,3)
	if not view or view._quality==q or streaming:return
	# Preserve the wake, helm roll and chase camera throughout a paused
	# quality change. Only render resources depend on the new tier.
	var prior:=view
	view=Harbor.new()
	add_child(view)
	view._channel=prior._channel
	view._time=prior._time
	view._attitude=prior._attitude
	view._smooth=prior._smooth
	view._focus=prior._focus
	view._ratio=prior._ratio
	prior.free()
	view.begin(self,_cam,q)
	while not build_step():pass

func gunning()->bool:
	return stage>=3 and not done and not failed and course<END-11.

func downriver()->float:
	return 1.65*sin(course*.0402)+.49*sin(course*.0627)

func control(axis:Vector2,look:Vector2,trigger:bool,aim:bool,guide:bool=false)->void:
	_axis=axis.limit_length(1.)
	_look+=look
	_firing=trigger
	_aim=aim
	_tutor=guide

func _once(id:String)->void:
	if taught.has(id):return
	taught[id]=true
	teach_id=id
	teach_time=5.1 if id=="deck" else 4.45

func input(cmd:String)->void:
	if done or failed:return
	if cmd=="hint":
		teach_id="deck" if stage>=3 else "helm"
		teach_time=4.8
	if not gunning():return
	if cmd=="swap":cannon.swap(self)
	elif cmd in ["attack","ok"]:cannon.tap=true

func damage(size:float)->void:
	if done or failed or Arsenal.god_mode:return
	hp=maxf(.0,hp-size)
	damage_flash=.5
	if hp<=0.:
		failed=true
		fallen=.66
		cue.emit("blast",.92,.78)

func _change(id:int)->void:
	stage=id
	if id==1:_once("helm")
	if id==3:
		velocity=.0
		_axis=Vector2.ZERO
		_look=Vector2.ZERO
		_firing=false
		_aim=false
		_once("deck")
		cue.emit("alarm",.76,.854)
		cue.emit("gear",.75,.94)
		cannon.lock_camera(self)
	if id==4:cue.emit("radio",.35,.86)

func _cruise(dt:float)->void:
	speed=move_toward(speed,10.77,dt*3.82)
	velocity=move_toward(velocity,_axis.x*5.72,dt*18.)
	course+=speed*dt
	x=clampf(x+velocity*dt,-6.71,6.71)
	if course>=56. and leave_at<0.:leave_at=clock
	if leave_at>=0.:
		fade=smoothstep(.0,.47,clock-leave_at)
		if clock-leave_at>=.51:
			course=BEGIN[1]
			x=.0;velocity=.0
			_change(1)
			if view:view._ratio=0.

func corridor(i:int)->Vector2:
	var gap:Array=GAPS[i]
	var room:float=gap[2]-HULL_RADIUS+float([.49,.0,-.21][difficulty])
	return Vector2(gap[1]-room,gap[1]+room)

func _helm(dt:float)->void:
	if fade>0.:fade=move_toward(fade,0.,dt*1.97)
	var rate:=float([10.4,12.2,13.8][difficulty])
	var target:float=rate*(1.-.55*maxf(0.,_axis.y)-.239*minf(0.,_axis.y))
	throttle=move_toward(throttle,maxf(0.,-_axis.y),dt*2.4)
	speed=move_toward(speed,target,dt*(12. if speed>target else 8.))
	# Heading integrates a continuous held axis. On release water resistance
	# bleeds off lateral speed instead of moving to a quantized lane.
	var desired:=_axis.x*lerpf(6.06,9.44,clampf(speed/10.,.0,1.))
	velocity=move_toward(velocity,desired,dt*(33. if absf(desired)>.08 else 39.))
	var lateral:=x+velocity*dt
	if absf(lateral)>WIDTH:
		if absf(velocity)>3.4 and clock-_wall_at>1.1:
			_wall_at=clock
			cue.emit("splash",.72,.81)
			speed*=.72
			fallen=.31
		lateral=signf(lateral)*WIDTH
		velocity=.0
	var travel:=speed*dt
	if next<GAPS.size():
		var gap:float=GAPS[next][0]-course
		var safe:=corridor(next)
		if gap-travel<=4.91:
			if gap>=4.909 and (lateral<safe.x or lateral>safe.y):
				travel=maxf(.0,gap-4.91)
				speed=.0
				if _hit_gate!=next:
					_hit_gate=next
					mistakes+=1
					fallen=.41
					damage(float([9.,18.,24.][difficulty]))
					cue.emit("hardplate",1.,.74)
					cue.emit("splash",.9,.84)
			elif gap>=-4.2:
				# Hold the hull against the fender until the stern clears.
				var clipped:=clampf(lateral,safe.x,safe.y)
				if clipped!=lateral:velocity=.0
				lateral=clipped
		if gap-travel< -4.2:next+=1
	x=lateral
	course+=travel
	if stage==1 and course>=BEGIN[2]:_change(2)
	if stage==2 and course>=BEGIN[3]:_change(3)

func _automatic(dt:float)->void:
	var goal:=downriver()*(1.-smoothstep(END-39.,END,course))
	var last:=x
	x=lerpf(x,goal,1.-exp(-dt*2.71))
	velocity=(x-last)/dt
	var target:=10.92 if stage==3 else 11.7
	speed=move_toward(speed,minf(target,maxf(2.35,(END-course)*.84)),dt*10.2)
	course=minf(END,course+dt*speed)
	if stage==3 and course>=BEGIN[4]:_change(4)
	if course>=END-.0001:
		done=true
		speed=.0;velocity=.0
		cue.emit("horn",.59,.82)

func tick(dt:float)->void:
	if done or failed:return
	dt=clampf(dt,.0,.1)
	if _initial:
		_initial=false
		if gunning():
			cannon.lock_camera(self)
			_once("deck")
		elif stage>0:_once("helm")
	if _tutor:
		_axis=Vector2.ZERO
		if stage in [1,2] and next<GAPS.size():
			var desired:float=GAPS[next][1]
			_axis.x=clampf((desired-x-velocity*.117)*.72,-1.,1.)
			if absf(desired-x)>3.4:_axis.y=.31
		elif gunning():
			_look=Vector2.ZERO
			_firing=cannon.assist(self)
	clock+=dt
	racing+=dt
	teach_time=maxf(0.,teach_time-dt)
	damage_flash=maxf(0.,damage_flash-dt)
	fallen=maxf(.0,fallen-dt)
	if _motor_at<=clock:
		_motor_at=clock+4.86
		cue.emit("motor",.43 if stage>0 else .83,.87+.019*speed)
	var n:=maxi(1,ceili(dt*90.))
	if dt>0.:
		for i in n:
			var sub:=dt/n
			if stage==0:_cruise(sub)
			elif stage<3:_helm(sub)
			else:_automatic(sub)
			if failed or done:break
	if gunning():
		zoom=lerpf(zoom,float(_aim),1.-exp(-dt*11.1))
		cannon.drive(self,dt,_look,_firing)
	elif stage>=3:cannon.dock(self,dt)
	_look=Vector2.ZERO
	if view:view.update(self,dt)

func instruction()->String:
	return "机枪压制，火箭弹打装甲。" if stage>=3 else "按住方向转舵，松开回正。"
func paint(ui,area:Rect2)->void:
	Dial.paint(self,ui,area)

func seek_gallery(point:float)->void:
	course=point
	x=.0
	speed=11.
	stage=0
	for i in 5:
		if point>=BEGIN[i]:stage=i
	if stage>=3:x=downriver()
	view._ratio=0.
	cannon.lock_camera(self)
	cannon.drive(self,.0,Vector2.ZERO,false)
	view.update(self,.0)
