## Guided induction. Reuses the campaign's fixed-step controls, stance,
## collision solver, four slots and bore traces. Targets can never hurt an
## actor or award a kill. The separate timed range keeps its own rules.
extends "res://combat/engagement.gd"
const Room=preload("res://combat/tutorial_plan.gd")
const Faces=preload("res://combat/range_targets.gd")
const Kit=preload("res://combat/loadout.gd")
const ScriptLines=preload("res://story/script18.gd")
const Readout=preload("res://ui/tutorial_hud.gd")
const INTRO:=["A001","A002","A003"]
const Drops=preload("res://combat/drops.gd")
# A few real sprint strides are sufficient. No route, heading or start pad.
const DIST:=.7
const STRAFE:=1.20
const HOLD:=Drops.HOLD

# Stage also hosts the timed gallery. This course never starts its clock.
var remaining:=0
var lesson:=0
var dirty:=false
var finished:=false
var distance:=.0
var left:=.0
var right:=.0
var switched:=false
var marked:=false
var pickup:=.0
var ready_time:=.0
var local_time:=.0
var exit_time:=.0
var swap_time:=.0
var gate_time:=.0
var guidance:=""
var help_age:=.0
var talk:=""
var talk_time:=.0
var _line:=-1
var _old_pos:=Vector3.ZERO
var _old_block:=-1
var returned_gun:="rifle"
var _wait_take:=false
var _wait_shot:=false
var red_plate:=-1
var _introduced:=false
var _old_switch:=0
var _last_marker:=0
var _starting:=false

static func map()->Dictionary:
	return Room.map()

static func _valid(value:Variant,maximum:float)->float:
	if not (value is float or value is int) or not is_finite(value):return .0
	return clampf(value,.0,maximum)

static func clean(data:Variant)->Dictionary:
	if not data is Dictionary:data={}
	var value:Variant=data.get("step",0)
	var step:=int(_valid(value,8.))
	if not (value is int or value is float) or value!=step:step=0
	# Credit distance already logged in older eight-metre exercises.
	var travelled:=_valid(data.get("distance",0.),DIST) if step==0 else DIST
	if step==0 and travelled>=DIST:step=1
	return {"step":step,"distance":travelled,"returned_gun":"smg" if step==8 and data.get("returned_gun","")=="smg" else "rifle",
		"left":STRAFE if step>3 else _valid(data.get("left",0.),STRAFE) if step==3 else .0,
		"right":STRAFE if step>3 else _valid(data.get("right",0.),STRAFE) if step==3 else .0,
		"switched":step>4 or (step==4 and data.get("switched",false) is bool and data.get("switched",false))}

func snapshot()->Dictionary:
	return {"step":lesson,"distance":distance,"left":left,"right":right,"switched":switched,"returned_gun":returned_gun}

func setup(_step:int,level:int,options:Dictionary,survey:Dictionary,seed_no:int=23)->void:
	super.setup(6,level,{},survey,seed_no)
	at_ease=true
	var data:=clean(options.get("tutorial",{}))
	lesson=data.step
	distance=data.distance
	left=data.left
	right=data.right
	switched=data.switched
	returned_gun=data.returned_gun
	_starting=lesson==0 and distance<.01
	_enter()
	dirty=false

func _spawn()->void:
	_barrel.targets=Faces.new()
	for box in layout.surfaces:
		space._add_box(box[0],box[1]-box[2]*.5,box[2])
	for pos:Vector3 in Room.PLATES:
		var plate:=_person(foes.size()+1,"plate",pos,1.,"")
		plate.merge({"kind":"plate","boss":false,"armor":0.,"in_cover":false,"entry":-1,
			"panel":Faces.panel(pos,0.),"moving":foes.size()==1,"chips":[],"fold":.0})
		foes.append(plate)
	total=foes.size()

func _enter()->void:
	finished=false
	reset_input()
	wall.release(self)
	_state=""
	_time_left=.0
	_time_full=.0
	_swap_cd=.0
	_trigger_cd=.0
	dodge_cd=.0
	_kick_clock=INF
	bloom=.0
	_freeze=.0
	player.pos=Room.RESET[lesson]
	player.yaw=.0
	player.pitch=.0
	player.vel=Vector3.ZERO
	player.stride=Vector2.ZERO
	player.action="carry"
	player.cover_weight=.0
	player.invulnerable=.0
	if lesson==8:
		var first:=returned_gun=="rifle"
		Kit.restore(self,Kit.fresh("shotgun" if first else "rifle","smg" if first else "shotgun","shotgun"))
	else:
		Kit.restore(self,Kit.fresh("rifle","smg","smg" if lesson==4 and switched else ""))
	_old_pos=player.pos
	_old_block=-1
	_old_switch=stats.switch
	_last_marker=int(left>=STRAFE)+2*int(right>=STRAFE)
	ready_time=.0
	local_time=.0
	marked=false
	pickup=.0
	swap_time=.0
	exit_time=.0
	gate_time=1. if lesson==8 else .0
	_wait_shot=false
	red_plate=-1
	_introduced=false
	_wait_take=false
	guidance=""
	help_age=.0
	talk=""
	talk_time=.0
	_line=-1
	for i in 2:
		var plate:=foes[i]
		plate.hit=.0
		plate.hp=float(lesson==i+5)
		plate.fold=1. if lesson!=i+5 else .0
		plate.panel=Faces.panel(plate.pos,-1.49*plate.fold)
		plate.chips.clear()
	if lesson==3 or lesson==4:brace()
	if _starting:
		_line=0
		_speak(INTRO[0])
	_sights()

