## Opponents use the same solid geometry as the player's real-time actions.
## Firing orders use an internal gun lock. Only close attacks or a thrown
## explosive send the red / gold signals understood by the HUD and audio.
extends RefCounted

const CHEST:=Vector3(0,1.25,0)
const BULLET:=Color("f27659")
const METAL:=Color("ffbc60")
const Sight=preload("res://cast/op_sight.gd")
const Special=preload("res://combat/specialists.gd")
const Move=preload("res://combat/sim_maneuver.gd")
const Plan=preload("res://combat/sim_plan.gd")

## Both field and deck orders run on the same clocks. An existing order
## owns the actor through its wind-up, release and recovery.
static func busy(sim,f:Dictionary,dt:float,clear:bool) -> bool:
	sim.Reaction.decay(f,dt)
	f.hit=maxf(0.,f.hit-dt)
	f.wait=maxf(0.,f.wait-dt)
	f.resist=maxf(0.,f.resist-dt)
	f.move_cd=maxf(0.,f.move_cd-dt)
	f.ordnance_cd=maxf(.0,f.ordnance_cd-dt)
	Move.observe(sim,f,dt,clear)
	if f.stun>0.:
		f.sweep=false
		f.stun=maxf(0.,f.stun-dt)
		f.vel=Vector3.ZERO
		f.phase=minf(1.,f.phase+dt*4.)
		f.action="hurt" if f.phase<.98 else "guard"
		f.amount=1.
		return true
	if f.rush_left>0.:
		_rush(sim,f,dt)
		return true
	if f.warning!="":
		if f.pattern in ["grenade","rocket"]:Special.launch(sim,f,dt)
		elif f.sweep:Special.sweep(sim,f,dt)
		elif f.pattern=="shot" and f.get("volley",0)>0:_burst(sim,f,dt,clear)
		else:_watch(sim,f,dt)
		return true
	if f.recovery>0.:
		f.recovery=maxf(0.,f.recovery-dt)
		f.phase=1.-f.recovery/f.recovery_full
		f.vel=Vector3.ZERO
		return true
	return false

