## The same two switches move between the three detents and trim the landing.
## Rendering never moves the carriage or latches the lowering switch.
extends RefCounted
const Hud=preload("res://ui/console.gd")
const WHITE:=Hud.WHITE
const PALE:=Hud.TEXT
const MOSS:=Hud.MOSS
const INK:=Hud.SMOKE
const ALERT:=Color("ff7864")
const YELLOW:=Color("ffdb43")
const BLADE:=Color("fffffa")


## The isolated instrument previews use just the shared paper primitives.
static func _shade(ui,r:Rect2,strength:float=.62)->void:
	if ui is Hud:ui._shade_at(r,strength)

static func _number(ui,s:String,x:float,y:float,px:int,tint:Color,side:int=1)->void:
	if ui is Hud:ui.mono(s,x,y,px,tint,side)
	else:ui.txt(s,x,y,px,tint,side,.0,2)


static func paint(g,ui,b:Rect2)->void:
	var large:bool=ui is Hud and ui.g!=null and ui.g.shelf.prefs.large
	_status(g,ui,b,large)
	if g.done or g.hp<=0:return
	var cx:=b.get_center().x
	var touch:bool=ui.mobile and not ui.pad
	var stacked:=b.size.x<884.
	var height:=86. if ui.tall or touch else 70.
	var y:=b.end.y-height
	var cy:=y+height*.5
	if g.lowering:
		_shade(ui,Rect2(cx-92.,cy-18.,184.,38.))
		ui.txt("正在下放" if g.drop<g.DOWN else "出口开启",cx,cy-4.,21 if large else 19,WHITE,0,176.,2)
		ui.line(cx-71.,cy+15.,cx+71.,cy+15.,Color(WHITE,.36),1.5)
		ui.line(cx-71.,cy+15.,cx-71.+142.*g.drop/g.RELEASE,cy+15.,MOSS,2.)
		return

	var button:=minf(173.,(b.size.x-24.)/3.) if stacked else clampf(b.size.x*.163,137.,197.)
	var direction:int=g.escape()
	var both:bool=direction!=0 and absf(g.order)<.1 and g.targets.size()==1
	var drift:float=g.order-g.table.x if g.docking else g.order
	var limit:float=g.END if g.docking else g.STEP
	if g.docking:
		# Keep the centre of the ruler under the landing. Only move it
		# left when the two full-size touch targets would overlap.
		var switch_w:=button if stacked or touch else 143.
		var gap:=button+switch_w+28.
		var group:=minf(458.,b.size.x-32.) if stacked else clampf(b.size.x-2.*gap,382.,458.)
		var dial_x:=cx-group*.5
		if not stacked:dial_x=minf(dial_x,b.end.x-gap-group)
		var dial_y:=y-41. if stacked else cy
		_dial(g,ui,Rect2(dial_x,dial_y-34.,group,68.),large)
		var lx:=cx-switch_w*.5 if stacked else dial_x+group+16.
		var ready:bool=g.ready_to_lower()
		_button(ui,Rect2(lx,y,switch_w,height),"lower","下放","A" if ui.pad else "空格",ready,not ready,large)
		if absf(drift)>g.window():direction=1 if drift<.0 else -1
	elif g.in_flight:
		if g.camera:_sight(g,ui,b)
		_warning(g,ui,Vector2(cx,y-40. if stacked else cy),direction,both,large)
	_button(ui,Rect2(b.position.x,y,button,height),"rewind","后退","↓" if ui.pad else "S",both or direction<0,drift<=-limit+.001,large)
	_button(ui,Rect2(b.end.x-button,y,button,height),"run","前进","↑" if ui.pad else "W",both or direction>0,drift>=limit-.001,large)


