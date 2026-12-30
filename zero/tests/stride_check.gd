## Compare the solved rig with the measured CMU curve, then traverse the
## real course. All footprint distances are measured on the rendered bones.
## Run from zero with godot --headless --path game --script ../tests/stride_check.gd
extends SceneTree

const Rig=preload("res://cast/operator.gd")
const Gait=preload("res://cast/op_gait.gd")
const Run=preload("res://cast/op_run.gd")
const Roofs=preload("res://crossing/roofs.gd")
const Route=preload("res://crossing/roofs_path.gd")
const FOOT:=[Vector3(0,-.084,-.190),Vector3(0,-.084,.088)]
const EDGES:=[["shoulder","elbow"],["elbow","wrist"],["thigh","knee"],["knee","foot"]]
const NAMES:=["_l","_r"]
var actor:=Rig.new()
var checks:=0
var failures:=0
var floor_y:=.0
var samples:=0
var previous:=[Vector3.INF,Vector3.INF,Vector3.INF,Vector3.INF]
var slip:=.0
var slide_frames:=0
var toe_frames:=0
var heel_frames:=0
var notes:=""

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,message:String)->void:
	checks+=1
	if ok:return
	failures+=1
	if failures<=12:printerr("FAIL ",message)

func clear_marks()->void:
	previous.fill(Vector3.INF)

func measure(ground:Vector3=Vector3.ZERO)->float:
	samples+=1
	var near:=INF
	for i in 2:
		var sole:Transform3D=actor.global_transform*actor.bones["foot"+NAMES[i]]
		for end in 2:
			var k:=i*2+end
			var marker:Vector3=sole*FOOT[end]
			var height:=marker.y-actor.global_position.y
			near=minf(near,height)
			floor_y=minf(floor_y,height)
			check(height>=-.00011,"boot clearance "+actor._action)
			if absf(height)>.00004:
				previous[k]=Vector3.INF
				continue
			if previous[k].is_finite():
				var error:float=previous[k].distance_to(marker-ground)
				if error>slip:
					slip=error
					notes="%s %s phase %.4f toe/heel index %d"%[actor._action,actor._m.travel,actor._m.travel_time,k]
				if error>.00035:slide_frames+=1
				if end==0:toe_frames+=1
				else:heel_frames+=1
			previous[k]=marker-ground
	return near

func _axis(v:Vector3)->float:
	return atan2(-v.z,-v.y)

func fidelity()->void:
	var n:=Run.SAMPLES.size()
	check(n==88 and absf(Gait.cadence(Vector2.UP*Run.SPEED)-120./88.)<.002,"native frame rate")
	var squared:=Vector4.ZERO
	var spatial:=Vector4.ZERO
	var low:=1.
	var high:=.0
	var max_bank:=.0
	var extended:=.0
	var flight:=0
	actor.setup("hero",2)
	actor.weapon("none")
	for j in n:
		var phase:=fposmod(.5+j/float(n),1.)
		actor.locomotion(Vector2.UP*Run.SPEED,phase)
		actor.pose("run",phase)
		var hip:Transform3D=actor.bones.hip
		low=minf(low,hip.origin.y)
		high=maxf(high,hip.origin.y)
		max_bank=maxf(max_bank,absf(hip.basis.x.y))
		check(actor.point("neck").z<hip.origin.z-.094,"forward lean")
		var airborne:=true
		for i in 2:
			var source:Array=Run.SAMPLES[(j+44*(1-i))%n]
			var id:String=NAMES[i]
			for k in 4:
				var segment:=actor.point(EDGES[k][1]+id)-actor.point(EDGES[k][0]+id)
				var reference:Vector3=source[4+k]
				if i==0:reference.x=-reference.x
				var error:=rad_to_deg(_axis(segment)-_axis(reference))
				squared[k]+=error*error
				var angle:=rad_to_deg(segment.angle_to(reference))
				spatial[k]+=angle*angle
			var foot:Transform3D=actor.bones["foot"+id]
			extended=maxf(extended,foot.origin.y)
			if minf((foot*FOOT[0]).y,(foot*FOOT[1]).y)<.001:airborne=false
		if airborne:flight+=1
	for k in 4:
		squared[k]=sqrt(squared[k]/(2.*n))
		spatial[k]=sqrt(spatial[k]/(2.*n))
		check(squared[k]<(1.36 if k>=2 else .025),"sagittal angle "+EDGES[k][0])
		check(spatial[k]<4.,"3D angle "+EDGES[k][0])
	check(extended>.453 and flight>=28 and flight<=41,"ankle recovery and flight window")
	check(high-low>.046 and high-low<.079 and max_bank<.09,"vertical excursion and pelvis bank")
	print("CMU 09_01 RMS degrees, humerus, radius, thigh, shin. Sagittal ",squared," 3D ",spatial)
	print("Vertical excursion %.1f mm, peak ankle %.1f mm, flight %d/%d"%[(high-low)*1000.,extended*1000.,flight,n])

