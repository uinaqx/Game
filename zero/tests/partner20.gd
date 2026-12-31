## Tests for Shao's outgoing fire and sight transitions. Run with
## godot --headless --path game --script ../tests/partner20.gd
extends "wingman.gd"

const Loadout=preload("res://combat/loadout.gd")
const Fire=preload("res://front/mate_fire.gd")
const Guns=preload("res://combat/arsenal.gd")
const Joint=preload("res://front/joint_action.gd")
const Sight=preload("res://cast/op_sight.gd")

class Gate extends Operation:
	var sealed:=true
	func _live(i:int)->bool:
		return not sealed and super._live(i)

func _contact(s:Operation,zone:String="body",gun:String="rifle")->Dictionary:
	return {"target":0,"origin":s.ally.pos+Vector3.UP*1.4,"point":s.foes[0].pos+Vector3.UP*1.3,"zone":zone,"weapon":gun}

func _support()->void:
	for marked in [true,false]:
		for gap:float in [14.,52.]:
			var s:=field()
			s.ally.pos=Vector3.ZERO
			var f:=place(s,"sentry",gap)
			if marked:s.ally.mark=0
			var hit:=_contact(s)
			s.partner._fire._damage(s,hit)
			var expected:float=(18.2 if marked else 14.4)*(.46 if gap>43. else 1.)
			check(is_equal_approx(f.max_hp-f.hp,expected),"AI damage %.1f m, marked %s"%[gap,marked])
			check(is_equal_approx(s.stats.support_damage,expected) and s.stats.damage==.0,"independent damage counters")
			check(s.player.focus==22. and s.stats.shot==0,"independent player counters")

	# A live enemy who has engaged the team within ten metres can be
	# stopped. Don't give Shao a free kill against an unalerted post.
	for standby in [false,true]:
		var s:=field()
		s.player.pos=Vector3(2.4,0.,.0)
		s.ally.pos=Vector3.ZERO
		var f:=place(s,"sentry",6.)
		f.standby=standby
		f.attacks=1
		s.partner.command(s)
		step(s,720)
		check((f.hp>.0)==standby and s.stats.support_kills==int(not standby),"active close contact "+str(standby))
		check(s.stats.shot_kills==0 and s.stats.shot==0 and s.kills==s.stats.support_kills,"one team kill")
		check(s.ally.ammo+s.partner._fire._shots==Fire.MAG,"no free rounds")

	var squad:=field()
	var guard:=place(squad,"sentry",5.)
	var hit:=_contact(squad)
	Fire.new().resolve(squad,hit,4.4,2.94,false)
	check(is_equal_approx(guard.max_hp-guard.hp,4.4) and not hit.has("partner_power"),"platoon damage stays independent")
	var heavy:=field()
	heavy.ally.pos=Vector3.ZERO
	var warden:=place(heavy,"warden",8.)
	warden.armor=.0
	warden.attacks=1
	for i in 40:heavy.partner._fire._damage(heavy,_contact(heavy))
	check(is_equal_approx(warden.hp,warden.max_hp*.64),"boss budget")
	heavy=field()
	heavy.ally.pos=Vector3.ZERO
	warden=place(heavy,"warden",7.)
	warden.hp=22.
	warden.armor=.0
	warden.attacks=1
	for i in 10:heavy.partner._fire._damage(heavy,_contact(heavy))
	check(is_equal_approx(warden.hp,12.),"leave last boss hit to player")

