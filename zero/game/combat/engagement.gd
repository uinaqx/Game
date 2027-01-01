## Zero Point Two / close quarters simulation.
## The controller passes edge presses plus current axes and holds. All motion,
## hit resolution, queued cancels and enemy tells run at a fixed 60 Hz.
extends RefCounted

const Wall=preload("res://combat/wall_cover.gd")
var wall:=Wall.new()
const Space=preload("res://combat/sim_space.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Tactics=preload("res://combat/sim_ai.gd")
const Ballistics=preload("res://combat/sim_ballistics.gd")
const Gait=preload("res://cast/op_gait.gd")
const Reaction=preload("res://combat/reaction.gd")
const DT:=1./60.
const ALLY:=Color("ffe0a8")
const ENEMY:=Color("f27659")
const GOLD:=Color("ffbc60")
const MINT:=Color("87ded0")
const CHEST:=Vector3(0,1.25,0)
const Arsenal=preload("res://combat/arsenal.gd")
const HEAD_DAMAGE:=Arsenal.HEAD_DAMAGE
# Contact fractions are the actual maxima of op_motion.gd's wrist curves.
# The right shoulder leads the sternum at the instant of contact.
const BLADE_BIAS:=.191
const DOUBLE:=[.268,.653]
const TRIPLE:=[.274,.551,.779]
const INPUTS:=["attack","guard","dodge","heavy","reload","switch","special","ultimate"]
# Damage-free delay in seconds and hit points restored per second.
const BREATH_WAIT:=[3.1,4.2,5.0]
const BREATH_RATE:=[18.,11.5,9.]
const MAG_SIZE:=Arsenal.MAG_SIZE
const WEAPONS:=Arsenal.WEAPONS
var bystanders:Array[Dictionary]=[]
var hit_bystander:Callable
# Keep foot control live when the last threat falls. A resolved extraction
# (the stealth route) and a player death still use the normal exit hold.
var clear_floor:=false
var approaching:=false
var weapons_ready:=false
var at_ease:=false

func free_floor()->bool:
	return clear_floor or (_ending and player.hp>0. and kills>=total)

func collect_arms()->void:
	weapons_ready=true
	equip("rifle")
	_sights()

var magazines:Dictionary={}
## Empty during unrestricted practice. Campaign slots are supplied by Loadout.
var loadout:Array=[]
var _requested:=""
var recovering:=false
var _ports:Array[Vector3]=[]
var _reinforcements:Array=[]
var _last_port:=-1
var door_times:=[.0,.0,.0,.0]
var _reinforce_in:=0.
var _max_active:=0

## The stage can prepare these rigs before a door or ladder is visible.
## Waiting defenders are not targetable and cannot run AI or collide.
var staged:Array[Dictionary]=[]
## Valid only while emitting fx("shot",...) for an enemy muzzle.
var round_source:Dictionary={}

signal cue(name:String,volume:float,pitch:float)
signal fx(name:String,a:Vector3,b:Vector3,tint:Color)
signal note(text:String,color:Color)
## Emitted once after all cues and contacts for a player's round.
signal shot(report:Dictionary)
signal bolt_resume(phase:float)

var index:=0
var difficulty:=1
var layout:Dictionary={}
var space:Space
var player:Dictionary={}
var foes:Array[Dictionary]=[]
var target:=-1
var boss:=-1
var won:=false
var lost:=false
var elapsed:=0.
var kills:=0
var perfects:=0
var chain:=0
var best:=0
var total:=0
var counter:=0.
var slow:=0.
var hint:=""
var hint_left:=0.
var damage_flash:=0.
var hit_flash:=0.
var damage_from:=Vector3.INF
var damage_age:=INF
var last_shot:Dictionary={}
var shot_age:=INF
var spread:=0.
var bloom:=0.
var manual_aim:=false
var aim_contact:=Vector3.INF
var aim_id:=-1
var aim_zone:="miss"
var aim_blocked:=false
var aim_muzzle_blocked:=false
var dodge_cd:=0.
var stats:Dictionary={}
var rng:=RandomNumberGenerator.new()
var alert_gap:=0.
var movement:=Vector3.ZERO
var aim_point:=Vector3.INF
var aiming:=false
var guarding:=false
var parry_left:=0.
var _parry_cd:=0.
var _clock:=0.
var _freeze:=0.
var _held:Dictionary={}
var _buffer:Dictionary={}
var _select_left:=0.
var _sticky:=-1
var _step_left:=0.
var _link:=0
var _link_left:=0.
var _chain_left:=0.
var _dash_dir:=Vector3.ZERO
var _counter_hit:=false
var _out_of_reach:=0.
var _trigger_cd:=0.
var _gun_clock:=0.
var _ready_at:Dictionary={}
var _swap_cd:=0.
var _ending:=false
var _guard_held:=false
var _guard_span:=.0
var _peek_hold:=.0
var _shelter_reload:=false
var _last_aim:=Vector3.FORWARD
var _bore:=Vector3.FORWARD
var _barrel:=Ballistics.new()
var _eye:=Vector3.INF
var _ray:=Vector3.FORWARD
var _tap_eye:=Vector3.INF
var _tap_ray:=Vector3.FORWARD
var _tap_ads:=false
var _burst_index:=0
var _kick_clock:=INF
var _time_left:=0.
var _time_full:=0.
var _state:=""
var _hit_stage:=0
var _attack_target:=-1
var _notify_armor:=0.
var _finish_wait:=0.
var assist_range:=4.8

static func _person(uid:int,role:String,pos:Vector3,hp:float,weapon:String) -> Dictionary:
	return {
		"uid":uid,"role":role,"pos":pos,"yaw":0. if uid==0 else PI,
		"hp":hp,"max_hp":hp,"hand":weapon,"action":"idle","phase":0.,
		"amount":1.,"pitch":0.,"warning":"","wind":0.,"pattern":"",
		"aim":Vector3.ZERO,"locked":false,"reach":0.,"radius":0.,
		"vel":Vector3.ZERO,"stride":Vector2.ZERO,"walk":0.,"stun":0.,"hit":0.,
		"warning_left":0.,"idle_time":0.,"death_age":0.,
		"nav_point":pos,"nav_left":0.,"nav_goal":pos,
		"impact":Vector4.ZERO,"impulse_left":0.,"region":"","fall_axis":.0
	}

func setup(step:int,level:int,_legacy:Dictionary,survey:Dictionary,seed_no:int=23) -> void:
	loadout=[]
	clear_floor=false
	approaching=false
	at_ease=false
	bystanders.clear()
	hit_bystander=Callable()
	weapons_ready=step>0
	index=13 if step==13 and survey.get("stealth",false) else clampi(step,0,11)
	difficulty=clampi(level,0,2)
	layout=survey
	space=Space.new(survey);wall=Wall.new()
	rng.seed=seed_no+index*347
	var primary:="" if index==0 else ("rifle" if index>=6 else "pistol")
	_fill_magazines()
	var cap:=_mag_size(primary) if primary!="" else 0
	_requested=""
	recovering=false
	var hp:float=[135.,110.,95.][difficulty]
	assist_range=60. if difficulty==0 else (8.25 if index==0 else 4.8)
	player=_person(0,"hero",survey.spawn,hp,primary if primary!="" else "knife")
	player.merge({"gun":primary,"ammo":cap,"capacity":cap,"reload":0.,"reload_full":0.,"reload_saved":0.,
		"focus":22.,"cooldown":0.,"invulnerable":0.,"in_cover":false,"special_max":6.1,"combo":0,
		"braced":false,"lean":.0,"at_lip":false,"exposed":false,"cover_weight":.0,"mount":1.})
	_guard_span=.0;_peek_hold=.0;_shelter_reload=false
	foes.clear();target=-1;boss=-1
	won=false;lost=false;elapsed=0.;kills=0;perfects=0;chain=0;best=0
	total=0
	_reinforcements.clear()
	_last_port=-1
	door_times=[.0,.0,.0,.0]
	_reinforce_in=0.
	counter=0.;slow=0.;hint="";hint_left=0.;damage_flash=0.;hit_flash=0.;dodge_cd=0.
	stats={"parries":0,"evades":0,"absorbed":0,"hits":0,"damage":0.,"injury":0.,
		"deliberate":0,"red":0,"gold":0,"switch":0,"shot":0,"slash":0,"heavy":0,
		"shot_hits":0,"headshots":0,"armor_hits":0,"limb_hits":0,"shot_kills":0,"blocked":0,
		"special":0,"ultimate":0,"break":0,"reload":0,"breath":0.,"roll":0,"guard":0}
	alert_gap=.45;movement=Vector3.ZERO;aim_point=Vector3.INF;aiming=false;guarding=false
	last_shot={};shot_age=INF;damage_from=Vector3.INF;damage_age=INF
	spread=0.;bloom=0.;_burst_index=0;_kick_clock=INF
	_tap_eye=Vector3.INF
	set_aim_ray()
	parry_left=0.;_parry_cd=0.;_clock=0.;_freeze=0.
	_held={};_buffer.clear();_select_left=0.;_sticky=-1;_step_left=0.
	_link=0;_link_left=0.;_chain_left=0.;_dash_dir=Vector3.ZERO
	_counter_hit=false;_out_of_reach=0.;_trigger_cd=0.;_swap_cd=0.
	_ending=false;_guard_held=false;_last_aim=Vector3.FORWARD;_bore=Vector3.FORWARD
	_time_left=0.;_time_full=0.;_state="";_hit_stage=0
	_attack_target=-1;_notify_armor=0.;_finish_wait=0.
	stats.braces=0;stats.peeks=0
	staged.clear()
	round_source={}
	_spawn()
	_stage_reserves()
	_lock()
	_sights()

func _spawn() -> void:
	var patrol:Array=Plan.PATROL[index]
	_reinforcements=Array(Plan.BACKUP[index].split(" ",false))
	_ports=Plan.entrances(layout)
	_max_active=(3 if index==0 else (4 if index<6 else 5)) + difficulty-1
	_reinforce_in=2.75 if index<3 else (2.21 if index<6 else 1.47)
	total=patrol.size()+_reinforcements.size()
	for i in patrol.size():
		var row:String=patrol[i]
		_join(row.get_slice(":",0),layout.spots[int(row.get_slice(":",1))%layout.spots.size()],i,-1)

func _stage_reserves()->void:
	for kind:String in _reinforcements:
		_stage_defender(kind)

func _stage_defender(kind:String)->void:
	var profile:Array=Plan.PROFILES[kind]
	var actor:=_person(foes.size()+staged.size()+1,profile[1],Vector3.ZERO,profile[3],profile[2])
	actor.kind=kind
	actor.armor=profile[4]
	actor.entry=-1
	staged.append(actor)

func _join(kind:String,pos:Vector3,i:int,port:int)->void:
	var profile:Array=Plan.PROFILES[kind]
	var elite:=kind in ["chief","warden","anchor"]
	var growth:=.93+minf(index*.027,.28)
	var hp:=roundf(float(profile[3])*(1. if elite else growth)*float([.81,1.,1.16][difficulty]))
	var foe:Dictionary
	if not staged.is_empty() and staged[0].kind==kind and staged[0].uid==foes.size()+1:
		foe=staged.pop_front()
		foe.entry=port
		foe.pos=pos;foe.nav_point=pos;foe.nav_goal=pos
		foe.hp=hp;foe.max_hp=hp
	else:
		foe=_person(foes.size()+1,profile[1],pos,hp,profile[2])
	foe.issued_kind=kind
	if kind=="gunner":foe.gun_post=pos
	var stagger:=(float(i)*.31 if port<0 else .12)+rng.randf_range(.06,.23)
	var timid:=port<0 and index<6 and kind in ["sentry","marksman"]
	var first_miss:=timid and (index<=2 or i==0 or kind=="marksman")
	foe.merge({"kind":kind,"label":profile[0],"armor":float(profile[4]),"max_armor":float(profile[4]),
		"boss":elite,"speed":float(profile[5]),"wait":.27+stagger,
		"recovery":0.,"recovery_full":0.,"prepared":false,"aggressive":false,
		"danger":0.,"late":0.,"anticipation":0.,
		"off":1. if foe.uid%2 else -1.,"rush":0.,"rush_left":0.,
		"rush_speed":Vector3.ZERO,"rush_hit":false,"attacks":0,"misfire":first_miss,
		"avoid":.48+stagger*.8 if timid else 0.,"shoot_dir":Vector3.FORWARD,
		"resist":0.,"in_cover":false,"move_cd":0.,"flank":0.,"duck":0.,
		"stopped":0.,"entry":port,"entry_t":.0,"entry_pos":pos,"wary":timid,"reserves":0})
	var to_player:Vector3=player.pos-pos
	foe.yaw=atan2(-to_player.x,-to_player.z)
	Tactics.Special.setup(foe)
	if port>=0 and kind=="gunner":foe.install_at=.17+Plan.station_depth(space,pos,port)/4.12
	# A staggered line at the entrance. The forward guard closes first;
	# partners hold their own post until the player advances or opens fire.
	if index<6 and port<0 and i>0:
		foe.post_time=.58+.55*i
		if not timid:foe.wait=maxf(foe.wait,foe.post_time)
	if index==0:foe.ordnance_cd=2.4
	if timid:foe.action="hesitate"
	if elite:boss=foes.size()
	foes.append(foe)

# The entry points are fixed openings along the edge of the walkable ground.
# Only admit one person at a time. Never wait for the last guard to fall.
func _feed(dt:float)->void:
	for i in door_times.size():door_times[i]=maxf(.0,door_times[i]-dt)
	if _reinforcements.is_empty() or _ending:return
	_reinforce_in=maxf(0.,_reinforce_in-dt)
	var active:=foes.size()-kills
	if active>=_max_active or (_reinforce_in>0. and active>0):return
	var kind:String=_reinforcements.front()
	var best:=-1
	var best_value:=-INF
	for i in _ports.size():
		var p:=_ports[i]
		var dist:=p.distance_to(player.pos)
		var clearance:=6.
		for f in foes:
			if f.hp>0.:clearance=minf(clearance,f.pos.distance_to(p))
		var value:float=minf(dist,11.)+minf(3.,clearance)*2.65-absf(dist-15.)*.24
		if kind=="gunner":
			var seat:=p+Plan.inward(i)*Plan.station_depth(space,p,i)
			if space.can_shoot(seat,player.pos):value+=12.
			if seat.distance_to(player.pos)<7.:value-=14.
		if clearance<1.85:value-=24.
		if dist<12.:value-=(12.-dist)*4.
		if dist<6.:value-=45.
		if i==_last_port:value-=7.
		if i>=2 and kind in ["chief","warden","anchor"]:value+=6.
		if i<2 and kind=="blade":value+=1.5
		value+=rng.randf_range(.0,2.)
		if value>best_value:best_value=value;best=i
	if best<0:return
	_reinforcements.pop_front()
	_last_port=best
	door_times[best]=1.57
	_join(kind,_ports[best],0,best)
	_reinforce_in=rng.randf_range(1.22,2.31)*float([1.27,1.,.80][difficulty])
	if index<6:_reinforce_in+=.78 if index==0 else .36
	var metres:float=player.pos.distance_to(_ports[best])
	cue.emit("release_lock",clampf(.63-metres*.019,.18,.56),.779+best*.079)

func _emerge(f:Dictionary,dt:float)->void:
	# A door opens before the silhouette comes out. The actor may be shot
	# during the run-in, but cannot return fire before clearing the sill.
	if f.stun>.0:
		Tactics.tick(self,f,dt)
		return
	f.entry_t+=dt
	var direction:=Plan.inward(f.entry)
	if f.entry_t<.17:
		f.vel=Vector3.ZERO
		return
	var old:Vector3=f.pos
	f.pos=space.slide(f.pos,direction*dt*4.12)
	f.vel=(f.pos-old)/dt
	f.yaw=atan2(-direction.x,-direction.z)
	f.action="run"
	if f.entry_t>f.get("install_at",.63) or f.vel.length()<.12:
		f.entry=-1
		f.wait=maxf(.46 if index<6 else .22,f.wait)
		if f.kind=="gunner":
			f.gun_post=f.pos
			f.fixed=true
			var face:Vector3=player.pos-f.pos
			f.seat_yaw=atan2(-face.x,-face.z)
			f.wait=maxf(1.03,f.wait)

func say(message:String,tint:Color=GOLD,duration:float=1.22) -> void:
	hint=message;hint_left=duration
	note.emit(message,tint)

func brace()->void:
	if (not won or clear_floor) and not lost:wall.toggle(self)

func press(action:String) -> void:
	if lost or ((won or _ending) and not free_floor()):return
	if not weapons_ready and free_floor() and action!="dodge":return
	if action=="cover":brace();return
	var arms:=WEAPONS if loadout.is_empty() else loadout
	if action in ["slot1","slot2","slot3","slot4"]:
		action=arms[int(action.right(1))-1]
	if action=="blade_slot":
		if not weapons_ready or player.gun=="" or layout.get("range",false) and not layout.get("tutorial",false):return
		var prior:=_requested if _has_press("switch") and _requested!="" else String(player.hand)
		action=player.gun if prior=="knife" else "knife"
	if not loadout.is_empty() and action=="switch":action="wheel_next"
	var wheel:=action in ["wheel_next","wheel_prev"]
	if wheel:action="cycle" if action=="wheel_next" else "reverse"
	if action in WEAPONS or action in ["cycle","reverse"]:
		if not weapons_ready or player.gun=="":return
		var training:bool=loadout.is_empty() and layout.get("range",false)
		if training and action=="knife":return
		var next:=action
		if action in ["cycle","reverse"]:
			var first:=1 if training or wheel else 0
			var previous:=_requested if _has_press("switch") and _requested!="" else String(player.hand)
			var step:=1 if action=="cycle" else -1
			if wheel and previous=="knife":
				next=player.gun if player.gun in arms and player.gun!="knife" else arms[first]
			else:next=arms[first+posmod(arms.find(previous)-first+step,arms.size()-first)]
		if next not in arms:return
		_requested=next
		_buffer["switch"]=.36
		return
	if action=="switch":
		if not weapons_ready or player.gun=="":return
		_requested=""
	if action=="target":
		_cycle()
	elif action in INPUTS:
		_buffer[action]=.24 if action!="guard" else .14

## Clear all unspent edge events on focus loss / touch handover.
func reset_input() -> void:
	_held={};_buffer.clear();_requested="";_guard_held=false;guarding=false;parry_left=0.
	_guard_span=.0;_peek_hold=.0;_shelter_reload=false
	movement=Vector3.ZERO;aim_point=Vector3.INF;aiming=false
	_tap_eye=Vector3.INF
	set_aim_ray()

## A live reticle ray is authoritative for ordinary firearm attacks. Omit
## both arguments to return to assisted play on touch and keyboard.
func set_aim_ray(origin:Vector3=Vector3.INF,direction:Vector3=Vector3.ZERO)->void:
	var valid:=origin.is_finite() and direction.is_finite() and direction.length_squared()>.000001
	_eye=origin if valid else Vector3.INF
	_ray=direction.normalized() if valid else Vector3.FORWARD
	var pointing:=_pointing()
	if manual_aim and not pointing:
		aim_contact=Vector3.INF;aim_id=-1;aim_zone="miss";aim_blocked=false;aim_muzzle_blocked=false
	manual_aim=pointing

func _pointing()->bool:
	return player.get("hand","knife")!="knife" and (_eye.is_finite() or _tap_eye.is_finite())

## Keep an unspent pointer press across sub-tick render frames. The free
## follow-up round should not snap to a different actor on button release.
func _retain_ray()->void:
	if _eye.is_finite():
		_tap_eye=_eye;_tap_ray=_ray;_tap_ads=aiming

func _aimed_shot()->bool:
	return aiming or (manual_aim and not _eye.is_finite() and _tap_ads)

func tick(delta:float,move:Vector2,aim:Vector3,held:Dictionary) -> void:
	if delta<=0. or not is_finite(delta):return
	movement=Vector3(move.x,0.,move.y).limit_length(1.) if move.is_finite() else Vector3.ZERO
	aim_point=Vector3(aim.x,0.,aim.z) if aim.is_finite() else Vector3.INF
	_held=held
	aiming=bool(held.get("aim",false))
	if _has_press("attack"):_retain_ray()
	_clock+=minf(delta,.25)
	while _clock+1.e-8>=DT:
		_clock-=DT
		_step()

func _wait_at_entry()->bool:
	return not layout.get("stealth",false) and not layout.get("sector",false)

func _step() -> void:
	shot_age+=DT
	damage_age+=DT
	damage_flash=move_toward(damage_flash,0.,DT*2.75)
	hit_flash=move_toward(hit_flash,0.,DT*5.75)
	hint_left=maxf(0.,hint_left-DT)
	if lost or (won and not clear_floor):
		_tail(DT)
		return
	if not won:elapsed+=DT
	if _freeze>0. and not free_floor():
		_freeze=maxf(0.,_freeze-DT)
		return
	var dt:=DT*(.46 if slow>0. else 1.)
	slow=maxf(0.,slow-DT)
	if _ending and not won:
		_finish_wait=maxf(0.,_finish_wait-dt)
		if player.hp<=0.:
			_tail(dt)
			if _finish_wait<=0.:lost=true
			return
		clear_floor=true
		# The fall plays out independently, including during movement,
		# firing, aiming and a reload that started on the last round.
		if _finish_wait<=0.:won=true
	if space.approach:space.approach.pre_step(player,dt)
	_timers(dt)
	wall.tick(self,dt)
	_lock()
	_sights()
	_controls(dt)
	_drive(dt)
	wall.step_cycle(self)
	_cover_pose(dt)
	wall.pose(self,dt)
	if free_floor():
		for foe in foes:
			if not foe.get("munitions",[]).is_empty():Tactics.Special.flight(self,foe,dt)
			if foe.hp<=.0:_fallen(foe,dt)
		for i in door_times.size():door_times[i]=maxf(.0,door_times[i]-dt)
	elif approaching and stats.shot==0 and _wait_at_entry():
		# Distant men already have live rigs. Wait for a sightline rather
		# than converging on a closed door or firing at the rooftop.
		for foe in foes:
			if foe.hp>0.:foe.phase=fposmod(foe.phase+dt*.41,1.)
	else:
		_enemy_tick(dt)
		_collide()
	var previous:=float(player.walk)
	_stride(player,dt)
	if floori(previous*2.)!=floori(player.walk*2.) and _step_left<=0.:
		_step_left=.16
		var left:bool=player.walk<.5
		footstep(left,.39)
	for foe in foes:_stride(foe,dt)
	if not free_floor() and (not approaching or stats.shot>0):_feed(dt)
	if not _live(target):_lock()
	for action in INPUTS:
		if _buffer.has(action):
			_buffer[action]-=dt
			if _buffer[action]<=0.:_buffer.erase(action)
	if not _has_press("attack"):_tap_eye=Vector3.INF

func footstep(left:bool,gain:float)->void:
	if space.approach and player.pos.z>space.approach.threshold_z:
		cue.emit("ironstep" if left else "ironstep_b",gain*1.33,1.018 if left else .958)
		return
	var p:Vector3=player.pos
	var surface:="step"
	if index in [2,3,20] or (index==8 and p.z< -3.2 and p.z> -31.) or (index==7 and absf(p.x)<2.6):
		surface="ironstep"
	elif index in [0,4,6,13,21,22] or (index==9 and p.z< -14.):
		surface="wet"
	if surface=="wet":gain*=1.48
	elif surface=="ironstep" and not left:gain*=.78
	if index in [6,7,8,9,10,11,13] and player.stride.length()<2.71:gain*=.64
	cue.emit(surface if left else surface+"_b",gain,.97 if left else 1.02)

func _tail(dt:float) -> void:
	player.stride=Vector2.ZERO
	player.vel=Vector3.ZERO
	player.hit=maxf(0.,player.hit-dt)
	if player.hp<=0.:player.phase=minf(1.,player.phase+dt/.68)
	elif _time_left>0.:
		_time_left=maxf(0.,_time_left-dt)
		player.phase=1.-_time_left/_time_full
	else:
		player.action="idle"
		player.phase=fposmod(player.phase+dt*.44,1.)
	for foe in foes:
		foe.stride=Vector2.ZERO
		if foe.hp<=0.:_fallen(foe,dt)

func _fallen(foe:Dictionary,dt:float) -> void:
	Reaction.decay(foe,dt)
	foe.death_age+=dt
	foe.hit=maxf(0.,foe.hit-dt)
	foe.phase=minf(1.,foe.death_age/.69)
	# Hold the two named actors in their hand-off pose after the fall.
	if foe.death_age>.604 and foe.kind in ["chief","warden"]:foe.action="down"

func _enemy_tick(dt:float) -> void:
	for foe in foes:
		if not _ending and not foe.munitions.is_empty():Tactics.Special.flight(self,foe,dt)
		if foe.hp<=0.:
			_fallen(foe,dt)
		elif not _ending:
			if foe.get("entry",-1)>=0 and (foe.stun<=0. or foe.kind=="gunner"):_emerge(foe,dt)
			else:
				foe.entry=-1
				Tactics.tick(self,foe,dt)

func _timers(dt:float) -> void:
	var p:=player
	p.cooldown=maxf(0.,p.cooldown-dt)
	p.invulnerable=maxf(0.,p.invulnerable-dt)
	p.stun=maxf(0.,p.stun-dt)
	p.hit=maxf(0.,p.hit-dt)
	counter=maxf(0.,counter-dt)
	dodge_cd=maxf(0.,dodge_cd-dt)
	parry_left=maxf(0.,parry_left-dt)
	alert_gap=maxf(0.,alert_gap-dt)
	_parry_cd=maxf(0.,_parry_cd-dt)
	_select_left=maxf(0.,_select_left-dt)
	_link_left=maxf(0.,_link_left-dt)
	_chain_left=maxf(0.,_chain_left-dt)
	_step_left=maxf(0.,_step_left-dt)
	_gun_clock+=dt
	_kick_clock+=dt
	if _kick_clock>.105 and p.gun!="":
		bloom=move_toward(bloom,0.,dt*Arsenal.GUNS[p.gun].settle)
		if bloom==0.:_burst_index=0
	_trigger_cd=maxf(0.,_trigger_cd-dt)
	_swap_cd=maxf(0.,_swap_cd-dt)
	recovering=p.hp>0. and p.hp<p.max_hp and damage_age>=BREATH_WAIT[difficulty]
	if recovering:
		var restored:=minf(p.max_hp-p.hp,dt*float(BREATH_RATE[difficulty]))
		p.hp+=restored
		stats.breath+=restored
	_notify_armor=maxf(0.,_notify_armor-dt)
	if _link_left<=0.:_link=0
	if _chain_left<=0.:chain=0

func _live(i:int) -> bool:
	return i>=0 and i<foes.size() and foes[i].hp>0.

func _cycle() -> void:
	for n in foes.size():
		var i:=posmod(target+1+n,foes.size())
		if _live(i):
			_sticky=i;target=i;_select_left=3.2
			return

func _lock() -> void:
	if _select_left>0. and _live(_sticky):
		target=_sticky
		return
	var current:=target
	target=-1
	var cost:=INF
	var nearest:=2.45 if aiming else 2.05
	var aimed_at:=-1
	var at:Vector3=player.pos
	for i in foes.size():
		var f:=foes[i]
		if f.hp<=0.:continue
		var distance:=at.distance_to(f.pos)
		var visible:bool=Tactics.Special.visible(self,f) if f.get("fixed",false) else space.can_shoot(at,f.pos)
		if f.has("perch") and f.fixed and player.hand=="knife":continue
		var score:=distance
		if not visible:score+=28.
		elif f.in_cover and player.hand!="knife":score+=12.
		elif player.hand=="knife" and not space.can_run(at,f.pos):score+=6.
		if current==i:score-=.6
		if f.warning!="" and distance<5.:score-=1.1
		if score<cost:
			target=i;cost=score
		if aim_point.is_finite() and visible:
			var miss:=float(aim_point.distance_to(f.pos))
			if miss<nearest:
				nearest=miss;aimed_at=i
	if aimed_at>=0:target=aimed_at

func _goal() -> Vector3:
	if aiming and aim_point.is_finite() and _select_left<=0.:
		if not _live(target) or aim_point.distance_to(foes[target].pos)>2.45:
			return aim_point
	if _live(target):return foes[target].pos
	return aim_point

func _direction(goal:Vector3) -> Vector3:
	if not goal.is_finite():return _last_aim
	var delta:Vector3=goal-player.pos
	return delta.normalized() if delta.length_squared()>.0001 else _last_aim

func steer(actor:Dictionary,goal:Vector3,dt:float) -> Vector3:
	var delta:Vector3=goal-actor.pos
	if delta.length_squared()<.001:return Vector3.ZERO
	if space.can_run(actor.pos,goal):
		actor.nav_left=0.
		return delta.normalized()
	actor.nav_left-=dt
	if actor.nav_left<=0. or actor.nav_point.distance_to(actor.pos)<.075 or actor.nav_goal.distance_to(goal)>1.35:
		actor.nav_point=space.corner(actor.pos,goal)
		actor.nav_goal=goal
		actor.nav_left=.21
	var to_node:Vector3=actor.nav_point-actor.pos
	return to_node.normalized() if to_node.length_squared()>.0001 else delta.normalized()

static func orient(actor:Dictionary,dir:Vector3,speed:float,dt:float) -> void:
	if dir.length_squared()<.0001:return
	actor.yaw=rotate_toward(actor.yaw,atan2(-dir.x,-dir.z),speed*dt)

static func forward(actor:Dictionary) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP,actor.yaw)