func traverse(velocity:Vector2,action:String,turn:float=.0)->void:
	var hz:=Gait.cadence(velocity)
	var dt:=1./(hz*96.)
	actor.transform=Transform3D.IDENTITY
	var pos:=Vector3.ZERO
	clear_marks()
	var left_contacts:=0
	var right_contacts:=0
	for frame in 97:
		var phase:=fposmod(frame/96.,1.)
		var yaw:=frame*dt*turn
		actor.rotation.y=yaw
		actor.position=pos
		actor.locomotion(velocity,phase)
		if frame>0:actor.blend_step(dt)
		actor.pose(action,phase,1.,.084)
		measure()
		if actor._m.gait.planted[0]:left_contacts+=1
		if actor._m.gait.planted[1]:right_contacts+=1
		var left:=actor.point("foot_l")
		var right:=actor.point("foot_r")
		check(left.distance_to(right)>.102,"boot separation")
		if frame==0 or frame==48:
			var f:Transform3D=actor.bones.foot_l if frame==0 else actor.bones.foot_r
			check(absf(minf((f*FOOT[0]).y,(f*FOOT[1]).y))<.0002,"touchdown phase")
		pos+=Vector3(velocity.x,0.,velocity.y).rotated(Vector3.UP,yaw)*dt
	check(left_contacts>5 and right_contacts>5,"two distinct contacts")

func mesh_contact()->void:
	# Verify the actual rigid sole vertices as well as the two markers.
	# Check distinct foot meshes across both resolutions at every native
	# sample and at sprint speed. Points from either side share the same
	# mirrored boot dimensions in the bind pose.
	var lowest:=.0
	var gap:=.0
	var count:=0
	for pair in [["hero",2],["hero",0],["doctor",2]]:
		actor.setup(pair[0],pair[1])
		actor.weapon("none")
		var arrays:=actor._art.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var weights:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var boot:=PackedVector3Array()
		for index in points.size():
			if int(weights[index].x)==20 and int(weights[index].y)==20:
				boot.append(points[index]-actor._origins[20])
		check(boot.size()>64,"bound sole geometry")
		for speed in [Run.SPEED,8.08]:
			for frame in 88:
				var phase:=frame/88.
				actor.locomotion(Vector2.UP*speed,phase)
				actor.pose("run",phase)
				var right:Transform3D=actor.bones.foot_r
				var near:=INF
				for p in boot:near=minf(near,(right*p).y)
				count+=boot.size()
				lowest=minf(lowest,near)
				if actor._m.gait.planted[1]:gap=maxf(gap,near)
	check(lowest>-.00015 and gap<.0002,"rendered sole contact")
	print("Transformed boot vertices %d, minimum %.4f mm, stance gap %.4f mm"%[count,lowest*1000.,gap*1000.])

func directions()->void:
	for role in Rig.BODIES:
		actor.setup(role,1)
		actor.weapon("none")
		traverse(Vector2.UP*1.35,"run")
		traverse(Vector2.UP*5.62,"run")
	actor.setup("hero",2)
	for gear in ["knife","pistol","rifle"]:
		actor.weapon(gear)
		for d in 8:
			var velocity:=Vector2.UP.rotated(d*TAU/8.)
			traverse(velocity*4.33,"run")
			traverse(velocity*2.18,"aim" if gear!="knife" else "guard")
		traverse(Vector2.UP*8.08,"run")
		traverse(Vector2.UP*5.62,"run",2.9)
	actor.setup("heavy",0)
	actor.weapon("knife")
	actor.shield(true)
	traverse(Vector2.UP*12.1,"charge")
	print("Footprint pairs after roster and directions ",toe_frames," toe / ",heel_frames," heel. Peak drift %.4f mm "%(slip*1000.),notes)

