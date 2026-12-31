## godot --headless --path game --script ../tests/drops18.gd
extends SceneTree
const Drops=preload("res://combat/drops.gd")
const Kit=preload("res://combat/loadout.gd")
const Mission=preload("res://front/operation.gd")
const Patrol=preload("res://combat/infiltration.gd")
const Battle=preload("res://combat/engagement.gd")
const Map=preload("res://world/layout.gd")
const Routes=preload("res://front/routes.gd")
var checks:=0
var fails:=0
var drops:=Drops.new()

class Room extends Node3D:
	var sim
	var is_range:=false
	var is_operation:=false

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	printerr("Failed ",label)
	fails+=1

func enter(i:int)->Room:
	var room:=Room.new()
	root.add_child(room)
	room.is_operation=i>=14
	var scene:Dictionary=Routes.plan(i) if i>=14 else Map.map(i)
	room.sim=Mission.new() if room.is_operation else Patrol.new() if i>=6 else Battle.new()
	room.sim.setup(i,1,{},scene)
	var s=room.sim
	Kit.restore(s,Kit.fresh())
	if room.is_operation:
		Kit.restore(s,Kit.fresh("rifle","smg"),true)
		s.partner.take_control(s,true)
	while not Drops.prepare(room):pass
	drops.setup(room)
	return room

func release(room:Room)->void:
	drops.clear()
	room.free()

func swap(p2:=false,slot:=-1)->Dictionary:
	var out:=drops.hold(.45,p2,true,slot)
	drops.hold(.0,p2,false)
	return out

func racks()->void:
	check(Drops.STATIONS.size()==11,"eleven racks")
	check(Drops.STATIONS[21][3]==["lmg","sniper"] and Drops.STATIONS[22][3]==["rifle","shotgun"],"coast replenishment")
	for i in Drops.STATIONS:
		var world:=enter(i)
		var s=world.sim
		var spot:=drops._face+drops._normal*.8
		check(s.space.clear(spot),"clear at K%d"%i)
		var pos:Vector3=s.player.pos
		for j in 25:
			var next:Vector3=s.space.corner(pos,spot)
			if not next.is_finite():break
			pos=next
			if pos==spot:break
		check(pos==spot,"reachable from entry "+str(i))
		s.player.pos=spot
		s.player.yaw=Drops.STATIONS[i][2]
		var target:=drops.near()
		check(target.get("host",false),"locker in reach "+str(i))
		if target.is_empty():
			release(world)
			continue
		check(target.options.size()==2,"stock")
		check(world.get_node("FieldStores").get_child_count()==1,"only one prewarmed locker")
		check(drops._host.get_child_count()==2,"two gun props")
		s.player.ammo=4
		s.equip("pistol")
		s.player.ammo=4
		check("已补满" in drops.refill(false),"sidearm refill")
		check(s.player.ammo==12 and s.magazines.rifle[0]==24,"refill all")
		s.equip("rifle")
		var index:=0 if target.options[0] not in Kit.slots(s) else 1
		var use:=swap(false,index)
		check(use.ok and s.player.hand==target.options[index],"exchange "+str(i))
		check(not swap(false,1-index).ok,"one exchange")
		var saved:=drops.snapshot()
		var state=JSON.parse_string(JSON.stringify(saved))
		drops.setup(world,state)
		check(drops.near().get("used",false),"persist rack use")
		check(not swap(false,index).ok,"no repeated exchange")
		if world.is_operation:
			s.ally.pos=spot
			s.ally.yaw=s.player.yaw
			check(not drops.near(true).get("used",true),"P2 independent use")
			var other:=0 if target.options[0] not in Kit.slots(s,true) else 1
			check(swap(true,other).ok and s.ally.hand==target.options[other],"P2 exchange")
			check(s.player.hand==target.options[index],"P1 hand retained")
		release(world)

func defeat(s,f:Dictionary,hand:String,at:Vector3)->void:
	f.kind=hand
	f.issued_kind=hand
	f.pos=at
	f.hp=0.
	s.kills+=1
	drops.tick(.01)
	drops.tick(1.2)

