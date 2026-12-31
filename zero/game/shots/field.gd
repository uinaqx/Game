## Self-contained camera blocking for both approaches to the lab.
## Times belong to the shot. The controller owns edits, audio and captions.
extends Node3D
const Kit=preload("res://shots/field_kit.gd")
const Relic=preload("res://shots/relic.gd")
const Location=preload("res://world/location.gd")
const Operator=preload("res://cast/operator.gd")
const Gait=preload("res://cast/op_gait.gd")
const Sight=preload("res://cast/op_sight.gd")
const Impact=preload("res://combat/impact.gd")
const EAR:=Vector3(-.202,.092,-.018)
const WRIST:=Vector3(-.034,.0,.077)

const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const CENTER:=Vector3(0,0,-10)
# Camera and debris share one datum in the patch beside the lock gates.
const LOCK_GATE:=Vector3(5.6,.0,-39.4)
const SITES={"initial":0,"chief":5,"shard":6,"echo":7,"heavy":10}
const COLOUR_A:=Color("8ac9f1")
const COLOUR_B:=Color("ffb474")

var _cam:Camera3D
var geography:Dictionary={}
var issued:="rifle"
var _quality:=1
var _reduced:=false
var _group:=""
var _site:=-1
var _location
var _hero
var _other
var _spall:MeshInstance3D
var _first:Kit.Footprint
var _second:Kit.Footprint
var _focus:Kit.Focus
var _terminal:Kit.Terminal
var _fx:Impact
var _earbud:Node3D
var _wound:MeshInstance3D
var _blade
var _striker
var _radio
var _receiver:Node3D
var _lightbar:MeshInstance3D
var _socket:MeshInstance3D
var _flex:Kit.Lead
var _stub:Kit.Lead
var _spark:Kit.Glint
var _beam:OmniLight3D
var _edge:OmniLight3D
var _practical:OmniLight3D
var _elapsed:=0.
var _utterance:=0.
var _squeeze:=0.
var _speaker:=""
var _small:=false
var _aspect:=1.78

func setup(camera:Camera3D,quality:int,reduced:bool,group:String)->void:
	_cam=camera
	_group=group
	_quality=clampi(quality,0,3)
	_reduced=reduced
	_cam.keep_aspect=Camera3D.KEEP_HEIGHT
	_cam.near=.018
	_cam.far=200.
	_cam.h_offset=0
	_cam.v_offset=0
	if _quality>0:
		_focus=Kit.Focus.new()
		add_child(_focus)
		_focus.build(_quality)
	if group in ["initial","shard"]:
		_fx=Impact.new()
		add_child(_fx)
		_fx.setup(_quality,_reduced)
	_hero=_cast("hero")
	_earbud=Kit.earbud(self)
	if group!="initial":_wound=Kit.torn_glove(self)
	match group:
		"initial":
			_other=_cast("guard")
			_terminal=Kit.terminal(self)
			_spall=Kit.spall(self)
		"chief":
			_other=_cast("chief")
			_blade=_prop("knife")
			_striker=_prop("knife")
			_radio=_prop("jammer")
		"heavy":
			_other=_cast("heavy")
			_socket=Kit.socket(self)
			_receiver=Kit.earpiece(self)
			_lightbar=_receiver.get_node("Signal")
			_flex=Kit.Lead.new()
			_stub=Kit.Lead.new()
			add_child(_flex)
			add_child(_stub)
			_flex.build(_quality)
			_stub.build(_quality,true)
	_first=Kit.Footprint.new()
	add_child(_first)
	_first.build()
	if _other:
		_second=Kit.Footprint.new()
		add_child(_second)
		_second.build()
	if group in ["initial","shard","heavy"]:
		_spark=Kit.Glint.new()
		add_child(_spark)
		_spark.build(reduced,_quality)
	_beam=_lamp(COLOUR_A,3.85)
	_edge=_lamp(COLOUR_B,3.25)
	_practical=_lamp(Color("ff795a"),.75)
	# The echo group can start with either edition of the passage. Postpone
	# loading the set until we know which timeline the first shot belongs to.
	if group!="echo":_load_deck(SITES[group])

func _cast(id:String):
	var actor=Operator.new()
	add_child(actor)
	actor.setup(id,mini(2,_quality+1))
	actor.visible=false
	return actor

func _prop(id:String):
	var obj=Relic.new()
	add_child(obj)
	obj.setup(id,_quality)
	return obj

func _lamp(tint:Color,radius:float)->OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.light_color=tint
	lamp.light_energy=0.
	lamp.omni_range=radius
	lamp.shadow_enabled=false
	lamp.light_specular=.67
	lamp.light_cull_mask=1
	add_child(lamp)
	return lamp

func _pool(origin:Vector3,first:Vector3,second:Vector3,cold:=.98,warm:=1.44)->void:
	_beam.position=origin+first
	_beam.light_energy=cold
	_edge.position=origin+second
	_edge.light_energy=warm

func borrow_deck(room)->void:
	# The fight owns the node and resumes it after the third shot.
	_site=7
	_location=room
	_cam.environment=room.environment()

func _load_deck(index:int)->void:
	if _site==index:return
	if is_instance_valid(_location) and _location.get_parent()==self:_location.free()
	_site=index
	_location=Location.new()
	add_child(_location)
	_location.reduced=_reduced
	_location.geography=geography
	_location.setup(index,_quality)
	_cam.environment=_location.environment()

func _begin(actor,at:Vector3,yaw:float,held:String)->void:
	actor.visible=true
	if actor.face:actor.face.visible=true
	actor.transform=Transform3D(Basis(Y,yaw),at)
	if actor.loadout!=held:actor.weapon(held)
	actor.locomotion(Vector2.ZERO,0.)
	actor.head_turn=Vector3.ZERO
	actor.chest_turn=Vector3.ZERO
	actor.release_grip(true)
	actor.release_grip(false)

func _play(actor,action:String,phase:float,mood:String,speaker:="",gaze:=Vector2.ZERO,pitch:=.0,amount:=1.)->void:
	var volume:=_utterance if _speaker==speaker and speaker!="" else 0.
	actor.pose(action,clampf(phase,0.,1.),amount,pitch,volume)
	if actor.face:
		# A fast closure followed by a longer recovery. Distinct rhythms for
		# each actor prevent both faces blinking together on a hard cut.
		var beat:=fposmod(_elapsed+(.91 if actor==_hero else 1.92),3.443)
		var lid:=smoothstep(.39,.44,beat)*(1.-smoothstep(.464,.582,beat))
		var shift:=smoothstep(.21,.27,beat)-smoothstep(1.017,1.092,beat)
		var eyes:=gaze+Vector2(.048,-.028)*shift
		actor.face.act(mood,_elapsed,volume,maxf(lid,_squeeze),eyes)

func _grip(actor,left:bool,point:Vector3,basis:Basis,amount:=1.,pole:=Vector3.ZERO)->void:
	actor.grip(left,Transform3D(basis.orthonormalized(),point),amount,pole)

func _point(actor,key:String)->Vector3:
	return actor.point(key)

func _joint(actor,key:String)->Transform3D:
	return actor.global_transform*actor.bones[key]

## Positions relative to the prop frame. In the glove rig each finger
## has two independently rotated segments beyond the metacarpal.
func _index(curl:float)->Vector3:
	var proximal:=Basis(Z,curl*1.17)
	var distal:=proximal*Basis(Z,curl*1.38)
	var at:=Vector3(0.,-.085,-.032)-proximal.y*.044-distal.y*.037
	return WRIST+Basis(X,PI*.5)*at

# Blend through a bent wrist. Directly interpolating two moving frames
# can switch arc at 180 degrees as the head turns under the hand.
func _wrist_arc(a:Basis,via:Basis,b:Basis,t:float)->Basis:
	return a.slerp(via,t).slerp(via.slerp(b,t),t)

func _touch_ear(head:Transform3D,curl:float)->Transform3D:
	var axes:=head.basis*Basis.from_euler(Vector3(2.163,-.017,-.129))
	var contact:=head*(EAR-X*.022)
	return Transform3D(axes,contact-axes*_index(curl))

func _hold(t:float,start:float,arrive:float,release:float,end:float)->float:
	return smoothstep(start,arrive,t)-smoothstep(release,end,t)

func _pulse(t:float,start:float,peak:float,end:float)->float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t))

