## A hand-painted air-mail run. The route uses seconds of unassisted flight,
## independent of viewport size. A missed obstacle waits for a new command.
extends RefCounted

signal cue(name: String, volume: float, pitch: float)

var done := false
var stage := 0
var total := 3
var mistakes := 0
var reduced := false
var score:int:
	get:return (_gold_seals & 1)+((_gold_seals>>1)&1)+((_gold_seals>>2)&1)

# Each two-digit entry is (occupied heights as bits, open feather lane).
# An exposed route can be crossed at any free height. Gold feathers are optional.
const ROUTES := [
	[[20, 11, 22], [41, 20, 32], [60, 51, 32, 20]],
	[[22, 41, 60, 32], [51, 32, 60, 41], [22, 60, 51, 32, 60]],
	[[60, 32, 51, 22], [60, 51, 32, 60, 51], [32, 60, 51, 60, 32]]
]
const LANDINGS := [[1, 0, 1], [0, 2, 0], [1, 0, 2]]
const DESTINATION := ["码头船长", "缆车站", "露天影院"]
const CONTENTS := ["潮汐表", "检修单", "电影票"]
const HEIGHT_NAME := ["高处", "中间", "低处"]
const LANE_CMD := ["job_fly_high", "job_fly_mid", "job_fly_low"]
const LAUNCH := "job_wing"
const BRAKE := "job_glide"
const CLIMB := "job_climb"
const DIVE := "job_dive"
const DROP := "job_letter"
const CHARGE_TIME := 5.8
const DASH_TIME := .89
const DROP_TIME := .79
const ENTRY := 2.04
const NAVY := Color("123648")
const DEEP := Color("0a2637")
const WHITE := Color("fff8e4")
const WARM := Color("ffe9bd")
const CORAL := Color("f25537")
const BRICK := Color("a53936")
const GOLD := Color("ffce4c")
const TEAL := Color("097b78")
const AQUA := Color("71f7da")
const SAFE := Color("43e9b5")


class Mark:
	var where: float
	var route: int
	var blocked: int
	var aim: int
	var design: int
	var delivery := false
	var crossed := false
	var crossed_at := -100.
	var caught := false
	var slip := false


var _city := 0
var _side := 0
var _marks: Array[Mark] = []
var _ends: Array[float] = []
var _next := 0
var _travel := 0.
var _time := 0.
var _started := false
var _lane := 1
var _altitude := 1.
var _vertical := 0.
var _charge := 1.
var _dash := 0.
var _glide := false
var _holding := false
var _bump := 0.
var _feathers := 0
var _gold_seals := 0
var _collection := 0.
var _receipt := 0.
var _hint := 0.
var _wingbeat := 0.
var _flap := 0.
var _delivery := 0.
var _queued := false
var _warning := 0.
var _hotkey := ""
var _pulse := 0.
var _turn_sound := 0.
var _touch := false
var _pad := false
var _throw_angle := 0.
var _swing := 0.
var _swing_v := 0.


func setup(city: int, side: int, start_stage: int = 0) -> void:
	_city = clampi(city, 0, 2)
	_side = clampi(side, 0, 1)
	stage = clampi(start_stage, 0, total - 1)
	_marks.clear()
	_ends.clear()
	_ends.append(0.)
	var stride: float = [2.06, 1.82, 1.66][_city]
	for leg in total:
		var route: Array = ROUTES[_city][leg]
		var at := _ends[leg] + ENTRY
		for j in route.size():
			var code: int = route[j]
			var mark := Mark.new()
			mark.where = at
			mark.route = leg
			mark.blocked = code / 10
			mark.aim = code % 10
			if _side == 1:
				mark.blocked = ((mark.blocked & 1) << 2) | (mark.blocked & 2) | ((mark.blocked & 4) >> 2)
				mark.aim = 2 - mark.aim
			mark.design = j + leg + _side
			_marks.append(mark)
			at += stride
		var stop := Mark.new()
		stop.where = at + (.37 if leg == total - 1 else 0.)
		stop.route = leg
		stop.aim = LANDINGS[_city][leg]
		if _side == 1:
			stop.aim = 2 - stop.aim
		stop.delivery = leg == total - 1
		_marks.append(stop)
		_ends.append(stop.where)
	done = false
	mistakes = 0
	_started = false
	_next = 0
	_lane = 1
	while _marks[_next].route < stage:
		_lane = _marks[_next].aim
		_marks[_next].crossed = true
		_next += 1
	_altitude = float(_lane)
	_travel = _ends[stage]
	_vertical = 0.
	_charge = 1.
	_dash = 0.
	_glide = false
	_holding = false
	_bump = 0.
	_feathers = 0
	_gold_seals = 0
	_collection = 0.
	_receipt = 0.
	_hint = 0.
	_flap = 0.
	_delivery = 0.
	_queued = false
	_warning = 0.
	_hotkey = ""
	_pulse = 0.
	_turn_sound = 0.
	_swing = 0.
	_swing_v = 0.
	_time = 0.
	_wingbeat = 0.


func _turn(to: int) -> void:
	to = clampi(to, 0, 2)
	if to == _lane:
		return
	_lane = to
	_flap = .3
	_queued = false
	if _turn_sound <= 0.:
		cue.emit("wing", .43, 1.18 - _lane * .115)
		_turn_sound = .19


func _on_approach() -> bool:
	var m := _marks[_next]
	return m.delivery and m.where - _travel <= .84


func _aligned(m: Mark) -> bool:
	return _lane == m.aim and absf(_altitude - m.aim) < .34


func _open(m: Mark) -> bool:
	if m.blocked == 0:
		return _aligned(m)
	if _dash > 0.:
		return true
	return (m.blocked & (1 << _lane)) == 0 and absf(_altitude - _lane) < .64


func input(cmd: String) -> void:
	if cmd in ["climb","dive","glide","fly_high","fly_mid","fly_low","wing","letter"]:
		cmd="job_"+cmd
	if done or _delivery > 0. or _marks.is_empty():
		return
	if cmd == "hint":
		_hint = 6.2
		cue.emit("chime", .56, 1.24)
		return
	if cmd in ["left", BRAKE]:
		_glide = not _glide
		_hotkey = BRAKE
		_pulse = .19
		cue.emit("ui", .68, .87 if _glide else 1.08)
		return
	var launch := cmd in ["ok", "right", LAUNCH, DROP]
	var choice := -1
	if cmd in ["up", CLIMB]:
		choice = maxi(0, _lane - 1)
		_hotkey = CLIMB
	elif cmd in ["down", DIVE]:
		choice = mini(2, _lane + 1)
		_hotkey = DIVE
	elif cmd in ["1", "2", "3"]:
		choice = int(cmd) - 1
		_hotkey = LANE_CMD[choice]
	elif cmd in LANE_CMD:
		choice = LANE_CMD.find(cmd)
		_hotkey = cmd
	elif launch:
		_hotkey = LAUNCH
	else:
		return
	_pulse = .18
	if choice >= 0:
		_turn(choice)
	if not _started:
		_started = true
		_flap = .5
		if _turn_sound <= 0.:
			cue.emit("wing", .72, .94)
		return
	if not launch:
		return
	var m := _marks[_next]
	if _on_approach():
		if _lane == m.aim:
			# A tap during the last wing stroke counts on arrival.
			_queued = true
			if _holding and _aligned(m):
				_hand_over()
		else:
			_warning = .95
			_hint = maxf(_hint, 2.)
			cue.emit("ui", .55, .77)
		return
	if _holding and m.blocked == 0:
		_turn(m.aim)
		return
	if _charge >= .999 and _dash <= 0.:
		_charge = 0.
		_dash = DASH_TIME
		_flap = .48
		cue.emit("wind", .72, 1.05)
	elif _warning <= 0.:
		_warning = .78
		cue.emit("ui", .41, .85)


func _cross(m: Mark) -> void:
	m.crossed = true
	m.crossed_at = _time
	m.slip = _dash > 0. and (m.blocked & (1 << _lane)) != 0
	_holding = false
	if m.blocked == 0:
		if _feathers == ROUTES[_city][stage].size():
			_gold_seals |= 1 << stage
		stage = m.route + 1
		_receipt = .89
		_charge = 1.
		_feathers = 0
		cue.emit("mail", .85, 1.13)
	elif _aligned(m):
		m.caught = true
		_feathers += 1
		_collection = .46
		_charge = minf(1., _charge + .57)
		cue.emit("chime", .69, .91 + _feathers * .08)
	elif m.slip:
		cue.emit("perfect", .45, 1.21)
	_next += 1


func _hand_over() -> void:
	_queued = false
	_delivery = .001
	_throw_angle = _swing
	_dash = 0.
	_flap = .32
	cue.emit("wing", .73, 1.29)


func _physics(delta: float) -> void:
	var dt := delta
	_time += dt
	_hint = maxf(0., _hint - dt)
	_pulse = maxf(0., _pulse - dt)
	_turn_sound = maxf(0., _turn_sound - dt)
	_warning = maxf(0., _warning - dt)
	_bump = maxf(0., _bump - dt)
	_collection = maxf(0., _collection - dt)
	_receipt = maxf(0., _receipt - dt)
	_flap = maxf(0., _flap - dt)
	_dash = maxf(0., _dash - dt)
	_charge = minf(1., _charge + dt / CHARGE_TIME)
	# A damped spring gives independent head, chest and parcel follow-through.
	var accel := 226. * (float(_lane) - _altitude) - 26. * _vertical
	_vertical += dt * accel
	_altitude += dt * _vertical
	_swing_v += dt * (clampf(accel * .17, -14., 14.) - 72. * _swing - 7.5 * _swing_v)
	_swing = clampf(_swing + dt * _swing_v, -.55, .55)
	_wingbeat = fposmod(_wingbeat + dt * (11.1 + (_flap * 9.) + (_dash * 8.)), TAU)
	if not _started or done:
		return
	if _delivery > 0.:
		_delivery = minf(DROP_TIME, _delivery + dt)
		if _delivery >= DROP_TIME:
			done = true
			if _feathers == ROUTES[_city][stage].size():
				_gold_seals |= 1 << stage
			cue.emit("mail", 1., 1.)
		return
	var m := _marks[_next]
	if _holding:
		if m.delivery:
			if _queued and _aligned(m):
				_hand_over()
		elif _open(m) and _bump <= .25:
			_cross(m)
		return
	var speed := .57 if _glide else 1.
	if _hint > 0.:
		speed = minf(speed, .68)
	if _dash > 0.:
		speed *= 1.72
	if m.blocked == 0:
		speed *= lerpf(.69, 1., smoothstep(0., .89, m.where - _travel))
	_travel = minf(m.where, _travel + dt * speed)
	if _travel < m.where:
		return
	if m.delivery:
		_holding = true
		cue.emit("bell", .68, 1.17)
		if _queued and _aligned(m):
			_hand_over()
	elif _open(m):
		_cross(m)
	else:
		# Stall right before the obstruction. The player keeps all progress
		# and gets a fresh burst to slip past, or can simply change altitude.
		_holding = true
		_hint = maxf(_hint, 2.4)
		if m.blocked != 0:
			mistakes += 1
			_bump = .58
			_charge = 1.
			cue.emit("warn", .48, 1.08)
		else:
			cue.emit("bell", .51, .96)


