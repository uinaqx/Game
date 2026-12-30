## Camera-scale equipment. Rigid details share a vertex-tinted mesh.
extends RefCounted

const Typeface = preload("res://ui/body.otf")
const COLD = Color("d8ffff")
const GREEN = Color("82d2c4")
const ALARM = Color("ff6142")

class Focus extends MeshInstance3D:
	const Lens=preload("res://shots/field_focus.gdshader")
	var mat:=ShaderMaterial.new()

	func build(quality:int)->void:
		mesh=QuadMesh.new()
		mat.shader=Lens
		mat.set_shader_parameter("fine",quality==2)
		mat.render_priority=-112
		material_override=mat
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visible=false

	func pull(camera:Camera3D,distance:float,span:float,aperture:float)->void:
		visible=aperture>.05
		if not visible:return
		var ratio:=camera.get_viewport().get_visible_rect().size.aspect()
		var height:=distance*2.*tan(.5*deg_to_rad(camera.fov))*1.004
		var axes:=camera.global_basis.scaled_local(Vector3(height*ratio,height,1.))
		global_transform=Transform3D(axes,camera.global_position-camera.global_basis.z*distance)
		mat.set_shader_parameter("aperture",aperture*lerpf(1.27,.67,smoothstep(.31,1.77,span)))

class Rigid:
	var pos:=PackedVector3Array()
	var norm:=PackedVector3Array()
	var color:=PackedColorArray()
	var index:=PackedInt32Array()

	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,normal:Vector3)->void:
		var i:=pos.size()
		for p in [a,b,c,d]:
			pos.push_back(p)
			norm.push_back(normal)
			color.push_back(tint)
		if (b-a).cross(c-a).dot(normal)>0.:
			index.append_array([i,i+2,i+1,i,i+3,i+2])
		else:
			index.append_array([i,i+1,i+2,i,i+2,i+3])

	func _cap(outline:PackedVector3Array,origin:Vector3,tint:Color,facing:Vector3)->void:
		var first:=pos.size()
		for point in outline:
			pos.push_back(origin+point)
			norm.push_back(facing)
			color.push_back(tint)
		for j in range(1,outline.size()-1):
			if facing.z>.0:index.append_array([first,first+j+1,first+j])
			else:index.append_array([first,first+j,first+j+1])

	func rect(p:Vector3,size:Vector3,tint:Color,bevel:=0.,sides:=4)->void:
		# Bevel in the plate plane. Other axes are the frame's extrusion.
		var w:=size.x*.5
		var h:=size.y*.5
		var v:=Vector3.BACK*size.z*.5
		var n:=mini(sides,32)
		var r:=clampf(bevel,0.,minf(w,h))
		var corner:=PackedVector3Array()
		if n>8:
			for i in n:
				corner.append(Vector3(w*cos(i*TAU/n),h*sin(i*TAU/n),0.))
		elif r>0:
			corner=[Vector3(w-r,-h,0),Vector3(w,-h+r,0),Vector3(w,h-r,0),Vector3(w-r,h,0),Vector3(-w+r,h,0),Vector3(-w,h-r,0),Vector3(-w,-h+r,0),Vector3(-w+r,-h,0)]
		else:
			corner=[Vector3(-w,-h,0),Vector3(w,-h,0),Vector3(w,h,0),Vector3(-w,h,0)]
		_cap(corner,p+v,tint,Vector3.BACK)
		if size.z<.0000001:return
		_cap(corner,p-v,tint,Vector3.FORWARD)
		for i in corner.size():
			var a:=p+corner[i]
			var b:=p+corner[(i+1)%corner.size()]
			var t:=(b-a).cross(Vector3.BACK).normalized()
			quad(a-v,b-v,b+v,a+v,tint.darkened(.2),t)

	func panel(x:float,y:float,z:float,w:float,h:float,d:float,col:String,b:=0.)->void:
		rect(Vector3(x,y,z),Vector3(w,h,d),Color(col),b)

	func disk(x:float,y:float,z:float,size:float,d:float,col:String,n:=18)->void:
		rect(Vector3(x,y,z),Vector3(size,size,d),Color(col),0.,n)

	func strip(a:Vector3,b:Vector3,width:float,tint:Color)->void:
		var d:=(b-a).cross(Vector3.BACK).normalized()*width*.5
		quad(a-d,b-d,b+d,a+d,tint,Vector3.BACK)

	# Cuff loops lie in YZ. A flat plate ends in mid-air on a curved sleeve.
	func loop(at:float,width:float,r:float,tint:Color)->void:
		var k:=Vector3.RIGHT*width*.5
		var p:=Vector3(at,0.,-.072)
		for i in 24:
			var a:=Vector3(0.,sin(i*TAU/24.),cos(i*TAU/24.))
			var b:=Vector3(0.,sin((i+1)*TAU/24.),cos((i+1)*TAU/24.))
			var n:=(a+b).normalized()
			var t:=tint.lightened(.042 if i%2 else .0)
			quad(p+a*r-k,p+a*r+k,p+b*r+k,p+b*r-k,t,n)
			for d in [-1.,1.]:
				var v:Vector3=p+k*d
				quad(v+a*r,v+b*r,v+b*(r-.006),v+a*(r-.006),t.darkened(.28),Vector3.RIGHT*d)

	func bolt(x:float,y:float,z:float,r:float=.0025)->void:
		disk(x,y,z,r*2.7,.0012,"111a1d",12)
		disk(x,y,z+.00052,r*2.2,.0011,"98a3a1",12)
		disk(x,y,z+.0011,r*1.14,.0001,"4a5557",12)
		panel(x,y,z+.0012,r*1.25,r*.29,0.,"20272b")
		panel(x,y,z+.0012,r*.29,r*1.25,0.,"20272b")

	func spawn(parent:Node3D,lit:=false,metalness:=.25)->MeshInstance3D:
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=.58
		mat.metallic=metalness
		if lit:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=pos
		arrays[Mesh.ARRAY_NORMAL]=norm
		arrays[Mesh.ARRAY_COLOR]=color
		arrays[Mesh.ARRAY_INDEX]=index
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var node:=MeshInstance3D.new()
		node.mesh=mesh
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lit else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(node)
		return node

