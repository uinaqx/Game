extends "res://ui/paper.gd"
## Type and controls for the 200 ms shutter motif. All input shapes are
## expressed in safe-area coordinates; nothing assumes a desktop width.
const Mono=preload("res://ui/mono.ttf")
const Logo=preload("res://ui/title.svg")
const WHITE=Color("f3f0e6")
const DARK=Color("111312")
const CHARCOAL=Color("212421")
const TEXT=Color("c8c8bd")
const QUIET=Color("abb0a4")
const AMBER=Color("dbd3b9")
const MOSS=Color("b1c4a6")
const ALERT=Color("e9675b")
const RULE=Color("c8ccb83f")
const OXBLOOD=Color("a9423e")
const VERMILION=Color("dc7162")
const SMOKE=Color("0a0e0d")
const BLACK=Color.BLACK
const WEAPONS={"knife":"战术刀","pistol":"手枪","rifle":"突击步枪","sniper":"狙击步枪",
	"shotgun":"霰弹枪","smg":"冲锋枪","lmg":"轻机枪"}
const PAGESIZE:=6
var pages:=1
var foot_y:=0.
var _icon_anchor:=Vector2.ZERO
var _stats:=[]
func mono(s:String,x:float,y:float,px:=15,c:Color=WHITE,side:=-1,bound:=0.)->void:
	var dx:=Mono.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if bound>0. and dx>bound:
		px=maxi(10,int(px*bound/dx))
		dx=Mono.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	x-=dx*(1.+float(side))*.5
	draw_string(Mono,Vector2(x,y+(Mono.get_ascent(px)-Mono.get_descent(px))*.5),s,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,c)
func vert(s:String,x:float,y:float,bound:float,size:int,leading:float,c:Color=TEXT,n:=2,center:=false,body:=true)->float:
	var ss:=wrapped(s,bound,size)
	while ss.size()>n and size>13:
		size-=1
		ss=wrapped(s,bound,size)
	for a in ss:
		txt(a,x,y,size,c,0 if center else -1,bound,0,body)
		y+=leading
	return y
# Gradual local contrast, no rectangular plate or bevel obscuring the scene.
var _feathers:Dictionary={}
func _feather(edge:bool)->ImageTexture:
	if _feathers.has(edge):return _feathers[edge]
	# Two tiny alpha ramps replace the repeated polygon meshes formerly
	# assembled per label. Generate them once in memory in the native HUD.
	var img:=Image.create_empty(64,32,false,Image.FORMAT_RGBA8)
	for j in 32:
		var vertical:=1.-smoothstep(.29,1.,absf(float(j)/15.5-1.))
		for i in 64:
			var x:=float(i)/63.
			var fade:=1.-smoothstep(.62 if edge else .51,1.,x if edge else absf(2.*x-1.))
			img.set_pixel(i,j,Color(1.,1.,1.,fade*vertical))
	var tex:=ImageTexture.create_from_image(img)
	_feathers[edge]=tex
	return tex
func _shade_at(r:Rect2,strength:float=.56,edge:bool=false)->void:
	var x:=left if edge else r.position.x-29.
	var width:=r.end.x+29.-x
	if width<=0. or strength<=0.:return
	draw_texture_rect(_feather(edge),Rect2(x,r.position.y-22.,width,r.size.y+44.),false,Color(BLACK,strength))
func slat(r:Rect2,tint:Color,bite:=11.)->void:
	var p:=r.position
	var z:=r.end
	draw_colored_polygon([p,Vector2(z.x-bite,p.y),Vector2(z.x,p.y+bite),z,Vector2(p.x+bite,z.y),Vector2(p.x,z.y-bite)],tint)
func braces(r:Rect2,c:Color=AMBER,d:=11.,thick:=2.)->void:
	for i in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
		var p:Vector2=r.get_center()+r.size*.5*i
		draw_polyline(PackedVector2Array([p-Vector2(d*i.x,0.),p,p-Vector2(0.,d*i.y)]),c,thick,true)
