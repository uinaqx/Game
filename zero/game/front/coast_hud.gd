## Shared optic markings. Each seat projects from its own sight, and the
## partner never names an enemy that the current camera cannot see.
extends RefCounted
const UP:=Vector3.UP
const WARM:=Color("ffceb0")
const READY:=Color("b0f1d4")
const NEUTRAL:=Color("e8edea")
const WARNING:=Color("ff835e")
const INK:=Color("10171cce")

static func _note(ui,p:Vector2,msg:String,color:Color,split:bool)->void:
	if msg.is_empty():return
	var px:=17 if split else 20 if ui.g.shelf.prefs.large else 18
	var w:=minf(ui.w*.58,ui.measure(msg,px))
	var origin:=Vector2(clampf(p.x,38.+w*.5,ui.w-38.-w*.5),p.y)
	ui._shade_at(Rect2(origin-Vector2(w*.5+4.,14.),Vector2(w+8.,28.)),.52)
	ui.txt(msg,origin.x,origin.y,px,color,0,w,4)

static func _bracket(ui,p:Vector2,span:float,hue:Color)->void:
	for side:float in [-1.,1.]:
		var tip:=p+Vector2.RIGHT*side*span
		for sign_y:float in [-1.,1.]:
			var a:=tip+Vector2.DOWN*sign_y*span*.77
			var b:=Vector2(-side,0.)*span*.42
			var c:=Vector2(0.,-sign_y)*span*.38
			for k in [3.8,1.9]:
				var ink:=INK if k>2. else hue
				ui.draw_line(a+b,a,ink,k,true)
				ui.draw_line(a,a+c,ink,k,true)

static func _post(ui,s,b,cam:Camera3D,split:bool,seat:int,scope:bool)->void:
	var mid:Vector2=ui.frame.get_center()
	var single:bool=not s.partner.local
	var key:="指令" if ui.mobile and not ui.pad else "十字下" if ui.pad else "G"
	var message:=""
	var tint:=NEUTRAL
	var step:float=minf(ui.w,ui.h)
	var radius:float=.411*step
	var slot:Vector3=b.window(s,seat)
	var actor:Dictionary=s.player if seat==0 else s.ally
	if b.hold_posts():
		if single and b.assigned<0:
			message="开镜，瞄准一人按 "+key if not scope else "瞄准一人按 "+key+" 交给邵宁"
			if b.pair==1 and actor.pos.z> -30.:message=""
		elif single:
			message="换一个目标，你来开枪" if b.ready and s.aim_id==b.assigned else "等你开枪" if b.ready else "邵宁正在瞄准"
			tint=READY if b.ready else WARM
		else:
			message="各瞄一人，同时开枪" if b.pair==0 else "换位，一人一个"
			if b._timer>.0:message="现在开枪"
		if single and actor.hand!="sniper":
			var n:int=s.loadout.find("sniper")
			if n>=0:message="切回狙击枪" if ui.mobile or ui.pad else "按 %d 切回狙击枪"%(n+1)
			tint=WARM
		if b.tip_left>.0 and b.assigned<0:message=b.tip
	var shown:=0
	for i in b.objectives(s):
		var p:Vector3=s.foes[i].pos+UP*1.49
		if cam.is_position_behind(p) or not b.visible(s,cam.global_position,p):continue
		var pt:Vector2=ui.to_local_ui(cam.unproject_position(p))
		if scope and pt.distance_to(mid)>radius:
			# Preserve player control over the sweep to the other sentry.
			# Only an unobstructed, forward target can appear on the rim.
			if b.hold_posts() and (not single or b.assigned!=i):
				var edge:Vector2=mid.direction_to(pt)
				var rim:Vector2=mid+edge*(radius-12.)
				var arrow:=WARM if b.assigned<0 else READY
				for side:float in [-1.,1.]:
					var stop:=rim-edge.rotated(side*.63)*10.
					ui.draw_line(rim,stop,INK,4.,true)
					ui.draw_line(rim,stop,arrow,2.1,true)
			continue
		if not ui.frame.grow(-33.).has_point(pt):continue
		shown+=1
		var mine:bool=b.assigned!=i
		var hue:=WARM if mine else READY
		var text:="" if b.assigned<0 else "你的目标" if mine else "邵宁的目标"
		if not single and s.ping_time>.0 and s._ping_foe==i:text="标记"
		var marker:=pt-Vector2(0.,clampf(16.+.024*step*(1. if scope else .0),17.,38.))
		if scope:marker.y-=clampf(.039*step,14.,35.)
		if marker.distance_to(mid)<35.:marker.y=mid.y-50.
		for sign_x:float in [-1.,1.]:
			var to:=marker+Vector2(sign_x*6.,-4.5)
			ui.draw_line(marker,to,INK,4.,true)
			ui.draw_line(marker,to,hue,2.,true)
		if text!="":ui.txt(text,marker.x,marker.y-19.,16,hue,0,96.,4)
	if not scope and (shown==0 or (b.pair==1 and actor.pos.z> -32.)) and slot.distance_to(actor.pos)>2.5:
		var escort:Vector3=s.layout.relay[seat] if b.pair==1 and actor.pos.z> -32. else slot
		if b.alarm and not b.visible(s,cam.global_position,slot+UP):
			escort=s.space.corner(actor.pos,slot)
		if split:ui._pin(escort+UP*1.25,"转移" if not b.alarm else "观察",WARM,"goal")
		else:_direction(ui,cam,escort+UP*1.25,"转移" if b.pair else "观察",WARM)
	if b._timer>.0 and not b.alarm:
		ui.draw_arc(mid,32.,-PI*.5,-PI*.5+TAU*clampf(b._timer/b.pair_window(s),.0,1.),44,WARM,2.6,true)
	if not message.is_empty():
		var where:=mid-Vector2(0.,.285*step)
		if not scope:where.y=maxf(121.,.195*ui.h) if not split else 116.
		if scope and ui.tall:where.y=mid.y-.31*step
		_note(ui,where,message,tint,split)

