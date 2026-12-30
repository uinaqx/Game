## Tactile matches across the two awakenings.
## Each shot is seekable. The camera, lights and joint angles are absolute
## transforms from that shot's local film clock, also during a checkpoint load.
extends Node3D
const Prop=preload("res://shots/relic.gd")
const SetDressing=preload("res://shots/insert_set.gd")
const DURATIONS:={"habit":3.1,"slash":1.6,"reload":3.5,"lighter":4.6,"take":1.85,"scar":2.3,"pocket":4.05}
const POP:=1.24
const CLICK:=2.44
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const BASE:=Vector3(0,.029,0)
const PALM:=Vector3(.0,.05,.017)
const CUT_A:=Vector3(-.0315,.0685,.017)
const CUT_B:=Vector3(.027,.0303,.017)
var _cam:Camera3D
var _quality:=1
var _key:=""
var _set
var _hand
var _object
var _mirror
var _grip
var _assault:MeshInstance3D
var _receiver:ShaderMaterial
var _rig:=PackedVector4Array()
var _aspect:=1.77778
var _operator:=1.

func setup(camera:Camera3D,quality:int,reduced:bool,_group:String)->void:
	_cam=camera
	_quality=clampi(quality,0,2)
	_operator=.0 if reduced else 1.
	_cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	_cam.keep_aspect=Camera3D.KEEP_HEIGHT
	_cam.near=.002
	_cam.far=4.

func _new(kind:String):
	var obj=Prop.new()
	_set.add_child(obj)
	obj.setup(kind,_quality)
	return obj

func _load(shot:String)->void:
	if is_instance_valid(_set):_set.free()
	_hand=null
	_object=null
	_mirror=null
	_assault=null
	_grip=null
	_receiver=null
	_key=shot
	_set=SetDressing.new()
	add_child(_set)
	_set.load_set(_cam,shot,_quality)
	if shot in ["slash","reload","scar"]:_hand=_new("palm_l")
	if shot=="habit":_hand=_new("bare_r")
	if shot in ["take","pocket"]:_hand=_new("palm_r")
	if shot in ["take","pocket","habit","lighter"]:_object=_new("lighter")
	if shot in ["lighter","take"] and _quality>0:_mirror=_new("lighter")
	if shot=="slash":_object=_new("knife")
	if shot=="reload":_rifle()
	if shot=="lighter":_object.prime_flame()

func frame(key:String,_t:float,u:float,_speaker:String,_mouth:float)->void:
	if not DURATIONS.has(key):return
	if _key!=key:_load(key)
	if is_inside_tree():
		var size:=get_viewport().get_visible_rect().size
		_aspect=size.x/maxf(1.,size.y)
	var s:=clampf(u,0.,1.)*float(DURATIONS[key])
	match key:
		"habit":_habit(s)
		"lighter":_burn(s)
		"take":_collect(s)
		"slash","reload","scar":_palm_match(s,key)
		"pocket":_pocket(s)

func _view(aim:Vector3,offset:Vector3,height:float,width:float,roll:float=0.)->void:
	var center:=aim
	var focal:=minf(maxf(height,width/maxf(_aspect,.24)),offset.length()*2.62)
	_cam.fov=rad_to_deg(2.*atan2(.5*focal,offset.length()))
	var up:=Basis(offset.normalized(),roll)*Y
	_cam.look_at_from_position(center+offset,center,up)

func _sv(a:float,b:float,t:float)->float:
	return smoothstep(a,b,t)

func _pulse(t:float,a:float,b:float,d:float,e:float)->float:
	return smoothstep(a,b,t)-smoothstep(d,e,t)

func _snap(t:float,a:float,b:float)->float:
	# A short overtravel and a restrained spring return.
	var f:=smoothstep(a,b,t)
	var d:=maxf(0.,t-b)
	return f*(1.-.054*sin(d*43.)*exp(-24.*d))

