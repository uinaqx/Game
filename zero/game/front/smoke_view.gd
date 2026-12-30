## One shared volume for both seats. Every visible fragment is a finite
## eye ray, cut short by the nearest opaque actor, floor or cover surface.
## The back of the box remains visible when a camera enters the cloud.
extends Node3D

const Kit=preload("res://world/fabric.gd")
const Smoke=preload("res://front/smokes.gd")
const LIMIT:=6
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const TRAIL:="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
void vertex(){
	vec3 nose=MODEL_MATRIX[3].xyz;
	vec3 along=INSTANCE_CUSTOM.xyz;
	vec3 side=cross(INV_VIEW_MATRIX[3].xyz-nose,along);
	side/=max(.0001,length(side));
	VERTEX=along*UV.x+side*(UV.y-.5)*(.117+.094*UV.x);
}
void fragment(){
	float u=UV.x;
	float y=UV.y*2.-1.;
	float soft=max(.0,1.-y*y);
	ALBEDO=mix(vec3(.946,.839,.592),vec3(.83,.83,.791),smoothstep(.0,.58,u));
	ALPHA=.47*soft*soft*(1.-u)*(1.-u);
}
"""
const BODY:="""
shader_type spatial;
render_mode unshaded, specular_disabled;
uniform vec3 light_dir;
uniform vec3 sun;
uniform vec3 shade;
varying vec3 axis;
void vertex(){
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n=normalize(axis);
	vec3 eye=normalize(INV_VIEW_MATRIX[3].xyz-(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	float edge=pow(1.-clamp(dot(n,eye),.0,1.),3.);
	float spec=pow(max(.0,dot(n,normalize(eye+light_dir))),36.);
	float band=step(.5,COLOR.a);
	vec3 light=shade+sun*max(.0,dot(n,light_dir))*.79;
	ALBEDO=COLOR.rgb*(light+.31*band)+spec*sun*.39+edge*.11;
}
"""

const VOLUME:="""
shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D field : repeat_enable, filter_linear;
uniform vec3 light_dir;
uniform vec3 shadow;
uniform vec3 silver;
uniform vec3 horizon;
uniform float haze;
uniform int slices;
uniform bool steady;
uniform vec3 first_eye;
uniform vec3 second_eye;
uniform vec3 first_camera;
uniform vec2 sight;
varying vec3 surface;
varying flat vec3 center_ws;
varying flat vec3 inv_axes;
varying flat vec4 state;

void vertex(){
	center_ws=MODEL_MATRIX[3].xyz;
	inv_axes=1./max(vec3(.001),vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)));
	state=INSTANCE_CUSTOM;
	surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Adjacent Z slices are stored in R and G. Hardware interpolation in
// the other two axes gives smooth, world-anchored volume noise in one tap.
float vapor(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 uv=(i.xy+vec2(37.,17.)*i.z+f.xy+.5)/128.;
	vec2 pair=textureLod(field,uv,.0).rg;
	return mix(pair.r,pair.g,f.z);
}

void fragment(){
	vec3 origin=INV_VIEW_MATRIX[3].xyz;
	vec3 ray=normalize(surface-origin);
	vec3 offset=(origin-center_ws)*inv_axes;
	vec3 axis=ray*inv_axes;
	float a=dot(axis,axis);
	float mid=-dot(offset,axis)/a;
	vec3 closest=offset+mid*axis;
	float peak=1.-dot(closest,closest);
	// Dissolving whorls extend beyond the optically dense volume. They
	// have a separate opacity ceiling so a grazing ray still sees through.
	if(peak<-.67)discard;
	float extent=sqrt((peak+.67)/a);
	float front=max(.0,mid-extent);
	float back=mid+extent;
	if(back<=front)discard;
	float z=textureLod(scene_depth,SCREEN_UV,.0).r;
	vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,OUTPUT_IS_SRGB?2.*z-1.:z,1.);
	float stop=length(view.xyz)/max(.00001,view.w);
	back=min(back,stop);
	vec3 end_ws=origin+ray*stop-center_ws;
	vec3 hit=end_ws*inv_axes;
	float ground=1.-smoothstep(.05,.43,abs(end_ws.y+.84/inv_axes.y+.075));
	float contact=ground*(1.-smoothstep(.49,1.24,length(hit.xz+light_dir.xz*.16)));

	vec3 observer=distance(first_camera,origin)<.021?first_eye:second_eye;
	float reserve=clamp(dot(observer-origin,ray)-.16,.0,3.13);
	front=max(front,reserve);
	if(back<=front)discard;
	float near_fade=smoothstep(.72,1.38,distance(origin+ray*stop,observer)/sight.x);
	float density=state.x;
	float age=state.y;
	vec3 wind=vec3(state.z,.0,state.w);
	float t=steady?.0:age;
	float span=back-front;
	float step_len=span/float(slices);
	// Exact integral of the simulation's quadratic density on this chord.
	float edge=sqrt(max(.0,peak)/a);
	float low=max(-edge,front-mid);
	float high=min(edge,back-mid);
	float amount=density*max(.0,high-low)*max(.0,peak-a*(high*high+high*low+low*low)/3.);
	float start=front+step_len*.5;
	float trans=1.;
	vec3 color=vec3(.0);
	float forward=pow(max(.0,dot(ray,light_dir)),4.);
	float spread=1.-smoothstep(.0,1.38,age);
	vec3 seed=vec3(center_ws.x*.783,.0,center_ws.z*.631)-wind*age*vec3(.783,.0,.631);
	vec3 drift=vec3(wind.x*.46,.238,wind.z*.46)*t;
	vec3 sun_n=normalize(light_dir*inv_axes);
	for(int i=0;i<9;i++){
		if(i>=slices||trans<.004)break;
		float at=start+float(i)*step_len;
		vec3 p=offset+axis*at;
		float core=1.-dot(p,p);
		// Broad rolling lobes rise through the lower layer. Longer filaments
		// sweep downwind in the top half, independently of camera rotation.
		vec3 q=p*vec3(3.31,1.88,3.31)+seed-drift-wind*(p.y*1.82);
		float body=vapor(q);
		vec3 curl=q*2.03+body*vec3(1.22,.69,-.73)+vec3(.0,-t*.27,t*.124);
		float roll=vapor(curl);
		vec3 wisp=curl*2.23+vec3(roll,t*.29,-roll);
		float lace=vapor(wisp);
		float fold=.52*body+.34*roll+.22*lace-.04;
		if(slices>=5)fold+=.145*(vapor(wisp*2.21+lace)-.5);
		// The irregular fringe is carried higher on the downwind side.
		// It never increases the optical mass used by the sight test.
		float loft=max(.0,p.y)*(.081+.68*dot(p.xz,wind.xz)+.47*(roll-.5));
		float contour=core+loft+(fold-.50)*2.39-.05;
		float plume=smoothstep(-.026,.40,contour);
		float particle=plume*clamp(.37+.84*core+loft,.024,1.)*smoothstep(-.66,-.19,core);
		float shadowing=body-.5;
		if(slices>=7)shadowing=body-vapor(q+light_dir*.38);
		float light=.394+.205*p.y+.143*dot(p,sun_n)+.51*shadowing;
		light+=.315*(roll-.45)+.184*(lace-.5)+.107*forward+.127*spread;
		float rim=smoothstep(-.01,1.02,light);
		vec3 source=mix(shadow,silver,.071+.847*rim);
		source+=silver*(.062+.106*forward)*(1.-core)*(.38+.62*plume);
		float absorb=1.-exp(-3.46*step_len*density*particle);
		color+=source*(trans*absorb);
		trans*=1.-absorb;
	}
	float opacity=1.-trans;
	vec3 smoke=mix(mix(shadow,silver,.29),color/max(opacity,.001),smoothstep(.0,.21,opacity));
	// Retain a readable opening on rays with insufficient optical mass,
	// and dense cover even in a dark hollow between neighboring lobes.
	float minimum=.967*smoothstep(.45,1.07,amount/sight.y);
	float maximum=.39+.61*smoothstep(.08,1.,amount/sight.y);
	opacity=clamp(opacity,minimum,maximum)*mix(.059,1.,near_fade);
	float foot=contact*density*.49*(1.-opacity);
	float total=opacity+foot;
	smoke=mix(shadow*.34,smoke,opacity/max(total,.001));
	float air=1.-exp(-haze*max(.0,front-3.));
	ALBEDO=mix(smoke,horizon,air);
	ALPHA=total;
}
"""

var _cans:MultiMeshInstance3D
var _clouds:MultiMeshInstance3D
var _trails:MultiMeshInstance3D
var _mist:ShaderMaterial
var _tier:=-1
var _reduced:=false
var _active:=false

static func _noise()->Texture2D:
	var rng:=RandomNumberGenerator.new()
	rng.seed=170601
	var data:=PackedByteArray()
	data.resize(128*128*2)
	for i in 128*128:
		var x:=i%128
		var y:=i>>7
		var at:=((x-37)&127)+(((y-17)&127)<<7)
		var value:=rng.randi()&255
		data[i*2]=value
		data[at*2+1]=value
	return ImageTexture.create_from_image(Image.create_from_data(128,128,false,Image.FORMAT_RG8,data))

static func _material(source:String,values:Dictionary)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=source
	for key in values:mat.set_shader_parameter(key,values[key])
	return mat

static func _canister()->ArrayMesh:
	var k:=Kit.new()
	k.layer=k.background
	k.cylinder(Vector3.ZERO,.062,.174,"7c897a",12)
	for s:float in [-1.,1.]:
		k.cylinder(Y*(s*.082),.068,.018,"343d40",12)
		k.cylinder(Y*(s*.059),.063,.019,"f5b549",12,255)
	k.cylinder(Y*.093,.048,.026,"89949a",10)
	k.cylinder(Y*.108,.031,.012,"222b30",8)
	k.box(Vector3(0.,.117,.025),Vector3(.034,.009,.114),"ced5cc")
	k.box(Vector3(.0,.069,.08),Vector3(.034,.099,.011),"7c8985")
	for s:float in [-1.,1.]:
		k.box(Vector3(.0,.0,.063*s),Vector3(.048,.059,.005),"e4e8de")
		for i in 3:k.box(Vector3(.0,(i-1)*.013,.066*s),Vector3(.029,.004,.002),"2e3941")
	return k.background.mesh()

func _batch(label:String,mesh:Mesh,paint:Material,custom:bool)->MultiMeshInstance3D:
	var holder:=MultiMeshInstance3D.new()
	holder.name=label
	holder.layers=1
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.multimesh=MultiMesh.new()
	holder.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	holder.multimesh.use_custom_data=custom
	holder.multimesh.mesh=mesh
	holder.multimesh.instance_count=LIMIT
	holder.multimesh.visible_instance_count=0
	holder.material_override=paint
	add_child(holder)
	return holder

func setup(stage)->void:
	var plan:Dictionary=stage.data
	var upper:=Color(plan.sky)
	var sun:=Color(plan.sun)
	var horizon:=Color(plan.horizon)
	var dir:Vector3=plan.sun_dir.normalized()
	var shade:=Color("464f55").lerp(upper,.214)*.81
	var lit:=Color("dfe5e2").lerp(sun,.41)*(.56+.54*horizon.v)
	var tin:=_material(BODY,{"sun":sun,"shade":upper.lerp(Color("acb7c1"),.63),"light_dir":dir})
	_mist=_material(VOLUME,{"field":_noise(),"light_dir":dir,"shadow":shade,"silver":lit,
		"horizon":horizon.lerp(upper,.21),"haze":plan.fog,"sight":Vector2(Smoke.NEAR,Smoke.THRESHOLD)})
	_mist.render_priority=45
	_cans=_batch("Canisters",_canister(),tin,false)
	_trails=_batch("Flight",QuadMesh.new(),_material(TRAIL,{}),true)
	_trails.extra_cull_margin=1.6
	var box:=BoxMesh.new()
	box.size=Vector3.ONE*2.62
	_clouds=_batch("Aerosol",box,_mist,true)
	visible=false

func present(stage,_dt:float)->void:
	var sim=stage.sim
	var smoke=sim.smoke
	var records:Array=smoke.clouds
	if records.is_empty():
		if _active:
			_active=false
			visible=false
			_cans.multimesh.visible_instance_count=0
			_clouds.multimesh.visible_instance_count=0
			_trails.multimesh.visible_instance_count=0
		return
	if _tier!=stage.tier or _reduced!=stage.reduced:
		_tier=stage.tier
		_reduced=stage.reduced
		_mist.set_shader_parameter("slices",[3,5,7,9][_tier])
		_mist.set_shader_parameter("steady",_reduced)
	var first:Vector3=sim.player.pos+Y*1.35
	var second:Vector3=sim.ally.get("pos",sim.player.pos)+Y*1.35
	_mist.set_shader_parameter("first_eye",first)
	_mist.set_shader_parameter("second_eye",second)
	_mist.set_shader_parameter("first_camera",stage.camera.global_position)
	var gas:=0
	var metal:=0
	var streaks:=0
	for c in records:
		var travel:Vector3=c.landing-c.origin
		var yaw:=atan2(travel.x,travel.z)
		var roll:=.5*PI
		if c.flight and not _reduced:
			roll+=TAU*roundf(c.duration*2.)*c.age/c.duration
			# A short exposure of the actual swept path. A rebound therefore
			# cannot draw a trail back through the far side of a wall.
			var path:PackedVector3Array=c.path
			var t:=maxf(.0,(c.age-.097)/c.duration)
			var tail:Vector3=path[floori(t*(path.size()-1))]-c.pos
			if tail.length_squared()>.021:
				_trails.multimesh.set_instance_transform(streaks,Transform3D(Basis.IDENTITY,c.pos))
				_trails.multimesh.set_instance_custom_data(streaks,Color(tail.x,tail.y,tail.z,.0))
				streaks+=1
		var rotation:=Basis(Y,yaw)*Basis(X,roll)
		var point:Vector3=c.pos if c.flight else c.landing
		_cans.multimesh.set_instance_transform(metal,Transform3D(rotation,point))
		metal+=1
		if c.flight or c.density<=.001:continue
		var axes:=Vector3(c.radius,c.height,c.radius)
		var pose:=Transform3D(Basis.from_scale(axes),c.center)
		_clouds.multimesh.set_instance_transform(gas,pose)
		_clouds.multimesh.set_instance_custom_data(gas,Color(c.density,c.age,c.wind.x,c.wind.z))
		gas+=1
	_cans.multimesh.visible_instance_count=metal
	_clouds.multimesh.visible_instance_count=gas
	_trails.multimesh.visible_instance_count=streaks
	_clouds.visible=gas>0
	_trails.visible=streaks>0
	_active=true
	visible=true