# Mind the difference between the hit rectangle and what is drawn. Targets
# retain their full area even when only a glyph or a word is visible.
func _lit(id:String,hovered:bool,primary:=false)->bool:
	if hovered:return true
	if not primary or selected!="" and not using_keys:return false
	return not using_keys or focused=="" or focused==id

func _marker(r:Rect2,bright:=true)->void:
	var y:=r.get_center().y
	var x:=r.position.x
	var d:=minf(16.,r.size.y*.255)
	var length:=minf(r.size.x,320.)
	blend(Rect2(x,y-d*1.39,length,d*2.78),Color(WHITE,.084 if bright else .04),Color(WHITE,0.),false)
	line(x,y-d,x,y+d,VERMILION if bright else OXBLOOD,3.)

func _glyph(key:String,x:float,y:float,sz:float,tint:Color)->void:
	icon(key,x+.6,y+1.4,sz+1.,Color(BLACK,.68))
	icon(key,x,y,sz,tint)

func ring_icon(id:String,s:String,x:float,y:float,sz:=48.,col:Color=WHITE,primary:=false)->void:
	var r:=Rect2(x-sz*.5,y-sz*.5,sz,sz)
	var hot:=zone(id,r,primary)
	var bright:bool=hot or id!="" and g.controls.active.values().has(id)
	if bright:line(x-sz*.19,y+sz*.356,x+sz*.19,y+sz*.356,VERMILION,2.4)
	var d:=sz*(.542 if bright else .474)
	_glyph(s,x,y,d,WHITE if bright else col)

func btn(id:String,s:String,r:Rect2,ico:="",focus:=false,warm:=false,size:=22,right_text:="")->void:
	var hot:=_lit(id,zone(id,r,focus),focus)
	var fg:=WHITE if hot else (AMBER if warm else TEXT)
	var x:=r.position.x
	var y:=r.get_center().y
	var gap:=minf(19.,r.size.x*.08)
	if hot:_marker(r)
	if ico!="":
		var z:=minf(size*1.07,r.size.y*.49)
		_glyph(ico,x+gap+z*.5,y,z,WHITE if hot else MOSS)
		gap+=z+14.
	var margin:=12.
	if right_text!="":
		mono(right_text,r.end.x-15.,y,16,WHITE if hot else QUIET,1,62.)
		margin=82.
	elif hot and r.size.x>245. and ico!="":
		icon("next",r.end.x-24.,y,21.,MOSS)
		margin=52.
	if ico!="" or right_text!="":
		txt(s,x+gap,y,size,fg,-1,r.size.x-gap-margin,2,not hot and not warm)
	else:
		txt(s,r.get_center().x,y,size,fg,0,r.size.x-18.,2)
		if not hot:line(r.get_center().x-21.,y+size*.84,r.get_center().x+21.,y+size*.84,OXBLOOD if warm else RULE,1.7)

func chip(id:String,label:String,ico:String,r:Rect2,chosen:=false)->void:
	var hot:=zone(id,r)
	var fg:=WHITE if hot or chosen else TEXT
	var x:=r.get_center().x
	var y:=r.get_center().y
	var size:=mini(22,int(r.size.y*.412))
	var area:=minf(measure(label,size),r.size.x-(42. if ico!="" else 12.))
	var span:=area*.5+(16. if ico!="" else .0)
	if ico!="":
		_glyph(ico,x-span+9.,y,size*1.05,fg if hot else MOSS)
		txt(label,x+14.,y,size,fg,0,r.size.x-42.,2)
	else:txt(label,x,y,size,fg,0,r.size.x-14.,2)
	var base:=y+minf(size*.98,r.size.y*.395)
	if chosen or hot:line(x-span,base,x+span,base,VERMILION if hot else MOSS,2.5)
	elif g.mode not in ["library","guide","journal"]:line(x-span,base,x+span,base,Color(WHITE,.37),1.15)
