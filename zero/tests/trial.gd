## Full input path. Optionally capture both time trials and export a test
## profile for the real Chromium reload check. No capture flags in the game.
extends SceneTree
const Line=preload("line.gd")
const R=preload("res://crossing/roofs_race.gd")
const D=1./30.
var g
var out:=""
var errors:=0
var checked:=0
var gallery:=false
func _initialize()->void:main.call_deferred()
func verify(result:bool,desc:String)->void:
	checked+=1
	if result:return
	printerr("FAILED ",desc)
	errors+=1
func picture(n:String)->void:
	if not gallery:return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"/"+n+".jpg",.953)
func main()->void:
	var aa:=OS.get_cmdline_user_args()
	if not aa.is_empty():
		out=aa[0]
		gallery="shots" in aa
		DirAccess.make_dir_recursive_absolute(out)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0 if not gallery else 1
	g.controls.touch="touch" in aa
	g.apply()
	if gallery:await RenderingServer.frame_post_draw
	g.enter(1)
	if gallery:await RenderingServer.frame_post_draw
	var save:Dictionary=g.shelf.slot.duplicate(true)
	g.menu()
	# Touching a shortcut and doubling back does not earn a clear.
	var Track=load("res://crossing/roofs_path.gd").new()
	var Motor=load("res://crossing/roofs_motion.gd")
	var runner=Motor.new(Track)
	var judge=R.new()
	for id in [4,25,4,5,6,7,17,26,20]:
		runner.support=Track.pieces[id]
		judge._track(runner)
	verify(judge.beams()==1 and not judge.eligible(42.),"turning back on the first beam")
	judge=R.new()
	for id in [4,25,7,17,26,20]:
		runner.support=Track.pieces[id]
		judge._track(runner)
	verify(judge.beams()==2 and judge.eligible(48.),"both beam exits")
	runner.mistakes=1
	judge._track(runner)
	verify(not judge.eligible(40.),"no S+ after respawn")

	for repeat in 2:
		if gallery:await RenderingServer.frame_post_draw
		g.practice("roofs")
		verify(g.job.race!=null and not g.coach and not g.job.started,"initial")
		await picture("begin%d"%repeat)
		if repeat:
			g.action("pace");verify(not g.job.race.showing,"toggle off")
			g.action("pace");verify(g.job.race.showing,"toggle on")
		g.work()
		for i in 20:g.advance(D)
		verify(g.job.elapsed==0.,"zero at rest")
		if repeat==1:
			g.back()
			await picture("pause")
			g.back()
		var act:=Line.new(g.controls,g.job,repeat==1)
		var shown:=0
		for tick in 2200:
			if g.mode=="result":break
			if not g.job.done:act.step(D)
			g.advance(D)
			if g.job.race._actor and g.job.race._actor.visible:shown+=1
			if tick in [58,204,268,428,723,884,1162]:await picture("run%d_%04d"%[repeat,tick])
		verify(g.mode=="result","finish")
		if g.mode!="result":break
		await picture("finish%d"%repeat)
		var rec:Dictionary=g.shelf.trial
		verify(not rec.is_empty(),"new personal record")
		if rec.is_empty():break
		verify(g.new_best and rec.route==repeat*3,"fastest route")
		verify(g.shelf.slot==save,"campaign safe")
		verify(g.job.race.beams()==repeat*2 and g.job.race.eligible(rec.time)==(repeat==1),"both long beams checked")
		verify((g.shelf.rooftop_plus>0.)==(repeat==1),"S+ awarded only for clean beams")
		verify(not rec.tape.is_empty() and rec.splits.size()==5,"5 splits and tape")
		verify(rec.tape.length()<7000 and g.shelf.dump().length()<11000,"local data size")
		var store=g.Store.new()
		store.cuts=g.cuts
		store.testing=true
		verify(store.read(g.shelf.dump()) and not store.trial.is_empty() and store.trial.tape==rec.tape,"reload tape")
		verify(is_equal_approx(store.rooftop_plus,g.shelf.rooftop_plus),"S+ persisted")
		verify(not store.record_trial(rec),"no duplicate")
		if repeat==0:
			var slower:={"time":46.,"splits":[7.,13.,27.,35.,46.],"rev":1,"tape":"","route":3}
			verify(not store.record_trial(slower,1) and store.rooftop_plus==0.,"no S+ with a fall")
			verify(not store.record_trial(slower,0) and store.rooftop_plus==46.,"slower S+ survives faster regular route")
			verify(store.trial.route==0 and store.trial.tape==rec.tape,"S+ separate from fastest tape")
			verify(R.awarded(48.,3,0) and not R.awarded(48.+1./120.,3,0) and not R.awarded(47.,1,0),"S+ threshold")
			verify(R.clock(40.975-1.e-8)=="00:40.98","time formatting stable across JSON")
		else:
			verify(store.trial.time<41. and store.rooftop_plus==store.trial.time,"fastest S+")
		var trial=R.new()
		trial.setup(null,store.trial,true)
		verify(trial.prior.size()==g.job.race.live.size(),"frame count")
		verify(shown>120 if repeat else not shown,"ghost visibility")
		for fault in ["1!zz","<","A","",'A'.repeat(35999)]:
			var bad:Dictionary=rec.duplicate(true)
			bad.tape=fault
			if fault=="":bad.splits[-1]+=2.
			verify(R.checked(bad).is_empty(),"invalid tape")
		if out!="" and not repeat:
			var file:=FileAccess.open(out+"/record.json",FileAccess.WRITE)
			file.store_string(g.shelf.dump());file.close()
		print("Run ",repeat," time ",rec.time," splits ",rec.splits," tape ",rec.tape.length()," frames visible ",shown)
		g.menu()
	g.practice("roofs")
	if gallery:await RenderingServer.frame_post_draw
	g.work()
	g.action("coach");g.action("accept")
	for i in 72:g.advance(D)
	verify(g.helped and not g.job.race.enabled,"demo disabled for record")
	g.manual()
	verify(not g.coach and not g.job.race.enabled,"takeover excluded")
	g.action("retry")
	verify(not g.job.started and g.job.elapsed==0. and not g.helped and g.job.race.enabled,"full restart")
	g.menu()
	if gallery:await RenderingServer.frame_post_draw
	g.resume()
	if gallery:await RenderingServer.frame_post_draw
	verify(g.shelf.slot==save,"return safe")
	g.purge()
	g.free()
	if gallery:
		for i in 3:await RenderingServer.frame_post_draw
	print("Time trials ",checked," checks ",errors," errors")
	quit(int(errors>0))
