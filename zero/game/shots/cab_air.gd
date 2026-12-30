## Practical light pools, fine airborne rain and a shallow background focus plane.
## All clocks are supplied by the shot so replay and pause require no extra timers.
extends RefCounted

const GLARE:="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec4 tint : source_color;
uniform float power = 1.0;

void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
	    vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz),0.0),
	    vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz),0.0),
	    vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz),0.0),
	    MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p = (UV - vec2(.5)) * 2.;
	float d2 = dot(p,p);
	float f = max(0.,1.-d2);
	ALBEDO = tint.rgb;
	ALPHA = (f*f*f*.14 + exp(-d2*19.)*.21 + exp(-d2*105.)*.38) * power * tint.a;
}"""

# The surgical lamp is one baked emitter in the ceiling mesh. The lens
# centres occupy the gaps between its 12 radial stays, in metres.
const DIFFUSER:="""shader_type spatial;
render_mode unshaded;
varying vec3 point;
void vertex() {
	point=VERTEX;
	if(!OUTPUT_IS_SRGB)COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}
float optic(float d) {
	return .68*(1.-smoothstep(.42,.71,d))+.32*(1.-smoothstep(.86,1.,d))
		+.17*(1.-smoothstep(.04,.12,abs(d-.83)))-.16*(1.-smoothstep(.025,.11,abs(d-.97)));
}
void fragment() {
	vec3 light=COLOR.rgb;
	vec2 p=point.xz+vec2(0.,.307);
	float radius=length(p);
	if(point.y>2.30 && radius>.08 && radius<.37) {
		float a=atan(p.y,p.x)*1.9098593;
		float mid=abs(fract(a)-.5)*.523599*radius;
		float seam=smoothstep(.002,.009,mid);
		float iris=optic(length(vec2(mid,radius-.209))/.043);
		float pupil=optic(length(vec2(mid,radius-.135))/.028);
		float edge=1.-smoothstep(.015,.030,abs(radius-.328));
		float band=1.-smoothstep(.003,.007,abs(radius-.267));
		float plate=.34+.19*smoothstep(.085,.217,radius)-.095*smoothstep(.209,.27,radius);
		float groove=1.-smoothstep(.0,.004,abs(radius-.099));
		float glow=plate+.23*edge+.33*band+.48*edge*seam+.72*(iris+pupil)-.17*groove;
		light=vec3(.78,.93,1.)*glow+vec3(.044,.049,.052);
	} else if(point.y>2.14 && light.b>.8) {
		float u=abs(point.x);
		float strip=u<.48 ? u/.34 : min(abs(u-.881)/.058,abs(u-1.676)/.055);
		light*=1.05-.23*smoothstep(.44,1.,strip);
	}
	ALBEDO=light;
}"""

# Behind the sash and in front of the quayside. The pendant is mirrored
# across the glass. Only a few beads pick up its reflection at any angle.
const PANE:="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
varying vec3 pane;
void vertex() {
	pane=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p=pane.xy;
	vec3 ray=normalize(pane-CAMERA_POSITION_WORLD);
	vec2 image=p+ray.xy*(.926/max(.1,ray.z));
	float radius=length((image-vec2(-.669,1.578))*vec2(.91,1.39));
	float glow=.16/(1.+14.*radius*radius);
	float city=.077/(1.+7.*(p.y-1.26)*(p.y-1.26));
	vec2 tile=p*vec2(27.,19.);
	vec3 h=fract(floor(tile).xyx*vec3(.112,.109,.121));
	h+=dot(h,h.yzx+37.);
	vec3 noise=fract((h.xxy+h.yzz)*h.zyx);
	vec2 drop=fract(tile)-.165-.67*noise.xy;
	drop.y*=.85;
	float bead=1.-smoothstep(.018,.132,length(drop));
	float tail=(1.-smoothstep(.0,.029,abs(drop.x)))*smoothstep(.0,.046,drop.y)
		*(1.-smoothstep(.07,.35,drop.y));
	float glint=smoothstep(.60,.985,noise.z)*(bead+.23*tail);
	vec3 cold=vec3(.34,.73,1.);
	vec3 warm=vec3(1.,.62,.31);
	ALBEDO=cold*city+warm*glow+(.13+.26*glow)*glint*mix(cold,warm,noise.x);
	ALPHA=1.;
}"""

