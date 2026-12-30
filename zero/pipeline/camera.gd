## Production engine capture. The time trial feeds keyboard events through
## the normal input parser. The story trailer is an edit of live encounters.
extends SceneTree
const Pilot=preload("../tests/pilot.gd")
const Line=preload("../tests/line.gd")
const Gunplay=preload("../tests/trigger.gd")
const DT:=1./30.
const TRIAL_FRAMES:=1560
const TRAILER=[
	["habit",86,0.],
	["failure",185,3.98],
	["f00",114,0.],
	["holdfire",74,.38],
	["f02",103,.7],
	["service_stair",61,0.],
	["roofs",178,5.8],
	["f05",145,.9],
	["pin",52,.81],
	["slash",41,.14],
	["jam",172,.05],
	["strike",16,0.],
	["return",37,0.],
	["awake",80,0.],
	["explain",179,0.],
	["kit",63,.9],
	["skiff",176,8.],
	["f06",120,.37],
	["splinter",46,.31],
	["reload",74,.76],
	["grip",79,0.],
	["gondola",70,3.],
	["bells",57,1.3],
	["mirrors",63,.0],
	["f10",94,.98],
	["wire",93,2.18],
	["iris",99,1.29],
	["endcard",143,0.]]
const STORY=[["failure","return"],["awake","call"],["approach","credits"]]
var g
var line
var frame:=-1
var reel:=""
var preview:=false
var output:=""
var started:=false
var count:=-1
var card
var pos:=-1
var origin:=0
var ending:=false
var last_caption:=""
var log_name:=""
var edit_log:FileAccess
# A recording borrows the release HUD's subtitles, scene banners, alert and
# source labels. Navigation is hidden only in this external movie rig.
class Screening extends "res://ui/screen.gd":
	func _film_buttons()->void:pass
	func ring_icon(_id:String,_s:String,_x:float,_y:float,_sz:=48.,_col:Color=WHITE,_primary:=false)->void:pass
	func btn(_id:String,_s:String,_r:Rect2,_ico:="",_focus:=false,_warm:=false,_size:=22,_right_text:="")->void:pass
	func chip(_id:String,_label:String,_ico:String,_r:Rect2,_chosen:=false)->void:pass
	func hud_button(_id:String,_label:String,_r:Rect2,_accent:=false)->void:pass
	func txt(message:String,x:float,y:float,px:int=20,col:Color=PAPER,align:int=-1,limit:float=0.,outline:int=0,display:bool=false)->void:
		if message.begins_with("空格  继续"):return
		super.txt(message,x,y,px,col,align,limit,outline,display)
var chapter:=0
var offset:=0
var _points={}
var _trail={}
var _quota:=-1
var _last:=""
var _style:=2
var _fail:=false

class EndTitle extends "res://ui/console.gd":
	var age:=0.
	func _draw()->void:
		fit()
		blend(frame,Color("07121cf0"),Color("06101810"),false)
		blend(Rect2(left,bottom-h*.5,frame.size.x,h*.5),Color(DARK,.0),Color(DARK,.76))
		var x:=w*.083
		var span:=w*(.455+smoothstep(.0,4.,age)*.011)
		var y:=h*.402
		watermark(x+12.,y-29.,span-22.,AMBER)
		title_art(Vector2(x-4.,y),span)
		var slug_y:=y+span*.235+44.
		txt("战神计划     /     港北行动",x+2.,slug_y,22,WHITE,-1,span,2,true)
		for i in 16:
			draw_rect(Rect2(x+i*7.,h-68.,3 if i%4==0 else 1.3,12.),Color(AMBER,.76 if i%4==0 else .32))
		mono("00:00:00.200",x+124.,h-62.,14,TEXT)

