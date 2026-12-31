## Customs and the bunker share the campaign weapons and surveyed cover. Alerting the guards never resets the level or relocates a guard.
extends "res://combat/engagement.gd"
const Net=preload("res://combat/patrol_net.gd")
var net:=Net.new()
var _noise_age:=INF
const Haul=preload("res://combat/haul.gd")
var haul:=Haul.new()
var blocked_drag:=.0
const Bunker=preload("res://combat/bunker_routes.gd")
const EXTRA:=[["marksman"],["marksman"],["blade"],["blade"],["warden"],["shield","anchor"]]
const TASK:=["检查手套","启动吊台","接入门锁","接通电源","检查通讯器","扫描门禁"]
var paths:Array=[]
var fortress:=false
# A sighting of a fallen ally is a search. Only a positive identification
# starts combat and broadcasts the order to the remaining bunker sectors.
var breached:=false
var inherited:=false
var notice_left:=.0
var _next_hunt:=.0
var escaped:=false
var _dispatch:Array[String]=[]
var _opening:=0
const READERS:=[Vector3(-8.15,0.,-18.39),Vector3(7.88,0.,-23.12)]
const EXIT:=Vector3(.0,.0,-49.27)
const ROUTES:=[
	[Vector3(-4.8,0.,-3.6),Vector3(6.34,0.,-3.6)],
	[Vector3(-10.64,0.,-16.6),Vector3(-3.28,0.,-16.6)],
	[Vector3(5.73,0.,-24.67),Vector3(5.73,0.,-16.44)],
	[Vector3(-9.39,0.,-32.77),Vector3(5.14,0.,-32.77)],
	[Vector3(9.38,0.,-43.26),Vector3(-9.44,0.,-43.26)]
]
const TOWERS:=[Vector3(-11.21,5.9,-10.6),Vector3(11.21,5.9,-27.4),Vector3(-11.21,5.9,-40.8)]
const RADII:=[2.41,2.66,2.86]
const CASING_COOLDOWN:=3.7
const WINDUP:=.167
const FLIGHT:=.41
const GRAB:=.52
const SEARCH_TIME:=5.3
const PERCEPTION:=.08
var lit:=false
var power:=-1
var alert:=false
var alarms:=0
var seen_by:=-1
var suspicion:=.0
var exposure:=.0
var low:=false
var tuck:=.0
var alerts_cleared:=0
var stealth_count:=0
var lights:Array[Vector3]=[]
var light_clear:Array[bool]=[]
var throwing:=.0
var casting:=.0
var case_timer:=.0
var arc_start:=Vector3.ZERO
var arc_end:=Vector3.ZERO
var case_pos:=Vector3.ZERO
var ringing:=.0
var knock:=-1
var knock_time:=.0
var _scan:=.0
var _reserve:=false
var carried_time:=.0
var _unseen:=.0
var _contact:=Vector3.INF
var _searching:=false
var _shot:=0
var flash_key:=.0
var _siren:=.0
var _last_warn:=.0

func _stage_reserves()->void:
	if fortress:
		for kind in _dispatch:_stage_defender(kind)
	else:
		for kind in _customs_backup():_stage_defender(kind)

func _customs_backup()->Array:
	return ["grenadier"] if difficulty<2 else ["grenadier","marksman"]

