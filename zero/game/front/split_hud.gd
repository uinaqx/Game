## One overlay per local camera. All projections belong to the current
## SubViewport. The shared radio and pause layer sits outside these views.
extends "res://ui/action.gd"

const FIELD=preload("res://front/command_hud.gd")
const AID:=Color("ff8878")
const PING:=Color("9edfff")
const NAMES:=["周恪","邵宁"]
var seat:=0
var lens:Camera3D

# In a short horizontal pane, raise only the optical readout. Preserve
# the full projection when drawing the glass, scale and aiming marks.
class SplitGlass extends "res://ui/optic.gd":
	var readout:=Rect2()
	func _camera(ui:Hud)->Camera3D:
		return ui.lens
	func _telemetry(ui:Hud,sim,alpha:float,blocked:bool)->void:
		var viewport:=ui.frame
		ui.frame.position.y-=maxf(.0,panel_rect(ui).end.y-ui.h*.86)
		readout=panel_rect(ui)
		super._telemetry(ui,sim,alpha,blocked)
		ui.frame=viewport

var _glass:=SplitGlass.new()

func fit()->void:
	var pixels:=get_viewport().get_visible_rect().size
	ui_scale=maxf(.1,minf(pixels.x/610.,pixels.y/448.))
	w=pixels.x/ui_scale
	h=pixels.y/ui_scale
	left=.0
	top=.0
	right=w
	bottom=h
	origin=Vector2.ZERO
	frame=Rect2(origin,Vector2(w,h))
	tall=w<h
	mobile=false
	pad=seat==1
	clock=g.clock
	zones.clear()
	_panels.clear()
	draw_set_transform(origin,.0,Vector2.ONE*ui_scale)

func _down(unit:Dictionary)->bool:
	# The first operator retains one hit point during the rescue window.
	return unit.get("down",false) or unit.hp<=.0

func _draw()->void:
	_panels.clear()
	if not g or g.mode!="fight" or not is_instance_valid(g.fight) or not is_instance_valid(lens):return
	var sim=g.fight.sim
	if not sim or not sim.get("ally") or sim.player.is_empty():return
	fit()
	var self_unit:Dictionary=sim.player if seat==0 else sim.ally
	var mate:Dictionary=sim.ally if seat==0 else sim.player
	var alive:bool=not _down(self_unit) and not sim.lost
	_glass.readout=Rect2()
	var scope=g.fight if seat==0 else g.duo
	var scoped:bool=alive and scope.magnify>.001 and _glass.draw(self,scope)
	_optic_box=_glass.readout
	if _optic_box.has_area():_panels.append(_optic_box)
	_panels.append(Rect2(.0,.0,w,80.))
	_panels.append(Rect2(.0,h*.87,w,h*.13))
	_meters.update(sim)
	_meters._sample(sim.ally)
	if seat==0:
		_sights.observe(sim)
		if alive:_sights.incoming(self,sim)
	elif self_unit.hit>.0 and alive:
		veil(Rect2(.0,.0,w,h*.16),Color(AID,.28*self_unit.hit/.125),true)
	_header(sim,self_unit,mate)
	_cooperation(sim)
	if alive:
		if seat==0:
			# A target directly behind the crosshair must not put its health
			# bar over the bore. Release this area for the reload cue.
			var slot:=_panels.size()
			_panels.append(Rect2(frame.get_center()-Vector2(36.,30.),Vector2(72.,60.)))
			_tells(sim)
			_panels.remove_at(slot)
		else:_second_threats(sim)
	_markers(sim,self_unit,mate,scoped)
	if sim.get("battle"):preload("res://front/coast_hud.gd").draw(self,sim,lens,scoped,seat)
	if not alive:return
	if g.get("locker")!=null:g.locker.paint_pickup(self,seat==1,true)
	if seat==0:_sights.paint(self,sim,_panels)
	elif not sim.partner.waiting and self_unit.hand!="knife":
		if not scoped:_second_sight(self_unit)
		elif self_unit.hit_confirm>.0 and not self_unit.last_shot.is_empty():
			_sights._confirm(self,frame.get_center(),self_unit.last_shot,self_unit.shot_age,clampf(1./ui_scale,1.,1.35))

func _team_color(i:int)->Color:
	return FIELD.PALE if i==0 else FIELD.SKY

func _life(unit:Dictionary,i:int,y:float,primary:bool)->void:
	var dye:=AID if unit.hp<unit.max_hp*.28 else _team_color(i)
	var width:=141. if primary else 119.
	var px:=17 if primary else 14
	mono("P%d"%(i+1),20.,y,px+1,dye)
	txt(NAMES[i],53.,y,px,WHITE if primary else dye,-1,41.,3)
	if _down(unit):
		_glyph("plus",13.+width,y,18.,AID)
		draw_rect(Rect2(20.,y+13.,width,3.),Color(AID,.4))
		return
	mono("%d"%ceili(maxf(unit.hp,.0)),20.+width,y,px+2,dye,1)
	_meters.paint(self,unit.uid,Rect2(20.,y+13.,width,5. if primary else 3.),dye)

