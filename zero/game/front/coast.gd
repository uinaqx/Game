## A night watch and two landings. All timings live on Operation's 60 Hz clock.
## A sighting belongs to one actual guard, including when a save omits bodies.
extends RefCounted
const Optics=preload("res://combat/sim_targets.gd")
const Sight=preload("res://cast/op_sight.gd")
const Kit=preload("res://combat/loadout.gd")
const Motor=preload("res://front/motor_pool.gd")
const UP:=Vector3.UP
const PAIRS:=[[0,1],[6,7]]
const RANGE:=155.
const TURRET:=Vector3(0,2.1,0)
signal blast(position:Vector3,size:float,kind:String)

var site:=0
var platoon
var tanks:Array[Dictionary]=[]
var shells:Array[Dictionary]=[]
var ambulance_z:=.0
var speed:=.0
var pair:=0
var doubles:=0
var alarm:=false
var history:=false
var synced:=-1
var assigned:=-1
var ready:=false
var locked:=.0
var delay:=.0
var _timer:=.0
var _paired:=[-1.,-1.]
var _sources:=[-1,-1]
var _sight:=Optics.new()
var _responding:=false
var _clock:=.0
var _rhythm:=.0
var aid
var observer:=false
var flight
var _benefit:=false
var _swapped:=false
var _watch:=.0
var _side_attack:=false
var _spoke_relay:=false
var _hand:=0
var _warning:=false
var _told:=false
var _pilot_shots:=0
var _partner_shots:=0
var _break:=.0
var _flash:=.0
var _learned:=false
var _withdraw:=false
var support_cd:=.0
var marked:=-1
var incoming:=.0
var hits:=0
var route_time:=.0
var tip:=""
var tip_left:=.0
var _alternate:=false
var _warning_sounded:=false

func setup(s,check:Dictionary,prior:Dictionary)->void:
	site=s.index
	set_history(prior)
	_clock=float(check.get("seconds",0.))
	route_time=float(check.get("route_time",0.))
	pair=clampi(int(check.get("pair",2 if s.task>0 else 0)),0,2)
	doubles=clampi(int(check.get("doubles",0)),0,2)
	if site==20:alarm=bool(check.get("alarm",false))
	ambulance_z=float(check.get("van",1. if site==20 else 7.))
	if site==20:
		for f in s.foes:
			if f.ticket in [0,1,6,7]:
				f.hand="sniper"
				# A held centre hit works even on the hardest setting.
				f.hp=minf(100.,f.hp)
				f.max_hp=f.hp
		if s.task==0 and not alarm:
			for f in s.foes:
				f.action="aim" if f.kind=="marksman" else "guard"
				f.phase=.7
	else:
		if site==21:
			aid=preload("res://front/road_aid.gd").new()
			aid.setup(s,check)
		platoon=load("res://front/platoon.gd").new()
		platoon.setup(s,check)
		for i in (1 if site==21 else 2):
			var down:bool=(int(check.get("armor",0))&(1<<i))!=0
			var a:float=float(check.get("age%d"%i,_clock))
			tanks.append({"down":down,"age":a,"aim":Vector3(-17.,.1,-51.-i*47.),
				"flash":.0,"cool":2.4+i*2.1,"slot":i,"lock":.0,"heat":.0})
		if site==22:
			flight=preload("res://front/intercept.gd").new()
			if s.task==2:flight.restore(check)
		s.space.rolling.resize(tanks.size()*2)
		_armor_surfaces(s)
	if not check.is_empty():
		# Convoy and mechanism resume at a shared position, including when the
		# whole room is rebuilt for a quality change.
		s._since_mark=route_time
		s.complete=objective_met(s)
		if s.complete:cover_exit(s)
	s.stats.air_defense=int(flight!=null and flight.route in ["guns","signal"])
	s.stats.paired_hits=doubles
	s.stats.armor_calls=0
	s.stats.armor_destroyed=tanks.filter(func(t):return t.down).size()
	s.stats.near_shells=0
	s.stats.saved_vans=(1 if site==20 else 2) if s.complete else 0
	if s.kills==s.total and not s.complete:
		s.clear_floor=false
		s.won=false
		s._ending=false

