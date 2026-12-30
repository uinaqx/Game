## Run from zero/ with godot --headless --path game --script ../tests/locks_check.gd
extends SceneTree
const Echo=preload("res://jobs/bells.gd")
const Optical=preload("res://jobs/mirrors.gd")
const Flight=preload("res://jobs/pigeon.gd")
const VIEWS:=[Vector2(500,350),Vector2(668,428),Vector2(540,580),Vector2(546,642),Vector2(555,955),Vector2(660,1240),
	Vector2(778,660),Vector2(805,578),Vector2(908,622),Vector2(974,389),Vector2(1170,510),
	Vector2(1560,470),Vector2(2010,810),Vector2(690,575)]
const DIR_KEYS:=["left","right","up","down"]

var checks:=0
var failures:=0
var optical_states:=0
var guided_turns:=0
var runs:=0
var signals_seen:=0
var echoes:=0
var pitches:Array[float]=[]
var birds:=0

func _initialize()->void:
	for side in 2:
		_optics(side)
		_echo(side)
		for reduced in [true,false]:
			for dt in [.01667,.05,.11,.181]:
				_trial(side,reduced,dt)
	for city in 3:
		for side in 2:
			for start_stage in 3:
				_pigeon(city,side,start_stage)
	print("Panels: %d optical states, %d guided turns, %d call and response groups, %d complete panel pairs, %d standalone flights, %d cues, %d checks, %d failures"%[optical_states,guided_turns,echoes,runs,birds,signals_seen,checks,failures])
	quit(1 if failures else 0)

func _check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	if failures<10:push_error("FAILED "+label)
	failures+=1

func _cue(name:String,volume:float,pitch:float)->void:
	signals_seen+=1
	_check(volume>=0. and volume<=1. and pitch>=.70 and pitch<=1.40,"cue outside mix")
	_check(name in ["tone","glass","pad_press","pad_deny","detent","ui","chime","bell","wing","mail","perfect","wind","warn"],"unknown cue")
	if name=="tone":pitches.append(pitch)

func _advance(game,span:float,step:float=.016)->void:
	while span>.00001:
		var delta:=minf(step,span)
		game.tick(delta)
		span-=delta

func _geometry(g)->void:
	for wh:Vector2 in VIEWS:
		var bounds:=Rect2(Vector2(28.,110.),wh)
		g._layout(bounds)
		_check(bounds.encloses(g._body),"board escaped area")
		var zones:Array[Rect2]=[]
		for i in g._mirrors.size():
			var box:Rect2=g._zone(i)
			_check(bounds.encloses(box),"contact escaped layout")
			_check(minf(box.size.x,box.size.y)>=56.,"contact too small")
			for other in zones:
				_check(not other.intersects(box),"overlapping contacts")
			zones.append(box)
			var face:=Vector2.from_angle(g._angle(i)).orthogonal()
			for d in 4:
				var u:=Vector2(Optical.DIR[(d+int(g._upright))%4])
				var actual:=Vector2i(u.bounce(face).round())
				var expected:Vector2i=Optical.DIR[(Optical._bounce(d,g._mask&(1<<i))+int(g._upright))%4]
				_check(actual==expected,"lens normal and light path disagree")
		# Reach every mirror using only four direction buttons, including
		# when a narrow viewport turns the optics by 90 degrees.
		for start in g._mirrors.size():
			var reachable:={start:true}
			for pass_no in g._mirrors.size():
				for idx in reachable.keys():
					for cmd in DIR_KEYS:
						g._cursor=idx
						g.input(cmd)
						reachable[g._cursor]=true
			_check(reachable.size()==g._mirrors.size(),"keyboard cannot reach lens")

# Independent cell-by-cell oracle with physical normal reflection.
func _oracle(g,mask:int)->int:
	var result:=0
	for lamp in g._lamps:
		var point:=Vector2i(lamp.x,lamp.y)
		var d:Vector2i=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][lamp.z]
		for iteration in 56:
			point+=d
			if point.x<0 or point.x>=7 or point.y<0 or point.y>=4:break
			if point in g._sinks:
				result|=int(lamp.w)<<(2*g._sinks.find(point))
				break
			var index:int=g._mirrors.find(point)
			if index>=0:
				var n:=Vector2(1.,-1. if mask&(1<<index) else 1.).normalized()
				d=Vector2i(Vector2(d).bounce(n).round())
			elif point in g._nodes:break
	return result