static func _label(parent:Node3D,words:String,px:int,y:float,tint:Color)->void:
	var label:=Label3D.new()
	label.text=words
	label.font=Typeface
	label.no_depth_test=false
	label.shaded=false
	label.font_size=px
	label.outline_size=0
	label.pixel_size=.00024
	label.modulate=tint
	label.position=Vector3(0,y,.0138)
	parent.add_child(label)

class Terminal extends Node3D:
	var carrier:MeshInstance3D
	var alarm:Label3D
	var monitor:MeshInstance3D

	func update(u:float,t:float,quiet:bool)->void:
		# The red status latches as the commander confirms the death.
		var receive:=smoothstep(.493,.501,u)
		if alarm.modulate.a!=receive:alarm.modulate=Color(ALARM,receive)
		monitor.visible=receive<.85
		monitor.scale.y=(1.-.9*receive)*(1. if quiet else 1.+.14*sin(t*14.))
		carrier.visible=not monitor.visible

static func terminal(parent:Node3D)->Terminal:
	var g:=Terminal.new()
	g.name="IssuedTerminal"
	parent.add_child(g)
	var shell:=Rigid.new()
	var leds:=Rigid.new()
	var lcd:=Rigid.new()
	var red:=Rigid.new()
	# Mount and two grip loops sit against the forearm.
	shell.panel(0.,0.,-.017,.129,.074,.026,"121b21",.006)
	for x in [-.044,.044]:
		shell.loop(x,.03,.062,"1e292d")
		for edge in [-.012,.012]:
			shell.loop(x+edge,.00145,.0626,"495351")
		shell.panel(x,0.,-.012,.031,.092,.028,"1d272a",.004)
		for i in 6:
			shell.panel(x+.005*(i-2.5),0.,-.016,.001,.093,.024,"384348")
	shell.panel(0.,0.,-.002,.151,.084,.022,"172127",.009)
	shell.panel(0.,0.,.0075,.144,.08,.006,"687576",.008)
	shell.panel(0.,0.,.01,.141,.077,.004,"253239",.006)
	shell.panel(0.,0.,.0118,.124,.071,.001,"131a20",.003)
	shell.panel(0.,0.,.0121,.12,.068,.0004,"57636b",.0025)
	for s in [-1.,1.]:
		for v in [-1.,1.]:
			shell.bolt(.065*s,.031*v,.012,.00275)
			shell.panel(.047*s,.036*v,.01206,.023,.00055,0,"556162")
			shell.panel(.032*s,.036*v,.01206,.004,.00055,0,"7a807c")
		shell.panel(.075*s,0,.001,.004,.05,.02,"111c23",.001)
		for i in 7:shell.panel(.075*s,.006*(i-3),.001,.005,.002,.021,"344047")
	for i in 3:
		var x:=-.03+.03*i
		shell.panel(x,.043,.0,.024,.005,.012,"975729" if i==2 else "344247",.002)
		for j in 7:
			shell.panel(x+.0027*(j-3),.043,.0,.001,.0053,.0121,"c79758" if i==2 else "606869")
	for i in 8:
		shell.panel(-.065,.0039*(i-3.5),.0121,.0052,.00225,0,"0d1820",.0007)
		shell.panel(-.065,.0039*(i-3.5)-.00103,.0122,.004,.00037,0,"647277")
	lcd.panel(0,0,.0124,.119,.067,0.,"061019",.002)
	for i in 21:lcd.panel(0,.003*(i-10),.01245,.112,.00023,0,"11202a")
	for i in 12:lcd.panel(.009*(i-5.5),0,.01246,.00024,.061,0.,"142733")
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			leds.panel(x*.052,y*.029,.01252,.007,.00075,0,"648b96")
			leds.panel(x*.055,y*.026,.01252,.00075,.006,0,"648b96")
	leds.panel(.069,.014,.0125,.002,.007,0,"eb5f39")
	leds.panel(.069,.005,.0125,.002,.006,0,"87ded0")
	leds.panel(0,-.002,.0125,.084,.0007,0,"41656d")
	leds.panel(0,.026,.0125,.034,.0007,0,"5f858a")
	# Signal strength and biometric trace sit to either side of the name.
	for i in 4:
		var h:=.0016+.00135*i
		leds.panel(.039+i*.00255,.009+h*.5,.01256,.0015,h,0,"7bc4bf" if i<3 else "3c686f")
	var vital:=Rigid.new()
	var trace:=[0.,.0,.001,-.001,.006,-.003,.0,.0,.0]
	for i in 8:
		var x:=-.051+.002*i
		vital.strip(Vector3(x,trace[i],.0126),Vector3(x+.002,trace[i+1],.0126),.00068,Color("91cdc3"))
	g.monitor=vital.spawn(g,true)
	g.monitor.position.y=.011
	red.panel(-.043,.011,.0126,.016,.00074,0,"ed6842")
	red.panel(0,-.027,.01256,.034,.00078,0,"dc5e43")
	for side in [-1.,1.]:
		for j in 3:
			red.panel(side*(.044+.0028*j),-.013,.01256,.0016,.0054-.00135*j,0,"c65037")
		for j in 13:
			leds.panel(side*(.022+.002*j),.026,.01255,.00062,.0015 if j%4==0 else .00085,0,"51737a")
	_label(g,"许棠",69,.013,COLD)
	_label(g,"死亡确认",63,-.013,ALARM)
	g.alarm=g.get_child(-1)
	g.carrier=red.spawn(g,true)
	shell.spawn(g)
	lcd.spawn(g,true)
	leds.spawn(g,true)
	return g

