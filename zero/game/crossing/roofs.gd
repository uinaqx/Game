## A single uninterrupted foot chase over the north freight terminal. Coordinates
## are never quantized or attracted to a destination, even after takeoff.
extends Node3D

const Route=preload("res://crossing/roofs_path.gd")
const Motor=preload("res://crossing/roofs_motion.gd")
const Guide=preload("res://crossing/roofs_guide.gd")
const City=preload("res://crossing/roofs_city.gd")
const Gait=preload("res://cast/op_gait.gd")
const Rig=preload("res://cast/operator.gd")
const HUD=preload("res://crossing/roofs_hud.gd")
const Race=preload("res://crossing/roofs_race.gd")
const STEP:=1./120.

signal cue(name:String,volume:float,pitch:float)
var streaming:=false
var done:=false
var stage:=0
var total:=1
var score:=0
var reduced:=false
var elapsed:=0.
var clock:=0.
var started:=false
var progress:=0.
var checkpoint:int:
	get:return player.checkpoint if player else 0
var runner_pos:Vector3:
	get:return player.pos if player else Vector3.ZERO
var velocity:Vector3:
	get:return player.velocity if player else Vector3.ZERO
var grounded:bool:
	get:return player.grounded if player else false
var mistakes:int:
	get:return player.mistakes if player else 0
var route:Route
var player:Motor
var captain:Motor
var cam:Camera3D
var scene:City
var hero:Rig
var target:Rig
var race:Race
var quality:=1
var yaw:=.0
var pitch:=.0
var hint_time:=0.
var notice:=""
var notice_time:=0.
var _coach:Guide
var _lead:Guide
var _hud:=HUD.new()
var _move:=Vector2.ZERO
var _look:=Vector2.ZERO
var _held:=false
var _run:=false
var _assist:=false
var _boost:=0.
var _residual:=.0
var _next_sound:=0
var _cam_height:=0.
var _cam_slew:=0.
var _cam_pan:=0.
var _cam_rise:=0.
var _door:=.0
var _captain_out:=.0
var _cam_kick:=0.
var _cam_fov:=0.
var _cam_arm:=0.
var _ratio:=0.
var _old_lens:=.0
var _old_clip:=Vector2.ZERO
var _old_pose:=Transform3D.IDENTITY
var _old_projection:=Camera3D.PROJECTION_PERSPECTIVE
var _camera_mode:=Camera3D.KEEP_HEIGHT
var _idle_turn:=PI
var _guard_waiting:=false
var _foley_wait:=0.
var _coaching:=false

func setup(camera:Camera3D,_side:int,_start_stage:int=0,detail:int=1)->void:
	cam=camera
	quality=clampi(detail,0,3)
	route=Route.new()
	player=Motor.new(route)
	_coach=Guide.new(route)
	_place_guard(0)
	if not cam:return
	_old_lens=cam.fov
	_old_clip=Vector2(cam.near,cam.far)
	_old_pose=cam.global_transform
	_old_projection=cam.projection
	_camera_mode=cam.keep_aspect
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.near=.065
	cam.far=410.
	scene=City.new()
	add_child(scene)
	if streaming:
		scene.begin(cam,route,quality)
		return
	scene.setup(cam,route,quality)
	_cast_roof()

func build_step()->bool:
	if not streaming:return true
	if not scene.build_step():return false
	streaming=false
	_cast_roof()
	return true

func _cast_roof()->void:
	hero=Rig.new()
	add_child(hero)
	target=Rig.new()
	add_child(target)
	_dress()

func _dress()->void:
	hero.setup("hero",quality)
	hero.weapon("knife")
	target.setup("chief",quality if not race else maxi(0,quality-1))
	target.weapon("pistol")
	scene.reflect_actor(hero)
	scene.reflect_actor(target)
	scene.label_exit(not race)
	_update_view(0.,true)

func time_trial(prior:Dictionary,echo_on:bool)->void:
	race=Race.new()
	race.setup(self if cam else null,prior,echo_on)
	_place_guard(player.checkpoint)
	if hero:_dress()

