## Explicitly sampled, metre-scale performance curves. All limb targets here
## are hip-relative. The operator rig clamps reach and solves the joints.
extends RefCounted

const Drag=preload("res://cast/drag_motion.gd")
const Stride=preload("res://cast/op_stride.gd")
const RIGHT:=Vector3.RIGHT
const UP:=Vector3.UP
const FORWARD:=Vector3.FORWARD
const HALF:=PI*.5
const STAND:=.955
const POLAR:=Vector3(0.,.93,0.)
const Sight=preload("res://cast/op_sight.gd")
const ATLAS:=Vector3(0.,.607,-.016)
# Optical centre of the square right socket, located behind the visor.
const DOMINANT:=Vector3(.068,.105,-.1505)
const EYE_LINE:=Vector3(0.,DOMINANT.y,DOMINANT.z)
const SUPPORT:=Vector3(-.019,-.017,-.027)

var hip:=POLAR
var rotation:=Basis.IDENTITY
var gait:=Stride.new()
var pelvis:=Basis.IDENTITY
var knees:Array[Vector3]=[Vector3(-.195,0,-1),Vector3(.195,0,-1)]
var compression:=.0
var character_scale:=1.
var chest:=Basis.IDENTITY
var head:=Basis.IDENTITY
var head_shift:=Vector3.ZERO
var mood:="neutral"
var mag:=Transform3D.IDENTITY
var slide:=Transform3D.IDENTITY
var feet:Array[Transform3D]=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var hands:Array[Transform3D]=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var poles:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var curls:=[.0,.0]
var _p:=.0
var _a:=.0
# The gait and stunt library keys off the grip family. Keep the exact
# model separately for the mechanical action and support-hand anchors.
var _weapon:=""
var _model:=""
var bolt_hand:=.0
var rapid_fire:=false
var _role:=""
var _pitch:=.0
var _field:=false
var _breath:=.0
var _action:=""
var drag_step:=1.
var travel:=Vector2.ZERO
var travel_time:=.0
var shield:=false
var live_ammo:=false
var empty:=false
var banked:=.0
var mount:=1.

func _rot(x:float=0.,y:float=0.,z:float=0.)->Basis:
	return Basis.from_euler(Vector3(x,y,z))

func _pulse(a:float,b:float,c:float)->float:
	return smoothstep(a,b,_p)*(1.-smoothstep(b,c,_p))

func _pose(i:int,pos:Vector3,rot:Basis,curl:float=.15)->void:
	hands[i]=Transform3D(rot,pos)
	curls[i]=curl

func _both(pos:Vector3,rot:Basis,l:Vector3,lc:float=.9)->void:
	_pose(1,pos,rot,1.)
	_pose(0,pos+rot*l,rot*_rot(-.22,0,1.23),lc)

func _foot(i:int,pos:Vector3,x:float=0.,y:float=0.,z:float=0.)->void:
	feet[i]=Transform3D(_rot(x,y,z),pos)

func _ground(w:float,d:float)->void:
	_foot(0,Vector3(-w,.084-hip.y,-d),0,.10)
	_foot(1,Vector3(w,.084-hip.y,d),0,-.18)

func _rest()->void:
	hip=Vector3(0.,(STAND if not _field else .919)+.0025*_breath,0.)
	rotation=Basis.IDENTITY
	head_shift=Vector3.ZERO
	mag=Transform3D.IDENTITY
	slide=Transform3D.IDENTITY
	bolt_hand=.0
	var twist:=-.182 if _field else .016
	chest=_rot((-.115 if _field else -.018)+.009*_breath,twist)
	head=_rot(_pitch+.021*_breath,.024*cos(TAU*_p))
	_ground(.159 if _field else .118,.104 if _field else .026)
	mood="alert" if _field else "neutral"
	for i in 2:
		var s:=float(i*2-1)
		if _field:
			poles[i]=Vector3(s*.61,-.79,.53)
			_pose(i,Vector3(s*.293,-.144+.003*_breath,-.146),_rot(-1.37,-s*.12,s*.03),.43)
		else:
			# The forearms hang almost vertically with a little elbow flex.
			# The torso breathes first and the hands follow on opposite arcs.
			var wave:=sin(TAU*_p-.31*s) if _action in ["stand","idle"] else .0
			var rest:=Vector3(s*.222+.003*wave,-.171+.004*s+.005*wave,-.057+.013*s+.006*wave)
			poles[i]=Vector3(s*.138,-.47,.93)
			_pose(i,rest,_rot(-1.385+.041*s+.025*wave,-s*.156,s*.042),.208+.027*s)
	if _weapon=="knife":
		_pose(1,Vector3(.301,.087,-.305),_rot(-.875,-.15,-.33),1.)
		_pose(0,Vector3(-.24,.299,-.377),_rot(.011,-.39,.136),.41)
	elif _weapon in ["rifle","pistol"] and _action not in ["aim","shoot","hesitate","reload","cover"]:
		_fire(.0,.0,.0)

func _brace(gun:Transform3D)->void:
	hands[1]=gun
	curls[1]=1.
	if _weapon=="rifle":
		hands[0]=gun*_under_rail()
		curls[0]=.845
	else:
		hands[0]=gun*Transform3D(_rot(-.075,-.41,.157),SUPPORT)
		curls[0]=.925

# Normalized independently of game time so replay and direct seeks produce
# identical contacts. The bolt rotates around the bore before translating.
func _cycle(t:float)->void:
	if _model=="shotgun":
		var stroke:=smoothstep(.25,.48,t)*(1.-smoothstep(.53,.78,t))
		slide.origin=Vector3.BACK*(.066*stroke)
	elif _model=="sniper":
		bolt_hand=smoothstep(.2,.30,t)*(1.-smoothstep(.76,.88,t))
		var lift:=smoothstep(.30,.38,t)*(1.-smoothstep(.67,.76,t))
		var pull:=smoothstep(.38,.48,t)*(1.-smoothstep(.53,.67,t))
		var turn:=Basis(Vector3.BACK,.847*lift)
		var axle:=Vector3(.0,.069,.0)
		slide=Transform3D(turn,axle-turn*axle+Vector3.BACK*(.084*pull))

func lever_grip()->Transform3D:
	var knob:=slide*Sight.KNOB
	var grab:=Transform3D(_rot(.65,.07,-.70),knob)
	var contact:=Transform3D.IDENTITY.interpolate_with(grab,bolt_hand)
	contact.origin.x+=.045*sin(bolt_hand*PI)
	return hands[1]*contact

