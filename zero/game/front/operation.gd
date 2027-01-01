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
const ACTIVITIES:=[
 ["给除冰道送电","查看行车记录仪","去引航楼"],
 ["松开救援绞盘","恢复车道信号","进入旧城"],
 ["拨通药房的电话","合力拉开卷帘门","沿船台去码头"],
 ["分离车厢","调出值班名单","进入北楼连廊"],
 ["关闭喷淋","给疏散车送电","跟车队去岬湾公路"],
 ["切断主天线","接通升降机","乘升降机下井"],
 ["掩护七号车","升起道闸","下到桥头"],
 ["拖开事故车","放下桥板","接过侦察机终端"],
 ["合力封住东侧车道","解开船缆","进入山坡货梯"]]
# One role per physical post, in sector order. Checkpoint bits are
# indexed by these stable slots, never by the order they begin firing.
const KINDS:=[
 ["sentry","sentry","smg","grenadier","shield","gunner","sentry","blade","marksman","grenadier","gunner","shield","sentry","sentry","marksman","grenadier","shield","gunner","sentry"],
 ["sentry","gunner","sentry","shield","grenadier","blade","sentry","gunner","blade","marksman","grenadier","sentry","sentry","gunner","marksman"],
 ["blade","sentry","grenadier","smg","shield","sentry","sentry","gunner","shotgun","shield","blade","sentry","smg","sentry","marksman","blade","shield","sentry","sentry"],
 ["sentry","blade","shield","sentry","gunner","grenadier","sentry","blade","marksman","sentry","grenadier","shotgun","marksman","blade","shield","sentry","gunner","grenadier"],
 ["grenadier","sentry","shield","sentry","blade","sentry","gunner","smg","sentry","shield","grenadier","marksman","grenadier","sentry","shield","marksman","blade","sentry","gunner"],
 ["sentry","gunner","grenadier","sentry","shield","blade","grenadier","sentry","gunner","marksman","marksman","sentry","sentry","gunner","grenadier","sentry","shield","blade","warden"],
 ["marksman","marksman","sentry","smg","smg","sentry","marksman","marksman","sentry","shotgun","grenadier","smg","shield","sentry"],
 ["sentry","sentry","smg","sentry","grenadier","sentry","shield","smg","shotgun","gunner","sentry","smg","marksman","sentry","grenadier","sentry","shield","smg","marksman","gunner","grenadier","sentry","smg","grenadier","sentry","sentry"],
 ["smg","sentry","grenadier","sentry","sentry","shield","sentry","smg","sentry","gunner","marksman","sentry","sentry","grenadier","shotgun","sentry","shield","marksman","smg","gunner","sentry","shotgun","marksman","sentry","smg","sentry","grenadier","sentry"]]
signal radio(speaker:String,line_id:String)
signal event(key:String)
var sortie
var battle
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
# Dense iteration, sparse permanent IDs. Saves and weapon drops refer to IDs.
var posts:Dictionary={}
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

# The shutter is the sole passage between two disconnected graphs.
# Both graphs are ready on arrival. Only the simulation clock can release
# the physical interlock, including when reduced motion or split view is on.
const Routes18=preload("res://front/routes.gd")
const LIFT_TIME:=1.58
var heard_pharmacy:=false
var crossed:=0
var raising:=false
var lift:=.0
var chain_pull:=.0
var _open_plan:Dictionary={}
var _open_space:Space
var _early_gate:=false
var _wait_prompt:=false
var _wait_for_mate:=.0

func _prepare_market(survey:Dictionary)->Dictionary:
	heard_pharmacy=task>=1
	crossed=(int(_checkpoint.get("crossed",0)) & 3) if task==2 else 0
	raising=false
	lift=1. if task==2 else .0
	_early_gate=false
	_wait_prompt=false
	_wait_for_mate=.0
	# Hands and pull bars move together. Keep their offsets local to this
	# attempt so a quality rebuild or a second game never inherits tension.
	survey=survey.duplicate()
	survey.handles=survey.handles.duplicate(true)
	chain_pull=.0
	_open_plan=Routes18.opened_market(survey)
	_open_space=Space.new(_open_plan) if task<2 else null
	return survey if task<2 else _open_plan

