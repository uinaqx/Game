## All transient effects follow the simulation clock. Two batched surfaces
## keep the draw cost independent of the number of sparks and droplets.
extends Node3D
const Y := Vector3.UP
const NOZZLES := [Vector3(.102,1.414,-1.045),Vector3(0.,1.632,2.912),Vector3(0.,2.073,-5.112)]
# A shot is stored at the pose when fired, not attached to a ship that
# can travel several metres while the tracer is still visible.
static func roll(when:float,id:int)->float:
	return .054*sin(when*2.31+id)

static func muzzle_point(unit:Dictionary,when:float)->Vector3:
	var tip:Vector3=NOZZLES[unit.kind]
	if unit.kind==0:tip*=1.19
	elif unit.kind==1:tip=tip.rotated(Vector3.BACK,roll(when,unit.id))
	return unit.pos+tip.rotated(Y,unit.rot)

const HOT := Color("fff6ce")
const AMBER := Color("ff9a38")
const FOAM := Color("d7eeeb")
const PUFF := Color("aeb5b1")

# UV2.x selects a soft halo, a tight streak or a rolling puff. A single
# tile of the harbour's grain gives billows an uneven backlit edge.
const FX_SHADER := """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,%s;
uniform sampler2D grit : filter_linear_mipmap,repeat_enable;
varying float above_surface;
void vertex(){
	above_surface=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment(){
	vec2 q=UV*2.-1.;
	float radius=dot(q,q);
	vec3 tint=COLOR.rgb;
	float a;
	if(UV2.x>2.5){
		// Flare with a white-hot centre and translucent burnt edges.
		// UV2.y is sampled once per flash, never from real time.
		vec2 sample_uv=UV*.58+vec2(UV2.y,UV2.y*.53);
		vec2 billow=texture(grit,sample_uv).gb-.5;
		float heat=clamp(1.-radius+dot(billow,vec2(.69,.43)),.0,1.);
		a=smoothstep(.07,.93,heat)*(1.-smoothstep(.68,1.,radius));
		tint=mix(vec3(.92,.226,.03),tint,heat*heat);
	}else if(UV2.x>1.5){
		vec2 offset=vec2(UV2.y,-.72*UV2.y);
		vec2 cloud=texture(grit,UV*.33+offset).gb;
		float detail=texture(grit,UV*.92+offset).b;
		float body=radius+.87*(cloud.g-.5)+.44*(cloud.r-.5)+.14*(detail-.5);
		a=(1.-smoothstep(.12,.97,body))*(1.-smoothstep(.64,1.,radius));
		tint*=.86+.26*cloud.r-.21*q.y+.14*(detail-.5);
	}else if(UV2.x>.5){
		a=(1.-smoothstep(.24,1.,abs(q.x)))*(1.-smoothstep(.53,1.,abs(q.y)));
	}else{
		float f=max(0.,1.-sqrt(radius));
		a=f*f*(.74+1.32*f*f);
	}
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
	// The hull's first glint is mirrored by the water shader. Let the
	// large halo fall away gently before touching the wave plane.
	float soft_edge=UV2.x<.5 ? smoothstep(-.13,.95,above_surface) : smoothstep(-.11,.14,above_surface);
	ALPHA=COLOR.a*a*soft_edge;
}
"""
var reflection := Vector4.ZERO
var _mist := ImmediateMesh.new()
var _light := ImmediateMesh.new()
var _airborne := false
var _lit := false
var _eye:Vector3
var _right:Vector3
var _up:Vector3
var _simple := false
var _reduced := false
var _clock := .0
var _wake_age := 1.
var _start := Vector3.ZERO
var _end := Vector3.ZERO
var _flight := .0

func build() -> void:
	for mesh:ImmediateMesh in [_mist,_light]:
		var batch := MeshInstance3D.new()
		batch.mesh = mesh
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = FX_SHADER % ("blend_add" if mesh==_light else "blend_mix")
		mat.set_shader_parameter(&"grit",preload("res://crossing/skiff_grain.png"))
		mat.render_priority = 3 if mesh==_light else 2
		batch.material_override = mat
		add_child(batch)

