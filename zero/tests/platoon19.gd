## godot --headless --path game --script ../tests/platoon19.gd
extends SceneTree
const Routes=preload("res://front/routes.gd")
const Platoon=preload("res://front/platoon.gd")
const View=preload("res://front/platoon_view.gd")
const DT:=1./60.

class Field:
	extends "res://combat/engagement.gd"
	signal radio(speaker:String,key:String)
	var partner:=preload("res://front/partner.gd").new()
	var smoke:=preload("res://front/smokes.gd").new()
	var defence:=preload("res://front/opposition.gd").new()
	var battle:Dictionary={}
	var ally:Dictionary
	func _spawn()->void:
		index=layout.site
		partner.setup(self)
		smoke.setup(self)
		battle.platoon=Platoon.new()
		battle.platoon.setup(self)
	func add(at:Vector3)->Dictionary:
		_join("sentry",at,foes.size(),-1)
		total+=1
		var f:Dictionary=foes.back()
		f.standby=false
		f.post=at
		f.sector_id=0
		f.aim_section=-1
		f.reconsider=.0
		f.aim_ally=false
		Tactics.Move.prepare(self,f)
		return f

var checks:=0
var failed:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	if failed<12:printerr("FAIL ",label)
	failed+=1

func _initialize()->void:
	run.call_deferred()

func run()->void:
	for id in [21,22]:
		var s:=Field.new()
		s.setup(1,1,{},Routes.plan(id))
		advance(s,s.battle.platoon)
		s.player.pos=s.layout.spawn
		s.battle.platoon.setup(s)
		crossfire(s,s.battle.platoon)
		rebuild(s,s.battle.platoon)
		obstruction(s,s.battle.platoon)
		casualties(s,s.battle.platoon)
	var old:=Field.new()
	old.setup(1,1,{},Routes.plan(15))
	check(old.battle.platoon.troops.is_empty(),"No platoon at older sites")
	print("Platoon ",checks," checks, ",failed," failed")
	quit(int(failed>0))

func advance(s:Field,p:Platoon)->void:
	check(p.troops.size()==12,"Two squads")
	for i in p.troops.size():
		var lane:Array=p.march.lanes[i/6]
		for row in range(i/3%2,lane.size(),2):
			var at:=p.march._post(i,row)
			check(s.space.clear(at),"Clear firing step %s"%at)
			for pair in s.layout.stations:
				for post in pair:check(at.distance_squared_to(post)>3.4,"Leave handles accessible")
	var start:Vector3=s.player.pos
	var other:Vector3=s.ally.pos
	var alternating:=false
	var covered:=false
	var valid:=true
	var fastest:=.0
	for tick in 2700:
		var centre:=start.lerp(s.layout.exit,minf(1.,tick/1920.))
		# A moving front line is enough to exercise the escort. Keep the
		# actual operator on his own side of any barrier in the centre lane.
		s.player.pos=s.space.slide(s.player.pos,(centre-s.player.pos).limit_length(.14))
		if s.player.pos.distance_squared_to(centre)>3. and s.space.clear(centre):s.player.pos=centre
		var player:Vector3=s.player.pos
		var prior:=PackedVector3Array()
		for a in p.troops:prior.append(a.pos)
		p.tick(s,DT)
		var moving:=0
		for i in p.troops.size():
			var a:=p.troops[i]
			var dist:=prior[i].distance_to(a.pos)
			if dist>.0:
				fastest=maxf(fastest,dist/DT)
				if not s.space.clear(a.pos) or not s.space.can_run(prior[i],a.pos):valid=false
			if a.vel.length()>2.:moving+=1
			if a.action=="cover" and s.space.crouchable(a.pos):covered=true
		alternating=alternating or (moving>1 and moving<6)
		check(s.player.pos==player and s.ally.pos==other,"No operator pushed")
	check(valid and fastest<8.,"Clear swept footsteps at running pace")
	check(alternating and covered,"Bound and cover")
	for a in p.troops:
		check(a.pos.distance_to(a.post)<1. and a.pos.z< -111.,"Reached post %d at %s"%[a.uid,a.pos])
	for pair in s.layout.stations:
		s.player.pos=pair[0]
		p.setup(s)
		for a in p.troops:check(s.space.clear(a.pos) and absf(s.player.pos.z-a.pos.z)<30.,"Rally after retry")