func tick(dt: float) -> void:
	if dt <= 0. or _marks.is_empty():
		return
	# Keep the spring stable across uneven WebView frame rates and live pauses.
	var slices := maxi(1, ceili(dt * 90.))
	for i in slices:
		_physics(dt / float(slices))


func instruction() -> String:
	if done:
		return ["船长拿到潮汐表了！", "站长收到检修单啦！", "观众收到电影票了！"][_city]
	if not _started:
		if _pad:
			return "上下选择高度，跟着金羽飞。"
		if _touch:
			return "点金羽起飞。点天空就能换高度。"
		return "点金羽选高度，或者按上下键起飞。"
	if _delivery > 0.:
		return ["船长，接住潮汐表！", "站长，缆车检修单！", "看电影的，接住票！"][_city]
	var m := _marks[_next]
	var action := "A 键" if _pad else "空格"
	if _on_approach():
		if not _aligned(m):
			return "飞到" + HEIGHT_NAME[m.aim] + "的绿圈，再" + ("点收件人。" if _touch else "按"+action+"投递。")
		if _touch:
			return "对准了！点收件人，把" + CONTENTS[_city] + "交给他。"
		return "对准了！按" + action + "投递。"
	if _holding and m.blocked == 0:
		return "点绿圈，对准邮戳。" if _touch else "按"+action+"，对准邮戳。"
	if m.blocked == 0:
		return "飞到" + HEIGHT_NAME[m.aim] + "，穿过绿圈盖邮戳。"
	if _holding:
		return "点亮起的高度绕开，或点冲刺。" if _touch else "换高度绕开，或按"+action+"冲过去。"
	if _warning > 0.:
		return "再捡些金羽，就能冲刺了。"
	if _hint > 0.:
		return "沿青色虚线飞，慢飞可以多看一会儿。"
	if _glide:
		return "慢飞中。点常速恢复速度。" if _touch else "慢飞中。按左方向键恢复速度。"
	if _pad:
		return "上下换高度，按 A 键冲刺。"
	return "点金羽换高度，冲刺能穿过障碍。" if _touch else "点金羽换高度，空格冲刺穿过障碍。"


## Automated route checks use the same commands a player can press.
func pilot() -> String:
	if done or _delivery > 0. or _marks.is_empty():
		return ""
	var m := _marks[_next]
	if _lane != m.aim:
		return str(m.aim + 1)
	if not _started:
		return "ok"
	if m.delivery and _holding and _aligned(m):
		return "ok"
	if m.blocked != 0 and _charge >= .999 and _dash <= 0. and m.where - _travel < 1.04:
		return "ok"
	return ""


# The illustrated postcard is one batched canvas operation. Geometry clips to the
# aperture, including silhouettes partway on screen. HUD lettering stays native.
var _view := Rect2()
var _bird := Vector2.ZERO
var _scale := 1.
var _pace := 1.
var _reach := 1.
var _roost := Vector2.ZERO
var _roof := Vector2.ZERO
var _form := Transform2D.IDENTITY
var _unit := 1.
var _opacity := 1.
var _verts := PackedVector2Array()
var _hues := PackedColorArray()
var _ix := PackedInt32Array()
var _circle := PackedVector2Array()
var _small_circle := PackedVector2Array()
var _hue24 := PackedColorArray()
var _hue12 := PackedColorArray()


func _at(x: float, y: float, size: float = 1., angle: float = 0.) -> void:
	_unit = size
	var right := Vector2.from_angle(angle) * size
	_form = Transform2D(right, Vector2(-right.y, right.x), Vector2(x, y))


func _clip_edge(p: PackedVector2Array, axis: int, limit: float, keep_less: bool) -> PackedVector2Array:
	if p.size() < 3:
		return PackedVector2Array()
	var out := PackedVector2Array()
	var q := p[-1]
	var before := q[axis] <= limit if keep_less else q[axis] >= limit
	for v in p:
		var inside := v[axis] <= limit if keep_less else v[axis] >= limit
		if inside != before:
			out.append(q.lerp(v, (limit - q[axis]) / (v[axis] - q[axis])))
		if inside:
			out.append(v)
		q = v
		before = inside
	return out


func _face(points: PackedVector2Array, hue: Color, convex := true) -> void:
	if hue.a < .005 or points.size() < 3:
		return
	hue.a *= _opacity
	var lo := points[0]
	var hi := lo
	for v in points:
		lo = lo.min(v)
		hi = hi.max(v)
	var a := _view.position
	var b := _view.end
	if hi.x <= a.x or hi.y <= a.y or lo.x >= b.x or lo.y >= b.y:
		return
	if lo.x < a.x:
		points = _clip_edge(points, 0, a.x, false)
	if hi.x > b.x:
		points = _clip_edge(points, 0, b.x, true)
	if lo.y < a.y:
		points = _clip_edge(points, 1, a.y, false)
	if hi.y > b.y:
		points = _clip_edge(points, 1, b.y, true)
	var n := points.size()
	if n < 3:
		return
	var first := _verts.size()
	if convex:
		for i in range(1, n - 1):
			_ix.append(first)
			_ix.append(first + i)
			_ix.append(first + i + 1)
	else:
		var tris := Geometry2D.triangulate_polygon(points)
		if tris.is_empty():
			return
		for i in tris:
			_ix.append(first + i)
	_verts.append_array(points)
	for i in n:
		_hues.append(hue)


func _poly(xy: PackedFloat32Array, color: Color, convex := false) -> void:
	var p := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		p.append(_form * Vector2(xy[i], xy[i + 1]))
	_face(p, color, convex)


func _rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	if w <= .001 or h <= .001:
		return
	var start := _form * Vector2(x, y)
	# The many windowpanes and facades are axis aligned and need no
	# intermediate polygon, clipping passes or triangulation.
	if _form.x.y == 0. and _form.x.x > 0.:
		var far := (start + Vector2(w,h)*_unit).min(_view.end)
		start = start.max(_view.position)
		if start.x >= far.x or start.y >= far.y:
			return
		var first := _verts.size()
		_verts.append(start)
		_verts.append(Vector2(far.x,start.y))
		_verts.append(far)
		_verts.append(Vector2(start.x,far.y))
		color.a *= _opacity
		for j in 4:
			_hues.append(color)
		_ix.append(first)
		_ix.append(first+1)
		_ix.append(first+2)
		_ix.append(first)
		_ix.append(first+2)
		_ix.append(first+3)
		return
	var dx := _form.x * w
	var dy := _form.y * h
	_face(PackedVector2Array([start, start + dx, start + dx + dy, start + dy]), color)


func _oval(x: float, y: float, rx: float, ry: float, color: Color, tilt := 0.) -> void:
	# Transform pre-sampled circles in a single native array operation.
	var centre := _form * Vector2(x, y)
	var radius := _unit * maxf(rx, ry)
	var small := radius < 8.
	var matrix := Transform2D(_form.x.rotated(tilt)*rx, _form.y.rotated(tilt)*ry, centre)
	var points := matrix * (_small_circle if small else _circle)
	var ext := Vector2.ONE*radius
	if not _view.has_point(centre-ext) or not _view.has_point(centre+ext):
		_face(points,color)
		return
	var first := _verts.size()
	_verts.append_array(points)
	color.a *= _opacity
	if small:
		_hue12.fill(color)
		_hues.append_array(_hue12)
	else:
		_hue24.fill(color)
		_hues.append_array(_hue24)
	for i in range(first+1,first+points.size()-1):
		_ix.append(first)
		_ix.append(i)
		_ix.append(i+1)


func _dot(x: float, y: float, r: float, color: Color) -> void:
	_oval(x, y, r, r, color)


func _line(x: float, y: float, u: float, v: float, color: Color, width: float = 1.) -> void:
	var a := _form * Vector2(x, y)
	var b := _form * Vector2(u, v)
	var len := a.distance_to(b)
	if len < .03:
		return
	var n := (b - a).orthogonal() * (maxf(.84, width * _unit) * .5 / len)
	_face(PackedVector2Array([a - n, a + n, b + n, b - n]), color)


func _spark(x: float, y: float, r: float, c: Color) -> void:
	_poly([x, y-r, x+r*.18, y-r*.19, x+r*.71, y, x+r*.18, y+r*.19,
		x, y+r, x-r*.18, y+r*.19, x-r*.71, y, x-r*.18, y-r*.19], c)


func _batch(ui) -> void:
	if not _ix.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ui.get_canvas_item(), _ix, _verts, _hues)
	_verts.clear()
	_hues.clear()
	_ix.clear()


func _lane_y(height: float) -> float:
	return _view.position.y + _view.size.y * (.208 + height * .244)


func _scroll() -> float:
	return _travel * _pace * (.22 if reduced else 1.)


func _cloud(x: float, y: float, s: float, shade: Color, top: Color) -> void:
	_at(x, y, s)
	_oval(-3, 7, 68, 9, shade)
	_oval(-13, -1, 36, 11, top)
	_oval(9, -8, 24, 21, top)
	_oval(33, -3, 20, 12, top)
	_oval(0, 3, 73, 6, top)
	_oval(68, 12, 32, 2, Color(top, .64))


