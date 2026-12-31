## The stranded observer never enters the targeting roster. Reuse the
## infiltration two-body solver, including heels and reload interruption.
extends RefCounted
const Haul=preload("res://combat/haul.gd")
const START:=Vector3(2.35,0.,-66.4)
const SAFE:=Vector3(-12.95,0.,-66.5)
const DOCTOR:=Vector3(-14.55,0.,-67.)
const RADIUS:=2.52
var haul:=Haul.new()
var patient:Dictionary={}
var saved:=false
var rear:=false
var evacuated:=false
var requested:=false
var introduced:=false
var started:=false
var distance:=.0
var bandage:=.0

func setup(s,check:Dictionary)->void:
	patient=s._person(520,"guard",START,1.,"none")
	patient.action="down"
	patient.phase=1.
	patient.yaw=PI*.5
	saved=check.get("observer",false)
	rear=s.task>=2 and not saved
	if saved or rear:
		patient.pos=SAFE
		bandage=3.
	s.stats.drags=0
	s.stats.evacuated=int(saved)

func close(s)->bool:
	return not (saved or rear) and s.player.pos.distance_squared_to(patient.pos)<4.43 and s.space.can_cut(s.player.pos,patient.pos)

func prompt(s)->String:
	if haul.active():return "" if haul.lowering else "放下小陆"
	if not close(s) or s.confirmed or s._state in ["dodge","heavy","slash","finisher"]:return ""
	return "拖到医护员身边"

func use(s)->bool:
	if prompt(s)=="":return false
	if haul.active():
		haul.release(s)
		return true
	if not haul.begin(s,0,patient):
		s.battle._instruction("离障碍远一点，再从侧面拉他",2.4)
		return true
	distance=.0
	started=true
	if not requested:
		requested=true
		s.event.emit("hauling")
	return true

func tick(s,dt:float)->void:
	if saved:
		bandage+=dt
		if bandage>=6. and s._team_gap(patient.pos)>38. and s.player.pos.z< -97.:
			evacuated=true
		return
	if rear:
		# Hand the casualty over only once both cameras are away, so that
		# the observer cannot disappear at the player's feet.
		if s._team_gap(patient.pos)>34.:
			patient.pos=SAFE
			patient.yaw=PI*.5
		return
	if s.task>=2 and not haul.active():
		rear=true
		s.event.emit("later")
		return
	if not introduced and not requested and s.task==1 and (s.player.pos.z< -47. or s.battle.route_time>6.):
		introduced=true
		s.event.emit("man")
	if haul.active():distance+=s.player.vel.length()*dt
	# The casualty, not the operator or a ray through the truck, has
	# to cross the receiving line. Cancelled drags can be picked up again.
	if started and patient.pos.distance_to(SAFE)<RADIUS and s.space.can_run(patient.pos,SAFE):
		if haul.active():
			if not haul.lowering:haul.release(s)
			return
		saved=true
		s.stats.evacuated=1
		s.cue.emit("cloth",.67,.83)
		s.event.emit("rescued")
		if s.task>0:s.event.emit("rescue_checkpoint")
