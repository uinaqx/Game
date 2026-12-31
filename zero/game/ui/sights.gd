## Screen-space feedback for the ballistic preview. The camera owns the bore
## direction. The centre stays on that ray even as the four marks open.
extends RefCounted
const Hud=preload("res://ui/console.gd")
const INK:=Color("050d11")
const IVORY:=Color("fcfff7")
const GOLD:=Color("ffcb6e")
const STEEL:=Color("99e7ed")
const VERMILION:=Color("ff6756")
const DIAGONALS:=[Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]
var _optic:=preload("res://ui/optic.gd").new()
var _source:WeakRef
var _break_at:=-INF
var _sequence:=-1
var _notice_at:=-INF
var _notice_point:=Vector3.INF
var _notice:=""
var _notice_tint:=IVORY
var _notice_side:=1
var _attack_side:Dictionary={}

## Labels can change sides near menu buttons, touch controls or a new
## assisted target. Never clamp a sight away from the actual bore to fit.
static func clear_area(bounds:Rect2,panels:Array[Rect2])->bool:
	for r in panels:
		if bounds.intersects(r):return false
	return true

## Both cameras read the same filter. Test the attack, never the uniform:
## a shield carrier can either fire a sidearm or commit to a charge.
static func has_tell(f:Dictionary,partner:bool=false)->bool:
	return f.get("warning","") in ["gold","red"] and f.get("pattern","") in ["charge","slash","smash","grenade"] and f.get("aim_ally",false)==partner and f.get("munitions",[]).is_empty()

static func low_ammo(p:Dictionary)->bool:
	return p.capacity>0 and p.ammo<=ceili(p.capacity*.2)

static func reload_fraction(p:Dictionary)->float:
	return clampf(1.-p.reload/maxf(p.reload_full,.001),0.,1.) if p.reload>0. else 0.

## Convert the half-angle to a radius using the active lens and the viewport
## including all insets. A small open centre keeps a distant head visible.
static func gap(span:float,fov:float,spread:float,scope:float)->float:
	var radius:=.5*span*tan(spread)/tan(deg_to_rad(fov)*.5)
	var base:=lerpf(6.4,3.8,scope)
	return minf(47.,sqrt(base*base+radius*radius))

static func bearing(camera:Basis,offset:Vector3)->Vector2:
	var x:=Vector3(camera.x.x,0.,camera.x.z).normalized()
	return Vector2(offset.dot(x),offset.dot(x.cross(Vector3.UP))).normalized()

## Draw the ring on the actual view centre, independent of mouse position.
## The shorter, pointed wedge also works with screen flashes disabled.
func incoming(ui:Hud,sim)->void:
	var age:float=sim.damage_age
	if age>.78 or not sim.damage_from.is_finite():return
	var dir:=bearing(ui.g.cam.global_basis,sim.damage_from-sim.player.pos)
	if dir.is_zero_approx():return
	var center:=ui.frame.get_center()
	var steady:bool=ui.g.shelf.prefs.reduced
	var pulse:float=0. if steady else sim.damage_flash
	var opacity:=1.-smoothstep(.28,.78,age)
	var radius:=clampf(minf(ui.w,ui.h)*.18,94.,154.)+pulse*6.
	var theta:=dir.angle()
	if pulse>0.:
		var width:=112.
		var glow:=Color(VERMILION,pulse*.36)
		var clear:=Color(VERMILION,0.)
		var sx:=ui.left if dir.x<0. else ui.right-width
		var sy:=ui.top if dir.y<0. else ui.bottom-width
		var horiz:=Color(glow,glow.a*absf(dir.x))
		var vert:=Color(glow,glow.a*absf(dir.y))
		ui.blend(Rect2(sx,ui.top,width,ui.frame.size.y),horiz if dir.x<0. else clear,clear if dir.x<0. else horiz,false)
		ui.blend(Rect2(ui.left,sy,ui.frame.size.x,width),vert if dir.y<0. else clear,clear if dir.y<0. else vert)
	ui.draw_arc(center,radius,theta-.29,theta+.29,18,Color(INK,.73*opacity),6.,true)
	ui.draw_arc(center,radius,theta-.28,theta+.28,18,Color(VERMILION,opacity),3.,true)
	var v:=center+dir*radius
	ui.draw_colored_polygon([v+dir*8.,v+dir.orthogonal()*14.,v-dir.orthogonal()*14.],Color(VERMILION,opacity))
	ui.draw_arc(center,radius-2.,theta-.087,theta+.087,7,Color(IVORY,opacity),1.8,true)