func _sealed(f:Dictionary)->bool:
	return index==16 and task<2 and f.get("sector_id",-1)==3

func _live(i:int)->bool:
	return super._live(i) and not _sealed(foes[i])

func _lock()->void:
	super._lock()
	if target>=0 and _sealed(foes[target]):target=-1

func _at_chain(at:Vector3)->bool:
	for position:Vector3 in layout.stations[1]:
		if at.distance_squared_to(position)<4. and space.can_run(at,position):return true
	return false

func phone_active()->bool:
	return index==16 and task==1 and not heard_pharmacy

func _can_skip_call()->bool:
	if not phone_active():return false
	var phone:Vector3=layout.stations[0][0]
	return (player.pos.distance_squared_to(phone)<3.39 and space.can_run(player.pos,phone)) or _at_chain(player.pos)

func confirm_pharmacy()->void:
	if not phone_active():return
	heard_pharmacy=true
	cue.emit("release_lock",.81,.95)
	event.emit("first")

func _skip_phone()->void:
	event.emit("pharmacy_skip")
	# A headless simulation can run without a radio director.
	confirm_pharmacy()

func _can_depart()->bool:
	if not complete:return false
	if index!=16:return true
	return (crossed&1)!=0 and (not partner.local or (crossed==3 and partner.is_up(self)))

func _market_step()->void:
	if task==0:
		if not _early_gate and (_at_chain(player.pos) or (partner.local and _at_chain(ally.pos))):
			_early_gate=true
			cue.emit("latch",.69,.81)
			event.emit("A012")
		return
	if phone_active():
		# The radio normally closes this state after the pharmacist's key
		# phrase. Leave a fail-safe for interrupted or missing playback.
		if _since_mark>=30.:_skip_phone()
		return
	if task==2:
		var before:=crossed
		if player.pos.z< -80.28:crossed|=1
		if ally.pos.z< -80.28:crossed|=2
		if before!=crossed and rescue_time<=.0:event.emit("market_crossed")
		return
	if not raising:
		_wait_for_mate=_wait_for_mate+DT if confirmed and not ready else .0
		if not _wait_prompt and _wait_for_mate>=4.:
			_wait_prompt=true
			event.emit("A013")
		return
	# The counterweight finishes the rise even if both operators move away.
	var prev:=lift
	lift=minf(1.,lift+DT/LIFT_TIME)
	if prev<.78 and lift>=.78:cue.emit("brake",.55,1.13)
	if lift<1.:return
	if wall.active() and wall.block==layout.blocks.size()-1:wall.release(self)
	layout=_open_plan
	space=_open_space
	_open_space=null
	raising=false
	ally.nav_left=.0
	player.nav_left=.0
	for f in foes:f.nav_left=.0
	# All four are standing at their authored posts before the gate moves.
	for i in range(_pool.size()-1,-1,-1):
		if _pool[i].sector==3:_wake(i)
	cue.emit("latchback",.92,.92)
	event.emit("A014")
	_finish_station()


func blast_reaches(shell:Dictionary)->bool:
	if not partner.is_up(self) or (not partner.local and index<21):return false
	var center:Vector3=shell.target
	return center.slide(Vector3.UP).distance_squared_to(ally.pos)<shell.radius*shell.radius and space.cast(center,ally.pos+Vector3.UP*.78).zone=="miss"

func splash(shell:Dictionary)->void:
	if battle and battle.platoon:
		battle.platoon.splash(self,shell.target,shell.radius,shell.power,shell.get("start",shell.target))
	if not blast_reaches(shell):return
	var pos:Vector3=shell.target
	var d:=pos.slide(Vector3.UP).distance_to(ally.pos)
	partner.receive(self,shell.power*(1.-.47*smoothstep(.38*shell.radius,shell.radius,d)),pos)

