extends RefCounted
const Route=preload("res://crossing/roofs_path.gd")
const INK:=Color("091117d7")
const PAPER:=Color("e8ece7")
const AMBER:=Color("ffbc60")
const MINT:=Color("87ded0")
const TARGET:=Color("ff845e")
const DIM:=Color("b3c6cc")

func _time(t:float)->String:
	var tenths:=int(floorf(t*10.))
	return "%02d:%02d.%d"%[tenths/600,(tenths/10)%60,tenths%10]

func _mark(g,ui,b:Rect2)->void:
	if not g.cam or g.done:return
	var id:int=g.player.last_floor
	var at:Vector3=g.player.pos
	var goal:int=g.route.next_goal(id,at)
	var p:Route.Surface=g.route.pieces[goal]
	var loc:=p.center
	loc.z=p.rear-minf(2.4,p.depth*.42)
	loc.y+=.72
	if id==Route.LAST:loc=Route.FINISH+Vector3.UP*1.33
	elif goal==7:loc.x=-7.8 if id==6 else 1.7
	elif goal==20:loc.x=-6.6 if id==19 else -1.6
	var d:=Vector2(loc.x-at.x,loc.z-at.z).length()
	var trace:Dictionary=g.forecast() if g.grounded and id!=Route.LAST else {}
	var at_ui:Vector2=ui.to_local_ui(g.cam.unproject_position(loc))
	var screen:=Rect2(b.position+Vector2(32.,64.),b.size-Vector2(64.,138.))
	var behind:bool=g.cam.is_position_behind(loc)
	var edge:bool=not screen.has_point(at_ui) or behind
	var c:=Vector2(clampf(at_ui.x,screen.position.x,screen.end.x),clampf(at_ui.y,screen.position.y,screen.end.y))
	var tint:=MINT if goal in Route.MERGE or id==Route.LAST else AMBER
	if behind:
		var local:Vector3=g.cam.to_local(loc)
		c.x=screen.end.x if local.x>=0. else screen.position.x
		c.y=screen.get_center().y
	elif not edge and (d<2.1 or d<6. and not g.grounded):return
	if not g.race and id==Route.LAST:return
	if not edge and not g.captain.won:
		var head:Vector2=ui.to_local_ui(g.cam.unproject_position(g.captain.pos+Vector3.UP*1.82))
		if g.race and absf(head.x-c.x)<36. and absf(head.y-c.y)<69.:
			c.y=maxf(screen.position.y,head.y-21.)
		elif not g.race and absf(head.x-c.x)<58. and absf(head.y-c.y)<81.:
			c.x+=75. if head.x<b.get_center().x else -75.
	var v:=Vector2.DOWN
	if edge:
		v=(at_ui-c).normalized() if not behind else Vector2(signf(c.x-screen.get_center().x),0.)
		if absf(v.x)>.21:c.y=minf(c.y,screen.get_center().y+14.)
	if v.length_squared()<.5:v=Vector2.DOWN
	var side:=v.orthogonal()
	var needle:=c+v*6.
	for k:float in [-1.,1.]:
		var tail:=c-v*2.+side*8.8*k
		ui.draw_line(needle,tail,INK,6.5,true)
		ui.draw_line(needle,tail,tint,3.4,true)
	if edge or g.hint_time>0. or id==Route.LAST or d>5.2 or not trace.is_empty():
		var label:="值勤室" if id==Route.LAST else "%d 米"%ceili(d)
		if goal in Route.MERGE:label="近路"
		if not edge and g.grounded and not trace.is_empty():
			if trace.crossed and trace.edge<1.78:label="起跳"
			else:label="缺口 %.1f 米"%trace.gap
		var pos:=Vector2(clampf(c.x,b.position.x+52.,b.end.x-52.),c.y-19.)
		ui.txt(label,pos.x,pos.y,17 if ui.tall else 15,tint,0,99.,4)

func _quarry(g,ui,b:Rect2)->void:
	if not g.cam or not g.target or g.player.failed or g.done:return
	var stair:bool=g.captain.won and g._captain_out>.25
	var point:Vector3=Route.FINISH+Vector3.UP*2.31 if stair else g.target.position+Vector3.UP*1.93
	var p:Vector2=ui.to_local_ui(g.cam.unproject_position(point))
	var screen:=b.grow_individual(-34.,-12.,-34.,-60.)
	if p.x<b.position.x+260. or p.x>b.end.x-153. or g.notice_time>0.:
		screen.position.y+=50.
	var behind:bool=g.cam.is_position_behind(point)
	if behind:
		p.x=screen.end.x+1. if g.cam.to_local(point).x>0. else screen.position.x-1.
		p.y=screen.get_center().y
	var edge:=behind or not screen.has_point(p)
	var tip:=p.clamp(screen.position,screen.end)
	var axis:=(p-tip).normalized() if edge else Vector2.DOWN
	if axis.length_squared()<.1:axis=Vector2.DOWN
	var side:=axis.orthogonal()
	var color:=MINT if stair else TARGET
	for k:float in [-1.,1.]:
		var tail:=tip-axis*7.+side*k*8.
		ui.draw_line(tip,tail,INK,6.5,true)
		ui.draw_line(tip,tail,color,3.6,true)
	var identify:bool=not g.started or g.elapsed<3.
	if stair and not edge:return
	if not (identify or edge or g._guard_waiting):return
	var name:="消防梯" if stair else ("护卫长 · 孟川" if identify else "孟川")
	var anchor:=tip-axis*27.
	var width:=134. if identify and not stair else 78.
	anchor.x=clampf(anchor.x,b.position.x+width*.5,b.end.x-width*.5)
	if absf(axis.x)>.5:anchor.x-=signf(axis.x)*width*.5
	if anchor.y<screen.position.y-6.:
		anchor.y=tip.y+12.
		anchor.x+=width*.5+22. if tip.x<b.get_center().x else -width*.5-22.
	var tag:=Rect2(anchor.x-width*.5,anchor.y-15.,width,30.)
	ui.box(tag,INK)
	ui.box(Rect2(tag.position,Vector2(3.,tag.size.y)),color)
	ui.txt(name,anchor.x+1.,anchor.y,19,PAPER,0,width-12.)