func set_history(prior:Dictionary)->void:
	if site==20:return
	synced=clampi(int(prior.get("doubles",-1)),-1,2)
	history=synced>=0
	observer=site==22 and prior.get("observer",false)
	alarm=prior.get("alarm",false)==true

# A case rifle temporarily occupies a main slot, never a fifth one. Keep
# the stowed equipment in the campaign dictionary, not on another actor.
static func issue(data:Dictionary)->Dictionary:
	var kit:=data.duplicate(true)
	if "sniper" not in kit.slots:
		kit.magazines.erase(kit.slots[3])
		kit.slots[3]="sniper"
		kit.magazines.sniper=[5,.0,.0]
	kit.hand="sniper"
	kit.gun="sniper"
	return kit

static func stow(data:Dictionary,kit:Dictionary)->Dictionary:
	if "sniper" in data.get("slots",[]) or "sniper" not in kit.get("slots",[]):return kit
	var saved:=kit.duplicate(true)
	var held:String=data.slots[3]
	# If a player already picked up a replacement, the stowed rifle
	# must not duplicate the weapon they just chose.
	if held in saved.slots:held=data.slots[2]
	if held in saved.slots:return kit
	saved.magazines.erase("sniper")
	saved.slots[saved.slots.find("sniper")]=held
	saved.magazines[held]=data.magazines[held].duplicate()
	if saved.gun=="sniper":saved.gun=held
	if saved.hand=="sniper":saved.hand=held
	return saved

func lookout()->bool:
	return site==20 and pair<2

func hold_posts()->bool:
	return lookout() and not alarm

func keep_back(s,row:Dictionary)->bool:
	if site==22 and row.sector==4:
		# A visible squad guards the east ramp. The ship's siren sends
		# them across the apron. They can be engaged well before that.
		var f:Dictionary=s.foes[row.actor]
		if f.hp<f.max_hp or s._team_gap(f.pos)<17.:return false
		if s.task<2:return true
		return route_time<.28+float(row.slot-23)*.38
	return false

func take_guard(s,f:Dictionary,dt:float)->bool:
	if hold_posts():
		f.vel=Vector3.ZERO
		f.phase=.58+.08*sin(_clock*1.3+f.uid)
		f.yaw=f.seat_yaw+.17*sin(_clock*.67+float(f.uid))
		f.hit=move_toward(f.hit,.0,dt)
		return true
	if platoon and not f.standby:
		# Keep this marker off stealth, tutorial and two-person missions.
		if not f.has("aim_section"):
			f.aim_section=-1
			f.reconsider=.0
			f.aim_ally=false
			s.Tactics.Move.prepare(s,f)
	return false

func window(s,seat:int)->Vector3:
	if alarm:
		for i in PAIRS[pair]:
			var unit:=_actor(s,i)
			if unit>=0:return s.foes[unit].pos
	return s.layout.stations[0][seat] if pair==0 else s.layout.relay[seat]

func _actor(s,ticket:int)->int:
	var row:Dictionary=s.roster[ticket]
	var actor:int=row.get("actor",-1)
	return actor if s._live(actor) else -1

func objectives(s)->Array[int]:
	var out:Array[int]=[]
	if lookout():
		for ticket in PAIRS[pair]:
			var actor:=_actor(s,ticket)
			if actor>=0:out.append(actor)
	return out

func _assign(s,i:int)->void:
	_responding=false
	delay=.0
	assigned=i
	ready=false
	locked=.0
	s.ally.mark=-1
	s.partner.resume(s)
	if i<0:return
	# Choose a neighbouring firing slot, away from the player's own barrel.
	_hand=1 if s.player.pos.x<.4 else 0
	s.cue.emit("net_up",.69,1.12)

