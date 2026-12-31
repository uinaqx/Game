## Run with godot --headless --path game --script ../tests/cover18.gd
## Fixed-step Z cover. A stationary range dummy cannot push the operator or
## interrupt the latch. The real bullet sweep, rendered rig and sounds are used.
extends SceneTree
const Sim=preload("res://combat/engagement.gd")
const Kit=preload("res://combat/loadout.gd")
const Cast=preload("res://cast/operator.gd")
const FieldAudio=preload("res://combat/soundscape.gd")
const STEP:=1./60.
const ADS:={"aim":true}
const HOLD:={"aim":true,"attack":true}
const HORIZONTAL:=Rect2(-3.,-1.,6.,1.)
class Lane extends Sim:
	func _spawn()->void:
		_join("sentry",Vector3(-7.,.0,-13.),0,-1)
		foes[0].hp=5000.
		foes[0].max_hp=5000.
		total=1
	func _enemy_tick(_dt:float)->void:pass
var errors:=0
var checks:=0
var cues:Array=[]
var mixer:FieldAudio
var rig:Cast
var current:Lane

func _initialize()->void:
	run.call_deferred()
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		if errors<15:printerr("FAIL ",msg)
		errors+=1

func make(hand:String,low:bool=false,x:float=2.69,depth:=1.08)->Lane:
	var s:=Lane.new()
	var survey:={"bounds":Rect2(-16.,-38.,32.,46.),"spawn":Vector3(x,.0,.60),
		"blocks":[{"rect":HORIZONTAL,"h":depth if low else 2.94,"type":"wall"}]}
	s.setup(6,1,{},survey)
	Kit.restore(s,Kit.fresh(hand,"rifle" if hand!="rifle" else "sniper",hand))
	s.player.mount=-1. if x<.0 else 1.
	var eye:=Vector3(x if low else signf(x)*3.62,1.53,1.82)
	s.set_aim_ray(eye,Vector3.FORWARD)
	s.brace()
	cues.clear()
	current=s
	mixer=FieldAudio.new();mixer._listener=s.player
	mixer._send=_cue
	s.cue.connect(mixer._cue)
	s.bolt_resume.connect(mixer._resume_bolt)
	s.shot.connect(mixer._report)
	s.fx.connect(mixer._fx)
	rig.setup("hero",0)
	frames(s,17)
	check(s.wall.active() and s.player.in_cover,"attached "+hand)
	return s

func _cue(key:String,_gain:float,_speed:float)->void:
	if key in ["pump","boltup","boltlock"]:
		cues.append(key)
		check(current.player.in_cover and current.wall.peek<=.001,"cycle heard outside cover "+key)

func frames(s:Lane,n:int,held:Dictionary={},input:=Vector2.ZERO)->void:
	for i in n:
		s.tick(STEP,input,Vector3.INF,held)
		mixer.tick(STEP,s.aiming)
		var p:=s.player
		rig.weapon(p.hand)
		rig.position=p.pos;rig.rotation.y=p.yaw
		rig.cover_depth=p.cover_weight;rig.corner_weight=p.lean
		rig.shoulder(p.mount)
		rig.brace_normal=s.wall.normal.rotated(Vector3.UP,-p.yaw) if p.braced else Vector3.ZERO
		rig.brace_fold=not p.exposed
		rig.magazine(p.ammo==0,p.reload_saved)
		rig.locomotion(p.stride,p.walk)
		rig.blend_step(STEP)
		rig.pose(p.action,p.phase,p.amount,p.pitch)