const WET:="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform float sec;
uniform float fly;
uniform float sway;
uniform vec4 hue : source_color;
void vertex() {
    float loop = fract(UV2.x+sec*fly*UV2.y);
    VERTEX.y -= loop*5.9;
    VERTEX.x += loop*sway;
}
void fragment() {
    float soft = 2.*min(UV.y,1.-UV.y);
    soft*=1.-smoothstep(.09,.51,abs(UV.x-.5));
    float glint=sin(12.*UV2.x+sec*4.5);
    soft*=.66+.52*glint*glint;
    ALBEDO = hue.rgb;
    ALPHA = hue.a * UV2.y * (.015 + soft);
}"""

# The plane is beyond the focus subject. Real geometry in front still tests
# against depth, so faces, headwear and weapons retain their silhouette.
const FOCUS:="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D field : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float aperture;
%s
const int taps=%d;
void fragment() {
    // Spiral disc instead of four displaced copies of every bright line.
    // Some WebGL renderers expose the screen copy with only its base level.
    vec2 q=SCREEN_UV;
    vec2 d=vec2(aperture*1.56)/VIEWPORT_SIZE.xy;
    float lod=aperture*.57;
    vec3 color=textureLod(field,q,lod).rgb;
    vec2 r=vec2(1.,0.);
    for(int i=1;i<taps;++i) {
        r=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*r;
        color+=textureLod(field,q+d*r*sqrt(float(i)/float(taps-1)),lod).rgb;
    }
    ALBEDO=color/float(taps);
    %s
}"""

# The table, sleeves and seat pass obliquely through the focal plane.
# Feather that transition using the scene depth. The dock skips this copy.
const DEPTH:="""uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float start_blur;"""
const RACK:="""
    float d0=textureLod(depth,q,0.).r;
    float z=OUTPUT_IS_SRGB ? (d0*2.-1.) : d0;
    vec4 view_pos=INV_PROJECTION_MATRIX*vec4(q*2.-1.,z,1.);
    float meters=-view_pos.z/view_pos.w;
    ALPHA=smoothstep(start_blur,start_blur+.221,meters);
"""

