## Field photos come from pipeline/front_cards.gd. Site IDs name the photos
## and records. The number on each photo follows the story, not the site ID.
extends RefCounted
const Route=preload("res://front/routes.gd")
const BRIEF:={
	14:"穿过机翼下的火线，找回录像。",
	20:"同步狙击，为七号救护车开闸。",
	15:"松开绞盘，让救护车先过桥。",
	16:"拨通药房电话。她刚来过。",
	17:"分开车厢，查清谁签了字。",
	18:"给疏散车送电，伤员等着供氧。",
	21:"引导炮火，护送车队进入渡场。",
	22:"拦住两辆坦克，守到渡轮离岸。",
	19:"切断主天线，接通升降机。"}
const NEW_STORY:=[20,21,22]
var _photos:Array[Texture2D]=[]

func _cache()->void:
	if not _photos.is_empty():return
	for name:String in Route.IDS:_photos.append(load("res://front/cards/"+name+".webp"))

func paint(ui)->void:
	_cache()
	ui._curtain(false)
	var g=ui.g
	# Square and split-screen windows can still show three legible columns.
	var portrait:bool=ui.w<870.
	var cols:=2 if portrait else 3
	var rows:=5 if portrait else 3
	var gap:=11. if portrait or ui.mobile else 14.
	var available:=minf(ui.w-(50. if ui.tall else 102.),1212.)
	var width:float=(available-gap*(cols-1))/cols
	var header:=112. if portrait else 72. if ui.mobile else 82.
	var footer:=75. if portrait else 65. if ui.mobile else 72.
	var height:=minf(width*.82,(ui.h-header-footer-gap*(rows-1))/rows)
	var left:float=(ui.w-available)*.5
	var edge:=left+available
	var body:=height*rows+gap*(rows-1)
	var y:float=(ui.h-header-body-footer)*.5
	var head:=y+header
	var tail:=head+body
	var anchor:=y+(36. if ui.mobile and not portrait else 42.)
	ui.txt("小队行动",left,anchor,36,ui.WHITE)
	ui.line(left+164.,anchor-10.,left+164.,anchor+10.,ui.VERMILION,2.)
	ui.mono("F I E L D   O P S",left+184.,anchor+1.,14,ui.MOSS)
	ui.ring_icon("back","close",edge-28.,anchor,60.)
	var hint:="单人直接出发　/　地面行动可接手柄按 F2 双人游玩" if g.desktop else "邵宁会掩护你。任选一场，也可以从机场出发。"
	if portrait:ui.txt(hint,left,y+86.,20,ui.TEXT,-1,available,2,true)
	else:ui.txt(hint,edge-87.,anchor+1.,19,ui.TEXT,1,available-454.,2,true)
	var primary:int=g.squad_last if g.squad_last in Route.ORDER else Route.FIRST
	var difficulty:int=g.shelf.prefs.difficulty
	var best:String=Route.SET_KEY%difficulty
	var record:String="全程最佳  "+ui.format_time(g.shelf.records[best]) if g.shelf.records.has(best) else ""
	for i in Route.ORDER.size():
		var site:int=Route.ORDER[i]
		var pos:=Vector2(left+(i%cols)*(width+gap),head+(i/cols)*(height+gap))
		var key:="battle%d_%d"%[site,difficulty]
		var time:String=ui.format_time(g.shelf.records[key]) if g.shelf.records.has(key) else ""
		_photo(ui,Rect2(pos,Vector2(width,height)),site,i+1,site==primary,time)
	var bottom:=Rect2(left,tail+7.,available,footer-14.)
	var mid:=bottom.get_center().y
	var desc:String=g.DIFF[difficulty]+"难度　/　不改写主线进度"
	if portrait:
		# Nine photos and a full-size start target fill the two columns.
		var run:=Rect2(edge-width,tail-height,width,height)
		var cy:=run.get_center().y
		ui.btn("chain","从机场连打九场",run,"play",false,true,23)
		var x:=run.position.x+19.
		var line:=cy-42.
		ui.mono("01",x,line,16,ui.MOSS)
		ui.mono("%02d"%Route.ORDER.size(),run.end.x-19.,line,16,ui.MOSS,1)
		ui.line(x+28.,line,run.end.x-47.,line,ui.RULE)
		for i in range(1,Route.ORDER.size()-1):
			ui.dot(x+28.+(width-94.)*i/(Route.ORDER.size()-1),line,3.,ui.VERMILION if Route.ORDER[i] in NEW_STORY else ui.MOSS)
		ui.txt(record if record!="" else "全程单独计时",run.position.x+20.,cy+39.,18,ui.TEXT,-1,width-40.,1,true)
		ui.btn("medevac","七号车 · 剧情",Rect2(left,bottom.position.y,206.,bottom.size.y),"memory",false,true,21)
		ui.txt("独立进度",left+218.,mid,17,ui.MOSS,-1,available-408.,1,true)
	else:
		ui.btn("chain","从机场连打九场",Rect2(left,bottom.position.y,260.,bottom.size.y),"play",false,true,22)
		ui.btn("medevac","七号车 · 剧情",Rect2(left+270.,bottom.position.y,205.,bottom.size.y),"memory",false,true,21)
		if record!="":desc=desc+"　/　"+record if available>=1080. else record
		elif available<904.:desc="独立进度"
		ui.txt(desc,ui.w*.5+149.,mid,18,ui.MOSS,0,available-672.,1,true)
	ui.btn("squad_help","双人操作" if g.desktop else "小队指令",Rect2(edge-177.,bottom.position.y,177.,bottom.size.y),"guide",false,false,21)

func _photo(ui,r:Rect2,site:int,n:int,primary:bool,time:String)->void:
	var id:="op_"+str(site)
	var chosen:bool=ui._lit(id,ui.zone(id,r,primary),primary)
	var index:=site-Route.FIRST
	var image:=_photos[index]
	var extent:=image.get_size()
	var scaled:=r.size*minf(extent.x/r.size.x,extent.y/r.size.y)
	var cut:=Rect2((extent-scaled)*Vector2(.5,.18 if site==22 else .4),scaled)
	ui.draw_texture_rect_region(image,r,cut,Color.WHITE if chosen else Color(.90,.92,.93))
	var top:=r.position.y
	var end:=r.end.y
	var x:=r.position.x+15.
	var width:=r.size.x
	ui.veil(Rect2(r.position,Vector2(width,50.)),Color(ui.SMOKE,.74),true)
	ui.veil(Rect2(r.position.x,end-94.,width,94.),Color(ui.BLACK,.96),true,true)
	ui.mono("%02d"%n,x,top+22.,18,ui.WHITE)
	if site in NEW_STORY:
		for a in [x+33.,x+39.]:ui.line(a,top+28.,a+5.,top+16.,ui.VERMILION,3.)
		ui.txt("新剧情",x+54.,top+22.,17,ui.WHITE,-1,0.,2)
	if time!="":ui.mono(time,r.end.x-15.,top+22.,16,ui.WHITE,1)
	if chosen:
		ui.braces(r,ui.WHITE,17.,3.)
		ui.line(x-15.,end-8.,x-15.,end-63.,ui.VERMILION,4.)
		ui.icon("next",r.end.x-23.,end-50.,23.,ui.WHITE)
	ui.txt(Route.TITLES[index],x,end-51.,26,ui.WHITE,-1,width-50.,3)
	ui.txt(BRIEF[site],x,end-20.,18,ui.TEXT,-1,width-27.,3,true)