static func _direction(ui,cam:Camera3D,at:Vector3,msg:String,hue:Color)->void:
	var mid:Vector2=ui.frame.get_center()
	var delta:Vector3=cam.global_basis.transposed()*(at-cam.global_position)
	var p:Vector2=Vector2.INF
	if delta.z<-.025:p=ui.to_local_ui(cam.unproject_position(at))
	var bounds:=Rect2(67.,115.,ui.w-134.,ui.h-262.)
	if bounds.has_point(p):
		if p.distance_to(mid)<51.:p.y-=60.
		ui.stroke(p.x,p.y,7.,INK,4.)
		ui.stroke(p.x,p.y,7.,hue,2.)
	else:
		var unit:=Vector2(delta.x,-delta.y if delta.z<.0 else .0).normalized()
		if unit.length_squared()<.1:unit=Vector2.RIGHT
		p=mid+unit*minf((mid.x-98.)/maxf(.01,absf(unit.x)),(mid.y-155.)/maxf(.01,absf(unit.y)))
		if ui.mobile and not ui.pad:p=p.clamp(Vector2(135.,238.),Vector2(ui.w-215.,ui.h-236.))
		for i:float in [-1.,1.]:
			ui.draw_line(p,p-unit.rotated(.67*i)*13.,INK,5.,true)
			ui.draw_line(p,p-unit.rotated(.67*i)*13.,hue,2.4,true)
	ui.txt(msg,p.x,p.y-22.,17,hue,0,121.,4)

