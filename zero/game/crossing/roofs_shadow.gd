## Orthographic light depth for fixed architecture. One texel stores the
## highest elevation on a ray. From the bases upward, each new section can
## overwrite the previous one without depth reads or a viewport pass.
extends RefCounted
const LOW:=-28.
const STEP:=.375
const SUN_SLOPE:=Vector2(-.91,1.12)
const ORIGIN:=Vector2(-80.,-360.)
const SPAN:=Vector2(160.,416.)
var layers:Array[Array]=[]
var density:int

func _init(quality:int):
	density=[0,2,4,6][quality]
	if density:
		for i in 256:layers.append([])

func block(center:Vector3,size:Vector3)->void:
	if not density:return
	var p:=(Vector2(center.x,center.z)-Vector2(size.x,size.z)*.5-ORIGIN)*density
	var dims:=Vector2i((Vector2(size.x,size.z)*density).ceil())
	var start:=maxi(1,roundi((center.y-size.y*.5-LOW)/STEP))
	var end:=mini(255,roundi((center.y+size.y*.5-LOW)/STEP))
	for i in range(start,end+1):
		var uv:=Vector2i((p+SUN_SLOPE*((LOW+i*STEP)*density)).round())
		var rect:=Rect2i(uv,dims)
		if i==end:
			layers[i].append(rect)
		else:
			# Adjacent sections overlap. Keep only the exposed two sides.
			var border:=ceili(STEP*density*SUN_SLOPE.y)
			layers[i].append(Rect2i(uv.x,uv.y,dims.x,mini(dims.y,border)))
			if dims.y>border:
				var w:=mini(dims.x,border)
				layers[i].append(Rect2i(uv.x+dims.x-w,uv.y+border,w,dims.y-border))

func bake(material:ShaderMaterial)->void:
	if not density:return
	var image:=Image.create_empty(int(SPAN.x)*density,int(SPAN.y)*density,false,Image.FORMAT_L8)
	var bounds:=Rect2i(Vector2i.ZERO,image.get_size())
	for i in layers.size():
		var v:=float(i)/255.
		var depth:=Color(v,v,v)
		for rect:Rect2i in layers[i]:
			var clip:=bounds.intersection(rect)
			if clip.has_area():image.fill_rect(clip,depth)
	material.set_shader_parameter("pier_depth",ImageTexture.create_from_image(image))
	material.set_shader_parameter("pier_rect",Vector4(ORIGIN.x,ORIGIN.y,1./SPAN.x,1./SPAN.y))
	material.set_shader_parameter("pier_ray",Vector4(SUN_SLOPE.x,SUN_SLOPE.y,LOW,STEP*255.))
	layers.clear()
