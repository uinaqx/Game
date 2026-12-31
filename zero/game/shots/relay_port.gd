## Tide, berths and gantries, on a moving datum outside the stationary cab.
extends Node3D
const Fabric=preload("res://world/fabric.gd")
const Surface=preload("res://shots/relay_siding.gdshader")
const Horizon=preload("res://shots/relay_harbour.gdshader")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GLOW:=Fabric.Finish.LIT
const GLASS:=Fabric.Finish.GLASS
var _sky:ShaderMaterial
var _day:=false
var _rng:=RandomNumberGenerator.new()
var _yard:=Fabric.new()

func build(dawn:bool,tier:int)->void:
	_day=dawn
	_rng.seed=192574
	_yard.layer=_yard.background
	var dome:=MeshInstance3D.new()
	var shell:=BoxMesh.new()
	shell.size=Vector3.ONE*338.
	dome.mesh=shell
	_sky=ShaderMaterial.new()
	_sky.shader=Horizon
	_sky.set_shader_parameter("cloud_atlas",preload("res://world/marine_clouds.png"))
	_sky.set_shader_parameter("quality",tier)
	_sky.set_shader_parameter("dawn",dawn)
	dome.material_override=_sky
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)
	# Three staggered distances keep the lights moving in parallax.
	for i in range(-17,18):
		var angle:=float(i)*.082
		var height:=_rng.randf_range(14.,42.)
		if _day and absi(i)<4:height=height*.237+2.15
		var size:=_rng.randf_range(6.,12.)
		var origin:=Vector3(sin(angle),0.,-cos(angle))*_rng.randf_range(91.,117.)
		_yard.push(origin,-angle)
		_yard.box(Y*height*.5,Vector3(size,height,8.),"433e53" if dawn else "1e253b",GLASS)
		_yard.box(Y*(height+1.),Vector3(size*.71,2.,6.),"2c374b")
		if i%3==0:
			_yard.box(Y*(height+4.),Vector3(.26,5.,.26),"242f38")
			_yard.box(Y*(height+6.6),Vector3(.41,.42,.41),"ff5140",GLOW)
		_yard.pop()
	for side in [-1.,1.]:
		_yard.push(Vector3(31.*side,0.,-52.),side*.22)
		_yard.box(Vector3(0,1.,-4.),Vector3(47.,2.,17.),"2c3842")
		for j in 12:
			var tint:String=["6e4443","3d6370","385166","84634d"][j%4]
			_yard.box(Vector3(-22.+j*4.,3.3,-1.),Vector3(3.9,2.6,6.2),tint)
			if j%3:
				_yard.box(Vector3(-22.+j*4.,5.95,-1.),Vector3(3.9,2.6,6.2),tint)
			_yard.box(Vector3(-22.+j*4.,1.5,4.6),Vector3(1.37,.197,.16),"ffaa44",GLOW)
		_yard.pop()
		_gantry(Vector3(16.*side,0,-38.),21.5,side)
		_gantry(Vector3(35.*side,0,-34.),28.,-side)
		if tier>0:_gantry(Vector3(18.*side,0,-58),26.,side)
	_bridge()
	var paint:=ShaderMaterial.new()
	paint.shader=Surface
	paint.set_shader_parameter("dawn",dawn)
	paint.set_shader_parameter("distant",true)
	var city:=MeshInstance3D.new()
	city.mesh=_yard.layer.mesh()
	city.material_override=paint
	city.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(city)
	_yard=null

func _gantry(origin:Vector3,height:float,side:float)->void:
	var rust:="9f4931" if _day else "693941"
	var seal:="1b3446"
	_yard.push(origin,.14*side)
	_yard.box(Vector3(2.*side,.76,0.),Vector3(12.,1.5,6.),seal)
	for s in [-1.,1.]:
		for end in [-1.,1.]:
			_yard.beam(Vector3(s*3.,1.,end*1.81),Vector3(s,height,end*1.1),.656,.65,rust)
			_yard.box(Vector3(s*1.3,height+1.,end),Vector3(.33,.28,.24),"ff793d",GLOW)
		_yard.beam(Vector3(-3.,1.2,s*1.8),Vector3(1.7,height*.65,s*1.27),.19,.21,seal)
		_yard.beam(Vector3(3.,1.2,s*1.8),Vector3(-1.7,height*.65,s*1.27),.19,.21,seal)
		_yard.beam(Vector3(-11.*side,height*.64,s),Vector3(0.,height,s),.116,.122,seal)
		_yard.beam(Vector3(6.*side,height*.64,s),Vector3(0.,height,s),.131,.142,seal)
	_yard.box(Vector3(-3.*side,height*.638,0.),Vector3(23.,1.12,2.17),rust)
	_yard.box(Vector3(4.*side,height*.715,0.),Vector3(6.,2.2,3.2),seal)
	_yard.box(Vector3(4.*side,height*.724,1.61),Vector3(4.81,.86,.09),"e2ad70",GLOW)
	for k in 4:
		_yard.box(Vector3(side*(-13.94+k*.69),height*.636,1.12),Vector3(.37,1.09,.1),"efc589")
	for k in [-.4,.4]:_yard.box(Vector3(-9.*side+k,height*.517,0.),Vector3(.083,height*.214,.1),seal)
	_yard.box(Vector3(-9.*side,height*.41,0.),Vector3(1.44,.8,1.2),rust)
	_yard.box(Vector3(-10.*side,height*.61,1.),Vector3(.68,.54,.422),"ffe5a0",GLOW)
	_yard.pop()

func _bridge()->void:
	_yard.push(Vector3(1.,.0,-69.),-.072)
	_yard.box(Vector3(0,9.,0),Vector3(98.,1.27,3.2),"202c41")
	for i in range(-24,25):
		_yard.box(Vector3(2.*i,9.57,1.62),Vector3(.251,.176,.22),"ffc171",GLOW)
	for s in [-1.,1.]:
		_yard.box(Vector3(s*20.,16.,.0),Vector3(1.95,32.,2.6),"313444")
		_yard.box(Vector3(s*20.,32.,.0),Vector3(.521,.59,.6),"ff472a",GLOW)
		for edge in [-1.,1.]:
			for j in 6:
				_yard.beam(Vector3(s*20.,31.-.856*j,.0),Vector3(s*20.+edge*(18.-j*2.48),9.6,.0),.119,.119,"616170")
	_yard.pop()

func seek(t:float,height:float)->void:
	position.y=-height
	_sky.set_shader_parameter("clock",t)
	_sky.set_shader_parameter("level",height)