## Frame a vertical span, while reserving a horizontal safe width on narrow
## displays. Move the camera before opening the lens too wide for closeups.
func _frame(eye:Vector3,focus:Vector3,span:float,safe_width:float,anchor:=Vector2(.5,.416),roll:=.0,shake:=.0,up:=Y,aperture:=1.,depth:=-1.)->void:
	var height:=maxf(span,safe_width/_aspect)
	var distance:=eye.distance_to(focus)
	var dolly:=maxf(height*.81,distance*pow(height/span,.48))
	var rotation:=Basis.looking_at(focus-eye,up)*Basis(Z,roll)
	if shake>.00001 and not _reduced:
		var phi:=_elapsed
		rotation=rotation*Basis.from_euler(Vector3(sin(27.*phi),cos(34.*phi),.65*cos(41.*phi))*shake)
	var shift:=rotation.x*((.5-anchor.x)*height*_aspect)+rotation.y*((anchor.y-.5)*height)
	_cam.global_transform=Transform3D(rotation,focus+rotation.z*dolly+shift)
	_cam.fov=rad_to_deg(2.*atan2(.5*height,dolly))
	if _focus:
		var margin:=maxf(.115,span*.31) if depth<0. else depth
		_focus.pull(_cam,dolly+margin,span,aperture)

func frame(key:String,t:float,u:float,speaker:String,mouth:float)->void:
	_elapsed=maxf(t,0.)
	_squeeze=.0
	_speaker=speaker
	_utterance=clampf(mouth,0.,1.)
	_aspect=clampf(_cam.get_viewport().get_visible_rect().size.aspect(),.31,3.)
	_small=_aspect<.92
	_hero.visible=false
	if _other:_other.visible=false
	if _terminal:_terminal.visible=false
	if _spall:_spall.visible=false
	_practical.light_energy=0.
	if _fx:_fx.clear()
	if _spark:_spark.visible=false
	var p:=clampf(u,0.,1.)
	match _group:
		"initial":_initial(key,t,p)
		"chief":_chief(key,t,p)
		"shard":_shard(key,t,p)
		"echo":
			_load_deck(1 if key=="corner_a" else 7)
			_echo(key,t,p)
		"heavy":_heavy(key,t,p)
	_first.attach(_hero,false)
	if _other:_second.attach(_other,_group=="chief")
	_earbud.visible=_hero.visible and (not _hero.face or _hero.face.visible)
	if _earbud.visible:
		_earbud.global_transform=_joint(_hero,"head")*Transform3D(Basis(Y,-PI*.5),EAR)
	if _wound:
		_wound.visible=_hero.visible and ((_group=="chief" and key in ["jam","strike"]) or (_group!="chief" and key!="splinter"))
		if _wound.visible:_wound.global_transform=_palm()
	if _location:_location.seek(t)

func _initial(key:String,t:float,u:float)->void:
	var f:=smoothstep(.0,1.,u)
	if key=="holdfire":
		_holdfire(t,u)
		return
	var center:=CENTER
	_pool(center,Vector3(-.73,1.92,-.81),Vector3(.64,1.85,.447),.68,1.66)
	_begin(_hero,center,0.,"knife")
	# A single diegetic wrist display makes the first false positive explicit.
	var dip:=smoothstep(.302,.467,u)
	var drop:=smoothstep(.803,.945,u)
	var tighten:=smoothstep(.816,.964,u)
	var static_hit:=_pulse(t,.03,.176,.58)
	var repeat:=_pulse(u,.252,.292,.356)
	var recoil:=_pulse(u,.49,.526,.626)
	var resolve:=_pulse(u,.851,.898,.949)
	var denial:=_pulse(u,.089,.244,.336)
	var swallow:=_pulse(u,.744,.805,.845)
	var tremble:=0. if _reduced else .0023*sin(t*6.2)+.0014*sin(t*11.7)
	# Set the wrist, recoil once from the readout, then deliberately drop it.
	var wrist:=center+Vector3(.101-.33*drop,1.344-.415*drop+tremble,-.478+.182*drop)
	wrist+=Vector3(-.021,-.033,.04)*recoil+Vector3(.013,.027,.018)*swallow
	var hand:=Basis.from_euler(Vector3(-.191-.78*drop-.12*recoil,-1.26+.92*drop,.90-.97*drop-.094*recoil))
	_hero.head_turn=Vector3(-.064-.498*dip+.61*tighten-.048*swallow,.205-.257*dip-.179*tighten-.127*denial,.057+.038*denial-.076*drop)
	_hero.chest_turn=Vector3(-.02-.083*dip+.101*tighten,.103+.131*tighten-.074*denial,.016+.027*swallow)
	_hero.head_turn+=Vector3(-.083*static_hit+.078*repeat-.12*resolve,.114*static_hit-.164*repeat,.085*repeat+.071*static_hit)
	_hero.chest_turn+=Vector3(-.095*repeat+.069*recoil-.043*resolve,-.06*repeat,.052*denial-.042*resolve)
	var cycle:=fposmod(t*.364,1.)
	_play(_hero,"idle",cycle,"alert")
	var lens:=_joint(_hero,"head")
	var curl:=.119+.079*denial+.066*repeat
	var listen:=_touch_ear(lens,curl)
	var lift:=1.-smoothstep(.288,.449,u)
	var point:=wrist.lerp(listen.origin,lift)+Vector3(-.204,.033,-.161)*sin(lift*PI)
	point+=Vector3(-.058,-.038,-.021)*(1.-smoothstep(0.,.047,u))
	var pole:=Vector3(-.658,-.981,-.413).lerp(Vector3(-.63,-.73,-.47),1.-lift)
	var halfway:=Basis.from_euler(Vector3(.87,-.63,.284))
	var axes:=_wrist_arc(hand,halfway,listen.basis,lift)
	var clench:=.427+.543*tighten+.179*recoil+.089*swallow
	_grip(_hero,true,point,axes,lerpf(clench,curl,lift),pole)
	# The blade hangs at the right thigh until the decision to leave.
	var ready:=Vector3(.303+.05*tighten,.913+.136*tighten,-.168-.164*tighten)
	ready+=Vector3(.017,.048,-.061)*repeat+Vector3(-.012,.046,-.009)*resolve
	_grip(_hero,false,center+ready,Basis.from_euler(Vector3(-1.37+.436*tighten,-.22-.152*repeat,-.46+.153*resolve)),.855+.13*tighten)
	var mood:="alert" if u<.157 else "anguish" if u<.837 else "stern"
	_squeeze=.63*swallow+.45*resolve
	_play(_hero,"idle",cycle,mood,"周恪",Vector2(.07+.29*repeat,-.7*dip+tighten*.81))
	_terminal.visible=true
	_terminal.update(u,t,_reduced)
	var forearm:Vector3=_point(_hero,"wrist_l")-_point(_hero,"elbow_l")
	var x:=forearm.normalized()
	var normal:=Vector3(.07,.91,.39).lerp(Vector3(-.99,.114,.01),lift)
	var z:=(normal-x*normal.dot(x)).normalized()
	var y:=z.cross(x)
	var panel:=_point(_hero,"elbow_l")+forearm*.527+z*.121
	_terminal.global_transform=Transform3D(Basis(x,y,z),panel)
	_practical.position=panel+.135*z
	_practical.light_color=Color("85d8e4").lerp(Color("ff6744"),smoothstep(.488,.5,u))
	_practical.light_energy=(.018+.074*smoothstep(.484,.516,u))*(1.-drop)*(1.-lift)
	var screen:=panel+z*.013
	if u<.485:
		var push:=smoothstep(.0,.41,u)
		var focus:=_point(_hero,"eyes")-Y*(.167-.12*push+.033*dip)
		var eye:=center+Vector3(-.766+.262*push,1.471+.135*push,-1.77+.77*push)
		_frame(eye,focus,1.19-.474*push,.942-.33*push,Vector2(.5 if _small else .451,.392),-.011,.00087)
	elif u<.752:
		var slide:=smoothstep(.48,.76,u)
		# First-person insert: keep the wearer behind the virtual lens.
		if _hero.face:_hero.face.visible=false
		var eye:=screen+z*(.254-.071*slide)+x*(.046-.066*slide)+y*.014
		_frame(eye,screen,.153-.027*slide+.008*recoil,.184,Vector2(.5,.426+.032*recoil),.025-.035*slide+.029*recoil,.001,y)
	else:
		var push:=smoothstep(.745,1.,u)
		var focus:=_point(_hero,"eyes")-Y*(.049-.016*push)
		var eye:=center+Vector3(.486-.264*push,1.317+.20*push,-.822+.154*push)
		_frame(eye,focus,.69-.149*push,.584-.104*push,Vector2(.5 if _small else .554,.413),-.011,.0009)

