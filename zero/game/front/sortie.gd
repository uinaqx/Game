## The escort has one pass. It never acquires a person through a wall or
## through smoke and a hit cannot hurt an operator standing by the target.
extends RefCounted
const Aircraft=preload("res://front/escort.gd")
const FIRST:=5.
const SPACING:=.25
const ROUNDS:=8
const UP:=Vector3.UP
var clock:=-1.
var target:=Vector3.INF
var fired:=0
var count:=0
var impact:=0
var _spent:Dictionary={}
var _next:=.0
var _ended:=false

func _friend(sim,p:Vector3)->bool:
	return p.distance_squared_to(sim.player.pos)<5.76 or p.distance_squared_to(sim.ally.pos)<5.76

func line(sim,source:Vector3,at:Vector3)->bool:
	if not at.is_finite() or at.y<.0 or at.z> -55. or at.z< -112. or _friend(sim,at.slide(UP)):return false
	if sim.space.cast(source,at).zone!="miss":return false
	# The aircraft sees over distant fog banks. Obscuration at the post
	# itself and the last few metres on approach stops its targeting pass.
	if sim.smoke.blocks(at.slide(UP),at.slide(UP)+at.direction_to(source).slide(UP).normalized()*4.5):return false
	for a in [sim.player,sim.ally]:
		var contact:Vector3=a.pos+UP*1.2
		if Geometry3D.get_closest_point_to_segment(contact,source,at).distance_squared_to(contact)<1.45:return false
	return true

func _acquire(sim,source:Vector3)->int:
	var priority:=-INF
	var best:=-1
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if f.hp<=.0 or f.pos.z> -55. or f.pos.z< -112. or f.get("archived",false):continue
		var at:Vector3=f.pos+UP*(.99 if f.in_cover else 1.23)
		if not line(sim,source,at):continue
		var tag:bool=i==sim.ally.mark or (sim.ping_time>.0 and sim.ping.distance_squared_to(at)<4.)
		var value:float=({"gunner":46.,"marksman":51.,"grenadier":34.,"warden":32.}.get(f.kind,24.))
		value+=55. if tag else .0
		value+=11. if f.warning!="" else .0
		value-=absf(at.z+84.)*.32+23.*float(_spent.get(f.uid,0))
		if value<=priority:continue
		priority=value
		best=i
	return best

func _choose(sim,source:Vector3)->int:
	var id:=_acquire(sim,source)
	target=Vector3.INF
	if id>=0:
		var f:Dictionary=sim.foes[id]
		target=f.pos+UP*(.99 if f.in_cover else 1.23)
	return id

func _round(sim,when:float)->void:
	var source:=Aircraft.location(when)
	var id:=_choose(sim,source)
	if id<0:
		# Empty emplacements are safe suppression targets. Never fire into a
		# blind lane, and stop firing altogether once the ground is clear.
		if sim.total<=sim.kills:return
		for j in 5:
			var p:=Vector3(-7.8+float((fired*3+j*7)%16),.07,-71.-float((fired*7+5*j)%29))
			if line(sim,source,p):
				target=p
				break
	if not target.is_finite():return
	var muzzle:=source+source.direction_to(target)*Aircraft.BORE
	count+=1
	sim.cue.emit("lightmg%d"%(1+fired%3),.88,.736+.021*(fired%3))
	sim.fx.emit("flyby",muzzle,target,Color("ffdea0"))
	if id<0:return
	var f:Dictionary=sim.foes[id]
	var before:float=f.hp
	var hit:={"target":id,"origin":muzzle,"point":target,"material":"flesh","weapon":"lmg",
		"zone":"body","armor":false,"broken":false,"damage":.0,"killed":false}
	# A short window to cross the apron or save a partner. The team must
	# still take the lift control and beat the commander themselves.
	var power:=minf(22. if not f.boss else 11.,maxf(.0,before-1.) if f.boss else before)
	if power>.0:
		sim.partner._fire.resolve(sim,hit,power,19.,false)
		if f.has("pressure"):f.pressure=maxf(f.pressure,.72)
		f.wait=maxf(f.wait,.58)
		if f.hp<before:impact+=1
	_spent[f.uid]=int(_spent.get(f.uid,0))+1

func tick(sim,dt:float)->void:
	if _ended or sim.task==0 or sim.lost:return
	if clock<.0:
		if sim.task>=2 or sim.complete:
			_ended=true
			return
		if sim.player.pos.x< -4.3 and sim.player.pos.z> -44.5:return
		sim.cue.emit("rotorpass",.88,1.)
		sim.event.emit("escort")
		clock=.0
	clock+=dt
	if clock>=12.:
		clock=12.01
		_ended=true
		target=Vector3.INF
		return
	if clock<FIRST and clock>=3. and clock>=_next:
		_next=clock+.16
		_choose(sim,Aircraft.location(clock))
	while fired<ROUNDS and clock+.000001>=FIRST+SPACING*fired:
		if not sim.won and not sim._ending:_round(sim,FIRST+SPACING*fired)
		else:target=Vector3.INF
		fired+=1