func _habit(t:float)->void:
	var turn:=_snap(t,.275,.48)-_snap(t,.803,.97)+_snap(t,1.607,1.83)-_snap(t,2.26,2.46)
	var flick:=_pulse(t,.125,.315,.4,.62)+_pulse(t,1.47,1.65,1.76,2.02)
	var press:=_pulse(t,.564,.793,.838,1.11)+_pulse(t,1.927,2.221,2.269,2.59)
	# A casual flick, then a second one with a smaller backswing. The heel
	# turns with the case while the thumb and index finger keep their seats.
	var wind:=_pulse(t,.027,.189,.212,.346)+.72*_pulse(t,1.28,1.502,1.556,1.728)
	var recoil:=_pulse(t,.47,.531,.559,.741)+_pulse(t,1.81,1.896,1.944,2.122)
	var beat:=flick-press*.63-.53*wind+.47*recoil
	var travel:=smoothstep(.0,3.1,t)
	var wiggle:=sin(t*4.11)
	var surface:=Basis.from_euler(Vector3(-.065-.041*beat,-.17+.27*travel-.035*wiggle,-.074-.095*beat+.035*wiggle))
	surface*=Basis(Y,.083*wind-.064*recoil)
	var base:=Vector3(.002*wiggle,.119+.003*beat+.002*sin(t*3.),-.001)
	base+=Vector3(.002,.003,-.004)*(recoil-wind)
	_object.transform=Transform3D(surface,base)
	_object.state(turn,0.,0.,t)
	var wrist:=surface*Basis(Z,-1.283)*Basis(X,-.067)*Basis(Y,.014)
	var lift:=surface*Vector3(-.0463,-.0178,-.0231)
	_hand.transform=Transform3D(wrist,base+lift)
	var thumb_swing:=_pulse(t,.235,.465,.502,.755)+_pulse(t,1.585,1.835,1.858,2.22)
	var contact:=Vector3(.002,.037,.015)
	contact+=Vector3(-.001,.012,.001)*flick
	contact+=Vector3(-.023,.004,-.001)*thumb_swing
	contact+=Vector3(-.027,.009,-.003)*press
	var point:Vector3=_hand.hand.to_local(base+surface*contact)
	_hand.hand.fingers(Vector4(.824,.807,.857,.885)+Vector4(.007,.009,.018,.019)*flick+Vector4(.0,.0,.013,.031)*press,.334,Vector4(-.039,.184,.182,.416),Vector4(.092,.178,.136,-.164))
	var saddle:Vector3=_hand.hand.to_local(base+surface*Vector3(-.028,.004,.001))
	_hand.hand.thumb(point*1000.,saddle*1000.)
	_hand.hand.contact(_object,_object.cap)
	var mid:=base+surface*Vector3(-.004,.024,.002)
	_view(mid+Vector3(.0,-.004,.0),Vector3(.056-.072*travel,.043,.274),.133-.023*travel,.127-.016*travel,-.051)

func _rifle()->void:
	# Use the identical carbine and magazine that leave the preceding shot.
	# Only the magazine slides independently within this insert.
	_grip=_new("palm_r")
	_grip.hand.fingers(Vector4(.488,.666,.551,.609),.87,Vector4(-.335,-.24,-.267,-.253),Vector4(.018,.12,.395,.066))
	_grip.hand.thumb(Vector3(-23.,84.,48.))
	_assault=MeshInstance3D.new()
	_assault.name="Carbine"
	_assault.mesh=load("res://cast/op_rifle.res")
	_assault.custom_aabb=AABB(Vector3(-.13,-.23,-.68),Vector3(.26,.51,1.02))
	_receiver=ShaderMaterial.new()
	_receiver.shader=load("res://cast/op_field.gdshader")
	_receiver.set_shader_parameter("detail",float(_quality))
	_assault.material_override=_receiver
	_set.add_child(_assault)
	_rig.resize(81)
	for j in 27:
		_rig[j*3]=Vector4(1,0,0,0)
		_rig[j*3+1]=Vector4(0,1,0,0)
		_rig[j*3+2]=Vector4(0,0,1,0)

