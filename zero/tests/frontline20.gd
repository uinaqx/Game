## godot --headless --path game --script ../tests/frontline20.gd
## Run both sides on the actual combat clock. No render or artificial
## damage is needed for an idle operator to witness a firefight.
extends SceneTree
const Op=preload("res://front/operation.gd")
const Routes=preload("res://front/routes.gd")
const Store=preload("res://story/storage.gd")
const Drops=preload("res://combat/drops.gd")
const DT:=1./30.
var checks:=0
var failures:=0

func start(site:int,cp:Dictionary={})->Op:
	var s:=Op.new()
	s.setup(site,1,{"patrol":cp},Routes.plan(site),679)
	return s

func verify(ok:bool,why:String)->void:
	checks+=1
	if ok:return
	if failures<15:printerr("FAIL ",why)
	failures+=1

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var hill:=start(20)
	verify(hill.total==10 and not hill.battle.platoon and hill.battle.lookout(),"Scope and lookout remain a two-person mission")
	var quay:=start(22)
	var front:Dictionary=quay.battle.tanks[0]
	front.age=16.
	front.lock=1.
	quay._finish_station()
	var stopped:Vector3=quay.battle.tank_center(front)
	for n in 120:quay.tick(DT,Vector2.ZERO,Vector3.INF,{})
	verify(front.braked and front.lock==0. and front.cool>2. and quay.battle.tank_center(front)==stopped,"net catches the chassis and cancels the salvo")
	verify(stopped.z+3.4<preload("res://front/whitecap.gd").NET_Z,"hull stops before the mesh")
	var restored:=start(22,quay.snapshot())
	verify(restored.battle.tank_center(restored.battle.tanks[0])==stopped,"load behind the stop line")
	for site in [21,22]:
		equal_weight(site)
		battle(site)
		resume(site)
		reaction(site)
	print("Front line ",checks," checks / ",failures," failures")
	quit(int(failures>0))

func equal_weight(site:int)->void:
	var s:=start(site)
	var p=s.battle.platoon
	# Identical position and exposure. Rotate once through the whole list.
	var team:Array=[s.player,s.ally]+p.troops
	for person in team:
		person.pos=Vector3(.0,.0,2.)
		person.action="carry"
		person.in_cover=false
	for vehicle in [true,false]:
		var seen:={}
		for n in team.size():
			var eye:=Vector3(.0,1.54 if vehicle else .0,-2.)
			var target:Dictionary=p.fire.choose(s,p.troops,eye,10.,n,vehicle)
			if not target.is_empty():seen[target.uid]=true
		verify(seen.size()==team.size(),"Equal threat weighting for all 14 combatants")
	var one:Dictionary=p.troops[3]
	one.action="shoot"
	verify(p.fire.choose(s,p.troops,Vector3.ZERO,10.,0).get("uid")==one.uid,"Exposed shooter draws attention")
	one.hp=.0
	verify(p.fire.choose(s,p.troops,Vector3.ZERO,10.,0).get("uid")!=one.uid,"Never fire on a fallen rifleman")
	s.player.action="shoot"
	verify(p.fire.choose(s,p.troops,Vector3.ZERO,10.,1).get("uid")==s.player.uid,"Same threat for an exposed operator")
	s.player.down=true
	verify(p.fire.choose(s,p.troops,Vector3.ZERO,10.,0).get("uid")!=s.player.uid,"Downed operator cannot hold fire orders")

func battle(site:int)->void:
	var s:=start(site)
	var p=s.battle.platoon
	var n:=34 if site==21 else 31
	verify(s.foes.size()==n and s.total==n and n<=Drops.ROWS,"All defenders preloaded, equipment has matching capacity")
	verify(p.troops.size()==12,"Two rifle sections")
	var ordered:={}
	var assignments:={}
	var reports:={}
	var least:=INF
	var stable:=true
	var ranks:=true
	var reserve:=true
	var valid_posts:=true
	var armor:={}
	s.player.invulnerable=90.
	s.cue.connect(func(key,_level,_pitch):
		if key.begins_with("line_"):reports[key]=true)
	for i in s.foes.size():
		var unit:Dictionary=s.foes[i]
		if not s.space.clear(unit.pos) or unit.ticket!=(i+5 if site==22 and i>=23 else i):valid_posts=false
		for j in i:
			if unit.pos.distance_squared_to(s.foes[j].pos)<2.25:valid_posts=false
	verify(valid_posts,"Distinct walkable posts on "+str(site))
	for frame in 600:
		s.tick(DT,Vector2.ZERO,Vector3.INF,{})
		var friend:=INF
		var enemy:=-INF
		for a in p.troops:
			if a.hp>.0:friend=minf(friend,a.pos.z)
			elif a.get("down",false)==false or a.vel!=Vector3.ZERO or a.action!="death":ranks=false
		for f in s.foes:
			if f.hp<=.0:continue
			enemy=maxf(enemy,f.pos.z)
			if f.standby:
				if f.pos.distance_squared_to(f.post)>.01:reserve=false
				continue
			if f.warning=="" or not f.has("assigned_uid"):continue
			var order:=[f.uid,f.attacks]
			var mark:Dictionary=s.Tactics.Special.target(s,f)
			if ordered.has(order) and ordered[order]!=mark.uid:stable=false
			ordered[order]=mark.uid
			if mark.has("slot"):assignments[mark.uid]=true
		for tank in s.battle.tanks:
			if tank.has("assigned_uid"):armor[tank.assigned_uid]=true
		least=minf(least,friend-enemy)
		if s.foes.size()!=n:stable=false
	verify(least>=p.march.SEPARATION-.001,"Never cross the front at "+str(site))
	verify(reserve and ranks and stable,"No surprise births, moving corpses or reassigned volleys")
	verify(assignments.size()>=3 and p.fire.replies>=9,"Distribute fire among living combatants")
	verify(p.fire.shots>=16 and p.fire.kills>0 and p.fire.damage>50.,"Friendly rounds can finish an enemy")
	verify(p.fire.damage<=s.stats.support_damage+.01 and p.fire.kills<=s.kills and s.stats.damage==.0 and s.stats.shot==0,"Keep operator statistics isolated")
	verify(p.save_health().min()<820,"Real incoming rounds injure friendly soldiers")
	verify(not armor.is_empty(),"Armor also acquires visible combatants")
	verify(reports.size()>=3,"Independent weapon reports")
	print("Site ",site," | forces ",n,"+12 | minimum separation ",snappedf(least,.01)," m | different soldiers targeted ",assignments.size()," | exchanges ",p.fire.shots,"/",p.fire.replies," | platoon kills ",p.fire.kills," | losses ",p.fire.wounds)

