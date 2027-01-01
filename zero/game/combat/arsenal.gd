## Player weapons, in number-key order. Simulation clocks are in seconds.
## Keep this independent of scene resources so replays and the range use
## the same rules as the campaign, even with the renderer disabled.
extends RefCounted

const WEAPONS:=["knife","pistol","rifle","sniper","shotgun","smg","lmg"]
const MAG_SIZE:={"pistol":12,"rifle":24,"sniper":5,"shotgun":6,"smg":32,"lmg":60}
const HEAD_DAMAGE:={"pistol":3.45,"rifle":3.05,"sniper":2.25,"shotgun":1.62,"smg":2.85,"lmg":2.63}
const PELLETS:=9
# Relative to the original hit on the same part. The two factors are
# alternatives, so a headshot never picks up both bonuses. Keep GUNS
# neutral for NPCs and apply this at each human-controlled projectile.
const PLAYER_HIT:=1.05
const PLAYER_HEAD:=1.50
static var one_shot:=false
static var god_mode:=false

static func player_hit(zone:String)->float:
	return PLAYER_HEAD if zone=="head" else PLAYER_HIT

# Damage and armour wear per projectile. Cycle is the minimum interval
# between trigger releases. Pose also includes bolt / pump travel.
const GUNS:={
	"pistol":{"damage":29.,"plate":10.,"reach":40.,"cycle":.265,"reload":1.08,
		"kick":1.3,"pose":.215,"bloom":.39,"settle":1.8,"walk":1.,"ads":.63},
	"rifle":{"damage":18.,"plate":6.8,"reach":40.,"cycle":.144,"reload":1.34,
		"kick":1.,"pose":.145,"bloom":.235,"settle":1.55,"walk":1.,"ads":.63},
	"sniper":{"damage":106.,"plate":43.,"reach":155.,"cycle":1.04,"reload":2.04,
		"kick":2.60,"pose":1.04,"bloom":.98,"settle":1.25,"walk":.93,"ads":.38},
	"shotgun":{"damage":13.5,"plate":3.2,"reach":26.,"cycle":.71,"reload":1.76,
		"kick":2.01,"pose":.71,"bloom":.76,"settle":1.43,"walk":.98,"ads":.59},
	"smg":{"damage":11.5,"plate":3.6,"reach":40.,"cycle":.077,"reload":1.16,
		"kick":.62,"pose":.10,"bloom":.198,"settle":2.45,"walk":1.,"ads":.79},
	"lmg":{"damage":17.6,"plate":7.25,"reach":70.,"cycle":.114,"reload":2.58,
		"kick":1.27,"pose":.145,"bloom":.139,"settle":1.13,"walk":.86,"ads":.49}
}

static func falloff(hand:String,distance:float)->float:
	match hand:
		"shotgun":return 1.-.78*smoothstep(5.5,22.,distance)
		"smg":return 1.-.56*smoothstep(9.,31.,distance)
		"lmg":return 1.-.28*smoothstep(32.,68.,distance)
	return 1.