func refresh_detail(q:int)->void:
	if q==quality or not cam:return
	quality=clampi(q,0,3)
	scene.free()
	scene=City.new()
	add_child(scene)
	scene.setup(cam,route,quality)
	_dress()

func _place_guard(id:int)->void:
	_lead=Guide.new(route)
	_lead.pace=7.46
	_lead.fast=true
	captain=Motor.new(route,0 if not race and id==0 else Route.next(id,true))
	if not race:
		# Start in sight of the pursuer, with enough deck to accelerate.
		if id==0:
			captain.pos=Vector3(1.46,0.,-6.24)
		elif id==Route.LAST:
			captain.pos.z=-297.7
	else:
		captain.won=id==Route.LAST
	_captain_out=2. if captain.won else 0.
	_idle_turn=PI
	_guard_waiting=true
	_door=0.

## Checkpoint identifiers name actual physical decks. The two optional beams
## (25 and 26) merge into 7 and 20, so ID order does not express progress.
func resume_at(id:int,seconds:float=0.,falls:int=0)->void:
	if not route or id<0 or id>=route.pieces.size():return
	elapsed=maxf(.0,seconds) if is_finite(seconds) else .0
	clock=elapsed
	route.update(clock)
	player=Motor.new(route,id)
	player.mistakes=maxi(0,falls)
	player.best=maxf(0.,-route.pieces[id].center.z)
	_coach=Guide.new(route)
	_place_guard(id)
	started=false
	done=false
	progress=clampf(-player.pos.z/-Route.FINISH.z,.0,.999)
	score=0
	yaw=.0
	pitch=.0
	hint_time=.0
	_boost=.0
	_residual=.0
	_cam_kick=.0
	_assist=false
	_coaching=false
	steer(Vector2.ZERO,Vector2.ZERO,false,false)
	_note("已回到上一个落点",1.07)
	_update_view(0.,true)

func _exit_tree()->void:
	if not is_instance_valid(cam) or _old_lens<=.0:return
	cam.keep_aspect=_camera_mode
	cam.projection=_old_projection
	cam.fov=_old_lens
	cam.near=_old_clip.x
	cam.far=_old_clip.y
	cam.global_transform=_old_pose

func steer(move:Vector2,look:Vector2,held_jump:bool,held_run:bool)->void:
	_move=move.limit_length()
	_look=look.limit_length(2.25)
	_held=held_jump
	_run=held_run

func input(cmd:String)->void:
	if done:return
	match cmd:
		"ok","jump":
			if player.lock<=0.:
				started=true
				player.jump()
		"run":_boost=.13
		"sprint","dash":_boost=.48
		"center","recenter":yaw=0.;pitch=0.
		"hint":hint_time=6.
		"coach":demo_tick(STEP)

func pilot()->String:
	# The caller invokes demo_tick every frame in demonstration mode.
	return ""

func demo_tick(_dt:float)->void:
	_assist=true

func _note(s:String,life:float)->void:
	notice=s
	notice_time=life

