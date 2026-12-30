## Shared physical props. Camera sees the engraving from +Z. Units of the
## generated details below are millimetres, exported anchors are in metres.
extends Node3D
const Parts=preload("res://shots/relic_parts.gd")
const StuntHand=preload("res://shots/relic_hand.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const OLD:=Color("c89856")
const LIP:=Color("edc380")
const RUB:=Color("ffde99")
const BRASS:=Color("b5864e")
const DARK:=Color("644026")
const OXIDE:=Color("342e25")
const INK:=Color("1c2f32")
const CASE:=Color("27323b")
const SHELL:=Color("3a4851")
const METAL:=Color("79868e")
const STEEL:=Color("b4bcc0")
const SUN:=Color("edaa48")
const RED:=Color("852627")
const BLACK:=Color("121920")
const LED:=Color("77d3c5")
const PAINT:=Parts.PAINT
const BR:=Parts.BRASS
const ST:=Parts.STEEL
const GL:=Parts.GLOVE
const EN:=Parts.ENAMEL
const RUBBER:=Parts.RUBBER
const L:=Parts.LIGHT
const WET:=Parts.CUT
var kind:=""
var quality:=1
var cap:Node3D
var switch:Node3D
var blink:Node3D
var stain:Node3D
var flame:Node3D
var glow:OmniLight3D
var hand
var _fire_anchor:Node3D
var _wick:ShaderMaterial
var _ember:MeshInstance3D
var _breath:MeshInstance3D
var _heat:ShaderMaterial
var _P:=Parts.new()
var _steps:=3
var _built:=false
const WICK:="""
shader_type spatial;
render_mode unshaded,cull_back,blend_mix;
uniform float phase;
varying float alt;
void vertex(){
	alt=VERTEX.y*49.;
	float lean=sin(phase*16.-alt*6.9)+.39*cos(phase*31.-alt*6.4);
	VERTEX.x+=alt*alt*lean*.00115;
	VERTEX.z+=alt*alt*.00037*cos(phase*19.1);
}
void fragment(){
	float face=clamp(dot(normalize(NORMAL),VIEW),0.,1.);
	float core=smoothstep(.086,.811,face);
	float base=1.-smoothstep(.014,.29,alt);
	float tip=smoothstep(.34,.88,alt);
	vec3 hot=mix(vec3(1.,.68,.18),vec3(1.,.976,.613),core);
	hot=mix(hot,vec3(1.,.47,.07),tip*.87);
	hot=mix(hot,vec3(.21,.424,.923),base);
	float fuel=1.-smoothstep(.006,.281,alt);
	hot=mix(hot,vec3(.096,.162,.394),core*fuel*.67);
	ALBEDO=hot;
	ALPHA=(.442+.496*core)*(1.-.93*smoothstep(.69,1.,alt))*(1.-.33*base);
}
"""
static var _plume_shader:Shader

# A very small veil of glowing air and the cooling thread of vapour after
# the wick goes out. Geometry of the flame is independent and self-occludes.
const HEAT:="""
shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform float phase;
uniform float power;
void vertex(){
	vec3 vertical=normalize(MODEL_MATRIX[1].xyz);
	vec3 across=normalize(cross(vertical,INV_VIEW_MATRIX[2].xyz));
	VERTEX.y+=.018;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(across,0.),vec4(vertical,0.),
		vec4(cross(across,vertical),0.),MODEL_MATRIX[3]);
}
void fragment(){
	vec2 q=(UV-vec2(.5,.766))*vec2(2.,3.15);
	float t=phase-3.54;
	float smoke=smoothstep(.0,.194,t)*(1.-smoothstep(.44,1.01,t));
	vec2 d=q+vec2(.02,.384);
	float radial=dot(d*vec2(.97,.643),d*vec2(.97,.643));
	float warm=power*(.146*exp(-radial*2.91)+.236*exp(-radial*21.6));
	float y=max(-q.y,.0);
	float drift=.141*sin(y*5.1-t*8.)+.129*sin(y*7.77-t*10.5)+.23*y;
	float width=.044+.084*y;
	float strand=exp(-pow(abs(q.x-drift)/width,2.));
	strand*=smoothstep(-.147,.17,y-.45*t)*(1.-smoothstep(.56,2.26,y+.59-t*1.84));
	ALBEDO=vec3(1.,.51,.132)*warm+vec3(.343,.423,.476)*smoke*strand*.362;
	ALPHA=1.;
}
"""
static var _heat_shader:Shader

func setup(id:String,q:int=1)->void:
	if _built:return
	_built=true
	kind=id
	quality=clampi(q,0,2)
	_steps=[2,3,4][quality]
	match id:
		"lighter":
			var links:=Parts.reuse(id,quality,self)
			if links.is_empty():
				_lighter()
				Parts.retain(id,self)
			else:
				cap=links["Hinge"]
				stain=links["Stain"]
				_fire_anchor=links["Wick"]
		"glass":_glass()
		"jammer":_radio()
		"detonator":_device()
		"helmet":_helmet()
		"goggles":_goggles()
		"knife":_knife()
		"palm_l","palm_r","bare_l","bare_r":
			hand=StuntHand.new()
			add_child(hand)
			hand.setup(id,quality)
		_:push_warning("No prop: "+id)
	state()

func state(open:float=0.,wound:float=0.,fire:float=0.,t:float=0.)->void:
	var value:=clampf(open,0.,1.)
	if is_instance_valid(hand):
		hand.state(value,wound,fire,t)
		return
	if kind=="lighter":
		cap.rotation.z=value*2.3387
		stain.visible=wound>.015
		var sunlit:=fire>.004
		if sunlit and flame==null:_light()
		if flame:
			flame.visible=sunlit
			_wick.set_shader_parameter("phase",t)
			_ember.visible=t<4.188 and t>1.32
			_ember.scale=Vector3.ONE*maxf(.01,smoothstep(1.32,1.45,t)-smoothstep(3.62,4.188,t))
			glow.visible=sunlit
			if _breath:
				_breath.visible=sunlit or (t>3.54 and t<4.55)
				_heat.set_shader_parameter("phase",t)
				_heat.set_shader_parameter("power",fire)
				if not sunlit and is_inside_tree():
					_fire_anchor.basis=global_basis.orthonormalized().inverse()
			if sunlit:
				var l:=maxf(.01,fire)
				var wave:=.59*sin(t*17.)+.21*sin(t*49.)+.14*sin(t*24.)
				var gust:=.55*cos(t*19.1)+.31*sin(t*37.)+.14*cos(t*41.3)
				# A falling lighter rotates, a hot gas plume rises vertically.
				if is_inside_tree():
					var air:=global_transform.basis.orthonormalized().inverse()
					_fire_anchor.basis=air*Basis.from_euler(Vector3(.10*gust,.29*wave,.17*wave-.045))
				flame.scale=Vector3(sqrt(l)*(.92-.11*wave),l*(1.46+.202*wave+.066*gust),sqrt(l))
				glow.light_energy=.037*l*(1.+.2*gust)
	elif kind=="jammer":
		switch.position.y=-.0032*value
		blink.visible=value>.37
	elif kind=="detonator":
		switch.position.y=-.003*value
		blink.visible=value>.15
	elif kind=="helmet":
		blink.visible=value<.94

func _node(tag:String,at:Vector3=O,root:Node3D=null)->Node3D:
	var item:=Node3D.new()
	item.position=at*.001
	item.name=tag
	if root==null:add_child(item)
	else:root.add_child(item)
	return item

func _bolt(x:float,y:float,z:float,r:float,axis:Vector3=Z)->void:
	var p:=Vector3(x,y,z)
	_P.bar(p-axis*r*.19,p+axis*r*.21,r,METAL,ST,8,r*.85)
	_P.disk(p+axis*r*.235,r*.49,BLACK,PAINT,axis,6)

func _glass()->void:
	# Exterior and internal water surface. Narrow polished reflections live
	# on the glass, not a translucent billboard.
	var hull:=CylinderMesh.new()
	hull.top_radius=.034
	hull.bottom_radius=.028
	hull.height=.094
	hull.radial_segments=32
	hull.cap_top=false
	var clear:=StandardMaterial3D.new()
	clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color=Color(.68,.82,.87,.29)
	clear.roughness=.18
	clear.cull_mode=BaseMaterial3D.CULL_DISABLED
	var wall:=MeshInstance3D.new()
	wall.mesh=hull
	wall.material_override=clear
	wall.position.y=.047
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
	_P.bar(Y*.65,Y*6.,27.9,Color("8baeaf"),Parts.REFLECT,28,28.6)
	_P.bar(Y*5.9,Y*65.,27.2,Color("597979"),Parts.REFLECT,28,31.)
	_P.ring(Y*65.3,31.,1.1,Color("d9e8df"),Parts.REFLECT,Y,28)
	_P.ring(Y*94.,34.,1.55,Color("c1ddd8"),ST,Y,32)
	for j in 7:
		var ang:=j*PI*.284+.23
		var d:=Vector3(cos(ang),0,sin(ang))
		_P.bar(d*28.4+Y*6.,d*33.92+Y*93.,.31 if j%3 else .74,Color("c4dacf"),Parts.REFLECT,4)
	_P.flush(self,"Water",false)

func _radio()->void:
	_P.block(O,Vector3(82,111,34),CASE,RUBBER,5.)
	_P.block(Vector3(0,0,16),Vector3(74,101,6),SHELL,PAINT,2.5)
	for k in [-1.,1.]:
		var side:=float(k)
		_P.block(Vector3(side*34,0,17),Vector3(5,92,7),BLACK,RUBBER,1.45)
		_P.bar(Vector3(side*31,51,1),Vector3(side*31,66,1),7,BLACK,RUBBER,10)
		for j in 4:
			_P.bar(Vector3(side*31,54+j*2.5,1),Vector3(side*31,55+j*2.5,1),7.5,SHELL,PAINT,10)
		for row in [-1.,1.]:_bolt(side*33,float(row)*45.,19.,2.6)
	for j in 7:
		_P.block(Vector3(0,-37+j*5.5,19),Vector3(46,2.84,1.7),BLACK,PAINT,.65)
	_P.block(Vector3(0,26,19),Vector3(51,22,1.2),INK,EN,.55)
	for j in 4:
		_P.disk(Vector3(-16+j*10.66,26,20),3.32,Color("324342"),EN,Z,12)
	for j in [0,1,2]:
		_P.block(Vector3(-11+j*11,41,19),Vector3(6,4,.85),SUN,PAINT,0.,Basis(Z,.27))
	# Receiver backplate and a rubber side rail. The front of the jammer
	# is visible only briefly before the hand sweeps across it.
	for sig in [-1.,1.]:
		var s:=float(sig)
		for k in 6:
			var p:=Vector3(41.12*s,-31.+9.*k,0.)
			_P.stripe(p-Z*8.,p+Z*8.,3.74,SHELL,RUBBER,X*s)
			_P.stripe(p-Z*7.+Y*1.83,p+Z*7.+Y*1.83,.61,METAL,PAINT,X*s)
		for h in [-.5,.5]:
			var p:=Vector3(22.*s,26.+17.*float(h),19.91)
			_P.stripe(p-X*5.,p+X*5.,.71,BRASS,BR)
	# Indexed channels are pressed into the aluminium panel.
	for k in 4:
		var x:=-16.+k*10.66
		var p:=Vector3(x,18.4,20.)
		_P.stripe(p-X*2.67,p+X*2.67,.92,METAL,ST)
	for i in 6:
		var p:=Vector3(-19.+i*4.,-47.,19.6)
		_P.stripe(p,p+Vector3(2.1,4.4,0.),1.43,SUN if i<2 else METAL,PAINT)
	_P.flush(self,"BeltReceiver")
	switch=_node("Override")
	_P.block(Vector3(0,57.5,0),Vector3(29,8,14),SUN,PAINT,2.3)
	for j in 5:_P.block(Vector3(-9+j*4.5,61.52,0),Vector3(1.4,.32,9),DARK)
	_P.flush(switch,"Press")
	blink=_node("Carrier")
	for j in 4:_P.disk(Vector3(-16+j*10.66,26,20.24),2.7,LED,L,Z,12)
	_P.flush(blink,"Indicators",false)

func _device()->void:
	_P.block(Y*43.5,Vector3(56,87,30),BLACK,RUBBER,4.)
	_P.block(Y*43.5,Vector3(58,62,31),SHELL,PAINT,2.)
	_P.block(Vector3(0,57,15.3),Vector3(39,17,2),BLACK,EN,1.)
	for j in 5:_P.block(Vector3(0,23+4.3*j,15),Vector3(38,2,3),CASE,RUBBER,.72)
	for j in [-1.,1.]:
		_P.block(Vector3(float(j)*22,76,0),Vector3(8.8,27,29),CASE,RUBBER,2.)
		_bolt(float(j)*19,9,15,2.2)
	_P.bar(Y*85,Y*89,13,SHELL,ST,16)
	# Redundant casings protect the switch. Keep the top free of geometry
	# where the thumb pad lands in the 0.2 second close-up.
	for signum in [-1.,1.]:
		var s:=float(signum)
		for k in 5:
			var p:=Vector3(29.23*s,26.+k*8.,.0)
			_P.stripe(p-Z*9.,p+Z*9.,3.15,BLACK,RUBBER,X*s)
		for h in [47.,67.]:
			_bolt(23.*s,h,15.71,1.73)
		_P.stripe(Vector3(23.*s,68.,16.11),Vector3(23.*s,78.,16.11),2.44,SUN,PAINT)
		_P.stripe(Vector3(19.*s,68.,16.11),Vector3(19.*s,74.,16.11),.96,BRASS,BR)
		_P.stripe(Vector3(14.*s,55.,16.51),Vector3(14.*s,59.,16.51),1.87,METAL,PAINT)
		for k in 2:
			_P.stripe(Vector3(18.*s,52.+10.*k,16.54),Vector3(10.*s,52.+10.*k,16.54),1.33,LED if k else METAL,PAINT)
	for i in 4:
		var p:=Vector3(-10.+i*5.1,70.,15.61)
		_P.stripe(p,p+Vector3(2.14,4.2,0.),2.53,SUN if i%2 else BLACK,PAINT)
	_P.bar(Y*83,Y*86,14.,CASE,RUBBER,18)
	_P.flush(self,"ThumbUnit")
	switch=_node("Top")
	_P.bar(Y*85,Y*94,11.,Color("983e2e"),PAINT,14,10.3)
	_P.ring(Y*94.1,7.6,1.45,RED,RUBBER,Y,14)
	_P.flush(switch,"Switch")
	blink=_node("Warning")
	_P.block(Vector3(0,57,16.7),Vector3(14.,5.4,.87),Color("fd482f"),L)
	_P.stripe(Vector3(-4.,57.5,17.31),Vector3(4.,57.5,17.31),1.25,Color("ffae7a"),L)
	_P.flush(blink,"Indicator",false)

func _knife()->void:
	_P.bar(Y*-66,Y*67,16.,CASE,GL,10,15.)
	for j in 9:_P.bar(Y*(-54+j*13),Y*(-51+j*13),16.55,BLACK,RUBBER,10)
	_P.block(Y*-65,Vector3(38,14,29),SHELL,ST,3.)
	_P.block(Y*65,Vector3(70,10,24),Color("45515b"),ST,2.1)
	_P.block(Vector3(9,75,0),Vector3(22,18,10),METAL,ST,2.)
	var spine:=Vector3(18,70,0)
	var shoulder:=Vector3(18,219,0)
	var point:=Vector3(-3,270,0)
	var edge:=Vector3(-24,198,0)
	var end:=Vector3(-18,79,0)
	for j in [-1.,1.]:
		var offset:=Z*(4.*float(j))
		var a:=Vector3(-6,76,0)+offset
		var b:=Vector3(-10,192,0)+offset
		var d:=Vector3(7,215,0)+offset

		_P.quad(a,spine,shoulder,b,Color("879394"),Parts.HONED)
		if quality>0:
			var high:=Vector3(-1.,186.,0.)+offset*.81
			var low:=Vector3(-1.,89.,0.)+offset*.81
			_P.stripe(low,high,3.61,Color("43525a"),ST)
			_P.stripe(low+X*1.071,high+X*1.071,.431,STEEL,ST)
		_P.tri(b,d,shoulder,Color("77868a"),ST)
		_P.tri(a,spine,Vector3(-13,70,0),Color("556770"),ST)
		_P.tri(shoulder,d,point,Color("677477"),ST)
		_P.tri(b,d,point,Color("a5aba6"),ST)
		_P.tri(b,point,edge,Color("d2d9ce"),ST)
		_P.quad(edge,b,a,end,Color("c9ccc5"),Parts.HONED)
		_P.tri(a,end,Vector3(-13,70,0),Color("7d858a"),ST)
		_P.bar(Vector3(-18,79,0),edge,.42,STEEL,ST,5)
	_P.flush(self,"FieldKnife")

func _goggles()->void:
	_P.block(Vector3(0,4,4),Vector3(34,22,17),BLACK,RUBBER,4.)
	for k in [-1.,1.]:
		var s:=float(k)
		var lens:=Basis(Y,-s*.23)
		var c:=Vector3(s*38,0,4)
		_P.block(c,Vector3(81,54,24),CASE,RUBBER,9.,lens,4)
		_P.block(c+lens*Vector3.FORWARD*10.,Vector3(73,43,11),Color("253b42"),Parts.REFLECT,5.4,lens,3)
		_P.block(c+lens*Vector3(0,15,-15.9),Vector3(54,1.6,.25),Color("76a7a6"),EN,0.,lens)
		_P.block(Vector3(s*82,1,36),Vector3(11,22,59),SHELL,GL,3.8)
		_P.bar(Vector3(s*84,0,54),Vector3(s*91,0,149),7,BLACK,GL,8)
		_P.block(Vector3(s*83,1,36),Vector3(16,29,19),CASE,PAINT,2.7)
	_P.flush(self,"CombatOptics")

# Interface cradle. All dimensions refer to the same wearing anchor used by
# the officer. Five separate plates leave the underside and face fully open.
func _helmet()->void:
	var outer:=Color("536773")
	var edge:=Color("8097a0")
	_P.block(Vector3(0,140,5),Vector3(403,67,380),outer,PAINT,8)
	_P.block(Vector3(0,173,6),Vector3(334,25,317),CASE,GL,5)
	_P.block(Vector3(0,192,-4),Vector3(151,16,269),outer,PAINT,3)
	_P.block(Vector3(0,78,172),Vector3(398,162,50),SHELL,PAINT,7)
	_P.block(Vector3(0,36,197),Vector3(121,78,27),CASE,GL,3)
	_P.block(Vector3(0,4,189),Vector3(82,49,41),BLACK,RUBBER,5)
	_P.block(Vector3(0,90,-174),Vector3(403,65,66),SHELL,PAINT,6)
	_P.block(Vector3(0,84,-207),Vector3(371,35,21),INK,RUBBER,3)
	_P.block(Vector3(0,102,-215),Vector3(89,70,34),CASE,GL,4)
	_P.block(Vector3(0,102,-234),Vector3(71,53,10),edge,ST,3)
	_P.block(Vector3(0,102,-240),Vector3(57,43,7),BLACK,GL,2)
	for j in [-1.,1.]:
		var s:=float(j)
		_P.block(Vector3(s*184,61,11),Vector3(50,193,329),outer,PAINT,8)
		_P.block(Vector3(s*193,27,-59),Vector3(44,127,191),CASE,GL,5)
		_P.block(Vector3(s*188,-37,-5),Vector3(59,121,112),BLACK,RUBBER,9)
		_P.block(Vector3(s*219,-24,-8),Vector3(36,103,86),SHELL,PAINT,6)
		_P.block(Vector3(s*238,-22,-8),Vector3(8,77,60),METAL,ST,4)
		_P.block(Vector3(s*244,-22,-8),Vector3(6,51,39),BLACK,GL,3)
		_P.block(Vector3(s*114,80,-218),Vector3(132,11,9),METAL,ST,1)
		_P.block(Vector3(s*144,63,-211),Vector3(45,12,9),SUN,PAINT,2)
		_P.block(Vector3(s*126,183,4),Vector3(24,15,298),edge,ST,2)
		for i in 5:
			_P.block(Vector3(s*211,83,-107+42*i),Vector3(9,45,21),BLACK,GL,2)
			_P.block(Vector3(s*61,200,-83+35*i),Vector3(17,4,24),BLACK,RUBBER,1)
		_P.block(Vector3(s*212,30,-103),Vector3(15,22,103),METAL,ST,2)
		_P.block(Vector3(s*193,-81,-49),Vector3(33,36,42),CASE,RUBBER,4)
	_P.flush(self,"Interface")
	blink=_node("NeuralLink")
	_P.block(Vector3(0,108,-244),Vector3(41,7,2),LED,L)
	for i in 4:
		_P.block(Vector3(-15+i*10.,95,-244),Vector3(7,7,2),LED if i<3 else SUN,L)
	for j in [-1.,1.]:
		_P.block(Vector3(248*float(j),-22,-8),Vector3(4,11,32),LED,L)
	_P.flush(blink,"Status",false)

func _inscribe(a:Vector2,b:Vector2,width:float=.24,col:Color=DARK,z:float=7.18)->void:
	_P.stripe(Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),width,col,Parts.PAINT)