## Correct the rifle's lateral offset and rotating butt pad. A line from
## the guard's root to the concrete would miss the chip by nearly 15 cm.
func _bore(delta:Vector3)->Vector2:
	var flat:=Vector2(delta.x,delta.z).length()
	var offset:=Sight.muzzle("rifle",0.).x
	var yaw:=atan2(-delta.x,-delta.z)+asin(offset/flat)
	var range_z:=sqrt(flat*flat-offset*offset)
	var pitch:=atan2(delta.y-1.45,range_z)
	for i in 3:
		var muzzle:=Sight.muzzle("rifle",pitch)
		pitch=atan2(delta.y-muzzle.y,range_z+muzzle.z)
	return Vector2(yaw,pitch)

func _holdfire(t:float,u:float)->void:
	var sentry:=CENTER+Vector3(-1.63,0,-1.87)
	var close_set:=1.-smoothstep(.42,.68,_aspect)
	# Constant world speed and a measured stride period keep the approaching
	# boots planted. Only the camera eases across this cut.
	var velocity:=Vector2(0.,-2.91)
	var stride:=fposmod(Gait.cadence(velocity)*t+.315,1.)
	var course:=.503
	var approach:=CENTER+Vector3(1.24-.71*close_set,0,1.96)
	approach+=Basis(Y,course).z*(2.05-t)*velocity.length()
	var wall:=Vector3(-3.193+.49*close_set,.912,-6.482)
	var evade:=smoothstep(1.398,1.947,t)
	var lower:=smoothstep(2.37,2.93,t)
	var track:=_bore(approach+Y*1.281-sentry)
	var away:=_bore(wall-sentry)
	var yaw:=lerp_angle(track.x,away.x,evade)
	var check:=_pulse(t,.38,1.146,1.531)
	# The muzzle first comes off the chest, then swings through clear air.
	# At exactly 2.05 s both angles settle on the surveyed concrete face.
	var lift:=_pulse(t,1.131,1.572,2.027)
	var listen:=_pulse(t,.175,.443,.965)
	var commit:=_pulse(t,1.043,1.312,1.579)
	var glance:=_pulse(t,2.243,2.515,2.96)
	var pitch:=lerpf(track.y,away.y,evade)+.238*lift-.071*check-.331*lower
	pitch+=.029*listen-.043*commit-.034*glance
	_pool(sentry,Vector3(-.73,1.76,.981),Vector3(.836,1.82,-.617),.83,1.27)
	_begin(_hero,approach,course,issued)
	var flinch:=_pulse(t,2.152,2.296,2.714)
	_hero.locomotion(velocity,stride)
	var notice:=_pulse(t,1.516,1.838,2.214)
	_hero.chest_turn=Vector3(-.174*flinch,.109*flinch,.128*flinch)
	_hero.head_turn=Vector3(-.095*flinch+.061*notice,.314*flinch+.261*notice,-.138*flinch-.077*notice)
	_play(_hero,"run",stride,"stern","周恪")
	# The back heel bears his weight as he swings away from the runner.
	# At discharge the root lands exactly on the measured firing mark.
	var pivot:=Vector3(.159,0.,.104)
	_begin(_other,sentry+Basis(Y,away.x)*pivot-Basis(Y,yaw)*pivot,yaw,"rifle")
	var age:=t-2.05
	var fire:=age>=0. and age<.414
	var phase:=age/.414 if fire else 0.
	_other.head_turn=Vector3(.097*check+.047*lift,-.149*check+.226*evade+.14*lower,.106*check)
	_other.head_turn+=Vector3(.083*listen-.071*commit,.169*listen-.137*commit+.219*glance,.148*listen-.087*commit)
	_other.chest_turn=Vector3(-.035*listen+.047*commit,.039*listen-.073*glance,-.035*commit)
	_play(_other,"shoot" if fire else "aim",phase,"fear","",Vector2.ZERO,pitch)
	var muzzle:=_point(_other,"muzzle")
	var eye:Vector3
	var target:Vector3
	if t<1.297:
		var close:=smoothstep(0.,1.298,t)
		eye=sentry+Vector3(1.393-.216*close,1.292+.156*close,1.184+.35*close)
		target=_point(_other,"eyes").lerp(muzzle,.328+.027*check)
		_frame(eye,target,.86-.203*close,.91,Vector2(.5,.411),-.018,.0018,Y,1.,.467)
	else:
		# The scanner behind the guard prevents the old reverse dolly.
		# Move up the front of that booth as the frame narrows. Anchor the
		# projection to the runner and the real hit, keeping both in focus.
		var narrow:=1.-smoothstep(.427,1.49,_aspect)
		var rise:=1.-smoothstep(.295,.837,_aspect)
		eye=sentry+Vector3(-.961-.11*u-.33*narrow-1.1*rise,
			1.91+.192*u+narrow*1.1+8.09*rise,-1.789+.548*narrow)
		var a:=approach+Y*1.49-eye
		var b:=wall-eye
		var c:=_point(_other,"eyes")-eye
		var gaze:=(a.normalized()+b.normalized()).normalized()
		# A little air above the muzzle helps read the change in bearing.
		var horizon:=gaze.cross(Y).normalized()
		gaze=gaze.rotated(horizon,-.083*narrow-.041*rise)
		var right:=gaze.cross(Y).normalized()
		var vertical:=right.cross(gaze).normalized()
		var d:=eye.distance_to(sentry+Vector3(0.,1.25,1.))
		var half:=.324
		for v:Vector3 in [a,b,c]:
			half=maxf(half,absf(v.dot(right)/v.dot(gaze))/(.759*_aspect))
			half=maxf(half,absf(v.dot(vertical)/v.dot(gaze))/.565)
		half=minf(.615,half)
		target=eye+gaze.rotated(horizon,-atan((.151+.079*narrow)*half))*d
		var kick:=_pulse(age,.0,.031,.218)
		_frame(eye,target,d*2.*half,.0,Vector2(.5,.5),-.014,.002+.01*kick,Y,0.)
	_spall.visible=age>=.021
	_spall.position=wall
	_spall.rotation.y=PI
	if age>=0.:
		# Emission is anchored to the firing instant, including when seeking
		# through recoil or skipping directly to the debris falling away.
		var origin:=sentry+Basis(Y,away.x)*Sight.muzzle("rifle",away.y)
		_spark.trace(origin,wall,_cam.global_position,age)
		_fx.fx("shot",origin,wall,Color("f27659"))
		_fx.fx("concrete",wall,origin)
		_fx.tick(0.)
		_fx.tick(age)


## Keep the index, thumb and blade in the same coordinate convention as
## the glove. The insert uses millimetres on the palm, with +Y to the tips.
func _thumb(curl:float)->Vector3:
	var thumb:=Basis.from_euler(Vector3(-.35*curl+.22,.13,.51*curl-.11))
	return WRIST+Basis(X,PI*.5)*(Vector3(.022,-.053,-.041)+thumb*Vector3(.016,-.066,.013))

func _palm()->Transform3D:
	return _joint(_hero,"wrist_l")*Transform3D(Basis(Z,-Y,X),Vector3.ZERO)

