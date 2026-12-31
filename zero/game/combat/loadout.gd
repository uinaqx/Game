## Campaign inventory, shared by the two operators and the transit rig.
## Only JSON values cross a checkpoint. Each magazine is [rounds, reload
## progress, seconds still owed on the bolt/pump]. There is no reserve pool.
extends RefCounted

const Arsenal=preload("res://combat/arsenal.gd")
const PRIMARY:=["rifle","sniper","shotgun","smg","lmg"]
const FIXED:=["knife","pistol"]
const MANUAL:=["sniper","shotgun"]

static func fresh(first:="rifle",second:="sniper",hand:="")->Dictionary:
	if first not in PRIMARY:first="rifle"
	if second not in PRIMARY or second==first:second="sniper" if first=="rifle" else "rifle"
	var belt:=FIXED+[first,second]
	if hand not in belt:hand=first
	var mags:={}
	for gun in belt.slice(1):mags[gun]=[Arsenal.MAG_SIZE[gun],.0,.0]
	return {"slots":belt,"hand":hand,"gun":hand if hand!="knife" else first,"magazines":mags}

static func _number(value:Variant,fallback:float)->float:
	if (value is float or value is int) and is_finite(value):return float(value)
	return fallback

static func _mag(gun:String,row:Variant)->Array:
	var cap:int=Arsenal.MAG_SIZE[gun]
	if not (row is Array) or row.is_empty():return [cap,.0,.0]
	var ammo:=clampi(int(_number(row[0],cap)),0,cap)
	var progress:=clampf(_number(row[1],.0),.0,.82) if row.size()>1 and ammo<cap else .0
	var left:=clampf(_number(row[2],.0),.0,Arsenal.GUNS[gun].cycle) if row.size()>2 and gun in MANUAL else .0
	return [ammo,progress,left]

## Old saves only carry a weapon name. Keep it in hand even for the knife
## and pistol. Preserve the exact slot order once a valid pair exists.
static func migrate(data:Dictionary,hand:String,partner:=false)->Dictionary:
	var belt:Variant=data.get("slots",[])
	var usable:bool=belt is Array and belt.size()==4 and belt[2] in PRIMARY and belt[3] in PRIMARY and belt[2]!=belt[3]
	var first:String=belt[2] if usable else (hand if hand in PRIMARY else "rifle")
	var second:String=belt[3] if usable else ("rifle" if first!="rifle" else "smg" if partner else "sniper")
	var kit:=fresh(first,second,str(data.get("hand",hand)))
	if kit.hand=="knife" and data.get("gun","") in kit.magazines:kit.gun=data.gun
	var mags:Variant=data.get("magazines",{})
	if mags is Dictionary:
		for gun in kit.magazines:kit.magazines[gun]=_mag(gun,mags.get(gun,[]))
	return kit

static func _belt(sim,partner:bool)->Array:
	if partner:
		var mate:Variant=sim.get("ally")
		return mate.get("loadout",[]) if mate is Dictionary else []
	return sim.loadout

## All seven direct slots remain enabled only in the original free range
## (or isolated, non-campaign simulation fixtures).
static func slots(sim,partner:=false)->Array:
	var belt:=_belt(sim,partner)
	return (Arsenal.WEAPONS if belt.is_empty() else belt).duplicate()

static func snapshot(sim,partner:=false)->Dictionary:
	var belt:=_belt(sim,partner)
	if belt.is_empty() or not sim.weapons_ready:return {}
	var p:Dictionary=sim.ally if partner else sim.player
	var bank:Dictionary=p.magazines if partner else sim.magazines
	var records:={}
	for gun in belt.slice(1):
		var row:Array=bank[gun]
		var active:bool=p.hand==gun
		var progress:float=p.reload_saved if active else row[1]
		var rounds:int=p.ammo if active else row[0]
		if active and p.reload>.0 and p.reload_full>.0:
			var phase:float=1.-p.reload/p.reload_full
			if phase>=.22 or rounds<=0:progress=maxf(progress,phase)
		var cycle:=.0
		if gun in MANUAL:
			if partner:
				cycle=sim.partner._manual.remaining(p,gun,sim.partner.local)
			else:
				cycle=maxf(.0,sim._trigger_cd if active else sim._ready_at.get(gun,.0)-sim._gun_clock)
				var cycles:Variant=sim.wall.get("cycles")
				if cycles is Dictionary and cycles.has(gun):cycle=cycles[gun]
		records[gun]=_mag(gun,[rounds,progress,cycle])
	return {"slots":belt.duplicate(),"hand":p.hand,"gun":p.gun,"magazines":records}