func _goal(sim)->Vector3:
	if sim.get("battle") and (sim.battle.lookout() or sim.battle.blocked(sim) or sim.carrying()):return Vector3.INF
	if sim.task<2:return sim.layout.stations[sim.task][seat]
	if sim.complete:return sim.layout.exit
	return Vector3.INF

func _header(sim,unit:Dictionary,mate:Dictionary)->void:
	veil(Rect2(0.,0.,w,102.),Color(SMOKE,.76),true)
	_life(unit,seat,24.,true)
	_life(mate,1-seat,55.,false)
	var x:=w*.5
	var goal:=_goal(sim)
	var title:String=sim.battle.label(sim) if sim.get("battle") else sim.action_name() if goal.is_finite() else "清理出口"
	txt(title,x,25.,20 if g.shelf.prefs.large else 18,WHITE,0,w-348.,3)
	var distance:="%d m"%ceili(unit.pos.distance_to(goal)) if goal.is_finite() else "%d / %d"%[sim.kills,sim.total]
	if sim.get("battle") and not goal.is_finite():
		var b=sim.battle
		if b.lookout():distance="02 / 02" if b.pair==1 else "01 / 02"
		elif sim.carrying():distance="%d m"%ceili(unit.pos.distance_to(b.aid.SAFE))
		elif b.blocked(sim):distance="%d / %d"%[b.tanks.size()-b.tanks.filter(func(t):return not t.down).size(),b.tanks.size()]
		else:distance="…"
	mono(distance,x-13.,52.,16,FIELD.PALE,1)
	line(x,46.,x,58.,Color(TEXT,.55))
	txt("G 标记" if seat==0 else "↓ 标记",x+13.,52.,15,TEXT,-1,69.,2)
	if sim.lever>.0:progress(Vector2(x-71.,68.),142.,sim.lever,FIELD.SKY,3.)
	if sim.get("smoke")!=null and _optic_box.size.x<=.0:
		var available:bool=sim.smoke.charges[seat]>0
		var amount:String=("H" if seat==0 else "↑") if available else "%ds"%ceili(sim.smoke.cooldown[seat])
		txt("烟幕  "+amount,20.,90.,15,_team_color(seat) if available else TEXT,-1,125.,3,true)
		_panels.append(Rect2(7.,76.,126.,30.))
	var hand:String=unit.hand
	var tint:=_team_color(seat)
	var suppressed:bool=hand=="pistol" and unit.get("suppressed",false)
	_arms.glyph(self,hand,Vector2(w-131.,24.),64.,tint,suppressed)
	txt("消音手枪" if suppressed else WEAPONS[hand],w-19.,24.,17,WHITE,1,77.,3)
	if hand=="knife":
		if seat==1:
			txt("近身",w-19.,54.,16,tint,1)
			return
		_glyph("ultimate",w-74.,54.,18.,tint)
		mono("%d%%"%int(unit.focus),w-19.,54.,16,tint,1)
		return
	if unit.reload>.0:
		txt("装填",w-161.,55.,16,tint,-1,43.,3)
		mono("%.1fs"%(.1*ceilf(unit.reload*10.)),w-19.,54.,18,tint,1)
		progress(Vector2(w-161.,67.),142.,Sights.reload_fraction(unit),tint,3.)
		return
	var ink:=AID if Sights.low_ammo(unit) else WHITE
	mono("%02d"%unit.ammo,w-56.,54.,25,ink,1)
	mono("/%02d"%unit.capacity,w-19.,56.,15,TEXT,1)
	# Each notch on the belt represents five rounds. Keep partial groups.
	var stride:=67./float(ceili(unit.capacity/5.))
	for i in range(0,unit.capacity,5):
		var count:=mini(5,unit.capacity-i)
		progress(Vector2(w-161.+stride*(i/5),52.),stride-2.,float(unit.ammo-i)/count,ink,5.)