func _fire(raise_gun:float,kick:float,remember:float)->void:
	var rifle:=_weapon=="rifle"
	var h:=raise_gun
	var p:=_pitch*h
	var axis:=_rot(p)
	var grip:=Sight.grip(_model,p,mount)
	var left:=(1.-mount)*.5
	var loose:=1.-smoothstep(.65,1.,_a) if _action in ["aim","shoot"] and _role=="hero" else .0
	kick*=1.+.183*loose
	var delayed:=_pulse(.072,.31,.87) if _action=="shoot" else .0
	if _action=="shoot" and not rapid_fire and _model in ["sniper","shotgun"]:
		delayed=_pulse(.046,.139,.42)
	var bolt:=_pulse(.0,.104,.39) if _action=="shoot" else .0
	var low:Transform3D
	var rise:=_rot((.064 if rifle else .203)*kick-.32*remember,.009*kick-.135*remember,.033*kick-.061*remember)
	# Lift off the cheek pad to clear the handle, keeping the butt planted
	# while the support wrist cants the stock and the right elbow folds.
	var work:=.0
	if _action=="shoot" and _model=="sniper" and not rapid_fire:
		work=smoothstep(.14,.32,_p)*(1.-smoothstep(.70,.92,_p))
		rise=rise*_rot(.056*work,-.039*work,.31*work)
	var barrel:=axis*rise
	var hand:=grip
	# Rotate the carbine around its butt, allowing a short rearward
	# compression. The pistol rotates around the wrist below its bore.
	if rifle:
		hand+=axis*Sight.BUTT-barrel*Sight.BUTT
		hand+=axis*Vector3(.004*kick,-.064*remember,.017*kick+.009*delayed)
		low=Transform3D(_rot(-.532+.012*_breath,.412,-.108),Vector3(.155,.287+.006*_breath,-.371))
		if _model in ["sniper","shotgun"]:
			# Special bursts bypass the manual cycle between their rounds.
			if _action=="shoot" and not rapid_fire:_cycle(_p)
		else:slide.origin=Vector3(.0,.0,.044*bolt)
		poles[1]=Vector3(.72,-.91,.75)
		poles[0]=Vector3(-.317,-1.,.228)
	else:
		hand+=axis*Vector3(-.003*kick,.029*kick-.103*remember,.039*kick+.016*delayed)
		low=Transform3D(_rot(-.463+.01*_breath,.095,-.055),Vector3(.103,.242+.006*_breath,-.426))
		slide.origin=Vector3(.0,.0,.039*bolt)
		poles[1]=Vector3(.714,-.73,.219)
		poles[0]=Vector3(-.648,-.91,.209)
	_brace(low.interpolate_with(Transform3D(barrel,hand),h))
	if h<=.001:return
	# The rifle butt rides on the shoulder strap. Let the shoulder
	# roll slightly under the pad through steep pitch changes.
	var torso:=Sight.lean(p)
	if rifle:
		var tuck:=-.051*p-.028*minf(.0,p)
		torso=torso*_rot(tuck)*_rot(-.199,-.461,.036)
	else:torso=torso*_rot(-.193,-.143,-.023)
	# Retain the right trigger hand and the left hand on the fore-end.
	# Roll the upper body, move the stock across and acquire the optic
	# with the other eye. No scaling or mirroring of the loaded weapon.
	if left>.0:
		torso=_rot(.0,.0,.167*left)*torso
		poles[1]+=Vector3(-.19,-.13,.0)*left
		poles[0]+=Vector3(-.23,.07,.0)*left
	if work>.0:
		torso=axis*_rot(.0,.0,-.116*work)*axis.inverse()*torso
		poles[1]=poles[1].lerp(Vector3(.143,-1.,.228),work)
	var gaze:=axis*(_rot(-.169,-.178*mount,-.481*mount) if rifle else _rot(-.034,-.022*mount,-.086*mount))
	var eye:=grip+axis*(Sight.OPTIC if rifle else Vector3(.0,.089,.38))
	if work>.0:
		gaze=gaze*_rot(.02*work,.061*work,.31*mount*work)
		eye+=axis*Vector3(-.087*mount,.056,.03)*work
	var cheek:=eye-torso*ATLAS-gaze*(DOMINANT*Vector3(mount,1.,1.))
	var lock_on:=smoothstep(.0,1.,h)
	chest=chest.slerp(torso*_rot(.036*delayed,.019*delayed,.013*kick),lock_on)
	head=head.slerp(gaze*_rot(.033*delayed,-.14*remember,.13*remember),lock_on)
	head_shift=cheek*lock_on
	if loose>.0:
		# The same bore line with a looser stance and no cheek weld.
		head_shift=head_shift.lerp(Vector3(.0,-.003,-.016),loose)
		head=head.slerp(axis*_rot(-.093,-.027,-.044),loose)
		poles[1]=poles[1].lerp(Vector3(.437,-1.,.58),loose)
	mood="stern" if h>.78 else mood

func _mag_pivot()->Vector3:
	return Vector3(.0,-.083,-.113) if _weapon=="rifle" else Vector3(.0,-.071,.01)

func _mag_belt()->Transform3D:
	return Transform3D(_rot(-.109,.077,-.171),Vector3(-.188,.072,-.193))

func _mag_grip()->Transform3D:
	if _model=="lmg":return Transform3D(_rot(-.059,-.16,.04),Vector3(-.082,.002,-.007))
	return Transform3D(_rot(-.113,-.493,.058),Vector3(-.003,-.003,-.007))

func _holding_mag()->bool:
	return live_ammo and _weapon in ["rifle","pistol"] and banked>=.22 and banked<.716 and _action in ["dodge","slide","guard","parry","hurt"]

## Resolve after blending. An interrupted reload keeps the actual magazine
## in the support hand, including on the first frames after resuming.
func ammo_pose()->void:
	if not live_ammo or _weapon not in ["rifle","pistol"]:return
	if _holding_mag() or (_action=="reload" and _p>=.22 and _p<.714):
		var held:=hands[1].affine_inverse()*hands[0]*_mag_grip().affine_inverse()
		mag=held*Transform3D(Basis.IDENTITY,-_mag_pivot())
	if empty and _action!="reload" and _model not in ["sniper","shotgun"]:
		var back:=.044 if _weapon=="rifle" else .039
		var open:=smoothstep(.0,.104,_p) if _action=="shoot" else 1.
		slide.origin.z=back*open

