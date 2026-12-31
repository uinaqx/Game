## No score or input modal in the induction lane. One current instruction
## and, only when it is needed, the next physical destination.
extends RefCounted
const H=preload("res://ui/console.gd")
const Room=preload("res://combat/tutorial_plan.gd")
const ScriptLines=preload("res://story/script18.gd")
const ACTION:=["疾跑","侧闪","贴靠","沿墙移动","切换武器","瞄准射击","探头射击","拾取替换","归还装备"]
const SUBTLE:=Color("aedcc8")
const HONEY:=Color("f1dcae")
const ROUTE:=[Vector3(0.,0.,-4.),Vector3(0.,0.,-5.25),Vector3(0.,1.04,-8.92),
	Vector3(0.,1.04,-8.92),Vector3.INF,Vector3(3.51,1.29,-20.48),Vector3(2.35,1.35,-24.78),
	Vector3(3.24,.24,-30.47),Vector3(0.,1.34,-38.67)]
static func _tip(s,touch:bool,pad:bool)->String:
	var cover:="贴靠键" if touch else "十字右" if pad else "Z"
	var change:="切枪键" if touch else "十字左" if pad else "3"
	var aim:="按住瞄准，再点开火" if touch else "按住 LT，RT 开火" if pad else "按住右键，左键开火"
	if s.help_age>.0 and not s.guidance.is_empty():return s.guidance
	match s.lesson:
		0:
			if absf(s.player.pos.x)>2.:return "回到白线，沿线加速"
			if s.player.pos.z<=-6. and s.distance<8.:return "沿白线往回跑一段，再跑过第二盏灯"
			if s.distance>=8.:return "跑过第二盏灯"
			return "左摇杆推到底，沿白线跑过两盏灯" if pad or touch else "按住 Shift 和 W，沿白线跑过两盏灯"
		1:
			if not s.in_lane():return "回到白线末端的红色投影带"
			return "向左或向右推摇杆，再按 "+("闪避" if touch else "B") if touch or pad else "先按 A 或 D，再按空格闪出光带"
		2,3:
			if not s.at_box(Room.BARRICADE):
				if s.wall.active():return "按 "+cover+" 松开，绕到矮箱正面"
				return "靠近 03 号矮箱，按 "+cover+" 贴住"
			if s.lesson==2:return "保持贴靠"
			if s.left>=s.STRAFE:return "贴着箱子，往右走一段"
			if s.right>=s.STRAFE:return "贴着箱子，往左走一段"
			return "贴住箱子，向左、向右各走一段"
		4:
			if s.switched:return "按 "+change+" 换回突击步枪"
			if s.player.hand=="smg":return "先换回步枪，再换冲锋枪"
			return "按 "+(change if pad or touch else "4")+" 换冲锋枪"
		5:
			if s.wall.active():return "按 "+cover+" 离开掩体"
			if s.player.hand!="rifle":return "按 "+change+" 换回突击步枪"
			if s.player.pos.z<-19.:return "回到白靶正面，从有圆环的一侧射击"
			return aim+"，打中白靶"
		6:
			if s.player.hand=="knife":return "按 "+change+" 换回步枪"
			if s.marked:return "松开瞄准和开火，退回墙后"
			if not s.at_box(Room.PARTITION):
				if s.wall.active():return "按 "+cover+" 松开，回到 07 号墙正面"
				return "靠近 07 号高墙，按 "+cover+" 贴住"
			if s.wall.side==.0:return "贴着墙移动到右端"
			return aim+"，击中蓝灰靶" if s.wall.peek>.7 else "按住"+("瞄准" if touch else " LT" if pad else "右键")+" 探头，打中蓝灰靶"
		7:
			if s.wall.active():return "按 "+cover+" 离开掩体"
			if s.player.hand!="rifle":return "按 "+change+" 取出要换下的步枪"
			if not s.at_mat():return "走到高墙后的地垫旁，面向霰弹枪"
			return "按住 "+("拾取键" if touch else "A" if pad else "F")+"，用霰弹枪替换步枪"
		_:return "走进亮起的出口，挂回练习枪"