func _cooperation(sim)->void:
	if sim.lost:return
	var rescue:float=sim.get("rescue_time") if sim.get("rescue_time")!=null else .0
	var key:=""
	var note:=""
	var hue:=FIELD.SKY
	if rescue>.0:
		hue=AID
		note="等待救援" if seat==0 else "靠近周恪"
		if seat==1 and sim.partner.can_revive(sim):
			key="A"
			note="扶起周恪"
		note+="  %d 秒"%ceili(rescue)
	elif sim.ally.down:
		hue=AID
		if seat==1:
			var seconds:=ceili(sim.partner.bandage_time())
			note="包扎中  %d 秒"%seconds if seconds>0 else "包扎中"
		elif sim.partner.prompt(sim)!="":
			key="F"
			note=sim.partner.prompt(sim)
		else:note="靠近邵宁救援"
	elif sim.ready and sim.confirmed:note="协作中"
	elif seat==0:
		note=sim.prompt()
		if note!="":key="F"
		elif sim.confirmed:note="等邵宁就位"
	elif sim.partner.waiting:
		key="A"
		note="取消就位"
	elif sim.task<2 and sim.partner.can_operate(sim):
		key="A"
		note="协作"
	elif sim.complete and sim.ally.pos.distance_to(sim.layout.exit)<2.:note="等周恪确认"
	if note=="":return
	var y:=h*.795
	if _optic_box.has_area():y=minf(y,_optic_box.position.y-34.)
	var px:=21 if g.shelf.prefs.large else 19
	var width:=measure(note,px)+(37. if key else .0)
	var x:=(w-width)*.5
	var area:=Rect2(x-15.,y-21.,width+30.,42.)
	_panels.append(area)
	_shade_at(area,.57)
	if key:
		stroke(x+14.,y,14.,hue,1.7)
		mono(key,x+14.,y,17,hue,0)
		x+=37.
	txt(note,x,y,px,WHITE if key else hue,-1,width,3)

# Prefer the projected point. If it falls behind a player, the direction
# in that player's own ground plane determines the edge arrow.
func _pin(p:Vector3,text:String,ink:Color,symbol:String)->void:
	var mid:=frame.get_center()
	var at:=Vector2.INF
	if not lens.is_position_behind(p):at=to_local_ui(lens.unproject_position(p))
	var anchor:=at
	var bounds:=Rect2(44.,114.,w-88.,h*.87-142.)
	var edge:=not bounds.has_point(at)
	var way:=Vector2.ZERO
	if edge:
		way=(at-mid).normalized() if at.is_finite() else Sights.bearing(lens.global_basis,p-lens.global_position)
		if way.is_zero_approx():way=Vector2.DOWN
		var stop:=bounds.end if way.y>=.0 else bounds.position
		var reach:=minf((mid.x-44.)/maxf(.001,absf(way.x)),absf(stop.y-mid.y)/maxf(.001,absf(way.y)))
		at=mid+way*reach
	elif at.distance_to(mid)<64.:
		at.y=mid.y-73.
	var offset:=.0
	var area:=Rect2()
	for delta:float in [.0,-41.,41.,-82.,82.]:
		var q:=at+Vector2.DOWN*delta
		if q.distance_to(mid)<59. or not bounds.grow(1.).has_point(q):continue
		var box_r:=Rect2(q-Vector2(36.,29.),Vector2(72.,39.))
		if not Sights.clear_area(box_r,_panels):continue
		area=box_r
		offset=delta
		break
	if not area.has_area():return
	_panels.append(area)
	at.y+=offset
	if not edge and symbol=="ping" and at.distance_to(anchor)>19.:
		# A shifted pin indicates the selected point, not a second target.
		var dir:=at.direction_to(anchor)
		var reach:=minf(at.distance_to(anchor)-4.,at.distance_to(mid)-40.)
		if reach>12.:FIELD._segment(self,at+dir*10.,at+dir*reach,Color(ink,.8),1.3)
	if edge or symbol=="friend":
		if not edge:way=Vector2.DOWN
		for side:float in [-1.,1.]:FIELD._segment(self,at,at-way.rotated(.66*side)*11.,ink,2.)
	elif symbol=="aid":
		for axis:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:FIELD._segment(self,at-axis*8.,at+axis*8.,ink,3.)
	elif symbol=="ping":
		stroke(at.x,at.y,7.,Color(SMOKE,.84),4.)
		stroke(at.x,at.y,7.,ink,1.8)
		dot(at.x,at.y,2.,ink)
	else:
		for i in 4:
			var leg:=Vector2.UP.rotated(i*PI*.5)*7.
			FIELD._segment(self,at+leg,at+leg.orthogonal(),ink)
	if text!="":txt(text,at.x,at.y-21.,15,ink,0,69.,3)