func _initialize()->void:begin.call_deferred()
func begin()->void:
	var args:=OS.get_cmdline_user_args()
	output=args[0]
	reel=args[1]
	preview="check" in args
	if args.size()>=3 and args[2].is_valid_int():_style=int(args[2])
	DirAccess.make_dir_recursive_absolute(output)
	if args.size()>=5 and args[3].is_valid_int() and args[4].is_valid_int():
		offset=int(args[3]);_quota=int(args[4])
	seed(20354)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	root.add_child(g)
	g.set_process(false)
	if "remix" in args:
		# Exercise the actual mixer and all input, timing and scene changes
		# again. The original frame-accurate video stream is kept.
		root.disable_3d=true
		g.hud.hide()
	g.shelf.prefs.quality=_style
	g.shelf.prefs.difficulty=1
	g.shelf.prefs.sound=not preview
	g.shelf.prefs.auto=true
	g.shelf.prefs.voice=4
	g.shelf.prefs.effects=4
	g.shelf.prefs.music=3
	g.apply()
	g.sound._rng.seed=1235
	g.sound.unlock()
	g.controls.touch=false
	g.controls.pad=false
	g.run=g.Store.start(5431)
	g.run.choice=0
	var overlay:=CanvasLayer.new()
	root.add_child(overlay)
	overlay.layer=3
	card=EndTitle.new()
	card.g=g
	card.hide()
	overlay.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if reel=="trial":
		g.shelf.prefs.quality=0
		var record_path:=output+"/record.json"
		if not FileAccess.file_exists(record_path):
			printerr("Run tests/trial.gd with this capture directory first.")
			quit(1);return
		assert(g.shelf.read(FileAccess.get_file_as_string(record_path)))
		g.shelf.prefs.quality=_style
		g.apply()
		g.practice("roofs")
		count=TRIAL_FRAMES
	elif reel=="range":
		line=Gunplay.new(g)
		count=Gunplay.DURATION
		for i in Gunplay.STILLS:_points[i]=true
	elif reel=="trailer":
		g.fresh()
		count=0
		for cut in TRAILER:
			_trail[count]=cut[0]
			for u:float in [.15,.52,.89]:_points[count+roundi((cut[1]-1)*u)]=true
			count+=cut[1]
	elif reel.begins_with("story"):
		chapter=reel.right(1).to_int()
		var board:Node=g.hud.get_parent()
		g.hud.free()
		g.hud=Screening.new()
		g.hud.g=g
		board.add_child(g.hud)
		g.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		g.shelf.watched=true
		g.shelf.seen=g.cuts.size()-1
		g._replay(g.lookup[STORY[chapter][0]],true)
		count=22000
	else:
		quit(1)
		return
	if reel!="trial":
		edit_log=FileAccess.open(output+"/"+reel+".jsonl",FileAccess.WRITE)
	if _quota>0:count=mini(count,offset+_quota)
	print("Planned ",reel," ",root.size," ",count," frames 30fps  q",_style)
	if offset>0:
		g.sound.volumes(0.,0.,0.)
		for j in offset:play(j)
		g.sound.cut_fx();g.apply()
	frame=offset
	if preview:
		while frame<count:
			play(frame)
			if frame==offset or frame==count-1 or _points.has(frame) or (reel=="trial" and frame in [51,99,142,169,206,257,415,455,576,604,648,711,879,991,1066,1138,1401,1482]):
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s-%05d.jpg"%[output,reel,frame],.94)
			frame+=1
		finish()
		for i in 3:await RenderingServer.frame_post_draw
		quit(int(_fail));return
	started=true
func _process(_dt:float)->bool:
	if preview or not started:return false
	if frame>=count:
		if not ending:finish()
		return true
	play(frame)
	if frame%90==0:print("Frame ",frame," ",g.mode," ",g.beat.get("id",""))
	frame+=1
	return false
func finish()->void:
	ending=true
	if reel=="range" and _quota<0:_fail=not line.finish()
	if edit_log:
		edit_log.store_line(JSON.stringify([frame, "end", "", "", ""]))
		edit_log.close()
	for node in g.sound.get_children():
		if node is AudioStreamPlayer:node.stop()
	g.purge()
	g.free()
	print("Finished ",reel," ",frame-offset," frames",(" ERROR" if _fail else ""))
func play(n:int)->void:
	if reel=="trial":trial(n)
	elif reel=="range":line.play(n)
	elif reel=="trailer":trailer(n)
	else:story(n)
	if edit_log:caption(n)

func caption(n:int)->void:
	var uid:=""
	var role:=""
	var words:=""
	var code:String=g.beat.get("id","menu")
	if reel=="trailer" and card.visible:code="endcard"
	if g.mode=="film" and not g.film.line.is_empty():
		uid=g.film.line.uid;role=g.film.line.who;words=g.film.line.text
	elif g.mode=="film" and g.hud.SFX_LABEL.has(code):
		var bounds:Array=g.hud.SFX_LABEL[code]
		if g.film.elapsed>=bounds[0] and g.film.elapsed<=bounds[1]:
			uid="@"+code;words=bounds[2]
	elif g.mode=="film" and code=="trigger" and g.film.elapsed<1.6:
		uid="@target";words="【高危预警：手持式自毁引爆器！立刻击毙！】"
	elif g.mode=="logs":
		code+="/"+g.entry().id
		if g.rec_row>=0:
			var log_row:Dictionary=g.entry().lines[g.rec_row]
			uid=log_row.uid;role=log_row.who;words=log_row.text
	var state:=code+" "+uid
	if last_caption!=state:
		edit_log.store_line(JSON.stringify([n,code,uid,role,words]))
		edit_log.flush()
		last_caption=state