func _chief(key:String,t:float,u:float)->void:
	var c:=CENTER
	var pin:=key=="pin"
	var warn:=key=="jam"
	var end:=key=="strike"
	var lit:=warn or end
	var f:=smoothstep(.0,1.,u)
	# Acceleration to the deck, a short bounce, then a second effort to
	# escape just as the webbing creaks. All curves can be sampled backwards.
	var fall:=pow(clampf(t/.26,.0,1.),1.74) if pin else 1.
	var shock:=_pulse(t,.232,.294,.471) if pin else .0
	var rebound:=_pulse(t,.26,.337,.519) if pin else .0
	var twist:=_pulse(t,.592,.926,1.263) if pin else .0
	var resist:=_pulse(t,1.043,1.223,1.625) if pin else .0
	var glance:=_pulse(t,1.914,2.382,2.779) if pin else .0
	var grapple:=_pulse(t,.735,1.065,1.462) if pin else .0
	var inhale:=_pulse(t,1.561,1.86,2.69) if pin else .0
	var settle:=fall-.069*shock
	# First unseat the knife. The wrist rolls only once the point clears
	# the pouch. The final thrust accelerates into the close-up.
	var draw:=.0 if pin else 1.
	if key=="cut":
		draw=.23*smoothstep(.097,.481,u)+.49*smoothstep(.351,.726,u)+.28*smoothstep(.684,.995,u)
	var turn:=smoothstep(.47,.968,draw)
	var jam:=1. if end else smoothstep(.15,.22,t) if warn else .0
	var cut:=smoothstep(.119,.36,t) if end else .0
	var finish:=_pulse(t,.328,.389,.546) if end else .0
	var hurt:=_pulse(u,.029,.171,.36) if warn else .0
	var insist:=_pulse(u,.352,.471,.628) if warn else .0
	var search:=_pulse(u,.571,.739,.937) if warn else .0
	var protest:=_pulse(u,.15,.237,.354) if warn else .0
	var deny:=(_pulse(u,.201,.264,.319)-_pulse(u,.302,.358,.431)) if warn else .0
	var warning:=_hold(u,.69,.806,.916,1.) if warn else .0
	var gasp:=sin(t*5.25)*.018*jam+.013*inhale
	_pool(c,Vector3(.12,1.35,.96),Vector3(-.745,1.064,-.396),.88,1.09)
	_begin(_other,c,0.,"none")
	_other.chest_turn=Vector3(-.051*jam-.042*insist+gasp-.114*grapple,.103*(draw-jam)+.128*grapple,-.038*jam+.091*shock)
	_other.head_turn=Vector3(-.229-.117*hurt-.123*insist+.065*search+gasp+.181*shock,-.514-.116*settle-.121*insist+.173*search+.23*grapple,.059*draw+.073*search-.166*shock)
	# Pivot his upper body about the grounded belt. Rewinding the generic
	# fall here would drag both boots while the captain hits the deck.
	_other.chest_turn+=Vector3(-.566*(1.-fall)-.082*rebound-.069*protest-.064*warning,.095*twist,-.059*twist+.048*resist)
	_other.head_turn+=Vector3(.164*(1.-fall)-.112*rebound-.12*twist-.101*protest+.069*warning,.207*glance+.167*deny-.14*warning,-.083*rebound-.082*deny+.057*warning)
	var mood:="anguish" if (lit and search<.6) or shock>.3 else "fear"
	var body:=1.
	_play(_other,"death",body,mood)
	# Track two real bones. The receiver rocks with the belt and the
	# protagonist's supporting hand follows the vest as the chest heaves.
	var chest:=_joint(_other,"chest")
	var bracket:=_joint(_other,"hip")*Transform3D(Basis(X,-PI)*Basis(Z,-.085),Vector3(-.18,.031,-.115))
	_radio.global_transform=bracket
	_radio.state(jam,0.,0.,t)
	var switch:=bracket*Vector3(0,.06152-.0032*jam,0.)
	var thumb_axes:=Basis.from_euler(Vector3(-.649,-1.057,-.87+.076*jam))
	var thumb_curl:=.406+.12*jam
	var button:=switch+bracket.basis.y*(.008+.018*(1.-jam))
	var palm:=button-thumb_axes*_thumb(thumb_curl)
	var fore:=c+Vector3(-.394-.062*grapple,.121+.113*shock+.067*grapple,.151+.031*inhale)
	fore+=Vector3(-.064,.254,.122)*(1.-fall)+Vector3(.079,.063,.094)*twist
	fore+=Vector3(.066,.016,-.026)*glance
	palm=fore.lerp(palm,draw)+Vector3(-.013,.08,-.022)*sin(PI*draw)
	var left:=Basis.from_euler(Vector3(-.39-.47*shock,-.14+.34*twist,-1.342+.24*glance)).slerp(thumb_axes,draw)
	_grip(_other,true,palm,left,lerpf(.286+.36*twist-.148*shock,thumb_curl,draw),Vector3(-.841,-.107,-.124))
	_practical.position=switch+Y*.084
	_practical.light_color=Color("72f9db")
	_practical.light_energy=.029*jam

	_begin(_hero,c+Vector3(.556,0,.212),2.317,"none")
	var lift:=smoothstep(.0,.138,t) if end else 0.
	var clamp_point:=chest*Vector3(.079-.032*turn,.072,-.185-.019*turn)
	var pressure:=clamp_point+Vector3(.019,.009,.026)*(1.-settle)
	pressure+=Vector3(-.009,-.018,.012)*(shock+grapple)
	pressure+=Vector3(.002,.084,.019)*turn
	if lit:
		var sting:=1.-smoothstep(.03,.469,t) if warn else .0
		pressure+=Vector3(.029-.047*cut,-.085+.062*sting,.021+.138*cut)
		var brace:=smoothstep(.037,.437,t) if warn else 1.-cut
		pressure+=chest.basis*Vector3(.009,-.116,-.042)*brace
	var axes:=Basis(Y,1.446)*Basis(Z,-1.418+.968*turn-.715*float(lit))
	var fingers:=.302+.246*settle-.416*turn+.177*float(lit)+.146*resist+.108*shock
	_grip(_hero,true,pressure,axes,fingers,Vector3(.223,-.836,.696))
	var danger:=c+Vector3(.432,.988,-.036)
	danger+=Vector3(.088,.187,.026)*(1.-settle)+Vector3(.01,-.079,-.025)*shock
	danger+=Vector3(-.064,.11,.061)*grapple+Vector3(.012,.019,-.015)*inhale
	danger+=Vector3(.054,-.041,.032)*resist+Vector3(-.039,.068,.026)*jam
	danger+=Vector3(-.021,.04,.038)*protest+Vector3(.024,-.024,.013)*warning
	var high:=c+Vector3(.312,1.266,-.047)
	var attack:=c+Vector3(.141,.619,.405)
	var weapon:=danger.lerp(high,lift).lerp(attack,cut)
	weapon+=Vector3(-.113,.034,-.162)*sin(PI*cut)+Vector3(-.016,-.047,.026)*finish
	var right:=Basis.from_euler(Vector3(.244+.208*lift-.105*cut+.152*grapple-.087*shock,1.32+.43*cut-.135*resist,-.17-.16*cut-.138*grapple))
	_grip(_hero,false,weapon,right,1.,Vector3(.904,-.206,-.375))
	_hero.chest_turn=Vector3(-.09-.279*settle+.041*float(lit)-.119*cut-.049*finish-.067*grapple-.064*shock+.035*inhale,.061-.206*cut+.109*grapple,.082-.109*shock)
	_hero.head_turn=Vector3(-.183-.224*settle-.09*cut-.071*finish-.054*shock,-.378+.232*turn-.121*jam,.069+.046*grapple)
	var cock:=_pulse(t,.0,.136,.29) if end else .0
	_hero.chest_turn+=Vector3(.114*cock-.098*resist-.062*rebound,.079*twist-.11*resist-.076*cock,.058*resist)
	_hero.head_turn+=Vector3(-.088*rebound+.067*inhale+.046*cock,-.141*resist+.13*glance,-.079*twist-.052*finish)
	_play(_hero,"kneel",fposmod(t*.45,1.),"stern","周恪",Vector2(.38,-.72),.0,.861+.139*settle)
	_striker.global_transform=_joint(_hero,"hand_r")*Transform3D(Basis(X,PI),Vector3.ZERO)

	# Rotate the blade clear of the belt before extending to the outer
	# corner of the actual palm. The following macro shot completes the cut.
	var grab:=c+Vector3(.318,.159+.033*grapple,.029-.038*grapple)
	grab+=Vector3(-.062,.188,.045)*(1.-fall)+Vector3(.031,.042,.012)*rebound
	grab+=Vector3(.045,.031,-.036)*glance
	var reach:=c+Vector3(.25,.49,.199)
	var hand:=grab.lerp(reach,draw)+Vector3(.064,.095,.001)*sin(PI*draw)
	var outside:=_palm()*Vector3(-.0315,.0685,.023)
	var edge:=Vector3(.023,.07,-1.).normalized()
	var high_edge:=Vector3(-.172,.965,.038).normalized()
	var tip:=(outside-reach).normalized()
	if lit:
		edge=Vector3(.31,.12,-1.).normalized()
		hand=c+Vector3(.331,.143,.063)
	elif draw<=.5:
		edge=edge.slerp(high_edge,smoothstep(.0,.5,draw))
	else:
		edge=high_edge.slerp(tip,smoothstep(.5,1.,draw))
	var clean:=Vector3(1.,-.19,.27).lerp(Vector3(.421,-.83,.445),smoothstep(.42,.943,draw)) if not lit else X
	var tangent:=edge.cross(clean).normalized()
	var knife:=Basis(tangent,edge,tangent.cross(edge))
	if not lit:
		var align:=outside-knife*Vector3(-.003,.293,0.)
		hand=hand.lerp(align,smoothstep(.745,.99,draw))
	_grip(_other,false,hand,knife,.967,Vector3(.829,-.238,-.099))
	# His gaze follows the person above him. Briefly search the visor
	# instead of staring through the far side of the lens.
	var eyes:=_joint(_other,"eyes")
	var line:=eyes.basis.transposed()*eyes.origin.direction_to(_point(_hero,"eyes"))
	var lock:=Vector2(2.47*line.x,3.21*line.y).limit_length(.806)
	var look_aside:=maxf(glance,_pulse(u,.015,.162,.437) if key=="cut" else .0)
	lock=lock.lerp(Vector2(-.52,-.78),look_aside)
	_squeeze=maxf(.97*shock,.74*protest+.45*insist)
	_play(_other,"death",body,mood,"孟川",lock+Vector2(.118*hurt+.193*deny,-.23*search+.189*warning))
	_blade.global_transform=_joint(_other,"hand_r")
	var chief_face:=_point(_other,"eyes")
	match key:
		"pin":
			var eye:=c+Vector3(-1.315+.377*f,1.792-.451*f,.413+.632*f)
			var target:=_point(_hero,"eyes").lerp(chief_face,.565)
			target+=Vector3(.086,.112,-.183)
			_frame(eye,target,1.865-.246*f,1.461,Vector2(.5,.464),-.063+.047*f,.002+.011*shock+.005*grapple,Y,.87,.561)
		"cut":
			var target:=hand.lerp(_blade.global_transform*Vector3(-.003,.27,0.),.306+.306*turn)-Y*.017
			var eye:=c+Vector3(-.298+.079*f,.986-.247*f,-.187-.176*f)
			_frame(eye,target,.537-.18*f,.548-.125*f,Vector2(.5,.454),-.071+.061*f,.0028,Y,.98,.18)
		"jam":
			if t<.48:
				var eye:=bracket.origin+Vector3(.134,.388,-.245)
				_frame(eye,bracket.origin-bracket.basis.x*.017,.206,.242,Vector2(.493,.447),-.035,.001,Y,1.,.084)
			else:
				var eye:=chief_face+Vector3(-.224+.076*f,.536-.031*f,-.282+.062*f)
				_frame(eye,chief_face,.58-.089*f,.516,Vector2(.46,.412),-.202,.0011,Y,1.,.134)
		"strike":
			# Cut back to the goggles before the off-camera impact.
			var lift_lens:=smoothstep(.273,.349,t)
			var phone:=1.-smoothstep(.89,1.70,_aspect)
			# Clear the floor when the safe-width dolly travels back on phones.
			var rise:=lerpf(.412,.311,smoothstep(.31,.456,_aspect))*phone*(1.-lift_lens)
			var eye:=c+Vector3(-.477,.46+rise,.692)
			var target:=_point(_hero,"eyes")+Vector3(.024,.058-.157*cut,-.078)
			target=target.lerp(_point(_hero,"eyes"),lift_lens)
			# A narrow phone needs more room on the blade side during the
			# lift, then a tighter crop to put the contact below the image.
			var portrait:=Vector2(.5+.194*(1.-lift_lens),.418+.149*lift_lens)
			var anchor:=Vector2(.5,.418).lerp(portrait,phone)
			var width:=lerpf(.841+.301*phone,.415-.197*phone,lift_lens)
			var impulse:=.003+.009*cut-.008*lift_lens+.009*finish
			_frame(eye,target,.992-.166*cut-.447*lift_lens,width,anchor,-.08-.042*cut,impulse)


