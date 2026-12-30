## Contact and reflow tests on a live 2D canvas. Uses the same UI base,
## hit-test order, scale and offset as the game, without a campaign save.
## godot --path game --resolution 1152x648 --script ../tests/locks_touch.gd
extends SceneTree
const Echo=preload("res://jobs/bells.gd")
const Optical=preload("res://jobs/mirrors.gd")
const Flight=preload("res://jobs/pigeon.gd")
const BOUNDS:=[Vector2(558,639),Vector2(542,1050),Vector2(1160,512),Vector2(982,410),
	Vector2(770,490),Vector2(590,520),Vector2(630,716),Vector2(635,998)]
var ui:Canvas
var faults:=0
var frames:=0
var contacts:=0
var taps:=0

class Canvas extends "res://ui/paper.gd":
	var job
	var board:=Rect2()
	var painted:=0
	var ink:Array[Rect2]=[]
	var bad:Array[String]=[]
	func _draw()->void:
		if job==null:return
		painted+=1
		ink.clear()
		bad.clear()
		zones.clear()
		var screen:=get_viewport().get_visible_rect().size
		ui_scale=minf(screen.x/(board.end.x+55.),screen.y/(board.end.y+65.))
		origin=Vector2(5.,8.)*ui_scale
		tall=board.size.y>board.size.x
		mobile=true
		draw_set_transform(origin,0.,Vector2.ONE*ui_scale)
		job.paint(self,board)
	func txt(text:String,x:float,y:float,px:int=20,col:Color=Color.WHITE,align:int=-1,limit:float=0.,outline:int=0,display:bool=false)->void:
		super.txt(text,x,y,px,col,align,limit,outline,display)
		var width:=measure(text,px)
		if limit>0. and width>limit+.2:
			px=maxi(9,floori(px*limit/width))
			width=measure(text,px)
		var label:=Rect2(x-width*(.5+.5*align),y-.47*px,width,.94*px)
		if not board.grow(.5).encloses(label):bad.append("out of bounds "+text)
		for prior in ink:
			if prior.intersection(label).get_area()>1.:bad.append("overlap "+text)
		ink.append(label)

func _initialize()->void:
	_run.call_deferred()

func _test(ok:bool,why:String)->void:
	if ok:return
	if faults<8:push_error("FAILED "+why)
	faults+=1

func _frame(view:int)->void:
	ui.board=Rect2(Vector2(12.,18.),BOUNDS[posmod(view,BOUNDS.size())])
	var old:=ui.painted
	ui.queue_redraw()
	await RenderingServer.frame_post_draw
	_test(ui.painted>old,"no canvas frame")
	frames+=1
	for err in ui.bad:_test(false,err)
	var ids:={}
	for area in ui.zones:
		var id:String=area[0]
		var r:Rect2=area[1]
		_test(not ids.has(id),"duplicate button "+id)
		ids[id]=true
		_test(ui.board.grow(.01).encloses(r),"outside board "+id)
		_test(minf(r.size.x,r.size.y)>=54.,"small target "+id)
		for uv in [Vector2(.5,.5),Vector2(.12,.19),Vector2(.83,.81)]:
			var event:Vector2=(r.position+r.size*uv)*ui.ui_scale+ui.origin
			_test(ui.hit(ui.to_local_ui(event))==id,"shadowed hit region "+id)
			contacts+=1

func _tap(id:String,strip:bool)->void:
	for area in ui.zones:
		if area[0]!=id:continue
		var event:Vector2=area[1].get_center()*ui.ui_scale+ui.origin
		var key:=ui.hit(ui.to_local_ui(event))
		ui.job.input(key.trim_prefix("job_") if strip else key)
		taps+=1
		return
	_test(false,"missing "+id)

func _advance(t:float)->void:
	while t>0.:
		ui.job.tick(minf(t,.041))
		t-=.041

func _run()->void:
	ui=Canvas.new()
	ui.g={"controls":{"fingers":{}}}
	root.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in 2:
		var echo:=Echo.new()
		echo.setup(0,side)
		ui.job=echo
		_advance(1.5)
		await _frame(side)
		_advance(3.)
		_tap("job_bell_play",side==0)
		_advance(4.)
		_test(echo._mode==Echo.Mode.ANSWER and echo._progress==0,"replay")
		for i in 5:
			if i==1:
				echo.input("hint")
			await _frame(side*4+i)
			_tap("job_bell_"+echo.pilot(),i%2==0)
			_advance(.38)
		await _frame(1)
		_test(echo.done and echo.mistakes==0,"echo taps")
		var optics:=Optical.new()
		optics.setup(0,side)
		ui.job=optics
		for i in 7:
			if optics.done or optics._settle>0.:break
			# Reflow the board during an active quarter turn.
			if i==2:optics.input("hint")
			await _frame(side*3+i)
			_tap("job_mirror_"+optics.pilot(),i%2==1)
			_advance(.072)
		_advance(.8)
		await _frame(side+1)
		_test(optics.done and optics.mistakes==0,"optics taps")
	for city in 3:
		var flight:=Flight.new()
		ui.job=flight
		flight.setup(city,0)
		for step in 480:
			if flight.done:break
			var cmd:=flight.pilot()
			if cmd!="":
				await _frame(city*4+taps)
				var id:String={"ok":"job_wing","1":"job_fly_high","2":"job_fly_mid","3":"job_fly_low"}[cmd]
				if flight._on_approach() and id=="job_wing":id="job_letter"
				_tap(id,step%2==1)
			_advance(.117)
		_test(flight.done and flight.score==3 and flight.mistakes==0,"bonus flight taps")
	print("Panel touch: %d live frames, %d contact probes, %d dispatched taps, %d failures"%[frames,contacts,taps,faults])
	quit(1 if faults else 0)
