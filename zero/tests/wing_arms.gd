## godot --headless --path game --script ../tests/wing_arms.gd
## Check the second operator's live kit against the shared six-gun catalogue.
extends "wingman.gd"

const Arsenal=preload("res://combat/arsenal.gd")
const Wing=preload("res://front/wingman.gd")
const Barrel=preload("res://combat/sim_ballistics.gd")
const FX=preload("res://combat/impact.gd")
const Audio=preload("res://combat/soundscape.gd")
const Rig=preload("res://cast/operator.gd")
const ORDER:=["rifle","sniper","shotgun","smg","lmg","pistol"]
const FAMILY:=["carbine","sniper","shotgun","compact","lightmg","sidearm"]
var heard:Array[String]=[]

class View extends StubStage:
	var field_audio:=Audio.new()

func sound(id:String,_gain:float,_pitch:float)->void:
	heard.append(id)

func equip(s:Operation,hand:String)->void:
	for i in 6:
		if s.ally.hand==hand:break
		drive(s,{"cycle":true})
	drive(s,{},16)
	check(s.ally.hand==hand and s.ally.switch_time==.0,"draw "+hand)

func rack()->void:
	var s:=two()
	var a:=s.ally
	check(a.hand=="rifle" and a.ammo==24,"initial rifle")
	for hand in ORDER:
		var gun:Dictionary=Arsenal.GUNS[hand]
		if hand!="rifle":
			drive(s,{"cycle":true,"attack":true},0)
			var shots:int=s.stats.partner_shots
			drive(s,{},1)
			check(a.hand==hand and a.switch_time>.0 and s.stats.partner_shots==shots,"draw edge "+hand)
			drive(s,{},16)
		check(a.hand==hand and a.ammo==Arsenal.MAG_SIZE[hand] and a.ammo==a.capacity,"fresh magazine "+hand)
		drive(s,{"aim":true,"attack":true})
		check(a.ammo==a.capacity-1 and a.last_shot.weapon==hand,"cartridge "+hand)
		check(is_equal_approx(a.last_shot.recoil,.71*gun.kick),"kick "+hand)
		var required:float=75. if hand=="rifle" else gun.reach
		check(absf(a.aim_contact.distance_to(a.aim_origin)-(required-(.409-Rig.Motion.Sight.tip(hand).z if hand!="pistol" else .78)))<.03,"bore range "+hand)
		drive(s,{},3)
	for i in range(4,-1,-1):
		drive(s,{"previous":true},17)
		check(a.hand==ORDER[i] and a.ammo==a.capacity-1,"restore "+ORDER[i])
	drive(s,{"previous":true})
	check(a.hand=="pistol" and a.ammo==11,"reverse wrap")
	drive(s,{"cycle":true})
	check(a.hand=="rifle" and a.ammo==23,"forward wrap")
	drive(s,{"cycle":true},0)
	drive(s,{"cycle":true},0)
	drive(s,{})
	check(a.hand=="shotgun","coalesced double press")
	s.partner.take_control(s,false)
	check(a.hand=="rifle" and a.ammo==23 and a.capacity==24 and a.mount==1.,"hand back AI rifle")
	s.partner.take_control(s,true)
	equip(s,"shotgun")
	check(a.ammo==5 and a.capacity==6,"no fresh shells after controller handoff")
	check(s.player.ammo==24 and s.stats.shot==0 and s.stats.switch==0,"isolated first operator")