func _sky(ui) -> void:
	var a := _view.position
	var w := _view.size.x
	var h := _view.size.y
	var horizon := .84 * h
	var high: Color = [Color("399fc9"), Color("dd7972"), Color("252d60")][_city]
	var low: Color = [Color("ffe7b3"), Color("ffe591"), Color("a77dad")][_city]
	ui.blend(_view, high, low)
	_at(a.x, a.y)
	var sx := w * (.569 if _side == 0 else .425)
	var sy := h * .226
	var sun := minf(.145 * w, .17 * h)
	var light: Color = [Color("fff7bf"), Color("ffefb8"), Color("f2eadc")][_city]
	for i in range(4,0,-1):
		_dot(sx, sy, sun*(1.+i*.30), Color(light,.062))
	_dot(sx, sy, sun, light)
	if _city == 1:
		for i in 4:
			_rect(sx-sun, sy+sun*(.22 + .17*i), sun*2, .017*sun, Color(high,.36))
	if _city == 2:
		_dot(sx-sun*.38, sy-sun*.35, sun*.17, Color("ded9d0"))
		_dot(sx-sun*.1, sy-sun*.62, sun*.09, Color("ded9d0"))
		for i in 18:
			var twinkle := 1. if reduced else .74+.26*cos(i*4.9+_time*3.)
			_spark(w*fmod(.07+i*.618,1.), h*(.054+fmod(i*.2917,.5)), 4.*twinkle, Color(WHITE,.78))
	var sky_cloud: Color = [Color("fff6da"),Color("ffe5bc"),Color("b19bc1")][_city]
	var under: Color = [Color("bfe3dc"),Color("efab99"),Color("70689a")][_city]
	var unit := minf(w / 624., h / 309.)
	var move := _scroll() + (_time * 56. if not reduced else 0.)
	for i in 5:
		var x := fposmod((i*.246+.11)*w - move*.058 + 148.*unit, w + 296.*unit) - 148.*unit
		var y := h * (.127 + fmod(.311 + i*.395, .45))
		_cloud(a.x+x, a.y+y, unit*(.56+(.20 if i%2 else .43)), Color(under,.76), Color(sky_cloud,.84))
	# Layered folded-paper ridges. The port has the lowest horizon.
	var far: Color = [Color("83c6c8"), Color("d39172"), Color("60588a")][_city]
	var close: Color = [Color("57aab3"), Color("a66653"), Color("474b72")][_city]
	_at(a.x, a.y)
	for level in 2:
		var mountain := far if level == 0 else close
		var segment := minf(203.*unit,w*.33)
		var offset := _scroll()*(.045 if level == 0 else .092)
		var n := ceili(w/segment)+3
		var first := floori(offset/segment)
		for j in range(-1, n):
			var k := first+j
			var x := j*segment-fposmod(offset,segment)
			var peak := h*(.65-.17*absf(sin(k*2.813+level*1.82)) + .094*level)
			if _city == 1:
				peak -= .14*h
			var tip := x + (.37+.14*sin(k*1.47))*segment
			_poly([x-segment*.48,horizon, x+segment*.17,peak+h*.064, tip,peak,
				tip+segment*.21,peak+h*.026, x+segment*1.60,horizon], mountain, true)
			_poly([tip,peak,tip+segment*.21,peak+h*.026,x+segment*1.60,horizon,
				tip+segment*.22,horizon], Color(close,.31), true)
	_town(unit)
	_at(a.x, a.y)
	var surface: Color = [Color("228ea3"),Color("684e40"),Color("162d48")][_city]
	_rect(0, horizon, w, h-horizon, surface)
	if _city == 0:
		_rect(0, horizon, w, h*.038, Color("45bdb9"))
		for i in 24:
			var y := horizon+h*(.02+fmod(.731*i,.135))
			var x := fposmod(w*i*.619-move*(.23+.046*(i%3)), w + 75.)-55.
			_rect(x,y,unit*(12+i%5*8),maxf(1.,unit*1.8), Color(WHITE,.34 if i%2 else .7))
		for i in 9:
			var x := sx + cos(i*1.72)*sun*.46 + (0. if reduced else 3.*sin(_time*1.7+i))
			_rect(x-sun*.31, horizon+h*(.013+i*.016), sun*(.59-.037*i), maxf(1.,unit*2.), Color(WARM,.67))
		# Two fishing boats on different wave trains.
		for j in 2:
			var boat_s := unit*(.54+.19*j)
			var px := a.x+fposmod(w*(.23+.71*j)+move*.121+68.*boat_s,w+132.*boat_s)-66.*boat_s
			_sail(px,a.y+h*(.897+.059*j),boat_s,j)
		_boat(a.x+fposmod(w*.72-_scroll()*.28+104.*unit,w+208.*unit)-104.*unit,a.y+h*.936,unit*.79)
	elif _city == 1:
		for row in 2:
			var step := unit*(58.-8.*row)
			var speed := .25+.16*row
			for i in range(-1,ceili(w/step)+3):
				var x := step*i-fposmod(_scroll()*speed,step)
				var y := horizon+h*(.035+row*.077)
				_oval(x,y,step*.67,h*.065,Color("657444") if not row else Color("344f40"))
				_oval(x,y-h*.021,step*.56,h*.038,Color("b7ad55") if not row else Color("788448"))
				if (i+floori(_scroll()*speed/step))%3==0:
					_oval(x-5.*unit,y-unit*9.,7.3*unit,2.9*unit,Color("ddcc68"),.34)
					_oval(x+5.*unit,y-unit*8.,6.8*unit,2.6*unit,Color("c3bc60"),-.31)
	else:
		for i in 24:
			var xx := fposmod(w*i*.62-_scroll()*.34, w+73.)-55.
			var cc: Color = [Color("f9947f"),Color("9cf5e5"),Color("aea1e7")][i%3]
			_rect(xx,horizon+h*(.012+fmod(.153*i,.142)),unit*(11.+(i%7)*6.),unit*2.5,Color(cc,.48))
		_rect(0,horizon+h*.032,w,unit*3.4,Color("19213b"))
		_rect(0,horizon+h*.032+unit*3.4,w,unit*1.5,Color("8677a8"))
		# The cinema line runs behind the courier.
		_train(a.x+fposmod(w*.168+move*.23+183.*unit,w+370.*unit)-182.*unit,a.y+h*.872,unit*.79)


func _town(unit: float) -> void:
	var a := _view.position
	var w := _view.size.x
	var h := _view.size.y
	var horizon := h*.848
	var step := minf(w*.127,78.*unit)
	var scroll := _scroll()*.176
	var distance := floori(scroll/step)
	var color_sets := [
		[Color("f9c07c"), Color("f1dda6"), Color("74bdbb"), Color("e79271")],
		[Color("d9995c"), Color("c97746"), Color("ebae5e"), Color("ae6952")],
		[Color("46446f"), Color("334162"), Color("414677"), Color("604870")]
	]
	var trim: Color = [Color("376d7a"), Color("66443a"), Color("222f50")][_city]
	var roof: Color = [Color("cc6749"), Color("69504b"), Color("31365c")][_city]
	var window: Color = [Color("508298"), Color("ffdf8d"), Color("ffca92")][_city]
	_at(a.x, a.y)
	for i in range(-1, ceili(w/step)+3):
		var id := i+distance+7
		var x := i*step-fposmod(scroll,step)
		var height := h*(.082+absf(sin(id*2.27))*.107)
		if _city == 2:
			height *= 1.46
		var top := horizon-height
		var paint: Color = color_sets[_city][(id*3+id/3)%4]
		_rect(x,top,step+1.,height,paint)
		_rect(x+step*.78,top,step*.22,height,Color(trim,.34))
		if _city == 2:
			_rect(x-2.,top-3.,step+4.,4.,roof)
			_rect(x+step*.09,top-h*.026,step*.43,h*.026,paint)
			_rect(x+step*.12,top-h*.038,step*.04,h*.016,trim)
			_rect(x+step*.07,top+height*.48,step*.55,2.,Color("75d7cb") if id%2 else Color("ed8e9e"))
		elif _city == 1:
			_poly([x-step*.1,top+2., x+step*.23,top-step*.28, x+step*.66,top-step*.28, x+step*1.1,top+2.],roof,true)
			_rect(x-step*.12,top-1.,step*1.24,step*.049,trim)
			_rect(x+step*.12,top+1.,step*.068,height,Color(trim,.68))
			_rect(x+step*.68,top+1.,step*.065,height,Color(trim,.68))
		else:
			_poly([x-step*.075,top+2.,x+step*.18,top-step*.2,x+step*.61,top-step*.2,x+step*1.04,top+2.],roof,true)
			_rect(x+step*.53,top-step*.25,step*.107,step*.25,Color("d79973"))
			_rect(x-step*.04,top+1.,step*1.07,step*.04,Color("ffdcb3"))
		for j in range(3 if height>unit*53. else 2):
			for k in 3:
				if (j+2*k+id)%7==0:
					continue
				var tint := window if _city == 0 or posmod(j+k*2+id,3) else trim
				_rect(x+(k*.205+.137)*step,top+(j*.28+.14)*height,
					step*.088, minf(height*.19,unit*10.),Color(tint,.79))
		# Street-level details pass more quickly than the silhouettes above.
		if _city == 0 and id%3 == 1:
			var left := x+step*.065
			var py := horizon - minf(step*.25, height*.5)
			_rect(left,py,step*.56,horizon-py,Color("417588"))
			for k in 7:
				_rect(left+k*step*.083,py,step*.083,step*.088,WARM if k%2 else Color("cb5639"))
		elif _city == 1 and id%2==1:
			_rect(x+step*.8,top,step*.026,height*.27,trim)
			_oval(x+step*.81,top+height*.3,step*.065,step*.10,Color("cc452d"))
			_oval(x+step*.802,top+height*.3,step*.033,step*.092,Color("ffab42"))
		elif _city == 2 and id%4==0:
			_rect(x+step*.75,top+height*.19,step*.186,height*.53,Color("b5588f"))
			for k in 3:
				_rect(x+step*.798,top+height*(.24+.157*k),step*.085,height*.088,Color("ffe893"))
	var lx := a.x+fposmod(w*(.824 if _side==0 else .569)-scroll+127.*unit,w+254.*unit)-127.*unit
	_landmark(lx,a.y+h*.851,minf(unit,h*.0033))
	if _city == 1:
		_at(a.x, a.y)
		_line(0,h*.70,w,h*.43,Color("765a51"),unit*1.6)
		var tx := fposmod(w*.34+_scroll()*.11,w+65.*unit)-26.*unit
		_cabin(a.x+tx,a.y+h*(.70-.27*tx/w)+17.*unit,unit*.446,false)


