## Practical set pieces for an 85 mm macro lens. Visible furniture is 3D.
## The out-of-focus lights are evaluated on a distant surface in metres.
extends Node3D
const MeshKit=preload("res://shots/relic_parts.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const P:=MeshKit.PAINT
const E:=MeshKit.ENAMEL
const G:=MeshKit.GLOVE
const A:=MeshKit.STEEL
const T:=MeshKit.TILE
const C:=MeshKit.CLOTH
const R:=MeshKit.RUBBER
const L:=MeshKit.LIGHT
const F:=MeshKit.WOOD
const WALL_CODE:="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform vec4 low:source_color;
uniform vec4 high:source_color;
uniform vec4 strip:source_color;
uniform vec4 practical:source_color;
uniform float variation;
varying vec2 panel;
void vertex(){
	panel=VERTEX.xy;
}
float area(vec2 p,vec2 c,vec2 d,float blur){
	vec2 a=abs(p-c)-d;
	float distance_edge=length(max(a,0.))+min(max(a.x,a.y),0.);
	return 1.-smoothstep(-blur,blur,distance_edge);
}
float bokeh(vec2 p,vec2 c,float radius,float blur){
	float d=length(p-c)-radius;
	return (1.-smoothstep(-blur,blur,d))*(1.-.29*(1.-smoothstep(-radius,0.,d)));
}
void fragment(){
	vec2 p=panel;
	vec3 room=mix(low.rgb,high.rgb,smoothstep(-.32,.57,p.y+.23*p.x));
	vec3 warm=practical.rgb;
	vec3 cool=strip.rgb;
	float sky=(.174+area(p,vec2(-.59,.49),vec2(.441,.61),.036)*.64);
	room+=sky*cool*.36;
	room*=1.-.32*area(p,vec2(-.32,.46),vec2(.057,.63),.036);
	room*=1.-.19*area(p,vec2(.35,.16),vec2(.48,.042),.043);
	if(variation<.5){
		room+=warm*area(p,vec2(.37,.264),vec2(.181,.137),.075)*.62;
		room+=warm*area(p,vec2(.378,.185),vec2(.178,.014),.037)*.34;
		room+=warm*exp(-6.*length(p-vec2(.37,.258)))*.73;
		room+=warm*bokeh(p,vec2(.182,-.025),.032,.009)*.53;
		room+=warm*bokeh(p,vec2(-.241,.084),.014,.006)*.67;
		room+=cool*bokeh(p,vec2(-.28,.053),.028,.009)*.28;
		room+=cool*bokeh(p,vec2(-.217,.032),.016,.004)*.43;
		room+=warm*area(p,vec2(.327,.058),vec2(.044,.142),.037)*.21;
		room+=vec3(.10,.33,.31)*bokeh(p,vec2(-.111,.007),.025,.011);
		room+=warm*bokeh(p,vec2(-.138,.237),.019,.007)*.57;
		room+=warm*bokeh(p,vec2(-.178,.248),.019,.007)*.44;
		room+=warm*bokeh(p,vec2(-.5,.346),.043,.012)*.73;
	}else if(variation<2.5){
		vec2 p2=vec2(p.x,p.y+.15*p.x);
		room+=cool*area(p2,vec2(-.36,.261),vec2(.288,.014),.038);
		room+=cool*area(p2,vec2(.19,.329),vec2(.19,.025),.031)*.65;
		room+=warm*area(p2,vec2(.295,.026),vec2(.025,.287),.046)*.7;
		room+=warm*bokeh(p2,vec2(.29,-.123),.039,.016)*.45;
		room+=warm*bokeh(p2,vec2(.251,-.056),.027,.015)*.52;
		room+=warm*bokeh(p2,vec2(.17,.102),.018,.009)*.68;
		room*=1.-.3*area(p2,vec2(.21,.11),vec2(.053,.23),.06);
		room+=cool*area(p2,vec2(-.12,-.13),vec2(.103,.022),.047)*.27;
	}else if(variation<3.5){
		room=mix(high.rgb,low.rgb,.15*max(0.,p.x+.48));
		room-=vec3(.13,.073,.09)*area(p,vec2(.11,.23),vec2(.274,.018),.036);
		room+=cool*area(p,vec2(.13,.29),vec2(.317,.039),.057)*.36;
		room=mix(room,cool,area(p,vec2(-.334,.16),vec2(.052,.681),.062)*.71);
		room=mix(room,low.rgb,area(p,vec2(.331,.25),vec2(.023,.72),.019)*.49);
	}else{
		room+=cool*area(p,vec2(.127,.123),vec2(.389,.075),.081)*.31;
		room+=warm*bokeh(p,vec2(.313,.034),.045,.021)*.68;
		room+=warm*area(p,vec2(-.096,.05),vec2(.022,.145),.037)*.49;
	}
	float vignette=smoothstep(.19,.91,length(p-vec2(.0,.034)));
	ALBEDO=room*(1.-.27*vignette);
}
"""
const FLOOR_CODE:="""
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_always,fog_disabled;
uniform vec3 flame;
uniform vec2 shadow;
uniform float width;
uniform vec2 cover;
uniform vec2 shell_axis;
uniform vec2 cover_axis;
uniform vec3 hand=vec3(0.,0.,1.);
uniform vec3 finger=vec3(0.,0.,1.);
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float noise(vec2 pos){
	vec3 p3=fract(pos.xyx*vec3(.1231,.1039,.1157));
	p3+=dot(p3,p3.yzx+31.32);
	return fract((p3.x+p3.y)*p3.z)-.5;
}
float band(float p,float a,float b,float s){
	return smoothstep(a-s,a+s,p)*(1.-smoothstep(b-s,b+s,p));
}
float profile(vec2 p, vec2 edge, vec2 half_extents){
	vec2 uv=vec2(dot(p,edge),dot(p,vec2(-edge.y,edge.x)));
	vec2 q=abs(uv)-half_extents+vec2(.0022);
	float delta=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.0022;
	return 1.-smoothstep(-.0004,.0068,delta);
}
void fragment(){
	vec2 p=w.xz;
	float grain=noise(floor(p*368.))+noise(floor(p*1220.))*.49;
	vec3 stone=vec3(.164,.205,.207);
	float a=p.x+.32*p.y;
	float b=p.y-.32*p.x+.08;
	float gleam=.62+.38*noise(floor(p*41.));
	stone*=.83+.056*grain+.047*gleam;
	stone+=vec3(.169,.209,.214)*band(b,-.006,.131,.036)*.56;
	stone+=vec3(.5,.185,.064)*band(a,-.159,-.067,.03)*.39;
	stone+=vec3(.426,.11,.031)*band(a,-.113,-.105,.012)*.84;
	stone+=vec3(.17,.312,.353)*band(a,.061,.156,.058)*.29;
	stone-=vec3(.1,.131,.13)*band(a,.115,.118,.0023);
	stone-=vec3(.08,.116,.121)*band(b,-.023,-.02,.002);
	stone*=1.-.21*band(a,.027,.102,.027)*band(b,-.085,.144,.064);
	float pool=length((p-vec2(.114,-.063))*vec2(.803,1.25));
	pool+=.0064*sin(p.x*37.6-p.y*57.6)+.0047*sin(146.*p.y+41.*p.x)+.00056*grain;
	float wet=1.-smoothstep(.085,.087,pool);
	wet=max(wet,1.-smoothstep(.003,.0037,length(p-vec2(.012,-.047))));
	wet=max(wet,1.-smoothstep(.0012,.0017,length(p-vec2(.016,-.042))));
	wet=max(wet,1.-smoothstep(.0037,.0041,length((p-vec2(.052,.010))*vec2(.81,1.24))));
	wet=max(wet,1.-smoothstep(.0013,.0018,length(p-vec2(.01,-.052))));
	vec3 reflection=vec3(.162,.045,.061)+stone*.121;
	reflection+=vec3(.206,.131,.102)*(band(a,.051,.068,.008)+.7*band(b,.003,.009,.006));
	stone=mix(stone,reflection,wet);
	stone+=vec3(.21,.077,.054)*band(pool,.084,.085,.0011);
	vec2 box=(p-shadow)*vec2(.98,.84);
	float contact=1.-smoothstep(.008,.033+width*.2,length(box));
	float lid=1.-smoothstep(.003,.028+width*.2,length(p-cover));
	float ma=profile(p-shadow+.009*vec2(-shell_axis.y,shell_axis.x),shell_axis,vec2(.0196,.019));
	float mb=profile(p-cover,cover_axis,vec2(.0198,.0089));
	float ao=max(ma,mb)*exp(-width*166.);
	stone*=1.-clamp(.62*contact+.43*lid+.47*ao,0.,.92)*exp(-width*37.);
	if(hand.z<.128){
		vec2 pa=(p-hand.xy)*vec2(.81,1.);
		float glove=exp(-length(pa)*27.-max(hand.z,.0)*23.);
		float tips=exp(-length(p-finger.xy)*59.-max(finger.z,.0)*38.);
		stone*=1.-min(.69,.711*glove+.478*tips);
	}
	vec2 d=p-flame.xy;
	float shiver=exp(-length(d*vec2(125.,37.)))*.83;
	float glow=exp(-length(d)*31.);
	float streak=exp(-length((d-vec2(.003,.016))*vec2(337.,31.)))*(.88+.186*grain);
	stone+=vec3(1.,.531,.126)*(glow*.56+shiver*.42+streak*.391)*flame.z;
	ALBEDO=stone;
	ALPHA=.88-.062*wet+.092*ao;
}
"""
var _p:=MeshKit.new()
var plate:ShaderMaterial
static var _wall_program:Shader
static var _ground_program:Shader
var _stage:int
var _soft_shadows:=true

func load_set(cam:Camera3D,key:String,tier:int=1)->void:
	_soft_shadows=tier!=0
	_stage=int({"habit":0,"slash":1,"reload":2,"scar":3,"pocket":3,"take":4,"lighter":4}.get(key,1))
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("1b282e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("98a9b7")
	env.ambient_light_energy=.54
	cam.environment=env
	match key:
		"habit":
			_wall("201718","314751","4c8996","ffad63")
			_wood()
			env.ambient_light_energy=.357
			env.ambient_light_color=Color("a3c5d1")
			_key(Vector3(1.52,.919,1.15),"ffce95",.597)
			_key(Vector3(-1.2,1.326,-1.8),"95cdea",1.19)
			_key(Vector3(-.57,.97,1.8),"efd1bf",.197)
		"slash":
			_wall("0a1014","243241","77c0da","ffaa51")
			_key(Vector3(-1.1,.8,.92),"accffa",1.33)
			_key(Vector3(1.21,.8,-1.6),"e6975c",1.16)
			_key(Vector3(-.3,-.6,.5),"a2bcbe",.26)
		"reload":
			_wall("1d2732","405769","badde1","ffefc5")
			_key(Vector3(-1.,.95,.54),"bad8eb",1.39)
			_key(Vector3(1.6,.6,-1.25),"fff3cf",1.66)
			_key(Vector3(.51,-.33,.75),"bfd0e4",.47)
			env.ambient_light_energy=.74
		"scar":
			_wall("708787","d8e1de","a3dad5","fbcf9c")
			_armrest()
			env.ambient_light_energy=.94
			_key(Vector3(.1,1.4,1.),"e1f0ec",1.18)
			_key(Vector3(-.4,.75,-1.3),"8fcacf",1.16)
			_key(Vector3(.91,.26,.41),"e9ad7b",.49)
		"pocket":
			_wall("506562","ccd8d3","77948e","f4c795")
			_pocket()
			env.ambient_light_energy=.298
			_key(Vector3(.24,1.3,-.9),"a0e6ed",1.14)
			_key(Vector3(-.72,.91,.53),"bcdded",.62)
			_key(Vector3(-1.22,1.25,1.8),"ffbd77",.33)
		"take","lighter":
			_wall("1a292a","25353a","9ad0cc","ee7455")
			_lab()
			_key(Vector3(-.91,1.23,.42),"ffb876",.96)
			_key(Vector3(1.82,.93,-1.36),"a2cadd",1.15)
			_key(Vector3(.13,.86,.93),"eff1ea",.53)
			env.ambient_light_energy=.45

func _key(origin:Vector3,hex:String,power:float)->void:
	var key:=DirectionalLight3D.new()
	add_child(key)
	key.light_color=Color(hex)
	key.light_energy=power
	key.look_at_from_position(origin,O,Y)
	if _soft_shadows and _stage==0 and hex=="ffce95":
		key.shadow_enabled=true
		key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		key.directional_shadow_max_distance=.587
		key.shadow_bias=.022
		key.shadow_normal_bias=.56
		key.shadow_opacity=.427
		key.light_angular_distance=.015
	else:key.shadow_enabled=false

func _plane(at:Vector3,size:Vector2,code:String,horizontal:=false)->ShaderMaterial:
	var instance:=MeshInstance3D.new()
	var geo:=QuadMesh.new()
	geo.size=size
	if horizontal:geo.orientation=PlaneMesh.FACE_Y
	var mat:=ShaderMaterial.new()
	if horizontal:
		if not _ground_program:
			_ground_program=Shader.new()
			_ground_program.code=code
		mat.shader=_ground_program
	else:
		if not _wall_program:
			_wall_program=Shader.new()
			_wall_program.code=code
		mat.shader=_wall_program
	instance.mesh=geo
	instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	instance.position=at
	return mat

func _wall(low:String,high:String,strip:String,glow:String)->void:
	var bg:=_plane(Vector3(0,0,-.5),Vector2(4,4),WALL_CODE)
	bg.set_shader_parameter("variation",float(_stage))
	bg.set_shader_parameter("low",Color(low))
	bg.set_shader_parameter("high",Color(high))
	bg.set_shader_parameter("strip",Color(strip))
	bg.set_shader_parameter("practical",Color(glow))

func _wood()->void:
	_p.block(Vector3(0,-31,-122),Vector3(1400,42,1010),Color("915438"),F,13.)
	for j in 4:_p.block(Vector3(0,-10,-119.+j*112),Vector3(1370,.58,1.1),Color("533c32"),F)
	# The same throwing foot, celadon lip and porcelain dots as the mug
	# on the table in the wider apartment view.
	var c:=Vector3(182,-9,-207)
	var ivory:=Color("dac9a6")
	var jade:=Color("47736d")
	_p.bar(c,c+Y*12.,38.,Color("8f6645"),E,24,41.)
	_p.bar(c+12.*Y,c+Y*96.,41.,ivory,MeshKit.PORCELAIN,26,48.,false)
	_p.bar(c+12.*Y,c+Y*79.,37.,Color("4b2212"),E,26,43.)
	_p.ring(c+Y*96.,48.,4.5,jade,E,Y,26)
	_p.bar(c+Y*81.,c+Y*86.,47.3,jade,E,26,47.5,false)
	_p.bar(c+Y*92.,c+Y*96.,48.1,jade,E,26,48.6,false)
	_p.ring(c+Y,51.7,4.,Color("5c392c"),F,Y,32)
	for j in 11:
		var a:=TAU*j/11.
		var d:=Vector3(sin(a),0,cos(a))
		var q:=c+d*45.9+Y*63.
		_p.bar(q-d*.5,q+d*1.15,4.2,Color("b35c3a"),E,9)
	for j in 11:
		var a:=-1.67+j*.31
		var b:=a+.31
		var center:=c+X*43.+Y*52.
		_p.bar(center+X*cos(a)*29.+Y*sin(a)*33.,center+X*cos(b)*29.+Y*sin(b)*33.,6.1,ivory,MeshKit.PORCELAIN,8)
	_p.flush(self,"Maple")

func _armrest()->void:
	_p.block(Vector3(-106.,17,-119),Vector3(292,202,88),Color("47575f"),R,22.,Basis(Z,-.37),4)
	_p.block(Vector3(-91.,37,-86),Vector3(264,153,55),Color("344349"),G,17.,Basis(Z,-.37),4)
	_p.block(Vector3(-101.,-3,-56.),Vector3(215,4,4),Color("202f37"),R,1.4,Basis(Z,-.37))
	_p.block(Vector3(-24,-137,-180),Vector3(610,121,122),Color("a0b1b2"),T,18.)
	_p.block(Vector3(-21,-92,-118),Vector3(480,9,7),Color("618e91"),E,2.)
	_p.block(Vector3(-13,-92,-112),Vector3(105,5,7),Color("96dedc"),L,1.8)
	_p.block(Vector3(293,40,-366),Vector3(63,581,76),Color("8a989e"),A,11.)
	# Same edge piping and witness strip as the restraint chair.
	var ax:=Basis(Z,-.37)
	var origin:=Vector3(-91.,37.,-86.)
	for k in [-1,1]:
		var edge:=origin+ax*Vector3(0,58.*k,27.6)
		_p.bar(edge-ax.x*111.,edge+ax.x*111.,1.13,Color("19272e"),R,6)
		for j in 32:
			var p:Vector3=edge+ax.x*(-109.+6.84*j)-ax.y*3.2*k+Z*.26
			_p.stripe(p,p+ax.x*4.07,.77,Color("72858a"),MeshKit.CORD)
		var cap:=origin+ax*Vector3(k*114.,0,26.9)
		_p.bar(cap,cap+Z*5.,7.,Color("213039"),A,10)
		_p.disk(cap+Z*5.13,2.93,Color("6c7e84"),A,Z,6)
	var seam:=origin+ax*Vector3(-.614,-.22,28.)
	_p.block(seam,Vector3(37.,122.,4.14),Color("1b2931"),G,1.21,ax)
	for j in 4:
		var p:=seam+ax.y*(28.+5.6*j)+Z*2.2
		_p.stripe(p-ax.x*11.1,p+ax.x*11.1,1.44,Color("aebdc1") if j<3 else Color("d79a58"),G)
	_p.flush(self,"ArmPad")

func _pocket()->void:
	# The lighter is caught between the inner liner and the open chest welt.
	# Only the bottom edge of the patinated body hides behind the flap.
	var cloth:=Color("2f3e43")
	var lining:=Color("18242a")
	var binding:=Color("3c4d54")
	_p.block(Vector3(0,0,-39),Vector3(450,530,68),cloth,C,23.)
	_p.block(Vector3(0,9,-11),Vector3(157,174,24),lining,G,7.)
	for k in [-1.,1.]:
		var s:=float(k)
		_p.block(Vector3(91.*s,16.,-5),Vector3(16,194,27),lining,G,4.1)
		_p.block(Vector3(94.*s,16.,10),Vector3(8,192,5),binding,G,2.)
		for i in 5:
			_p.block(Vector3(127.*s,128.-i*43.,4),Vector3(61,35.,17),cloth,G,4.)
			_p.block(Vector3(127.*s,128.-i*43.,13),Vector3(31,29.,5),binding,G,1.8)
	_p.block(Vector3(0.,-55.,15),Vector3(156,127,19),cloth,C,6.)
	_p.block(Vector3(0.,8.,17),Vector3(156,6,18),binding,G,2.)
	_p.block(Vector3(0.,-3.,24),Vector3(155,19,4),lining,G,1.27)
	_p.block(Vector3(-35.,104.,1.),Vector3(131,7,10),binding,C,2.)
	for j in 32:
		var x:=-73.+j*4.7
		_p.stripe(Vector3(x,-10.4,26.36),Vector3(x+2.85,-10.4,26.36),.73,binding,C)
		_p.stripe(Vector3(x,5.54,26.26),Vector3(x+2.83,5.54,26.26),.69,Color("69746b"),C)
	for j in 15:
		_p.block(Vector3(-66.+j*9.,-1.9,27.3),Vector3(5,4.8,2.3),binding,G,.78)
	_p.block(Vector3(-46,-7.6,34),Vector3(13,16,10),Color("465257"),A,2.,Basis(Z,.05))
	_p.bar(Vector3(-49,-7.6,38),Vector3(-66,-31,37),2.86,Color("596263"),A,8)
	_p.block(Vector3(-69,-35,38),Vector3(13,22,2),Color("242d33"),G,.76,Basis(Z,-.48))
	# Box stitching, bartacks and a split metal pull, at the scale of a
	# field jacket. The top of the beacon remains in the uncluttered well.
	var thread:=Color("687675")
	var ink:=Color("131b20")
	var amber:=Color("bd7842")
	for k in [-1,1]:
		var x:=float(k)*72.
		for i in 19:
			var pt:=Vector3(x,17.+i*4.14,1.6)
			_p.stripe(pt,pt+Y*2.64,.514,thread,MeshKit.CORD)
		_p.block(Vector3(82.*k,40.,1.4),Vector3(4.3,113.,4.6),ink,C,1.74)
		for i in 4:
			var p:=Vector3(115.*k,84.-i*43.,13.2)
			for j in [-1,1]:
				_p.stripe(p+Vector3(-16.,13.*j,0),p+Vector3(16.,13.*j,0),1.32,ink,G)
			for j in 6:
				var p0:=p+Vector3(-12.+4.6*j,-12.,3.)
				_p.stripe(p0,p0+Y*24.,.82,Color("56636b"),MeshKit.CORD)
		for i in 5:
			var p:=Vector3((68.-i*2.3)*k,1.,26.37)
			_p.stripe(p-Y*8.,p+Y*8.,.987,thread,C)
	for j in 3:
		var p:=Vector3(-69.+5.51*j,47.,1.69)
		_p.stripe(p-Y*7.46,p+Vector3(6.71,7.46,.0),2.83 if j<2 else 1.02,thread if j<2 else amber,C)
	for j in 16:
		var p:=Vector3(-71.+9.*j,-5.11,27.5)
		_p.block(p,Vector3(4.31,4.51,1.96),Color("48545a"),A)
	for j in 2:
		var edge:=Vector3(-47.+4.26*j,-8.17,41.)
		_p.bar(edge,edge-Y*8.,1.28,Color("9e9f93"),A,7)
	_p.ring(Vector3(-68.,-35.,39.79),3.98,1.133,Color("7a898c"),A,Z,14)
	_p.stripe(Vector3(-66.,-28.,39.51),Vector3(-75.,-42.,39.51),1.278,amber,C)
	_p.flush(self,"Webbing")

func _lab()->void:
	plate=_plane(O,Vector2(8.,8.),FLOOR_CODE,true)
	_p.block(Vector3(.0,-70.,.0),Vector3(2800,13,3000),Color("253136"),P)
	_p.flush(self,"Below")

func shade_hand(heel:Vector3,fingers:Vector3)->void:
	if plate==null:return
	plate.set_shader_parameter("hand",Vector3(heel.x,heel.z,heel.y))
	plate.set_shader_parameter("finger",Vector3(fingers.x,fingers.z,fingers.y))

func spill(at:Vector3,lid:Vector3,wick:Vector3,power:float,x_axis:Vector3,lid_axis:Vector3)->void:
	if plate==null:return
	plate.set_shader_parameter("flame",Vector3(wick.x,wick.z,power))
	plate.set_shader_parameter("shadow",Vector2(at.x,at.z))
	plate.set_shader_parameter("width",maxf(0.,at.y-.007))
	plate.set_shader_parameter("cover",Vector2(lid.x,lid.z))
	plate.set_shader_parameter("shell_axis",Vector2(x_axis.x,x_axis.z).normalized())
	plate.set_shader_parameter("cover_axis",Vector2(lid_axis.x,lid_axis.z).normalized())
