## Six exterior locations plus six separately surveyed bunker sectors.
## Lengths in metres, points (x,z), the approach is towards negative Z.
extends RefCounted

const Rear=preload("res://world/rear.gd")
const Outer=preload("res://world/outer_routes.gd")
const SECTORS:=[
	preload("res://world/lockport.gd"),
	preload("res://world/storeline.gd"),
	preload("res://world/shaft_atrium.gd"),
	preload("res://world/cistern.gd"),
	preload("res://world/ringhall.gd"),
	preload("res://world/innerlab.gd"),
]
const NAMES := ["港北检查站", "七号转运仓", "干船坞", "高架泵站", "北楼连廊", "值勤室"]
const WIDTH := [10.5, 10.5, 11., 10., 9.5, 10.]
const INNER := ["潮闸码头", "七号转运廊", "装卸井大厅", "下层泵站", "内环走廊", "密室前厅"]
# x, z, width, depth, height, architectural use.
const SURVEY := [
	[
		[-4.,.2, 3.4,.8,1.04,"road"], [5.,-.6, 3.4,.8,1.04,"road"],
		[6.,-6., 3.6,3.4,3.05,"booth"], [-3.,-6.25, 3.,.85,1.04,"road"],
		[-7.,-11.8, 2.6,5.,2.73,"container"], [3.4,-14., 3.6,.85,1.04,"road"],
		[-3.3,-19., 4.2,.85,1.04,"road"], [6.,-20.5, 2.2,2.15,1.17,"case"],
	],
	[
		[-4.3,-.7, 5.7,2.5,2.72,"container"], [5.,-1., 3.1,1.55,1.16,"case"],
		[6.,-7., 4.,3.2,3.9,"vent"], [-3.4,-7., 2.3,1.4,1.16,"case"],
		[-7.,-12.5, 2.48,5.8,2.72,"container"], [4.85,-12.9, 2.05,1.38,1.16,"case"],
		[4.,-18.4, 5.1,2.5,2.72,"container"], [-4.55,-19., 3.3,1.6,1.16,"case"],
	],
	[
		[3.4,.15, 3.4,1.36,1.15,"case"], [-6.8,-3., 2.5,5.7,2.72,"container"],
		[-2.85,-6.1, 2.9,.88,1.02,"road"], [6.,-8., 3.4,2.75,2.44,"winch"],
		[-5.8,-13., 3.6,2.75,2.44,"winch"], [3.65,-14.6, 3.9,1.3,1.15,"case"],
		[-3.1,-18.9, 3.25,1.5,1.15,"case"], [7.6,-20.5, 2.5,5.6,2.72,"container"],
	],
	[
		[5.4,-.9, 3.,2.,2.45,"panel"], [-4.8,-.3, 4.8,1.4,1.1,"duct"],
		[-4.65,-6.4, 2.35,2.4,3.2,"pump"], [3.85,-5.6, 4.1,1.35,1.1,"duct"],
		[5.2,-11.7, 2.35,2.4,3.2,"pump"], [-5.35,-13.5, 3.2,1.5,1.1,"duct"],
		[-3.8,-18.85, 3.1,2.,2.45,"panel"], [4.1,-18.95, 5.1,1.35,1.1,"duct"],
	],
	[
		[-4.4,.1, 4.8,1.2,1.12,"planter"], [4.95,-.85, 2.8,1.3,1.1,"case"],
		[3.5,-5.7, 2.1,2.25,8.95,"pillar"], [-4.55,-7.2, 3.45,1.2,1.12,"planter"],
		[-5.7,-12., 2.1,2.25,8.95,"pillar"], [4.9,-12., 3.3,1.2,1.12,"planter"],
		[3.5,-17.8, 2.1,2.25,8.95,"pillar"], [-4.65,-18.9, 3.5,1.2,1.12,"planter"],
	],
	[
		[4.5,-.5, 4.1,1.1,1.18,"console"], [-4.85,-.3, 3.95,1.1,1.18,"console"],
		[-5.7,-6.9, 2.15,3.,2.55,"rack"], [4.9,-6.85, 3.,1.1,1.18,"console"],
		[5.95,-13.7, 2.15,3.,2.55,"rack"], [-5.4,-13.9, 3.,1.1,1.18,"console"],
		[-4.5,-19., 4.1,1.1,1.18,"console"], [4.85,-19.2, 3.95,1.1,1.18,"console"],
	],
]

