## godot --headless --path game --script ../tests/engage_check.gd [-- full]
## The deterministic campaign uses normal controls. The isolated range below
## pins an opponent in place to check individual timings and edge conditions.
extends SceneTree
const Engagement=preload("res://combat/engagement.gd")
const Layout=preload("res://world/layout.gd")
const AI=preload("res://combat/sim_ai.gd")
const Space=preload("res://combat/sim_space.gd")
const Pilot=preload("../tests/pilot.gd")

var checks:=0
var failed:=0
var battles:=0
var victories:=0
var deaths:=0
var perfect:=0
var seconds:=0.
var sounds:Dictionary={}
var effects:Dictionary={}
var phases:Dictionary={}
var archetypes:Dictionary={}
const Plan=preload("res://combat/sim_plan.gd")
var red:=0
var gold:=0
var locked:=0
var heard_invalid:=false
var cue_count:=0
var fx_count:=0

func ok(condition:bool,reason:String) -> void:
	checks+=1
	if condition:return
	failed+=1
	if failed<15:printerr("FAIL ",reason)

func _cue(name:String,volume:float,pitch:float) -> void:
	cue_count+=1
	sounds[name]=int(sounds.get(name,0))+1
	if volume<=0. or volume>1.5 or pitch<=.5 or pitch>1.8:heard_invalid=true
	if name in ["red","charge","parry"] and (not is_equal_approx(volume,1.) or not is_equal_approx(pitch,1.)):heard_invalid=true

func _fx(name:String,a:Vector3,b:Vector3,tint:Color) -> void:
	fx_count+=1
	effects[name]=int(effects.get(name,0))+1
	if not a.is_finite() or not b.is_finite() or a.distance_to(b)>42. or tint.a<.9:heard_invalid=true

func _fresh(i:int=0,l:int=1,mods:Dictionary={},seed_no:int=713)->Engagement:
	var sim:=Engagement.new()
	sim.cue.connect(_cue)
	sim.fx.connect(_fx)
	sim.setup(i,l,mods,Layout.map(i),seed_no)
	return sim

func _dummy(i:int=6,mods:Dictionary={},dist:float=1.3) -> Engagement:
	var s:=_fresh(i,1,mods)
	s.foes.resize(1)
	s._reinforcements.clear()
	s.target=0
	# Pick an unobstructed lane for these isolated combat timing tests.
	var found:=false
	for z:float in [-8.,-5.,-11.,-16.,-3.,1.,-18.]:
		for x:float in [.0,2.,-2.,4.,-4.,6.,-6.]:
			var at:=Vector3(x,.0,z)
			var end:=at+Vector3.FORWARD*(dist+.66)
			if not s.space.clear(at) or not s.space.clear(end):continue
			var clear:=true
			for side:float in [-.57,.0,.57]:
				if not s.space.can_run(at+Vector3.RIGHT*side,end+Vector3.RIGHT*side):clear=false
			if clear:
				s.player.pos=at;found=true;break
		if found:break
	ok(found,"dummy lane "+str(i))
	var f:=s.foes[0]
	f.pos=s.player.pos+Vector3.FORWARD*dist
	f.hp=20000.;f.max_hp=f.hp;f.armor=0.;f.max_armor=0.
	f.wait=2000.;f.stun=2000.;f.misfire=false;f.avoid=0.
	f.yaw=PI;f.resist=999.
	return s

func _frames(s:Engagement,n:int,held:Dictionary={},movement:Vector2=Vector2.ZERO) -> void:
	for _k in n:s.tick(1./60.,movement,Vector3.INF,held)