func _spawn()->void:
	net=Net.new();haul=Haul.new()
	_noise_age=INF;power=-1;alert=false;alarms=0;_shot=0;_reserve=false;escaped=false
	_contact=Vector3.INF;_unseen=.0;_searching=false;knock=-1;_scan=.0
	stealth_count=0;lights.clear();light_clear.clear()
	fortress=index>=6 and index<=11
	breached=false;inherited=false;notice_left=.0;_next_hunt=.0
	low=false;tuck=.0;_siren=.0;_last_warn=.0;lit=false
	suspicion=.0;exposure=.0;alerts_cleared=0;ringing=.0;case_timer=.0;throwing=.0;casting=.0;flash_key=.0
	paths.clear();_dispatch.clear()
	stats.alarms=0;stats.quiet=0;stats.lures=0;stats.bodies=0
	stats.drags=0;stats.masked=0;stats.reports=0;stats.flanks=0
	player.suppressed=true
	if fortress:
		Plan.upper_walk(space,index)
		var patrol:Array[String]=[]
		for slot in Plan.PATROL[index]:patrol.append(slot.get_slice(":",0))
		_dispatch.assign(Plan.BACKUP[index].split(" ",false))
		for kind in EXTRA[index-6]:
			assert(_dispatch.has(kind))
			_dispatch.erase(kind)
			patrol.append(kind)
		for n in patrol.size():
			var points:=Bunker.route(index,n,layout.patrol)
			paths.append(points)
			_join(patrol[n],points[0],n,-1)
			_prepare(foes.back(),n,1)
		total=foes.size()+_dispatch.size()
	else:
		paths.assign(ROUTES)
		for n in ROUTES.size():
			_join("sentry" if n!=3 else "blade",layout.spots[n],n,-1)
			var f:=foes.back() as Dictionary
			_prepare(f,n,n%2)
			f.hp=roundf(f.hp*.88);f.max_hp=f.hp
		total=foes.size()+1
		for i in TOWERS.size():
			lights.append(Vector3.ZERO)
			light_clear.append(true)
		_sweep_lights()
	_opening=foes.size()
	_ports=Plan.entrances(layout)
	_max_active=[4,5,6][difficulty]

func _prepare(f:Dictionary,n:int,goal:int)->void:
	_set_patrol(f,n,goal)
	var path:Vector3=paths[n][goal]-f.pos
	f.yaw=atan2(-path.x,-path.z)
	f.action="idle";f.avoid=.0;f.wary=false
func _set_patrol(f:Dictionary,n:int,at:int)->void:
	f.subdued=false;f.reported=false;f.route=n;f.route_i=at;f.notice=.0;f.listen=.0;f.dwell=.0
	f.check_pos=f.pos;f.saw=false;f.heard=false
	f.start_heading=f.yaw
	f.plan="";f.until=.0;f.sector=Vector3.INF
	f.post=f.pos;f.reserve_guard=false;f.released=false;f.last_sweep=.0
# Fixed length records prevent malformed saves from injecting actor data.
# With older v4 checkpoints leave previously cleared patrols out of sight.
func stash()->Array:
	var rows:=[]
	if fortress:return rows
	for i in ROUTES.size():
		var f:Dictionary=foes[i]
		if not (stealth_count & (1<<i)) or f.get("archived",false):continue
		rows.append([i,f.pos.x,f.pos.z,f.yaw,f.fall_axis,int(f.reported)])
	return rows
func restore_reader(which:int,detected:int,quiet:int,locations:Array=[])->void:
	if fortress or which not in [0,1]:return
	power=which
	alarms=maxi(detected,0)
	stealth_count=quiet
	stats.alarms=alarms;stats.quiet=0
	player.pos=Vector3(-8.8,0.,-21.4) if which==0 else Vector3(7.31,0.,-25.45)
	low=true;tuck=.97
	for i in 3:
		var f:Dictionary=foes[i]
		f.pos=ROUTES[i][1] if i==2 else ROUTES[i][0]
		f.route_i=0 if i==2 else 1
		f.dwell=2.28
		f.yaw=PI if i==2 else -PI*.5
	for f in foes:
		if quiet&(1<<(f.uid-1)):
			f.hp=.0;f.death_age=6.;f.phase=1.;f.action="death";f.subdued=true;f.armor=.0;f.hand="none"
			f.archived=true
			for t in locations:
				if t[0]!=f.uid-1:continue
				var floor_point:=Vector3(t[1],.0,t[2])
				if not space.clear(floor_point):continue
				f.archived=false;f.pos=floor_point;f.yaw=t[3];f.fall_axis=t[4];f.reported=t[5]==1
				break
			kills+=1
			stats.quiet+=1
	_sweep_lights()
func _sweep_lights()->void:
	for j in lights.size():
		var t:=elapsed*float([.677,.771,.856][j])+float([1.414,4.09,.018][j])
		var at:=Vector3(9.12*sin(t),.024,TOWERS[j].z+1.68*sin(2.*t+.6*j))
		var head:Vector3=TOWERS[j]
		# Broken beams end at the crate silhouette. A blocked lamp cannot see
		# through it. The renderer clips its cone at the very same point.
		var hit:Dictionary=space.cast(head,at)
		light_clear[j]=hit.zone=="miss"
		lights[j]=hit.point
