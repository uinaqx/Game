## A stabilized sensor display. All brackets are projected from moving
## objects in the same viewport; a second camera does not own the reticle.
extends RefCounted
const DARK:=Color("07151cc8")
const DAY:=Color("f4efdb")
const ID:=Color("96f6c4")
const ALERT:=Color("ff7151")
const CAUTION:=Color("ffcf87")
const SKY:=Color("bdd2d2")
const DUST:=Color("151d27a1")

static func _hair(ui,p:Vector2,q:Vector2,col:Color,w:=1.5)->void:
	ui.draw_line(p,q,DARK,w+2.4,true)
	ui.draw_line(p,q,col,w,true)

static func _bracket(ui,p:Vector2,width:float,height:float,tint:Color)->void:
	for sign_x:float in [-1.,1.]:
		for sign_y:float in [-1.,1.]:
			var q:=p+Vector2(sign_x*width,sign_y*height)
			_hair(ui,q,q-Vector2(sign_x*minf(11.,width*.64),0),tint,1.7)
			_hair(ui,q,q-Vector2(0,sign_y*minf(11.,height*.51)),tint,1.7)

static func _pin(ui,at:Vector2,p:Vector2,c:Color)->void:
	var u:=at.direction_to(p)
	var v:=at+u*minf((ui.w*.48-41.)/maxf(.01,absf(u.x)),(ui.h*.5-118.)/maxf(.01,absf(u.y)))
	for side in [-1.,1.]:_hair(ui,v,v-u.rotated(.56*side)*12.,c,2.5)

static func _label(ui,text:String,p:Vector2,color:Color,size:int=17,width:=220.)->void:
	var w:float=minf(ui.measure(text,size)+19.,width)
	var x:=clampf(p.x,w*.5+14.,ui.w-w*.5-14.)
	var y:=clampf(p.y,24.,ui.h-24.)
	ui._shade_at(Rect2(x-w*.5,y-size*.9,w,size*1.8),.65)
	ui.txt(text,x,y,size,color,0,w-8.,3)

static func _targets(g,ui,mid:Vector2)->void:
	var area:=Rect2(41.,101.,ui.w-82.,ui.h-209.)
	var light:Color=DAY if not g.scanned else ID
	var hot:bool=g.jammed() and g.thermal
	for i in 2:
		var van:Vector2=g.vans[i]
		if g.thermal and not g.scanned:light=ALERT if i==0 else SKY
		var p:Vector2=ui.to_local_ui(g.cam.unproject_position(g.point(van+Vector2(.0,.23),2.56)))
		if not area.has_point(p):
			if i==0:_pin(ui,mid,p,light)
			continue
		if hot:continue
		var up:Vector2=ui.to_local_ui(g.cam.unproject_position(g.point(van,2.1)+Vector3.RIGHT*2.39))
		var size:=clampf(up.distance_to(p),14.,69.)
		_bracket(ui,p,size,1.61*size,light)
		var call:="07" if i==0 else "12"
		var msg:="装甲运兵车" if i==0 and not g.scanned and g.thermal else ("待核实" if not g.scanned else call)
		if g.scanned and p.distance_to(mid)<32.:continue
		if not g.scanned and not g.thermal:msg="白床单" if i==0 and g.zoom>.72 else "待核实"
		var col:=p+Vector2(size+26.,.0)
		if not g.scanned:
			col.x=p.x-(size+74.)
			if col.x<85. or col.distance_to(ui.to_local_ui(g.flight.image(g)))<89.:col.x=p.x+size+74.
		if col.x>ui.w-70.:col.x=p.x-size-53.
		var cross:Vector2=ui.to_local_ui(g.flight.image(g))
		if col.distance_to(cross)<59.:col.y=p.y-size*1.72-19.
		if i==1 and p.y>ui.h*.73:continue
		_label(ui,msg,col,light,16,145.)
	if not g.scanned:return
	for i in g.attackers.size():
		var unit:Dictionary=g.attackers[i]
		if not g.threatened(i):continue
		var p:Vector2=ui.to_local_ui(g.cam.unproject_position(g.point(unit.pos)))
		if not area.has_point(p):
			_pin(ui,mid,p,CAUTION if unit.kind==2 else ALERT)
			continue
		if hot and unit.kind!=2:continue
		var side:Vector2=ui.to_local_ui(g.cam.unproject_position(g.point(unit.pos)+Vector3.RIGHT*3.13))
		var radius:=clampf(side.distance_to(p),15.,66.)
		var tint:=CAUTION if unit.kind==2 else ALERT
		_bracket(ui,p,radius,radius,tint)
		if unit.kind==2:
			_label(ui,"干扰车",p-Vector2(0,radius+18.),tint)
		elif unit.aim>.05:
			var target:Vector2=g.vans[int(unit.fired+floori(unit.at/21.))%2]
			var q:Vector2=ui.to_local_ui(g.cam.unproject_position(g.point(target)))
			ui.draw_dashed_line(p,p.lerp(q,unit.aim),Color(tint,.83),1.52,7.)
			ui.draw_arc(p,radius+6.,-PI*.5,-PI*.5+TAU*unit.aim,43,tint,2.3,true)
		if unit.hp<unit.max:
			ui.progress(p+Vector2(-radius,-radius-5.),radius*2.,unit.hp/unit.max,tint,2.62)

