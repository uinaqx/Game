## Continuous effects in one dynamic draw call. Attack shapes in XZ use the
## simulation's locked ground point, length and half-width, not camera bearing.
extends MeshInstance3D

const Batch := preload("res://combat/impact_batch.gd")
const UP := Vector3.UP
const FLOOR := .044
const CRIMSON := Color("ff443c")
const GOLD := Color("ffbd4e")
const HEAT := Color("ffedbd")
const SHADOW := Color("2c1112")

class Sample:
	var at:float
	var heel:Vector3
	var tip:Vector3
	var force:float

class Stroke:
	var last := -100.
	var span := .10
	var points:Array[Sample] = []
	var color:Color

var _geometry := ImmediateMesh.new()
var _strokes:Dictionary = {}
var _camera := Vector3.ZERO
var _right := Vector3.RIGHT
var _up := Vector3.UP
var _low := false
var _reduced := false
var _in_batch := false
var _seconds := 0.
var _elapsed := 0.
var vertices := 0

func setup(mat:ShaderMaterial) -> void:
	mesh = _geometry
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

func clear() -> void:
	_seconds=0.
	_elapsed=0.
	_in_batch=false
	_geometry.clear_surfaces()
	_strokes.clear()
	visible = false
	vertices = 0

func _begin() -> void:
	if _in_batch:return
	_in_batch = true
	_geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,tile:int=Batch.SOLID,end_alpha:float=-1.) -> void:
	_begin()
	var p := Batch.uv(tile,0.,0.)
	var q := Batch.uv(tile,1.,1.)
	var r := Vector2(q.x,p.y)
	var s := Vector2(p.x,q.y)
	_geometry.surface_set_color(color)
	_geometry.surface_set_uv(p)
	_geometry.surface_add_vertex(a)
	_geometry.surface_set_uv(r)
	_geometry.surface_add_vertex(b)
	if end_alpha>=0.:_geometry.surface_set_color(Color(color,end_alpha))
	_geometry.surface_set_uv(s)
	_geometry.surface_add_vertex(c)
	_geometry.surface_add_vertex(c)
	if end_alpha>=0.:_geometry.surface_set_color(color)
	_geometry.surface_set_uv(r)
	_geometry.surface_add_vertex(b)
	if end_alpha>=0.:_geometry.surface_set_color(Color(color,end_alpha))
	_geometry.surface_set_uv(q)
	_geometry.surface_add_vertex(d)
	vertices += 6

func _bar(a:Vector3,b:Vector3,width:float,color:Color) -> void:
	var side := (b-a).cross(UP).normalized() * width * .5
	if side.length_squared()<.00000001:return
	_quad(a-side,a+side,b-side,b+side,color)

func _sprite(at:Vector3,width:float,height:float,tile:int,color:Color) -> void:
	var r := _right * width * .5
	var u := _up * height * .5
	_quad(at-r+u,at+r+u,at-r-u,at+r-u,color,tile)

func _laser(a:Vector3,b:Vector3,width:float,color:Color) -> void:
	var axis := b-a
	var near := (_camera-a).cross(axis).normalized()
	if near.length_squared()<.0001:return
	var side := near * width * .5
	_quad(a-side,a+side,b-side,b+side,color,Batch.LASER)

