## Verify the campaign's gunfire orders through the real 60 Hz controller,
## including every shot's geometry, audio/visual flags and suppression clock.
extends SceneTree
const Sim=preload("res://combat/engagement.gd")
const Inner=preload("res://combat/infiltration.gd")
const Field=preload("res://front/operation.gd")
const Routes=preload("res://front/routes.gd")
const Map=preload("res://world/layout.gd")
const AI=preload("res://combat/sim_ai.gd")
const Targets=preload("res://combat/sim_targets.gd")
const DT:=1./60.
var failures:=0
var checks:=0
var releases:=[]
var cues:=[]
var frame:=0
var sim:Sim

func check(ok:bool,text:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<24:printerr("FAIL ",text)

func _fx(key:String,a:Vector3,b:Vector3,tint:Color)->void:
	if key!="shot" or tint!=AI.BULLET:return
	var f:=sim.round_source
	check(not f.is_empty() and f.warning=="gun" and f.pattern=="shot","non-signalling gun order")
	check(a.is_finite() and b.is_finite(),"finite endpoints")
	releases.append([frame,a,b,f.trace,f.volley,f.get("pellets",[])])

func _cue(key:String,_volume:float,_pitch:float)->void:
	cues.append(key)

func lane(kind:String,d:float=9.,level:int=1)->Dictionary:
	releases.clear();cues.clear();frame=0
	var layout:=Map.map(8)
	layout.blocks=[]
	sim=Sim.new()
	sim.setup(8,level,{},layout,14)
	sim.foes.clear();sim._reinforcements.clear();sim.staged.clear()
	sim._join(kind,sim.player.pos+Vector3.FORWARD*d,0,-1)
	sim.total=1;sim.target=0;sim.alert_gap=.0
	var f:=sim.foes[0]
	f.wait=.0;f.ordnance_cd=10.
	sim.fx.connect(_fx);sim.cue.connect(_cue)
	return f

func steps(n:int)->void:
	for i in n:
		frame+=1
		sim.tick(DT,Vector2.ZERO,Vector3.INF,{})

func shoot_order(kind:String,count:int,interval:float,d:float=9.)->void:
	var f:=lane(kind,d)
	check(AI._telegraph(sim,f,"shot",d),kind+" acquires")
	for i in 174:
		steps(1)
		if releases.size()>=count:break
	check(releases.size()==count,kind+" round count")
	for i in releases.size():
		var r:Array=releases[i]
		check((i+1)==r[4],kind+" order counter")
		var trail:bool=(i%3==0 if kind=="gunner" else i==0 or i==count-1)
		check(trail==r[3],kind+" tracer cadence")
		check(absf((r[0]-releases[0][0])*DT-i*interval)<=DT+.0001,kind+" no accumulated time drift")
	if kind=="sentry":
		check(is_equal_approx(sim.stats.injury,18.),"three live six-point rounds")
		check(sim.player.stun<=.0 and sim.player.action!="hurt","no stun lock")
	if kind=="shotgun":
		check(releases[0][5].size()==9 and sim.stats.injury>10.,"nine independently traced pellets")
		check(releases[0][5][0].point==releases[0][2],"centre pellet matches muzzle report")
	check(sim.round_source.is_empty(),"metadata not left on a later player's shot")
	check(not cues.has("red") and not cues.has("charge") and not cues.has("warn"),kind+" no gun warning sound")
	check(sim.stats.gold==0 and sim.stats.red==0,kind+" no weapon warning")
	steps(39)
	check(releases.size()==count,kind+" real pause between orders")

func escape()->void:
	var f:=lane("sentry")
	AI._telegraph(sim,f,"shot",9.)
	steps(28)
	check(releases.size()==1,"first shot before displacement")
	var original:Vector3=sim.player.pos
	sim.player.pos.x+=1.44
	steps(18)
	check(sim.stats.injury==6. and releases.size()==3,"strafe clears follow-up shots")
	check(f.aim.distance_to(original)<=.23,"subsequent rounds have a bounded correction")
	f=lane("smg")
	AI._telegraph(sim,f,"shot",9.)
	steps(26)
	sim.space._add_box("steel",sim.player.pos+Vector3(-2.,.0,-1.),Vector3(4.,2.8,.75))
	var before:=float(sim.stats.injury)
	steps(20)
	check(sim.stats.injury==before and f.warning=="","3D obstacle protects from the rest of the burst")
	f=lane("sentry")
	AI._telegraph(sim,f,"shot",9.)
	steps(28)
	sim._interrupt(f,.5)
	steps(22)
	check(releases.size()==1 and f.warning=="" and f.stun>.0,"interrupted burst stays cancelled")
	f=lane("blade",1.71)
	AI._telegraph(sim,f,"slash",1.71)
	check(f.warning=="gold" and cues.has("warn"),"yellow close strike")
	f=lane("shield",6.)
	AI._telegraph(sim,f,"charge",6.)
	check(f.warning=="red" and cues.has("red"),"red charge")
	f=lane("grenadier",11.)
	check(AI._telegraph(sim,f,"grenade",11.) and f.pattern=="grenade" and cues.has("red"),"grenade danger retained")
	f=lane("warden",11.)
	AI._telegraph(sim,f,"rocket",11.)
	check(not cues.has("red") and not cues.has("warn"),"no gun warning on launcher")
	steps(40)
	check(f.munitions.size()==1 and f.munitions[0].kind=="rocket","actual rocket after release")

func shield()->void:
	for d:float in [3.,5.,15.,24.]:
		var f:=lane("shield",d)
		f.action="guard";f.phase=.65;f.wait=8.
		var body:=Targets.new().pose(f)
		var at:Vector3=body.hand*Targets.PLATE.get_center()
		sim.equip("shotgun")
		var eye:Vector3=sim.player.pos+Vector3(0.,1.8,1.)
		sim.set_aim_ray(eye,at-eye)
		sim.press("attack")
		sim.tick(DT,Vector2.ZERO,Vector3.INF,{"aim":true})
		var r:Dictionary=sim.last_shot
		check(r.pellets.size()==9 and r.zone=="shield","actual shield, aimed shell")
		if d<6.:
			check(f.armor==.0 and is_equal_approx(r.armor_damage,90.) and sim.stats["break"]==1,"one break at "+str(d))
			check(cues.count("break")==1 and f.stun>.39 and f.stun<=.45,"one sound, short stagger")
			check(f.max_hp-f.hp<3.,"remaining shield pellets cannot convert to flesh damage")
		else:check(f.armor>30. and f.armor<90.,"long-range spread and falloff")
	var f:=lane("shield",5.)
	for i in 7:
		sim.harm(f,13.5,3.2,"bullet",{"weapon":"shotgun","zone":"shield","origin":sim.player.pos,"point":f.pos})
		check(f.armor==maxf(.0,90.-13.*(i+1)),"shield wear "+str(i))
	f=lane("warden",5.)
	sim.harm(f,13.5,3.2,"bullet",{"weapon":"shotgun","zone":"body","origin":sim.player.pos,"point":f.pos})
	check(is_equal_approx(f.max_armor-f.armor,3.2),"worn armour unchanged")

func roster()->void:
	var numbers:={}
	for id in 20:
		if id==12:continue
		var s=Sim.new() if id<6 else Inner.new() if id<=13 else Field.new()
		s.setup(id,1,{},Map.map(id) if id<14 else Routes.plan(id),18)
		var all:Array=s.foes+s.staged
		for i in all.size():
			var row:Dictionary=all[i]
			check(row.uid==i+1,"stable roster uid")
			if id!=13:numbers[row.kind]=int(numbers.get(row.kind,0))+1
		if id==13:
			check(all.size()==6 and all.back().kind=="grenadier","5 + 1 customs")
			continue
		check(all.size()==s.total,"no missing or double counted reserves "+str(id))
		if id<14:
			var next:Dictionary=s.staged[0]
			if id>=6:s.mobilize()
			s._feed(3.)
			check(is_same(s.foes.back(),next),"staged rig actually activated "+str(id))
		else:
			check(s.foes.size()==s.total and s.staged.is_empty(),"all field actors resident")
			var pool:int=s.pending
			var slot:Dictionary=s._pool[0]
			var f:Dictionary=s.foes[slot.actor]
			s.harm(f,9900.,9900.,"finisher")
			check(s.pending==pool-1 and s.lost_mask&(1<<int(slot.slot))!=0,"a long-range kill consumes its original ticket")
			if id==16:
				for i in 36:s._feed(2.)
				check(s.pending>=4 and s.foes.slice(15).all(func(g):return g.standby),"no wake through market gate")
	check(numbers=={"blade":24,"sentry":50,"gunner":25,"marksman":27,"grenadier":27,"shield":29,"smg":7,"shotgun":5,"chief":1,"anchor":1,"warden":2},"198 posts "+str(numbers))

func dismount()->void:
	var f:=lane("gunner",9.)
	var post:Vector3=f.pos
	var wall:={"type":"steel","h":2.74,"rect":Rect2(post.x-1.5,post.z-1.65,3.,.5)}
	sim.space=Sim.Space.new({"bounds":Rect2(-10.,-25.,20.,35.),"blocks":[wall]})
	sim.player.pos=post+Vector3.FORWARD*4.
	steps(205)
	check(f.fixed and f.pos==post,"three seconds of blindness do not relocate a fixture")
	steps(42)
	check(not f.fixed and f.kind=="sentry" and f.hand=="pistol","stranded gunner switches to sidearm")
	check(f.gun_post==post and f.issued_kind=="gunner","one original post owns this drop")
	for n in 60:
		var before:Vector3=f.pos
		steps(1)
		check(f.pos.distance_to(before)<.12 and sim.space.clear(f.pos),"no tunnelling while leaving the mount")
	check(f.pos.distance_to(post)>1.,"operator leaves the position on foot")

func _initialize()->void:
	roster()
	shoot_order("sentry",3,.115)
	shoot_order("grenadier",3,.115)
	shoot_order("smg",5,.08)
	shoot_order("shield",2,.18)
	shoot_order("chief",2,.18)
	shoot_order("warden",3,.115)
	shoot_order("gunner",9,.105)
	shoot_order("shotgun",1,.0,3.5)
	shoot_order("marksman",1,.0,20.)
	escape()
	dismount()
	shield()
	print("Enemy 1.8 ",checks," checks, ",failures," failures")
	quit(int(failures>0))