func retry()->void:
	_starting=false
	_enter()
	dirty=true

func _speak(id:String)->void:
	talk=id
	talk_time=ScriptLines.duration(id)

func _next()->void:
	lesson+=1
	dirty=true
	_starting=false
	ready_time=.0
	local_time=.0
	_last_marker=0
	guidance=""
	help_age=.0
	_old_switch=stats.switch
	_wait_shot=bool(_held.get("attack",false)) or _has_press("attack")
	_wait_take=bool(_held.get("take",false))
	if lesson==4:switched=player.hand=="smg"
	if lesson==8:
		_line=-1
		_speak("A004")
		cue.emit("gate_rise",.67,1.03)
	else:cue.emit("scan_ok",.38,1.+lesson*.021)
	if lesson==5 or lesson==6:
		foes[lesson-5].hp=1.
		cue.emit("gear",.73,1.05)

func _hint(message:String)->void:
	guidance=message
	help_age=2.1

func press(action:String)->void:
	if exit_time>0. or action in ["special","heavy","ultimate"]:return
	if action=="cover" and lesson<2:return
	super.press(action)

func _collide()->void:
	pass

func _timers(dt:float)->void:
	super._timers(dt)
	if not _held.get("attack",false) and not _has_press("attack"):_wait_shot=false
	if not _held.get("take",false):
		_wait_take=false
		pickup=.0

func _sights()->void:
	super._sights()
	# The same reflex cue will be used at the vault. It carries no
	# accuracy bonus and is never a prerequisite to hit a practice plate.
	if lesson in [5,6] and aiming and aim_id==lesson-5 and not aim_blocked and foes[aim_id].hp>.0:
		if red_plate!=lesson:
			red_plate=lesson
			cue.emit("red",.76,1.)
	# Merely facing a closed practice door is not a blocked shot.
	if not aiming and shot_age>.2:aim_blocked=false

func _drive(dt:float)->void:
	super._drive(dt)
	# Same threshold as the roller mesh. A learner can walk all the way
	# round the barriers, but not through the leaf while it is down.
	if gate_time<.92 and player.pos.z< -36.82:
		player.pos.z=-36.82
		player.vel.z=maxf(.0,player.vel.z)

func _roll()->void:
	# This fires only when the normal dodge controller accepts a press.
	# Honour sprint-to-slide in one continuous input, in any direction.
	super._roll()
	if lesson==0 and distance>.0 and _held.get("run",false) and movement.length_squared()>.01:
		distance=DIST
		# One continuous gesture earns both steps and one confirmation tone.
		lesson=1
	if lesson==1:_next()

func at_box(which:int)->bool:
	return wall.block==which and wall.normal==Vector3.BACK

func at_mat()->bool:
	var d:=Room.MAT-Vector3(player.pos)
	var view:Vector3=_held.get("view_forward",forward(player))
	return d.length_squared()<=Drops.REACH*Drops.REACH and (d.length_squared()<=.28 or view.dot(d.normalized())>=.37)

func can_exchange()->bool:
	return lesson==7 and not wall.active() and player.hand in Kit.PRIMARY and at_mat()

