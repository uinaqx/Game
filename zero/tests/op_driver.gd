## Test controller for outdoor battles. Feed aiming and locomotion through
## the fixed combat clock. Interactions go through the director's F key,
## outside step(), since the last one can immediately replace the scene.
extends RefCounted

const Shapes=preload("res://combat/sim_targets.gd")
const SITES:=[14,15,16,17,18,19]
const COUNTS:=[19,15,19,18,19,19]
const DEFENDERS:=109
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
		if enemy.warning!="":cost-=9.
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

func step(s,dt:float)->void:
	clock+=dt
	var p:Dictionary=s.player
	var pos:Vector3=p.pos
	var eye:=pos+Vector3.UP*1.575
	var point:=_aim(s,eye)
	var target:Vector3=s.point()
	var move:=Vector2.ZERO
	var held:={}
	if s.ally.down and pos.distance_to(s.ally.pos)<7.:target=s.ally.pos
	elif s.task==2 and not s.complete:
		var last:Vector3=s.nearest_hostile()
		if last.is_finite():target=last
	if s.stats.damage!=_prior_hit:
		_prior_hit=s.stats.damage
		_stuck=.0
	if point.is_finite():
		s.set_aim_ray(eye,point-eye)
		held.aim=true
		var distance:=eye.distance_to(point)
		var gun:="sniper" if distance>38. else "lmg"
		if p.hand!=gun:s.press(gun)
		elif gun=="lmg" or p.vel.length()<.1:held.attack=true
		_stuck+=dt
		if _stuck>1.4 and not s.confirmed:
			move=_move(s,point.slide(Vector3.UP))
	else:
		s.set_aim_ray()
		if not s.confirmed and pos.distance_to(target)>.55:
			move=_move(s,target)
			held.run=true
		if s.complete and p.hand!="rifle":s.press("rifle")
		elif not s.won and p.ammo<p.capacity*.5 and p.reload==.0:s.press("reload")
	# Read the same telegraphs as the HUD, including an already launched
	# grenade that outlives its shooter. Do not ignore the commander's
	# three-shell fan while the rifle is mid-reload.
	if not s.won and s.boss>=0:
		var threat:Dictionary={}
		var left:=.18
		for f in s.foes:
			for missile in f.munitions:
				if missile.left<=left and s.Tactics.Special._exposed(s,missile):
					left=missile.left;threat=f
			if not f.warning or f.hp<=.0 or f.warning_left>left or f.get("aim_ally",false):continue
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
		if s.task!=task+1 or _paired!=task:problem="advanced without a paired interaction"
	elif s.ready and s.confirmed and s.lever>.0 and s.partner.on_station(s):
		_paired=s.task
	if s.stats.shot>before:
		shots+=1
		var hit:Dictionary=s.last_shot
		if hit.target>=0:
			hits+=1
			if hit.weapon=="sniper" and hit.origin.distance_to(hit.point)>40.:long_hits+=1
	if not s.space.clear(p.pos):problem="left the walkable area"
	if clock>120.:problem="operation timed out"

func interact(keys)->void:
	var g=keys.g
	var s=g.fight.sim
	if not _marked and s.manual_aim and s.aiming and s._live(s.aim_id) and not s.called and s.partner.is_up(s):
		keys.tap(KEY_G)
		if s.ally.mark!=s.aim_id:problem="partner did not acknowledge marked target"
		_marked=true
	if g._interact_cd>.0 or s.lost:return
	var label:String=g.prompt()
	if label.is_empty():return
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
	if not s.complete or not s.won or s.kills!=s.total or s.pending!=0 or s.lost_mask!=(1<<s.total)-1:
		problem="extraction before all defenders and stations"
		return
	if s.player.hand!="rifle":return
	if s.player.pos.distance_to(s.point())>2.35:problem="remote extraction"
	var at:int=g.run.at
	keys.tap(KEY_F)
	exited=g.run.at==keys.successor(at)
	if not exited:problem="F did not open extraction"
	if switches!=[0,1] or hits==0 or not _marked:problem="missing station, shooting or command"
	if g.run.kills!=_entry_kills+s.total:problem="defender credit at extraction"
	if not g.run.patrol.is_empty() or not g.shelf.slot.patrol.is_empty():problem="patrol leaked past extraction"
	print("FIELD ",s.index," ",snappedf(clock,.01)," s, defenders ",s.kills," shots ",shots," hits ",hits," long ",long_hits," revivals ",rescues)