static func tick(sim,f:Dictionary,dt:float) -> void:
	var clear:=Special.visible(sim,f)
	if busy(sim,f,dt,clear):return
	var to:Vector3=sim.player.pos-f.pos
	var d:=to.length()
	var direction:=to.normalized()
	if f.fixed:
		if Special.descend(sim,f,dt):return
		# A last isolated gunner can be flanked. Leave the heavy gun on
		# its original post and walk to the next angle with a sidearm.
		var lane:=clear and Special.can_bear(sim,f) and _within(sim,f,"shot",d)
		if f.kind=="gunner" and sim.kills+1==sim.total and sim._reinforcements.is_empty():
			f.no_lane=.0 if lane else float(f.get("no_lane",.0))+dt
			if f.no_lane>=4.:
				f.fixed=false;f.kind="sentry";f.hand="pistol"
				f.label="机枪手";f.wait=.68;f.sight=.0;f.nav_left=.0
				f.action="guard";f.pitch=.0;f.phase=.0
				return
		# The gun stays on its mount while the operator turns and reloads.
		Special.hold(sim,f,dt,clear)
		if lane and f.sight>.19 and f.wait<=.0:
			if sim.forward(f).dot(direction.slide(Vector3.UP).normalized())>.985 and _open_slot(sim,f):
				if Move.partner_in_lane(sim,f,direction,d)==INF:_telegraph(sim,f,"shot",d)
		return
	if f.get("post_time",.0)>sim.elapsed and d>4. and f.hp==f.max_hp and f.armor==f.max_armor and not f.misfire:
		f.vel=Vector3.ZERO
		f.action="guard";f.phase=.62
		return
	f.pitch=move_toward(f.pitch,0.,dt*1.4)
	f.in_cover=false
	if f.avoid>0. and clear:
		f.avoid=maxf(0.,f.avoid-dt)
		f.action="hesitate";f.vel=Vector3.ZERO
		f.phase=1.-clampf(f.avoid/f.avoid_full,0.,1.)
		var drift:=smoothstep(.41,.98,f.phase)
		f.pitch=-drift*atan2(1.41,d+.83)
		sim.orient(f,direction.rotated(Vector3.UP,f.off*drift*atan2(1.86,d+.83)),6.,dt)
		if f.avoid<=0. and f.misfire:_miss(sim,f)
		return
	if f.misfire and clear and sim.forward(f).dot(direction)>.96:
		_miss(sim,f)
		return
	if f.boss and not f.aggressive and f.hp<f.max_hp*.55:
		f.aggressive=true
		f.wait=.24
		f.attacks=0
		f.resist=.56
		if f.kind=="chief":f.hand="knife"
		elif f.armor<=0. and f.kind=="warden":
			f.armor=65.
			sim.say("重甲卫士护住了正面",METAL,1.1)
		sim.cue.emit("gear",.91,.86)
	if Move.recoil(sim,f,dt):return
	if clear and sim.player.in_cover and f.kind in Move.RIFLES and (f.kind!="grenadier" or f.ordnance_cd>.0) and sim.space.shield_from(f.pos,sim.player.pos).is_finite():
		f.flank=minf(2.,f.flank+dt)
	else:f.flank=0.
	if not f.misfire and Move.react(sim,f,dt,d,direction):return
	var mode:=Plan.style(f,d)
	var pursue:bool=not clear or f.flank>1.85 or not _within(sim,f,mode,d)
	var crossed:=false
	if not pursue and mode in ["shot","charge"]:
		crossed=Move.partner_in_lane(sim,f,direction,d,mode=="charge")<INF
	# An unopened angle costs a moment to acquire. Neither a partner nor a
	# hidden player should cause an instant 180 degree turn into a new tell.
	var ready:bool=not pursue and not crossed and not f.misfire and f.wait<=0. and f.flank<.95
	if f.get("plan","")=="flank" and sim.elapsed<f.until and d>3.45 and f.pos.distance_squared_to(f.sector)>.71:
		ready=false
	if ready and f.seek_time<=0. and f.sidestep<.12 and f.sight>.115 and sim.forward(f).dot(direction)>.91:
		if _open_slot(sim,f,mode) and _telegraph(sim,f,mode,d):return
	Move.move(sim,f,dt,d,direction,mode,pursue,crossed)

static func _within(sim,f:Dictionary,mode:String,d:float) -> bool:
	match mode:
		"slam":return d<3.21 and sim.space.can_cut(f.pos,sim.player.pos)
		"slash":return d<2.5 and sim.space.can_cut(f.pos,sim.player.pos)
		"charge":return d<11. and sim.space.can_run(f.pos,sim.player.pos)
		"grenade":return d<=16.5
		"rocket":return d<=26.
	if f.kind=="marksman":return d<32.
	if f.kind=="gunner":return d<27.
	if f.kind=="shotgun":return d<10.
	if f.kind=="smg":return d<15.5
	return d<13.6

# Never let one side of split-screen consume the other side's budget.
# A machine-gun sweep covers both shoulders and occupies two fire lanes.
static func _open_slot(sim,f:Dictionary,mode:String="shot")->bool:
	if sim.alert_gap>.0:return false
	var budget:int=1 if sim.index==0 else sim.difficulty+1
	var cost:int=mini(budget,2 if mode=="shot" and f.kind=="gunner" else 1)
	var partner:bool=f.get("aim_ally",false)
	var coast:bool=f.has("aim_section")
	var coop:bool=sim.index>=14 and sim.get("partner")!=null and sim.partner.get("local")==true
	# During rescue there is only one player left to move and interact.
	if partner and sim.player.get("down",false):budget=1;cost=1
	for other in sim.foes:
		if other.hp<=0. or other.uid==f.uid or (coop and other.get("aim_ally",false)!=partner):continue
		if coast and f.get("assigned_uid",-1)!=other.get("assigned_uid",-1):continue
		if other.rush_left>.0:return false
		if other.warning!="":
			cost+=2 if other.pattern=="shot" and other.kind=="gunner" else 1
			if other.warning!="gun" and other.warning_left<.31:return false
	return cost<=budget

