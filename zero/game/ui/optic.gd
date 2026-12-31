## The same projection, mount clock and lens engraving are used on the
## practice floor, in combat and in transit. Angles below are in radians.
extends RefCounted
const Hud=preload("res://ui/console.gd")
const POWER:=6.
const SNIPER_FOV:=43.5
const REACH:float=preload("res://combat/arsenal.gd").GUNS.sniper.reach+12.

## Side offset, height, stand-off and vertical FOV of the shoulder rig.
## Leave a clear line of sight to the bolt and the operating hand.
static func mount(hand:String,narrow:float)->Vector4:
	if hand=="sniper":return Vector4(.69-.22*narrow,1.726+.064*narrow,.794+.48*narrow,SNIPER_FOV)
	var long:=hand in ["rifle","shotgun","smg","lmg"]
	return Vector4((.545 if long else .497)*(1.-.24*narrow),1.788+.068*narrow,(.956 if long else .987)+.63*narrow,39.25)


static func shoulder(from:float,ads:bool,hand:String,dt:float)->float:
	if hand=="sniper":return move_toward(from,float(ads),dt*(4.6 if ads else 7.8))
	return lerpf(from,float(ads),1.-exp(-16.*dt))

## First seat the stock. Lift the eye off the glass to work the bolt.
## Follow animation time even in slow motion. With reduced camera motion
## the operator stays on the glass and only the readiness marks change.
static func zoom(sim,scope:float,steady:bool)->float:
	var p:Dictionary=sim.player
	if p.hand!="sniper":return .0
	var raised:=smoothstep(.30,1.,scope)
	if steady or p.action!="shoot" or sim._state in ["special","finisher"]:return raised
	return raised*(1.-smoothstep(.075,.211,p.phase)+smoothstep(.765,.957,p.phase))

static func fov(ordinary:float,narrow:float,amount:float)->float:
	if amount<=.0:return ordinary
	var half:=deg_to_rad(52.5+narrow*23.3)*.5
	return lerpf(ordinary,rad_to_deg(2.*atan(tan(half)/POWER)),amount)

## Projecting by tan(FOV/2) keeps a given thumb displacement moving a
## constant fraction of the image. Raw deltas already include this factor.
static func stick(scope:float,amount:float,cam:Camera3D)->float:
	var turn:=1.-.49*scope
	if amount<=.0:return turn
	var narrow:=1.-smoothstep(.48,1.27,cam.get_viewport().get_visible_rect().size.aspect())
	var base:=lerpf(52.5,SNIPER_FOV,scope)+narrow*23.3
	return turn*tan(deg_to_rad(cam.fov)*.5)/tan(deg_to_rad(base)*.5)

static func mouse(cam:Camera3D,amount:float)->float:
	return atan(tan(deg_to_rad(cam.fov)*.5)*2./720.)*lerpf(1.68,1.12,amount)

## Side drift, instantaneous rise, angular speed and damping per round.
## Preserve the original handgun and carbine response including ability fire.
static func impulse(hit:Dictionary,amount:float)->Vector4:
	var n:float=hit.seq
	var side:=sin(2.4*n+.6)*.24+cos(n*.71)*.075
	match hit.get("weapon",""):
		"sniper":return Vector4(side*.55,lerpf(.010,.0032,amount),lerpf(.54,.204,amount),16.9)
		"shotgun":return Vector4(side*.72,.0102,.72,13.8)
		"smg":return Vector4(side*1.64,.0062,.43,26.1)
		"lmg":return Vector4(side*.82+.175*sin(n*.62),.006,.49,15.7)
	return Vector4(side,.0064,.48,18.9)

const STEEL:=Color("89acb4")
const SHADOW:=Color("040809")
const MINT:=Color("bafad8")
const RED:=Color("ff7350")
const PALE:=Color("e3f3e2")
var _coating:GradientTexture2D

func _camera(ui:Hud)->Camera3D:
	return ui.g.cam

## A reusable radial falloff shades the glass and rubber eyecup in one
## pass. The pupil stays clear, including on the lowest graphics tier.
func _lens()->GradientTexture2D:
	if _coating:return _coating
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([.0,.55,.77,.85,.888,.90,.906,.913,.922,.93,.942,.955,.983,1.])
	ramp.colors=PackedColorArray([
		Color("2c8b8d00"),Color("278b8607"),Color("174c5032"),Color("0b25295c"),
		Color("030a0e9e"),Color("060b10d5"),Color("04090afa"),Color("2b3739"),
		Color("13191c"),Color("060a0c"),Color("172022"),Color("0a1011"),Color("040808"),SHADOW])
	_coating=GradientTexture2D.new()
	_coating.gradient=ramp
	_coating.fill=GradientTexture2D.FILL_RADIAL
	_coating.fill_from=Vector2(.5,.5)
	_coating.fill_to=Vector2(1.,.5)
	_coating.width=512
	_coating.height=512
	return _coating