func _instruction(text:String,span:=2.5)->void:
	if tip==text and tip_left>.25:return
	tip=text
	tip_left=span

func label(s)->String:
	if site==20:
		if not lookout():
			if s.task==1:return "和邵宁升起道闸"
			return "等七号车过闸" if not s.complete else "乘货梯去桥头"
		if alarm:return "阻止哨兵向车道开火"
		if pair>0 and s.player.pos.z> -27.:return "转移到瞭望室两侧"
		if s.partner.local:return "两人同时射击蓝灯哨" if pair else "两人同时射击红灯哨"
		if assigned>=0:return "打另一名哨兵" if ready else "等邵宁找到射界"
		return "标出一名蓝灯哨兵" if pair else "标出一名红灯哨兵"
	if aid and aid.haul.active():return "把小陆拖到医护员身边"
	if s.complete:return "到隧道口接过终端" if site==21 else "上山去雷达站"
	if s.task==0:return "去左侧绞盘拖开废车" if site==21 else "去白塔对面放下阻拦网"
	if not clear_armor():return "指引炮火摧毁装甲车"
	if s.task==1:return "给车队放下应急桥板" if site==21 else "去左舷解缆"
	if flight and flight.can_hit() and flight.mark<.0:return "击退海面上的直升机"
	return "掩护车队通过断桥" if site==21 else "掩护渡轮离岸"

func command(s,seat:int,eye:Vector3,ray:Vector3)->bool:
	if s.player.hp<=.0 or s.lost or s.rescue_time>.0:return false
	if site==20:
		if not lookout() or alarm or s.partner.local:return false
		if s.ally.down:return false
		var mark:int=s.partner._mark(s)
		if mark>=0 and mark in objectives(s):
			_assign(s,mark if mark!=assigned else -1)
			return true
		if assigned>=0:_assign(s,-1)
		_instruction("瞄准灯下的哨兵，再按指令")
		return true
	if flight and flight.command(s,seat,eye,ray):return true
	if clear_armor():return false
	if not eye.is_finite():return false
	var choice:=reticle(s,eye,ray)
	if choice<0:return false
	if support_cd>.0:
		_instruction("火力组正在重新装填",1.35)
		return true
	var t:Dictionary=tanks[choice]
	var at:=tank_center(t)
	if not visible(s,eye,at):
		_instruction("看不清炮塔，换个位置",1.65)
		return true
	marked=choice
	incoming=1.06 if observer and choice==1 else 1.8
	support_cd=3.3 if observer else 6.2
	s.stats.armor_calls+=1
	s.cue.emit("net_reply",.9,.97)
	s.event.emit("tank")
	return true

func _warning_now(s)->void:
	if not lookout() or alarm:return
	alarm=true
	_assign(s,-1)
	s.cue.emit("alarm",.65,.91)
	s.event.emit("alarm")
	for f in s.foes:
		if f.hp>.0 and f.kind=="marksman":
			f.wait=1.35
			f.action="guard"
			f.nav_left=.0

func fallen(s,f:Dictionary,how:String,hit:Dictionary)->void:
	# A ground force has an evacuation objective. Ending combat before
	# that clock completes would also make a cannon shell harmless.
	if s.kills==s.total and not s.complete and s.rescue_time<=.0:
		s._ending=false
		s._finish_wait=.0
	if not lookout() or f.ticket not in PAIRS[pair]:return
	var seat:=1 if how=="support" else 0
	var member:int=PAIRS[pair].find(f.ticket)
	_sources[member]=seat
	_paired[member]=_clock if hit.get("weapon","")=="sniper" else -10.
	if not alarm and _timer<=.0:_timer=pair_window(s)

func pair_window(s)->float:
	return [.98,.74,.51][s.difficulty] if s.partner.local else .46