func setup(step:int,level:int,options:Dictionary,survey:Dictionary,seed_no:int=23)->void:
	_level=step
	battle=null
	roster.clear()
	posts.clear()
	_pool.clear()
	called=false;ready=false;confirmed=false;complete=false
	lever=.0;_first_call=false;_until=.0
	_late=.0;_since_mark=.0
	rescue_time=.0;rescue_used=false
	_clear_ping()
	_checkpoint=options.get("patrol",{})
	task=clampi(int(_checkpoint.get("task",0)),0,2)
	if step==16:survey=_prepare_market(survey)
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
	if index>=20:
		battle=load("res://front/coast.gd").new()
		battle.setup(self,_checkpoint,options.get("rescue",{}))
	_sights()

func _spawn()->void:
	index=_level
	var spec:Array=KINDS[index-14]
	var groups:Array=layout.groups
	_max_active=(10 if index>=21 else 5)+difficulty
	for sector in groups.size():
		var points:Array=groups[sector]
		for mark in points:
			var slot:int=layout.tickets[roster.size()] if layout.has("tickets") else roster.size()
			var kind:String=spec[slot%spec.size()]
			if slot in layout.snipers:kind="marksman"
			elif index==19 and sector==groups.size()-1 and mark==points.back():kind="warden"
			roster.append({"slot":slot,"sector":sector,"at":mark,"kind":kind})
	# Existing ticket positions must not move, even for a checkpoint with
	# casualties on both sides of the bridge. All new defenders are drawn
	# with the main set, including those still waiting at a flank position.
	var previous_count:int=layout.get("flank_start",roster.size())
	var next_slot:=previous_count
	for entry in layout.get("flank_posts",[]):
		roster.append({"slot":next_slot,"sector":entry[0],"at":entry[2],"kind":entry[1]})
		next_slot+=1
	total=roster.size()
	var live_slots:=0
	for row in roster:
		posts[row.slot]=row
		live_slots|=1<<int(row.slot)
	lost_mask=int(_checkpoint.get("mask",0))&live_slots
	# A completed pre-expansion save must not repopulate a cleared dock.
	# Partial saves still get the new positions, ahead of the rally point.
	if task>0 and layout.has("flank_posts") and not _checkpoint.has("section") and int(_checkpoint.get("mask",0))==(1<<previous_count)-1:
		lost_mask=live_slots
	prior_kills=0
	if task>0 or (index==20 and _checkpoint.get("pair",0)==1):
		var pos:Vector3=layout.stations[maxi(0,task-1)][0]
		var restore:Vector3=Vector3(float(_checkpoint.get("x",pos.x)),.0,float(_checkpoint.get("z",pos.z)))
		if index==20 and task==1:
			# Checkpoints on the lookout use a safe occupied firing slit.
			pos=layout.relay[0] if _checkpoint.get("pair",0)>=2 else layout.stations[0][0]
			if restore.z< -30. and _checkpoint.get("pair",0)>=2 and restore.x>.0:pos=layout.relay[1]
		if index==16 and task==1:
			# A pre-fix save may have travelled through the grille. Only
			# the front side of the left chain is a valid late checkpoint.
			var chain:Vector3=layout.stations[1][0]
			if restore.z<-79. or restore.distance_to(chain)<2.3:
				pos=chain
				if restore.z<-79.:restore=chain
		player.pos=restore if space.clear(restore) and restore.distance_to(pos)<2.3 else pos
		player.invulnerable=1.8
		for row in roster:
			if lost_mask&(1<<int(row.slot)):prior_kills+=1
	else:lost_mask=0
	kills=prior_kills
	# Draw every post from the first visible frame. The director releases
	# movement and fire, not new bodies at an arbitrary distance.
	var ready_now:=5 if index>=21 else 3
	if task>0 and index>=21:_regroup()
	for row in roster:
		if lost_mask&(1<<int(row.slot)):continue
		_place(row)
		var f:Dictionary=foes.back()
		row.actor=foes.size()-1
		var sealed:bool=index==16 and task<2 and row.sector==3
		var sniper:bool=row.kind=="marksman"
		f.standby=sealed or (not sniper and (ready_now<=0 or row.sector>task+1))
		if f.standby:
			_pool.append(row)
			f.action="aim" if f.fixed else "guard"
			f.phase=.72
			if f.boss:boss=-1
		elif not sniper:ready_now-=1
	pending=_pool.size()
	if kills==total:
		clear_floor=true;_ending=true;won=true
		complete=task>=2
	_until=1.25
	_extreme=player.pos.z