static func _reticle(g,ui,mid:Vector2)->void:
	var color:Color=ALERT if g.lockout>.0 else ID if g.impact>.0 or g.exposure>.0 else DAY
	var radius:float=14.+g._shook*5.
	if not g.scanned:radius=19.
	for i in 4:
		var d:=Vector2.from_angle(i*PI*.5)
		_hair(ui,mid+d*radius,mid+d*(radius+22.),color,1.62)
		_hair(ui,mid+d*(radius+30.),mid+d*(radius+37.),color,1.)
		if g.impact>.0:
			d=d.rotated(.785)
			_hair(ui,mid+d*6.,mid+d*12.,ID,2.04)
	ui.dot(mid.x,mid.y,2.82,DARK)
	ui.dot(mid.x,mid.y,1.36,color)
	if not g.scanned and g.exposure>.0:
		ui.draw_arc(mid,radius+8.,-PI*.5,-PI*.5+TAU*g.exposure,48,ID,3.,true)
	if g.scanned:
		var hot:bool=g.heat>.81
		ui.draw_arc(mid,32.,.54,2.6,24,DARK,5.,true)
		ui.draw_arc(mid,32.,.54,.54+maxf(.001,2.06*g.heat),24,ALERT if hot else color,2.56,true)
	var below:=mid+Vector2.DOWN*(61. if mid.y<ui.h*.67 else -64.)
	if g.lockout>.0:_label(ui,"机炮冷却",below,CAUTION,18)
	elif g._note_time>.0:_label(ui,g._note,below,CAUTION,18,310.)