static func _route(ui,s)->void:
	if s.exit_time>.0:return
	var point:Vector3=ROUTE[s.lesson]
	if s.lesson==6 and s.at_box(Room.PARTITION) and s.wall.side!=.0:point=Room.PLATES[1]+Vector3.UP*1.25
	if not point.is_finite():return
	if s.lesson in [2,3] and s.at_box(Room.BARRICADE):return
	if s.lesson==1 and s.in_lane():return
	if s.lesson==7 and s.at_mat():return
	var distance:=Vector3(s.player.pos).distance_to(point)
	var camera:Camera3D=ui.g.cam
	var marker:Vector2=ui.to_local_ui(camera.unproject_position(point)) if not camera.is_position_behind(point) else Vector2.INF
	var margin:Rect2=ui.frame.grow(-32.)
	var target:bool=(s.lesson==5 or (s.lesson==6 and s.at_box(Room.PARTITION) and s.wall.side!=.0))
	if marker.is_finite() and margin.has_point(marker):
		if target and s.red_plate==s.lesson and s.aiming and s.aim_id==s.lesson-5 and not s.aim_blocked and not s.marked:
			var spot:Vector3=Room.PLATES[s.aim_id]+Vector3.UP*1.25
			var pin:Vector2=ui.to_local_ui(camera.unproject_position(spot))
			var r:=clampf(ui.h*.099,48.,90.)
			ui.braces(Rect2(pin-Vector2.ONE*r*.5,Vector2.ONE*r),ui.ALERT,r*.25,2.45)
		if target or distance<1.59 or s.lesson==0:return
		var x:float=marker.x
		var y:float=marker.y-29.
		if y<113. or y>ui.h-97.:return
		for k in [-1.,1.]:
			ui.line(x+k*8.,y-4.,x,y+2.,Color(H.SMOKE,.88),4.)
			ui.line(x+k*8.,y-4.,x,y+2.,H.WHITE,1.8)
		return
	var eye:=camera.global_transform
	var relative:=eye.affine_inverse()*point
	var horizontal:float=signf(relative.x)
	var x:float=ui.w*.5
	var y:float=ui.h*.45
	if marker.is_finite() and marker.x>32. and marker.x<ui.w-32.:
		x=marker.x
		y=149. if marker.y<32. else ui.h-119.
		if ui.mobile and not ui.pad:y=ui.h*.62
		ui.txt("向下看" if marker.y>32. else "向上看",x,y,17,H.WHITE,0,88.,4)
		return
	x=ui.w-54. if horizontal>0. else 54.
	ui.txt("右转" if horizontal>0. else "左转",x,y,17,H.WHITE,0,82.,4)

static func paint(ui,s)->void:
	var touch:bool=ui.mobile and not ui.pad
	var large:bool=touch or ui.g.shelf.prefs.large
	var tip:=_tip(s,touch,ui.pad)
	var px:=22 if large else 20
	var wide:=minf(ui.w-105.,maxf(267.,ui.measure(tip,px)+56.))
	var area:=Rect2(0.,0.,wide+40.,118.)
	ui._panels.append(area)
	ui.veil(area,Color(H.SMOKE,.62))
	ui.line(26.,24.,26.,49.,SUBTLE,3.)
	ui.txt("虚拟训练",38.,36.,18,H.WHITE,-1,92.,3)
	ui.mono("%02d / 08"%mini(s.lesson+1,8),131.,36.,17,SUBTLE)
	ui.txt(ACTION[s.lesson],230.,36.,17,SUBTLE,-1,96.,3)
	ui.txt(tip,26.,72.,px,HONEY if s.help_age>.0 else H.WHITE,-1,wide-36.,4)
	var ratio:=float(s.lesson)
	if s.lesson==0:ratio=s.distance/s.DIST
	elif s.lesson==3:ratio+=(s.left+s.right)/(2.*s.STRAFE)
	elif s.lesson==4 and s.switched:ratio+=.5
	elif s.lesson==6 and s.marked:ratio+=.5
	elif s.lesson==7:ratio+=s.pickup/s.HOLD
	for j in 8:
		var start:=26.+34.*j
		ui.line(start,100.,start+29.,100.,Color(H.WHITE,.32),2.)
		if ratio>j:ui.line(start,100.,start+29.*minf(ratio-j,1.),100.,HONEY if j==s.lesson else SUBTLE,2.)
	_route(ui,s)
	if s.talk!="":
		var words:=ScriptLines.who(s.talk)+"　"+ScriptLines.text(s.talk)
		var width:=minf(ui.w-110.,890.)
		if touch and not ui.tall:width=ui.w-556.
		var size:=23 if large else 21
		var lines=ui.wrapped(words,width,size)
		var y:float=ui.h-(124. if not touch else 335. if ui.tall else 45.)-(lines.size()-1)*size*1.35
		for row in lines:
			ui.txt(row,ui.w*.5,y,size,H.WHITE,0,width+18.,5)
			y+=size*1.35
	if s.exit_time>.75:
		ui.box(ui.frame,Color(H.SMOKE,smoothstep(.75,1.24,s.exit_time)))
