## Generate only key edges for tests/web.cjs, never actor positions.
## The campaign starts the hoist clock when the briefing is over. A time
## trial starts it on first input. Delaying the same run can miss the lift.
extends SceneTree
const Controls=preload("roofs_controls.gd")
const Race=preload("res://crossing/roofs.gd")
const Keys=preload("res://ui/input.gd")
const Line=preload("line.gd")
const DT:=.1
var failures:=0

func adjust(line:Line,g:Race)->void:
	if not g.grounded:return
	var id:=g.player.last_floor
	var p:=g.route.pieces[id]
	var depth:=g.runner_pos.z-p.front
	if id==8:
		# The hoist carries us. Save the turn to the right until after
		# takeoff if another step to the right would take us off the edge.
		var remaining:=p.x1-g.runner_pos.x
		if remaining<1. or p.shift<-.01:
			line.key(KEY_D,false)
			line.key(KEY_A,remaining<.30)
			line.key(KEY_W,true)
			if depth<=1.05:line.key(KEY_SPACE,true)
	elif id==14 and depth<1.19:
		line.key(KEY_W,true)
		line.key(KEY_SPACE,true)
		line.hold=.43

func measure(delay:int,trial:bool)->Dictionary:
	var g:=Race.new()
	g.setup(null,0)
	if trial:g.time_trial({},false)
	var input:=Keys.new()
	input.g=Controls.Receiver.new()
	input.g.job=g
	var line:=Line.new(input,g,trial)
	for i in delay:g.tick(DT)
	var tape:=[]
	for n in 520:
		line.step(DT)
		if not trial and delay>0:adjust(line,g)
		var keys:=""
		for pair in [[KEY_W,"W"],[KEY_A,"A"],[KEY_S,"S"],[KEY_D,"D"]]:
			if input.keys.has(pair[0]):keys+=pair[1]
		var held:=input.held()
		if held.get("jump",false):keys+="J"
		tape.append(keys)
		g.steer(input.movement(),input.view(DT),held.get("jump",false),held.get("run",false))
		g.tick(DT)
		if g.done or g.mistakes>0:break
	if not g.done or g.mistakes!=0 or g.player.jumps!=(22 if trial else 24):
		failures+=1
		printerr("Delay ",delay," deck ",g.checkpoint," jumps ",g.player.jumps)
	var stats:={"tape":tape,"delay":delay,"trial":trial,"jumps":g.player.jumps,"seconds":g.elapsed}
	input.reset()
	g.free()
	return stats

func _initialize():
	var args:=OS.get_cmdline_user_args()
	var bundle:={"direct":measure(0,false),"delayed":measure(15,false),"trial":measure(0,true)}
	if "full" in args:
		for i in 41:
			if not i in [0,15]:measure(i,false)
			if measure(i,true).tape!=bundle.trial.tape:failures+=1
		print("Hoist phase sweep 41 starts per mode, failures ",failures)
	if failures==0:
		var f:=FileAccess.open(args[0],FileAccess.WRITE)
		if not f:
			printerr("Cannot write ",args[0])
			quit(1)
			return
		f.store_string(JSON.stringify(bundle))
		f.close()
		for key in bundle:print("Web inputs ",key," ",bundle[key].tape.size()," frames, ",bundle[key].jumps," jumps")
	quit(int(failures>0))