static func gait(actor:Dictionary,dt:float) -> void:
	var speed:float=actor.vel.length()
	if speed<.12:
		actor.idle_time=fposmod(actor.idle_time+dt*.37,1.)
		actor.action="idle"
		actor.amount=1.
		actor.phase=actor.idle_time
	else:
		var dot:=forward(actor).dot(actor.vel)/speed
		var sign_x:=Vector3.RIGHT.rotated(Vector3.UP,actor.yaw).dot(actor.vel)
		var verb:="run"
		if dot<-.55:verb="back"
		elif dot<.55:verb="strafe_l" if sign_x<0. else "strafe_r"
		actor.action=verb
		actor.amount=clampf(speed/5.65,.28,1.)
		actor.phase=actor.walk

static func _stride(actor:Dictionary,dt:float) -> void:
	if actor.action in ["drag","dragged"]:return
	actor.stride=Vector2.ZERO
	if actor.hp<=0. or actor.action not in ["run","back","strafe_l","strafe_r","guard","shoot","reload","aim","carry","sprint","charge","cover"]:return
	var speed:float=actor.vel.length()
	if speed<.12:return
	var local:Vector3=actor.vel.rotated(Vector3.UP,-actor.yaw)
	actor.stride=Vector2(local.x,local.z)
	actor.walk=fposmod(actor.walk+dt*Gait.cadence(actor.stride),1.)
	if actor.action in ["run","back","strafe_l","strafe_r","sprint"]:actor.phase=actor.walk

