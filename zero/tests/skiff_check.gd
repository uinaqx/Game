## Run headless after importing Godot resources.
extends SceneTree
const Boat=preload("res://crossing/skiff.gd")
var failures:=0
var checks:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,text:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<11:push_error(text)
func launch(stage:int=0,level:int=1)->Boat:
	var b:=Boat.new()
	b.difficulty=level
	b.setup(null,0,stage)
	b.tick(.0)
	check(b.stage==stage and not b.failed and not b.done,"checkpoint")
	return b
func elapse(b:Boat,n:int)->void:
	for i in n:b.tick(1./60.)
func aim(b:Boat,i:int)->void:
	var c:=b.cannon
	c._view(b)
	var axis:Vector3=c.camera_origin.direction_to(c.units[i].aim)
	c.bearing=wrapf(atan2(-axis.x,-axis.z)-(c.yaw-c.bearing),-PI,PI)
	c.elevation=asin(axis.y)
	c._view(b)
func steering()->void:
	var b:=launch()
	elapse(b,300)
	check(b.stage==0 and b.speed>9. and b.course<56.,"calm run")
	elapse(b,138)
	check(b.stage==1 and b.course>287. and b.fade>.0,"transit")
	b.free()
	b=launch(1)
	b.control(Vector2.RIGHT,Vector2.ZERO,false,false)
	elapse(b,1)
	var tap:=b.x
	elapse(b,25)
	var held:=b.x
	b.control(Vector2.ZERO,Vector2.ZERO,false,false)
	elapse(b,28)
	check(tap>0. and tap<.03 and held>2.2,"one tap must not jump a lane")
	check(b.x>held and is_zero_approx(b.velocity),"release settles rudder")
	elapse(b,230)
	check(b.next==0 and b.mistakes==1 and b.hp<b.max_hp and is_zero_approx(b.speed),"blocked by real fender")
	b.control(Vector2.LEFT,Vector2.ZERO,false,false)
	elapse(b,57)
	b.control(Vector2.ZERO,Vector2.ZERO,false,false)
	elapse(b,130)
	check(b.next>0 and b.course>b.GAPS[0][0]+4.,"continuous recovery")
	b.free()
func fire()->void:
	var b:=launch(3)
	var c:=b.cannon
	check(b.gunning() and not c.rocket,"start on deck gun")
	b.input("swap")
	aim(b,0)
	check(c._trace().id==0,"direct LOS to front shore contact")
	b.input("attack")
	b.tick(.01)
	check(c.fired_rockets==1 and c.shells.size()==1 and b.score==0,"delayed projectile")
	elapse(b,30)
	check(b.score==2 and c.units[0].hp==0. and c.units[1].hp==0.,"splash second shore contact")
	b.input("attack")
	b.tick(.016)
	check(c.fired_rockets==1 and c.cd>2.,"cooldown")
	b.input("swap")
	aim(b,2)
	b.input("attack")
	b.tick(.01)
	check(c.shots==2 and c.units[2].hp<145. and c.cd>2.,"machine gun bypasses rocket cool down")
	elapse(b,150)
	check(c.cd<=.0,"cooldown re-arms in other mode")
	b.input("swap")
	aim(b,3)
	check(c._trace().id==3,"tank line of sight")
	b.input("attack")
	elapse(b,34)
	check(c.units[3].hp<=.0,"single direct rocket downs tank")
	var prev:=c.aim
	b.control(Vector2.DOWN,Vector2(65.,-30.),false,true)
	elapse(b,15)
	check(c.aim.distance_to(prev)>.065 and b.zoom>.88 and b.speed>9.,"aim and cruise independently")
	b.free()
func voyage(level:int,hz:int,start:int=0)->void:
	var b:=launch(start,level)
	var order:=[]
	for frame in range(hz*102):
		if b.done or b.failed:break
		if not b.stage in order:order.append(b.stage)
		b.control(Vector2.ZERO,Vector2.ZERO,false,false,true)
		b.tick(1./hz)
		check(b.cannon.aim.is_finite() and is_finite(b.x) and b.hp<=b.max_hp,"boat finite")
	check(b.done and not b.failed and b.course==Boat.END and b.mistakes==0,"full voyage difficulty %d at %d fps"%( [level,hz]))
	check(order==range(start,5),"each segment once")
	check(b.score>=8 and b.cannon.fired_rockets>3 and b.cannon.shots>b.cannon.fired_rockets,"both guns can hit")
	check(b.taught.has("deck") and (start>=3 or b.taught.has("helm")),"only relevant tutorials")
	print("boat ",[level,hz,start]," duration ",snappedf(b.clock,.01)," hp ",b.hp," kills ",b.score," rockets ",b.cannon.fired_rockets)
	b.free()
func run()->void:
	steering()
	fire()
	for i in 3:
		var b:=launch(3,i)
		elapse(b,50*60)
		print("idle at ",i," s=",b.course, " hp=",b.hp)
		if i>0:check(b.failed,"requires player to fight")
		b.free()
		for hz in [15,30,60]:voyage(i,hz)
	for i in range(1,5):voyage(1,45,i)
	print("Boat ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