func _mark(ui:Hud,a:Vector2,b:Vector2,tint:Color,width:float)->void:
	ui.draw_line(a,b,Color(INK,.85*tint.a),width+2.2,true)
	ui.draw_line(a,b,tint,width,true)

## A glancing impact stays on the struck surface as the pointer moves.
## Reserve the diagonal cross for confirmed hits on the target.
func _ricochet(ui:Hud,at:Vector2,shot:Dictionary,age:float,unit:float)->void:
	var material:String=shot.material
	if age>=.15 or material=="air" or not at.is_finite():return
	var glass:bool=material=="glass" or (material=="booth" and shot.point.y>1.16 and shot.point.y<2.42)
	var metal:=not glass and material in ["steel","armor","case","container","vent","winch","panel","duct","pump","rack","console","booth"]
	var color:=GOLD if metal else (STEEL if glass else IVORY)
	var tint:=Color(color,(1.-smoothstep(.018,.15,age))*(.84 if metal else .56))
	var dist:=3. if ui.g.shelf.prefs.reduced else 2.+age*50.
	for d in [Vector2(-.88,-.48),Vector2(.38,-.92)]:
		var p:Vector2=at+d*dist*unit
		ui.draw_line(p,p+d*(4.5 if metal else 2.)*unit,tint,1.8*unit,true)

func _confirm(ui:Hud,at:Vector2,hit:Dictionary,age:float,unit:float)->void:
	var weak:bool=hit.zone=="head"
	var kill:bool=hit.killed
	var plated:bool=hit.armor or hit.zone=="shield"
	var span:=.31 if kill else (.21 if weak or hit.broken else .15)
	if age>=span or not at.is_finite():return
	var fade:=1.-smoothstep(.33,1.,age/span)
	var color:=GOLD if weak or hit.broken else (STEEL if plated else IVORY)
	var kick:=0. if ui.g.shelf.prefs.reduced else 2.5*(1.-smoothstep(0.,.075,age))
	var inner:=5.2+kick
	var outer:=inner+(7. if kill else 5.)
	for d in DIAGONALS:
		var radial:Vector2=d*unit
		var hue:=VERMILION if kill else color
		_mark(ui,at+radial*inner,at+radial*outer,Color(hue,fade),(2.65 if kill else 1.85)*unit)
		if kill or (weak and d.y<0.):
			_mark(ui,at+radial*(outer+2.1),at+radial*(outer+5.2),Color(color,fade),1.7*unit)
	if plated and not kill:
		var fork:=7. if hit.broken else 3.
		for sign_x in [-1.,1.]:
			var end:=at+Vector2(fork*sign_x,16.)*unit
			_mark(ui,end,end+Vector2(5.*sign_x,-3.)*unit,Color(color,fade),2.*unit)

func _project(ui:Hud,point:Vector3)->Vector2:
	if not point.is_finite() or ui.g.cam.is_position_behind(point):return Vector2.INF
	var screen:=ui.to_local_ui(ui.g.cam.unproject_position(point))
	return screen if ui.frame.has_point(screen) else Vector2.INF

static func face_point(stage,foe:Dictionary)->Vector3:
	var actor=stage.actors.get(foe.uid)
	if actor:return actor.point("eyes")
	return foe.pos+Vector3.UP*(1.14 if foe.action=="cover" else 1.67)

func _covers_face(ui:Hud,sim,area:Rect2)->bool:
	for foe in sim.foes:
		if foe.hp>0. and area.has_point(_project(ui,face_point(ui.g.fight,foe))):return true
	return false

