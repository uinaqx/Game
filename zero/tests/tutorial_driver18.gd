## Fixed-step input for the automated campaign. Operate the actual sim:
## no assigning a step, actor position, slot, target hit or completion flag.
extends RefCounted
const Room=preload("res://combat/tutorial_plan.gd")
static func _tick(s,count:int,move:=Vector2.ZERO,held:Dictionary={})->void:
	for j in count:s.tick(s.DT,move,Vector3.INF,held)
static func _go(s,x:float,z:float)->bool:
	for i in 340:
		var d:=Vector2(x-s.player.pos.x,z-s.player.pos.z)
		if d.length()<.13:
			_tick(s,11)
			return true
		_tick(s,1,d.limit_length())
	return false

static func _target(s,i:int)->void:
	var eye:=Vector3(s.player.pos)+Vector3(.52,1.7,1.18)
	var plate:Vector3=Room.PLATES[i]+Vector3.UP*1.25
	s.set_aim_ray(eye,eye.direction_to(plate))
	s.press("attack")
	_tick(s,2,Vector2.ZERO,{"aim":true})
	_tick(s,24)

static func act(s)->bool:
	var before:int=s.lesson
	match before:
		0:
			_tick(s,82,Vector2.UP,{"run":true})
			_tick(s,14)
		1:
			s.press("dodge")
			_tick(s,26,Vector2.RIGHT)
			_tick(s,24)
		2:
			if not _go(s,0.,-8.52):return false
			s.press("cover")
			_tick(s,29)
		3:
			_tick(s,38,Vector2.LEFT)
			_tick(s,45,Vector2.RIGHT)
			_tick(s,12)
		4:
			if not s.switched:
				s.press("slot4")
				_tick(s,25)
			s.press("slot3")
			_tick(s,23)
		5:
			if s.wall.active():s.press("cover")
			if not _go(s,3.51,-8.48):return false
			_target(s,0)
		6:
			if s.player.pos.z>-11.:
				if not _go(s,4.45,-11.):return false
				if not _go(s,1.77,-19.22):return false
				if not _go(s,1.59,-21.85):return false
			if not _go(s,1.59,-24.27):return false
			s.press("cover")
			_tick(s,16)
			_tick(s,31,Vector2.RIGHT)
			_tick(s,22,Vector2.ZERO,{"aim":true})
			_target(s,1)
		7:
			if s.wall.active():s.press("cover")
			if not _go(s,3.84,-24.21):return false
			if not _go(s,3.24,-29.47):return false
			_tick(s,35,Vector2.ZERO,{"take":true})
		8:
			if not _go(s,0.,-34.):return false
			if not _go(s,0.,-38.64):return false
			_tick(s,112)
			return s.finished
	return s.lesson==before+1

static func walk(game)->bool:
	var s=game.tutorial
	if not s:return false
	for _i in 9:
		if not act(s):
			print("Tutorial driver did not complete ",s.lesson," at ",s.player.pos," hand ",s.player.hand)
			return false
		game._tutorial_step()
		if s.finished:return true
	return false
