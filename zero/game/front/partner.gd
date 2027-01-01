## 邵宁 · 阿宁. The operator never shares the player's inputs, camera, movement
## capsule or hit list. Orders and combat run on the operation's fixed clock.
extends RefCounted

const Kit=preload("res://front/mate_kit.gd")
const Wingman=preload("res://front/wingman.gd")
const Fire=preload("res://front/mate_fire.gd")
const Reaction=preload("res://combat/reaction.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const UP:=Vector3.UP
const FORMATION:=[Vector2(-2.05,1.42),Vector2(2.05,1.42),Vector2(-1.83,-1.12),
	Vector2(1.83,-1.12),Vector2(-3.68,2.44),Vector2(3.68,2.44),Vector2(-1.,-2.64),Vector2(1.,-2.64)]
enum Order { FOLLOW, HOLD, ADVANCE, STATION }
var local:=false
var waiting:=false
var _grace:=.0
var _manual:=Wingman.new()
var _kit:=Kit.new()
var _fire:=Fire.new()
var _a:Dictionary={}
var _order:=Order.FOLLOW
var _slot:=Vector3.INF
var _think:=.0
var _link:=.0
var _panel:=Vector3.FORWARD
var _stance:=Vector3.INF
var _mark_time:=.0
var _rise:=.0
var _rest:=.0
var _bandage:=.0
var _running:=false

func setup(sim)->void:
	local=false
	waiting=false
	_grace=.0
	_manual=Wingman.new()
	_fire=Fire.new()
	_order=Order.FOLLOW
	_slot=Vector3.INF
	_think=.0
	_link=.0
	_mark_time=.0
	_rise=.0
	_rest=.0
	_bandage=.0
	_running=false
	var p:Vector3=sim.player.pos
	var start:=p
	for offset in FORMATION:
		var choice:=p+Vector3(offset.x,.0,-offset.y)
		if sim.space.clear(choice) and sim.space.can_run(p,choice):
			start=choice
			break
	_a=sim._person(-17,"guard",start,112.,"rifle")
	_a.merge({"kind":"partner","label":"邵宁","down":false,"in_cover":false,
		"destination":Vector3.INF,"handle":Vector3.INF,"mark":-1,"clock":.0,"scan":.0,"talk":.0,
		"invulnerable":.0,"attacked":false,"ammo":Fire.MAG,"reload":.0})
	_a.yaw=sim.player.yaw
	sim.ally=_a
	sim.stats.support_damage=.0
	sim.stats.support_kills=0
	sim.stats.support_revives=0
	Wingman.setup(sim)

# Keep injuries, spent rounds and in-progress reloads through a pad handoff.
# There is never a second AI tick or a second spawn in local play.
func take_control(sim,enabled:bool)->void:
	if enabled==local or _a.is_empty():return
	local=enabled
	_running=false
	waiting=false
	_grace=.0
	_link=.0
	_a.reach=.0
	_manual.handoff(_a,enabled)
	if _order==Order.STATION and (enabled or sim.player.pos.distance_to(_a.destination)<10.):
		_clear_mark()
	else:_give(Order.FOLLOW)
	if not _a.down and _rise<=.0:
		_a.action="carry"
		_a.phase=.0

func control(sim,held:Dictionary)->void:
	if local and is_up(sim) and _rise<=.0:_manual.control(held)

func can_revive(sim)->bool:
	if not is_up(sim) or _rise>.0 or sim.lost:return false
	if not sim.has_method("restore_hero") or sim.get("rescue_time")<=.0:return false
	return _a.pos.distance_to(sim.player.pos)<=2.25 and sim.space.can_cut(_a.pos,sim.player.pos)

func can_operate(sim)->bool:
	if not local or waiting or _order!=Order.STATION or _rise>.0 or not is_up(sim) or sim.lost:return false
	return _a.pos.distance_squared_to(_a.destination)<=4. and sim.space.can_run(_a.pos,_a.destination)

func bandage_time()->float:
	return maxf(_bandage,.0) if _a.get("down",false) else .0

func _lift(sim)->void:
	waiting=false
	_link=.0
	_manual._bank(_a)
	var age:float=_a.shot_age
	_manual.stop(_a)
	if not local:_a.shot_age=age
	_a.reach=.0
	_a.reload=.0
	_a.action="kneel"
	_a.phase=.0
	_a.amount=.88
	_rise=.36
	sim.orient(_a,sim.player.pos-_a.pos,10.,.12)
	sim.restore_hero()

func _station_active()->bool:
	return _order==Order.STATION and (not local or waiting)

func _local_order(sim,frame:Dictionary,dt:float)->void:
	if _order!=Order.STATION:return
	if waiting:
		_grace=maxf(.0,_grace-dt)
		if frame.interact or frame.dodge or (_grace<=.0 and frame.move.length_squared()>.16):
			waiting=false
			_link=.0
			_a.reach=.0
	elif frame.interact and can_operate(sim):
		waiting=true
		_grace=.18
		_manual._bank(_a)
		_a.reload=.0
		_manual.stop(_a)

func is_up(sim=null)->bool:
	var a:Dictionary=sim.ally if sim else _a
	return not a.is_empty() and not a.down and a.hp>.0

func order_text()->String:
	if _a.is_empty():return ""
	if _a.down:return "负伤"
	if local:return "搭档"
	if _rise>.0:return "起身"
	if _order==Order.STATION:return "就位" if _link>=.38 else "协同"
	if _a.mark>=0:return "压制"
	if _order==Order.ADVANCE:return "前出"
	if _order==Order.HOLD:return "坚守"
	if _a.reload>.0:return "换弹"
	return "跟随"

func _say(sim,line_id:String)->void:
	_a.talk=1.08
	sim.radio.emit("邵宁",line_id)

func _clear_mark()->void:
	_a.mark=-1
	_mark_time=.0
	_fire.reset_focus()

func _give(mode:Order,goal:Vector3=Vector3.INF)->void:
	_clear_mark()
	_order=mode
	waiting=false
	_a.destination=goal
	_a.handle=Vector3.INF
	_a.reach=.0
	_a.nav_left=.0
	_link=.0
	_think=.0

# A live muzzle hit wins. Allow slight camera error on a distant silhouette,
# but never use the automatically selected enemy while the player looks away.
func _mark(sim)->int:
	if not (sim.manual_aim or sim.aiming):return -1
	if sim._live(sim.aim_id):
		if sim.get("smoke")!=null and sim.smoke.blocks(sim.player.pos,sim.foes[sim.aim_id].pos):return -1
		return sim.aim_id
	if not sim.manual_aim or not sim._eye.is_finite():return -1
	var best:=1.
	var picked:=-1
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if not sim._live(i):continue
		var mid:Vector3=f.pos+UP*(.92 if f.in_cover else 1.29)
		var reach:float=(mid-sim._eye).dot(sim._ray)
		if reach<.0 or reach>Fire.MARK_RANGE:continue
		var error:float=mid.distance_to(sim._eye+sim._ray*reach)/(.59+reach*.007)
		if error>=best or sim.space.cast(sim._eye,mid).zone!="miss":continue
		if sim.get("smoke")!=null and sim.smoke.blocks(sim.player.pos,f.pos):continue
		best=error
		picked=i
	return picked

func _point(sim)->Vector3:
	if not sim.aiming:return Vector3.INF
	var at:Vector3=sim.aim_contact
	if sim.aim_zone=="miss":
		if sim.manual_aim and sim._eye.is_finite() and sim._ray.y<-.025:
			at=sim._eye-sim._ray*(sim._eye.y/sim._ray.y)
		else:at=sim.aim_point
	if not at.is_finite():return Vector3.INF
	var origin:Vector3=sim.player.pos
	var delta:Vector3=(at-origin).slide(UP).limit_length(26.)
	# Back off from a wall or a marked obstacle to valid standing room.
	var distance:=delta.length()
	var dir:=delta.normalized()
	while distance>1.45:
		var goal:=origin+dir*distance
		if sim.space.clear(goal):return goal
		distance-=.26
	return Vector3.INF

func command(sim)->void:
	if local:return
	if sim.lost or sim.won or sim.player.hp<=.0:return
	if _a.down:
		if _a.talk<=.0:_say(sim,"fXX_aid_02")
		return
	if _order==Order.STATION:
		if _a.talk<=.0:_say(sim,"fXX_order_02")
		return
	var i:=_mark(sim)
	if i>=0:
		_a.mark=i
		_mark_time=7.2
		_think=.0
		_fire.reset_focus()
		_say(sim,"fXX_order_03" if sim.foes[i].kind=="marksman" else "fXX_order_04")
		return
	var goal:=_point(sim)
	if goal.is_finite():
		_give(Order.ADVANCE,goal)
		_say(sim,"fXX_order_05")
	elif _order!=Order.FOLLOW or _a.mark>=0:
		resume(sim)
		_say(sim,"fXX_order_06")
	else:
		_give(Order.HOLD,_a.pos)
		_say(sim,"fXX_order_07")

func to_station(sim,point:Vector3)->void:
	if _order==Order.STATION and _a.destination==point:return
	_give(Order.STATION,point)
	# Stations can face sideways. Pick the closest equipment face instead
	# of assuming every switch points in the direction of travel.
	_panel=Vector3.FORWARD
	var nearest:=2.8
	for block:Rect2 in sim.space.blocks:
		var at:=Vector2(point.x,point.z)
		var gap:=at.clamp(block.position,block.end)-at
		if gap.length()>.01 and gap.length()<nearest:
			nearest=gap.length()
			_panel=Vector3(gap.x,.0,gap.y).normalized()
	_stance=point
	var handles:Array=sim.layout.get("handles",[])
	for i in handles.size():
		if point!=sim.layout.stations[i][1]:continue
		var grip:Vector3=handles[i][1]
		_a.handle=grip
		# Take a final half-step. Face the cabinet squarely with the left
		# shoulder in line with the switch and room for the lowered carbine.
		var reach:=.565-.09*absf(grip.y-1.35)
		var feet:=grip.slide(UP)-_panel*reach+_panel.cross(UP)*.178
		for j in 8:
			var stand:=feet.lerp(point,j/8.)
			if sim.space.clear(stand) and sim.space.can_run(point,stand):
				_stance=stand
				break
		break
	if _a.down and not local:_bandage=minf(_bandage,3.5)

func on_station(sim)->bool:
	return _station_active() and is_up(sim) and _link>=.38 and _a.pos.distance_to(_stance)<.09

func resume(_sim)->void:
	_give(Order.FOLLOW)

func receive(sim,damage:float,from:Vector3,bullet:bool=false)->void:
	if not is_up(sim) or _a.invulnerable>.0 or damage<=.0 or sim.player.hp<=.0:return
	if Arsenal.god_mode:
		_a.hp=_a.max_hp
		return
	_a.hp=maxf(.0,_a.hp-damage*float([.71,.98,1.15][sim.difficulty]))
	_a.invulnerable=.06 if bullet else .31
	_a.hit=.125
	_a.attacked=true
	_rest=.0
	var chest:Vector3=_a.pos+UP*(.84 if _a.in_cover else 1.25)
	Reaction.start(_a,chest-_a.pos,from.direction_to(chest),"body",.76)
	sim.fx.emit("hit",chest,from,Color("db945f"))
	if _a.hp>.0:return
	_clear_mark()
	_link=.0
	_a.reach=.0
	_bandage=3.5 if _station_active() else 10.5
	waiting=false
	_manual._bank(_a)
	if local:_manual.stop(_a)
	_a.down=true
	_a.vel=Vector3.ZERO
	_a.stride=Vector2.ZERO
	_a.in_cover=false
	_a.action="kneel"
	_a.phase=.0
	_a.amount=.0
	_a.reload=.0
	_say(sim,"fXX_aid_03")

func prompt(sim)->String:
	if _a.down and sim.player.pos.distance_to(_a.pos)<=2.25 and sim.space.can_cut(sim.player.pos,_a.pos):
		return "扶起阿宁"
	return ""

func assist(sim)->bool:
	if prompt(sim)=="" or sim.player.hp<=.0:return false
	sim.stats.support_revives+=1
	_recover(sim,true)
	return true

func _recover(sim,helped:bool)->void:
	_a.hp=_a.max_hp*(.84 if helped else .39)
	_a.down=false
	_a.invulnerable=4.6 if _station_active() else 2.75
	_a.nav_left=.0
	_a.hit=.0
	_rise=.52
	_think=.0
	_rest=.0
	if helped:
		sim.cue.emit("cloth",.69,1.02)
		_say(sim,"fXX_order_08")
	elif not _station_active():_say(sim,"fXX_order_09")

func _kneel(sim,dt:float)->void:
	_a.scan=.0
	_a.pitch=move_toward(_a.pitch,.0,dt*2.)
	_a.action="kneel"
	_a.phase=fposmod(_a.clock*.52,1.)
	if _a.down:
		_a.amount=minf(1.,_a.amount+dt*2.5)
		_bandage-=dt
		# A distant casualty cannot strand a two-switch objective.
		if _bandage<=.0:_recover(sim,false)
	else:
		_rise=maxf(.0,_rise-dt)
		_a.amount=minf(_a.amount,smoothstep(.0,.52,_rise))

func _forward(sim)->Vector3:
	var dir:Vector3=sim._held.get("view_forward",sim.forward(sim.player))
	dir=dir.slide(UP).normalized()
	return dir if not dir.is_zero_approx() else Vector3.FORWARD

func _formation(sim,focus:int)->Vector3:
	var p:Vector3=sim.player.pos
	var forward:=_forward(sim)
	var right:=forward.cross(UP)
	var moving:bool=sim.player.vel.length_squared()>3.
	var enemy:Vector3=sim.foes[focus].pos if focus>=0 else Vector3.INF
	var best:=INF
	var goal:=p
	for d:Vector2 in FORMATION:
		var choice:Vector3=p+right*d.x+forward*(d.y-(1.45 if moving else .0))
		if not sim.space.clear(choice) or not sim.space.can_run(p,choice):continue
		var cost:=.27*d.length()+.29*choice.distance_to(_a.pos)
		if d.x*sim.player.get("mount",1.)>.0:cost+=.63
		if d.y<.0 and not moving:cost+=.43
		if enemy.is_finite() and not sim.space.can_shoot(choice,enemy):cost+=5.8
		if cost<best:
			best=cost
			goal=choice
	if moving or not enemy.is_finite():return goal
	# Give nearby cover precedence over the marching slot. Stand on the
	# safe side of a low barrier, with a lane from the raised sight.
	for rect:Rect2 in sim.space.low:
		var at:=Vector2(goal.x,goal.z)
		var near:=at.clamp(rect.position,rect.end)
		if at.distance_squared_to(near)>20.:continue
		for norm:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			var pos:=near
			if norm.x!=.0:pos.x=rect.get_center().x+norm.x*(rect.size.x*.5+.84)
			if norm.y!=.0:pos.y=rect.get_center().y+norm.y*(rect.size.y*.5+.84)
			var spot:=Vector3(pos.x,.0,pos.y)
			var dist:=spot.distance_to(p)
			if dist>5.8 or dist<1.48 or absf((spot-p).dot(right))<1.22:continue
			var cost:=.24*dist+.25*spot.distance_to(_a.pos)-2.55
			if cost>=best or not sim.space.clear(spot) or not sim.space.shield_from(enemy,spot).is_finite():continue
			if not sim.space.can_shoot(spot,enemy) or not sim.space.can_run(p,spot):continue
			goal=spot
			best=cost
	return goal

# The navigation graph already accounts for shoulder width. Stop exactly on a
# corner before turning so that residual sideways speed cannot pin a fast run.
func _walk(sim,goal:Vector3,dt:float)->void:
	var start:Vector3=_a.pos
	var gap:=start.distance_to(goal)
	var following:=_order==Order.FOLLOW
	var stop:=.68 if following else (.01 if _order==Order.STATION else .12)
	var direct:bool=gap<.12 or sim.space.can_run(start,goal)
	if direct:_a.nav_left=.0
	var step:=Vector3.ZERO
	if gap>stop or not direct:
		var dir:Vector3=start.direction_to(goal) if direct else sim.steer(_a,goal,dt)
		var waypoint:Vector3=goal if direct else _a.nav_point
		var speed:=7.42 if not following or gap>5.6 else minf(6.85,1.9+gap*1.17)
		if following and sim.player.vel.length()<1. and gap<4.2:speed=minf(3.6,speed)
		if direct:speed=minf(speed,maxf(.54,sqrt(56.*(gap-stop))))
		var distance:=start.distance_to(waypoint)
		var pace:=minf(speed,_a.vel.length()+dt*32.)
		step=dir*minf(distance,dt*pace)
	# Only 阿宁 yields. Never push the player, change their aim or trap
	# either operator against a box during an interaction.
	var away:Vector3=start-sim.player.pos
	if _order!=Order.STATION and away.length_squared()<1.96:
		var side:=away.normalized() if away.length_squared()>.001 else -_forward(sim).cross(UP)
		# Give a crossing order a lateral route, even when the player lies
		# exactly between the start and goal of the advance.
		if step.dot(away)<.0 and goal.distance_to(sim.player.pos)>1.36:
			var tangent:=step.normalized().cross(UP)
			if tangent.dot(away)<.0:tangent=-tangent
			if sim.space.first_hit(start,start+tangent*.8,true).distance_to(start)<.28:tangent=-tangent
			side=(tangent+side*.47).normalized()
		elif sim.space.first_hit(start,start+side*.84,true).distance_to(start)<.2:
			side=side.cross(UP)
		step=step.lerp(side*dt*4.1,1.-smoothstep(.54,1.4,away.length()))
	_a.pos=sim.space.slide(start,step) if not step.is_zero_approx() else start
	_a.vel=(_a.pos-start)/dt

func _operate(sim,dt:float)->void:
	_a.in_cover=false
	_a.scan=.0
	_a.pitch=.0
	_a.amount=1.
	_a.phase=fposmod(_a.clock*.37,1.)
	if _a.pos.distance_to(_stance)>.04:
		_a.action="carry"
		sim.orient(_a,_a.vel,9.,dt)
		return
	sim.orient(_a,_panel,10.4,dt)
	if sim.forward(_a).dot(_panel)>.88:_link+=dt
	_a.action="transmit"
	_a.phase=clampf(_link*1.4,.0,.62)
	_a.reach=smoothstep(.02,.29,_link)

# All AI paths (formation, rescue, relay, two-hand switches) share the
# same carry-to-sprint transition. A small speed band prevents chatter at
# a formation corner. Never override an aim, shot, reload or interaction.
func _stride(sim,dt:float)->void:
	_running=_a.action=="carry" and _a.hand!="knife" and _a.reload<=.0 and _a.vel.length()>(4.62 if _running else 5.72)
	if _running:
		_a.action="sprint"
		_a.amount=1.
	sim._stride(_a,dt)

func tick(sim,dt:float)->void:
	if dt<=.0 or sim.player.hp<=.0 or sim.lost:return
	_a.clock+=dt
	if sim.get("approaching")==true and not local and sim.stats.shot==0:
		# Shao is already at the foot of the stairs. Don't start the rail
		# yard battle while the man he's waiting for is still on the roof.
		_a.action="carry"
		_a.phase=fposmod(_a.clock*.39,1.)
		_a.vel=Vector3.ZERO
		sim.orient(_a,sim.player.pos-_a.pos,5.,dt)
		return
	var rescue:bool=not local and sim.has_method("restore_hero") and sim.get("rescue_time")>.0
	# A rifle borrowed for the lookout, a replacement shotgun and a pad
	# handoff all share the same pump/bolt progress as the local operator.
	if not local and Fire.recoiling(_a):
		if _a.down or _rise>.0 or _station_active() or rescue:
			_a.ready_at+=dt
		else:
			_a.shot_age+=dt
			_manual._stroke(sim,_a,dt)
	_a.hit=maxf(.0,_a.hit-dt)
	_a.talk=maxf(.0,_a.talk-dt)
	_a.invulnerable=maxf(.0,_a.invulnerable-dt)
	Reaction.decay(_a,dt)
	if _a.down or _rise>.0:
		_running=false
		_kneel(sim,dt)
		return
	_rest+=dt
	if _rest>5.7:
		_a.hp=minf(_a.max_hp,_a.hp+dt*6.2)
		_a.attacked=false
	if _a.mark>=0:
		_mark_time-=dt
		if _mark_time<=.0 or not sim._live(_a.mark):_clear_mark()
	# Losing the second controller during a rescue gives the same actor
	# back to the AI. He must reach the casualty before the same deadline.
	if rescue:
		if can_revive(sim):_lift(sim)
		else:
			_walk(sim,sim.player.pos,dt)
			sim.orient(_a,_a.vel,9.,dt)
			_a.action="carry"
			_a.amount=1.
			_a.phase=fposmod(_a.clock*.37,1.)
			_stride(sim,dt)
		return
	if local:
		var frame:=_manual.sample(_a,dt)
		if (frame.revive or frame.interact) and can_revive(sim):
			_lift(sim)
			return
		_local_order(sim,frame,dt)
		if not waiting:
			_manual.tick(sim,dt,frame,_fire)
			sim._stride(_a,dt)
			return
	if not local and sim.get("battle")!=null and sim.battle.assist(sim,self,dt):
		_stride(sim,dt)
		return
	if _order==Order.STATION:
		_walk(sim,_stance,dt)
		_operate(sim,dt)
	else:
		var target:=_fire.select(sim,dt)
		if _order==Order.FOLLOW:
			_think-=dt
			if _think<=.0:
				_slot=_formation(sim,_a.mark if _a.mark>=0 else target)
				_think=.14 if sim.player.vel.length_squared()>3. else .34
		var goal:Vector3=_slot if _order==Order.FOLLOW else _a.destination
		_walk(sim,goal,dt)
		if _order==Order.ADVANCE and _a.pos.distance_to(goal)<.25:_order=Order.HOLD
		var course:Vector3=_a.vel if _a.vel.length_squared()>1. else _forward(sim)
		_fire.act(sim,dt,course)
		var look:=.0 if target>=0 or _a.vel.length_squared()>1. else .27*sin(_a.clock*1.35)
		_a.scan=move_toward(_a.scan,look,dt*1.6)
	_stride(sim,dt)

func present(stage,dt:float)->void:
	_kit.present(stage,dt,_fire.rounds,local)
