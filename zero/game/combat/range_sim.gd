## Free practice and optional 30-second runs use the campaign's trigger,
## bore, sight picture, spread, movement, impact events and reload timing.
extends "res://combat/engagement.gd"
const Survey=preload("res://combat/range_plan.gd")
const Targets=preload("res://combat/range_targets.gd")
const Readout=preload("res://ui/range_hud.gd")
const RUN_TICKS:=30*60
const RESET_TIME:=1.57
# Retain the original timed loads on the two legacy weapons.
const MAGAZINE:={"rifle":20,"pistol":9}
signal completed(points:int)
var record:=0
var remaining:=0
var result_left:=0.
var improved:=false
var lap:Dictionary={}
var practice:Dictionary={}
var _motion_time:=0.

static func map()->Dictionary:
	return Survey.map()

static func _blank()->Dictionary:
	return {"shots":0,"hits":0,"heads":0,"points":0}

func setup(_step:int,level:int,_chosen:Dictionary,survey:Dictionary,seed_no:int=23)->void:
	remaining=0
	result_left=0.
	improved=false
	practice=_blank()
	lap=_blank()
	_motion_time=0.
	super.setup(6,level,{},survey,seed_no)
	if not shot.is_connected(_shot_taken):shot.connect(_shot_taken)

func _mag_size(hand:String)->int:
	return MAGAZINE.get(hand,MAG_SIZE[hand])

func _spawn()->void:
	_barrel.targets=Targets.new()
	for box in layout.surfaces:
		space._add_box(box[0],box[1]-box[2]*.5,box[2])
	_open_gallery()

func _open_gallery()->void:
	(_barrel.targets as Targets).shut=false
	for i in range(foes.size(),Survey.STATIONS.size()):
		var row:Array=Survey.STATIONS[i]
		var pos:=Vector3(row[0],row[1],row[2])
		pos.x+=row[3]*sin(_motion_time*row[4]+row[5])
		var f:=_person(foes.size()+1,"plate",pos,52.,"")
		f.merge({"kind":"plate","boss":false,"armor":0.,"in_cover":false,
			"panel":Targets.panel(pos,0.),"moving":row[3]>0.,"chips":[],"reset":0.})
		foes.append(f)
	total=foes.size()

func press(action:String)->void:
	if action=="target" and remaining>0:return
	if action=="special":
		if remaining>0:
			remaining=0
			_open_gallery()
			cue.emit("ui",.63,.93)
		else:_start_run()
	elif action not in ["heavy","ultimate"]:
		super.press("cycle" if action=="switch" else action)

func _start_run()->void:
	lap=_blank()
	remaining=RUN_TICKS
	result_left=0.
	_motion_time=0.
	# Full magazines, raised plates and repeatable trolley positions on
	# every start. The player keeps their firing position and weapon.
	(_barrel.targets as Targets).shut=true
	foes.resize(Survey.CHALLENGE.size())
	total=foes.size()
	if target>=total:target=-1
	if aim_id>=total:aim_id=-1
	_fill_magazines()
	player.ammo=player.capacity
	player.reload_saved=0.
	_select_left=0.
	_sticky=-1
	_kick_clock=INF
	_burst_index=0
	bloom=0.
	if _state in ["reload","shoot"]:
		_state=""
		_time_left=0.
		player.reload=0.
	for f in foes:
		f.hp=f.max_hp
		f.chips.clear()
		f.hit=0.
		f.reset=0.
	_update_plates(0.)
	cue.emit("gear",.85,1.22)

func _shot_taken(report:Dictionary)->void:
	# A shell can drop multiple plates. Score each plate, but the accuracy
	# meter and headshot counter each count at most one hit per trigger.
	var tally:=lap if remaining>0 else practice
	tally.shots+=1
	if not report.has("pellets"):
		if report.target>=0:tally.hits+=1
		if report.zone=="head":tally.heads+=1
		return
	var plates:Dictionary={}
	var head:=false
	for pellet in report.pellets:
		if pellet.target<0:continue
		var f:=foes[pellet.target]
		if plates.has(pellet.target):
			# harm() already marked the first contact on this plate.
			_chip(f,pellet.point)
		else:
			plates[pellet.target]=true
			if pellet.zone=="head":head=true
	if not plates.is_empty():tally.hits+=1
	if head:tally.heads+=1

func _chip(f:Dictionary,point:Vector3)->void:
	var local:Vector3=f.panel.inverse()*point
	f.chips.append(Vector3(local.x,local.y,0.))

func harm(f:Dictionary,power:float,_plate:float,_how:String,contact:Dictionary={})->void:
	if f.hp<=0. or contact.is_empty():return
	var head:bool=contact.zone=="head"
	if head:
		power*=float(HEAD_DAMAGE[player.hand])
		stats.headshots+=1
	if remaining>0:
		contact.points=(10 if head else 5)*(2 if f.moving else 1)
		lap.points+=contact.points
	# Measure the entire unarmoured hit. The knockdown threshold controls
	# the return spring and must not truncate the measured shot power.
	contact.damage=power
	stats.damage+=power
	stats.hits+=1
	hit_flash=1.
	f.hit=.32
	_chip(f,contact.point)
	f.hp=0. if remaining>0 else maxf(0.,f.hp-power)
	if f.hp<=0.:
		f.reset=RESET_TIME
		kills+=1
		stats.shot_kills+=1
		contact.killed=true
	if not contact.get("secondary",false):
		fx.emit("metal",contact.point,contact.origin,GOLD)
		cue.emit("metal",.62,1.28 if head else 1.08)

func _enemy_tick(dt:float)->void:
	_motion_time+=dt
	_update_plates(dt)
	result_left=maxf(0.,result_left-dt)
	if remaining<=0:return
	remaining-=1
	if remaining==0:
		_open_gallery()
		improved=lap.points>record
		record=maxi(record,lap.points)
		result_left=5.
		completed.emit(lap.points)
		cue.emit("gear",.87,.91)

func _update_plates(dt:float)->void:
	for i in foes.size():
		var row:Array=Survey.STATIONS[i]
		var f:=foes[i]
		f.hit=maxf(0.,f.hit-dt)
		f.pos.x=row[0]+row[3]*sin(_motion_time*row[4]+row[5])
		var tilt:=0.
		if f.reset>0.:
			f.reset=maxf(0.,f.reset-dt)
			tilt=-1.49*smoothstep(0.,.23,RESET_TIME-f.reset)*smoothstep(0.,.24,f.reset)
			if f.reset==0.:
				f.hp=f.max_hp
				f.chips.clear()
		elif f.hit>0.:
			tilt=-.05*sin((.32-f.hit)*39.)*pow(f.hit/.32,2.)
		f.panel=Targets.panel(f.pos,tilt)

func _collide()->void:
	# All trolleys are beyond the firing line. The shared survey resolves
	# walls and cover in _drive(). No character separation is needed.
	pass

func draw_hud(ui)->void:
	Readout.paint(ui,self)
