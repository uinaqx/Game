## godot --headless --path game --script ../tests/gondola_check.gd
extends SceneTree
const G=preload("res://crossing/gondola.gd")
const Track=preload("res://crossing/gondola_rig.gd")
const PRESS:=[
	{"down":"down","up":"up","ok":"ok"},
	{"down":"job_rewind","up":"job_run","ok":"job_lower"},
	{"down":"left","up":"right","ok":"lower"},
	{"down":"1","up":"2","ok":"4"}
]
const CUES:=["alarm","warn","launch","inbound_l","inbound_r","blast","metal","passing_l","cable","motor","brake","pad_deny","detent","tone","winch","perfect","gate_rise"]
var errors:=0
var tests:=0
var heard:={}
var trips:=0
var docks:=0
var min_time:=999.
var max_time:=0.
var visuals:=0


class Instruments extends "res://ui/paper.gd":
	var area:Rect2
	var sample
	var errors:=[]
	var labels:Array[Rect2]=[]
	func _draw()->void:
		labels.clear()
		zones.clear()
		errors.clear()
		sample.paint(self,area)
	func zone(id:String,r:Rect2,primary:bool=false) -> bool:
		if not id.begins_with("job_") or not area.grow(.05).encloses(r):errors.append("invalid control "+id)
		if minf(r.size.x,r.size.y)<63.99:errors.append("small "+id)
		for t in zones:
			if t[1].intersects(r):errors.append("overlap "+id)
		zones.append([id,r])
		return primary
	func txt(text:String,x:float,y:float,px:int=20,col:Color=PAPER,align:int=-1,limit:float=0.,outline:int=0,display:bool=false)->void:
		super.txt(text,x,y,px,col,align,limit,outline,display)
		var actual:=measure(text,px)
		if limit>0. and actual>limit+.2:
			px=maxi(9,floori(px*limit/actual))
			actual=measure(text,px)
		var rect:=Rect2(x-actual*(1.+align)*.5,y-px*.455,actual,px*.91)
		if not area.grow(1.).encloses(rect):errors.append("outside "+text)
		if px<15:errors.append("small label "+text)
		for other in labels:
			if other.intersection(rect).get_area()>.98:errors.append("collision "+text)
		labels.append(rect)


func _initialize()->void:
	_check.call_deferred()


func _expect(pass_:bool,reason:String)->void:
	tests+=1
	if not pass_:
		errors+=1
		if errors<=14:push_error(reason)


func _hear(key:String,volume:float,pitch:float)->void:
	heard[key]=heard.get(key,0)+1
	_expect(key in CUES and volume>0. and volume<=1. and pitch>=.68 and pitch<1.47,"Audio "+key)


func _advance(g:G,t:float,step:=.06)->void:
	while t>0.00001:
		var dt:=minf(step,t)
		g.tick(dt)
		t-=dt