func directions()->void:
	for low in [true,false]:
		var s:=make("sniper",low,-.63)
		for i in 20:
			var sign_x:float=1. if i%2==0 else -1.
			var prev:float=s.player.pos.x
			frames(s,1,{},Vector2.RIGHT*sign_x)
			check(s.wall.facing==sign_x and (s.player.pos.x-prev)*sign_x>0.,"first reversal tick")
			for j in 5:
				frames(s,1,{},Vector2.RIGHT*sign_x)
				check(rig.point("muzzle").z>0.,"barrel during turn "+str(rig.point("muzzle")))
			check(s.forward(s.player).x*sign_x>.999,"facing within 100 ms")
			frames(s,2,{},Vector2.LEFT*.108*sign_x)
			check(s.wall.facing==sign_x,"stick hysteresis")
		check(s.player.mount==-1.,"preserve shoulder")

func manual(hand:String,x:float,low:bool)->void:
	var s:=make(hand,low,x)
	var base:Vector3=s.player.pos
	frames(s,15,ADS)
	check(s.wall.can_fire() and s.player.exposed,"initial exposure")
	s.press("attack")
	frames(s,1,HOLD)
	check(s.stats.shot==1 and s.wall.cycles.has(hand) and not s.wall.sights_open(),"fire once "+hand)
	frames(s,1,HOLD)
	check(s.wall.peek<1. and not s.wall.can_fire(),"first tick retract")
	frames(s,6,HOLD)
	check(s.player.in_cover and s.wall.peek==.0 and s.player.pos.distance_to(base)<.01,"seven tick cover")
	var opened:=false
	for i in 74:
		frames(s,1,HOLD)
		check(s.player.in_cover and not s.player.exposed and not s.wall.sights_open(),"stay inside")
		if absf(rig._m.slide.origin.z)>.006 or rig._m.bolt_hand>.01:
			opened=true
			check(rig.point("muzzle").z>0.,"muzzle behind wall "+hand+str(rig.point("muzzle")))
			if low:check(rig.point("eyes").y<1.13,"head below parapet")
	check(opened and s.wall.cycles.is_empty() and s.stats.shot==1,"no repeated shots")
	check(cues==(["boltup","boltlock"] if hand=="sniper" else ["pump"]),"cycle audio "+str(cues))
	frames(s,1)
	frames(s,14,ADS)
	check(s.wall.can_fire(),"fresh ADS exposes")
	s.press("attack");frames(s,1,ADS)
	check(s.stats.shot==2,"second shot")
	frames(s,75,ADS)
	check(s.wall.peek==.0,"right button remains latched")
	s.press("attack");frames(s,5,ADS)
	check(s.wall.sights_open(),"new trigger after cycle permits shoulder again")
	frames(s,12,ADS)
	check(s.stats.shot==3,"new tap with aim held")
	frames(s,90)
	check(s.stats.shot==3,"no residual taps")

func regular()->void:
	var s:=make("rifle")
	s.press("attack")
	while s.stats.shot==0 and s.elapsed<.7:frames(s,1)
	check(s.stats.shot==1,"tap fires once")
	var from:=s.wall.peek
	frames(s,1)
	check(s.wall.peek<from,"no .268 s tail")
	frames(s,7)
	check(s.player.in_cover,"back behind wall")
	frames(s,30,HOLD)
	check(s.stats.shot>2 and s.player.exposed,"automatic fire available")
	s.press("reload")
	frames(s,1,ADS)
	check(s.wall.peek<1. and s.player.reload==.0,"retract before reload")
	frames(s,17,ADS)
	check(s.player.in_cover and s.player.reload>.0,"reload inside cover")
	frames(s,90,ADS)
	check(s.stats.reload==1 and s.wall.peek==.0,"no automatic repeek")
	frames(s,2)
	frames(s,17,ADS)
	check(s.player.exposed,"new ADS after loading")
	s.player.ammo=1
	s.press("attack")
	frames(s,112,HOLD)
	check(s.player.in_cover and s.player.ammo==s.player.capacity and s.stats.reload==2,"dry reload holds")
	s=make("rifle",false,.0)
	s.press("attack");frames(s,17,HOLD)
	check(s.stats.shot==0 and s.wall.hint>.0,"center blocked")
	s=make("sniper",true,.0,1.36)
	s.set_aim_ray(Vector3(.0,1.68,1.13),Vector3(.0,-.58,-1.))
	s.press("attack");frames(s,17,HOLD)
	check(s.stats.shot==0 and s.player.ammo==s.player.capacity and s.aim_zone=="cover","obstructed bore")