func _landmark(x: float,y: float,s: float) -> void:
	_at(x,y,s)
	if _city == 0:
		# Clock lighthouse over the ferry terminal.
		var blue := Color("427e87")
		var wall := Color("ffedc7")
		_poly([-21,0,-15,-94,16,-94,22,0],wall,true)
		_poly([7,0,8,-94,16,-94,22,0],Color("cead81"),true)
		for dy in [-37.,-65.]:
			_rect(-14,dy,27,6,Color("e58058"))
		_rect(-5,-29,9,29,blue)
		_dot(0,-57,11.7,blue)
		_dot(0,-57,9.,wall)
		_line(0,-57,0,-63,blue,1.6)
		_line(0,-57,4,-55,blue,1.6)
		_rect(-22,-88,44,7,blue)
		_rect(-12,-106,24,19,Color("4f8e95"))
		_rect(-8,-104,16,14,Color("ffdc78"))
		_line(0,-104,0,-89,blue,2)
		_poly([-17,-105,-2,-120,2,-120,17,-105],Color("e6734b"),true)
		_line(0,-119,0,-135,blue,1.8)
		_poly([1,-135,21,-131,1,-126],Color("ed633f"),true)
	elif _city == 1:
		# Three eaves and a finial cut from the same warm card.
		_rect(-21,-91,42,91,Color("b15d38"))
		_line(0,-113,0,-144,Color("72533d"),2.6)
		_dot(0,-141,3.2,Color("ffda7a"))
		for j in 3:
			var width := 47.-j*8.
			var top := -44.-j*31.
			_rect(-width*.56,top,width*1.12,29,Color("ab633f"))
			for k in range(-2,3):
				_rect(k*width*.205-2.4,top+5.,4.8,11,Color("ffe498"))
			_poly([-width,top-4,-width*.66,top-7,-7,top-23,7,top-23,width*.66,top-7,
				width,top-4,width*.8,top+1,-width*.8,top+1],Color("414e49"),true)
			_line(-width*.82,top,width*.82,top,Color("ffc366"),2.4)
		for j in range(3):
			var dx := -58.+j*59.
			var high := 32.+13.*cos(2.*j)
			_rect(dx-2,-high,4,high,Color("744c3b"))
			_dot(dx,-high,22,Color("e8a337"))
			_dot(dx+6,-high-8,14,Color("f6c84d"))
	else:
		# Cinema tower, two Art Deco shoulders and a neon star.
		_rect(-43,-78,86,78,Color("242c50"))
		_rect(-31,-107,62,107,Color("363457"))
		_rect(-14,-131,28,131,Color("292a56"))
		for dx in [-26.,-9.,7.,24.]:
			_rect(dx,-92,2.3,78,Color("5fbfbf"))
		for dy in [-73.,-63.,-53.]:
			_rect(-41,dy,82,2,Color("cc7698"))
		_dot(0,-110,19.,Color("db678f"))
		_dot(0,-110,16.,Color("323257"))
		_spark(0,-110,12.,Color("ffe394"))
		_rect(-36,-40,72,23,Color("ef877f"))
		_rect(-32,-37,64,17,Color("ffe7bc"))
		for i in 8:
			_rect(-28.+i*7.4,-35,4.,13.,Color("904573"))


func _sail(x: float,y: float,s: float,index: int) -> void:
	var tilt := 0. if reduced else .029*sin(_time*1.74+index)
	_at(x,y,s,tilt)
	var side := Color("457782")
	_oval(-3,1.,60.,2.8,Color("ccf3da"))
	_poly([-41,-13,41,-13,25,0,-29,0],side,true)
	_rect(-35,-11,69,4,Color("eead4e"))
	_line(3,-14,3,-82,side,3)
	_poly([6,-78,32,-16,6,-16],WHITE,true)
	_poly([-1,-73,-3,-16,-38,-16],Color("fff0ce"),true)
	_poly([-14,-54,-1,-54,-2,-40,-23,-40],CORAL if index else Color("4696b6"),true)
	_poly([1,-82,-20,-77,1,-72],CORAL,true)


func _boat(x: float, y: float, s: float) -> void:
	_at(x, y, s)
	_poly([-73,-17,71,-17,53,1,-51,1], Color("225370"),true)
	_rect(-60,-12,122,3,Color("f3ad64"))
	_rect(-42,-39,88,22,Color("ffeac6"))
	_rect(-23,-54,49,15,Color("ffeac6"))
	_rect(-22,-65,10,12,Color("b65846"))
	_rect(-22,-68,10,4,Color("244962"))
	_rect(-50,-42,101,4,Color("cc6542"))
	for i in 7:
		_rect(-35+i*11.,-34,6,9,Color("4d8392"))
	_rect(-16,-53,40,7,Color("578ca1"))
	_line(-5,-55,-5,-76,NAVY,1.4)
	_poly([-5,-76,-21,-72,-5,-68],CORAL,true)
	_oval(0,1,76,2,Color("dcebc3"))
	_oval(-81,6,28,1.8,Color("d6f3dc"))


func _train(x: float,y: float,s: float) -> void:
	_at(x,y,s)
	for k in range(-1,2):
		var dx := k*91.
		_rect(dx-43,-36,86,35,Color("2f526b"))
		_rect(dx-41,-33,82,19,Color("b7dadb"))
		_rect(dx-42,-11,84,4,Color("da7187"))
		for j in 7:
			_rect(dx-37+j*11.,-31,8,14,Color("ffd995") if (j+k)%4 else Color("5b7097"))
	_rect(-133,-1,266,3,Color("dbbda4"))


func _cabin(x: float, y: float, s: float, near: bool) -> void:
	_at(x,y,s)
	var edge := NAVY if near else Color("754948")
	_poly([-46,-32,-35,-41,34,-41,46,-32,49,24,38,41,-35,41,-49,27],edge,true)
	_poly([-43,-31,-36,-37,34,-37,43,-31,46,24,37,37,-35,37,-45,25],Color("d54431"),true)
	_rect(-44,-28,88,35,Color("ffde97"))
	for j in 4:
		_rect(-40+j*21.,-25,17,28,Color("295e6a"))
		_rect(-39+j*21.,-22,15,12,Color("6e9990"))
	_rect(-46,9,92,4,Color("ffba50"))
	_rect(-44,26,88,4,Color("962e31"))
	_line(-18,-38,-4,-62,edge,4.7)
	_line(18,-38,4,-62,edge,4.7)
	_rect(-15,-65,30,6,edge)
	for k in [-8.,8.]:
		_dot(k,-66,5.,edge)
		_dot(k,-66,2.5,GOLD)
	if near:
		_poly([-39,-23,-30,-23,-39,-10],Color("ffedca"),true)
		_rect(-6,14,12,11,Color("fff5d5"))
		_line(-6,14,0,20,CORAL,1.8)
		_line(6,14,0,20,CORAL,1.8)


func _hoist(x: float, y: float, s: float) -> void:
	var roof := _view.position.y
	_at(0,0)
	for k in [-1.,1.]:
		_line(x+k*7.*s,roof,x+k*7.*s,y-33.*s,NAVY,3.*s)
		_line(x+k*7.*s+s,roof,x+k*7.*s+s,y-33.*s,WARM,s)
	if _city == 0:
		_at(x,y,s)
		_line(-36,-32,-6,-60,NAVY,4.5)
		_line(36,-32,6,-60,NAVY,4.5)
		_rect(-51,-36,102,75,NAVY)
		_rect(-47,-32,94,67,Color("b44b32"))
		for k in 6:
			_rect(-44+k*15.,-30,13,62,Color("db7140") if k%2 else Color("e78645"))
		_line(-40,-29,40,29,Color("873c2d"),9)
		_line(-40,29,40,-29,Color("ffd184"),6)
		for k in [-44.,33.]:
			_rect(k,-34,11,71,Color("ffdfa1"))
			_dot(k+5.5,-28,2.4,NAVY)
			_dot(k+5.5,31,2.4,NAVY)
		_rect(-48,-35,96,6,Color("ffbc52"))
		_rect(-48,31,96,5,Color("983e2d"))
	elif _city == 1:
		_cabin(x,y,s,true)
	else:
		# A row of hot lights swung down for the cinema opening.
		_at(x,y,s)
		_rect(-9,-68,18,41,DEEP)
		_rect(-52,-35,104,70,DEEP)
		_rect(-48,-31,96,62,Color("bf4655"))
		_rect(-45,-23,90,44,Color("ff9b66"))
		for j in 8:
			_rect(-42+j*11.,-29,6,4,WHITE)
			_rect(-42+j*11.,25,6,4,WHITE)
		for k in [-29.,0.,29.]:
			_dot(k,0,14.,Color("732f51"))
			_dot(k,0,10.,Color("f86150"))
			_dot(k-3,-3,4.,Color("ffc466"))
		_line(-33,37,-19,47,NAVY,4)
		_line(33,37,19,47,NAVY,4)
		_rect(-20,45,40,4,NAVY)


func _below(x: float, y: float, s: float) -> void:
	var bottom := _view.end.y
	_at(x,y,s)
	var h := (bottom-y)/s
	if _city == 0:
		# A channel beacon with a brass lamp and a red-striped mast.
		_poly([-14,0,14,0,28,h,-28,h],NAVY,true)
		_poly([-11,0,11,0,24,h,-24,h],WARM,true)
		for i in range(1,ceili(h/33.)):
			var w := lerpf(12.,24.,33.*i/h)
			_rect(-w,33.*i,w*2.,14.,CORAL)
		_rect(-30,-20,60,53,NAVY)
		_rect(-25,-16,50,43,Color("ffba4d"))
		_rect(-21,-13,18,36,Color("fff5b2"))
		_rect(1,-16,4,43,BRICK)
		_rect(-37,23,74,9,NAVY)
		_rect(-32,26,64,3,WARM)
		_poly([-38,-19,-8,-42,8,-42,38,-19], NAVY,true)
		_poly([-30,-22,-7,-38,7,-38,30,-22], CORAL,true)
		_dot(0,-43,5.6,GOLD)
		_rect(-39,h-21,78,21,NAVY)
		_rect(-34,h-19,68,9,CORAL)
	elif _city == 1:
		# A parasol over a tea seller. The mast is also in the flight path.
		_rect(-11,7,22,h,Color("75473c"))
		_rect(-7,7,6,h,Color("f0aa56"))
		_poly([-61,8,-47,-14,-4,-36,4,-36,47,-14,61,8,56,18,-56,18],NAVY,true)
		_poly([-56,6,-44,-11,-3,-32,3,-32,44,-11,56,6],Color("de5239"),true)
		_poly([-40,6,-29,-12,-2,-32,-13,6],WARM,true)
		_poly([13,6,2,-32,29,-12,40,6],WARM,true)
		_rect(-55,8,110,7,Color("cf3a2c"))
		_dot(0,-36,5.3,GOLD)
		for k in [-45.,45.]:
			_line(k,17,k,33,NAVY,2.4)
			_oval(k,33,4.7,9.,GOLD)
		_rect(-33,h-26,66,26,Color("724133"))
		_rect(-36,h-29,72,9,Color("ffae50"))
	else:
		_rect(-27,15,54,h,Color("1b2e4b"))
		_rect(-21,15,42,h,Color("903958"))
		for k in range(ceili(h/29.)):
			_rect(-15,25+k*29.,30,11.,Color("ffc06d"))
		_dot(0,0,47.,DEEP)
		_dot(0,0,42.,Color("ed6068"))
		_dot(0,0,35.,Color("44355e"))
		_spark(0,0,30.,Color("ffda91"))
		for i in 10:
			var t := i*TAU/10.
			_dot(cos(t)*39,sin(t)*39,2.7,Color("ffebb6"))


