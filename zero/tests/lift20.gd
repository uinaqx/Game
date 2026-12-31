## godot --headless --path game --script ../tests/lift20.gd
## Campaign hand-off, weapon continuity, mechanical sights and actual rounds.
extends SceneTree
const Lift=preload("res://crossing/gondola.gd")
const Track=preload("res://crossing/gondola_rig.gd")
const Ambush=preload("res://crossing/gondola_ambush.gd")
const Loadout=preload("res://combat/loadout.gd")
const Driver=preload("campaign_keys.gd")
const Store=preload("res://story/storage.gd")
const DT:=1./30.
var checks:=0
var errors:=0
var locks:=0
var shots:=0

func _initialize()->void:
	_run.call_deferred()

func _expect(ok:bool,why:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<16:push_error(why)

func _grips(w:Track)->void:
	for i in 2:
		var glove:=w.rider.point("hand_l" if i==0 else "hand_r")
		var control:Vector3=w.cabin.global_transform*w.control(i)
		_expect(glove.distance_to(control)<.0001,"Lost control "+str(i))
	var belt:=w.rider.global_transform*Track.BELT
	_expect(w.lanyard.visible and w.lanyard.global_position.distance_to(belt)<.0001,"Detached safety harness")

func _boarding(g:Lift)->void:
	var w:=g.works
	_expect(g.fire.effects[0].visible and g.fire.effects[0].mesh==g.fire.effects[1].mesh,"Unwarmed or duplicated VFX")
	_expect(not g.fire.missiles[0].visible and not g.fire.effects[1].visible,"Early salvo")
	_expect(w._lamps.visible and not w.shared_light and w.rider.visible,"Practice needs its own lighting and actor")
	_expect(w.rider.global_position.distance_to(Vector3(-.18,.525,.12))<.0001,"Unexpected cabin floor")
	_expect((-w.rider.global_basis.z).dot(Vector3.RIGHT)>.999,"Operator looking away from controls")
	var sky:=g.camera.environment
	for hand:String in Loadout.PRIMARY+Loadout.FIXED:
		w.boarding(.0,hand)
		_expect(w.shared_light and not w._lamps.visible and g.camera.environment==sky,"Overwrote approach lighting")
		_expect(not w.rider.visible and not w._doors[0].visible and not w._doors[1].visible,"Blocked entrance")
		_expect(not w.lanyard.visible and not w._strap.visible,"Floating harness")
		for i in range(1,21):
			w.boarding(i*.05,hand)
			var r:=w.rider
			_expect(r.visible and r.role=="hero" and r.face.visible and r.loadout==hand and r._gun.visible,"Wrong actor or equipment: "+hand)
			_expect(w.jacket.visible==(hand=="pistol"),"Missing or stale suppressor")
			var tip:Vector3=r.bones.blade.origin if hand=="knife" else r.bones.muzzle.origin
			if hand=="pistol":tip=r.bones.weapon*Track.Jacket.TIP
			var muzzle:Vector3=r.transform*r._gun.transform*tip
			_expect(muzzle.is_finite() and muzzle.y>Track.BOOTS.y,"Weapon through deck: "+hand)
			_expect(w._strap.transform.is_finite() and w.lanyard.transform.is_finite(),"Invalid harness transform")
		_expect(w._doors[0].visible and w._doors[1].visible and absf(w._doors[0].position.x+.368)<.0001,"Safety gate did not close")
		_grips(w)
	w.boarding(.41,"sniper")
	g.refresh_detail(3)
	_expect(g.works.into_cage==.41 and not g.works._lamps.visible and g.works.rider.loadout=="sniper","Reset while boarding")
	g.works.boarding(1.,"sniper")
	_grips(g.works)

func _shots(g:Lift,locked:Dictionary,fired:Dictionary)->void:
	if g.volley<0:return
	var fire:=g.fire
	var t:float=g.clock-Lift.SIGHTS[g.volley]-g.delay(g.volley)
	if t<-.12 or t>=g.flight(g.volley):return
	for j in g.targets.size():
		var index:=fire.stations[g.volley]+j
		var tube:=fire.tubes[index]
		var pivot:=fire.pivots[index]
		if j==1:
			var dist:=pivot.global_position.distance_to(fire.pivots[index-1].global_position)
			_expect(dist>1.763,"Colliding launcher heads")
		var at:=g.target_position(j)
		_expect(tube.get_parent()==pivot and pivot.visible and fire.effects[j].visible,"Hidden or disconnected launcher")
		var fx:ShaderMaterial=fire.effects[j].material_override
		var muzzle:Vector3=fx.get_shader_parameter("muzzle")
		_expect(at.distance_to(fx.get_shader_parameter("mark"))<.0001,"Warning and target disagree")
		if t<.0:
			if not locked.has(index):
				locks+=1
				locked[index]=[muzzle,at]
			var tip:=tube.global_transform*(Vector3.BACK*Ambush.MUZZLE)
			_expect(tip.distance_to(muzzle)<.0001 and tube.global_basis.z.dot(tip.direction_to(at))>.99999,"Muzzle misaligned with target")
			_expect(not fire.missiles[j].visible,"Round visible before launch")
		else:
			if not fired.has(index):
				shots+=1
				fired[index]=true
			_expect(locked.has(index) and locked[index]==[muzzle,at],"Homing rocket")
			var u:=t/g.flight(g.volley)
			var expected:=muzzle.lerp(at,u*(.48+.52*u))
			var rocket:=fire.missiles[j]
			_expect(rocket.visible and rocket.global_position.distance_to(expected)<.0001,"Round left physical trajectory")
			_expect(rocket.global_basis.z.dot(muzzle.direction_to(at))>.99999,"Round facing backwards")

func _trip(level:int,side:int)->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	var g:=Lift.new()
	root.add_child(g)
	g.difficulty=level
	g.reduced=side==1
	g.streaming=true
	g.setup(cam,side,0,level)
	while not g.build_step():pass
	if level==0 and side==0:_boarding(g)
	else:g.works.boarding(1.,"sniper")
	_expect(g.fire.stations.size()==Lift.SIGHTS.size() and g.fire.tubes.size()==8+level,"Wrong launcher count")
	var locked:={}
	var fired:={}
	var take_hit:=side==0 and level==1
	var rebuilt:=false
	for frame in 1200:
		if g.done or g.failed:break
		if frame%4==0 and (not take_hit or g.volley>0):g.input(g.pilot())
		g.tick(1./30.)
		_shots(g,locked,fired)
		if frame==8:_expect(not g.fire.effects[0].visible,"Opening effect kept drawing")
		if g.clock-g.hit_at<.09:
			var fx:ShaderMaterial=g.fire.effects[0].material_override
			var contact:Vector3=fx.get_shader_parameter("mark")
			_expect(contact==g.burst and absf(contact.z+1.05)<.0001,"Blast inside cabin")
		_grips(g.works)
		if absf(g._travel)>5.:
			var tilt:=g.works.control(1).x-Track.GRIPS[1].x
			_expect(is_zero_approx(tilt) if g.reduced else g._travel*tilt>.0,"Throttle response")
		if not rebuilt and g.volley==6 and g.in_flight and g.launched:
			rebuilt=true
			var p:=g.fire.missiles[1].global_position
			g.refresh_detail((g.quality+1)%4)
			_expect(g.works.shared_light and not g.works._lamps.visible and g.works.rider.loadout=="sniper","Weapon or lighting reset")
			_expect(g.fire.missiles[1].global_position.distance_to(p)<.0001,"Lost salvo during quality switch")
			_grips(g.works)
	_expect(g.done and g.mistakes==int(take_hit) and rebuilt,"Inconsistent arrival")
	_expect(locked.size()==8+level and fired.size()==locked.size(),"Missed lock or launch")
	g.free()
	cam.free()

## Drive the real action dispatcher. A preload and a cold resume must both
## begin on the bridge, with no second transfer at its far end.
func _connect_story()->void:
	var g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	g.shelf.prefs.reduced=false
	g.apply()
	var driver:=Driver.new(g)
	g.controls.pad=false
	g.controls.touch=false
	g.run=Store.start(1106)
	g.run.choice=1
	g.run.armed=true
	g.run.weapon="sniper"
	g.run.loadout=Loadout.fresh("sniper","smg","sniper")
	g._load_override=false
	g._transition(g.lookup.gondola)
	_expect(g.mode=="passage" and g.passage.shared and g._boarder,"Missing cold boarding path")
	var cold=g._boarder.car
	for i in 5:g.advance(DT)
	_expect(cold.clock==.0 and not cold.works.rider.visible,"Early ambush")
	g._load_override=true
	g._transition(g.lookup.gondola)
	var before=null
	for j in 2000:
		if not g.transfer.active:break
		if g.transfer.forecast_room and g.transfer.forecast_room.room.ready:before=g.transfer.forecast_room.room.body
		g.advance(DT)
		if j%3==0:await process_frame
	_expect(not g.transfer.active and g._boarder and is_instance_valid(before) and g._boarder.car==before,"Lost preload")
	_expect(not is_instance_valid(cold),"Abandoned lift still present")
	var path=g.passage
	var camera=g.cam
	var initial=g.cam.environment
	g.action("pause")
	g.shelf.prefs.quality=2
	g.apply()
	g.action("resume")
	_expect(g.passage==path and g.cam.environment==initial and before.works.into_cage==.0,"Pause before boarding")
	_expect(before.works._doors[0].visible and not before.works.rider.visible,"Gate open before boarding")
	driver.steer(Vector2.UP,true)
	for i in 114:g.advance(DT)
	_expect(g.prompt()=="登上吊台" and path.pos.z>=-19.651 and path.pos.z< -19.48,"Walked through gate without F")
	driver.tap(KEY_F)
	driver.steer(Vector2.ZERO,false)
	for i in 126:
		if g.mode!="passage":break
		if i==26:
			var frozen:Transform3D=camera.global_transform
			var amount:float=before.works.into_cage
			g.action("pause")
			g.shelf.prefs.quality=0
			g.apply()
			g.advance(.15)
			_expect(camera.global_transform.is_equal_approx(frozen) and before.works.into_cage==amount,"Pause mid-action")
			g.action("resume")
		driver.tap(KEY_F)
		g.advance(DT)
		_expect(not g.transfer.active and camera==g.cam and camera.environment==initial,"Second transfer or environment change")
		_expect(camera.global_transform.is_finite() and path.actor.visible!=before.works.rider.visible,"Missing or duplicate operator")
		_expect(before.clock==.0,"Premature ambush")
	_expect(g.mode=="work" and g.job_id=="gondola" and g.job==before,"Lost shared lift")
	if g.mode=="work":
		var cabin=before.works.cabin
		_expect(before.works.shared_light and not before.works._lamps.visible,"Duplicate lighting")
		_expect(before.works.rider.loadout=="sniper" and before.clock==.0,"Lost weapon or automatic start")
		for j in 180:
			g.advance(.1)
			if g.mode=="failed":break
		_expect(g.mode=="failed" and before.hp==0 and g.run.hot_from==8,"Loss did not carry alarm")
		g.action("retry")
		_expect(g.mode=="work" and g.job==before and before.works.cabin==cabin and before.clock==.0 and before.hp==before.max_hp,"Rebuilt car on retry")
		_expect(before.works.rider.loadout=="sniper" and not g.transfer.active and not before.first_contact,"Retry lost weapon or alert")
		for i in 36:g.advance(.1)
		g.action("retry")
		_expect(before.volley==-1 and before.strikes==0 and not before.fire.missiles[0].visible,"Stale projectile")
		for step in 400:
			if before.done or before.failed:break
			var command:String=before.pilot()
			if command!="":driver.tap(Driver.DOCK[command])
			g.advance(.1)
			_expect(cabin==before.works.cabin and camera.environment==initial,"Rebuilt car after boarding")
		_expect(before.done and g.prompt()=="离开吊台","No manual exit")
		driver.tap(KEY_F)
		for j in 2000:
			if not g.transfer.active:break
			g.advance(DT)
			if j%3==0:await process_frame
		_expect(g.mode=="fight" and g.fight.approach_deck.link==14 and g.fight.sim.approaching and not is_instance_valid(before) and not is_instance_valid(path),"Failed exit or leaked pump gallery")
	# A checkpoint made on the car enters directly and still needs the selected weapon.
	g._load_override=false
	g.enter(g.lookup.gondola)
	_expect(g.mode=="work" and not g._boarder and g.job.works.rider.loadout=="sniper","Checkpoint reset the weapon")
	g.shelf.prefs.quality=1
	g.apply()
	_expect(g.job.works.rider.loadout=="sniper" and g.job.works._lamps.visible,"Lost equipment or light on resume")
	g.purge()
	g.free()
	for j in 3:await process_frame


func _run()->void:
	await _connect_story()
	for level in 3:
		for side in 2:_trip(level,side)
	print("Lift: %d locks, %d launches, %d checks, %d failures"%[locks,shots,checks,errors])
	quit(int(errors>0))