func _splinter(t:float,f:float)->void:
	var c:=LOCK_GATE
	var age:=t-.33
	var hit:=_pulse(age,.0,.087,.528)
	var back:=_pulse(age,.106,.247,.805)
	var recover:=smoothstep(.442,1.643,t)
	var brace:=_pulse(t,.152,.274,.363)
	var wince:=_pulse(t,.431,.695,1.17)
	var inspect:=_pulse(t,.879,1.412,1.893)
	var change:=smoothstep(.721,1.827,t)
	var action:=.278*change
	# Bind the hit to the left rail, before either hand or the rifle recoils.
	# A direct seek to the last piece of debris uses the very same point.
	_play(_hero,"reload",.0,"alert")
	var palm:=_joint(_hero,"hand_l")
	var contact:=palm*Vector3(-.019,.019,-.004)
	var from:=c+Vector3(-2.74,1.631,-3.95)
	_hero.chest_turn=Vector3(.122*hit-.122*back,.247*hit-.075*back,-.163*hit+.062*back)
	_hero.head_turn=Vector3(-.24*hit-.167*back-.169*change,-.323*hit+.162*back,-.147*hit+.071*change)
	_hero.chest_turn+=Vector3(-.031*brace-.057*wince,.069*inspect,.047*wince)
	_hero.head_turn+=Vector3(-.057*brace-.128*wince+.057*inspect,.183*wince+.093*inspect,.087*inspect)
	_play(_hero,"reload",action,"fear")
	var gun:=_joint(_hero,"weapon")
	var stock:=gun*Sight.BUTT
	var support:=gun.affine_inverse()*_joint(_hero,"hand_l")
	var rock:=Basis.from_euler(Vector3(.138*hit-.055*back,-.118*hit,-.13*hit+.063*back))
	gun.basis=rock*gun.basis
	gun.origin=stock-gun.basis*Sight.BUTT+Vector3(.026,.037,.041)*hit
	var left:=gun*support
	var release:=_pulse(t,.373,.62,1.355)
	left.origin+=Vector3(-.171,-.126,.049)*release+Vector3(-.018,.074,.036)*wince
	left.basis=left.basis*Basis.from_euler(Vector3(.43,-.18,-.32)*release+Vector3(.074,-.132,-.293)*wince)
	var flinch:=_pulse(t,.584,.767,.975)
	_grip(_hero,false,gun.origin,gun.basis,1.,Vector3(.81,-.919,.41))
	_grip(_hero,true,left.origin,left.basis,.876-.666*release+.312*flinch,Vector3(-.482,-1.,.094))
	_play(_hero,"reload",action,"fear" if t>.33 else "alert","周恪",Vector2(-.316*recover,-.517*recover))
	var target:=_point(_hero,"eyes").lerp(_point(_hero,"hand_l"),.418+.43*f)
	var eye:=c+Vector3(-1.16+.626*f,1.38-.176*f,-1.308+.449*f)
	_frame(eye,target,.985-.527*f,1.062-.644*f,Vector2(.506,.437),-.024+.064*hit-.027*back,.013*hit+.0017,Y,1.,.381)
	if age>=0. and age<.964:
		_spark.trace(from,contact,_cam.global_position,age)
		_fx.fx("steel",contact,from)
		_fx.fx("soft",contact,from)
		_fx.tick(.0)
		_fx.tick(age)


