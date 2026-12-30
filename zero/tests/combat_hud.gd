## Run headless to check safe areas and live firearm feedback.
## Append -- full for a mixed-input sweep through all twelve encounters.
## For screenshots use --resolution 1280x720 --script ../tests/combat_hud.gd
## -- <output directory> <0|1|2> [touch|pad] [large] [reduced] [warn]
extends SceneTree
const Sight=preload("res://ui/sights.gd")
const Ballistics=preload("res://combat/sim_ballistics.gd")
const Targets=preload("res://combat/sim_targets.gd")
const Pilot=preload("pilot.gd")
const DT:=1./60.

class Insets extends RefCounted:
	var left:=.0
	var right:=.0
	var top:=.04
	var bottom:=.05

class MeterProbe extends "res://ui/combat_meters.gd":
	func paint(ui:Hud,uid:int,r:Rect2,tint:Color)->void:
		ui.readouts.append(uid)
		super.paint(ui,uid,r,tint)

class FlashProbe extends Sight:
	func flash(ui:Hud,at:Vector2,red:bool,remaining:float,size:float)->void:
		ui.flashes.append(("edge " if size<20. else "")+("red" if red else "gold"))
		super.flash(ui,at,red,remaining,size)

class Monitor extends "res://ui/screen.gd":
	var words:=[]
	var flashes:=[]
	var readouts:=[]
	var issues:=[]
	var dots:Array[Vector2]=[]
	func _draw()->void:
		dots.clear()
		flashes.clear()
		readouts.clear()
		words.clear()
		issues.clear()
		super._draw()
	func dot(x:float,y:float,r:float,c:Color)->void:
		super.dot(x,y,r,c)
		if r<3. and c==Sights.IVORY:dots.append(origin+Vector2(x,y)*ui_scale)
	func audit(value:String,x:float,y:float,px:int,side:int,limit:float,font:Font)->void:
		var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if limit>0. and width>limit+.2:
			px=maxi(9,floori(px*limit/width))
			width=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var r:=Rect2(x-width*(.5+.5*side),y-px*.42,width,px*.84)
		if not Rect2(0.,0.,w,h).grow(1.).encloses(r):issues.append(["bounds",value,r])
		for word in words:
			var overlap:=r.intersection(word[1])
			if overlap.get_area()>.09*minf(r.get_area(),word[1].get_area()):
				issues.append(["overlap",value,word[0],r,word[1]])
		words.append([value,r])
	func txt(s:String,x:float,y:float,px:int=20,c:Color=PAPER,side:int=-1,limit:float=0.,outline:int=0,display:bool=false)->void:
		super.txt(s,x,y,px,c,side,limit,outline,display)
		audit(s,x,y,px,side,limit,Serif if display else Sans)
	func mono(s:String,x:float,y:float,px:=15,c:Color=WHITE,side:=-1,bound:=0.)->void:
		super.mono(s,x,y,px,c,side,bound)
		audit(s,x,y,px,side,bound,Mono)
	func label(s:String)->bool:
		for row in words:
			if row[0]==s:return true
		return false

var g
var view:Viewport
var output:=""
var checks:=0
var failed:=0
var frames:=0

