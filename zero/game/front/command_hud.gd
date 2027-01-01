## Transparent field annotations. The optic and the world use the same lens
## as the ballistics ray, including a viewport with asymmetric safe insets.
extends RefCounted
const SKY:=Color("a7dfcd")
const CRIT:=Color("ff9181")
const PALE:=Color("ffefca")
const FOG:=Color("d8dcd4")
const DARK:=Color("0a1318cd")
const UP:=Vector3.UP
const FIRST:=[
 "去机翼下的电源箱","松开救援车绞盘","找到药房的电话","分开前方两节车厢","一起关掉喷淋","切断主天线电源"]
const SECOND:=[
 "查看牵引车录像","打开收费站信号","一起抬起卷帘门","去值班室看名单","给疏散车接电","接通升降机"]
const DRIVE:=[
 "去引航楼屋顶","穿过收费站","从码头去船台","穿过车站去北楼","跟车队去岬湾公路","下到内环"]
const CHIPS:=["14   APRON","15   VIADUCT","16   ARCADE","17   RAIL YARD","18   NURSERY","19   UPLINK"]
const PAGESIZE:=8

static func _segment(ui,p:Vector2,q:Vector2,c:Color,stroke:=1.9)->void:
	ui.draw_line(p,q,DARK,stroke+2.3,true)
	ui.draw_line(p,q,c,stroke,true)

static func _label(ui,cam:Camera3D,p:Vector3,text:String,ink:Color,shape:int,offscreen:bool)->void:
	var dir:Vector3=cam.global_basis.transposed()*(p-cam.global_position)
	var mid:Vector2=ui.frame.get_center()
	var view:=Vector2(dir.x,-dir.y)
	var aim:=mid
	if dir.z<-.06:aim=ui.to_local_ui(cam.unproject_position(p))
	var edge:bool=dir.z>=-.06 or aim.x<48. or aim.x>ui.w-48. or aim.y<53. or aim.y>ui.h-127.
	if edge:
		if not offscreen:return
		if dir.z>=-.06:view.y=0.
		if view.is_zero_approx():view=Vector2.RIGHT
		var axis:=view.normalized()
		var reach:float=minf((ui.w*.5-78.)/(absf(axis.x)+.01),(ui.h*.5-119.)/(absf(axis.y)+.01))
		aim=mid+axis*reach
		if ui.mobile and not ui.pad:
			aim.y=clampf(aim.y,264. if ui.tall else 207.,ui.h-269.)
			if not ui.tall and aim.x>ui.w-234.:aim.x=ui.w-307.
			if ui.tall:aim.x=clampf(aim.x,56.,ui.w-58.)
		elif aim.x<311. and aim.y<207.:aim.y=211.
		for i:float in [-1.,1.]:
			_segment(ui,aim,aim-axis.rotated(i*.65)*12.,ink)
		if text!="":ui.txt(text,aim.x,aim.y-24.,16,ink,0,100.,4)
		return
	if not ui.tall and aim.x<361. and aim.y<(258. if ui.mobile else 190.):
		aim.y=283. if ui.mobile else 217.
	if shape==1:
		if aim.distance_to(mid)<39.:return
		for i:float in [-1.,1.]:
			_segment(ui,aim+Vector2(.0,3.),aim+Vector2(6.6*i,-2.1),ink,2.1)
		if text!="":ui.txt(text,aim.x,aim.y-18.,15,ink,0,77.,3)
		return
	if shape==2:
		for axis:Vector2 in [Vector2.UP,Vector2.RIGHT]:
			_segment(ui,aim-axis*8.,aim+axis*8.,ink,3.6)
	else:
		# Keep the target directly under the reticle clear.
		if aim.distance_to(mid)<48.:aim.y-=55.
		for i in 4:
			var a:=Vector2.UP.rotated(i*PI*.5)*7.
			var b:=a.rotated(PI*.5)
			_segment(ui,aim+a,aim+b,ink,1.74)
	if text!="":ui.txt(text,aim.x,aim.y-23.,16,ink,0,103.,4)

static func describe(sim)->String:
	if sim.get("battle")!=null:return sim.battle.label(sim)
	var i:int=sim.index-14
	if sim.index==16 and (sim.phone_active() or sim.raising or sim.complete and sim.partner.local and sim.crossed!=3):
		return sim.action_name()
	if sim.complete:return DRIVE[i]
	if sim.task==2:return "保护出口，解决剩余威胁"
	if sim.confirmed:
		if sim.ally.down:return "阿宁负伤，靠近他"
		if sim.ready:return "一起用力"
		return "等阿宁就位"
	return FIRST[i] if sim.task==0 else SECOND[i]