static func _guns(ui,s,b,cam:Camera3D,split:bool,seat:int,scope:bool)->void:
	var mid:Vector2=ui.frame.get_center()
	var actor:Dictionary=s.player if seat==0 else s.ally
	var key:="指令" if ui.mobile and not ui.pad else "十字下" if ui.pad else "G"
	var called:int=b.reticle(s,cam.global_position,-cam.global_basis.z)
	var message:=""
	var color:=READY
	var threat:=INF
	var carrying:bool=s.carrying()
	var goal_side:=Vector3.INF
	var origin:=Vector3.INF
	var found:=false
	var ground:=Vector3.INF
	var nearest:=INF
	for t in b.tanks:
		if t.down:continue
		var p:Vector3=b.tank_center(t)
		if t.lock>.0 and t.aim.distance_to(actor.pos)<5.3 and t.lock<threat:
			threat=t.lock
			origin=p
		var through:bool=b.visible(s,cam.global_position,p)
		if through and not cam.is_position_behind(p):
			var pt:Vector2=ui.to_local_ui(cam.unproject_position(p))
			if ui.frame.grow(-42.).has_point(pt) and (not scope or pt.distance_to(mid)<minf(ui.w,ui.h)*.415):
				if t.slot==called or b.marked==t.slot or b.blocked(s):
					found=true
					var hue:=READY if b.marked==t.slot else WARM
					var size:=clampf(.96*ui.h/maxf(2.,p.distance_to(actor.pos)),18.,57.)
					_bracket(ui,pt,size,hue)
					if called==t.slot:
						message=key+"  呼叫火力"
						if b.support_cd>.0:message="装填中  %.1f"%b.support_cd
					if b.marked==t.slot:
						message="收到  /  %.1f"%b.incoming
					elif called!=t.slot and not scope:
						ui.mono("%d m"%roundi(p.distance_to(actor.pos)),pt.x,pt.y-size-10.,15,hue,0)
		if b.blocked(s) and actor.pos.distance_to(p)<nearest:
			nearest=actor.pos.distance_to(p)
			# Only an exposed vehicle gets a bracket. If occluded direct
			# the team to an open observation lane, never through walls.
			ground=p if through else Vector3(8.,0.,-53. if s.index==21 else (-43. if t.slot==0 else -101.))
			goal_side=p if through else Vector3.INF
	if b.flight and b.flight.can_hit():
		var target:Vector3=b.flight.center()
		var visible:bool=b.visible(s,cam.global_position,target)
		var in_view:=false
		if visible and not cam.is_position_behind(target):
			var pix:Vector2=ui.to_local_ui(cam.unproject_position(target))
			if ui.frame.grow(-54.).has_point(pix) and (not scope or pix.distance_to(mid)<minf(ui.w,ui.h)*.4):
				in_view=true
				var shade:=WARM if b.flight.mark<.0 else READY
				var pad:=clampf(2.3*ui.h/maxf(2.,target.distance_to(actor.pos)),24.,57.)
				_bracket(ui,pix,pad,shade)
				ui.progress(pix+Vector2(-pad,-pad-8.),pad*2.,b.flight.hp,shade,2.4)
		if not in_view and not scope and b.flight.mark<.0:
			if split:ui._pin(target,"海面",WARM,"goal")
			else:_direction(ui,cam,target,"直升机" if visible else "海面",WARM)
		if b.flight.mark>=.0:message="防空组已锁定"
		elif b.flight.pointed(s,cam.global_position,-cam.global_basis.z):message=key+" 标定   /   开火压制"
		elif b.flight.clock<6.5:message="朝海面开火，或瞄准按 "+key
		if b.flight.incoming>.0 and actor.pos.distance_to(b.flight.target)<5.2:
			threat=b.flight.incoming
			origin=target
	if s.index==22 and s.task==0 and not scope and not carrying and message=="":
		if actor.pos.distance_to(s.point())<8.:message="和邵宁一起压下两个橙色把手"
		elif s._stage_time<7.:message="伤员还在登船，别让追兵冲进码头"
	if b.tip_left>.0:
		message=b.tip
		color=WARM
	if b.blocked(s) and not scope and not found and ground.is_finite() and not carrying:
		var hint:="炮车" if goal_side.is_finite() else "观察点"
		if split:ui._pin(ground+UP,hint,WARM,"goal")
		else:_direction(ui,cam,ground+UP,hint,WARM)
	if b.aid and not (b.aid.saved or b.aid.rear) and not scope:
		var patient=b.aid
		var mark:Vector3=patient.SAFE if carrying else patient.patient.pos
		var away:float=actor.pos.distance_to(mark)
		var show:bool=carrying or away<19. or (s.task==1 and actor.pos.z> -87. and b.clear_armor() and away<32.)
		if show and away>1.85:
			var phrase:="医护员" if carrying else "小陆" if split else "伤员 · 可选"
			if split:ui._pin(mark+UP,phrase,READY,"goal")
			else:_direction(ui,cam,mark+UP,phrase,READY)
	if b.blocked(s) and message=="" and found:message="瞄准炮车按 "+key
	if carrying and not scope:
		if seat==1:message="掩护周恪"
		elif b.aid.distance<2.:message="移动拖拽，开火或闪避可放手"
		else:message=""
	if b.incoming>.0:message="火力已确认  %.1f"%b.incoming
	for m in b.shells:
		if m.time<threat and m.at.distance_to(actor.pos)<5.3:
			origin=m.origin
			threat=m.time
	if is_finite(threat):
		var facing:Vector3=cam.global_basis.transposed()*(origin-actor.pos)
		var ang:=atan2(facing.z,facing.x)
		var rad:=maxf(61.,minf(ui.h,ui.w)*.176)
		var diff:=.14+.31*(1.-minf(1.,threat/1.86))
		ui.draw_arc(mid,rad,ang-diff,ang+diff,28,INK,6.,true)
		ui.draw_arc(mid,rad,ang-diff,ang+diff,28,WARNING,3.4,true)
		# The incoming bearing and the fire-control key may both matter
		# during one short exposure. Don't let one replace the other.
		var danger_y:=mid.y-rad+24.
		if danger_y<146.:danger_y=mid.y+rad-19.
		_note(ui,Vector2(mid.x,danger_y),"炮弹来袭",WARNING,split)
	if not message.is_empty():
		var y:=mid.y-minf(ui.h,ui.w)*.252 if scope else (113. if split else maxf(.182*ui.h,110.))
		_note(ui,Vector2(mid.x,y),message,color,split)
	if not split and not scope and not s.complete and s.task==2:
		var t:float=b.flight.progress() if s.index==22 else clampf((-b.ambulance_z-99.5)/44.5,.0,1.)
		ui.progress(Vector2(38.,218. if not ui.mobile else 282.),167.,t,READY,2.6)

static func draw(ui,s,cam:Camera3D,scope:bool,seat:=-1)->void:
	if s.lost or s.player.hp<=.0:return
	var b=s.get("battle")
	if not b or s.rescue_time>.0:return
	if b.lookout():_post(ui,s,b,cam,seat>=0,maxi(0,seat),scope)
	elif not b.tanks.is_empty():_guns(ui,s,b,cam,seat>=0,maxi(0,seat),scope)