func _lane(feet:Vector3,dir:Vector3,reach:float,radius:float,wind:float,level:float,hue:Color,shot:bool) -> void:
	var to := feet + dir * reach
	var offset := dir.cross(UP) * radius
	var start := feet + dir*.13
	_quad(start-offset,start+offset,to-offset,to+offset,Color(hue,.068+.078*wind))
	var stripe := .051 if shot else .065
	for edge in [offset,-offset]:
		_bar(start+edge,to+edge,stripe*1.65,Color(SHADOW,.52))
		_bar(start+edge,to+edge,stripe,Color(hue,.51+.23*level))
		_bar(start+edge,feet.lerp(to,wind)+edge,stripe*.67,Color(HEAT,.68))
	_bar(to-offset,to+offset,stripe,Color(hue,.69))
	# Thin sight lanes terminate in a line. Broad rushing lanes get forward
	# chevrons with a wave of light pointing in the direction of impact.
	if shot or reach<.49:
		_bar(start,to,.038,Color(hue,.28+.14*level))
	else:
		var travel := .0 if _reduced else fposmod(wind*2.,1.)
		var count := clampi(ceili(reach/1.58),1,9)
		for i in count:
			var t := (float(i)+travel)/float(count)
			var point := feet.lerp(to,clampf(t,.23/reach,1.-.23/reach) if reach>.49 else .5)
			var alpha := (.29+.42*level)*smoothstep(.0,.08,t)*(1.-smoothstep(.92,1.,t))
			for sign_x in [-1.,1.]:
				_bar(point-dir*.18+offset*sign_x*.68,point+dir*.18,.069,Color(hue,alpha))

func _arc(at:Vector3,dir:Vector3,r:float,start:float,total:float,hue:Color,wind:float,level:float,ring:bool) -> void:
	var n := (20 if _low else 30) if ring else (10 if _low else 16)
	var w := minf(.092,r*.116)
	var previous := dir.rotated(UP,start)
	var inner := maxf(.01,r-w*2.2)
	var warning := Color(hue,.68+.24*level)
	var faint := Color(hue,.092+.093*level)
	if not ring:
		_bar(at,at+previous*r,w*.73,warning)
	for i in n:
		var ratio := float(i+1)/n
		var next := dir.rotated(UP,start+total*ratio)
		var lift := clampf(wind*n-i,0.,1.)
		var a := at+previous*r
		var b := at+next*r
		var p := at+previous*(r-w)
		var q := at+next*(r-w)
		if not _low:
			_quad(at+previous*(r+w*.24),at+previous*(r-w*1.21),
				at+next*(r+w*.24),at+next*(r-w*1.21),Color(SHADOW,.64))
		_quad(a,p,b,q,warning.lerp(Color(HEAT,.97),lift*.42))
		_quad(p,at+previous*.025,q,at+next*.025,faint)
		if i%2==0:
			_bar(a,at+previous*inner,.046,Color(hue,.67))
		previous=next
	if not ring:
		_bar(at,at+previous*r,w*.73,warning)
	else:
		for axis in [Vector3.RIGHT,Vector3.FORWARD]:
			_bar(at-axis*.16,at+axis*.16,.048,Color(hue,.83))

# Show the two limits of the traverse before the first round. During
# fire, the narrower existing stripe tracks each individual bullet.
func _sweep_sector(foe:Dictionary,at:Vector3,dir:Vector3,point:Vector3,hue:Color)->void:
	var span:=minf(.215,atan2(2.41,at.distance_to(point)))
	var axis:=dir
	if foe.get("sweep",false):
		axis=foe.get("axis",dir)
		span=foe.get("span",span)
	var d:=minf(at.distance_to(point)+2.2,foe.get("reach",32.))
	if d<1.:return
	var left:=axis.rotated(UP,span)
	var right:=axis.rotated(UP,-span)
	_quad(at+left*.43,at+right*.43,at+left*d,at+right*d,Color(hue,.036),Batch.SOLID,.145)
	for ray:Vector3 in [left,right]:
		for i in 6:
			var p:=at+ray*d*(.172+.141*i)
			_bar(p,p+ray*d*.083,.047,Color(hue,.77))