func _collide() -> void:
	for i in foes.size():
		var foe:=foes[i]
		if foe.hp<=0.:continue
		for j in i:
			var prior:=foes[j]
			if prior.hp>0.:_space_out(foe,prior)
		if _state!="dodge" and player.hp>0.:_space_out(foe,player)

func _space_out(a:Dictionary,b:Dictionary) -> void:
	var v:Vector3=a.pos-b.pos
	var dist:=v.length()
	var spacing:=.81 if a.role!="heavy" and b.role!="heavy" else .94
	if dist>=spacing:return
	var push:=(v/dist if dist>.001 else Vector3.RIGHT)*(spacing-dist)
	var fraction:=.73 if b.uid==0 else .5
	# A locked lane cannot sidestep an instant before the shot.
	if a.get("fixed",false):fraction=0.
	elif b.get("fixed",false) or b.get("braced",false) or b.action=="drag":fraction=1.
	elif a.warning!="" and a.locked:fraction=0.
	elif b.warning!="" and b.locked:fraction=1.
	if fraction>0.:a.pos=space.slide(a.pos,push*fraction)
	if fraction<1.:b.pos=space.slide(b.pos,-push*(1.-fraction))

func _has_press(id:String) -> bool:
	return _buffer.has(id)

func _mag_size(hand:String)->int:
	return MAG_SIZE[hand]