# Customs control. Each of the three transverse corridors contains a
# traversable slit. Either badge reader opens the same rear shutter.
const YARD := [
	[-5.55, .15, 5.55, 2.42, 2.72, "container"], [3.95,.23,4.1,1.,1.04,"road"],
	[8.56,-4.71, 2.62,5.67,2.72,"container"],[-2.78,-6.24,3.49,1.55,1.16,"case"],
	[-9.14,-8.85,2.94,3.22,3.05,"booth"],[3.12,-9.28,5.35,2.38,2.72,"container"],
	[-5.43,-13.41,4.38,1.1,1.04,"road"],[7.82,-14.28,3.37,1.62,1.16,"case"],
	[-8.19,-19.4,3.38,1.53,1.16,"case"],[-1.45,-18.19,2.4,5.8,2.72,"container"],
	[5.0,-19.3,4.05,.95,1.04,"road"],[9.39,-23.13,2.51,5.68,2.72,"container"],
	[-5.55,-24.45,5.66,2.46,2.72,"container"],[2.14,-25.3,3.21,1.5,1.16,"case"],
	[-9.31,-29.06,3.04,1.,1.04,"road"],[-1.04,-30.63,4.55,1.02,1.04,"road"],
	[7.67,-31.5,3.36,1.61,1.16,"case"],[3.29,-35.86,2.5,5.47,2.72,"container"],
	[-6.06,-35.24,3.24,3.54,3.05,"booth"],[-10.26,-39.47,2.72,1.44,1.16,"case"],
	[-.94,-40.59,3.42,1.69,1.16,"case"],[8.48,-40.81,3.44,.93,1.04,"road"],
	[-5.65,-45.41,5.74,2.48,2.72,"container"],[5.72,-45.28,4.31,1.12,1.04,"road"],
]
static func inspection()->Dictionary:
	var blocks:Array[Dictionary]=[]
	for spec in YARD:
		var size:=Vector2(spec[2],spec[3])
		blocks.append({"rect":Rect2(Vector2(spec[0],spec[1])-size*.5,size),"h":spec[4],"type":spec[5]})
	var spots:Array[Vector3]=[Vector3(.3,0.,-3.56),Vector3(-7.81,0.,-16.3),Vector3(5.1,0.,-23.1),
		Vector3(-4.,0.,-32.58),Vector3(.0,0.,-43.11)]
	var yard:={"bounds":Rect2(-13.,-50.,26.,60.),"blocks":blocks,"spawn":Vector3(0.,0.,4.),
		"spots":spots,"exit":Vector3(.0,.0,-48.97),"name":"海关查验场","deck":0,"second":false,
		"stealth":true,"impact_bounds":Rect2(-16.,-54.,32.,64.)}
	yard.fenders=Rear.survey(yard)
	return yard

static func map(index:int) -> Dictionary:
	if index==13:return inspection()
	var deck:=posmod(index,6)
	var spec:Dictionary=SECTORS[deck].plan() if index>=6 else {}
	var radius:float=WIDTH[deck]
	var bounds:Rect2=spec.get("bounds",Rect2(-radius,-26.,2.*radius,32.))
	bounds.end.y=Rear.FENDER_Z[index]
	var blocks:Array[Dictionary]=[]
	var rows:Array=spec.get("rows",SURVEY[deck])
	if index<6:rows=rows+Outer.rows(index)
	for b in rows:
		var size:=Vector2(b[2],b[3])
		blocks.append({"rect":Rect2(Vector2(b[0],b[1])-.5*size,size),"h":b[4],"type":b[5]})
	var spots:Array[Vector3]=[]
	# Pick nearest free berth to each mark. Keep a broad shoulder clearance.
	var marks:Array=[[.15,-3.6],[-4.,-4.],[6.9,-4.05],[-6.85,-9.],[3.,-10.],[0.,-11.],[-2.5,-14.4],[7.2,-15.],[-7.75,-17.1],[.08,-18.7],[4.4,-22.],[-4.1,-22.5]]
	# Extra deep positions are only needed for direct firefight simulators.
	# The campaign uses the authored patrol starts in each inner sector.
	if index>=6:marks.append_array([[4.,-26.],[-3.7,-26.25],[.0,-29.],[.9,-32.5],[-6.2,-33.],[5.2,-36.],[-5.,-36.25]])
	for row in marks:
		if spots.size()>=12:break
		var mark:=Vector2(row[0],row[1])
		for dx in [0.,-1.,1.,-2.,2.,-3.,3.,-4.,4.,-5.,5.,-6.,6.]:
			var pos:=mark+Vector2(dx,0.)
			if not bounds.grow(-1.13).has_point(pos):continue
			var free:=true
			for b in blocks:
				if b.rect.grow(1.06).has_point(pos):free=false;break
			if not free:continue
			var berth:=Vector3(pos.x,0.,pos.y)
			for prior in spots:
				if prior.distance_to(berth)<2.35:free=false;break
			if free:
				spots.append(berth)
				break
	var gate_x:=float(spec.get("gate_x",.0))
	var console:bool=index in [7,8,9,11]
	var goal:=Vector3(gate_x-(1.43 if console else .0),.0,bounds.position.y+(.96 if console else .81))
	var result:={"bounds":bounds,"blocks":blocks,"spawn":spec.get("spawn",Vector3(0.,0.,4.)),"spots":spots,
		"exit":goal,"gate_x":gate_x,"name":INNER[deck] if index>=6 else NAMES[deck],"deck":deck,"second":index>=6}
	if index<6:result.cam_y=[3.71,6.94,7.04,5.36,7.04,5.03][index]
	if index>=6:
		result.merge(spec)
		result.sector=true
		result.wall_z=Rear.SECTOR_WALL_Z[deck]
		result.impact_bounds=Rect2(-16.,bounds.position.y-2.,32.,16.-bounds.position.y)
	if index==10:result.cam_y=4.56 # Intake gallery crossbeams start at 4.89 m.
	result.fenders=Rear.survey(result)
	return result