static func _status(g,ui,b:Rect2,large:bool)->void:
	var x:=b.position.x+6.
	var y:=b.position.y+24.
	var px:=20 if large else 18
	var length:=168.
	var progress:float=clampf(g.line_x/(g.stop()-g.ZERO_POINT),.0,1.)
	_shade(ui,Rect2(x-9.,y-19.,length+17.,46.),.69)
	ui.icon("crane",x+12.,y,26.,Hud.AMBER)
	ui.txt(g.STOPS[g.leg],x+34.,y,px,WHITE,-1,76.,2)
	_number(ui,"%d%%"%floori(progress*100.),x+length,y,px,Hud.AMBER)
	var base:=y+20.
	ui.line(x,base,x+length,base,Color(WHITE,.33),2.)
	if progress>.0:ui.line(x,base,x+length*progress,base,Hud.AMBER,2.5)
	for station in [1,2]:
		var mark:float=x+length*station*g.Track.SPAN/(g.stop()-g.ZERO_POINT)
		ui.line(mark,base-3.,mark,base+3.,PALE,1.5)

	var right:=b.end.x-(70. if ui is Hud else 6.)
	var hp_x:=right-131.
	var warning:bool=g.hp<=1
	var tint:=ALERT if warning else MOSS
	var age:float=g.clock-g.hit_at
	var fade:=1.-smoothstep(.43,.84,age)
	_shade(ui,Rect2(hp_x-15.,y-19.,159.,46.),.72)
	ui.txt("耐久",hp_x,y,px,tint if warning else WHITE,-1,53.,2)
	_number(ui,"%d / %d"%[g.hp,g.max_hp],right,y,px+1,tint)
	var pitch:float=134./g.max_hp
	for i in g.max_hp:
		var rect:=Rect2(hp_x+i*pitch,base-3.,pitch-4.,6.)
		var color:=tint if i<g.hp else Color(WHITE,.24)
		if i==g.hp and not g.reduced:color=color.lerp(ALERT,fade)
		ui.slash_rect(rect,color,2.5)
	if ui is Hud and ui.g!=null:
		_shade(ui,Rect2(hp_x-113.,y-16.,87.,36.),.64)
		_number(ui,ui.format_time(ui.g.job_clock),hp_x-42.,y,px-1,PALE)
		ui.line(hp_x-21.,y-8.,hp_x-21.,y+9.,Color(PALE,.56),1.5)

	if fade>.0 or g.hp<=0:
		if g.hp<=0:fade=1.
		var note:="吊台损坏" if g.hp<=0 else "吊台中弹"
		ui.txt(note,right,base+25.,px+1,Color(ALERT,fade),1,140.,3)
		if not g.reduced and age<.48 and ui.frame.has_area():
			var glow:=Color(ALERT,.23*(1.-smoothstep(.0,.48,age)))
			var clear:=Color(ALERT,.0)
			ui.blend(Rect2(ui.left,ui.top,71.,ui.frame.size.y),glow,clear,false)
			ui.blend(Rect2(ui.right-71.,ui.top,71.,ui.frame.size.y),clear,glow,false)
	elif g.spotted():
		# The first alarm can overlap the first lock. Give each its own anchor.
		var cx:=b.get_center().x
		var ty:=y+(70. if b.size.x<897. else 2.)
		var msg:="自动炮台锁定"
		var reach:float=ui.measure(msg,px+3)*.5+9.
		_shade(ui,Rect2(cx-reach,ty-14.,reach*2.,28.),.56)
		for side:float in [-1.,1.]:
			var edge:=cx+reach*side
			ui.line(edge,ty,edge+22.*side,ty,ALERT,2.)
		ui.txt(msg,cx,ty,px+3,WHITE,0,301.,3)


## The hit area extends well beyond the visible key, label, and chevrons.
static func _button(ui,r:Rect2,id:String,word:String,key:String,lit:bool,disabled:bool,large:bool)->void:
	var hot:bool=not disabled and ui.zone("job_"+id,r)
	var touch:bool=ui.mobile and not ui.pad
	var lower:=id=="lower"
	var active:=lit or hot
	var text:=Color(PALE,.7) if disabled else WHITE
	var accent:=MOSS if lower else Hud.AMBER
	if lit:text=accent
	var m:=r.get_center()
	var side:=-1. if id=="rewind" else 1.
	var px:=24 if touch or large else 20
	var word_width:=float(px)*2.
	var margin:=16. if touch else 24. if key.length()>1 else 18.
	var half:=word_width*.5+margin+4.
	_shade(ui,Rect2(m.x-half-10.,m.y-20.,half*2.+20.,43.),.7 if active else .58)
	var x:=m.x+side*(margin+6.)
	var y:=m.y-3.
	if touch:
		var dir:=Vector2.DOWN if lower else Vector2(side,.0)
		var at:=Vector2(m.x+side*(word_width*.5+6.),y)
		for i in 2:
			var p:=at+dir*(i*9.-1.)
			var c:=text if i==1 or active else Color(text,text.a*.56)
			var wing:=dir.orthogonal()*9.
			ui.draw_polyline([p-dir*8.+wing,p,p-dir*8.-wing],Color(INK,.67),5.,true)
			ui.draw_polyline([p-dir*8.+wing,p,p-dir*8.-wing],c,3.,true)
	else:
		var at:=m.x-side*(word_width*.5+6.)
		var d:=margin-2.
		var ring:=Color(text,text.a*(.98 if active else .7))
		if ui.pad:ui.stroke(at,y,16.,ring,2. if active else 1.45)
		else:
			var keyline:=PackedVector2Array([Vector2(at-d,y+10.),Vector2(at-d,y-15.),Vector2(at+d-5.,y-15.),Vector2(at+d,y-10.),Vector2(at+d,y+15.),Vector2(at-d+5.,y+15.),Vector2(at-d,y+10.)])
			ui.draw_polyline(keyline,ring,2. if active else 1.35,true)
		ui.txt(key,at,y,17 if key.length()>1 else 20,text,0,2.*d-3.,1)
	if touch:x=m.x-side*17.
	ui.txt(word,x,y,px,text,0,69.,2)
	if active:
		var a:=m.x-half
		var b:=m.x+half
		ui.line(a,y+22.,b,y+22.,Hud.VERMILION if hot else accent,2.5)


