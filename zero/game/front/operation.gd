## A checkpoint is the last two-person task, the list of defenders who
## are already down, and the weapon in hand. No actor or node references
## cross that boundary. Roster ids are stable even if an early shot changes
## the order in which a patrol leaves cover.
extends "res://combat/engagement.gd"
const Joint=preload("res://front/joint_action.gd")
const Partner=preload("res://front/partner.gd")
const Opposing=preload("res://front/opposition.gd")
const Targets=preload("res://combat/sim_targets.gd")
const RESCUE_SPAN:=12.
const PING_SPAN:=5.
const SAFE_GAP:=12.
const ACTIVITIES:=[
 ["给除冰道送电","查看行车记录仪","前往潮汐大桥"],
 ["松开救援绞盘","恢复车道信号","进入旧城"],
 ["拨通药房的电话","合力拉开卷帘门","沿船台去码头"],
 ["分离车厢","调出值班名单","进入北楼连廊"],
 ["关闭喷淋","给疏散车送电","上山去雷达站"],
 ["切断主天线","接通升降机","乘升降机下井"]]
const PREP:=[
 ["我接右边的电，你来送闸。","副驾门卡死了。我从那边拽。"],
 ["当心钢缆！我给你松一点。","你拨到手动，我按复位。"],
 ["先别拨。我给座机接根线。","我抬另一头。小心手！"],
 ["先别拔销，我去放气。","我这儿要刷卡，等一下。"],
 ["这边阀门紧，等我一下。","我插好了你再送电。"],
 ["两路电得一起断。","我去闭合安全回路。"]]
const KINDS:=[
 ["sentry","sentry","blade","grenadier","shield","gunner","sentry","blade","sentry","grenadier","gunner","shield"],
 ["sentry","gunner","sentry","shield","grenadier","blade","sentry","gunner","blade","shield","grenadier","sentry"],
 ["blade","sentry","grenadier","blade","shield","sentry","sentry","gunner","blade","shield","blade","sentry"],
 ["sentry","blade","shield","sentry","gunner","grenadier","sentry","blade","shield","sentry","grenadier","blade"],
 ["grenadier","sentry","shield","sentry","blade","sentry","gunner","blade","sentry","shield","grenadier","sentry"],
 ["sentry","gunner","grenadier","sentry","shield","blade","grenadier","sentry","gunner","shield","sentry","blade"]]
signal radio(speaker:String,words:String)
signal event(key:String)
var sortie
var smoke:=preload("res://front/smokes.gd").new()
var ally:Dictionary={}
var partner:=Partner.new()
var defence:=Opposing.new()
var task:=0
var called:=false
var lever:=.0
var confirmed:=false
var _mating:=.0
var _step_in:=Vector3.INF
var _face_panel:=Vector3.FORWARD
var ready:=false
var complete:=false
var rescue_time:=.0
var rescue_used:=false
var ping:=Vector3.INF
var ping_time:=.0
var _ping_foe:=-1
var _pointer:=Targets.new()
var prior_kills:=0
var roster:Array[Dictionary]=[]
var lost_mask:=0
var pending:=0
var _until:=.0
var _first_call:=false
var _since_mark:=.0
var _level:=14
var _stage_time:=.0
var _pool:Array=[]
var _late:=.0
var _extreme:=.0
var _checkpoint:Dictionary={}

func blast_reaches(shell:Dictionary)->bool:
	if not partner.local or not partner.is_up(self):return false
	var center:Vector3=shell.target
	return center.slide(Vector3.UP).distance_squared_to(ally.pos)<shell.radius*shell.radius and space.cast(center,ally.pos+Vector3.UP*.78).zone=="miss"

func splash(shell:Dictionary)->void:
	if not blast_reaches(shell):return
	var pos:Vector3=shell.target
	var d:=pos.slide(Vector3.UP).distance_to(ally.pos)
	partner.receive(self,shell.power*(1.-.47*smoothstep(.38*shell.radius,shell.radius,d)),pos)

func setup(step:int,level:int,options:Dictionary,survey:Dictionary,seed_no:int=23)->void:
	_level=step
	roster.clear()
	_pool.clear()
	called=false;ready=false;confirmed=false;complete=false
	lever=.0;_first_call=false;_until=.0
	_late=.0;_since_mark=.0
	rescue_time=.0;rescue_used=false
	_clear_ping()
	_checkpoint=options.get("patrol",{})
	task=clampi(int(_checkpoint.get("task",0)),0,2)
	# The common controller initializes the rig, kit and movement first.
	super.setup(1,level,{},survey,seed_no+step*113)
	index=step
	player.down=false
	stats.hero_revives=0
	partner.setup(self)
	smoke.setup(self)
	sortie=load("res://front/sortie.gd").new() if index==19 and task<2 else null
	assist_range=118. if difficulty==0 else 7.6
	_stage_time=float(_checkpoint.get("seconds",.0))
	equip(str(options.get("weapon","rifle")))
	_sights()

