## One pair of roots solved on the floor. The actor being dragged follows
## a short arc around the operator. Validate the intervening segment and
## the heels too, so turning a corner cannot pull someone through a wall.
extends RefCounted
const UP:=Vector3.UP
const SPAN:=1.02
const GRAB_TIME:=.48
const LOWER_TIME:=.36
var index:=-1
var lift:=.0
var cycle:=.0
var lowering:=false
var _direction:=Vector3.FORWARD
var _grip:=Vector3.ZERO
var _from:=Vector3.ZERO
var _old_heading:=.0
var _target_heading:=.0
var _meter:=.0
var _reset_low:=false
# A person rescued in the open is not part of the enemy roster.
var _guest:Dictionary={}
var _pace:=.0

func active()->bool:return index>=0
func closest(sim)->int:
	var best:=1.93
	var result:=-1
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if f.hp>.0 or f.get("archived",false) or not f.get("subdued",false) or f.death_age<.66:continue
		var gap:float=f.pos.distance_to(sim.player.pos)
		if gap<best and sim.space.can_cut(sim.player.pos,f.pos):
			best=gap;result=i
	return result

func _fits(sim,at:Vector3,nose:Vector3)->bool:
	var end:=at+nose*(SPAN+.74)
	return sim.space.clear(at) and sim.space.clear(end) and sim.space.can_run(at,end)

func begin(sim,i:int,guest:Dictionary={})->bool:
	if active() or i<0 or (sim._ending and guest.is_empty()):return false
	var f:Dictionary=sim.foes[i] if guest.is_empty() else guest
	var p:Dictionary=sim.player
	var direction:Vector3=p.pos.direction_to(f.pos)
	if direction.is_zero_approx():direction=sim.forward(p)
	var ok:=false
	var best:=INF
	# Try a shoulder position on both sides of the body, favouring the
	# one nearest the operator. Both feet have to fit at the destination.
	for delta:float in [.0,.28,-.28,.59,-.59,.91,-.91,1.29,-1.29,1.57,-1.57,2.15,-2.15,PI]:
		var axis:=direction.rotated(UP,delta)
		for shift:float in [.0,.23,-.22,-.5,.47]:
			var root:Vector3=f.pos-axis*(SPAN+shift)
			var cost:float=absf(shift)*1.92+root.distance_to(p.pos)+absf(delta)*.25
			if cost>=best or cost>1.62:continue
			if not _fits(sim,root,axis) or not sim.space.can_run(p.pos,root):continue
			if not sim.space.can_run(f.pos,root+axis*SPAN):continue
			ok=true;best=cost;_grip=root;_direction=axis
	if not ok:return false
	index=i;lowering=false;lift=.0;cycle=.0;_meter=.0;_pace=.0
	_from=p.pos
	_target_heading=atan2(-_direction.x,-_direction.z)
	_old_heading=f.yaw+f.fall_axis
	f.fall_axis=.0;f.impulse_left=.0;f.hit=.0
	_guest=guest
	if guest.is_empty():
		_reset_low=sim.low
		sim.low=false;sim.casting=.0
	elif sim.wall.active():
		sim.wall.release(sim)
	sim._bank_reload()
	sim._state="";sim._time_left=.0;sim._buffer.clear()
	sim.parry_left=.0;sim.guarding=false
	p.vel=Vector3.ZERO;p.reload=.0;p.hit=.0
	p.at_lip=false;p.in_cover=false;p.cover_weight=.0
	sim.stats.drags+=1
	sim.cue.emit("haul_grip",.72,1.)
	return true

func release(sim,instant:bool=false)->void:
	if not active():return
	if not lowering:sim.cue.emit("haul_lay",.67,1.)
	lowering=true
	if instant:_drop(sim)

func _drop(sim)->void:
	var f:Dictionary=sim.foes[index] if _guest.is_empty() else _guest
	f.action="death";f.amount=1.;f.phase=1.;f.vel=Vector3.ZERO
	f.death_age=maxf(f.death_age,1.);f.fall_axis=.0
	var p:Dictionary=sim.player
	if p.hp>.0 and p.action=="drag":
		p.action="idle";p.phase=.0;p.amount=1.;p.vel=Vector3.ZERO;p.stride=Vector2.ZERO
	if _guest.is_empty():sim.low=_reset_low and (not sim.alert or sim._searching)
	else:
		f.action="down"
		_guest={}
	index=-1;lowering=false;lift=.0

func advance(sim,dt:float)->void:
	if not active():return
	var f:Dictionary=sim.foes[index] if _guest.is_empty() else _guest
	var p:Dictionary=sim.player
	var was:Vector3=p.pos
	if lowering:
		lift=move_toward(lift,.0,dt/LOWER_TIME)
		if lift<=.0:_drop(sim);return
	elif lift<1.:
		lift=minf(1.,lift+dt/GRAB_TIME)
		var t:=smoothstep(.0,.61,lift)
		p.pos=_from.lerp(_grip,t)
		p.yaw=rotate_toward(p.yaw,_target_heading,dt*13.)
		f.pos=f.pos.lerp(_grip+_direction*SPAN,t)
		f.yaw=lerp_angle(_old_heading,_target_heading,t)
	else:
		var move:Vector3=sim.movement
		var desired:=move.normalized()
		var toward:float=p.yaw if move.length_squared()<.016 else atan2(desired.x,desired.z)
		var next:=rotate_toward(p.yaw,toward,dt*3.66)
		var facing:=Vector3.FORWARD.rotated(UP,next)
		var align:=clampf(-facing.dot(desired),.0,1.)
		var stride:=dt*move.length()*align*1.72
		var walk:Vector3=sim.space.slide(p.pos,-facing*stride)
		var rear:Vector3=walk+facing*SPAN
		if _fits(sim,walk,facing) and sim.space.can_run(f.pos,rear):
			_direction=facing;p.yaw=next;p.pos=walk
		else:
			walk=sim.space.slide(p.pos,move.limit_length()*1.16*dt)
			if _fits(sim,walk,_direction) and sim.space.can_run(f.pos,walk+_direction*SPAN):p.pos=walk
		f.pos=p.pos+_direction*SPAN;f.yaw=p.yaw
		var travel:float=was.distance_to(p.pos)
		cycle=fposmod(cycle+travel/.88,1.)
		_meter+=travel
		if _meter>.72:
			_meter-=.72
			sim.cue.emit("haul_slide",.57,.95+.106*cycle)
	p.vel=(p.pos-was)/dt if lift==1. else Vector3.ZERO
	_pace=move_toward(_pace,p.vel.length(),dt*12.)
	p.action="drag";p.phase=cycle;p.amount=lift;p.pitch=.0
	p.walk=cycle;p.stride=Vector2(.0,_pace)
	f.action="dragged";f.phase=cycle;f.amount=lift;f.walk=cycle
	f.stride=Vector2(.0,_pace);f.vel=Vector3.ZERO