func _quad(mesh:ImmediateMesh,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,uv2:Vector2) -> void:
	if color.a<.009:return
	if mesh==_mist and not _airborne:
		_airborne = true
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	elif mesh==_light and not _lit:
		_lit = true
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(color)
	mesh.surface_set_uv2(uv2)
	mesh.surface_set_uv(Vector2.ZERO)
	mesh.surface_add_vertex(a)
	mesh.surface_set_uv(Vector2.RIGHT)
	mesh.surface_add_vertex(b)
	mesh.surface_set_uv(Vector2.ONE)
	mesh.surface_add_vertex(c)
	mesh.surface_set_uv(Vector2.ONE)
	mesh.surface_add_vertex(c)
	mesh.surface_set_uv(Vector2.DOWN)
	mesh.surface_add_vertex(d)
	mesh.surface_set_uv(Vector2.ZERO)
	mesh.surface_add_vertex(a)

func _streak(a:Vector3,b:Vector3,r:float,col:Color,lit:bool=true,tip:float=.25) -> void:
	# Keep the projectile and tracer legible in reduced mode without
	# stacking additive halos in the centre of the reticle.
	if lit and _reduced:
		lit=false
		col.a*=.65
	var side := (a-b).cross(a-_eye).normalized()*r
	_quad(_light if lit else _mist,a-side,a+side,b+side*tip,b-side*tip,col,Vector2.RIGHT)

func _glow(p:Vector3,r:float,col:Color,width:float=1.) -> void:
	if _reduced:return
	var x := _right*r*width
	var y := _up*r
	_quad(_light,p-x+y,p+x+y,p+x-y,p-x-y,col,Vector2.ZERO)

func _puff(p:Vector3,r:float,col:Color,seed:float,width:float=1.) -> void:
	var x := _right*r*width
	var y := _up*r
	_quad(_mist,p-x+y,p+x+y,p+x-y,p-x-y,col,Vector2(2.,seed))

func _flash(p:Vector3,dir:Vector3,r:float,f:float,seed:float) -> void:
	var core := p+dir*(r*.27)
	_glow(core,r*2.3,Color("ff802b",.54*f))
	_glow(core,r*.94,Color(HOT,f))
	_glow(core,r*.13,Color(AMBER,.58*f),15.)
	_streak(p,p+dir*r*3.7,r*.34,Color(HOT,f))
	for i in (4 if _simple else 7):
		var a := i*2.4+seed
		var radial := _right*cos(a)+_up*sin(a)*.81
		var l := r*(1.+.37*cos(4.6*i+seed))
		var ray := radial+dir*(.89+.34*sin(a*4.))
		_streak(core-ray*.04,core+ray*l,r*.235,Color("ffad44",f),true,.04)
		_streak(core,core+ray*l*.74,r*.08,Color(HOT,f))
		if not _simple:
			_streak(core+ray*l*1.13,core+ray*l*1.37,r*.018,Color(AMBER,.78*f))

func _gas(a:Vector3,b:Vector3,r:float,power:float,seed:float)->void:
	var across:=(a-b).cross(a-_eye).normalized()*r
	_quad(_light,a-across,a+across,b+across*.54,b-across*.54,Color(HOT,power),Vector2(3.,seed))