func _trip(side:int,delay:float,kind:int,level:int)->void:
	var g:=G.new()
	g.cue.connect(_hear)
	g.reduced=kind==2
	g.first_contact=side==0
	g.difficulty=level
	g.setup(null,side,kind,kind)
	_expect(g.stage==0 and g.total==1 and g.leg==0 and g.score==0,"Not a single carriage run")
	_expect(g.quality==kind and g.hp==4-level,"Lost settings")
	var previous:=false
	var count:=0
	var strokes:=0
	var stride:float=[.00833333,.0166667,.044,.096][kind]
	var start_step:=0
	var landing:=.0
	while not g.done and not g.failed and g.clock<47.:
		var cmd:=g.pilot()
		if not cmd.is_empty():
			strokes+=1
			if cmd=="ok":
				_expect(g.docking and g.adjusted and g.ready_to_lower() and absf(g.side_delta)<=G.WINDOW,"Premature descent")
				landing=g.cart
			g.input(PRESS[kind][cmd])
		_advance(g,delay,stride)
		var guide:=g.instruction()
		_expect(guide.length()>=3 and guide.length()<=22,"Instruction "+guide)
		_expect(g.stage==0 and g.leg>=start_step and g.leg<=start_step+1 and absf(g.swing)<=.29,"Lost location")
		_expect(g.score==0 or g.done,"Premature reward")
		_expect(g.table.is_finite() and g.cart>=-.01 and g.cart<=g.stop()+G.END,"Outside track")
		_expect(g.exposed==(g.clock>=G.DISCOVERY) and (side==0 or not g.spotted()),"Exposure mismatch")
		if not previous and g.secured:count+=1
		start_step=g.leg
		previous=g.secured
	_expect(count==1 and g.leg==2 and g.done,"Dock skipped")
	_expect(g.score==1 and g.warnings==8+level and g.strikes==g.warnings and g.mistakes==0,"Incomplete precision trip")
	_expect(strokes>=10 and strokes<24,"Unexpected command count")
	_expect(g.clock>26. and g.clock<39.,"Unexpected travel time")
	_expect(absf(g.cart-g.table.x)<=G.WINDOW and g.cart==landing and g.cart!=g.table.x,"Automatic correction")
	var seat_y:=Track.rail(g.cart)-g.PIVOT-g.TETHER-g.BASE-g.lift
	_expect(absf(seat_y-g.table.y)<.001,"Seat height")
	min_time=minf(min_time,g.clock)
	max_time=maxf(max_time,g.clock)
	var final:=g.clock
	var sounds:=heard.duplicate()
	for cmd in ["left","right","ok","4","hint","up"]:
		g.input(cmd)
		g.tick(.17)
	_expect(g.done and g.clock==final and g.pilot()=="" and g.score==1 and sounds==heard,"Duplicate completion")
	trips+=1
	docks+=count
	g.free()


func _defeat()->void:
	for level in 3:
		var g:=G.new()
		g.difficulty=level
		g.cue.connect(_hear)
		g.setup(null,-1,-3)
		var seen:=heard.get("alarm",0) as int
		# No controls, repeated confirmation and old commands are all inert.
		for i in 159:
			g.input(["ok","4","job_lower","brake"][i%4])
			g.tick(.134)
			if g.failed:break
		_expect(g.failed and not g.done and not g.docking and g.hp==0 and g.mistakes==g.max_hp and g.lift==.0,"Failed run reached the landing")
		_expect(g.exposed and seen==heard.get("alarm",0),"Repeated discovery")
		var stopped:=g.clock
		g.input("up")
		g.tick(4.)
		_expect(g.clock==stopped and g.pilot()=="","Death drift")
		g.free()


func _manual_latch()->void:
	for pos in [-1,0,1]:
		var g:=G.new()
		g.cue.connect(_hear)
		g.setup(null,0,2)
		while g.clock<22.:
			g.input(g.pilot(false))
			g.tick(.12)
			if g.failed:break
		var goal:float=pos*g.STEP
		for n in 2:
			if absf(g.order-goal)>.1:g.input("up" if g.order<goal else "down")
		g.tick(5.25)
		var still:=g.cart
		_expect(g.docking and not g.lowering and not g.adjusted and absf(g.cart-g.table.x)>1.5,"Uncommanded alignment")
		for cmd in ["ok","job_lower","hint","brake","4"]:
			_expect(g.pilot(false)=="","Coach bypass")
			g.input(cmd)
			g.tick(2.)
		_expect(g.cart==still and not g.secured and g.drop==.0 and not g.ready_to_lower(),"Skipping the yellow lines")
		for i in 13:
			if absf(g.order-g.table.x)<=G.WINDOW:break
			g.input("up" if g.order<g.table.x else "down")
			g.input("ok")
			_expect(not g.lowering,"Early confirmation latched")
			g.tick(.63)
		_expect(g.ready_to_lower(),"No valid mark on this approach")
		g.input("down")
		g.tick(.74)
		g.input("ok")
		_expect(not g.lowering and absf(g.side_delta)>G.WINDOW and absf(g.side_delta)<.6,"Too wide")
		g.input("up")
		g.tick(.76)
		var manual:=g.cart
		g.input("ok")
		g.tick(3.)
		_expect(g.done and g.cart==manual and absf(g.cart-g.table.x)<=.19,"Manual stop failed")
		g.free()


