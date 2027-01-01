## Logical coordinates and shared text primitives. Rendered at native resolution.
extends Control
const Icons=preload("res://ui/icons.gd")
const Sans=preload("res://ui/body.otf")
const Serif=preload("res://ui/display.otf")
const INK=Color("102c39")
const NIGHT=Color("081b28")
const DEEP=Color("173e49")
const RUST=Color("c7442d")
const RED=Color("f25a39")
const CORAL=Color("ff8057")
const GOLD=Color("ffd477")
const PAPER=Color("fff3d5")
const PALE=Color("f0e3be")
const IVORY=Color("fffaf0")
const MINT=Color("68e3ca")
const TEAL=Color("137c7c")
const JADE=Color("356c70")
const SOFT=Color("b8d0cd")
const GRAY=Color("5b6d6e")
const PENCIL=Color("c6bfa4")
const FONT_OUTLINE=Color("071e2cd9")
const FOG=Color("051d2adb")

var g
var w:=1280.
var h:=720.
var ui_scale:=1.
var tall:=false
var mobile:=false
var pad:=false
var origin:=Vector2.ZERO
var left:=0.
var right:=0.
var top:=0.
var bottom:=0.
var frame:=Rect2()
var zones:Array=[]
var focused:=""
var selected:=""
var default_focus:=""
var using_keys:=false
var clock:=0.
var _metrics:Dictionary={}
var _fade:=0.
var _frozen:=false

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func reset() -> void:
	zones.clear()
	selected=""
	focused=""
	default_focus=""
	using_keys=false
	queue_redraw()

func fit() -> void:
	var size_px:=get_viewport().get_visible_rect().size
	var safe:=Vector4.ZERO
	var bridge=g.shelf.host
	if bridge:
		safe=Vector4(bridge.left,bridge.top,bridge.right,bridge.bottom)
	origin=(Vector2(safe.x,safe.y)*size_px).ceil()
	var usable:=size_px-origin-(Vector2(safe.z,safe.w)*size_px).ceil()
	mobile=g.controls.touch
	pad=g.controls.pad
	tall=usable.aspect()<1.12 and not (OS.has_feature("web") and mobile)
	if tall:ui_scale=minf(usable.x/600.,usable.y/925.)
	elif mobile:ui_scale=minf(usable.x/1040.,usable.y/600.)
	else:ui_scale=minf(usable.x/1240.,usable.y/710.)
	ui_scale=maxf(.1,ui_scale)
	w=usable.x/ui_scale
	h=usable.y/ui_scale
	frame=Rect2(-origin/ui_scale,size_px/ui_scale)
	left=frame.position.x
	top=frame.position.y
	right=frame.end.x
	bottom=frame.end.y
	draw_set_transform(origin,0.,Vector2.ONE*ui_scale)
	zones.clear()
	default_focus=""
	clock=g.clock

func to_local_ui(p:Vector2) -> Vector2:
	return (p-origin)/ui_scale

func hit(p:Vector2) -> String:
	for i in range(zones.size()-1,-1,-1):
		if zones[i][1].has_point(p):return zones[i][0]
	return ""

func hover(p:Vector2) -> void:
	using_keys=false
	selected=hit(p)

func confirm() -> String:
	if using_keys and focused!="":
		for z in zones:
			if z[0]==focused:return focused
		focused=""
	if default_focus!="":return default_focus
	return zones[0][0] if not zones.is_empty() else ""

func navigate(dir:Vector2) -> void:
	if zones.is_empty():return
	using_keys=true
	if focused=="":focused=confirm()
	var current:=0
	var valid:=false
	for i in zones.size():
		if zones[i][0]==focused:
			current=i
			valid=true
			break
	if not valid:
		focused=confirm()
		for i in zones.size():
			if zones[i][0]==focused:
				current=i
				break
	var item:Rect2=zones[current][1]
	var at:=item.get_center()
	var across:=dir.orthogonal().abs()
	var best:=INF
	var choice:=""
	for z in zones:
		if focused==z[0]:continue
		var delta:Vector2=z[1].get_center()-at
		var forward:=dir.dot(delta)
		if forward<1.:continue
		# A wide button above a two-column row spans *both* neighbours.
		# Account for overlap so we do not skip a row to avoid a diagonal.
		# Float noise on an equal pair should not favour the reset button.
		var r:Rect2=z[1]
		var stray:=absf(dir.cross(delta))
		var side_gap:=maxf(0.,stray-.5*(item.size+r.size).dot(across))
		var inside:=forward<maxf(item.size.dot(dir.abs()),r.size.dot(dir.abs()))*.50-1.
		# Footer shortcuts sit under the photo grid. A horizontal press
		# inside the grid stays on that row, even on a very wide monitor.
		if dir.x!=0. and focused.begins_with("op_") and not str(z[0]).begins_with("op_") and stray>.5:
			inside=true
		var cost:=forward+stray*.255+side_gap*2.25+side_gap*side_gap/forward+(4200. if inside else 0.)
		if cost<best-.0625:
			best=cost
			choice=z[0]
	if choice.is_empty():choice=zones[posmod(current+int(signf(dir.x+dir.y)),zones.size())][0]
	focused=choice
	g.sound.play_cue("ui",.41)

func zone(id:String,r:Rect2,primary:bool=false) -> bool:
	if id.is_empty():return false
	zones.append([id,r])
	if primary:default_focus=id
	return (focused if using_keys else selected)==id or g.controls.fingers.values().has(id)

func measure(text:String,px:int,font:Font=Sans) -> float:
	var key:=str(px)+("s" if font==Sans else "d")+text
	if _metrics.has(key):return _metrics[key]
	if _metrics.size()>2400:_metrics.clear()
	var amount:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	_metrics[key]=amount
	return amount

