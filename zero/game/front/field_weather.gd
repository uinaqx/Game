## Reuse the fabric weather batch and its tier prefixes. Lighting is fixed in
## world coordinates, while the finite precipitation tile wraps past the lens.
extends "res://world/weather.gd"
const OpenAir=preload("res://front/field_weather.gdshader")
var climate:String
var field:Rect2

func start(site:int,weather:String,slab:Rect2,lamps:Array,tier:int,patterns:Array)->void:
	climate=weather
	field=slab
	setup(site,lamps,tier,patterns)
	mat.shader=OpenAir
	mat.set_shader_parameter("fine_light",tier==3)
	mat.set_shader_parameter("field",Vector4(field.position.x,field.position.y,field.end.x,field.end.y))
	mat.set_shader_parameter("speed",.78 if weather=="drizzle" else 1.27 if weather=="storm" else 1.)
	mat.set_shader_parameter("snow",weather=="snow")
	mat.set_shader_parameter("site",site)
	extra_cull_margin=16.
	custom_aabb=AABB(Vector3(field.position.x,-1.,field.position.y),Vector3(field.size.x,28.,field.size.y))

func _scatter(site:int,lamps:Array)->void:
	_rand.seed=239447+site
	for lamp in lamps:
		var color:=Color(lamp[1]) if lamp[1] is String else lamp[1] as Color
		_card(lamp[0],FX.HALO,color,lamp[2])
	var count:int={"storm":1272,"rain":724,"drizzle":432,"snow":736,"dust":232}.get(climate,88)
	var raining:=climate in ["storm","rain","drizzle"]
	for i in count:
		var point:=Vector3(_rand.randf_range(-14.,14.),.033,_rand.randf_range(-14.,14.))
		var phase:=_rand.randf()
		if raining:
			_card(point,FX.RAIN,Color("bad1da"),_rand.randf_range(.005,.011),phase)
			if i%5==0:_card(point,FX.RING,Color("b7ccd1"),_rand.randf_range(.078,.157),phase)
		else:
			point.y=_rand.randf_range(.29,6.)
			_card(point,FX.FLAKE,Color("d0dfea") if climate=="snow" else Color("f3d59c"),_rand.randf_range(.007,.024),phase)