func ground()->void:
	var room:=enter(0)
	var s=room.sim
	s.collect_arms()
	Kit.restore(s,Kit.fresh())
	drops.setup(room)
	defeat(s,s.foes[0],"sentry",Vector3.ZERO)
	check(not drops.active() and drops.near().is_empty(),"first battle never drops")
	release(room)
	room=enter(1)
	s=room.sim
	var f:Dictionary=s.foes[0]
	defeat(s,f,"smg",Vector3(0,0,2))
	var gun:Dictionary=drops._items[0]
	check(gun.ammo==16,"unrecorded magazine half")
	s.player.pos=gun.pos+Vector3.BACK*.81
	s.player.yaw=PI
	check(drops.near().is_empty(),"out of facing")
	s.player.yaw=.0
	check(drops.near().get("hand","")=="smg","facing gun")
	s.equip("pistol")
	check(not swap().ok and Kit.slots(s)==["knife","pistol","rifle","sniper"],"fixed slot")
	s.equip("rifle")
	s.player.ammo=7
	s.player.reload_saved=.58
	check(not drops.hold(.44,false,true).done,"no early exchange")
	drops.hold(.0,false,false)
	check(not drops.hold(.02,false,true).done,"release resets timer")
	s.player.hit=.04
	check(not swap().ok,"interrupt on damage")
	s.player.hit=.0
	drops.hold(.3,false,true)
	s.player.pos+=Vector3.BACK*1.4
	check(not swap().ok,"out of range")
	s.player.pos-=Vector3.BACK*1.4
	check(swap().ok and s.player.hand=="smg" and s.player.ammo==16,"take smg")
	check(drops.near().is_empty() and drops._items[0].ammo==7,"old gun lock and rounds")
	drops.tick(.51)
	check(drops.near().is_empty(),"old gun still locked")
	drops.tick(.1)
	check(drops.near().get("hand","")=="rifle","old gun at site")
	var saved:=drops.snapshot()
	var data=JSON.parse_string(JSON.stringify(saved))
	drops.setup(room,data)
	drops.tick(.1)
	check(drops._items.size()==1 and drops._items[0].hand=="rifle","no duplicate on reload")
	check(swap().ok and s.player.ammo==7 and is_equal_approx(s.player.reload_saved,.58),"carry saved magazine")
	data.rows.append(data.rows[0])
	check(Drops.clean(data).is_empty(),"duplicate id rejected")
	check(Drops.clean({"site":[]}).is_empty() and Drops.clean(null).is_empty(),"reject malformed data")
	release(room)
	room=enter(1)
	s=room.sim
	defeat(s,s.foes[0],"sentry",Vector3(0,0,2))
	gun=drops._items[0]
	s.player.pos=gun.pos
	check(not swap().ok and drops._items.size()==1,"full magazine leaves drop")
	s.player.ammo=6
	check(swap().ok and s.player.ammo==18 and drops._items.is_empty(),"same gun partial refill")
	drops.setup(room,drops.snapshot())
	drops.tick(.2)
	check(drops._items.is_empty(),"spent refill not duplicated")
	for enemy in ["shield","chief","blade","warden","anchor"]:
		check(enemy not in Drops.ISSUED,"exclude "+enemy)
	release(room)

func priority()->void:
	for start in [0,1]:
		var room:=enter(14)
		var s=room.sim
		var f:Dictionary=s.foes[0]
		defeat(s,f,"shotgun",Vector3(0.,0.,2.))
		var gun:Dictionary=drops._items[f.ticket]
		s.player.pos=gun.pos+Vector3.BACK*.75
		s.ally.pos=gun.pos+Vector3.BACK*.75
		s.player.yaw=.0
		s.ally.yaw=.0
		if start==1:
			drops.hold(.07,true,true)
			drops.tick(.07)
		drops.hold(.0,false,true)
		drops.hold(.0,true,true)
		var p1:=drops.hold(.45,false,true)
		var p2:=drops.hold(.45,true,true)
		check(p1.ok==(start==0) and p2.ok==(start==1),"winner by first press")
		check([p1,p2][1-start].msg=="已被搭档拿走","runner up receipt")
		check(drops._items.size()==1 and drops._items[f.ticket].hand=="rifle","one replacement")
		release(room)

func landings()->void:
	for i in [6,7,8,10,11,13,16]:
		var world:=enter(i)
		var s=world.sim
		var f:Dictionary=s.foes[0]
		var pt:Vector3=Battle.Plan.PERCHES.get(i,Vector3(5.,0.,-1.))
		if i==16:pt=s.layout.stations[1][0]
		if i==13:
			f.subdued=true
			pt=Vector3(.0,.0,-3.6)
		defeat(s,f,"marksman",pt)
		var gun:Dictionary=drops._items.values()[0]
		check(gun.hand=="sniper" and s.space.clear(gun.pos) and not s.space._open(Vector2(gun.pos.x,gun.pos.z)),"dry, reachable "+str(i))
		if i==16:check(gun.pos.distance_to(pt)>=1.5,"clear of market lever")
		if i==13:
			f.death_age=1.
			s.player.pos=gun.pos
			check(s.haul.closest(s)<0 and drops.near().get("hand","")=="sniper","no drag conflict")
		release(world)

func interruption()->void:
	var world:=enter(2)
	var s=world.sim
	var data:=Kit.fresh("sniper","rifle")
	data.magazines.sniper=[4,.0,.78]
	Kit.restore(s,data)
	defeat(s,s.foes[0],"grenadier",Vector3(0.,0.,2.))
	var ground_gun:Dictionary=drops._items[0]
	check(ground_gun.hand=="rifle","grenadier issued rifle")
	s.player.pos=ground_gun.pos
	s.magazines.rifle[0]=3
	check(swap().ok and s.player.hand=="sniper" and s.magazines.rifle[0]==15,"other slot refill does not switch")
	defeat(s,s.foes[1],"shotgun",Vector3(0.,0.,2.))
	s.player.pos=drops._items[1].pos
	check(swap().ok and s.player.hand=="shotgun","swap uncycled weapon")
	drops.tick(3.)
	drops.setup(world,JSON.parse_string(JSON.stringify(drops.snapshot())))
	check(swap().ok and s.player.hand=="sniper","recover uncycled weapon")
	check(is_equal_approx(Kit.snapshot(s).magazines.sniper[2],.78),"bolt stays uncycled on the ground")
	var f:Dictionary=s.foes[2]
	f.gun_post=Vector3(0,0,2)
	defeat(s,f,"gunner",Vector3(5,0,-1))
	var side:Dictionary=drops._items[2]
	check(side.mounted and side.hand=="lmg" and side.pos.distance_to(f.gun_post)<3.,"free side cradle")
	s.player.pos=side.pos
	s.player.yaw=.0
	check(swap().ok and s.player.hand=="lmg","take LMG only")
	check(not drops._items[2].mounted and drops._items[2].hand=="sniper","return to ground only")
	release(world)

func _initialize()->void:
	racks()
	ground()
	priority()
	landings()
	interruption()
	print("drops18 checks=",checks," failed=",fails)
	quit(int(fails>0))