func _reload()->void:
	_fire(1.,0.,0.)
	var rifle:=_weapon=="rifle"
	var inspect:=smoothstep(.0,.219,_p)*(1.-smoothstep(.842,1.,_p))
	var work:=Transform3D(_rot(.482,-.053,-.57),Vector3(.248,.483,-.409))
	if not rifle:work=Transform3D(_rot(.532,-.19,-.43),Vector3(.236,.48,-.458))
	var settle:=_pulse(.171,.447,.659)
	var press:=_pulse(.663,.718,.801)
	work.origin+=Vector3(-.008,-.029,.016)*settle+Vector3(.013,.024,-.009)*press
	work.basis=work.basis*_rot(.047*settle+.033*press,-.083*settle,-.061*press)
	var gun:=hands[1].interpolate_with(work,inspect)
	_brace(gun)
	chest=chest.slerp(_rot(-.176,-.181,.024),inspect)
	head=head.slerp(_rot(-.167-.078*settle,-.127+.14*settle,-.082),inspect)
	head_shift=head_shift.lerp(Vector3(.016,-.007,-.02),inspect)
	poles[0]=Vector3(-.749,-.91,.36)

	# Pull straight out of the well, then turn to the belt. A single
	# magazine bone is reused while the hand covers the pouch opening.
	var pivot:=_mag_pivot()
	var travel_axis:=Vector3(.0,-.088,-.011) if rifle else Vector3(.0,-.107,.018)
	if _model=="lmg":travel_axis=Vector3(.029,-.128,-.011)
	var pull:=smoothstep(.22,.304,_p)*(1.-smoothstep(.622,.716,_p))
	var exchange:=smoothstep(.304,.45,_p)*(1.-smoothstep(.488,.627,_p))
	var belt:=_mag_belt()
	var hold:=gun*Transform3D(Basis.IDENTITY,pivot+travel_axis*pull)
	hold=hold.interpolate_with(belt,exchange)
	hold.origin+=Vector3(-.067,.006,-.069)*(4.*exchange*(1.-exchange))
	mag=gun.affine_inverse()*hold*Transform3D(Basis.IDENTITY,-pivot)
	var seat:=smoothstep(.017,.176,_p)
	var grab:=hold*_mag_grip()
	var support:=hands[0]
	hands[0]=support.interpolate_with(grab,seat)
	curls[0]=lerpf(curls[0],.94,seat)-.39*_pulse(.012,.079,.161)-.217*_pulse(.418,.467,.503)

	if _model in ["sniper","shotgun"]:
		# Seat the box, then reacquire the fore-end before cycling.
		var return_grip:=smoothstep(.717,.81,_p)
		_cycle(inverse_lerp(.76,1.,_p))
		hands[0]=hands[0].interpolate_with(gun*_under_rail(),return_grip)
		hands[0].origin+=gun.basis*Vector3(-.069*_pulse(.717,.76,.81),.0,.0)
		curls[0]-=.35*_pulse(.717,.76,.81)
		return

	if live_ammo and not empty:
		# A round remains in the chamber. Seat the replacement with a
		# short tap and return directly to the supporting grip.
		var release_mag:=smoothstep(.771,.946,_p)
		var tap:=_pulse(.716,.742,.762)
		hands[0].origin+=gun.basis*Vector3(.0,-.036*tap,.0)
		hands[0]=hands[0].interpolate_with(support,release_mag)
		hands[0].origin+=gun.basis*Vector3(-.073*_pulse(.773,.861,.944),.0,.0)
		curls[0]-=.315*_pulse(.715,.815,.916)
		return

	# Thumb the left-side bolt catch or roll the palm over the pistol
	# slide. The hand peels away laterally before the two hands rejoin.
	var clear:=smoothstep(.715,.812,_p)
	var release:=smoothstep(.862,.974,_p)
	var cycle:=_pulse(.78,.859,.928)
	var control:=Transform3D(_rot(.115,-.405,.143),Vector3(-.044,.016,-.098))
	if not rifle:
		slide.origin.z=.039*(1.-smoothstep(.859,.928,_p)) if live_ammo else .04*cycle
		control=Transform3D(_rot(-.068,-.716,-1.189),Vector3(-.001,.062,.005+slide.origin.z))
	else:
		slide.origin.z=.044*(1.-smoothstep(.806,.856,_p)) if live_ammo else .038*_pulse(.776,.806,.856)
		control.origin.x+=.017*cycle
		if _model=="smg":control.origin=slide*Vector3(-.053,.07,-.065)
		elif _model=="lmg":control.origin=slide*Vector3(-.061,.063,-.035)
	hands[0]=hands[0].interpolate_with(gun*control,clear).interpolate_with(support,release)
	hands[0].origin+=gun.basis*Vector3(-.087*_pulse(.714,.763,.81)-.082*_pulse(.854,.905,.982),.0,.0)
	curls[0]-=.325*(_pulse(.703,.764,.823)+_pulse(.851,.912,.984))

## A two-stage swap. While lowering a long gun the support hand carries it
## in to the sling. The right hand passes the belt at the mesh hand-off.
func switch_pose(from:String,progress:float,before:Dictionary)->void:
	var t:=clampf(progress,0.,1.)
	var lower:=smoothstep(0.,.38,t)
	var draw:=smoothstep(.38,1.,t)
	var pass_belt:=lower*(1.-draw)
	var sidearm:=Transform3D(_rot(-1.28,.19,-.19),Vector3(.264,.036,-.218))
	var open:=Transform3D(_rot(-.67,-.46,.38),Vector3(-.138,.281,-.343))
	var weight:=smoothstep(.0,1.,t)
	for i in 2:
		var target:Transform3D=sidearm if i==1 else open
		var grip:Transform3D=before.hands[i].interpolate_with(target,lower)
		hands[i]=grip.interpolate_with(hands[i],draw)
		curls[i]=lerpf(before.curls[i],curls[i],weight)
		poles[i]=before.poles[i].lerp(poles[i],weight)
	chest=before.chest.slerp(chest,weight)*_rot(-.057*pass_belt,-.108*pass_belt,.024*pass_belt)
	head=before.head.slerp(head,weight)*_rot(-.071*pass_belt)
	head_shift=before.shift.lerp(head_shift,weight)
	var support:=(1.-smoothstep(.06,.34,t)) if Sight.is_long(from) else smoothstep(.57,.94,t)
	if Sight.is_long(from) or _weapon=="rifle":
		hands[0]=hands[0].interpolate_with(hands[1]*_under_rail(from if t<.38 else _model),support)
	curls[0]=lerpf(curls[0],.37,pass_belt)
	curls[1]=lerpf(curls[1],.73,pass_belt)

func _under_rail(kind:String="")->Transform3D:
	var model:=_model if kind.is_empty() else kind
	var at:=Vector3(.0,.017,-.245)
	match model:
		"smg":at.z=-.196
		"lmg":at.y=.014
		"shotgun":at=slide*Vector3(.0,.018,-.245)
	return Transform3D(_rot(-.22,-.38,1.23),at)

## Travel and upper-body actions have separate clocks. The lower body may
## be backpedalling while the sights stay aligned with a moving target.
func _pace(velocity:Vector2,cycle:float,upper_body:bool)->void:
	gait.pace(self,velocity,cycle,upper_body)

func _run()->void:
	if travel.length()>.065:
		_pace(travel,travel_time,true)
		return
	var v:=Vector2.UP
	if _action=="strafe_r":v=Vector2.RIGHT
	elif _action=="strafe_l":v=Vector2.LEFT
	elif _action=="back":v=Vector2.DOWN
	_pace(v*maxf(.21,5.65*_a),_p,true)

func _barrier()->void:
	if _action in ["down","collapse","death","embraced"]:
		# The plate has to tip ahead of the body to clear the floor.
		var t:=smoothstep(.214,.839,_p) if _action=="death" else 1.
		var tilt:=lerpf(.018,-HALF,t)
		var floor_y:=.167+.504*maxf(.0,cos(tilt))-hip.y
		var arm:=rotation*(chest*Vector3(-.208,.465,.0))
		var y:=lerpf(maxf(floor_y,arm.y-.046*t),floor_y,smoothstep(.88,1.,t))
		var world:=Vector3(lerpf(-.039,-.537,t),y,arm.z-.417+.193*t)
		var inv:=rotation.inverse()
		_pose(0,inv*world,inv*_rot(tilt,.072),.883)
		return
	var open:=.0
	if _action in ["slash","heavy","special","finisher"]:
		open=smoothstep(.0,.216,_p)*(1.-smoothstep(.81,1.,_p))
	elif _action=="hurt":open=.46*(1.-_p)
	elif _action in ["shoot","reload","aim","hesitate"]:open=.67
	var shove:=_pulse(.0,.78,1.) if _action=="charge" else .0
	if _weapon=="pistol" and _action in ["idle","stand","guard","charge"]:
		# Keep the sidearm behind the shield edge during a rush.
		_pose(1,Vector3(.293,.247,-.321-.057*shove),_rot(-.371,-.141,-.169),1.)
	var eye:Vector3=chest*ATLAS+head_shift+head*EYE_LINE
	var position:=Vector3(-.039-.373*open,eye.y-.249-.118*open,-.457+.128*open-.118*shove)
	var plate:=_rot(.018,.061+.997*open,-.034*open)
	if _action in ["idle","guard","charge","run","back","strafe_l","strafe_r"] and head.z.z>.7:
		# Look through the slot even while the shoulder is leading a rush.
		# Leave a dead zone so quiet breathing does not steer the shield.
		var slot:=position+plate*Vector3(.0,.249,-.13)
		var delta:=eye+head.z*((slot.z-eye.z)/head.z.z)-slot
		position.x+=delta.x-clampf(delta.x,-.068,.068)
		position.y+=clampf(delta.y-clampf(delta.y,-.021,.021),-.036,.036)
	_pose(0,position,plate,.91)
	poles[0]=Vector3(-.664,-1.,.164)