func lamp_on()->bool:return not fortress and power!=0
func is_visible(f:Dictionary,point:Vector3,crouched:bool)->bool:
	var delta:Vector3=point-f.pos
	var d:=delta.length()
	if d>1.27 and forward(f).dot(delta/d)<(.51 if f.get("listen",0.)>0. else .623):return false
	if d>(15.8 if lit else 7.1 if _searching and crouched else 18.9 if alert else 9.5 if crouched else 12.7):return false
	var start:Vector3=f.pos+Vector3.UP*1.51
	var end:=point+Vector3.UP*(.81 if crouched else 1.47)
	return space.cast(start,end).zone=="miss"
func _detect(dt:float)->void:
	var p:Vector3=player.pos
	lit=false
	if lamp_on():
		for i in lights.size():
			var delta:Vector3=p-lights[i]
			if absf(delta.z)>3.4 or absf(delta.x)>3.78:continue
			var r:float=RADII[i]
			if pow(delta.x/(1.21*r),2)+pow(delta.z/r,2)>1.:continue
			if not light_clear[i] and lights[i].y>1.19:continue
			if space.cast(TOWERS[i],p+Vector3.UP*(.86 if tuck>.58 else 1.44)).zone=="miss":
				lit=true;break
	var force:float=[.74,1.,1.24][difficulty]
	exposure=clampf(exposure+dt*(force*(.78 if low else 1.17) if lit else -.61),0.,1.)
	var maximum:=exposure
	seen_by=-1
	var noticed:=false
	var crouched:bool=tuck>.56 or player.in_cover
	var noise:=.86 if (crouched or (low and _state=="" and (not alert or _searching))) else (6.18 if _state=="dodge" else 4.16)
	if haul.active():noise=3.35
	noise*=float([.78,1.,1.18][difficulty])
	for i in foes.size():
		var f:=foes[i]
		if f.hp<=0. or f.entry>=0 or i==knock or f.stun>.0:continue
		var dist:float=f.pos.distance_to(p)
		var clear:=is_visible(f,p,crouched)
		f.saw=clear
		var audible:bool=player.vel.length()>1.01 and dist<noise and space.can_shoot(f.pos,p)
		if clear:
			if not _searching or f.notice>.38 or lit or dist<2.13:noticed=true
			var near:=1.-smoothstep(1.45,10.,dist)
			var rate:float=lerpf(.47,1.69,near)
			if crouched:rate*=.66
			if dist<1.23:rate=2.8
			if lit:rate*=1.65
			f.notice=minf(1.,f.notice+dt*rate*force)
			if not alert and f.notice>.19:
				f.check_pos=p;f.listen=1.93;f.heard=false
		elif audible and alert:
			noticed=true
		elif audible and not alert and not f.heard:
			f.notice=maxf(f.notice,.215)
			f.listen=2.5;f.check_pos=p;f.heard=true
		else:
			f.notice=maxf(.0,f.notice-dt*(.58 if crouched else .39))
			if dist>noise+1.3:f.heard=false
		if f.notice>maximum:maximum=f.notice;seen_by=i
	suspicion=maximum
	if not alert:
		if suspicion>=.999:_trigger()
		elif suspicion>.29 and _last_warn<=.0:
			cue.emit("short",.43,.73)
			_last_warn=2.9
	else:
		_unseen=.0 if noticed or lit or damage_age<1.18 or _noise_age<1.16 else _unseen+dt
		if noticed or lit or _noise_age<.117:_contact=p
		if not breached and _unseen>=SEARCH_TIME and knock<0:_lose_contact()

# A radio report calls for a sweep, not an immediate firefight. The reserve
# stays outside until living contact is positively identified.
func _investigate_body(at:Vector3)->void:
	alert=true;_searching=true;_unseen=.52;_contact=at
	alarms+=1;stats.alarms=alarms
	if haul.active():haul.release(self,true)
	for f in foes:
		if f.hp<=.0:continue
		f.wait=.39+f.uid*.058;f.nav_left=.0;f.listen=.0;f.notice=.0
		f.memory=at;f.memory_time=.67