func _spawn()->void:
	index=_level
	var spec:Array=KINDS[index-14]
	var groups:Array=layout.groups
	_max_active=5+difficulty
	for sector in groups.size():
		var points:Array=groups[sector]
		for mark in points:
			var slot:=roster.size()
			var kind:String=spec[slot%spec.size()]
			if slot in layout.snipers:kind="marksman"
			elif index==19 and sector==groups.size()-1 and mark==points.back():kind="warden"
			roster.append({"slot":slot,"sector":sector,"at":mark,"kind":kind})
	total=roster.size()
	lost_mask=int(_checkpoint.get("mask",0))&((1<<total)-1)
	prior_kills=0
	if task>0:
		var pos:Vector3=layout.stations[task-1][0]
		var restore:Vector3=Vector3(float(_checkpoint.get("x",pos.x)),.0,float(_checkpoint.get("z",pos.z)))
		player.pos=restore if space.clear(restore) and restore.distance_to(pos)<2.3 else pos
		player.invulnerable=1.8
		for i in total:
			if lost_mask&(1<<i):prior_kills+=1
	else:lost_mask=0
	kills=prior_kills
	for row in roster:
		if lost_mask&(1<<int(row.slot)):continue
		if row.kind=="marksman":
			_place(row)
		else:_pool.append(row)
	pending=_pool.size()
	if kills==total:
		clear_floor=true;_ending=true;won=true
		complete=task>=2
	else:
		for i in 3:
			if _pool.is_empty():break
			if _pool[0].sector>task+1:break
			_place(_pool.pop_front())
		pending=_pool.size()
		_until=1.25
	_extreme=player.pos.z

func _place(row:Dictionary,at:Vector3=Vector3.INF)->void:
	if not at.is_finite():at=row.at
	_join(row.kind,at,foes.size(),-1)
	var foe:Dictionary=foes.back()
	foe.post=at
	foe.sector_id=row.sector
	foe.ticket=row.slot
	foe.wait=maxf(foe.wait,1.26+float(foe.uid%3)*.26)

func _enemy_tick(dt:float)->void:
	for foe in foes:
		if not _ending and not foe.munitions.is_empty():Tactics.Special.flight(self,foe,dt)
		if foe.hp<=0.:_fallen(foe,dt)
		elif not _ending:defence.tick(self,foe,dt)

func _team_gap(at:Vector3)->float:
	var gap:=at.distance_to(player.pos)
	return minf(gap,at.distance_to(ally.pos)) if partner.local else gap

func _hidden(at:Vector3)->bool:
	return not space.can_shoot(player.pos,at) and (not partner.local or not space.can_shoot(ally.pos,at))

func _vacant(at:Vector3)->bool:
	for f in foes:
		if f.hp>.0 and at.distance_squared_to(f.pos)<3.24:return false
	return true

# Both players can outpace an unopened sector. Keep its ticket and the
# authored position whenever possible. Otherwise choose a clear offset,
# preferably behind cover. Never wait for a camper to vacate the last post.
func _reserve_post(origin:Vector3)->Vector3:
	if _team_gap(origin)>=SAFE_GAP and _vacant(origin):return origin
	var best:=Vector3.INF
	var weight:=-INF
	for radius:float in [6.,12.5,16.,23.,34.]:
		for i in 16:
			var at:=origin+Vector3.FORWARD.rotated(Vector3.UP,i*TAU/16.)*radius
			if not space.clear(at) or _team_gap(at)<SAFE_GAP or not _vacant(at):continue
			var score:float=-radius+(_team_gap(at)*.19)+(10. if _hidden(at) else .0)
			if score>weight:
				best=at
				weight=score
		if best.is_finite() and radius>=16.:break
	if best.is_finite():return best
	for row in roster:
		if _team_gap(row.at)>=SAFE_GAP and _vacant(row.at):return row.at
	return Vector3.INF