static func socket(parent:Node3D)->MeshInstance3D:
	var shell:=Rigid.new()
	shell.panel(.0,.0,-.003,.037,.044,.018,"162226",.007)
	shell.disk(.0,.0,.006,.031,.007,"798588",12)
	shell.disk(.0,.0,.01,.026,.008,"343e42",16)
	shell.disk(.0,.0,.014,.022,.009,"141c21",20)
	shell.disk(.0,.0,.018,.014,.006,"a27a57",12)
	shell.disk(.0,.0,.021,.011,.003,"111b23",16)
	var part:=shell.spawn(parent,false,.44)
	part.name="PressureSocket"
	return part

static func earpiece(parent:Node3D)->Node3D:
	var g:=Node3D.new()
	g.name="Receiver"
	parent.add_child(g)
	var shell:=Rigid.new()
	var lamps:=Rigid.new()
	# Padded ear seal, anodised outer keeper and moulded inner frame.
	shell.disk(0.,.004,-.017,.071,.019,"10191f",28)
	shell.disk(0.,.004,-.018,.064,.019,"27343b",28)
	shell.disk(0.,.004,-.018,.048,.020,"0c141a",28)
	shell.panel(0,0,-.009,.069,.1,.018,"14191e",.014)
	shell.panel(0,0,.001,.065,.097,.011,"6a787e",.013)
	shell.panel(0,0,.004,.063,.094,.009,"15242c",.011)
	shell.panel(0,0,.006,.060,.091,.009,"31404a",.011)
	shell.panel(0,-.048,0,.021,.021,.016,"111718",.003)
	for y in [-.056,-.051,-.046]:
		shell.panel(0,y,.001,.023,.003,.018,"535a55",.001)
	for s in [-1.,1.]:
		shell.panel(.032*s,-.012,-.004,.007,.044,.02,"18242e",.003)
		for j in 6:shell.panel(.033*s,.005*j-.023,.0,.007,.002,.015,"425057",.0006)
		for v in [-1.,1.]:shell.bolt(.019*s,.036*v,.011,.00247)
		shell.panel(.016*s,-.026,.0106,.008,.0012,0,"987459")
	shell.disk(0,.002,.012,.056,.008,"131b21",32)
	shell.disk(0,.002,.016,.052,.004,"778683",32)
	shell.disk(0,.002,.018,.049,.004,"2a373a",32)
	shell.disk(0,.002,.02,.044,.002,"111920",32)
	for j in 32:
		var angle:=float(j)*TAU/32.
		shell.disk(.0232*cos(angle),.002+.0232*sin(angle),.0201,.00103,.0,"687472",10)
	for j in 11:
		var v:=float(j-5)/5.
		var w:=.0378*sqrt(1.-.728*v*v)
		var y:=.002+.0032*(j-5)
		shell.panel(0.,y,.0214,w,.00157,.0018,"4d5d63",.00064)
		shell.panel(0.,y+.00051,.02232,w-.0014,.00029,.0,"7f8c8c")
	shell.panel(0,.036,.011,.025,.009,.003,"10191f",.002)
	for j in 5:
		var x:=.0042*(j-2)
		shell.panel(x,.036,.0126,.0032,.004,.0,"383831",.0005)
		lamps.panel(x,.036,.013,.0032,.004,0.,"ff7e48" if j>2 else "ffe790",.0005)
	shell.spawn(g)
	lamps.spawn(g,true).name="Signal"
	return g

