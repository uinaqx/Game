## Test controller for outdoor battles. Feed aiming and locomotion through
## the fixed combat clock. Interactions go through the director's F key,
## outside step(), since the last one can immediately replace the scene.
extends RefCounted

const Shapes=preload("res://combat/sim_targets.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const SITES:=[14,20,15,16,17,18,21,22,19]
const COUNTS:=[19,15,19,18,19,19,14,34,36]
const DEFENDERS:=193
var clock:=.0
var problem:=""
var exited:=false
var shots:=0
var hits:=0
var long_hits:=0
var rescues:=0
var switches:=[]
var _poses:=Shapes.new()
var _way:=Vector3.INF
var _goal:=Vector3.INF
var _stuck:=.0
var _prior_hit:=.0
var _marked:=false
var _entry_kills:=0
var _paired:=-1
# The optional road detour and a missed first shot drive the same controls
# as ordinary operation runs, without forcing the dialogue or branch flags.
var save_aid:=false
var raise_alarm:=false
var missed:=false
var hauled:=false
var took_detour:=false
func _rescue(s,dt:float)->bool:
	if not save_aid or s.index!=21 or s.task!=1 or s.battle.blocked(s):return false
	var a=s.battle.aid
	if a.saved:return false
	if s.carrying():
		hauled=true
		s.set_aim_ray()
		s.tick(dt,Vector2.LEFT,Vector3.INF,{})
		return true
	if a.started and a.patient.pos.distance_to(a.SAFE)<a.RADIUS:
		s.tick(dt,Vector2.ZERO,Vector3.INF,{})
		return true
	if s.kills<15 and s.player.pos.z> -55.0 and not took_detour:return false
	if not took_detour:
		print("DETOUR ",s.player.pos," hostiles ",s.total-s.kills," at ",clock)
		took_detour=true
	var approach:Vector3=a.patient.pos+Vector3.LEFT*1.08
	_advance(s,approach,dt)
	return true

var _dodge:=preload("pilot.gd").new()

func start(keys)->void:
	var g=keys.g
	var s=g.fight.sim
	if g.beat.kind!="operation" or not g.fight.is_operation or s.index!=g.beat.index or g.beat.id!="f%d"%s.index:
		problem="incorrect operation at "+g.beat.id
		return
	if s.total!=COUNTS[s.index-14] or s.task!=0 or s.kills!=0:
		problem="unexpected initial roster"
	if (s.roster.back().kind=="warden")!=(s.index==19):problem="unexpected commander's post"
	_entry_kills=g.run.kills
	keys.tap(KEY_F)
	if s.called or s.confirmed or s.task!=0 or g.prompt()!="":problem="remote operation"
	g._pilot=self

func _aim(s,eye:Vector3)->Vector3:
	# Prefer a visible, close threat. A sniper covering a long, open
	# approach takes precedence over an unengaged distant fire team.
	var best:=INF
	var focus:=Vector3.INF
	_poses.clear()
	for enemy in s.foes:
		if enemy.hp<=.0:continue
		var pos:Vector3=enemy.pos
		var distance:=eye.distance_to(pos)
		var cost:=distance
		if enemy.kind=="marksman":cost=minf(cost,18.)
		if enemy.warning in ["gold","red"]:cost-=9.
		if cost>=best or not s.space.can_shoot(s.player.pos,pos):continue
		var skull:Transform3D=_poses.pose(enemy).head
		var point:=skull*Vector3(0.,.125,-.02)
		if s.space.cast(eye,point).zone!="miss":continue
		best=cost
		focus=point
	return focus

func _move(s,dest:Vector3)->Vector2:
	var pos:Vector3=s.player.pos
	if not _way.is_finite() or pos.distance_to(_way)<.22 or dest.distance_to(_goal)>1. or not s.space.can_run(pos,_way):
		_goal=dest
		_way=s.space.corner(pos,dest)
	var delta:=_way-pos
	# Ease off before turning around a tight corner. Movement is still
	# clipped by the same acceleration and collision solver as live play.
	return (Vector2(delta.x,delta.z)/.61).limit_length(1.)

func _pick(s,distance:float)->String:
	var belt:Array=s.loadout
	if belt.is_empty():return "sniper" if distance>38. else "rifle"
	if distance>38. and "sniper" in belt:return "sniper"
	for gun in ["rifle","lmg","smg","shotgun"]:
		if gun in belt and distance<=Arsenal.GUNS[gun].reach:return gun
	if "sniper" in belt:return "sniper"
	# An out-of-range target requires movement, not an imaginary third gun.
	return belt[2] if Arsenal.GUNS[belt[2]].reach>=Arsenal.GUNS[belt[3]].reach else belt[3]

func _take(s,gun:String)->void:
	if s.loadout.is_empty():s.press(gun)
	else:s.press("slot"+str(s.loadout.find(gun)+1))

func _exit_weapon(s)->String:
	return "rifle" if s.loadout.is_empty() or "rifle" in s.loadout else s.loadout[2]

var _call_fire:=false
var _advance_until:=.0

func _advance(s,goal:Vector3,dt:float)->void:
	var pos:Vector3=s.player.pos
	s.set_aim_ray()
	var move:=_move(s,goal) if pos.distance_to(goal)>.25 else Vector2.ZERO
	s.tick(dt,move,Vector3.INF,{"run":pos.distance_to(goal)>1.})

func _paired_shots(s,dt:float)->bool:
	var b=s.battle
	if not b or not b.hold_posts() or s.partner.local:return false
	var stand:Vector3=b.window(s,0)
	if s.player.pos.distance_to(stand)>.55 or s.player.vel.length()>.15:
		_advance(s,stand,dt)
		return true
	if s.player.hand!="sniper":_take(s,"sniper")
	var options:Array=b.objectives(s)
	var i:int=options.front() if not options.is_empty() else -1
	if options.size()==2 and b.assigned==i:i=options.back()
	if i<0:
		s.tick(dt,Vector2.ZERO,Vector3.INF,{})
		return true
	_poses.clear()
	var at:Vector3=_poses.pose(s.foes[i]).sternum
	var eye:Vector3=s.player.pos+Vector3.UP*1.575
	s.set_aim_ray(eye,eye.direction_to(at))
	var attack:bool=b.ready and options.size()==2 and i!=b.assigned and s.player.ammo>0 and s.bloom<.01
	var old:int=s.stats.shot
	s.tick(dt,Vector2.ZERO,at,{"aim":true,"attack":attack})
	if s.stats.shot>old:
		shots+=1
		if s.last_shot.target>=0:
			hits+=1
			long_hits+=1
	if not b.lookout() and not switches.has(0):switches.append(0)
	if clock>105.:problem="sniper pair timed out"
	return true

func _armor(s,eye:Vector3,dt:float)->bool:
	_call_fire=false
	var b=s.battle
	if not b or not b.blocked(s):return false
	if b.marked>=0 or b.support_cd>0.:return false
	for gun in b.tanks:
		if gun.down:continue
		var at:Vector3=b.tank_center(gun)
		if not b.visible(s,eye,at):continue
		s.set_aim_ray(eye,eye.direction_to(at))
		s.tick(dt,Vector2.ZERO,at,{"aim":true})
		# A blast can invalidate a target between pressing aim and
		# requesting support. Never bypass the player-down or smoke checks.
		var visible:bool=b.visible(s,eye,b.tank_center(gun))
		_call_fire=s.rescue_time<=.0 and s.player.hp>.0 and not gun.down and visible and s._eye.is_finite() and b.reticle(s,s._eye,s._ray)==gun.slot
		return true
	return false

func step(s,dt:float)->void:
	clock+=dt
	var p:Dictionary=s.player
	var pos:Vector3=p.pos
	var eye:=pos+Vector3.UP*1.575
	if raise_alarm and s.index==20 and not missed:
		s.set_aim_ray(eye,Vector3.UP)
		s.tick(dt,Vector2.ZERO,Vector3.INF,{"aim":true,"attack":true})
		if s.battle.alarm:
			missed=true
			print("Alarm after one missed shot. Shots ",s.stats.shot)
		if clock>3.0:problem="alarm failed to trigger"
		return
	if save_aid and clock>140.:problem="too long for optional route "+str([s.index,s.task,p.pos])
	if _rescue(s,dt) or _paired_shots(s,dt) or _armor(s,eye,dt):return
	var point:=_aim(s,eye)
	var target:Vector3=s.point()
	if s.battle and s.battle.blocked(s):
		for gun in s.battle.tanks:
			if not gun.down:
				target=Vector3(8.,0.,-53. if s.index==21 else (-42. if gun.slot==0 else -101.))
				break
	var move:=Vector2.ZERO
	var held:={}
	# Stay at the counter until the call finishes. This also exercises a
	# legitimate task-A checkpoint when the story test reloads mid-market.
	if s.phone_active():target=s.layout.stations[0][0]
	elif s.ally.down and pos.distance_to(s.ally.pos)<7.:target=s.ally.pos
	elif s.task==2 and not s.complete:
		var last:Vector3=s.nearest_hostile()
		if last.is_finite():target=last
	if s.stats.damage!=_prior_hit:
		_prior_hit=s.stats.damage
		_stuck=.0
	# A distant sentry just inside a sight slit can drop in and out of
	# view on successive frames. Commit to one walkable corner before
	# checking the slit again, just as a player would around a barrier.
	if _stuck>2.65 and not s.confirmed and not s.phone_active() and not s.complete:
		_advance_until=clock+1.52
		_stuck=.0
		_way=Vector3.INF
	if clock<_advance_until and pos.distance_to(target)>1.6 and (not point.is_finite() or eye.distance_to(point)>23.):
		point=Vector3.INF
	if point.is_finite():
		s.set_aim_ray(eye,point-eye)
		held.aim=true
		var distance:=eye.distance_to(point)
		var gun:=_pick(s,distance)
		if p.hand!=gun:_take(s,gun)
		elif distance>Arsenal.GUNS[gun].reach:
			if not s.confirmed:move=_move(s,point.slide(Vector3.UP))
		elif gun!="sniper" or p.vel.length()<.1:held.attack=true
		_stuck+=dt
		if _stuck>1.4 and not s.confirmed and not s.phone_active():
			move=_move(s,point.slide(Vector3.UP))
	else:
		s.set_aim_ray()
		if not s.confirmed and pos.distance_to(target)>.55:
			move=_move(s,target)
			held.run=true
		if s.complete and p.hand!=_exit_weapon(s):_take(s,_exit_weapon(s))
		elif not s.won and p.ammo<p.capacity*.5 and p.reload==.0:s.press("reload")
	# Read the same telegraphs as the HUD, including an already launched
	# grenade that outlives its shooter. Do not ignore the commander's
	# three-shell fan while the rifle is mid-reload.
	if not s.won:
		var threat:Dictionary={}
		var left:=.18
		for f in s.foes:
			for missile in f.munitions:
				if missile.left<=left and s.Tactics.Special._exposed(s,missile):
					left=missile.left;threat=f
			if f.warning not in ["red","gold"] or f.hp<=.0 or f.warning_left>left or f.get("aim_ally",false):continue
			if f.pattern in ["grenade","rocket"] or not s.Tactics.danger(s,f):continue
			left=f.warning_left;threat=f
		if not threat.is_empty():
			if threat.warning=="gold" and threat.munitions.is_empty():
				held={"guard":true}
			elif s.dodge_cd<=.0 and p.stun<=.075:
				held={}
				move=_dodge._sidestep(s,threat)
				s.press("dodge")
	var before:int=s.stats.shot
	var task:int=s.task
	s.tick(dt,move,Vector3.INF,held)
	if s.task!=task:
		if s.index==20 and task==0:switches.append(0)
		elif s.task!=task+1 or _paired!=task:problem="advanced without a paired interaction"
	elif s.ready and s.confirmed and s.lever>.0 and s.partner.on_station(s):
		_paired=s.task
	if s.stats.shot>before:
		shots+=1
		var hit:Dictionary=s.last_shot
		if hit.target>=0:
			hits+=1
			if hit.weapon=="sniper" and hit.origin.distance_to(hit.point)>40.:long_hits+=1
	if not s.space.clear(p.pos):problem="left the walkable area"
	if clock>120.:
		print("Field stalled ",s.index," task ",s.task," / ",s.kills," hero ",p.pos," hp ",p.hp," weapon ",p.hand," aim ",s.aim_zone," move ",move," target ",target," way ",_way," confirmed ",s.confirmed," ally ",s.ally.pos," ready ",s.ready," press ",s.prompt())
		for foe in s.foes:
			if foe.hp>.0:print("live ",foe.uid," ",foe.hp," ",foe.kind," ",foe.pos," ",foe.action," inert ",foe.standby," wall ",s.space.clear(foe.pos))
		problem="operation timed out"

func interact(keys)->void:
	var g=keys.g
	var s=g.fight.sim
	if s.battle and s.battle.hold_posts() and not s.partner.local:
		if s.battle.assigned<0 and s.aiming and s.aim_id in s.battle.objectives(s) and s.battle.objectives(s).size()==2:
			keys.tap(KEY_G)
			if s.battle.assigned!=s.aim_id:problem="synchronisation command rejected"
			_marked=true
		return
	if _call_fire:
		_call_fire=false
		keys.tap(KEY_G)
		if s.battle.marked<0 and s.battle.support_cd<=.0:problem="spotting call lost"
		_marked=true
		return
	if not _marked and s.manual_aim and s.aiming and s._live(s.aim_id) and not s.called and s.partner.is_up(s):
		keys.tap(KEY_G)
		if s.ally.mark!=s.aim_id:problem="partner did not acknowledge marked target"
		_marked=true
	if g._interact_cd>.0 or s.lost:return
	var label:String=g.prompt()
	if save_aid and s.index==21 and label in ["放下小陆","拖到医护员身边"]:
		if took_detour and label=="拖到医护员身边" and s.player.pos.distance_to(s.battle.aid.patient.pos+Vector3.LEFT*1.08)<.55:
			keys.tap(KEY_F)
			if s.carrying():print("Started drag ",s.player.pos," HP ",s.player.hp)
		return
	if label.is_empty():return
	if s.index==16 and label in ["略过通话","取消就位"]:return
	if label=="扶起阿宁":
		keys.tap(KEY_F)
		rescues+=1
		if s.ally.down:problem="partner rescue failed"
		return
	if label!=s.action_name() or not s.space.can_run(s.player.pos,s.point()):
		problem="unexpected station prompt "+label
		return
	if s.task<2:
		if s.player.pos.distance_to(s.point())>1.85:problem="remote station"
		keys.tap(KEY_F)
		if not s.confirmed or not s.called:problem="station did not call partner"
		if not switches.has(s.task):switches.append(s.task)
		return
	if not s.complete or (not s.battle and (not s.won or s.kills!=s.total or s.pending!=0 or s.lost_mask!=(1<<s.total)-1)) or (s.battle and not s.battle.objective_met(s)):
		problem="extraction before all defenders and stations"
		return
	if s.player.hand!=_exit_weapon(s):return
	if s.player.pos.distance_to(s.point())>2.35:problem="remote extraction"
	var at:int=g.run.at
	keys.tap(KEY_F)
	var illustrated:bool=g.mode=="comic_read" and g._next_page_cut==keys.successor(at)
	exited=g.run.at==keys.successor(at) or illustrated
	if not exited:problem="F did not open extraction"
	if switches!=[0,1] or hits==0 or not _marked:problem="missing station, shooting or command"
	if g.run.kills!=_entry_kills+s.kills:problem="defender credit at extraction"
	if not illustrated and (not g.run.patrol.is_empty() or not g.shelf.slot.patrol.is_empty()):problem="patrol leaked past extraction"
	print("FIELD ",s.index," ",snappedf(clock,.01)," s, defenders ",s.kills," shots ",shots," hits ",hits," long ",long_hits," revivals ",rescues)