func _fill_magazines()->void:
	magazines.clear()
	_ready_at.clear()
	_gun_clock=0.
	_trigger_cd=0.
	for hand in MAG_SIZE:magazines[hand]=[_mag_size(hand),0.]

func _finish_reload()->void:
	player.ammo=player.capacity
	player.reload_saved=0.
	magazines[player.hand]=[player.ammo,0.]
	stats.reload+=1
	cue.emit("gear",.57,1.04)

## Guarding, dodging or swapping cannot put a removed magazine back into
## the receiver. Resume the interrupted motion at its last physical step.
func _bank_reload() -> void:
	if _state!="reload":return
	# A hit between the last reload pose and the next controls tick must
	# not discard a fully seated magazine.
	if _time_left<=0.:_finish_reload()
	elif player.phase>=.22 or player.ammo<=0:
		player.reload_saved=maxf(player.reload_saved,minf(.82,player.phase))

# Stowing an interrupted magazine keeps its progress on that gun.
func equip(hand:String)->void:
	if not hand in WEAPONS or hand==player.hand or not weapons_ready:return
	if not loadout.is_empty() and hand not in loadout:return
	if hand=="knife" and loadout.is_empty() and layout.get("range",false):return
	_bank_reload()
	if player.hand!="knife":
		magazines[player.hand]=[player.ammo,player.reload_saved]
		_ready_at[player.hand]=_gun_clock+_trigger_cd
	# A stowed bolt can finish cycling. It cannot delay the sidearm or be
	# skipped by re-selecting the rifle during its original lockout.
	_trigger_cd=maxf(0.,float(_ready_at.get(hand,0.))-_gun_clock)
	if _state in ["shoot","reload"]:
		_state="";_time_left=0.;player.reload=0.
	player.reload_full=0.
	if hand!="knife":
		player.gun=hand
		player.capacity=_mag_size(hand)
		player.ammo=magazines[hand][0]
		player.reload_saved=magazines[hand][1]
	player.hand=hand
	_requested=""
	_buffer.erase("switch")
	_buffer.erase("reload")
	_kick_clock=INF
	_burst_index=0
	bloom=0.
	_tap_eye=Vector3.INF