# Round count, period, damage. Heavy weapons have their own sweep and
# ordnance controllers. One burst owns its target through the last round.
const RIFLE:=[3,.115,6.]
const CARBINE:=[5,.08,4.]
const HANDGUN:=[2,.18,8.]
const SCATTER:=[1,.0,2.65]
const SNIPER:=[1,.0,31.]
const MOUNT:=[9,.105,8.5]
static func _load(f:Dictionary)->Array:
	match f.kind:
		"gunner":return MOUNT
		"marksman":return SNIPER
		"shotgun":return SCATTER
		"smg":return CARBINE
	return HANDGUN if f.hand=="pistol" else RIFLE

static func _sight_time(sim,f:Dictionary)->float:
	# Time spent raising the weapon is real animation. No warning icon,
	# target beam, colour-coded projectile or sound plays before release.
	var base:=.45
	match f.kind:
		"gunner":base=.97
		"marksman":base=1.31
		"shotgun":base=.54
		"smg":base=.39
	if sim.index==0:base*=1.24
	return base*float([1.21,1.,.90][sim.difficulty])*float(f.get("aim_scale",1.))

static func _telegraph(sim,f:Dictionary,style:String,_d:float) -> bool:
	Move.prepare(sim,f)
	var explosive:=style in ["grenade","rocket"]
	var red:bool=explosive or style in ["charge","slam"]
	# Never overlap two red areas on a small screen.
	if red:
		for other in sim.foes:
			if other.warning=="red" or not other.get("munitions",[]).is_empty():return false
	var duration:=.85
	match style:
		"charge":duration=1.02
		"slam":duration=.98
		"slash":duration=.72
	duration*=float([1.17,.91,.79][sim.difficulty])
	if f.aggressive:duration*=.89
	if sim.index==0:duration*=1.17
	if style=="shot":duration=_sight_time(sim,f)
	if explosive:
		f.pattern=style
		if not Special.aim(sim,f):
			f.pattern=""
			return false
		duration=f.anticipation
	for other in sim.foes:
		if other.warning in ["red","gold"] and absf(duration-other.warning_left)<.39:
			if explosive:f.pattern=""
			return false
	f.warning="gun" if style=="shot" else "red" if red else "gold"
	f.last_action=style
	if style=="slam":f.slam_cd=4.55
	f.pattern="smash" if style=="slam" else style
	f.attacks+=1
	f.wind=0.;f.locked=false;f.prepared=false
	f.warning_left=duration;f.anticipation=duration
	f.late=clampf(duration*(.43 if red else .32),.21,.42)
	if not explosive:f.aim=Special.target(sim,f).pos
	f.vel=Vector3.ZERO
	match f.pattern:
		"shot":
			var order:=_load(f)
			f.volley=0;f.sweep=false
			f.rounds=order[0];f.period=order[1];f.danger=order[2]
			f.radius=.44
			f.late=minf(.2,duration*.53)
			if f.kind=="marksman":
				f.late=.51 if sim.index>=14 else .45
				f.radius=.36
				if sim.index>=14:f.danger=25.
			elif f.kind=="gunner":
				f.late=.37
				if sim.index>=14:f.danger=7.5
		"charge":
			f.radius=.97 if f.boss else .86
			f.danger=32. if f.boss else 25.
		"smash":
			f.radius=2.43
			f.danger=33.
		"slash":
			f.radius=.97
			f.danger=23. if f.boss else 17.
	f.amount=.82 if style=="slash" and f.attacks%2==0 else 1.
	f.action="aim" if style=="shot" else "guard"
	f.phase=.42
	if explosive:Special.commit(f)
	else:_trace(sim,f)
	sim.alert_gap=float([.53,.39,.31][sim.difficulty])
	if style=="shot":
		sim.alert_gap=.066 if f.has("aim_section") else [.31,.20,.16][sim.difficulty]
		return true
	sim.stats[f.warning]+=1
	if style!="rocket" and not f.get("aim_ally",false):sim.cue.emit("red" if red else "warn",1. if red else .71,1.)
	return true