func _double(s)->void:
	var together:bool=not alarm and absf(_paired[0]-_paired[1])<pair_window(s)+.001 and minf(_paired[0],_paired[1])>=.0 and _sources[0]!=_sources[1]
	if together:
		doubles+=1
		s.stats.paired_hits=doubles
		s.cue.emit("net_reply",.62,1.16)
		if pair==0:s.event.emit("double")
	elif not alarm:_warning_now(s)
	_timer=.0
	_sources=[-1,-1]
	_paired=[-1.,-1.]
	_assign(s,-1)
	pair+=1
	if pair==1:
		s.event.emit("watch_checkpoint")
		return
	s._finish_station()
	if not alarm:s.event.emit("search")

func _trigger(s,report:Dictionary,seat:int)->void:
	if not lookout() or alarm or report.is_empty():return
	var choice:int=report.get("target",-1)
	if choice>=0 and choice<s.foes.size() and s.foes[choice].ticket in PAIRS[pair]:
		if seat==0 and ready and not s.partner.local and s._live(assigned) and assigned!=choice:
			# The original marksman fires only after seeing the player's
			# actual hit. No hit through a wall and no transfer to a new target.
			_responding=true
			delay=.085
		if _timer<=.0:_timer=pair_window(s)
	elif not report.get("suppressed",false):
		_warning_now(s)

func _spotters(s,dt:float)->void:
	if s.stats.shot>_pilot_shots:
		_pilot_shots=s.stats.shot
		_trigger(s,s.last_shot,0)
	if s.stats.partner_shots>_partner_shots:
		_partner_shots=s.stats.partner_shots
		_trigger(s,s.ally.last_shot,1)
	if not lookout():return
	if s.partner.local and assigned>=0:_assign(s,-1)
	if _timer>.0:
		_timer-=dt
		if _timer<=.0 and not objectives(s).is_empty():_warning_now(s)
	if objectives(s).is_empty():_double(s)
	elif not alarm:
		var p:Vector3=s.player.pos
		if (p.z<(-22. if pair==0 else -67.)) or (s.partner.local and s.ally.pos.z<(-22. if pair==0 else -67.)):_warning_now(s)
	if pair==1 and not alarm:
		_watch=maxf(.0,_watch-dt)
		if _watch<=.0:
			_watch=.1
			for f in s.foes:
				if f.sector_id!=1 or f.hp<=.0:continue
				for actor in ([s.player,s.ally] if s.partner.local else [s.player]):
					if actor.hp>.0 and actor.pos.distance_squared_to(f.pos)<15.21 and visible(s,f.pos+UP*1.39,actor.pos+UP*1.19):
						_warning_now(s)
						break
				if alarm:break
	if pair==1 and not alarm and not _spoke_relay and s.player.pos.z< -22.:
		_spoke_relay=true
		s.event.emit("relay")

# Reserve an exact line of fire. An actor between the muzzle and the
# assigned observer invalidates it, just like an intervening wall or smoke.
func _line(s,foe:Dictionary)->Dictionary:
	var a:Dictionary=s.ally
	var start:Vector3=a.pos+UP*1.41
	var muzzle:Vector3=a.pos+Sight.muzzle(a.hand,a.pitch).rotated(UP,a.yaw)
	if s.space.cast(start,muzzle).zone!="miss" or s.smoke.blocks(a.pos,foe.pos):return {}
	_sight.clear()
	var at:Vector3=_sight.pose(foe).sternum
	if muzzle.distance_to(at)>RANGE:return {}
	var hero:Vector3=s.player.pos+UP*1.34
	if Geometry3D.get_closest_point_to_segment(hero,start,at).distance_squared_to(hero)<.295:return {}
	var hit:=_sight.trace(s.space,s.foes,muzzle,at+(at-muzzle).normalized())
	if hit.target!=assigned:return {}
	hit.merge({"weapon":"sniper","origin":muzzle,"partner":true,"secondary":true,
		"armor":false,"armor_damage":0.,"damage":.0,"killed":false,"staggered":false,"broken":false})
	return hit

