## Physical WASD paths across the inspection yard. Each point is an XZ
## landmark and the earliest patrol time to leave it, in seconds.
extends RefCounted

const Keys=preload("campaign_keys.gd")
const PATHS:=[
	[[-12.4,4.,4.92],[-12.43,-4.7,7.08],[-12.43,-14.,0.],[-12.43,-18.,0.],
	 [-8.9,-17.9,0.],[-12.6,-17.9,0.],[-12.6,-47.56,0.],[0.,-48.6,0.]],
	[[12.6,4.,5.4],[12.6,-26.9,0.],[7.43,-26.9,0.],[7.53,-24.6,22.6],
	 [7.43,-26.88,0.],[12.6,-26.9,0.],[12.6,-25.4,30.4],
	 [12.6,-47.78,0.],[0.,-48.9,0.]]
]
# On the west side the booth screens the second sprint as well.
const SPRINT_LEGS:=[2,1]
var keys:Keys
var branch:int
var waypoint:=0
var pause_until:=0.
var peak:=0.
var reader_time:=-1.
var escape_time:=-1.
var problem:=""

func _init(controller:Keys,route:int)->void:
	keys=controller
	branch=route

func step()->void:
	var g=keys.g
	var sim=g.fight.sim
	var pos:Vector3=sim.player.pos
	peak=maxf(peak,sim.suspicion)
	if sim.alarms or sim.kills or sim.elapsed>53.:
		problem="route %d at %.2fs, position %s, waypoint %d, alarms %d, kills %d"%[branch,sim.elapsed,pos,waypoint,sim.alarms,sim.kills]
		return
	if sim.at_exit():
		if sim.power!=branch or reader_time<0. or g.prompt().is_empty():
			problem="exit unavailable after reader"
			return
		escape_time=sim.elapsed
		keys.tap(KEY_F)
		if not sim.won:problem="F did not open the north gate"
		print("INSPECTION reader=",branch," at=",snappedf(reader_time,.01)," escape=",snappedf(escape_time,.01)," peak=",snappedf(peak,.01)," alarms=",sim.alarms," kills=",sim.kills)
		return
	if sim.at_terminal()==branch:
		keys.tap(KEY_F)
		reader_time=sim.elapsed
		if sim.power!=branch:problem="F did not operate reader"
	var path:Array=PATHS[branch]
	var offset:=Vector2.ZERO
	while waypoint<path.size():
		var point:Array=path[waypoint]
		offset=Vector2(point[0]-pos.x,point[1]-pos.z)
		if offset.length()>.28:break
		pause_until=point[2]
		waypoint+=1
	if waypoint>=path.size():
		problem="north gate unreachable"
		return
	# On a continuous arrival the patrol clock is already running when
	# we clear the bridge. Cross the sheltered apron at a run, then wait
	# by the rail for the same opening as a fresh checkpoint start.
	var apron:bool=waypoint<SPRINT_LEGS[branch]
	if sim.elapsed<pause_until:offset=Vector2.ZERO
	elif not apron and not sim.low:
		keys.tap(KEY_CTRL)
		if not sim.low:problem="Ctrl did not engage crouch"
	keys.steer(offset.normalized().rotated(g.fight.yaw),apron)