func _palm_match(t:float,key:String)->void:
	var slash:=key=="slash"
	var reload:=key=="reload"
	var injury:=1.
	var splay:=.76
	var flex:=Vector4(.086,.11,.157,.188)
	var roll:=.12
	var torsion:=-.18
	var recoil:=.0
	var drift:=O
	var fov:=.158
	var width:=.144
	var aim:=PALM-Y*.003
	var thumb:=Vector3(73.,85.,17.)
	if slash:
		injury=_sv(.29,.62,t)
		recoil=_pulse(t,.48,.76,.91,1.6)
		# The little finger on the struck edge folds first. The index
		# follows a few frames later and opens first after the recoil.
		var close:=Vector4(_pulse(t,.621,.867,.914,1.386),_pulse(t,.585,.839,.954,1.44),
			_pulse(t,.538,.804,.988,1.48),_pulse(t,.492,.78,1.021,1.53))
		flex+=Vector4(.247,.314,.381,.427)*close
		splay-=.34*recoil
		thumb+=Vector3(-13.,-16.,21.)*_pulse(t,.59,.809,.966,1.506)
		roll+=.31*(1.-injury)-.14*recoil
		torsion-=recoil*.16
		drift=Vector3(-.014,.028,-.046)*recoil
		fov=.145+.011*injury
		width=.136+.008*injury
	elif reload:
		var opening:=_sv(.21,1.07,t)
		var closed:=1.-opening
		var touch:=_pulse(t,.8,1.22,1.37,2.64)
		var move:=_sv(1.46,3.5,t)
		flex+=Vector4(.49,.524,.542,.58)*closed-Vector4(.06,.08,.054,.039)*touch
		# He tests the split seam before showing the whole palm.
		var test:=_pulse(t,1.395,1.79,1.917,2.549)
		flex+=Vector4(.087,.166,.227,.273)*test+Vector4(.034,.052,.082,.124)*move
		thumb+=Vector3(-12.,-13.,19.)*test
		roll+=.117*test
		torsion-=.162*test
		splay-=.43*closed
		roll+=-.38*closed-.04*move
		torsion-=.47*closed
		drift=Vector3(-.052,.023,-.063)*closed
		fov=.275-.061*opening-.075*move
		width=.186-.024*opening-.037*move
	else:
		var drop:=_sv(.0,2.24,t)
		flex+=Vector4(.087,.094,.15,.18)*(1.-drop)
		roll=-.43+.55*drop
		torsion=.17-.35*drop
		drift=Vector3(-.034,.028,-.008)*(1.-drop)
		fov=.24-.082*drop
		width=.188-.044*drop
		aim-=Vector3(.015,.015,0.)*(1.-drop)
		# Repeat the involuntary clench, then deliberately show the scar.
		var memory:=_pulse(t,.411,.876,1.147,1.929)
		flex+=Vector4(.091,.148,.197,.26)*memory
		thumb+=Vector3(-15.,-11.,22.)*memory
		roll-=.117*memory
		torsion+=.214*memory
	var jitter:=_operator*(.00051+recoil*.0025)
	var basis:=Basis.from_euler(Vector3(-.22,torsion,roll))
	var shift:=Vector3(sin(17.*t),cos(t*19.2),sin(t*26.7))*jitter
	_hand.transform=Transform3D(basis,PALM+drift+shift-basis*PALM)
	_hand.hand.show_wound(injury)
	if not reload:
		_hand.hand.fingers(flex,splay)
		_hand.hand.thumb(thumb)
	if slash:
		# Guard and grip travel with the tip. Only the honed end traverses
		# the palm, on the exact ulnar-to-radial line of the matching shots.
		# Reveal and blade share a single travel parameter so the newly
		# opened edge never outruns the point in the macro view.
		var progress:=injury-(1.-_sv(.016,.29,t))+.78*_sv(.62,.921,t)
		var leave:=_sv(.622,1.01,t)
		var co:Vector3=_hand.to_global(CUT_A.lerp(CUT_B,progress))
		co+=Vector3(.072,-.051,.086)*leave+Vector3(-.036,.035,.071)*(1.-_sv(.10,.29,t))
		var blade_basis:=Basis(Z,-2.081+.097*injury)*Basis(X,-.87-.064*leave)*Basis(Y,.31+.121*injury)
		var tip:Vector3=Vector3(-.003,.27,0)
		_object.transform=Transform3D(blade_basis,co-blade_basis*tip+_hand.basis.z*.0006)
		_object.visible=t<1.055
	if reload:
		var slip:=_sv(.29,.932,t)
		var latch:=1.-_sv(.062,.28,t)
		var release:=_sv(.268,.669,t)
		var unfold:=_sv(.271,.953,t)
		_rig[73]=Vector4(0,1,0,-.033*latch)
		_receiver.set_shader_parameter("joints",_rig)
		var angle:=Basis(Z,-.335)*Basis(Y,1.588)*Basis(X,.046)
		var rest:=Vector3(-.044,.084,.028)+Y*.003*sin(t*6.)
		var away:=_pulse(t,.282,.428,.507,.73)
		var offset:=Vector3(.277,.254,-.046)*slip-Z*.016*away
		_assault.transform=Transform3D(angle,rest+offset-angle*Vector3(0,-.065,-.111))
		_assault.visible=t<1.015
		_grip.visible=_assault.visible
		var grip:=Basis(Y,-PI*.5)
		_grip.transform=_assault.transform*Transform3D(grip,Vector3(0,-.002,0))*Transform3D(Basis(Z,1.588)*Basis(X,.062)*Basis(Y,3.02),Vector3(.089,-.018,.032))
		# The left hand is seated around the magazine, releases the catch
		# and opens before being raised to inspect the split glove.
		var mag:=Transform3D(angle*Basis(X,.123)*Basis(Y,-PI*.5),rest-angle*Y*(.033*latch))
		var place:=mag*Transform3D(Basis(Z,1.326)*Basis(X,.377)*Basis(Y,.115),Vector3(.0354,-.02945,-.05949))
		place.origin+=Vector3(-.027,-.013,-.012)*release+Z*.009*away
		_hand.transform=place.interpolate_with(_hand.transform,unfold)
		var forearm:=Vector3(.17,.95,-.271).normalized()
		_hand.hand.wrist(forearm,.84*(1.-unfold))
		var opening_curl:=Vector4(.911,.818,.879,.90).lerp(Vector4(.035,.049,.064,.087),release)
		var bend:=Vector4(-.362,-.08,-.121,-.439)*(1.-release)
		var dip:=Vector4(-.42,.024,-.185,-.42)*(1.-release)
		_hand.hand.fingers(opening_curl.lerp(flex,unfold),lerpf(.169,splay,unfold),bend,dip)
		var toe:=Vector3(37.92,43.62,74.14).lerp(thumb,unfold)
		_hand.hand.thumb(toe,Vector3(42.61,22.35,39.85).lerp(Vector3(42.,51.,15.),unfold))
	var camera_v:=Vector3(.027,.033,.352)
	_view(aim+drift*.68+shift*.24,camera_v,fov,width,.0)