func interrupt()->void:
	var s:=make("sniper")
	frames(s,20,ADS)
	s.press("attack");frames(s,16,ADS)
	var wait:float=s.wall.cycles.sniper
	s.press("pistol");frames(s,75)
	check(s.player.hand=="pistol" and is_equal_approx(s.wall.cycles.sniper,wait),"stowed bolt")
	s.press("sniper");frames(s,2,ADS)
	check(s._state=="shoot" and s._time_left>wait-.06 and s.player.ammo==4,"resume without duplicate round")
	frames(s,64,ADS)
	check(cues==["boltup","boltlock"] and s.stats.shot==1,"interruption sound once "+str(cues))
	frames(s,2)
	frames(s,16,ADS)
	s.press("attack");frames(s,9,ADS)
	var data:Dictionary=JSON.parse_string(JSON.stringify(Kit.snapshot(s)))
	check(data.magazines.sniper[0]==3 and data.magazines.sniper[2]>.72,"cycle serialized")
	s=make("sniper")
	Kit.restore(s,data)
	frames(s,22,ADS)
	check(s.player.ammo==3 and s.stats.shot==0 and s._state=="shoot" and s.wall.peek==.0,"restore cycle")
	frames(s,61,ADS)
	check(s.player.ammo==3 and s.wall.cycles.is_empty() and s.wall.peek==.0,"restore completion")
	frames(s,2)
	frames(s,16,ADS)
	s.press("attack");frames(s,3)
	s.press("dodge");frames(s,3)
	check(not s.wall.active() and s.wall.cycles.has("sniper"),"dodge does not reset chamber")
	# Out of cover now, the action is allowed to finish in the open.
	mixer._send=Callable()
	frames(s,100)
	check(s.wall.cycles.is_empty() and s.stats.shot==1 and s.player.ammo==2,"complete after dodge")

func blocked_and_interrupted()->void:
	var s:=make("shotgun")
	frames(s,25,ADS)
	s.press("attack");frames(s,2,HOLD)
	s.incoming(s.foes[0],1.,true)
	frames(s,2)
	check(not s.wall.active() and s._state=="hurt" and s.wall.cycles.has("shotgun"),"hit interrupts pump")
	mixer._send=Callable()
	frames(s,90)
	check(s.player.ammo==5 and s.stats.shot==1 and s.wall.cycles.is_empty(),"hit does not replace spent shell")
	s=make("rifle",false,-2.69)
	frames(s,18,ADS)
	s.press("attack");frames(s,1,HOLD)
	frames(s,7,ADS,Vector2.RIGHT)
	check(s.wall.peek==.0 and s.player.in_cover,"moving away from the edge retracts before travel")
	s=make("sniper",true)
	frames(s,18,ADS)
	s.press("attack");frames(s,1,HOLD)
	var height:=rig.point("eyes").y
	for i in 8:
		frames(s,1,HOLD)
		var current_y:=rig.point("eyes").y
		check(absf(height-current_y)<.17,"continuous crouch "+str([height,current_y]))
		height=current_y
	frames(s,40,ADS)
	s.press("attack");frames(s,30,ADS)
	check(s.wall.peek==.0 and s.stats.shot==1,"early tap during bolt stroke does not fire after completion")

func run()->void:
	rig=Cast.new()
	root.add_child(rig)
	directions()
	for hand in ["sniper","shotgun"]:
		for x in [-2.69,2.69]:manual(hand,x,false)
		manual(hand,.0,true)
	regular()
	interrupt()
	blocked_and_interrupted()
	rig.free()
	print("Cover18 ",checks," checks, ",errors," failures")
	quit(int(errors>0))