func assist(s,partner,dt:float)->bool:
	if partner.local:return false
	var a:Dictionary=s.ally
	if not hold_posts():
		# Finish the cover shot before shouldering a short weapon.
		if site==20 and pair==2 and not _swapped and a.ready_at<=a.clock and a.reload<=.0:
			_swapped=true
			if a.hand=="sniper":
				for gun in ["rifle","lmg","smg","shotgun"]:
					if gun in a.loadout:
						partner._manual._equip(a,gun)
						a.ready_at=a.clock+.33
						break
		return false
	var pose:bool=pair==0 or s.player.pos.z< -29.
	if assigned>=0 and not s._live(assigned):_assign(s,-1)
	if assigned<0:_hand=1 if s.player.pos.x<.4 else 0
	var at:=window(s,_hand)
	var goal:Vector3=at if pose or assigned>=0 else s.player.pos+Vector3(1.6,0.,1.5)
	if not s.space.clear(goal):goal=s.player.pos
	if a.hand!="sniper" and ("sniper" in a.loadout or a.loadout.is_empty()):
		partner._manual._equip(a,"sniper")
		a.ready_at=a.clock+.22
	partner._walk(s,goal,dt)
	partner._fire._magazine(s,dt)
	var tracked:bool=assigned>=0
	var look:Vector3=s.foes[assigned].pos if tracked else s.foes[_actor(s,PAIRS[pair][_hand])].pos if _actor(s,PAIRS[pair][_hand])>=0 else goal+Vector3.FORWARD*12.
	if a.vel.length_squared()>1.:look=a.pos+a.vel
	var delta:Vector3=(look-a.pos).slide(UP)
	s.orient(a,delta,9.,dt)
	a.pitch=move_toward(a.pitch,atan2(-.12,maxf(.4,delta.length())),dt*3.)
	a.in_cover=false
	a.scan=.0
	var ok:bool=tracked and a.hand=="sniper" and a.pos.distance_to(at)<.91 and a.vel.length()<.36 and a.ammo>0 and a.reload<=.0 and a.ready_at<=a.clock and s.forward(a).dot(delta.normalized())>.997
	if ok and not _responding:
		if locked<=.0 or locked>.29 and fposmod(a.clock,.12)<dt:ok=not _line(s,s.foes[assigned]).is_empty()
	var previous:=ready
	locked=locked+dt if ok else .0
	ready=locked>=.27
	if ready and not previous:
		s.event.emit("lock")
		s.cue.emit("net_reply",.39,1.18)
	if _responding:
		delay-=dt
		if delay<=.0:
			_responding=false
			if ok:
				var shot:=_line(s,s.foes[assigned])
				if not shot.is_empty():
					a.ammo-=1
					a.magazines.sniper[0]=a.ammo
					a.ready_at=a.clock+1.04
					a.shot_age=.0
					_break=1.04
					partner._fire.rounds.append(shot)
					partner._fire.resolve_partner(s,shot,115.,43.)
				else:_warning_now(s)
	_break=maxf(.0,_break-dt)
	if a.reload>.0:
		a.action="reload";a.phase=1.-a.reload/maxf(.01,a.reload_full)
	elif _break>.0:
		a.action="shoot";a.phase=1.-_break/1.04
	elif a.vel.length_squared()>1.:
		a.action="carry";a.phase=fposmod(a.clock*.35,1.)
	else:
		a.action="aim";a.phase=.71
	a.amount=clampf(a.vel.length()/6.,.0,1.) if a.action=="carry" else 1.
	return true

func blocked(s)->bool:
	return site>=21 and s.task==1 and not clear_armor()

func clear_armor()->bool:
	for t in tanks:
		if not t.down:return false
	return true

func tank_center(t:Dictionary)->Vector3:
	return Motor.tank_at(site,t.slot,t.age)+TURRET