func _enemy_tick(dt:float)->void:
	local_time+=dt
	help_age=move_toward(help_age,.0,dt)
	if talk_time>0.:
		talk_time=move_toward(talk_time,.0,dt)
		if talk_time==.0:
			talk=""
			_line+=1
			if _line>0 and _line<INTRO.size():_speak(INTRO[_line])
	if elapsed<=dt+.0001:cue.emit("beltlock",.68,1.)
	if local_time>6. and fmod(local_time,6.)<dt:
		if lesson==3 and not wall.active():_hint("回到矮箱正面，贴靠后再移动")
		if lesson==6 and wall.active() and wall.side==.0:_hint("枪口还在墙后，贴着墙往右挪")
	if (not player.pos.is_finite() or not layout.bounds.has_point(Vector2(player.pos.x,player.pos.z))):
		retry()
		return
	for i in 2:
		var plate:=foes[i]
		plate.hit=move_toward(plate.hit,.0,dt)
		plate.fold=move_toward(plate.fold,float(plate.hp<=0.),dt*4.8)
		plate.panel=Faces.panel(plate.pos,-1.49*smoothstep(.0,1.,plate.fold))
	var motion:=Vector3(player.pos)-_old_pos
	if lesson in [5,6] and not _introduced and talk.is_empty():
		_introduced=true
		_line=-1
		_speak("drill_red")
	match lesson:
		0:
			if _held.get("run",false) and not aiming and not guarding and _state=="" and movement.length_squared()>.01:
				distance=minf(DIST,distance+Vector2(motion.x,motion.z).length())
				if distance>=DIST:_next()
		2:
			ready_time=ready_time+dt if at_box(Room.BARRICADE) and player.pos.distance_to(wall.base)<.06 else .0
			if ready_time>=.25:_next()
		3:
			if _old_block==Room.BARRICADE and at_box(Room.BARRICADE) and absf(motion.x)<.1:
				left=minf(STRAFE,left+maxf(.0,-motion.x))
				right=minf(STRAFE,right+maxf(.0,motion.x))
				var marker:=int(left>=STRAFE)+2*int(right>=STRAFE)
				if marker!=_last_marker:
					dirty=true
					_last_marker=marker
				if left>=STRAFE and right>=STRAFE:_next()
		4:
			if _old_switch!=stats.switch:
				_old_switch=stats.switch
				if not switched and player.hand=="smg":
					switched=true
					dirty=true
					cue.emit("tick",.85,.99)
				elif switched and player.hand=="rifle":_next()
		5:
			if foes[0].hp<=.0:_next()
		6:
			if marked:
				if not at_box(Room.PARTITION):
					foes[1].hp=1.
					marked=false
					_hint("先退回墙后，再离开掩体")
				elif not aiming and not _held.get("attack",false) and wall.peek<=.01 and player.in_cover:
					_next()
		7:
			var available:=can_exchange() and _state==""
			if pickup>0. and (_old_switch!=stats.switch or not available):
				# Just like a field pickup, the hold belongs to one weapon.
				_wait_take=true
			_old_switch=stats.switch
			if not _wait_take and _held.get("take",false) and available:
				pickup+=dt
				if pickup+.0001>=HOLD:
					var result:=Kit.exchange(self,"shotgun")
					if result.ok:
						returned_gun=result.weapon
						cue.emit("pickup",.8,1.02)
						_next()
					pickup=.0
			else:pickup=.0
		8:
			gate_time=minf(1.,gate_time+dt)
			swap_time+=dt
			if gate_time>=.92 and talk_time<1.15 and (exit_time>.0 or player.pos.distance_to(Room.EXIT)<=1.37):
				if exit_time<=.0:
					wall.release(self)
					equip("shotgun")
					_state=""
					_time_left=.0
					_buffer.clear()
					cue.emit("beltlock",.64,.94)
				exit_time+=dt
				player.pos=player.pos.move_toward(Room.EXIT,dt*2.4)
				player.vel=Vector3.ZERO
				player.action="carry"
				player.yaw=lerp_angle(player.yaw,.0,minf(1.,dt*12.))
				if exit_time>.56 and player.hand!="knife":
					equip("knife")
					cue.emit("gear",.58,.87)
				if exit_time>=1.2 and talk_time<=.0:finished=true
	_old_pos=player.pos
	_old_block=wall.block

func tick(delta:float,move:Vector2,aim:Vector3,held:Dictionary)->void:
	if exit_time>.0:super.tick(delta,Vector2.ZERO,Vector3.INF,{})
	else:super.tick(delta,move,aim,held)

func harm(f:Dictionary,power:float,_plate:float,how:String,contact:Dictionary={})->void:
	if contact.is_empty() or how!="bullet" or f.hp<=.0 or f.fold>.14:return
	if not contact.get("plate",false) or contact.get("blocked",false) or _wait_shot:return
	var correct:=false
	if lesson==5 and f.uid==1:
		correct=not wall.active() and player.hand=="rifle" and _aimed_shot()
		if not correct:_hint("先离开掩体，用步枪瞄准白靶再开火")
	elif lesson==6 and f.uid==2:
		correct=at_box(Room.PARTITION) and wall.can_fire() and not wall.low and wall.side!=.0 and _aimed_shot()
		if not correct:_hint("贴住高墙，从边缘探头再打")
	if not correct:return
	contact.damage=power
	stats.hits+=1
	stats.damage+=power
	hit_flash=1.
	f.hit=.32
	f.hp=.0
	if lesson==6:marked=true

func draw_hud(ui)->void:
	Readout.paint(ui,self)
