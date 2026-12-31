## godot --headless --path game --script ../tests/relay19.gd
## For stills use a display and append -- directory [seconds ...].
## Negative times count back from the actual end of each take.
extends SceneTree
const Relay=preload("res://shots/relay.gd")
const Film=preload("res://story/film.gd")
var _checks:=0
var _errors:=0

func _initialize()->void:
	_run.call_deferred()

func _check(ok:bool,label:String)->void:
	_checks+=1
	if ok:return
	_errors+=1
	if _errors<10:printerr("FAIL ",label)

# Test the visible glove material, not just the position of the wrist.
func _contact(stage:Relay,s:float)->void:
	var hand:=stage._other if s>0. else stage._hand
	var goal:=Relay.KNOCK if s>0. else Relay.ANSWER
	var first:Vector3=hand._fingers[2][1].global_position
	var last:Vector3=hand._fingers[3][1].global_position
	_check(first.distance_to(last)<.021,"last two fingers together")
	for j in [2,3]:
		var pos:Vector3=hand._fingers[j][1].global_position
		var lowest:=.9
		for bone in hand._fingers[j]:
			var part:=bone.get_node("Phalanx") as MeshInstance3D
			for v in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				lowest=minf(lowest,(part.to_global(v)-goal).y)
		_check(absf(lowest)<.0014,"knuckle %d at %.3f  gap %.6f"%[j,s,lowest])
		_check(absf(pos.z-goal.z)<.037,"over the rail")
		_check(stage._cam.is_position_in_frustum(pos),"knuckle in frame")

func _clearance(stage:Relay)->void:
	for actor:Relay.Actor in [stage._hero,stage._mate]:
		var gun:Transform3D=actor.global_transform*actor.bones.weapon
		var vertices:PackedVector3Array=actor._gun.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var gap:=1.
		for v in vertices:
			var p:=gun*v
			if absf(p.y-1.05)<.053:gap=minf(gap,.454-p.z)
		_check(gap>.006,actor.role+" clear of front safety rail")
		_check(actor.point("muzzle").y>.064 and actor.point("muzzle").y<.878,"muzzle down, clear of deck")
		if stage._day and actor==stage._hero:
			var local:=stage._glass.global_transform.affine_inverse()*gun
			var clearance:=1.
			for v in vertices:
				var p:Vector3=(local*v).abs()-Vector3(.19,.046,.031)
				clearance=minf(clearance,maxf(maxf(p.x,p.y),p.z))
			_check(clearance>.008,"recovered visor clear of weapon")

func _audit(stage:Relay,film:Film)->void:
	var id:String=film.shot.id
	var length:=film.length
	var previous:=Vector3.ZERO
	var cues:=[]
	for cue in film.shot.fx:
		if cue[1]=="knuckle":cues.append(cue[0])
	_check(cues.size()==4,"two knocks and two replies")
	var hits:=[.6,.94,-1.4,-1.06]
	for k in hits.size():
		var offset:float=hits[k]
		var t:=length+offset if offset<0. else offset
		_check(k<cues.size() and absf(cues[k]-t)<.002,"time of knock in score")
		stage.frame(id,t,t/length,"",.0)
		_contact(stage,offset)
		var grip:=stage._other if t<1. else stage._hand
		if k%2==0:
			var tap:=grip.global_transform
			var lens:=stage._cam.global_transform
			stage.frame(id,t+.17,(t+.17)/length,"",.0)
			_check(grip._fingers[2][1].global_position.y>Relay.Lift.RAIL+.068,"lift between taps")
			stage.frame(id,t,t/length,"",.0)
			_check(tap.is_equal_approx(grip.global_transform) and lens.is_equal_approx(stage._cam.global_transform),"replay without drift")
	for n in range(0,int(length*15.)):
		var t:=float(n)/15.
		stage.frame(id,t,t/length,"",.0)
		_check(stage._cam.global_transform.is_finite(),"camera")
		for hand in [stage._hand,stage._other]:
			_check(hand.global_transform.is_finite(),"grip")
		if stage._day:
			var pos:=stage._glass.global_position
			_check(n==0 or previous.distance_to(pos)<.151,"visor jump at %.3f"%t)
			if t>2.5 and t<film.marks[1].x-.5:
				_check(stage._cam.is_position_in_frustum(pos),"visor visible")
			previous=pos
	for gun in Relay.Actor.Motion.Sight.LONG_TIPS:
		stage._hero.weapon(gun)
		stage.frame(id,12.,12./length,"",.0)
		_clearance(stage)
	_check(stage._day==(stage._hand._last_wound>0),"cut glove continuity")
	for i in film.marks.size():
		var line:Dictionary=film.shot.lines[i]
		var t:float=film.marks[i].x+.25
		stage.frame(id,t,t/length,line.who,.561)
		var actor:=stage._hero if line.role=="he" else stage._mate
		_check(is_equal_approx(actor.face._features.y,.561),"lip assignment "+line.who)

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var film:=Film.new()
	film.g={"sound":{"takes":{}}}
	if not args.is_empty():
		root.msaa_3d=Viewport.MSAA_2X
		DirAccess.make_dir_recursive_absolute(args[0])
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	var route:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json"))
	var cuts:Array=route.cuts.filter(func(row):return row.get("group","")=="relay")
	_check(cuts.size()==2,"relay cuts in route")
	for level in ([0,2] if args.is_empty() else [2]):
		var stage:=Relay.new()
		root.add_child(stage)
		stage.setup(cam,level,level==0,"relay")
		for shot in cuts:
			var id:String=shot.id
			film.shot=shot
			film._schedule()
			stage.configure(id,"sniper" if id=="lift_down" else "rifle",film.marks,film.length)
			if args.is_empty():
				_audit(stage,film)
				continue
			var times:=[.6,2.3,4.1,7.,10.6,12.,16.2,-4.65,-1.4,-.33]
			if args.size()>1:
				times.clear()
				for index in range(1,args.size()):times.append(float(args[index]))
			for s in times:
				var t:=clampf(s+film.length if s<0. else s,0.,film.length)
				var speaker:=""
				for k in film.marks.size():
					if film.marks[k].x<=t and film.marks[k].y>=t:
						speaker=shot.lines[k].who
				stage.frame(id,t,t/film.length,speaker,.36)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var path:=args[0].path_join("%s-%05.2f.jpg"%[id,s])
				_check(root.get_texture().get_image().save_jpg(path,.96)==OK,"write still "+path)
				print(path)
		stage.free()
	cam.free()
	print("Relay  ",_checks," checks, ",_errors," issues")
	quit(int(_errors>0))
