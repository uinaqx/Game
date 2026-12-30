## Six independently selectable operations. The photos are rendered in the
## same Godot worlds by pipeline/front_cards.gd and have no online dependency.
extends RefCounted
const Route=preload("res://front/routes.gd")
const SUB:=[
	"穿过机翼下的火线，找回一段录像。","让桥上的救护车先过。","拨通药房的电话。她刚来过。",
	"钻过停摆的列车，查清谁签了字。","有人等着这辆车供氧。","天线停下来，电梯才能动。"]
const PLATE:=["A07","S02","M16","T03","G04","R02"]
var _photos:Array[Texture2D]=[]

func _cache()->void:
	if not _photos.is_empty():return
	for name:String in Route.IDS:_photos.append(load("res://front/cards/"+name+".webp"))

func paint(ui)->void:
	_cache()
	var g=ui.g
	var narrow:bool=ui.tall
	ui._curtain(false)
	var margin:=33. if narrow else 67.
	var available:=minf(ui.w-2.*margin,1176.)
	var rows:=3 if narrow else 2
	var cols:=2 if narrow else 3
	var gutter:=11. if narrow else 16.
	var width:float=(available-gutter*(cols-1))/cols
	var height:float=minf(width*.808,(ui.h-(267. if narrow else 238.)-gutter*(rows-1))/rows)
	var head:=158. if narrow else 141.
	var body:=height*rows+gutter*(rows-1)
	var left:float=(ui.w-available)*.5
	var y:float=maxf(20.,(ui.h-head-body-63.)*.5)
	var edge:=left+available
	ui.txt("小队行动",left,y+25.,39,ui.WHITE)
	ui.line(left+176.,y+16.,left+176.,y+36.,ui.VERMILION,2.)
	ui.mono("F I E L D   O P S",left+197.,y+27.,14,ui.MOSS)
	ui.ring_icon("back","close",edge-24.,y+25.,54.)
	var note:="键鼠单人  /  进入战场后按 F2，手柄接管邵宁" if g.desktop else "邵宁会掩护你。选一处出发，也可以六场连打。"
	ui.txt(note,left,y+78.,19 if narrow else 18,ui.TEXT,-1,available,2,true)
	var bar:=Rect2(left,y+head-45.,available,39.)
	ui.line(left,bar.position.y,edge,bar.position.y,ui.RULE)
	var best:String="battleSet_%d"%g.shelf.prefs.difficulty
	if g.shelf.records.has(best):
		ui.txt("全程最佳　"+ui.format_time(g.shelf.records[best]),left,bar.get_center().y,17,ui.MOSS,-1,available*.43)
	else:ui.txt("难度　"+g.DIFF[g.shelf.prefs.difficulty],left,bar.get_center().y,17,ui.MOSS)
	ui.txt("独立训练不会改写主线进度",edge,bar.get_center().y,16,ui.MOSS,1,available-125.,2,true)
	var primary:int=clampi(g.squad_last-14,0,5)
	for i in 6:
		var x:float=left+(i%cols)*(width+gutter)
		var top:float=y+head+(i/cols)*(height+gutter)
		var rect:=Rect2(x,top,width,height)
		var id:="op_"+str(i+14)
		var chosen:bool=ui._lit(id,ui.zone(id,rect,i==primary),i==primary)
		var image:=_photos[i]
		var extent:=image.get_size()
		var scaled:=rect.size*minf(extent.x/width,extent.y/height)
		var cut:=Rect2((extent-scaled)*.5,scaled)
		ui.draw_texture_rect_region(image,rect,cut,Color.WHITE if chosen else Color(.81,.84,.85))
		ui.veil(Rect2(x,top,width,height*.39),Color(ui.SMOKE,.7),true)
		ui.veil(Rect2(x,top+height*.30,width,height*.70),Color(ui.BLACK,.97),true,true)
		var tag:="battle%d_%d"%[i+14,int(g.shelf.prefs.difficulty)]
		ui.mono("%02d   /   %s"%[i+1,PLATE[i]],x+16.,top+22.,15,ui.WHITE)
		if g.shelf.records.has(tag):
			ui.mono(ui.format_time(g.shelf.records[tag]),x+width-15.,top+22.,15,ui.WHITE,1)
		if chosen:
			ui.line(x,top+2.,x+width,top+2.,ui.MOSS,3.)
			ui.line(x,rect.end.y-1.,x+width,rect.end.y-1.,ui.MOSS,3.)
			ui.icon("next",rect.end.x-24.,rect.end.y-48.,24.,ui.WHITE)
		ui.txt(Route.TITLES[i],x+16.,rect.end.y-52.,24 if narrow else 25,ui.WHITE,-1,width-50.,3)
		ui.txt(SUB[i],x+16.,rect.end.y-21.,16 if narrow else 17,ui.TEXT,-1,width-25.,3,true)
	var bottom:=y+head+body+9.
	var half:=minf(275.,available*.53)
	ui.btn("chain","从机场连打六场",Rect2(left,bottom,half,51.),"play",false,false,21)
	ui.btn("squad_help","双人操作" if g.desktop else "小队指令",Rect2(edge-minf(half,201.),bottom,minf(half,201.),51.),"guide",false,false,20)
