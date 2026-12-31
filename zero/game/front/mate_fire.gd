## Support rifle. Isolated from the player's aim preview, shot reports, burst
## pattern and RNG. Only place rounds into the simulation on fixed ticks.
extends RefCounted

const Arsenal=preload("res://combat/arsenal.gd")
const Targets=preload("res://combat/sim_targets.gd")
const Sight=preload("res://cast/op_sight.gd")
const Ballistics=preload("res://combat/sim_ballistics.gd")
const MAG:=24
const LOAD:=1.73
const REACH:=43.
const MARK_RANGE:=155.
const UP:=Vector3.UP
# Only the named second operator has this multiplier. Platoon fire shares
# resolve() for hit accounting, but keeps its independent weapon profiles.
const PARTNER_POWER:=2.
const CLOSE_RANGE:=10.
var rounds:Array[Dictionary]=[]
var target:=-1
var _geometry:=Targets.new()
var _scan:=.0
var _delay:=.74
var _burst:=0
var _shots:=0
var _spent:Dictionary={}

static func duration(hand:String)->float:
	return LOAD if hand=="rifle" else Arsenal.GUNS[hand].reload

# When an AI takes over a blade, draw the owner's last gun only when
# combat actually requires a shot. No assistance means no forced switch.
func _draw(a:Dictionary)->void:
	a.hand=a.gun
	a.capacity=Arsenal.MAG_SIZE[a.hand]
	a.ammo=a.magazines[a.hand][0]
	a.reload_saved=a.magazines[a.hand][1]
	a.reload_full=duration(a.hand)
	var left:float=a.cycles.get(a.hand,.0)
	a.ready_at=a.clock+left
	a.shot_age=Arsenal.GUNS[a.hand].pose-left if left>.0 else INF
	a.cycles.erase(a.hand)
	_delay=maxf(_delay,.25)

func reset_focus()->void:
	_scan=.0
	_delay=minf(_delay,.32)
	_burst=0
	target=-1

func _allowance(foe:Dictionary,marked:bool,gap:float)->float:
	# An active guard bearing down on the team can be stopped outright.
	# At a distance leave the player the choice to mark an untouched post.
	var closing:bool=gap<CLOSE_RANGE and not foe.get("standby",false) and (
		foe.get("attacks",0)>0 or foe.warning!="" or foe.get("aim_ally",false) or foe.get("rush_left",.0)>.0)
	var spent:float=_spent.get(foe.uid,.0)
	var budget:float=foe.max_hp*(1. if marked or closing else .46*PARTNER_POWER)-spent
	if foe.boss:budget=minf(budget,minf(foe.hp-12.,foe.max_hp*.18*PARTNER_POWER-spent))
	return maxf(.0,budget)

func select(sim,dt:float)->int:
	var a:Dictionary=sim.ally
	_scan-=dt
	if _scan>.0 and (target<0 or sim._live(target)):return target
	_scan=.18
	var best:=INF
	var next:=-1
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if not sim._live(i):continue
		var marked:bool=i==a.mark
		if not marked and f.get("standby",false) and sim.index==22 and f.get("sector_id",0)==4:continue
		var gap:float=a.pos.distance_to(f.pos)
		var limit:float=MARK_RANGE if marked else REACH
		if a.gun!="rifle":limit=minf(limit,Arsenal.GUNS[a.gun].reach)
		if gap>limit or gap<.9:continue
		var urgent:bool=f.warning!="" or f.get("aim_ally",false)
		# Let the player scout and line up the opening shot.
		if not (marked or urgent or a.attacked or sim.shot_age<5. or sim.damage_age<5. or gap<CLOSE_RANGE or f.get("attacks",0)>0):continue
		if not sim.space.can_shoot(a.pos,f.pos):continue
		if sim.get("smoke")!=null and sim.smoke.blocks(a.pos,f.pos):continue
		var cost:=gap
		if marked:cost-=180.
		if urgent:cost-=12.
		if i==target:cost-=5.
		if f.in_cover:cost+=11.
		if _allowance(f,marked,gap)<=.1:continue
		if sim.player.reload>.0:cost+=.43*f.pos.distance_to(sim.player.pos)
		if cost<best:
			best=cost
			next=i
	if next!=target:
		target=next
		_delay=maxf(.25,_delay)
		_burst=0
	return target