func _armor_surfaces(s)->void:
	s.space.airborne=flight!=null and flight.can_hit()
	if s.space.airborne:s.space.flight_frame=flight._air
	for t in tanks:
		var at:=tank_center(t)
		var slot:int=t.slot*2
		s.space.rolling[slot]=AABB(at-Vector3(1.585,1.98,3.02),Vector3(3.17,1.48,6.04))
		s.space.rolling[slot+1]=AABB(at-Vector3(1.23,.51,1.4),Vector3(2.46,.98,2.8))

func visible(s,origin:Vector3,at:Vector3)->bool:
	if not origin.is_finite() or not at.is_finite():return false
	return s.space.cast(origin,at).zone=="miss" and not s.smoke.blocks(origin.slide(UP),at.slide(UP))

# The player can tag the visible turret or hull. A gun across a roof or
# behind a truck doesn't count as seen just because it projects on screen.
func reticle(s,origin:Vector3,ray:Vector3)->int:
	if not origin.is_finite() or not ray.is_finite():return -1
	var best:=INF
	var which:=-1
	for t in tanks:
		if t.down:continue
		var p:=tank_center(t)
		var along:float=ray.dot(p-origin)
		if along<=.0 or along>155.:continue
		var side:Vector3=origin+along*ray-p
		var scaled:=side*Vector3(.43,.55,.23)
		if scaled.length_squared()>1.4 or along>=best:continue
		best=along
		which=t.slot
	return which

# Ordinary weapons won't destroy heavy armour. Hitting the sight can still
# interrupt the crew long enough to cross the open service road.
func _on_round(s,shot:Dictionary)->void:
	if flight and shot.has("airframe"):
		flight.contact(s,shot)
		return
	if not shot.has("machine") or shot.target>=0:return
	var t:Dictionary=tanks[shot.machine]
	if t.down:return
	if _flash<=.0:
		blast.emit(shot.point+shot.normal*.07,.8,"hit")
		s.cue.emit("hardplate",.52,.84)
		_flash=.13
	if not shot.turret:return
	t.heat+=1. if shot.weapon=="sniper" else .17
	if t.heat>=.98:
		t.heat=.0
		t.lock=.0
		t.cool=maxf(t.cool,2.55)
		if not _learned:
			_learned=true
			_instruction("炮塔暂时停了，瞄准它呼叫火力",3.8)

func _salvo(s,dt:float)->void:
	support_cd=maxf(.0,support_cd-dt)
	if marked<0:return
	var t:Dictionary=tanks[marked]
	var at:=tank_center(t)
	var prev:=incoming
	incoming=maxf(.0,incoming-dt)
	if prev>.85 and incoming<=.85:s.cue.emit("launch",.8,.86)
	if incoming>.0:return
	var which:=marked
	marked=-1
	t.down=true
	t.lock=.0
	t.flash=.0
	blast.emit(at+UP*.32,7.4,"armor")
	s.cue.emit("blast",1.28,.77)
	s.cue.emit("tankshot",.7,1.18)
	hits+=1
	s.stats.armor_destroyed+=1
	# Armour is outside the playable lane. The blast can suppress units
	# along its edge, never affect the ambulance on the opposite road.
	for f in s.foes:
		if f.hp>.0 and f.pos.distance_squared_to(at)<160. and s.space.cast(at,f.pos+UP*1.2).zone=="miss":
			f.wait=maxf(f.wait,2.55)
			f.pressure=1.55
	if clear_armor():s.event.emit("broken")
	else:s.event.emit("clear_lane" if which==0 else "rear")
	if s.task>=1:s.event.emit("rescue_checkpoint")