func _shard(key:String,t:float,u:float)->void:
	var c:=LOCK_GATE
	_pool(c,Vector3(-1.24,1.62,-.84),Vector3(.92,1.62,.24),.45,.85)
	_begin(_hero,c,0.,issued)
	var f:=smoothstep(0.,1.,u)
	if key=="splinter":
		_splinter(t,f)
	elif key=="grip":
		# Flex once to check the wound. He nods on "can", but his hand
		# starts to leave the earpiece as he recognises the cut.
		var test:=_pulse(u,.016,.092,.177)
		var answer:=_pulse(u,.485,.526,.592)
		var doubt:=_pulse(u,.569,.663,.768)
		var match_cut:=_pulse(u,.755,.865,.978)
		var rise:=smoothstep(.107,.272,u)-.207*doubt
		_hero.head_turn=Vector3(-.5+.58*rise,.027+.053*f,-.09*rise)
		_hero.head_turn+=Vector3(-.072*test-.135*answer-.154*doubt-.086*match_cut,.214*doubt-.115*match_cut,.103*test+.075*doubt)
		_hero.chest_turn=Vector3(-.02-.071*answer-.057*match_cut,.08+.103*doubt,-.042-.054*test)
		_listen(rise,t,1.-rise,test,.47+.32*doubt)
		_play(_hero,"idle",fposmod(t*.46,1.),"anguish" if u<.48 or u>.72 else "sad","周恪",Vector2(-.23,-.33+.48*rise))
		var eye:=c+Vector3(-.627+.26*f,1.531,-1.074+.073*f)
		var focus:=_point(_hero,"eyes")-Y*(.033+.117*(1.-rise))
		if u<.48:
			_frame(eye,focus,.719-.226*f,.587-.164*f,Vector2(.521,.41),.015,.004-.002*f)
		else:
			# He recognises the angle of the cut and leans into the radio.
			var insist:=smoothstep(.5,.941,u)
			eye=c+Vector3(.344-.186*insist,1.463+.034*insist,-.775+.257*insist)
			_frame(eye,focus,.492-.142*insist,.379-.084*insist,Vector2(.471,.41),-.023,.0028)
	else:
		var listen:=smoothstep(.278,.461,u)
		var inspect:=_hold(u,.262,.424,.568,.74)
		var turn:=smoothstep(.71,.943,u)
		var refuse:=_pulse(u,.497,.546,.606)-.63*_pulse(u,.594,.625,.697)
		var check:=_pulse(u,.182,.24,.337)
		var glance:=_pulse(u,.666,.725,.815)
		var return_fire:=_pulse(u,.821,.934,1.)
		_hero.head_turn=Vector3(.046-.35*listen+.27*turn,.094-.386*turn,-.122+.107*turn)
		_hero.head_turn+=Vector3(-.101*check+.176*refuse+.101*glance,.142*check-.185*refuse+.172*glance,.089*refuse-.055*glance)
		_hero.chest_turn=Vector3(.023-.058*inspect-.072*return_fire,-.12*turn-.138*return_fire,.034*check)
		_listen(1.-listen,t,inspect,_pulse(u,.387,.445,.52),.47+.54*inspect-.47*turn)
		_play(_hero,"idle",fposmod(t*.46,1.),"numb" if u<.488 else "alert","周恪",Vector2(.21,-.32))
		var eye:=c+Vector3(.968+.48*f,1.711-.304*f,-.896-.117*f)
		var focus:=_point(_hero,"eyes")-Y*(.089+.131*f)
		if u<.461:
			_frame(eye,focus,.978+.296*f,.734+.266*f,Vector2(.49 if _small else .599,.413),.004,.0019)
		elif u<.703:
			var doubt:=smoothstep(.5,.639,u)
			eye=c+Vector3(-.491+.18*doubt,1.392,-.817)
			_frame(eye,_point(_hero,"eyes")-.041*Y,.472-.064*doubt,.368,Vector2(.492,.407),.031,.0013)
		else:
			# The last command turns him towards the transfer hall.
			eye=c+Vector3(-.76-.573*turn,1.279+.186*turn,.634+1.23*turn)
			_frame(eye,_point(_hero,"eyes")-Y*.141,.968+.718*turn,.774+.488*turn,Vector2(.5 if _small else .327,.462),0.,.003)

func _echo(key:String,t:float,u:float)->void:
	var f:=smoothstep(.0,1.,u)
	var scar:=Vector3(5.31,1.443,-5.208)
	if key=="corner_a" or key=="corner_b":
		# Deliberately the same camera transform, down to the eased pan. Music
		# and paint can change; the angle of that scrape is incontrovertible.
		var back:=Vector3(2.195,2.12,.92)
		var close:=Vector3(3.7,1.65,-2.15)
		var focus:=Vector3(5.85,1.83,-5.38)
		if _small:
			close=Vector3(3.8,1.81,-1.93)
			focus=Vector3(5.94,1.833,-5.352)
		var eye:=back.lerp(close,f)
		var target:=focus.lerp(scar,.087*f)
		var height:=2.*eye.distance_to(target)*tan(deg_to_rad(23.-2.*f))
		var min_width:=3.53-.83*f
		_frame(eye,target,height,min_width,Vector2(.5,.472),0.,0.,Y,0.)
		_beam.light_energy=0.
		_edge.light_energy=0.
		return
	var inspect:=key=="kneel"
	var stoop:=smoothstep(.009,.307,u) if inspect else 1.
	var turn:=smoothstep(.275,.643,u) if inspect else 1.
	var withdraw:=.0 if inspect else smoothstep(.046,.45,u)
	var reach:=smoothstep(.417,.692,u) if inspect else 1.-withdraw
	var check:=smoothstep(.04,.709,u) if not inspect else .0
	var c:=Vector3(4.846,.0,-4.904)
	_pool(c,Vector3(-.847,1.624,.717),Vector3(.774,1.931,-.431),.52,.784)
	_begin(_hero,c,-1.08,issued)
	# A real supported kneel keeps the stock and lead foot clear of the
	# elbow pipe. Track along the measured curve in fixtures._elbow().
	var duck:=_pulse(u,.113,.276,.424) if inspect else .0
	var search:=_pulse(u,.356,.479,.616) if inspect else .0
	var compare:=_pulse(u,.36,.548,.821) if not inspect else .0
	var recoil:=_pulse(u,.167,.286,.546) if not inspect else .0
	_hero.chest_turn=Vector3(.123*turn+.015*sin(t*3.)*stoop-.112*duck+.049*recoil,.071*turn-.161*check,-.052*turn)
	_hero.head_turn=Vector3(.077-.137*stoop+.698*turn-.416*check,.422*turn-.663*check,-.062+.086*check)
	_hero.head_turn+=Vector3(-.155*duck+.097*search-.089*compare,-.139*duck+.198*search-.204*compare+.091*recoil,-.053*duck+.083*compare)
	var phase:=fposmod(t*.369,1.)
	var sink:=.746*stoop
	var hip:Vector3=_hero.transform*Vector3(0.,lerpf(.919,.47,sink),.0)
	var hold:=Basis.from_euler(Vector3(-.411-.12*stoop,-.55-.246*stoop,.163))
	var gun:=Transform3D(_hero.basis*hold,hip+_hero.basis*Vector3(.095,.287-.071*stoop,-.259))
	var support:=gun*Transform3D(Basis.from_euler(Vector3(-.22,-.38,1.23)),Vector3(0.,.017,-.245))
	_grip(_hero,false,gun.origin,gun.basis,1.,_hero.basis*Vector3(.7,-1.,.35))
	var trace:=.39*smoothstep(.673,.778,u)+.61*smoothstep(.791,.933,u) if inspect else 1.
	var angle:=lerpf(-.193,.066,trace)
	var spot:=Vector3(5.30,1.388+.079*trace,-5.959)+Z.rotated(Y,angle)*.506
	var guide:=Vector3(.505,.688,-.492).normalized()
	var thumb:=guide.cross(Z).normalized()
	var axes:=Basis(guide.cross(thumb),thumb,-guide)
	var touch:=Transform3D(axes,spot-axes*_index(.143))
	var left:=support.interpolate_with(touch,reach)
	left.origin+=Vector3(-.167,.083,-.099)*sin(PI*reach)
	_grip(_hero,true,left.origin,left.basis,lerpf(.84,.143,reach),_hero.basis*Vector3(-.741,-1.,.115))
	_play(_hero,"kneel",phase,"alert" if inspect else "numb","周恪",Vector2(.24-.813*check,.324-.184*check),.0,sink)
	if inspect and u>.548:
		# See the fingertip on the chipped stripe. The initial rear angle
		# would hide the point of contact behind the silhouette of his head.
		var push:=smoothstep(.552,.942,u)
		var focus:=spot.lerp(_point(_hero,"hand_l"),.23)-Y*.027
		var eye:=Vector3(5.521+.208*push,1.582-.094*push,-4.652-.117*push)
		_frame(eye,focus,.592-.229*push,.617-.214*push,Vector2(.5,.472),-.012,.00071,Y,.85,.146)
	elif inspect:
		var eye:=Vector3(3.369+.467*f,1.742-.308*f,-2.683-.693*f)
		var target:=_point(_hero,"eyes").lerp(spot,.468+.129*f)-Y*.109
		_frame(eye,target,1.439-.409*f,1.294-.351*f,Vector2(.5,.446),-.009,.0021*(1.-stoop),Y,.68,.696)
	else:
		var eye:=Vector3(5.963+.161*f,1.367+.041*f,-3.754-.247*f)
		var target:=_point(_hero,"eyes")-Y*(.051+.041*f)
		_frame(eye,target,.782-.207*f,.593,Vector2(.50 if _small else .472,.441),.01,.0011)