func rule(r:Rect2)->void:draw_rect(r,Color(WHITE,.12))
func stamp(x:float,y:float,sz:float,col:Color=AMBER)->void:
	var c:=Color(col,.34)
	var n:=sz*.8
	line(x-n,y,x+n,y,c,1.4)
	line(x,y-n,x,y+n,c,1.4)
	for i in range(-2,3):
		var u:=i*sz*.212
		var a:float=[.68,.96,.39,.62,.29][i+2]
		line(x+u,y-a*sz*.55,x+u,y+a*sz*.55,col,sz*.091)
func watermark(x:float,y:float,amount:float,col:Color)->void:
	stamp(x,y,22.,col)
	mono("ZERO  POINT  TWO",x+28.,y,14,col)
	line(x+176.,y,x+amount,y,Color(col,.40),1.4)
func title_art(pos:Vector2,width:float,tint:Color=WHITE)->void:
	var height:=width*470./2000.
	# The lower part of the type trails by two tenths of a second.
	var sections:=[0.,.552,.587,.599,1.]
	for i in 4:
		if i==2:continue
		var y:float=sections[i]
		var length:float=sections[i+1]-y
		var err:=width*(.019 if i==1 else (-.006 if i==3 else .0))
		var part:=Rect2(pos.x+err,pos.y+height*y,width,height*length)
		var clip:=Rect2(0.,470.*y,2000.,470.*length)
		draw_texture_rect_region(Logo,part,clip,tint,false,false)
	var l:=pos.x+width*.495
	var header:=pos.y+height*.952
	draw_rect(Rect2(l,header,width*.207,height*.041),OXBLOOD if g.mode=="menu" else AMBER)
func noise(level:float=.06)->void:
	# Static cut marks only, no moving noise over the story or the pause menu.
	for i in range(6):
		var x:=w-17.
		line(x-7.,h*.5-45.+18.*i,x-7.,h*.5-43.+18.*i,Color(WHITE,level),2.)
func hud_button(id:String,label:String,r:Rect2,accent:=false)->void:
	var hot:=zone(id,r)
	var mid:=r.get_center()
	var half:=minf(measure(label,19)*.5,r.size.x*.425)
	txt(label,mid.x,mid.y,19,WHITE if hot else MOSS if accent else WHITE,0,r.size.x-12.,3)
	line(mid.x-half,mid.y+17.,mid.x+half,mid.y+17.,VERMILION if hot else MOSS if accent else RULE,2. if hot or accent else 1.)

func _curtain(exposed:bool)->void:
	# Keep the live scene in view, even when pausing in the middle of a shot.
	var lift:=.0 if g.shelf.prefs.reduced else .045*(1.-smoothstep(.0,.21,g.age))
	draw_rect(frame,Color(SMOKE,(.34 if exposed and not tall else .836)-lift))
	veil(Rect2(left,top,frame.size.x,frame.size.y),Color(SMOKE,.92 if exposed else .71))
	veil(Rect2(left,top,frame.size.x,frame.size.y*.47),Color(SMOKE,.37),true)
	veil(Rect2(left,bottom-frame.size.y*.42,frame.size.x,frame.size.y*.42),Color(SMOKE,.41),true,true)

func pane(title:String,english:String,dims:=Vector2(1000,612),can_back:=true)->Rect2:
	var narrow:bool=g.mode in ["pause","library"]
	_curtain(narrow)
	var width:=minf(w-114.,dims.x)
	var height:=minf(h-(24. if mobile else 48.),dims.y)
	var x:=(w-width)*.5
	if narrow:x=minf(x,maxf(w*.087,(w-1280.)*.5))
	if tall:
		width=minf(w-76.,740.)
		height=minf(h-74.,1095.)
		x=(w-width)*.5
	var y:=(h-height)*.5
	var r:=Rect2(x,y,width,height)
	var px:=44 if tall else 39
	var mid:=y+34.
	txt(title,x-2.,mid,px,WHITE,-1,width-140.)
	var ex:=x+measure(title,px)+24.
	line(ex,mid-10.,ex,mid+10.,OXBLOOD,2.5)
	mono(english,ex+17.,mid+1.,15,MOSS,-1,r.end.x-ex-92.)
	if can_back:ring_icon("back","close",w-(52. if tall else 55.),mid,66. if mobile else 55.)
	return r