func paint(g,ui,b:Rect2)->void:
	var id:int=g.checkpoint
	var at:=b.position+Vector2(2.,2.)
	var rest:=maxi(0,roundi(-Route.FINISH.z+g.runner_pos.z))
	var a:=Rect2(at,Vector2(219.,42.))
	ui.box(a,INK)
	var sector:String="北楼" if not g.race and id>=21 and id<=Route.LAST else Route.SECTORS[Route.sector(id)]
	ui.txt(sector,a.position.x+12.,a.position.y+20.,17,PAPER,-1,100.)
	ui.line(a.position.x+119.,a.position.y+10.,a.position.x+119.,a.position.y+29.,Color(DIM,.36))
	ui.txt("%d 米"%rest,a.end.x-12.,a.position.y+20.,17,AMBER,1,76.)
	ui.box(Rect2(a.position.x,a.end.y-3.,a.size.x,3.),Color("5a717c"))
	ui.box(Rect2(a.position.x,a.end.y-3.,maxf(a.size.x*g.progress,2.),3.),AMBER)
	var bar:=Rect2(b.end.x-123.,at.y,121.,42.)
	ui.box(bar,INK)
	var trial:bool=g.race!=null and g.race.enabled
	ui.txt(g.race.clock(g.elapsed) if trial else _time(g.elapsed),bar.get_center().x,bar.get_center().y,19,PAPER,0,105.)
	if trial:
		# The small two-mark plate stays clear of the next-jump indicator.
		var plate:=Rect2(bar.position.x-96.,bar.position.y,92.,42.)
		var viable:bool=g.race.eligible(g.elapsed)
		var color:=AMBER if viable else DIM
		ui.box(plate,INK)
		ui.mono("S+",plate.position.x+21.,plate.get_center().y,18,color,0)
		if not viable:ui.line(plate.position.x+8.,plate.get_center().y+8.,plate.position.x+32.,plate.get_center().y-9.,color,1.7)
		for j in 2:
			var indicator:=Rect2(plate.position.x+46.+j*18.,plate.position.y+12.,11.,18.)
			var taken:bool=bool(g.race._bits&(1<<j))
			if taken:ui.box(indicator,MINT)
			else:
				ui.box(indicator,Color(color,.86))
				ui.box(indicator.grow(-2.3),Color("142029"))
		var r:=Rect2(bar.end.x-162.,bar.end.y+6.,162.,37.)
		if not g.race.best.is_empty():
			ui.box(r,INK)
			ui.txt("最佳",r.position.x+10.,r.get_center().y,15,MINT)
			ui.txt(g.race.clock(g.race.best.time),r.end.x-10.,r.get_center().y,17,PAPER,1,99.)
			r.position.y+=40.
		if g.race.fade>0.:
			var pb:bool=not g.race.best.is_empty()
			var note:String=g.race.diff(g.race.gap) if pb else g.race.clock(g.race.marks.back())
			var accent:=MINT if not pb or g.race.gap<=0. else AMBER
			var dx:=178.
			r=Rect2(bar.end.x-dx,r.position.y,dx,40.)
			ui.box(r,INK)
			ui.txt(g.race.cue,r.position.x+10.,r.get_center().y,15,PAPER,-1,78.)
			ui.txt(note,r.end.x-10.,r.get_center().y,17,accent,1,79.)
	if g.hint_time>0. and not g.done and not g.player.failed:_mark(g,ui,b)
	if not g.race:_quarry(g,ui,b)
	if g.notice_time>0. and g.notice!="":
		var narrow:bool=b.size.x<725.
		var rect:=Rect2(at.x if narrow else b.get_center().x-113.,at.y+(48. if narrow else 0.),226.,42.)
		ui.box(rect,INK)
		ui.txt(g.notice,rect.get_center().x,rect.get_center().y,17,MINT,0,211.)
	if g.player.failed:
		var alpha:=smoothstep(.0,.14,g.player.lock)
		ui.box(b,Color(INK,.61*alpha))
		ui.txt("落空",b.get_center().x,b.get_center().y,32,Color(PAPER,alpha),0,169.,3)