func _warning(foe:Dictionary,actors:Dictionary,player:Dictionary) -> void:
	var pattern:String = foe.get("pattern","shot")
	if pattern in ["grenade","rocket"]:return
	var marksman:bool=pattern=="shot" and foe.get("kind","")=="marksman"
	var on_ally:bool=pattern=="shot" and foe.get("aim_ally",false)
	var danger:bool = foe.warning=="red"
	var hue := CRIMSON if danger else GOLD
	var at:Vector3 = foe.pos
	var deck:=at.y
	at.y = FLOOR
	var point:Vector3 = foe.get("aim",at)
	if not point.is_finite():return
	point.y = FLOOR
	var dir:Vector3 = foe.get("shoot_dir",at.direction_to(point))
	if deck>.05:dir=dir.slide(UP).normalized()
	if dir.is_zero_approx():dir=Vector3.FORWARD.rotated(UP,foe.get("yaw",.0))
	var wind := clampf(foe.get("wind",0.),0.,1.)
	var reach := clampf(foe.get("reach",at.distance_to(point)),.16,155. if pattern=="shot" else 42.)
	if on_ally:reach=minf(reach,at.distance_to(point))
	var radius := clampf(foe.get("radius",.48),.18,8.)
	var lock:bool = foe.get("locked",false)
	var level := .3+.7*wind
	var pulse := .95 if _reduced else .85+.15*sin(wind*10.-.78)
	if lock:level=1.
	var mouth := at+UP*(1.22+deck) + dir*.5
	var actor = actors.get(foe.uid)
	if is_instance_valid(actor) and actor.has_method("point"):
		var p:Vector3 = actor.point("muzzle" if pattern=="shot" else "chest")
		if p.is_finite() and p.distance_squared_to(mouth)<5.5:mouth=p
	if pattern=="shot" and foe.get("kind","")=="gunner":_sweep_sector(foe,at,dir,point,hue)
	if pattern=="smash":
		_arc(point,dir,radius,0.,TAU,hue,wind,level,true)
	elif pattern=="slash":
		_arc(at,dir,reach,-.97,1.94,hue,wind,level,false)
	else:
		_lane(at,dir,reach,radius,wind,level,hue,pattern=="shot")
	if pattern=="shot":
		var end := at+dir*reach+UP*1.29
		if deck>.05:end=point+UP*1.276
		# Keep the projected footprint at the simulated extent. The optical
		# sight beam itself stops on the first operator inside that footprint.
		if on_ally:end=Vector3(foe.aim)+UP*1.25
		elif deck<=.05 and not player.is_empty() and player.get("hp",0.)>0.:
			var body:Vector3=player.pos-at
			body.y=.0
			var depth:=body.dot(dir)
			if depth>.0 and depth<=reach and (body-dir*depth).length()<radius:
				end=at+dir*depth+UP*1.25
		_laser(mouth,end,.065 if lock else .041,Color(hue,.41+level*.44))
		_laser(mouth,end,.016,Color(HEAT,.42 if lock else .15))
	# The glow lives on the gun, not in screen space. Occlusion still works.
	if marksman and is_instance_valid(actor) and actor.has_method("point"):
		var glass:Vector3=actor.point("optic")
		if glass.distance_squared_to(mouth)<.8:mouth=glass
	var focal := mouth.move_toward(_camera,.124 if pattern=="shot" else .27)
	var amount := (.54+.22*level)*pulse
	var dist_scale := clampf(_camera.distance_to(focal)*.123,.86,4. if marksman else 2.)
	var size := amount*dist_scale
	_sprite(focal,size,size,Batch.GLOW,Color(hue,.84))
	_sprite(focal,size*.37,size*.37,Batch.CORE,Color(hue,.92))
	_sprite(focal,size*.145,size*.145,Batch.CORE,Color(HEAT,.94))
	if lock and not _reduced:
		_sprite(focal,size*1.4,size*.14,Batch.GLINT,Color(hue,.87))

