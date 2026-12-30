## Module timings in a release-like gameplay loop. Render counters are
## recorded only when a graphics context is present. Frame export, VSync
## and clock capture are deliberately excluded from simulation timings.
extends SceneTree
const Pilot=preload("pilot.gd")
const SAMPLE:=[0,1,2,6,7,9,10,11]
var game
var samples:=0
var graphical:=false
var log:=[]
var query:PackedStringArray
func _initialize()->void:run.call_deferred()
func after(limit:int=3)->void:
	if graphical:
		for i in limit:await RenderingServer.frame_post_draw

func counters()->Array:
	if not graphical:return []
	var hints:=[RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME,
		RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME,
		RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED,
		RenderingServer.RENDERING_INFO_BUFFER_MEM_USED]
	var out:=[]
	for hint in hints:out.append(RenderingServer.get_rendering_info(hint))
	return out

func distribution(values:PackedInt64Array)->Array:
	values.sort()
	var n:=values.size()
	return [values[n/2],values[floori((n-1)*.95)],values[-1]]

func battle(q:int,op:int)->void:
	seed(707+op)
	var sampled:=Time.get_ticks_usec()
	game.practice_fight(op)
	var begin:=Time.get_ticks_usec()-sampled
	var pilot:=Pilot.new()
	var costs:=PackedInt64Array()
	var model:=PackedInt64Array()
	var total:=PackedInt64Array()
	var wall:=PackedInt64Array()
	var stage=game.fight
	var sim=stage.sim
	var n:=0
	var peek:=[]
	var start:=Time.get_ticks_usec()
	await after()
	var first:=Time.get_ticks_usec()-start
	while n<samples and not sim.won and not sim.lost:
		if graphical:await RenderingServer.frame_post_draw
		var a:=Time.get_ticks_usec()
		if n>0:wall.append(a-start)
		start=a
		pilot.step(sim,1./60.)
		var b:=Time.get_ticks_usec()
		stage.visual(1./60.)
		game.age+=1./60.
		game.hud.queue_redraw()
		var c:=Time.get_ticks_usec()
		costs.append(b-a)
		model.append(c-b)
		total.append(c-a)
		if n==mini(12,samples-1):peek=counters()
		n+=1
	var stat:={"q":q,"op":op,"n":n,"setup":begin,"first":first,"sim":distribution(costs),"pose":distribution(model),
		"total":distribution(total),"clock":distribution(wall),"render":peek}
	log.append(stat)
	print(JSON.stringify(stat))
	game.menu()
	await after()

func run()->void:
	query=OS.get_cmdline_user_args()
	graphical=DisplayServer.get_name()!="headless"
	samples=(8 if graphical else 340) if "long" not in query else (25 if graphical else 1400)
	var t:=Time.get_ticks_usec()
	game=load("res://main.tscn").instantiate()
	var load_time:=Time.get_ticks_usec()-t
	game.shelf.testing=true
	game.capture=true
	game.shelf.prefs.quality=0
	root.add_child(game)
	game.set_process(false)
	game.controls.touch=false
	await after()
	var initial:={"size":str(root.size),"load":load_time,"title":Time.get_ticks_usec()-t,"render":counters()}
	print("Initial ",JSON.stringify(initial))
	for q in [0,1,2]:
		if "low" in query and q!=0:continue
		game.shelf.prefs.quality=q
		game.apply()
		for op in ([0,6,9] if graphical or "short" in query else SAMPLE):
			await battle(q,op)
	game.purge()
	game.free()
	if not query.is_empty() and query[0].ends_with(".json"):
		var file:=FileAccess.open(query[0],FileAccess.WRITE)
		file.store_string(JSON.stringify({"first":initial,"samples":log},"  "))
		file.close()
	quit()