func _damage(sim,hit:Dictionary)->void:
	var f:Dictionary=sim.foes[hit.target]
	var marked:bool=hit.target==sim.ally.mark
	var budget:=_allowance(f,marked,sim.ally.pos.distance_to(f.pos))
	if budget<.1:return
	var power:=9.1 if marked else 7.2
	if hit.origin.distance_to(hit.point)>REACH:power*=.46
	# AI fire stays centre-mass. A local second player gets real hit zones.
	if hit.zone=="head":hit.zone="body"
	var before:float=f.hp
	resolve_partner(sim,hit,power,5.4,true,budget)
	_spent[f.uid]=_spent.get(f.uid,.0)+(before-f.hp)

func resolve_partner(sim,hit:Dictionary,power:float,plate:float,visual:bool=true,limit:float=INF)->void:
	hit.partner_power=PARTNER_POWER
	resolve(sim,hit,minf(power*PARTNER_POWER,limit),plate*PARTNER_POWER,visual)

func resolve(sim,hit:Dictionary,power:float,plate:float,visual:bool=true)->void:
	var f:Dictionary=sim.foes[hit.target]
	if f.hp<=.0:return
	hit.secondary=true
	hit.weapon=hit.get("weapon","rifle")
	var before:float=f.hp
	var focus:float=sim.player.focus
	var breaks:int=sim.stats["break"]
	var kills:int=sim.stats.shot_kills
	var damage:float=sim.stats.damage
	sim.harm(f,power,plate,"support",hit)
	# Team kills advance the operation. Personal accuracy, damage, armour
	# breaks and focus continue to count only the hero's own attacks.
	sim.player.focus=focus
	sim.stats.shot_kills=kills
	sim.stats["break"]=breaks
	sim.stats.damage=damage
	sim.stats.support_damage+=before-f.hp
	if f.hp<=.0:sim.stats.support_kills+=1
	if visual:sim.fx.emit("metal" if hit.get("armor",false) else "hit",hit.point,hit.origin,Color("d3ceb0"))

func _shoot(sim,foe:Dictionary,marked:bool)->void:
	var a:Dictionary=sim.ally
	if sim.get("smoke")!=null and sim.smoke.blocks(a.pos,foe.pos):return
	var quiet:bool=a.hand=="pistol" and a.get("suppressed",false)
	var muzzle:Vector3=a.pos+Sight.muzzle(a.hand,a.pitch).rotated(UP,a.yaw)
	if quiet:muzzle+=Vector3.FORWARD.rotated(Vector3.RIGHT,a.pitch).rotated(UP,a.yaw)*Sight.PISTOL_CAN
	var breech:Vector3=a.pos+UP*1.41
	_geometry.clear()
	var heart:Vector3=_geometry.pose(foe).sternum
	var distance:=muzzle.distance_to(heart)
	# Check all the way from the stock, including a corner inside the barrel.
	if sim.space.cast(breech,muzzle).zone!="miss" or distance<.35:return
	var hero:Vector3=sim.player.pos+UP*1.4
	if Geometry3D.get_closest_point_to_segment(hero,breech,heart).distance_to(hero)<.59:return
	var axis:=muzzle.direction_to(heart)
	var right:=axis.cross(UP).normalized()
	var spread:=.009 if marked else .016
	spread+=.004*smoothstep(1.,3.9,a.vel.length())
	var pattern:=Ballistics.pattern(_shots,.3,spread)
	var direction:=(axis+right*pattern.x+UP*pattern.y).normalized()
	var end:=muzzle+direction*minf(distance+5.,MARK_RANGE if marked else REACH)
	var hit:=_geometry.trace(sim.space,sim.foes,muzzle,end)
	hit.origin=muzzle
	hit.partner=true
	hit.weapon=a.hand
	hit.suppressed=quiet
	if hit.zone=="cover" and muzzle.distance_to(hit.point)<.51:return
	if rounds.size()<5:rounds.append(hit)
	_shots+=1
	a.ammo-=1
	a.magazines[a.hand][0]=a.ammo
	a.ready_at=a.clock+Arsenal.GUNS[a.hand].cycle
	a.shot_age=.0
	if a.hand in ["sniper","shotgun"]:_burst=1
	elif _burst==0:_burst=3 if marked or sim.player.reload>.0 else 2
	_burst-=1
	var gain:float=clampf(.69-.017*sim.player.pos.distance_to(muzzle),.13,.65)
	if hit.suppressed:sim.cue.emit("muffled",gain,1.06)
	elif a.hand not in ["sniper","shotgun"]:
		var family:={"rifle":"carbine","pistol":"sidearm","lmg":"lightmg","smg":"compact"}
		sim.cue.emit(family[a.hand]+str(1+_shots%3),gain,1.085+.013*(_shots%3))
	_delay=.16 if _burst>0 else (1.04 if marked else 1.61)
	if hit.target>=0:
		_damage(sim,hit)
	elif hit.zone=="cover" or hit.zone=="floor":
		sim.fx.emit("metal",hit.point,muzzle,Color("e4b575"))
	# A round clipped by the far lip of enemy cover can still pin that guard.
	# A near wall, or a different guard stepping into the line, cannot.
	if foe.has("pressure") and Geometry3D.get_closest_point_to_segment(heart,muzzle,hit.point).distance_to(heart)<1.14:
		foe.pressure=maxf(foe.pressure,.85)
	if _allowance(foe,marked,a.pos.distance_to(foe.pos))<=.1:
		# Reacquire immediately instead of spending a burst on a spent post.
		_scan=.0
		_burst=0