func magazines()->void:
	for hand in ORDER:
		var s:=two()
		equip(s,hand)
		var a:=s.ally
		var gun:Dictionary=Arsenal.GUNS[hand]
		drive(s,{"attack":true,"aim":true})
		drive(s,{},ceili(gun.cycle/DT)-1)
		check(s.stats.partner_shots==1,"no stray repeat "+hand)
		drive(s,{"reload":true},3)
		check(a.reload>.0 and is_equal_approx(a.reload_full,gun.reload),"reload duration "+hand)
		step(s,roundi(.47*gun.reload/DT))
		var remaining:float=a.reload
		drive(s,{"cycle":true})
		check(a.reload==.0 and a.ammo==a.capacity,"switch while reloading "+hand)
		drive(s,{"previous":true},15)
		check(a.hand==hand and absf(a.reload-remaining)<.035 and a.ammo==a.capacity-1,"banked progress "+hand)
		step(s,ceili(remaining/DT)+3)
		check(a.ammo==a.capacity and a.reload_saved==.0 and s.stats.partner_reloads==1,"finish reload "+hand)
	for hand in ["sniper","shotgun"]:
		var sn:=two()
		var gun:Dictionary=Arsenal.GUNS[hand]
		equip(sn,hand)
		var clicks:=[]
		sn.cue.connect(func(key,_gain,_pitch):
			if key in ["boltup","boltlock","pump"]:clicks.append(key))
		drive(sn,{"attack":true})
		drive(sn,{},6)
		var manual=sn.partner._manual
		var before:float=manual.remaining(sn.ally,hand,true)
		drive(sn,{"cycle":true},15)
		check(is_equal_approx(sn.ally.cycles[hand],before),"manual cycle stopped in holster "+hand)
		drive(sn,{"previous":true},9)
		check(is_equal_approx(manual.remaining(sn.ally,hand,true),before) and clicks.is_empty(),"no action before draw "+hand)
		drive(sn,{"attack":true},6)
		var paused:float=manual.remaining(sn.ally,hand,true)
		check(paused>before-3.*DT and paused<before,"stroke resumes after draw "+hand)
		step(sn,ceili(paused/DT)-1)
		check(sn.stats.partner_shots==1,"cycling cannot cancel chamber time "+hand)
		check(clicks==(["boltup","boltlock"] if hand=="sniper" else ["pump"]),"one audible action "+hand)
		step(sn,1)
		check(sn.stats.partner_shots==2 and sn.ally.ammo==Arsenal.MAG_SIZE[hand]-2,"ready again "+hand)
		drive(sn,{"move":Vector2.UP,"dodge":true},12)
		var during:float=manual.remaining(sn.ally,hand,true)
		step(sn,11)
		check(is_equal_approx(during,manual.remaining(sn.ally,hand,true)) and during>gun.cycle-DT*1.01,"dodge holds the chamber "+hand)
		drive(sn,{},100)
		check(sn.stats.partner_shots==2 and clicks.size()==(4 if hand=="sniper" else 2),"resumed after slide "+hand)

func sustained()->void:
	for hand in ORDER:
		var s:=two()
		equip(s,hand)
		var gun:Dictionary=Arsenal.GUNS[hand]
		drive(s,{"attack":true,"aim":true})
		check(s.ally.spread>.0 and s.ally.recoil==1.,"post-shot spread "+hand)
		var ticks:=0
		while s.stats.partner_shots==1 and ticks<75:
			step(s,1)
			ticks+=1
		check(absf(ticks*DT-gun.cycle)<DT and s.ally.ammo==s.ally.capacity-2,"cycle "+hand)
		drive(s,{},75)
		check(s.ally.recoil==.0 and is_equal_approx(s.ally.spread,Barrel.cone(hand,false,.0,.0)),"settle "+hand)
		var foe:=place(s,"sentry",8.)
		s.player.pos=Vector3(0,0,-3.)
		drive(s,aim(Targets.new().pose(foe).sternum))
		check(s.ally.aim_zone=="friendly" and s.stats.partner_shots==2,"P1 blocks "+hand)
	var s:=two()
	s.ally.ammo=1
	drive(s,{"attack":true})
	equip(s,"smg")
	s.partner.take_control(s,false)
	check(s.ally.ammo==0 and s.ally.hand=="rifle","no refill on empty AI handoff")
	step(s,128)
	check(s.ally.ammo==24 and s.ally.magazines.rifle[0]==24,"AI refills same magazine")

func accuracy()->void:
	for hand in ORDER:
		var s:=two()
		equip(s,hand)
		var gun:Dictionary=Arsenal.GUNS[hand]
		var a:=s.ally
		var depth:float={"rifle":66.,"sniper":144.,"shotgun":3.4,"smg":32.,"lmg":62.,"pistol":28.}[hand]
		var f:=place(s,"sentry",depth)
		f.hp=1800.
		f.max_hp=f.hp
		var frame:=aim(Targets.new().pose(f).sternum)
		frame.mount=-1.
		drive(s,frame)
		var hit:Dictionary=a.last_shot
		check(hit.target==0 and a.aim_id==0 and a.mount==-1.,"off-shoulder "+hand)
		check(is_equal_approx(hit.spread,Barrel.cone(hand,true,.0,.0)),"stationary precision "+hand)
		check(s.stats.partner_shots==1 and s.stats.partner_hits==1 and s.stats.hits==0,"one hit event "+hand)
		check(is_equal_approx(hit.damage,s.stats.support_damage),"aggregated damage "+hand)
		if hand=="shotgun":
			check(hit.pellets.size()==9 and a.ammo==5,"nine pellets, one cartridge")
			var sum:=.0
			for pellet in hit.pellets:
				check(pellet.origin.is_finite() and pellet.point.is_finite() and pellet.weapon==hand,"pellet surface")
				sum+=pellet.damage
			check(is_equal_approx(sum,hit.damage) and hit.damage>gun.damage*12.,"separate contacts")
		else:
			var amount:float=gun.damage*2.*1.09*1.05*Arsenal.falloff(hand,hit.origin.distance_to(hit.point))
			check(absf(amount-hit.damage)<.005,"weapon falloff "+hand)
		drive(s,{"move":Vector2.LEFT,"aim":true},85)
		check(absf(a.vel.length()-5.52*gun.ads)<.002,"aim walk "+hand)
	var s:=two()
	equip(s,"shotgun")
	var f:=place(s,"sentry",2.8)
	f.hp=2.
	drive(s,aim(Targets.new().pose(f).sternum))
	check(s.kills==1 and s.stats.support_kills==1 and s.stats.support_damage==2.,"no duplicate pellet kill")
	s=two()
	equip(s,"sniper")
	s.player.hand="knife"
	f=place(s,"sentry",90.)
	f.hp=900.
	var head:Transform3D=Targets.new().pose(f).head
	drive(s,aim(head*Vector3(0.,.105,-.036)))
	check(s.stats.partner_headshots==1 and absf(s.ally.last_shot.damage-212.*1.09*2.25*1.5)<.01,"sniper headshot")
	s=two()
	equip(s,"sniper")
	f=place(s,"warden",35.)
	drive(s,aim(Targets.new().pose(f).sternum))
	check(s.ally.last_shot.armor and absf(s.ally.last_shot.damage-212.*1.09*.42*1.05)<.01,"sniper plate penetration")
	s=two()
	equip(s,"shotgun")
	f=place(s,"shield",3.2)
	f.armor=.5
	drive(s,aim(Targets.new().pose(f).hand*Vector3(.0,.0,-.13)))
	check(f.armor==.0 and s.ally.last_shot.broken and s.stats.support_damage<14.8,"same shell respects broken shield")

