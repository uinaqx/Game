## Two lifts on opposite sides of the crossing. Film owns dialogue and sound.
## Everything here, including the answering knock, can be sampled out of order.
extends Node3D
const Actor=preload("res://cast/operator.gd")
const Mate=preload("res://front/mate_kit.gd")
const Hand=preload("res://shots/relic_hand.gd")
const Kit=preload("res://shots/field_kit.gd")
const Lift=preload("res://shots/relay_cage.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const WRIST:=Vector3(-.034,0,.077)
const FIRST:=.60
const GAP:=.34
const REPLY:=1.40
const KNOCK:=Vector3(-.166,Lift.RAIL,Lift.DEPTH)
const ANSWER:=Vector3(.448,Lift.RAIL,Lift.DEPTH)

var _cam:Camera3D
var _quality:=1
var _reduced:=false
var _hero:Actor
var _mate:Actor
var _day:=false
var _marks:Array=[]
var _length:=0.
var _hand:Hand
var _other:Hand
var _ear:Node3D
var _signal:OmniLight3D
var _glass:Lift.Visor
var _cage:Lift
var _lens:Kit.Focus
var _t:=0.
var _aspect:=1.78
var _offer:=0.
var _study:=0.
var _doubt:=0.
var _avoid:=0.
var _listen:=0.
var _answer:=0.

func setup(camera:Camera3D,quality:int,reduced:bool,group:String)->void:
	_cam=camera
	_quality=clampi(quality,0,3)
	_reduced=reduced
	name=group
	_cam.keep_aspect=Camera3D.KEEP_HEIGHT
	_cam.near=.014
	_cam.far=400.
	_cam.h_offset=0.
	_cam.v_offset=0.
	_hero=Actor.new()
	add_child(_hero)
	_hero.setup("hero",2)
	_hero.position=Vector3(.534,.0,.015)
	_hero.rotation.y=2.19
	_mate=Actor.new()
	add_child(_mate)
	_mate.setup("guard",2)
	var kit:=Mate.new()
	kit.actor=_mate
	kit._dress()
	_mate.role="shao"
	_mate.position=Vector3(-.513,.0,.027)
	_mate.rotation.y=-2.67
	_hand=_glove(_hero)
	_other=_glove(_mate)
	for actor in [_hero,_mate]:
		var patch:=Kit.Footprint.new()
		add_child(patch)
		patch.build()
		patch.attach(actor,false)
	_ear=Kit.earbud(self)
	_signal=OmniLight3D.new()
	_signal.light_color=Color("65faff")
	_signal.omni_range=.113
	_signal.light_specular=.52
	_ear.add_child(_signal)
	_signal.position=Vector3(-.015,.006,.028)
	if _quality>0:
		_lens=Kit.Focus.new()
		add_child(_lens)
		_lens.build(_quality)

func configure(shot_id:String,gun:String,marks:Array,length:float)->void:
	_day=shot_id=="lift_up"
	_hero.weapon(gun)
	_mate.weapon("rifle")
	_hero.face._mat.set_shader_parameter("optic_rain",0. if _day else 1.)
	_hand.show_wound(1. if _day else 0.)
	_marks=marks.duplicate()
	_length=length
	if _cage:_cage.free()
	_cage=Lift.new()
	add_child(_cage)
	_cage.build(_cam,_day,_quality,_reduced)
	_glass=_cage.glasses() if _day else null

# A replacement left glove gives each finger its own three joints. Remove
# only the glove triangles from a private copy of this uniform's index buffer.
func _glove(actor:Actor)->Hand:
	var source:=actor._art.mesh
	var data:=source.surface_get_arrays(0)
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var keep:=PackedInt32Array()
	keep.resize(indices.size())
	var n:=0
	for i in range(0,indices.size(),3):
		var j:=int(uv[indices[i]].x+.01)
		if j>=5 and j<=8:continue
		keep[n]=indices[i]
		keep[n+1]=indices[i+1]
		keep[n+2]=indices[i+2]
		n+=3
	keep.resize(n)
	data[Mesh.ARRAY_INDEX]=keep
	var jacket:=ArrayMesh.new()
	jacket.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	jacket.custom_aabb=source.custom_aabb
	actor._art.mesh=jacket
	var glove:=Hand.new()
	add_child(glove)
	glove.setup("glove_l",_quality)
	glove.get_node("Cuff").visible=false
	return glove

func _line(i:int)->float:
	if _marks.is_empty():return _length*(i+.5)/6.
	return _marks[mini(i,_marks.size()-1)].x

func _ramp(a:float,b:float)->float:
	return smoothstep(a,b,_t)

func _hold(a:float,b:float,c:float,d:float)->float:
	return _ramp(a,b)-_ramp(c,d)

func _beat(when:float)->float:
	return _hold(when-.112,when,when+.016,when+.155)

# The crease between the last two knuckles lands on the polished rail.
# Solve in glove space before IK. The pinky is shorter, so the wrist
# rolls until BOTH proximal joints sit at the same height above the bar.
func _knock(glove:Hand,where:Vector3,when:float,amount:float,turn:float)->Transform3D:
	var tap:=_beat(when)+_beat(when+GAP)
	var curl:=Vector4(.46,.51,.55,.62).lerp(Vector4(.96,.975,.53,.49),amount)
	var present:=_offer if glove==_other else 0.
	curl=curl.lerp(Vector4(.79,.815,.84,.875),present)
	glove.fingers(curl,lerpf(.26,-.14,amount),Vector4.ZERO,Vector4(.04,.08,.40,.41)*amount)
	glove.thumb(Vector3(27.,72.,48.).lerp(Vector3(1.,57.,47.),amount).lerp(Vector3(-5.,52.,57.),present))
	glove._fingers[3][0].position.x=-.0306+.0027*amount
	var ring:Vector3=glove._fingers[2][0].transform*glove._fingers[2][1].position
	var little:Vector3=glove._fingers[3][0].transform*glove._fingers[3][1].position
	var theta:=.73-.21*tap
	var axes:=Basis(Y,turn)*Basis(-X,Vector3(0.,-cos(theta),sin(theta)),Vector3(0.,sin(theta),cos(theta)))
	var adjust:=Quaternion((axes*(little-ring)).normalized(),(axes*(little-ring)).slide(Y).normalized())
	axes=Basis(adjust)*axes
	var contact:=where+Y*(.0109+.074*(1.-tap))
	return Transform3D(axes,contact-axes*((ring+little)*.5))

func _pose(actor:Actor,hero:bool,speaker:String,mouth:float)->void:
	var glove:=_hand if hero else _other
	var phase:=fposmod(_t/(3.72 if hero else 4.09)+(.09 if hero else .61),1.)
	var breath:=sin(phase*TAU)
	var voice:=mouth if speaker==("周恪" if hero else "邵宁") else .0
	var talk:=voice*.034*sin(_t*6.)
	var hesitation:=_hold(_length-3.36,_length-2.77,_length-2.34,_length-1.99)
	var recognition:=_ramp(_length-.962,_length-.275)
	var sway:=0. if _reduced else .014*sin(_t*1.24)
	var low:=_listen if not hero else _answer
	var focus:=maxf(_listen,_answer)
	var glance:=maxf(focus,_study)
	var grip:=_knock(glove,ANSWER if hero else KNOCK,_length-REPLY if hero else FIRST,low,-.35 if hero else .29)
	var elbow:=Vector3(.69,-.98,-.45) if hero else Vector3(.22,-.97,-.51)
	var rest:=Vector3(.788,1.023,.233) if hero else Vector3(-.165,1.014,.152)
	rest.y+=.013*breath
	var wrist:=Transform3D(Basis(-X,-Y,Z)*Basis(X,.628),rest).interpolate_with(grip,low)
	# Clear the near lip with a bent elbow before letting the wrist fall.
	wrist.origin+=Y*(.131*sin(low*PI))
	var gun:=Vector3(.276 if hero else .303,1.106+.01*breath,-.23 if hero else -.071)
	var aim:=Vector3((-1.28 if hero else -1.44)+.026*breath,-.19,-.28)
	var mood:="neutral"
	if hero:
		actor.chest_turn=Vector3(.061-.049*_study-.053*hesitation,-.01+.121*_study+.073*_avoid,sway)
		actor.head_turn=Vector3(-.13-.34*glance+.035*breath+talk-.088*hesitation,-.47+.21*glance+1.03*_avoid-.105*recognition,-.034-.047*_doubt)
		actor.gaze=Vector2(.68-1.49*_avoid,-.33-.58*glance)
		mood="sad" if _day or _t>_line(3) else "stern"
	else:
		actor.chest_turn=Vector3(-.083-.054*glance,.168+.074*_offer,-.034+sway)
		var nod:=_hold(_line(3)+.05,_line(3)+.32,_line(3)+.44,_line(3)+1.14)
		actor.head_turn=Vector3(.025-.346*glance+talk-.09*nod+.021*breath,.646-.226*glance-.084*_offer,.032+.058*_doubt-.06*recognition)
		actor.gaze=Vector2(-.674+.36*glance,-.09-.69*glance)
		mood="hope" if recognition>.35 else ("sad" if _doubt>.2 else "neutral")
		if not _day:
			var far:=_hold(_line(3)+1.343,_line(3)+2.375,_line(4)-.12,_line(4)+.647)
			actor.head_turn+=Vector3(-.19,-.356,.043)*far
			actor.gaze+=Vector2(.883,-.674)*far
		if _day:
			var gathered:=_hold(1.244,1.55,1.696,2.26)
			wrist.origin+=Vector3(-.132,.057,.036)*gathered
			var closer:=_hold(_line(2)+.3,_line(2)+1.51,_line(3)+2.59,_line(4))
			var offer_pos:=Vector3(-.219+.062*closer,1.322+.048*closer+.012*breath,.329+.012*closer)
			var tip:=Basis.from_euler(Vector3(-.197-.067*closer,.535+.182*closer,.051*breath))
			wrist=wrist.interpolate_with(Transform3D(tip*Basis(Z,-1.07),offer_pos),_offer)
			elbow.z-=.37*_offer
	var root:=actor.global_transform
	actor.grip(false,root*Transform3D(Basis.from_euler(aim),gun),.94,root.basis*Vector3(.38,-.8,.83))
	actor.grip(true,Transform3D(wrist.basis,wrist.origin-wrist.basis*WRIST),.7,elbow)
	actor.pose("stand",phase,1.,.0,voice)
	var beat:=fposmod(_t+(.46 if hero else 1.65),3.95 if hero else 4.35)
	var blink:=smoothstep(.31,.37,beat)-smoothstep(.41,.546,beat)
	var bow:=_ramp(_length-.893,_length-.797)-_ramp(_length-.723,_length-.544)
	if not hero:blink=maxf(blink,bow)
	actor.face.act(mood,_t,voice,maxf(blink,.082+.174*_doubt),actor.gaze)
	if not hero and not _day:
		# He reaches the funny part of the memory, then stops smiling.
		var soft:=_hold(_line(1)+1.31,_line(1)+3.22,_line(2)+.38,_line(3)-.07)
		if soft>0.:
			var expression:Vector4=actor.face._features
			expression.z+=.64*soft
			expression.w+=.16*soft
			actor.face._mat.set_shader_parameter("expression",expression)
			actor.face._features=expression
	glove.global_transform=Transform3D(wrist.basis,actor.point("wrist_l"))
	if hero:
		_ear.global_transform=root*actor.bones.head*Transform3D(Basis(Y,-PI*.5),Vector3(-.204,.089,.003))
		_signal.light_energy=(.188 if not _day else .728)+(.0 if _reduced else .09*sin(_t*4.25))
	elif _glass:
		var rack:=Transform3D(Basis.from_euler(Vector3(.03,.155,-1.466)),Vector3(-.289,.856,.26))
		var held:=glove.global_transform*Transform3D(Basis(Z,1.07),Vector3(.127,.173,.041))
		_glass.global_transform=rack.interpolate_with(held,_ramp(1.538,1.853))
		_glass.settle(_t,_offer,_reduced)

func _frame(eye:Vector3,target:Vector3,span:float,safe:float,pivot:=.44,blur:=.7,depth:=.0)->void:
	var h:=maxf(span,safe/_aspect)
	var d:=eye.distance_to(target)
	var dist:=maxf(.73*h,d*pow(h/span,.40))
	var axes:=Basis.looking_at(target-eye,Y)
	_cam.global_transform=Transform3D(axes,target+axes.z*dist+axes.y*((pivot-.5)*h))
	_cam.fov=rad_to_deg(2.*atan2(.5*h,dist))
	if _lens:_lens.pull(_cam,dist+depth+maxf(.056,.25*span),span,blur)

# Captions cover the bottom fifth. Keep the eye line upstage of them even
# in a narrow viewport. Distant subjects share the same axis on every cut.
func _portrait(hero:bool,at:float,study:=false)->void:
	var who:=_hero if hero else _mate
	var side:=-1. if hero else 1.
	var move:=.42 if _reduced else _ramp(at,at+4.35)
	var eye:=who.point("eyes")
	var narrow:=1.-smoothstep(.65,1.19,_aspect)
	var anchor:=eye+X*side*(.133 if study else .064)-Y*(.053 if study else .026)
	if not study:
		var center:=who.point("head")+Y*.072+X*side*.014
		anchor=anchor.lerp(center,.86*narrow)
	var span:=.868-.077*move if study else .739-.086*move
	var width:=.912 if study else .636
	var angle:=.452+.104*move if study else .767+.14*move
	var offset:=Vector3(side*angle,.086-.074*move,.957)
	if hero and not study:
		# His gaze goes past the cab, leaving the transducer exposed.
		offset=Vector3(-.403-.093*move,.061,.976)
	_frame(anchor+offset,anchor,span,width,.49,1.18)

func _pair(u:float,wide:=false)->void:
	var track:=.0 if _reduced else smoothstep(.0,1.,u)
	var x:=.192-.427*track
	var h:=1.51-.133*track
	if wide:
		x=-.526+.302*track
		h=1.775-.23*track
	var target:=Vector3(.0,1.379,.01)
	if wide:target.y=1.266
	_frame(Vector3(x,h,2.56),target,1.826 if wide else 1.371,1.905,.486,.68,.185)

func _camera(u:float)->void:
	var back:=_length-_t
	if _t<1.278 or (back<1.86 and back>.625):
		var first:=_t<1.278
		var center:=(KNOCK if first else ANSWER)+Vector3(0.,.083,-.025)
		var drift:=.0 if _reduced else .065*(_t if first else 1.86-back)
		var side:=1. if first else -1.
		_frame(center+Vector3((.265-drift)*side,.136,.451),center,.244,.302,.443,1.39)
	elif back<=.625:
		_portrait(false,_length-3.61)
	elif not _day:
		if _t<_line(1)-.1:_pair(u,true)
		elif _t<_line(2)-.064:_portrait(false,_line(1))
		elif _t<_line(3):_portrait(true,_line(2))
		elif _t<_line(4)-.11:_portrait(false,_line(3))
		else:_pair(u)
	elif _t<2.41:
		_pair(u,true)
	elif _t<_line(1)-.428 or (_t>=_line(2)+1.037 and _t<_line(3)+.215):
		var close_read:=_t>_line(2)
		var focus:=_glass.global_position
		var slide:=.0 if _reduced else .113*_ramp(2.41,_line(1))
		var offset:=Vector3(.39,.113,.637) if close_read else Vector3(.386-slide,.142,.65)
		_frame(focus+offset,focus,.279 if close_read else .325,.448,.431,1.38)
	elif _t<_line(2):
		_portrait(true,_line(1),true)
	elif _t<_line(3):
		_pair(u)
	elif _t<_line(4):
		_portrait(true,_line(3),true)
	elif _t<_line(5)-.08:
		_portrait(false,_line(4))
	elif back>3.64:
		_portrait(true,_line(5))
	else:
		_pair(u)

func frame(shot_id:String,elapsed:float,normalised:float,speaker:String,mouth:float)->void:
	if not _cage:configure(shot_id,"rifle",[],maxf(4.,elapsed/maxf(normalised,.001)))
	_t=elapsed
	_aspect=clampf(_cam.get_viewport().get_visible_rect().size.aspect(),.31,3.)
	_listen=_hold(-.313,.447,1.055,1.574)
	_answer=_hold(_length-2.105,_length-1.643,_length-.862,_length-.301)
	_doubt=_ramp(_line(3)-.52,_line(3)+.52)
	if _day:
		_offer=_hold(1.57,2.35,_line(4)+.28,_line(4)+1.28)
		_study=_hold(1.79,2.49,_line(4),_line(4)+.61)
		_avoid=_hold(_line(4)+.02,_line(4)+.74,_line(5)+.276,_line(5)+1.49)
	else:
		_offer=.0
		_study=.0
		_avoid=.31*_hold(_line(2)-.18,_line(2)+.29,_line(3),_line(3)+.48)
	_pose(_mate,false,speaker,mouth)
	_pose(_hero,true,speaker,mouth)
	_cage.seek(_t,normalised)
	var tapping:=_hand if _answer>0. else _other
	_cage.touch(tapping._fingers[2][1].global_position)
	_camera(normalised)
