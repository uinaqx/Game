## No score or input modal in the induction lane. One current instruction
## and, only when it is needed, the next physical destination.
extends RefCounted
const H=preload("res://ui/console.gd")
const Room=preload("res://combat/tutorial_plan.gd")
const ScriptLines=preload("res://story/script18.gd")
const ACTION:=["疾跑","闪避","贴靠","沿墙移动","切换武器","瞄准射击","探头射击","拾取替换","归还装备"]
const SUBTLE:=Color("aedcc8")
const HONEY:=Color("f1dcae")
const ROUTE:=[Vector3.INF,Vector3.INF,Vector3(0.,1.04,-8.92),
	Vector3(0.,1.04,-8.92),Vector3.INF,Vector3(3.51,1.29,-20.48),Room.LEAN_MARK+Vector3(0.,1.48,-.46),
	Vector3(3.24,.24,-30.47),Vector3(0.,1.34,-38.67)]
static func _tip(s,touch:bool,pad:bool)->String:
	var cover:="按十字右" if pad else "按 Z"
	var attach:="点右侧「贴靠」" if touch else cover+" 贴住"
	var release:="点「松开」" if touch else cover+" 松开"
	var change:="点右上角的突击步枪" if touch else "按十字左切回步枪" if pad else "按 3 换回突击步枪"
	var aim:="按住瞄准，拖动对准后点开火" if touch else "按住 LT，RT 开火" if pad else "按住右键，左键开火"
	if s.help_age>.0 and not s.guidance.is_empty():return s.guidance
	match s.lesson:
		0,1:
			if touch:
				if s.lesson==0:return "拖动左摇杆移动，推满或点「疾跑」"
				return "拖动左摇杆选方向，点右下角「闪避」"
			if pad:return "左摇杆移动，推到底疾跑，再按 B 闪避"
			return "WASD 移动　长按 Shift 疾跑　空格 闪避"
		2,3:
			if not s.at_box(Room.BARRICADE):
				if s.wall.active():return release+"，绕到矮箱正面"
				if s.player.pos.z< -9.:return "绕到矮箱正面，"+attach
				return "靠近矮箱，"+attach
			if s.lesson==2:return "保持贴靠"
			if s.left>=s.STRAFE:return "贴着箱子，往右走一段"
			if s.right>=s.STRAFE:return "贴着箱子，往左走一段"
			if touch:return "贴住箱子，左右推摇杆各走一段"
			return "贴住箱子，向左、向右各走一段"
		4:
			if touch:return "点右上角的突击步枪" if s.switched else "点右上角的冲锋枪"
			if pad:return "按十字左切回突击步枪" if s.switched else "按十字左切到冲锋枪"
			return "按 3 或用滚轮切回突击步枪" if s.switched else "按 4 或用滚轮切到冲锋枪"
		5:
			if s.wall.active():return "点松开，离开掩体" if touch else cover+" 离开掩体"
			if s.player.hand!="rifle":return change
			if s.player.pos.z<-19.:return "回到白靶正面，从有圆环的一侧射击"
			return aim+"，打中白靶"
		6:
			if s.player.hand=="knife":return change
			if s.marked:
				if touch:return "停止开火，退出瞄准，退回墙后"
				return "松开瞄准和开火，退回墙后"
			if not s.at_box(Room.PARTITION):
				if s.wall.active():return release+"，绕到高墙正面"
				if s.player.pos.z< -24.85:return "绕回高墙正面，靠近亮起的墙角"
				return "靠近高墙右侧的标记，"+attach
			if s.wall.side==.0:return "向右推摇杆，贴墙移到右端" if touch else "贴着墙移动到右端"
			return aim+"，击中蓝灰靶" if s.wall.peek>.7 else "按住"+("瞄准" if touch else " LT " if pad else "右键")+"探头"
		7:
			if s.wall.active():return "点松开，离开掩体" if touch else cover+" 离开掩体"
			if s.player.hand not in s.Kit.PRIMARY:
				if touch:return "点右侧要换下的主武器"
				return "按十字左选要换下的主武器" if pad else "按 3 或 4，选要换下的主武器"
			if not s.at_mat():return "绕过高墙，靠近地垫上的霰弹枪"
			var key:=" A" if pad else " F"
			if touch:return "先松手，再按住下方换枪图标" if s._wait_take else "按住下方换枪图标，换下手里的枪"
			if s._wait_take:return "先松开，再长按"+key
			return "长按"+key+"，换下手里的枪"
		_:return "走进亮起的出口，挂回练习枪"