const STEAM:="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform float sec=0.;
uniform float phase=0.;
void vertex(){
    vec2 off=(UV-vec2(.5))*vec2(.196,-.224);
    VERTEX=INV_VIEW_MATRIX[0].xyz*off.x+vec3(0.,off.y,0.);
}
void fragment(){
    float h=1.-UV.y;
    float t=sec*1.74+phase;
    float heat=smoothstep(0.,.09,h)*(1.-smoothstep(.17,.94,h));
    float x=UV.x-.5;
    float thread=x+.09*h*sin(9.*h-t)+.061*sin(t*.6+7.3*h+x*6.);
    float puff=sin(11.*h-t+x*3.)*.36+.59;
    ALBEDO=vec3(.95,.92,.89);
    ALPHA=(.082*exp(-thread*thread*95.)+.025*exp(-x*x*21.))*puff*heat;
}"""

# Cut white reflections into the damp dock apron, broken up by ripples.
const APRON:="""shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float sec;
varying vec2 metres;
void vertex(){
	metres=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float rnd(vec2 v) {
	vec3 h=fract(vec3(v.xyx)*vec3(.129,.107,.137));
	h+=dot(h,h.yzx+29.0);
	return fract((h.x+h.y)*h.z);
}
float tide(vec2 p){
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	vec2 v=floor(p);
	return mix(mix(rnd(v),rnd(v+vec2(1.,0.)),t.x),mix(rnd(v+vec2(0.,1.)),rnd(v+1.),t.x),t.y);
}
void fragment(){
	vec2 p=metres;
	float broad=tide(p*vec2(4.4,9.2)+vec2(0.,sec*.22));
	float ripple=tide(p*vec2(23.,73.)+vec2(0.,sec*.57));
	float fine=rnd(floor(p*vec2(190.,481.)));
	float swash=broad*.42+ripple*.43+fine*.15;
	float wave=(swash-.5)*.234;
	float copper=exp(-abs(p.x-.53-.114*p.y+wave)*7.3);
	float blue=exp(-abs(p.x+.124+.075*p.y+wave)*5.6);
	vec3 wet=vec3(.056,.106,.13)+swash*vec3(.085,.121,.142);
	wet+=vec3(.647,.301,.109)*copper*smoothstep(.29,.89,swash);
	wet+=vec3(.133,.326,.465)*blue*swash;
	vec2 grid=abs(fract(p*vec2(.58,.8))-.5);
	wet*=.66+.34*smoothstep(.0,.006,min(grid.x,grid.y));
	ALBEDO=wet;
}"""

# A single depth-tested batch of defocused pin lights behind the set.
# Size and intensity vary with distance to suggest out-of-focus harbour lamps.
const LENS:="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
void vertex(){
    vec2 corner=UV-.5;
    VERTEX+=INV_VIEW_MATRIX[0].xyz*(corner.x*UV2.x);
    VERTEX+=INV_VIEW_MATRIX[1].xyz*(corner.y*UV2.y);
}
void fragment(){
    vec2 p=(UV-.5)*2.;
    float r=dot(p,p);
    float fall=max(0.,1.-r);
    float disc=(1.-smoothstep(.096,.17,r))*(.74+1.2*r);
    ALBEDO=COLOR.rgb;
    ALPHA=(disc+.21*fall*fall*fall)*COLOR.a;
}"""
var _host:Node3D
var quality:int
var lower:bool
var _lamps:Array=[]
var rack_focus:=false
var _steam:Array[ShaderMaterial]=[]
var _rain:ShaderMaterial
var _deck:ShaderMaterial
var _plane:MeshInstance3D
var _glass:ShaderMaterial
var _shader_library:Dictionary={}

func _init(where:Node3D,q:int,reduced:bool)->void:
	_host=where
	quality=q
	lower=reduced

func _shader(code:String)->ShaderMaterial:
	var sm:=ShaderMaterial.new()
	if not _shader_library.has(code):
		var sh:=Shader.new()
		sh.code=code
		_shader_library[code]=sh
	sm.shader=_shader_library[code]
	return sm

func _plane_at(c:Vector3,dim:Vector2,sm:Material)->MeshInstance3D:
	var mm:=MeshInstance3D.new()
	_host.add_child(mm)
	var surf:=QuadMesh.new()
	surf.size=dim
	surf.material=sm
	mm.mesh=surf
	mm.position=c
	mm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mm

func env(bg:Color,ambient:Color,strength:float,fog:Color,falloff:float)->Environment:
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=bg
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=ambient
	e.ambient_light_energy=strength
	e.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	e.fog_enabled=falloff>0.
	e.fog_density=falloff
	e.fog_light_color=fog
	e.fog_light_energy=1.
	e.fog_aerial_perspective=.0
	e.fog_sky_affect=0.
	return e

func sun(origin:Vector3,at:Vector3,color:Color,power:float,shadows:=false)->DirectionalLight3D:
	var l:=DirectionalLight3D.new()
	_host.add_child(l)
	l.light_color=color
	l.light_energy=power
	l.light_specular=.63
	l.shadow_enabled=shadows and quality>0
	l.directional_shadow_max_distance=5.1
	l.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	l.shadow_bias=.031
	l.shadow_normal_bias=.45
	l.look_at_from_position(origin,at,Vector3.RIGHT if (at-origin).normalized().abs().y>.985 else Vector3.UP)
	return l

func lamp(c:Vector3,at:Vector3,color:Color,power:float,reach:float,angle:=58.,shadow:=false)->SpotLight3D:
	var l:=SpotLight3D.new()
	_host.add_child(l)
	l.light_color=color
	l.light_energy=power
	l.light_specular=.61
	l.spot_angle=angle
	l.spot_angle_attenuation=1.2
	l.spot_range=reach
	l.spot_attenuation=1.
	l.shadow_enabled=shadow and quality>0
	l.shadow_bias=.123
	l.shadow_normal_bias=1.27
	l.shadow_blur=1.15
	l.look_at_from_position(c,at,Vector3.RIGHT if (at-c).normalized().abs().y>.985 else Vector3.UP)
	return l

func pool(c:Vector3,color:Color,power:float,reach:float)->OmniLight3D:
	var l:=OmniLight3D.new()
	_host.add_child(l)
	l.light_color=color
	l.light_energy=power
	l.light_specular=.43
	l.omni_range=reach
	l.position=c
	return l

func corona(c:Vector3,span:Vector2,color:Color,intensity:float,flutter:=.0)->MeshInstance3D:
	var sm:=_shader(GLARE)
	sm.set_shader_parameter("tint",color)
	sm.set_shader_parameter("power",intensity)
	sm.render_priority=2
	if flutter>0. and not lower:_lamps.append([sm,flutter,intensity])
	return _plane_at(c,span,sm)

func precipitation(center:Vector3,region:Vector2,is_rain:=true,body:=420)->void:
	var r:=RandomNumberGenerator.new()
	r.seed=1233012
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	var verts:=PackedVector3Array()
	var uvs:=PackedVector2Array()
	var uv2s:=PackedVector2Array()
	var ids:=PackedInt32Array()
	for i in int(body*(.53 if quality==0 else 1.)):
		var pos:=center+Vector3(r.randf_range(-.5,.5)*region.x,2.95,r.randf_range(-.5,.5)*region.y)
		var dx:=Vector3.RIGHT*r.randf_range(.0013,.0046)
		var dy:=Vector3(.016,r.randf_range(.048,.15),0) if is_rain else Vector3.UP*r.randf_range(.0021,.005)
		var k:=verts.size()
		verts.append_array([pos-dx,pos+dx,pos+dx+dy,pos-dx+dy])
		uvs.append_array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
		var field:=Vector2(r.randf(),r.randf_range(.5,1.2))
		uv2s.append_array([field,field,field,field])
		ids.append_array([k,k+1,k+2,k,k+2,k+3])
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_TEX_UV]=uvs
	data[Mesh.ARRAY_TEX_UV2]=uv2s
	data[Mesh.ARRAY_INDEX]=ids
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_rain=_shader(WET)
	_rain.set_shader_parameter("hue",Color(.74,.86,.96,.34) if is_rain else Color(1.,.85,.61,.27))
	_rain.set_shader_parameter("fly",1.48 if is_rain else .015)
	_rain.set_shader_parameter("sway",-.72 if is_rain else 1.5)
	_rain.render_priority=3
	mesh.surface_set_material(0,_rain)
	var mm:=MeshInstance3D.new()
	_host.add_child(mm)
	mm.mesh=mesh
	mm.extra_cull_margin=7.
	mm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func reflector(ceiling:MeshInstance3D)->void:
	for i in ceiling.mesh.get_surface_count():
		var mat:=ceiling.mesh.surface_get_material(i) as StandardMaterial3D
		if mat and mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
			ceiling.set_surface_override_material(i,_shader(DIFFUSER))