func _trim_limits()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=20963
	var g:=G.new()
	g.setup(null,1)
	while not g.docking and not g.failed:
		g.input(g.pilot(false))
		g.tick(.126)
	# Accelerate into both hard stops and reverse rapidly near the receiver.
	for i in 154:
		var go:=i<24 or i>=64 and rng.randi_range(0,1)==1
		g.input("up" if go else "down")
		g.tick(rng.randf_range(.04,.23))
		_expect(absf(g.cart-g.table.x)<=G.END+.00001 and is_finite(g.cart),"Overran dock stops")
		_expect(not g.lowering and g.pilot(false)=="","Coach changed the trim")
	g.tick(5.)
	# Compare the sensor reading just inside and just outside both edges.
	var measured:=g.side_delta
	for d in [-.191,-.189,.189,.191]:
		g.side_delta=d
		_expect(g.ready_to_lower()==(absf(d)<=.19),"Wrong yellow-line tolerance")
	g.side_delta=measured
	for j in 80:
		if g.failed or g.done:break
		g.input(g.pilot())
		g.tick(.119)
	_expect(g.done,"Cannot recover from rapid trim reversals")
	g.free()


func _locked_aim()->void:
	# Enemy locks do not track a successful move. Taking one hit leaves the
	# rest of the trip playable, including the narrow end stop.
	var g:=G.new()
	g.first_contact=true
	g.setup(null,1)
	g.tick(g.impact(0)+.1)
	_expect(g.mistakes==1 and not g.failed and not g.spotted(),"First impact")
	g.tick(g.SIGHTS[1]-g.clock+.002)
	var aim:=g.target_position(0)
	g.input("up")
	g.tick(.89)
	_expect(g.target_position(0)==aim and not g.threatened(g.lead-g.line_x),"Homing missile")
	while not g.failed and not g.done and g.clock<42.:
		g.input(g.pilot())
		g.tick(.117)
	_expect(g.done and g.mistakes==1 and g.score==0,"Single hit didn't survive or didn't count")
	g.free()


func _connections(rig:Track)->void:
	# The cage can swing independently of its passenger. Test the actual
	# transformed endpoints after each resize and while the hoist runs.
	var line:=rig.lanyard.transform
	var belt:=rig.rider.transform*Track.BELT
	_expect(line.origin.distance_to(belt)<.0001 and (line*Vector3.UP).distance_to(Track.ANCHOR)<.0001,"Detached fall restraint")
	_expect(rig.forearms.size()==2 and rig.upper_arms.size()==2,"Missing control contact")
	for i in rig.forearms.size():
		var sleeve:=rig.forearms[i].transform
		var upper:=rig.upper_arms[i].transform
		var elbow:=upper*Vector3.UP
		var shoulder:Vector3=rig.rider.transform*Track.SHOULDERS[i]
		_expect(upper.origin.distance_to(shoulder)<.0001 and absf(upper.basis.y.length()-Track.UPPER)<.0001,"Detached or stretched upper arm")
		_expect(sleeve.origin.distance_to(elbow)<.0001 and (sleeve*Vector3.UP).distance_to(Track.GRIPS[i])<.0001,"Detached glove or sleeve")
		_expect(sleeve.basis.y.length()>.23 and sleeve.basis.y.length()<.46 and absf(sleeve.basis.y.length()-Track.LOWER)<.0001,"Unphysical arm reach")