## The main lead and socket stub use the same shader and the same break
## point. A small strip of extra topology becomes three real copper strands.
class Lead extends MeshInstance3D:
	const Flex=preload("res://shots/field_flex.gdshader")
	var mat:=ShaderMaterial.new()
	var tip:=Vector3.ZERO

	func build(quality:int,stub:=false)->void:
		var n:int=[16,20,24,32][quality] if stub else [54,81,108,144][quality]
		var sides:int=[5,6,8,10][quality]
		var ring:=PackedVector3Array()
		var coords:=PackedVector2Array()
		var tri:=PackedInt32Array()
		for strand in (1 if quality==0 else 4):
			var first:=ring.size()
			var length:=n if strand==0 else 5
			for i in length+1:
				var along:=float(i)/length
				var u:=along if strand==0 else lerpf(.921,1.,along)
				for j in sides:
					var d:=Vector2.from_angle(float(j)*TAU/sides)
					ring.push_back(Vector3(d.x,d.y,strand))
					coords.push_back(Vector2(u,along))
					if i==length:continue
					var a:=first+i*sides+j
					var b:=first+i*sides+(j+1)%sides
					tri.append_array([a,a+sides,b,b,a+sides,b+sides])
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=ring
		arrays[Mesh.ARRAY_TEX_UV]=coords
		arrays[Mesh.ARRAY_INDEX]=tri
		var data:=ArrayMesh.new()
		data.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh=data
		mat.shader=Flex
		mat.set_shader_parameter("thickness",.0038 if stub else .0043)
		mat.set_shader_parameter("stub",stub)
		material_override=mat
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb=AABB(Vector3(-1.,-1.,-1.),Vector3(2.,2.,2.))

	func cable(start:Vector3,end:Vector3,arc:Vector3,t:float,tear:float)->void:
		tip=end
		visible=start.distance_to(end)>.002
		if not visible:return
		global_position=start
		mat.set_shader_parameter("tail",end-start)
		mat.set_shader_parameter("sag",arc)
		mat.set_shader_parameter("spin",t)
		mat.set_shader_parameter("separation",tear)

