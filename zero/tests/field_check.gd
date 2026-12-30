## Verify deterministic field staging and shot correspondence. Supply an
## output folder after -- for real-time rendered inspection frame by frame.
extends SceneTree
const SetPiece=preload("res://shots/field.gd")
const SHOTS=[
	["initial","failure",12.6,[.042,.28,.46,.5,.704,.79,.932]],
	["initial","holdfire",3.,[.02,.291,.456,.517,.638,.686,.718,.87]],
	["chief","pin",2.8,[.05,.103,.38,.842]],
	["chief","cut",1.5,[.16,.51,.91,.998]],
	["chief","jam",5.22,[.011,.045,.125,.49,.925]],
	["chief","strike",.52,[.05,.4,.532,.614,.715,.918]],
	["shard","splinter",1.9,[.02,.183,.42,.86]],
	["shard","grip",8.46,[.11,.317,.58,.93]],
	["shard","calm",12.,[.15,.48,.61,.88]],
	["echo","corner_a",2.6,[.06,.49,.995]],
	["echo","corner_b",2.6,[.06,.49,.995]],
	["echo","kneel",3.2,[.05,.363,.704,.825,.985]],
	["echo","plan",3.7,[.07,.88]],
	["heavy","down",2.4,[.06,.53,.655,.721,.844]],
	["heavy","wire",5.76,[.018,.132,.338,.451,.575,.741,.932]],
	["heavy","call",17.52,[.06,.41,.60,.87]]
]
var errors:=0
var checks:=0
var settings=1
var cam:Camera3D
var pack
var output:=""
var sample:=""
var matching:={}
var group:=""
var pixels:=0

func _check(ok:bool,info:String)->void:
	checks+=1
	if not ok:
		print("FAIL ",info)
		errors+=1

func _initialize()->void:
	begin.call_deferred()

func begin()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>0:output=args[0].trim_suffix("/")
	if args.size()>1:sample=args[1]
	if args.size()>2:settings=clampi(int(args[2]),0,2)
	if output!="":DirAccess.make_dir_recursive_absolute(output)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	for row in SHOTS:
		var g:String=row[0]
		var k:String=row[1]
		var d:float=row[2]
		if sample!="" and k not in sample.split(","):continue
		if g!=group:
			if is_instance_valid(pack):pack.free()
			pack=SetPiece.new()
			root.add_child(pack)
			pack.setup(cam,settings,false,g)
			group=g
			if output=="" and DisplayServer.get_name()=="headless":_survey(g)
		print("Scene ",k)
		var times:Array=row[3]
		if output=="":
			times=[]
			for i in 30:times.append(i/29.)
		for u in times:
			var v:float=u
			var speaker:="周恪"
			match k:
				"jam":speaker="孟川"
				"failure":speaker="周恪" if (u>.291 and u<.48) or u>.788 else "严峥"
				"wire":speaker="重甲卫兵" if u<.413 else "许棠"
				"call":speaker="周恪" if u<.243 or (u>.463 and u<.725) else "严峥"
				"calm":speaker="周恪" if u>.471 and u<.648 else "严峥"
				"grip","kneel":pass
				_:speaker=""
			pack.frame(k,v*d,v,speaker,.68)
			var token:="%s-%03d"%[k,roundi(v*100.)]
			_check(cam.global_transform.is_finite() and absf(cam.global_basis.determinant()-1.)<.0001,token+" lens")
			_check(cam.fov>5. and cam.fov<70.,token+" FOV")
			_check(cam.global_position.y>.026,token+" clear of deck")
			for obj in [pack._hero,pack._other]:
				if obj and obj.visible:
					for tag in ["head","hand_l","hand_r","foot_r"]:
						_check(obj.point(tag).is_finite(),token+" joint "+tag)
			var framing:=cam.global_transform
			if k=="corner_a":matching[v]=[framing,cam.fov]
			elif k=="corner_b" and matching.has(v):
				_check(framing.is_equal_approx(matching[v][0]) and is_equal_approx(cam.fov,matching[v][1]),token+" alignment")
			if output!="":
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var file:=output+"/"+token+".jpg"
				var img:=root.get_texture().get_image()
				_check(img.save_jpg(file,.951)==OK,"write "+file)
				pixels+=1
			else:
				pack.frame(k,(1.-v)*d,1.-v,"",.0)
				pack.frame(k,v*d,v,speaker,.68)
				_check(cam.global_transform.is_equal_approx(framing),token+" restored lens")
	if is_instance_valid(pack):pack.free()
	cam.free()
	print("Field shots ",pixels," frames, ",checks," checks, ",errors," failures")
	quit(1 if errors else 0)

## Test the clues as seen through the lens. In particular a cropped-off runner
## would turn the guard's deliberate miss into a meaningless gunshot.
func _position(point:Vector3)->Vector2:
	return cam.unproject_position(point)/root.get_visible_rect().size