func _cable(elapsed:float,rip:float,recoil:float)->void:
	# The port sits on the top ceramic plate. Both pieces terminate at the
	# same inline connector until the contact breaks at 1.56 seconds.
	var mount:=_joint(_other,"chest")*Transform3D(Basis(Y,PI),Vector3(.104,.035,-.229))
	_socket.global_transform=mount
	var port:=mount*Vector3(0.,0.,.0225)
	var lower:=_receiver.global_transform*Vector3(0.,-.058,0.)
	var connector:=port+Vector3(.044,.094,-.025)
	var dt:=maxf(.0,elapsed-1.56)
	var swing:=sin(dt*13.8)*exp(-dt*2.38)
	var drag:=sin(dt*10.4)*exp(-dt*2.83)
	var split:=smoothstep(.0,.203,dt)
	# Model the loose end as a short pendulum, maintaining a fixed length
	# even as the hand recoils and the spring lead unwinds.
	var angle:=.195-.81*swing-.264*recoil
	var arc:=Vector3(sin(angle),-cos(angle),-.241-.174*drag).normalized()
	var free:=lower+arc*.283
	var fall:=port+Vector3(.048-.039*drag,-.082+.018*swing,-.044)
	var lead_tip:=connector.lerp(free,split)
	var short_tip:=connector.lerp(fall,smoothstep(.0,.256,dt))
	_flex.cable(lower,lead_tip,Vector3(.061-.047*rip,-.014+.023*rip,-.033+.037*rip),.78*swing,split)
	_stub.cable(port,short_tip,Vector3(.022,.012*rip,-.017),.0,split)
	_spark.short_circuit(connector,_cam.global_position,elapsed-1.56,.167)

