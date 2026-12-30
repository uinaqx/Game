## Test the actual presentation code at safe-area sizes without rendering the
## world. Captures outside rectangles, overlapping text, hidden tap centres.
extends SceneTree
class Dummy extends RefCounted:
	var touch:=true
	var top:=.0
	var bottom:=.0
	var left:=.0
	var right:=.0
	var cloudReady:=true
	var cloudState:=""
	var busy:=false

class Monitor extends "res://ui/screen.gd":
	var words:=[]
	var issues:=[]
	var collect:=false
	func _draw()->void:
		words.clear();issues.clear()
		super._draw()
	func note(text:String,x:float,y:float,px:int,a:int,font:Font,limit:float)->void:
		if text.is_empty():return
		var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if limit>0. and width>limit+.2:
			px=maxi(9,floori(px*limit/width))
			width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var r:=Rect2(x-width*(.5+.5*a),y-px*.416,width,px*.832)
		if not Rect2(0,0,w,h).grow(2.2).encloses(r):issues.append(["outside",text,r])
		if collect:
			for ch in text:
				if not font.has_char(ch.unicode_at(0)) and ch!=" ":issues.append(["glyph",ch,text])
		if not g.mode in ["fight","walk","work"]:
			for pair in words:
				var shared:=r.intersection(pair[1])
				if pair[0]!=text and shared.get_area()>minf(r.get_area(),pair[1].get_area())*.12:
					issues.append(["overlap",pair[0],text,r])
		words.append([text,r])
	func txt(text:String,x:float,y:float,px:int=20,col:Color=PAPER,align:int=-1,limit:float=.0,outline:int=0,display:bool=false)->void:
		super.txt(text,x,y,px,col,align,limit,outline,display)
		note(text,x,y,px,align,Serif if display else Sans,limit)
	func mono(s:String,x:float,y:float,px:=15,c:Color=WHITE,side:=-1,bound:=0.)->void:
		super.mono(s,x,y,px,c,side,bound)
		note(s,x,y,px,side,Mono,bound)
var g
var port:SubViewport
var checks:=0
var problems:={}
var total:=0
var tag:=""
var screen_count:=0
var log_enabled:=false
func _initialize()->void:start.call_deferred()
func warn(issue:String)->void:
	var key:String=g.mode+" "+issue
	if not problems.has(key):
		if problems.size()<70:print(port.size," ",tag," ",issue)
		problems[key]=0
	problems[key]+=1
	total+=1
func draw(tag1:="")->void:
	tag=g.mode+" "+tag1
	g.hud.queue_redraw()
	await process_frame
	await process_frame
	checks+=1
	for entry in g.hud.issues:warn(str(entry))
	var area:=Rect2(.0,.0,g.hud.w,g.hud.h)
	for zone in g.hud.zones:
		var k:String=zone[0]
		var r:Rect2=zone[1]
		if not area.grow(1.).encloses(r):warn("bounds "+k+" "+str(r))
		if g.hud.hit(r.get_center())!=k:warn("masked "+k+" by "+g.hud.hit(r.get_center()))
		if minf(r.size.x,r.size.y)<22.:warn("tiny "+k)
	if log_enabled:print(tag," ",g.hud.zones.size()," ",g.hud.words.size())
