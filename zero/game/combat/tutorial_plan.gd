## Everything in the drill uses metres in campaign space. The firing line
## sits just behind the first barricade, with a lane round either end.
extends RefCounted

const START:=Vector3(0.,0.,4.)
const BARRICADE:=0
const PARTITION:=1
# Stand on the front side of the wall within the right-hand lean window.
const LEAN_MARK:=Vector3(2.33,0.,-24.28)
const EXIT:=Vector3(0.,0.,-38.67)
const MAT:=Vector3(3.24,0.,-30.47)
const PLATES:=[Vector3(3.51,0.,-20.48),Vector3(1.89,0.,-35.96)]
const BOUNDS:=Rect2(-7.,-39.51,14.,48.)
const COVER:=[
	[.0,-9.50,5.50,.94,1.056,"steel"],
	[.0,-25.25,5.60,.80,2.55,"steel"],
	[3.51,-20.48,.86,.47,.161,"steel"],
	[1.89,-35.96,.86,.47,.161,"steel"],
	[-4.25,-38.41,5.50,2.20,4.74,"concrete"],
	[4.25,-38.41,5.50,2.20,4.74,"concrete"],
	[-5.92,-13.07,2.16,3.40,1.21,"steel"],
	[5.86,-17.51,2.28,3.57,.75,"steel"],
	[-5.94,-30.23,2.12,4.32,2.02,"steel"]
]
const BACKDROP:=[
	["steel",Vector3(0.,3.25,8.61),Vector3(14.,6.5,.24)],
	["steel",Vector3(0.,3.25,-39.64),Vector3(14.,6.5,.24)],
	["concrete",Vector3(-7.12,3.25,-15.51),Vector3(.24,6.5,48.)],
	["concrete",Vector3(7.12,3.25,-15.51),Vector3(.24,6.5,48.)],
	["ceiling",Vector3(.0,6.61,-15.51),Vector3(14.,.23,48.)],
]
const RESET:=[
	START, Vector3(0.,0.,3.3),
	Vector3(0.,0.,-6.6), Vector3(0.,0.,-8.43), Vector3(0.,0.,-8.43),
	Vector3(3.51,0.,-8.48), Vector3(1.72,0.,-23.0),
	Vector3(3.24,0.,-27.18), Vector3(3.24,0.,-31.04)
]
static func map()->Dictionary:
	var blocks:Array[Dictionary]=[]
	for row in COVER:
		var size:=Vector2(row[2],row[3])
		blocks.append({"rect":Rect2(Vector2(row[0],row[1])-.5*size,size),"h":row[4],"type":row[5]})
	return {"tutorial":true,"second":true,"deck":-1,"name":"虚拟训练","spawn":START,
			"bounds":BOUNDS,"exit":EXIT,"impact_bounds":BOUNDS,"blocks":blocks,"surfaces":BACKDROP}