func _air()->void:
	var landing:=_action=="land"
	var rising:=_action=="jump"
	# Use the same half-stride rounding as the roof controller. A right
	# foot landing must not be preceded by a left-foot reach for the deck.
	var lead:=posmod(roundi(Stride.Gait.landing(travel_time)*2.),2)
	var speed:=smoothstep(.43,5.6,travel.length())
	var tuck:=smoothstep(.0,.67,_p) if rising else 1.-smoothstep(.0,.95,_p)
	var reach:=.0 if rising else 1.-tuck
	var drive:=smoothstep(.0,.34,_p) if rising else 1.
	var compress:=.0
	if landing:
		tuck=.0
		reach=1.
		compress=sin(PI*pow(_p,.78))
	hip=Vector3(.0,.918-.036*tuck-.223*compress,.0)
	var sign_lead:=float(lead*2-1)
	pelvis=_rot(.0,.122*sign_lead*tuck,.057*sign_lead*tuck)
	for i in 2:
		var s:=float(i*2-1)
		var front:=i==lead
		var stride:=speed*reach if not landing else .0
		var pitch:=-.453*tuck if front else -.952*tuck-.532*(1.-reach)-1.68*stride
		var z:=lerpf(-.179,-.387,tuck) if front else lerpf(.24,.533,tuck)+.251*stride
		var lift:=.0
		if not landing:
			if front:lift=.384*tuck+.09*(1.-reach)
			else:lift=.197*tuck+.123*drive+.133*reach
		elif not front:
			lift=.067*(1.-smoothstep(.0,.28,_p))
		var width:=.113+.034*compress
		var pos:=Vector3(s*width,Stride._sole(pitch)-hip.y+lift,z*(.59+.41*speed))
		_foot(i,pos,pitch,-s*.107)
	if landing and travel.length()>.19:
		_pace(travel,travel_time,false)
		hip.y-=.169*compress
		for i in 2:feet[i].origin.y+=.169*compress
	chest=_rot(-.228-.094*tuck-.312*compress,-sign_lead*.18*tuck,.061*sign_lead*tuck)
	head=_rot(_pitch-.038-.093*reach-.195*compress,-.053*sign_lead*tuck)
	if _weapon=="rifle":
		_fire(.26,.0,.0)
	else:
		for i in 2:
			var s:=float(i*2-1)
			var front:=i!=lead
			var carry:=i==1 and _weapon=="knife"
			var u:=Vector3(s*(.232+.19*tuck),-.81,.503-.26*reach)
			var v:=Vector3(s*.173,-.516,-.695)
			if front:
				u=Vector3(s*(.241+.145*reach),-.84,-.383*tuck)
				v=Vector3(-s*.313,.208+.23*tuck-.52*compress,-.827)
			if i==1 and _weapon=="pistol":
				_pose(i,Vector3(.259,.226+.091*tuck-.083*compress,-.365),_rot(-.33,-.071,-.166),1.)
			else:
				gait.swing_arm(self,i,u.normalized(),v.normalized(),.579 if carry else .216,1. if carry else .403)

func _combat()->void:
	match _action:
		"aim","shoot","hesitate":
			if _weapon not in ["pistol","rifle"]:return
			# A sharp impulse, a slower return through centre and one short
			# overshoot. Each fired round restarts the mechanical cycle.
			var kick:=.0
			var avoid:=.0
			if _action=="shoot":
				kick=_pulse(.0,.174,.696)-.097*_pulse(.633,.793,.992)
				match _model if not rapid_fire else "rifle":
					"sniper":kick=1.73*_pulse(.0,.061,.30)-.14*_pulse(.291,.383,.554)
					"shotgun":kick=1.94*_pulse(.0,.083,.4)-.17*_pulse(.372,.48,.735)
					"smg":kick*=.61
					"lmg":kick*=1.19
			elif _action=="hesitate":
				avoid=sin(PI*_p)
			_fire(1.,kick,avoid)
			if avoid>.0:mood="fear"
		"reload":_reload()
		"cover":_cover()
		"parry","guard":_defend()
		"dodge":_evade()
		"slide":_slide()
		"charge":_rush()
		"restrain":_take_down()
		"restrained":_off_balance()
		"transmit":_report_contact()
		"hurt":_stagger()
		"slash","heavy","special","finisher":_strike()
	if _holding_mag():
		hands[0]=_mag_belt()*_mag_grip()
		if _action in ["slide","dodge"]:hands[0].origin+=Vector3(-.108,.087,-.029)*sin(PI*_p)
		curls[0]=.932
		poles[0]=Vector3(-.92,-.78,.331)

## Heel or toe support in a pitched boot. Both contacts are offsets from
## the ankle so that the sole stays above the floor as the knee comes down.
func _plant(i:int,x:float,z:float,tilt:float,yaw:float,lift:float=.0)->void:
	var sole:=.084*cos(tilt)+maxf(-.196*sin(tilt),.088*sin(tilt))
	_foot(i,Vector3(x,sole-hip.y+lift,z),tilt,yaw)

func _cover()->void:
	# Stow the rear leg and lean around cover. All three aiming anchors
	# move together, so an early raise can return straight to the sight.
	if _weapon in ["rifle","pistol"]:_fire(1.,.0,.0)
	var low:=clampf(_p,.0,1.)
	var side:=clampf(_a,-1.,1.)
	hip=Vector3(.029*side,.919-.497*low,.033*low)
	_plant(0,-.159-.044*low-hip.x,-.104-.295*low,.0,.103)
	_plant(1,.159+.047*low-hip.x,.104+.508*low,-1.167*low,-.176)
	var lean:=_rot(-.073*low,.0,-.207*side)
	chest=lean*chest
	head=lean*head
	head_shift=lean*head_shift
	for i in 2:
		hands[i]=Transform3D(lean*hands[i].basis,lean*hands[i].origin)
		poles[i]=lean*poles[i]

# Add just the left arm and a shoulder turn above the crouch or
# locomotion pose. The simulation releases the shell at 167 ms.
func throw_shell(t:float)->void:
	var reach:=smoothstep(.07,.38,t)
	var relax:=1.-smoothstep(.48,.98,t)
	var wind:=_rot(-.29,.14,.47)
	var toss:=_rot(.49,-.21,.52)
	var sweep:=Transform3D(wind.slerp(toss,reach),Vector3(-.318,.156,-.19).lerp(Vector3(-.25,.41,-.541),reach))
	var influence:=smoothstep(.0,.16,t)*relax
	hands[0]=hands[0].interpolate_with(sweep,influence)
	curls[0]=lerpf(curls[0],.8*(1.-smoothstep(.272,.394,t))+.062,influence)
	poles[0]=poles[0].lerp(Vector3(-.82,-.39,.13),influence)
	chest=_rot(-.046*reach*relax,-.245*influence,0.)*chest
	if _weapon in ["pistol","rifle"]:
		var out:=Transform3D(_rot(-.44,-.197,-.28),Vector3(.297,.165,-.31))
		hands[1]=hands[1].interpolate_with(out,influence)