func resume(site:int)->void:
	var store:=Store.new()
	store.cuts=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json")).cuts
	store.testing=true
	var s:=start(site)
	var p=s.battle.platoon
	var tip:Dictionary=p.troops[4]
	var at:Vector3=tip.pos
	p.incoming(s,tip,at+Vector3.FORWARD*7.,at+Vector3.UP,180.)
	p.troops[9].hp=42.35
	s.task=1
	s.player.pos=s.layout.stations[0][0]
	s.lost_mask=(1<<int(s.roster.back().slot))|1
	var snap:=Store.start(703)
	snap.at=store.cuts.find_custom(func(r):return r.id=="f"+str(site))
	snap.choice=1
	snap.armed=true
	snap.patrol=s.snapshot()
	verify(store.good(snap),"Accept high ticket bits and squad health")
	var parsed:Dictionary=store.restore(JSON.stringify(snap))
	verify(not parsed.is_empty(),"Read checkpoint JSON")
	if parsed.is_empty():return
	var cp:Dictionary=parsed.patrol
	verify(cp.mask==s.lost_mask and cp.section==p.save_health(),"Twelve health values and up to 36 ticket bits stay exact")
	for bad in [[],[820],-1,{},false]:
		snap.patrol.section=bad
		verify(not store.good(snap),"Reject damaged squad roster")
	snap.patrol.section=cp.section.duplicate()
	for bad in [-1,.25,821,"0"]:
		snap.patrol.section[0]=bad
		verify(not store.good(snap),"Reject invalid health")
	for task in [1,2]:
		cp.task=task
		cp.x=s.layout.stations[task-1][0].x
		cp.z=s.layout.stations[task-1][0].z
		var back:=start(site,cp)
		var q=back.battle.platoon
		verify(q.save_health()==cp.section and q.troops[4].down,"Wounded and dead persist on retry")
		verify(back.foes.size()==s.total-2 and back.kills==2,"Only surviving defenders return")
		var valid:=true
		for f in back.foes:
			if not back.space.clear(f.pos) or f.pos.z>q.march.friend_z-5.99 or f.pos.z>back.player.pos.z-9.99:valid=false
		verify(valid,"Checkpoint posts stay in front of the squad")
		for j in 45:back.tick(DT,Vector2.ZERO,Vector3.INF,{})
		verify(q.troops[4].down and q.troops[4].hp==.0,"No automatic revival")
	cp.erase("section")
	cp.mask=(1<<(26 if site==21 else 28))-1
	var legacy:=start(site,cp)
	verify(legacy.foes.is_empty(),"A cleared legacy checkpoint remains clear")

func reaction(site:int)->void:
	var s:=start(site)
	var p=s.battle.platoon
	var dead:Dictionary=p.troops[1]
	dead.pos=Vector3(0.,0.,1.)
	var third:Dictionary=p.troops[2]
	third.pos=Vector3(.0,.0,2.)
	var pos:Vector3=dead.pos
	s.splash({"target":pos,"start":pos+Vector3.FORWARD*5.,"radius":2.15,"power":23.})
	verify(third.hp<third.max_hp and dead.hp<dead.max_hp,"Ground grenade wounds more than one defender")
	s.battle._impact(s,{"at":pos,"origin":pos+Vector3.FORWARD*4.,"radius":4.9,"power":62.})
	verify(dead.down and p.fire.wounds>=1,"Vehicle blast can inflict a casualty")
	var pinned:int=p.fire.wounds
	p.incoming(s,dead,pos+Vector3.LEFT,pos,100.)
	verify(p.fire.wounds==pinned,"Only one casualty event per person")