func _initialize()->void:_run.call_deferred()
func check(ok:bool,note:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<=22:printerr("FAILED ",view.get_visible_rect().size," ",note)

func _geometry()->void:
	var ads:=Sight.gap(720.,43.,Ballistics.cone("rifle",true,0.,0.),1.)
	var hip:=Sight.gap(720.,57.,Ballistics.cone("rifle",false,0.,0.),0.)
	var moving:=Sight.gap(720.,57.,Ballistics.cone("rifle",false,5.,0.),0.)
	var burst:=Sight.gap(720.,57.,Ballistics.cone("rifle",false,5.,.9),0.)
	check(ads>0. and ads<hip and hip<moving and moving<burst,"movement and burst increase dispersion")
	check(Sight.gap(720.,43.,.012,1.)>Sight.gap(720.,57.,.012,1.),"lens magnifies the same ballistic cone")
	check(Sight.bearing(Basis.IDENTITY,Vector3.FORWARD)==Vector2.UP,"front bearing")
	check(Sight.bearing(Basis.IDENTITY,Vector3.BACK)==Vector2.DOWN,"rear bearing")
	var turned:=Basis(Vector3.UP,.85)*Basis(Vector3.RIGHT,-.23)
	check(Sight.bearing(turned,turned.x).is_equal_approx(Vector2.RIGHT),"bearing tracks camera yaw")
	check(Sight.bearing(turned,Vector3.ZERO).is_zero_approx(),"coincident source")
	for capacity in [9,12,20,24]:
		var p:={"capacity":capacity,"ammo":ceili(capacity*.2)}
		check(Sight.low_ammo(p),"low magazine "+str(capacity))
		p.ammo+=1
		check(not Sight.low_ammo(p),"healthy magazine "+str(capacity))

func _frame(label:String)->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	var ui:Monitor=g.hud
	frames+=1
	for issue in ui.issues:check(false,label+" "+str(issue))
	var bounds:=Rect2(0.,0.,ui.w,ui.h)
	var ids:=[]
	for zone in ui.zones:
		var id:String=zone[0]
		var r:Rect2=zone[1]
		check(bounds.encloses(r),label+" button bounds "+id)
		check(minf(r.size.x,r.size.y)>=33.,label+" button size "+id)
		check(ui.hit(r.get_center())==id,label+" masked "+id)
		ids.append(id)
	var touch:bool=ui.mobile and not ui.pad
	var gun:bool=g.fight.sim.player.hand!="knife"
	check(ids.has("pause"),label+" missing pause")
	var quiet:bool=g.fight.infiltrating and (not g.fight.sim.alert or g.fight.sim._searching)
	for id in ["attack","guard","dodge"]:
		check(ids.has(id)==touch,label+" visibility "+id)
	for id in ["heavy","special","ultimate","target"]:
		check(ids.has(id)==(touch and not quiet),label+" visibility "+id)
	for id in ["crouch","distract"]:
		check(ids.has(id)==(touch and quiet),label+" visibility "+id)
	check(ids.has("switch")==bool(g.fight.sim.player.gun!=""),label+" visibility switch")
	for id in ["reload","shoulder","aim"]:
		check(ids.has(id)==(gun and touch),label+" visibility "+id)
	check(not ids.has("heal") and not ids.has("gear"),label+" no obsolete actions")
	var ray:Vector2=g.fight.reticle_px()
	if ray.is_finite():
		var round_trip:=ui.origin+ui.ui_scale*ui.to_local_ui(ray)
		check(ray.distance_to(round_trip)<.002,label+" sight projection")
	if gun and ray.is_finite() and view.get_visible_rect().has_point(ray):
		var sim=g.fight.sim
		var center_dot:bool=sim.player.reload>0. or (sim.player.ammo>0 and not sim.aim_blocked and sim.aim_zone not in ["head","shield"])
		if center_dot:
			check(ui.dots.size()==1 and ui.dots[0].distance_to(ray)<.002,label+" drawn sight on the physical ray")
	elif not gun:check(ui.dots.is_empty(),label+" no firearm sight on blade")
	if output!="":
		await RenderingServer.frame_post_draw
		var image:=view.get_texture().get_image()
		check(image.save_png(output+"/"+label+".png")==OK,label+" capture")

func _views()->void:
	var sim=g.fight.sim
	var p:Dictionary=sim.player
	sim.chain=11
	sim.perfects=4
	p.focus=100.
	p.hp=28.
	p.ammo=2
	var insets:=Insets.new()
	g.shelf.host=insets
	for size in [Vector2i(320,568),Vector2i(390,844),Vector2i(500,500),Vector2i(768,1024),Vector2i(640,360),Vector2i(844,390),Vector2i(1040,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(3440,1440)]:
		view.size=size
		insets.left=.073 if size.aspect()>1.4 else .0
		insets.right=.021 if size.aspect()>1.4 else .0
		for device in ["touch","keys","pad"]:
			g.controls.touch=device=="touch"
			g.controls.pad=device=="pad"
			g.shelf.prefs.reduced=device!="keys"
			g.shelf.prefs.large=true
			g.age=3.
			g.guide_timer=1.
			p.hand="rifle"
			await _frame(device+" brief")
			g.guide_timer=0.
			p.reload=.54
			p.reload_full=1.08
			await _frame(device+" reload")
			p.reload=0.
			p.hand="knife"
			await _frame(device+" knife")
	g.shelf.host=null

func _live()->void:
	g.age=14.
	g.guide_timer=0.
	var stage=g.fight
	var sim=stage.sim
	var p:Dictionary=sim.player
	var cam:Camera3D=g.cam
	await _frame("ready")
	for i in 21:stage.drive(DT,Vector2.UP,Vector2.ZERO,{"aim":true},Vector2.INF)
	var f:Dictionary=sim.foes[sim.target]
	var pose:=Targets.new()
	# Feed the physical ray directly to the fixed-step simulation. This
	# reproduces the shot regardless of the selected UI device or aspect.
	for i in 32:
		pose.clear()
		var joints:=pose.pose(f).joints
		var head:=joints[2].lerp(joints[3],.5)
		sim.set_aim_ray(cam.global_position,(head-cam.global_position).normalized())
		sim.tick(DT,Vector2.ZERO,Vector3.INF,{"aim":true,"attack":true})
		stage.visual(DT)
		if i==1:
			await _frame("weak")
			check(sim.last_shot.zone=="head" and not g.hud.label("弱点"),"head impact without score text")
		if f.hp<=0.:break
	await _frame("down")
	check(sim.last_shot.killed and sim.last_shot.zone=="head" and not g.hud.label("弱点击倒"),"headshot takedown without score text")
	sim.set_aim_ray()
	sim.press("reload")
	# Let the old magazine leave the receiver before interrupting.
	for i in 42:
		stage.drive(DT,Vector2.ZERO,Vector2.ZERO,{},Vector2.INF)
		if Sight.reload_fraction(p)>.28:break
	await _frame("reload")
	check(p.reload>0. and Sight.reload_fraction(p)>.26,"partial reload")
	check(g.hud.label("装填"),"reload prompt")
	sim.press("guard")
	stage.drive(DT,Vector2.ZERO,Vector2.ZERO,{"guard":true},Vector2.INF)
	check(p.reload==0. and p.reload_saved>0.,"reload interrupted")
	await _frame("guard")
	var saved:float=p.reload_saved
	for i in 38:stage.drive(DT,Vector2.ZERO,Vector2.ZERO,{},Vector2.INF)
	check(Sight.reload_fraction(p)>saved,"reload automatically resumed")
	check(sim.shot_age>.61,"report age")
	p.ammo=1
	sim.incoming(sim.foes[1],9.,true)
	await _frame("incoming")
	check(not g.hud.label("弱点击倒"),"expired takedown hidden")
	check(sim.damage_from.is_finite() and sim.damage_age<.78,"attack direction")
	check(g.hud.label("换弹" if g.controls.touch else "A  换弹" if g.controls.pad else "R  换弹"),"low magazine advice")

func _plate()->void:
	g.enter(g.lookup["f08"])
	g.age=14.
	g.guide_timer=0.
	var stage=g.fight
	var sim=stage.sim
	var p:Dictionary=sim.player
	var shield:Dictionary=sim.foes[0]
	check(shield.kind=="shield","front plate encounter")
	# Exercise the last round breaking the last sliver of a physical plate.
	shield.armor=3.
	p.ammo=1
	var target:=Targets.new().pose(shield).hand*Vector3(0.,0.,-.08)
	var camera:Camera3D=g.cam
	sim.set_aim_ray(camera.global_position,target-camera.global_position)
	sim.tick(DT,Vector2.ZERO,Vector3.INF,{"aim":true,"attack":true})
	stage.visual(DT)
	await _frame("plate")
	check(sim.last_shot.get("broken",false),"armour broken")
	check(g.hud._sights.recent_break(sim.elapsed) and not g.hud.label("破甲"),"plate break tracked without score text")
	check(g.hud.label("空仓"),"empty magazine cue")
	for i in 18:stage.drive(DT,Vector2.ZERO,Vector2.ZERO,{},Vector2.INF)
	check(p.reload>0.,"automatic reload")

func _buffered()->void:
	g.enter(g.lookup["f06"])
	var sim=g.fight.sim
	await _frame("burst start")
	# No redraw between rounds. The second one goes into the sky.
	var f:Dictionary=sim.foes[0]
	f.hp=1.
	var joints:=Targets.new().pose(f).joints
	var head:=joints[2].lerp(joints[3],.5)
	var eye:Vector3=g.cam.global_position
	sim.set_aim_ray(eye,head-eye)
	var trigger:={"aim":true,"attack":true}
	sim.tick(DT,Vector2.ZERO,Vector3.INF,trigger)
	check(sim.last_shot.killed and sim.last_shot.zone=="head","first round hits")
	sim.set_aim_ray(eye,Vector3.UP)
	sim.tick(.2,Vector2.ZERO,Vector3.INF,trigger)
	check(sim.last_shot.target<0 and sim.stats.shot==2,"follow-up misses")
	await _frame("burst end")
	check(g.hud._sights._notice=="弱点击倒" and not g.hud.label("弱点击倒"),"kill retained across shots without score text")

## A slower pass over all twelve encounters catches moving boss labels and
## warning icons as the active device, aspect and insets keep changing.
func _sweep()->void:
	var insets:=Insets.new()
	var sizes:=[Vector2i(1280,720),Vector2i(390,844),Vector2i(844,390),Vector2i(560,560),Vector2i(1024,768)]
	for n in 12:
		var pilot:=Pilot.new()
		if n==4 or n==5:pilot.style=Pilot.Style.GUN
		g.enter(g.lookup["f%02d"%n])
		var stage=g.fight
		var sim=stage.sim
		var sample:=0
		for i in 1600:
			pilot.step(sim,1./30.)
			if i%14!=0 and not sim.won and not sim.lost:continue
			g.age=sim.elapsed
			g.guide_timer=maxf(0.,5.8-g.age)
			var device:=sample%sizes.size()
			var size:Vector2i=sizes[device]
			insets.left=.072 if size.aspect()>1.4 else .0
			insets.right=.031 if size.aspect()>1.4 else .0
			g.shelf.host=insets
			view.size=size
			g.controls.touch=device in [1,2,3]
			g.controls.pad=device==4
			stage.visual(14./30.)
			g.hud.queue_redraw()
			await process_frame
			await process_frame
			g.shelf.host=null
			sample+=1
			frames+=1
			for item in g.hud.issues:check(false,"level %s "%n+str(item))
			for zone in g.hud.zones:check(g.hud.hit(zone[1].get_center())==zone[0],"masked "+zone[0])
			if sim.won or sim.lost:break

func _life()->void:
	var meters:=preload("res://ui/combat_meters.gd").new()
	var actor:={"uid":1,"hp":100.,"max_hp":100.}
	var other:={"uid":2,"hp":60.,"max_hp":100.}
	var sim:={"player":{"uid":0,"hp":130.,"max_hp":130.},"foes":[actor,other],"elapsed":.0}
	meters.update(sim)
	var bar=meters._bars[1]
	check(bar.life==1. and bar.trail==1. and not meters.draining(2),"first sample has no false losses")
	actor.hp=71.
	sim.player.hp=65.
	meters.update(sim)
	check(bar.life==.71 and is_equal_approx(bar.trail,1.),"live HP falls immediately")
	check(meters._bars[0].life==.5 and meters._bars[0].trail==1.,"player uses same afterimage")
	sim.elapsed=.16
	meters.update(sim)
	check(is_equal_approx(bar.trail,1.),"hold segment")
	sim.elapsed=.35
	meters.update(sim)
	var tail:float=bar.trail
	check(tail<1. and tail>.71,"drain between readings")
	actor.hp=43.
	other.hp=39.
	meters.update(sim)
	check(bar.life==.43 and is_equal_approx(bar.trail,tail),"second hit preserves old edge")
	check(is_equal_approx(meters._bars[2].trail,.6),"separate records for simultaneous hits")
	for i in 55:
		sim.elapsed+=DT
		meters.update(sim)
		check(bar.trail<=tail+.00001 and bar.trail>=bar.life,"monotonic trail")
		tail=bar.trail
	check(bar.trail==bar.life and not meters.draining(1),"trail expires")
	actor.hp=20.
	meters.update(sim)
	actor.hp=100.
	meters.update(sim)
	check(not meters.draining(1) and bar.trail==1.,"healing clears trail")
	actor.hp=.0
	meters.update(sim)
	check(not meters._bars.has(1),"defeated enemy discarded")
	actor.hp=38.
	meters.update(sim)
	check(not meters.draining(1),"reused slot has no trail")
	sim.player=sim.player.duplicate()
	actor.hp=20.
	meters.update(sim)
	check(not meters.draining(1) and meters._bars[1].life==.2,"same clock fresh session")
	actor.hp=10.
	sim.elapsed=.0
	meters.update(sim)
	check(not meters.draining(1),"rewind resets all meters")

## Use the actual rigs, physical gallery and AI attack timers. Stage the
## encounter deterministically so reduced-flash captures are comparable.
func _warnings()->void:
	g.enter(g.lookup["f00"])
	g.age=10.
	g.guide_timer=.0
	var sim=g.fight.sim
	var foe:Dictionary=sim.foes[1]
	var shooter:Dictionary=sim.foes[0]
	sim.player.hand="knife"
	sim.player.pos=Vector3(.0,.0,3.)
	foe.pos=Vector3(.52,.0,1.25)
	shooter.pos=Vector3(-1.72,.0,-4.)
	sim.target=1
	g.fight._redraw(.0,true)
	await _frame("before")
	check(sim.Tactics._telegraph(sim,foe,"slash",1.9),"melee windup")
	sim.Tactics._watch(sim,foe,foe.warning_left-.17)
	foe.hp*=.63
	sim.player.hp*=.71
	g.fight.visual(DT)
	await _frame("slash")
	var ui:Monitor=g.hud
	check(ui.flashes==["gold"],"gold melee cross")
	check(ui._meters.draining(foe.uid) and ui._meters.draining(0),"damage without a gun report")
	foe.warning=""
	sim.elapsed+=.34
	sim.target=0
	shooter.kind="marksman"
	check(sim.Tactics._telegraph(sim,shooter,"shot",7.),"ranged windup")
	sim.Tactics._watch(sim,shooter,shooter.warning_left-.17)
	g.fight.visual(DT)
	await _frame("sniper")
	check(ui.flashes==["red"],"red ranged cross")
	check(ui._meters.draining(foe.uid) and not ui._meters.draining(shooter.uid),"focus change does not transfer loss")
	g.cam.look_at(g.cam.global_position+Vector3.BACK)
	await _frame("behind")
	check(ui.flashes==["edge red"],"offscreen direction with compact cross")
	shooter.warning=""
	shooter.kind="grenadier"
	foe.pos=Vector3(3.,.0,-1.7)
	sim.elapsed+=1.
	if sim.Tactics._telegraph(sim,shooter,"grenade",7.):
		sim.Tactics.Special.launch(sim,shooter,shooter.release-.21)
		g.fight._redraw(.0,true)
		await _frame("grenade")
		check(ui.flashes==["red"],"grenade release cross")
		check(ui._sights._attack_side.get(shooter.uid,Vector2i.ZERO).y==1,"new wind-up changes to throwing arm")
		sim.Tactics.Special.launch(sim,shooter,.22)
		shooter.hp=.0
		shooter.warning=""
		sim.Tactics.Special.flight(sim,shooter,.54)
		g.fight.visual(DT)
		await _frame("fuse")
		check(ui.flashes==["edge red"],"fuse still visible after owner falls")
		sim.player.pos.x+=4.
		await _frame("clear")
		check(ui.flashes.is_empty(),"no fuse outside affected area")
	else:check(false,"grenade trajectory")
	g.enter(g.lookup["f10"])
	g.age=12.
	g.guide_timer=.0
	sim=g.fight.sim
	var boss:Dictionary=sim.foes[sim.boss]
	boss.pos=Vector3(10.87,.0,-16.)
	sim.player.pos=Vector3(10.87,.0,-12.)
	boss.yaw=PI
	g.fight.visual(DT)
	var wall:=Vector3(5.68,1.52,-16.)
	var lane:=Vector3(10.28,1.68,-10.2)
	var head:Vector3=boss.pos+Vector3.UP*1.55
	g.cam.look_at_from_position(wall,head)
	await _frame("quiet-wall")
	check(not ui._seen(sim,Sight.face_point(g.fight,boss)),"physical wall blocks camera ray")
	for row in ui.words:check(not row[0].begins_with("重甲兵"),"moving objective hidden")
	sim.alert=true
	sim._searching=false
	sim.target=sim.boss
	await _frame("wall")
	check(not ui.label(boss.label) and not ui.readouts.has(boss.uid),"boss name and HP occluded")
	boss.hp*=.48
	sim.elapsed+=.1
	await _frame("wall-hit")
	check(ui._meters.draining(boss.uid) and not ui.label(boss.label),"damage behind wall has no label")
	g.cam.look_at_from_position(lane,head)
	await _frame("exposed")
	check(ui.label(boss.label) and ui.readouts.has(boss.uid) and ui._meters.draining(boss.uid),"emerging boss reveals current trail")
	g.cam.look_at_from_position(wall,head)
	sim.elapsed+=1.
	await _frame("wall-return")
	check(not ui.label(boss.label),"hide immediately on returning behind cover")
	g.cam.look_at_from_position(lane,head)
	await _frame("expired")
	check(ui.label(boss.label) and not ui._meters.draining(boss.uid),"hidden trail does not restart")
	boss.hp=.0
	await _frame("defeated")
	check(not ui.label(boss.label) and not ui.readouts.has(boss.uid),"defeated boss name clears")
	var guard:Dictionary=sim.foes[0]
	guard.pos=boss.pos
	boss.pos+=Vector3.FORWARD*5.
	guard.hp*=.71
	sim.target=0
	sim.manual_aim=false
	g.fight.visual(DT)
	g.cam.look_at_from_position(wall,head)
	await _frame("guard-wall")
	check(not ui.readouts.has(guard.uid),"damaged guard occluded")
	g.cam.look_at_from_position(lane,head)
	await _frame("guard-lane")
	check(ui.readouts.has(guard.uid),"damaged guard in view")

func _run()->void:
	var args:=Array(OS.get_cmdline_user_args())
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		output=args[0]
		DirAccess.make_dir_recursive_absolute(output)
	if output=="":
		view=SubViewport.new()
		view.size=Vector2i(1280,720)
		view.disable_3d=true
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
	else:view=root
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	view.add_child(g)
	g.set_process(false)
	var parent:Node=g.hud.get_parent()
	g.hud.free()
	g.hud=Monitor.new()
	g.hud._sights=FlashProbe.new()
	g.hud._meters=MeterProbe.new()
	g.hud.g=g
	parent.add_child(g.hud)
	g.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.controls.touch=args.has("touch")
	g.controls.pad=args.has("pad")
	g.shelf.prefs.quality=int(args[1]) if args.size()>1 else 0
	g.shelf.prefs.large=args.has("large")
	g.shelf.prefs.reduced=args.has("reduced")
	g.apply()
	_geometry()
	_life()
	if output=="" or args.has("warn"):
		await _warnings()
		check(frames>=16,"all warning tests ran")
	if not args.has("warn"):
		g.enter(g.lookup["f06"])
		await _live()
		await _plate()
		if output=="":
			await _views()
			await _buffered()
			if args.has("full"):await _sweep()
	g.purge()
	g.free()
	if view!=root:view.free()
	print("Combat HUD ",checks," checks, ",frames," frames, ",failed," failures")
	quit(1 if failed else 0)