## Brief impact sparks and a fast fading trace. Driven by local shot time,
## independent of simulation FPS, with no RNG state or engine particles.
class Glint extends MeshInstance3D:
	var live:=ImmediateMesh.new()
	var tint:=StandardMaterial3D.new()
	var lamp:=OmniLight3D.new()
	var count:=11
	var reduced:=false

	func build(quiet:bool,quality:int)->void:
		count=7 if quality==0 else 13
		reduced=quiet
		mesh=live
		tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		tint.vertex_color_use_as_albedo=true
		tint.vertex_color_is_srgb=true
		tint.cull_mode=BaseMaterial3D.CULL_DISABLED
		tint.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material_override=tint
		cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.light_color=Color("ffc777")
		lamp.omni_range=1.5
		add_child(lamp)
		visible=false

	func _stroke(a:Vector3,b:Vector3,w:float,col:Color,eye:Vector3)->void:
		var d:=(b-a).cross(eye-a).normalized()*w
		live.surface_set_color(col)
		for p in [a-d,b-d,a+d,a+d,b-d,b+d]:live.surface_add_vertex(p)

	func short_circuit(end:Vector3,eye:Vector3,t:float,strength:float)->void:
		visible=t>=.0 and t<.32
		if not visible:return
		var fade:=1.-smoothstep(.012,.1,t)
		var radius:=.016*strength
		lamp.position=end
		lamp.light_energy=fade*strength*(.46 if reduced else 1.7)
		lamp.omni_range=1.75*strength
		live.clear_surfaces()
		live.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in count:
			var yaw:=2.39996323*i
			var v:=Vector3(cos(yaw),.5+1.3*sin(yaw*1.71),sin(yaw))
			v*=strength*(3.+1.4*cos(yaw*2.41))
			var t0:=t
			var t1:=maxf(.0,t-.021-.015*cos(yaw*3.151))
			var a:=end+v*t0+Vector3.DOWN*5.*t0*t0
			var b:=end+v*t1+Vector3.DOWN*5.*t1*t1
			var c:=Color("ffb575",1.-smoothstep(.036,.19+.12*sin(yaw)*sin(yaw),t))
			if t0<.001:b=end+v*.012
			_stroke(a,b,radius*.25,c,eye)
		live.surface_end()

	# A short shutter streak lets the deliberate miss read even on a small
	# display. Smoke, ejecta and brass still use the normal ballistic effects.
	func trace(start:Vector3,end:Vector3,eye:Vector3,age:float)->void:
		visible=age>=0. and age<.071
		if not visible:return
		lamp.light_energy=.0
		var fade:=(1.-smoothstep(.009,.071,age))*(.57 if reduced else .92)
		var origin:=start.lerp(end,.035+.294*smoothstep(0.,.07,age))
		var tip:=end.lerp(origin,.024)
		live.clear_surfaces()
		live.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_stroke(origin,tip,.018,Color("ff8e4c",fade*.18),eye)
		_stroke(origin,tip,.0048,Color("ffda9a",fade),eye)
		live.surface_end()

## The insert hand has its own close-up rig. This stitched edge follows the
## tactical glove's convex metacarpal surface on the regular character.
static func torn_glove(parent:Node3D)->MeshInstance3D:
	var split:=Rigid.new()
	var a:=Vector2(-.0315,.0685)
	var b:=Vector2(.027,.0303)
	var normal:=Vector2(.546,.838)
	for j in 18:
		var u:=float(j)/18.
		var v:=float(j+1)/18.
		var pa:=a.lerp(b,u)+normal*.00056*sin(j*2.23)
		var pb:=a.lerp(b,v)+normal*.00056*sin((j+1)*2.23)
		var p:=_glove_surface(pa)
		var q:=_glove_surface(pb)
		var taper:=.34+.66*maxf(0.,sin((u+.027)*PI))
		var edge:=Vector3.BACK*.00032
		split.strip(p,q,.009*taper,Color("18161b"))
		split.strip(p+edge,q+edge,.0061*taper,Color("9f4a37"))
		split.strip(p+edge*2.,q+edge*2.,.0044*taper,Color("652526"))
		split.strip(p+edge*3.,q+edge*3.,.0017*taper,Color("3d1719"))
		if j%3!=0:
			var fray:=Vector3(normal.x,normal.y,.0)*(.0037 if j%2 else -.0037)
			split.strip(p+fray,q+fray*.81+edge,.00079,Color("868075"))
	var mesh:=split.spawn(parent,false,.08)
	mesh.name="TornGlove"
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

static func _glove_surface(pt:Vector2)->Vector3:
	var y:=pt.y
	var x:=pt.x
	var crown:=.0225+.0026*exp(-pow((y-.045)*55.,2.))
	var width:=.0365+.007*smoothstep(.028,.069,y)
	var z:=crown*pow(maxf(.001,1.-pow(absf(x)/width,2.49)),.40)
	z+=.004*clampf(-x/.024,.0,1.)
	return Vector3(x,y,z+.0011)