static func _trace(sim,f:Dictionary) -> void:
	var delta:Vector3=f.aim-f.pos
	var dir:Vector3=delta.normalized() if delta.length()>.001 else sim.forward(f)
	f.shoot_dir=dir
	f.yaw=atan2(-dir.x,-dir.z)
	match f.pattern:
		"shot":
			if f.kind in ["gunner","marksman"]:Special.sight(f,f.aim+Vector3.UP*1.32)
			else:_barrel(f,delta.length(),1.32)
			if f.pos.y>.1:
				var shoulder:Vector3=f.pos+Vector3.UP*1.4
				f.reach=shoulder.distance_to(sim.space.cast(shoulder,shoulder+dir*32.).point)
			else:f.reach=f.pos.distance_to(sim.space.first_hit(f.pos,f.pos+dir*float(f.get("ballistic_reach",32.))))
		"charge":
			var d:=clampf(delta.length()+1.24,2.7,12.24)
			f.reach=f.pos.distance_to(sim.space.first_hit(f.pos,f.pos+dir*d,true))
		"smash":
			f.reach=minf(delta.length(),1.5)
			f.aim=f.pos+dir*f.reach
		"slash":f.reach=2.24

## Compensate for the muzzle's shoulder offset without moving the centre
## of the danger lane. The grip and barrel tip are shared with the rig.
static func _barrel(f:Dictionary,d:float,height:float)->void:
	var rest:=Sight.muzzle(f.hand,.0)
	f.yaw+=asin(clampf(rest.x/maxf(.25,d),-.67,.67))
	f.pitch=atan2(height-rest.y,maxf(.92,d))

# Retain fractional time between rounds at 60 Hz. A strafe can escape
# this short cone. Leaving it never snaps a third bullet back to target.
static func _burst(sim,f:Dictionary,dt:float,clear:bool)->void:
	f.next_round-=dt
	f.warning_left=maxf(.0,f.next_round)
	f.phase=clampf(1.-f.next_round/maxf(.001,f.period),.0,1.)
	if f.next_round>.0:return
	var mark:=Special.target(sim,f)
	if not clear or mark.get("down",false):
		_cease(sim,f,true)
		return
	var delta:Vector3=mark.pos-f.aim
	var shift:float=.08 if f.kind=="smg" else .11
	f.aim+=delta.limit_length(shift)
	if f.aim.distance_squared_to(f.bead)>.36 or f.shoot_dir.dot(f.pos.direction_to(f.aim))<.94:
		_cease(sim,f,true)
		return
	_trace(sim,f)
	if Move.partner_in_lane(sim,f,f.shoot_dir,f.pos.distance_to(f.aim))<INF:
		_cease(sim,f,true)
		return
	_release(sim,f)

static func _release(sim,f:Dictionary)->void:
	f.action="shoot";f.phase=.0;f.locked=true
	if f.volley==0:
		f.bead=f.aim
		f.next_round=.0
	f.volley+=1
	f.next_round+=f.period
	f.warning_left=f.next_round
	_shoot(sim,f,false,f.danger,false)
	if f.warning!="gun" or f.stun>.0 or f.hp<=.0 or sim._ending:return
	if f.volley>=f.rounds:_cease(sim,f,false)

static func _cease(sim,f:Dictionary,cut:bool)->void:
	f.warning="";f.pattern="";f.wind=.0;f.warning_left=.0
	f.action="aim" if cut else "shoot";f.phase=.0
	f.recovery=.12 if cut else (.71 if f.kind=="shotgun" else .21)
	f.recovery_full=f.recovery
	f.sight=.0
	if cut:f.wait=.34
	elif f.kind=="marksman":f.wait=2.8
	elif f.kind=="shotgun":f.wait=1.4
	elif f.kind=="smg":f.wait=1.1
	elif f.hand=="pistol":f.wait=1.35
	else:f.wait=sim.rng.randf_range(.85,1.25)
	f.wait*=float([1.2,1.,.84][sim.difficulty])
	if sim.index==0:f.wait*=1.2