static func _warning(g,ui,m:Vector2,direction:int,both:bool,large:bool)->void:
	var px:=22 if large else 20
	var prompt:="前进或后退" if both else "前进" if direction>0 else "后退" if direction<0 else "保持位置"
	var pitch:=99.
	var y:=m.y-13.
	_shade(ui,Rect2(m.x-191.,y-14.,382.,60.),.76)
	ui.txt("火箭弹",m.x-144.,y,px,ALERT,-1,75.,2)
	ui.txt(prompt,m.x,y,px,WHITE,0,124.,2)
	_number(ui,"%.1f s"%(ceilf(g.remaining()*10.)*.1),m.x+144.,y,px-1,WHITE)
	var z:=m.y+17.
	var f:float=clampf(g.remaining()/(g.flight(g.volley)+g.delay(g.volley)),.0,1.)
	for lane in [-1,0,1]:
		var pos:float=m.x+pitch*lane
		var left:=pos-pitch*.5+4.
		var right:=pos+pitch*.5-4.
		if lane in g.targets:
			ui.slash_rect(Rect2(left,z-5.,right-left,10.),Color(ALERT,.22),5.)
			for i in 8:
				var p:float=left+5.+i*(right-left-17.)/7.
				ui.line(p,z+4.,p+5.,z-4.,ALERT,1.6)
			var time:float=(right-left)*.5*f
			ui.line(pos-time,z+8.,pos+time,z+8.,ALERT,2.)
		else:
			ui.line(left,z,right,z,Color(PALE,.72),1.8)
			ui.line(pos,z-4.,pos,z+4.,PALE,2.)
	var needle:float=m.x+pitch*clampf((g.lead-g.line_x)/g.STEP,-1.,1.)
	var point:=Vector2(needle,z)
	for size:float in [11.,8.]:
		ui.draw_colored_polygon([point+Vector2.UP*size,point+Vector2.RIGHT*size,point+Vector2.DOWN*size,point+Vector2.LEFT*size],INK if size>9. else WHITE)


## Keep the needle tied to the suspended floor, not to the requested stop.
## Only the command hint anticipates motion. The latch also requires rest.
static func _dial(g,ui,r:Rect2,large:bool)->void:
	var cx:=r.get_center().x
	var y:=r.position.y+16.
	var px:=20 if large else 18
	var ready:bool=g.ready_to_lower()
	var command:float=g.order-g.table.x
	var hint:="可下放" if ready else "等停稳" if absf(command)<=g.window() else "点按前进" if command<.0 else "点按后退"
	var distance:float=absf(g.side_delta)
	var denied:bool=g.feedback_left>.0 and not ready
	if denied:hint="等停稳" if minf(distance,absf(command))<=g.window() else "白线在外"
	_shade(ui,r.grow_individual(39.,.0,39.,.0),.76)
	ui.txt(hint,r.position.x+7.,y,px+1,MOSS if ready else ALERT if denied else WHITE,-1,104.,2)
	ui.txt("黄线 ±%d cm"%roundi(g.window()*100.),cx,y,px,YELLOW,0,129.,2)
	ui.txt("偏差 "+_reading(distance,g.window()),r.end.x-7.,y,px,WHITE,1,124.,2)

	var span:=r.size.x*.5-12.
	var z:=r.end.y-18.
	var width:float=span*_scale(g.window())
	ui.line(cx-span,z,cx+span,z,Color(INK,.86),5.)
	ui.line(cx-span,z,cx+span,z,Color(PALE,.89),1.6)
	for i in range(-6,7):
		var ax:=cx+span*_scale(i)
		var tick:=7. if i%3==0 else 4.
		ui.line(ax,z-tick,ax,z+tick,PALE,1.4)
	ui.blend(Rect2(cx-width,z-10.,width*2.,20.),Color(YELLOW,.08),Color(YELLOW,.29))
	for side:float in [-1.,1.]:
		var edge:=cx+side*width
		var stop:=PackedVector2Array([Vector2(edge+side*7.,z-12.),Vector2(edge,z-12.),Vector2(edge,z+12.),Vector2(edge+side*7.,z+12.)])
		ui.draw_polyline(stop,Color(INK,.88),5.3,true)
		ui.draw_polyline(stop,YELLOW,2.8,true)
	var needle:float=cx+span*_scale(-g.side_delta)
	ui.line(needle,z-12.,needle,z+13.,INK,6.5)
	ui.line(needle,z-12.,needle,z+13.,BLADE,3.)
	ui.draw_colored_polygon([Vector2(needle-6.,z-16.),Vector2(needle+6.,z-16.),Vector2(needle,z-9.)],BLADE)