func _float_hazard(x: float,y: float,s: float,index: int) -> void:
	var wobble := 0. if reduced else sin(_time*2.06+index)
	_at(x, y+s*wobble*3.1, s, wobble*.094)
	if _city == 0:
		# A carp windsock with split, wind-blown streamers.
		_poly([-31,-23,-74,-26,-63,0,-76,28,-30,18],NAVY)
		_poly([-31,-19,-68,-22,-57,0,-70,22,-30,12],CORAL)
		var tip := wobble*5.
		_line(-70,-17,-89,-11+tip,CORAL,4.)
		_line(-68,18,-84,19-tip,WHITE,4.)
		_oval(0,0,51,34,NAVY)
		_oval(0,0,48,30,Color("f05d38"))
		_oval(-8,0,20,28,Color("ffbc4b"))
		_oval(-3,0,16,28,Color("ea5632"))
		_dot(26,-8,13.,WARM)
		_dot(28,-7,7.,NAVY)
		_dot(30,-9,2.2,WHITE)
		_oval(45,8,6,11,Color("8b362f"),.14)
	elif _city == 1:
		_rect(-15,-44,30,88,NAVY)
		_rect(-12,-43,24,84,GOLD)
		_oval(0,0,38,40,NAVY)
		_oval(0,0,34,36,Color("c43a2d"))
		_oval(0,0,25,36,Color("ef5b34"))
		_oval(-4,0,12,36,Color("ffad46"))
		for k in [-33.,32.]:
			_rect(-19,k-2,38,5,BRICK)
		_line(0,42,wobble*5.,55,CORAL,4.5)
		_oval(wobble*5.,58,5,9,GOLD)
	else:
		_line(-1,-21,-1,37,NAVY,5.3)
		_line(-1,37,12,44,NAVY,5.3)
		_line(12,44,23,33,NAVY,5.3)
		_dot(0,-41,4.7,GOLD)
		_poly([-57,2,-46,-22,-25,-35,0,-41,25,-35,46,-22,57,2],NAVY,true)
		_poly([-52,-1,-42,-20,-23,-32,0,-37,23,-32,42,-20,52,-1],Color("ed5362"),true)
		_poly([-36,0,-27,-20,0,-37,-12,0],Color("ffa989"),true)
		_poly([12,0,0,-37,27,-20,36,0],Color("ffa989"),true)
		for j in 4:
			_oval((j-1.5)*27.,1,14,7,NAVY)


func _danger(x: float,y: float,s: float,focus: bool) -> void:
	_at(x,y,s)
	if focus:
		_dot(0,0,27.,Color("ff755268"))
	_dot(0,0,21.,Color("8f2c36"))
	_dot(0,0,18.7,WHITE)
	_dot(0,0,15.6,Color("e24736"))
	_poly([-2.8,-10.4,2.8,-10.4,1.9,2.8,-1.9,2.8],WHITE,true)
	_dot(0,8,2.6,WHITE)


func _feather(x: float,y: float,s: float,phase: float) -> void:
	_at(x,y,s,0. if reduced else .061*sin(phase))
	var glint := 1. if reduced else .78+.22*sin(phase*1.52)
	_dot(0,0,38.+glint*4.,Color("fff3a63b"))
	_dot(0,0,31.,Color("99501b"))
	_dot(0,-1,28.,Color("fff5aa"))
	_dot(0,0,24.5,Color("ffbf32"))
	_dot(0,0,21.,Color("f09a25"))
	_poly([-14,13,-13,3,-6,-7,4,-15,17,-17,13,-5,7,-2,11,-2,5,7,-4,12],Color("8a421f"))
	_poly([-13,10,-10,0,0,-10,9,-14,17,-15,12,-7,6,-4,11,-5,6,2,1,4,4,5,-4,9],WHITE)
	_line(-15,15,10,-9,Color("f0ad2c"),3.)
	_line(-17,16,-6,6,WHITE,2.6)
	_spark(22,-21,10.*glint,WHITE)
	_spark(-24,16,6.*glint,WHITE)


func _ring(x: float,y: float,s: float,lit: bool) -> void:
	var pulse := 1. if reduced else .5+.5*sin(4.7*_time)
	_at(x,y,s)
	_oval(0,0,34+6*pulse,50+5*pulse,Color("a5ffd63b"))
	_oval(0,0,30,46,Color("105958"))
	_oval(0,0,27,43,Color("fcffc6"))
	_oval(0,0,24,40,SAFE if lit else Color("23bb96"))
	_oval(0,0,18,33,Color("157a78"))
	_oval(0,0,16,30,Color("abf3c8") if lit else Color("1c8b7a"))
	for k in [-1.,1.]:
		_poly([k*24,-17,k*48,-26,k*39,-13,k*23,-6],WARM,true)
		_poly([k*25,-4,k*40,-9,k*31,3,k*25,4],WARM,true)
	if lit:
		_line(-10,1,-3,10,TEAL,4.5)
		_line(-4,10,12,-11,TEAL,4.5)
	else:
		_line(-5,-10,6,0,WHITE,4.1)
		_line(-5,10,6,0,WHITE,4.1)
	_spark(17,-34,9.+4.*pulse,WHITE)


func _mark_x(m: Mark) -> float:
	var d := m.where - _travel
	return _bird.x + _reach + d * _pace * (1.42 if d < 0. else 1.)


func _field() -> void:
	var s := _scale*.0097
	var current := _marks[_next]
	var gap := current.where - _travel
	var guide := not _started or _hint > 0. or _holding or current.blocked == 0
	# A short sequence of dots gives a specific answer to H without moving
	# the bird. The next destination always remains a player's decision.
	if guide and _delivery <= 0.:
		var begin := _bird + Vector2(_scale*.47,0.)
		var end := Vector2(_mark_x(current)-_scale*.31,_lane_y(current.aim))
		var n := clampi(floori(begin.distance_to(end)/14.),4,42)
		_at(0,0)
		for j in n:
			var t := (j + .65) / n
			var x := lerpf(begin.x,end.x,t)
			var y := lerpf(begin.y,end.y,smoothstep(0.,1.,t))
			var r := 3.65 if _started else 3.15
			if not reduced and posmod(j-floori(_time*12.),n)==0:
				r += 2.3
			_dot(x,y,r,Color(NAVY,.60))
			_dot(x,y,r*.72,AQUA if _started else Color("fff4ae"))
	var end_idx := mini(_marks.size(),_next+4)
	for i in range(end_idx-1,maxi(_next-3,0)-1,-1):
		_opacity = 1.
		var m := _marks[i]
		var x := _mark_x(m)
		var age := _time - m.crossed_at
		if m.crossed and age > .75:
			continue
		if x > _view.end.x+_scale or x < _view.position.x-_scale:
			continue
		if m.blocked == 0:
			if not m.crossed and _delivery <= 0.:
				_ring(x,_lane_y(m.aim),s,_aligned(m))
			elif m.crossed and age<.53:
				_opacity = 1. - smoothstep(.16,.53,age)
				_ring(x,_lane_y(m.aim),s*(1.+.74*age),true)
			continue
		if m.crossed:
			_opacity = 1. - smoothstep(.04,.67,age)
		if m.blocked == 2:
			_float_hazard(x,_lane_y(1.),s,m.design)
		else:
			if (m.blocked & 1) != 0:
				_hoist(x,_lane_y(1. if m.blocked == 3 else 0.),s)
			if (m.blocked & 4) != 0:
				_below(x,_lane_y(1. if m.blocked == 6 else 2.),s)
		if not m.crossed:
			for height in 3:
				if (m.blocked & (1 << height)) != 0:
					_danger(x,_lane_y(height),maxf(.68,s),i == _next and gap < .9)
			_feather(x,_lane_y(m.aim),s,4.2*_time+i)
		elif m.caught and age < .345:
			var pick := smoothstep(0.,.345,age)
			var yy := lerpf(_lane_y(m.aim),_bird.y,pick)
			yy -= sin(pick*PI)*_scale*.27
			_feather(_bird.x+(1.-pick)*_reach,yy,s*(1.-pick*.89),4.2*_time+i)
	_opacity = 1.
	if current.delivery and gap < 1.97:
		_arrival(1. - smoothstep(.05,1.96,gap))


