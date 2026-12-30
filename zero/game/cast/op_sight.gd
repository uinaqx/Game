## Actor-space firing geometry before recoil. The rig and combat simulation
## share this origin. +X is right, -Z forward. Positive pitch aims up.
extends RefCounted

const STANCE:=Vector3(0.,.919,.0)
const BUTT:=Vector3(0.,.034,.269)
const RIFLE_TIP:=Vector3(0.,.069,-.601)
const PISTOL_CAN:=.182
const PISTOL_TIP:=Vector3(0.,.066,-.168)

# Shared by the barrel rims, hand targets and the pre-recoil trace.
const LONG_TIPS:={
	"rifle":RIFLE_TIP,
	"sniper":Vector3(.0,.069,-.928),
	"shotgun":Vector3(.0,.069,-.698),
	"smg":Vector3(.0,.069,-.393),
	"lmg":Vector3(.0,.069,-.754)
}
const OPTIC:=Vector3(.0,.149,.193)
const KNOB:=Vector3(.073,.031,.016)

static func is_long(weapon:String)->bool:
	return LONG_TIPS.has(weapon)

static func tip(weapon:String)->Vector3:
	return LONG_TIPS.get(weapon,PISTOL_TIP)

static func lean(pitch:float)->Basis:
	return Basis(Vector3.RIGHT,.45*pitch)

static func grip(weapon:String,pitch:float,mount:float=1.)->Vector3:
	var barrel:=Basis(Vector3.RIGHT,pitch)
	var torso:=lean(pitch)
	if is_long(weapon):
		return torso*Vector3(.145*mount,.5,-.146)-barrel*BUTT
	return torso*Vector3(.076*mount,.48,-.123)+barrel*Vector3(.0,.083,-.491)

static func corner(amount:float)->Vector3:
	return Vector3(.117*amount,-.027*absf(amount),.0)

static func muzzle(weapon:String,pitch:float,mount:float=1.)->Vector3:
	return STANCE+grip(weapon,pitch,mount)+Basis(Vector3.RIGHT,pitch)*tip(weapon)