# A checkpoint remembers casualties, not an arbitrary moving transform.
# Fall back to unoccupied positions ahead of BOTH operators before any
# soldier is visible. A survivor keeps the same uniform, weapon and ticket.
func _regroup()->void:
	var edge:float=player.pos.z-10.
	var seats:Array[Vector3]=[]
	for row in roster:
		if not (lost_mask&(1<<int(row.slot))) and row.at.z<=edge:seats.append(row.at)
	for row in roster:
		if lost_mask&(1<<int(row.slot)) or row.at.z<=edge:continue
		var best:=Vector3.INF
		var score:=INF
		for n in 13:
			var z:=edge-1.15-2.36*n
			if z<space.floor_area.position.y+1.:break
			for k in 19:
				var x:float=float((k+int(row.slot)*7)%19-8)*2.34
				var at:=Vector3(x,.0,z)
				if not space.clear(at):continue
				var gap:=INF
				for prior in seats:gap=minf(gap,prior.distance_squared_to(at))
				if gap<3.9:continue
				var cost:=absf(x-float(row.at.x))*.27+absf(edge-z)
				if cost<score:
					score=cost
					best=at
			if best.is_finite() and edge-z>score:break
		if best.is_finite():
			row.at=best
			seats.append(best)
			row.sector=maxi(row.sector,task)

func _place(row:Dictionary,at:Vector3=Vector3.INF)->void:
	if not at.is_finite():at=row.at
	_join(row.kind,at,foes.size(),-1)
	var foe:Dictionary=foes.back()
	foe.post=at
	foe.sector_id=row.sector
	foe.ticket=row.slot
	foe.wait=maxf(foe.wait,1.26+float(foe.uid%3)*.26)

func _enemy_tick(dt:float)->void:
	if battle and battle.platoon:battle.platoon.march.begin_tick(self,battle.platoon.troops)
	for foe in foes:
		if _sealed(foe):continue
		if not _ending and not foe.munitions.is_empty():Tactics.Special.flight(self,foe,dt)
		if foe.hp<=0.:_fallen(foe,dt)
		elif not _ending:
			if battle and battle.take_guard(self,foe,dt):continue
			defence.tick(self,foe,dt)

func _collide()->void:
	super._collide()
	if battle and battle.platoon:
		battle.platoon.march.guard_line(self)

func _team_gap(at:Vector3)->float:
	var gap:=at.distance_to(player.pos)
	return minf(gap,at.distance_to(ally.pos)) if partner.local else gap

func _hidden(at:Vector3)->bool:
	return not space.can_shoot(player.pos,at) and (not partner.local or not space.can_shoot(ally.pos,at))

# A ticket is consumed once, either by leaving the post or by being
# neutralised at it. No position change and no new rig in line of sight.
func _wake(ticket:int)->void:
	var row:Dictionary=_pool.pop_at(ticket)
	var f:Dictionary=foes[row.actor]
	f.standby=false
	if f.boss and f.hp>.0:boss=row.actor
	f.wait=clampf(f.wait,.26,.46+.09*(f.uid%4))
	f.nav_left=.0
	pending=_pool.size()