static func recoiling(a:Dictionary)->bool:
	return a.hand!="knife" and a.shot_age<Arsenal.GUNS[a.hand].pose

func _magazine(sim,dt:float)->void:
	var a:Dictionary=sim.ally
	if a.reload>.0:
		a.reload=maxf(.0,a.reload-dt)
		if a.reload==.0:
			a.ammo=a.capacity
			a.reload_saved=.0
			a.magazines[a.hand]=[a.capacity,.0]
			sim.cue.emit("insert",.37,1.08)
	elif (a.reload_saved>.0 or a.ammo<=0 or (target<0 and a.ammo<a.capacity/2)) and not recoiling(a) and a.ready_at<=a.clock:
		a.reload=duration(a.hand)*(1.-a.reload_saved)
		_burst=0
		sim.cue.emit("unseat",.38,1.07)

func act(sim,dt:float,facing:Vector3)->void:
	var a:Dictionary=sim.ally
	_delay=maxf(.0,_delay-dt)
	if a.hand=="knife" and sim._live(target):_draw(a)
	if a.hand!="knife":_magazine(sim,dt)
	a.amount=1.
	var speed:float=a.vel.length()
	var engaging:bool=sim._live(target) and speed<4.15
	var pitch:=.0
	a.in_cover=false
	if engaging:
		var f:Dictionary=sim.foes[target]
		var gap:Vector3=f.pos-a.pos
		var depth:=maxf(.45,gap.slide(UP).length())
		var lateral:=asin(minf(.65,.145/depth))
		facing=gap.slide(UP).rotated(UP,lateral)
		pitch=atan2(gap.y-.19-(.44 if f.in_cover else .0),depth)
		if speed<.21 and (_delay>.37 or a.reload>.0) and not recoiling(a):
			a.in_cover=sim.space.shield_from(f.pos,a.pos).is_finite()
		if _delay<=.0 and a.ready_at<=a.clock and a.reload<=.0 and a.ammo>0 and a.hit<=.0:
			if sim.forward(a).dot(facing.normalized())>.998 and absf(a.pitch-pitch)<.04:
				_shoot(sim,f,target==a.mark)
	sim.orient(a,facing,7.8,dt)
	a.pitch=move_toward(a.pitch,pitch,dt*3.6)
	if a.reload>.0:
		a.action="reload"
		a.phase=1.-a.reload/a.reload_full
	elif recoiling(a):
		a.action="shoot"
		a.phase=a.shot_age/Arsenal.GUNS[a.hand].pose
	elif a.in_cover:
		a.action="cover"
		a.amount=.15
		a.phase=.94
	elif engaging:
		a.action="aim"
		a.phase=.69
	else:
		a.action="carry"
		a.phase=fposmod(a.clock*.37,1.)
		a.amount=clampf(speed/6.,.0,1.)