func _rim(ui:Hud,c:Vector2,r:float,opacity:float)->void:
	var box:=Rect2(c-Vector2.ONE*r,Vector2.ONE*2.*r)
	var black:=Color(SHADOW,opacity)
	if ui.left<box.position.x:
		ui.draw_rect(Rect2(ui.left,ui.top,box.position.x-ui.left,ui.frame.size.y),black)
		ui.draw_rect(Rect2(box.end.x,ui.top,ui.right-box.end.x,ui.frame.size.y),black)
	if ui.top<box.position.y:
		ui.draw_rect(Rect2(box.position.x,ui.top,box.size.x,box.position.y-ui.top),black)
		ui.draw_rect(Rect2(box.position.x,box.end.y,box.size.x,ui.bottom-box.end.y),black)
	ui.draw_texture_rect(_lens(),box,false,Color(Color.WHITE,opacity))
	# A thin reflection on the upper left, paired index marks and engraved
	# witness lines around the retaining ring. All dimensions follow radius.
	ui.draw_arc(c,r*.908,-2.94,-1.98,64,Color(STEEL,.57*opacity),1.9,true)
	ui.draw_arc(c,r*.898,-2.69,-2.17,36,Color(MINT,.21*opacity),1.5,true)
	ui.draw_arc(c,r*.912,.37,1.22,54,Color(STEEL,.29*opacity),1.6,true)
	for i in 4:
		var axis:=PI*.5*i
		ui.draw_arc(c,r*.948,axis-.335,axis+.335,24,Color(STEEL,.28*opacity),1.,true)
		for k in range(-6,7):
			var d:=Vector2.from_angle(axis+.047*k)
			var length:=.020 if k%3==0 else .010
			ui.draw_line(c+d*r*.951,c+d*r*(.951+length),Color(PALE,(.59 if k%3==0 else .3)*opacity),1.04,true)
		var nose:=Vector2.from_angle(axis)
		var side:=nose.orthogonal()*.014*r
		ui.draw_colored_polygon([c+nose*r*.912,c+nose*r*.941+side,c+nose*r*.941-side],Color(RED if i==3 else STEEL,opacity*.85))

func _wire(ui:Hud,a:Vector2,b:Vector2,tint:Color,weight:float)->void:
	ui.draw_line(a,b,Color(SHADOW,.93*tint.a),weight+1.35,true)
	ui.draw_line(a,b,tint,weight,true)

func _type(ui:Hud,point:Vector2,value:String,px:int,color:Color)->void:
	var font:=Hud.Mono
	var width:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var start:=point+Vector2(-width,font.get_ascent(px)-font.get_descent(px))*.5
	ui.draw_string_outline(font,start,value,HORIZONTAL_ALIGNMENT_LEFT,-1.,px,2,Color(SHADOW,.78*color.a))
	ui.mono(value,point.x,point.y,px,color,0)

## First focal plane. Each minor mark subtends five milliradians. Use
## the camera's projection axis even in portrait and on asymmetric insets.
func _scale(ui:Hud,c:Vector2,r:float,alpha:float,unit:float)->void:
	var cam:=_camera(ui)
	var span:=ui.frame.size.y if cam.keep_aspect==Camera3D.KEEP_HEIGHT else ui.frame.size.x
	var focal:=.5*span/tan(deg_to_rad(cam.fov)*.5)
	var tint:=Color(PALE,alpha*.83)
	var line:=maxf(.88,.8*unit)
	for d:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var normal:=d.orthogonal()
		var horizontal:=d.y==0.
		var reach:=r*(.61 if d==Vector2.DOWN else .89)
		_wire(ui,c+d*9.*unit,c+d*reach,tint,line)
		if d!=Vector2.DOWN:
			var a:=c+d*r*.67
			var b:=c+d*reach
			var width:=normal*3.6*unit
			ui.draw_colored_polygon([a-d*r*.038,a+width,b+width,b-width,a-width],Color(SHADOW,alpha))
			ui.draw_line(a,b,Color(STEEL,alpha*.7),1.,true)
		for k in range(1,13):
			var step:=focal*tan(.005*k)
			if step>=r*.597:break
			if step<12.*unit or focal*.005<9.*unit and k%2==1:continue
			var at:=c+d*step
			var major:=k%4==0
			var size:=10. if major else (5. if k%2==0 else 2.7)
			var arm:=normal*unit*size
			_wire(ui,at-arm,at+arm,tint,line)
			if major and horizontal and alpha>.96 and focal*.005>=12.*unit:
				_type(ui,at+Vector2.DOWN*23.*unit,str(k*5),roundi(13.*unit),tint)
			if major and d==Vector2.DOWN:
				for sign_x:float in [-1.,1.]:
					for j in range(1,1+k/2):
						var x:=at+Vector2.RIGHT*(sign_x*focal*tan(.01*j))
						ui.dot(x.x,x.y,1.9*unit,Color(SHADOW,.64*alpha))
						ui.dot(x.x,x.y,1.05*unit,tint)