static func paint(g,ui,frame:Rect2)->void:
	var mid:=frame.get_center()
	var w:float=ui.w
	var h:float=ui.h
	var small:bool=ui.tall or w<846.
	var touch:bool=ui.mobile and not ui.pad
	var glint:Color=ID if g.scanned else DAY
	var tracking:bool=g.scanned and not g.done
	var hot:bool=g.jammed()
	var radar:="Y" if ui.pad else "切换" if touch else "E"
	var sight:="LT" if ui.pad else "放大" if touch else "右键"
	var trigger:="RT" if ui.pad else "开火" if touch else "左键"
	ui.blend(Rect2(frame.position,Vector2(frame.size.x,148.-frame.position.y)),Color("030d13da"),Color("030d1300"))
	ui.blend(Rect2(frame.position.x,h-141.,frame.size.x,frame.end.y-h+141.),Color("030b0c00"),Color("030b0ce5"))
	if g._damage>0. and not g.reduced:
		var danger:=Color(ALERT,g._damage*.473)
		ui.blend(Rect2(frame.position,Vector2(frame.size.x*.16,frame.size.y)),danger,Color(ALERT,.0),false)
		ui.blend(Rect2(frame.end.x-frame.size.x*.16,frame.position.y,frame.size.x*.16,frame.size.y),Color(ALERT,.0),danger,false)
	if g._flash>.0 and not g.reduced:ui.draw_rect(frame,Color(DAY,g._flash*.6))
	if g.thermal and not g.reduced:
		for i in range(3,int(h),5):ui.line(.0,i,w,i,Color("0c242818"))
	if hot and g.thermal:
		for j in 16:
			var y:=h*fposmod(g.clock*(.16 if not g.reduced else .0)+.236*j,1.)
			ui.draw_rect(Rect2(.0,y,w,1.+float(j%3)),Color(SKY,.088))
	var status:="热成像" if g.thermal else "光学"
	ui.mono("D04  /  "+("IR" if g.thermal else "EO"),28.,31.,17,SKY)
	ui.txt(status,153.,31.,19,DAY,-1,90.,3)
	ui.mono("x%.1f"%(82.*g.flight.portrait/g.field),229.,31.,16,DAY)
	var message:="复核标记车辆的身份"
	if tracking:message="掩护两辆车前往渡场" if not hot else "找到转动的天线，摧毁干扰车"
	if g.done:message="两辆救护车已抵达渡场"
	ui.txt(message,28.,65.,20 if not small else 18,glint,-1,344.,3)
	var left:float=w-285. if not small else 28.
	var y:=33. if not small else 104.
	for i in 2:
		var hp:float=g.health[i]
		var color:=ID if hp>42. else ALERT
		ui.mono("07" if i==0 else "12",left,y+28.*i,16,color)
		ui.progress(Vector2(left+34.,y+i*28.),131.,hp*.01,color,3.26)
	if g.done:return
	var aim:Vector2=ui.to_local_ui(g.flight.image(g))
	_targets(g,ui,mid)
	_reticle(g,ui,aim)
	if tracking:
		var start:=Vector2(29.,h-64.)
		ui.progress(start,minf(212.,w*.38),g.progress/g.FINISH,ID,3.3)
		ui.mono("%03d M   /  %02d"%[ceili(g.FINISH-g.progress),g.score],30.,h-33.,16,glint)
		var heat:="过热" if g.lockout>.0 else "机炮"
		ui.txt(heat,186.,h-33.,16,CAUTION if g.lockout>.0 else glint,-1,53.,3)
	var hint:=""
	if not tracking:
		if g.thermal:hint="按 "+radar+" 切到光学，核实红框里的车" if not touch else "切到光学，看清前车的车顶"
		elif not g.near:hint="将准星移到前车，按住"+sight+"放大" if not touch else "滑动瞄准前车，按住放大"
		else:hint="对准前车的白布，保持一秒"
	elif g._auto:hint="示范中，操作即可接手"
	elif hot and g.thermal:hint="热成像受干扰，切换光学"
	elif (g.stage==0 and g.t<5.) or g._hint>.0:hint="瞄准红框，用"+trigger+"点射" if not touch else "滑动瞄准红框，短按开火"
	if hint!="":
		var hint_at:=Vector2(w*.5,133. if not small else 177.)
		if absf(aim.y-hint_at.y)<73. and absf(aim.x-hint_at.x)<262.:
			hint_at=Vector2(202.,106.) if not small else Vector2(w*.5,h*.67)
		_label(ui,hint,hint_at,DAY,18 if not small else 17,448.)
	if touch:
		if not ui.tall:
			ui._round("attack",92.,h-178.,88.,CAUTION if tracking else SKY,1. if tracking else .001,"开火" if tracking else "保险","attack" if tracking else "lock")
			ui._round("swap",w-88.,h-260.,84.,DAY,1.,"切换","eye")
			ui._round("aim",w-220.,h-120.,94.,DAY,1.,"放大","aim")
			ui._round("attack",w-94.,h-126.,122.,CAUTION if tracking else SKY,1. if tracking else .001,"开火" if tracking else "保险","attack" if tracking else "lock")
		else:
			ui._round("swap",w-83.,h-268.,79.,DAY,1.,"切换","eye")
			ui._round("aim",w-201.,h-133.,88.,DAY,1.,"放大","aim")
			ui._round("attack",w-82.,h-136.,117.,CAUTION if tracking else SKY,1. if tracking else .001,"开火" if tracking else "保险","attack" if tracking else "lock")
	else:
		ui.txt(sight+" 放大    "+radar+" 切换镜头    "+trigger+" 开火",w-30.,h-37.,17,DAY,1,w-288.,3)
