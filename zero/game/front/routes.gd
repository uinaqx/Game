## Six physically surveyed routes. Keep builders out of the boot path on Web.
extends RefCounted
const IDS:=["runway","span","market","freight","garden","radar"]
const TITLES:=["货运机场","潮汐大桥","旧城早市","北楼车辆段","海堤温室","海岬雷达站"]
const FIRST:=14
const LAST:=19
static func builder(index:int):
	assert(index>=FIRST and index<=LAST)
	var source=load("res://front/%s.gd"%IDS[index-FIRST])
	return source.new()

static func plan(index:int)->Dictionary:
	var source=load("res://front/%s.gd"%IDS[index-FIRST])
	var data:Dictionary=source.plan()
	data.impact_bounds=data.bounds
	data.gate_x=data.exit.x
	return data

const SCORE:=["apron","causeway","arcade","depot","sea_wall","mast"]
const REST:=["quay","rain","memory","shaft","discharge","hollow"]