static func distance(sim)->float:
	if not sim.aim_contact.is_finite() or sim.aim_zone=="miss":return INF
	# The same muzzle-to-contact measurement appears in the range report.
	var origin:Vector3=sim.player.aim_origin if sim.player.has("aim_origin") else sim._barrel._straight.get("origin",Vector3.INF)
	return origin.distance_to(sim.aim_contact) if origin.is_finite() else INF

static func panel_rect(ui:Hud)->Rect2:
	var r:=minf(ui.frame.size.x,ui.frame.size.y)*.511
	var pos:=ui.frame.get_center()+Vector2.DOWN*r*.717
	var fx:=clampf(1./ui.ui_scale,1.,1.48)*(1.12 if ui.g.shelf.prefs.large else 1.)
	if ui.tall and ui.mobile and not ui.pad:
		# Clear the reload button and stay below the transient weapon list.
		pos=ui.frame.get_center()-Vector2(.40,.36)*r
		pos.y=maxf(377.,pos.y)
		fx=minf(fx,r*.348/89.)
	var half:=Vector2(89.,15.)*fx
	return Rect2(pos-half,half*2.)

func _telemetry(ui:Hud,sim,alpha:float,blocked:bool)->void:
	var panel:=panel_rect(ui)
	var pos:=panel.get_center()
	var fx:=panel.size.y/30.
	ui.slat(panel,Color(SHADOW,.77*alpha),6.*fx)
	var color:=Color(MINT,alpha)
	var range_m:=distance(sim)
	var reading:="%.1f m"%range_m if is_finite(range_m) else "--.- m"
	ui.mono("6x",pos.x-68.*fx,pos.y,roundi(16.*fx),Color(PALE,alpha),0)
	var note:="受阻" if blocked else "空仓" if sim.player.ammo<=0 else ""
	if note!="":ui.txt(note,pos.x-2.*fx,pos.y,roundi(17.*fx),Color(RED,alpha),0)
	else:ui.mono(reading,pos.x-2.*fx,pos.y,roundi(19.*fx),color,0)
	for sign_x:float in [-1.,1.]:
		var p:=pos+Vector2.RIGHT*sign_x*48.*fx
		ui.draw_line(p-Vector2.DOWN*8.*fx,p+Vector2.DOWN*8.*fx,Color(STEEL,.43*alpha),1.,true)
	var stable:=1.-smoothstep(.0,.007,sim.spread)
	if sim.player.action=="shoot":stable*=smoothstep(.67,.96,sim.player.phase)
	for i in 5:
		var x:=pos.x+(58.+i*5.)*fx
		var mark:=Color(MINT if stable>.92 else RED,alpha) if i<roundi(stable*5.) else Color(STEEL,.32*alpha)
		ui.line(x,pos.y+6.*fx,x,pos.y-(1.+3.*i)*fx,mark,2.8*fx)

func draw(ui:Hud,rig)->bool:
	var sim=rig.sim
	var c:=ui.frame.get_center()
	var t:float=rig.magnify
	var r:=minf(ui.frame.size.x,ui.frame.size.y)*.511
	var unit:=clampf(1./ui.ui_scale,1.,1.48)
	var opacity:=smoothstep(.045,.74,t)
	var blocked:bool=sim.aim_blocked
	var color:=RED if blocked or sim.player.ammo<=0 else Color("ffcc67") if sim.aim_zone=="head" else Color("ff593c")
	if opacity>.0:
		_rim(ui,c,r,opacity)
		_scale(ui,c,r,smoothstep(.18,.94,t),unit)
		if t>.68:_telemetry(ui,sim,smoothstep(.68,.94,t),blocked)
		if t>.9 and sim.spread>.001:
			var cam:=_camera(ui)
			var span:=ui.frame.size.y if cam.keep_aspect==Camera3D.KEEP_HEIGHT else ui.frame.size.x
			var radius:=.5*span*tan(sim.spread)/tan(deg_to_rad(cam.fov)*.5)
			if radius>10.*unit:
				for i in 4:
					var axis:=PI*(.25+.5*i)
					ui.draw_arc(c,radius,axis-.18,axis+.18,14,Color(SHADOW,.6),3.2,true)
					ui.draw_arc(c,radius,axis-.18,axis+.18,14,Color(RED,.82),1.35,true)
	# Keep the centre visible through the glass transition. The eye ray
	# always picks the surface. A separate warning marks a blocked muzzle.
	if blocked and sim.player.get("braced",false):
		_wire(ui,c-Vector2.RIGHT*7.*unit,c+Vector2.RIGHT*7.*unit,RED,2.4*unit)
		return true
	ui.dot(c.x,c.y,2.91*unit,SHADOW)
	ui.dot(c.x,c.y,1.72*unit,color)
	if blocked:
		var p:=Vector2(5.,-5.)*unit
		ui.stroke(c.x,c.y,7.*unit,SHADOW,3.5*unit)
		ui.stroke(c.x,c.y,7.*unit,RED,1.7*unit)
		_wire(ui,c-p,c+p,RED,1.7*unit)
	return true
