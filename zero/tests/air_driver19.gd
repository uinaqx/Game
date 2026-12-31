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

func _color()->void:
	if mobile:
		for row in g.hud.zones:
			if row[0]!="swap":continue
			var e:=InputEventScreenTouch.new()
			e.index=1
			e.position=g.hud.origin+row[1].get_center()*g.hud.ui_scale
			e.pressed=true
			g._input(e)
			e.pressed=false
			g._input(e)
			return
	else:
		var key:=InputEventKey.new()
		key.keycode=KEY_E
		key.physical_keycode=KEY_E
		key.pressed=true
		g._input(key)
		key.pressed=false
		g._input(key)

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
	if not j.scanned and j.thermal:_color()
	var p:Vector2=j.vans[0]
	var target:=-1
	if j.scanned:
		var gap:=INF
		for i in j.attackers.size():
			var u:Dictionary=j.attackers[i]
			if u.hp<=.0 or (u.kind==2 and j.stage==0):continue
			if absf(u.pos.y+j.progress)>35.:continue
			var cost:float=u.pos.y*-1.-j.progress-15.*u.aim
			if cost<gap:
				gap=cost
				target=i
		p=j.lane(j.progress+9.) if target<0 else j.attackers[target].pos
	var delta:Vector2=p-j.cursor
	var shift_px:Vector2=delta*Vector2(1.,j.VERTICAL)*j.box.y/j.field
	shift((shift_px*(1./[.64,1.,1.46][g.shelf.prefs.look])).limit_length(j.box.y*dt*1.34))
	_button(MOUSE_BUTTON_RIGHT,not j.scanned)
	_button(MOUSE_BUTTON_LEFT,target>=0 and delta.length()<2.25 and j.heat<.81)