func _compose()->void:
	var vp:=SubViewport.new()
	vp.size=Vector2i(1040,600)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam:=Camera3D.new()
	vp.add_child(cam)
	var g:=G.new()
	vp.add_child(g)
	g.first_contact=true
	g.streaming=true
	g.setup(cam,1,0,3)
	while not g.build_step():pass
	var ui:=Instruments.new()
	ui.sample=g
	ui.area=Rect2(30,85,980,428)
	vp.add_child(ui)
	var times:=[0.,2.22,2.86,3.67,4.6,6.,7.68,11.5,14.7,15.39,17.3,20.7,24.24,24.74,25.23,26.45,27.12,28.,33.]
	var dims:=[Vector2i(600,925),Vector2i(600,1299),Vector2i(635,1169),Vector2i(828,925),Vector2i(1040,600),Vector2i(1120,677),Vector2i(1280,720),Vector2i(1760,780)]
	for t in times:
		while not g.done and not g.failed and g.clock<t:
			g.input(g.pilot())
			_advance(g,.117)
		if is_equal_approx(t,15.39):
			var state:=[g.cart,g.lead,g.clock,g.hp,g.targets.duplicate()]
			for q in [0,1,2,3]:
				g.refresh_detail(q)
				_expect(g.quality==q and state==[g.cart,g.lead,g.clock,g.hp,g.targets],"Quality altered the round")
				_expect(g.fire.missiles[0].visible and g.fire.effects[1].visible,"Lost live rounds on resize")
		for size in dims:
			vp.size=size
			var unchanged:=g.clock
			g.tick(0.)
			_expect(g.clock==unchanged and cam.transform.is_finite(),"Resize altered state")
			for cable in g.works.cables:
				var length:float=cable.basis.y.length()
				_expect(cable.transform.is_finite() and length>1. and length<6.76,"Detached cable")
			_connections(g.works)
			var center:=g.works.cabin.global_position+Vector3.UP*1.31
			var point:=cam.unproject_position(center)
			_expect(point.x>size.x*.15 and point.x<size.x*.84 and point.y>size.y*.23 and point.y<size.y*.72,"Carrier not visible")
			ui.mobile=size.x<1100
			ui.pad=size.x>1600
			ui.tall=size.y>size.x
			ui.area=Rect2(21,101,size.x-42,size.y-260) if ui.tall else Rect2(30,85,size.x-60,size.y-172)
			ui.queue_redraw()
			await process_frame
			await process_frame
			_expect(ui.errors.is_empty(),"HUD "+str(ui.errors))
			var expected:=0
			if not g.done and not g.lowering:
				expected=2
				if (not g.docking and absf(g.order)>=g.STEP) or (g.docking and absf(g.order-g.table.x)>=g.END):expected-=1
				if g.ready_to_lower():expected+=1
			_expect(ui.zones.size()==expected,"Missing or stale touch controls")
			if not g.done and g.docking and not g.lowering:
				var bottom:=cam.unproject_position(Vector3(g.table.x,g.table.y,1.767))
				_expect(bottom.y<ui.area.end.y-(177. if ui.area.size.x<884. else 73.),"Landing marks behind controls %s, %.2f s, y %.1f"%[size,t,bottom.y])
			for z in ui.zones:
				_expect(z[0]==ui.hit(z[1].get_center()),"Touch target blocked")
			visuals+=1
	_expect(g.done and g.works.floor_pad.visible and g.works.cabin.visible,"Completion should hold")
	var arrival:=Vector3(g.cart,g.table.y,-1.487)
	_expect(g.room.bridge.visible and (g.room.bridge.transform*Vector3.BACK).distance_to(arrival)<.003,"Gangway did not connect to the occupied cradle")
	_expect(g.room.clearance.visible and not g.room.locked.visible,"Gate did not unlock")
	vp.free()


func _check()->void:
	for side in 2:
		for delay in [.0833,.117,.15,.188,.216]:
			for k in 4:
				for level in 3:_trip(side,delay,k,level)
	_defeat()
	_manual_latch()
	_locked_aim()
	_trim_limits()
	await _compose()
	for key in CUES:_expect(heard.has(key),"Unheard "+key)
	print("Gondola %d trips, %d transfers, %.2f-%.2f s, %d projected views, %d checks, %d failures"%[trips,docks,min_time,max_time,visuals,tests,errors])
	quit(1 if errors>0 else 0)