## Fixed steps can include a perk round and a follow-up before one redraw.
## Keep the last significant result, even when the next round misses.
func observe(sim)->void:
	if _source and _source.get_ref()==sim:return
	var old=_source.get_ref() if _source else null
	if old:old.shot.disconnect(_on_shot)
	_source=weakref(sim)
	sim.shot.connect(_on_shot)
	_sequence=-1
	_attack_side.clear()
	_notice_at=-INF
	_break_at=-INF
	if not sim.last_shot.is_empty():_remember(sim.last_shot,sim.elapsed-sim.shot_age)

func _on_shot(shot:Dictionary)->void:
	var sim=_source.get_ref()
	if sim:_remember(shot,sim.elapsed)

func _remember(shot:Dictionary,at:float)->void:
	_sequence=shot.seq
	if not (shot.killed or shot.broken or shot.zone=="head"):return
	if shot.broken:_break_at=at
	_notice_at=at
	_notice_point=shot.point
	_notice_side=1
	if shot.get("points",0)>0:_notice=("弱点  " if shot.zone=="head" else "")+"+%d"%shot.points
	elif shot.killed:_notice="弱点击倒" if shot.zone=="head" else "击倒"
	else:_notice="破甲" if shot.broken else "弱点"
	_notice_tint=GOLD if shot.zone=="head" else (STEEL if shot.broken else IVORY)

func recent_break(elapsed:float)->bool:
	return elapsed-_break_at<.75

## A kill remains attached to its victim when aim assist finds a new foe.
func _report(ui:Hud,sim,center:Vector2,unit:float,panels:Array[Rect2])->void:
	var shot:Dictionary=sim.last_shot
	if shot.is_empty():return
	var age:float=sim.shot_age
	if shot.seq!=_sequence:_remember(shot,sim.elapsed-age)
	if age<.32:
		var contact:=_project(ui,shot.point)
		if shot.target<0:
			_ricochet(ui,contact,shot,age,unit)
		else:
			if shot.manual and center.is_finite() and contact.is_finite() and not shot.killed:
				if contact.distance_to(center)<37.*unit:contact=center
			_confirm(ui,contact,shot,age,unit)
	var shown:float=sim.elapsed-_notice_at
	if shown>=.61 or not shot.has("points"):return
	var v:=_project(ui,_notice_point)
	if not v.is_finite():return
	var px:=19 if ui.g.shelf.prefs.large else 16
	var width:=ui.measure(_notice,px)
	var bounds:=Rect2(12.,85.,ui.w-24.,ui.h-189.)
	# In a narrow view a neighbouring target can cover the only open
	# side. Leave the reticle in place and try the space above it.
	for side in [_notice_side,-_notice_side,0]:
		var x:float=v.x+side*31.*unit
		var y:=v.y-(36. if side==0 else 10.)*unit
		if side==0:x=clampf(x,18.+width*.5,ui.w-18.-width*.5)
		var area:=Rect2(x-width*.5*(1-side),y-px*.5,width,px).grow(4.)
		if not bounds.encloses(area) or not clear_area(area,panels):continue
		if center.is_finite() and area.grow(20.*unit).has_point(center):continue
		if _covers_face(ui,sim,area.grow(14.*unit)):continue
		if side!=0:_notice_side=side
		ui.txt(_notice,x,y,px,Color(_notice_tint,1.-smoothstep(.38,.61,shown)),-side,0.,4)
		break

func optic_panel(ui:Hud)->Rect2:
	return preload("res://ui/optic.gd").panel_rect(ui)

func optic(ui:Hud,rig)->bool:
	if rig.magnify<=.001:return false
	return _optic.draw(ui,rig)

func paint(ui:Hud,sim,panels:Array[Rect2])->void:
	if sim.player.hand=="knife" or sim.lost or sim.player.action in ["drag","restrain"] or (sim.player.get("braced",false) and sim.player.in_cover):return
	var stage=ui.g.fight
	var raw:Vector2=stage.reticle_px()
	var v:=ui.to_local_ui(raw) if raw.is_finite() else Vector2.INF
	var unit:=clampf(1./ui.ui_scale,1.,1.38)*(1.15 if ui.g.shelf.prefs.large else 1.)
	if stage.magnify<=.001 and v.is_finite() and ui.frame.has_point(v) and (not sim.won or sim.clear_floor):
		_bore(ui,sim,v,unit,panels)
	_report(ui,sim,v,unit,panels)