func _swap_hand()->void:
	var next:=_requested
	if next=="":next=player.gun if player.hand=="knife" else "knife"
	equip(next)
	_requested=""

func _begin(action:String,duration:float,pose:String="") -> void:
	_bank_reload()
	_state=action
	player.action=pose if pose!="" else action
	player.phase=0.;player.amount=1.
	_time_left=duration;_time_full=duration;_hit_stage=0
	player.reload=duration if action=="reload" else 0.
	_attack_target=target
	_counter_hit=counter>0.
	if action in ["slash","heavy","special","finisher","shoot"]:
		counter=0.

## Holding guard behind low cover keeps the weapon ready. A tap still
## parries. Deliberate fire exposes the upper body for the whole burst.
func _cover_pose(dt:float)->void:
	if wall.active():return
	var p:=player
	if p.at_lip and (not space.crouchable(p.pos) or p.hand=="knife" or _state in ["dodge","parry","hurt","special","heavy","finisher"]):
		p.at_lip=false
		p.exposed=false
	if not p.at_lip or _state!="reload":_shelter_reload=false
	if _shelter_reload:
		p.in_cover=true
		p.exposed=false
	var hidden:bool=p.at_lip and (guarding or _shelter_reload)
	if p.hand!="knife" and p.in_cover and not space.crouchable(p.pos):p.in_cover=false
	if hidden:p.exposed=false
	p.cover_weight=move_toward(p.cover_weight,1. if hidden else 0.,dt*(7.4 if hidden else 11.5))

func _controls(dt:float) -> void:
	var p:=player
	# A fresh trigger pull can cycle the pistol faster than a held button.
	# The buffered edge is still consumed just once by the normal fire path.
	if _state=="shoot" and p.hand=="pistol" and _has_press("attack") and _time_full-_time_left>=.21:
		_time_left=0.;_trigger_cd=0.
	if _time_left<=0.:
		if _state=="reload":_finish_reload()
		_state=""
		p.reload=0.
	guarding=false
	p.in_cover=false
	p.at_lip=false
	p.exposed=false
	var block_held:=bool(_held.get("guard",false))
	var block_tap:=_has_press("guard") or (block_held and not _guard_held)
	_guard_span=_guard_span+dt if block_held else .0
	_peek_hold=maxf(.0,_peek_hold-dt) if block_held else .0
	_guard_held=block_held
	if _state=="finisher" or _state=="dodge" or _state=="parry":return
	if _has_press("dodge") and dodge_cd<=0. and p.stun<=.075:
		_buffer.erase("dodge")
		_roll()
		return
	if p.stun>0. or (not weapons_ready and free_floor()):return
	if _has_press("guard"):_buffer.erase("guard")
	if block_tap and _parry_cd<=0.:
		parry_left=float([.285,.225,.19][difficulty])
		_parry_cd=.35
	p.at_lip=block_held and p.hand!="knife" and space.crouchable(p.pos)
	if p.at_lip and _guard_span>=.12:
		var pull:bool=_has_press("attack") or bool(_held.get("attack",false))
		if pull and p.ammo>0 and p.reload_saved<=0.:_peek_hold=.265
		if _has_press("reload") or ((pull or _peek_hold>0.) and p.ammo==0) or (p.reload_saved>0. and (aiming or pull)):
			_shelter_reload=p.ammo<p.capacity
		p.exposed=not _shelter_reload and (aiming or _peek_hold>0.)
	if p.exposed or (p.at_lip and _shelter_reload):
		parry_left=.0
		# The first round must wait for the stock to clear the ledge.
		# Preserve a brief press, including a tap submitted between ticks.
		if p.exposed and _state=="" and p.cover_weight>.03:
			if bool(_held.get("attack",false)):_buffer.attack=.185
			return
	elif block_held or block_tap or parry_left>0.:
		guarding=true
		_bank_reload()
		p.in_cover=space.crouchable(p.pos)
		_state="";p.reload=0.;_time_left=0.
		return
	if _has_press("ultimate") and p.focus>=99.99 and _live(target):
		_buffer.erase("ultimate")
		var distance:float=p.pos.distance_to(foes[target].pos)
		if p.hand=="knife" and (distance>7. or not space.can_run(p.pos,foes[target].pos)):
			say("靠近目标再发动",GOLD,.8)
		elif p.hand!="knife" and not manual_aim and not space.can_shoot(p.pos,foes[target].pos):
			say("视线受阻",GOLD,.8)
		else:
			p.focus=0.
			stats.ultimate+=1
			_begin("finisher",1.02,"finisher" if p.hand=="knife" else "shoot")
			p.invulnerable=1.14
			cue.emit("ultimate",1.,1.)
			slow=maxf(slow,.23)
			return
	# A number key also puts down a carried body. Let the infiltration
	# controller see it before dropping a redundant request for this slot.
	if _has_press("switch") and _requested==p.hand:
		_requested=""
		_buffer.erase("switch")
	# Fast switch-cancel after contact, while changing magazines, or on a whiff.
	if _has_press("switch") and _swap_cd<=0. and p.gun!="" and (_state!="special" or _time_left<.6*_time_full):
		_buffer.erase("switch")
		_swap_hand()
		if p.ammo==p.capacity:p.reload_saved=0.
		_sights()
		stats.switch+=1
		_swap_cd=.29
		cue.emit("switch",.78,.98 if p.hand=="knife" else 1.08)
		_state="";p.reload=0.;_time_left=0.;_link=0
	if _has_press("special") and p.cooldown<=0. :
		_buffer.erase("special")
		if not _live(target):return
		var goal:Vector3=foes[target].pos
		if p.hand=="knife" and (p.pos.distance_to(goal)>6.25 or not space.can_run(p.pos,goal)):
			say("靠近至突进距离",GOLD,.78)
		elif p.hand!="knife" and not space.can_shoot(p.pos,goal):
			say("视线受阻",GOLD,.8)
		else:
			p.cooldown=p.special_max
			if p.hand=="knife":
				_begin("special",.68)
			else:_begin("special",.58,"shoot")
			stats.special+=1
			p.invulnerable=.34 if p.hand=="knife" else .18
			cue.emit("special",.88,1.02)
			return
	if _has_press("heavy") and (_state in ["","shoot","reload"] or (_state=="slash" and p.phase>=.44)):
		_buffer.erase("heavy")
		_begin("heavy",.575)
		stats.heavy+=1
		cue.emit("heavy",.8,1.06)
		return
	if wall.resume_cycle(self):return
	# Cancel a tactical reload before the old magazine is detached. Once
	# detached, an interrupted reload must finish seating the replacement.
	if _state=="reload" and _has_press("attack") and p.ammo>0 and p.phase<.22 and p.reload_saved==0.:
		_state="";_time_left=0.;p.reload=0.
	if not _state.is_empty():return
	var attack:=_has_press("attack") or bool(_held.get("attack",false))
	if p.hand!="knife" and (p.ammo<=0 or p.reload_saved>0. or _has_press("reload")) and p.ammo<p.capacity:
		if wall.active() and wall.peek>.0:return
		_buffer.erase("reload")
		var duration:float=Arsenal.GUNS[p.hand].reload
		_begin("reload",duration)
		p.reload_full=duration
		_time_left=duration*(1.-p.reload_saved)
		p.reload=_time_left
		if p.reload_saved<.25:cue.emit("reload",.89,1.)
		else:cue.emit("gear",.54,1.04)
		return
	if not attack or not wall.can_fire() or not wall.muzzle_clear(self):return
	if not _live(target) and not aim_point.is_finite() and not manual_aim:return
	if p.hand=="knife":
		var close:=false
		if _live(target):
			var goal:Vector3=foes[target].pos
			close=p.pos.distance_to(goal)<2.135 and space.can_cut(p.pos,goal)
		if close or not bool(_held.get("attack",false)):
			_buffer.erase("attack")
			_link=1+_link%3
			_link_left=1.08
			p.combo=_link
			stats.slash+=1
			_begin("slash",float([.332,.347,.411,.46][_link-1]))
			if _link%2==0:p.amount=.82
			cue.emit("light",.79,.9+.063*_link)
	elif _trigger_cd<=0.:
		_buffer.erase("attack")
		var gun:Dictionary=Arsenal.GUNS[p.hand]
		_trigger_cd=gun.cycle
		_begin("shoot",_trigger_cd)
		p.ammo-=1
		magazines[p.hand][0]=p.ammo
		wall.after_shot(self)
		_round(gun.damage,false)

# Leave a metre of the forward slide in frame. This is horizontal lag
# along the view axis. Apply to both the eye and its target, keeping
# elevation, aim direction and focal length identical across landings.
func slide_lag()->float:
	if player.action!="slide":return 0.
	var t:float=player.phase
	return 1.17*smoothstep(.0,.425,t)*(1.-smoothstep(.521,1.,t))