func view(size:Vector2i,inputs:int)->void:
	port.size=size
	g.controls.touch=inputs==1
	g.controls.pad=inputs==2
	g.shelf.host.top=.045 if inputs==1 else .0
	g.shelf.host.bottom=.052 if inputs==1 else .0
	g.shelf.host.left=.072 if inputs==1 and size.aspect()>1.4 else .0
	g.shelf.host.right=g.shelf.host.left
	g.shelf.slot={}
	g.shelf.rooftop_plus=42.2 if inputs==1 else .0
	g.shelf.trial={"time":42.2} if inputs==1 else {}
	g.shelf.watched=false
	g.shelf.seen=-1
	g.menu()
	await draw("start")
	g.shelf.watched=true
	g.shelf.seen=g.cuts.size()-1
	g.shelf.badges=127
	g.shelf.slot=g.Store.start(35)
	g.shelf.slot.at=22
	await draw("continue")
	g.shelf.slot.at=g.cuts.size()-1
	await draw("watched")
	g.overlay=[{"mode":"menu","age":.0,"page":0,"tab":0,"post":.0}]
	for mode in ["settings","library","guide","confirm","pause","journal"]:
		g.set_mode(mode)
		match mode:
			"settings":
				g.shelf.host.cloudReady=true
				await draw()
				g.shelf.host.cloudReady=false
				await draw()
			"library":
				for i in 3:
					g.tab=i;g.page=0;await draw(str(i))
					for page in range(1,g.hud.pages):g.page=page;await draw(str(i))
			"guide":
				for i in 6:g.info_page=i;await draw(str(i))
			"confirm":
				for k in ["home","coach","skip","cloud","reset"]:g.confirm_for=k;await draw(k)
			"journal":
				for j in 7:g.page=j;await draw(str(j))
			"pause":
				g.job={"done":false}
				for prev in ["fight","work","film","choice","passage"]:
					g.overlay[0].mode=prev;await draw(prev)
				g.job=null
	g.overlay.clear()
	g.purge()
	g.run=g.Store.start(123)
	g.set_mode("logs")
	for row in 7:
		g.run.choice=0
		g.rec_page=row;g.rec_total=16.
		g.archive.key=g.entry().id
		g.archive.index=row%2
		g.shelf.prefs.large=true
		await draw(str(row))
	g.archive.expanded=true
	await draw("inspect")
	g.archive.expanded=false
	g.set_mode("choice")
	g.beat=g.cuts[g.lookup["watch"]]
	await draw()
	for id in g.JOB_ORDER:
		g.beat=g.PIGEON if id=="pigeon" else g.cuts[g.lookup[id]]
		g.job_id=id;g.training=true
		g.set_mode("brief")
		await draw(id)
		if id!="roofs" and id!="skiff" and id!="gondola":
			g._create_game()
			g.work()
			for i in 30:g.job.tick(1./20.)
			await draw(id)
			g.purge()
	g.training=false
	g.set_mode("complete")
	await draw()
	g.set_mode("result")
	g.summary={"score":2,"time":120.,"faults":1,"aided":false}
	await draw()
	g.summary.lap={"route":3,"time":42.56,"splits":[7.,14.,26.,33.,42.56],"tape":""}
	g.summary.prior=g.summary.lap.duplicate(true)
	g.job={"player":{"jumps":22}}
	await draw("splits")
	g.summary.faults=0
	g.summary.prior={}
	await draw("grade")
	g.job=null
	g.set_mode("failed")
	g.beat=g.cuts[g.lookup["f10"]]
	g.beat=g.cuts[g.lookup["f02"]]
	await draw()
	g.hud.collect=false
	if checks%80<51:print("layout ",size," input ",inputs," frames ",checks," problems ",total)
func start()->void:
	var args:=Array(OS.get_cmdline_user_args())
	Engine.max_fps=0
	port=SubViewport.new()
	port.disable_3d=true
	port.size=Vector2i(390,844)
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	port.add_child(g)
	g.set_process(false)
	g.shelf.host=Dummy.new()
	var parent=g.hud.get_parent()
	g.hud.free()
	g.hud=Monitor.new()
	g.hud.g=g
	parent.add_child(g.hud)
	g.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.hud.collect=true
	var sizes:=[Vector2i(390,844),Vector2i(1280,720),Vector2i(844,390),Vector2i(768,1024),Vector2i(395,540),Vector2i(500,500),Vector2i(320,568),Vector2i(640,360),Vector2i(1080,900),Vector2i(1706,700),Vector2i(1920,1080),Vector2i(490,960),Vector2i(3840,1600)]
	if args.has("fast"):sizes.resize(4)
	for size in sizes:
		screen_count+=1
		for control in [1,0,2]:await view(size,control)
	print("Views ",screen_count," frames ",checks," issues ",total," unique ",problems.size())
	g.free()
	port.free()
	quit(0 if total==0 else 1)