func _fillet(x:float,y:float,w:float,h:float,r:float,width:float,color:Color,offset:Vector3=O)->void:
	var mid:=Vector2(x+offset.x,y+offset.y)
	var half:=Vector2(w*.5-r,h*.5-r)
	for j in 4:
		var theta:=PI*j*.5
		var corner:=mid+half*Vector2(signf(cos(theta+.78)),signf(sin(theta+.78)))
		var next_corner:=mid+half*Vector2(signf(cos(theta+2.34)),signf(sin(theta+2.34)))
		var extent:=Vector2.from_angle(theta+PI*.5)*(r-.5*width)
		_inscribe(corner+extent,next_corner+extent,width,color,offset.z+7.11)
		_P.ring(Vector3(corner.x,corner.y,offset.z+7.11),r,width,color,PAINT,Z,6,theta,theta+.5*PI)

func _medallion()->void:
	var mid:=Vector3(0,19.85,7.17)
	_P.disk(mid,12.48,OXIDE,EN,Z,64)
	_P.disk(mid+Z*.04,12.15,LIP,BR,Z,64)
	_P.disk(mid+Z*.09,11.62,Color("112b34"),Parts.CLOISONNE,Z,64)
	_P.ring(mid+Z*.12,11.96,.216,BRASS,BR,Z,64)
	_P.ring(mid+Z*.14,10.18,.346,LIP,BR,Z,64)
	for i in 36:
		var dir:=Vector3(cos(i*PI/18.),sin(i*PI/18.),0)
		_P.stripe(mid+Z*.14+dir*10.52,mid+Z*.14+dir*(11.42 if i%3==0 else 11.08),.19,OLD,BR)
	if quality>0:
		# Raised milled bezel. The four points are aligned to the light and
		# the reflected beam, leaving the central silhouette legible.
		var face:=mid+Z*.195
		for j in 48:
			var a:=TAU*j/48.
			var dir:=Vector3(cos(a),sin(a),0.)
			_P.stripe(face+dir*11.78,face+dir*12.176,.121,DARK,PAINT)
		for j in 4:
			var axis:=Basis(Z,j*PI*.5)
			var edge:=face+axis.x*12.15
			var point:=edge+axis.x*3.34
			_P.tri(edge-axis.y*1.166,edge+axis.y*1.166,point,OXIDE,EN)
			_P.tri(edge+axis.y*.917+Z*.021,edge+Z*.021,point-axis.x*.31+Z*.021,RUB,BR)
			_P.tri(edge-axis.y*.917+Z*.021,edge+Z*.021,point-axis.x*.31+Z*.021,BRASS,BR)
			var k:=face+axis*(X*13.82+Y*13.6)
			_P.ring(k,1.158,.146,DARK,PAINT,Z,12)
			_P.disk(k+Z*.024,.69,DARK,PAINT,Z,10)
			_P.disk(k+Z*.033,.411,LIP,BR,Z,9)
	# Salt-worn lighthouse, wedge-cut tower with two portholes and double beam.
	mid.z=7.37
	_P.quad(mid+Vector3(-3.1,-4.1,0),mid+Vector3(3.1,-4.1,0),mid+Vector3(1.6,1.8,0),mid+Vector3(-1.6,1.8,0),LIP,BR)
	_P.stripe(mid+Vector3(-3.,1.76,.04),mid+Vector3(3.,1.76,.04),.66,LIP,BR)
	for side in [-1,1]:
		var sign_x:=float(side)
		_P.stripe(mid+Vector3(1.55*sign_x,2.1,.04),mid+Vector3(1.55*sign_x,4.46,.04),.33,OLD,BR)
		_P.tri(mid+Vector3(2.29*sign_x,3.25,.04),mid+Vector3(8.62*sign_x,4.31,.04),mid+Vector3(8.87*sign_x,2.7,.04),LIP,BR)
	_P.tri(mid+Vector3(-2.7,4.62,.04),mid+Vector3(2.7,4.62,.04),mid+Vector3(0,6.43,.04),LIP,BR)
	_P.stripe(mid+Y*6.,mid+Y*7.64,.31,LIP,BR)
	_P.disk(mid+Y*3.25,.773,RUB,BR,Z,12)
	if quality>0:
		for k in 2:
			var sign_x:=1. if k==0 else -1.
			_P.stripe(mid+Vector3(1.95*sign_x,.877,.074),mid+Vector3(2.79*sign_x,-3.57,.074),.289,BRASS,BR)
			for h in 2:
				var c:=mid+Vector3((5.495+.744*h)*sign_x,.268-.929*h,.064)
				_P.stripe(c-X*.749+Y*.311,c,.176,OLD,BR)
				_P.stripe(c,c+X*.577+Y*.256,.174,OLD,BR)
		_P.stripe(mid+Vector3(-3.371,-3.821,.08),mid+Vector3(3.371,-3.821,.08),.411,LIP,BR)
	_P.disk(mid+Vector3(0,.3,.065),.59,INK,PAINT,Z,10)
	_P.stripe(mid+Vector3(0,-3.,.067),mid+Vector3(0,-1.68,.067),.74,INK,PAINT)
	for k in 3:
		var span:=7.87-float(k)*1.25
		var alt:=-4.-float(k)*1.44
		for i in 28:
			var a:=lerpf(-span,span,float(i)/28.)
			var b:=lerpf(-span,span,float(i+1)/28.)
			_P.stripe(mid+Vector3(a,alt+.52*sin(a*.85),.11),mid+Vector3(b,alt+.52*sin(b*.85),.11),.51 if k==0 else .33,OLD,BR)