# Keep the locator pinned to the correct face until attachment. A key
# only appears where the cover query would actually engage that face.
static func _attach(ui,s,mark:Vector2,tall:bool)->void:
	var touch:bool=ui.mobile and not ui.pad
	var bound:int=Room.PARTITION if tall else Room.BARRICADE
	var at:Dictionary=s.wall.best(s)
	var near:bool=not s.wall.active() and at.get("block",-1)==bound and at.normal==Vector3.BACK
	var along:bool=s.wall.active() and s.at_box(bound)
	var key:="贴靠" if touch else "十字右" if ui.pad else "Z"
	var tint:Color=HONEY if near else SUBTLE
	var size:=15. if not tall else 18.
	var anchor:=mark
	# Near a wall the actual chest may be under the crosshair or behind
	# the player's shoulder. Keep the cue above the in-world lights.
	var offset:=74. if near else 45. if tall else 15.
	anchor.y=clampf(anchor.y-offset,138.,ui.h-126.)
	anchor.x=clampf(anchor.x,64.,ui.w-64.)
	var pulse:float=0. if ui.g.shelf.prefs.reduced else 2.5*cos(s.local_time*4.)
	anchor.y+=pulse
	for i in 2:
		var ink:=Color(H.SMOKE,.9) if i==0 else tint
		for side:float in [-1.,1.]:
			ui.line(anchor.x+side*size*.67,anchor.y-size*.41,anchor.x,anchor.y,ink,5.9 if i==0 else 2.8)
	if near:
		var r:=Rect2(anchor.x-49.,anchor.y-48.,98.,30.)
		var center:=r.get_center()
		ui._shade_at(r,.73)
		ui.txt(key if ui.pad or touch else "Z  贴靠",center.x,center.y,19,HONEY,0,98.,4)
		ui._panels.append(r)
	elif tall and not along and not s.wall.active() and s.player.pos.z> -24.85:
		ui.txt("贴靠点",anchor.x,anchor.y-27.,18,tint,0,90.,4)

static func _route(ui,s)->void:
	if s.exit_time>.0:return
	var point:Vector3=ROUTE[s.lesson]
	if s.lesson==6 and s.at_box(Room.PARTITION) and s.wall.side!=.0:point=Room.PLATES[1]+Vector3.UP*1.25
	if not point.is_finite():return
	if s.lesson in [2,3] and s.at_box(Room.BARRICADE):return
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
		if target:return
		if s.lesson in [2,3,6]:
			_attach(ui,s,marker,s.lesson==6)
			return
		if distance<1.59:return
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
	var area:=Rect2(0.,0.,wide+12.,115.)
	ui._panels.append(area)
	ui._shade_at(area,.57,true)
	ui.line(26.,24.,26.,49.,SUBTLE,3.)
	ui.txt("虚拟训练",38.,36.,18,H.WHITE,-1,92.,3)
	ui.mono("%02d / 08"%mini(s.lesson+1,8),131.,36.,17,SUBTLE)
	ui.txt(ACTION[s.lesson],225.,36.,17,SUBTLE,-1,104.,3)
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
	if s.can_exchange():ui._arms.exchange(ui,"shotgun",s.player.hand,s.pickup/s.HOLD)
	if s.talk!="" and ui.g.shelf.prefs.captions:
		var words:=ScriptLines.who(s.talk)+"　"+ScriptLines.text(s.talk)
		var width:=minf(ui.w-110.,890.)
		if not ui.tall:width=minf(width,ui.w-556.)
		var size:=23 if large else 21
		var lines=ui.wrapped(words,width,size)
		var bottom:float=ui.h-(45. if touch else 78.)
		# Portrait aiming and cover controls sit above the fire button.
		if touch and ui.tall:bottom=ui.h-475. if ui.h>=1000. else 168.
		var y:float=bottom-(lines.size()-1)*size*1.35
		for row in lines:
			ui.txt(row,ui.w*.5,y,size,H.WHITE,0,width+18.,5)
			y+=size*1.35
	if s.exit_time>.75:
		ui.box(ui.frame,Color(H.SMOKE,smoothstep(.75,1.24,s.exit_time)))