func changes(fps:int)->void:
	actor.transform=Transform3D.IDENTITY
	actor.setup("hero",2)
	actor.weapon("rifle")
	actor.pose("aim",.0)
	var v:=Vector2.ZERO
	var phase:=.0
	var dt:=1./fps
	var lift:=.0
	var before:=Vector3.INF
	var hip_peak:=.0
	clear_marks()
	for j in range(7*fps):
		var t:=dt*j
		var goal:=Vector2.ZERO
		if t>.5 and t<3.8:
			goal=Vector2.UP*5.68
			if t>=1.44:goal=Vector2.DOWN*5.68
			if t>=2.21:goal=Vector2.LEFT*5.68
			if t>=3.01:goal=Vector2.RIGHT*5.68
		v=v.move_toward(goal,dt*47.)
		var yaw:=maxf(.0,t-4.16)*3.1
		actor.position+=Vector3(v.x,0.,v.y)*dt
		actor.rotation.y=yaw
		var local:=v.rotated(yaw)
		phase=fposmod(phase+dt*Gait.cadence(local),1.)
		actor.locomotion(local,phase)
		actor.blend_step(dt)
		actor.pose("aim",phase)
		measure()
		var hip:Vector3=actor.bones.hip.origin
		if before.is_finite():hip_peak=maxf(hip_peak,hip.distance_to(before))
		before=hip
		if t>4.2:lift=maxf(lift,maxf(actor.point("foot_l").y,actor.point("foot_r").y)-.084)
	check(lift>.043,"stationary turn unloads one foot")
	check(hip_peak/dt<2.7,"brake and turn pelvis continuity")
	print("Braking and reversal at %d Hz, peak pelvis step %.2f mm. Pivot lift %.2f mm"%[fps,hip_peak*1000.,lift*1000.])

func crossing()->void:
	actor.transform=Transform3D.IDENTITY
	actor.setup("hero",1)
	actor.weapon("knife")
	actor.pose("idle",.0)
	var roof:=Roofs.new()
	root.add_child(roof)
	roof.setup(null,0)
	roof.time_trial({},false)
	var landings:=0
	var sounds:=0
	var deck:=-1
	var dt:=1./120.
	var plate_frames:=0
	clear_marks()
	for j in 7800:
		roof.demo_tick(dt)
		roof.tick(dt)
		var body:=roof.player
		roof._play(body,actor,false,dt)
		if body.grounded:
			if body.last_floor!=deck:clear_marks()
			deck=body.last_floor
			var moving:=body.support.type==Route.HOIST
			var near:=measure(body.support.center if moving else Vector3.ZERO)
			if moving:plate_frames+=1
			if body.impact>3.9:
				landings+=1
				check(near<.002,"deck contact on landing")
				check(not body.footstep,"no doubled impact")
			if body.footstep:
				sounds+=1
				check(near<.001,"sound matches contact")
		else:
			clear_marks()
			check(not body.footstep,"no foot noise in flight")
		if roof.done:break
	check(roof.done and roof.mistakes==0 and landings>=20,"real course")
	check(plate_frames>28 and sounds>65,"hoists and footsteps")
	print("Course %.3f s, %d landings, %d step events and %d moving-platform frames"%[roof.elapsed,landings,sounds,plate_frames])
	roof.race.prior=roof.race.live
	var last:=-1.
	var jump_frames:=0
	for j in range(0,roof.race.prior.size(),roof.race.STRIDE):
		var kind:int=roof.race.prior[j+7]>>5
		if kind in [2,3,4]:
			var phase:=roof.race.flight_phase(j)
			if last>=.0:check(is_equal_approx(phase,last),"replay lead foot")
			last=phase
			jump_frames+=1
		else:last=-1.
	check(jump_frames>140,"recorded air poses")
	roof.free()

func run()->void:
	root.add_child(actor)
	fidelity()
	mesh_contact()
	directions()
	changes(60)
	if "full" in OS.get_cmdline_user_args():
		for fps in [24,30,48,90,120]:changes(fps)
	crossing()
	check(heel_frames>690 and toe_frames>1900,"sufficient support contacts")
	check(slide_frames==0,"contact moving more than 0.35 mm in one sample")
	print("Boot floor %.4f mm, drift %.4f mm, %d over tolerance "%[floor_y*1000.,slip*1000.,slide_frames],notes)
	print("Stride checks ",checks," contact poses ",samples," failures ",failures)
	actor.free()
	quit(1 if failures else 0)