static func _watch(sim,f:Dictionary,dt:float) -> void:
	f.warning_left=maxf(0.,f.warning_left-dt)
	f.wind=1.-f.warning_left/f.anticipation
	f.vel=Vector3.ZERO
	if not f.locked:
		var mark:=Special.target(sim,f)
		var toward:Vector3=mark.pos-f.pos
		if f.sight<=0. or toward.normalized().dot(f.shoot_dir)<.68 or f.fixed and not Special.can_bear(sim,f):
			f.locked=true
		else:
			if f.pattern in ["smash","slash"]:
				var step:=minf(dt*3.1,maxf(0.,toward.length()-1.12))
				var start:Vector3=f.pos
				f.pos=sim.space.slide(f.pos,toward.normalized()*step)
				f.vel=(f.pos-start)/dt
			f.aim=mark.pos
			_trace(sim,f)
			if f.warning_left<=f.late:f.locked=true
	if f.warning=="red" and not f.prepared and f.warning_left<=.37:
		f.prepared=true
		if not f.get("aim_ally",false):sim.cue.emit("charge",1.,1.)
	if f.pattern in ["slash","smash"] and f.hand=="knife":
		f.yaw=atan2(-f.shoot_dir.x,-f.shoot_dir.z)+.191*smoothstep(.49,.87,f.wind)
	f.action="aim" if f.pattern=="shot" else "guard"
	f.phase=.42+.55*f.wind
	if f.pattern=="slash" and f.warning_left<.1785:
		f.action="slash";f.phase=.34-f.warning_left/.525
	elif f.pattern=="smash" and f.warning_left<.3417:
		f.action="heavy";f.phase=.51-f.warning_left/.67
	if f.warning_left>0.:return
	if f.pattern=="shot":
		if f.kind=="gunner":Special.sweep(sim,f,.0)
		else:_release(sim,f)
		return
	var red:bool=f.warning=="red"
	var mode:String=f.pattern
	var points:=float(f.danger)
	# Close the warning first. The hit can be countered and replace this actor's
	# action with a stagger or even take him out before the next actor runs.
	f.warning="";f.wind=0.
	f.recovery=.41
	f.recovery_full=f.recovery
	f.wait=sim.rng.randf_range(.8,1.19)
	f.wait*=float([1.17,.85,.73][sim.difficulty])
	if f.aggressive:f.wait*=.68
	f.phase=0.
	match mode:
		"charge":
			f.rush_left=clampf(float(f.reach)/(13.9 if f.kind=="chief" else 12.4),.24,1.)
			f.rush=f.rush_left
			f.rush_origin=f.pos
			f.rush_speed=f.shoot_dir*(f.reach/f.rush)
			f.rush_hit=false
			f.action="charge"
		"smash","slash":
			var big:=mode=="smash"
			f.action="heavy" if big else "slash"
			f.phase=.51 if big else .34
			f.recovery_full=.67 if big else .525
			f.recovery=f.recovery_full*(1.-f.phase)
			sim.cue.emit("heavy" if big else "light",.7,.89)
			sim.fx.emit("heavy" if big else "strike",f.pos+CHEST,f.pos+CHEST+f.shoot_dir*1.6,BULLET)
			if danger(sim,f):sim.incoming(f,points,red)
	if mode!="charge":f.pattern=""

