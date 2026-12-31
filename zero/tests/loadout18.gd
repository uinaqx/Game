## godot --headless --path game --script ../tests/loadout18.gd
extends SceneTree

const Loadout=preload("res://combat/loadout.gd")
const Sim=preload("res://combat/engagement.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const Mission=preload("res://front/operation.gd")
const Routes=preload("res://front/routes.gd")
const Practice=preload("res://combat/range_sim.gd")
const Travel=preload("res://world/travel_weapon.gd")
const MAP:={"bounds":Rect2(-11.,-42.,22.,57.),"spawn":Vector3.ZERO,"blocks":[]}
const DT:=1./60.

class Lane extends Sim:
	func _spawn()->void:
		_join("sentry",Vector3.FORWARD*6.,0,-1)
		foes[0].hp=5000.
		foes[0].max_hp=5000.
		total=1
	func _enemy_tick(_dt:float)->void:pass

var checks:=0
var failures:=0

func expect(test:bool,label:String)->void:
	checks+=1
	if test:return
	failures+=1
	printerr("FAIL ",label)

func _initialize()->void:
	call_deferred("run")

func drive(sim,key:String="",ticks:=20)->void:
	if key!="":sim.press(key)
	for i in ticks:sim.tick(DT,Vector2.ZERO,Vector3.INF,{})

func gates()->void:
	var sim:=Lane.new()
	sim.setup(0,1,{},MAP)
	expect(not Loadout.restore(sim,Loadout.fresh()),"knife fight ignores stale data")
	expect(Loadout.snapshot(sim).is_empty(),"initial save locked")
	expect(not Loadout.exchange(sim,"shotgun").ok,"no looting before rack")
	for h in Arsenal.MAG_SIZE:
		drive(sim,h,2)
		expect(sim.player.hand=="knife","locked "+h)
	sim.collect_arms()
	var count:=0
	for first in Loadout.PRIMARY:
		for second in Loadout.PRIMARY:
			if first==second:continue
			count+=1
			var kit:=Loadout.fresh(first,second)
			var belt:=["knife","pistol",first,second]
			expect(Loadout.restore(sim,kit) and Loadout.slots(sim)==belt and sim.player.hand==first,"pair "+first+" "+second)
			expect(sim.magazines.size()==3 and sim.player.suppressed,"sidearm and primaries only")
			for key in Arsenal.MAG_SIZE:
				if key in belt:continue
				sim.equip(key)
				drive(sim,key,1)
				expect(sim.player.hand==first,"no out-of-slot equip "+key)
			for i in 4:
				drive(sim,"slot"+str(i+1))
				expect(sim.player.hand==belt[i],"direct "+str(i+1))
			drive(sim,"cycle")
			expect(sim.player.hand=="knife","forward cycle wraps")
			drive(sim,"reverse")
			expect(sim.player.hand==second,"reverse cycle wraps")
			drive(sim,"switch")
			expect(sim.player.hand=="pistol","wheel skips the knife")
			sim.press("wheel_next");drive(sim,"wheel_next")
			expect(sim.player.hand==second,"two wheel detents")
	expect(count==20,"all ordered pairs")
	sim.setup(6,1,{},MAP)
	expect(sim.loadout.is_empty(),"simulation reuse")
	var s:=Practice.new()
	s.setup(6,1,{},Practice.map())
	for key in Arsenal.MAG_SIZE:
		drive(s,key)
		expect(s.player.hand==key,"free practice "+key)
	drive(s,"knife")
	expect(s.player.hand!="knife","range firearms only")

func checkpoint()->void:
	var s:=Lane.new()
	s.setup(6,1,{},MAP)
	var start:=Loadout.fresh("smg","shotgun")
	Loadout.restore(s,start)
	drive(s,"attack",1)
	expect(s.player.ammo==31 and start.magazines.smg[0]==32,"snapshot isolated")
	drive(s,"reload",36)
	var saved:=Loadout.snapshot(s)
	expect(saved.magazines.smg[0]==31 and saved.magazines.smg[1]>.35,"mid-reload progress")
	var res:Dictionary=JSON.parse_string(JSON.stringify(saved))
	var walk:=Travel.new()
	walk.sim.setup(1,1,{},Travel.SPACE)
	Loadout.restore(walk.sim,res)
	expect(walk.sim.player.hand=="smg" and is_equal_approx(walk.sim.player.reload_saved,saved.magazines.smg[1]),"link hands and reload")
	drive(walk.sim,"",52)
	expect(walk.sim.player.ammo==32 and walk.sim.stats.reload==1,"link reload completes once")
	walk.press("slot4")
	drive(walk.sim)
	expect(walk.sim.player.hand=="shotgun","travel primary two")
	walk.press("lmg")
	drive(walk.sim)
	expect(walk.sim.player.hand=="shotgun","travel rejects third primary")
	drive(walk.sim,"knife")
	Loadout.restore(s,Loadout.snapshot(walk.sim))
	expect(s.player.hand=="knife" and s.player.gun=="shotgun","knife retains previous gun")
	walk.effect.free()
	drive(s,"pistol")
	drive(s,"attack",1)
	expect(s.last_shot.suppressed and s.player.ammo==11,"suppressed handgun")
	var again:=Loadout.snapshot(s)
	Loadout.restore(s,again)
	expect(s.player.ammo==11 and s.player.capacity==12,"same hand restore without free refill")
	for name in Arsenal.WEAPONS:
		var old:=Loadout.migrate({},name)
		expect(old.hand==name and old.slots[2]==(name if name in Loadout.PRIMARY else "rifle"),"v5 "+name)
	expect(Loadout.migrate({},"rifle",true).slots==["knife","pistol","rifle","smg"],"P2 default")
	var bad:=Loadout.migrate({"slots":["knife","pistol","smg","smg"],"hand":"lmg","magazines":{"rifle":[-5,INF,-1],"sniper":["?",9.,INF],"lmg":[85]}},"rifle")
	expect(bad.slots==["knife","pistol","rifle","sniper"] and bad.hand=="rifle","invalid pair")
	expect(bad.magazines.rifle==[0,.0,.0] and bad.magazines.sniper==[5,.0,.0] and not bad.magazines.has("lmg"),"magazine bounds")

func exchanges()->void:
	var s:=Lane.new()
	s.setup(6,1,{},MAP)
	Loadout.restore(s,Loadout.fresh())
	expect(not Loadout.refill(s),"no full refill")
	drive(s,"attack",1)
	var swap:=Loadout.exchange(s,"shotgun",3)
	expect(swap.ok and not swap.refill and swap.weapon=="rifle" and swap.ammo==23,"leave partial rifle")
	expect(s.player.hand=="shotgun" and s.player.ammo==3 and not s.magazines.has("rifle"),"taken shotgun")
	drive(s,"slot4")
	swap=Loadout.exchange(s,"shotgun",2)
	expect(swap.ok and swap.refill and s.player.hand=="sniper" and s.magazines.shotgun[0]==5,"top up other slot")
	drive(s,"slot3")
	expect(s.player.ammo==5,"stowed ammunition remains")
	swap=Loadout.exchange(s,"shotgun",90)
	expect(swap.ok and swap.refill and s.player.ammo==6,"clamp same model")
	expect(not Loadout.exchange(s,"shotgun",3).ok,"leave full duplicate on ground")
	for fixed in Loadout.FIXED:
		drive(s,fixed)
		for incoming in ["smg","pistol","knife","other"]:
			expect(not Loadout.exchange(s,incoming).ok,"locked "+fixed+" "+incoming)
	drive(s,"slot4")
	drive(s,"attack",1)
	swap=Loadout.exchange(s,"lmg",19)
	expect(swap.ok and swap.weapon=="sniper" and swap.ammo==4 and swap.cycle>.95,"save bolt reserve")
	expect(s.player.hand=="lmg" and s.player.ammo==19 and s.loadout[3]=="lmg" and s.loadout[2]=="shotgun","replace second only")
	drive(s,"attack",1)
	expect(s.player.ammo==18,"old bolt does not lock new gun")
	var take:=Loadout.exchange(s,swap.weapon,swap.ammo,false,swap.reload_saved,swap.cycle)
	expect(take.ok and take.weapon=="lmg" and take.ammo==18 and s.player.ammo==4,"pickup retains both ammo counts")
	drive(s,"attack",9)
	expect(s.player.ammo==4,"no instant shot on new bolt")
	drive(s,"",72)
	expect(Loadout.refill(s) and s.player.ammo==5 and not Loadout.refill(s),"rack replenish")
	drive(s,"attack",65)
	drive(s,"reload",41)
	swap=Loadout.exchange(s,"smg",9)
	expect(swap.ok and swap.reload_saved>.22 and s.player.ammo==9,"reload follows dropped gun")
	expect(Loadout.snapshot(s).magazines.keys().size()==3,"never a fourth firearm")

func pad(s,frame:Dictionary,ticks:=1)->void:
	s.partner.control(s,frame)
	for i in ticks:s.partner.tick(s,DT)

func partner()->void:
	var sim:=Mission.new()
	sim.setup(14,1,{},Routes.plan(14))
	sim.foes.clear()
	sim.ally.pos=Vector3.ZERO
	sim.player.pos=Vector3(3.,.0,.0)
	Loadout.restore(sim,Loadout.fresh("sniper","lmg"))
	Loadout.restore(sim,Loadout.fresh("smg","shotgun"),true)
	var snapshot:=Loadout.snapshot(sim)
	sim.partner.take_control(sim,true)
	expect(sim.ally.hand=="smg" and sim.ally.ammo==32,"P2 adopts custom slot")
	pad(sim,{"attack":true})
	expect(sim.ally.ammo==31 and sim.stats.partner_shots==1,"P2 firearm")
	pad(sim,{"cycle":true},17)
	expect(sim.ally.hand=="shotgun" and sim.ally.ammo==6,"P2 second primary")
	var swap:=Loadout.exchange(sim,"sniper",2,true)
	expect(swap.ok and swap.weapon=="shotgun" and sim.ally.ammo==2,"P2 drop")
	sim.partner.take_control(sim,false)
	expect(sim.ally.hand=="sniper" and sim.ally.ammo==2,"no rifle on disconnect")
	sim.partner.take_control(sim,true)
	expect(sim.ally.hand=="sniper" and sim.ally.ammo==2,"pad rejoin")
	pad(sim,{"cycle":true},17)
	expect(sim.ally.hand=="knife" and not Loadout.exchange(sim,"lmg",20,true).ok,"P2 permanent knife")
	sim.ally.pos=Vector3.ZERO
	sim._join("sentry",Vector3.FORWARD*1.7,0,-1)
	var target:Dictionary=sim.foes[0]
	target.armor=.0
	# Keep a live threat for the AI to draw against after both P2 hits.
	target.hp=300.;target.max_hp=300.
	var hp:float=target.hp
	pad(sim,{"attack":true},14)
	expect(sim.ally.action=="slash" and is_equal_approx(hp-target.hp,56.) and sim.stats.partner_shots==1,"P2 blade hits once")
	pad(sim,{"cycle":true},17)
	pad(sim,{"attack":true})
	expect(sim.ally.hand=="pistol" and sim.ally.last_shot.suppressed and sim.ally.ammo==11,"P2 suppressed")
	var saved:=Loadout.snapshot(sim,true)
	var result:Dictionary=JSON.parse_string(JSON.stringify(saved))
	Loadout.restore(sim,result,true)
	expect(sim.ally.ammo==11 and sim.ally.magazines.smg[0]==31 and sim.ally.magazines.sniper[0]==2,"P2 independent ammo")
	pad(sim,{"previous":true},17)
	expect(sim.ally.hand=="knife","P2 backward wrap")
	sim.partner.take_control(sim,false)
	for i in 15:sim.partner.tick(sim,DT)
	expect(sim.ally.hand=="pistol" and not sim.ally.magazines.has("rifle"),"AI resumes with legal gun")
	expect(Loadout.snapshot(sim)==snapshot,"P1 unaffected by handoffs")

func run()->void:
	gates()
	checkpoint()
	exchanges()
	partner()
	print("Loadout 1.8 checks=",checks," failures=",failures)
	quit(1 if failures else 0)