func _play(body:Motor,avatar:Rig,is_guard:bool,dt:float)->void:
	if not avatar:return
	avatar.visible=not (body.failed or (is_guard and _captain_out>.823))
	avatar.position=body.pos
	avatar.rotation.y=body.face
	if not avatar.visible:return
	var moving:=Vector2(body.velocity.x,body.velocity.z).length()
	var amount:=clampf((moving-.18)/4.9,.0,1.)
	var pose:="idle"
	var phase:=fposmod(clock*.32+(.31 if is_guard else 0.),1.)
	var weight:=1.
	if not body.grounded:
		if body.velocity.y>-.88:
			pose="jump"
			phase=clampf(body.air/.456,.0,1.)
		else:
			pose="fall"
			phase=clampf((-body.velocity.y-.88)/6.66,0.,1.)
	elif body.landed>.0 and moving<2.67:
		pose="land"
		phase=1.-body.landed/.166
	elif moving>.19:
		pose="run"
		phase=body.stride
		weight=maxf(.19,amount)
	elif is_guard:
		pose="hesitate"
		phase=.47 if race else .46+.06*sin(clock*3.14)
	if is_guard:
		var turn:float=PI if (not started or _guard_waiting) and body.grounded else .0
		if not race and turn!=0.:
			turn=atan2(body.pos.x-player.pos.x,body.pos.z-player.pos.z)-body.face
		_idle_turn=lerp_angle(_idle_turn,turn,1.-exp(-dt*10.7))
		avatar.rotation.y=body.face+_idle_turn
	else:
		avatar.head_turn=Vector3(-.046 if pose=="run" else -.032,.0,.0)
	if is_guard and body.won:
		# Turn right down the corridor. Once behind the close wall the
		# captain is no longer needed for the shot.
		var turn:=smoothstep(.37,.94,_captain_out) if race else smoothstep(.31,.74,_captain_out)
		avatar.position.x+=2.27*turn
		avatar.position.z-=clampf(_captain_out/(.79 if race else .57),0.,1.)*3.67
		avatar.rotation.y=-turn*1.49
		pose="run"
		phase=fposmod(body.stride+_captain_out*Gait.cadence(Vector2.UP*4.91),1.)
	# Keep the planted foot in world space as the runner corners. Fast
	# landings carry the stride through a small, damped torso compression.
	var local_v:=body.velocity.rotated(Vector3.UP,-avatar.rotation.y)
	var speed:=Vector2(local_v.x,local_v.z) if moving>.19 else Vector2.ZERO
	if body.won and is_guard:speed=Vector2.UP*4.91
	var absorb:=sin(PI*body.landed/.166) if pose=="run" else .0
	var platform:=body.support.center if body.support and body.support.type==Route.HOIST else Vector3.ZERO
	avatar.locomotion(speed,phase if pose=="run" else body.stride,absorb,platform)
	avatar.chest_turn.x=-.108*absorb
	if dt>0.:avatar.blend_step(dt)
	avatar.pose(pose,phase,weight)

func _tank_limit(a:Vector3,b:Vector3,c:Route.Surface)->float:
	# Match the round movement collider, including when the player hugs
	# the tank at 45 degrees inside the enclosing square.
	var x:=Vector2(a.x-c.center.x,a.z-c.center.z)
	var d:=Vector2(b.x-a.x,b.z-a.z)
	var r:=c.width*.5+.116
	var norm2:=d.length_squared()
	var len:=a.distance_to(b)
	var lo:=.0
	var hi:=1.
	if norm2<.000001:
		if x.length_squared()>r*r:return len
	else:
		var axial:=x.dot(d)
		var sq:=axial*axial-norm2*(x.length_squared()-r*r)
		if sq<.0:return len
		var span:=sqrt(sq)
		lo=maxf(0.,(-axial-span)/norm2)
		hi=minf(1.,(-axial+span)/norm2)
	if absf(b.y-a.y)>.00001:
		var start:=(c.bottom-.11-a.y)/(b.y-a.y)
		var finish:=(c.top+.11-a.y)/(b.y-a.y)
		lo=maxf(lo,minf(start,finish))
		hi=minf(hi,maxf(start,finish))
	return maxf(.62,len*lo-.068) if lo<=hi else len

func _limit_camera(anchor:Vector3,to:Vector3)->float:
	var len:=anchor.distance_to(to)
	# Shorten the camera boom in front of any solid intersecting the sight
	# line. Ignore only the deck underfoot; all elevated props stay solid.
	for solid:Route.Surface in route.bodies:
		if solid.rear<minf(anchor.z,to.z)-.16 or solid.front>maxf(anchor.z,to.z)+.16:continue
		if solid.top<minf(anchor.y,to.y)-.14 or solid.bottom>maxf(anchor.y,to.y)+.14:continue
		if solid.x1<minf(anchor.x,to.x)-.16 or solid.x0>maxf(anchor.x,to.x)+.16:continue
		if solid.round_shape:
			len=minf(len,_tank_limit(anchor,to,solid))
			continue
		var box:=AABB(Vector3(solid.x0,solid.bottom,solid.front),Vector3(solid.width,solid.top-solid.bottom,solid.depth)).grow(.125)
		var contact=box.intersects_segment(anchor,to)
		if contact is Vector3:len=minf(len,maxf(.62,anchor.distance_to(contact)-.087))
	return len

