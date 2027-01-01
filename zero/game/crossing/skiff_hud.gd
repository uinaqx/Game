extends RefCounted
const BONE=Color("e8e5da")
const PINE=Color("bbccac")
const INK=Color("121612ce")
const RED=Color("ff6657")
const DIM=Color("9d9b8f")

# While the camera travels from the helm to the gun, the target is off
# centre. Track the actual point of impact for that half second.
static func _reticle(g,ui,mid:Vector2)->Vector2:
	if g._cam and g.view and g.view._station and g.view._station._blend<1.:
		var impact:Vector3=g.cannon._trace().at
		if not g._cam.is_position_behind(impact):
			return ui.to_local_ui(g._cam.unproject_position(impact))
	return mid

static func paint(g,ui,area:Rect2)->void:
	var touch:bool=ui.mobile and not ui.pad
	var c=g.cannon
	var w:float=ui.w
	var h:float=ui.h
	var mid:=area.get_center()
	var hot:bool=g.gunning()
	if g.done:return
	var tl:=Vector2(23.,23.)
	var life:float=g.hp/g.max_hp
	var tint:=BONE if life>.39 else RED
	ui._shade_at(Rect2(tl,Vector2(176.,61.)),.65,true)
	ui.icon("boat",tl.x+22.,tl.y+21.,27.,tint)
	ui.mono("%d"%ceili(g.hp),tl.x+47.,tl.y+21.,22,tint)
	ui.mono("%02d"%roundi(g.speed*3.6)+" KM/H",tl.x+163.,tl.y+22.,14,DIM,1)
	ui.progress(tl+Vector2(13,43),149.,life,tint,4.)
	if hot:
		var pos:=Vector2(25.,h-92.)
		if touch:pos.y=h-104.
		var panel:=Rect2(pos,Vector2(200.,65.))
		ui._shade_at(panel,.7,true)
		ui.icon("bolt" if c.rocket else "ammo",pos.x+26.,pos.y+26.,30.,PINE)
		ui.txt("火箭弹" if c.rocket else "重机枪",pos.x+51.,pos.y+25.,20,BONE)
		if c.cd>.001:ui.mono("%.1fs"%c.cd,pos.x+180.,pos.y+24.,18,DIM,1)
		else:ui.mono("RKT",pos.x+180.,pos.y+24.,15,PINE,1)
		ui.progress(pos+Vector2(14.,48.),168.,1.-c.cd/c.REARM,PINE,3.)
		var mark:=_reticle(g,ui,mid)
		var gap:=13. if c.rocket else 7.
		var colored:=PINE if c.rocket and c.cd>0. else BONE
		for j in 4:
			var n:=Vector2.from_angle(j*PI*.5)
			var a:=mark+n*gap
			var b:=a+n*(12. if c.rocket else 7.)
			ui.draw_line(a,b,INK,3.5)
			ui.draw_line(a,b,colored,1.46)
			if c.hit>0.:
				var d:=n.rotated(.7854)
				ui.draw_line(mark+d*8.,mark+d*16.,RED if c.kill>0. else BONE,2.)
		ui.dot(mark.x,mark.y,1.87,BONE)
		if c.rocket:ui.stroke(mark.x,mark.y,gap+6.,Color(colored,.56),1.1)
		if g._cam:
			for u in c.units:
				if not u.on or u.hp<=0. or u.s<g.course+2. or u.s-g.course>82.:continue
				var pt:Vector3=u.aim+Vector3.UP*(u.ext.y+.71)
				if g._cam.is_position_behind(pt):continue
				var e:Vector2=ui.to_local_ui(g._cam.unproject_position(pt))
				# Only damage to a visible target earns a short health readout.
				# Attack timing and enemies outside the camera stay unmarked.
				if u.hp>=u.max or u.s-g.course>62. or u.damage_age>=.92:continue
				if e.x<31. or e.x>w-31. or e.y<22. or e.y>h-96.:continue
				if not c.clear_channel(c.camera_origin,u.aim):continue
				var amount:=1.-smoothstep(.61,.92,float(u.damage_age))
				var at:=e-Vector2(17.,.0)
				ui.draw_rect(Rect2(at-Vector2.ONE,Vector2(36.,5.)),Color(INK,.72*amount))
				ui.progress(at,34.,u.trail,Color("efac68",amount),3.)
				ui.progress(at,34.,u.hp/u.max,Color(BONE,amount),3.)
		if touch:
			if not ui.tall:
				ui._round("attack",92.,h-180.,88.,BONE,1.,"开火","fire")
				ui._round("attack",w-96.,h-108.,122.,BONE,1.,"开火","fire")
				ui._round("aim",w-90.,h-232.,92.,BONE,1.,"瞄准","aim")
				ui._round("swap",w-216.,h-88.,88.,PINE,1.,"切换","switch")
			else:
				ui._round("attack",w-93.,h-113.,112.,BONE,1.,"开火","fire")
				ui._round("swap",w-190.,h-64.,82.,PINE,1.,"切换","switch")
				ui._round("aim",w-89.,h-227.,79.,BONE,1.,"瞄准","aim")
	elif touch and g.stage<3:
		if not ui.tall:
			ui._round("job_port",96.,h-102.,108.,BONE,1.,"左舵","left")
			ui._round("job_starboard",222.,h-102.,108.,BONE,1.,"右舵","right")
			ui._round("job_go",w-96.,h-104.,112.,BONE,1.,"加速","up")
			ui._round("job_trim",w-224.,h-100.,100.,BONE,1.,"减速","down")
		else:
			for i in 2:
				ui._round("job_port" if i==0 else "job_starboard",82.+i*109.,h-91.,98.,BONE,1.,"左舵" if i==0 else "右舵","left" if i==0 else "right")
			ui._round("job_go",w-73.,h-95.,100.,BONE,1.,"加速","up")
			ui._round("job_trim",w-184.,h-93.,93.,BONE,1.,"减速","down")
	if g.teach_time>0.:
		var label:=""
		if g.teach_id=="deck":
			label="自动驾驶  /  拖动开火键瞄准    切换火箭弹" if touch else ("自动驾驶    RT 开火    Y 切换火箭弹" if ui.pad else "自动驾驶    左键开火    E 切换火箭弹")
		else:label="按住方向转舵，松开回正" if touch or ui.pad else "按住 A / D 转舵    W 加速    S 减速"
		var span:=minf(w-68.,ui.measure(label,19)+58.)
		var y:=62. if hot and not touch and w>964. else (h-135. if not hot and not touch else 123.)
		ui._shade_at(Rect2(mid.x-span*.5,y-19.,span,38.),.69)
		ui.txt(label,mid.x,y,19,BONE,0,span-20.,3)
	if g.damage_flash>0.:
		var hue:=Color(RED,g.damage_flash*(.18 if g.reduced else .44))
		ui.blend(Rect2(area.position,Vector2(area.size.x,h*.23)),hue,Color(RED,.0))
		ui.blend(Rect2(area.position+Vector2(0.,area.size.y-h*.23),Vector2(area.size.x,h*.23)),Color(RED,.0),hue)
	if g.fade>.0:
		ui.draw_rect(area,Color(INK,g.fade))
		ui.mono("03:24   /   07",mid.x,mid.y,24,Color(BONE,g.fade),0)