func _heavy(key:String,t:float,u:float)->void:
	var c:=Vector3(3.2,.0,-35.6)
	var f:=smoothstep(0.,1.,u)
	# All three edits use one performance clock, including the 5.76 s wire cue.
	var elapsed:=t if key=="down" else t+2.4 if key=="wire" else t+8.16
	# A first, weak attempt stalls on the hiss of static. The second
	# finds the lip of the housing and closes around it before the snap.
	var reach:=.58*smoothstep(.224,.846,elapsed)+.42*smoothstep(.89,1.315,elapsed)
	var stall:=_pulse(elapsed,.598,.87,1.094)
	var rip:=smoothstep(1.56,1.91,elapsed)
	var recoil:=_pulse(elapsed,1.56,1.816,2.296)
	var sink:=smoothstep(4.49,7.57,elapsed)
	var ask:=smoothstep(2.284,2.857,elapsed)*(1.-smoothstep(4.221,4.868,elapsed))
	var breath:=(sin(elapsed*12.)*.022+.01*cos(elapsed*23.))*ask
	var rasp:=sin(elapsed*3.46+.24*cos(1.6*elapsed))*.018
	var offer:=_hold(elapsed,3.471,4.36,5.037,5.911)
	var recognize:=_pulse(elapsed,4.903,5.311,6.278)
	var hand_down:=smoothstep(8.216,13.697,elapsed)
	var last_effort:=_pulse(elapsed,13.911,14.636,16.831)
	var heavy_exhale:=_pulse(elapsed,17.042,18.47,21.92)
	var fall:=_pulse(elapsed,.0,.107,.443)
	var pull:=_pulse(elapsed,1.304,1.553,1.693)
	var gasp:=_pulse(elapsed,2.42,2.653,2.891)+_pulse(elapsed,3.128,3.357,3.72)+_pulse(elapsed,3.887,4.142,4.527)
	var slump:=_pulse(elapsed,4.07,4.603,5.87)
	_pool(c,Vector3(.817,1.538,-.738),Vector3(-.627,1.643,.36),.667,1.119)
	_begin(_other,c,0.,"none")
	if _other.face:_other.face.earpiece(false)
	_other.head_turn=Vector3(.193-.132*reach-.181*recoil-.241*sink+.573*ask+breath-.144*fall+.069*gasp-.113*slump,.115+.186*recoil+.236*ask-.115*pull,.053+.174*recoil-.119*ask-.091*pull)
	_other.chest_turn=Vector3(.021-.034*reach-.141*sink+.08*ask-.124*fall+.046*gasp,.057+.042*pull,.053+.101*recoil+.078*fall)
	_other.head_turn+=Vector3(-.112*stall+.156*recognize-.155*hand_down+.183*last_effort,-.149*stall+.144*offer-.202*recognize+.245*last_effort,.092*stall+.067*hand_down-.105*heavy_exhale)
	_other.chest_turn+=Vector3(rasp-.064*stall+.045*recognize-.088*hand_down-.052*heavy_exhale,.099*offer-.072*hand_down,-.082*hand_down+.065*last_effort)
	var cycle:=fposmod(elapsed*.51,1.)
	var crouch:=.841+.159*smoothstep(.0,.112,elapsed)-.033*_pulse(elapsed,.112,.227,.382)
	_play(_other,"kneel",cycle,"fear","",Vector2.ZERO,.0,crouch)
	var knee:=_point(_other,"knee_l")
	var support:=knee+Vector3(-.031,.088,-.049)
	var load:=pull+.57*recoil+.41*last_effort
	support+=Vector3(-.014,.086,.023)*(1.-smoothstep(.0,.134,elapsed))
	var brace:=Basis.from_euler(Vector3(-.426+.111*load,-.018,-1.407-.071*slump))
	_grip(_other,true,support,brace,.288+.234*load+.119*fall,Vector3(-.872,-.817,.256))
	# The ear is a moving attachment. Solve the fingers against the helmet
	# first, then carry the receiver by the resolved hand as it is pulled off.
	var hinge:=_joint(_other,"head")
	var ear:=hinge*Vector3(.202,.094,.004)
	var start:=c+Vector3(.267,.557+.063*fall,-.378)
	var receiver_basis:=hinge.basis*Basis(Y,PI*.5)
	var detached:=c+Vector3(.414+.108*recoil,.889-.188*sink+.031*gasp,-.533+.116*recoil-.018*ask)
	detached+=Vector3(-.068,.032,-.085)*offer+Vector3(.032,.048,.033)*recognize
	detached+=Vector3(-.037,-.081,.067)*hand_down+Vector3(.026,.067,-.064)*last_effort
	detached+=Vector3(.006,-.031,.008)*heavy_exhale+Vector3(.31,.68,-.25)*rasp
	var loose:=Basis.from_euler(Vector3(-.275-.217*sink+.071*gasp,2.196+.18*rip,-.319+.523*sink+.147*recoil))
	loose*=Basis.from_euler(Vector3(.138*offer-.183*hand_down,-.23*offer+.094*last_effort,-.143*recognize+.217*hand_down))
	var orientation:=receiver_basis.slerp(loose,rip)
	var housing:=ear.lerp(detached,rip)
	var grasp:=housing+orientation*Vector3(-.023,-.037,.002)
	var center:=start.lerp(grasp,reach)+Vector3(.142,-.021,-.057)*sin(PI*reach)
	center+=Vector3(.019,-.051,.037)*stall
	var hold:=orientation*Basis(Y,-PI*.5)*Basis.from_euler(Vector3(1.824-.963*rip,-.217,.091))
	var axis:=Basis.from_euler(Vector3(-.543,.154,.523)).slerp(hold,reach)
	var closure:=.247+.571*smoothstep(.94,1.294,elapsed)+.132*pull-.166*stall+.037*recognize-.049*hand_down
	_grip(_other,false,center,axis,closure,Vector3(.958,-.719,-.361))
	_play(_other,"kneel",cycle,"fear","",Vector2.ZERO,.0,crouch)
	housing+=(_point(_other,"hand_r")-center)*rip
	_receiver.global_transform=Transform3D(orientation,housing)
	# Nothing on the line lights during the guard's own halting sentence.
	var carrier:=smoothstep(4.635,4.902,elapsed)*(1.-smoothstep(7.713,7.94,elapsed))
	var pulse:=.72 if _reduced else .71+.12*sin(15.*elapsed)+.15*cos(31.43*elapsed)
	_lightbar.visible=elapsed<1.56 or carrier>.0
	_practical.position=_receiver.global_transform*Vector3(0,.036,.043)
	_practical.light_color=Color("ff9252")
	_practical.light_energy=pulse*carrier*.021

	_begin(_hero,c+Vector3(-.646,0,-1.41),-2.77,issued)
	var hear:=smoothstep(2.963,4.993,elapsed)
	var straighten:=smoothstep(8.181,10.306,elapsed)
	var answer:=smoothstep(.24,.38,u)*(1.-smoothstep(.45,.69,u)) if key=="call" else .0
	var move_on:=smoothstep(.78,.947,u) if key=="call" else .0
	_hero.head_turn=Vector3(-.39+.127*hear+.255*straighten-.335*answer+.036*move_on,-.044-.216*hear+.387*straighten-.355*move_on,.084*hear-.178*answer)
	# The rifle answers the voice before the head comes up. Keep the
	# lowered weapon in the same right hand across the cut to his reply.
	var listen:=_pulse(elapsed,1.591,1.913,2.666)
	var voice:=_pulse(elapsed,4.828,5.649,7.728)
	var quiet:=smoothstep(3.127,5.981,elapsed)
	_hero.chest_turn=Vector3(-.05*hear,.046,.062)
	_hero.head_turn+=Vector3(-.106*listen+.121*voice,.122*listen-.147*voice,-.055*voice)
	_hero.chest_turn+=Vector3(-.061*listen+.064*voice,-.044*voice,.026*listen)
	var respond:=.0
	var weight:=.16+.478*quiet
	var mood:="fear"
	if key=="call":
		var hesitate:=_pulse(u,.033,.078,.143)
		var demand:=_pulse(u,.123,.201,.249)
		var nickname:=_pulse(u,.469,.537,.595)
		var deny:=_pulse(u,.566,.612,.649)-.62*_pulse(u,.631,.658,.708)
		var lock:=smoothstep(.644,.742,u)
		var scan:=_hold(u,.722,.798,.853,.986)
		var settle:=_pulse(u,.854,.935,1.)
		respond=straighten*(1.-move_on)-.147*hesitate
		weight+=.224*hesitate+.211*demand-.59*move_on
		_hero.head_turn+=Vector3(-.118*hesitate-.107*demand-.082*nickname+.093*deny,-.143*hesitate+.205*demand+.133*nickname-.154*deny,.096*demand-.101*nickname)
		_hero.head_turn+=Vector3(-.178*scan+.115*settle,.356*scan-.16*settle,-.057*lock)
		_hero.chest_turn+=Vector3(-.078*demand-.107*nickname-.064*scan+.103*settle,.082*demand-.081*nickname+.215*scan-.129*move_on,-.068*move_on)
		mood="stern" if u>.591 else "anguish" if u>.445 else "fear"
	_listen(clampf(respond,.0,1.),elapsed,.0,.0,weight)
	_play(_hero,"idle",fposmod(elapsed*.46,1.),mood,"周恪",Vector2(.094,-.27+.41*straighten))
	match key:
		"down":
			var eye:=c+Vector3(1.112-.251*f,1.024+.144*f,-1.688+.361*f)
			var target:=_point(_other,"eyes").lerp(housing,.653 if _small else .52)-Y*.103
			_frame(eye,target,1.155-.388*f,1.034-.302*f,Vector2(.497,.422),-.014+.036*recoil,.004*recoil+.005*fall,Y,.987,.41)
		"wire":
			# First the damaged guard forces the name out. The camera cuts
			# to the receiver before the much clearer voice on the line.
			if t<2.258:
				var lift:=smoothstep(.05,1.88,t)
				var eye:=c+Vector3(.461-.239*lift,1.209+.133*lift,-1.364+.178*lift)
				var target:=_point(_other,"eyes")-Y*(.115-.092*lift)
				_frame(eye,target,.766-.252*lift,.687-.231*lift,Vector2(.5 if _small else .494,.448),-.018,.0024)
			else:
				var widen:=smoothstep(2.388,5.554,t)
				var eye:=c+Vector3(.736+.271*widen,.919+.169*widen,-.882-.248*widen)
				var target:=housing.lerp(_point(_other,"eyes"),.031+.402*widen)-Y*.034
				_frame(eye,target,.247+.528*widen,.245+.414*widen,Vector2(.5,.449),.038-.021*widen,.00084,Y,1.,.203+.274*widen)
		"call":
			var eye:=c+Vector3(.136-.21*straighten,1.369+.056*straighten,-.339-.26*straighten)
			# On a phone the longer dolly can pass straight through the
			# kneeling guard's helmet. Slide the lens to the clear shoulder.
			var narrow:=1.-smoothstep(.53,.95,_aspect)
			eye+=Vector3(-.611,.079,-.192)*narrow
			var target:=_point(_hero,"eyes")-Y*.079
			if u<.248:
				_frame(eye,target,.842-.201*straighten,.694-.18*straighten,Vector2(.51 if _small else .56,.421),.023,.002)
			elif u<.466:
				# As the commander orders him to kill the sound, show exactly
				# how far from his own ear the severed handset lies.
				eye=c+Vector3(.932,.858,-1.386)
				target=housing.lerp(_point(_other,"eyes"),.341)-Y*.052
				_frame(eye,target,.772-.162*answer,.689,Vector2(.5,.43),-.023)
			elif u<.73:
				var admit:=smoothstep(.466,.728,u)
				eye=c+Vector3(-.972+.164*admit,1.538,-.703-.079*admit)
				target=_point(_hero,"eyes")-Y*.033
				_frame(eye,target,.501-.137*admit,.45-.108*admit,Vector2(.45 if not _small else .5,.401),-.022,.0018)
			else:
				eye=c+Vector3(.845+.573*move_on,1.249+.332*move_on,-2.706-.53*move_on)
				target=_point(_hero,"chest").lerp(_point(_other,"eyes"),.474)
				_frame(eye,target,1.816+.425*move_on,2.096,Vector2(.5,.423),.0,.001,Y,.84,.936)
	_cable(elapsed,rip,recoil)


func _listen(raise:float,t:float,inspect:=.0,flex:=.0,weight:=.0)->void:
	var cycle:=fposmod(t*.46,1.)
	_play(_hero,"idle",cycle,"alert")
	var head:=_joint(_hero,"head")
	# Let the muzzle sink in the firing hand as the support hand leaves.
	# Reacquire the same rail point, including the final rotation of the gun.
	var gun:=_joint(_hero,"weapon")
	var pivot:Basis=_hero.global_basis
	gun.origin+=pivot*Vector3(.018,-.089,.081)*weight
	gun.basis=gun.basis*Basis.from_euler(Vector3(-.393,-.086,.151)*weight)
	_grip(_hero,false,gun.origin,gun.basis,1.,pivot*Vector3(.72,-.91,.75))
	var rest:=gun*Transform3D(Basis.from_euler(Vector3(-.22,-.38,1.23)),Vector3(0.,.017,-.245))
	if inspect>.0:
		var palm:=Transform3D(Basis.from_euler(Vector3(1.045+.117*flex,-1.169,.08-.191*flex)),Vector3(-.195,1.303+.043*flex,-.447+.024*flex))
		rest=rest.interpolate_with(_hero.global_transform*palm,inspect)
		rest.origin+=pivot*Vector3(-.127,.017,-.058)*sin(PI*inspect)
	var touch:=_touch_ear(head,.15)
	var bent:=pivot*Basis.from_euler(Vector3(.537,-.506,.517))
	var pose:=Transform3D(_wrist_arc(rest.basis,bent,touch.basis,raise),rest.origin.lerp(touch.origin,raise))
	pose.origin+=pivot*Vector3(-.148,-.01,-.072)*sin(raise*PI)
	var direction:=Vector3(-.317,-1.,.228).lerp(Vector3(-.658,-.981,-.413),raise)
	var closure:=lerpf(.845,.164+.459*flex,inspect)
	_grip(_hero,true,pose.origin,pose.basis,lerpf(closure,.15,raise),pivot*direction)