func mobilize()->void:
	if not fortress or breached or won or lost:return
	inherited=true
	_trigger()
	# If the alarm reached this gallery before the player did, its
	# marksman is already posted when the approach first comes into view.
	if Plan.PERCHES.has(index) and player.pos.z>layout.exit.z+8.:
		_feed(_reinforce_in)
	# Guards on the incoming floor face the entrance before the first tick.
	for f in foes:
		if f.hp<=.0:continue
		var d:Vector3=(player.pos-f.pos).normalized()
		f.yaw=atan2(-d.x,-d.z)
		f.wait=maxf(f.wait,1.04+f.uid*.054)
		f.action="aim" if f.hand!="knife" else "guard"
		f.amount=.8;f.phase=.72

func _trigger()->void:
	if _ending:return
	if alert and not _searching:return
	net.clear_call()
	if haul.active():haul.release(self,true)
	if not alert:alarms+=1
	alert=true;low=false;knock=-1
	stats.alarms=alarms
	_unseen=.0;_siren=2.3;_contact=player.pos;_searching=false
	cue.emit("alarm",.73,.91)
	for f in foes:
		if f.hp<=0.:continue
		f.wait=.39+f.uid*.058;f.nav_left=.0;f.listen=.0;f.notice=.0
		f.plan="";f.memory=player.pos;f.memory_time=.46
	# A casualty witnessed during the firefight is already accounted for.
	for f in foes:
		if f.hp<=.0 and not f.subdued:f.reported=true
	if fortress:
		if not breached:
			breached=true
			notice_left=2.65 if inherited else 3.15
			_next_hunt=elapsed+1.75
			var last:=foes.size()-1
			for f in foes:
				var slot:int=f.uid-1
				if f.hp<=.0:continue
				# The final pair protects the deep side of the space. First
				# contact at the entrance must not pull the whole garrison.
				f.reserve_guard=slot>=last-1 or f.boss
				if f.boss:f.post=paths[f.route][0]
				elif f.reserve_guard:
					for at:Vector3 in paths[f.route]:
						if at.z<f.post.z:f.post=at
		if not _reserve:
			_reserve=true
			_reinforcements.assign(_dispatch)
			_reinforce_in=.89 if Plan.PERCHES.has(index) else 1.45
	elif not _reserve:
		_reserve=true
		if power!=1:
			_reinforcements=_customs_backup()
			_reinforce_in=1.34
			total+=_reinforcements.size()
func _lose_contact()->void:
	if breached:return
	alert=false;alerts_cleared+=1;_searching=false;_unseen=.0
	suspicion=.0;exposure=.0
	if not fortress:_reinforcements.clear()
	for f in foes:
		if f.hp<=0.:continue
		f.notice=.0;f.warning="";f.warning_left=.0;f.rush_left=.0;f.wind=.0;f.listen=1.44
		f.check_pos=f.pos;f.dwell=.25;f.prepared=false
		f.nav_left=.0;f.in_cover=false;f.locked=false;f.pattern="";f.sweep=false
		f.resist=.0;f.plan="";f.saw=false
	cue.emit("radio",.31,.94)

func _feed(dt:float)->void:
	if not alert or _searching:
		for i in door_times.size():door_times[i]=maxf(.0,door_times[i]-dt)
		return
	# Once the attacker has reached the last aisle, seal unused entrances
	# for the rest of the room. Retreating must never restart this queue.
	if breached and player.pos.z<=layout.exit.z+8. and not _reinforcements.is_empty():
		total-=_reinforcements.size()
		_reinforcements.clear()
		if kills>=total:
			_ending=true;_finish_wait=.18
	# One called rifleman covers an upper service walk. His reserve slot
	# is spent here instead of also appearing through a door downstairs.
	if breached and Plan.PERCHES.has(index) and foes.size()==_opening and not _reinforcements.is_empty() and _reinforce_in<=dt:
		assert(_reinforcements.front()=="marksman")
		_join(_reinforcements.pop_front(),Plan.PERCHES[index],_opening,-1)
		var upper:Dictionary=foes.back()
		_set_patrol(upper,0,0)
		upper.fixed=true;upper.perch=upper.pos;upper.released=true
		upper.wait=1.09
		_reinforce_in=1.27
		return
	var before:=foes.size()
	super._feed(dt)
	if before<foes.size():
		var f:Dictionary=foes.back()
		var slot:int=f.uid%_opening if fortress else (1 if f.pos.z> -27. else 4)
		_set_patrol(f,slot,0 if f.pos.x<0 else 1)
		if breached:f.reserve_guard=f.entry>=2 and f.kind not in ["blade","gunner"]
	if not _ending and kills>=foes.size() and _reinforcements.is_empty():_lose_contact()