func _tumble(t:float)->Basis:
	# The previous shot leaves her palm just above the floor with the lid
	# to screen left. The first corner hit sends it into a slower somersault.
	if t<.24:
		var start:=Basis.looking_at(-Vector3(.19,.58,.792).normalized(),Vector3(-1.,-.181,.23))
		return start.slerp(_tumble(.24),t/.24)
	var spin:=1.-_sv(.0,1.237,t)
	var angle:=.28-.25*spin+spin*TAU*.78
	var flip:=0.
	if t<.62:flip=lerpf(PI*.5,-PI*.5,(t-.24)/.38)
	elif t<.98:flip=lerpf(-PI*.5,0.,(t-.62)/.36)
	elif t<1.24:flip=.13*sin((t-.98)/.26*PI)
	var kick:=.14*sin(PI*clampf((t-.24)/.38,0.,1.))+.043*sin(PI*clampf((t-.62)/.36,0.,1.))
	return Basis(Y,angle)*Basis(X,-.5*PI+flip)*Basis(Z,kick)

func _arc(t:float,a:float,b:float)->float:
	if t<a or t>b:return 0.
	return (t-a)*(b-t)*.5*9.81

func _base_lift(b:Basis)->float:
	return .00255+absf(b.x.y)*.01745+absf(b.y.y)*.02645+absf(b.z.y)*.00445