func _manual()->void:
	var s:=two()
	check(Loadout.restore(s,Loadout.fresh("rifle","shotgun"),true),"two primary slots")
	for hand in ["shotgun","knife","pistol","rifle"]:
		drive(s,{"cycle":true},16)
		check(s.ally.hand==hand,"P2 keeps four slots "+hand)
	var f:=place(s,"shield",3.6)
	var hit:=_contact(s,"shield","shotgun")
	s.partner._fire.resolve_partner(s,hit,13.5,3.2)
	check(is_equal_approx(hit.armor_damage,26.) and is_equal_approx(f.max_armor-f.armor,26.),"per pellet shield wear doubles")
	check(is_equal_approx(hit.damage,27.*.025),"intact shield stops buckshot")
	s=two()
	Loadout.restore(s,Loadout.fresh("rifle","shotgun","knife"),true)
	f=place(s,"sentry",1.74)
	drive(s,{"attack":true},13)
	check(is_equal_approx(f.max_hp-f.hp,56.),"single doubled knife strike")
	drive(s,{},10)
	check(is_equal_approx(f.max_hp-f.hp,56.) and s.stats.partner_shots==0,"no damage after wrist crossing")
	s=two()
	f=place(s,"sentry",5.)
	var cmd:=aim(Targets.new().pose(f).sternum)
	drive(s,cmd,0)
	drive(s,{},1)
	check(is_equal_approx(f.max_hp-f.hp,39.24*1.05),"retained tap receives same multiplier")
	drive(s,{},12)
	check(s.stats.partner_shots==1 and s.ally.ammo==23,"single shot spent")
	s=two()
	f=place(s,"sentry",5.)
	f.hp=1.
	drive(s,aim(Targets.new().pose(f).sternum))
	check(s.stats.support_kills==1 and s.stats.support_damage==1. and s.ally.last_shot.killed,"no overkill credit")

func _receiver()->void:
	for hand in ["sniper","shotgun"]:
		var s:=field()
		s.player.pos=Vector3(2.4,0.,.0)
		s.ally.pos=Vector3.ZERO
		Loadout.restore(s,Loadout.fresh(hand,"rifle"),true)
		var f:=place(s,"sentry",14.)
		f.attacks=1
		s.partner.command(s)
		var heard:=[]
		s.cue.connect(func(id,_gain,_pitch):
			if id in ["boltup","boltlock","pump"]:heard.append(id))
		for frame in 90:
			step(s,1)
			if s.ally.action=="shoot":break
		check(s.ally.action=="shoot" and s.ally.shot_age==.0,"AI fire "+hand)
		f.attacks=0
		var ticks:=ceili(Guns.GUNS[hand].pose/DT)
		step(s,ticks/2)
		check(s.ally.action=="shoot" and absf(s.ally.phase-.5)<.025,"AI manual cycle matches pose "+hand)
		s.partner.take_control(s,true)
		step(s,ticks/2+4)
		check(heard==(["boltup","boltlock"] if hand=="sniper" else ["pump"]),"one cycle across handoff "+hand)
		check(s.ally.ammo==s.ally.capacity-1 and s.stats.partner_shots==0,"handoff consumed no rounds "+hand)

		s=two()
		Loadout.restore(s,Loadout.fresh(hand,"rifle"),true)
		s.partner.to_station(s,s.ally.pos)
		heard.clear()
		s.cue.connect(func(id,_gain,_pitch):
			if id in ["boltup","boltlock","pump"]:heard.append(id))
		drive(s,{"attack":true})
		drive(s,{},3)
		var remaining:=s.partner._manual.remaining(s.ally,hand,true)
		drive(s,{"interact":true},ticks+10)
		check(s.partner.on_station(s) and heard.is_empty(),"hold switch before chamber "+hand)
		check(is_equal_approx(s.partner._manual.remaining(s.ally,hand,true),remaining),"switch pauses action "+hand)
		s.partner.resume(s)
		drive(s,{},ticks)
		check(heard==(["boltup","boltlock"] if hand=="sniper" else ["pump"]),"finish manual cycle after lever "+hand)

func _line_of_fire()->void:
	var s:=Gate.new()
	s.setup(11,1,{},{"spawn":Vector3.ZERO,"bounds":Rect2(-20,-105,40,116),"blocks":[]})
	s.partner.setup(s)
	s.player.pos=Vector3(2.4,0.,.0)
	s.ally.pos=Vector3.ZERO
	Loadout.restore(s,Loadout.fresh("rifle","sniper","pistol"),true)
	var f:=place(s,"sentry",8.)
	f.attacks=1
	s.partner.command(s)
	step(s,80)
	check(s.partner._fire.target<0 and s.ally.ammo==12,"ignore enemies behind closed gate")
	s.sealed=false
	for frame in 90:
		step(s,1)
		if s.ally.action=="shoot":break
	check(s.ally.ammo==11 and s.ally.action=="shoot","AI sidearm once opened")
	if not s.partner._fire.rounds.is_empty():
		var shot:=s.partner._fire.rounds[0]
		var start:Vector3=s.ally.pos+Sight.muzzle("pistol",s.ally.pitch).rotated(Vector3.UP,s.ally.yaw)
		check(shot.suppressed and is_equal_approx(start.distance_to(shot.origin),Sight.PISTOL_CAN),"AI fire exits suppressor")