func _gun(s,t:Dictionary,dt:float)->void:
	if t.down:return
	t.age+=dt
	t.flash=maxf(.0,t.flash-dt*5.2)
	t.cool=maxf(.0,t.cool-dt)
	if t.age<5.5 or _withdraw:return
	if observer and t.slot==1 and s.task>=1 and not _benefit:
		_benefit=true
		t.cool=maxf(7.5,t.cool)
		t.lock=.0
		s.event.emit("observer")
		s.cue.emit("net_up",.58,1.12)
		blast.emit(tank_center(t)+UP*.44,1.74,"strike")
		return
	var at:=tank_center(t)
	var hero:Vector3=s.player.pos
	if t.lock>.0:
		t.lock=maxf(.0,t.lock-dt)
		if t.lock>.0:return
		var aim:Vector3=t.aim
		var mouth:=at+at.direction_to(aim)*3.94
		var hit:Dictionary=s.space.cast(at,aim)
		if hit.zone!="miss":aim=hit.point
		var travel:=clampf(at.distance_to(aim)/75.,.32,1.08)
		t.flash=1.
		t.cool=[6.3,5.1,4.2][s.difficulty]+.25*t.slot
		shells.append({"origin":mouth,"at":aim,"time":travel,"span":travel,"slot":t.slot,"radius":4.9})
		s.cue.emit("tankshot",.93,1.03 if t.slot==0 else .9)
		return
	if t.cool>.0 or s.rescue_time>.0:return
	if t.slot==1 and hero.z> -61. and s.task==0:return
	var victim:Dictionary=platoon.fire.choose(s,platoon.troops,at,76.,t.slot+int(t.age),true)
	if victim.is_empty():
		t.cool=.57
		t.aim=Vector3(-13.,.2,at.z)
		return
	t.assigned_uid=victim.uid
	var start:Vector3=victim.pos
	var contact:Vector3=start+(victim.vel*.18).limit_length(1.2)+UP*.12
	if not s.space.clear(contact.slide(UP)):contact=start+UP*.15
	t.aim=contact
	t.lock=[2.35,1.83,1.47][s.difficulty]
	s.cue.emit("warn",.47,.69)

func _impact(s,m:Dictionary)->void:
	var at:Vector3=m.at
	var start:Vector3=m.origin
	blast.emit(at,5.1,"shell")
	s.cue.emit("blast",.89,.94)
	var near:=false
	for side in 2:
		var p:Dictionary=s.player if side==0 else s.ally
		if p.hp<=.0 or p.get("down",false) or p.pos.distance_to(at)>6.5:continue
		near=true
		var power:=1.-smoothstep(1.25,m.radius,p.pos.distance_to(at))
		if power<.01:continue
		var from:=at+UP*.21+at.direction_to(start)*.13
		if s.space.cast(from,p.pos+UP*.87).zone!="miss":continue
		var value:float=power*m.get("power",44.)
		if side==0:s.incoming({"pos":start},value,true)
		else:s.partner.receive(s,value,start)
	if near:s.stats.near_shells+=1
	if platoon:platoon.splash(s,at,m.radius,m.get("power",44.),start)

func _front(s,dt:float)->void:
	if s.stats.shot>_pilot_shots:
		_pilot_shots=s.stats.shot
		_on_round(s,s.last_shot)
	if s.stats.partner_shots>_partner_shots:
		_partner_shots=s.stats.partner_shots
		_on_round(s,s.ally.last_shot)
	_flash=maxf(.0,_flash-dt)
	_salvo(s,dt)
	for t in tanks:_gun(s,t,dt)
	if flight and s.task==2 and (not s.complete or flight.pictured()):flight.tick(s,dt)
	_armor_surfaces(s)
	for i in range(shells.size()-1,-1,-1):
		var m:Dictionary=shells[i]
		m.time-=dt
		if m.time<=.0:
			shells.remove_at(i)
			_impact(s,m)
	platoon.tick(s,dt)
	if aid:aid.tick(s,dt)
	if site==22 and s.task==2 and not _side_attack:
		_side_attack=true
		if s.foes.any(func(f):return f.sector_id==4 and f.hp>.0):s.event.emit("east")
	if site==21 and not _told and _clock>12. and history and s.task==0:
		_told=true
		s.event.emit("late" if alarm or synced<2 else "safe")
	if not clear_armor() and not _warning and s.task==1 and route_time>4. and marked<0:
		_warning=true
		if site==21:s.event.emit("under")
	if site==21 and s.task==1 and not _warning_sounded and ambulance_z< -87.:
		_warning_sounded=true
		s.event.emit("rush")