func wet_window()->void:
	if quality==0:return
	_plane_at(Vector3(0,1.487,1.55),Vector2(3.451,1.566),_shader(PANE))

func puddles(center:Vector3,area:Vector2)->void:
	_deck=_shader(APRON)
	var deck:=_plane_at(center,area,_deck)
	deck.rotation.x=-PI*.5

func focus(cam:Camera3D,meters:float,blur:float)->void:
	if quality==0:return
	if not _glass:
		var lens:=FOCUS%[DEPTH if rack_focus else "",[0,12,17,22][quality],RACK if rack_focus else "ALPHA=1.;"]
		_glass=_shader(lens)
		_glass.render_priority=-96
		_plane=_plane_at(Vector3.ZERO,Vector2(2,2),_glass)
	_plane.visible=meters>0. and blur>0.
	if not _plane.visible:return
	var height:=2.2*meters*tan(deg_to_rad(cam.fov)*.5)
	var sz:=cam.get_viewport().get_visible_rect().size
	_plane.global_transform=cam.global_transform*Transform3D(Basis.from_scale(Vector3(height*sz.aspect(),height,1.)),Vector3.FORWARD*meters)
	if rack_focus:_glass.set_shader_parameter("start_blur",meters)
	_glass.set_shader_parameter("aperture",clampf(blur*sqrt(sz.y/720.),.48,3.45))

func steam(at:Vector3,phase:float=.0)->void:
	if quality==0 or lower:return
	var mat:=_shader(STEAM)
	mat.render_priority=3
	mat.set_shader_parameter("phase",phase)
	_steam.append(mat)
	var plane:=_plane_at(at+Vector3.UP*.111,Vector2(.2,.23),mat)
	plane.extra_cull_margin=.25

func tick(t:float)->void:
	for mat in _steam:mat.set_shader_parameter("sec",t)
	if _rain:_rain.set_shader_parameter("sec",t*(.36 if lower else 1.))
	if _deck:_deck.set_shader_parameter("sec",t)
	for l in _lamps:
		l[0].set_shader_parameter("power",l[2]*(.90+.09*sin(t*l[1])+.02*cos(t*1.7*l[1])))

func highlights(points:Array)->void:
	if points.is_empty():return
	var verts:=PackedVector3Array()
	var ids:=PackedInt32Array()
	var uv:=PackedVector2Array()
	var size:=PackedVector2Array()
	var tones:=PackedColorArray()
	for point in points:
		var i:=verts.size()
		var p:Vector3=point[0]
		var span:Vector2=point[1]
		var hue:Color=point[2]
		verts.append_array([p,p,p,p])
		ids.append_array([i,i+1,i+2,i,i+2,i+3])
		uv.append_array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
		size.append_array([span,span,span,span])
		tones.append_array([hue,hue,hue,hue])
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_INDEX]=ids
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_TEX_UV2]=size
	data[Mesh.ARRAY_COLOR]=tones
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mat:=_shader(LENS)
	mat.render_priority=1
	mesh.surface_set_material(0,mat)
	var batch:=MeshInstance3D.new()
	_host.add_child(batch)
	batch.name="Lens discs"
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.extra_cull_margin=1.
	batch.mesh=mesh