func _roll() -> void:
	var p:=player
	if movement.length_squared()>.015:
		_dash_dir=movement.normalized()
	else:
		_dash_dir=Vector3.RIGHT.rotated(Vector3.UP,p.yaw)
		var room_a:=space.first_hit(p.pos,p.pos+_dash_dir*3.9,true)
		var room_b:=space.first_hit(p.pos,p.pos-_dash_dir*3.9,true)
		if room_b.distance_to(p.pos)>room_a.distance_to(p.pos)+.05:_dash_dir=-_dash_dir
	# Compare against the direction the player sees, not the actor's
	# previous orientation at the end of a strafe or melee assist.
	var ahead:Vector3=_held.get("view_forward",Vector3.FORWARD)
	var sliding:=movement.length_squared()>.015 and _dash_dir.dot(ahead)>.79
	_begin("dodge",.625 if sliding else .36,"slide" if sliding else "dodge")
	parry_left=0.
	p.stun=0.
	p.invulnerable=maxf(p.invulnerable,.33)
	dodge_cd=.82
	stats.roll+=1
	cue.emit("dodge",.84,1.)
	fx.emit("dodge",p.pos,space.first_hit(p.pos,p.pos+_dash_dir*3.76,true),MINT)
	# Sample the warning BEFORE movement. A successful side step should count
	# even if the target is clear of the line by the time the blow lands.
	for f in foes:
		if f.hp>0. and f.warning!="" and f.warning_left<=.205 and Tactics.danger(self,f):
			_perfect(f,true)
			break

func _drive(dt:float) -> void:
	var p:=player
	var start:Vector3=p.pos
	var goal:Vector3=_goal()
	var face:=_direction(goal)
	# A centred reticle still supplies the live shot ray while the hands
	# carry the weapon. Firing has already committed its pose in _controls.
	var run:bool=_held.get("run",false) and (not aiming or p.hand=="knife")
	var sprint:bool=run and movement.length_squared()>.04 and p.hand!="knife" and _state=="" \
			and not (guarding or p.exposed or wall.active() or _held.get("attack",false)) and _kick_clock>=.18
	var relaxed:bool=sprint or ((at_ease or free_floor()) and not (aiming or _kick_clock<.43 or p.exposed))
	var raised:bool=p.hand!="knife" and not relaxed and (aiming or manual_aim or _kick_clock<.43 or p.exposed)
	if relaxed and _held.has("view_forward"):face=_held.view_forward
	if raised or _state=="shoot":face=Vector3.FORWARD.rotated(Vector3.UP,_barrel.yaw)
	if raised and _state in ["","shoot"] and not guarding:
		p.pitch=_barrel.pitch
	elif _state not in ["shoot","special","finisher"]:
		p.pitch=move_toward(p.pitch,0.,dt*7.5)
	var speed:=6.9 if run else 5.52
	var desired:=movement*speed
	if p.hand!="knife":
		var gun:Dictionary=Arsenal.GUNS[p.hand]
		desired*=gun.ads if aiming else gun.walk
	elif aiming:desired*=.63
	if _state in ["heavy","slash","special","finisher"] and _live(_attack_target):
		face=_direction(foes[_attack_target].pos)
	if _state!="":
		_time_left=maxf(0.,_time_left-dt)
		p.phase=1.-_time_left/_time_full
	if _state=="dodge":
		if p.action=="slide":
			p.vel=_dash_dir*(2.45+10.4*(1.-smoothstep(.06,.92,p.phase)))
		else:p.vel=_dash_dir*(5.2+(1.-p.phase)*10.8)
		p.pos=space.walker(p.pos,p.vel*dt)
		orient(p,_dash_dir,22.,dt)
	elif _state=="hurt" or _state=="parry":
		p.vel=p.vel.move_toward(Vector3.ZERO,36.*dt)
		p.pos=space.walker(p.pos,p.vel*dt)
	elif guarding:
		orient(p,face,18.,dt)
		p.vel=p.vel.move_toward(desired*.37,52.*dt)
		p.pos=space.walker(p.pos,p.vel*dt)
		p.action="guard";p.phase=.75;p.amount=1.
	elif _state in ["slash","heavy"] or (_state in ["special","finisher"] and p.hand=="knife"):
		var fast:=_state in ["special","finisher"]
		var bias:=BLADE_BIAS if p.hand=="knife" else .067
		bias*=smoothstep(0.,.25,p.phase)*(1.-smoothstep(.81,.99,p.phase))
		orient(p,face.rotated(Vector3.UP,bias),36. if fast else 29.,dt)
		var rush:=Vector3.ZERO
		if _live(_attack_target):
			var lock:Vector3=foes[_attack_target].pos
			var gap:float=p.pos.distance_to(lock)
			var until:=.81 if fast else .51
			if p.phase<until and gap>1.105:
				var pace:=minf(30. if fast and p.phase<.38 else 8.5,(gap-1.1)/dt)
				rush=face*pace
		p.vel=desired*.23 if rush.is_zero_approx() else rush
		p.pos=space.walker(p.pos,p.vel*dt)
		_melee_frame()
	elif _state in ["shoot","special","finisher"]:
		orient(p,face,31.,dt)
		p.vel=p.vel.move_toward(desired*.7,46.*dt)
		p.pos=space.walker(p.pos,p.vel*dt)
		if _state=="shoot":
			p.amount=1. if _aimed_shot() else .65
			if p.phase<.54:p.yaw=atan2(-_bore.x,-_bore.z)
		else:
			var rounds:=6 if _state=="finisher" else 4
			while _hit_stage<rounds and p.phase*rounds>=_hit_stage+.2:
				_hit_stage+=1
				_round(36. if rounds==6 else 23.,true)
		# Each actual round resets the visible slide and recoil, including
		# short bursts. Action time and cancellation remain independent.
		var stroke:float=Arsenal.GUNS[p.hand].pose if _state=="shoot" else (.215 if p.hand=="pistol" else .145)
		p.phase=clampf(_kick_clock/stroke,0.,1.)
	else:
		var direction:=face
		var advance:=false
		if not bool(_held.get("attack",false)) or movement.length_squared()>.0025:_out_of_reach=0.
		if _state=="reload":
			p.reload=_time_left
			desired*=.78
		elif bool(_held.get("attack",false)) and p.hand=="knife" and _live(target) and movement.length_squared()<.0025:
			if p.pos.distance_to(foes[target].pos)<=assist_range:
				desired=steer(p,foes[target].pos,dt)*6.32
				direction=desired
				advance=true
				_out_of_reach=0.
			else:
				_out_of_reach+=dt
				if _out_of_reach>.78 and hint_left<=0.:
					say("向前移动，靠近目标" if p.gun=="" else "靠近目标，或切换枪械",GOLD,1.05)
					_out_of_reach=-1.6
		elif not aiming and not raised and movement.length_squared()>.002 and not _live(target) and not _held.has("view_forward"):
			direction=movement
		if advance and p.nav_left>0.:
			# Keep the navigation steering free of residual tangential inertia.
			p.vel=desired
		else:p.vel=p.vel.move_toward(desired,56.*dt)
		p.pos=space.walker(p.pos,p.vel*dt)
		orient(p,direction,14.,dt)
		if _state!="reload":
			if sprint and (p.pos-start).length_squared()>dt*dt*1.44:
				p.action="sprint";p.phase=p.walk;p.amount=1.
			elif raised or (aiming and p.vel.length_squared()<.09):
				p.action="aim";p.phase=.7;p.amount=1. if aiming else .65
			elif relaxed and p.hand!="knife":
				p.action="carry";p.phase=fposmod(p.phase+dt*.37,1.);p.amount=clampf(p.vel.length()/6.,.0,1.)
			else:gait(p,dt)
	if _state not in ["dodge","slash","special","finisher","heavy"]:
		p.vel=(p.pos-start)/dt
	_last_aim=forward(p)

func _melee_frame() -> void:
	var phase:float=player.phase
	match _state:
		"slash":
			if phase>=.34 and _hit_stage==0:
				player.phase=.34
				_hit_stage=1
				_swing(2.32 if _link<3 else 2.68,.15,
					float([28.,33.,42.,59.][_link-1]),float([18.,21.,37.,58.][_link-1]),"strike")
		"heavy":
			if phase>=.51 and _hit_stage==0:
				player.phase=.51
				_hit_stage=1
				_swing(2.66,.08,53.,98.,"heavy")
		"special":
			var times:=DOUBLE
			while _hit_stage<times.size() and phase>=times[_hit_stage]:
				player.phase=times[_hit_stage]
				_hit_stage+=1
				_swing(3.25,-.48,46.,48.,"special")
		"finisher":
			var times:=TRIPLE
			while _hit_stage<times.size() and phase>=times[_hit_stage]:
				player.phase=times[_hit_stage]
				_hit_stage+=1
				_swing(3.25,-1.,79.,95.,"finisher")