## Draw text anchored by vertical optical centre. Align -1 left, 0 centre, 1 right.
func txt(text:String,x:float,y:float,px:int=20,col:Color=PAPER,align:int=-1,limit:float=0.,outline:int=0,display:bool=false) -> void:
	if text.is_empty():return
	var font:Font=Serif if display else Sans
	var width:=measure(text,px,font)
	if limit>0. and width>limit+.2:
		px=maxi(9,floori(px*limit/width))
		width=measure(text,px,font)
	x-=width*(.5+.5*align)
	var baseline:=Vector2(roundf(x*ui_scale)/ui_scale,roundf((y+(font.get_ascent(px)-font.get_descent(px))*.5)*ui_scale)/ui_scale)
	if outline>0:draw_string_outline(font,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,outline,Color(FONT_OUTLINE,FONT_OUTLINE.a*col.a))
	draw_string(font,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,col)

func wrapped(text:String,width:float,px:int) -> PackedStringArray:
	var lines:=PackedStringArray()
	var line:=""
	var ln:=0.
	for ch in text:
		var char_w:=measure(ch,px)
		if ch=="\n" or (ln+char_w>width-.5 and "，。、》」！？…）".find(ch)<0):
			lines.append(line)
			line=""
			ln=0.
			if ch=="\n":continue
		line+=ch
		ln+=char_w
	if line!="":lines.append(line)
	return lines

func block(text:String,x:float,y:float,width:float,px:int=20,col:Color=INK,spacing:float=1.43,align:int=-1,outline:int=0) -> float:
	var lines:=wrapped(text,width,px)
	for row in lines:
		txt(row,x,y,px,col,align,width+px*.7,outline)
		y+=float(px)*spacing
	return y

func box(r:Rect2,col:Color,radius:float=0.) -> void:
	if r.size.x<=0. or r.size.y<=0.:return
	# Tiny fractions of a cooldown cannot be reliably triangulated as
	# a rounded rectangle. Avoid coincident points on thin bars.
	var short:=minf(r.size.x,r.size.y)
	if radius<=0. or short<3. or radius<1.:
		draw_rect(r,col)
		return
	var t:=minf(radius,short*.46)
	var x:=r.position.x
	var y:=r.position.y
	var a:=r.end.x
	var b:=r.end.y
	var pts:=PackedVector2Array()
	var cs:=[Vector2(a-t,y+t),Vector2(a-t,b-t),Vector2(x+t,b-t),Vector2(x+t,y+t)]
	for i in 4:
		for j in 5:
			pts.append(cs[i]+Vector2.from_angle((i-1+j/4.)*PI*.5)*t)
	draw_colored_polygon(pts,col)

func line(x:float,y:float,xx:float,yy:float,col:Color,width:float=1.) -> void:
	draw_line(Vector2(x,y),Vector2(xx,yy),col,width,true)

func slash_rect(r:Rect2,col:Color,slant:float=9.) -> void:
	var x:=r.position.x
	var y:=r.position.y
	var a:=r.end.x
	var b:=r.end.y
	draw_colored_polygon([Vector2(x+slant,y),Vector2(a,y),Vector2(a-slant,b),Vector2(x,b)],col)

func dot(x:float,y:float,r:float,col:Color) -> void:
	draw_circle(Vector2(x,y),r,col,true,-1.,true)

func stroke(x:float,y:float,r:float,col:Color,thick:float=2.) -> void:
	draw_arc(Vector2(x,y),r,0.,TAU,56,col,thick,true)

func icon(key:String,x:float,y:float,d:float,col:Color=PAPER) -> void:
	Icons.paint(self,key,Vector2(x,y),d,col)

func blend(r:Rect2,a:Color,b:Color,vertical:bool=true) -> void:
	var v:=[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	draw_polygon(v,[a,a,b,b] if vertical else [a,b,b,a])

func shade(density:float=.74) -> void:
	draw_rect(frame,Color(NIGHT,density))
	blend(Rect2(left,top,frame.size.x,frame.size.y*.52),Color(NIGHT,.37),Color(NIGHT,0.))

func keycap(key:String,x:float,y:float,d:float=29.,filled:bool=false) -> void:
	var l:=maxf(d,measure(key,int(d*.53))+15.)
	box(Rect2(x-l*.5,y-d*.5+2,l,d),Color(NIGHT,.46),4.)
	box(Rect2(x-l*.5,y-d*.5,l,d),PAPER if filled else Color(IVORY,.19),4.)
	txt(key,x,y,int(d*.53),INK if filled else IVORY,0,l-6)

func format_time(seconds:float) -> String:
	return "%02d:%02d"%[floori(seconds/60.),int(seconds)%60]

## Smooth optical falloff for the title and overlaid controls. The outer
## colour is transparent at the seam, including on an ultrawide display.
func veil(r:Rect2,tint:Color,vertical:=false,reverse:=false)->void:
	if r.size.x<=0. or r.size.y<=0.:return
	var a:=r.position
	for i in 8:
		var u:=float(i)/8.
		var v:=float(i+1)/8.
		var low:=smoothstep(.0,1.,u if reverse else 1.-u)
		var high:=smoothstep(.0,1.,v if reverse else 1.-v)
		var p:=r.position+r.size*(Vector2(1.,v) if vertical else Vector2(v,1.))
		blend(Rect2(a,p-a),Color(tint,tint.a*low),Color(tint,tint.a*high),vertical)
		if vertical:a.y=p.y
		else:a.x=p.x
