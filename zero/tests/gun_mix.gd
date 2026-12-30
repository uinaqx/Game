## Drive the real stage with a silent sink so every scheduled event and
## contact can be checked on builders without an audio device.
extends SceneTree
const Stage=preload("res://combat/stage.gd")
const Face=preload("res://combat/range_targets.gd")
const Audio=preload("res://sound/mix.gd")
const CTRL:=Vector2.ZERO
var stage:Stage
var view:Camera3D
var trace:Array=[]
var names:Array[String]=[]
var checks:=0
var failed:=0
var delta:=1./60.
var time:=.0

func _initialize()->void:run.call_deferred()
func check(ok:bool,where:String)->void:
	checks+=1
	if not ok:
		print("FAIL ",where," ",trace.slice(-12))
		failed+=1

func heard(cue:String,gain:float,speed:float)->void:
	trace.append([cue,snappedf(time,.001),snappedf(stage.sim.player.phase,.001)])
	names.append(cue)
	check(Audio.CUES.has(cue) or Audio.ALIAS.has(cue),"unregistered "+cue)
	check(gain>0. and gain<1.3 and speed>.49 and speed<1.71,"gain/pitch "+cue)

func advance(n:int,down:Dictionary={},at:Vector3=Vector3.INF)->void:
	for i in n:
		time+=delta
		stage.drive(delta,CTRL,CTRL,down,view.unproject_position(at) if at.is_finite() else Vector2.INF)

func site(index:int,quality:int)->void:
	if stage:stage.free()
	stage=Stage.new()
	root.add_child(stage)
	stage.setup(view,index,1,{},25,quality,false,heard)
	advance(3)
	names.clear()
	trace.clear()
	time=.0

func reloads(rate:int)->void:
	delta=1./rate
	site(12,0 if rate==15 else 1)
	var sim=stage.sim
	var p:Dictionary=sim.player
	var pos:Vector3=sim.foes[0].panel*Face.HEAD_CENTER
	sim.press("attack")
	advance(1,{"aim":true},pos)
	advance(rate+3,{"aim":true})
	check(sim.last_shot.zone=="head" and sim.last_shot.plate,"plate head")
	check(names.count("hardplate")==1 and names.count("toll")==1,"head contact")
	check(names.count("concourse")==1 and not names.has("seawall"),"indoor")
	check(names.count("carbine1")==1 and not names.has("rifle") and not names.has("metal"),"no legacy layer")
	check(names.count("case1")==1 and names.count("bounce")<=1,"casing contact")
	check(names.count("holdgun")==1,"raise")
	sim.press("reload")
	advance(roundi(.56*rate))
	check(names.count("unseat")==1 and not names.has("insert"),"detached")
	sim.press("guard")
	advance(roundi(.91*rate),{"guard":true})
	check(names.count("insert")==0 and not names.has("closebolt"),"no magazine during block")
	advance(2*rate)
	check(names.count("unseat")==1 and names.count("insert")==1 and p.ammo==p.capacity,"resume")
	check(not names.has("closebolt") and not names.has("reload"),"live chamber")
	sim.press("pistol")
	advance(rate)
	check(p.hand=="pistol","sidearm equipped")
	names.clear()
	p.ammo=2
	advance(roundi(.42*rate),{"attack":true,"aim":true},Vector3(2.,.0,1.))
	advance(2*rate)
	check(names.count("unseat")==1 and names.count("insert")==1 and names.count("closebolt")==1,"empty reload")
	check(names.count("latchback")==1 and names.count("emptyclip")==1,"last rounds")
	check(names.has("sidearm3") and names.has("sidearm2") and not names.has("pistol"),"sidearm")
	check(names.has("glance"),"floor ricochet")
	stage.sparks.surface_struck.emit("concrete",Vector3.ZERO)
	advance(4)
	check(names.has("clay"),"direct concrete contact")
	for row in trace:
		if row[0] not in ["unseat","insert","closebolt"]:continue
		var start:float={"unseat":.22,"insert":.716,"closebolt":.928}[row[0]]
		# A 24 Hz display advances the 60 Hz animation by 2 or 3 ticks.
		var ticks:=maxi(1,ceili(delta/sim.DT))
		check(start<=row[2]+.001 and row[2]<=start+ticks*sim.DT/1.08+.001,"contact frame")
	print("Rate ",rate," events ",trace.size()," last magazine ",names)

func run()->void:
	view=Camera3D.new()
	root.add_child(view)
	for rate in [15,24,30,60,120]:reloads(rate)
	delta=1./60.
	site(6,0)
	var sim=stage.sim
	sim.press("attack")
	advance(1,{"aim":true})
	check(names.has("seawall") and not names.has("concourse"),"quay reflections")
	names.clear()
	var eye:Vector3=sim.player.pos+Vector3.UP*1.46
	var f:Vector3=-view.global_basis.z
	var r:Vector3=view.global_basis.x
	for k in [-1.,1.]:
		sim.fx.emit("shot",eye+f*7.+r*4.*k,eye-f*.4+r*.86*k,Color("f27659"))
	sim.fx.emit("shot",eye+f*7.,eye,Color("f27659"))
	advance(5)
	for tag in ["inbound_l","inbound_r","inbound_c","passing_l","passing_r"]:
		check(names.count(tag)==1,"direction "+tag)
	for tell in ["parry","red","charge"]:
		sim.cue.emit(tell,1.,1.)
		check(names[-1]==tell,"original "+tell)
	for pair in [["parry","blade_bind"],["deflect","slug_turn"]]:
		names.clear()
		sim.fx.emit(pair[0],eye,eye+f,Color.WHITE)
		sim.cue.emit("parry",1.,1.)
		check(names.count("parry")==1 and not names.has(pair[1]),"clean parry onset")
		advance(4)
		check(names.count(pair[1])==1,"material-specific response")
	names.clear()
	stage.sparks.surface_struck.emit("glass",eye)
	stage.sparks.surface_struck.emit("steel",eye)
	stage.sparks.surface_struck.emit("wet",eye)
	advance(6)
	check(names.has("breakglass") and names.has("rail") and names.has("splash"),"decay by surface")
	stage.free()
	view.free()
	print("Weapon audio ",checks," checks ",failed," failures")
	quit(int(failed>0))