func _weapon(p:Vector3,dir:Vector3,age:float,rocket:bool,seed:int) -> void:
	if _reduced:return
	var span:=.47 if rocket else .196
	if age>=span:return
	var duration:=.155 if rocket else .069
	var f:=1.-smoothstep(.008,duration,age)
	var phase:=clampf(age/duration,.0,1.)
	var salt:=seed*1.923
	var r:=.52 if rocket else .352+.046*sin(salt)
	var out:=dir.cross(Y).normalized()
	var rise:=out.cross(dir).normalized()
	# A long flare enshrouds a rocket on the way out. The machine gun
	# vents either side of the brake, leaving an open view above it.
	if f>.008:
		var crown:=p+dir*(.26+phase*.37)
		_glow(crown,r*2.36,Color("fa7022",.69*f),1.42)
		_glow(crown,r*.94,Color(HOT,.93*f))
		_glow(crown,r*.094,Color("ffc269",.55*f),13.7)
		if rocket:
			_gas(p-dir*.11,p+dir*2.78,r*.87,.91*f,salt*.18)
			for j in (4 if _simple else 8):
				var a:=salt+j*2.399
				var flare:=out*cos(a)+rise*.87*sin(a)
				var axis:=dir*(1.88+.64*cos(a*3.11))+flare*(.47+.33*phase)
				_gas(p+dir*.056,p+axis,r*.46,.81*f,a*.21)
				_streak(p+dir*.089,p+axis*.8,.031,Color("ffe8a5",.96*f))
		else:
			for j:float in [-1.,1.]:
				var a:=.23+.33*sin(salt+j*.83)
				var vent:=out*j+rise*a
				var jet:=crown+vent*(.63+.082*sin(salt*3.4+j)+.17*phase)+dir*.36
				_gas(p+vent*.061,jet,.124+.038*cos(salt+j),.94*f,j*.15+salt)
				_streak(crown,jet,.043,Color(HOT,.95*f))
				_streak(crown-vent*.13,jet+vent*.18,.018,Color(AMBER,.74*f),true,.037)
			_gas(p-dir*.048,p+dir*1.72,r*.58,.95*f,salt)
			_streak(p,p+dir*1.39,.077,Color(HOT,.97*f))
	if _simple and not rocket:return
	# Small shearing embers fall away faster than the overpressure cloud.
	var life:=age/span
	if life<.63 and not _simple:
		for j in (11 if rocket else 5):
			var a:=salt+j*2.399
			var ray:=(out*cos(a)+rise*(.33+sin(a)*.53)+dir*(1.02+.57*cos(7.*a)))
			var reach:float=(.5+.23*sin(a*3.8)+1.4*life)*(.92 if not rocket else 1.43)
			var point:=p+ray*reach-Y*life*life*.35
			_streak(point,point-ray*(.052+.083*life),.009,Color(AMBER,1.-smoothstep(.17,.63,life)))
	# Vent smoke rolls sideways. The projectile leaves a separate trail.
	for i in (3 if _simple else (8 if rocket else 4)):
		var a:=salt+i*2.399
		var drift:=out*cos(a)+rise*(.37+.48*sin(a))
		var at:=p+dir*(.23+.54*life+.088*i)+drift*(.136+.84*life+.13*phase)
		var shade:=Color("ec8036").lerp(PUFF,smoothstep(.018,.22,life))
		var mist:float=(.32 if rocket else .16)*(1.-life)
		_puff(at,r*(.56+.88*life),Color(shade,mist),a*.34+life*.15,1.1)

func _sail(unit:Dictionary) -> void:
	for side:float in [-1.,1.]:
		for i in (5 if _simple else 9):
			var age := fposmod(_clock*1.54+i*.223,1.)
			var x := side*(1.14+age*1.732)
			var p:Vector3 = unit.pos+Vector3(x,.085+.096*sin(11.*age),1.42+age*6.1).rotated(Y,unit.rot)
			var path := Vector3(x*.14,.03,.98).rotated(Y,unit.rot)
			_streak(p,p+path,.21*(1.-age),Color(FOAM,.8*(1.-age)),false,.64)
			if not _simple:
				_puff(p+Y*.09,.209+age*.16,Color(FOAM,.54*(1.-age)),age,1.4)

func _tracer(t:Dictionary) -> void:
	var dur:float=t.get("duration",.094 if t.enemy else .083)
	var a:Vector3 = t.a
	var b:Vector3 = t.b
	var age:float = t.age
	var alpha := 1.-smoothstep(dur*.68,dur,age) if not t.heavy else 1.
	if alpha>.0:
		var h := minf(1.,(.0 if t.heavy else .21)+age/dur)
		var tail := a.lerp(b,maxf(.0,h-(.123 if t.heavy else .39)))
		var nose := a.lerp(b,h)
		var size := .072 if t.heavy else (.028 if t.enemy else .011)
		var hue := Color("ff7432") if t.enemy else AMBER
		_streak(nose,tail,size*2.68,Color(hue,.52*alpha))
		_streak(nose,tail,size,Color(HOT,alpha))
		_glow(nose,size*9.8,Color(hue,alpha))
	# A strike on a vehicle or wall throws a short fan towards the camera.
	if not t.enemy and age>.038 and b.y>.17 and a.distance_squared_to(b)<112.*112.:
		var f := (age-.038)/.11
		_spall(b,b.direction_to(a),f,.65+_eye.distance_to(b)*.012)

func _spall(p:Vector3,normal:Vector3,f:float,power:float) -> void:
	var dir := normal*.66
	_glow(p+dir*.1,power*.71,Color("ff932e",1.-f))
	_puff(p+dir*f+Y*f*.26,power*(.16+.33*f),Color("ad9c84",.56*(1.-f)),p.x)
	for j in (4 if _simple else 8):
		var a := j*2.4+p.z
		var ray := (dir+_up*(.33+sin(a))+_right*cos(a))*power*(.61+.28*sin(j*4.73))
		_streak(p+ray*(.13+f),p+ray*maxf(.0,f-.36),.033*power,Color(HOT,1.-f))

