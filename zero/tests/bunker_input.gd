## Real camera, keyboard, gamepad and touch controls with optional frames.
extends SceneTree
const Keys=preload("campaign_keys.gd")
const DT:=1./60.
var g
var keys:Keys
var st
var s
var path:=""
var tier:=1
var touch:=false
var checks:=0
var errors:=0
func _initialize()->void:start.call_deferred()
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		if errors<12:printerr("FAIL ",what)
		errors+=1
func picture(filename:String)->void:
	if path=="":return
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(path+"/"+filename+".jpg",.957)
func advance(n:int)->void:
	for t in n:g.advance(DT)
func play(i:int,p:Vector3=Vector3.INF,angle:float=.0,tilt:float=-.087)->void:
	g.practice_fight(i)
	st=g.fight;s=st.sim
	g.controls.pad=false;g.controls.touch=touch
	if p.is_finite():
		s.player.pos=p;s.player.yaw=angle
		st.follow=p;st.yaw=angle;st.pitch=tilt
	st._redraw(.0,true)
func button(id:int,down:bool)->void:
	var event:=InputEventMouseButton.new()
	event.button_index=id;event.pressed=down;event.position=root.get_visible_rect().get_center()
	g._input(event)
func pad(code:int)->void:
	var event:=InputEventJoypadButton.new()
	event.button_index=code;event.pressed=true
	g._input(event)
	event.pressed=false;g._input(event)
func finger(tag:String,down:bool=true,id:int=1)->void:
	g.hud.queue_redraw();await process_frame;await process_frame
	var at:=Vector2.INF
	for entry in g.hud.zones:
		if entry[0]==tag:at=entry[1].get_center()
	check(at.is_finite(),"touch zone "+tag)
	if not at.is_finite():return
	var tap:=InputEventScreenTouch.new()
	tap.position=g.hud.origin+at*g.hud.ui_scale;tap.index=id;tap.pressed=down
	g._input(tap)
	if tag!="aim" and down:tap.pressed=false;g._input(tap)
func hands()->void:
	play(7,Vector3(-1.89,0.,1.22))
	advance(6)
	if touch:
		await finger("switch");advance(25)
		check(s.player.hand=="sniper" and not st.jacket.visible,"unsuppressed sniper")
		await finger("pistol");advance(25)
		await finger("cover")
	else:
		keys.tap(KEY_2);advance(25);keys.tap(KEY_Z)
	advance(18)
	check(s.player.hand=="pistol" and st.jacket.visible,"suppressor shown")
	check(s.wall.active() and s.player.braced and s.wall.side==1.,"Z engages")
	await picture("corner")
	if touch:await finger("aim")
	else:button(MOUSE_BUTTON_RIGHT,true)
	advance(25)
	check(s.player.exposed and st.scope>.86,"ADS peek")
	check(st.actors[0].corner_weight>.98 and st._shoulder_weight>.96,"right shoulder")
	var view:Vector3=st.camera.global_position
	check(view.is_finite() and st.actors[0].visible,"visible")
	await picture("ads")
	if touch:await finger("attack",true,2)
	else:keys.tap(KEY_J)
	advance(2)
	check(s.stats.masked==1 and not s.last_shot.obstructed,"masked shot")
	await picture("shot")
	if touch:await finger("aim",false)
	else:button(MOUSE_BUTTON_RIGHT,false)
	advance(36)
	check(s.player.in_cover and s.player.lean==0.,"released sights")
	if touch:await finger("cover")
	else:keys.tap(KEY_Z)
	check(not s.wall.active(),"leave")
	play(7,Vector3(-6.76,0.,1.26))
	advance(10);pad(JOY_BUTTON_DPAD_RIGHT)
	advance(15)
	check(s.wall.active() and s.wall.side==-1.,"pad uses left")
	for i in 15:st.drive(DT,Vector2.ZERO,Vector2.ZERO,{"aim":true},Vector2.INF)
	check(st._shoulder_weight>.96 and s.wall.peek>.97 and s.player.lean<-.25,"peek left without switching the camera")
	keys.tap(KEY_C)
	for i in 16:st.drive(DT,Vector2.ZERO,Vector2.ZERO,{"aim":true},Vector2.INF)
	check(st._shoulder_weight<-.86 and s.wall.peek>.97,"manual left shoulder")
	await picture("left")
	pad(JOY_BUTTON_DPAD_RIGHT)
	advance(25)
	check(not s.wall.active() and st._shoulder_weight<-.89,"release retains chosen shoulder")
	keys.tap(KEY_C)
	advance(22)
	check(st._shoulder_weight>.89,"restore shoulder")
func grab()->void:
	play(7,Vector3(.0,.0,1.1))
	var f:Dictionary=s.foes[0]
	f.pos=Vector3(.0,.0,.0);f.yaw=.0;f.dwell=3.
	advance(5)
	check(g.prompt()=="无声制服","F restrain")
	await picture("behind")
	if touch:await finger("breach")
	else:keys.tap(KEY_F)
	advance(20);await picture("restrain")
	advance(50)
	check(g.prompt()=="拖动守卫","drag ready")
	if touch:await finger("breach")
	else:keys.tap(KEY_F)
	advance(43)
	check(s.haul.active() and st.actors[0].loadout=="none" and not st.jacket.visible,"hands clear")
	await picture("grip")
	keys.key(KEY_S,true)
	for m in 43:
		advance(1)
		check(s.space.clear(f.pos) and s.space.clear(s.player.pos),"unobstructed")
	keys.key(KEY_S,false)
	await picture("drag")
	if touch:await finger("breach")
	else:keys.tap(KEY_H)
	advance(35)
	check(not s.haul.active() and f.pos.z>1. and st.actors[0].loadout=="rifle","lower")
	await picture("down")
	var lead:Dictionary=s.foes[1]
	lead.pos=Vector3(.0,.0,-4.72);lead.yaw=PI;lead.dwell=6.
	s.player.pos=Vector3(-4.,.0,1.68)
	st.yaw=-.72;st.follow=s.player.pos;st.pitch=-.16;st._redraw(.0,true)
	advance(35)
	check(s.net.caller==1 and g.sound._mode=="suspense","suspicious music")
	await picture("call")
	advance(61)
	check(s._searching and s.stats.reports==1,"searching")
	await picture("search")
func start()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and DisplayServer.get_name()!="headless":
		path=args[0];DirAccess.make_dir_recursive_absolute(path)
	if args.size()>1:tier=int(args[1])
	touch=args.has("touch")
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true
	root.add_child(g);g.set_process(false);g.sound.set_process(false)
	g.shelf.prefs.quality=tier;g.shelf.prefs.difficulty=1;g.apply()
	keys=Keys.new(g)
	play(6);advance(35)
	await picture("landing")
	# Mark the once-only tutorial as read for the rest of the run.
	g.shelf.taught.bunker=true
	await hands()
	await grab()
	play(6,Vector3(-4.,.0,1.4))
	keys.tap(KEY_Z);advance(33)
	await picture("low")
	keys.tap(KEY_J);advance(15)
	check(g.sound._mode==g.sound.SKIRMISH[6] and s.alert,"full combat music")
	await picture("rise")
	play(11,preload("res://world/layout.gd").map(11).exit+Vector3.BACK*.78)
	advance(13)
	check(g.prompt()=="扫描门禁","F scanner")
	await picture("gate")
	keys.tap(KEY_F)
	advance(2)
	check(g.mode=="result","training")
	await picture("debrief")
	g.free()
	for i in 3:await process_frame
	print("Bunker equipment and controls ",checks," checks, ",errors," failures")
	quit(int(errors>0))