func crossfire(s:Field,p:Platoon)->void:
	for at in s.layout.groups[0]:s.add(at)
	var reserve:Dictionary=s.foes.back()
	reserve.standby=true
	s.player.invulnerable=100.
	var suppressed:=false
	var draws:=0
	var protected:=true
	for j in 1080:
		s.elapsed+=DT
		s.alert_gap=maxf(.0,s.alert_gap-DT)
		p.march.begin_tick(s,p.troops)
		for f in s.foes:
			if f.hp<=.0:continue
			var warning:bool=f.warning!=""
			var prior:int=f.aim_section
			s.defence.tick(s,f,DT)
			if f.aim_section>=0 and f.warning!="":
				if not warning:draws+=1
				if f.standby or (warning and f.aim_section!=prior):protected=false
		p.march.guard_line(s)
		p.tick(s,DT)
		for a in p.troops:
			if a.pressure>.0:suppressed=true
	check(protected and draws>0,"Draws only free rifles")
	check(p.fire.shots>10 and p.fire.replies>0 and suppressed,"Two-way fire, incoming pressure")
	check(s.stats.support_damage>.0 and s.stats.damage==.0 and s.stats.shot==0,"Independent support damage")
	check(reserve.hp==reserve.max_hp,"No damage to pending defender")
	check(p.fire.kills>0 and p.fire.kills==s.stats.support_kills,"Real squad kills")
	print("Site ",s.index," shots ",p.fire.shots,", replies ",p.fire.replies,", casualties ",p.fire.wounds)

func rebuild(s:Field,p:Platoon)->void:
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(s.layout.spawn+Vector3(.91,2.12,2.48),s.layout.spawn+Vector3(0.,1.34,-12.))
	var stage:={"sim":s,"camera":camera,"tier":1,"reduced":false,"_split":false}
	var view:=View.new()
	root.add_child(view)
	view.setup(stage)
	var clock:=p.clock
	for q in [3,0,2,1]:
		stage.tier=q
		stage._split=q==2
		stage.reduced=q==0
		view.sync(stage,DT)
		check(view._rigs.size()>0 and view._rigs.size()<=View.LIMITS[q],"Detail budget")
		check(view._column.visible_instance_count>0 and view._contact.visible,"Distant batch and foot contacts")
		check(p.clock==clock,"Rendering never advances the platoon")
		for slot in view._rigs:
			check(p.troops[slot].hand==view._rigs[slot].loadout,"Rendered and simulated weapon agree")
	view.free()
	camera.free()

func casualties(s:Field,p:Platoon)->void:
	s.foes.clear()
	p.setup(s)
	var fallen:=p.troops[0]
	p.incoming(s,fallen,fallen.pos+Vector3.FORWARD*6.,fallen.pos+Vector3.UP,200.)
	for j in 640:p.tick(s,DT)
	check(fallen.hp==.0 and fallen.down and fallen.action=="death" and fallen.vel==Vector3.ZERO,"No casualty resurrection")
	for help in [true,false]:
		p.setup(s)
		var a:=p.troops[4]
		a.hp=17.
		a.amount=.0
		if not help:
			for b in p.troops:
				if b.uid!=a.uid:b.hp=.0
		var contact:=false
		for j in (240 if help else 420):
			p.tick(s,DT)
			if a.aid>.0 and a.medic>=0 and a.pos.distance_to(p.troops[a.medic].pos)<1.12:contact=true
		check(a.hp==(38. if help else 26.) and contact==help,"Buddy aid or independent bandage")

func obstruction(s:Field,p:Platoon)->void:
	p.setup(s)
	var a:=p.troops[0]
	var target:=s.foes[0]
	target.hp=target.max_hp
	var tested:=false
	for r in s.space.high:
		if r.size.x>5.:continue
		a.pos=Vector3(r.position.x-1.45,.0,r.get_center().y)
		target.pos=Vector3(r.end.x+1.45,.0,r.get_center().y)
		if not s.space.clear(a.pos) or not s.space.clear(target.pos):continue
		a.yaw=-PI*.5
		p.fire.shoot(s,p.troops,a,target)
		check(p.fire.shots==0,"No fire through high cover")
		tested=true
		break
	check(tested,"Found wall to test")
	a.pos=Vector3(-3.,.0,2.)
	target.pos=Vector3(3.,.0,2.)
	s.player.pos=Vector3(0.,.0,2.)
	s.ally.pos=Vector3(1.,.0,5.)
	var first:=p.fire._trace(s,s.foes,a,target)
	check(first.is_empty(),"Do not fire through either operator")
	s.player.pos=s.layout.spawn
	s.smoke.clouds.append({"center":Vector3(.0,1.35,2.),"radius":3.,"height":1.7,"density":1.,"flight":false})
	check(p.fire._trace(s,s.foes,a,target).is_empty(),"Smoke obscures the squad's sightline")
	s.smoke.clouds.clear()
	check(not p.fire._trace(s,s.foes,a,target).is_empty(),"Restored line after smoke")