func _optics(side:int)->void:
	var unit:=Optical.new()
	unit.setup(2,side,999)
	_check(unit.total==1 and unit.stage==0 and unit._received!=unit._goal and not unit.done,"one unsolved optical puzzle")
	_geometry(unit)
	var winner:=-1
	var count:=1<<unit._mirrors.size()
	for mask in count:
		var result:=_oracle(unit,mask)
		_check(result==unit._trace(mask),"unexpected beam path")
		_check(unit._mirrors.size()==6,"single board")
		if result==unit._goal:
			_check(winner<0,"multiple solutions")
			winner=mask
		optical_states+=1
	_check(winner>=0,"no optical solution")
	for mask in count:
		unit.setup(0,side,-2)
		unit.reduced=true
		unit._mask=mask
		unit._refresh()
		if mask==winner:
			_check(unit.pilot().is_empty(),"solved panel prompts a change")
			continue
		var length:=0
		while not unit.done and length<=6:
			var action:=unit.pilot()
			_check(not action.is_empty(),"pilot missed correction")
			var before:=unit._mask
			var errors:=unit.mistakes
			unit.input("hint")
			var i:=unit._hint
			_check(i==action.to_int()-1 and i>=0 and i<6,"hint index")
			if i<0:break
			_check(before==unit._mask and not unit.done,"hint changes state")
			_check(bool((before^winner)&(1<<i)),"hint turned good lens")
			_check(unit._powered[i]!=0,"hint refers to dark lens")
			var ray:=unit._hint_ray
			var q:Vector2i=unit._links[Vector3i(ray.x,ray.y,ray.z)]
			_check(q in unit._sinks or q in unit._mirrors,"hint points off board")
			_check(unit.instruction().length()<25,"optical hint length")
			unit.input("ok")
			_check(unit._mask==(before^(1<<i)),"focus did not follow hint")
			_check(unit.mistakes==errors,"hint incurred mistake")
			_advance(unit,.57)
			length+=1
			guided_turns+=1
		_check(unit.done and unit._mask==winner and length<=6,"optical route unreachable")
	unit.setup(2,side)
	unit.reduced=false
	var at:=unit._mask
	for cmd in ["k","job_mirror_7","mirror_0","0","7","10","x","job_mirror_"]:
		unit.input(cmd)
	_check(unit._mask==at,"malformed mirror control")
	# A fast second turn must start from the present physical angle.
	for j in 8:
		var a:=unit._angle(1)
		unit.input("mirror_2")
		_check(absf(a-unit._angle(1))<.00001,"rotation jumped")
		_advance(unit,.033)
	_advance(unit,.80)
	_check(unit._mask==at and unit._spin[1]==0.,"spin did not settle")