func _scuff(c:Vector3,length:float,height:float,rng:RandomNumberGenerator,n:int)->void:
	for i in n:
		var p:=c+X*rng.randf_range(-length,length)+Y*rng.randf_range(-height,height)
		var d:=Vector3(1.,rng.randf_range(-.57,.31),0.)*rng.randf_range(.1,2.35)
		if p.x+d.x>17.55:d=-d
		if p.x+d.x< -17.55:d=-d
		var w:=rng.randf_range(.025,.18)
		_P.tri(p-Y*w,p+Y*w,p+d,RUB if i%3 else DARK,PAINT)
	for i in n/2:
		var x:=rng.randf_range(15.,17.35)*(-1. if i%2 else 1.)
		var pos:=c+X*x+Y*rng.randf_range(-height,height)
		var l:=rng.randf_range(.09,.32)
		_P.disk(pos,l,DARK if i%3 else OLD,PAINT,Z,5,.7)

func _lighter()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=40605
	var pin:=Vector3(-20.12,39.,0)
	_P.block(Y*19.4,Vector3(40,38.8,14),OLD,Parts.LIGHTER,2.55,Basis.IDENTITY,_steps+1)
	_P.block(Y*37.12,Vector3(39.9,3.47,13.98),BRASS,BR,1.07)
	_P.block(Y*38.53,Vector3(39.82,.68,13.93),OXIDE,EN,.26)
	_P.block(Y*38.04,Vector3(39.91,.27,14.04),LIP,BR,.12)
	_P.block(Y*38.82,Vector3(37.2,.67,11.84),CASE,ST,.29)
	_fillet(0,19.8,34.13,33.6,2.42,.32,DARK)
	_fillet(0,19.8,32.78,32.27,2.16,.14,LIP)
	_medallion()
	_scuff(Vector3(0,19.,7.51),17.23,14.38,rng,40 if quality>0 else 17)
	if quality>0:
		for side in [-1.,1.]:
			var edge:=X*float(side)*20.04
			for k in 5:
				var from:=edge+Y*4.36+Z*(k-2)*1.28
				var length:=30.682-absf(k-2)*1.34
				_P.stripe(from,from+Y*length,.337,DARK,PAINT,X)
				_P.stripe(from+.263*Z,from+Y*length+.263*Z,.174,LIP,BR,X)
		# Folded case seam underneath, with the fill screw inside it.
		_P.ring(Vector3(0,-.035,.0),3.31,.574,OXIDE,EN,Y,18)
		_P.disk(Vector3(0,-.086,.0),2.53,BRASS,BR,-Y,16)
		_P.stripe(Vector3(-1.93,-.104,.0),Vector3(1.93,-.104,.0),.48,DARK,EN,Y)
		for k in [-1.,1.]:
			_P.stripe(Vector3(5.8*k,-.025,2.),Vector3(14.8*k,-.025,2.),.34,BRASS,BR,Y)
			_P.stripe(Vector3(5.8*k,-.025,-2.),Vector3(14.8*k,-.025,-2.),.34,BRASS,BR,Y)
	_P.bar(pin-Z*5.51,pin+Z*5.51,1.026,OXIDE,ST,12)
	for i in 5:
		var a:=pin+Z*(-5.6+i*2.27)
		_P.bar(a,a+Z*2.034,1.83,OLD if i%2 else BRASS,BR,12)
	# Chimney cowl, real serrated wheel and sprung lever.
	_P.block(Vector3(-5.4,44.68,0),Vector3(15.9,11.7,9.),Color("343639"),ST,1.)
	for k in [-1.,1.]:
		var side:=float(k)
		_P.block(Vector3(-5.4,45.16,side*4.71),Vector3(16.46,12.7,.81),METAL,ST,.34)
		_P.block(Vector3(-5.4,51.41,side*4.71),Vector3(16.46,.61,.89),STEEL,ST,.25)
		for j in 2:
			for i in range(4-j):
				var hole:=Vector3(-11.18+3.85*i+j*1.9,43.08+j*4.8,side*5.14)
				_P.disk(hole,1.4,Color("343530"),ST,side*Z,12)
				_P.disk(hole+Z*side*.1,1.13,BLACK,PAINT,side*Z,12)
				_P.ring(hole+Z*side*.17,1.43,.17,STEEL,ST,side*Z,6,0.,PI)
		_P.block(Vector3(5.86,42.77,side*3.71),Vector3(8.4,7.7,1.1),METAL,ST,.38)
		_P.disk(Vector3(5.84,45.12,side*4.29),1.6,Color("475051"),ST,side*Z,12)
		_P.disk(Vector3(5.84,45.12,side*4.37),.8,STEEL,ST,side*Z,10)
	_P.block(Vector3(-13.37,45.1,0),Vector3(1.3,12.57,8.84),METAL,ST,.4)
	_P.bar(Vector3(-6.,50.,0),Vector3(-6.2,52.2,0),1.43,DARK,RUBBER,9,1.1)
	_P.egg(Vector3(-6.22,52.17,0),Vector3(1.08,.96,1.1),OXIDE,RUBBER,8)
	var pivot:=Vector3(5.84,45.,0)
	_P.bar(pivot-Z*3.,pivot+Z*3.,4.65,CASE,ST,22)
	for j in 22:
		var d:=Basis(Z,TAU*j/22.)
		_P.block(pivot+d*Y*4.66,Vector3(.66,.74,5.9),SHELL if j%2 else METAL,ST,0.,d)
	_P.block(Vector3(12.8,41.3,0),Vector3(9.3,2.51,8.6),SHELL,ST,.84,Basis(Z,-.19))
	_P.bar(Vector3(-16,39,0),Vector3(-16.5,46,0),1.,STEEL,ST,8)
	_P.flush(self,"Beacon")
	stain=_node("Stain")
	# A dark uneven stain broken by points of metal, not a uniform decal.
	for i in 48:
		var a:=rng.randf_range(-1.,1.)
		var b:=rng.randf_range(-2.6,2.1)
		var at:=Vector3(-12.4+a*4.15+b*.6,28.34+4.9*a+b,7.588+i*.002)
		var r:=rng.randf_range(.14,1.77)*(1.-absf(b)*.15)
		_P.disk(at,r,Color("522721") if i%4 else Color("6b3026"),PAINT,Z,8,1.27)
	for i in 19:
		var a:=rng.randf_range(0.,1.)
		var mark:=Vector3(-15.+a*4.8,22.97+a*6.68,7.76+i*.002)
		var len_mm:=rng.randf_range(1.3,4.17)
		var d:=Vector3(.62+rng.randf_range(-.21,.23),.89,0.)*len_mm
		var o:=Y*.17
		_P.tri(mark+o,mark-o,mark+d,Color("502621"),PAINT)
	_P.flush(stain,"Print",false)
	cap=_node("Hinge",pin)
	# The open end of the cap is hollow. Stock is folded around the rim.
	_P.block(Y*55.6-pin,Vector3(40,4.8,14),OLD,Parts.LID,2.24,Basis.IDENTITY,_steps+1)
	for k in [-1.,1.]:
		var side:=float(k)
		_P.block(Vector3(0,47.79,side*6.29)-pin,Vector3(37.75,16.34,1.42),OLD,Parts.LID,.62)
		_P.block(Vector3(side*19.142,47.61,0)-pin,Vector3(1.71,16.,12.1),BRASS,BR,.8)
		_P.block(Vector3(0,39.8,side*6.27)-pin,Vector3(39.68,1.1,1.44),BRASS,BR,.45)
		_P.block(Vector3(0,39.44,side*6.25)-pin,Vector3(39.69,.26,1.48),OXIDE,EN,.1)
		_P.block(Vector3(0,47.,side*5.49)-pin,Vector3(35.4,15.24,.24),DARK,PAINT)
	_P.block(Y*53.24-pin,Vector3(37.3,.66,11.),OXIDE,ST,.22)
	_fillet(0,48.,34.1,12.79,2.4,.32,DARK,-pin)
	_fillet(0,48.,32.78,11.44,1.9,.16,LIP,-pin)
	_scuff(Vector3(0,47.71,7.2)-pin,16.4,6.45,rng,21)
	for j in 2:
		var a:=Vector2(8.4+j*1.7,43.6)-Vector2(pin.x,pin.y)
		var b:=a+Vector2(7.4-j,9.9-j*2)
		_inscribe(a,b,.61-j*.31,DARK,7.28)
		_inscribe(a+Vector2(.36,0),b+Vector2(.36,0),.25-j*.11,RUB,7.29)
	if quality>0:
		# The horizon repeats inside the cap above two hand-scratched marks.
		var sunset:=Vector3(-3.32,47.521,7.264)-pin
		_P.ring(sunset,3.618,.351,DARK,PAINT,Z,22,.0,PI)
		_P.ring(sunset+Z*.011,3.11,.233,LIP,BR,Z,22,.0,PI)
		for j in 5:
			var span:=10.137-j*1.156
			var stroke:=sunset-Y*j*.861+Z*.031
			_P.stripe(stroke-X*span,stroke+X*span,.287 if j%2 else .419,DARK if j%2==0 else LIP,PAINT)
		for j in 7:
			var direction:=Basis(Z,.184+j*.464).x
			_P.stripe(sunset+direction*4.09,sunset+direction*(4.831+.254*(j%2)),.206,DARK,PAINT)
	_P.flush(cap,"FoldedLid")
	_fire_anchor=_node("Wick",Vector3(-6.2,52.22,0))