static func _rush(sim,f:Dictionary,dt:float) -> void:
	var previous:Vector3=f.pos
	f.rush_left=maxf(0.,f.rush_left-dt)
	var t:float=1.-f.rush_left/f.rush
	# A moving start out of the wind-up and a short plant at the far end.
	# Integrate the same distance at any time scale, including a perfect roll.
	var travel:float=f.reach*lerpf(t,smoothstep(0.,1.,t),.42)
	var goal:Vector3=f.rush_origin+f.shoot_dir*travel
	var pace:float=1.32*f.rush_speed.length()+1.
	f.pos=sim.space.slide(previous,(goal-previous).limit_length(pace*dt))
	f.vel=(f.pos-previous)/dt
	f.phase=t
	var closest:=Geometry3D.get_closest_point_to_segment(sim.player.pos,previous,f.pos) if previous.distance_squared_to(f.pos)>.00001 else previous
	# A teammate can jostle this actor. Never widen or displace the red
	# footprint because of that collision after the player has committed.
	var inside:=_in_lane(f,sim.player.pos-f.rush_origin)
	if inside and not f.rush_hit and closest.distance_to(sim.player.pos)<=float(f.radius) and sim.space.can_cut(closest,sim.player.pos):
		f.rush_hit=true
		if sim.player.action not in ["dodge","slide"] or sim.player.invulnerable<=0.:
			f.rush_left=0.
			sim.incoming(f,f.danger,true)
	if f.rush_left<=0.:
		f.vel=Vector3.ZERO;f.pattern="";f.action="guard"
		f.phase=.54;f.recovery=.28;f.recovery_full=.28/.46
		f.wait=maxf(f.wait,.53 if f.aggressive else .67)

static func _in_lane(f:Dictionary,delta:Vector3)->bool:
	var depth:=delta.dot(f.shoot_dir)
	if depth<0. or depth>f.reach:return false
	var side:Vector3=delta-depth*f.shoot_dir
	return side.length_squared()<=f.radius*f.radius

static func danger(sim,f:Dictionary) -> bool:
	# Only the player can trigger a timed dodge or parry.
	if f.pattern in ["grenade","rocket"]:return Special.danger(sim,f)
	return not f.get("aim_ally",false) and f.get("aim_section",-1)<0 and _danger(sim,f,sim.player)

static func _danger(sim,f:Dictionary,mark:Dictionary) -> bool:
	var delta:Vector3=mark.pos-f.pos
	match f.pattern:
		"shot","charge":
			if not _in_lane(f,delta) or not Special.visible(sim,f):return false
			if f.fixed and not Special.can_bear(sim,f):return false
			if f.pattern=="shot":return Move.partner_in_lane(sim,f,f.shoot_dir,delta.dot(f.shoot_dir))==INF
			return sim.space.can_cut(f.pos,mark.pos)
		"grenade","rocket":return Special.danger(sim,f)
		"smash":
			return mark.pos.distance_to(f.aim)<f.radius and sim.space.can_cut(f.pos,mark.pos)
		"slash":
			return delta.length()<=f.reach and delta.normalized().dot(f.shoot_dir)>=cos(.97) and sim.space.can_cut(f.pos,mark.pos)
	return false

## The first guards know the face under the visor. Their weapons visibly
## come up, drift aside and strike the ground off the player's shoulder.
static func _miss(sim,f:Dictionary) -> void:
	f.misfire=false
	f.avoid=0.
	f.volley=1;f.rounds=1
	f.action="shoot";f.phase=0.
	f.wait=.71;f.recovery=.28;f.recovery_full=.28
	var line:Vector3=sim.player.pos-f.pos
	var side:=line.normalized().rotated(Vector3.UP,PI*.5)*float(f.off)
	f.aim=sim.player.pos+side*1.86+line.normalized()*.83
	f.shoot_dir=(f.aim-f.pos).normalized()
	f.yaw=atan2(-f.shoot_dir.x,-f.shoot_dir.z)
	_barrel(f,f.pos.distance_to(f.aim),0.)
	sim.stats.deliberate+=1
	if sim.stats.deliberate==1:sim.cue.emit("static",.77,1.)
	_shoot(sim,f,false,0.,true)