func _splash(p:Vector3,f:float,r:float) -> void:
	var peak := sin(PI*pow(f,.71))
	var fade := 1.-f
	for i in (7 if _simple else 13):
		var a := i*2.4+p.x
		var radial := Vector3(sin(a),0.,cos(a))
		var size := .59+.44*cos(i*4.6)
		var vel := radial*(.42+.61*size)
		var drop := p+r*(vel*(.19+1.21*f)+Y*(.51+1.81*size)*peak)
		var base := p+r*(vel*.23+Y*.035)
		_streak(base,drop,.09*r,Color(FOAM,.89*fade),false,.13)
		_streak(drop+vel*.04,drop+vel*.11+Y*.19*r,.021*r,Color(HOT,fade))
		if i%3==0:_puff(base+Y*(.29*r*peak),r*(.22+.53*f),Color(FOAM,.69*fade),a*.41+f*.2)
		var q := p+radial*(.17+1.29*f)*r+Y*.09
		var tangent := radial.cross(Y)
		_streak(q-tangent*r*.28,q+tangent*r*.34,r*.052,Color(FOAM,.82*fade),false,.7)

func _blast(p:Vector3,f:float,r:float) -> void:
	var near := p.direction_to(_eye)
	var origin := p+near*r*.56
	var rise := 1.-pow(1.-f,4.)
	var flash := .0 if _reduced else 1.-smoothstep(.027,.25,f)
	# Charcoal smoke rolls outwards and rises behind the orange fireball.
	for j in (7 if _simple else 13):
		var a := j*2.4+p.z
		var offset := Vector3(cos(a),.0,sin(a))
		var size := .69+.31*sin(3.79*j)
		var outward := offset*size*(.55+2.42*rise)
		var loft := (.51+.84*sin(1.78*j))*(.49+rise)
		var pos := origin+r*(outward+Y*(loft+f*(2.32+size*2.41)))
		var radius := r*(.64+size*.49)*(.65+rise*.82)
		var shade := Color("1b1c21").lerp(Color("716359"),.5+.46*sin(j*8.6))
		var heat := 1.-smoothstep(.025,.19+size*.23,f)
		var tint := shade.lerp(Color("b3421d"),.79*heat)
		_puff(pos,radius,Color(tint,.91*(1.-smoothstep(.44,1.,f))),a*.87+f*.14)
		if heat>.01 and not _reduced:
			var hot := pos+near*r*.71-Y*(.35*r)
			_puff(hot,radius*.86,Color("ef5621",heat),a*.47+f*.21)
			_glow(hot,radius*1.32,Color("ff7619",.61*heat))
			_glow(hot,radius*.59,Color("ffd55f",.66*heat*heat))
	if flash>.0:
		_glow(origin+Y*r*.45,r*6.9,Color("ff8629",flash*.41))
		_glow(origin+Y*r*.45,r*.52,Color("ffa74e",flash*.42),14.)
	if f>.63:return
	for i in (9 if _simple else 21):
		var a := i*2.4+p.z
		var speed := .53+.39*cos(i*6.9)
		var ray := Vector3(cos(a)*.82,.26+.67*sin(i*1.77),sin(a))
		var tip := origin+r*(ray*(1.3+speed*f*18.)-Y*f*f*8.)
		var tail := tip-r*(ray*speed-Y*.91*f)
		var c := 1.-smoothstep(.09,.63,f)
		_streak(tip,tail,r*.059,Color(AMBER,c))
		_glow(tip,r*.19,Color(HOT,c))

func _smolder(unit:Dictionary) -> void:
	var age:float = unit.dead
	var strength := smoothstep(.29,.85,age)*(1.-smoothstep(2.9,5.1,age))
	if strength<.01:return
	var p:Vector3 = unit.pos+Y*2.34
	var count := 4 if _simple else 8
	for j in count:
		var t := fposmod(age*.54+float(j)/count,1.)
		var drift := Vector3(.28*sin(age*3.-5.*t)-t,3.35*t,.28*cos(j+t*5.))
		_puff(p+drift,.63+1.23*t,Color("37383a",.83*strength*(1.-t)),j*.43+t*.37)
	if not _simple:
		_glow(p+Y*.15,.96,Color("ff6926",(.47+.14*sin(age*16.))*strength))

