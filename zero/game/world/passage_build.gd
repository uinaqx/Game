## Static parts for the tower and the infirmary-to-berth walk. Each builder
## owns its arrays. A worker may generate these, but only the main thread
## uploads meshes. The web template can budget the very same list per frame.
extends RefCounted
const TravelSurface=preload("res://world/travel_surface.gd")
const Kit=preload("res://world/passage_clinic.gd")
const Boat=preload("res://crossing/skiff_rhib.gd")
const Port=preload("res://crossing/skiff_port.gd")

var kit:=Kit.new()
var meshes:Dictionary={}
var _parts:Array[String]=[]
var _data:Array=[]
var _trees:Array[TriangleMesh]=[]
var _built:=0
var _installed:=0
var _quay:bool
var _quality:int
var _port:Port
var _boat:Boat

func _init(medical:bool,tier:int)->void:
	_quay=medical
	_quality=tier
	if medical:
		_parts.assign(["medical","duty_station","landing","launch_walk","bearings","lift","hull"])
		_port=Port.new(0)
		_boat=Boat.new(tier)
	else:_parts.assign(["tower","pump_walks"])
	_parts.append_array(["left","right"])

func _collect()->void:
	var part:=_parts[_built]
	var painter=kit
	if part=="hull":painter=_boat
	elif part in ["lift","bearings"]:painter=_port
	# Only the named surface is intercepted. The same methods are used to
	# construct the hull and bridge on the subsequent playable boat trip.
	painter.stage_surface=true
	if part in ["left","right"]:kit.slider(_quay,1. if part=="left" else -1.)
	else:painter.call(part)
	painter.stage_surface=false
	assert(painter.staged.size()==Mesh.ARRAY_MAX)
	var data:Array=painter.staged
	_data.append(data)
	_trees.append(TravelSurface.build(data[Mesh.ARRAY_VERTEX],data[Mesh.ARRAY_INDEX]))
	painter.staged=[]
	_built+=1

func prepare()->RefCounted:
	while _built<_parts.size():_collect()
	return self

func upload_one()->bool:
	if _installed>=_parts.size():return true
	if _installed>=_built:
		_collect()
		return false
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_data[_installed])
	TravelSurface.attach(mesh,_trees[_installed])
	meshes[_parts[_installed]]=mesh
	_trees[_installed]=null
	_data[_installed]=null
	_installed+=1
	return _installed==_parts.size()

func fraction()->float:
	return float(_built+_installed)/(2*_parts.size())

func finish(medical:bool,tier:int)->void:
	assert(_quay==medical and tier==_quality)
	while not upload_one():pass