static func earbud(parent:Node3D)->Node3D:
	var n:=Node3D.new()
	n.name="Transducer"
	parent.add_child(n)
	var hardware:=Rigid.new()
	hardware.disk(.0,.0,-.004,.032,.013,"19212b")
	hardware.disk(.0,.0,.003,.027,.01,"65727a")
	hardware.disk(.0,.0,.009,.023,.004,"142127")
	hardware.disk(.0,.0,.011,.019,.003,"45545a")
	hardware.disk(.0,.0,.012,.017,.0017,"252e36")
	for j in 13:
		var phi:=j*.449
		hardware.disk(.012*cos(phi),.012*sin(phi),.0084,.0016,.0,"253037",10)
	hardware.panel(.003,-.014,.0,.012,.033,.012,"1d282c",.004)
	hardware.strip(Vector3(-.002,-.021,.008),Vector3(-.017,-.033,.009),.004,Color("22292f"))
	hardware.spawn(n)
	var led:=Rigid.new()
	led.panel(0,0,.013,.012,.0017,0,"a8e0d2")
	led.spawn(n,true)
	return n

## A soft contact footprint keeps the cast grounded on the low preset, where
## the directional shadow map is disabled. The long axis follows each shoe.
class Footprint extends Node3D:
	var base:MeshInstance3D
	var left:MeshInstance3D
	var right:MeshInstance3D

	func build()->void:
		var v:=PackedVector3Array()
		var c:=PackedColorArray()
		var ids:=PackedInt32Array()
		const COUNTS:=16
		const RADII:=[0.,.28,.6,.85,1.]
		const VALUES:=[.574,.445,.226,.051,.0]
		for i in RADII.size():
			for j in COUNTS:
				var a:=TAU*j/COUNTS
				v.push_back(Vector3(cos(a),0,sin(a))*RADII[i])
				c.push_back(Color(.019,.028,.034,VALUES[i]))
				if i==0:continue
				var h:=(i-1)*COUNTS+j
				var k:=(i-1)*COUNTS+posmod(j+1,COUNTS)
				ids.append_array([h,h+COUNTS,k,k,h+COUNTS,k+COUNTS])
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_COLOR]=c
		arrays[Mesh.ARRAY_INDEX]=ids
		var shape:=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var ink:=StandardMaterial3D.new()
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.vertex_color_use_as_albedo=true
		ink.cull_mode=BaseMaterial3D.CULL_DISABLED
		ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.albedo_color=Color(1,1,1,.673)
		shape.surface_set_material(0,ink)
		for i in 3:
			var patch:=MeshInstance3D.new()
			patch.mesh=shape
			patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(patch)
		base=get_child(0)
		left=get_child(1)
		right=get_child(2)

	func _place(ellipse:MeshInstance3D,where:Vector3,w:float,d:float,yaw:float)->void:
		ellipse.transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(w,1,d)),Vector3(where.x,.014,where.z))

	func attach(actor,supine:bool)->void:
		visible=actor.visible
		if not visible:return
		var yaw:float=actor.rotation.y
		if supine:
			_place(base,actor.position,.489,1.06,yaw)
			_place(left,actor.point("head"),.268,.296,yaw)
			_place(right,actor.point("chest"),.438,.638,yaw)
			return
		_place(base,actor.point("hip"),.447,.48,yaw)
		for i in 2:
			var foot:Vector3=actor.point("foot_l" if i==0 else "foot_r")
			var knee:Vector3=actor.point("knee_l" if i==0 else "knee_r")
			var radius:=1.-.83*smoothstep(.12,.435,foot.y)
			if knee.y<.21:
				_place(right if i else left,foot.lerp(knee,.49),.181,.397,yaw)
			else:
				_place(right if i else left,foot-.049*actor.basis.z,.131*radius,.222*radius,yaw)

## Paint flakes on the concrete barrier, left behind when the tracer fades.
static func spall(parent:Node3D)->MeshInstance3D:
	var face:=Rigid.new()
	for i in 13:
		var d:=Vector2.from_angle(2.399*i)
		var outer:=.047+.031*cos(1.224*i)
		var u:=Vector3(d.x,d.y,.0)
		var a:=u*.01
		var b:=u*outer
		face.strip(a,b,.006,Color("665e53"))
		face.disk(b.x,b.y,.00015,.004+.002*absf(d.y),0.,"cac2b2")
	face.disk(0.,0.,.00041,.061,.0,"92897b")
	face.disk(-.004,.003,.00067,.046,.0,"433f3b")
	face.disk(.004,.004,.00092,.023,.0,"151f25")
	return face.spawn(parent)
