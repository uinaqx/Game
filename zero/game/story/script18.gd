## Single source of truth for authored lines, including optional and retry cues.
extends RefCounted

static var _data:Dictionary={}
static func read(id:String)->Dictionary:
	if _data.is_empty():
		_data=JSON.parse_string(FileAccess.get_file_as_string("res://story/lines18.json"))
		_data.merge(JSON.parse_string(FileAccess.get_file_as_string("res://story/coast_lines.json")))
		_data.merge(JSON.parse_string(FileAccess.get_file_as_string("res://story/comic_lines.json")))
	assert(_data.has(id),"Unknown line "+id)
	return _data.get(id,{})
static func text(id:String)->String:return read(id).get("text","")
static func who(id:String)->String:return read(id).get("who","")
static func duration(id:String)->float:return read(id).get("seconds",0.)