func _letter(origin: Vector2,s: float,angle: float) -> void:
	_at(origin.x,origin.y,s,angle)
	if _city == 2:
		# Cinema ticket, punched stub at right.
		_rect(-25,-14,50,29,NAVY)
		_rect(-23,-12,46,25,Color("ffe99b"))
		_rect(-22,-11,44,4,CORAL)
		_rect(-22,8,44,4,CORAL)
		for j in 3:
			_rect(12,-7.+j*5,1.8,3.2,BRICK)
		_spark(-6,0,7.,BRICK)
		_rect(15,-4,5,2,NAVY)
		_rect(15,1,5,2,NAVY)
	else:
		_rect(-25,-15,50,31,NAVY)
		_rect(-23,-13,46,27,WHITE)
		if _city == 1:
			# The six is underlined, just as the two couriers agreed.
			_rect(-22,-12,44,4,Color("3c9784"))
			_rect(-17,-2,14,11,Color("b2693d"))
			_line(-15,0,-14,-5,BRICK,1.8)
			_line(-14,-5,-5,-5,BRICK,1.8)
			_line(-5,-5,-4,0,BRICK,1.8)
			_line(-15,1,-14,8,GOLD,1.6)
			_line(-8,1,-7,8,GOLD,1.6)
			_dot(9,2,6.,NAVY)
			_dot(9,2,3.,WHITE)
			_line(5,1,11,-7,NAVY,3.)
			_line(1.,10.,17.,10.,CORAL,2.)
			return
		for j in 7:
			var dx := -22.+j*6.5
			_poly([dx,-9,dx+1.7,-12,dx+6.,-12,dx+4.3,-9],CORAL if j%2 else TEAL,true)
		_poly([-22,-10,22,-10,0,7],Color("e6b68c"),true)
		_poly([-22,-12,22,-12,0,3],WHITE,true)
		_line(-22,13,-7,1,Color("d39468"),1.6)
		_line(22,13,7,1,Color("d39468"),1.6)
		_dot(0,3,5.,BRICK)
		_dot(0,2,4.,CORAL)
		_dot(-1,1,1.6,GOLD)


func _arrival(approach: float) -> void:
	var size := minf(_view.size.x/480.,_view.size.y/234.)
	var left := _view.position.x
	var x := left + _view.size.x*.775 + (1.-approach)*_view.size.x*.51
	var y := _view.position.y + _view.size.y*(.585 if _city==2 else .708)
	_roof = Vector2(x,y-size*(79. if _city==0 else 88.))
	_at(x,y,size)
	var height := (_view.end.y-y)/size
	if _city == 0:
		# A captain on the wheelhouse deck.
		_rect(-84,-48,161,height+58.,NAVY)
		_rect(-77,-46,149,height+46.,WARM)
		_rect(-71,-39,134,58,Color("2e6573"))
		for dx in [-61.,30.]:
			_rect(dx,-37.,29.,55.,Color("6fbabb"))
			_poly([dx,-34,dx+25,-34,dx,-8],Color("b0e6d4"),true)
		_rect(-93,-58,180,10,BRICK)
		_rect(-89,-57,172,5,CORAL)
		_rect(-16,-71,27,13,NAVY)
		_rect(-7,-79,9,9,GOLD)
		_rect(-71,31,142,14,Color("2d7d85"))
		for xx in [-52.,52.]:
			_dot(xx,42,17,NAVY)
			_dot(xx,42,14,WHITE)
			for j in 4:
				var ang := j*TAU*.25
				_dot(xx+cos(ang)*10,42+sin(ang)*10,4.,CORAL)
			_dot(xx,42,7,NAVY)
	elif _city == 1:
		# Cable terminal with a cast wheel and bright brass handrails.
		_rect(-79,-52,158,56+height,NAVY)
		_rect(-73,-47,146,48+height,Color("a5442a"))
		_rect(-63,-41,126,63,Color("285b54"))
		_rect(-58,-38,116,56,Color("548b73"))
		for xx in [-57.,46.]:
			_rect(xx,-44,9,69,GOLD)
		_poly([-95,-49,-94,-56,-67,-79,66,-79,95,-56,97,-49],Color("29413d"),true)
		for j in 6:
			_line(-62+j*24.,-75,-76+j*29.,-54,Color("71907b"),2.6)
		_rect(-90,-53,181,5,GOLD)
		_dot(0,-68,19.,NAVY)
		_dot(0,-68,15.,GOLD)
		_dot(0,-68,11.,Color("a03c2d"))
		_dot(0,-68,4.,WHITE)
		_rect(-68,31,136,7,GOLD)
		_rect(-68,43,136,3,Color("f5a64f"))
	else:
		# The second-floor projection booth, reel boxes and sprocket holes.
		_rect(-83,-65,166,height+65,NAVY)
		_rect(-79,-61,158,height+61,Color("73395a"))
		_rect(-74,-58,148,83,Color("ffbd78"))
		_rect(-69,-52,138,70,Color("462f4c"))
		_rect(-65,-48,130,63,Color("343353"))
		_rect(-89,30,178,17,DEEP)
		for j in 13:
			_rect(-84+j*13.,34,8,9,Color("ffd694"))
		for xx in [-45.,39.]:
			_rect(xx-19,55,38,54,Color("ffa77e"))
			_rect(xx-15,58,30,50,Color("4e374e"))
			_rect(xx-2,58,4,50,Color("ea7d66"))
		for xx in [40.,57.]:
			_dot(xx,-22,13.,Color("20273e"))
			_dot(xx,-22,11.,Color("9ab6bf"))
			for j in 5:
				var rot := j*TAU/5.+(0. if reduced else _time*1.8)
				_dot(xx+cos(rot)*6.,-22+sin(rot)*6.,2.34,NAVY)
		_rect(29,-12,34,23,Color("5f788e"))
		_rect(26,-7,10,11,Color("f6ba58"))
		_line(-82,-66,82,-66,Color("ff9585"),5.)
		_dot(0,-70,18,Color("ff8269"))
		_dot(0,-70,14,Color("5a335e"))
		_spark(0,-70,11.,GOLD)
	_receiver(x,y,size)
	_at(x,y,size)
	var edge: Color = [Color("327989"),Color("7c432d"),Color("bc4267")][_city]
	_rect(-84,18,168,10,NAVY)
	_rect(-84,17,168,6,edge)
	_rect(-80,17,160,2,WARM)
	if _city == 0:
		# An extra steamed bun for the ship's regular visitor.
		_oval(49,16,20,3.,Color("236277"))
		_oval(49,9,12,8,Color("eac68b"))
		_oval(48,7,11,7,WHITE)
		_line(48,1,45,6,Color("efc48c"),1.5)
	if done:
		_dot(44,-33,24.,TEAL)
		_dot(44,-33,20.,SAFE)
		_line(31,-34,40,-25,DEEP,4.8)
		_line(38,-25,56,-42,DEEP,4.8)


func _receiver(x: float,y: float,s: float) -> void:
	var wave := 0. if reduced or _delivery>0. else .5+.5*sin(_time*5.3)
	var smile := 1. if done else .0
	var face := Color("f8b47c")
	var shade := Color("c47756")
	var hair: Color = [DEEP,Color("543631"),Color("fff2db")][_city]
	var shirt: Color = [Color("e3f3e5"),Color("317667"),Color("4582a2")][_city]
	_at(x,y,s)
	# The reaching hand is also the anchor of the flight arc.
	_line(-15,1,-39,1+wave*2.,NAVY,16.)
	_line(-15,1,-39,1+wave*2.,shirt,11.)
	_line(-37,1,-51,-7-wave*9.,NAVY,12.2)
	_line(-37,1,-51,-7-wave*9.,shirt,8.)
	_dot(-52,-9-wave*9.,7.,face)
	_roost = _form*Vector2(-51,-12.)
	_line(-47,-8-wave*9.,-45,-15-wave*9.,face,3.1)
	_poly([-25,20,-24,0,-17,-6,14,-6,23,2,26,20],NAVY,true)
	_poly([-21,19,-21,2,-15,-3,12,-3,19,2,23,19],shirt,true)
	_rect(-6,-11,12,13,shade)
	_poly([-14,-4,0,1,-6,10], WARM,true)
	_poly([14,-4,0,1,5,10], WARM,true)
	_line(0,3,0,18,NAVY,1.7)
	_rect(7,8,10,5,WARM)
	if _city==0:
		_line(-17,0,0,8,NAVY,3)
		_line(17,0,0,8,NAVY,3)
		_rect(-2,7,5,9,CORAL)
	elif _city==1:
		_line(-14,-2,-14,17,GOLD,4)
		_line(14,-2,14,17,GOLD,4)
	else:
		_line(-14,-2,-14,17,Color("203d57"),4.)
		_rect(-15,8,8,12,Color("72c7c9"))
	var nod := 1.1 if done else 0.
	_at(x,y+s*nod,s)
	_oval(0,-22,21,21,NAVY)
	_oval(0,-23,20,21,hair)
	_dot(-19,-19,5.,face)
	_dot(18,-19,5.,face)
	_oval(-1,-20,17,16.3,face)
	_oval(-1,-32,16,4.8,hair)
	_rect(11,-30,5,9,hair)
	if _city == 2:
		for j in 5:
			_dot(-16.+j*8.,-34.-sin(j*.78)*6.,6.6,hair)
		for xx in [-8.,6.]:
			_dot(xx,-20,7.9,DEEP)
			_dot(xx,-20,6.1,Color("fce3b8"))
			_dot(xx-1.5,-20.,2.3,NAVY)
			_dot(xx+2.,-23.,1.3,WHITE)
		_line(-2,-20,1,-20,NAVY,2)
		_oval(-2,-11,8.,2.7,WHITE)
	else:
		for xx in [-8.,5.]:
			_oval(xx,-20,2.2,3.,NAVY)
			_line(xx-3.,-26.,xx+3.,-27.,hair,1.8)
		if _city == 0:
			_oval(0,-39,25,9,NAVY)
			_oval(0,-40,23,8.,WHITE)
			_rect(-20,-38,40,7,WHITE)
			_oval(-5,-31,23,4,NAVY)
			_dot(-1,-39,5.5,NAVY)
			_dot(-1,-39,3.,GOLD)
			_oval(-6,-11,6.,2.8,DEEP,-.23)
			_oval(3,-11,6.,2.7,DEEP,.23)
		else:
			_oval(0,-36,21,10,Color("f57c31"))
			_oval(0,-37,14,10,GOLD)
			_rect(-25,-33,49,6,Color("ffba41"))
			_rect(-23,-28,46,2,BRICK)
			_dot(0,-39,4.5,WHITE)
			_line(-2,-39,2,-39,TEAL,2.1)
	for xx in [-13.,11.]:
		_oval(xx,-13,3.,1.7,Color("e88660"))
	_line(-5,-8.6,-1,-7.+smile,BRICK,1.5)
	_line(-1,-7.+smile,3,-8.6,BRICK,1.5)