func _fall(t:float)->Transform3D:
	var b:=_tumble(t)
	var air:=0.
	# Bounce distances at 35% speed, measured between contact frames.
	var speed:=.35
	if t<.24:
		var accel:=4.905*speed*speed
		var drop:=(.080-.029-accel*.24*.24)/.24
		air=maxf(0.,.080-drop*t-accel*t*t-_base_lift(b))
	if t>=.24:air+=(_arc(t,.24,.62)+.29*_arc(t,.62,.98)+.038*_arc(t,.98,1.22))*speed*speed
	var slide:=pow(maxf(0.,1.-t/1.24),1.72)
	var x:=.174*slide
	var z:=-.107*slide
	var up:=_base_lift(b)+air
	var landing:=Vector3(x,up,z)
	return Transform3D(b,landing-b*BASE)

func _key_object(path:Transform3D,opened:float,stained:float,power:float,t:float)->void:
	_object.transform=path
	_object.state(opened,stained,power,t)
	var shell:Vector3=_object.to_global(BASE)
	var lid:Vector3=_object.cap.to_global(Vector3(.02012,.009,0.))
	var wick:Vector3=_object.to_global(Vector3(-.0062,.05222,0))
	_set.spill(shell,lid,wick,power,path.basis.x,_object.cap.global_basis.x)
	if _mirror:
		var surface:=Basis.from_scale(Vector3(1,-1,1))
		_mirror.transform=Transform3D(surface*path.basis,surface*path.origin)
		_mirror.state(opened,stained,0.,t)
		_mirror.visible=shell.y<.062

func _burn(t:float)->void:
	var open:=_snap(t,1.107,POP)
	var fire:=_pulse(t,1.304,1.542,3.08,3.75)
	fire*=.85+.12*_pulse(t,1.56,1.61,1.71,1.81)-.38*_pulse(t,2.57,2.68,2.75,2.96)
	var wobble:=_pulse(t,1.34,1.54,1.662,2.06)
	var distance:=1.-_sv(.12,1.407,t)
	var push:=_sv(1.42,4.55,t)
	var path:=_fall(t)
	_key_object(path,open,1.-distance,fire,t)
	var shift:=(path*BASE)-Y*.007
	var center:=Vector3(-.010,.006,.001)+shift*Vector3(.84,.65,.85)
	center+=Vector3(.0,.005,-.007)*push+Vector3(.023,.028,.0)*(1.-_sv(.0,.33,t))
	var offset:=Vector3(-.036+.053*push,.162-.048*push,.198+.043*push)
	var view_h:=.112-.034*push+.054*distance
	_view(center,offset,view_h,.142-.033*push+.08*distance,-.038-.021*wobble)