func _echo(side:int)->void:
	for wh:Vector2 in VIEWS:
		var unit:=Echo.new()
		unit.cue.connect(_cue)
		unit.setup(1,side,99)
		_check(unit.total==1 and unit.stage==0 and not unit.done and unit.mistakes==0,"one unsolved signal")
		var room:=Rect2(Vector2(35.,97.),wh)
		unit._plan=unit._layout(room)
		var boxes:Array[Rect2]=[unit._plan.replay]
		for key in unit._plan.keys:
			_check(room.encloses(key),"echo key escaped area")
			_check(minf(key.size.x,key.size.y)>=66.,"echo key too small")
			for box in boxes:_check(not box.intersects(key),"echo hit boxes overlap")
			boxes.append(key)
		unit.input("1")
		_check(unit._progress==0 and unit.mistakes==0,"early tap")
		pitches.clear()
		_advance(unit,4.6)
		_check(unit._mode==Echo.Mode.ANSWER and pitches.size()==5,"echo signal pattern")
		for i in 5:
			_check(is_equal_approx(pitches[i],Echo.PITCH[unit._notes[i]]),"heard pitch and visual pulse differ")
		_check(unit.pilot()!="","echo did not yield to player")
		unit.input(unit.pilot())
		unit.input("up")
		if not unit._replay_focus:unit.input("up")
		_check(unit._replay_focus,"controller cannot replay")
		unit.input("ok")
		_check(unit._mode==Echo.Mode.LISTEN,"replay did not enter listen")
		_advance(unit,4.)
		_check(unit._progress==1 and unit._mode==Echo.Mode.ANSWER,"replay erased prefix")
		unit.input("job_bell_play")
		_advance(unit,.6)
		unit.input("bell_play")
		_check(unit._mode==Echo.Mode.ANSWER and unit._progress==1,"stop replay")
		for cmd in ["0","job_bell_5","bell_test","job_bell_0","!"]:
			unit.input(cmd)
		_check(unit.mistakes==0 and unit._progress==1,"malformed echo input")
		var bad:=str((unit._notes[1]+1)%4+1)
		unit.input(bad)
		unit.input(bad)
		_check(unit.mistakes==1 and unit._progress==1,"glitch double-pressed or prefix lost")
		_advance(unit,.50)
		unit.input(bad)
		_check(unit.mistakes==2 and unit._assist and not unit.done,"no assist")
		unit.input("hint")
		_check(unit._progress==1 and unit._assist,"hint modified prefix")
		for j in 4:unit.input("ok")
		_check(unit.done and unit._progress==5 and unit.score==0,"echo assist finish")
		var n:=signals_seen
		unit.input("hint")
		unit.input("bell_play")
		_advance(unit,.8)
		_check(unit.done and signals_seen==n and unit._release==1.,"completed lock reopened")
		# A deliberate early first tap in the last 320 ms can start the reply.
		unit.setup(0,side)
		_advance(unit,3.60)
		unit.input(str(unit._notes[0]+1))
		_check(unit._progress==1,"late handover dropped input")
		echoes+=1

func _trial(side:int,quiet:bool,dt:float)->void:
	for game in [Echo.new(),Optical.new()]:
		game.reduced=quiet
		game.cue.connect(_cue)
		game.setup(1,side)
		var steps:=0
		var elapsed:=0.
		var cadence:=0.
		while not game.done and elapsed<12.:
			if cadence<=0.:
				var cmd:String=game.pilot()
				if not cmd.is_empty():
					if steps%3==1 or steps%3==2:
						var prefix:="job_" if steps%3==1 else ""
						cmd=prefix+("bell_" if game is Echo else "mirror_")+cmd
					game.input(cmd)
					steps+=1
				cadence+=.12
			game.tick(dt)
			elapsed+=dt
			cadence-=dt
			_check(game.stage==0 and game.total==1,"a second round spawned")
			_check(game.instruction().length()<=24,"instruction too long")
		_check(game.done and game.score==1 and game.mistakes==0,"unreachable panel")
		_check(steps>=4 and steps<=5,"too many required moves")
		var old:=signals_seen
		for cmd in ["ok","4","hint","up"]:game.input(cmd)
		game.tick(1.)
		_check(game.done and signals_seen==old and game.pilot().is_empty(),"after complete input")
	runs+=1

func _pigeon(city:int,side:int,start_stage:int)->void:
	var bird:=Flight.new()
	bird.cue.connect(_cue)
	bird.reduced=side==1
	bird.setup(city,side,start_stage)
	var elapsed:=0.
	while not bird.done and elapsed<90.:
		var cmd:=bird.pilot()
		if side==1:cmd={"ok":"wing","1":"fly_high","2":"fly_mid","3":"fly_low"}.get(cmd,cmd)
		if not cmd.is_empty():bird.input(cmd)
		bird.tick(.117)
		_check(not bird.instruction().is_empty() and bird.instruction().length()<=24,"pigeon instruction")
		elapsed+=.117
	_check(bird.done and bird.score==3-start_stage and bird.mistakes==0,"standalone pigeon failed")
	birds+=1