# Cable tension, an opening boom and the bridge leaves have physical time.
# The driver brakes before each one and waits if the gun has the road covered.
func _convoy(s,dt:float)->void:
	var goal:=-91.5 if site==20 else -38.
	var rate:=11.4 if site==20 else 8.6
	if site==20:
		if s.task==2 and route_time>2.:goal=-185.
		elif alarm and s.task==0:goal=-19.
	else:
		if history and (alarm or synced<2):
			rate=6.45
			if _clock<3.6:goal=7.
		if s.task>=1 and (s.task==2 or route_time>2.85):
			goal=-99.5 if clear_armor() else -39.
		if s.task==2 and route_time>2.8 and clear_armor():goal=-194.
	# Do not reverse if a shot is heard after the vehicle passed the first span.
	var gap:=maxf(.0,ambulance_z-goal)
	var before:=speed
	speed=move_toward(speed,minf(rate,sqrt(gap*9.2)),dt*4.6)
	ambulance_z-=minf(gap,speed*dt)
	if speed<.07 and before>=.07:s.cue.emit("brake",.39,1.28)
	if _clock>1. and speed>1.5 and _rhythm<=.0:
		var px:=18.5 if site==20 else -25.
		var near:float=s.player.pos.distance_to(Vector3(px,0,ambulance_z))
		if near<32.:s.cue.emit("motor",.54-.012*near,.82+speed*.028)
		_rhythm=1.55
	_rhythm-=dt

func step_done(s,which:int)->void:
	route_time=.0
	if which==1:
		if site==20:s.cue.emit("gate_rise",.7,1.)
		elif site==21:s.cue.emit("gate_rise",.82,.69)
		else:s.cue.emit("siren07",1.08,.98)
	if site==22 and which==0:
		for gun in tanks:
			gun.cool=maxf(4.7,gun.cool)
			gun.lock=.0
		s.cue.emit("gate_rise",.8,.8)

func tick(s,dt:float)->void:
	_clock+=dt
	route_time+=dt
	tip_left=maxf(.0,tip_left-dt)
	if site==20:_spotters(s,dt)
	else:_front(s,dt)
	if site!=22:_convoy(s,dt)
	if s.task==2 and site==22 and route_time>=5.2 and not _alternate:
		_alternate=true
		s.cue.emit("siren07",.72,1.04)

func objective_met(s)->bool:
	if s.task!=2:return false
	match site:
		20:return ambulance_z<=-112.
		21:return ambulance_z<=-144. and clear_armor()
		22:return flight.resolved() and clear_armor()
	return false

func cover_exit(s)->void:
	# Keep any surviving defenders alive and targetable. They fall back to
	# cover while the unit can leave. Never require a trip back to a missed post.
	_withdraw=true
	s.stats.saved_vans=1 if site==20 else 2
	for f in s.foes:
		if f.hp>.0:
			f.wait=maxf(f.wait,3.1)
			f.pressure=2.15
	if s.kills==s.total:
		s._ending=true;s.clear_floor=true;s.won=true
	s.cue.emit("net_reply",.57,1.14)

func save(_s,state:Dictionary)->void:
	state.pair=pair
	state.doubles=doubles
	state.alarm=alarm
	state.armor=0
	state.van=ambulance_z
	state.route_time=route_time
	if platoon:state.section=platoon.save_health()
	if aid:state.observer=aid.saved
	if flight and state.task==2:flight.save(state)
	for t in tanks:
		if t.down:state.armor|=1<<t.slot
		state["age%d"%int(t.slot)]=t.age