func _counter(c:int,b:int,xx:float,yy:float,d:float)->void:
	mono("%02d / %02d"%[c,b],xx,yy,15,TEXT,1,d)
func _pager(r:Rect2,total:int,per:=PAGESIZE)->void:
	pages=maxi(1,ceili(total/float(per)))
	g.page=clampi(g.page,0,pages-1)
	if pages<2:return
	var center:=r.get_center()
	var y:=r.end.y-28.
	var span:=92. if mobile else 80.
	var sz:=62. if mobile else 48.
	ring_icon("page_prev","back",center.x-span,y,sz)
	ring_icon("page_next","next",center.x+span,y,sz)
	mono("%02d / %02d"%[g.page+1,pages],center.x,y,17,WHITE,0)
func progress(p:Vector2,width:float,t:float,c:Color,sz:=4.)->void:
	draw_rect(Rect2(p,Vector2(width,sz)),Color(WHITE,.16))
	if t>0.:draw_rect(Rect2(p,Vector2(width*clampf(t,0.,1.),sz)),c)
func _title_link(id:String,label:String,ico:String,r:Rect2,score:="")->void:
	var main:=id=="start"
	var hot:=_lit(id,zone(id,r,main),main)
	var x:=r.position.x
	var y:=r.get_center().y
	var size:=32 if main else 22
	if tall:size+=4
	var z:=size*.95
	if hot:_marker(r)
	var accent:=WHITE if hot or main else MOSS
	_glyph(ico,x+29.,y,z,accent)
	txt(label,x+58.,y,size,WHITE if hot or main else TEXT,-1,r.size.x-66.-(72. if score else 0.),2,not main and not hot)
	if score!="":
		mono(score,r.end.x-15.,y,17,MOSS,1,61.)
	elif main and hot and not mobile:
		var key:="A" if pad else "ENTER"
		var right_edge:=r.end.x-23.
		var base:=x+measure(label,size)+81.
		var end:=right_edge-(27. if pad else 67.)
		if end>base:blend(Rect2(base,y,end-base,1.2),Color(TEXT,.39),Color(TEXT,.05),false)
		mono(key,right_edge,y,15,AMBER,1)