func _patrol(f:Dictionary,dt:float)->void:
	Reaction.decay(f,dt)
	f.hit=maxf(.0,f.hit-dt)
	f.stun=move_toward(f.stun,.0,dt)
	f.listen=maxf(.0,f.listen-dt);f.dwell=maxf(.0,f.dwell-dt)
	if f.stun>0.:
		f.vel=Vector3.ZERO
		return
	var goal:Vector3=f.check_pos if f.listen>0. else paths[f.route][f.route_i]
	var dist:float=f.pos.distance_to(goal)
	var dir:=Vector3.ZERO
	var speed:float=1.42+.08*(f.uid%3)
	if f.listen>0.:speed=1.67 if _searching else 2.27
	if net.caller==int(f.uid)-1:
		orient(f,net.source-f.pos,5.33,dt)
		f.vel=f.vel.move_toward(Vector3.ZERO,dt*16.)
		f.action="transmit";f.amount=1.;f.phase=clampf(1.-net.remaining/net.window,.0,1.);f.pitch=-.21
		return
	if f.listen>0. and dist<(1.83 if _searching else 1.03):
		var reference:float=f.start_heading if f.heard else f.yaw
		f.yaw=rotate_toward(f.yaw,reference+sin(elapsed*3.+f.uid)*.78,.91*dt)
	elif f.dwell<=0. or f.listen>0.:
		if dist<.18:
			f.route_i=(f.route_i+1)%paths[f.route].size();f.dwell=1.18+.22*(f.uid%4)
		else:
			dir=steer(f,goal,dt)
			orient(f,dir,5.72 if f.listen>0. else 2.41,dt)
			speed*=clampf(forward(f).dot(dir),.0,1.)
	elif f.dwell<.83:
		orient(f,paths[f.route][f.route_i]-f.pos,2.92,dt)
	var prev:Vector3=f.pos
	f.vel=f.vel.move_toward(dir*speed,dt*9.)
	f.pos=space.slide(f.pos,f.vel*dt)
	f.vel=(f.pos-prev)/dt
	gait(f,dt)
	f.pitch=.0
func _wait_at_entry()->bool:
	# Continue quiet patrols. An inherited alarm must not consume its
	# warning or send the whole garrison to the lift before disembarkation.
	return inherited

func _enemy_tick(dt:float)->void:
	notice_left=move_toward(notice_left,.0,dt)
	_scan-=dt;_last_warn-=dt;blocked_drag=move_toward(blocked_drag,.0,dt)
	_siren=move_toward(_siren,.0,dt)
	flash_key=move_toward(flash_key,.0,dt)
	if lamp_on():_sweep_lights()
	_case(dt)
	_noise_age+=dt
	var firing:bool=stats.shot>_shot
	var muted:bool=firing and last_shot.get("suppressed",false)
	_shot=stats.shot
	if muted:net.shot(self,last_shot)
	if (firing and not muted) or _state in ["heavy","special","finisher","slash"]:
		_noise_age=.0;_contact=player.pos;_unseen=.0
		_trigger()
	net.tick(self,dt)
	if _scan<=.0:
		_detect(PERCEPTION)
		_scan+=PERCEPTION
	if breached:
		_engaged(dt)
		return
	if alert:
		if _unseen>.44 and _contact.is_finite() and _noise_age>.15 and _state not in ["heavy","special","finisher","slash"]:
			for f in foes:
				if not _ending and not f.munitions.is_empty():Tactics.Special.flight(self,f,dt)
			_search(dt)
		else:
			if _searching:
				_trigger()
				for f in foes:
					f.listen=.0;f.nav_left=.0;f.wait=maxf(f.wait,.18)
				low=false
			_searching=false
			super._enemy_tick(dt)
		return
	for i in foes.size():
		var f:=foes[i]
		if f.hp<=0.:_fallen(f,dt)
		elif i==knock:
			f.vel=Vector3.ZERO;f.action="restrained";f.phase=clampf(knock_time/GRAB,.0,1.)
		elif f.entry>=0:_emerge(f,dt)
		else:_patrol(f,dt)