func _pigeon() -> void:
	var s := _scale*.01
	var haste := _dash > 0.
	var t := _time
	var beat := sin(_wingbeat)
	var roll := clampf(_vertical*.044,-.38,.38) + (.045*beat if not reduced else 0.)
	var bob := 0. if reduced else -2.3*beat
	var centre := _bird + Vector2(0,bob*s)
	if _bump>0. and not reduced:
		roll += sin(_bump*20.)*_bump*.52
		centre.x -= s*24.*sin(PI*_bump/.58)
	if haste:
		_at(centre.x,centre.y,s)
		for i in 5:
			var start := -52.-fposmod(i*23.+t*194.,78.)
			var dy := i*13.-28.
			_line(start,dy,-33,dy,Color("fffbd398"),3.8-i*.3)
		_oval(0,0,72,44,Color("61ffcb67"))
		_oval(0,0,61,36,Color("9afbe268"))
	if _collection>0. or _receipt>0.:
		var strength := maxf(_collection/.46,_receipt/.89)
		_at(centre.x,centre.y,s)
		for j in 8:
			var ang := TAU*(float(j)/8.+.12*strength)
			var r := 53.+34.*(1.-strength)
			_spark(r*cos(ang),r*sin(ang)*.73,10.*strength,GOLD if _receipt<=0. else SAFE)
	if _bump>0.:
		_at(centre.x,centre.y,s)
		for j in 3:
			_spark(11.+j*19.,-52.+4.*cos(t*7.+j),9.,Color("ffe68b"))
	var wing_sweep := (.29 if reduced else (.79 if not haste else .55))*beat
	# Far wing. Its pinions sweep backwards later than the shoulder.
	_at(centre.x,centre.y,s,roll+.22+wing_sweep*.68)
	_poly([6,4,-16,-11,-42,-36,-21,-41,-27,-48,-8,-47,2,-54,17,-34,22,-6],NAVY)
	_poly([5,1,-19,-17,-36,-34,-16,-38,-21,-45,-7,-44,1,-50,13,-33,19,-8],Color("8397b3"))
	# Rudder, two trailing ends of the red neckerchief and the mail harness.
	_at(centre.x,centre.y,s,roll)
	_poly([-16,2,-57,-10,-81,-8,-76,2,-83,10,-78,17,-57,14,-21,16],NAVY)
	_poly([-35,3,-75,-5,-71,2,-78,8,-73,13,-47,10],Color("7393a5"))
	_line(-67,-5,-65,13,Color("e2e5cf"),4.)
	var trail := 0. if reduced else sin(_wingbeat*.52)*7.
	_poly([12,-9,-22,-14,-51,-22+trail,-77,-16+trail,-69,-28+trail,-74,-34+trail,
		-48,-34+trail,-19,-23,11,-18],BRICK)
	_poly([8,-14,-24,-18,-48,-25+trail,-72,-23+trail,-68,-28+trail,-69,-32+trail,
		-50,-31+trail,-19,-20],CORAL)
	_poly([15,-12,-12,-14,-35,-12-trail*.4,-62,-17,-59,-9,-64,-4,-34,-4,10,-8],Color("eb5632"))
	# Dark outer ink gives the courier a crisp silhouette even over a pale sun.
	_oval(-1,4,40.2,25.5,NAVY,-.12)
	_oval(19,-7,23.5,31.,NAVY,.26)
	_oval(-1,4,37.5,22.7,Color("acc8cc"),-.12)
	_oval(19,-6,21,28,Color("74a1a9"),.28)
	_oval(6,5,31.,18.9,WHITE,-.07)
	_oval(19,-6,19.,19.,Color("279492"),.28)
	_oval(20,-11,18.,14.,Color("245a74"),.1)
	_oval(26,-18,17.,11.,Color("2d7f88"),.19)
	_poly([16,1,25,-6,26,2,31,-4,33,6,30,10,19,7],Color("45c3a7"))
	_line(-3,-15,13,21,Color("765047"),5.2)
	_line(-3,-14,12,19,Color("dfa255"),2.5)
	# Red feet and twine hold the envelope by its top edge.
	var knot := _form*Vector2(1,28)
	if _delivery <= 0.:
		_line(-6,20,-6,32,BRICK,4.)
		_line(5,19,7,31,BRICK,4.)
		_line(-6,32,7,31,CORAL,3.1)
	else:
		_line(-6,22,-10,28,BRICK,3.1)
		_line(5,21,0,28,BRICK,3.1)
	if _delivery < DROP_TIME:
		var fly := clampf(_delivery/DROP_TIME,0.,1.)
		var angle := _swing + (.09*sin(_time*4.8) if not reduced else 0.) + (.42 if haste else .04)
		if fly > 0.:
			angle = lerpf(_throw_angle,-.36,fly) + sin(fly*PI)*.37
		var start := knot+Vector2(-20.*sin(angle),17.*cos(angle))*s
		var pos := start.lerp(_roost,fly)
		if fly > 0.:
			pos.y -= sin(fly*PI)*minf(_view.size.y*.14,110.)
		_letter(pos,s*(1.-.34*fly),angle)
	elif done:
		_letter(_roost,s*.66,-.32)
	# Near wing has distinct shoulder and hand sections, so the silhouette
	# changes with each beat instead of rotating like a rigid propeller.
	var wing_origin := centre+Vector2(-3,-3).rotated(roll)*s
	_at(wing_origin.x,wing_origin.y,s,roll+.04+wing_sweep)
	var bend := (0. if reduced else cos(_wingbeat)*.18)
	_poly([9,2,-8,16,-32,14,-52,5,-66,-6,-49,-10,-48,-25,-26,-29,-6,-21],Color("26475c"))
	_oval(-14,-6,23.,16.,Color("89aabd"),.31)
	var wrist := _form*Vector2(-23,-7)
	_at(wrist.x,wrist.y,s,roll+.05+wing_sweep+bend)
	for j in 4:
		var dx := -21.+j*2.
		var dy := -16.+j*8.5
		var tilt := .59-j*.165
		_oval(dx,dy,27.-j*1.9,7.6,NAVY,tilt)
		_oval(dx+1.4,dy-.4,25.-j*2.,5.9,Color("526c88") if j<3 else Color("7191a6"),tilt)
		_oval(dx+10.,dy+3.,13.8,4.8,Color("a7c5cc"),tilt)
	_oval(7,-4,21.,15.,Color("c8dbdc"),.34)
	_oval(11,-8,15.,9.,Color("f9f4d8"),.21)
	_oval(-2,-3,3.1,12.,Color("4e6782"),-.34)
	_oval(-10,-5,2.6,11.,Color("486179"),-.39)
	# Iridescent throat, linen flying cap, brass pin and the forward eye.
	var head := centre + Vector2(26,-21).rotated(roll*.8)*s
	_at(head.x,head.y,s,roll*.52)
	_oval(0,0,20.8,19.8,NAVY)
	_oval(1,0,18,17.7,Color("d6e2df"))
	_oval(5,3,14.7,12.7,WHITE)
	_oval(-7,10,9,4.3,Color("429f9d"),.44)
	_poly([14,-1,23,-3,35,3,24,8,14,6],NAVY,true)
	_poly([17,.1,23,-1,31,3,17,4],Color("ffbd3c"),true)
	_poly([17,5,27,4,22,6.5,17,6.4],CORAL,true)
	if sin(_time*2.01+.28)>.994 or _bump>.22 or done:
		_line(-1,-1,4,-5,NAVY,2.9)
		_line(4,-5,10,-1,NAVY,2.9)
	else:
		_dot(5,-2,6.,Color("d38f46"))
		_dot(5,-2,4.75,DEEP)
		_dot(6.4,-4.1,1.75,WHITE)
	_oval(1,6.6,4.,1.9,Color("fa9f77"))
	_oval(-2,-15,21,8.8,NAVY,-.11)
	_oval(-2,-18,19.,8.,Color("ed5836"),-.09)
	_poly([-19,-21,-8,-29,5,-29,15,-22,13,-19],BRICK,true)
	_oval(-4,-22,14.,5.1,Color("ff7540"),-.11)
	_oval(12,-15,13,4.3,NAVY,-.10)
	_dot(-4,-19,6.,GOLD)
	_dot(-4,-19,3.4,TEAL)
	_line(-21,-17,-30,-14,WHITE,2.)
	_line(-20,-13,-26,-10,WHITE,2.)


func _air() -> void:
	if reduced:
		return
	var a := _view.position
	var w := _view.size.x
	var h := _view.size.y
	_at(a.x,a.y)
	if _city == 2:
		for i in 27:
			var f := fmod(.618*i + _time*.67,1.)
			var x := fposmod(w*i*.323-_scroll()*.31 - f*53.,w)
			var y := h*f
			_line(x,y,x-2.9,y+9.+i%4,Color("c2f9ff52"),1.3)
	elif _city == 1:
		for i in 10:
			var f := fmod(.651*i + _time*.098,1.)
			var x := fposmod(w*i*.324-_scroll()*.40 - f*64.,w)
			var y := h*(.14+f*.72)
			_oval(x,y,4.6,2.3,Color("ffd669a6"), _time*2.3+i)
	for j in 6:
		var x := fposmod(w*.61*j-_scroll()*.78-_time*19.,w+96.)-72.
		var y := h*(.083+fmod(j*.367,.69))
		_rect(x,y,34.+j*5.,1.3,Color(WHITE,.27))


## The bonus keeps its paper-cut visual language without relying on the combat HUD atlas.
static func _symbol(ui, kind:String, x:float, y:float, size:float, tint:Color) -> void:
	var c:=Vector2(x,y)
	var w:=maxf(1.5,size*.094)
	var d:=size*.42
	match kind:
		"ticket","mail":
			var a:=Vector2(d,.67*d)
			ui.draw_rect(Rect2(c-a,a*2.),tint,false,w)
			for side in [-1.,1.]:
				ui.draw_line(c+Vector2(d*side,-d*.63),c+Vector2(0,d*.12),tint,w,true)
		"wing","feather":
			var up:=Vector2(.72,-.694)
			var v:=up.orthogonal()
			var pts:=PackedVector2Array([c+.99*d*up,c+d*(.19*up+.56*v),c+d*(-.49*up+.46*v),c-d*up,
				c-d*(.48*up+.47*v),c+d*(.28*up-.45*v),c+.99*d*up])
			ui.draw_polyline(pts,tint,w,true)
			ui.draw_line(c-1.27*d*up,c+.37*d*up,tint,w,true)
			ui.draw_line(c-.28*d*up,c+d*(.18*up+.53*v),tint,w*.85,true)
		"clock":
			ui.stroke(x,y,d,tint,w)
			ui.draw_polyline(PackedVector2Array([c+d*Vector2(0,-.65),c,c+d*Vector2(.54,.27)]),tint,w,true)
		"plane":
			ui.draw_colored_polygon([c+d*Vector2(1.,-.91),c+d*Vector2(-1.03,-.11),c+d*Vector2(-.24,.15),c+d*Vector2(.22,.91)],tint)
		"check":
			ui.draw_polyline(PackedVector2Array([c+Vector2(-d,-.09*d),c+Vector2(-d*.24,d*.66),c+Vector2(d,-.71*d)]),tint,w*1.3,true)