func _rocket(shells:Array,dt:float) -> void:
	# The last few metres of exhaust dissipate even after the rocket hits.
	if not shells.is_empty():
		var round:Dictionary = shells[0]
		_start = round.from
		_end = round.at
		_wake_age = round.t
		_flight = round.time
	else:
		_wake_age += dt
	if _wake_age>_flight+.34 or _flight<=.0:return
	var path := _start.direction_to(_end)
	var rocket := _start.lerp(_end,minf(1.,_wake_age/_flight))
	if _wake_age<_flight:
		var travelled:=rocket.distance_to(_start)
		var tail:=rocket-path*minf(3.92,travelled)
		var core:=rocket-path*minf(1.06,travelled*.42)
		_streak(rocket,core,.112,Color(HOT),true,.68)
		_streak(core,tail,.247,AMBER)
		_streak(core,core.lerp(tail,.71),.104,HOT)
		_glow(core,1.36,Color("ff8124"))
		_glow(core,.54,HOT)
	var count := 9 if _simple else 19
	for j in count:
		var f := (j+1.)/count
		var born := _wake_age-f*.34
		if born<.01 or born>_flight:continue
		var pos := _start.lerp(_end,born/_flight)
		pos += _up*(.69*f+.06*sin(born*77.))+_right*f*.21*cos(born*51.)
		if _eye.distance_squared_to(pos)<7.:continue
		_puff(pos,.26+.62*f,Color(PUFF,.57*(1.-f)),born*2.41+f*.13,1.17)

func _overlaps(contact:Dictionary,bursts:Array) -> bool:
	for blast in bursts:
		if blast.scale>=1. and is_equal_approx(blast.age,contact.age) and blast.at.distance_squared_to(contact.at)<16.:
			return true
	return false

func draw(g,cam:Camera3D,actors:Array,barrel:Vector3,tube:Vector3,direction:Vector3,dt:float) -> void:
	reflection = Vector4.ZERO
	_clock += dt
	if _airborne:_mist.clear_surfaces()
	if _lit:_light.clear_surfaces()
	_airborne = false
	_lit = false
	if g.course<540. or g.done:return
	_eye = cam.global_position
	_right = cam.global_basis.x
	_up = cam.global_basis.y
	_reduced = g.reduced
	_simple = _reduced or g.view._quality==0
	var d = g.cannon
	for unit in d.units:
		if not unit.on or not actors[unit.id].visible:continue
		if unit.hp<=.0:
			if unit.kind==2:_smolder(unit)
			continue
		if unit.kind==1:_sail(unit)
		if unit.flash>.0:
			var actor:MeshInstance3D = actors[unit.id]
			var p:Vector3 = actor.global_transform*NOZZLES[unit.kind]
			var radius := .62 if unit.kind==2 else .27
			var force:=clampf(unit.flash/(.11 if unit.kind==2 else .06),.0,1.)
			if _reduced:
				# Preserve direction without additive glare.
				_puff(p,radius*.54,Color(HOT,.47*force),.5)
			else:_flash(p,p.direction_to(d.pivot),radius,force,unit.id+unit.volley*.81)
	for trace in d.traces:_tracer(trace)
	for pop in d.bursts:
		var f:float = pop.age/pop.life
		if pop.spray:_splash(pop.at,f,1.)
		elif pop.scale>.4:
			# A direct rocket kill can emit a contact and a detonation in
			# the same step. Merge overlapping fireballs at that instant.
			if pop.scale<1. and _overlaps(pop,d.bursts):continue
			var p:Vector3 = pop.at
			_blast(p,f,pop.scale)
			var strength:float = pop.scale*(1.-smoothstep(.055,.43,f))
			if not g.reduced and strength>reflection.w:
				reflection = Vector4(p.x,p.y,p.z,strength)
			if p.y<.49:_splash(p,f,pop.scale*2.)
	_rocket(d.shells,dt)
	if g.gunning():
		_weapon(barrel,direction,d.mg_age,false,d.shots-d.fired_rockets)
		_weapon(tube,direction,d.rocket_age,true,d.fired_rockets)
	if _airborne:_mist.surface_end()
	if _lit:_light.surface_end()