func _feed(dt:float)->void:
	if battle and battle.hold_posts():return
	if _pool.is_empty():return
	for i in range(_pool.size()-1,-1,-1):
		if foes[_pool[i].actor].hp<=.0:_wake(i)
	if _ending or _pool.is_empty():return
	_until=maxf(.0,_until-dt)
	var alive:=total-kills-pending
	var free:=_max_active-alive
	_extreme=minf(_extreme,player.pos.z)
	if partner.local:_extreme=minf(_extreme,ally.pos.z)
	var nearest:=INF
	var near_body:=0
	for f in foes:
		if f.hp>.0 and f.kind!="marksman" and not f.get("standby",false):
			nearest=minf(nearest,_team_gap(f.pos))
			near_body+=1
	var pick:=-1
	var weight:=-INF
	var depth:float=(_extreme-4.)/(layout.exit.z-4.)
	for j in _pool.size():
		var row:Dictionary=_pool[j]
		if index==16 and task<2 and row.sector==3:continue
		var f:Dictionary=foes[row.actor]
		var gap:=_team_gap(f.pos)
		var to_post:float=_extreme-f.pos.z
		var under_fire:bool=f.hp<f.max_hp or f.armor<f.max_armor
		var heard:bool=shot_age<.55 and gap<28. and not last_shot.get("suppressed",false)
		var near:bool=gap<17. or to_post<11. and gap<28.
		var finish:bool=task>=2 or depth>.70 or task==1 and called and _team_gap(point())<6.
		# A defender at the next corner can react to a nearby shot. A
		# distant fixed post does not empty its sector at the first report.
		if not under_fire and not near and not finish:
			if free<=0 and nearest<37.:continue
			if _until>.0 and near_body>0 and not heard:continue
			if near_body>0 and to_post>44.+difficulty*3. and row.sector>task:continue
			if near_body>0 and to_post>63.:continue
			if near_body<1 and to_post>67. and row.sector>task+1:continue
			if row.kind=="warden" and depth<.53:continue
		var value:float=-(float(row.sector)*22.+gap*.4)
		if under_fire:value+=150.
		if near:value+=72.
		if heard:value+=15.
		if row.kind=="warden" and finish:value+=43.
		if value>weight:
			weight=value
			pick=j
	if pick<0:return
	_wake(pick)
	_until=rng.randf_range(.72,1.71) if near_body>=1 else .2

func harm(f:Dictionary,power:float,plate:float,how:String,contact:Dictionary={})->void:
	if _sealed(f):return
	var live:bool=f.hp>.0
	super.harm(f,power,plate,how,contact)
	if live and f.hp<=.0 and f.has("ticket"):
		lost_mask|=1<<int(f.ticket)
		if battle:battle.fallen(self,f,how,contact)
		if f.get("standby",false):
			# A shot can strike the last guard before its sector wakes.
			# The free-floor path no longer runs _feed, so retire it now.
			var ticket:=_pool.find(posts[f.ticket])
			if ticket>=0:_wake(ticket)
		if f.kind=="warden":event.emit("heavy_down")
		if rescue_time>.0 and kills==total:
			# Last guard down while the first operator is still a casualty.
			clear_floor=true
			_ending=false

func point()->Vector3:
	if battle and battle.lookout():return battle.window(self,0)
	return layout.stations[task][0] if task<2 else layout.exit

func _reach()->bool:
	var dest:=point()
	return player.pos.distance_squared_to(dest)<(3.39 if task<2 else 5.51) and space.can_run(player.pos,dest)

func action_name()->String:
	if battle and battle.lookout():return battle.label(self)
	if index==16:
		if phone_active():return "药房通话中"
		if raising:return "卷帘门正在升起"
		if complete and partner.local and crossed!=3:return "两人穿过卷帘门"
	return ACTIVITIES[index-14][task]

func prompt()->String:
	if lost or player.hp<=.0 or rescue_time>.0:return ""
	var aid:=partner.prompt(self)
	if not aid.is_empty():return aid
	if battle and battle.aid:
		var answer:String=battle.aid.prompt(self)
		if answer!="":return answer
	if battle and (battle.lookout() or battle.blocked(self)):return ""
	if phone_active():return "略过通话" if _can_skip_call() else ""
	if raising:return ""
	if not _reach():return ""
	if task==2:return action_name() if _can_depart() else ""
	if index==16 and task==1 and confirmed:return "取消就位"
	if confirmed:return ""
	return action_name()

