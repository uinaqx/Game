## Actual mouse motion, trigger edges and the held secondary button. No
## callback into the assist routine or changes to any unit's attributes.
extends RefCounted
var g
var taps:=0
var mobile:=false
var _x:=Vector2(318.,212.)
var _tracking:=false
var _hold:={}
func _init(scene,phone:=false)->void:
	g=scene
	mobile=phone

func _button(b:int,on:bool)->void:
	if _hold.get(b,false)==on:return
	_hold[b]=on
	var e:=InputEventMouseButton.new()
	e.button_index=b
	e.pressed=on
	e.position=g.job.box*.5
	if mobile:
		var action:="attack" if b==MOUSE_BUTTON_LEFT else "aim"
		for row in g.hud.zones:
			if row[0]!=action:continue
			var finger:=InputEventScreenTouch.new()
			finger.position=g.hud.origin+row[1].get_center()*g.hud.ui_scale
			finger.index=2+b
			finger.pressed=on
			g._input(finger)
			if on:taps+=1
			return
		if on:printerr("FAIL hidden touch button ",action)
		return
	g._input(e)
	if on:taps+=1

func shift(d:Vector2)->void:
	if d.length()<.001:return
	if mobile:
		var start:Vector2=g.job.box*Vector2(.46,.44)
		if not _tracking or not Rect2(g.job.box*.11,g.job.box*.76).has_point(_x+d):
			var e:=InputEventScreenTouch.new()
			e.index=7
			if _tracking:
				e.pressed=false
				e.position=_x
				g._input(e)
			e.pressed=true
			e.position=start
			_x=start
			g._input(e)
			_tracking=true
		var move:=InputEventScreenDrag.new()
		move.index=7
		move.relative=d/1.21
		move.position=_x+move.relative
		_x=move.position
		g._input(move)
	else:
		var move:=InputEventMouseMotion.new()
		move.relative=d
		g._input(move)

func step(dt:float)->void:
	var j=g.job
	var target:=-1
	var gap:=INF
	for i in j.attackers.size():
		var u:Dictionary=j.attackers[i]
		if u.hp<=.0 or absf(u.pos.y+j.progress)>35.:continue
		var cost:float=u.pos.y*-1.-j.progress-15.*u.aim
		if cost<gap:
			gap=cost
			target=i
	var p:Vector2=j.lane(j.progress+9.) if target<0 else j.attackers[target].pos
	var y:float=-.61 if target>=0 and j.attackers[target].kind==3 else j.PLANE
	var shift_px:Vector2=j.cam.unproject_position(j.point(p,y))-j.box*.5
	shift((shift_px*(1./[.64,1.,1.46][g.shelf.prefs.look])).limit_length(j.box.y*dt*1.55))
	_button(MOUSE_BUTTON_LEFT,target>=0 and p.distance_to(j.cursor)<2.25 and j.heat<.90)
