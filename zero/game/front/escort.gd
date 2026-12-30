## Naval escort for the Cape run. All motion follows the operation clock.
## No timers, particles or independent firing events survive a retry.
extends Node3D
const Kit=preload("res://world/fabric.gd")
const Radar=preload("res://front/radar.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:="182c39"
const NAVY:="23516b"
const PEARL:="dde7df"
const AQUA:="6ffce3"
const TRUNNION:=Vector3(0.,.446,1.167)
const BORE:=1.872

# One-second centreline samples with tangent handles at both ends. Entry
# passes behind the east mast, exit drops into the western inlet.
const COURSE:=[
	Vector3(164.,40.,-137.),
	Vector3(134.,33.,-130.),Vector3(105.,27.,-122.),Vector3(78.,21.4,-114.),
	Vector3(55.,17.3,-106.),Vector3(37.8,14.3,-99.8),Vector3(26.,11.8,-95.5),
	Vector3(18.2,10.35,-91.),Vector3(10.1,9.5,-86.6),Vector3(-1.7,9.1,-79.5),
	Vector3(-18.7,10.1,-74.7),Vector3(-36.,6.92,-72.6),Vector3(-56.4,-.32,-69.6),
	Vector3(-72.4,-9.63,-62.7),Vector3(-87.,-14.2,-52.)]

# The headless line-of-fire test and the rendered gun use the same pivot.
static func location(t:float)->Vector3:
	var at:=clampf(t,.0,12.)
	var i:=mini(11,floori(at))
	return COURSE[i+1].cubic_interpolate(COURSE[i+2],COURSE[i],COURSE[i+3],at-i)

static func _attitude(t:float,steady:bool)->Basis:
	var travel:=location(t+.14)-location(t-.14)
	var yaw:=atan2(travel.x,travel.z)
	var sweep:=smoothstep(3.1,5.82,t)*(1.-smoothstep(7.1,9.28,t))
	var bank:=.124*sin(t*1.12-.5)-.17*smoothstep(3.82,6.02,t)+.34*smoothstep(6.23,8.83,t)
	var dive:=.086+.14*sweep-.157*smoothstep(7.5,8.67,t)
	dive+=.218*smoothstep(8.76,10.33,t)-.253*smoothstep(10.5,11.93,t)
	if steady:
		bank*=.24
		dive*=.66
	# Local +Z is the nose. Pitch into the run, then show the lifted
	# outside sponson as the pilot pulls out over the break in the cliff.
	return Basis(Y,yaw)*Basis(X,dive)*Basis(Z,bank)

var _gun:MeshInstance3D
var _flash:MeshInstance3D
var _optic:MeshInstance3D
var _rotors:ShaderMaterial
var _lights:ShaderMaterial
var _tip:=Vector3.ZERO

func muzzle()->Vector3:
	return _tip

func _mount(label:String,k:Kit,material:Material,lit:bool=true)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=k.background.mesh()
	part.material_override=material
	part.layers=2|16 if lit else 2
	if not lit:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part

func _material(code:String)->ShaderMaterial:
	var result:=ShaderMaterial.new()
	result.shader=Shader.new()
	result.shader.code=code
	return result

func _batch()->Kit:
	var k:=Kit.new()
	k.layer=k.background
	return k

func setup(stage)->void:
	visible=false
	_tip=Vector3.ZERO
	for child in get_children():child.free()
	var paint:Material=stage.scene._paint
	var fuselage:=_batch()
	Radar.new()._helicopter(fuselage,true)
	_outfit(fuselage)
	_mount("SeaGuard",fuselage,paint)
	_rotors=_material(ROTOR)
	_mount("Rotors",_blades(),_rotors,false).extra_cull_margin=1.5
	_gun=_mount("Cannon",_weapon(),paint)
	_optic=_mount("Observer",_camera(),paint)
	_flash=_mount("Discharge",_flame(),paint,false)
	_flash.visible=false
	_lights=_material(HALO)
	_mount("PositionLights",_lamps(),_lights,false).extra_cull_margin=2.7

func present(stage,seconds:float,at:Vector3)->void:
	if seconds<.0 or seconds>12. or not is_finite(seconds):
		if visible:
			visible=false
			_flash.visible=false
		_tip=Vector3.ZERO
		return
	var t:=seconds
	var steady:bool=stage.reduced
	var pivot:=location(t)
	var pose:=_attitude(t,steady)
	transform=Transform3D(pose,pivot-pose*TRUNNION)
	var inv:=pose.transposed()
	var valid:=at.is_finite() and at.distance_squared_to(pivot)>4.
	var target:=at if valid else Vector3(0,1,-89)
	var aim:Vector3=(target-pivot).normalized()
	# The weapon only traverses into its firing sector on the run. The
	# ball camera, independently stabilised, follows both seats on egress.
	var lock:=smoothstep(3.35,4.91,t)*(1.-smoothstep(7.13,8.64,t))
	var axis:=Vector3(0.,-.269,.963).slerp(inv*aim,lock).normalized()
	_gun.transform=Transform3D(_along(axis),TRUNNION)
	var tip:=TRUNNION+axis*BORE
	_tip=transform*tip
	var where:=Vector3(0.,.93,3.444)
	var scan:Vector3=target
	if t<4.8 or t>7.:
		var hero:Vector3=stage.sim.player.pos
		var ally:Vector3=stage.sim.ally.get("pos",hero)
		var seats:=hero.lerp(ally,smoothstep(2.34,3.43,t)-smoothstep(8.52,9.36,t))+Y*1.35
		scan=seats.lerp(target,smoothstep(3.68,4.8,t)*(1.-smoothstep(7.,8.07,t)))
	_optic.transform=Transform3D(_along(inv*(scan-transform*where)),where)
	_rotors.set_shader_parameter("phase",Vector2(t*25.23,t*-87.63))
	var shot:=floori((t+.000001-5.)*4.)
	var age:=t-5.-shot*.25
	var power:=.0
	if valid and shot>=0 and shot<8:
		power=1.-smoothstep(.02,.105,age)
	_flash.visible=power>0. and not steady
	if _flash.visible:
		var size:=.47+.53*power
		_flash.transform=Transform3D(_gun.basis*Basis(Z,shot*2.19)*size,tip)
	_lights.set_shader_parameter("muzzle",tip)
	_lights.set_shader_parameter("light",Vector3(power*(.29 if steady else 1.),t,0. if steady else 1.))
	visible=true

func _along(axis:Vector3)->Basis:
	var z:=axis.normalized()
	var x:=(X if absf(z.y)>.996 else Y).cross(z).normalized()
	return Basis(x,z.cross(x),z)

func _outfit(k:Kit)->void:
	k.cylinder(Vector3(0.,.797,1.167),.453,.421,INK,12)
	k.cylinder(TRUNNION,.424,.436,NAVY,12)
	k.cylinder(TRUNNION+Y*.169,.438,.068,PEARL,12)
	for s:float in [-1.,1.]:
		# Armoured stub wing and a faceted equipment pod.
		k.beam(Vector3(s*.84,1.672,-.871),Vector3(s*2.416,1.344,-.871),1.614,.177,NAVY)
		k.beam(Vector3(s*1.017,1.882,-1.207),Vector3(s*2.196,1.389,-1.207),.112,.104,PEARL)
		k.push(Vector3(s*2.27,1.312,-.916))
		k.tube(-Z*1.224,Z*.921,.38,PEARL,8,F.ENAMEL)
		k.tube(Z*.912,Z*1.242,.383,NAVY,8,F.ENAMEL,true,.253)
		k.tube(Z*1.236,Z*1.303,.251,INK,8)
		k.tube(-Z*.69,-Z*.428,.394,NAVY,8)
		k.tube(Z*.243,Z*.438,.391,AQUA,8,F.LIT)
		k.box(X*s*.384,Vector3(.102,.149,.252),"f56743" if s>0. else AQUA,F.LIT)
		k.pop()
		k.beam(Vector3(s*.746,1.964,3.151),Vector3(s*.832,1.785,3.614),.083,.092,PEARL)
		k.tube(Vector3(s*.63,1.558,3.692),Vector3(s*.641,1.536,3.856),.119,"ecfffa",8,F.LIT)
		k.tube(Vector3(s*.346,3.669,-1.442),Vector3(s*.346,4.065,-1.593),.039,INK,5)
		k.box(Vector3(s*1.133,3.177,-1.376),Vector3(.109,.414,1.41),INK,F.GRILLE)
		for j in 4:
			k.box(Vector3(s*1.198,3.176,-1.931+.352*j),Vector3(.03,.467,.052),PEARL)
		k.beam(Vector3(s*1.378,3.291,-8.764),Vector3(s*1.482,3.799,-8.768),.536,.105,NAVY)
		k.beam(Vector3(s*1.46,3.692,-8.768),Vector3(s*1.516,3.868,-8.768),.551,.128,AQUA,F.LIT)
		for j in 2:
			# Identification chevrons, hand-painted on both boom fairings.
			var p:=Vector3(.514*s,2.65+j*.073,-4.618-.424*j)
			k.beam(p-Y*.35-Z*.177,p,.087,.116,AQUA,F.LIT)
			k.beam(p+Y*.35-Z*.177,p,.087,.116,AQUA,F.LIT)
	k.cylinder(Vector3(0.,5.116,-9.746),.134,.19,"ff4931",8,F.LIT)
	k.cylinder(Vector3(0.,.849,-1.57),.137,.168,"ef5e36",8,F.LIT)

func _weapon()->Kit:
	var k:=_batch()
	k.box(Vector3.ZERO,Vector3(.59,.427,1.073),INK,F.ENAMEL,.069)
	k.tube(Z*.481,Z*1.004,.235,"626e73",8)
	for s:float in [-1.,1.]:
		k.tube(X*s*.261,X*s*.348,.184,PEARL,8)
	for j in 3:
		var p:=X.rotated(Z,TAU*j/3.)*.085
		k.tube(p+Z*.931,p+Z*BORE,.057,INK,6)
	k.tube(Z*1.356,Z*1.493,.16,INK,8)
	k.tube(Z*1.653,Z*1.849,.161,"8d999a",8)
	return k

func _camera()->Kit:
	var k:=_batch()
	k.tube(-Z*.19,Z*.17,.312,INK,10)
	k.tube(Z*.166,Z*.266,.304,PEARL,10,F.ENAMEL,true,.223)
	k.tube(Z*.261,Z*.299,.177,NAVY,10,F.GLASS)
	k.tube(Z*.298,Z*.316,.093,AQUA,10,F.LIT)
	return k

func _flame()->Kit:
	var k:=_batch()
	k.tube(Vector3.ZERO,Z*.74,.159,"fff5aa",7,F.LIT,false,.262)
	k.tube(Z*.739,Z*1.619,.268,"ffb134",7,F.LIT,false,.014)
	for j in 5:
		var p:=Y.rotated(Z,j*TAU/5.)
		k.tube(Z*.192+p*.096,p*(.436+j*.024)+Z*.758,.105,"ffcf57",5,F.LIT,false,.01)
	return k
# Both rotors share a draw. Alpha's high bit selects the axle, the other
# seven bits describe the blade and the short arc swept during exposure.
const ROTOR:="""
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform vec2 phase;
void vertex(){
	float tag=floor(255.*COLOR.a+.5);
	bool tail=tag>=128.;
	COLOR.a=mod(tag,128.)/127.;
	float a=tail?phase.y:phase.x;
	mat2 spin=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	if(tail){
		vec2 center=vec2(4.208,-9.274);
		VERTEX.yz=center+spin*(VERTEX.yz-center);
	}else{
		VERTEX.xz=spin*VERTEX.xz;
	}
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ALPHA=COLOR.a;
}
"""
const HALO:="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform vec3 light;
uniform vec3 muzzle;
varying float gain;
void vertex(){
	float mark=floor(255.*COLOR.a+.5);
	bool firing=mark>240.;
	float beacon=smoothstep(.74,.99,cos(7.65*light.y));
	gain=firing?light.x:mark>14.?(.31+.68*mix(.28,beacon,light.z)):.54;
	vec3 point=firing?muzzle:VERTEX;
	vec4 view=MODELVIEW_MATRIX*vec4(point,1.);
	view.xy+=(UV-.5)*(firing?4.53:(mark*.111));
	POSITION=PROJECTION_MATRIX*view;
}
void fragment(){
	vec2 delta=2.*UV-1.;
	float d=dot(delta,delta);
	float value=max(.0,1.-d);
	ALBEDO=COLOR.rgb*gain;
	ALPHA=value*value*(.115+1.58*exp(-d*16.));
}
"""

func _blades()->Kit:
	var k:=_batch()
	for tail in [false,true]:
		var hub:=Vector3(-.384,4.208,-9.274) if tail else Vector3(0.,4.32,0.)
		var r:=1.18 if tail else 7.61
		var thick:=.052 if tail else .096
		var w:=.153 if tail else .432
		var count:=4 if tail else 5
		var spin:=X if tail else Y
		var mask:=128 if tail else 0
		for i in count:
			var axis:=Z.rotated(spin,TAU*i/count)
			var tip:=hub+axis*r+spin*(.0 if tail else .197)
			var root:=hub+axis*r*.151
			k.beam(hub,root,.143,.136,"677880",mask+124)
			k.beam(root,root.lerp(tip,.939),w,thick,"172732",mask+98)
			k.beam(root.lerp(tip,.939),tip,w,thick,PEARL if tail else "eca537",mask+119)
			for j in 3:
				var a:=.14*j
				var b:=a+.14
				var p:=hub+(root-hub).rotated(spin,a)
				var q:=hub+(tip-hub).rotated(spin,a)
				var u:=hub+(root-hub).rotated(spin,b)
				var v:=hub+(tip-hub).rotated(spin,b)
				var near:=k.shade("263844",mask+24-8*j)
				var far:=k.shade("263844",mask+16-8*j)
				k.quad(p,q,v,u,spin,near)
				k.background.colors[-2]=far
				k.background.colors[-1]=far
				k.quad(u,v,q,p,-spin,far)
				k.background.colors[-2]=near
				k.background.colors[-1]=near
	return k

func _lamps()->Kit:
	var k:=_batch()
	for lamp in [[Vector3(-2.706,1.321,-.916),AQUA,14],[Vector3(2.706,1.321,-.916),"f8593a",14],
			[Vector3(.0,5.204,-9.746),"ff4e23",21],[Vector3(.0,.736,-1.57),"ff4d22",17],
			[Vector3(-.641,1.53,3.885),"dcfafa",11],[Vector3(.641,1.53,3.885),"dcfafa",11],
			[TRUNNION,"ffb947",255]]:
		var p:Vector3=lamp[0]
		k.quad(p,p,p,p,Z,k.shade(lamp[1],lamp[2]))
	return k