func use()->bool:
	if player.hp<=.0 or lost or rescue_time>.0:return false
	if partner.assist(self):
		if carrying():battle.aid.haul.release(self,true)
		return false
	if battle and battle.aid and battle.aid.use(self):return false
	if battle and (battle.lookout() or battle.blocked(self)):return false
	if _can_skip_call():
		_skip_phone()
		return false
	if phone_active() or raising or not _reach():return false
	if task==2:return _can_depart()
	if index==16 and task==1 and confirmed:
		confirmed=false
		lever=.0
		return false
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

func command(eye:Vector3=Vector3.INF,ray:Vector3=Vector3.FORWARD)->void:
	if player.hp<=.0 or rescue_time>.0 or lost:return
	if battle and battle.command(self,0,eye if eye.is_finite() else _eye,ray if eye.is_finite() else _ray):return
	if partner.local:
		_mark_view()
		return
	if task<2 and player.pos.distance_to(point())<4.6 and (not battle or not (battle.lookout() or battle.blocked(self))):
		_call()
		return
	partner.command(self)

func _call()->void:
	if called or raising or phone_active():return
	called=true
	partner.to_station(self,layout.stations[task][1])
	if not _first_call:
		_first_call=true
		event.emit("prep%d"%(task+1))

func _release()->void:
	lever=.0;ready=false;called=false;confirmed=false
	partner.resume(self)

func _try_rescue()->bool:
	if not partner.local or rescue_used or not partner.is_up(self):return false
	if carrying():battle.aid.haul.release(self,true)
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
	radio.emit("周恪","fXX_aid_01")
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
		# Breathing again does not silence a tank or finish a sailing.
		# The coast director retains authority until the convoy clears.
		_ending=battle==null or complete
		clear_floor=_ending
		_finish_wait=.18 if _ending else .0
	cue.emit("cloth",.73,1.04)
	radio.emit("邵宁","fXX_order_01")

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
func carrying()->bool:
	return battle!=null and battle.aid!=null and battle.aid.haul.active()

func brace()->void:
	if carrying():battle.aid.haul.release(self,true)
	super.brace()

func press(action:String)->void:
	if rescue_time>.0:return
	if carrying() and action not in ["target","recenter"]:
		battle.aid.haul.release(self,true)
	super.press(action)

func _controls(dt:float)->void:
	if carrying():
		if aiming or _held.get("attack",false) or _held.get("guard",false) or _state!="" or player.hp<=.0:
			battle.aid.haul.release(self,true)
		else:
			_buffer.clear()
			return
	if rescue_time<=.0:super._controls(dt)

func _drive(dt:float)->void:
	if carrying() and rescue_time<=.0:
		battle.aid.haul.advance(self,dt)
		return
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
	if seat==0 and (confirmed or carrying()) or seat==1 and partner.waiting:return false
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
	if carrying() and (player.hp<=.0 or rescue_time>.0 or lost):battle.aid.haul.release(self,true)
	if rescue_time>.0:
		reset_input()
		damage_age=.0
	super._step()
	if lost or player.hp<=.0:return
	if approaching and stats.shot==0:
		# Shao keeps watch at the foot of the stairs until contact. His
		# normal formation would otherwise send him shooting into the yard.
		ally.phase=fposmod(ally.phase+DT*.36,1.)
		return
	_stage_time+=DT
	_update_ping()
	# Either partner may arrive first. Arming the local interaction point
	# never takes over that controller or moves it across the field.
	var can_operate:bool=not battle or not (battle.lookout() or battle.blocked(self) or carrying())
	if can_operate and partner.local and task<2 and rescue_time<=.0 and not raising and not phone_active():
		partner.to_station(self,layout.stations[task][1])
	partner.tick(self,DT)
	if index==16:_market_step()
	if partner.local and _live(ally.aim_id) and smoke.blocks(ally.pos,foes[ally.aim_id].pos):
		ally.aim_zone="miss";ally.aim_id=-1;ally.aim_contact=Vector3.INF
	if rescue_time>.0:
		_rescue_step()
		return
	if can_operate and task<2 and not raising and not phone_active():_station_step()
	if index==16 and task==1:
		chain_pull=sin(PI*lever)
		var grips:Array=layout.handles[1]
		for j in 2:grips[j].y=1.178-.108*chain_pull
		if ally.handle.is_finite():ally.handle=grips[1]
	_since_mark+=DT
	if battle:
		battle.tick(self,DT)
		# A live impact in the same tick as the evacuation timer must
		# still allow the defeat hold or local rescue to run to completion.
		if player.hp<=.0 or lost or rescue_time>.0:return
	if task>=2 and not complete and (battle.objective_met(self) if battle else won):
		complete=true
		if battle:battle.cover_exit(self)
		partner.resume(self)
		event.emit("clear")
	if task>=2 and not complete and _since_mark>6.:_late+=DT