# Alerted defenders retain their assignments after losing sight. Front
# elements probe angles around the last contact; the rear element guards a
# key turn until the attacker is close, engages it, or crosses its sector.
func _engaged(dt:float)->void:
	for f in foes:
		if not _ending and not f.munitions.is_empty():Tactics.Special.flight(self,f,dt)
	if _unseen>1.04 and elapsed>=_next_hunt:
		_next_hunt=elapsed+2.25
		net.probe(self,_contact)
	for f in foes:
		if f.hp<=0.:
			_fallen(f,dt)
			continue
		if _ending:continue
		if f.entry>=0:
			_emerge(f,dt)
			continue
		if f.reserve_guard and not f.released:
			var near:bool=f.pos.distance_squared_to(_contact)<(211. if f.boss else 294.)
			if near or f.hit>0. or f.saw or f.hp<f.max_hp or f.armor<f.max_armor or _contact.z<f.post.z+7.3:
				f.released=true;f.nav_left=.0;f.wait=maxf(f.wait,.24)
			else:
				_guard_sector(f,dt)
				continue
		Tactics.tick(self,f,dt)

func _guard_sector(f:Dictionary,dt:float)->void:
	Reaction.decay(f,dt)
	f.wait=move_toward(f.wait,.0,dt)
	var goal:Vector3=f.post
	var delta:Vector3=goal-f.pos
	var stride:=Vector3.ZERO
	if delta.length_squared()>.83:
		stride=steer(f,goal,dt)*(2.19 if f.boss else 2.85)
	var at:Vector3=f.pos
	f.vel=f.vel.move_toward(stride,dt*14.)
	f.pos=space.slide(at,f.vel*dt)
	f.vel=(f.pos-at)/dt
	if stride.length_squared()>.01:
		orient(f,stride,7.,dt)
		gait(f,dt)
	else:
		var face:Vector3=(_contact-f.pos).normalized().rotated(Vector3.UP,.26*sin(elapsed*1.66+f.uid))
		orient(f,face,4.7,dt)
		f.action="aim" if f.hand!="knife" else "guard"
		f.phase=.62;f.amount=1.
	f.pitch=.0

# After losing line of sight use the last witnessed position, never
# the current hidden player position. Finish committed attacks first.
func _search(dt:float)->void:
	if not _searching:net.split(self,_contact)
	for f in foes:
		if f.hp<=0.:
			_fallen(f,dt)
			continue
		if f.entry>=0:
			_emerge(f,dt)
			continue
		if f.warning!="" or f.rush_left>0. or f.recovery>0. or f.stun>0.:
			Tactics.tick(self,f,dt)
			continue
		if not _searching or f.listen<=.0:
			var bearing:Vector3=_contact-f.pos
			f.start_heading=atan2(-bearing.x,-bearing.z)
			f.check_pos=f.sector if f.sector.is_finite() else _contact
			f.heard=true;f.listen=SEARCH_TIME+.5;f.dwell=.0;f.nav_left=.0
			f.notice=.0;f.saw=false;f.pitch=.0
			f.in_cover=false;f.depth=.0;f.seek_time=.0
			f.sight=.0;f.sidestep=.0;f.free_time=.0
		_patrol(f,dt)
	_searching=true