func _boom(angle:float)->Vector3:
	return Vector3(0.,sin(angle),cos(angle)).rotated(Vector3.UP,yaw)

func _camera(dt:float,snap:bool)->void:
	var rect:=cam.get_viewport().get_visible_rect().size
	if rect.y<=1.:return
	var ratio:=rect.aspect()
	if absf(_ratio-ratio)>.15:snap=true
	_ratio=ratio
	var narrow:=1.-smoothstep(.62,1.32,ratio)
	var run:=smoothstep(4.6,7.95,Vector2(player.velocity.x,player.velocity.z).length())
	var approach:=smoothstep(291.,303.,-player.pos.z)
	var fixed_pitch:=.539+narrow*.131+pitch-.098*approach
	var d:=5.72+narrow*.68

	var right:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var fov:=57.1+narrow*20.+(0. if reduced else 3.1*run)
	var base:=runner_pos.y
	if not grounded:
		var deck_y:=route.pieces[player.last_floor].top
		base=lerpf(deck_y,clampf(base,deck_y-2.,deck_y+2.),.61)
	var follow:=1. if snap else 1.-exp(-dt*14.44)
	_cam_height=lerpf(_cam_height,base,follow)
	_cam_fov=lerpf(_cam_fov,fov,1. if snap else 1.-exp(-dt*5.))
	var lateral:=_move.x if not _coaching else 0.
	_cam_slew=lerpf(_cam_slew,lateral,1. if snap else 1.-exp(-dt*6.))
	var look_up:=Vector3(player.pos.x,_cam_height+1.01,player.pos.z)
	# In portrait framing the lens can pan toward a wide jump. It never
	# rotates the player's input axes or changes the trajectory.
	var p:=route.pieces[route.next_goal(player.last_floor,player.pos)]
	var screen_offset:=right.dot(p.center-player.pos)
	var shift:=clampf(screen_offset*.135,-.99,.99)*narrow
	_cam_pan=lerpf(_cam_pan,shift,1. if snap else 1.-exp(-dt*4.5))
	var offset:=right*(.456*(1.-narrow*.62)+.174*_cam_slew+_cam_pan)
	var jitter:=.0
	if not reduced:
		# Follow only a small part of the actual vertical excursion. An
		# independent sine here can work against the recorded motion.
		var hip:Transform3D=hero.bones.hip if hero else Transform3D.IDENTITY
		jitter=(clampf((hip.origin.y-.931)*.24,-.009,.009)*run if grounded else .0)-.083*_cam_kick
	var anchor:=look_up+offset+Vector3.UP*jitter
	# Near equipment, lift the boom before shortening it. A narrow gap
	# between a tank and the operator should not bury the view in a wall.
	var aim_angle:=fixed_pitch
	var length:=_limit_camera(look_up,anchor+_boom(aim_angle)*d)
	if length<3.72:
		for trial:float in [.86,1.04,1.28,1.46,1.535]:
			if trial<=fixed_pitch:continue
			var len:=_limit_camera(look_up,look_up+_boom(trial)*d)
			if len>length:
				length=len
				aim_angle=trial
			if length>4.53:break
	var needs:=aim_angle-fixed_pitch
	_cam_rise=needs if snap or _cam_rise<needs else lerpf(_cam_rise,needs,1.-exp(-dt*5.2))
	aim_angle=minf(1.535,fixed_pitch+_cam_rise)
	if _cam_rise>.001:
		anchor=look_up
		length=_limit_camera(anchor,anchor+_boom(aim_angle)*d)
	_cam_arm=length if snap or length<_cam_arm else lerpf(_cam_arm,length,1.-exp(-dt*9.5))
	var cam_at:=look_up.lerp(anchor+_boom(aim_angle)*d,clampf(_cam_arm/d,0.,1.))
	var tilt:=aim_angle-.146*clampf(_cam_arm/d,.25,1.)
	var dir:=Vector3(0.,-sin(tilt),-cos(tilt)).rotated(Vector3.UP,yaw)
	cam.fov=_cam_fov
	cam.look_at_from_position(cam_at,cam_at+dir,Vector3.UP)
	if not reduced:cam.rotate_object_local(Vector3.BACK,-.008*_cam_slew)