## An out-of-tolerance reading must never round down to the printed limit.
static func _reading(distance:float,window:float)->String:
	if distance>=1.:return "%d cm"%roundi(distance*100.)
	var mm:=roundi(distance*1000.)
	if distance>window:mm=maxi(mm,roundi(window*1000.)+1)
	return "%.1f cm"%(mm*.1)


static func _scale(x:float)->float:
	return signf(x)*minf(1.,log(1.+1.82*absf(x))/log(1.+1.82*6.15))


## The brackets show each threatened detent, including those vacated by
## the cage. Point in from the tracking pod until launch, then from the rocket.
static func _sight(g,ui,b:Rect2)->void:
	var left:=b.position.x+5.
	var right:=b.end.x-5.
	var fraction:float=g.remaining()/(g.flight(g.volley)+g.delay(g.volley))
	var stacked:=b.size.x<884.
	for i in g.targets.size():
		var x:float=g.line_x+g.STEP*g.targets[i]
		var y:float=g.works.rail(x)-g.PIVOT-g.TETHER-g.BASE+1.49
		var center:=Vector3(x,y,.0)
		var p:Vector2=ui.to_local_ui(g.camera.unproject_position(center))
		var q:Vector2=ui.to_local_ui(g.camera.unproject_position(center+Vector3.UP*1.815))
		var w:=q.distance_to(p)*1.09
		var l:=maxf(left,p.x-w)
		var r:=minf(right,p.x+w)
		var top:=maxf(b.position.y+(132. if stacked else 67.),p.y-w*.925)
		var bottom:=minf(b.end.y-(161. if stacked else 85.),p.y+w*.925)
		if bottom-top<44. or r-l<38.:continue
		var d:=clampf(w*.19,9.,19.)
		for sx:float in [-1.,1.]:
			for sy:float in [-1.,1.]:
				var a:=Vector2(l if sx>0. else r,top if sy>0. else bottom)
				var poly:=PackedVector2Array([a+Vector2(d*sx,.0),a+Vector2(4.*sx,.0),a+Vector2(.0,4.*sy),a+Vector2(.0,d*sy)])
				ui.draw_polyline(poly,Color(INK,.87),5.,true)
				ui.draw_polyline(poly,ALERT,2.5,true)
		var cx:=(l+r)*.5
		var len:float=(r-l-15.)*.5*fraction
		ui.line(cx-len,bottom,cx+len,bottom,Color(INK,.88),4.5)
		ui.line(cx-len,bottom,cx+len,bottom,ALERT,2.1)

		var source:Vector3=g.fire.tubes[g.fire.stations[g.volley]+i].global_transform*(Vector3.BACK*g.fire.MUZZLE)
		if g.fire.missiles[i].visible:source=g.fire.missiles[i].global_position
		var origin:=Vector2(cx,(top+bottom)*.5)
		var from:Vector2=ui.to_local_ui(g.camera.unproject_position(source))-origin
		if from.length_squared()<16.:continue
		var dir:=from.normalized()
		var reach:=minf((r-l)*.5/maxf(absf(dir.x),.001),(bottom-top)*.5/maxf(absf(dir.y),.001))
		var tip:=origin+dir*(reach-5.)
		var wing:=dir.orthogonal()*9.
		for size:float in [1.27,1.]:
			ui.draw_colored_polygon([tip-dir*6.*size,tip+(dir*9.+wing)*size,tip+dir*5.*size,tip+(dir*9.-wing)*size],Color(INK,.87) if size>1. else ALERT)