func _geometry() -> void:
	for i in 12:
		var form:=Layout.map(i)
		var second:=Layout.map((i+6)%12)
		ok(form.bounds!=second.bounds and form.blocks!=second.blocks,"separate survey "+str(i))
		var space:=Space.new(form)
		ok(space.clear(form.spawn) and space.clear(form.exit),"spawn and exit on the floor")
		var points:Array=form.spots.duplicate()
		points.append_array([form.spawn,form.exit])
		for start in points:
			ok(space.clear(start),"enemy start free")
			for end in points:
				var next:Vector3=start
				for _seg in 26:
					var waypoint:=space.corner(next,end)
					ok(space.can_run(next,waypoint),"all turns visible on deck "+str(i))
					next=waypoint
					if next.is_equal_approx(end):break
				ok(next.is_equal_approx(end),"walk around crates, unreachable "+str(start)+" "+str(end))
		for block in form.blocks:
			var rect:Rect2=block.rect
			var c:=rect.get_center()
			var a:=Vector3(c.x,0,rect.position.y-.48)
			var b:=Vector3(c.x,0,rect.end.y+.48)
			ok(not space.can_run(a,b),"shoulder collision")
			ok(not space.can_cut(a,b),"blade collision")
			if block.h>=1.4:ok(not space.can_shoot(a,b),"wall "+block.type)
			elif block.h>=.81:ok(space.shield_from(a,b).is_finite(),"crouch shelter "+block.type)
			else:ok(block.type in ["berth","spill","lock"] and space.low.has(rect) and not space.shield_from(a,b).is_finite(),"open water gives no shelter "+block.type)
			var start:=Vector3(c.x,0.,rect.position.y-1.)
			if space.clear(start):
				var slide:=space.slide(start,b-start)
				ok(space.clear(slide) and slide.z<rect.position.y,"no crossing even on a long frame")

func _patrols()->void:
	var count:=0
	for i in 12:
		var s:=_fresh(i)
		var backup:PackedStringArray=Plan.BACKUP[i].split(" ",false)
		ok(s.foes.size()==Plan.PATROL[i].size() and s.total==s.foes.size()+backup.size(),"full deployment")
		count+=s.total
		ok(s._ports.size()==4,"four entry doors")
		for j in s._ports.size():
			var door:=s._ports[j]
			ok(s.space.clear(door) and s.space.can_run(door,door+Plan.inward(j)*2.),"entry clear")
		var n:=s.foes.size()
		s._feed(0.)
		ok(s.foes.size()==n,"opening patrol before reinforcements")
		s._feed(3.)
		ok(s.foes.size()==n+1 and s.foes.back().kind==backup[0],"one reinforcement per entrance")
		var id:int=s.foes.back().entry
		ok(id>=0 and s.door_times[id]>0. and s.foes.back().pos==s._ports[id],"arrival through active door")
		for turn in s._max_active:s._feed(3.)
		s._feed(3.)
		ok(s.foes.size()==s._max_active,"local headcount bound")
	ok(count==101,"campaign enemy count")

func _abilities()->void:
	var s:=_dummy(0)
	s.press("rifle");s.press("switch");s.press("ultimate")
	_frames(s,24)
	ok(s.player.hand=="knife" and s.player.gun=="" and s.player.focus==22.,"first encounter blade only")
	s=_dummy(1,{},4.25)
	s.equip("knife")
	s.press("special");_frames(s,58)
	ok(s.stats.special==1 and s.stats.hits==2 and s.player.cooldown>5.,"two-part lunge")
	ok(s.player.pos.distance_to(s.foes[0].pos)<1.4,"credible strike range")
	s=_dummy(1,{},7.43)
	s.equip("knife")
	s.press("special");_frames(s,58)
	ok(s.stats.hits==0 and s.player.cooldown==0.,"no lunge out of reach")
	s=_dummy(2,{"mag":1})
	ok(s.player.hand=="pistol" and s.player.capacity==12,"pistol ignores legacy loadout")
	s.press("rifle");_frames(s,20)
	ok(s.player.hand=="rifle" and s.player.ammo==24,"select rifle")
	s.player.ammo=5
	s.press("dodge");_frames(s,24)
	ok(s.player.ammo==5 and s.stats.roll==1,"dodge preserves remaining rounds")
	s.press("switch");_frames(s,22)
	ok(s.player.hand=="knife","switch to knife")
	s.press("switch");_frames(s,20)
	ok(s.player.hand=="rifle" and s.player.ammo==5,"switch back keeps rifle magazine")
	# The simulation's blade toggle above remembers the last gun. Player
	# controls send cycle instead, visiting every slot in number-key order.
	for hand in ["sniper","shotgun","smg","lmg","knife","pistol"]:
		s.press("cycle");_frames(s,20)
		ok(s.player.hand==hand,"cycle to "+hand)
	ok(s.player.hand=="pistol" and s.player.ammo==12,"cycle to separate pistol magazine")
	s.press("cycle");_frames(s,20)
	ok(s.player.hand=="rifle" and s.player.ammo==5,"full cycle preserves rifle magazine")
	s=_dummy(5)
	s.incoming(s.foes[0],30.,false)
	var damaged:float=s.player.hp
	_frames(s,240)
	ok(s.player.hp==damaged and not s.recovering,"recovery waits after damage")
	_frames(s,72)
	ok(s.player.hp>damaged and s.recovering and s.stats.breath>0.,"automatic recovery")
	_frames(s,180)
	ok(s.player.hp==s.player.max_hp and not s.recovering,"recovery capped")
	s=_dummy(3)
	s.equip("knife")
	for frame in 120:
		_frames(s,1,{"attack":true})
		if s.stats.hits==3:break
	ok(s.stats.hits==3 and s.stats.slash==3 and s.player.combo==3,"three cut chain")
	s=_dummy(5)
	s.equip("knife")
	s.player.cooldown=5.
	s.foes[0].armor=90.
	s.press("heavy");_frames(s,35)
	ok(s.foes[0].armor==0. and s.player.cooldown>0. and s.stats["break"]==1,"heavy cracks plate")
	s=_dummy(7)
	s.foes[0].armor=290.
	_frames(s,34,{"attack":true,"aim":true})
	ok(s.player.ammo==20 and s.stats.shot==4,"four shots")
	ok(is_equal_approx(s.foes[0].armor,262.8),"plated damage")
	s=_dummy(6)
	s.player.focus=100.
	s.press("ultimate");_frames(s,82)
	ok(s.stats.shot==6 and s.stats.ultimate==1 and s.player.focus==0. and s.player.ammo==24,"gun finisher")
	s=_dummy(3);s.equip("knife");s.player.focus=100.
	s.press("ultimate");_frames(s,93)
	ok(s.stats.hits==3 and s.stats.ultimate==1 and s.player.focus==0.,"knife finisher")