func _swing(reach:float,cone:float,raw:float,plate:float,kind:String) -> void:
	var p:=player
	var facing:=forward(p).rotated(Vector3.UP,-BLADE_BIAS if p.hand=="knife" else -.067)
	var at:Vector3=p.pos+CHEST
	var mark:=at+facing*1.62
	var connected:=false
	fx.emit(kind,at,mark,ALLY)
	for f in foes:
		if f.hp<=0.:continue
		var apart:Vector3=f.pos-p.pos
		if apart.length()>reach or facing.dot(apart.normalized())<cone-.001:continue
		if not space.can_cut(p.pos,f.pos):continue
		var force:=1.46 if _counter_hit else 1.
		harm(f,raw*force,plate,kind)
		connected=true
	if hit_bystander.is_valid():
		for f in bystanders:
			if f.hp<=.0:continue
			var toward:Vector3=f.pos-p.pos
			if toward.length()<=reach and facing.dot(toward.normalized())>=cone and space.can_cut(p.pos,f.pos):
				hit_bystander.call(f.uid,raw,p.pos)
	if connected:
		if kind in ["heavy","finisher"]:_freeze=maxf(_freeze,.046)
		else:_freeze=maxf(_freeze,.023)

func _align(ability:bool)->void:
	var eye:=_eye if _eye.is_finite() else _tap_eye
	var ray:=_ray if _eye.is_finite() else _tap_ray
	if not manual_aim:eye=Vector3.INF
	var assist:=-1
	var goal:=_goal()
	if _live(target) and (ability or goal==foes[target].pos):assist=target
	var point:=goal+Vector3.UP*1.31 if goal.is_finite() else Vector3(player.pos)+Vector3.UP*1.43+_last_aim*float(Arsenal.GUNS[player.hand].reach)
	_barrel.targets.bystanders=bystanders
	_barrel.prepare(space,foes,player,eye,ray,assist,point)

func _sights()->void:
	manual_aim=_pointing()
	if player.hand=="knife":
		aim_contact=Vector3.INF;aim_id=-1;aim_zone="miss";aim_blocked=false;aim_muzzle_blocked=false
		spread=0.
		return
	_align(false)
	var preview:=_barrel.trace(space,foes)
	aim_contact=preview.point
	aim_id=preview.target
	aim_zone=preview.zone
	aim_blocked=preview.blocked
	aim_muzzle_blocked=preview.zone=="cover" and preview.get("obstructed",false)
	if manual_aim and _live(aim_id):target=aim_id
	_grouping()

func _grouping()->void:
	var aimed:=_aimed_shot()
	spread=Ballistics.cone(player.hand,aimed,player.vel.length(),bloom)
	if player.hand=="lmg" and player.braced:spread*=.48
	if not manual_aim and player.hand!="shotgun":
		# Keep assisted groups near chest width. A long hip-fire burst can
		# still drift out to the arms, especially on the harder settings.
		var radius:=float([.14,.20,.22][difficulty])+(.0 if aimed else .04)
		spread=minf(spread,radius/maxf(1.,player.pos.distance_to(_barrel.goal)))

func _round(raw:float,ability:bool,follow_up:bool=false) -> void:
	var p:=player
	if not _live(target):_lock()
	# Special attacks re-acquire between rounds. A follow-up from the burst
	# card samples the moved shooter on its own tick just like a normal shot.
	if ability or follow_up:_align(ability)
	var cone:=0. if ability else spread
	var gun:Dictionary=Arsenal.GUNS[p.hand]
	var contacts:Array[Dictionary]=[]
	# The existing special and finisher fire concentrated piercing rounds
	# with a fixed damage budget, independent of the equipped magazine.
	if p.hand=="shotgun" and not ability:
		contacts=_barrel.shell(space,foes,cone,stats.shot)
	else:contacts.append(_barrel.trace(space,foes,Ballistics.pattern(_burst_index,bloom,cone)))
	p.yaw=_barrel.yaw
	p.pitch=_barrel.pitch
	_bore=forward(p)
	var pistol:bool=p.hand=="pistol"
	var recoil:float=gun.kick*(.71 if _aimed_shot() else 1.)*(1.+bloom*.1)
	if p.hand=="lmg" and p.braced:recoil*=.61
	var masked:bool=pistol and p.get("suppressed",false) and not ability
	if masked:recoil*=.844
	stats.shot+=1
	_kick_clock=0.;shot_age=0.
	var lead:=contacts[0]
	fx.emit("shot",lead.origin,lead.point,ALLY)
	cue.emit(p.hand,.9 if pistol else .76,.98+.03*float((stats.shot-1)%3))
	if lead.target>=0:stats.shot_hits+=1
	var plates:Dictionary={}
	for i in contacts.size():
		var hit:=contacts[i]
		hit.merge({"weapon":p.hand,"secondary":i>0,"armor":false,"armor_damage":0.,
			"damage":0.,"killed":false,"staggered":false,"broken":false})
		var scale:=1. if ability else Arsenal.falloff(p.hand,hit.origin.distance_to(hit.point))
		if hit.target>=0:
			var f:=foes[hit.target]
			var power:=raw*scale
			if not ability and _aimed_shot():power*=1.09
			if masked and hit.zone=="head" and not f.boss and f.role!="heavy":power=maxf(power,41.)
			if _counter_hit:power*=1.46
			if not ability:power*=Arsenal.player_hit(hit.zone)
			if contacts.size()>1 and hit.get("plate",false):
				if not plates.has(hit.target):plates[hit.target]=[]
				hit.damage=power*(HEAD_DAMAGE.shotgun if hit.zone=="head" else 1.)
				plates[hit.target].append(hit)
			elif hit.zone=="shield" and f.armor<=0.:
				# Fragments of a shield just broken by the same shell still
				# intercept the pellets that hit that shield's solid face.
				hit.armor=true
			else:
				harm(f,power,27. if ability else gun.plate*scale,"pierce" if ability else "bullet",hit)
		elif hit.uid>=1001 and hit_bystander.is_valid():
			if hit_bystander.call(hit.uid,raw*scale*(2. if hit.zone=="head" else 1.),hit.origin) and i==0:
				cue.emit("cloth",.52,.94)
		elif i==0 and hit.zone!="miss":
			fx.emit("metal",hit.point,hit.origin,GOLD)
			if hit.blocked:
				stats.blocked+=1
				if _live(target) and _notify_armor<=0. and hint_left<=0.:
					_notify_armor=3.3
					say("等他露头，或从侧面接近" if foes[target].in_cover else "弹道被挡住了，换个角度",GOLD,1.1)
	for group in plates.values():_plate_impact(group)
	var report:=lead if contacts.size()==1 else _shell_report(contacts)
	report.merge({"suppressed":masked,"ability":ability,"manual":manual_aim,
		"spread":cone,"recoil":recoil,"seq":stats.shot})
	if not ability:
		_burst_index+=1
		bloom=minf(1.,bloom+gun.bloom)
		_grouping()
		player.reload_saved=0.
	last_shot=report
	shot.emit(report)

## A training plate measures all the pellets and then tips just once.
## The first contact controls scoring. The range applies its head multiplier
## to that contact, so feed it the equivalent unmultiplied impulse.
func _plate_impact(group:Array)->void:
	var lead:Dictionary=group[0]
	var initial:float=lead.damage
	var power:=0.
	for hit in group:power+=hit.damage
	if lead.zone=="head":power/=HEAD_DAMAGE.shotgun
	harm(foes[lead.target],power,0.,"bullet",lead)
	lead.damage=initial

## One casing, muzzle flash, recoil impulse and accuracy sample per shell.
## Keep each contact independent of the totals (no cycles in the report).
static func _shell_report(contacts:Array[Dictionary])->Dictionary:
	var result:=contacts[0].duplicate()
	result.pellets=contacts
	for i in range(1,contacts.size()):
		var hit:=contacts[i]
		result.damage+=hit.damage
		result.armor_damage+=hit.armor_damage
		result.armor=result.armor or hit.armor
		result.broken=result.broken or hit.broken
		result.killed=result.killed or hit.killed
		result.staggered=result.staggered or hit.staggered
		if hit.has("points"):result.points=result.get("points",0)+hit.points
	return result

func _gain(amount:float) -> void:
	player.focus=minf(100.,player.focus+amount)