func paint(ui,stage)->void:
	var s=stage.sim
	if s.get("approaching")==true:return
	if s.get("battle")!=null:preload("res://front/coast_hud.gd").draw(ui,s,stage.camera,stage.magnify>.22)
	if stage.magnify>.22:return
	if s.lost or s.player.hp<=.0:return
	var cam:Camera3D=stage.camera
	var touch:bool=ui.mobile and not ui.pad
	var large:bool=ui.g.shelf.prefs.large
	var compact:bool=touch or ui.tall
	var x:=37.
	var y:=197. if ui.tall else 120.
	var room:float=minf(260.,ui.w*.44)
	var dot:Color=CRIT if s.ally.down else SKY
	var goal:Vector3=s.point()
	var dist:float=s.player.pos.distance_to(goal)
	var label:=describe(s)
	var detail:bool=(not s.get("battle") or not (s.battle.lookout() or s.battle.blocked(s) or s.carrying())) and (s.task<2 or s.complete) and not (s.index==16 and s.raising)
	if s.called and not s.confirmed and s.ready:dot=PALE
	var foot:=y+46.
	if ui.g.get("rescue_story") and s.index==21 and ui.g.age<5. and s.task==0:
		var tint:=Color(PALE,1.-smoothstep(3.8,5.,ui.g.age))
		ui.txt("天亮后    /    岬湾公路",x,foot+26.,18,tint,-1,room,4)
	var col:Color=SKY if s.complete else PALE
	ui._shade_at(Rect2(x-13.,y-14.,room+22.,76.),.46,true)
	ui.txt(label,x,y,21 if large else 19,ui.WHITE,-1,room-12.,4)
	ui.line(x,y+16.,x+22.,y+16.,col,2.3)
	ui.line(x+25.,y+16.,x+room-17.,y+16.,Color(col,.29),1.)
	var q:float=y+36.
	var ratio:float=clampf(float(s.ally.hp)/float(s.ally.max_hp),.0,1.)
	ui.txt("邵宁",x,q,18 if large else 16,dot,-1,43.,4)
	var status:String=s.partner.order_text()
	if s.get("battle") and s.battle.hold_posts() and not s.partner.local:status="就位" if s.battle.ready else "观察"
	ui.txt(status,x+51.,q,17 if large else 15,ui.WHITE,-1,54.,4)
	ui.line(x+101.,q,x+156.,q,DARK,4.2)
	if ratio>.0:ui.line(x+101.,q,x+101.+55.*ratio,q,dot,2.5)
	if not touch:
		ui.txt("↓ 指令" if ui.pad else "G 指令",x+169.,q,15,FOG,-1,67.,3)
	if not touch and s.get("smoke")!=null:
		var available:bool=s.smoke.charges[0]>0
		var amount:String=("按右杆" if ui.pad else "H") if available else "%ds"%ceili(s.smoke.cooldown[0])
		ui.txt("烟幕  "+amount,x+245.,q,15,SKY if available else FOG,-1,90.,4,true)
	if s.confirmed:
		var completion:float=s.lever if s.ready else .0
		ui.progress(Vector2(x,y+55.),188.,completion,SKY,3.)
	elif ui.g.first_tip=="搭档" and ui.g.guide_timer>.0 and not compact and s.task==0:
		var help:="十字下" if ui.pad else "G"
		if ui.g.guide_timer>3.:help="瞄准敌人按 "+help+"，让阿宁压制"
		else:help="瞄准地面让他前出，松开瞄准切换跟随"
		ui.txt(help,x,foot+25.,16,FOG,-1,292.,3)
	if detail and not s.confirmed and ui.g.prompt().is_empty():
		var marker:=goal+UP*1.71
		if s.task<2 and s.layout.has("handles"):marker=s.layout.handles[s.task][0]+UP*.35
		_label(ui,cam,marker,"%d m"%ceili(dist),col,0,true)
	elif not s.get("battle") and not detail and s._late>1.:
		var last:Vector3=s.nearest_hostile()
		if last.is_finite() and s.total-s.kills<=2:
			var p:Vector3=last+UP*2.32
			var visible:bool=s.space.cast(cam.global_position,last+UP*1.45).zone=="miss" and not s.smoke.blocks(s.player.pos,last)
			if visible:_label(ui,cam,p,"",Color("ffa58c"),0,true)
			else:
				var path:Vector3=s.space.corner(s.player.pos,last)
				if path.distance_to(s.player.pos)>3.2:_label(ui,cam,path+UP*.93,"搜索",Color("e5ccb3"),0,true)
	var side:Vector3=s.ally.pos
	if s.ally.down:
		_label(ui,cam,side+UP*1.39,"负伤",CRIT,2,true)
	elif s.ally.mark>=0 and s._live(s.ally.mark):
		var foe:Dictionary=s.foes[s.ally.mark]
		if s.space.cast(cam.global_position,foe.pos+UP*1.39).zone=="miss" and not s.smoke.blocks(s.player.pos,foe.pos):
			_label(ui,cam,foe.pos+UP*2.61,"压制",SKY,1,false)
	elif s.ally.destination.is_finite() and not s.called and side.distance_to(s.ally.destination)>2.1:
		_label(ui,cam,s.ally.destination+UP*.66,"",SKY,1,false)
	if not s.ally.down and s.space.cast(cam.global_position,side+UP*1.58).zone=="miss":
		_label(ui,cam,side+UP*2.19,"邵宁" if side.distance_to(s.player.pos)>6. or ui.g.age<5. else "",SKY,1,false)