func _bore(ui:Hud,sim,v:Vector2,unit:float,panels:Array[Rect2])->void:
	var cam:Camera3D=ui.g.cam
	var size:=ui.frame.size
	var span:=size.y if cam.keep_aspect==Camera3D.KEEP_HEIGHT else size.x
	var scope:float=clampf(ui.g.fight.scope,0.,1.)
	var p:Dictionary=sim.player
	# A scored target may already be folding out of the line of fire when
	# the next physics tick sees its backstop. Let the confirmation read.
	var confirmed:bool=sim.shot_age<.143 and sim.last_shot.get("target",-1)>=0
	var blocked:bool=sim.aim_blocked and not confirmed
	var reloading:bool=p.reload>0.
	var empty:bool=p.ammo<=0
	if blocked and p.get("braced",false) and not reloading and not empty:
		_mark(ui,v-Vector2.RIGHT*7.*unit,v+Vector2.RIGHT*7.*unit,VERMILION,2.4*unit)
		return
	var flash:=0. if ui.g.shelf.prefs.reduced else 1.-smoothstep(.005,.145 if p.hand=="rifle" else .213,sim.shot_age)
	var recoil:float=sim.last_shot.get("recoil",0.)
	var gap_size:=gap(span,cam.fov,sim.spread,scope)+flash*recoil*(4.-scope*.8)
	var fade:=1.
	if not ui.g.shelf.prefs.reduced and sim.shot_age<.14 and sim.last_shot.get("target",-1)>=0:
		fade=lerpf(.31,1.,smoothstep(.025,.14,sim.shot_age))
	var length:=lerpf(8.,4.,scope)
	var radius:=maxf((10. if blocked and not empty else 4.)*unit,gap_size)
	var color:=GOLD if sim.aim_zone=="head" else STEEL if sim.aim_zone=="shield" else IVORY
	if empty or blocked:color=VERMILION
	if reloading:color=IVORY
	if not reloading:
		for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			var alpha:=fade*(1.-scope if axis==Vector2.UP else 1.)
			if alpha<=.03:continue
			var inner:Vector2=v+axis*radius
			var outer:Vector2=inner+axis*length*unit
			_mark(ui,inner,outer,Color(color,alpha),1.82*unit)
	if blocked and not reloading and not empty:
		ui.stroke(v.x,v.y,7.*unit,Color(INK,.84),3.8*unit)
		ui.stroke(v.x,v.y,7.*unit,VERMILION,1.7*unit)
		_mark(ui,v+Vector2(-5.,5.)*unit,v+Vector2(5.,-5.)*unit,VERMILION,1.9*unit)
	elif not reloading and not empty and sim.aim_zone=="head":
		# A diamond and square remain distinguishable without colour.
		var x:=Vector2.RIGHT*unit
		var y:=Vector2.DOWN*unit
		ui.draw_colored_polygon([v-x*4.,v-y*4.,v+x*4.,v+y*4.],Color(INK,.94))
		ui.draw_colored_polygon([v-x*2.5,v-y*2.5,v+x*2.5,v+y*2.5],color)
	elif not reloading and not empty and sim.aim_zone=="shield":
		ui.draw_rect(Rect2(v-Vector2.ONE*3.*unit,Vector2.ONE*6.*unit),Color(INK,.94))
		ui.draw_rect(Rect2(v-Vector2.ONE*1.7*unit,Vector2.ONE*3.4*unit),color)
	else:
		ui.dot(v.x,v.y,2.8*unit,Color(INK,.93))
		ui.dot(v.x,v.y,1.62*unit,color)
	if reloading:
		ui.stroke(v.x,v.y,14.*unit,Color(INK,.8),4.2*unit)
		ui.stroke(v.x,v.y,14.*unit,Color(IVORY,.29),1.7*unit)
		var t:=reload_fraction(p)
		if t>.002:ui.draw_arc(v,14.*unit,-PI*.5,TAU*t-PI*.5,36,GOLD,2.35*unit,true)
	var note:=""
	if reloading:note="装填"
	elif empty:note="空仓"
	elif blocked:note="受阻"
	elif low_ammo(p):note="换弹" if ui.mobile and not ui.pad else ("A  换弹" if ui.pad else "R  换弹")
	var y:=v.y+maxf(32.*unit,radius+length*unit+15.)
	if note!="" and v.x>44. and v.x<ui.w-44. and y<ui.h-109. and y>108. and clear_area(Rect2(v.x-40.,y-12.,80.,24.),panels):
		ui.txt(note,v.x,y,18 if ui.g.shelf.prefs.large else 15,VERMILION if not reloading and (empty or blocked) else GOLD,0,0.,4)