func _feed(dt:float)->void:
	if _pool.is_empty() or _ending:return
	_until=maxf(.0,_until-dt)
	var alive:=total-kills-_pool.size()
	var free:=_max_active-alive
	_extreme=minf(_extreme,player.pos.z)
	if partner.local:_extreme=minf(_extreme,ally.pos.z)
	var nearest:float=INF
	var near_body:=0
	for f in foes:
		if f.hp>.0 and f.kind!="marksman":
			nearest=minf(nearest,_team_gap(f.pos))
			near_body+=1
	# Far teams already on their way should never arrive behind the player
	# at extraction. Release on distance and pressure, not a wave counter.
	var pick:=-1
	var weight:=-INF
	var depth:float=(_extreme-4.)/(layout.exit.z-4.)
	for j in _pool.size():
		var row:Dictionary=_pool[j]
		var from:Vector3=row.at
		var gap:=_team_gap(from)
		var to_post:=_extreme-from.z
		var close:=to_post<21. and gap<40.
		var urgent:bool=depth>.70 or to_post<14. or task>=2 or (partner.local and gap<23.)
		if not urgent and ((free<=0 and nearest<37.) or (_until>.0 and near_body>0)):continue
		if not urgent and not close and near_body>0 and to_post>46.+difficulty*4. and row.sector>task:continue
		if not urgent and near_body>0 and to_post>64. and row.sector>task:continue
		if not urgent and near_body<1 and to_post>67. and row.sector>task+1:continue
		if row.kind=="warden" and task<2 and depth<.53:continue
		var value:float=-(float(row.sector)*25.+gap*.4)
		if gap>14. and _hidden(from):value+=8.
		if partner.local and gap<23.:value+=55.
		if close:value+=20.
		if value>weight:
			weight=value
			pick=j
	if pick<0:return
	var chosen:Dictionary=_pool[pick]
	var at:Vector3=_reserve_post(chosen.at) if partner.local else chosen.at
	if not at.is_finite():return
	_pool.remove_at(pick)
	_place(chosen,at)
	pending=_pool.size()
	_until=rng.randf_range(.72,1.71) if near_body>=1 else .2

func harm(f:Dictionary,power:float,plate:float,how:String,contact:Dictionary={})->void:
	var live:bool=f.hp>.0
	super.harm(f,power,plate,how,contact)
	if live and f.hp<=.0 and f.has("ticket"):
		lost_mask|=1<<int(f.ticket)
		if f.kind=="warden":event.emit("heavy_down")
		if rescue_time>.0 and kills==total:
			# Last guard down while the first operator is still a casualty.
			clear_floor=true
			_ending=false

func point()->Vector3:
	return layout.stations[task][0] if task<2 else layout.exit

func _reach()->bool:
	var dest:=point()
	return player.pos.distance_squared_to(dest)<(3.39 if task<2 else 5.51) and space.can_run(player.pos,dest)

func action_name()->String:
	return ACTIVITIES[index-14][task]

func prompt()->String:
	if lost or player.hp<=.0 or rescue_time>.0:return ""
	var aid:=partner.prompt(self)
	if not aid.is_empty():return aid
	if not _reach():return ""
	if task==2:return action_name() if complete else ""
	if confirmed:return ""
	return action_name()

func use()->bool:
	if player.hp<=.0 or lost or rescue_time>.0:return false
	if partner.assist(self):return false
	if not _reach():return false
	if task==2:return complete
	if not confirmed:
		confirmed=true
		_mating=.0
		_step_in=Joint.stance(self)
		_face_panel=Joint.panel(self)
		if wall.active():wall.release(self)
		_call()
		cue.emit("pad_press",.89,1.)
	return false

func _clear_ping()->void:
	ping=Vector3.INF
	ping_time=.0
	_ping_foe=-1

func command_point(value:Vector3)->void:
	if not partner.local or lost or player.hp<=.0 or not value.is_finite():return
	ping=value
	ping_time=PING_SPAN
	_ping_foe=-1
	# Both camera rays resolve to world points. Remember the soldier if the
	# mark landed on his silhouette, never a later arrival at the same post.
	for i in foes.size():
		var f:=foes[i]
		if f.hp<=.0:continue
		var delta:Vector3=value-f.pos
		if delta.y>.2 and delta.y<2.1 and delta.slide(Vector3.UP).length()<.62:
			_ping_foe=i
			break
	cue.emit("pad_press",.53,1.17)

func _sights()->void:
	super._sights()
	if _live(aim_id) and smoke.blocks(player.pos,foes[aim_id].pos):
		# Smoke blocks identification, not the physical ray or a lucky shot.
		aim_zone="miss"
		aim_contact=Vector3.INF
		aim_id=-1

