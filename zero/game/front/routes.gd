## Nine physically surveyed routes. Keep builders out of the boot path on Web.
extends RefCounted
const IDS:=["runway","span","market","freight","garden","radar","pilotage","foreshore","whitecap"]
const TITLES:=["货运机场","潮汐大桥","旧城早市","北楼车辆段","海堤温室","海岬雷达站","引航楼","岬湾公路","白塔渡场"]
const FIRST:=14
const LAST:=22
# Numeric IDs survive content updates. Only this list determines play order.
const ORDER:=[14,20,15,16,17,18,21,22,19]
const FINALE:=19
const SET_KEY:="battle9_%d"
static func after(site:int)->int:
	var offset:=ORDER.find(site)
	return -1 if offset<0 or offset+1>=ORDER.size() else ORDER[offset+1]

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

# Field meshes and their original survey are cached across retries. Never
# remove the shutter from the shared plan or a retry will start unlocked.
static func opened_market(survey:Dictionary)->Dictionary:
	assert(survey.get("shutter",false) and survey.blocks.back().get("movable",false))
	var out:=survey.duplicate()
	out.blocks=survey.blocks.slice(0,survey.blocks.size()-1)
	out.shutter=false
	return out

const SCORE:=["apron","causeway","arcade","depot","sea_wall","mast","sweep","advance","last_boat"]
const REST:=["quay","rain","memory","shaft","discharge","hollow","rain","discharge","quay"]