func _collect(t:float)->void:
	var reach:=_sv(.038,.81,t)
	var pinch:=_sv(.79,1.146,t)
	var retrieve:=_sv(1.126,1.85,t)
	var path:=_fall(2.)
	var rot:=Basis(Z,-.201*retrieve)*Basis(X,.194*retrieve)
	path.basis=rot*path.basis
	var rise:=Vector3(.101,.108,.044)*retrieve
	path.origin+=rise+Vector3(.001,.002,.0)*pinch
	_key_object(path,1.-_snap(t,.754,1.111),1.,0.,t)
	var guard:=Basis(Z,1.532-.015*pinch)*Basis(X,.155-.056*pinch)*Basis(Y,3.118+.016*pinch)
	var wrist:=Vector3(.104,.0003,.0512).lerp(Vector3(.0922,-.0003,.0487),pinch)
	var feel:=_pulse(t,.204,.497,.579,.792)
	var approach:=Vector3(.033,.035,.091)*(1.-reach)+Vector3(.003,-.005,.009)*feel
	_hand.transform=path*Transform3D(guard,wrist+approach)
	var flex:=Vector4(.394,.518,.413,.458).lerp(Vector4(.572,.611,.548,.517),pinch)
	flex+=Vector4(-.061,-.047,.006,.037)*feel
	var curl:=Vector4(.329,-.033,.18,.263).lerp(Vector4(.046,-.156,-.072,.256),pinch)
	var tips:=Vector4(-.303,-.002,-.176,-.161).lerp(Vector4(-.309,.1,.059,-.099),pinch)
	_hand.hand.fingers(flex,.354+.052*pinch,curl,tips)
	var mark:=path*(Vector3(.024,.026,.008).lerp(Vector3(.023,.026,.005),pinch)+approach)
	_hand.hand.thumb(_hand.to_local(mark)*1000.,Vector3(-42.,53.,18.))
	var knuckles:Vector3=_hand.to_global(Vector3(.0,.091,.0))
	var fingers:Vector3=_hand.hand.endpoint(0).lerp(_hand.hand.endpoint(1),.5)
	_set.shade_hand(knuckles,fingers)
	_view(Vector3(.0,.018,.002)+rise*.35,Vector3(-.085,.169,.177),.138,.146,-.037)

func _pocket(t:float)->void:
	var breathe:=_operator*sin(t*2.03)
	var brush:=_sv(.06,.824,t)
	var hidden:=1.-_sv(.547,1.76,t)
	var witness:=_pulse(t,.96,2.,2.22,2.55)
	var click:=_snap(t,2.283,CLICK)
	var release:=_sv(2.45,2.76,t)
	var close:=_sv(2.77,3.48,t)
	var hinge:=.32*(click-release)
	var wait:=_pulse(t,1.12,1.691,1.891,2.236)
	var recoil:=_pulse(t,2.417,2.526,2.607,2.869)
	var light_b:=Basis.from_euler(Vector3(-.101+.08*wait,.028-.096*recoil,-.11+.06*click-.084*wait))
	var light_at:=Vector3(-.008,-.007-.03*hidden-.008*close,.010)+Vector3(-.005,.009,.003)*witness+Y*.0007*breathe
	light_at+=Vector3(-.002,.003,.002)*(wait-recoil)
	_object.transform=Transform3D(light_b,light_at)
	_object.state(hinge,1.,0.,t)
	var guard:=Basis(Z,1.571-.217*close)*Basis(X,.091-.028*close)*Basis(Y,3.025+.024*close)
	var wrist:=Vector3(.0828,-.0263,.0615).lerp(Vector3(.069,.002,.062),close)
	var approach:=Vector3(.028,.031,.004)*(1.-brush)+Vector3(.001,.015,0.)*hidden
	_hand.transform=_object.transform*Transform3D(guard,wrist+approach)
	var flex:=Vector4(.582,.725,.795,.775).lerp(Vector4(.456,.647,.676,.745),close)
	var curl:=Vector4(-.257,-.52,-.368,.001).lerp(Vector4(-.024,-.395,-.52,-.127),close)
	var tips:=Vector4(.444,.49,.49,.392).lerp(Vector4(.044,.169,.49,.363),close)
	_hand.hand.fingers(flex,.146+.098*close,curl,tips)
	var end:=Vector3(.016,.039,.009)+approach*.68+Vector3(.001,.009,.001)*hidden
	end+=Vector3(-.002,-.001,.0)*witness+Vector3(-.017,.054,.001)*hinge
	end+=Vector3(-.017,-.015,.009)*close
	var th:Vector3=_hand.to_local(_object.transform*end)*1000.
	_hand.hand.thumb(th,Vector3(-42.,53.,18.))
	var focus:=light_at+Vector3(.011,.039+.016*hidden+.011*close,.006)
	var camera:=Vector3(-.024,.032,.301)
	_view(focus,camera,.176-.044*brush+.026*hidden,.18-.039*brush+.011*hidden,.058)