func _inside(point:Vector3,label:String)->void:
	var frame:=_position(point)
	_check(not cam.is_position_behind(point) and Rect2(.064,.105,.872,.666).has_point(frame),label+" "+str(frame))

func _joint(actor,tag:String)->Transform3D:
	return actor.global_transform*actor.bones[tag]

func _index()->Vector3:
	return _joint(pack._hero,"tips_l")*Vector3(0,-.037,-.032)

func _receiver_contact(tag:String)->void:
	var face:Vector3=pack._earbud.global_transform*Vector3(0,0,.012)
	var gap:=face.distance_to(_index())
	_check(gap>.003 and gap<.016,tag+" index rests on transducer")

func _survey(id:String)->void:
	var old:=root.size
	for size in [Vector2i(310,1000),Vector2i(320,800),Vector2i(390,844),Vector2i(768,1024),Vector2i(900,900),Vector2i(1024,768),Vector2i(844,390),Vector2i(1728,720)]:
		root.size=size
		var tag:=str(size)
		match id:
			"initial":
				pack.frame("failure",2.12,.168,"严峥",.0)
				_receiver_contact(tag)
				_check(not pack._terminal.carrier.visible,tag+" no early death notice")
				for u in [.50,.63,.74]:
					pack.frame("failure",12.6*u,u,"严峥",.36)
					_check(pack._terminal.carrier.visible and pack._terminal.alarm.modulate.a>.8,tag+" status latched")
					var wrist:Vector3=pack._hero.point("wrist_l")
					var forearm:Vector3=pack._hero.point("elbow_l").direction_to(wrist)
					_check(pack._terminal.global_basis.x.dot(forearm)>.999,tag+" display follows sleeve")
					for x in [-.045,.045]:
						for y in [-.022,.022]:
							_inside(pack._terminal.global_transform*Vector3(x,y,.014),tag+" terminal")
				pack.frame("holdfire",.31,.31/3.,"",0.)
				var old_yaw:float=pack._other.rotation.y
				pack.frame("holdfire",1.572,1.572/3.,"",0.)
				var run_start:Vector3=pack._hero.position
				_check(-_joint(pack._other,"weapon").basis.z.y>.052,tag+" muzzle lifted")
				pack.frame("holdfire",2.05,2.05/3.,"",0.)
				var bore:=_joint(pack._other,"muzzle")
				var path:=bore.origin.direction_to(pack._spall.position)
				var runner:Vector3=pack._hero.point("chest")
				var near:=Geometry3D.get_closest_point_to_segment(runner,bore.origin,pack._spall.position)
				_check(path.angle_to(-bore.basis.z)<.002,tag+" round follows actual bore")
				_check(near.distance_to(runner)>1.9,tag+" cleared runner")
				_check(run_start.distance_to(pack._hero.position)>1.2,tag+" crossed frame at a run")
				pack.frame("holdfire",2.062,2.062/3.,"",0.)
				var hero:Vector3=pack._hero.point("eyes")
				var guard:Vector3=pack._other.point("eyes")
				var hit:Vector3=pack._spall.position
				_inside(hero,tag+" runner")
				_inside(guard,tag+" rifleman")
				_inside(hit,tag+" barrier")
				_check(_position(hit).x-_position(hero).x>.33,tag+" miss readable")
				_check(absf(angle_difference(old_yaw,pack._other.rotation.y))>.418,tag+" tracks off target")
			"chief":
				pack.frame("pin",1.78,1.78/2.8,"",0.)
				var clamp_at:Vector3=_joint(pack._other,"chest")*Vector3(.064,.072,-.189)
				_check(pack._hero.point("hand_l").distance_to(clamp_at)<.052,tag+" pins vest")
				_check(pack._other.point("elbow_l").y>.062 and pack._other.point("elbow_r").y>.062,tag+" sleeves above floor")
				pack.frame("cut",1.5,1.,"",0.)
				var edge:Vector3=pack._blade.global_transform*Vector3(.0,.27,.0)
				_inside(edge,tag+" cutting edge")
				_check(edge.distance_to(pack._hero.point("hand_l"))<.069,tag+" left palm")
				var seam:Vector3=_joint(pack._hero,"wrist_l")*Vector3(.023,-.0685,-.0315)
				_check(edge.distance_to(seam)<.031 and not pack._wound.visible,tag+" leads into insert")
				pack.frame("jam",.19,.19/5.22,"孟川",.42)
				_check(pack._radio.blink.visible,tag+" jammer on")
				_inside(pack._radio.position,tag+" jammer")
				_check((pack._radio.global_transform*Vector3(0,.061,0)).distance_to(pack._other.point("hand_l"))<.082,tag+" presses override")
				pack.frame("jam",.234,.234/5.22,"孟川",.42)
				var thumb:Vector3=_joint(pack._other,"thumb_l")*Vector3(.016,-.066,.013)
				var switch:Vector3=pack._radio.global_transform*Vector3(0,.05832,0)
				_check(thumb.distance_to(switch)<.012 and pack._wound.visible,tag+" thumb seated on switch")
				pack.frame("jam",2.84,.544,"孟川",.91)
				_inside(pack._other.point("eyes"),tag+" warning")
				for t in [.1,.227,.298,.351,.437,.518]:
					pack.frame("strike",t,t/.52,"",0.)
					var face:Vector3=pack._hero.point("eyes")
					var end:Vector3=pack._striker.global_transform*Vector3(0,.27,0)
					var clearance:=Geometry3D.get_closest_point_to_segment(face,pack._striker.position,end)
					_check(clearance.distance_to(face)>.094,tag+" blade arc")
					var hand:Vector3=pack._hero.point("hand_l")
					var near_hand:=Geometry3D.get_closest_point_to_segment(hand,pack._striker.position,end)
					_check(near_hand.distance_to(hand)>.08,tag+" support hand clear")
					_check(cam.global_position.y>.026,tag+" camera above floor")
					if t<.244:_inside(end,tag+" raised knife")
					if t>.35:_check(_position(end).y>1.,tag+" contact below frame")
				_inside(pack._hero.point("eyes"),tag+" final reaction")
			"shard":
				pack.frame("splinter",.333,.333/1.9,"",0.)
				_inside(pack._hero.point("hand_l"),tag+" fragment")
				pack.frame("splinter",.619,.619/1.9,"",0.)
				var rail:Vector3=_joint(pack._hero,"weapon")*Vector3(.0,.017,-.245)
				_check(rail.distance_to(pack._hero.point("hand_l"))>.143,tag+" support hand pulls clear")
				pack.frame("grip",7.,.826,"周恪",.82)
				_receiver_contact(tag)
				_check(pack._wound.visible and pack._wound.position.distance_to(pack._hero.point("wrist_l"))<.001,tag+" matching torn glove")
				_inside(pack._hero.point("eyes"),tag+" in disbelief")
			"echo":
				pack.frame("corner_a",2.5,.9615,"",0.)
				var survey:=cam.global_transform
				_check(pack._site==1,tag+" first pass")
				pack.frame("corner_b",2.5,.9615,"",0.)
				_check(pack._site==7 and survey.is_equal_approx(cam.global_transform),tag+" second pass")
				_inside(Vector3(5.3,1.45,-5.31),tag+" yellow scar")
				_inside(Vector3(7,2.33,-5.38),tag+" 07")
				var start:=Vector3.ZERO
				for u in [.704,.846,1.]:
					pack.frame("kneel",7.93*u,u,"周恪",.19)
					var tip:=_index()
					var radius:=Vector2(tip.x-5.30,tip.z+5.959).length()
					_check(radius>.492 and radius<.515,tag+" fingertip on curved duct")
					_inside(tip,tag+" tracing worn paint")
					if u<.705:start=tip
				var end:=_index()
				_check(end.x-start.x>.105 and end.y-start.y>.057,tag+" follows diagonal")
				pack.frame("plan",0.,0.,"严峥",.0)
				_check(end.distance_to(_index())<.006,tag+" hand continuous across cut")
			"heavy":
				pack.frame("down",1.448,.6033,"",.0)
				var before:Vector3=pack._receiver.position
				_inside(before,tag+" attached earpiece")
				_check(pack._flex.tip.distance_to(pack._stub.tip)<.0001,tag+" wire intact")
				pack.frame("down",1.883,.78458,"",.0)
				_inside(pack._receiver.position,tag+" freed earpiece")
				pack.frame("down",2.4,1.,"",.0)
				var carry:Transform3D=pack._receiver.global_transform
				var cable:Vector3=pack._flex.tip
				pack.frame("wire",0.,0.,"",.0)
				_check(carry.is_equal_approx(pack._receiver.global_transform) and cable.is_equal_approx(pack._flex.tip),tag+" movement across edit")
				_check(pack._flex.tip.distance_to(pack._stub.tip)>.232,tag+" separated leads")
				pack.frame("wire",.61,.106,"重甲卫兵",.0)
				_inside(pack._other.point("eyes"),tag+" wounded guard")
				_check(not pack._lightbar.visible,tag+" no signal")
				pack.frame("wire",2.78,.483,"许棠",.0)
				_check(pack._lightbar.visible,tag+" restored signal")
				var free:Vector3=pack._receiver.position
				_inside(free,tag+" detached earpiece")
				_check(before.distance_to(free)>.251,tag+" torn loose")
				_check(free.distance_to(pack._other.point("hand_r"))<.08,tag+" pulled by guard")
				pack.frame("call",9.64,.55,"周恪",.4)
				_receiver_contact(tag)
				_check(not pack._lightbar.visible,tag+" voice has ended")
	root.size=old