## Apply once after setup, including when entering a stairway, pier or lift.
## Do not unlock the first knife fight even if a stale checkpoint has kit.
static func restore(sim,data:Dictionary,partner:=false)->bool:
	if not sim.weapons_ready:return false
	if partner and (sim.get("ally")==null or sim.ally.is_empty()):return false
	var p:Dictionary=sim.ally if partner else sim.player
	var kit:=migrate(data,p.hand,partner)
	var mags:Dictionary={}
	var cycles:Dictionary={}
	for gun in kit.magazines:
		var row:Array=kit.magazines[gun]
		var capacity:int=Arsenal.MAG_SIZE[gun] if partner else sim._mag_size(gun)
		mags[gun]=[mini(capacity,row[0]),row[1]]
		if row[2]>.0:cycles[gun]=row[2]
	p.suppressed=true
	p.gun=kit.gun
	p.hand=kit.hand
	p.reload=.0
	p.reload_full=.0
	p.reload_saved=mags[p.gun][1]
	p.ammo=mags[p.gun][0]
	p.capacity=Arsenal.MAG_SIZE[p.gun] if partner else sim._mag_size(p.gun)
	if partner:
		p.loadout=kit.slots
		p.magazines=mags
		sim.partner._manual.restore_kit(p,cycles,sim.partner.local)
	else:
		sim.loadout=kit.slots
		sim.magazines=mags
		sim._trigger_cd=cycles.get(p.hand,.0)
		sim._ready_at.clear()
		for gun in cycles:sim._ready_at[gun]=sim._gun_clock+cycles[gun]
		if sim.wall.get("cycles") is Dictionary:sim.wall.cycles=cycles
		if sim._state in ["reload","shoot"]:
			sim._state=""
			sim._time_left=.0
		sim._requested=""
		sim._buffer.erase("switch")
		sim._buffer.erase("reload")
		sim._sights()
	return true

## Top up a particular magazine without changing the selected weapon and
## without advancing any unrelated action or cooldown.
static func _top_up(sim,partner:bool,gun:String,count:int)->bool:
	var p:Dictionary=sim.ally if partner else sim.player
	var bank:Dictionary=p.magazines if partner else sim.magazines
	var capacity:int=Arsenal.MAG_SIZE[gun] if partner else sim._mag_size(gun)
	var current:int=p.ammo if p.hand==gun else bank[gun][0]
	var rounds:=mini(capacity,current+count)
	if rounds<=current:return false
	bank[gun]=[rounds,.0]
	if p.hand==gun or (p.hand=="knife" and p.gun==gun):
		p.ammo=rounds
		p.reload_saved=.0
		p.reload=.0
		if not partner and sim._state=="reload":
			sim._state=""
			sim._time_left=.0
			sim._buffer.erase("reload")
	return true

static func refill(sim,partner:=false)->bool:
	var changed:=false
	for gun in _belt(sim,partner).slice(1):
		if _top_up(sim,partner,gun,Arsenal.MAG_SIZE[gun]):changed=true
	return changed

## The caller owns the ground/rack instance. Consume it only on ok=true.
## Identical models top up one magazine, never duplicate a main slot.
static func exchange(sim,weapon:String,ammo:int=-1,partner:=false,reload_saved:=.0,cycle:=.0)->Dictionary:
	var answer:={"ok":false,"weapon":"","ammo":0,"refill":false,"reload_saved":.0,"cycle":.0}
	var belt:=_belt(sim,partner)
	if weapon not in PRIMARY or belt.size()!=4 or not sim.weapons_ready:return answer
	var p:Dictionary=sim.ally if partner else sim.player
	var slot:=belt.find(p.hand)
	if slot<2 or p.hp<=.0 or p.get("down",false):return answer
	var amount:int=Arsenal.MAG_SIZE[weapon] if ammo<0 else ammo
	if weapon in belt:
		answer.refill=true
		answer.ok=_top_up(sim,partner,weapon,amount)
		return answer
	if not partner and sim._state not in ["","reload","shoot"]:return answer
	var outgoing:String=p.hand
	var saved:Array=snapshot(sim,partner).magazines[outgoing]
	var incoming:=_mag(weapon,[amount,reload_saved,cycle])
	var bank:Dictionary=p.magazines if partner else sim.magazines
	bank[weapon]=incoming.slice(0,2)
	belt[slot]=weapon
	if partner:
		sim.partner._manual.replace(p,weapon,incoming[2])
	else:
		var cycles:Variant=sim.wall.get("cycles")
		if cycles is Dictionary:
			cycles.erase(outgoing)
			if incoming[2]>.0:cycles[weapon]=incoming[2]
		sim._ready_at[weapon]=sim._gun_clock+incoming[2]
		sim.equip(weapon)
		sim._ready_at.erase(outgoing)
		sim._buffer.erase("attack")
		sim._sights()
	bank.erase(outgoing)
	answer.merge({"ok":true,"weapon":outgoing,"ammo":saved[0],"reload_saved":saved[1],"cycle":saved[2]},true)
	return answer
