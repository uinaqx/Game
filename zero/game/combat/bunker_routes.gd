## Patrols come from the same plan as the physical wall and access doors.
extends RefCounted
const Map=preload("res://world/layout.gd")

static func route(index:int,slot:int,table:Array=[])->Array[Vector3]:
	var points:Array[Vector3]=[]
	if index<6 or index>11 or slot<0:return points
	if table.is_empty():table=Map.SECTORS[index-6].plan().patrol
	if slot>=table.size():return points
	for point in table[slot]:
		points.append(Vector3(point[0],.0,point[1]))
	return points