func _markers(sim,unit:Dictionary,mate:Dictionary,scoped:bool)->void:
	var down:=_down(mate)
	if down:_pin(mate.pos+Vector3.UP*1.45,"救援",AID,"aid")
	if sim.get("ping_time")!=null and sim.ping_time>.0 and sim.get("ping") is Vector3 and sim.ping.is_finite():
		_pin(sim.ping,"标记",PING,"ping")
	if scoped:return
	if not down:
		_pin(mate.pos+Vector3.UP*2.19,"P%d"%(2-seat),_team_color(1-seat),"friend")
	var goal:=_goal(sim)
	if not goal.is_finite() or _down(unit) or down:return
	if unit.pos.distance_to(goal)<1.85:return
	var at:=goal+Vector3.UP*1.7
	if sim.task<2 and sim.layout.has("handles"):at=sim.layout.handles[sim.task][seat]+Vector3.UP*.43
	_pin(at,"",FIELD.PALE,"goal")

func _second_threats(sim)->void:
	var a:Dictionary=sim.ally
	var danger:Dictionary={}
	if not sim._ending:
		for foe in sim.foes:
			for shell in foe.munitions:
				if shell.kind!="grenade":continue
				if (danger.is_empty() or shell.left<danger.left) and sim.blast_reaches(shell):danger=shell
	if not danger.is_empty():_fuse(sim,danger,lens)
	var mid:=frame.get_center()
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if f.hp<=.0:continue
		var warning:=Sights.has_tell(f,true)
		if not warning and i!=a.get("aim_id",-1) and not _meters.draining(f.uid):continue
		var eye:=Sights.face_point(g.fight,f)
		var visible_here:bool=not lens.is_position_behind(eye) and sim.space.cast(lens.global_position,eye).zone=="miss"
		if visible_here and sim.get("smoke")!=null and sim.smoke.blocks(a.pos,f.pos):visible_here=false
		var at:=to_local_ui(lens.unproject_position(eye)) if visible_here else Vector2.INF
		if warning:
			var urgent:bool=f.warning_left<=.22 and sim.defence.has_method("threatens_partner") and sim.defence.threatens_partner(sim,f)
			var way:=Sights.bearing(lens.global_basis,f.pos-a.pos)
			var side:=-1. if at.x<mid.x else 1.
			var pos:=at+Vector2(side*42.,-8.)
			if pos.distance_to(mid)<62.:pos.x=mid.x+side*62.
			var r:=Rect2(pos-Vector2.ONE*30.,Vector2.ONE*60.)
			if not frame.encloses(r) or not Sights.clear_area(r,_panels):
				_offscreen(way,f.warning,f.warning_left)
			else:
				_sights.flash(self,pos,f.warning=="red",f.warning_left,24.)
				if urgent and a.dodge_cd<=.0:_glyph("dodge",pos.x,pos.y+21.,19.,Sights.DODGE)
				_panels.append(r)
		if not at.is_finite():continue
		var above:=eye+Vector3.UP*.48
		if lens.is_position_behind(above):continue
		var bar:=Rect2(to_local_ui(lens.unproject_position(above))-Vector2(30.,2.),Vector2(60.,4.))
		if not frame.encloses(bar) or bar.grow(24.).has_point(mid) or not Sights.clear_area(bar.grow(4.),_panels):continue
		draw_rect(bar.grow(2.),Color(DARK,.8))
		_meters.paint(self,f.uid,bar,AID)
		_panels.append(bar.grow(4.))

func _second_sight(a:Dictionary)->void:
	var at:=frame.get_center()
	var unit:=clampf(1./ui_scale,1.,1.35)
	var span:=h if lens.keep_aspect==Camera3D.KEEP_HEIGHT else w
	var gap:=Sights.gap(span,lens.fov,a.get("spread",.0),float(a.get("aiming",false)))
	if not g.shelf.prefs.reduced:gap+=a.get("recoil",.0)*3.
	var blocked:bool=a.get("aim_blocked",false)
	var tint:=Sights.VERMILION if blocked or a.ammo==0 else Sights.GOLD if a.get("aim_zone","")=="head" else Sights.IVORY
	if a.reload>.0:
		stroke(at.x,at.y,15.*unit,Color(SMOKE,.82),4.)
		arc(at.x,at.y,15.*unit,Sights.reload_fraction(a),Sights.GOLD,2.5)
	elif blocked:
		stroke(at.x,at.y,8.*unit,tint,2.)
		_sights._mark(self,at-Vector2(6.,-6.)*unit,at+Vector2(6.,-6.)*unit,tint,1.9)
	else:
		for axis:Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			if axis==Vector2.UP and a.get("aiming",false):continue
			_sights._mark(self,at+axis*gap,at+axis*(gap+7.*unit),tint,1.8*unit)
	dot(at.x,at.y,2.9*unit,Sights.INK)
	dot(at.x,at.y,1.65*unit,tint)
	if a.get("hit_confirm",.0)>.0 and not a.last_shot.is_empty():
		_sights._confirm(self,at,a.last_shot,a.shot_age,unit)