func _case(dt:float)->void:
	case_timer=move_toward(case_timer,.0,dt)
	ringing=move_toward(ringing,.0,dt)
	casting=maxf(.0,casting-dt)
	if throwing<=0.:return
	if throwing>FLIGHT:
		if (alert and not _searching) or _state!="" or knock>=0:
			casting=.0;throwing=.0;case_timer=.0
			return
		arc_start=player.pos+Vector3.UP*(1.3-.444*tuck)
		arc_start+=Vector3(-.246,.0,-.515).rotated(Vector3.UP,player.yaw)
		case_pos=arc_start
	throwing=maxf(.0,throwing-dt)
	if throwing>FLIGHT:return
	var t:=1.-throwing/FLIGHT
	case_pos=arc_start.lerp(arc_end,t)+Vector3.UP*(4.*t*(1.-t)*1.38)
	if throwing>0.:return
	ringing=1.13;stats.lures+=1
	cue.emit("case1",.91,.84);cue.emit("bounce",.72,1.1)
	var best:=11.4
	var nearest:Dictionary={}
	for f in foes:
		if f.hp<=.0:continue
		var d:float=f.pos.distance_to(arc_end)
		if not space.can_shoot(f.pos,arc_end):d*=1.45
		if d<best:best=d;nearest=f
	if nearest.is_empty() or (alert and not _searching) or nearest.uid==net.caller+1:return
	nearest.listen=4.31
	nearest.check_pos=arc_end
	nearest.dwell=.0
	nearest.start_heading=atan2(nearest.pos.x-arc_end.x,nearest.pos.z-arc_end.z)
	nearest.nav_left=.0
	nearest.notice=minf(nearest.notice,.12)
	nearest.heard=true
func toss(direction:Vector3)->void:
	if haul.active() or case_timer>0. or _ending or knock>=0 or (alert and not _searching) or _state!="":return
	arc_start=player.pos+Vector3.UP*(1.32-.42*tuck)
	var v:=Vector3(direction.x,.0,direction.z).normalized()
	if v.is_zero_approx():v=forward(player)
	var r:=clampf(1.4/maxf(.1,-direction.y),2.84,11.8)
	var cross:=space.first_hit(player.pos,player.pos+v*r,true)
	var actual:Vector3=space.slide(player.pos,cross-player.pos)
	# A thrown shell can pass over a low barricade. A tall wall stops it.
	var outside:Vector3=space.first_hit(player.pos,player.pos+v*r,false)
	if player.pos.distance_to(outside)>player.pos.distance_to(cross)+.48:
		var candidate:Vector3=outside-v*.48
		if space.clear(candidate):actual=candidate
	arc_end=actual+Vector3.UP*.062
	case_pos=arc_start;throwing=WINDUP+FLIGHT;casting=.46;case_timer=CASING_COOLDOWN
	cue.emit("gear",.4,1.23)

func at_terminal()->int:
	if fortress or power>=0:return -1
	for i in READERS.size():
		var p:Vector3=READERS[i]
		if player.pos.distance_to(p)<1.88 and space.can_cut(player.pos,p):return i
	return -1
func behind()->int:
	if haul.active() or alert or knock>=0 or _ending:return -1
	var best:=1.92
	var index_behind:=-1
	for i in foes.size():
		var f:=foes[i]
		if f.hp<=.0 or f.entry>=0:continue
		var dir:Vector3=player.pos-f.pos
		if dir.length()>=best or forward(f).dot(dir.normalized())>-.35:continue
		if not space.can_cut(player.pos,f.pos):continue
		index_behind=i;best=dir.length()
	return index_behind
func exit_point()->Vector3:
	if not fortress:return EXIT
	if index==10 and boss>=0:return foes[boss].pos
	return layout.exit
func gate_near()->bool:
	var p:=exit_point()
	return player.pos.distance_to(p)<1.82 and space.can_cut(player.pos,p)
func at_exit()->bool:
	if breached:return false
	if not fortress:return power>=0 and player.pos.distance_to(EXIT)<1.83 and space.can_cut(player.pos,EXIT)
	if index==10 and (boss<0 or foes[boss].hp>0. or foes[boss].death_age<.35):return false
	return (not alert or (_searching and _unseen>=1.2)) and gate_near()
func prompt()->String:
	if _ending or won or lost or knock>=0:return ""
	if haul.active():return "" if haul.lowering else "放下守卫"
	if at_exit():return TASK[index-6] if fortress else "穿过北门"
	var reader:=at_terminal()
	if reader>=0:return "关掉探照灯" if reader==0 else "切断增援通讯"
	if _state in ["","reload"]:
		if behind()>=0:return "无声制服"
		if not alert and haul.closest(self)>=0:return "拖动守卫"
	return ""
