## godot --headless --path game --script ../tests/board19.gd
## Add -- play to load the actual battles after each menu choice.
## Exercise the real title, directory, controller paths and combat library.
extends SceneTree
const Route=preload("res://front/routes.gd")
const Layout=preload("layout.gd")
const Keys=preload("campaign_keys.gd")
class Director extends "res://main.gd":
	var requested:=-1
	var play:=OS.get_cmdline_user_args().has("play")
	func enter(n:int)->void:
		requested=n
		if play:super.enter(n)

var g
var keys
var port:SubViewport
var failures:=0
var checks:=0
var frames:=0

func _initialize()->void:_run.call_deferred()

func _check(ok:bool,why:String)->void:
	checks+=1
	if ok:return
	if failures<16:printerr("FAIL ",port.size," ",g.mode," ",why)
	failures+=1

func _draw()->void:
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	frames+=1
	_check(g.hud.issues.is_empty(),str(g.hud.issues))
	var safe:=Rect2(.0,.0,g.hud.w,g.hud.h).grow(1.)
	for zone in g.hud.zones:
		var r:Rect2=zone[1]
		_check(safe.encloses(r) and g.hud.hit(r.get_center())==zone[0],"offscreen or masked "+zone[0])

func _labels()->Array:
	var words:=[]
	for pair in g.hud.words:words.append(pair[0])
	return words

func _sites()->Array:
	var sites:=[]
	for z in g.hud.zones:
		if z[0].begins_with("op_"):
			var site:int=int(z[0].trim_prefix("op_"))
			if site>=Route.FIRST:sites.append(site)
	return sites

func _button(id:String)->Rect2:
	for z in g.hud.zones:
		if z[0]==id:return z[1]
	_check(false,"missing "+id)
	return Rect2()

func _press(id:String,touch:=false)->void:
	var p:Vector2=g.hud.origin+_button(id).get_center()*g.hud.ui_scale
	var e=InputEventScreenTouch.new() if touch else InputEventMouseButton.new()
	if not touch:e.button_index=MOUSE_BUTTON_LEFT
	e.position=p
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func _pad(code:JoyButton)->void:
	var e:=InputEventJoypadButton.new()
	e.button_index=code
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func _size(size:Vector2i,phone:bool)->void:
	port.size=size
	g.desktop=not phone
	g.controls.touch=phone
	if phone:
		var safe:=Layout.Dummy.new()
		safe.top=.045
		safe.bottom=.052
		if size.aspect()>1.4:
			safe.left=.072
			safe.right=.072
		g.shelf.host=safe
	g.squad_last=20 if phone else 22
	await _draw()
	_check(_labels().has("七号车 · 新剧情"),"title entry")
	g.action("operations")
	await _draw()
	var words:=_labels()
	_check(_sites()==Route.ORDER and g.hud.pages==1,"one page in story order")
	_check(_button("medevac").size.y>=48. and words.has("七号车 · 剧情"),"story shortcut")
	_check(g.hud.confirm()=="op_"+str(g.squad_last),"last played")
	_check(words.count("新剧情")==3 and words.has("从机场连打九场"),"new story and sequence")
	for item in g.hud.words:
		if item[0]=="新剧情":_check(g.hud.hit(item[1].get_center()) in ["op_20","op_21","op_22"],"new story placement")
	_check("25:18" in "".join(words) and "04:37" not in "".join(words),"nine-site record only")
	for site in Route.ORDER:
		var r:=_button("op_"+str(site))
		var expected:String=g.hud.format_time(g.shelf.records["battle%d_1"%site])
		var found:=false
		for pair in g.hud.words:
			if pair[0]==expected and r.encloses(pair[1]):found=true
		_check(found and r.size.y>=120.,"time or target "+str(site))
	# D-pad and keyboard use the same spatial navigation. Follow every row.
	var cols:=3 if is_equal_approx(_button("op_14").position.y,_button("op_15").position.y) else 2
	for i in Route.ORDER.size():
		var id:="op_"+str(Route.ORDER[i])
		for step in [1,cols]:
			if i+step>=Route.ORDER.size() or (step==1 and (i+1)%cols==0):continue
			g.hud.focused=id
			g.hud.navigate(Vector2.RIGHT if step==1 else Vector2.DOWN)
			_check(g.hud.confirm()=="op_"+str(Route.ORDER[i+step]),"navigation from "+id)
	g.action("squad_help")
	await _draw()
	_check(g.info_page==(6 if phone else 7),"guide for current platform")
	g.back()
	g.back()
	g.shelf.host=null

func _launch(site:int,chain:=false)->void:
	_check(g.training and g.requested==g.lookup["f%d"%site] and g.convoy==chain,"launch "+str(site))
	if g.play:_check(g.mode=="fight" and g.fight.sim.index==site,"entered battle "+str(site))
	g.requested=-1
	g.replay_back()
	await _draw()
	_check(g.mode=="squad" and g.hud.confirm()=="op_"+str(site),"return to "+str(site))

func _run()->void:
	port=SubViewport.new()
	port.disable_3d=true
	port.size=Vector2i(1200,720)
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	g=Director.new()
	g.shelf.testing=true
	g.capture=true
	g.skip_view=true
	g.desktop=true
	port.add_child(g)
	g.set_process(false)
	g.sound.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.difficulty=1
	g.shelf.prefs.sound=false
	var layer=g.hud.get_parent()
	g.hud.free()
	g.hud=Layout.Monitor.new()
	g.hud.g=g
	g.hud.collect=true
	layer.add_child(g.hud)
	g.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	keys=Keys.new(g)
	g.shelf.records={"battleSet_1":277.,"battle9_1":1518.}
	g.shelf.slot=g.Store.start(23)
	g.shelf.slot.at=g.lookup.f01
	var save:Dictionary=g.shelf.slot.duplicate(true)
	for i in Route.ORDER:g.shelf.records["battle%d_1"%i]=120.+i
	for size in [Vector2i(1200,720),Vector2i(1024,768),Vector2i(1060,930),Vector2i(600,600),Vector2i(320,568),Vector2i(390,844),Vector2i(844,390),Vector2i(2048,864)]:
		for phone in [false,true]:await _size(size,phone)
	for i in Route.IDS.size():
		var photo:Texture2D=g.hud._operations._photos[i]
		_check(photo.resource_path=="res://front/cards/"+Route.IDS[i]+".webp" and photo.get_width()>=800,"wrong photo "+Route.IDS[i])
	port.size=Vector2i(1200,720)
	g.desktop=true
	g.controls.touch=false
	g.squad_last=14
	await _draw()
	_press("operations")
	await _draw()
	keys.tap(KEY_RIGHT)
	keys.tap(KEY_ENTER)
	await _launch(20)
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	await _launch(22)
	_press("op_21")
	await _launch(21)
	g.desktop=false
	g.controls.touch=true
	port.size=Vector2i(390,844)
	await _draw()
	_press("medevac",true)
	_check(g.rescue_story and g.screening and g.training,"standalone rescue story")
	await _launch(20)
	_check(not g.rescue_story,"story return")
	_press("chain",true)
	await _launch(14,true)
	g.back()
	g.action("library")
	g.action("tab2")
	var all:=[]
	await _draw()
	for page in g.hud.pages:
		g.page=page
		await _draw()
		all.append_array(_sites())
	_check(all==Route.ORDER,"training library order")
	_check(g.shelf.slot==save,"campaign preserved")
	g.purge()
	g.free()
	port.free()
	await process_frame
	print("Squad directory ",frames," views, ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