func _movement()->void:
	var s:=two()
	drive(s,{"move":Vector2.UP},25)
	check(s.ally.action=="carry","walking stays low")
	var frame:={"move":Vector2.UP,"run":true}
	drive(s,frame,14)
	check(s.ally.action=="sprint" and s.ally.stride.y<-6.5 and s.ally.phase==s.ally.walk,"running chest carry follows gait")
	drive(s,frame.merged({"aim":true}),2)
	check(s.ally.action=="aim" and s.ally.aiming,"aim stops chest swing")
	drive(s,frame,14)
	check(s.ally.action=="sprint","resume after aim")
	drive(s,frame.merged({"attack":true}))
	check(s.ally.action=="shoot" and s.ally.ammo==23 and s.ally.shot_age==.0,"instant fire from sprint")
	drive(s,frame,14)
	check(s.ally.action=="sprint","resume after shot")
	drive(s,frame.merged({"reload":true}),8)
	check(s.ally.action=="reload","reload precedes sprint")
	drive(s,frame,85)
	check(s.ally.action=="sprint" and s.ally.ammo==24,"resume after reload")
	drive(s,frame.merged({"dodge":true}),12)
	check(s.ally.action=="slide","forward slide precedes sprint")
	drive(s,{},50)
	check(s.ally.action=="carry","braking")
	check("sprint" in Joint.SAFE,"sprint allows smoke gesture")
	s=field()
	s.player.pos.z=-20.
	step(s,17)
	check(s.ally.action=="sprint" and s.ally.stride.length()>5.7,"AI moves up at sprint")
	s.partner.to_station(s,Vector3(-3.5,.0,-37.))
	step(s,30)
	check(s.ally.action=="sprint","run to a distant switch")
	step(s,370)
	check(s.ally.action=="transmit" and s.partner.on_station(s),"stop for the switch")
	s.partner.receive(s,200.,Vector3.ZERO)
	check(s.ally.action=="kneel" and s.ally.down,"wounding interrupts interaction")

func _render_pose()->void:
	var lens:=Camera3D.new()
	root.add_child(lens)
	lens.position=Vector3(1.3,1.65,2.6)
	var stage:=_rig(lens)
	var s:=two()
	stage.sim=s
	for level in [1,2,3,2,0]:
		stage.tier=level
		s.partner.present(stage,.0)
		var rig=stage.rig
		check(not rig.face.radio.visible and rig.face.head.mesh.get_surface_count()==1,"one head and headset surface")
		check(rig.face._mat.get_shader_parameter("detail")==float(level) and rig._material.get_shader_parameter("detail")==float(level),"head and jacket detail "+str(level))
	stage.tier=3
	for hand in ["rifle","sniper","shotgun","smg","lmg","pistol"]:
		s=two()
		stage.sim=s
		var first:String=hand if hand!="pistol" else "rifle"
		Loadout.restore(s,Loadout.fresh(first,"shotgun" if first=="rifle" else "rifle",hand),true)
		var moving:={"move":Vector2.UP,"run":true}
		for t in 45:
			drive(s,moving)
			s.partner.present(stage,DT)
		var drop:float=stage.rig.point("muzzle").y
		check(s.ally.action=="sprint" and s.ally.hand==hand,"carry at sprint "+hand)
		drive(s,moving.merged({"attack":true}))
		s.partner.present(stage,DT)
		var muzzle:Vector3=stage.rig.point("muzzle")
		check(muzzle.y>drop+.15,"raise from running carry "+hand)
		# Physics is independent of stride bounce. Compare the neutral
		# hips and the true exit aperture of a silenced sidearm.
		var world:Basis=stage.rig.global_basis
		muzzle-=world*(stage.rig._m.hip-Sight.STANCE)
		if hand=="pistol":muzzle-=world*stage.rig.bones.weapon.basis.z*Sight.PISTOL_CAN
		check(muzzle.distance_to(s.ally.aim_origin)<.008 and s.ally.action=="shoot","barrel matches first round "+hand)
	stage.free()
	lens.free()

func run()->void:
	_support()
	_manual()
	_receiver()
	_line_of_fire()
	_movement()
	_render_pose()
	print("Shao damage and gait ",checks," checks, ",failures," failures")
	quit(int(failures>0))