const DODGE:=Color("ff4633")
const BLOCK:=Color("ffc020")
var _stars:Dictionary={}
var _halo:GradientTexture2D

## A small reusable mask gives the thin arms a soft edge at phone scale.
## Round the inside corners, taper the rim and leave a warm white centre.
func _star(cue:Color)->ImageTexture:
	if _stars.has(cue):return _stars[cue]
	var img:=Image.create_empty(80,80,false,Image.FORMAT_RGBA8)
	for j in 40:
		for i in 40:
			var p:=(Vector2(39.5,39.5)-Vector2(i,j))/39.5
			var u:=maxf(p.x,p.y)
			var v:=minf(p.x,p.y)
			var width:=.18*(1.-u)*(1.-u)+.023
			var edge:=v-width
			var tint:=Color(INK,.76).lerp(cue,1.-smoothstep(-.012,.012,edge))
			tint=tint.lerp(Color("fffddd"),1.-smoothstep(.29*width,.29*width+.023,v))
			tint.a*=(1.-smoothstep(.028,.07,edge))*(1.-smoothstep(.69,1.,u))
			img.set_pixel(i,j,tint)
			img.set_pixel(79-i,j,tint)
			img.set_pixel(i,79-j,tint)
			img.set_pixel(79-i,79-j,tint)
	img.generate_mipmaps()
	_stars[cue]=ImageTexture.create_from_image(img)
	return _stars[cue]

## Peak once, in the response window. Reduced flashes keep the star steady.
## Split diagonals mean block, angular brackets mean evade.
func flash(ui:Hud,at:Vector2,red:bool,remaining:float,size:float)->void:
	var steady:bool=ui.g.shelf.prefs.reduced
	var cue:=DODGE if red else BLOCK
	var peak:=.0 if steady else (1.-smoothstep(.16,.35,remaining))*smoothstep(.0,.14,remaining)
	var scale:=size*(1.08+peak*.31)
	var span:=size*(.69-peak*.08)
	if not steady:
		if not _halo:
			_halo=GradientTexture2D.new()
			_halo.gradient=Gradient.new()
			_halo.gradient.offsets=PackedFloat32Array([.0,.35,1.])
			_halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.41),Color(1.,1.,1.,.0)])
			_halo.fill=GradientTexture2D.FILL_RADIAL
			_halo.fill_from=Vector2(.5,.5)
			_halo.fill_to=Vector2(.5,1.)
		var halo:=Vector2.ONE*scale*1.15
		ui.draw_texture_rect(_halo,Rect2(at-halo,halo*2.),false,Color(cue,.65+peak*.24))
	if size>=20.:
		for axis:Vector2 in DIAGONALS:
			var corner:=at+axis*span*.72
			var dx:=axis*Vector2.RIGHT*span*.43
			var dy:=axis*Vector2.DOWN*span*.43
			var path:=PackedVector2Array([corner-dx,corner,corner-dy]) if red else PackedVector2Array([corner-dx,corner-dy])
			ui.draw_polyline(path,Color(INK,.68),4.,true)
			ui.draw_polyline(path,cue,2.25,true)
	var ext:=Vector2(1.,.83)*scale
	ui.draw_texture_rect(_star(cue),Rect2(at-ext,ext*2.),false)