func use()->void:
	if _ending or won or lost or knock>=0:return
	if haul.active():
		haul.release(self);return
	if at_exit():
		wall.release(self)
		player.vel=Vector3.ZERO
		escaped=true;won=true
		return
	var r:=at_terminal()
	if r>=0:
		power=r
		if r==1:_reinforcements.clear()
		else:lit=false;exposure=.0
		flash_key=2.3
		cue.emit("scan_ok",.89,.952 if r==0 else 1.03);cue.emit("chime",.42,1.06)
		return
	var i:=behind()
	if i>=0 and _state in ["","reload"]:
		wall.release(self)
		knock=i;knock_time=.0;casting=.0
		_bank_reload()
		_state=""
		_time_left=.0
		player.vel=Vector3.ZERO
		foes[i].listen=.0;foes[i].vel=Vector3.ZERO
		cue.emit("cloth",.63,1.21)
	elif i<0:take_body()

func brace()->void:
	if not haul.active() and knock<0 and casting<=.0:super.brace()

func take_body()->void:
	if haul.active():haul.release(self);return
	if knock>=0 or _state not in ["","reload"] or alert or player.hp<=0. or won or lost:return
	var i:=haul.closest(self)
	if i>=0:
		wall.release(self)
		if not haul.begin(self,i):blocked_drag=1.5

func _fallen(foe:Dictionary,dt:float)->void:
	if haul.index==foe.uid-1:return
	if foe.get("descending",false):
		# A severed rappel finishes on the floor below, including in the
		# defeat hold when the last shot catches this actor in midair.
		foe.pos.y=maxf(.0,foe.pos.y-(5.6+19.6*foe.death_age)*dt)
		if foe.pos.y<=.0:foe.descending=false
	if alert and not _searching:foe.reported=true
	super._fallen(foe,dt)
	if foe.get("subdued",false):foe.action="death"

func _controls(dt:float)->void:
	if haul.active():
		if _has_press("dodge") or _has_press("attack") or _has_press("switch") or _held.get("attack",false) or aiming:
			haul.release(self,true)
		else:
			_buffer.clear()
			return
	if knock>=0:
		_buffer.clear()
		return
	super._controls(dt)
func _drive(dt:float)->void:
	if haul.active():
		tuck=.0;haul.advance(self,dt)
		return
	if knock>=0:
		var f:=foes[knock]
		knock_time+=dt
		var dir:Vector3=player.pos.direction_to(f.pos)
		orient(player,dir,19.,dt)
		player.pos=space.slide(player.pos,dir*maxf(0.,player.pos.distance_to(f.pos)-.858)*minf(1.,dt*17.))
		orient(f,dir,5.9,dt)
		player.action="restrain"
		player.phase=clampf(knock_time/GRAB,.0,1.)
		tuck=move_toward(tuck,.0,dt*5.7)
		player.pitch=.0
		if knock_time>=GRAB:
			f.hp=.0;f.action="death";f.phase=.0
			f.fall_axis=Reaction.fall_axis(space,f,dir)
			f.death_age=.155;f.phase=f.death_age/.69;f.vel=Vector3.ZERO
			kills+=1
			# The checkpoint respawns the original patrol only.
			if not fortress and knock<ROUTES.size():stealth_count|=1<<knock
			f.subdued=true;f.armor=.0;f.hand="none"
			stats.quiet+=1
			knock=-1
			cue.emit("pat",.58,.82)
		return
	var crouching:=not wall.active() and low and (not alert or _searching) and not aiming and _state in ["","reload","switch"]
	tuck=move_toward(tuck,float(crouching),dt*5.4)
	var before:=movement
	if crouching:movement*=.456
	super._drive(dt)
	movement=before
	if crouching and _state=="":
		if player.hand=="knife" and before.length_squared()>.001:orient(player,Vector3(before.x,.0,before.y),30.,dt)
		player.action="guard";player.amount=1.;player.phase=.66
func _cover_pose(dt:float)->void:
	super._cover_pose(dt)
	if tuck>.0 and not wall.active():player.cover_weight=maxf(tuck*.94,player.cover_weight)
