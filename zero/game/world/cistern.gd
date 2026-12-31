## Deep return-water plant. Placement follows the buried return line:
## two valve locks, a double-height condenser trench and the switch gallery.
extends RefCounted

const Bay=preload("res://world/inner_bay.gd")
const K=preload("res://world/fabric.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const PORTS:=[-9.24,-10.26,-34.71,-35.1]
const WIDTH:=10.8
const GATE:=3.4
const DEPTH:=-41.
const LOW:=5.97
const BOOTH:=Vector3(-2.04,.0,-34.92)
const BOOTH_WIDTH:=6.26
const BOOTH_DEPTH:=4.84
const PITCH:=(BOOTH_WIDTH-.389)/6.
const LIP:=BOOTH_DEPTH*.5-.169
const HIGH:=8.61

static func plan()->Dictionary:
	return {
		"bounds":Rect2(-WIDTH,DEPTH,WIDTH*2.,6.-DEPTH),
		"spawn":Vector3(.0,.0,4.),"gate_x":GATE,
		"ceiling":HIGH,"cam_y":4.54,
		"rows":[
			# South inlet and the wet lock with two pressure doors.
			[.18,-1.06,4.3,1.22,1.08,"duct"],
			[-4.91,1.84,2.55,3.56,4.56,"vessel"],
			[8.65,1.64,4.3,8.72,5.92,"stack"],
			[-9.35,-2.39,2.9,6.94,5.92,"stack"],
			[.5,-5.13,7.08,.98,5.92,"lock"],
			[9.61,-5.13,2.38,.98,5.92,"lock"],
			# South machinery lobby. The two entry doors do not face the
			# centre passage. The west service run opens well past the bend.
			[-5.44,-10.88,2.6,3.02,5.77,"tower"],
			[.53,-10.49,2.98,2.35,2.48,"panel"],
			[5.41,-8.62,3.39,1.13,1.1,"duct"],
			[6.23,-15.27,9.14,1.36,5.94,"lock"],
			[-5.2,-15.27,4.53,1.36,5.94,"lock"],
			# North split. Two condensers carry the return up a full level.
			[-4.36,-21.44,3.97,4.42,8.15,"tower"],
			[5.14,-19.16,3.18,1.45,1.12,"duct"],
			[3.94,-24.45,4.16,3.52,8.15,"tower"],
			[-.99,-25.86,3.15,1.14,1.15,"breaker"],
			[9.32,-23.45,2.96,9.5,8.21,"stack"],
			[-.78,-29.68,10.14,1.26,5.92,"lock"],
			[9.35,-29.68,2.9,1.26,5.92,"lock"],
			# Service booth, external switchboards and the final wet well.
			[BOOTH.x,BOOTH.z,BOOTH_WIDTH,BOOTH_DEPTH,4.83,"booth_wet"],
			[6.3,-33.08,3.15,1.18,1.08,"breaker"],
			[-8.46,-37.82,2.8,1.14,1.09,"duct"],
			[8.92,-38.1,3.76,1.94,2.5,"breaker"]
		],
		"patrol":[
			[[2.67,-7.37],[-7.39,-7.37],[-7.39,-13.31],[-7.39,-7.37]],
			[[5.12,-6.76],[9.55,-6.76],[9.55,-13.26],[3.45,-13.26],[9.55,-13.26],[9.55,-6.76]],
			[[-1.36,-17.58],[7.26,-17.58],[7.26,-27.67],[7.26,-17.58]],
			[[-6.63,-31.51],[3.23,-31.51],[3.23,-36.65],[8.74,-36.65],[3.23,-36.65],[3.23,-31.51]]
		],
		"ports":PORTS,
		"line":[
			[3.7,2.2],[5.48,-3.1],[5.48,-6.87],[2.77,-7.3],[2.77,-11.89],
			[.1,-13.28],[-1.06,-17.59],[-1.29,-24.43],[-4.73,-24.44],
			[-8.49,-26.52],[-8.49,-36.03],[-5.89,-36.23],[-5.89,-39.42],[1.97,-40.]
		]
	}

const CONCRETE:="88847c"
const SOFFIT:="5c615e"
const STRINGER:="444645"
const PLATE:="565b56"
const SHADE:="272a29"
const GRIT:="151a1b"
const GROUT:="343b37"
const CHALK:="d0cab6"
const BONE:="bdb9a9"
const INOX:="93988c"
const PEWTER:="70776d"
const CERAMIC:="898e83"
const MOSS:="547263"
const JADE:="457664"
const OX:="385849"
const WINE:="713535"
const RED:="b33b32"
const TARNISH:="8e7153"
const SEAL:="1f2020"
const GLASS:="273433"
const COOL:="cee9e0"
const WARM:="ffe1bb"
const GREEN:="a5e19f"
const LANE:="a8b6a2"
const Service=preload("res://world/service.gd")
var k:K

func build(kit:K,layout:Dictionary)->void:
	k=kit
	# The decal raycaster indexes a bounded prefix of the opaque batch.
	# Gather just the surfaces the player can shoot from either aisle.
	for index in layout.blocks.size():
		var block:Dictionary=layout.blocks[index]
		var r:Rect2=block.rect
		var c:=r.get_center()
		k.push(Vector3(c.x,.0,c.y))
		match block.type:
			"stack":_plant_shell(r.size.x,r.size.y,block.h,index)
			"lock":
				k.box(Y*block.h*.5,Vector3(r.size.x,block.h,r.size.y),CONCRETE,F.CAST)
			"tower","vessel":_pressure_shell(r.size.x,r.size.y,block.h,index in [1,11])
			"breaker":_breaker_shell(r.size.x,r.size.y,block.h)
			"booth_wet":_dispatch_shell(r.size.x,r.size.y,block.h)
		k.pop()
	layout.surface_limit=k.structure.idx.size()
	for i in layout.blocks.size():
		var b:Dictionary=layout.blocks[i]
		var rect:Rect2=b.rect
		var c:=rect.get_center()
		var w:=rect.size.x
		var d:=rect.size.y
		var h:float=b.h
		k.push(Vector3(c.x,.0,c.y))
		match b.type:
			"stack":_plant_wall(w,d,i)
			"tower","vessel":_condenser(w,d,h,i)
			"breaker":_switch_box(w,d,h,i)
			"booth_wet":_dispatch(w,d)
			"lock":_bulkhead(w,d,i)
		k.layer=k.structure
		k.pop()
	_shell()
	_headers()
	_unions()
	_floor_drain()
	k.layer=k.structure

# All the leaking unions, wet stone, ripples and two observation bays
# share one transparent draw. The clock freezes with the game and the
# reduced motion setting suppresses falling water completely.
const SEEPS:=[
	Vector4(4.32,4.558,-2.673,1.34),
	Vector4(-6.35,4.558,-7.553,1.17),
	Vector4(4.32,4.558,-11.732,1.48),
	Vector4(-6.55,6.728,-18.395,1.221),
	Vector4(.0,6.728,-21.93,1.64),
	Vector4(6.46,4.558,-36.623,1.09)
]
const WATER="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled, shadows_disabled;
uniform float clock=0.;
uniform float movement=1.;
uniform sampler2D grit:filter_linear_mipmap,repeat_enable;
varying flat float phase;
varying flat float type_id;
varying flat float seed;
varying float alpha;
varying vec3 world;
void vertex(){
	seed=COLOR.r;
	type_id=floor(COLOR.a*255.+.5);
	vec3 pivot=VERTEX;
	vec2 p=UV*2.-1.;
	float span=COLOR.b*2.;
	float height=COLOR.g*8.;
	float t=fract(clock*movement*(.694-.161*COLOR.g)+seed);
	phase=t;
	vec3 d=INV_VIEW_MATRIX[3].xyz-pivot;
	float reach=length(d);
	alpha=(1.-smoothstep(14.,25.,reach));
	if(type_id>2.5){
		alpha=1.;
	}else if(type_id<.5){
		VERTEX.xz+=vec2(p.x*1.24,p.y*.887)*span;
	}else if(type_id<1.5){
		float age=min(t/.696,1.);
		alpha*=movement*(1.-step(.696,t));
		pivot.y+=height*(1.-age*age);
		vec3 right=INV_VIEW_MATRIX[0].xyz;
		float speed=1.+age*6.;
		VERTEX=pivot+right*p.x*.018+vec3(.0,p.y*.023*speed,.0);
	}else{
		phase=clamp((t-.688)*3.206,.0,1.);
		alpha*=movement*step(.688,t);
		VERTEX.xz+=p*(.038+.405*phase);
	}
	world=VERTEX;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float l=length(p);
	float cut=.0;
	vec3 tint=vec3(.767,.863,.815);
	if(type_id>2.5){
		// Oblique reflections of the long overhead fixtures on the
		// two observation panes. The desks behind them have real depth.
		vec3 view=normalize(INV_VIEW_MATRIX[3].xyz-world);
		vec2 pattern=texture(grit,world.xy*vec2(.479,.226)).rg-.5;
		float glint=1.-smoothstep(.015,.056,abs(view.y-.114-.07*view.x+pattern.r*.007));
		float dust=smoothstep(.82,1.,max(abs(p.x),abs(p.y)));
		cut=.104+.334*glint+.256*pow(1.-abs(view.z),2.)+.109*dust+.112*pattern.g;
		tint=vec3(.445,.605,.519)+glint*vec3(.221,.261,.233);
	}else if(type_id<.5){
		vec3 grains=texture(grit,world.xz*.639).rgb-.5;
		float jitter=grains.r*.461+grains.g*.582+grains.b*.121;
		float radius=l+jitter;
		float edge=1.-smoothstep(.011,.069,abs(radius-.61));
		cut=(1.-smoothstep(.591,.722,radius))*.473;
		vec3 dir=normalize(INV_VIEW_MATRIX[3].xyz-world);
		float band=abs(abs(dir.z)-.55+jitter*.174);
		float gloss=.059+.192*pow(1.-max(dir.y,.0),3.)+.35*exp(-band*31.);
		tint=vec3(.103,.156,.137)+gloss*vec3(.74,.894,.862)+vec3(.279,.242,.203)*edge;
	}else if(type_id<1.5){
		cut=(1.-smoothstep(.15,1.,l))*.76;
	}else{
		cut=(1.-smoothstep(.0,.079,abs(l-.743)))*(1.-phase)*.751;
		cut+=(1.-smoothstep(.0,.09,abs(l-.399)))*(1.-phase)*.299;
	}
	ALBEDO=tint;ALPHA=alpha*cut;
}
"""

class Drips extends MeshInstance3D:
	var surface:=ShaderMaterial.new()
	var last:=-1.
	var old_motion:=-1.
	func _process(_dt:float)->void:
		var stage:=get_parent()
		var motion:=.0 if stage.get("reduced") else 1.
		var now:float=stage.get("_clock") if motion>.0 else .0
		if old_motion!=motion:
			surface.set_shader_parameter(&"movement",motion)
			old_motion=motion
		if now!=last:
			surface.set_shader_parameter(&"clock",now)
			last=now

static func leaks(location:Node3D)->void:
	var drips:=Drips.new()
	var sheet:=K.new()
	for j in SEEPS.size():
		var point:Vector4=SEEPS[j]
		var center:=Vector3(point.x,.032,point.z)
		for part in 3:
			var count:=1 if part==0 else 3
			for i in count:
				var seed_no:=fposmod(.131+j*.317+i*.221,1.)
				var pos:=center+Vector3(.051*sin(seed_no*TAU),.002*part,.073*cos(seed_no*TAU))
				var tone:=Color(seed_no,point.y*.125,point.w*.5,part/255.)
				sheet.quad(pos,pos,pos,pos,Y,tone)
	for s:float in [.0,PI]:
		sheet.push(BOOTH,s)
		for bay:float in [-1.5,-.5]:
			sheet.face(X*bay*PITCH+Y*2.16+Z*(LIP+.058),X*(PITCH-.051),Y*1.921,Color.WHITE,3)
		sheet.pop()
	var mat:=drips.surface
	var shader:=Shader.new()
	shader.code=WATER
	mat.shader=shader
	mat.set_shader_parameter("grit",load("res://world/weave.png"))
	drips.mesh=sheet.structure.mesh()
	drips.material_override=mat
	drips.name="Condensate"
	drips.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drips.custom_aabb=AABB(Vector3(-9.,-.18,-40.),Vector3(18.,7.42,47.))
	location.add_child(drips)
	drips._process(0.)

func _unions()->void:
	for q in SEEPS:
		var r:=.343 if q.y>6. else .203
		var high:=7.63 if q.y>6. else 5.32
		k.push(Vector3(q.x,high,q.z))
		_flange(Vector3.ZERO,r+.101,Z,6)
		k.layer=k.background
		var port:=Vector3(.0,q.y-high,.0)
		k.tube(-Y*r,port+Y*.09,.094,OX,7,F.ENAMEL,false)
		k.tube(port,port+Y*.167,.058,PEWTER,7,F.INOX)
		k.layer=k.fine
		k.tube(port+Y*.082,port+Y*.181,.111,TARNISH,6,F.INOX)
		k.tube(port-Y*.005,port+Y*.004,.047,SEAL,6,F.RUBBER)
		k.pop()
		k.layer=k.structure


func _bolts(p:Vector3,w:float,h:float,size:=.025)->void:
	var old:=k.layer
	k.layer=k.fine
	for sx:float in [-.5,.5]:
		for sy:float in [-.5,.5]:
			var v:=p+sx*X*w+sy*Y*h
			k.face(v,X*size*1.48,Y*size*1.48,SEAL)
			k.face(v+.002*Z,X*size,Y*size,INOX,F.INOX)
			k.face(v+.003*Z,X*size*.14,Y*size*.69,GROUT)
	k.layer=old

# Mechanical bulkhead lamps with intake slots, two eared clamps and a
# stainless protector cage. All use a single light field baked at export.
func _batten(center:Vector3,length:float,tint:String,r:float=1.)->void:
	var old:=k.layer
	k.layer=k.background
	k.push(center)
	k.box(-Z*.044,Vector3(length+.165,.23,.16),GROUT,F.ENAMEL)
	k.box(Z*.045,Vector3(length+.06,.159,.124),PLATE,F.INOX)
	k.box(Z*.108,Vector3(length,.111,.093),tint,F.LIT)
	k.halo(Z*.169,tint,r)
	for sx:float in [-.5,.5]:
		k.box(X*length*sx+Z*.121,Vector3(.064,.165,.087),PEWTER,F.INOX)
	k.layer=k.fine
	var bars:=ceili(length/.291)
	# The wire screen sits flush on the diffuser. Only its outer edge is
	# ever visible against the glass, even at a very oblique angle.
	for j in bars:
		k.face(X*((j+.5)/bars-.5)*length+Z*.166,X*.013,Y*.136,GROUT)
	for h in [-.076,.076]:k.box(Y*h+Z*.154,Vector3(length,.016,.044),STRINGER,F.INOX)
	k.pop()
	k.layer=old

# A dial is built as painted radial strokes on the same opaque sheet as
# its mounting collar. Number plates and red pointers remain legible up close.
func _gauge(pos:Vector3,r:float,rotation:float)->void:
	var old:=k.layer
	k.push(pos)
	k.layer=k.background
	k.tube(-Z*.045,Z*.006,r,SEAL,14,F.RUBBER,false)
	k.ring(Z*.006,r*.775,r*.997,INOX,14,F.INOX)
	k.tube(Z*.006,Z*.011,r*.784,CHALK,14,F.FAIR)
	var spoke:=Y.rotated(Z,rotation)
	k.face(Z*.019+spoke*r*.183,X.rotated(Z,rotation)*r*.072,spoke*r*.922,RED,F.ENAMEL)
	k.layer=k.fine
	for i in 23:
		var a:float=lerpf(-2.25,2.25,float(i)/22.)
		var q:=Y.rotated(Z,a)
		var tall:bool=i%5==1 or i in [0,22]
		k.face(q*r*(.624 if tall else .69)+Z*.015,X.rotated(Z,a)*r*(.056 if tall else .022),
			q*r*(.224 if tall else .095),WINE if i<5 else SHADE)
	k.ring(Z*.022,.0,r*.106,GRIT,10)
	k.text("0.72 MPa",-.298*Y*r+Z*.016,.127*r,GROUT,.68*r)
	k.pop()
	k.layer=old

func _valve(p:Vector3,r:float,c:String=RED)->void:
	var old:=k.layer
	k.push(p)
	k.layer=k.background
	k.tube(-Z*.248,Z*.037,r*.175,PEWTER,8,F.INOX,false)
	k.layer=old
	k.tube(-Z*.151,-Z*.064,r*.388,STRINGER,8,F.ENAMEL)
	k.layer=k.background
	k.ring(Z*.012,r*.834,r,c,18,F.ENAMEL)
	k.tube(-Z*.031,Z*.012,r,c,18,F.ENAMEL,false)
	k.tube(Z*.012,-Z*.031,r*.834,c,18,F.ENAMEL,false)
	# Back of the wheel is rendered correctly if the stem faces out.
	k.push(Vector3.ZERO,PI)
	k.ring(Z*.031,r*.834,r,c,18,F.ENAMEL)
	k.pop()
	for i in 3:
		var a:=i*PI/3.+.196
		k.orient(-Z*.008,Basis(Z,a))
		k.box(Vector3.ZERO,Vector3(1.74*r,.129*r,.11*r),c,F.ENAMEL)
		k.pop()
	k.tube(Z*.005,Z*.045,r*.163,INOX,6,F.INOX)
	k.pop()
	k.layer=old

# Axial closing rings, hex nuts and a pressure relief cover.
func _flange(pos:Vector3,r:float,axis:Vector3,bolts:int=10)->void:
	var old:=k.layer
	k.orient(pos,Basis.looking_at(-axis,Y if absf(axis.y)<.98 else Z))
	k.tube(-Z*.055,Z*.055,r,PLATE,16,F.INOX)
	k.layer=k.fine
	k.tube(-Z*.014,Z*.014,r*1.022,SEAL,16,F.RUBBER,false)
	k.layer=k.background
	k.ring(Z*.058,r*.777,r*.994,TARNISH,16,F.INOX)
	k.layer=k.fine
	for j in bolts:
		var pos2:=X.rotated(Z,TAU*j/bolts)*r*.887
		k.tube(pos2+Z*.055,pos2+Z*.093,minf(.038,r*.074),INOX,6,F.INOX)
	k.pop()
	k.layer=old

func _condensation_stem(p:Vector3,bottom:float)->void:
	# A glass flow indicator, isolated from the hottest surface.
	var old:=k.layer
	k.layer=k.background
	k.tube(p+Y*bottom,p+Y*(bottom+1.338),.071,PEWTER,8,F.INOX,false)
	k.face(p+Y*(bottom+.673)+Z*.072,X*.07,Y*1.092,SEAL,F.RUBBER)
	k.face(p+Y*(bottom+.552)+Z*.074,X*.046,Y*.827,"86b79a",F.FAIR)
	for h in [bottom,bottom+1.338]:
		k.tube(p+Y*h,p+Y*(h+.105),.098,PLATE,8,F.INOX)
		k.tube(p+Y*h-Z*.321,p+Y*h,.081,PEWTER,7,F.INOX,false)
	k.layer=k.fine
	for j in 16:
		k.face(p+Y*(bottom+.195+.067*j)+X*.051+Z*.075,X*(.055 if j%4==0 else .027),Y*.008,CHALK)
	k.layer=old

func _pressure_shell(w:float,d:float,h:float,older:bool)->void:
	var r:float=minf(w*.321,d*.29)
	var z:float=-.063*d
	var top:=h-.54
	var tint:=MOSS if older else JADE
	k.box(Y*.121,Vector3(w,.242,d),SOFFIT,F.CAST,.057)
	k.box(Y*.239,Vector3(w-.052,.079,d-.046),OX,F.ENAMEL)
	k.box(Y*.374,Vector3(w-.175,.285,d-.086),STRINGER,F.RIB,.053)
	k.box(Y*.536,Vector3(w-.081,.074,d-.104),PEWTER,F.INOX)
	k.push(Z*z)
	k.tube(Y*.579,Y*.879,r*1.046,OX,18,F.ENAMEL,true,r*.956)
	k.tube(Y*.873,Y*(top-.29),r,tint,20,F.ENAMEL,false)
	k.tube(Y*(top-.29),Y*(top+.028),r,INOX,20,F.INOX,true,r*.61)
	k.tube(Y*(top+.026),Y*(top+.246),r*.608,TARNISH,18,F.INOX,true,r*.36)
	k.tube(Y*(top+.228),Y*(h+.731),r*.32,OX,16,F.INOX)
	k.tube(Z*(r*.73)+Y*1.62,Z*(d*.52-z-.26)+Y*1.62,r*.414,tint,16,F.ENAMEL)
	# The bolted plate projects along the real incoming bullet segment.
	_flange(Z*(d*.51-z-.286)+Y*1.62,r*.506,Z,10)
	_valve(Z*(d*.5-z-.074)+Y*1.62,minf(.442,r*.43),RED)
	for side:float in [-1.,1.]:
		k.push(Vector3.ZERO,side*PI*.5)
		k.box(Vector3(0.,1.758,r-.029),Vector3(d*.57,2.29,.17),MOSS,F.ENAMEL,.071)
		k.face(Vector3(0.,1.658,r+.061),X*d*.482,Y*1.37,PLATE,F.GRILLE)
		k.box(Y*1.41+Z*(r+.1),Vector3(.646,.646,.166),OX,F.ENAMEL,.038)
		k.pop()
	k.push(Vector3.ZERO,PI)
	k.box(Y*1.72+Z*(r-.01),Vector3(w*.65,2.205,.181),OX,F.ENAMEL,.058)
	k.face(Y*1.94+Z*(r+.09),X*w*.53,Y*1.015,PLATE,F.RIB)
	k.pop()
	k.pop()

func _condenser(w:float,d:float,h:float,index:int)->void:
	var full:=h>6.
	var r:float=minf(w*.321,d*.29)
	var z:float=-.063*d
	k.push(Z*z)
	var code:="01" if index==1 else "02" if index==6 else "03" if index==11 else "04"
	var top:=h-.54
	for height in [.689,2.728,top-.41]:
		k.tube(Y*height,Y*(height+.151),r*1.06,OX,20,F.ENAMEL)
		k.layer=k.fine
		k.tube(Y*(height+.06),Y*(height+.101),r*1.073,INOX,20,F.INOX,false)
		k.layer=k.structure
	if full:
		# Unpainted cooling jacket between the two maintenance levels.
		k.tube(Y*3.625,Y*(top-1.039),r*1.01,PEWTER,20,F.INOX)
		k.tube(Y*4.372,Y*5.531,r*1.026,OX,20,F.ENAMEL)
		k.layer=k.fine
		for height in [3.754,4.206,5.764,6.287]:
			k.tube(Y*height,Y*(height+.075),r*1.043,PLATE,20,F.INOX,false)
		for j in 30:
			var n:=X.rotated(Y,TAU*j/30)
			k.tube(n*r*1.005+Y*3.686,n*r*1.005+Y*(top-1.124),.024,INOX,6,F.INOX,false)
		k.layer=k.structure
		for yaw:float in [.0,PI]:
			k.push(Vector3.ZERO,yaw)
			k.text("A" if index==11 else "B",Y*4.94+Z*(r*1.029),.76,CHALK,r*1.14)
			k.pop()
	# Slotted vent plates and side ports give a readable contour at eye level.
	for side:float in [-1.,1.]:
		k.push(Vector3.ZERO,side*PI*.5)
		_gauge(Y*1.452+Z*(r+.211),.229,.79*side)
		k.text("0.72 MPa",Y*2.604+Z*(r+.073),.112,CHALK,.53)
		k.pop()
	k.text(code,Y*2.376+Z*(r*1.015),.357,CHALK,r*.784)
	for side:float in [-1.,1.]:
		var x:=side*(w*.5-.228)
		var pipe:=Vector3(x,.0,d*.5-z-.268)
		var tube_r:=.15 if full else .114
		k.tube(pipe+Y*.556,pipe+Y*(h+.08),tube_r,OX if side>0 else TARNISH,12,F.INOX)
		for level in [.75,1.475,2.976,h-.538]:
			k.tube(pipe+Y*level,pipe+Y*(level+.121),tube_r+.048,INOX,10,F.INOX,false)
		var socket:=Vector3(x,2.796,r*.537)
		k.tube(pipe+Y*2.796,socket,tube_r,TARNISH,10,F.INOX,false)
		k.tube(socket,X*(r*.66*side)+Y*2.796+Z*socket.z,tube_r,TARNISH,10,F.INOX,false)
		k.layer=k.fine
		k.tube(socket-Z*.063,socket+Z*.036,tube_r+.051,PLATE,10,F.ENAMEL)
		k.tube(socket-X*side*.19,socket-X*side*.273,tube_r+.052,INOX,10,F.INOX)
		k.layer=k.structure
		if side>0.:
			_condensation_stem(Vector3(x-.266,.0,d*.5-z-.136),1.06)
		else:
			k.box(pipe+Y*2.13+X*.184,Vector3(.497,.72,.312),PEWTER,F.ENAMEL,.045)
			_gauge(pipe+Y*2.256+X*.184+Z*.183,.166,-.59)
			k.text("P4",pipe+Y*1.954+X*.185+Z*.163,.083,CHALK,.18)
	# The back carries a real service ladder and a feed line.
	k.push(Vector3.ZERO,PI)
	var rear:=d*.5+z
	k.tube(Vector3(.43,.594,rear-.225),Vector3(.43,h,rear-.225),.192,TARNISH,12,F.INOX)
	_valve(Vector3(.43,1.48,rear-.05),.193,CHALK)
	k.layer=k.background
	for x in [-.83,-.32]:
		k.box(Vector3(x,h*.5-.064,rear-.041),Vector3(.044,h-1.251,.067),PEWTER,F.INOX)
	var rungs:=int((h-1.2)/.31)
	for j in rungs:
		var y:=.631+j*.31
		k.face(Vector3(-.578,y,rear-.009),X*.516,Y*.036,PEWTER,F.INOX)
		k.face(Vector3(-.578,y+.017,rear-.04),X*.516,-Z*.062,PEWTER,F.INOX)
		if j%5==0:
			for x in [-.83,-.32]:
				k.box(Vector3(x,y,rear*.71),Vector3(.056,.057,rear*.54),PLATE)
	k.layer=k.structure
	k.pop();k.pop()

func _plant_shell(w:float,d:float,h:float,i:int)->void:
	k.box(Y*h*.5,Vector3(w,h,d),SOFFIT,F.CAST)
	var s:float=1. if i==3 else -1.
	k.push(X*s*(w*.5-.124),s*PI*.5)
	var span:=d-.38
	k.box(Y*2.32+Z*.091,Vector3(span,4.56,.063),SHADE,F.RIB)
	k.box(Y*.302+Z*.141,Vector3(span,.53,.067),INOX,F.ENAMEL)
	k.face(Y*.382+Z*.182,X*(span-.15),Y*.29,WINE,F.PAINT)
	k.box(Y*2.61+Z*.096,Vector3(span-.083,3.71,.091),PLATE,F.GRILLE)
	k.pop()

func _plant_wall(w:float,d:float,i:int)->void:
	var s:float=1. if i==3 else -1.
	k.push(X*s*(w*.5-.124),s*PI*.5)
	var span:=d-.38
	# Line shaft, diverter and the large fan windows.
	var n:=3 if d>7.5 else 2
	var spacing:=span/n
	for j in n:
		k.push(X*((j-(n-1)*.5)*spacing)+Y*2.027+Z*.194)
		var r:=minf(.844,spacing*.365)
		k.layer=k.background
		k.ring(Vector3.ZERO,.0,r,GROUT,18)
		k.ring(Z*.004,r*.847,r,PEWTER,18,F.INOX)
		k.ring(Z*.007,r*.807,r*.867,GRIT,18)
		for f in 7:
			var t:=TAU*f/7.
			var axis:=X.rotated(Z,t)
			k.face(Z*.01+axis*(r*.455),axis*(r*.653),Y.rotated(Z,t-.29)*(r*.219),INOX)
		k.tube(Z*.007,Z*.058,r*.23,PLATE,10,F.INOX)
		k.layer=k.fine
		for m in 3:k.ring(Z*.075,r*(.288+m*.178),r*(.311+m*.178),STRINGER,20)
		for m in 3:
			var angle:=TAU*m/3.
			k.face(Z*.081,X.rotated(Z,angle)*r*1.7,Y.rotated(Z,angle)*.024,STRINGER)
		k.layer=k.structure
		k.box(Y*1.061,Vector3(spacing*.61,.096,.073),OX,F.ENAMEL)
		k.text("0"+str(1+j),-Y*1.021,.144,CHALK,.38)
		k.pop()
	k.tube(Vector3(-span*.47,3.717,.123),Vector3(span*.47,3.717,.123),.102,OX,10,F.ENAMEL)
	k.pop()

func _bulkhead(w:float,d:float,index:int)->void:
	k.box(Y*.324,Vector3(w+.054,.631,d+.057),SOFFIT,F.ENAMEL)
	k.box(Y*3.776,Vector3(w+.071,.33,d+.08),PLATE,F.ENAMEL)
	for yaw:float in [.0,PI]:
		k.push(Z*d*.5*(1. if yaw==.0 else -1.),yaw)
		k.face(Y*1.215+Z*.009,X*w,Y*1.147,OX,F.TILE)
		k.face(Y*1.851+Z*.009,X*w,Y*.073,WINE,F.PAINT)
		k.face(Y*3.062+Z*.012,X*(w-.111),Y*1.038,PEWTER,F.GRILLE)
		k.box(Y*2.61+Z*.053,Vector3(w-.104,.161,.094),GROUT)
		var title:="01" if index in [4,5] else "02" if index in [9,10] else "K-07"
		if index==4 and yaw==.0:_relief_lines(w)
		if index in [5,10,17]:
			k.text(title,Y*1.317+Z*.023,.439,CHALK,minf(w*.596,1.73))
		else:
			k.face(Y*1.246+Z*.024,X*2.688,Y*.531,SHADE,F.ENAMEL)
			k.text("海水泵" if index==4 else "冷却循环" if index==9 else "应急电源",Y*1.247+Z*.029,.226,CHALK,1.609)
			for sx:float in [-1.,1.]:
				k.face(X*sx*1.185+Y*1.253+Z*.029,X*.087,Y*.359,"bc9e72",F.PAINT)
		if yaw==.0 and index in [4,9,16]:
			_service_station(w,index)
		if yaw==PI and index==4:
			# A shift docket on the sheltered side of the first lock.
			k.layer=k.background
			Service.clipboard(k,Vector3(-2.452,1.508,.032),"19:42")
			k.layer=k.structure
		for s:float in [-.5,.5]:
			var x:float=(w-.138)*s
			k.box(X*x+Y*1.89+Z*.063,Vector3(.142,3.706,.171),STRINGER,F.ENAMEL)
			k.face(X*x+Y*1.891+Z*.152,X*.119,Y*.73,CHALK,F.CAUTION)
		for j in int(w/1.345):
			var x:=-(w-1.37)*.5+j*1.345
			k.box(X*x+Y*3.102+Z*.026,Vector3(.048,1.05,.045),STRINGER)
		_batten(Y*2.519-Z*.018,minf(1.303,w*.514),COOL,.738)
		k.pop()
	for s:float in [-1.,1.]:
		k.push(X*w*.5*s,s*PI*.5)
		k.face(Y*1.58+Z*.002,X*(d-.078),Y*1.77,OX,F.TILE)
		k.face(Y*1.97+Z*.004,X*(d-.074),Y*.059,CHALK,F.PAINT)
		k.box(Y*.89+Z*.046,Vector3(d+.01,1.49,.077),PLATE,F.ENAMEL)
		k.pop()

# Enclosed lockout boxes, pressure controls and a hose stowed in the
# recess of the return gallery. The top of the player-facing cover stays
# clean for leaning. This trim sits within 16 cm of the collision wall.
func _service_station(width:float,index:int)->void:
	var old:=k.layer
	k.layer=k.background
	var x:float=width*.5-.969
	var sign_x:float=1. if index==4 else -1.
	k.push(Vector3(sign_x*x,1.394,.034))
	var painted:=WINE if index==4 else PLATE
	k.box(Vector3.ZERO,Vector3(1.016,1.258,.077),painted,F.ENAMEL)
	k.face(Z*.042,X*.929,Y*1.172,STRINGER,F.ENAMEL)
	k.face(Y*.424+Z*.044,X*.918,Y*.306,painted,F.ENAMEL)
	k.text("B07-32" if index==4 else "PWR" if index==9 else "24 V",Y*.422+Z*.051,.126,CHALK,.664)
	k.face(-Y*.134+Z*.046,X*.798,Y*.731,GRIT,F.RIB)
	_bolts(Z*.052,.934,1.187)
	if index==16:
		# Hose reel in a stamped metal surround.
		var center:=-Y*.136+Z*.072
		k.ring(center,.094,.348,SEAL,20,F.RUBBER)
		for j in 3:
			var r:=.325-j*.066
			k.ring(center+Z*.016,r-.044,r,RED,18,F.ENAMEL)
		k.tube(center,center+Z*.046,.094,INOX,8,F.INOX)
		k.layer=k.fine
		k.tube(Vector3(.312,-.551,.078),Vector3(.382,-.111,.078),.029,WINE,7,F.RUBBER)
		k.tube(Vector3(.382,-.117,.078),Vector3(.394,.128,.078),.039,TARNISH,7,F.INOX)
		k.tube(Vector3(.394,.128,.078),Vector3(.394,.191,.078),.044,CHALK,6,F.INOX)
		k.layer=k.background
	else:
		k.push(-Y*.117+Z*.05)
		for dx in [-.222,.222]:
			_gauge(X*dx+Y*.101+Z*.019,.146,-dx*2.976)
			k.face(X*dx-Y*.139+Z*.015,X*.256,Y*.082,OX,F.ENAMEL)
			k.face(X*dx-Y*.142+Z*.019,X*.171,Y*.036,GREEN if dx<.0 else RED,F.LIT)
			k.box(X*dx-Y*.259+Z*.033,Vector3(.197,.049,.047),PLATE,F.INOX)
		k.pop()
	# The cables leave the recess below a junction collar.
	for j in 2:
		var dx:float=.138+j*.162
		k.tube(Vector3(dx,-1.361,.041),Vector3(dx,-.625,.041),.032,TARNISH if j else PEWTER,7,F.INOX,false)
		k.box(Vector3(dx,-.79,.042),Vector3(.111,.047,.081),STRINGER)
	k.pop()
	if index==9:
		k.push(Vector3(x,1.417,.037))
		k.box(Vector3.ZERO,Vector3(1.147,1.157,.078),SOFFIT,F.ENAMEL)
		k.face(Z*.046,X*1.039,Y*1.053,GRIT,F.RUBBER)
		k.orient(Z*.047,Basis.from_scale(Vector3(.745,.93,.41)))
		_monitor(Vector3.ZERO,1.27)
		k.pop()
		k.pop()
	elif index==16:
		# A lockout docket hangs on the local return.
		k.push(Vector3(x-.266,1.487,.032))
		k.box(Vector3.ZERO,Vector3(1.241,.879,.073),STRINGER,F.INOX)
		k.face(Z*.038,X*1.186,Y*.809,PLATE,F.GRILLE)
		Service.clipboard(k,Vector3(-.244,.031,.067),"K-07")
		for y in [-.138,.084,.221]:
			k.face(Vector3(.316,y,.064),X*.388,Y*.057,CHALK,F.PAINT)
		k.pop()
	k.layer=old

# Wall panels are cast in situ. The inset doors and the aisle coding stay at
# the elevation of the unit's eyes for cover work and close manual aiming.
func _shell()->void:
	var width:=2.*(WIDTH+1.52)
	const WALL:=11.86
	const NEAR:=9.58
	const FAR:=-42.025
	for side:float in [-1.,1.]:
		k.push(X*side*WALL+Z*(NEAR+FAR)*.5,-side*PI*.5)
		var total:=NEAR-FAR
		if side<.0:
			_wet_well(total)
		else:
			k.box(Vector3(.0,HIGH*.5,-.315),Vector3(total,HIGH,.63),CONCRETE,F.CAST)
			k.face(Y*1.749+Z*.018,X*total,Y*3.49,OX,F.TILE)
		var bands:=[Vector2(-total*.5,total*.5)] if side>.0 else [Vector2(-total*.5,-.587),Vector2(13.043,total*.5)]
		for run:Vector2 in bands:
			var at:=X*(run.x+run.y)*.5
			k.face(at+Y*1.979+Z*.025,X*(run.y-run.x),Y*.101,CHALK,F.PAINT)
			k.face(at+Y*1.735+Z*.026,X*(run.y-run.x),Y*.309,MOSS,F.PAINT)
		k.box(Y*.412+Z*.124,Vector3(total,.805,.256),PLATE,F.CAST)
		k.box(Y*.841+Z*.143,Vector3(total,.109,.313),TARNISH,F.INOX)
		k.box(Y*3.644+Z*.132,Vector3(total,.38,.266),SOFFIT,F.CAST)
		k.box(Y*4.192+Z*.099,Vector3(total,.598,.277),PLATE,F.GRILLE)
		for j in 4:
			var high:=3.87+j*.174
			k.tube(-X*total*.5+Y*high+Z*.396,X*total*.5+Y*high+Z*.396,.063,TARNISH if j==0 else PEWTER,8,F.INOX,false)
		for v:float in [4.7,-4.8,-14.98,-19.22,-24.16,-29.6,-38.01]:
			var dx:float=(v-(NEAR+FAR)*.5)*side
			k.push(X*dx)
			var top:float=HIGH if v< -15. and v> -30. else LOW
			k.box(Y*top*.5+Z*.216,Vector3(.614,top,.486),CERAMIC,F.CAST)
			k.box(Y*1.097+Z*.493,Vector3(.62,2.19,.081),STRINGER,F.ENAMEL)
			k.face(Y*1.749+Z*.538,X*.589,Y*.562,OX,F.PAINT)
			for x in [-.191,.191]:
				k.layer=k.background
				k.tube(X*x+Y*.105+Z*.626,X*x+Y*4.73+Z*.626,.059 if x>.0 else .079,PEWTER if x>.0 else TARNISH,6,F.INOX,false)
				k.layer=k.structure
			for h in [.797,1.99,3.736,4.51]:
				k.box(Y*h+Z*.618,Vector3(.62,.079,.181),PLATE,F.ENAMEL)
			if v in [4.7,-14.98,-29.6,-38.01]:
				_batten(Y*2.755+Z*.563,.49,WARM,.665)
			k.pop()
		# Recessed supplies remain beyond the side door safety envelope.
		k.layer=k.fine
		var station:float=-31.776 if side<.0 else -16.702
		k.push(X*((station-(NEAR+FAR)*.5)*side))
		Service.extinguish(k,Vector3(.0,.0,.511))
		k.face(Y*1.751+Z*.132,X*.625,Y*.562,WINE,F.ENAMEL)
		k.face(Y*1.705+Z*.14,X*.211,Y*.291,CHALK,F.PAINT)
		k.face(Y*1.909+Z*.145,X*.187,Y*.035,CHALK,F.PAINT)
		k.pop()
		k.layer=k.structure
		# A blind service walkway partially walls off the upper watch room.
		k.push(X*((-22.45-(NEAR+FAR)*.5)*side))
		k.box(Y*5.35+Z*.591,Vector3(14.74,.356,1.4),STRINGER,F.ENAMEL)
		k.box(Y*5.15+Z*1.183,Vector3(14.746,.393,.116),OX,F.ENAMEL)
		k.box(Y*5.623+Z*1.264,Vector3(14.73,.187,.082),TARNISH)
		for i in 12:
			k.box(X*((i-5.5)*1.31)+Y*6.006+Z*1.253,Vector3(.058,.962,.059),PEWTER,F.INOX)
		for h in [5.98,6.484]:
			k.tube(-X*7.3+Y*h+Z*1.253,X*7.3+Y*h+Z*1.253,.037,INOX,7,F.INOX)
		if side>.0:_window(Y*6.79+Z*.15,13.637,1.855,10,false)
		k.pop()
		k.pop()
	if k.arrival!=8:k.box(Vector3(0.,HIGH*.5,NEAR+.31),Vector3(width,HIGH,.62),CONCRETE,F.CAST)
	k.box(Vector3(0.,HIGH*.5,FAR-.31),Vector3(width,HIGH,.62),SOFFIT,F.CAST)
	k.push(Z*FAR)
	k.box(Y*3.656+Z*.043,Vector3(width,.476,.26),STRINGER,F.ENAMEL)
	k.box(Y*.381+Z*.071,Vector3(width,.735,.15),PEWTER,F.CAST)
	k.face(Y*1.89+Z*.011,X*width,Y*2.68,OX,F.TILE)
	k.face(Y*2.729+Z*.016,X*width,Y*.172,CHALK,F.PAINT)
	for x in [-9.762,-5.041,-1.56,7.581,10.777]:
		k.box(X*x+Y*2.44+Z*.162,Vector3(.507,4.91,.402),PLATE,F.CAST)
		k.face(X*x+Y*2.11+Z*.377,X*.232,Y*1.03,BONE,F.CAUTION)
	for m in 3:
		var y:float=4.105+.207*m
		k.tube(Vector3(-WALL,y,.306),Vector3(WALL,y,.306),.083,[OX,INOX,TARNISH][m],9,F.INOX)
	for i in 3:
		var x:float=[-7.43,-3.42,9.271][i]
		_breaker_face(Vector3(x,1.825,.224),1.85,2.983,3+i)
	# On the west return, a local cabinet number points towards the
	# existing power terminal without adding any screen-space waypoint.
	k.layer=k.background
	k.push(Vector3(-7.312,3.592,.255))
	k.box(Vector3.ZERO,Vector3(2.284,.516,.095),GROUT,F.ENAMEL)
	k.face(Z*.053,X*2.211,Y*.461,OX,F.ENAMEL)
	k.text("内环走廊",-X*.331+Z*.058,.217,CHALK,1.197)
	k.face(Vector3(.641,.0,.062),X*.563,Y*.061,CHALK,F.PAINT)
	for sign_y:float in [-1.,1.]:
		k.face(Vector3(.822,.076*sign_y,.063),X*.192-Y*.155*sign_y,Y*.079,CHALK,F.PAINT)
	k.pop()
	k.layer=k.structure
	_batten(Vector3(GATE,4.489,.383),2.16,COOL,1.51)
	k.pop()
	k.push(Z*NEAR,PI)
	if k.arrival==8:k.entry_wall(width,HIGH,CONCRETE)
	else:
		k.box(Y*.413+Z*.103,Vector3(width,.83,.195),SOFFIT,F.CAST)
		k.box(Y*2.267+Z*.109,Vector3(5.939,4.534,.217),OX,F.ENAMEL)
		k.box(Y*1.883+Z*.225,Vector3(4.312,3.766,.121),SHADE,F.RUBBER)
		k.face(Y*1.837+Z*.289,X*3.95,Y*3.674,CERAMIC,F.ROLLER)
		k.text("B2",Y*1.94+Z*.299,.873,OX,1.66)
	_batten(Y*4.1+Z*.328,1.75,WARM,1.14)
	k.pop()

	# Stepped lid. The vaulted central room opens above a lower pair of
	# wet locks. A dark side return behind the header closes all oblique views.
	for span:Array in [[9.8,-15.27,LOW],[-15.27,-29.68,HIGH],[-29.68,-42.3,LOW]]:
		var front:float=span[0];var rear:float=span[1];var cap:float=span[2]
		k.box(Vector3(.0,cap+.163,(front+rear)*.5),Vector3(width,.326,front-rear),SOFFIT,F.CAST)
	for v:float in [-15.27,-29.68]:
		k.box(Z*v+Y*(HIGH+LOW)*.5,Vector3(width,HIGH-LOW,.75),CONCRETE,F.CAST)
		var sign_z:=1. if v< -20. else -1.
		k.push(Z*(v+sign_z*.431),.0 if sign_z>0 else PI)
		_window(Y*(HIGH+LOW)*.5,21.017,1.69,14,true)
		k.pop()
	# A three-part lintel spans each lock. Chamfered concrete haunches
	# frame two different doors seen from approach and retreat.
	for j in 3:
		var depth:float=[-5.13,-15.27,-29.68][j]
		k.push(Z*depth)
		k.box(Y*5.441,Vector3(width,1.172,1.55),PLATE,F.CAST)
		for p:Vector2 in [[Vector2(-5.47,4.83),Vector2(6.23,4.35)],
				[Vector2(-9.13,3.34),Vector2(-.638,4.59)],
				[Vector2(-8.325,4.95),Vector2(6.095,3.61)]][j]:
			k.push(X*p.x)
			k.box(Y*4.906+Z*.016,Vector3(p.y,.171,1.627),MOSS,F.ENAMEL)
			for sign_x:float in [-1.,1.]:
				k.beam(Vector3(sign_x*p.y*.498,4.801,.0),Vector3(sign_x*(p.y*.5-.834),5.232,.0),1.135,.16,PEWTER,F.ENAMEL)
			_batten(Y*5.193+Z*.77,p.y*.44,WARM,.958)
			k.push(Y*5.193-Z*.77,PI)
			_batten(Vector3.ZERO,p.y*.396,COOL,.788)
			k.pop()
			k.pop()
		k.pop()
	# The fan wall is a landmark on the player's first approach.
	_fan(Vector3(.45,3.824,-4.532),.974,true)
	_fan(Vector3(6.379,3.782,-14.482),.794,false)
	_fan(Vector3(-3.184,3.782,-28.942),.816,false)

func _fan(p:Vector3,r:float,brass:bool)->void:
	k.push(p)
	k.tube(-Z*.33,Vector3.ZERO,r*1.126,STRINGER,24,F.ENAMEL,false)
	k.ring(-Z*.065,.0,r*.96,GRIT,26,F.RUBBER)
	k.ring(Vector3.ZERO,r*.92,r*1.131,PEWTER,26,F.INOX)
	k.ring(Z*.006,r*.951,r*.993,TARNISH if brass else OX,26,F.ENAMEL)
	for i in 9:
		var a:=TAU*i/9
		k.vane(-Z*.024,X.rotated(Z,a)*r*.478,X.rotated(Z,a+.138)*r*.728,Y.rotated(Z,a+.138)*r*.162,INOX)
	k.tube(-Z*.039,Z*.044,r*.219,PEWTER,12,F.INOX)
	k.tube(Z*.044,Z*.058,r*.194,OX,12,F.ENAMEL,true,r*.127)
	for i in 4:
		var a:float=i*PI/4.
		k.face(Z*.036,X.rotated(Z,a)*r*1.975,Y.rotated(Z,a)*.031,PLATE)
	k.layer=k.fine
	for j in 6:k.ring(Z*.054,r*(.23+j*.123),r*(.247+j*.123),STRINGER,24)
	for i in 14:
		var p2:=X.rotated(Z,TAU*i/14)*r*1.061
		k.tube(p2,p2+Z*.042,.032,PLATE,6)
	k.layer=k.structure
	k.pop()

func _window(at:Vector3,w:float,h:float,n:int,upper:bool,open_bays:=false)->void:
	k.push(at)
	var pitch:=w/n
	if open_bays:
		k.box(-X*pitch*2.5,Vector3(pitch,h,.112),GROUT)
		k.box(X*pitch*1.5,Vector3(3.*pitch,h,.112),GROUT)
		k.box(-X*pitch-Z*.521,Vector3(2.*pitch,h,.092),GROUT)
	else:k.box(Vector3.ZERO,Vector3(w,h,.112),GROUT)
	for m in n:
		var p:=X*pitch*(float(m)-(n-1)*.5)
		var layer_z:=-.469 if open_bays and m in [1,2] else .058
		k.face(p+Z*layer_z,X*(pitch-.073),Y*(h-.186),GLASS if m%4 else "586759",F.GLASS)
		if layer_z<.0:
			# Reverse-wound collision glass is culled from the outside.
			# The single transparent batch supplies the actual reflection.
			k.face(p+Z*.058,-X*(pitch-.051),Y*1.921,GLASS,F.GLASS)
		k.face(p+Y*h*.157+Z*.061,X*(pitch-.064),Y*.043,GROUT)
		k.box(p-X*pitch*.5+Z*.072,Vector3(.06,h,.039),PLATE,F.ENAMEL)
		if m%4==0 or upper and m%5==1:
			k.face(p+Y*h*.33+Z*.061,X*pitch*.76,Y*.103,"97ad9f",F.LIT)
			k.face(p+Y*h*.298+Z*.066,X*pitch*.645,Y*.022,PLATE)
		k.layer=k.fine
		for j in 5:
			var y:=h*(.218+.047*j)
			k.face(p+Y*y+Z*.081,X*(pitch-.101),Y*.022,PEWTER,F.INOX)
		k.layer=k.structure
	for sy:float in [-.5,.5]:
		k.box(Y*h*sy+Z*.108,Vector3(w+.136,.099,.209),PEWTER,F.INOX)
	k.pop()

# Flat ceiling runs remain overhead across the full cone swept by the
# shoulder camera. Return pipes are traced back into the vertical headers.
func _headers()->void:
	for bank:Array in [[-6.35,9.62,-14.9,5.323],[4.32,9.62,-15.24,5.326],
			[.0,-15.64,-29.69,7.63],[-6.55,-15.62,-29.69,7.631],
			[6.73,-15.62,-29.69,7.61],[-4.01,-30.09,-41.98,5.319],[6.46,-30.09,-41.98,5.31]]:
		var x:float=bank[0];var a:float=bank[1];var b:float=bank[2];var y:float=bank[3]
		var big:=y>7.
		var span:=a-b
		var r:=.343 if big else .203
		k.push(Vector3(x,y,(a+b)*.5))
		for j in 3:
			var dx:float=(j-1)*(r*2.+.118)
			var tint:String=[TARNISH,OX,PEWTER][j]
			var radius:=r*(.577 if j==0 else 1. if j==1 else .756)
			k.tube(Vector3(dx,.0,-span*.5),Vector3(dx,.0,span*.5),radius,tint,10,F.INOX,false)
			k.layer=k.fine
			for n in range(1,int(span/3.)):
				var v:float=span*.5-n*3.
				k.tube(Vector3(dx,.0,v-.052),Vector3(dx,.0,v+.052),radius+.052,PLATE,10,F.ENAMEL,false)
			k.layer=k.structure
		var wide:=r*6.486+.291
		for n in int(span/3.):
			var v:float=span*.5-n*3.-1.795
			k.box(Z*v-Y*(r+.096),Vector3(wide,.125,.162),SOFFIT,F.INOX)
			for sign_x:float in [-.5,.5]:
				k.box(X*wide*sign_x+Z*v+Y*.184,Vector3(.064,1.34,.084),STRINGER)
		k.pop()
	for z:float in [5.17,.8,-3.19,-7.19,-11.64,-17.17,-21.73,-26.32,-31.71,-35.53,-39.93]:
		var top:=HIGH if z< -15.27 and z> -29.68 else LOW
		k.box(Y*(top-.26)+Z*z,Vector3(23.411,.488,.376),SOFFIT,F.CAST)
		k.box(Y*(top-.526)+Z*z,Vector3(23.426,.104,.518),PEWTER,F.ENAMEL)
		for x:float in [-8.62,-2.54,2.47,8.39]:
			if absf(z+21.73)<.01 and x> -4. and x<.0:continue
			var low:=top-1.037-(1.57 if top>LOW else 0.)
			var tint:=COOL if (int(x*1.7)+int(z))%3!=0 else WARM
			for sign_x:float in [-1.,1.]:
				k.tube(Vector3(x+.777*sign_x,top-.54,z),Vector3(x+.777*sign_x,low,z),.016,PEWTER,5,F.INOX,false)
			k.orient(Vector3(x,low,z),Basis(X,PI*.5))
			_batten(Vector3.ZERO,1.792,tint,1.298)
			k.pop()
# Folded breaker fronts, with a real mechanical handle and hard-wired
# phases. Work is broken off at the one panel with its lock disengaged.
func _breaker_face(p:Vector3,w:float,h:float,index:int)->void:
	k.push(p)
	var recessed:=h>1.21
	var panel_color:=CERAMIC if index%3 else PEWTER
	var badge:=["P4","R2","PWR","10 kV","K-07"][index%5] as String
	k.box(-Z*.084,Vector3(w,h,.172),STRINGER,F.ENAMEL)
	k.box(-Z*.007,Vector3(w-.076,h-.067,.104),panel_color,F.ENAMEL,.024)
	_bolts(Z*.052,w-.149,h-.162,.029)
	k.face(Y*h*.277+Z*.05,X*(w-.177),Y*.27*h,GROUT,F.ENAMEL)
	k.face(Y*h*.277+Z*.052,X*(w-.197),Y*.243*h,SEAL,F.GRILLE)
	var off:=.047
	k.face(Y*off+Z*.055,X*(w-.184),Y*(.387 if recessed else .281),OX,F.ENAMEL)
	k.text(badge,Vector3(-w*.221,off+.026,.061),.092,CHALK,w*.273)
	for j in 3:
		var v:=Vector3(w*(.093+.095*j),off,.071)
		k.tube(v-Z*.014,v+Z*.017,.038,PLATE,7,F.INOX)
		var hue:=[GREEN,WARM,RED][j] as String
		var active:bool=(j==index%3)
		k.face(v+Z*.029,X*.054,Y*.054,hue if active else GROUT,F.LIT if active else F.GLASS)
	var dx:=w*.328
	if recessed:
		_gauge(Y*h*.272+Z*.087,.192,.263 if index%2 else -.665)
		k.face(-Y*h*.242+Z*.054,X*w*.738,Y*h*.219,PLATE,F.GRILLE)
		k.face(-Y*h*.393+Z*.054,X*w*.469,Y*.085,SEAL)
		k.text("XM 1326",-Y*h*.393+Z*.062,.061,CHALK,w*.421)
	else:
		k.face(-Y*.211+Z*.058,X*(w-.217),Y*.107,PLATE,F.GRILLE)
	var old:=k.layer
	k.layer=k.fine
	# Hasp with two supports, milled grip and a red service tag.
	if recessed:
		for d in [-.148,.148]:
			k.box(Vector3(dx,d-.314,.077),Vector3(.106,.05,.122),PLATE,F.INOX,.011)
		k.tube(Vector3(dx,-.476,.147),Vector3(dx,-.153,.147),.027,INOX,9,F.INOX)
		if index%2:
			k.tube(Vector3(dx,-.415,.147),Vector3(dx,-.422,.084),.012,TARNISH,6,F.INOX)
			k.layer=k.background
			k.orient(Vector3(dx,-.553,.158),Basis(Z,-.116))
			k.face(Vector3.ZERO,X*.147,Y*.24,RED,F.ENAMEL)
			k.face(Y*.036+Z*.001,X*.113,Y*.076,CHALK)
			k.text("K",Y*.037+Z*.004,.064,SEAL,.073)
			k.pop()
			k.layer=k.fine
	else:
		for x in [-.159,.159]:
			k.box(Vector3(x,-.177,.076),Vector3(.05,.095,.119),GROUT,F.INOX)
		k.tube(Vector3(-.163,-.171,.132),Vector3(.163,-.171,.132),.024,INOX,8,F.INOX)
	for y in [-.296,.296]:
		k.box(Vector3(-.5*w+.022,y*h,.068),Vector3(.043,.147,.053),PLATE,F.INOX)
	k.layer=old
	k.pop()

func _breaker_shell(w:float,d:float,h:float)->void:
	k.box(Y*h*.5,Vector3(w-.123,h-.081,d-.254),SOFFIT,F.ENAMEL,.042)
	k.box(Y*.104,Vector3(w,.203,d),GROUT,F.RUBBER,.041)
	k.box(Y*(h-.044),Vector3(w,.083,d),INOX,F.INOX,.021)
	k.box(Y*(h-.127),Vector3(w-.059,.122,d-.109),OX,F.ENAMEL)

func _switch_box(w:float,d:float,h:float,index:int)->void:
	var raised:=h>2.
	var n:=3
	var pitch:=(w-.101)/n
	var height:=h-.389
	for j in n:
		var x:=pitch*(j-1)
		_breaker_face(Vector3(x,(h+.02)*.5,d*.5-.075),pitch-.022,height,index+j)
	for sign_x:float in [-1.,1.]:
		k.push(X*sign_x*w*.5,sign_x*PI*.5)
		k.box(Y*h*.515-Z*.049,Vector3(d-.191,h-.318,.089),MOSS,F.ENAMEL,.025)
		k.face(Y*h*.51,X*(d-.407),Y*(h-.586),GROUT,F.GRILLE)
		k.face(Y*h*.59+Z*.004,X*(d-.468),Y*.102,OX,F.ENAMEL)
		k.text("PWR",Y*h*.59+Z*.007,.085,BONE,.306)
		k.pop()
	k.push(-Z*d*.5,PI)
	k.face(Y*h*.5-Z*.096,X*(w-.16),Y*(h-.334),PLATE,F.RIB)
	k.tube(Vector3(-w*.45,.221,.0),Vector3(w*.45,.221,.0),.073,STRINGER,8,F.RUBBER)
	for m in n:
		var dx:float=(m-1)*pitch
		k.face(Vector3(dx,h*.503,-.083),X*pitch*.727,Y*.171,CERAMIC,F.ENAMEL)
		k.text("10 kV",Vector3(dx,h*.502,-.074),.112,SHADE,pitch*.558)
		k.box(Vector3(dx+pitch*.42,h*.537,-.039),Vector3(.102,h-.43,.094),PLATE,F.INOX)
	k.pop()
	if raised:
		for i in 5:
			var x:=pitch*(.157*i-.32)
			var z:=.096+.107*i
			k.tube(Vector3(x,h,z),Vector3(x,LOW,z),.069,OX if i%2==0 else TARNISH,10,F.INOX)
			for y in [h+.166,3.98,4.68]:k.tube(Vector3(x,y,z),Vector3(x,y+.087,z),.088,PLATE,8,F.INOX)
	else:
		k.orient(Vector3(.0,h+.004,.0),Basis(X,-PI*.5))
		k.face(Vector3.ZERO,X*w*.832,Y*d*.751,OX,F.ENAMEL)
		for j in n:
			var v:=X*pitch*(j-1)
			k.face(v+Z*.004,X*pitch*.353,Y*d*.313,PLATE,F.RIB)
			_bolts(v+Z*.007,pitch*.437,d*.42)
		k.pop()
		if index==19:
			k.layer=k.background
			Service.files(k,Vector3(-.69,h+.018,-.08),-.182)
			k.push(Vector3(-.218,h+.018,.061),-.717)
			k.box(Vector3.ZERO,Vector3(.22,.028,.042),INOX,F.INOX)
			k.box(X*.034+Y*.016,Vector3(.111,.004,.015),STRINGER)
			k.orient(X*.147,Basis(X,-PI*.5))
			k.ring(Vector3.ZERO,.022,.039,PEWTER,8,F.INOX)
			k.pop()
			for dz in [-.034,.034]:
				k.box(-X*.128+Z*dz,Vector3(.091,.028,.027),PEWTER,F.INOX)
			k.pop()
			k.layer=k.structure

func _dispatch_shell(w:float,d:float,h:float)->void:
	# The double-sided desk has its own cavity behind two glazed bays.
	# The opaque pressure core still stops both sightlines and rounds.
	k.box(Y*h*.446,Vector3(w-.436,h*.889,d-2.13),SEAL,F.RIB)
	k.box(Y*.548,Vector3(w-.107,1.09,d-.089),CONCRETE,F.CAST,.043)
	k.box(Y*.17,Vector3(w,.32,d),STRINGER,F.CAST)
	k.box(Y*3.536,Vector3(w-.112,.614,d-.098),MOSS,F.ENAMEL)
	k.box(Y*3.864,Vector3(w,.132,d),PLATE,F.INOX)
	k.box(Y*4.283,Vector3(w-.273,.812,d-.296),PEWTER,F.GRILLE)
	k.box(Y*4.723,Vector3(w,.178,d),SOFFIT,F.ENAMEL,.053)
	for face in 4:
		var width:=w if face%2==0 else d
		var depth:=d if face%2==0 else w
		k.push(Vector3.ZERO,PI*.5*face)
		k.push(Z*(depth*.5-.169))
		_window(Y*2.16,width-.389,2.02,6 if face%2==0 else 4,false,face%2==0)
		k.pop()
		k.pop()

func _dispatch(w:float,d:float)->void:
	for side:float in [-1.,1.]:
		for ss:float in [-1.,1.]:
			k.box(Vector3((w-.264)*.5*ss,2.446,(d-.264)*.5*side),Vector3(.241,4.694,.238),PLATE,F.INOX)
			k.box(Vector3((w-.302)*.5*ss,1.2,(d-.302)*.5*side),Vector3(.326,2.22,.312),OX,F.ENAMEL)
	for face in 4:
		var width:=w if face%2==0 else d
		var depth:=d if face%2==0 else w
		k.push(Vector3.ZERO,PI*.5*face)
		k.push(Z*(depth*.5-.169))
		k.box(Y*1.131+Z*.102,Vector3(width-.319,.087,.264),PEWTER,F.INOX)
		k.face(Y*3.546+Z*.122,X*(width-.372),Y*.412,OX,F.ENAMEL)
		k.text("B2" if face%2==0 else "04",X*(width*.5-.662)+Y*3.53+Z*.131,.261,CHALK,.613)
		k.text("10 kV" if face==0 else "P4" if face==2 else "PWR",X*(-width*.5+.783)+Y*3.518+Z*.13,.227,CHALK,1.)
		for j in int(width*1.223):
			k.box(X*(width-.336)*((j+.5)/int(width*1.223)-.5)+Y*4.283+Z*.044,
				Vector3(.087,.811,.106),STRINGER,F.INOX)
		if face%2==0:
			_desk(face==0)
			_batten(Y*3.803+Z*.131,2.135,COOL if face==0 else WARM,1.215)
			# Two-tone cable channels and a disconnected relay.
			for j in 3:
				var x:float=-width*.5+.89+.16*j
				k.tube(X*x+Y*.185+Z*.116,X*x+Y*4.622+Z*.116,.047,PEWTER if j else TARNISH,8,F.INOX)
				for y in [.616,2.41,3.404]:k.box(X*x+Y*y+Z*.157,Vector3(.14,.053,.048),PLATE)
			_monitor(Vector3(1.137,1.601,.108),1.27)
			k.box(Vector3(1.137,1.091,.152),Vector3(1.447,.116,.311),CERAMIC,F.INOX)
			k.text("0.72 MPa",Vector3(.18,.739,.131),.156,CHALK,.771)
		else:
			k.box(Y*1.569+Z*.023,Vector3(1.841,3.044,.135),GROUT,F.RUBBER)
			k.box(Y*1.536+Z*.098,Vector3(1.681,2.957,.08),CERAMIC,F.ENAMEL)
			k.box(Y*2.266+Z*.151,Vector3(1.223,.923,.091),STRINGER)
			k.face(Y*2.266+Z*.201,X*1.123,Y*.831,GLASS,F.GLASS)
			k.box(Y*.69+Z*.156,Vector3(1.195,.729,.072),PLATE,F.GRILLE)
			k.face(Y*1.443+Z*.145,X*.712,Y*.238,OX,F.ENAMEL)
			k.text("B2",Y*1.443+Z*.151,.158,CHALK,.363)
			k.tube(Vector3(-.645,1.123,.229),Vector3(-.645,1.508,.229),.03,INOX,8,F.INOX)
			k.box(Vector3(-.641,1.318,.179),Vector3(.103,.412,.089),PLATE)
			_batten(Y*3.205+Z*.143,.881,WARM,.833)
		k.pop();k.pop()

func _desk(front:bool)->void:
	var old:=k.layer
	k.layer=k.background
	k.push(Vector3(-PITCH,1.192,.0))
	for sign_x:float in [-1.,1.]:
		k.box(X*PITCH*sign_x+Y*.955-Z*.219,Vector3(.05,1.919,.501),GROUT,F.ENAMEL)
	k.box(-Z*.206,Vector3(PITCH*2.,.095,.51),PEWTER,F.INOX)
	k.box(Y*1.929-Z*.211,Vector3(PITCH*2.,.143,.52),PLATE,F.INOX)
	k.face(Y*1.771-Z*.454,X*1.743,Y*.075,COOL,F.LIT)
	k.box(Y*1.364-Z*.421,Vector3(1.752,.62,.079),OX,F.ENAMEL)
	k.face(Y*1.356-Z*.378,X*1.727,Y*.51,SEAL,F.RUBBER)
	for i in 3:
		var x:=float(i-1)*.529
		k.push(Vector3(x,1.362,-.35))
		_gauge(Vector3.ZERO,.161,.207*(i-1)-.426 if front else .264*(2-i))
		k.pop()
	k.box(Vector3(-.49,.613,-.412),Vector3(.73,.741,.12),STRINGER,F.ENAMEL)
	Service.clipboard(k,Vector3(-.452,.621,-.321),"P4" if front else "R2")
	k.push(Vector3(.452,.431,-.272),-.082 if front else .09)
	k.box(-Y*.272,Vector3(.067,.26,.068),SHADE,F.RUBBER)
	k.box(-Y*.354,Vector3(.391,.042,.193),GRIT,F.RUBBER)
	k.box(Vector3.ZERO,Vector3(.681,.442,.089),PEWTER,F.INOX,.013)
	k.face(Z*.047,X*.622,Y*.389,"1e352b",F.SCAN)
	k.face(Y*.122+Z*.053,X*.554,Y*.014,GREEN,F.LIT)
	for i in 9:
		var x:=.051*(i-4)
		var h:=.072+.089*absf(sin(float(i)*2.15))
		k.face(X*x+Y*(-.131+h*.5)+Z*.057,X*.035,Y*h,GREEN if i!=7 else WARM,F.LIT)
	k.pop()
	Service.files(k,Vector3(-.61,.053,-.209),-.195 if front else .137)
	Service.mug(k,Vector3(-.249,.052,-.113))
	k.layer=k.fine
	for i in 4:
		var x:=float(i-1)*.054-.835
		k.box(X*x+Y*.582-Z*.331,Vector3(.034,.329,.042),PLATE,F.INOX)
		k.box(X*x+Y*.412-Z*.304,Vector3(.041,.063,.052),RED if i==2 else INOX)
	for i in 11:
		var x:=.232+.048*i
		k.box(Vector3(x,.074,-.094),Vector3(.034,.05,.054),MOSS if i%4 else CHALK)
	k.pop()
	k.layer=old

func _monitor(at:Vector3,w:float)->void:
	# A segmented analog pressure chart and a baker's row of breakers.
	var h:=w*.62
	k.push(at)
	k.box(Vector3.ZERO,Vector3(w,h,.16),OX,F.ENAMEL,.046)
	k.box(Z*.091,Vector3(w-.088,h-.115,.071),PEWTER,F.INOX,.021)
	k.face(Z*.131,X*(w-.131),Y*(h-.163),GRIT,F.GLASS)
	k.face(Z*.133,X*(w-.165),Y*(h-.192),"18281e",F.SCAN)
	k.text("PWR",Vector3(-.316,.197,.137),.093,GREEN,.181,.0,true)
	k.text("0.72 MPa",Vector3(.254,.185,.137),.082,GREEN,.417,.0,true)
	for j in 6:
		k.face(Vector3(.247,.062-j*.044,.136),X*.469,Y*.009,MOSS,F.FAIR)
	for j in 11:
		k.face(Vector3(.013+j*.047,-.048,.139),X*.007,Y*.22,MOSS,F.FAIR)
	for j in 21:
		var x:=.013+j*.022
		var y:=.047*sin(float(j)*.982)+.018*cos(float(j))-.013
		k.face(Vector3(x,y,.142),X*.024,Y*.018,GREEN,F.LIT)
	for j in 4:
		var x:=-.432+j*.089
		k.face(Vector3(x,-.026,.135),X*.059,Y*.238,PLATE,F.STEEL)
		var f:float=[.14,.091,.209,.162][j]
		k.face(Vector3(x,-.124+f*.5,.139),X*.041,Y*f,GREEN if j!=1 else "edabab",F.LIT)
	for j in 12:
		k.box(Vector3(-.452+j*.081,-.237,.144),Vector3(.044,.037,.031),CHALK if j%5 else OX,F.ENAMEL)
	_bolts(Z*.132,w-.132,h-.146,.019)
	k.pop()

# Markers sit below telegraphs and the door threshold. No navigation UI
# is painted into the game. Drain gratings point to the next gallery.
func _floor_drain()->void:
	k.layer=k.background
	# The green stripe follows the supply line, the thin red cordon marks
	# the high-pressure drains. The breaks line up with the raised lintels.
	for run:Vector3 in [
		Vector3(-5.48,-.09,-8.583),Vector3(5.74,3.35,-7.27),
		Vector3(-8.892,-8.39,-27.513),Vector3(-.289,-12.469,-23.848),
		Vector3(6.633,-22.513,-32.594),Vector3(-8.341,-29.618,-35.926),
		Vector3(2.36,-32.798,-40.685)]:
		var span:float=absf(run.y-run.z)
		var x:float=run.x
		var z:float=(run.y+run.z)*.5
		k.face(Vector3(x,.009,z),X*.096,-Z*span,LANE,F.PAINT)
		k.face(Vector3(x+.087,.009,z),X*.027,-Z*span,OX,F.PAINT)
		for sign_x:float in [-1.,1.]:
			for j in int(span/2.):
				var m:=run.y-j*2.-.48
				k.face(Vector3(x+.209*sign_x,.011,m),X*.123,-Z*.046,LANE,F.PAINT)
	for v:Vector2 in [Vector2(-5.453,-3.54),Vector2(6.17,-3.471),Vector2(-9.,-13.52),
			Vector2(-.636,-13.522),Vector2(6.22,-27.994),Vector2(-8.261,-28.2),Vector2(3.271,-38.)]:
		var origin:=Vector3(v.x,.016,v.y)
		for sign_x:float in [-1.,1.]:
			var axis:=Vector3(.462*sign_x,.0,.27)
			var tangent:=Vector3(-axis.z,.0,axis.x).normalized()
			k.face(origin+axis*.5,tangent*.114,axis,LANE,F.PAINT)
	for row:Array in [[-2.226,-3.663,2.993],[1.025,-9.037,3.86],[3.537,-17.856,2.977],[-4.244,-25.364,2.89],[-1.256,-31.037,5.007],[5.441,-38.932,3.468]]:
		var x:float=row[0];var z:float=row[1];var w:float=row[2]
		k.push(X*x+Z*z)
		k.face(Y*.014,X*(w+.162),-Z*.445,GROUT,F.RUBBER)
		k.face(Y*.017,X*(w+.113),-Z*.408,PEWTER,F.INOX)
		k.face(Y*.021,X*w,-Z*.313,SEAL,F.RUBBER)
		for j in int(w/.092):
			var dx:=float(j)*.092-w*.5+.068
			k.face(X*dx+Y*.025,X*.044,-Z*.301,STRINGER,F.INOX)
		for dx in [-.442,.442]:k.face(X*w*dx+Y*.024,X*.235,-Z*.3,PEWTER,F.INOX)
		k.pop()
	for z in [-5.122,-15.317,-29.706]:
		k.face(Y*.008+Z*(z-.319),X*22.451,-Z*.096,OX,F.PAINT)
		k.face(Y*.012+Z*(z-.291),X*22.451,-Z*.041,BONE,F.PAINT)
	k.layer=k.structure

# The return conduit drops through the wet well. Both galleries look
# into the same shaft. The lower inspection panes sit below the bridge.
func _wet_well(width:float)->void:
	var old:=k.layer
	k.layer=k.background
	var w:=13.63
	var x:=6.228
	var hole:=Rect2(x-w*.5,.933,w,6.934)
	Bay.reveal(k,width,.0,HIGH,.0,hole,CONCRETE,F.CAST)
	Bay.reveal(k,width,.0,3.494,.018,Rect2(x-w*.5,.933,w,2.561),OX,F.TILE)
	k.push(X*x)
	k.face(Y*4.643+Z*.023,X*w,Y*2.36,CONCRETE,F.CAST)
	for region:Vector2 in [Vector2(.933,2.532),Vector2(5.818,2.049)]:
		k.push(Y*region.x+Z*.039)
		Bay.sash(k,w,region.y,8,STRINGER,MOSS)
		k.pop()
	k.push(Y*.933)
	Bay.interior(k,w,hole.size.y,7.21,"566961",SEAL)
	k.face(Y*.024-Z*3.644,X*w,-Z*7.131,"356359",F.SEA)
	k.box(Vector3(.0,3.918,-5.435),Vector3(w,.343,3.481),GROUT,F.CAST)
	for i in 6:
		var at:=X*((i-2.5)*2.226)+Z*(-7.177)
		k.face(at+Y*1.88,X*2.09,Y*2.813,"9bb1a2" if i%4!=0 else "59776e",F.LIT)
		k.face(at+Y*1.344+Z*.012,X*2.09,Y*.151,GROUT,F.GRILLE)
		k.face(at+Y*5.519,X*2.09,Y*2.191,"b0a892" if i<3 else INOX,F.LIT)
		k.face(at+Y*5.313+Z*.012,X*2.09,Y*.106,GROUT,F.GRILLE)
		k.box(Vector3(at.x,4.572,-3.744),Vector3(.084,.99,.083),GROUT)
	k.box(Vector3(.0,5.09,-3.744),Vector3(w,.084,.107),TARNISH,F.INOX)
	for s:float in [-1.,1.]:
		var xx:=3.826*s
		k.box(Vector3(xx,.996,-5.47),Vector3(5.87,.218,1.485),GROUT)
		k.face(Vector3(xx,.995,-4.721),X*5.79,Y*.103,BONE,F.CAUTION)
		k.tube(Vector3(xx,6.938,-1.65),Vector3(xx,1.821,-1.65),.521,MOSS,16,F.ENAMEL,false)
		k.bend(Vector3(xx,1.821,-2.723),Z,-Y,1.073,.521,MOSS,6,12,F.ENAMEL)
		k.tube(Vector3(xx,.748,-2.723),Vector3(xx,.748,-7.224),.521,MOSS,16,F.ENAMEL,false)
		for y:float in [2.108,5.584]:
			k.tube(Vector3(xx,y-.097,-1.65),Vector3(xx,y+.097,-1.65),.613,INOX,14,F.INOX)
		Bay.strip(k,Vector3(2.081*s,3.437,-4.289),2.877,COOL)
		Bay.strip(k,Vector3(3.64*s,6.822,-2.713),3.631,WARM)
	# Lifting beam, inspection frame and the skimmer outlet just above
	# the ripple line. Reserve the little gauge lamps for the detail pass.
	k.layer=k.fine
	k.box(Vector3(.0,6.33,-1.876),Vector3(w,.49,.279),TARNISH,F.ENAMEL)
	k.box(Vector3(-1.163,5.969,-1.876),Vector3(1.421,.439,.867),STRINGER)
	for s:float in [-1.,1.]:
		k.tube(Vector3(-1.163+s*.376,5.763,-1.876),Vector3(-1.163+s*.376,.729,-1.876),.032,GRIT,6,F.RUBBER,false)
		k.box(Vector3(-1.163+s*.475,.736,-1.883),Vector3(.169,.828,.192),PLATE)
		for n in 3:
			var p:=Vector3(s*(5.131+n*.313),.15,-3.447)
			k.tube(p,p+Y*6.79,.114,PEWTER if n!=1 else TARNISH,9,F.INOX,false)
			for y:float in [.613,2.311,5.243]:
				k.tube(p+Y*y,p+Y*(y+.137),.159,STRINGER,8,F.ENAMEL,false)
	k.box(Vector3(-1.163,.575,-1.887),Vector3(1.471,.193,.783),PLATE,F.ENAMEL)
	k.face(Vector3(-1.163,.575,-1.488),X*1.382,Y*.164,BONE,F.CAUTION)
	k.pop()
	k.pop()
	k.layer=old

func _relief_lines(w:float)->void:
	# These copper bypasses bracket the first fan. The clamp margins
	# match the pressure wall even when viewed flush against its jamb.
	var old:=k.layer
	k.layer=k.background
	for s:float in [-1.,1.]:
		var x:=s*(w*.5-.412)
		var elbow:=Vector3(x-s*.313,4.093,.061)
		k.tube(Vector3(x,.539,.061),Vector3(x,4.093,.061),.082,TARNISH,8,F.INOX,false)
		k.bend(elbow,X*s,Y,.313,.082,TARNISH,5,8,F.INOX)
		k.tube(elbow+Y*.313,Vector3(s*1.025,4.406,.061),.082,TARNISH,8,F.INOX,false)
		for y:float in [.773,2.097,3.456]:
			k.tube(Vector3(x,y,.061),Vector3(x,y+.117,.061),.112,PLATE,8,F.INOX,false)
		k.face(Vector3(s*1.097,4.414,.024),X*.273,Y*.423,PLATE,F.RUBBER)
		k.layer=k.fine
		for i in 2:
			var v:=Vector3(s*(1.699+.729*i),4.406,.071)
			k.box(v,Vector3(.113,.285,.206),PLATE,F.INOX)
		k.layer=k.background
	k.layer=old