func render_bus()->void:
	var view:=View.new()
	root.add_child(view)
	view.camera=Camera3D.new()
	view.add_child(view.camera)
	view.camera.position=Vector3(1.2,1.52,2.45)
	view.sparks=FX.new()
	view.add_child(view.sparks)
	view.sparks.setup(1,false)
	var s:=two()
	view.sim=s
	view.field_audio.bind(s,view.sparks,view.camera,sound)
	view.sparks.mark(s.player,s.foes)
	var counts:={}
	for q in [0,2,3,1]:
		view.tier=q
		for i in 6:
			var hand:String=ORDER[i]
			equip(s,hand)
			s.partner.present(view,.0)
			var rig:Rig=s.partner._kit.actor
			if not counts.has(q):counts[q]=rig.get_child_count()
			check(rig.get_child_count()==counts[q] and rig.loadout==hand and rig._gun.visible,"no extra gun nodes")
			check(rig._gun.layers==2048 and rig.face.head.layers==2048 and rig._art.layers==2048,"mask on "+hand)
			check(rig._gun.mesh!=null and rig._gun.mesh.get_surface_count()==1,"shared baked model")
			heard.clear()
			drive(s,{"attack":true,"aim":true})
			s.partner.present(view,.0)
			var events:Array=view.sparks._events
			check(events.size()==1 and events[0][4].get("weapon","")==hand and events[0][4].get("partner",false),"report routed "+hand)
			if hand=="shotgun":check(events[0][4].get("pellets",[]).size()==9,"spread reaches FX")
			check(rig.point("muzzle").distance_to(s.ally.aim_origin)<.008,"correct muzzle "+hand)
			view.sparks.tick(DT)
			if hand in ["shotgun","sniper"]:
				check(view.sparks._extractions.size()==1,"delayed extraction")
				drive(s,{},roundi(Arsenal.GUNS[hand].pose*.46/DT))
				s.partner.present(view,.0)
				check(rig._m.slide.origin.length()>.03,"receiver stroke "+hand)
				if hand=="sniper":check(rig._m.bolt_hand>.5,"bolt grip")
			drive(s,{},69)
			s.partner.present(view,.0)
			view.sparks.tick(1.2)
			var reports:=0
			for cue in heard:
				if cue.begins_with(FAMILY[i]):reports+=1
			check(reports==1,"single acoustic report "+hand)
			if hand=="sniper":check(heard.count("boltup")==1 and heard.count("boltlock")==1,"bolt sounds")
			if hand=="shotgun":check(heard.count("pump")==1,"pump sound")
			if hand=="lmg":
				drive(s,{"reload":true},95)
				check(heard.count("beltlock")==1,"belt sound")
				drive(s,{},100)
			view.sparks.clear()
	s.partner.take_control(s,false)
	s.partner.present(view,.0)
	check(s.partner._kit.actor.loadout=="rifle" and s.partner._kit.actor._gun.layers==1,"return to AI geometry")
	view.free()

func run()->void:
	rack()
	magazines()
	sustained()
	accuracy()
	render_bus()
	print("wing arms checks=",checks," failures=",failures)
	quit(1 if failures else 0)
