## godot --path game --resolution 1240x710 --script ../tests/locks_frames.gd -- OUT [all|bells|mirrors|pigeon]
extends SceneTree

const Echo=preload("res://jobs/bells.gd")
const Optical=preload("res://jobs/mirrors.gd")
const Flight=preload("res://jobs/pigeon.gd")

class Proof extends "res://ui/paper.gd":
	var job
	var label:String
	func _draw()->void:
		if not job:return
		zones.clear()
		var size_px:=get_viewport().get_visible_rect().size
		tall=size_px.aspect()<1.12
		mobile=tall or size_px.x<=960.
		ui_scale=minf(size_px.x/600.,size_px.y/925.) if tall else minf(size_px.x/(1040. if mobile else 1240.),size_px.y/(600. if mobile else 710.))
		w=size_px.x/ui_scale
		h=size_px.y/ui_scale
		draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ui_scale)
		draw_rect(Rect2(0.,0.,w,h),Color("091117"))
		var area:=Rect2(21.,140.,w-42.,h-319.) if tall else Rect2(30.,96.,w-60.,h-180.)
		txt(label,area.position.x+4.,area.position.y-43.,29,Color("e8ece7"))
		txt(job.instruction(),area.position.x+5.,area.end.y+42.,21,Color("e8ece7"),-1,area.size.x-10.)
		job.paint(self,area)

var ui:Proof
var output:String
var failures:=0
var picks:=0

func _initialize()->void:
	_go.call_deferred()

func _snap(name:String)->void:
	ui.queue_redraw()
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image.save_jpg(output.path_join(name+"-"+str(image.get_width())+".jpg"),.97)!=OK:
		failures+=1
	picks+=1

func _go()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Missing output directory.")
		quit(1)
		return
	output=args[0]
	DirAccess.make_dir_recursive_absolute(output)
	var what:=args[1] if args.size()>=2 else "all"
	ui=Proof.new()
	ui.g={"controls":{"fingers":{}}}
	root.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if what in ["all","bells"]:
		var game=Echo.new()
		ui.job=game
		ui.label="四键回音锁"
		game.setup(2,0)
		_walk(game,2.11)
		await _snap("echo-listen")
		_walk(game,2.67)
		await _snap("echo-input")
		game.input(game.pilot())
		_walk(game,.1)
		await _snap("echo-press")
		game.input("3")
		_walk(game,.1)
		await _snap("echo-miss")
		game.input("hint")
		_walk(game,.24)
		await _snap("echo-assist")
		for j in 7:
			game.input(game.pilot())
			_walk(game,.38)
		await _snap("echo-open")
	if what in ["all","mirrors"]:
		var game=Optical.new()
		ui.job=game
		ui.label="光路门锁"
		game.setup(1,0)
		await _snap("optical-input")
		game.input("hint")
		_walk(game,.25)
		await _snap("optical-assist")
		var j:=0
		while not game.done and j<8:
			game.input(game.pilot())
			_walk(game,.18)
			if j==1:await _snap("optical-half")
			j+=1
		_walk(game,.45)
		await _snap("optical-open")
	if what in ["all","pigeon"]:
		var game=Flight.new()
		ui.job=game
		ui.label="飞鸽传信"
		for city in 3:
			game.setup(city,0)
			for j in 12:
				game.input(game.pilot())
				_walk(game,.12)
			await _snap("pigeon-"+str(city))
	print("Panel images ",picks,", failures ",failures)
	quit(1 if failures else 0)

func _walk(game,t:float)->void:
	while t>0.:
		game.tick(minf(t,.016))
		t-=.016