func _progress(ui,r: Rect2) -> void:
	var w := r.size.x
	var x := r.position.x
	var y := r.get_center().y
	var short := w < 705.
	var fs := 18 if short else 21
	var dx := 25. if short else 31.
	_symbol(ui,"ticket" if _city==2 else "mail",x+dx,y,24. if short else 28.,GOLD)
	var start := x + dx + 21.
	var caption: String = CONTENTS[_city]+"  ·  "+DESTINATION[_city]
	ui.txt(caption,start,y,fs,WARM,-1,w*.47-(start-x))
	var mark_x := r.end.x-(82. if short else 105.)
	_symbol(ui,"feather",mark_x,y,23. if short else 29.,GOLD)
	var value := "%d / %d"%[_feathers, ROUTES[_city][stage].size()]
	ui.txt(value,r.end.x-(14. if short else 22.),y,fs,WHITE,1,70.)
	var track_a := x+minf(w*.496,320.)
	var track_b := mark_x-(32. if short else 50.)
	var unit := (track_b-track_a)/3.
	ui.line(track_a,y,track_b,y,Color("47646e"),4.)
	var travel := clampf((_travel-_ends[stage])/(_ends[stage+1]-_ends[stage]),0.,1.)
	var pos := track_a+unit*(stage+travel)
	ui.line(track_a,y,pos,y,AQUA,3.8)
	for j in 4:
		var px := track_a+unit*j
		var passed := j<=stage or done
		if j>0 and _gold_seals & (1 << (j-1)):
			ui.dot(px,y,11.,GOLD)
			_symbol(ui,"feather",px,y,17.,NAVY)
			continue
		ui.dot(px,y,8.,TEAL if passed else Color("425f64"))
		ui.dot(px,y,4.6,AQUA if passed else Color("9aada7"))
	var complete := done and (_gold_seals & (1 << stage)) != 0
	if complete:
		ui.dot(pos,y,15.,TEAL)
	ui.dot(pos,y,11.,GOLD if complete else WARM)
	_symbol(ui,"check" if done else "plane",pos,y,16.,NAVY)


func _sky_input(ui) -> void:
	var x := _view.position.x
	var w := _view.size.x
	var y1 := _lane_y(.5)
	var y2 := _lane_y(1.5)
	var ys := [_view.position.y,y1,y2,_view.end.y]
	var rail_x := x+clampf(.039*w,26.,41.)
	var r := clampf(_view.size.y*.063,15.3,21.)
	var target := _marks[_next]
	var guide := _hint > 0. or _holding
	var side := _on_approach()
	var width := w*(.53 if side else 1.)
	if _delivery <= 0. and side:
		ui.zone(DROP,Rect2(x+width,_view.position.y,w-width,_view.size.y))
	ui.line(rail_x,_lane_y(0.),rail_x,_lane_y(2.),Color(NAVY,.42),4.)
	ui.line(rail_x,_lane_y(0.),rail_x,_lane_y(2.),Color(WARM,.83),1.6)
	for i in 3:
		var band := Rect2(x,ys[i],width,ys[i+1]-ys[i])
		var hot: bool = _delivery <= 0. and ui.zone(LANE_CMD[i],band)
		var active := _lane == i
		var yy := _lane_y(i)
		if hot and not active:
			ui.line(rail_x+r+5.,yy,rail_x+r+32.,yy,Color(WHITE,.87),3.)
		var accent := GOLD if active else (WHITE if hot else Color("ecf4eb"))
		if i==target.aim and guide and not done:
			accent = AQUA
		if active:
			ui.dot(rail_x,yy,r+5.,Color("fff8cb74"))
		ui.dot(rail_x,yy,r+1.,Color(NAVY,.91))
		ui.dot(rail_x,yy,r-1.,accent if active or hot else Color("163845"))
		if guide and target.aim==i and not done:
			ui.stroke(rail_x,yy,r+1.5,SAFE,3.)
		ui.txt(str(i+1),rail_x,yy,roundi(r*1.19),NAVY if active or hot else WHITE,0)
	if _on_approach() and _delivery<=0.:
		var ready := _aligned(target)
		var label := "点此投递" if ready else "收件人"
		var bw := minf(136.,w*.238)
		var centre := minf(_roof.x,_view.end.x-bw*.5-6.)
		var ty := maxf(_view.position.y+20.,_roof.y-31.)
		var ink := TEAL if ready else NAVY
		ui.box(Rect2(centre-bw*.5,ty-17.,bw,34.),ink,17.)
		ui.draw_colored_polygon([Vector2(centre-10.,ty+15.),Vector2(centre+10.,ty+15.),Vector2(centre,ty+25.)],ink)
		ui.txt(label,centre,ty,18,WARM,0,bw-9.)


func _key(ui,id:String,r:Rect2,label:String,key:String,kind:int) -> void:
	var hot: bool = _delivery<=0. and ui.zone(id,r,id==LAUNCH)
	var held := _pulse > 0. and _hotkey==id
	var action := id==LAUNCH
	var progress := action and _started and not _on_approach() and not (_holding and _marks[_next].blocked==0)
	var loaded := not progress or _charge >= .999
	var shade: Color = (CORAL if loaded else Color("546d72")) if action else Color("245064")
	if action and _on_approach():
		shade = TEAL
	if id==BRAKE and _glide:
		shade = TEAL
	if hot or held:
		shade = GOLD
	var fg := NAVY if hot or held else WHITE
	var face := r.grow(-1.5)
	face.size.y -= 3.
	if held:
		face.position.y += 2.
	ui.box(Rect2(face.position+Vector2(0,3),face.size),Color("061e2d"),7.)
	ui.box(face,shade,6.)
	var narrow := r.size.x<142.
	var show_key: bool = (not ui.mobile or ui.pad) and face.size.x >= (174. if action else 149.)
	if show_key and ui.pad:
		key = "A" if action else ("上" if kind==0 else "下" if kind==1 else "左")
	var fs := 21 if not narrow else 19
	var inset := 0.
	if show_key:
		var kw := 52. if action else 30.
		var x := face.end.x-kw*.5-12.
		ui.box(Rect2(x-kw*.5,face.get_center().y-13.,kw,26.),Color(NAVY,.51),5.)
		ui.txt(key,x,face.get_center().y,15,WHITE,0,kw-3.)
		inset = kw+14.
	var center := face.get_center() - Vector2(inset*.5,0.)
	var art := 22. if narrow else 27.
	var max_w := face.size.x-inset-art-18.
	var tw := minf(float(ui.measure(label,fs)),max_w)
	var anchor := center.x-tw*.5-7.
	if kind in [0,1]:
		var dir := -1. if kind==0 else 1.
		ui.line(anchor-16.,center.y-dir*4.,anchor-7.,center.y+dir*5.,fg,3.)
		ui.line(anchor-8.,center.y+dir*5.,anchor+1.,center.y-dir*4.,fg,3.)
	else:
		var icon := "wing" if action else "clock"
		if action and _on_approach():
			icon = "mail"
		_symbol(ui,icon,anchor-art*.43,center.y,art,fg)
	ui.txt(label,center.x+art*.56+3.,center.y,fs,fg,0,max_w)
	if progress:
		var inner := face.size.x-20.
		ui.box(Rect2(face.position.x+10.,face.end.y-6.,inner,3.),Color(NAVY,.53))
		ui.box(Rect2(face.position.x+10.,face.end.y-6.,inner*_charge,3.),AQUA if loaded else GOLD)


func _panel(ui,area:Rect2) -> void:
	var x := area.position.x+7.
	var y := area.position.y+7.
	var w := area.size.x-14.
	var h := area.size.y-13.
	var gap := 6. if w < 680. else 9.
	var u := (w-3.*gap)*.223
	var c := (w-3.*gap)*.23
	_key(ui,CLIMB, Rect2(x,y,u,h),"飞高","W",0)
	x += u+gap
	_key(ui,DIVE,Rect2(x,y,u,h),"飞低","S",1)
	x += u+gap
	_key(ui,BRAKE,Rect2(x,y,c,h),"常速" if _glide else "慢飞","A",2)
	x += c+gap
	var label := "起飞" if not _started else ("冲刺" if _charge>=.999 else "蓄力中")
	if _holding and _marks[_next].blocked == 0:
		label = "对准"
	if _on_approach():
		label = "投递"
	if done or _delivery>0.:
		label = "已送达" if done else "投递中"
	_key(ui,LAUNCH,Rect2(x,y,area.end.x-7.-x,h),label,"空格",3)


func paint(ui,b:Rect2) -> void:
	if _marks.is_empty() or b.size.x<=0. or b.size.y<=0.:
		return
	if _circle.is_empty():
		for i in 24:
			_circle.append(Vector2.from_angle(i*TAU/24.))
			if i%2==0:
				_small_circle.append(_circle[-1])
		_hue12.resize(12)
		_hue24.resize(24)
	var head := clampf(b.size.y*.098,43.,59.)
	var foot := clampf(b.size.y*.165,74.,104.)
	var top := Rect2(b.position,Vector2(b.size.x,head))
	var bottom := Rect2(b.position.x,b.end.y-foot,b.size.x,foot)
	_view = Rect2(b.position.x+3.,top.end.y,b.size.x-6.,bottom.position.y-top.end.y)
	_scale = minf(_view.size.y*.251,_view.size.x*.151)
	_pace = _view.size.x*.213
	_reach = clampf(_scale*1.43,_view.size.x*.084,_view.size.x*.162)
	_bird = Vector2(_view.position.x+_view.size.x*(.24 if b.size.x<690 else .224),_lane_y(_altitude))
	_touch = ui.mobile and not ui.pad
	_pad = ui.pad
	ui.box(b,DEEP,7.)
	_sky(ui)
	_air()
	_field()
	_pigeon()
	_batch(ui)
	_sky_input(ui)
	_progress(ui,top)
	_panel(ui,bottom)