static func _shoot(sim,f:Dictionary,red:bool,power:float,miss:bool) -> void:
	var dir:Vector3=f.shoot_dir
	var origin:=Special.muzzle(f)
	var mark:=Special.target(sim,f)
	var partner:bool=f.get("aim_ally",false)
	var strikes:=not miss and _danger(sim,f,mark)
	if mark.get("down",false) or mark.hp<=.0:strikes=false
	elif not partner and mark.action in ["dodge","slide"] and mark.invulnerable>0.:strikes=false
	var cover:=Vector3.INF
	if strikes and mark.in_cover:cover=sim.space.shield_from(f.pos,mark.pos)
	var reach:float=f.get("ballistic_reach",32.)
	var target:Vector3=f.pos+dir*reach+Vector3.UP*1.34
	if miss:target=f.aim
	elif cover.is_finite():target=mark.pos+Vector3.UP*.71
	elif strikes:target=mark.pos+Vector3.UP*1.32
	else:
		# If a partner just entered a locked lane, check the shot short.
		var stop:=Move.partner_in_lane(sim,f,dir,reach)
		if stop<INF:target=f.pos+dir*maxf(.57,stop-.51)
	# A wall next to the muzzle can intercept the projectile before the
	# visible barrel tip, especially while turning out around a corner.
	var shoulder:Vector3=f.pos+Vector3.UP*1.46
	var caught:Dictionary=sim.space.cast(shoulder,origin)
	if caught.zone!="miss":
		# Do not turn a muzzle inside a wall into a shot from the shoulder.
		target=origin;origin=shoulder
		strikes=false;cover=Vector3.INF
	elif (target-origin).dot(dir)<.12:origin=shoulder
	var trace:Dictionary=sim.space.cast(origin,target)
	var contact:Vector3=trace.point
	if cover.is_finite():
		if not partner and f.get("aim_section",-1)<0:sim.stats.absorbed+=1
		# At a glancing angle the muzzle offset can put the tracer just
		# outside the lip. Honour the same protection shown by the HUD.
		if trace.zone=="miss":contact=cover+Vector3.UP*.89
	if trace.zone!="miss" or cover.is_finite():
		strikes=false
		sim.fx.emit("metal",contact,origin,METAL)
	var count:int=f.get("volley",1)
	f.trace=true
	if not miss:
		if f.kind=="gunner":f.trace=(count-1)%3==0
		elif f.kind=="shotgun":
			power*=_scatter(sim,f,origin,contact,trace,strikes,cover.is_finite(),mark) * sim.Arsenal.falloff("shotgun",origin.distance_to(contact))
		else:f.trace=count==1 or count==f.get("rounds",1)
	sim.round_source=f
	sim.fx.emit("shot",origin,contact,BULLET)
	sim.round_source={}
	sim.cue.emit(f.hand,.6,.91)
	if f.get("aim_section",-1)>=0:
		# The actual burst, clipped tracer and casualty use one order.
		# Suppression still applies when the target made it behind cover.
		sim.battle.platoon.incoming(sim,mark,origin,contact,power if strikes else .0)
	elif strikes:
		if partner:sim.partner.receive(sim,power,f.pos,true)
		else:sim.incoming(f,power,red,true)

# The centre pellet owns the flash and the single wound reaction. The
# remaining eight rays independently meet solid scenery and the silhouette.
# A protected target cannot be tagged by a stray ray around the lip.
static func _scatter(sim,f:Dictionary,origin:Vector3,contact:Vector3,first:Dictionary,strikes:bool,protected:bool,mark:Dictionary)->int:
	first.point=contact
	if strikes:first.zone="flesh"
	elif protected:first.zone="cover"
	f.pellets=[first]
	var hits:=int(strikes)
	var axis:=origin.direction_to(contact)
	var right:=axis.cross(Vector3.UP).normalized()
	var up:=right.cross(axis)
	var chest:Vector3=mark.pos+Vector3.UP*1.25
	var depth:=origin.distance_to(chest)
	for i in range(1,9):
		var offset:=Vector2.from_angle(i*2.39996323+f.attacks*.72)*sqrt(float(i)/8.)*.085
		var ray:Vector3=(axis+right*offset.x+up*offset.y).normalized()
		var reach:=minf(19.,Move.partner_in_lane(sim,f,ray,19.))
		var end:=origin+ray*reach
		var lane:=origin+ray*depth-chest
		var touch:=strikes and depth<reach and lane.slide(Vector3.UP).length_squared()<.34*.34 and absf(lane.y)<.49
		if touch:end=origin+ray*depth
		var hit:Dictionary=sim.space.cast(origin,end)
		if touch and hit.zone=="miss":
			hit.zone="flesh"
			hits+=1
		f.pellets.append(hit)
	return hits