func _mark_view()->void:
	if _eye.is_finite():
		_pointer.clear()
		var seen:=_pointer.trace(space,foes,_eye,_eye+_ray*155.)
		if seen.zone!="miss":
			if seen.target>=0 and smoke.blocks(player.pos,foes[seen.target].pos):return
			command_point(seen.point)
			_ping_foe=seen.target
			return
	elif (aiming or manual_aim) and _live(aim_id):
		command_point(foes[aim_id].pos+CHEST)
		_ping_foe=aim_id
		return
	elif aim_point.is_finite():
		command_point(aim_point)
		return
	var dir:=_ray.slide(Vector3.UP).normalized() if _eye.is_finite() else forward(player)
	var reach:=26.
	if _eye.is_finite() and _ray.y<-.01:reach=clampf(-_eye.y/_ray.y,1.,105.)
	var dest:Vector3=player.pos+dir*reach
	if _eye.is_finite() and _ray.y<-.01:dest=(_eye+_ray*reach).slide(Vector3.UP)
	command_point(space.first_hit(player.pos,dest,true))

func _update_ping()->void:
	if ping_time<=.0:return
	ping_time-=DT
	if not partner.local or ping_time<=.00001 or (_ping_foe>=0 and not _live(_ping_foe)):_clear_ping()
	elif _ping_foe>=0 and smoke.blocks(player.pos,foes[_ping_foe].pos) and smoke.blocks(ally.pos,foes[_ping_foe].pos):_ping_foe=-1
	elif _ping_foe>=0:ping=foes[_ping_foe].pos+CHEST

func command()->void:
	if player.hp<=.0 or rescue_time>.0 or lost:return
	if partner.local:
		_mark_view()
		return
	if task<2 and player.pos.distance_to(point())<4.6:
		_call()
		return
	partner.command(self)

func _call()->void:
	if called:return
	called=true
	partner.to_station(self,layout.stations[task][1])
	if not _first_call:
		_first_call=true
		radio.emit("邵宁",PREP[index-14][task])

func _release()->void:
	lever=.0;ready=false;called=false;confirmed=false
	partner.resume(self)

func _try_rescue()->bool:
	if not partner.local or rescue_used or not partner.is_up(self):return false
	rescue_used=true
	rescue_time=RESCUE_SPAN
	player.down=true
	player.hp=1.
	player.invulnerable=RESCUE_SPAN+.3
	player.action="kneel";player.phase=.0;player.amount=.0
	player.vel=Vector3.ZERO;player.stride=Vector2.ZERO
	player.stun=.0;player.reload=.0;player.in_cover=false
	player.at_lip=false;player.exposed=false;player.cover_weight=.0
	_state="";_time_left=.0;_freeze=.0;counter=.0;slow=.0
	recovering=false
	reset_input()
	_release()
	_clear_ping()
	radio.emit("周恪","阿宁，拉我一把！")
	return true

func restore_hero()->void:
	if rescue_time<=.0 or not partner.is_up(self) or lost:return
	if player.pos.distance_to(ally.pos)>2.25 or not space.can_cut(player.pos,ally.pos):return
	rescue_time=.0
	player.down=false
	player.hp=player.max_hp*.58
	player.invulnerable=2.75
	player.action="carry" if player.hand!="knife" else "idle"
	player.phase=.0;player.amount=1.
	damage_age=.0;damage_flash=.0
	stats.hero_revives+=1
	reset_input()
	if kills==total:
		_ending=true
		_finish_wait=.18
	cue.emit("cloth",.73,1.04)
	radio.emit("邵宁","抓紧了，起来！")

func _rescue_step()->void:
	rescue_time=maxf(.0,rescue_time-DT)
	if rescue_time>.00001 and partner.is_up(self):return
	rescue_time=.0
	player.down=false
	won=false;clear_floor=false;complete=false
	_release()
	_clear_ping()
	_defeat()

# Keep the usual enemy, projectile, animation and match clocks running
# while the first operator waits for help. Freeze only his own controls.
func press(action:String)->void:
	if rescue_time<=.0:super.press(action)

func _controls(dt:float)->void:
	if rescue_time<=.0:super._controls(dt)