# The operator keeps the weapon in his right hand. A step closes the
# remaining distance, the left palm hooks the shoulder, then the two
# centres of gravity drop together before the guard's regular fall.
func _take_down()->void:
	var step:=smoothstep(.0,.36,_p)
	var down:=smoothstep(.43,1.,_p)
	var wind:=sin(PI*step)
	hip=Vector3(-.045*step,.851-.219*down,-.097*step+.048*down)
	chest=_rot(-.182-.22*step+.084*down,-.39*step+.215*down,-.044-.09*down)
	head=_rot(-.247-.111*down,.11*step,-.052)
	_plant(0,-.192,-.165-.185*step,-.07*wind,.128,.056*wind)
	_plant(1,.197,.298,-.144*step,-.206)
	_pose(0,Vector3(-.301+.142*step,.302+.192*step-.08*down,-.357-.267*step+.071*down),_rot(.064-.4*down,.08,.34),.256+.611*step)
	_pose(1,Vector3(.325,.184-.076*down,-.212),_rot(-.52,-.287,-.437),1.)
	poles[0]=Vector3(-.9,-.342,.18)
	mood="stern"

# Glance down, lift a glove to the earpiece and scan back up while
# transmitting. The shield carrier uses the free pistol-side hand.
func _report_contact()->void:
	var weight:=smoothstep(.0,.21,_p)*(1.-smoothstep(.84,1.,_p))
	var tilt:=sin(PI*clampf(_p*1.5,.0,1.))
	hip.y-=.096*tilt
	_ground(.174,.173)
	var side:=1. if shield else -1.
	chest=_rot(-.126-.192*tilt,.054*side,.039*side*weight)
	head=_rot(-.387*tilt-.041,.266*cos(_p*5.98),-.145*side*weight)
	var i:=1 if shield else 0
	if not shield:
		var free:=Transform3D(_rot(-.833,.14,-.17),Vector3(.296,.158,-.324))
		hands[1]=hands[1].interpolate_with(free,weight)
	if shield:
		# Keep the sidearm low, key the chest microphone with the wrist.
		var radio:=Transform3D(_rot(-.62,.117,.183),Vector3(.151,.452,-.322))
		hands[1]=hands[1].interpolate_with(radio,weight)
	else:
		var ear:=head*Vector3(-.27,.063,.006)+chest*ATLAS
		var radio:=Transform3D(_rot(1.22,.19,-.41),ear+Vector3(-.035,-.025,-.041))
		hands[i]=hands[i].interpolate_with(radio,weight)
		curls[i]=lerpf(curls[i],.36,weight)
	poles[i]=Vector3(side,-.87,-.36)
	mood="stern"

func _off_balance()->void:
	var start:=smoothstep(.19,.515,_p)
	var down:=smoothstep(.376,1.,_p)
	hip=Vector3(.0,.924-.212*down,.025*start)
	chest=_rot(-.126+.129*start-.134*down,.246*start,-.115*start)
	head=_rot(.14*start-.377*down,.382*start,.103)
	_ground(.175,.163)
	_pose(0,Vector3(-.295,.225+.207*start,-.288+.163*down),_rot(.294,-.23,.122),.45)
	_pose(1,Vector3(.25,.159-.18*down,-.261),_rot(-.226-.526*down,-.326,-.226),.95)
	mood="fear"

func _defend()->void:
	var catch:=_pulse(.0,.304,1.) if _action=="parry" else .0
	hip.y=.665+.105*catch
	_ground(.206,.208)
	chest=_rot(-.326,-.126+.458*catch,-.066-.094*catch)
	head=_rot(_pitch-.082+.096*catch,.062,-.087*catch)
	head_shift=Vector3(.0,-.025,-.019)
	if _weapon in ["rifle","pistol"]:
		var yaw:=.535-.31*catch if _weapon=="rifle" else .086
		_brace(Transform3D(_rot(.058+.317*catch,yaw,-.185),
			Vector3(.178,.344+.109*catch,-.437-.014*catch)))
	else:
		# Deflect past the outside of the shoulder without the knife
		# crossing the face. The supporting hand guards the line inside.
		_pose(0,Vector3(-.114-.108*catch,.427,-.423),_rot(.365,-.61,.253),.768)
		_pose(1,Vector3(.149+.183*catch,.392+.082*catch,-.559-.063*catch),
			_rot(-.276-.379*catch,.243,.776-1.562*catch),1.)
		if shield:
			_pose(1,Vector3(.339,.293+.109*catch,-.308-.133*catch),_rot(-.624,.089,-.359),1.)
		poles[0]=Vector3(-.76,-1.,.12)
		poles[1]=Vector3(.88,-.638,.149)
	mood="stern"

## Fold the carbine across the plate carrier, then settle onto the right
## knee. A magazine in transit stays in the hand.
func shelter(depth:float)->void:
	var w:=smoothstep(.0,1.,depth)
	var drop:=maxf(0.,hip.y-.453)*w
	hip.y-=drop
	chest=_rot(-.20*w,.0,-.048*w)*chest
	head=_rot(-.078*w,.0,.043*w)*head
	head_shift+=Vector3(.018,-.068,.041)*w
	if _action=="guard" and _weapon in ["pistol","rifle"] and not _holding_mag():
		var long_gun:=_weapon=="rifle"
		var carry:=Transform3D(_rot(.297 if long_gun else .054,1.176 if long_gun else .49,-.238),
			Vector3(.166,.306,-.314 if long_gun else -.221))
		_brace(hands[1].interpolate_with(carry,w))
	for i in 2:feet[i].origin.y+=drop
	if gait.moving:return
	var rest_l:=feet[0]
	var rest_r:=feet[1]
	_plant(0,-.193,-.388,.0,.12)
	_plant(1,.216,.617,-1.164,-.206)
	feet[0]=rest_l.interpolate_with(feet[0],w)
	feet[1]=rest_r.interpolate_with(feet[1],w)

# Counterbalance the rib cage over the planted outside knee. Shift both
# grips together so a moving slide stays on the same physical sight line.
func peek(side:float)->void:
	var w:=clampf(side,-1.,1.)
	var shift:=Sight.corner(w)
	chest=_rot(.0,.0,-.195*w)*chest
	head=_rot(.0,.0,-.101*w)*head
	head_shift+=Vector3(.032*w,-.012*absf(w),.0)
	if _weapon in ["pistol","rifle"]:
		for hand in 2:hands[hand].origin+=shift
	knees[0].x+=w*.133;knees[1].x+=w*.133

# Roll the fore-end out of the wall as the operator reverses or works
# the bolt. Keep wrist and fore-end contact on the same moving line.
func fold_against_wall(outward:Vector3)->void:
	if _weapon not in ["rifle","pistol"]:return
	var grip:=hands[1]
	var tip:=grip*(Sight.tip(_model)+(FORWARD*Sight.PISTOL_CAN if _weapon=="pistol" else Vector3.ZERO))
	var overlap:=-.445-tip.dot(outward)
	if overlap<=.0:return
	var pivot:=grip.origin
	var line:=tip-pivot
	var flat:=Vector2(line.x,line.z).length()
	var shift:=minf(overlap,.095)
	grip.origin+=outward*shift
	if overlap>shift and flat>.001:
		var tangent:=UP.cross(outward)
		var yaw:=atan2(line.dot(tangent),line.dot(outward))
		var limit:=acos(clampf((-.445-grip.origin.dot(outward))/flat,-1.,1.))
		grip.basis=Basis(UP,clampf(yaw,-limit,limit)-yaw)*grip.basis
	if _action=="reload" or _holding_mag():
		# The magazine stays in the other hand, even on the way to the belt.
		var grip_delta:=grip*hands[1].affine_inverse()
		var take:=_pulse(.22,.426,.716) if _action=="reload" else 1.
		hands[0]=(grip_delta*hands[0]).interpolate_with(hands[0],take)
		hands[1]=grip
	else:_brace(grip)