func _update_view(dt:float,snap:bool=false)->void:
	if not cam:return
	_play(player,hero,false,dt)
	_play(captain,target,true,dt)
	if race:race.paint(elapsed,runner_pos,dt)
	_camera(dt,snap)
	scene.entry(_door)
	scene.indicate(forecast() if hint_time>0. else {})
	scene.update(clock,runner_pos,target.position if target.visible else Vector3(0.,-40.,0.),player.last_floor,reduced)

func _step()->void:
	# The initial phase of the hoists is identical on every timed run,
	# regardless of how long a player looks around before stepping off.
	if not race or started or _coaching or _held or _move.length_squared()>.001:clock+=STEP
	route.update(clock)
	if _coaching:
		started=true
		_coach.drive(player,STEP)
		yaw=lerp_angle(yaw,0.,STEP*5.4)
	else:
		yaw=wrapf(yaw-_look.x*STEP*2.77,-PI,PI)
		pitch=clampf(pitch+_look.y*STEP*1.142,-.423,.418)
		if _move.length_squared()>.001 or _held:started=true
		player.steer(_move.rotated(-yaw),_held,_run or _boost>0.)
	if started:elapsed+=STEP
	_boost=maxf(.0,_boost-STEP)
	_foley_wait=maxf(0.,_foley_wait-STEP)
	var was_falling:=player.failed
	var was_point:=player.checkpoint
	var trophy:=player.shortcuts
	player.advance(STEP)
	if started and race:race.step(player,elapsed)
	if player.failed and not was_falling:
		cue.emit("splash",.63,.79)
	elif was_falling and not player.failed:
		yaw=0.
		pitch=0.
		cue.emit("gear",.55,.96)
		if not race:_place_guard(player.checkpoint)
		_note("已回到上一个落点",1.07)
		_update_view(0.,true)
	if player.launched:
		cue.emit("dodge",.35,1.18 if _next_sound%2 else 1.07)
		_foley_wait=.12
	if player.impact>3.9:
		if scene:scene.step(player.pos,clock)
		_cam_kick=clampf((player.impact-3.9)/4.4,.12,1.)
		cue.emit("wet",.73,.76)
		_foley_wait=.109
	elif player.footstep and _foley_wait<=.0:
		if scene:scene.step(player.pos,clock)
		var metal:=player.support and player.support.type in [Route.TRUSS,Route.HOIST]
		_next_sound+=1
		cue.emit("gear" if metal else ("wet" if _next_sound%2 else "wet_b"),.37+float(_next_sound%3)*.038,.984+.023*(_next_sound%4))
		_foley_wait=.095
	_cam_kick=maxf(.0,_cam_kick-STEP*6.6)
	if player.checkpoint!=was_point:
		if player.shortcuts!=trophy:
			cue.emit("tick",.78,1.176)
			_note("切入检修梁",1.31)
		elif Route.sector(was_point)!=Route.sector(player.checkpoint):
			cue.emit("tick",.67,1.06)
	progress=clampf(maxf(progress,-player.pos.z/(-Route.FINISH.z)),.0,.999)
	if not captain.won:
		var lead:=player.pos.z-captain.pos.z
		if not race:_pursuit(lead)
		elif captain.grounded and (not started or lead>23.56) and captain.pos.z-route.pieces[captain.last_floor].front>2.6:
			_guard_waiting=true
		elif started and lead<16.72:_guard_waiting=false
		if not race and captain.last_floor==Route.LAST and not _guard_waiting:
			# His route continues through the open door. No braking at
			# the player's finish trigger.
			captain.steer(Vector2(-captain.pos.x*.68,-1.),false,true)
		else:
			_lead.drive(captain,STEP,_guard_waiting)
		captain.advance(STEP)
	if not race and captain.impact>3.9:
		if scene:scene.step(captain.pos,clock,true)
		cue.emit("wet_b",.23,.91)
	if captain.won:_captain_out+=STEP
	var enter:=captain.pos.z< -299. and _captain_out<.78
	if player.pos.z < -300.:enter=true
	var old:=_door
	_door=move_toward(_door,1. if enter else 0.,STEP*2.54)
	if old==0. and enter:cue.emit("gear",.81,.713)
	if player.won:
		done=true
		progress=1.
		score=1+int(elapsed<84.)+int(elapsed<59. and mistakes==0)
		cue.emit("win",.58,.91)
		if race:_note("抵达值勤室",1.3)
		else:notice_time=0.