func _magazines() -> void:
	var s:=_dummy(6)
	s.player.ammo=2
	_frames(s,82,{"attack":true})
	ok(s.player.ammo==0 and s.player.reload>0.,"empty starts reload")
	var left:float=s.player.reload
	s.press("guard");_frames(s,1,{"guard":true})
	ok(s.player.reload==0. and s.player.action=="guard","guard interrupts reload")
	_frames(s,17)
	ok(s.player.reload>0. and s.player.reload<=left+.04,"resume after block")
	_frames(s,54)
	ok(s.player.ammo==s.player.capacity and s.stats.reload==1,"one reload")
	s=_dummy(6)
	s.player.ammo=3
	s.press("reload");_frames(s,52)
	ok(s.player.ammo==3 and s.player.reload>0.,"partial reload in progress")
	s.press("pistol");_frames(s,20)
	ok(s.player.ammo==12 and s.player.reload==0.,"another gun available during reload")
	s.press("rifle");_frames(s,1)
	ok(s.player.reload_saved>.5 and s.player.reload>0. and s.player.ammo==3,"restore interrupted reload")
	_frames(s,35)
	ok(s.player.ammo==24 and s.stats.reload==1,"complete retained magazine")

func _defense()->void:
	# Deliberate miss never registers a hit or warning against a stationary target.
	var s:=_fresh()
	ok(s.foes[0].action=="hesitate","hesitation is visible on arrival")
	_frames(s,50)
	ok(s.stats.deliberate>=1 and s.player.hp==s.player.max_hp,"first burst knowingly misses")
	var telegraphed:=false
	for i in 160:
		_frames(s,1)
		for f in s.foes:
			if f.warning=="gold" and f.warning_left<.12 and AI.danger(s,f):
				s.press("guard")
				_frames(s,15,{"guard":true})
				telegraphed=true
				break
		if telegraphed:break
	ok(telegraphed and s.stats.parries>0 and s.perfects==1,"perfect guard interval")
	s=_dummy(1)
	s.player.hp=64.;s.damage_age=0.
	s.press("guard");_frames(s,7,{"guard":true})
	s.incoming(s.foes[0],21.,false)
	ok(s.player.hp==64. and s.counter>0. and s.stats.parries==1,"perfect guard opens counter")
	s=_dummy(0)
	_frames(s,34,{"guard":true})
	s.incoming(s.foes[0],20.,false)
	ok(is_equal_approx(s.player.hp,110.-20.*1.14*.19) and s.perfects==0,"late guard reduces impact")
	s=_dummy(0)
	s.press("guard");_frames(s,3,{"guard":true})
	s.incoming(s.foes[0],23.,true)
	ok(is_equal_approx(s.player.hp,110.-23.*1.14) and s.perfects==0,"red cannot be parried")
	s=_dummy(7,{},5.5)
	var f:=s.foes[0]
	f.stun=0.
	AI._telegraph(s,f,"charge",5.5)
	for n in 100:
		if f.warning_left<=.148 and f.warning=="red":break
		_frames(s,1)
	s.press("dodge");_frames(s,1,{},Vector2.RIGHT)
	ok(s.player.action=="dodge" and s.dodge_cd>0. and s.stats.evades==1,"perfect roll cooldown")
	_frames(s,50)
	ok(s.player.hp==s.player.max_hp,"out of charge lane")
	s=_dummy(6)
	s.player.pos=Vector3(-4.,0.,1.12)
	f=s.foes[0];f.pos=Vector3(-4.,0.,-2.)
	f.stun=0.;f.wait=2.
	AI._telegraph(s,f,"shot",3.12)
	_frames(s,76,{"guard":true})
	ok(s.player.in_cover and s.player.hp==s.player.max_hp and s.stats.absorbed==3,"low cover intercepts the whole three-round burst")
	s=_dummy(6)
	s.player.pos=Vector3(-6.71,0.,-3.94)
	f=s.foes[0];f.pos=Vector3(-6.71,0.,-12.1)
	ok(s.space.clear(s.player.pos) and s.space.clear(f.pos) and not s.space.can_shoot(s.player.pos,f.pos),"sealed container")
	_frames(s,28,{"attack":true})
	ok(s.stats.hits==0 and s.stats.shot>0,"high walls stop bullets")
	s=_dummy(6)
	s.player.pos=Vector3(-4.,0.,1.12);s.foes[0].pos=Vector3(-4.,0.,-2.)
	_frames(s,2,{"attack":true})
	ok(s.stats.hits==1,"standing shooters see over low barricades")
	s=_fresh(2)
	s.press("target")
	ok(s.target>0,"target cycling")
	s.press("attack");s.reset_input();_frames(s,8)
	ok(s.stats.slash==0,"pause clears queued attack")