func trial(n:int)->void:
	if n==67:
		g.action("launch")
		line=Line.new(g.controls,g.job,true)
	if n>=67 and n<207:
		line.key(KEY_SPACE,n>=77 and n<99 or n>=128 and n<145 or n>=178 and n<181)
		line.key(KEY_RIGHT,n<83)
		line.key(KEY_LEFT,n>=99 and n<115)
		line.key(KEY_A,n>=98 and n<112 or n>=131 and n<146)
		line.key(KEY_D,n>=113 and n<130 or n>=156 and n<166)
		line.key(KEY_S,n>=159 and n<183)
		line.key(KEY_W,n>=113 and n<143)
	if n==207:
		g.action("retry")
		line=Line.new(g.controls,g.job,true)
	if n>=219 and g.mode=="work" and not g.job.done:line.step(DT)
	g.advance(DT)
	if n==count-1 and _quota<0:
		print("Trial: ",g.job.elapsed," ",g.job.player.jumps," jumps ",g.job.mistakes," falls ",g.job.race.marks)
		_fail=g.mode!="result" or not g.new_best or g.job.player.jumps!=22 or g.job.mistakes>0
func _load_cut(index:int)->void:
	var cut:Array=TRAILER[index]
	var id:String=cut[0]
	var seek:float=cut[2]
	if id=="endcard":
		g.menu()
		g.hud.hide()
		card.show()
		g.sound.scene("title")
		return
	g.run=g.Store.start(5431)
	g.run.choice=0
	g._pilot=Pilot.new()
	g.enter(g.lookup[id])
	if g.mode=="film":
		if seek>0.:
			g.film.sample(seek,false)
			g.film.spoken=false
			g.age=seek
	elif g.mode=="passage":
		g.controls.keys[KEY_W]=true
	elif g.mode in ["brief","fight","work"]:
		if g.mode=="brief":g.work()
		if id=="roofs":line=Line.new(g.controls,g.job,true)
		if id=="skiff":g.coach=true
		var volume:float=g.sound._effects
		g.sound._effects=0.
		for j in roundi(seek/DT):
			_input_for(id,j)
			g.advance(DT)
		g.sound._effects=volume
		g.sound.cut_fx()
		g.guide_timer=.0
func _input_for(id:String,n:int)->void:
	if g.mode!="work" or g.job.done:return
	if id=="skiff":return
	if id=="roofs":line.step(DT)
	elif id=="mirrors":
		if n in [6,19,29,41,54]:g.work_command(str([5,4,1,2,6][[6,19,29,41,54].find(n)]))
	elif n%4==0:
		var cmd:String=g.job.pilot()
		if cmd!="":g.work_command(cmd)
func trailer(n:int)->void:
	if _trail.has(n):
		pos+=1
		origin=n
		_load_cut(pos)
	var cut:Array=TRAILER[pos]
	var local:=n-origin
	if cut[0]=="endcard":
		g.advance(DT)
		card.age=g.age
		card.modulate.a=smoothstep(.0,.34,g.age)
		card.queue_redraw()
	else:
		_input_for(cut[0],local+roundi(cut[2]/DT))
		g.advance(DT)
		if _points.has(n):
			var pose:String=g.fight.sim.player.action if g.mode=="fight" else (g.film.line.get("uid","") if g.mode=="film" else "")
			print(n," ",cut[0]," ",g.beat.id," ",pose)
			if cut[0]!=g.beat.id:_fail=true

func story(n:int)->void:
	var edit:Array=STORY[chapter]
	var cut:String=g.beat.id
	if cut!=_last:
		_last=cut
		print("Story ",n," ",cut)
		if g.mode=="film":_points[n+floori(g.film.length*.57/DT)]=true
	if g.mode=="logs" and log_name!=g.entry().id:
		log_name=g.entry().id
		for u:float in [.23,.73]:
			_points[n+floori(g.rec_total*u/DT)]=true
	if cut==edit[1]:
		var limit:float=g.film.length if g.mode=="film" else (14.2 if g.mode=="credits" else g.beat.span)
		if g.age+DT+.00001>=limit:
			count=n+1
			return
	g.advance(DT)
	if not g.theatre or g.mode not in ["film","logs","credits","black"]:
		printerr("FAILED unexpected screening exit ",g.mode," ",cut)
		_fail=true
		count=n+1