## Feet-first slide in the facing direction. Lead with the left heel,
## keep the right foot under the bent knee to drive back into a stride.
## The chest checks the descent, rocks back on impact, then leads the rise.
func _slide()->void:
	var drop:=smoothstep(.0,.337,_p)*(1.-smoothstep(.615,1.,_p))
	var reach:=smoothstep(.016,.327,_p)*(1.-smoothstep(.695,.976,_p))
	var glide:=smoothstep(.165,.34,_p)*(1.-smoothstep(.561,.801,_p))
	var check:=_pulse(.0,.113,.221)
	var hit:=_pulse(.253,.345,.487)
	var drive:=_pulse(.57,.764,1.)
	var fold:=smoothstep(.0,.245,_p)*(1.-smoothstep(.627,.914,_p))
	hip=Vector3(.045*drive,.919-.791*drop-.003*hit,.109*drop-.083*drive)
	pelvis=_rot(.19*glide,-.072*drop,.048*glide)
	# Raise the knee poles above the nearly horizontal thighs. This keeps
	# the leading knee bending up as the ankle passes through hip height.
	knees[0]=knees[0].lerp(Vector3(-.19,1.,-.09),reach)
	knees[1]=knees[1].lerp(Vector3(1.,.543,-.09),fold)
	_plant(0,-.159-.158*reach,-.104-.739*reach,1.126*reach,.103+.212*glide,.039*_pulse(.031,.156,.302))
	_plant(1,.159+.054*drop,.104-.539*fold+.092*drive,-.378*fold-.178*drive,-.18-.36*drop)
	chest=_rot(-.115-.168*check+.581*glide+.094*hit-.432*drive,-.182+.084*drop,.073*drop)
	head=_rot(_pitch-.085*check-.119*hit-.076*drive,.017*glide,.033*drop)
	head_shift=Vector3(0.,-.027,-.047)*glide
	var tuck:=smoothstep(.0,.246,_p)*(1.-smoothstep(.712,1.,_p))
	if _weapon in ["rifle","pistol"]:
		# Keep the stock away from the cheek and above the folded leg.
		var rifle:=_weapon=="rifle"
		var grip:=Vector3(.174,.364,-.347) if rifle else Vector3(.054,.327,-.439)
		grip+=Vector3(-.065*glide,.014*hit+.076*drive+.042*check,.178*glide-.154*drive)
		var tilt:=_rot(-.071+.049*hit-.067*drive,.867 if rifle else .186,-.191)
		_brace(hands[1].interpolate_with(Transform3D(tilt,grip),tuck))
		poles[1]=poles[1].lerp(Vector3(.911-.711*drive,-.48+.24*drive,.422),tuck)
		poles[0]=poles[0].lerp(Vector3(-.81,-.553+.46*drive,.344),tuck)
	else:
		# Let the free arm trail, then swing forward to recover balance.
		var left:=Vector3(-.371,.023+.101*drive,.329*glide-.342*drive)
		var right:=Vector3(.316-.082*drive,.291+.115*drive,-.345+.213*glide-.133*drive)
		hands[0]=hands[0].interpolate_with(Transform3D(_rot(-1.18,-.11,.42),left),tuck)
		hands[1]=hands[1].interpolate_with(Transform3D(_rot(-.641,.03,-.276),right),tuck)
		poles[0]=poles[0].lerp(Vector3(-.71,-.53,.571),tuck)
		poles[1]=poles[1].lerp(Vector3(-.141,-.84,.632),drive)

func _evade()->void:
	# A short, low passing step. The trailing foot leaves after the
	# lead knee has folded. The torso has already ducked at that point.
	var duck:=smoothstep(.0,.342,_p)*(1.-smoothstep(.651,1.,_p))
	var front:=_pulse(.075,.338,.632)
	var trail:=_pulse(.326,.578,.929)
	var land:=_pulse(.56,.704,.863)
	hip.y=.919-.29*duck-.043*land
	hip.x=-.064*duck+.077*trail
	_plant(0,-.159-.116*duck,-.104-.296*duck,.23*front,.103,.143*front)
	_plant(1,.159+.096*duck,.104+.319*duck,-.821*duck,-.178,.109*trail)
	chest=chest.slerp(_rot(-.711,.148,.293),duck)
	head=head.slerp(_rot(-.206,.137,.126),duck)
	head_shift=Vector3(-.031,-.018,-.023)*duck
	var tucked:Transform3D
	if _weapon=="rifle":
		tucked=Transform3D(_rot(-.42,.735,-.168),Vector3(.154,.247,-.509))
		_brace(hands[1].interpolate_with(tucked,duck))
	elif _weapon=="pistol":
		tucked=Transform3D(_rot(-.286,.196,-.293),Vector3(.127,.216,-.567))
		_brace(hands[1].interpolate_with(tucked,duck))
	else:
		tucked=Transform3D(_rot(-.714,-.823,-.799),Vector3(.393,.058,-.067))
		hands[1]=hands[1].interpolate_with(tucked,duck)
		var reach:=Transform3D(_rot(-.497,-.486,-.21),Vector3(-.331,.229,-.64))
		hands[0]=hands[0].interpolate_with(reach,duck)
		curls[0]=lerpf(curls[0],.257,duck)
	poles[1]=Vector3(.98,-.47,.538)

func _rush()->void:
	var shove:=_pulse(.0,.78,1.)
	chest=_rot(-.505-.13*shove,-.421-.117*shove,.128)
	head=_rot(-.125,-.072,.016)
	head_shift=Vector3(.0,-.026,-.032)
	if _weapon in ["rifle","pistol"]:
		var yaw:=.436 if _weapon=="rifle" else .023
		_brace(Transform3D(_rot(-.289,yaw,-.034),Vector3(.143,.217,-.481-.067*shove)))
	else:
		_pose(1,Vector3(.369,.176,-.233-.201*shove),_rot(-.96,.065,-.703),1.)
		_pose(0,Vector3(-.223,.352,-.46-.108*shove),_rot(.06,-.275,-.267),.718)
	mood="stern"

func _stagger()->void:
	# Shoulders recoil first, head and hands follow. Recover with soft
	# knees instead of sliding the feet during the stun.
	var weight:=clampf(_a,.63,1.)
	var impact:=(.59+.41*smoothstep(.0,.158,_p))*(1.-smoothstep(.176,.844,_p))*weight
	var lag:=_pulse(.08,.343,.956)*weight
	var brace:=_pulse(.283,.598,1.)*weight
	hip.y-=.103*brace
	_ground(.159,.104)
	chest=_rot(-.115+.35*impact-.146*brace,-.182+.283*impact,.156*impact)
	head=_rot(_pitch+.36*lag-.16*brace,-.18*impact,-.19*lag)
	head_shift=Vector3(.017,.019,.024)*lag
	if _weapon in ["rifle","pistol"]:
		var yaw:=.582 if _weapon=="rifle" else .093
		var lower:=Transform3D(_rot(-.324,yaw,-.224),Vector3(.14,.309,-.218))
		_brace(hands[1].interpolate_with(lower,impact))
	else:
		hands[1].origin+=Vector3(.122,-.075,.187)*lag
		hands[0].origin+=Vector3(-.081,-.154,.047)*lag
	mood="fear"

