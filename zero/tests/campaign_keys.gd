## Shared keyboard steering for assisted and unassisted story runs.
extends RefCounted

const LINKS:=[0,1,11,2,3,4,12,6,13,14,8,9,10]
const OPEN:=[1,3,9,11,12,14]
const INSERTS:=["corner_b","kneel","plan"]
const RECORDER:=Vector3(4.13,.0,-.70)
const DOCK:={"up":KEY_UP,"down":KEY_DOWN,"ok":KEY_SPACE}
var g
var memory:Array=[]
var _room
var _snapshot:Array=[]
var _mode:=""
var resumed:=false

func _init(game)->void:g=game
func key(code:int,down:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=down
	g._input(event)
func tap(code:int)->void:
	key(code,true)
	key(code,false)
func steer(dir:Vector2,sprint:bool=true)->void:
	if g.controls.active.has(KEY_SHIFT)!=sprint:key(KEY_SHIFT,sprint)
	for code in [KEY_W,KEY_A,KEY_S,KEY_D]:
		var down:bool=dir.dot(g.controls.DIR[code])>.38
		if down!=g.controls.keys.has(code):key(code,down)

func joined_deck()->void:
	var stage=g.fight
	var deck=stage.approach_deck
	if deck.can_unseal():tap(KEY_F)
	var next:Vector3=deck.to_global(deck.goal())
	if deck.goal()==deck.destination() and absf(stage.sim.player.pos.x)<.55:next.z-=3.5
	var delta:Vector3=next-stage.sim.player.pos
	if deck.link==4 and deck.pos.x>1.3:stage.yaw=move_toward(stage.yaw,.0,.112)
	var axis:=Vector2(delta.x,delta.z)
	if absf(delta.x)<.24:axis.x=.0
	if absf(delta.z)<.24:axis.y=.0
	steer(axis.normalized().rotated(stage.yaw))

func successor(at:int)->int:
	if at==g.lookup.f04:return g.lookup.f05
	if at==g.lookup.calm:return g.lookup.f07
	return at+1

func _room_state()->Array:
	var s=g.fight.sim
	var a:=[s.elapsed,s.kills,s.player.pos,s.player.hp,s.player.action,s.player.ammo,s.alert]
	for f in s.foes:a.append([f.pos,f.hp,f.warning,f.warning_left,f.entry_t])
	return a

# Sample all three distinct cuts without replacing the room, clock or save.
func memory_ok()->bool:
	if g._insert.is_empty() and _room==null:return true
	if g.fight==null or g.run.at!=g.lookup.f07 or g.shelf.slot.at!=g.lookup.f07:return false
	if _room==null:
		_room=g.fight.sim
		_mode=g._insert.mode
		_snapshot=_room_state()
		var p:Vector3=_room.player.pos
		if p.z> -4.82 and p.distance_squared_to(Vector3(5.31,0.,-5.208))>=24.:return false
	if not is_same(_room,g.fight.sim) or _snapshot!=_room_state():return false
	if not g._insert.is_empty():
		if g.mode!="film" or g.beat.id not in INSERTS:return false
		if memory.is_empty() or memory.back()!=g.beat.id:
			if memory.size()>=3 or INSERTS[memory.size()]!=g.beat.id:return false
			memory.append(g.beat.id)
		return true
	_room=null
	resumed=true
	return memory==INSERTS and g.mode==_mode and g.beat.id=="f07" and (g.run.clues&8)!=0 and (g.shelf.slot.clues&8)!=0

# Walk up to the case on the west side. Never let the door driver press F
# on the recorder for a player who intends to leave without listening.
func tape_walk(dt:float,branch:int)->bool:
	if g.mode!="walk" or g.beat.id!="f04":return false
	if branch==0 and g.run.choice<0:
		if g._by_tape() and g._interact_cd<=.0:
			steer(Vector2.ZERO,false)
			tap(KEY_F)
		else:walk(dt,RECORDER-Vector3.RIGHT*1.22)
		return true
	if g._by_tape():
		walk(dt)
		return true
	return false

func walk(dt:float,dest:Vector3=Vector3.INF)->void:
	if g.mode=="passage":
		var axis:Vector2=g.passage.piloting() if g.passage.has_method("piloting") else Vector2.UP
		# An interaction prompt appears before the threshold. Continue the
		# actual walk through an open end instead of simulating a door key.
		if g.run.link in OPEN and g.passage.ready_at():
			var v:Vector3=g.passage.destination()-g.passage.pos
			axis=Vector2(v.x,v.z).normalized().rotated(g.passage.yaw)
		steer(axis)
		return
	var sim=g.fight.sim
	var pos:Vector3=sim.player.pos
	var goal:Vector3=dest if dest.is_finite() else g.fight.walk_goal()
	if sim.index==0 and g.run.armed:
		var crate:Vector3=g.fight.entry.crate
		if pos.z>crate.z+.71 and pos.x>crate.x-1.31:
			goal=crate+Vector3(-1.57,0.,1.02)
	var corner:Vector3=sim.space.corner(pos,goal)
	var dir:=corner-pos
	var input:=Vector2(dir.x,dir.z).normalized().rotated(g.fight.yaw)
	# A diagonal key chord can round towards a wall. Pick the free
	# adjacent heading if the projected movement would hit the corner.
	var best:=-INF
	var move:=Vector2.ZERO
	for i in 8:
		var axis:=Vector2.UP.rotated(i*PI*.25)
		var world:=axis.rotated(-g.fight.yaw)
		var step:=Vector3(world.x,0.,world.y)*(8.1*dt)
		var score:=axis.dot(input)
		if not sim.space.can_run(pos,pos+step):score-=.7
		if score>best:
			best=score
			move=axis
	steer(move)
