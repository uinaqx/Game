## Indoor street set. Positive Z is the firing line. Keep the building,
## trolley travel and collision survey in one metre-scale plan.
extends RefCounted

const FRONT:=-.54
const REAR:=14.8
const SIDE:=12.38
const ROOF:=10.3
const END:=-26.
const BACKSTOP:=-60.
const DOCK:=-16.98
const SHUTTER:=AABB(Vector3(-6.74,0.,DOCK-.12),Vector3(4.24,2.56,.12))
# The portal widens behind the checkpoint. Render the same jambs, lintel,
# bulkheads and bullet stop that the solver uses, including the open throat.
const GALLERY:=[
	["steel",Vector3(-7.27,1.705,DOCK-.5),Vector3(1.06,3.41,1.)],
	["steel",Vector3(-4.62,2.985,DOCK-.5),Vector3(4.24,.85,1.)],
	["steel",Vector3(2.65,1.705,-21.49),Vector3(10.3,3.41,9.02)],
	["concrete",Vector3(4.94,ROOF*.5,END-.2),Vector3(14.88,ROOF,.4)],
	["concrete",Vector3(-7.44,6.855,END-.2),Vector3(9.88,6.89,.4)],
	["steel",Vector3(-7.44,3.51,-39.),Vector3(9.88,.2,42.)],
	["concrete",Vector3(-2.3,1.705,-43.),Vector3(.4,3.41,34.)],
	["concrete",Vector3(-SIDE-.2,1.705,-43.),Vector3(.4,3.41,34.)],
	["steel",Vector3(-7.44,1.705,BACKSTOP-.2),Vector3(9.88,3.41,.4)],
	["concrete",Vector3(-7.44,-.14,-45.),Vector3(9.88,.28,30.)],
]
const SHOPS:=[[-7.22,-6.21,4.86,11.8],[7.1,-5.54,4.98,10.6]]
const VAN:=Vector3(4.15,0.,-15.452)
const RISER:=Vector3(1.871,.79,1.11)
# Centre x, base height, z, excursion each way, angular speed, starting phase.
const CHALLENGE:=[
	[.23,0.,-2.45,0.,0.,0.],
	[-4.7,0.,-5.76,2.38,.91,-.41],
	[4.45,0.,-4.63,0.,0.,0.],
	[-5.41,0.,-12.3,0.,0.,0.],
	[.32,0.,-9.02,3.12,1.14,.78],
	[5.81,.79,-12.24,0.,0.,0.],
	[2.85,3.41,-17.75,0.,0.,0.],
	[-2.47,3.41,-17.75,1.86,1.26,.37],
]
# The last two additional carriages are only raised in free practice.
const STATIONS:=CHALLENGE+[
	[-8.84,.79,-34.,0.,0.,0.],
	[-10.15,1.37,-55.,1.29,1.05,-.55],
]
# x, z, width, depth, height, material. Also used for floor contact bake.
const COVER:=[
	[-3.74,1.36,3.55,.61,1.07,"concrete"],
	[4.12,1.19,3.44,.73,1.08,"steel"],
	[-6.37,2.46,.29,3.04,2.46,"steel"],
	[6.61,2.35,.29,3.04,2.46,"steel"],
	[-9.72,5.36,.42,12.,3.65,"steel"],
	[9.72,5.36,.42,12.,3.65,"steel"],
	[0.,FRONT,19.62,.24,.36,"steel"],
	[0.,10.92,19.62,.38,1.04,"steel"],
]
# Ballistic casts also use the buildings and carriers beyond the firing line.
# Entries are [material, centre, full size]. The stage only sweeps the boom
# against cover in the walkable half of the hall.
static func backdrop()->Array:
	var volumes:=[
		["concrete",Vector3(0.,-.14,-17.27),Vector3(SIDE*2.,.28,25.46)],
		["concrete",Vector3(0.,ROOF*.5,REAR+.2),Vector3(SIDE*2.,ROOF,.4)],
		["steel",Vector3(0.,ROOF+.16,-5.6),Vector3(SIDE*2.,.32,41.)],
		["steel",Vector3(.0,5.115,-22.94),Vector3(15.6,3.41,6.12)],
	]
	volumes.append_array(GALLERY)
	for row in SHOPS:
		var w:float=row[2]
		var d:float=row[3]
		var s:=signf(row[0])
		var corner:=Vector3(row[0]+s*w*.5,0.,row[1])
		volumes.append(["concrete",corner+Vector3(0.,1.7,-d*.5),Vector3(w,3.4,d)])
		volumes.append(["concrete",corner+Vector3(0.,5.031,-d*.5-.7),Vector3(w-.32,3.24,d-1.62)])
		volumes.append(["glass",corner+Vector3(0.,4.995,-1.48),Vector3(w-.961,1.471,.054)])
		if s>0.:volumes.append(["glass",corner+Vector3(-.527,1.354,.058),Vector3(2.16,1.707,.086)])
		else:volumes.append(["steel",corner+Vector3(.527,1.28,.004),Vector3(2.56,2.56,.01)])
	# Transport is broadside to the firing line. Separate the engine bay,
	# window and cargo body to leave the gap above the bonnet open.
	volumes.append(["steel",VAN+Vector3(.86,1.341,.0),Vector3(3.67,2.279,1.992)])
	volumes.append(["steel",VAN+Vector3(-1.842,.887,.0),Vector3(1.737,1.045,1.935)])
	volumes.append(["glass",VAN+Vector3(-1.36,1.824,.0),Vector3(.862,.835,1.952)])
	for side in [-1.,1.]:
		volumes.append(["concrete",Vector3(side*(SIDE+.2),ROOF*.5,-5.6),Vector3(.4,ROOF,41.)])
	for row in STATIONS:
		if row[1]>0. and row[1]<2.:
			volumes.append(["steel",Vector3(row[0],row[1]*.5,row[2]),riser(row)])
		volumes.append(["steel",Vector3(row[0],row[1]+.083,row[2]),Vector3(.82+row[3]*2.,.166,.44)])
	return volumes

static func riser(row:Array)->Vector3:
	return RISER if row[3]==0. else Vector3(1.2+2.*row[3],row[1],RISER.z)

static func map()->Dictionary:
	var blocks:Array[Dictionary]=[]
	for row in COVER:
		var size:=Vector2(row[2],row[3])
		blocks.append({"rect":Rect2(Vector2(row[0],row[1])-.5*size,size),"h":row[4],"type":row[5]})
	return {"range":true,"deck":-1,"second":true,"name":"射击训练","spawn":Vector3(0.,0.,4.2),
		"bounds":Rect2(-9.72,FRONT,19.44,11.46),"impact_bounds":Rect2(-SIDE,BACKSTOP,2.*SIDE,REAR-BACKSTOP),
		"blocks":blocks,"surfaces":backdrop()}