func _pursuit(lead:float)->void:
	# Leave jumps to the same steering and gravity as the player. Brake
	# only where there is room to stop and make a second running start.
	var deck:=route.pieces[captain.last_floor]
	var exit_deck:=deck.id==Route.LAST
	var room:=captain.pos.z-deck.front
	_lead.pace=lerpf(Motor.SPRINT,5.75,smoothstep(7.4,11.,lead)*smoothstep(1.6,3.,room))
	if not started or player.failed:
		_guard_waiting=true
	elif exit_deck:
		# Hold on the landing until the pursuer sees him reach the doors.
		_guard_waiting=player.pos.z> -290.35 and captain.pos.z< -296.
	elif lead<8.65:
		_guard_waiting=false
	elif captain.grounded and lead>11.6 and room>2.88:
		_guard_waiting=true

func tick(dt:float)->void:
	if dt<=0. or not route:return
	notice_time=maxf(.0,notice_time-dt)
	hint_time=maxf(.0,hint_time-dt)
	if not done:
		_coaching=_assist
		_assist=false
		_residual+=minf(dt,.25)
		while _residual>=STEP and not done:
			_residual-=STEP
			_step()
	_update_view(minf(dt,.15))

func instruction()->String:
	if done:return "前面就是北楼连廊。" if race else "孟川下了消防梯，追上去！"
	if player and player.failed:return "落空了，返回上一个落点。"
	if not started:return "沿黄箭头助跑，到边缘时按住跳跃。"
	var id:=player.last_floor
	if not race and id==Route.LAST:return "穿过前面的门，追下消防梯。"
	if hint_time>0.:
		if id in Route.MERGE:return "在最外侧加速起跳，空中可以修正方向。"
		if id in Route.SPURS:return "黄箭头更稳，青箭头的窄梁需要冲刺。"
		return "提前对准落点，冲刺后在黄线处按住跳跃。"
	if id==Route.LAST:return "穿过北楼连廊，去尽头的值勤室。"
	if id in Route.SPURS:return "黄线走常规道，青线冲刺抄近路。"
	if id in Route.MERGE:return "保持冲刺，长按跳跃跨过宽缝。"
	if route.pieces[Route.next(id)].type==Route.HOIST:return "吊板在移动，跳起后仍可调整方向。"
	if player and not grounded:return "空中控制方向，松开跳跃可缩短腾空。"
	if id<=2:return "冲刺能跳得更远，沿黄箭头越过屋顶。"
	if id>=21:return "追进前方的值勤室。" if race else "他往消防梯跑了！"
	return "对准下一处黄线，助跑后跳过去。"

func forecast()->Dictionary:
	# Ballistic estimate under the current stick position. No forces or
	# endpoints feed back into actual movement.
	if not started or done or player.failed:return {}
	var k:=route.next_goal(player.last_floor,player.pos)
	var deck:=route.pieces[k]
	var current:=route.pieces[player.last_floor]
	if grounded and player.pos.z-current.front>3.84 and hint_time<=0.:return {}
	var mark:=player.projection(STEP,clock,deck)
	if mark.is_empty():return {}
	mark.gap=current.front-deck.rear
	mark.edge=player.pos.z-current.front
	mark.crossed=mark.id==k and k!=player.last_floor
	return mark

func paint(ui,b:Rect2)->void:
	if player:_hud.paint(self,ui,b)