# A single item carries both records. A missed optional tape in the north
# lobby has no effect on the contents of this card.
func _card(ui,radio,x:float,y:float)->void:
	var ids:Array=radio.archive_ids()
	var footage:bool="f14_second_01" in ids
	var signature:bool="f17_second_01" in ids
	if not footage and not signature:return
	# Small chamfered shell with two contacts, lit as each source is recovered.
	var shell:=PackedVector2Array([Vector2(x-21.,y-14.),Vector2(x-7.,y-14.),
		Vector2(x,y-7.),Vector2(x,y+14.),Vector2(x-21.,y+14.),Vector2(x-21.,y-14.)])
	ui.draw_colored_polygon(shell,Color("1f323a"))
	ui.draw_polyline(shell,Color(SKY,.9),1.4,true)
	for i in 4:
		var tx:=x-17.+3.*i
		ui.line(tx,y-10.,tx,y-5.,Color("dcc593"),1.5)
	for i in 2:
		var ty:=y+2.+6.*i
		ui.line(x-16.,ty,x-5.,ty,SKY if [footage,signature][i] else Color(SKY,.22),2.6)
	var label:="机场录像" if footage else "签字单"
	if footage and signature:label+="  /  签字单"
	if "f19_second_02" in ids:label="邵宁保管  ·  "+label
	ui.txt(label,x-32.,y,16,SKY,1,188.,1,true)

func transcript(ui)->void:
	var g=ui.g
	var live:bool=is_instance_valid(g.fight) and g.fight.is_operation
	var window:Rect2=ui.pane("小队频道","COMMS",Vector2(866.,647.))
	var y:=window.position.y+95.
	var w:=window.size.x
	var x:=window.position.x
	var size:=(23 if ui.tall else 22) if g.shelf.prefs.large else 20
	var radio=g.field_radio
	var lines:Array=radio.transcript()
	var info:String=(g.beat.place+"   /   "+describe(g.fight.sim)) if live else "已收到的通话"
	ui.txt(info,x,y,22,PALE,-1,w-222.,2,true)
	_card(ui,radio,x+w-3.,y)
	var hint:="周恪按 F，邵宁按 A，分头到标记处操作。先到的人可以先就位。" if g.duo.active else "按下指令让阿宁跟随或坚守。瞄准敌人可以让他掩护，瞄准地面可以让他往前走。"
	if not live:hint="通话按接入顺序排列。翻页不会改变行动进度。"
	ui.vert(hint,x,y+39.,w,17,24.,FOG,2)
	var per:=6 if ui.tall else PAGESIZE
	ui._pager(window,lines.size(),per)
	y+=83.
	if lines.is_empty():
		ui.txt("等阿宁接入频道。",x,y+29.,19,FOG)
		return
	var pitch:float=(window.end.y-y-53.)/float(per)
	var first:int=g.page*per
	for j in mini(per,lines.size()-first):
		var row:Array=lines[first+j]
		var cy:=y+pitch*(j+.5)
		var tint:Color=SKY if row[0]=="邵宁" else (CRIT if row[0]=="严峥" else PALE)
		ui.line(x,cy-pitch*.5,x+w,cy-pitch*.5,Color(FOG,.185))
		ui.txt(row[0],x+2.,cy,size-2,tint,-1,81.,1,true)
		var cut:float=minf(86.,w*.19)
		var wrapped:PackedStringArray=ui.wrapped(row[1],w-cut-6.,size)
		ui.vert(row[1],x+cut,cy-(size*.58 if wrapped.size()>1 else .0),w-cut-6.,size,size*1.15,ui.WHITE,2)
