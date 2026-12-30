## The physical rounds and the recorded feed must agree across refresh rates.
## Dummy audio is sufficient. No sleep, speaker or audio driver is required.
extends SceneTree
const Mix=preload("res://sound/mix.gd")
const Boat=preload("res://crossing/skiff.gd")
var mixer:Mix
var count:=0
var errors:=0
var hits:=0
func _initialize()->void:run.call_deferred()
func expect(pass_:bool,what:String)->void:
	count+=1
	if not pass_:
		if errors<10:printerr("FAIL ",what)
		errors+=1
func hear(key:String,gain:float,speed:float)->void:
	if key=="deckshot":hits+=1
	mixer.play_cue(key,gain,speed)
func run()->void:
	mixer=Mix.new();mixer.enabled=true;mixer._recording=true
	root.add_child(mixer)
	mixer.set_process(false)
	mixer.unlock();mixer.prime_belt()
	var gun:=mixer._belt
	var time:=gun.stream.get_length()
	expect(gun.stream.loop and absf(time-44.*Boat.Cannon.MG_TIME)<.003,"44 attack loop")
	expect(gun.stream!=mixer._library.deckstop and mixer._library.deckstop.get_length()>.36,"separate decay")
	for hz:int in [20,24,30,45,60,90,120,144]:
		var b:=Boat.new()
		b.setup(null,0,3)
		b.tick(.0)
		b.cue.connect(hear)
		b.control(Vector2.ZERO,Vector2.ZERO,true,false)
		var dt:=1./hz
		hits=0
		var starts:=mixer._belt_start
		for i in hz*5:
			b.tick(dt)
			mixer.set_belt_trigger(b.gunning() and b.cannon.continuous)
			mixer._process(dt)
			expect(gun.playing and gun.volume_linear>.1,"held trigger is continuous")
			expect(absf((hits-1)*Boat.Cannon.MG_TIME-i*dt)<Boat.Cannon.MG_TIME+.001,"cadence "+str(hz))
		expect(mixer._belt_start==starts+1,"dedicated belt not retriggered")
		expect(hits==b.cannon.shots and absi(hits-54)<=1,"shots heard and sent")
		b.input("swap")
		mixer.set_belt_trigger(false)
		for i in 8:mixer._process(dt)
		expect(not gun.playing,"swap silences machine gun")
		b.free()
		mixer.cut_fx()
	mixer.play_cue("deckshot")
	mixer.set_belt_trigger(false);mixer._process(.034)
	expect(gun.playing,"short tap retains a transient")
	for i in 5:mixer._process(.017)
	expect(not gun.playing and mixer._recent.has("deckstop"),"tap tail")
	mixer.play_cue("deckshot")
	mixer.hold(true)
	expect(not gun.playing and mixer.stopped,"pause stops fire")
	mixer.hold(false);mixer.play_cue("deckshot")
	expect(gun.playing,"can start after pause")
	mixer.cut_fx(true)
	expect(not gun.playing,"stop on crossing")
	mixer.volumes(1.,.0)
	mixer.play_cue("deckshot")
	expect(not gun.playing,"effects mute")
	mixer.scene("",true);mixer.cut_fx()
	# Stopped one-shots retire on the mixer thread even in Dummy mode.
	for frame in 24:await process_frame
	mixer.free()
	for frame in 32:await process_frame
	print("Deck feed ",count," checks, ",time," s loop, ",errors," failures")
	quit(int(errors>0))
