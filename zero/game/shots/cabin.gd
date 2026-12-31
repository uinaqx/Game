## An evening at home, two matched cuts in the unit and a pocket of silence.
## frame() is a pure time sample: hard cuts, holds and restored saves are safe.
extends Node3D

const Sets=preload("res://shots/cab_sets.gd")
const Portrait=preload("res://cast/face.gd")
const Officer=preload("res://shots/cab_officer.gd")
const Cast=preload("res://cast/operator.gd")
const Object3=preload("res://shots/relic.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DUO:=Vector2(.5,.397)

var cam:Camera3D
var hero:Node3D
var other:Node3D
var stage:Sets
var role:=""
var _q:=1
var _reduce:=false
var _aspect:=1.778
var _narrow:=.0
var _id:=""
var _t:=.0
var _u:=.0
var _speaker:=""
var _voice:=.0
var _seed:=.0
var _helmet:Node3D
var _lighter:Node3D
var _glass:Node3D
var _optic:MeshInstance3D
var _scar:MeshInstance3D
var _issued:="rifle"
var _exchange:=Vector3(3.1,7.693,11.386)

func equip_for_shot(model:String,marks:Array[Vector2])->void:
	_issued=model
	if marks.size()==3:_exchange=Vector3(marks[0].x,marks[1].x,marks[2].x)


func _relic(kind:String)->Node3D:
	var obj:=Object3.new()
	add_child(obj)
	obj.setup(kind,_q)
	return obj

func _create(job:String)->Node3D:
	var actor:=Officer.new() if job=="commander" else Cast.new()
	add_child(actor)
	actor.setup(job,maxi(_q,1) if role=="title" else _q)
	return actor

func setup(camera:Camera3D,quality:int,reduced:bool,group:String)->void:
	role=group
	cam=camera
	_reduce=reduced
	_q=clampi(quality,0,3)
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.near=.017
	cam.far=76.
	cam.h_offset=0.
	cam.v_offset=0.
	stage=Sets.new(self,role,_q,reduced)
	stage.light.rack_focus=role!="title"
	cam.environment=stage.env
	match role:
		"title":
			hero=_create("hero")
			hero.face.visor.material_override.set_shader_parameter("optic_rain",1.)
		"home":
			hero=_create("civil")
			other=_create("home")
			_lighter=_relic("lighter")
		_:
			hero=_create("bare")
			other=_create("commander")
			_helmet=_relic("helmet")
			_fittings()
			# The glass is modeled from the foot. Animate around the grip,
			# leaving the foot at the surface of the cup holder (0.873 m).
			_glass=Node3D.new()
			_glass.name="Glass grip"
			add_child(_glass)
			var vessel:=Object3.new()
			_glass.add_child(vessel)
			vessel.setup("glass",_q)
			vessel.position.y=-.051
			vessel.scale=Vector3(1.028,1.792,1.028)
			if role=="wake":
				# Use the worn optic in both phases. Its pivots are indexed to
				# the atlas, while the two wrist targets use the center of the lens.
				_optic=MeshInstance3D.new()
				_optic.name="Handheld optics"
				_optic.mesh=hero.face.visor.mesh
				_optic.material_override=hero.face.visor.material_override
				add_child(_optic)
			else:_scar=_scar_insert()

func frame(key:String,t:float,u:float,speaker:String,mouth:float)->void:
	_aspect=cam.get_viewport().get_visible_rect().size.aspect()
	_narrow=1.-smoothstep(.46,1.24,_aspect)
	_id=key
	_t=maxf(t,.0)
	_u=clampf(u,.0,1.)
	_speaker=speaker
	_voice=clampf(mouth,.0,1.)
	_seed=float(absi(key.hash())%239)*.147
	match role:
		"title":_title()
		"home":_memory()
		_:_command()
	stage.tick(_t,_id in ["awake","awake2"] and 3.15*_u<.52)

## fov is vertical. Aim a chosen point of the subject straight down a
## known view-space ray (not a magic world offset) at every aspect ratio.
func _shoot(eye:Vector3,point:Vector3,fov:float,screen:Vector2=DUO,focus_delta:=.0,blur:=1.55,tilt:=.0,up:=Vector3.UP)->void:
	cam.fov=fov
	var half_y:=tan(deg_to_rad(fov*.5))
	var offset:=Vector3((screen.x-.5)*_aspect*2.*half_y,(.5-screen.y)*2.*half_y,-1.)
	var ray:=offset.normalized()
	var orient:=Basis.looking_at(point-eye,up)*Basis(Quaternion(ray,Vector3.FORWARD))
	cam.global_transform=Transform3D(orient*Basis(Z,tilt),eye)
	var focus:float=-(cam.global_transform.affine_inverse()*point).z+focus_delta
	stage.light.focus(cam,focus if focus_delta>.0 else .0,blur)

func _ease(z:float)->float:return smoothstep(.0,1.,z)
func _beat(start:float,apex:float,finish:float,z:float)->float:return smoothstep(start,apex,z)*(1.-smoothstep(apex,finish,z))
func _osc(hz:float,shift:=.0)->float:return sin((_t+shift)*TAU*hz)
func _breath(shift:=.0,period:=3.63)->float:return fposmod((_t+shift)/period,1.)
func _blink(shift:=.0)->float:
	var at:=fposmod(_t+shift+_seed,4.97)
	return maxf(_beat(.97,1.06,1.147,at),_beat(4.02,4.085,4.185,at))
func _words(who:String)->float:return _voice if who==_speaker else 0.

func _hold(a:float,b:float,c:float,d:float,t:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

# Pose the rig before shaping the expression. Only the lip corners, lids
# and brow tension crossfade. The recorded viseme always keeps its timing.
func _act(actor:Node3D,action:String,cycle:float,amount:float,head:Vector3,torso:Vector3,mood:String,blink:float,gaze:Vector2,mouth:float,from:String="",blend:float=1.)->void:
	actor.head_turn=head
	actor.chest_turn=torso
	actor.mood=mood
	actor.blink=blink
	actor.gaze=gaze
	actor.pose(action,cycle,amount,.0,mouth)
	if role=="title":return
	var target:Array=Portrait.MOODS[mood]
	var start:Array=Portrait.MOODS.get(from,target)
	var weight:=clampf(blend,0.,1.)
	var tension:=lerpf(start[5],target[5],weight)
	var corner:=lerpf(start[0],target[0],weight)+sin(_t*13.+.52)*tension*tension*.046
	var brow:=lerpf(start[1],target[1],weight)
	var material:ShaderMaterial=actor.face.head.material_override
	material.set_shader_parameter("expression",Vector4(blink,mouth,corner,brow))
	material.set_shader_parameter("control",Vector4(lerpf(start[2],target[2],weight),lerpf(start[3],target[3],weight),lerpf(start[4],target[4],weight),tension))

func _title()->void:
	var drift:=.22 if _reduce else 1.
	var breath:=_osc(.196)
	var reach:=_osc(.034,2.8)*drift
	var turn:=_osc(.057)*drift
	# In the square layout the wordmark jumps up to the lower face.
	# Keep it below the chin and leave the right corner free for controls.
	var stacked:=_aspect<1.12
	var compact:=smoothstep(.5,.579,_aspect) if stacked else .0
	hero.rotation.y=-1.125
	var held:=Basis.from_euler(Vector3(1.196+.157*_narrow,.008,-.075))
	var hand:=Vector3(.082,1.182+.006*breath-.043*compact,-.35+.002*_narrow)
	hero.grip(false,hero.global_transform*Transform3D(held,hand))
	hero.grip(true,hero.global_transform*Transform3D(held*Basis.from_euler(Vector3(-.213,-.365,1.221)),hand+held*Vector3(-.012,.018,-.229)),.854)
	_act(hero,"idle",_breath(.2,4.83),1.,Vector3(-.216+.016*breath,.363+.085*turn,.046),Vector3(0.,.036*turn,0.),"stern",_blink(),Vector2(.23,-.1),0.)
	var eyes:Vector3=hero.point("eyes")
	var eye:=Vector3(.096+.021*turn,1.528+.014*reach,-1.413+.047*reach)
	var row:=lerpf(.267,.225,compact) if stacked else .398
	var pos:=Vector2(lerpf(.727,.501,_narrow),row)
	# On 4:3 keep the same horizontal field as a 1.56:1 window so the
	# flash hider clears the last character of the title.
	var fov:=lerpf(52.5,58.9,1.-smoothstep(.44,.615,_aspect)) if stacked else rad_to_deg(2.*atan(tan(deg_to_rad(14.75))*maxf(1.,1.565/_aspect)))
	_shoot(eye,eyes+Vector3(0,.004*breath,0),fov,pos,.36,2.79,-.022*(1.-_narrow))

# One local mount keeps the lighter in the crook of the fingers through
# both changes of camera. The shell remains closed outside its insert.
func _pocket_lighter()->void:
	var hand:=_anchor(other,"hand_r").orthonormalized()
	_lighter.global_transform=hand*Transform3D(Basis(Y,PI+.141),Vector3(-.024,-.013,-.006))
	_lighter.state(.0,.0,.0,_t)

func _collar()->void:
	hero.release_grip(true)
	hero.release_grip(false)
	var u:=_u
	var touch:=_hold(.0,.072,.475,.667,u)
	var pinch:=_beat(.067,.193,.327,u)
	var smooth_cloth:=_beat(.204,.352,.546,u)
	var lower:=smoothstep(.488,.753,u)
	var glance:=smoothstep(.361,.537,u)
	var his:=_words("周恪")
	var hers:=_words("许棠")
	hero.position=Vector3(.213,.0,.227)
	hero.rotation.y=1.389
	other.position=Vector3(-.359,.0,.204)
	other.rotation.y=-1.407
	other.visible=true
	_lighter.visible=true
	# His chin clears her knuckles, then drops again on the reply.
	var check:=_hold(.0,.112,.298,.514,u)
	var amused:=_beat(.548,.669,.845,u)
	var h:=Vector3(-.155-.109*check-.052*amused,.104+.061*check,.031-.036*pinch+.042*amused)
	var lids:=maxf(_beat(.296,.316,.343,u),.314*amused)
	_act(hero,"stand",_breath(),1.,h,Vector3(-.032-.015*pinch,.031*check,-.018*pinch),"smile",lids,Vector2(.083+.231*check,-.276-.518*check),his,"hope",.19+.76*smoothstep(.365,.638,u))
	# Place the pads at the outside edge of the lapel, below the chin.
	# The elbow trails the fingertips on the downstroke.
	var mark:=_anchor(hero,"neck").origin+Vector3(-.076-.004*pinch,-.103-.012*pinch,-.064)
	mark+=Vector3(-.075,-.056,-.053)*smooth_cloth
	var at:=Basis.from_euler(Vector3(-.066+.334*smooth_cloth,-1.381-.073*pinch,-.144+.19*pinch))
	var wrist:=at.slerp(Basis.from_euler(Vector3(-1.18,-1.287,.173)),lower)
	var goal:=Vector3(-.094,1.34,.083).lerp(mark,touch)
	goal=goal.lerp(Vector3(-.297,.953,.059),lower)
	goal.x+=.034*sin(PI*lower)
	other.grip(true,Transform3D(wrist,goal),.208+.176*touch+.216*pinch,Vector3(-.25,-1.,-.367))
	var raise:=smoothstep(.565,.923,u)
	var lighter:=Vector3(-.179,1.079,.327)+Vector3(.028,.192,-.123)*raise
	lighter.y+=.009*_osc(.284)+.012*_beat(.798,.882,.948,u)
	var turn:=Basis.from_euler(Vector3(.084+.216*raise,-1.052+.141*raise,-.086-.148*raise))
	other.grip(false,Transform3D(turn,lighter),.827+.066*raise,Vector3(-.31,-.94,.481))
	var head:=Vector3(.026+.164*glance-.028*pinch,-.076-.052*touch,.056-.065*glance)
	var refocus:=smoothstep(.315,.357,u)
	var eyes:=Vector2(-.126+.091*refocus,-.463+.784*refocus)
	_act(other,"stand",_breath(1.),1.,head,Vector3(-.031-.05*touch,.021*touch,.0),"smile",_beat(.532,.548,.573,u),eyes,hers,"hope",smoothstep(.445,.701,u))
	_pocket_lighter()
	var center:=_commander().lerp(_eyes(),.5)
	var pos:=Vector3(-.174+.117*_ease(u),1.542+.05*_ease(u),-1.115-.147*_narrow)
	_shoot(pos,center,lerpf(31.3,68.,_narrow),Vector2(.501,.391),.282,3.08)

func _memory()->void:
	if _id=="fidget":
		_collar()
		return
	var last:=_id=="farewell"
	var gone:=last and _u>.938
	var wide:=_narrow<.35
	var offer:=smoothstep(.666,.889,_u) if last else .0
	var wait:=smoothstep(.739,.909,_u) if last else .0
	var touch:=smoothstep(.876,.919,_u) if last else .0
	var smile:=.0 if last else _beat(.628,.74,.884,_u)
	var sway:=.0 if _reduce else _osc(.19)
	var up:=1. if last else smoothstep(.026,.133,_u)
	var chuckle:=_beat(.517,.561,.641,_u) if not last else .0
	var his:=_words("周恪")
	var hers:=_words("许棠")
	hero.position=Vector3(.334,0,-1.605)
	hero.rotation.y=PI-.15
	other.position=Vector3(0,-.003,.018)
	other.rotation.y=-.09
	other.visible=not gone
	_lighter.visible=other.visible
	# At the mention of the lighter she turns it towards herself and
	# closes her fist. He starts to imitate her, catches himself, laughs.
	var remember:=_hold(.234,.339,.417,.494,_u) if not last else .0
	var tease:=_beat(.708,.773,.846,_u) if not last else .0
	var recall:=_beat(.323,.417,.551,_u) if not last else .0
	var notice:=_beat(.136,.174,.259,_u) if not last else .0
	var copy:=_beat(.51,.6,.713,_u) if not last else .0
	var pause:=_beat(.369,.452,.576,_u) if last else .0
	var inhale:=_osc(.277)
	var hand:=Vector3(.084+.012*sway,1.026-.058*up+.009*inhale,-.342-.019*up)
	hand+=Vector3(-.058,.066,.021)*remember+Vector3(.072,-.035,.097)*offer
	var basis:=Basis.from_euler(Vector3(-.04+.141*remember,.118-.373*remember,-.047-.168*recall+.031*sway))
	other.grip(false,Transform3D(basis,hand),.789+.113*remember+.042*pause,Vector3(.411,-1.,.315))
	# Their palms roll up and down before crossing the table runner. The
	# small height difference brings the fingers to rest on each other.
	var left:=Vector3(-.241,.781,-.511).lerp(Vector3(-.018,.874,-.743),offer)
	left+=Vector3(.014,.074,.027)*sin(PI*offer)+Y*(.032*remember+.036*tease+.005*touch)
	var left_wrist:=Basis.from_euler(Vector3(-.022,-.22,-.914)).slerp(Basis.from_euler(Vector3(.063,-.221,1.417)),smoothstep(.0,.866,offer))
	other.grip(true,Transform3D(left_wrist,left),.213-.147*offer+.116*touch,Vector3(-.372,-1.,.31))
	var right:=Vector3(.044,.755,-1.155).lerp(Vector3(.013,.894,-.821),wait)
	right+=Vector3(.019,.112,-.013)*sin(PI*wait)+Vector3(-.037,.137,.082)*copy
	var right_wrist:=Basis.from_euler(Vector3(.03,PI+.12,1.089)).slerp(Basis.from_euler(Vector3(-.096,PI+.064,1.364)),wait)
	right_wrist=right_wrist.slerp(Basis.from_euler(Vector3(.202,PI-.143,.615)),copy)
	hero.grip(false,Transform3D(right_wrist,right),.255-.177*wait+.078*touch+.088*copy,Vector3(-.397,-1.,-.326))
	hero.grip(true,Transform3D(Basis.from_euler(Vector3(-.013,PI-.26,-1.17)),Vector3(.543,.757,-1.124)),.19+.077*chuckle,Vector3(.319,-1.,-.337))
	var nod:=Vector3(-.344+.425*up-.127*remember-.094*offer+.036*tease,-.039-.095*up+.067*recall,.061+.027*sway-.074*smile+.048*pause)
	var gaze:=Vector2(-.19+.25*up+.22*remember,-.456+up*.526-.48*remember-.625*smoothstep(.622,.668,_u)*float(last))
	var blink:=maxf(_blink(.23),.285*(1.-up))
	var warmth:=.328+.539*up-.581*remember+.117*tease if not last else .763-.687*smoothstep(.03,.372,_u)+.46*smoothstep(.582,.698,_u)
	_act(other,"sit",_breath(),.4+1.09*offer+.127*smile,nod,Vector3(.022-.09*offer,-.039*offer,-.032*offer),"smile",blink,gaze,hers,"hope",warmth)
	var lean:=.502+.093*sway+.977*wait-.174*chuckle
	var tip:=Vector3(-.019+.031*sway-.158*wait-.086*notice-.035*copy,-.046-.061*copy,-.031+.067*chuckle)
	var drop:=smoothstep(.699,.741,_u) if last else notice+.73*copy
	var his_eyes:=Vector2(.051*sway+.128*drop,-.078-.557*drop)
	_act(hero,"sit",_breath(1.83,3.81),lean,tip,Vector3(-.079*wait,.016,-.02*chuckle),"smile",maxf(_blink(2.),.433*chuckle),his_eyes,his,"hope",.271+.429*pause if last else .636+.344*chuckle-.181*remember)
	_pocket_lighter()
	var a:=_eyes()
	var b:=_commander()
	var step:=_ease(_u)
	var angle:=_u>.494 and _u<.687
	var both:=wide and not last and ((_u>.113 and _u<.274) or _u>.837)
	if gone:
		_shoot(Vector3(-.256,1.086,-1.136),Vector3(.021,.937,-.302),lerpf(41.,67.,_narrow),Vector2(.49,.406),.247,1.94)
	elif last and _u>=.692:
		var close:Vector3=other.point("hand_l").lerp(hero.point("hand_r"),.38)
		var pos:=Vector3(-.644-.043*offer,1.199+.093*offer,-.841)
		_shoot(pos,close,lerpf(31.,54.,_narrow),Vector2(.487,.425),.104,2.21)
	elif both:
		var distance:=clampf(1.8/_aspect,1.,1.56)
		var pos:=Vector3((-1.964+.076*step)*distance,1.238+.042*step,-.904+.163*step)
		_shoot(pos,a.lerp(b,.5),36.,Vector2(.493,.347),.55,2.24)
	elif angle or (not wide and ((_u>.113 and _u<.274 and not last) or _u>.837)):
		var pos:=Vector3(-.226-.071*step,1.183,-.338-.082*step)
		_shoot(pos,a,lerpf(30.64,46.28,_narrow),Vector2(.418+.084*_narrow,.373),.271,2.49)
	else:
		var pos:=Vector3(-.346+.096*step,1.22-.036*step,-1.451+.207*step)
		if last:pos+=Vector3(.128,.036,.146)
		_shoot(pos,b,lerpf(31.2,44.4,_narrow),Vector2(lerpf(.561,.532,_narrow),.355),.244,2.43)

const PARKED:=Vector3(.698,.944,.148)
const WATER:=Vector3(.578,.924,-.963)
const STAND:=Vector3(.823,.0,-.622)
const NEAR:=Vector3(.691,.0,-.439)

# The lining has opened along the same diagonal as the close insert. Keep
# the narrow cut attached to the wrist, including while the fingers curl.
func _seam_point(row:int,width:float,lift:float)->Vector3:
	# Wrist-space heights sampled on the two palm meshes. The cloth is
	# convex over the thumb pad, then drops away towards the little finger.
	var high:=[.0174,.0193,.0199,.0204,.021,.0219,.023,.0241,.025,.025,.0249,.0239,.0222]
	var low:=[.016,.017,.018,.019,.02,.021,.0221,.0231,.0235,.0236,.0237,.0227,.0212]
	var t:=row/12.
	var x:float=low[row] if _q==0 else high[row]
	var sway:=.00051*sin(23.2*t)+.00027*sin(47.43*t)
	var y:=lerpf(-.078,-.034,t)-.705*(width+sway)
	var z:=lerpf(.026,-.018,t)-.705*(width+sway)
	return Vector3(x+lift+.0008+width*(.335*smoothstep(.72,.86,t)-.053),y,z)

func _scar_insert()->MeshInstance3D:
	var b:=preload("res://shots/cab_forge.gd").new(self,_q)
	var colors:=[Color("562023"),Color("bd5144"),Color("994139"),Color("283135")]
	var widths:=[.0,.00091,.00183,.00356,.00523]
	var heights:=[.00024,.00051,.00022,.00015,-.00053]
	for i in 12:
		var a:=pow(maxf(.023,sin(PI*i/12.)),.71)*(.921+.08*sin(i*4.39))
		var c:=pow(maxf(.023,sin(PI*(i+1.)/12.)),.71)*(.921+.08*sin((i+1.)*4.39))
		for s in [-1.,1.]:
			for j in 4:
				var v0:=_seam_point(i,s*a*widths[j],heights[j])
				var v1:=_seam_point(i+1,s*c*widths[j],heights[j])
				var v2:=_seam_point(i+1,s*c*widths[j+1],heights[j+1])
				var v3:=_seam_point(i,s*a*widths[j+1],heights[j+1])
				b.patch(v0,v1,v2,v3,X,colors[j],b.LIT if j in [1,2] else b.SOFT)
			if i%3==1:
				b.strip(_seam_point(i,s*.0046*a,.0002),_seam_point(i,s*.0029*a,.001),.00044,.0005,Color("826855"),b.SOFT)
	return b.build("Split seam",null,false)

# The weights only open up between contact poses, never on the prop.
func _hand(left:bool,target:Transform3D,curl:float,pole:Vector3,free:float)->void:
	other.grip(left,target,curl,pole)
	other.relaxed[0 if left else 1]=clampf(free,.0,1.)

func _command()->void:
	other.relaxed.fill(.0)
	other.rail=.0
	other.drink=.0
	hero.position=Vector3.ZERO
	hero.rotation.y=.0
	other.position=STAND
	other.rotation.y=2.041
	hero.charging=.0
	hero.weapon("none")
	if hero.face:hero.face.goggles(false)
	for actor in [hero,other]:
		actor.release_grip(true)
		actor.release_grip(false)
	_helmet.transform=TRAY
	_helmet.state(.0 if _id in ["awake","awake2"] else 1.,.0,.0,_t)
	_glass.transform=Transform3D(Basis.IDENTITY,WATER)
	if _optic:_optic.visible=false
	match _id:
		"awake","awake2":_waking()
		"helmet","water":_release()
		"kit":_armour()
		"breathe","cover","reply":_silence()
		_:_debrief()
	if _scar:
		_scar.visible=_id!="awake2"
		_scar.global_transform=_anchor(hero,"wrist_l")
		if hero.face:
			hero.face.tears=.0 if _id=="awake2" else .12

func _anchor(who:Node3D,what:String)->Transform3D:
	return who.global_transform*who.bones[what]

func _still(head:Vector3,lean:float,mood:String,eyes:Vector2,shut:float,mouth:float,breath:=3.44,yaw:=.0,from:String="",weight:=1.)->void:
	_act(hero,"sit",_breath(.94,breath),lean,head,Vector3(0,yaw,0),mood,shut,eyes,mouth,from,weight)

func _eyes()->Vector3:return hero.point("eyes")
func _commander()->Vector3:return other.point("eyes")
func _wear()->Transform3D:
	return _anchor(hero,"head")*Transform3D(Basis(X,-.007),Vector3(0.,.148,.001))

# Chair pads and helmet grips are world-space marks, independent of the
# sampled chest angle. The fingers catch the front edge of the cushion
# during the gasp, then release one side a little before the other.
func _brace(load:float,release:float=.0)->void:
	for i in 2:
		var s:=float(2*i-1)
		var clench:=clampf(load*(.92-.08*s),.0,1.)
		var curl:=.166+.331*clench-.059*release
		var basis:=Basis.from_euler(Vector3(-.143+.076*clench,.018*s,-s*(1.207+.081*clench)))
		var p:=Vector3(s*.316,.745+.004*clench,-.323-.006*clench)
		hero.grip(i==0,Transform3D(basis,p),curl,Vector3(s*.363,-1.,.573))

func _rest_hand(s:float)->Transform3D:
	var point:=Vector3(s*.243,.817+.004*s,-.078+.026*s)
	return other.global_transform*Transform3D(Basis.from_euler(Vector3(-1.29,-s*.162,.073*s)),point)

func _pole(s:float)->Vector3:
	return Vector3(.839,-.821,-.367) if s>0. else other.global_basis*Vector3(-.56,-.88,.621)

func _waking()->void:
	# The virtual camera and performers must match at any point on either
	# awakening, including a seek into the middle of the first blink.
	var sec:=3.15*_u
	var jerk:=_beat(.50,.984,1.88,sec)
	var shudder:=_beat(1.42,1.73,2.51,sec)
	var lean:=.132+.911*jerk+.226*shudder
	var open:=smoothstep(.506,.68,sec)
	var gulp:=_beat(.497,.847,1.713,sec)
	var blink:=maxf(1.-open,_beat(1.323,1.438,1.57,sec))
	var tilt:=.24*(1.-open)-.014+.067*jerk-.113*shudder
	var search:=_hold(1.51,1.639,1.981,2.134,sec)
	var attend:=smoothstep(2.46,2.617,sec)
	_brace(.76*gulp+.473*_beat(.849,1.18,2.051,sec)+.234*shudder+.09)
	var eyes:=Vector2(-.157*gulp+.41*search+.311*attend,.221*open-.582*search-.056*attend)
	_still(Vector3(tilt,-.071-.1*shudder,-.027-.043*jerk),lean,"fear",eyes,blink,.69*gulp+.29*shudder,2.35,.0,"alert",1.-.747*smoothstep(1.63,3.13,sec))
	_helmet.global_transform=_wear()
	var step:=smoothstep(1.32,2.84,sec)
	other.position=Vector3(1.26,0,-.697).lerp(NEAR,step)-Y*.018*sin(2.*PI*step)
	var c:=_helmet.global_transform
	var reach:=smoothstep(1.66,2.996,sec)
	var near:=smoothstep(1.86,2.887,sec)
	var grab:=smoothstep(2.942,3.125,sec)
	other.rail=1.621*smoothstep(2.237,2.848,sec)-.633*grab
	var l:=_rest_hand(-1.).interpolate_with(_carry(c,.0),reach)
	var r:=_rest_hand(1.).interpolate_with(_steady(c,.0),near)
	l.origin+=Vector3(.075,.135,.021)*sin(PI*reach)
	r.origin+=Vector3(.019,.074,-.035)*sin(PI*near)
	l.origin+=Y*.043*_beat(2.42,2.82,3.036,sec)
	r.origin-=Z*.035*_beat(2.36,2.683,2.93,sec)
	_hand(true,l,.206-.11*reach+.65*grab,_lift_pole(.0),_hold(1.63,2.05,2.56,2.956,sec))
	_hand(false,r,.21-.131*near+.12*smoothstep(2.825,3.053,sec),_support_pole(.0),_hold(1.85,2.176,2.445,2.861,sec))
	_act(other,"stand",_breath(),1.,Vector3(-.24+.087*reach,-.03,.0),Vector3(-.167*reach,.0,.0),"neutral",.0,Vector2(.15,-.42),.0)
	if sec<.52:
		# The first 0.52 seconds are subjective. Keep the lens just clear of
		# the visor; the ceiling panel above is all the player can make out.
		var wobble:=.0 if _reduce else .013*_osc(1.23)
		_shoot(Vector3(.0,1.345,-.426),Vector3(.013,2.412,-.308+wobble),52.,Vector2(.5,.5),.0,0.,.026,Vector3.FORWARD)
		return
	var draw:=smoothstep(.56,3.08,sec)
	var d:=lerpf(.828,1.873,draw)
	var pulse:=.0 if _reduce else -.033*gulp+.015*shudder
	var pos:=Vector3(-.113-.17*draw,1.346+.036*draw+pulse,-d)
	# Push clear of the eyes as the patient pitches toward the lens.
	pos.z-=.247*jerk
	var frame:=Vector2(.5+lerpf(.165,.112,_narrow)*draw,.427+.102*draw)
	_shoot(pos,_eyes(),lerpf(31.+3.*draw,49.,_narrow),frame,.322,1.82,.042*(1.-draw))

# A load-bearing insulated bail at the edge of the shell. The wrist can
# pivot about its axis while all four fingers stay wrapped around it.
const SHELL_HANDLE:=Vector3(.227,.235,-.052)
const RAIL_OFFSET:=Vector3(.012,.0,.003)
const SHELL_RIM:=Vector3(.135,.081,-.247)
const TRAY:=Transform3D(Basis(Vector3.UP,.744),PARKED)
const DOCK:=Vector3(1.008,0.,-.529)

func _fittings()->void:
	var f:=preload("res://shots/cab_forge.gd").new(self,_q)
	var metal:=Color("7d949e")
	var soft:=Color("182731")
	var trim:=Color("cc9148")
	for s in [-1.,1.]:
		var base:Vector3=SHELL_HANDLE+Z*.084*s
		f.box(base-Y*.061,Vector3(.083,.016,.044),soft,.004)
		f.box(base-Y*.03,Vector3(.024,.079,.03),metal,.004,f.METAL)
		f.pin(base-Z*.014*s,base+Z*.017*s,.017,metal,f.METAL,12)
		f.pin(base+Z*.017*s,base+Z*.019*s,.01,soft,f.SOFT)
		f.pin(base-Z*.023*s,base-Z*.017*s,.016,trim,f.METAL)
	f.pin(SHELL_HANDLE-Z*.072,SHELL_HANDLE+Z*.072,.0135,soft,f.SOFT,12)
	f.build("Insulated bail",_helmet)
	# The two runners sit on the existing stand. Rubber blocks catch the
	# lower ear housings, keeping the shell clear of the chair wiring.
	f.frame(PARKED,TRAY.basis)
	f.box(Vector3(-.024,-.133,-.018),Vector3(.49,.023,.236),metal,.008,f.METAL)
	for s in [-1.,1.]:
		var block:=Vector3(.193*s,-.111,-.049)
		f.box(block,Vector3(.089,.024,.117),soft,.006,f.SOFT)
		f.box(block-Z*.059,Vector3(.046,.006,.002),trim)
	f.build("Interface cradle")

func _carry(frame:Transform3D,lift:float)->Transform3D:
	var basis:=frame.basis*Basis(Y,PI*.5)*Basis(X,.362+.543*lift)*Basis(Z,-PI*.5)
	return Transform3D(basis,frame*SHELL_HANDLE-basis*RAIL_OFFSET)

func _steady(frame:Transform3D,lift:float)->Transform3D:
	var basis:=frame.basis*Basis(Y,1.904)*Basis(X,.578+.244*lift)
	return Transform3D(basis,frame*SHELL_RIM)

func _lift_pole(weight:float)->Vector3:
	return Vector3(.311,-.711,.913).lerp(Vector3(.422,-1.,-.589),weight)

func _support_pole(weight:float)->Vector3:
	return Vector3(.615,-.831,-.548).lerp(_pole(1.),smoothstep(.04,.86,weight))

func _undock(sec:float)->void:
	# Extract vertically before the low ear on the far side crosses the
	# hair. The forward hand lets go while the officer turns to the dock.
	var rise:=smoothstep(.094,.604,sec)
	var carry:=smoothstep(.406,1.24,sec)
	var lower:=smoothstep(.811,1.44,sec)
	var turn:=smoothstep(.831,1.317,sec)
	var clear:=smoothstep(.482,1.007,sec)
	var lift:=rise*(1.-lower)
	var out:=_wear()
	var dest:=out.origin.lerp(Vector3(.001,1.61,-.078),rise)
	dest.x=lerpf(dest.x,PARKED.x,carry)
	dest.z=lerpf(dest.z,PARKED.z,turn)
	dest.y=lerpf(dest.y,PARKED.y,lower)
	var reorient:=smoothstep(.455,.625,sec)
	var vertical:=out.origin+out.basis.y*((1.61-out.origin.y)*rise)
	dest=vertical.lerp(dest,reorient)
	var orient:=out.basis.slerp(Basis.IDENTITY,reorient).slerp(TRAY.basis,turn)
	_helmet.global_transform=Transform3D(orient,dest)
	_helmet.state(rise,.0,.0,_t)
	other.grip(true,_carry(_helmet.global_transform,lift),.746,_lift_pole(turn)+X*_beat(.72,.991,1.298,sec)*.911)
	var right:=_steady(_helmet.global_transform,rise).interpolate_with(_free_right(),clear)
	right.origin+=Vector3(-.099,-.029,-.103)*sin(clear*PI)
	_hand(false,right,.199+.026*clear,_support_pole(clear),_hold(.46,.633,.801,1.007,sec))
	var focus:=Vector2(.15-.103*turn,-.42+.506*rise-.682*turn)
	var aim:=Vector3(-.153+.183*rise-.359*lower,-.03+.083*turn,-.025*turn)
	var reach:=.167-.03*lift+.07*lower
	_act(other,"stand",_breath(3.15),1.,aim,Vector3(-reach,.0,.0),"neutral",_beat(.832,.91,1.026,sec),focus,_words("严峥"))

func _free_left()->Transform3D:return _carry(TRAY,.0)
func _free_right()->Transform3D:return Transform3D(Basis.from_euler(Vector3(.094,1.697,.054)),Vector3(.483,1.196,-.728))

func _release()->void:
	var second:=_id=="water"
	var sec:float=_u*(5.1 if second else 3.65)
	var follows:=smoothstep(.673,1.72,sec)
	var turn:=smoothstep(1.,2.31,sec)
	var flinch:=_beat(2.096,2.202,2.54,sec) if second else .0
	var glance:=smoothstep(3.619,4.4,sec) if second else .0
	var lock:=smoothstep(1.33,1.518,sec)
	var watch:=smoothstep(3.402,3.62,sec) if second else .0
	var clap:=.0
	if not second:
		for i in 3:clap=maxf(clap,_beat(-.033,.064,.21,sec-1.9-i*.57)/(i+1.))
	var lean:=.132+.066*sin(sec*4.18)+flinch*.16-.048*clap+.239*turn
	var tilt:=-.014+.303*follows+.024*turn-.27*glance-.123*flinch+.042*clap
	var head:=Vector3(tilt,-.071-.579*turn+.28*glance,-.027-.021*flinch)
	var eyes:=Vector2(.311+.438*lock-.376*watch,.165+.39*lock-1.265*watch)
	var lids:=maxf(.688*clap,_beat(2.071,2.147,2.26,sec) if second else _beat(.722,.814,.918,sec))
	_brace(.09+.363*flinch+.254*clap)
	var recover:=smoothstep(.0,.473,sec)
	var flat:=second and sec>1.06
	var blend:=smoothstep(1.06,2.67,sec) if flat else .747+.253*recover
	var gasp:=recover*(.043+.037*sin(sec*4.29))
	_act(hero,"sit",_breath(4.09,2.35),lean,head,Vector3(0.,-.056*turn,0.),"numb" if flat else "alert",lids,eyes,gasp,"alert" if flat else "fear",blend)
	other.rail=(.988+.633*smoothstep(1.434,1.507,sec))*(1.-smoothstep(1.536,1.759,sec))
	var pivot:=smoothstep(.583,1.122,sec)
	var back:=smoothstep(1.473,2.016,sec)
	other.position=NEAR.lerp(DOCK,pivot).lerp(STAND,back)
	other.rotation.y+=.271*pivot*(1.-back)
	other.position+=Vector3(.089,.0,-.069)*_beat(.618,.961,1.43,sec)
	other.position.z-=.064*_beat(.313,.633,.882,sec)
	if sec<1.44:_undock(sec)
	elif second:_transfer(sec)
	else:_applause(sec)
	if sec<1.61:
		var arc:=_beat(.018,.612,1.446,sec)
		var p:=_eyes()+Vector3(.074*follows,.135*arc-.082*follows,.0)
		var cam_pos:=Vector3(-.283-.132*follows,1.382+.145*follows,-1.873-.079*arc)
		_shoot(cam_pos,p,lerpf(34.,49.,_narrow),Vector2(lerpf(.665,.612,_narrow),.529),.322,1.82)
	elif not second:
		var hand:Vector3=other.point("hand_r")
		var p:=_commander().lerp(hand,.296)
		var pos:=Vector3(-.315-.184*_narrow,1.232,-1.74+.189*_narrow+.11*smoothstep(1.6,3.61,sec))
		_shoot(pos,p,lerpf(32.,47.,_narrow),Vector2(.37+.057*_narrow,.409),.506,2.38)

func _applause(sec:float)->void:
	# The return stroke gets shorter on each beat. The two palm surfaces
	# arrive together, then separate with a small lag in the elbows.
	var press:=.0
	var recoil:=.0
	for i in 3:
		var delta:=sec-1.9-.57*i
		press=maxf(press,_hold(-.238,-.007,.028,.256,delta))
		recoil+=_beat(.007,.081,.199,delta)
	var lift:=smoothstep(1.481,1.846,sec)
	var finish:=smoothstep(3.114,3.688,sec)
	var pitch:=.458+.041*press-.038*recoil
	var spread:=.155-.054*smoothstep(1.934,3.02,sec)
	for i in 2:
		var s:=float(i*2-1)
		var p:=Vector3(s*(spread*(1.-press)-.013),1.321+.027*press-.014*recoil,-.371+s*.021)
		var at:=Transform3D(Basis.from_euler(Vector3(pitch+.143*s,.185*s,-s*.036)),p)
		var start:=_free_left() if i==0 else _free_right()
		var target:=start.interpolate_with(other.global_transform*at,lift)
		target.origin+=Vector3(-.064,.087,.0)*sin(PI*lift)
		if i==0:target.origin+=Y*.039*_beat(1.44,1.577,1.822,sec)
		target=target.interpolate_with(_rest_hand(s),finish)
		var curl:=.746-.631*smoothstep(1.44,1.551,sec) if i==0 else .225-.11*lift
		var guide:=_lift_pole(1.).lerp(_pole(-1.),lift) if i==0 else _pole(1.)
		_hand(i==0,target,curl+finish*.109,guide,_hold(1.498,1.635,1.725,1.859,sec)+sin(PI*finish))
	var aim:=Vector3(-.329-.05*lift+.028*recoil,.053+.042*lift,-.025-.026*lift)
	var lean:=Vector3(-.237+.191*lift+.019*press,.041*lift,.0)
	_act(other,"stand",_breath(3.15),1.,aim,lean,"smile",_beat(2.147,2.234,2.351,sec),Vector2(.047+.166*lift,-.596+.308*lift),.0,"neutral",smoothstep(1.53,1.977,sec))

const CUP_OFFSET:=Vector3(.041,.017,.003)
const OFFERED:=Vector3(.291,1.122,-.58)

func _cup_path(amount:float)->Vector3:
	var t:=clampf(amount,0.,1.)
	var height:=smoothstep(.0,.85,t)
	var travel:=smoothstep(.089,1.,t)
	var p:=WATER.lerp(OFFERED,travel)
	p.y=lerpf(WATER.y,OFFERED.y,height)+.068*sin(height*PI)
	return p

func _cup_hold(center:Vector3,reach:float,squeeze:float)->Transform3D:
	# Roll the palm under the cup as the elbow straightens. The rim stays
	# level and visible above the index finger throughout the transfer.
	var r:=Basis(Y,2.024-.954*reach)*Basis(X,-.05-.167*reach)
	return Transform3D(r,center+r*(CUP_OFFSET+X*.039*(1.-squeeze)))

func _transfer(sec:float)->void:
	var pat:=_hold(1.53,2.138,2.22,2.772,sec)
	var fetch:=smoothstep(2.224,3.165,sec)
	var offer:=smoothstep(3.193,4.523,sec)
	other.drink=(1.36-.175*offer)*smoothstep(2.26,2.823,sec)
	var pick:=_beat(1.762,2.946,4.418,sec)
	other.position+=Vector3(-.136*pat+.044*pick,-.074*pick,.114*pat-.029*pick)
	var palm:Vector3=hero.point("shoulder_r")+Vector3(.066,.031,-.043)
	var after:=smoothstep(2.255,2.998,sec)
	var landing:=Transform3D(Basis(Y,1.688)*Basis(Z,-1.49),palm)
	var touch:=smoothstep(1.444,2.14,sec)
	var left:=_free_left().interpolate_with(landing,touch)
	left=left.interpolate_with(_rest_hand(-1.),after)
	left.origin+=Vector3(.0,.199,-.145)*sin(PI*touch)+Vector3(.0,.071,-.082)*sin(PI*after)
	left.origin.y+=.039*_beat(1.44,1.577,1.822,sec)
	var guide:=_lift_pole(1.).lerp(Vector3(.365,-.971,-.285),smoothstep(1.44,2.,sec))
	guide=guide.lerp(_pole(-1.),after)
	_hand(true,left,.746-.616*smoothstep(1.44,1.551,sec)+.081*after,guide,_hold(1.52,1.714,1.848,2.086,sec)+sin(PI*after))
	_glass.position=_cup_path(offer)
	var approach:=smoothstep(1.44,2.3,sec)
	var grip:=smoothstep(2.916,3.175,sec)
	var holding:=Vector3(.584,1.061,-.851).lerp(_glass.position,fetch)
	holding+=Vector3(.037,.024,-.047)*sin(PI*fetch)
	var right:=_free_right().interpolate_with(_cup_hold(holding,1.-offer,grip),approach)
	_hand(false,right,.225-.083*approach+.406*grip,_pole(1.),_hold(1.44,1.945,2.316,2.846,sec))
	var reveal:=smoothstep(1.44,1.984,sec)
	var lean:=.237-.156*reveal+.151*pat+.285*pick
	var look:=_hold(2.112,2.597,3.467,4.318,sec)
	var eye:=_hold(2.064,2.19,3.463,3.636,sec)
	var aim:=Vector3(-.329-.129*look,.053-.161*look,-.025+.061*reveal)
	_act(other,"stand",_breath(3.15),1.,aim,Vector3(-lean,.071*reveal-.173*look,.0),"hope",_beat(2.323,2.407,2.538,sec),Vector2(.047-.351*eye,-.496-.19*eye),_words("严峥"),"neutral",reveal)
	if sec<1.61:return
	var p:=_eyes().lerp(_commander(),.43)
	var pos:=Vector3(-.167-.546*offer,1.414+.174*offer,-2.034+.218*offer)
	if _narrow>.55:
		if sec<2.849:
			_shoot(Vector3(.029,1.349,-1.607),_eyes().lerp(palm,.524),42.,Vector2(.58,.354),.46,1.86)
		elif sec<3.71:
			_shoot(Vector3(-.166,1.387,-1.667),_glass.global_position+Y*.054,42.,Vector2(.512,.493),.264,2.3)
		else:
			# On a narrow screen, use his side of the exchange.
			_shoot(Vector3(-.418,1.348,-.752),_commander().lerp(_glass.global_position,.496),56.6,Vector2(.492,.437),.48,2.43)
	elif sec>2.529 and sec<3.805:
		var carry:=smoothstep(2.529,3.805,sec)
		var target:=_glass.global_position+Vector3(.017,.058,.0)
		var follow:=Vector3(-.077-.236*carry,1.247+.103*carry,-1.551+.069*carry)
		_shoot(follow,target,33.6,Vector2(.461+.037*carry,.431),.162,2.18)
	else:
		_shoot(pos,p,38.3,Vector2(.5,.406+.008*offer),.72,2.06)

func _armour()->void:
	# A cut on the movement bridges the standing change and the snap of the
	# goggles. The upper receiver then comes into frame under his right eye.
	var sec:=_t
	var dialogue:=maxf(0.,sec-_exchange.x)
	var reaction:=_beat(_exchange.y-.66,_exchange.y+.63,_exchange.z+.22,sec)
	var leave:=smoothstep(_exchange.z+2.22,_exchange.z+3.64,sec)
	hero.position=Vector3(-.24,0,-.976)
	other.position=Vector3(.932,0,-.192)
	# He glances back at the soldier before turning to the door. The left
	# sleeve catches the soldier's eye as he remembers the oil on Shao's arm.
	other.rotation.y=1.047-.48*leave
	var aside:=_beat(.02,.45,1.57,dialogue)
	var nod:=_beat(_exchange.z+.02,_exchange.z+.31,_exchange.z+.88,sec)
	var orders:=Vector3(-.084-.049*nod,.14-.31*aside-.42*leave,.029*reaction)
	_act(other,"stand",_breath(),1.,orders,Vector3(.0,-.079*aside,.0),"neutral",_blink(),Vector2(.03-.2*aside-.37*leave,-.11),_words("严峥"))
	if sec<1.758:
		hero.rotation.y=-.341
		var reach:=smoothstep(.097,1.114,sec)
		var lower:=smoothstep(1.276,1.821,sec)
		var c:=Vector3(.0,1.241,-.466).lerp(Vector3(.0,1.628,-.217),reach)
		c.z-=.127*sin(reach*PI)
		var target:=hero.global_transform*Transform3D(Basis(X,-.29*(1.-reach)),c)
		var seat:=_beat(1.056,1.129,1.294,sec)
		var head:=Vector3(-.247+.25*reach-.018*seat,.0,-.023)
		var shift:=Vector3(-.036,.0,.0)
		_act(hero,"stand",_breath(),1.,head,shift,"alert",_blink(),Vector2(.02,-.17),.0)
		var eye:=_anchor(hero,"head")*Transform3D(Basis.IDENTITY,Vector3(0,.105,-.182))
		var current:=target.interpolate_with(eye,smoothstep(.48,.97,reach))
		for side in [-1.,1.]:
			var hand:=current*Vector3((.184+.038*lower)*side,.0,.018)
			var rest:=hero.global_transform*Vector3(side*.279,1.145,-.298)
			var q:=current.basis*Basis.from_euler(Vector3(.064,-.169*side,.0))
			hero.grip(side<0,Transform3D(q,hand.lerp(rest,lower)),.4+.117*seat-.2*lower,hero.global_basis*Vector3(.54*side,-1.,.472))
		_act(hero,"stand",_breath(),1.,head,shift,"stern",maxf(_blink(),_beat(.62,.89,1.23,sec)),Vector2(.03,-.09),.0)
		_optic.visible=sec<1.122
		_optic.global_transform=current*Transform3D(Basis.IDENTITY,Vector3(0,-.105,.182))
		if hero.face:hero.face.goggles(not _optic.visible)
		var pos:=Vector3(.062,1.521,-2.037)
		_shoot(pos,_eyes()-Y*.077*(1.-reach),lerpf(37.,61.,_narrow),Vector2(.537,.416),.244,2.24)
	else:
		hero.weapon(_issued)
		hero.rotation.y=-.901+.168*_narrow
		if hero.face:hero.face.goggles(true)
		# The chamber is open at the cut. The left thumb moves to the
		# catch, the slide goes home on the sound cue, then the hand
		# clears the magazine and slides back under the front rail.
		var lift:=smoothstep(1.761,2.367,sec)
		var catch:=smoothstep(2.023,2.311,sec)*(1.-smoothstep(2.416,2.799,sec))
		var kick:=_beat(2.373,2.421,2.519,sec)
		hero.charging=1.-smoothstep(2.387,2.448,sec)
		var low:=smoothstep(.02,1.09,dialogue)
		var r:=Basis.from_euler(Vector3(.143+(.751+.073*_narrow)*lift-.91*low,-.043,-.162-.09*reaction))
		var p:=Vector3(.108+.031*lift,1.117+.103*lift+.009*kick-.094*low+.034*reaction,-.259-.065*lift-.059*low)
		var gun:=hero.global_transform*Transform3D(r,p)
		var rail:=Transform3D(Basis.from_euler(Vector3(-.22,-.38,1.23)),Vector3(-.009,.017,-.238))
		var tab:=Transform3D(Basis.from_euler(Vector3(.115,-.405,.143)),Vector3(-.044+.014*kick,.016,-.098))
		var press:=rail.interpolate_with(tab,catch)
		press.origin.x-=.074*sin(catch*PI)
		hero.grip(false,gun,1.,hero.global_basis*Vector3(.572,-1.,.511))
		hero.grip(true,gun*press,.856-.293*catch,hero.global_basis*Vector3(-.622,-1.,.347))
		var head:=Vector3(-.19+.149*lift-.246*reaction,.045-.32*low+.51*reaction,-.061+.029*reaction)
		_act(hero,"stand",_breath(),1.,head,Vector3(-.065,-.061*low,.0),"numb" if reaction>.33 else "stern",_blink()*low,Vector2(.24*low-.48*reaction,-.49*reaction),_words("周恪"))
		if sec>=_exchange.x:
			if sec>=_exchange.y-.29 and sec<_exchange.z-.01:
				var push:=smoothstep(_exchange.y-.29,_exchange.z,sec)
				_shoot(Vector3(.054+.073*push,1.63,-2.11+.149*push),_eyes()-Y*.09,lerpf(35.,64.,_narrow),Vector2(.485,.44),.097,1.95)
			else:
				var axis:=Vector3(.26+.125*leave,1.63,-1.32-.057*leave)
				_shoot(axis,_commander(),lerpf(32.,53.,_narrow),Vector2(.514,.367),.113,2.65)
			return
		var p_eye:=Vector3(.017-.126*lift+.167*_narrow,1.467-.048*lift,-2.331+.038*lift-.111*_narrow)
		_shoot(p_eye,_eyes()-Vector3(-.108,.142-.013*lift,.0),lerpf(35.2,61.,_narrow),Vector2(.528+.079*_narrow,.457),.353,2.76)

func _return_water(z:float)->void:
	# Reverse the same vertical lift onto the holder. Keep the wrist under
	# explicit control after the fingers disengage to avoid a pose snap.
	var offer:=1.-smoothstep(.052,.241,z)
	var pick:=_beat(.073,.204,.299,z)
	var home:=_cup_path(offer)
	_glass.position=home
	other.position=STAND+Vector3(.044*pick,-.074*pick,-.029*pick)
	var release:=smoothstep(.241,.267,z)
	other.drink=(1.36-.175*offer)*(1.-smoothstep(.272,.311,z))
	var target:=_cup_hold(home,1.-offer,1.-release).interpolate_with(_rest_hand(1.),smoothstep(.249,.301,z))
	target.origin.y+=.086*sin(PI*smoothstep(.249,.301,z))
	other.grip(false,target,.548-.356*release,_pole(1.))

func _master(phase:float)->void:
	# Keep both eyelines on either side of the same axis.
	var p:=Vector3(-.244-.162*phase,1.463,-2.22+.139*phase)
	var center:=_eyes().lerp(_commander(),.474)
	_shoot(p,center,31.4,Vector2(.484,.333),.62,1.65)

func _subject(phase:float,close:=.0)->void:
	var z:=clampf(phase,.0,1.)
	var pos:=Vector3(.259-.09*z,1.432-.10*z,-1.302+.161*z)
	pos.z+=.164*close
	var f:=lerpf(35.8,29.3,close)+19.*_narrow
	_shoot(pos,_eyes(),f,Vector2(lerpf(.618,.527,_narrow),.393),.207,2.67)

func _officer(phase:float,close:=.0)->void:
	var z:=clampf(phase,.0,1.)
	var origin:=Vector3(-.447+.245*z+.169*close,1.388+.18*z,-.945+.331*z)
	var f:=lerpf(34.8,30.3,close)+19.*_narrow
	_shoot(origin,_commander(),f,Vector2(lerpf(.409,.475,_narrow),.394+.042*close),.254,2.74)

func _debrief()->void:
	var u:=_u
	var mic:=_words("严峥")
	var voice:=_words("周恪")
	var breath:=_osc(.216)
	var look:=.93
	var stress:=.1
	var open:=.0
	var soft:=.0
	var show:=.0
	var side:=.0
	var assure:=.0
	var stunned:=.0
	var agree:=.0
	var ask:=.0
	var cue:=.0
	var gasping:=.0
	var face:="alert"
	var host:="neutral"
	var lift:float=.0
	var tx:float=.0
	# The eyes find the new mark before the chin catches up. An answer
	# has a single emphasis rather than a nod on every mouth shape.
	var mark:=.0
	var emphasis:=.0
	var check_chair:=.0
	var from:="alert"
	var host_from:="neutral"
	var weight:=1.
	var response:=1.
	match _id:
		"congratulate":
			look=.87-.75*_beat(.44,.66,.889,u)
			host="smile"
			stress=.12+.39*_beat(.414,.626,.997,u)
			gasping=.07+.034*_osc(.74)
			show=_beat(.143,.276,.407,u)
			cue=_beat(.764,.854,.987,u)
			ask=_beat(.451,.525,.601,u)
			host_from="hope"
			response=1.-smoothstep(.328,.418,u)
			mark=-.486*_hold(.432,.459,.59,.71,u)
			emphasis=_beat(.476,.508,.564,u)
			check_chair=_beat(.793,.865,.987,u)
		"subject":
			stress=.881-.21*u
			face="fear"
			host="hope"
			ask=_beat(.115,.345,.567,u)
			gasping=.027
			tx=.044*_osc(.56)
			mark=_beat(.025,.047,.273,u)
			emphasis=_beat(.045,.099,.235,u)
			weight=.26+.663*_hold(.0,.117,.394,.726,u)
		"explain":
			host="neutral"
			look=.98-.796*_beat(.285,.438,.568,u)
			stress=.51-.32*smoothstep(.0,.91,u)
			show=_beat(.046,.147,.264,u)+_beat(.66,.774,.896,u)
			face="sad"
			ask=_beat(.47,.511,.61,u)
			cue=_beat(.687,.754,.898,u)
			assure=_beat(.09,.19,.34,u)
			mark=-.327*_hold(.273,.294,.451,.516,u)
			emphasis=_beat(.455,.501,.558,u)
			weight=_hold(.082,.159,.518,.61,u)
		"doubt":
			face="fear"
			host="hope"
			ask=.51*_beat(.01,.187,.314,u)+_beat(.745,.858,1.,u)
			stress=.47+.37*ask
			tx=.061*_osc(.66)
			mark=-.338*_hold(.031,.073,.283,.38,u)+.484*_beat(.719,.751,.878,u)
			weight=smoothstep(.656,.774,u)
		"interfere":
			host="smile"
			assure=_beat(.285,.53,.858,u)
			face="numb"
			look=.98-.42*_beat(.23,.61,.85,u)
			show=_beat(.048,.185,.297,u)
			response=smoothstep(.696,.839,u)
			mark=-.427*_hold(.382,.414,.496,.611,u)
		"relief":
			face="hope"
			look=.83-.62*smoothstep(.577,.811,u)
			soft=smoothstep(.35,.87,u)
			host="hope"
			stress=.48-.456*soft
			open=_beat(.547,.683,.81,u)
			agree=_beat(.63,.784,.93,u)
			from="sad"
			weight=.848*smoothstep(.493,.793,u)
			mark=-.344*_hold(.539,.597,.747,.993,u)
		"orders":
			face="alert"
			look=.56+.37*smoothstep(.06,.27,u)
			host="stern"
			side=_beat(.124,.367,.578,u)
			show=side
			agree=_beat(.895,.935,.972,u)
			mark=.338*_hold(.127,.146,.499,.557,u)
			response=smoothstep(.0,.077,u)
		"report":
			stunned=smoothstep(.2,.411,u)
			look=.38+.33*_beat(.302,.452,.623,u)-.313*stunned
			stress=.26-.10*u
			face="numb"
			host="smile"
			show=.46*_beat(.309,.447,.588,u)+.71*_beat(.667,.712,.807,u)
			assure=_beat(.557,.734,.902,u)
			gasping=.027+.048*stunned
			lift=_beat(.062,.204,.298,u)
			_return_water(u)
			host_from="hope"
			response=smoothstep(.747,.837,u)
			mark=-.416*_hold(.173,.184,.261,.387,u)
	var cock:=-.086-.02*breath+.366*look-.141*agree+.068*ask-.136*stunned
	var angle:=-.053-.739*look+.046*breath+.026*soft
	var gaze:=Vector2(.162+.487*look+.044*_osc(.714)+.166*mark,.52*look-.246+.094*breath-.204*soft+.61*mark)
	var h:=Vector3(cock-.067*emphasis-.178*check_chair,angle+.061*emphasis,tx-.056*ask)
	var blink:=maxf(_blink(1.43),open)
	_brace(.017+.294*stress+.31*emphasis+.167*stunned,soft)
	if check_chair>0.:
		var tap:=_beat(.844,.893,.942,u)
		var touch:=Vector3(.316,.745,-.323)+Vector3(-.008,.046,-.036)*check_chair
		touch.y-=.018*tap
		hero.grip(false,Transform3D(Basis.from_euler(Vector3(-.143-.147*check_chair,.018,-1.207-.089*check_chair)),touch),.184+.286*tap,Vector3(.363,-1.,.573))
		gaze.y-=.53*check_chair
	# Clear the side bolsters before turning towards the officer.
	h.x+=.024*look
	_still(h,stress+.217*look,face,gaze,blink,maxf(voice,gasping),3.47,-.076*look,from,weight)
	# A relaxed wrist remains in the same IK chain when a gesture fades.
	# The report uses the right hand for the glass until it is back down.
	var wave:=maxf(show,cue)
	var rest:=_rest_hand(-1.)
	var palm:=Vector3(.477,1.238+.086*show,-.508-.043*show)
	palm=palm.lerp(Vector3(.529,.996,-.312),cue)
	palm=palm.lerp(Vector3(.884,1.271,-.159),side)
	var goal:=rest.origin.lerp(palm,wave)
	goal+=Vector3(-.052,-.032,.046)*sin(PI*wave)
	var turn:=Basis.from_euler(Vector3(-.182-.113*cue,.945+.685*side,.687-.36*cue))
	var gesture:=rest.basis.slerp(turn,smoothstep(.0,.804,wave))
	_hand(true,Transform3D(gesture,goal),.218-.103*wave+.031*assure,_pole(-1.),smoothstep(.0,.71,wave))
	if _id!="report":
		var right:=_rest_hand(1.)
		var answer:=.37*assure+.218*show
		right.origin+=Vector3(-.177,.251,-.09)*answer
		right.basis=right.basis.slerp(Basis.from_euler(Vector3(-.439,1.607,-.26)),answer)
		other.grip(false,right,.231-.115*answer,_pole(1.))
	var nod:=.041*_osc(.37)+.022*_osc(.173)
	var aim:=Vector3(-.358+.029*breath+nod+.044*assure+.084*lift-.067*cue,.061+.045*breath+.54*side,-.027-.045*assure)
	var lean:=Vector3(-.051-.143*assure-.316*lift,.025-.113*side+.207*lift,.0)
	var eyes:=Vector2(-.165+.051*breath-.417*side,-.14-.337*cue-.291*lift)
	_act(other,"stand",_breath(1.19,3.761),1.,aim,lean,host,_blink(3.14),eyes,mic,host_from,response)
	match _id:
		"congratulate":
			if u<.424:_officer(u/.424,.37)
			elif u<.681:_subject((u-.424)/.257)
			elif _narrow<.41:_master((u-.681)/.319)
			else:_officer((u-.681)/.319)
		"subject":
			if u>.462 and u<.648:_officer(.22,.46)
			else:_subject(u,.72)
		"explain":
			if u<.228:_officer(u/.228,.43)
			elif u<.435:
				if _narrow<.44:_master((u-.228)/.207)
				else:_subject((u-.228)/.207,.49)
			elif u<.6:_subject((u-.435)/.165,.51)
			elif u<.755:
				var p:=Vector3(-.183-.218*_narrow,1.261,1.302)
				var pos:=Vector3(-.287-.056*u-.139*_narrow,1.347,.312+.062*_narrow)
				_shoot(pos,p,lerpf(49.,72.,_narrow),Vector2(.488,.456),.0)
			else:_officer((u-.755)/.245,.82)
		"doubt":
			if u<.42:_subject(u/.42)
			elif u<.763:_officer(1.-(u-.42)/.343,.53)
			else:_subject((u-.763)/.237,1.)
		"interfere":
			if u<.324:_officer(u/.324,.05)
			elif u<.713:_subject((u-.324)/.389,.69)
			else:_officer((u-.713)/.287,.85)
		"relief":_subject(u,1.-u)
		"orders":
			if u<.197:_officer(u/.197)
			elif u<.556:
				var aim_at:=Vector3(1.649,1.48,.461)
				_shoot(Vector3(.061+.14*u,1.547,-.103),aim_at,lerpf(35.5,68.,_narrow),Vector2(.509,.448),.0)
			elif u<.855:_officer((u-.556)/.299,.654)
			else:_subject((u-.855)/.145,.15)
		"report":
			if u<.159:_officer(u/.159,.37)
			elif u<.34:_subject((u-.159)/.181,.51)
			elif u<.508:_officer((u-.34)/.168,.67)
			elif u<.65:
				if _narrow<.46:_master((u-.508)/.142)
				else:_subject((u-.508)/.142,.02)
			elif u<.774:_subject((u-.65)/.124,.93)
			else:_officer((u-.774)/.226,.89)
		_:_master(_u)

func _silence()->void:
	# Match the last frame of the silent push with the first of the downward
	# tilt. Only the eyes move at first. The spoken answer starts at 2.20s.
	var reply:=_id=="reply"
	var cover:=_id=="cover"
	var sec:=5.9*_u if reply else .0
	var now:=(_u*4. if _id=="breathe" else (4.+2.7*_u if cover else 8.25+sec))
	# The breath catches twice, then lengthens. The shoulders settle at
	# different speeds and the eyes drop before the tilt starts.
	var breath:=sin(now*3.77-.066*now*now)*exp(-.047*now)
	var draw:=_beat(.157,.784,1.716,now)+.644*_beat(1.958,2.454,3.874,now)
	var descend:=smoothstep(3.842,4.474,now) if not reply else .0
	var turn:=smoothstep(.416,1.936,sec)
	var recover:=smoothstep(.348,.812,sec)
	var twitch:=_beat(.218,.354,.497,sec)
	var answer:=_beat(2.138,2.537,2.966,sec)
	var still:=1.-smoothstep(1.637,2.171,sec)
	var refocus:=smoothstep(.332,.497,sec)
	var eyes:=Vector2(.043+.536*refocus-.318*descend,.11+.384*refocus-.751*descend)
	if not reply:
		eyes+=Vector2(.13,-.072)*_hold(1.117,1.236,1.474,1.616,now)
		eyes+=Vector2(-.377,-.59)*smoothstep(3.598,3.762,now)*(1.-descend)
		twitch=maxf(twitch,.37*_beat(2.386,2.479,2.622,now))
	var head:=Vector3(-.012+.029*breath*still+.357*turn-.068*answer,-.07-.753*turn,.012*breath*still-.014*answer)
	head+=Vector3(-.164,.047,-.011)*descend
	var mouth:=maxf(_words("周恪"),(.09+.064*breath+.083*draw)*(1.-recover))
	var drop:=smoothstep(.608,1.,_u) if cover else .0
	var read:=smoothstep(5.116,6.654,now) if not reply else .0
	var flinch:=_beat(5.689,5.967,6.348,now)
	var tilt:=Basis.from_euler(Vector3(-.183+.074*read,.046*read,1.28-.234*read))
	var left:=Vector3(-.315,.74+.033*read,-.329-.01*read)
	hero.grip(true,Transform3D(tilt,left),.163+.104*flinch-.063*read,Vector3(-.41,-1.,.524))
	if reply:
		hero.grip(false,Transform3D(Basis.from_euler(Vector3(-.25,.84,-.662)),Vector3(.124,.693,-.268)),.93,Vector3(.632,-1.,.47))
	else:
		var rot:=Basis.from_euler(Vector3(-.231,.717*drop,-1.16+.36*drop))
		var hand:=Vector3(.315,.74,-.329).lerp(Vector3(.191,.695,-.246),drop)
		hand.y+=.059*sin(drop*PI)
		hero.grip(false,Transform3D(rot,hand),.17+.48*drop,Vector3(.632,-1.,.47))
	var phase:=fposmod(now*.573-.0105*now*now,1.)
	var lean:=.11+.079*breath*still-.063*draw+.082*descend+.311*turn
	_act(hero,"sit",phase,lean,head,Vector3(.0,-.093*turn,.013*draw),"stern",twitch,eyes,mouth,"numb",.317*recover)
	_act(other,"stand",_breath(1.44),1.,Vector3(-.37,.08,-.05),Vector3(-.083,0.,0.),"smile",_blink(),Vector2(-.14,-.162),0.)
	if not reply:
		var toward:=1. if cover else smoothstep(.0,1.,_u)
		var down:=smoothstep(.024,1.,_u) if cover else .0
		var eye:=Vector3(.016-.038*toward,1.291+.044*toward,-1.118+.432*toward)
		eye=eye.lerp(Vector3(.018-.166*_narrow,1.281,-1.218),down)
		var a:=_eyes()
		var b:Vector3=hero.point("hand_l").lerp(hero.point("hand_r"),.302-.23*_narrow)
		var pos:=a.lerp(b,down)
		var lens:=lerpf(31.8-1.33*toward+19.*_narrow,27.6+25.*_narrow,down)
		_shoot(eye,pos,lens,Vector2(.5,.451+.044*down),.199,2.78)
	else:
		var drift:=smoothstep(.0,.96,_u)
		var eye:=Vector3(.056+.336*drift,1.327+.097*drift,-.982+.111*drift-.044*turn)
		_shoot(eye,_eyes(),lerpf(30.5,48.,_narrow),Vector2(.5+.079*turn*(1.-_narrow),.395),.171,2.68)