## Piecewise cubic arc with one continuous velocity across the contact,
## at rest at either end. Consecutive cuts share their end poses.
func _arc(wind:float,hit:float,finish:float)->float:
	var first:=_p<=hit
	var duration:=hit-wind if first else finish-hit
	var u:=clampf(((_p-wind) if first else (finish-_p))/duration,0.,1.)
	var speed:=3.*duration/(finish-wind)
	var reach:=u*u*(3.-speed+(speed-2.)*u)
	return (reach-1.) if first else (1.-reach)

func _strike()->void:
	var overhead:=1. if _action=="heavy" else .0
	var load:=.148
	var recover:=.653
	var arc:=.0
	match _action:
		"special":
			load=.116
			recover=.827
			arc=_arc(load,.268,.455) if _p<=.455 else -_arc(.455,.653,recover)
		"finisher":
			load=.123
			recover=.909
			overhead=smoothstep(.551,.663,_p)
			if _p<=.417:arc=_arc(load,.274,.417)
			elif _p<=.663:arc=-_arc(.417,.551,.663)
			else:arc=_arc(.663,.779,recover)
		"heavy":
			load=.286
			recover=.741
			arc=_arc(load,.51,recover)
		_:
			arc=_arc(load,.34,recover)
			if _a>=.75 and _a<=.87:arc=-arc
	var raise:=smoothstep(.0,load,_p)*(1.-smoothstep(recover,1.,_p))
	var drive:=(1.-arc*arc)*raise
	var travel_in:=smoothstep(.0,load+.113,_p)
	var travel_out:=smoothstep(recover-.027,1.,_p)
	var step:=travel_in-travel_out
	hip.y-=.082*step+.052*drive
	hip.z=-.073*step
	var toe_lift:=.051*(sin(PI*travel_in)+sin(PI*travel_out))
	_plant(0,-.159-.053*step,-.104-.252*step,.0,.101,toe_lift)
	# Roll the trailing boot around a fixed toe as the hip comes through.
	var rear:=-.451*drive
	var pivot:=Vector3(0.,-.084,-.191)
	var roll:=_rot(.0,-.178)*(pivot-_rot(rear)*pivot)
	_plant(1,.159+roll.x,.104-hip.z+roll.z,rear,-.178)
	var turn:=lerpf(.128+.526*arc+.165*drive,.073+.298*arc+.193*drive,overhead)
	chest=chest.slerp(_rot(-.153-.212*drive,turn,.083*arc-.03*drive),raise)
	head=head.slerp(_rot(-.084-.06*drive,-.193-.03*arc,.021*arc),raise)

	var pos:=Vector3(.464,.562,-.306).lerp(Vector3(-.283,.255,-.416),.5+.5*arc)
	var contact:=Vector3(.192-.301*arc,.381-.125*arc,-.81+.094*arc*arc)
	var wield:=_rot(.112-.44*arc,.825+.482*arc,-.221+.406*arc)
	var point:=_rot(-.805-.028*arc,.151+.886*arc,-.132+.24*arc)
	if overhead>.0:
		var down:=Vector3(.318,.868,-.183).lerp(Vector3(.128,.064,-.344),.5+.5*arc)
		pos=pos.lerp(down,overhead)
		contact=contact.lerp(Vector3(.185-.026*arc,.419-.403*arc,-.798+.237*arc*arc),overhead)
		wield=wield.slerp(_rot(-.521-1.051*arc,.65+.32*arc,-.231+.122*arc),overhead)
		point=point.slerp(_rot(-1.031-.565*arc,.197+.24*arc,-.149+.033*arc),overhead)
	if _weapon=="rifle":
		var push:=Transform3D(_rot(-.063,.538*arc,.107),Vector3(.154,.339,-.364-.119*drive))
		_brace(hands[1].interpolate_with(push,raise))
	else:
		var cut:=Transform3D(wield.slerp(point,drive),pos.lerp(contact,drive))
		hands[1]=hands[1].interpolate_with(cut,raise)
		var off:=Transform3D(_rot(.306,-.532,.134),Vector3(-.375,.247,-.19+.121*arc))
		hands[0]=hands[0].interpolate_with(off,raise)
		curls[0]=lerpf(curls[0],.688,raise)
	poles[1]=Vector3(.96,-.273,.542)
	mood="stern"

func _low(cradle:bool)->void:
	var k:=1. if cradle else clampf(_a,0.,1.)
	var raised:=hip
	var ready:=hands.duplicate()
	var old_feet:=feet.duplicate()
	var spine:=chest
	var gaze:=head
	hip=Vector3(.0,.47,0.)
	chest=_rot(-.405-.215*float(cradle)+.014*_breath,-.045,-.04)
	head=_rot(-.45-.29*float(cradle)+_pitch,.0,.0)
	_foot(0,Vector3(-.177,-.386,-.485),0,.12)
	_foot(1,Vector3(.18,-.258,.243),-1.038,-.1)
	_pose(0,Vector3(-.223,.132,-.516),_rot(-.973,.18,.084),.25)
	_pose(1,Vector3(.263,.201,-.49),_rot(-.318,.146,.025),.905)
	if cradle:
		_pose(0,Vector3(-.201,.008,-.41),_rot(-.86,-.88,1.15),.35)
		_pose(1,Vector3(.161,-.06,-.473),_rot(-.14,.53,-1.3),.22)
		mood="anguish"
	if k<1.:
		hip=raised.lerp(hip,k)
		chest=spine.slerp(chest,k)
		head=gaze.slerp(head,k)
		for i in 2:
			hands[i]=ready[i].interpolate_with(hands[i],k)
			feet[i]=old_feet[i].interpolate_with(feet[i],k)
		feet[0].origin.y=.084-hip.y
		feet[0].origin.z=lerpf(old_feet[0].origin.z,-.485,smoothstep(.0,.72,k))
		feet[1].origin.y=.084*cos(1.038*k)+.196*sin(1.038*k)-hip.y

func _sit()->void:
	var lean:=.293*clampf(_a,0.,1.5)
	hip=Vector3(0,.564,0)
	chest=_rot(-lean+.023*_breath)
	head=_rot(_pitch-.37*lean+.031*_breath)
	for i in 2:
		var s:=float(i*2-1)
		_foot(i,Vector3(.174*s,-.48,-.489),.0,-s*.057)
		_pose(i,Vector3(s*.317,.181,-.32),_rot(-.151,.018,-s*1.16),.197)
		poles[i]=Vector3(.183*s,-1.,.43)
	mood="numb"

func _raised(raised:float)->void:
	var k:=smoothstep(0.,.81,raised)
	hip.y=.951
	_ground(.146,.08)
	chest=_rot(-.049,.183*k)
	head=_rot(.041+.019*_breath+_pitch,-.15*k)
	var high:=Transform3D(_rot(-.27,.194,-.112),Vector3(.317,.845,-.31))
	hands[1]=hands[1].interpolate_with(high,k)
	poles[1]=Vector3(.817,-.17,.294)
	curls[1]=.923
	_pose(0,Vector3(-.354,.153,-.208),_rot(-.496,.17,-.37),.194)
	mood="fear"

