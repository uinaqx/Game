## The waterline shares the floating booms and firing aprons with DeckView.
## Each metre stores the closest obstruction's station, left and right limits
## of clear water, and half length. Nearest lookup only, no float filtering.
extends RefCounted

const LENGTH:=1152
const SPACING:=[1.6,1.,.64,.4]
var _layout:=Image.create_empty(LENGTH,3,false,Image.FORMAT_RGBAF)
var _step:=1.
var _history:=PackedVector2Array()
var _last_course:=-999.

func mark(station:float,port:float,starboard:float,depth:float)->void:
	# Stop before the next obstruction's contact zone. Extended rectangles
	# on the same side meet where the two shore guards share a platform.
	var span:=ceili(depth)+10
	for i in range(maxi(0,roundi(station)-span),mini(LENGTH,roundi(station)+span+1)):
		var old:=_layout.get_pixel(i,0)
		if old.a>0. and absf(i-old.r)-old.a<absf(i-station)-depth:continue
		_layout.set_pixel(i,0,Color(station,port,starboard,depth))

func cargo(station:float,paint:Color,left:Vector2,right:Vector2)->void:
	var i:=roundi(station)
	_layout.set_pixel(i,1,paint)
	_layout.set_pixel(i,2,Color(left.x,left.y,right.x,right.y))

func bind(material:ShaderMaterial)->void:
	material.set_shader_parameter(&"shore_plan",ImageTexture.create_from_image(_layout))

func surface(quality:int)->PlaneMesh:
	# Keep the centre dense. The vertex shader stretches the outer rows
	# to the horizon. Snap in whole cells so the near waves don't swim.
	_step=SPACING[quality]
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(64.,80.)
	mesh.subdivide_width=roundi(mesh.size.x/_step)-1
	mesh.subdivide_depth=roundi(mesh.size.y/_step)-1
	return mesh

func anchor(p:Vector3)->Vector3:
	return Vector3(snappedf(p.x,_step),.0,snappedf(p.z-15.,_step))

func trail(course:float,x:float,steering:float)->Vector3:
	# Every half metre, retain the lateral position of the actual transom.
	# Sampling by distance keeps wake curvature independent of frame rate.
	var stern:=x-2.67*sin(.373*steering)
	if absf(course-_last_course)>5. or course<_last_course:
		_history.clear()
	if _history.is_empty() or course-_history[-1].x>=.5:
		_history.append(Vector2(course,stern))
	while _history.size()>2 and _history[1].x<course-10.:
		_history.remove_at(0)
	_last_course=course
	var offsets:=Vector3.ZERO
	var k:=_history.size()-1
	for j in 3:
		var sample:=course-3.*(j+1)
		while k>0 and _history[k].x>sample:k-=1
		var a:=_history[k]
		var b:=_history[k+1] if k+1<_history.size() else Vector2(course,stern)
		var f:=clampf((sample-a.x)/maxf(.001,b.x-a.x),.0,1.)
		offsets[j]=lerpf(a.y,b.y,f)-stern
	return offsets