func _defeat()->void:
	var s:=_fresh(9,2)
	for i in 900:
		s.tick(1./30.,Vector2.ZERO,Vector3.INF,{})
		if s.lost:break
	ok(s.lost and not s.won and s.player.hp==0.,"passive player loses")
	var before:=s.stats.duplicate()
	s.press("guard");s.press("rifle");s.press("switch")
	_frames(s,30,{"attack":true},Vector2.UP)
	ok(before==s.stats and s.player.hp==0.,"defeat does not accept inputs")
	for f in s.foes:ok(f.warning=="" and f.vel.is_zero_approx(),"no stale death tells")
	s.setup(0,1,{},Layout.map(0),23)
	ok(not s.won and not s.lost and s._reinforcements.size()==2 and s.stats.injury==0.,"fresh start after defeat")
	ok(s.player.hp==s.player.max_hp and s.player.hand=="knife" and s.foes.size()==2,"no equipment leaks")

func _cadence()->void:
	var base:=[]
	for fps in [60,12,15,24,30,48,90,120,144]:
		var sim:=_fresh(7,1,{})
		for sec in 9:
			if sec in [1,7]:sim.press("dodge")
			if sec==3:sim.press("special")
			if sec==5:sim.press("reload")
			for _k in fps:
				var dir:Vector2=[Vector2.UP,Vector2.LEFT,Vector2.RIGHT][sec%3]
				sim.tick(1./fps,dir,Vector3.INF,{"attack":sec!=6,"guard":sec==6})
		var row:=[sim.kills,sim.player.pos,sim.stats,sim.player.ammo,sim.player.hp,sim.elapsed,sim.target]
		if base.is_empty():base=row
		else:ok(base==row,"input drift at %d Hz"%fps)
	var s:=_fresh(0)
	var last:=s.player.pos as Vector3
	s.tick(.1,Vector2.INF,Vector3.INF,{})
	ok(s.player.pos==last,"invalid input must not poison movement")
	s.tick(-.1,Vector2.UP,Vector3.ZERO,{"attack":true})
	ok(s.player.pos==last,"ignore negative delta")