func _drop()->void:
	var collapsed:=_action=="collapse"
	var f:=1. if _action in ["down","embraced","dragged"] else _p
	var knees:=smoothstep(0.,.469,f)
	var to_flat:=smoothstep(.43,.926,f)
	var c:=.178
	if collapsed:_raised(1.)
	hip=Vector3(.0,lerpf(lerpf(.956,.447,knees),c,to_flat),.0)
	rotation=_rot(to_flat*HALF)
	var falling:=_rot(-.246*sin(PI*knees)+.115*sin(PI*to_flat))
	if _action=="death" and _weapon in ["rifle","pistol"]:
		falling=chest.slerp(falling,smoothstep(.087,.278,f))
		if shield and _weapon=="pistol":_pose(1,Vector3(.293,.247,-.321),_rot(-.371,-.141,-.169),1.)
	chest=falling
	head=_rot(lerpf(-.427*knees,-.042,to_flat),.199*to_flat,.041*to_flat)
	for i in 2:
		var s:=float(i*2-1)
		# Calculate the ankle on the ground before transforming back to the
		# rotating pelvis. A linear interpolation of hip-local targets would
		# pull the feet down through the floor halfway through this fall.
		var toe:=lerpf(-1.158*knees,HALF-.349,to_flat)
		var rot:=_rot(toe,-s*.52*to_flat)
		var height:=.084*cos(toe)+maxf(-.191*sin(toe),.088*sin(toe))
		var z:=lerpf(lerpf(.056*s,.235,knees),-.878,to_flat)
		var ground:=Vector3(lerpf(.186,.166,to_flat)*s,height-hip.y,z)
		feet[i]=Transform3D(rotation.inverse()*rot,rotation.inverse()*ground)
		var contact:=Vector3(s*.386,-.093,.068)
		var drop:=Transform3D(_rot(-1.3,-.02,-s*1.19),contact)
		hands[i]=hands[i].interpolate_with(drop,smoothstep(.08,.869,f))
		if _action=="death" and i==1 and _weapon!="none":
			# After the elbow reaches the floor, the wrist rolls out and
			# the equipment settles beside the actor instead of pointing up.
			var rest:=_rot(-.078,-.159,-1.47)
			if _weapon=="pistol":rest=_rot(-.349,-.242,-1.46)
			elif _weapon=="knife":rest=_rot(-.055,-.125,-1.79)
			var target:=Vector3(.427,.065-hip.y,-.071)
			var inv:=rotation.inverse()
			var floor_pose:=Transform3D(inv*rest,inv*target)
			hands[i]=hands[i].interpolate_with(floor_pose,smoothstep(.71,.933,f))
		curls[i]=lerpf(curls[i],.212,to_flat)
		poles[i]=Vector3(s*.63,-.487,.138)
	if _action=="embraced":
		var lift:=smoothstep(0.,1.,_p)
		chest=_rot(-.67*lift)
		head=_rot(-.042-.368*lift,.199+.19*lift,.041+.04*lift)
		for i in 2:
			hands[i].origin+=Vector3((2.*i-1.)*.057,.087,-.087)*lift
	mood="closed" if f>.68 else "fear"

func _performance()->void:
	match _action:
		"sit":_sit()
		"kneel","cradle":_low(_action=="cradle")
		"death","collapse","down","embraced":_drop()
		"hold_up":_raised(_p)
		"clap":
			var press:=_pulse(0.,.47,1.)
			for i in 2:
				var s:=float(i*2-1)
				_pose(i,Vector3(s*(.134*(1.-press)-.013),.346,-.371+s*.021),_rot(.515+.143*s,.185*s,-s*.036),.11)
		"offer","reach":
			var giving:=_action=="offer"
			var reach:=smoothstep(.0,.837,_p)
			var dest:=Transform3D(_rot(.008,.0,.0),Vector3(.131,.282,-.574))
			var from:=Transform3D(_rot(.024,.142,0.),Vector3(.184,.231,-.225)) if giving else hands[1]
			hands[1]=from.interpolate_with(dest,reach)
			curls[1]=.71 if giving else .14
			chest=_rot(-.125*reach,.214*reach)

func sample(action:String,phase:float,amount:float,pitch:float,kind:String,role:String)->void:
	gait.moving=false
	gait.planted.fill(false)
	pelvis=Basis.IDENTITY
	knees[0]=Vector3(-.195,0,-1)
	knees[1]=Vector3(.195,0,-1)
	_p=phase
	_a=amount
	_action=action
	_model=kind
	_weapon="rifle" if Sight.is_long(kind) else kind
	_role=role
	_pitch=clampf(pitch,-.51,.69) if action in ["carry","sprint","slide"] else pitch
	_field=role in ["hero","heavy","guard","chief"]
	var resting:=action in ["idle","stand","sit","cradle","hold_up"] or (action=="carry" and travel.length_squared()<=.0043)
	_breath=sin(TAU*phase) if resting else 0.
	_rest()
	if action=="drag" or action=="dragged":
		if action=="dragged":_drop()
		Drag.sample(self)
		return
	match action:
		"idle","stand":pass
		"carry":
			if not resting:_pace(travel,travel_time,true)
		"sprint":_pace(travel,travel_time,true)
		"run","strafe_l","strafe_r","back":_run()
		"jump","fall","land":_air()
		"sit","kneel","cradle","clap","offer","reach","hold_up","death","collapse","down","embraced":_performance()
		_:_combat()
	if travel.length_squared()>.0043 and action in ["aim","shoot","reload","guard","hesitate","idle","hold_up","cover","charge"]:
		_pace(travel,travel_time,false)
	if shield:_barrier()

func capture()->Dictionary:
	return {"hip":hip,"pelvis":pelvis,"knees":knees.duplicate(),"moving":gait.moving,"rotation":rotation,"chest":chest,"head":head,"shift":head_shift,
		"hands":hands.duplicate(),"feet":feet.duplicate(),"curls":curls.duplicate(),"poles":poles.duplicate()}

func mix_with(before:Dictionary,weight:float)->void:
	var legs:bool=not (before.moving and gait.moving)
	var brace:=_weapon in ["rifle","pistol"] and not shield
	var support:=Transform3D.IDENTITY
	if brace:
		var old:Transform3D=before.hands[1].inverse()*before.hands[0]
		support=hands[1].inverse()*hands[0]
		brace=old.origin.distance_squared_to(support.origin)<.000001
	var stop:bool=before.moving and not gait.moving and _action in ["carry","idle","stand","aim","reload","guard"]
	var at:=hip
	var support_side:=0
	if stop:
		var left:Transform3D=before.feet[0]
		var right:Transform3D=before.feet[1]
		if left.origin.y>right.origin.y:support_side=1
	if legs:
		hip=before.hip.lerp(hip,weight)
		rotation=before.rotation.slerp(rotation,weight)
		pelvis=before.pelvis.slerp(pelvis,weight)
	chest=before.chest.slerp(chest,weight)
	head=before.head.slerp(head,weight)
	head_shift=before.shift.lerp(head_shift,weight)
	for i in 2:
		hands[i]=before.hands[i].interpolate_with(hands[i],weight)
		if legs:
			if stop:
				# Set the free foot down before repositioning the support.
				# Interpolate over the floor as the pelvis comes to rest.
				var u:=smoothstep(.48,1.,weight) if i==support_side else smoothstep(.0,.48,weight)
				var source:Transform3D=before.feet[i]
				source.origin+=before.hip+gait.brake_shift()
				feet[i].origin+=at
				var rise:=minf(.052,.26*source.origin.distance_to(feet[i].origin)+.009)
				feet[i]=source.interpolate_with(feet[i],u)
				feet[i].origin+=UP*rise*sin(PI*u)-hip
			else:
				feet[i]=before.feet[i].interpolate_with(feet[i],weight)
			knees[i]=before.knees[i].lerp(knees[i],weight)
		curls[i]=lerpf(before.curls[i],curls[i],weight)
		poles[i]=before.poles[i].lerp(poles[i],weight)
	if brace:hands[0]=hands[1]*support