func _station_step()->void:
	var distance:float=player.pos.distance_to(point())
	var latched:=partner.local and partner.waiting
	if not called and (distance<4.42 or latched):_call()
	if called and distance>8.6 and not latched:_release()
	var chains:=index==16 and task==1
	if confirmed and (not _reach() or (chains and (movement.z>.23 or _state=="dodge"))):
		confirmed=false
	ready=called and partner.on_station(self)
	if not ready or not confirmed or not _reach():
		_mating=.0
		lever=.0 if chains else maxf(.0,lever-DT*4.)
		return
	# Reach first, then press. A live guard can nudge either operator,
	# so keep the same tolerance as the cabinet instead of locking input.
	var within:bool=not _step_in.is_finite() or player.pos.distance_to(_step_in)<.32
	var engaged:=_state!="" or aiming or movement.length_squared()>.02
	if chains and (not within or engaged or guarding or _held.get("attack",false)):
		lever=.0
		return
	# A guard pushing against the cabinet can hold the last half-step.
	# Keep a finite fallback if the other handle stays latched.
	_mating+=DT
	lever=minf(1. if within or engaged or _mating>.78 else .55,lever+DT/.54)
	if lever<1.:return
	if chains:
		raising=true
		_release()
		cue.emit("gate_rise",.92,.82)
		event.emit("market_latched")
		return
	_finish_station()

func _finish_station()->void:
	var step:=task
	task+=1
	smoke.refill(self)
	_release()
	_first_call=false
	_since_mark=.0
	if index==16:
		if step==0:
			cue.emit("door",.51,.96)
			event.emit("pharmacy")
		else:event.emit("second")
		return
	if battle:battle.step_done(self,step)
	cue.emit(["release_lock","scan_ok","door","brake","detent","gate_rise","release_lock","winch","brake"][index-14] if step==0 else "scan_ok",.96,.94+step*.08)
	event.emit("first" if step==0 else "second")

func nearest_hostile()->Vector3:
	var pos:=Vector3.INF
	var best:=INF
	for f in foes:
		if f.hp<=0. or _sealed(f):continue
		var distance:float=f.pos.distance_squared_to(player.pos)
		if distance<best:
			best=distance
			pos=f.pos
	return pos

func snapshot()->Dictionary:
	if phone_active():return {}
	var p:Vector3=player.pos
	var state:={"task":task,"mask":lost_mask,"x":p.x,"z":p.z,"seconds":_stage_time}
	if battle:battle.save(self,state)
	if index==16:
		state.crossed=crossed
		if task==2 and p.distance_to(layout.stations[1][0])>2.24:
			state.x=layout.stations[1][0].x
			state.z=layout.stations[1][0].z
		if task==1 and p.distance_to(layout.stations[0][0])>2.24:
			# Late phone subtitles should not persist a position that clips
			# through the closed separator or drops the team deep in a fight.
			state.x=layout.stations[0][0].x
			state.z=layout.stations[0][0].z
		if task==1 and raising:
			state.x=layout.stations[1][0].x
			state.z=layout.stations[1][0].z
	return state