func prime_flame()->void:
	if kind=="lighter" and flame==null:
		_light()
		state()

func _light()->void:
	glow=OmniLight3D.new()
	glow.omni_range=.145
	glow.light_color=Color("ffac56")
	glow.omni_attenuation=1.4
	glow.position.y=.008
	glow.shadow_enabled=false
	_fire_anchor.add_child(glow)
	flame=_node("Falter",O,_fire_anchor)
	_P.sweep([
		[O,.38,.38,Color("488cd6"),Parts.GAS],
		[Y*1.4,1.99,1.59,Color("3b80cd"),Parts.GAS],
		[Y*3.2,2.98,2.27,Color("ffc954"),Parts.GAS],
		[Y*6.,3.3,2.46,Color("fff59b"),Parts.GAS],
		[X*.7+Y*11.,2.65,2.21,Color("ffe279"),Parts.GAS],
		[X*.41+Y*16.2,1.21,1.14,Color("ffa244"),Parts.GAS],
		[X*1.03+Y*20.4,.09,.09,Color("ef6528"),Parts.GAS]],
		12,.92)
	var shape:=_P.flush(flame,"Flame",false)
	_wick=ShaderMaterial.new()
	if not _plume_shader:
		_plume_shader=Shader.new()
		_plume_shader.code=WICK
	_wick.shader=_plume_shader
	_wick.render_priority=4
	shape.material_override=_wick
	_P.egg(O,Vector3(1.14,1.32,1.18),Color("ff7634"),L,11,7)
	_ember=_P.flush(_fire_anchor,"Ember",false)
	if quality>0:
		if not _heat_shader:
			_heat_shader=Shader.new()
			_heat_shader.code=HEAT
		var screen:=QuadMesh.new()
		screen.size=Vector2(.048,.068)
		_heat=ShaderMaterial.new()
		_heat.shader=_heat_shader
		_heat.render_priority=5
		_breath=MeshInstance3D.new()
		_breath.mesh=screen
		_breath.material_override=_heat
		_breath.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_breath.extra_cull_margin=.07
		_fire_anchor.add_child(_breath)