func _drive(dt:float)->void:
	if rescue_time<=.0:
		# F is a commitment to the device, not a camera cut. Only align
		# an idle body. Aim and movement remain on the player's own axes.
		if confirmed and _step_in.is_finite() and movement.length_squared()<.02 and _state=="" and not aiming and not guarding and not _held.get("attack",false):
			var start:Vector3=player.pos
			var at:=_step_in
			if not space.can_run(start,at):at=point()
			player.pos=space.slide(start,(at-start).limit_length(dt*4.25))
			player.vel=(player.pos-start)/dt
			player.pitch=move_toward(player.pitch,.0,5.*dt)
			orient(player,_face_panel,12.,dt)
			player.action="carry" if player.hand!="knife" else "idle"
			player.phase=fposmod(player.phase+dt*.37,1.)
			player.amount=clampf(player.vel.length()/6.,.0,1.)
			return
		super._drive(dt)
		return
	player.action="kneel"
	player.phase=fposmod(player.phase+dt*.42,1.)
	player.amount=minf(1.,player.amount+dt*2.6)
	player.pitch=move_toward(player.pitch,.0,dt*3.)
	aim_id=-1;aim_contact=Vector3.INF

func _space_out(a:Dictionary,b:Dictionary)->void:
	if rescue_time>.0 and b.uid==0:return
	super._space_out(a,b)

func toss_screen(seat:int,cam:Camera3D)->bool:
	if seat==0 and confirmed or seat==1 and partner.waiting:return false
	if not smoke.throw_at(self,seat,cam.global_position,-cam.global_basis.z):return false
	cue.emit("pintab",.88,1.04 if seat==0 else .95)
	return true

func _step()->void:
	smoke.tick(self,DT)
	if sortie:sortie.tick(self,DT)
	for can in smoke.clouds:
		if not can.flight and not can.has("played"):
			can.played=true
			var gain:=lerpf(.94,.56,smoothstep(4.,21.,_team_gap(can.pos)))
			cue.emit("smokecan",gain,.99 if can.owner==0 else 1.033)
	if rescue_time>.0:
		reset_input()
		damage_age=.0
	super._step()
	if lost or player.hp<=.0:return
	_stage_time+=DT
	_update_ping()
	# Either partner may arrive first. Arming the local interaction point
	# never takes over that controller or moves it across the field.
	if partner.local and task<2 and rescue_time<=.0:partner.to_station(self,layout.stations[task][1])
	partner.tick(self,DT)
	if partner.local and _live(ally.aim_id) and smoke.blocks(ally.pos,foes[ally.aim_id].pos):
		ally.aim_zone="miss";ally.aim_id=-1;ally.aim_contact=Vector3.INF
	if rescue_time>.0:
		_rescue_step()
		return
	if task<2:_station_step()
	_since_mark+=DT
	if task>=2 and not complete and won:
		complete=true
		partner.resume(self)
		event.emit("clear")
	if task>=2 and not complete and _since_mark>6.:_late+=DT

func _station_step()->void:
	var distance:float=player.pos.distance_to(point())
	var latched:=partner.local and partner.waiting
	if not called and (distance<4.42 or latched):_call()
	if called and distance>8.6 and not latched:_release()
	if confirmed and not _reach():confirmed=false
	ready=called and partner.on_station(self)
	if not ready or not confirmed or not _reach():
		_mating=.0
		lever=maxf(.0,lever-DT*4.)
		return
	# Reach first, then press. A live guard can nudge either operator,
	# so keep the same tolerance as the cabinet instead of locking input.
	var within:bool=not _step_in.is_finite() or player.pos.distance_to(_step_in)<.32
	var engaged:=_state!="" or aiming or movement.length_squared()>.02
	# A guard pushing against the cabinet can hold the last half-step.
	# Keep a finite fallback if the other handle stays latched.
	_mating+=DT
	lever=minf(1. if within or engaged or _mating>.78 else .55,lever+DT/.54)
	if lever<1.:return
	var step:=task
	task+=1
	smoke.refill(self)
	_release()
	_first_call=false
	_since_mark=.0
	cue.emit(["release_lock","scan_ok","door","brake","detent","gate_rise"][index-14] if step==0 else "scan_ok",.96,.94+step*.08)
	event.emit("first" if step==0 else "second")

func nearest_hostile()->Vector3:
	var pos:=Vector3.INF
	var best:=INF
	for f in foes:
		if f.hp<=0.:continue
		var distance:float=f.pos.distance_squared_to(player.pos)
		if distance<best:
			best=distance
			pos=f.pos
	return pos

func snapshot()->Dictionary:
	var p:Vector3=player.pos
	return {"task":task,"mask":lost_mask,"x":p.x,"z":p.z,"seconds":_stage_time}