func _case(i:int,level:int,style:int,fps:int,kit:Dictionary,seed_no:int) -> void:
	var sim:=_fresh(i,level,kit,seed_no)
	var bot:=Pilot.new();bot.style=style
	var marks:={}
	for tick in fps*70:
		bot.step(sim,1./fps)
		if tick%5==0:
			ok(sim.player.hp>=0. and sim.player.hp<=sim.player.max_hp,"hero hp")
			ok(sim.player.ammo>=0 and sim.player.ammo<=sim.player.capacity,"magazine")
			ok(sim.player.focus>=0 and sim.player.focus<=100.,"focus")
			ok(sim.space.clear(sim.player.pos),"hero collision")
			ok(sim.player.stride.is_finite(),"locomotion vectors")
			ok(sim.target==-1 or sim.foes[sim.target].hp>0.,"live lock")
			phases[sim.player.action]=true
			for f in sim.foes:
				archetypes[f.kind]=true
				ok(f.hp>=0. and f.hp<=f.max_hp,"foe hp")
				ok(f.phase>=-.0001 and f.phase<=1.001,"pose clock")
				ok(sim.space.clear(f.pos),"foe collision")
				ok(f.warning in ["","red","gold","gun"] and f.wind>=0. and f.wind<1.001,"telegraph")
				if f.warning=="gun" and f.get("volley",0)>0:
					ok(f.pattern=="shot" and (f.sweep or f.bead.distance_to(f.aim)<=.6001),"limited burst correction")
				elif f.warning!="" and f.locked:
					locked+=1
					if marks.has(f.uid):ok(marks[f.uid].is_equal_approx(f.aim),"no redirection after lock")
					marks[f.uid]=f.aim
				else:marks.erase(f.uid)
		if sim.won or sim.lost:break
	battles+=1
	if sim.won:victories+=1
	if sim.lost:deaths+=1
	perfect+=sim.perfects
	seconds+=sim.elapsed
	red+=sim.stats.red;gold+=sim.stats.gold
	ok(sim.won and not sim.lost,"pilot stalled or lost, battle %d diff %d style %d fps %d seed %d"%[i,level,style,fps,seed_no])
	if not sim.won:return
	ok(sim.kills==sim.total and sim.foes.size()==sim.total and sim._reinforcements.is_empty(),"all reinforcements defeated")
	if i in [5,10]:
		_frames(sim,40,{},Vector2.ZERO)
		ok(sim.boss==sim.foes.size()-1 and sim.foes[sim.boss].action=="down","named casualty remains in place")
	var snap:=[sim.perfects,sim.kills,sim.stats.damage,sim.player.hp]
	var before:=int(sim.stats.roll)
	_frames(sim,64,{},Vector2.ZERO)
	sim.press("dodge")
	_frames(sim,5,{},Vector2.RIGHT)
	ok(sim.stats.roll==before+1 and sim.player.action=="dodge","control survives clearance")
	ok([sim.perfects,sim.kills,sim.stats.damage]==snap.slice(0,3) and sim.player.hp>=snap[3],"no new combat score on an empty floor")

func _campaign(level:int,style:int,fps:int,seed_no:int)->void:
	for i in 12:_case(i,level,style,fps,{},seed_no)

func _initialize()->void:
	_geometry()
	_patrols()
	_abilities()
	_magazines()
	_defense()
	_defeat()
	_cadence()
	_campaign(1,0,30,23)
	if "full" in OS.get_cmdline_user_args():
		for level in 3:
			for mode in 3:
				var fps:int=[24,30,60][posmod(mode+level,3)]
				_campaign(level,mode,fps,337+level*79+mode)
		# Regression: a hand-cannon at zero rounds used to enter an endless
		# reload/dodge interruption cycle against a fast attack squad.
		_case(2,2,2,24,{},5503)
	ok(not heard_invalid,"unknown audiovisual event values")
	ok(red>0 and gold>0 and locked>0 and perfect>0,"reaction opportunities")
	ok(archetypes.size()==11 and archetypes.has("smg") and archetypes.has("shotgun") and sounds.has("static") and sounds.has("parry") and sounds.has("red") and sounds.has("charge"),"story and alarm cues")
	print("Combat: ",battles," encounters, ",victories," wins, ",deaths," losses, ",perfect," perfect moves, ",red," red / ",gold," gold tells, ",int(seconds),"s")
	print(cue_count," sound cues, ",fx_count," effects")
	print("Engagement checks ",checks," failures ",failed)
	quit(1 if failed>0 else 0)