func _menu()->void:
	var active:bool=g.has_run()
	var final:bool=not active and not g.shelf.slot.is_empty()
	var paired:bool=active or g.shelf.watched
	var width:=minf(w*.352,493.) if not tall else minf(w-112.,564.)
	var x:=maxf(57.,w*.078) if not tall else (w-width)*.5
	var title_y:=maxf(94.,h*.5-213.) if not tall else minf(h*.484,h-547.)
	var heading:=title_y+width*.235
	if tall:
		veil(Rect2(left,title_y-142.,frame.size.x,bottom-title_y+142.),Color(SMOKE,.98),true,true)
		veil(Rect2(left,title_y-154.,frame.size.x,365.),Color(SMOKE,.6),true,true)
		draw_rect(Rect2(left,title_y+211.,frame.size.x,bottom-title_y-211.),Color(SMOKE,.6))
	else:
		veil(Rect2(left,top,w*.612-left,frame.size.y),Color(SMOKE,.942))
	veil(Rect2(left,top,frame.size.x,137.),Color(SMOKE,.56),true)
	veil(Rect2(left,bottom-162.,frame.size.x,162.),Color(SMOKE,.89),true,true)
	# Small tools in the clear upper edge. Reserve the same generous touch
	# sizes as the larger controls used to have.
	var by:=45. if not tall else 51.
	var button:=66. if mobile else 51.
	var gutter:=button+6.
	var anchor:=w-(55. if tall else 62.)
	for i in 3:
		var which:String=["settings","mute","fullscreen"][i]
		var s:String=["gear","sound" if g.shelf.prefs.sound else "mute","expand"][i]
		ring_icon(which,s,anchor-i*gutter,by,button)
	if g.desktop:
		var quit_x:=anchor-2.*gutter-button*.5-151.
		var quit:=Rect2(quit_x,by-button*.5,128.,button)
		var over:=zone("quit_game",quit)
		if over:_marker(quit)
		_glyph("exit",quit_x+20.,by,21.,WHITE)
		txt("退出游戏",quit_x+41.,by,17,WHITE,-1,82.,2,true)
		line(quit.end.x+14.,by-10.,quit.end.x+14.,by+10.,Color(WHITE,.32))
	# One short accent is shared by the wave mark and the lower edge of 二.
	var label_y:=title_y-26.
	stamp(x+13.,label_y,19.,VERMILION)
	mono("Z E R O   P O I N T   T W O",x+45.,label_y,14,TEXT)
	title_art(Vector2(x-6.,title_y),width)
	var caption:="港北行动    /    02:17" if not active else "断点  /  "+_checkpoint_name()
	txt(caption,x+1.,heading+29.,20 if not tall else 23,TEXT,-1,width,2,true)
	var start_y:=heading+(78. if tall else 65.)
	var rw:=minf(438.,maxf(350.,width)) if not tall else width
	var dh:=minf(78. if tall else 55.,(h-start_y-(82. if tall else 69.))/4.25)
	var main_h:=dh*1.23
	_title_link("start","继续行动" if active else ("重启行动" if final else "开始行动"),"play",Rect2(x,start_y,rw,main_h))
	var y:=start_y+main_h+4.
	var secondary:=rw*.50 if paired or tall else rw
	_title_link("library","独立训练","target",Rect2(x,y,secondary,dh))
	if paired:
		_title_link("guide","操作指南","guide",Rect2(x+secondary,y,secondary,dh))
		y+=dh
		_title_link("chapters","章节回放","archive",Rect2(x,y,secondary,dh))
		_title_link("new" if active else "view","重新开始" if active else "重看片尾","retry",Rect2(x+secondary,y,secondary,dh))
	elif tall:
		_title_link("guide","操作指南","guide",Rect2(x+secondary,y,secondary,dh))
	else:
		y+=dh
		_title_link("guide","操作指南","guide",Rect2(x,y,rw,dh))
	y+=dh
	_title_link("range","射击训练","rifle",Rect2(x,y,rw*.5,dh))
	_title_link("operations","小队行动","signal",Rect2(x+rw*.5,y,rw*.50,dh))
	if not tall:
		mono("00:00:00.200",x,h-39.,14,QUIET)
		for i in 19:
			var d:=10. if i%6==0 else 5.
			var sx:=x+125.+i*6.
			line(sx,h-39.-d*.5,sx,h-39.+d*.5,Color(AMBER,.78 if i%6==0 else .35),1.5)
		_glyph("headphones",w-194.,h-39.,21.,TEXT)
		txt("建议佩戴耳机",w-171.,h-39.,16,TEXT,-1,145.,2,true)
	else:
		_glyph("headphones",w*.5-83.,h-46.,24.,TEXT)
		txt("建议佩戴耳机",w*.5+17.,h-46.,20,TEXT,0)
func _checkpoint_name()->String:
	if g.shelf.slot.is_empty():return ""
	if not g.shelf.slot.get("tutorial",{}).is_empty():return "基础训练  %d / 8"%mini(8,int(g.shelf.slot.tutorial.step)+1)
	var b:Dictionary=g.cuts[int(g.shelf.slot.at)]
	return b.get("place",b.get("title",b.get("tag","") if b.get("tag","")!="" else (["港北","移动指挥舱","地下堡垒","密室","指挥舱"][int(b.chapter)])))