func _interrupt(f:Dictionary,time:float) -> void:
	f.stun=maxf(f.stun,time)
	f.in_cover=false;f.duck=0.
	f.warning="";f.wind=0.;f.warning_left=0.;f.pattern=""
	f.sweep=false
	f.rush_left=0.;f.recovery=0.
	f.action="hurt";f.phase=0.;f.wait=maxf(f.wait,time+.32)
	f.resist=1.34

## A worn plate covers the frontal torso. A carried shield has its own
## articulated surface: firing around it is possible while its bearer aims.
func harm(f:Dictionary,power:float,plate:float,how:String,contact:Dictionary={}) -> void:
	if f.hp<=0. or won or lost:return
	var ballistic:=not contact.is_empty()
	var secondary:bool=contact.get("secondary",false)
	var zone:String=contact.get("zone","body")
	var at:Vector3=contact.get("point",f.pos+CHEST)
	var from:Vector3=contact.get("origin",player.pos+CHEST)
	var v:Vector3=(from-f.pos).slide(Vector3.UP).normalized() if how=="support" else (player.pos-f.pos).normalized()
	var plated:bool=f.armor>0. and forward(f).dot(v)>-.08 and how!="finisher"
	var shield:=zone=="shield"
	var buckshot:bool=shield and f.kind=="shield" and contact.get("weapon","")=="shotgun" and how in ["bullet","support"]
	if buckshot:
		# Each real plate contact wears 13 at point blank. A pellet that
		# breaks the final millimetre does not also reach the person.
		plate=13.*Arsenal.falloff("shotgun",from.distance_to(at))*float(contact.get("partner_power",1.))
	if ballistic:
		plated=shield or (plated and f.kind!="shield" and zone=="body")
		if zone=="head":
			power*=1.85 if f.boss else float(HEAD_DAMAGE[contact.get("weapon",player.hand)])
			if not secondary:stats.headshots+=1
		elif zone in ["arm","leg"]:
			power*=.73 if zone=="arm" else .8
			if not secondary:stats.limb_hits+=1
	var damage:=power
	var type:="hit"
	var broke:=false
	var stun_before:float=f.stun
	var cheat_hit:bool=Arsenal.one_shot and (how!="support" or contact.get("partner_manual",false))
	if plated:
		var past:float=f.armor
		f.armor=maxf(0.,f.armor-plate)
		broke=f.armor<=0.
		var scale:=.61 if how in ["heavy","special","pierce"] else .12
		if shield:scale=.42 if how=="pierce" else .025
		elif how in ["bullet","support"] and contact.get("weapon",player.hand)=="sniper":scale=.42
		damage*=scale if buckshot else lerpf(1.,scale,clampf(past/maxf(plate,.1),0.,1.))
		type="metal"
		if ballistic:
			contact.armor=true
			contact.material="shield" if shield else "armor"
			contact.armor_damage=past-f.armor
			if not secondary:stats.armor_hits+=1
		if not broke and _notify_armor<=0. and (how=="strike" or how=="bullet") and _state!="dodge":
			_notify_armor=4.6
			say("正面有护甲，重击或绕后",GOLD,1.35)
	if cheat_hit:
		if plated and f.armor>0.:
			if ballistic:contact.armor_damage=f.armor
			f.armor=0.
			broke=true
		damage=maxf(damage,f.hp)
	if not secondary:fx.emit(type,at,from,GOLD if plated else ALLY)
	if broke:
		fx.emit("break",at,at,GOLD);cue.emit("break",.93,1.)
		_interrupt(f,.45 if buckshot else (1.04 if shield else (.52 if f.boss else .86)))
		stats["break"]+=1
		say("护甲破裂",GOLD,.72)
	else:
		if not secondary:cue.emit(type,.63 if how=="bullet" else .84,1.03-.032*(chain%4))
		if not plated and f.resist<=0. and f.warning!="red" and f.rush_left<=0. and not f.boss:
			if how in ["heavy","finisher","special","counter"] or how=="strike" and _link==3:
				_interrupt(f,.31)
			elif zone=="head":_interrupt(f,.36)
			elif zone=="leg":_interrupt(f,.21)
			elif zone=="arm" and f.warning in ["gold","gun"]:_interrupt(f,.17)
	f.hit=.072 if plated and not broke else (.17 if zone=="head" else .125)
	var value:=minf(damage,f.hp)
	f.hp=maxf(0.,f.hp-value)
	var direction:Vector3=from.direction_to(at)
	if direction.length_squared()<.01:direction=-v
	var strength:=.43 if plated and not broke else (.92 if ballistic else .73)
	if f.role=="heavy":strength*=.74
	if broke or f.hp<=.0:strength=1.08
	Reaction.start(f,at-f.pos,direction,zone,strength)
	if ballistic:
		contact.damage=value
		contact.broken=broke
		contact.killed=f.hp<=0.
		contact.staggered=f.hp>0. and f.stun>stun_before
		if contact.killed:stats.shot_kills+=1
	stats.damage+=value
	if not secondary:
		stats.hits+=1
		chain+=1;best=maxi(best,chain);_chain_left=2.15
		hit_flash=1.
		if _state!="finisher":_gain(2.85 if how=="bullet" else 4.9)
	if f.hp<=0.:
		if f.kind not in ["chief","warden"]:f.fall_axis=Reaction.fall_axis(space,f,direction)
		f.in_cover=false;f.duck=0.
		f.action="death"
		f.phase=0.;f.vel=Vector3.ZERO;f.stun=0.
		f.warning="";f.wind=0.;f.warning_left=0.;f.rush_left=0.;f.pattern=""
		f.sweep=false
		kills+=1
		_gain(5.5)
		if kills>=total:
			_ending=true;_finish_wait=.18


func _perfect(foe:Dictionary,evade:bool) -> void:
	if player.hp<=0. or _ending:return
	perfects+=1
	counter=1.08
	_freeze=maxf(_freeze,.047 if evade else .062)
	slow=maxf(slow,.2)
	_gain(18.)
	player.invulnerable=maxf(player.invulnerable,.275)
	if evade:
		stats.evades+=1
		fx.emit("perfect",player.pos,player.pos,MINT)
		cue.emit("perfect",1.,1.)
		say("完美闪避",MINT,.69)
	else:
		stats.parries+=1
		parry_left=0.
		_begin("parry",.224)
		var point:Vector3=player.pos+CHEST+(foe.pos-player.pos).normalized()*.52
		fx.emit("deflect" if foe.pattern=="shot" else "parry",point,foe.pos+CHEST,MINT)
		cue.emit("parry",1.,1.)
		say("弹反",MINT,.69)
		_interrupt(foe,.64 if not foe.boss else .36)

func incoming(foe:Dictionary,base:float,red:bool,bullet:bool=false) -> void:
	var p:=player
	if p.hp<=0. or p.invulnerable>0. or _ending:return
	if not red and guarding and parry_left>0.:
		_perfect(foe,false)
		return
	if Arsenal.god_mode:
		p.hp=p.max_hp
		return
	var damage:float=base*float([.68,1. if bullet else 1.14,1.31 if bullet else 1.42][difficulty])
	var hit:Vector3=p.pos+CHEST
	damage_from=foe.pos;damage_age=0.;recovering=false
	if not red and guarding:
		damage*=.19
		stats.guard+=1
		cue.emit("guard",.9,1.)
		fx.emit("guard",hit,foe.pos+CHEST,GOLD)
	else:
		cue.emit("hurt",.94,.98)
		fx.emit("hit",hit,foe.pos+CHEST,ENEMY)
		chain=0;_link=0;damage_flash=1.
		# A burst must not stun-lock the player. Ballistic hits leave
		# movement, aiming and the dodge buffer alone. A guard, rescue
		# or a roll still grants its normal full invulnerability.
		if not bullet:p.vel=(p.pos-foe.pos).normalized()*2.6
		if not bullet and (red or _state not in ["slash","heavy","reload","shoot","special"]):
			_begin("hurt",.19 if red else .14)
			p.stun=_time_full
		p.invulnerable=.06 if bullet else .33
		p.hit=.138
	stats.injury+=minf(p.hp,damage)
	p.hp=maxf(0.,p.hp-damage)
	if p.hp<=0.:
		wall.release(self)
		if not _try_rescue():_defeat()

# Only outdoor co-op may defer defeat. A failed rescue uses exactly the
# same fall, warning cleanup and retry delay as an ordinary lethal hit.
func _try_rescue()->bool:
	return false

func _defeat()->void:
	player.hp=.0
	player.action="death";player.vel=Vector3.ZERO;player.phase=.0;player.reload=.0
	_time_left=.0;_ending=true;_finish_wait=.76
	for enemy in foes:
		if enemy.hp<=.0:continue
		enemy.warning="";enemy.wind=.0;enemy.warning_left=.0;enemy.locked=false
		enemy.vel=Vector3.ZERO
	cue.emit("death",.9,1.)