func _sample(unit:Dictionary,actor) -> void:
	if unit.get("hp",0.)<=0.:return
	var action:String=unit.action
	if action not in ["slash","heavy","special","finisher","parry"]:return
	if not is_instance_valid(actor) or not actor.has_method("point"):return
	if unit.get("hand","knife")!="knife" and action not in ["heavy","finisher","parry"]:return
	var heel:Vector3=actor.point("hand_r")
	var tip:Vector3=actor.point("blade")
	var length := heel.distance_to(tip)
	if not heel.is_finite() or not tip.is_finite() or length<.09 or length>1.18:return
	var trail:Stroke = _strokes.get(unit.uid)
	if not trail:
		trail=Stroke.new()
		_strokes[unit.uid]=trail
	var heavy := action in ["heavy","finisher","special"]
	trail.span=(.144 if heavy else .091)*(.6 if _reduced else 1.)
	trail.color=Color("fff0cd") if unit.uid==0 else Color("ffac84")
	if action=="special":trail.color=Color("d3ecff")
	if action=="finisher":trail.color=Color("ffcf8e")
	if action=="parry":trail.color=Color("96ebde")
	var history := trail.points
	var point := Sample.new()
	point.heel=heel
	point.tip=tip
	point.at=_seconds
	if not history.is_empty():
		var prev:Sample=history[-1]
		var dt:=_seconds-prev.at
		var d:=prev.tip.distance_to(tip)
		if d>1.72 or dt>minf(.115,1.5*_elapsed+.006):
			history.clear()
		elif dt<=.0001:return
		else:point.force=smoothstep(1.2,7.6,d/dt)*(.74 if heavy else .55)
	history.append(point)
	trail.last=_seconds
	if history.size()>18:history.pop_front()

func _stroke(trail:Stroke) -> void:
	var p:=trail.points
	while p.size()>1 and _seconds-p[1].at>=trail.span:p.pop_front()
	for j in range(1,p.size()):
		var prev:=p[j-1]
		var cur:=p[j]
		if maxf(prev.force,cur.force)<.015:continue
		var base:=p[maxi(0,j-2)]
		var next:=p[mini(j+1,p.size()-1)]
		var n:=clampi(ceili(cur.tip.distance_to(prev.tip)*6.),1,2 if _low else 5)
		var heel:=prev.heel
		var tip:=prev.tip
		var opacity:=prev.force*clampf(1.-(_seconds-prev.at)/trail.span,0.,1.)
		for k in range(1,n+1):
			var t:=float(k)/n
			var a:=prev.heel.cubic_interpolate(cur.heel,base.heel,next.heel,t)
			var b:=prev.tip.cubic_interpolate(cur.tip,base.tip,next.tip,t)
			var time:=lerpf(prev.at,cur.at,t)
			var alpha:=lerpf(prev.force,cur.force,t)*clampf(1.-(_seconds-time)/trail.span,0.,1.)
			var x:=tip.lerp(heel,.81)
			var y:=b.lerp(a,.81)
			_quad(x,tip,y,b,Color(trail.color,opacity),Batch.BLADE,alpha)
			_quad(tip.lerp(heel,.09),tip,b.lerp(a,.09),b,Color(Color.WHITE,opacity),Batch.SOLID,alpha)
			tip=b
			heel=a
			opacity=alpha

func refresh(dt:float, camera:Camera3D, player:Dictionary, foes:Array, actors:Dictionary, quality:int, reduced:bool) -> void:
	_elapsed=dt
	_seconds+=dt
	_reduced=reduced
	_low=quality==0
	if camera and camera.is_inside_tree():
		_camera=camera.global_position
		_right=camera.global_basis.x
		_up=camera.global_basis.y
	if _in_batch:_geometry.clear_surfaces()
	vertices=0
	_in_batch=false
	if not player.is_empty():_sample(player,actors.get(player.uid))
	for foe in foes:
		if foe.get("hp",.0)<=0.:continue
		if foe.get("warning","")!="":_warning(foe,actors,player)
		_sample(foe,actors.get(foe.uid))
	for uid in _strokes.keys():
		var trail:Stroke=_strokes[uid]
		if _seconds-trail.last>=trail.span:_strokes.erase(uid)
		else:_stroke(trail)
	if _in_batch:_geometry.surface_end()
	visible=_in_batch
