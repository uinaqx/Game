## The doorway is the same one on each side of the sight failing. Every pose,
## lens, light and prop is a direct time sample, including restoration mid-shot.
extends Node3D

const Stage=preload("res://shots/vault_set.scn")
const Mist=preload("res://shots/vault_air.gdshader")
const Treatment=preload("res://shots/vault_surface.gdshader")
const Air=preload("res://shots/cab_air.gd")
const Patient=preload("res://shots/vault_patient.gd")
const Gait=preload("res://cast/op_gait.gd")
const Raised=preload("res://shots/vault_target.gd")
const Cast=preload("res://cast/operator.gd")
const Relic=preload("res://shots/relic.gd")
const Effects=preload("res://combat/impact.gd")
const Sidearm=preload("res://cast/op_pistol.res")
const Suppressor=preload("res://cast/quiet_attachment.gd")
const TIP=Suppressor.TIP
const Contact=preload("res://shots/vault_contact.res")
const Print=preload("res://shots/vault_print.webp")
const Typeface=preload("res://ui/body.otf")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const HALF:=PI*.5
const FOCUS:=Vector2(.5,.432)
const AQUA:=Color("a4ebe1")
const WHITE:=Color("e6eee9")
const IVORY:=Color("d6daba")
const BRASS:=Color("efbb68")
const PORT:=Color("ff8551")
const READER:=Vector3(-2.292,1.576,1.594)
const CHAIR:=Vector3(-1.845,0.,2.278)
const FIRING:=Vector3(-.419,0.,1.498)
const SITE:=Vector3(.006,0.,-2.529)
const PISTOL_REST:=Vector3(.029,.052,-.119)
const STRIKE:=Vector3(-.061,1.321,.219)
const FINAL:=Vector3(-.598,0.,-2.774)
const BUNKER:=Vector3(-.08,0.,-3.94)

const KEYS:=["approach","iris","open","threat","trigger","clear","recognise","reach","hold","proof","truth","grief","needle"]

# Local blocking for the last two steps, before he takes her weight.
# Footprints are fixed on the set so the same knees land on a direct seek.
class Rescuer extends Cast:
	const ARRIVAL:=Vector3(-1.098,0.,-1.815)
	const HEADING:=-.794
	const BRACED_FOOT:=Vector3(.152,.084,-.542)
	var landing:=-1.

	func _mix()->void:
		super._mix()
		Raised.ease_stride(_m)
		if landing>=.0 and _action=="idle":
			# Draw the pistol briefly to the body before it slips to his right.
			# Arrive at its authored release point already moving away from both legs.
			var q:=clampf(landing/.191,.0,1.)
			var pull:=global_basis.inverse()*Vector3(-.022,.003,-.024)*(6.75*q*q*(1.-q))
			for i in 2:_m.hands[i].origin+=pull
		if _action not in ["kneel","cradle"]:return
		# Open the near knee outside her sleeve and keep it there through
		# the whole lift. The other boot stays anchored on its toe.
		var t:=landing if _action=="kneel" else 3.4
		var lead:=smoothstep(.21,.568,t)
		var transfer:=smoothstep(.479,.866,t)
		var stride:=smoothstep(.785,1.252,t)
		var fold:=smoothstep(.894,1.456,t)
		var start:=Transform3D(Basis(Y,HEADING),ARRIVAL)
		var a:=start*Vector3(-.159,.084,-.104)
		var b:=start*Vector3(.159,.084,.104)
		var middle:=Vector3(-1.046,.084,-2.61)
		var left:=a.lerp(middle,lead).lerp(FINAL+BRACED_FOOT,stride)
		left.y+=.061*sin(PI*lead)+.096*sin(PI*stride)
		# Right boot rolls on the toe as the knee touches down.
		var toe:=Vector3(.0,-.084,-.196)
		var end:=Basis(Y,-HALF)*Basis.from_euler(Vector3(-1.038,-.1,0.))
		var flat:=Basis(Y,-.839)
		var turn:=Basis(Y,HEADING-.18).slerp(flat,transfer).slerp(end,fold)
		var rear:=FINAL+Vector3(-.243,.212,.18)
		var right:=b.lerp(rear+end*toe-turn*toe,transfer)
		right.y+=.093*sin(PI*transfer)
		var basis_l:=Basis(Y,lerpf(lerpf(HEADING+.10,-.42,lead),-HALF+.626,stride))
		_m.knees[0]=_m.knees[0].lerp(Vector3(-1.15,.0,-1.),stride)
		var feet:=[Transform3D(basis_l,left),Transform3D(turn,right)]
		var load:=-.028*sin(PI*lead)+.041*sin(PI*transfer)-.029*sin(PI*stride)
		_m.hip.x+=load
		_m.hip.y-=.046*sin(PI*lead)+.051*sin(PI*transfer)+.019*sin(PI*stride)
		_m.pelvis=Basis(Y,.101*sin(PI*transfer)-.14*sin(PI*stride))*Basis(Z,-load)
		for i in 2:
			_m.feet[i]=global_transform.affine_inverse()*feet[i]
			var socket:Vector3=_m.hip+_m.pelvis*Vector3((2*i-1)*HIP_X,.0,.0)
			var offset:=_m.feet[i].origin-socket
			var limit:=sqrt(maxf(.1,.883*.883-offset.x*offset.x-offset.z*offset.z))
			_m.hip.y=minf(_m.hip.y,_m.feet[i].origin.y+limit)
		for i in 2:_m.feet[i].origin-=_m.hip

var cam:Camera3D
var hero:Rescuer
var heavy:Raised
var doctor:Patient
var _hand:Relic
var stage:Node3D
var box:Relic
var lighter:Relic
var sidearm:MeshInstance3D
var _sleeves:MeshInstance3D
var _jacket:Suppressor
var _air:Air
var _real:ShaderMaterial
var _impostor:ShaderMaterial
var _scanner:Node3D
var _projector:MeshInstance3D
var _scanbar:MeshInstance3D
var _scan_label:Label3D
var _warning_dot:MeshInstance3D
var _light:SpotLight3D
var _front:OmniLight3D
var _cool:DirectionalLight3D
var _fill:OmniLight3D
var _arc:OmniLight3D
var _flash:OmniLight3D
var _sun:SpotLight3D
var _bright:MeshInstance3D
var _beam:MeshInstance3D
var _floor:MeshInstance3D
var _implant:MeshInstance3D
var _needle:MeshInstance3D
var _sparks:MeshInstance3D
var _room:Node3D
var _vitals:Node3D
var _sweep:MeshInstance3D
var _fx:Effects
var _firing_at:=O
var _struck_at:=O
var _standby:OmniLight3D
var _scope:OmniLight3D
var _reader_haze:MeshInstance3D
var _ribbon:MeshInstance3D
var _steam:Array[MeshInstance3D]=[]
var _glints:Array[MeshInstance3D]=[]
var _peaks:Array[MeshInstance3D]=[]
var _env:Environment
var _weapon_start:=Transform3D.IDENTITY
var _drop_at:=Vector3.ZERO
var _view:=Vector3.ZERO
var _low:=false
var _level:=1
var _still:=false
var _aspect:=1.7778
var _portrait:=0.
var _name:=""
var _x:=0.
var _sec:=0.
var _u:=0.
var _voice:=0.
var _power:=1.
var _emp:=0.
var _truth:=0.
var _revealed:=0.
var _scan:=0.
var _door:=0.
var _act:=0
var _seed:=0.

func _player(role:String)->Cast:
	var actor:Cast=Raised.new() if role=="heavy" else (Patient.new() if role=="doctor" else Rescuer.new())
	add_child(actor)
	actor.setup(role,_level)
	actor.weapon("none")
	return actor

func _prop(kind:String)->Relic:
	var item:=Relic.new()
	add_child(item)
	item.setup(kind,_level)
	return item

func setup(camera:Camera3D,quality:int,reduced:bool,_group:String)->void:
	cam=camera
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.near=.013
	cam.far=38.
	cam.h_offset=0.
	cam.v_offset=0.
	_level=clampi(quality,0,2)
	_low=_level==0
	_still=reduced
	_air=Air.new(self,_level,reduced)
	_env=_air.env(Color("152023"),Color("c4d7dc"),.43,Color("7a9294"),.0117)
	cam.environment=_env
	_real=ShaderMaterial.new()
	_real.shader=Treatment
	_impostor=ShaderMaterial.new()
	_impostor.shader=Treatment
	_impostor.set_shader_parameter("veil",1.)
	for layer in [_real,_impostor]:
		layer.set_shader_parameter("fidelity",float(_level))
		layer.set_shader_parameter("occlusion",Contact)
	stage=Stage.instantiate()
	add_child(stage)
	for batch in stage.get_children():
		batch.material_override=_impostor if batch.name=="Veil" else _real
		if batch.name in ["Veil","Reader","Walkway","Pool","Sparks","Tunnel","Clinic","Outpost","Records","Backup","Injector"]:
			batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scanner=stage.get_node("Reader")
	_scanner.position=READER
	_scanner.rotation.y=.57
	_implant=stage.get_node("Backup")
	_needle=stage.get_node("Injector")
	_sparks=stage.get_node("Sparks")
	_floor=stage.get_node("Pool")
	_floor.position=SITE+Vector3(-.127,.004,-.458)
	_room=Node3D.new()
	add_child(_room)
	_vitals=Node3D.new()
	_room.add_child(_vitals)
	_vitals.transform=Transform3D(Basis(Y,-HALF),Vector3(3.428,0.,-4.46))
	hero=_player("hero")
	heavy=_player("heavy")
	doctor=_player("doctor")
	_hand=_prop("bare_l")
	_hand.hand._sleeve.visible=false
	_hand.visible=false
	box=_prop("detonator")
	lighter=_prop("lighter")
	box.state(1.)
	sidearm=MeshInstance3D.new()
	sidearm.mesh=Sidearm
	var metal:=ShaderMaterial.new()
	metal.shader=Cast.Surface
	var joints:=PackedVector4Array()
	for i in Cast.INDEX.size():
		joints.append(Vector4(1,0,0,0))
		joints.append(Vector4(0,1,0,0))
		joints.append(Vector4(0,0,1,0))
	metal.set_shader_parameter("joints",joints)
	metal.set_shader_parameter("detail",float(_level))
	sidearm.material_override=metal
	add_child(sidearm)
	# The same suppressor, finish and two-handed stance as in free play.
	# Share the mesh between the rig and the independent falling prop.
	_jacket=Suppressor.new()
	hero.add_child(_jacket)
	hero.weapon("pistol")
	_jacket.present(hero,true,_level)
	var extension:=MeshInstance3D.new()
	extension.mesh=_jacket._jacket.mesh
	extension.material_override=metal
	sidearm.add_child(extension)
	_sleeves=MeshInstance3D.new()
	_sleeves.mesh=hero._art.mesh
	_sleeves.material_override=hero._art.material_override
	_sleeves.custom_aabb=hero._art.custom_aabb
	_sleeves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sidearm.add_child(_sleeves)
	_fx=Effects.new()
	add_child(_fx)
	_fx.setup(_level,_still)
	_placards()
	_fixture_lights()
	_prepare_drop()

func _label(parent:Node3D,text:String,p:Vector3,height:float,c:Color=WHITE,yaw:float=0.)->Label3D:
	var label:=Label3D.new()
	label.font=Typeface
	label.font_size=64
	label.pixel_size=height/64.
	label.text=text
	label.modulate=c
	label.outline_size=0
	label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	label.alpha_scissor_threshold=.25
	label.shaded=false
	label.double_sided=false
	label.no_depth_test=false
	parent.add_child(label)
	label.position=p
	label.rotation.y=yaw
	return label

func _placards()->void:
	# All labels are physically attached to the machinery, with depth testing.
	_label(stage,"隔 离 门   03",Vector3(.0,4.177,1.364),.216,WHITE)
	_label(stage.get_node("West"),"0",Vector3(-1.254,1.917,.563),.649,Color("adbbba"))
	_label(stage.get_node("East"),"3",Vector3(1.254,1.917,.563),.649,Color("adbbba"))
	_label(stage.get_node("East"),"净重  10 吨",Vector3(1.238,1.461,.574),.109,IVORY)
	_label(stage.get_node("West"),"禁止强拆",Vector3(-1.238,1.461,.574),.107,BRASS)
	_label(_scanner,"虹膜识别",Vector3(0.,-.094,.126),.033,Color("aac4c8"))
	_scan_label=_label(_scanner,"请靠近",Vector3(0.,-.197,.126),.047,BRASS)
	_label(stage,"检  查  区",Vector3(3.235,2.102,1.328),.138,Color("b0c1bf"))
	_label(_room,"避 难 实 验 室",Vector3(0,3.091,-6.664),.194,Color("dcefe4"))
	_label(_room,"留观   01",Vector3(1.417,3.639,-10.821),.072,Color("b0ded8"))
	_label(_room,"监测   02",Vector3(-1.41,3.639,-10.821),.072,Color("b0ded8"))
	_label(_room,"脑电监测",Vector3(-.879,1.952,-10.688),.045,IVORY)
	_label(_room,"样本冷藏",Vector3(-4.226,1.46,-10.159),.085,WHITE)
	_label(_room,"低温储藏",Vector3(4.226,1.46,-10.159),.085,WHITE)
	_label(_room,"工作站   02",Vector3(-4.132,2.071,-3.23),.059,Color("bcd4cf"),HALF)
	_label(_vitals,"证 据 保 全",Vector3(0.,2.301,-.492),.161,Color("cfdbd8"))
	_label(_vitals,"战神计划",Vector3(-.224,1.786,-.081),.101,WHITE)
	_label(_vitals,"人体试验原始记录",Vector3(-.224,1.692,-.081),.053,Color("9bd3d4"))
	_label(_vitals,"无 知 情 同 意",Vector3(-.23,1.577,-.081),.061,WHITE)
	_label(_vitals,"原始档案",Vector3(.45,1.81,-.081),.052,Color("b5d9de"))
	_label(_vitals,"03:54",Vector3(.439,1.721,-.081),.051,IVORY)
	_label(_vitals,"只 读",Vector3(.452,1.314,-.081),.042,BRASS)
	_label(_vitals,"C  /  03",Vector3(-.993,2.252,-.493),.077,BRASS)
	_label(_vitals,"备份",Vector3(.994,2.252,-.493),.071,AQUA)
	_label(_vitals,"项目记录   /   03",Vector3(-.291,1.947,-.082),.029,Color("8bc4c2"))
	_label(_vitals,"A-03",Vector3(.58,1.649,-.082),.028,Color("acc4bd"))
	_label(_vitals,"校验",Vector3(.327,1.649,-.082),.029,Color("acc4bd"))
	var form:=Node3D.new()
	_vitals.add_child(form)
	form.transform=Transform3D(Basis(Y,-.183),Vector3(-.757,1.003,.326))
	_label(form,"人体试验知情同意书",Vector3(.001,.0,-.191),.028,Color("28323a")).rotation.x=-HALF
	_label(form,"项目　战神计划",Vector3(-.058,.0,-.111),.026,Color("28323a")).rotation.x=-HALF
	_label(form,"同意记录　缺失",Vector3(-.058,.0,-.055),.026,Color("28323a")).rotation.x=-HALF
	_label(form,"A-03",Vector3(.104,.001,-.119),.011,Color("30433c")).rotation.x=-HALF
	_label(form,"编号     03   /   03",Vector3(.092,.001,.209),.011,Color("566867")).rotation.x=-HALF
	_label(form,"签名",Vector3(-.099,.0,.097),.023,Color("334147")).rotation.x=-HALF
	_label(form,"未签署",Vector3(-.046,.001,.177),.037,IVORY).rotation.x=-HALF
	# A paper print, photographed with the same rigs and lamp as the prologue.
	var snapshot:=MeshInstance3D.new()
	var copy:=QuadMesh.new()
	copy.size=Vector2(.254,.215)
	snapshot.mesh=copy
	var surface:=StandardMaterial3D.new()
	surface.albedo_texture=Print
	surface.albedo_color=Color("fff1d9")
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	snapshot.material_override=surface
	snapshot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vitals.add_child(snapshot)
	snapshot.transform=Transform3D(Basis(X,-.215),Vector3(-.589,1.102,-.017))


func _bar(parent:Node3D,dim:Vector3,c:Color)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	var shape:=BoxMesh.new()
	shape.size=dim
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=c
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.mesh=shape
	piece.material_override=mat
	parent.add_child(piece)
	return piece

func _airborne(steam:bool)->MeshInstance3D:
	var shape:=QuadMesh.new()
	shape.size=Vector2.ONE
	var light:=ShaderMaterial.new()
	light.shader=Mist
	light.render_priority=1
	light.set_shader_parameter("vapor",1. if steam else .0)
	var piece:=MeshInstance3D.new()
	piece.mesh=shape
	piece.material_override=light
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.visible=false
	add_child(piece)
	return piece

func _fixture_lights()->void:
	_cool=_air.sun(Vector3(-1.8,3.41,2.2),Vector3(.25,0,-.778),Color("ccdfeb"),.72)
	_light=_air.lamp(Vector3(-1.711,3.741,2.192),Vector3(-1.3,1.018,1.597),Color("ccefff"),3.86,6.19,62.,true)
	_front=_air.pool(Vector3(.445,2.145,2.863),Color("ffb371"),1.17,4.15)
	_fill=_air.pool(Vector3(1.62,1.479,-2.934),Color("8dd8ee"),1.26,5.47)
	_sun=_air.lamp(Vector3(-1.54,3.176,-4.119),Vector3(0.,.483,-2.341),Color("f5a267"),3.64,6.958,58.)
	_flash=_air.pool(Vector3(.214,1.967,-2.58),Color("fff1d3"),0.,7.37)
	_arc=_air.pool(READER+Vector3(.128,.082,.261),AQUA,.33,.953)
	_sweep=_bar(_vitals,Vector3(.005,.198,.001),Color("f2a557"))
	_warning_dot=_air.corona(O,Vector2(.091,.063),Color("ff5029"),1.187)
	# Shot-limited fill and restrained halos. The active cloth and optics
	# stay in focus while the sleeping alcove remains behind the glass line.
	_standby=_air.pool(Vector3(2.838,1.338,-7.025),Color("ffa45f"),.631,3.081)
	_scope=_air.pool(Vector3(-1.318,1.865,-5.434),Color("a3deeb"),.391,3.317)
	_reader_haze=_air.corona(O,Vector2(.311,.044),Color("97faff"),1.14)
	_ribbon=_airborne(false)
	if not _low and not _still:
		_steam.append(_airborne(true))
		_steam.append(_airborne(true))
	_scanbar=_bar(_scanner,Vector3(.109,.0015,.0015),Color("c8ffff"))
	_projector=_air.corona(O,Vector2(.11,.019),AQUA,1.512)
	_bright=_air.corona(READER+Vector3(.093,.089,.161),Vector2(.462,.176),AQUA,.86)
	_beam=_air.corona(Vector3(0.,.12,-1.993),Vector2(2.911,.924),Color("b6efff"),1.318)
	if not _low:
		_air.corona(Vector3(-2.3,3.02,1.418),Vector2(.648,.655),Color("cbefec"),.251)
		_air.corona(Vector3(2.3,3.02,1.418),Vector2(.649,.643),Color("cbefec"),.257)
		_air.corona(Vector3(0.,4.144,1.488),Vector2(3.681,.562),Color("d2ecf0"),.253)
		_air.corona(Vector3(-1.173,3.38,-2.018),Vector2(2.372,.591),Color("fff3d6"),.25)
		_air.corona(Vector3(1.174,3.38,-2.019),Vector2(2.371,.591),Color("fff3d6"),.25)
		_air.precipitation(Vector3(.0,1.08,-1.54),Vector2(5.382,6.88),false,97)
		_glints.append(_air.corona(Vector3(2.838,1.282,-6.949),Vector2(1.098,.864),Color("ffad65"),.571))
		_glints.append(_air.corona(Vector3(-1.344,1.857,-5.548),Vector2(1.297,.787),Color("9dc9ff"),.258))
		_glints.append(_air.corona(Vector3(-.125,3.131,-10.19),Vector2(4.41,1.313),Color("9ed9ff"),.339))
		_glints.append(_air.corona(Vector3(3.291,2.533,-4.459),Vector2(1.956,.499),Color("88c2df"),.301))
		for side in [-1,1]:
			_peaks.append(_air.corona(Vector3(side*1.787,1.95,-4.069),Vector2(1.076,3.945),Color("fc9955"),.374))

func _prepare_drop()->void:
	hero.position=Rescuer.ARRIVAL
	hero.rotation.y=Rescuer.HEADING
	hero.weapon("pistol")
	hero.pose("idle",.248)
	_weapon_start=hero.global_transform*hero.bones.weapon
	_drop_at=_weapon_start.origin+Vector3(.374,.0,.393)
	_drop_at.y=.024

## Aim a subject at an authored point on the frame in both landscape and portrait.
func _take(eye:Vector3,point:Vector3,vertical:float,center:Vector2=FOCUS,depth:float=0.,aperture:float=1.825,bank:float=.0,world_up:Vector3=Y)->void:
	var from:=eye
	var aim:=point
	if not _still:
		var jitter:=.0019*minf(1.,eye.distance_to(point)*.94)
		from+=jitter*Vector3(sin(_seed+3.28*_sec),sin(_seed+.714*_sec),sin(_sec*2.17))
	cam.fov=vertical
	var dim:=tan(deg_to_rad(vertical*.5))
	var ray:=Vector3(2.*(center.x-.5)*_aspect*dim,(1.-2.*center.y)*dim,-1.).normalized()
	var axes:=Basis.looking_at(aim-from,world_up)*Basis(Quaternion(ray,Vector3.FORWARD))
	cam.global_transform=Transform3D(axes*Basis(Z,bank),from)
	var dist:=-(cam.global_transform.affine_inverse()*aim).z
	_air.focus(cam,dist+depth if depth>.0 else .0,aperture)

func _pulse(low:float,peak:float,high:float,time:float)->float:
	return smoothstep(low,peak,time)*(1.-smoothstep(peak,high,time))

func _blend(a:Vector3,b:Vector3)->Vector3:return a.lerp(b,_portrait)

func _face(actor:Cast,affect:String,open:float,blink:float=.0,look:Vector2=Vector2.ZERO)->void:
	if actor.face!=null:actor.face.act(affect,_sec,open,blink,look)

func _lamp_at(point:Vector3,aim:Vector3,power:float,color:Color)->void:
	_light.look_at_from_position(point,aim,Y)
	_light.light_energy=power
	_light.light_color=color

func _underlight()->void:
	# Keep the corridor and the lamps in precisely the same coordinates.
	# Their light temperature changes as the false target image delaminates.
	var danger:=.5+.5*cos(4.87*_sec)
	var normal:=clampf(_truth,.0,1.)
	var color:=Color("ff8345").lerp(Color("d7ebf6"),normal)
	var lowglow:=.438+.223*danger if not _still else .484
	_sun.light_color=color
	_sun.light_energy=(4.929-3.063*normal)*_power+.158
	_front.light_energy=.927*_power
	_fill.light_energy=(.917+.413*normal)*_power
	_fill.light_color=Color("85b1ce").lerp(Color("cae8ed"),normal)
	_cool.light_energy=(.381-.071*normal)*_power
	_env.ambient_light_energy=(.289-.049*normal)*_power+.047
	_env.ambient_light_color=Color("c2deef").lerp(Color("c2d5d8"),normal)
	_arc.light_energy=(.16+.72*_scan)*_power
	_standby.visible=not _low and normal>.012
	_scope.visible=not _low and normal>.012
	_standby.light_energy=.697*normal*_power
	_scope.light_energy=.536*normal*_power
	for node in _glints:node.visible=normal>.819
	for node in _peaks:node.visible=normal<.45 and _act>1 and _act<=5
	var after:=_act>=3
	if not after:
		_lamp_at(Vector3(-1.136,3.836,3.589),Vector3(-1.1,1.291,1.519),4.233,Color("bee5fe"))
		if _name=="open":
			# Amber from the inner interlock casts a moving slit over the rail.
			_sun.light_energy=4.571
			_fill.position=Vector3(-.149,1.92,-3.618)
			_fill.light_color=Color("ffc083")
			_fill.light_energy=1.176
		if _name=="iris":
			_lamp_at(Vector3(-.69,2.415,1.47),Vector3(-2.2,1.63,1.674),1.24,Color("ffe6be"))
	else:
		_lamp_at(Vector3(1.188,3.082,-.93),Vector3(-.103,.754,-2.681),(3.482-1.677*normal)*_power,Color("a4cce6").lerp(Color("ffe9d9"),normal))
		_front.light_energy=.25+.352*_power
		if _name in ["threat","trigger"]:
			# The target is silhouetted against the overhead emergency circuit.
			_fill.position=Vector3(.912,2.102,-1.489)
			_fill.light_color=Color("9dd6ff")
			_fill.omni_range=3.284
			_fill.light_energy=.677*_power
			_sun.position=Vector3(-1.016,2.482,-4.483)
			_sun.look_at(Vector3(.08,1.23,-2.454),Y)
		if _act>=6:
			_front.position=Vector3(-1.532,2.161,-2.653)
			_front.light_color=Color("ff9053")
			_front.light_energy=lowglow*.961
		if _name=="proof":
			_lamp_at(Vector3(2.42,2.447,-4.28),Vector3(3.071,1.127,-4.413),.914,Color("fff4dc"))
		if _name in ["grief","hold","recognise","needle","truth"]:
			var bounce:=Vector3(1.131,1.149,-3.438)
			_fill.position=bounce
			_fill.light_color=Color("f4d3b1")
			_fill.light_energy=.851
			_fill.omni_range=2.586
			_sun.light_color=Color("9cd7ea")
			_sun.light_energy=1.806*_power
	# A blue capacitor arc, then room lights on their reserve circuits.
	if _emp>.0:
		_flash.position=Vector3(.518,1.208,-2.97)
		_flash.light_color=Color("b2e8ff")
		_flash.light_energy=_emp*9.7
		if _name=="trigger" and _u>=.75:
			_flash.position=hero.point("eyes")+Vector3(.18,.004,-.059)
			_flash.light_energy=.196*_emp
			_flash.omni_range=.5
		_env.ambient_light_energy+=.47*_emp
	if _name=="trigger" and _u>=.75:
		_lamp_at(Vector3(-.021,2.29,.56),hero.point("eyes"),1.473*_power+.571,Color("afd8e7"))
		_fill.position=hero.point("eyes")+Vector3(.365,.178,-.22)
		_fill.light_color=Color("ff955a")
		_fill.light_energy=.442
		_fill.omni_range=.955
	if _name=="recognise" and _u<.476:
		_lamp_at(Vector3(.827,2.179,.156),hero.point("eyes"),1.83,Color("f8d0a5"))
		_fill.position=Vector3(-.71,1.879,1.624)
		_fill.light_color=Color("97deed")
		_fill.light_energy=.74
	if _name in ["clear","truth"] or _name=="before":
		_light.light_energy*=.855
	if _name in ["hold","grief","reach","truth"]:
		_lamp_at(Vector3(1.164,2.516,-2.729),Vector3(-.242,.834,-2.801),1.236,Color("ffe4c0"))
		_fill.position=Vector3(.07,1.318,-3.041)
		_fill.light_color=Color("ffc8a3")
		_fill.light_energy=.164
		_sun.light_energy=1.803
	if _name=="needle":
		_light.light_color=Color("ffc09b")
		_light.light_energy=2.47
	if _name in ["hold","grief","truth"]:
		# Bounce from the coat catches the tear tracks when he bows.
		var eyes:Vector3=hero.point("eyes")
		_fill.position=eyes+Vector3(.293,-.251,-.104)
		_fill.light_color=Color("ffe2c6")
		_fill.light_energy=.248 if _name=="grief" else .176
		_fill.omni_range=.856
	if _name=="recognise" and _u>=.476:
		_fill.light_energy=.361
		_light.light_energy=1.205
	var collar:=doctor.point("neck")
	var palm:=doctor.point("hand_r")
	_real.set_shader_parameter("contact",Vector4(collar.x,collar.z-.105,palm.x,palm.z+.011))
	_real.set_shader_parameter("pressing",(1.-smoothstep(.163,.367,collar.y)) if _act>=5 else .0)
	var back:Vector3=heavy.position if _act<=4 else SITE
	for sm in [_real,_impostor]:
		sm.set_shader_parameter("cue",Vector4(_sec,_door,_scan,_power))
		sm.set_shader_parameter("signal_lights",Vector4(lowglow,_revealed,_truth,_emp))
		sm.set_shader_parameter("shadow",Vector4(hero.position.x,hero.position.z,back.x,back.z))
		var resting:=1.-smoothstep(.032,.328,sidearm.position.y) if sidearm.visible and _act>=7 else .0
		sm.set_shader_parameter("sidearm",Vector3(sidearm.position.x,sidearm.position.z,resting))
	_air.tick(_sec)

func _sample_defaults()->void:
	_fx.clear()
	_firing_at=O
	_struck_at=O
	_hand.visible=false
	doctor.close_up(false)
	hero.visible=true
	heavy.visible=_act>=2 and _act<=5
	doctor.visible=_act>=5
	sidearm.visible=false
	box.visible=false
	lighter.visible=false
	_sparks.visible=false
	_beam.visible=false
	_bright.visible=_act<3
	_projector.visible=false
	_scanbar.visible=false
	doctor.stain=0.
	hero.landing=-1.
	heavy.offering=-1.
	doctor.offering=-1.
	doctor.support=.0
	_floor.visible=false
	_implant.visible=_act>=6
	_needle.visible=_act>=6
	for actor:Cast in [hero,heavy,doctor]:
		actor.locomotion(Vector2.ZERO,0.)
		actor.head_turn=O
		actor.chest_turn=O
		actor.release_grip(false)
		actor.release_grip(true)
		actor.weapon("none")
		actor.mood=""
		actor.blink=0.
		actor.gaze=Vector2.ZERO
		if actor.face:
			actor.face.visible=true
			if "tears" in actor.face:actor.face.tears=0.
	heavy.cutline=2.
	doctor.reveal_from=-2.
	if hero.face:
		hero.face.goggles(_act<6)
		hero.face.visor.transform=Transform3D.IDENTITY
	hero.transform=Transform3D(Basis(Y,-.104),FIRING)
	doctor.transform=Transform3D(Basis(Y,PI),SITE)
	heavy.transform=Transform3D(Basis(Y,PI),SITE)
	_front.position=Vector3(.445,2.145,2.863)
	_sun.look_at_from_position(Vector3(-1.54,3.176,-4.119),Vector3(0.,.483,-2.341),Y)
	_reader_haze.visible=false
	_ribbon.visible=false
	for cloud in _steam:cloud.visible=false
	_front.light_color=Color("ffb371")
	_fill.position=Vector3(1.62,1.479,-2.934)
	_fill.omni_range=5.47
	_flash.light_energy=0.
	_flash.omni_range=7.37
	_flash.light_color=Color("ffdaa0")
	_sweep.position=Vector3(-.626+.791*fposmod(_sec/3.98,1.),1.389,-.082)
	_power=1.
	_emp=0.
	_truth=1. if _act>=6 else 0.
	_revealed=_truth
	_scan=.0
	_door=1. if _act>=2 else .0
	_warning_dot.visible=false

func frame(key:String,t:float,u:float,speaker:String,mouth:float)->void:
	_aspect=cam.get_viewport().get_visible_rect().size.aspect()
	_portrait=1.-smoothstep(.46,1.19,_aspect)
	_act=maxi(KEYS.find(key),0)
	if key=="before":_act=KEYS.find("threat")
	_name=key
	_sec=maxf(t,0.)
	_u=clampf(u,0.,1.)
	_x=smoothstep(.0,1.,_u)
	_seed=float(absi(key.hash())%53)*.218
	_voice=clampf(mouth,.0,1.) if speaker=="周恪" else .0
	_sample_defaults()
	_sleeves.visible=false
	match key:
		"approach","iris":_entry()
		"open":_open()
		"threat","trigger":_decision()
		"before":_inside_feed()
		"clear":_remove_filter()
		"recognise":_recognise()
		"reach":_release()
		"hold","proof","truth","grief","needle":_embrace()
		_:_entry()
	_jacket.present(hero,true,_level)
	_machinery()
	_underlight()

## Unfiltered replay of the seconds before the shot. Same eyeline, same foot
## placement and reach as the armoured figure. No fall, warning or gunshot.
func _inside_feed()->void:
	_decision()
	_truth=1.
	_revealed=1.
	_warning_dot.visible=false
	sidearm.visible=false
	box.visible=false
	heavy.visible=false
	doctor.visible=true
	doctor.transform=heavy.transform
	doctor.head_turn=heavy.head_turn
	doctor.chest_turn=heavy.chest_turn
	var t:=3.3*_u
	doctor.offering=t
	var reach:=smoothstep(.814,2.39,t)
	_walk(doctor,SITE-BUNKER,(t-.212)/1.435,1.435)
	doctor.pose("hold_up",.039+.894*reach)
	var check_hand:=_pulse(1.241,1.417,1.738,t)
	var meet:=smoothstep(1.653,1.875,t)
	var blink:=maxf(_pulse(.628,.684,.757,t),_pulse(2.324,2.386,2.48,t))
	_face(doctor,"fear",.131+.093*_pulse(.793,1.16,1.754,t)+.04*meet,blink,
		Vector2(.084+.327*check_hand-.15*meet,.09-.483*check_hand+.044*meet))
	_unit_prop(doctor,lighter,false)
	# She holds the lower rim between her bent fingers. Keep the stamped
	# face just above her knuckles and turned towards the person at the door.
	lighter.translate_object_local(Vector3(-.012,.043,.003))
	lighter.rotate_object_local(X,.25)
	lighter.state(0.,0.,0.,t)
	var eyes:=doctor.point("eyes")
	var palm:=lighter.to_global(Vector3.UP*.029)
	var target:=eyes.lerp(palm,.418)
	var pos:=cam.global_position
	_take(pos,target,cam.fov+.80,Vector2(.499,.447))

func _machinery()->void:
	var lift:=_u*3.6 if _name=="open" else (3.6 if _act>=3 else .0)
	var release:=smoothstep(.136,.557,lift)
	var travel:=smoothstep(.57,3.27,lift)
	var recoil:=.016*_pulse(3.253,3.291,3.381,lift) if not _still else .0
	if _name=="open" and lift>.732 and lift<2.757:
		var opening:=smoothstep(.732,2.689,lift)
		for i in _steam.size():
			var signum:=float(2*i-1)
			var cloud:=_steam[i]
			cloud.visible=true
			cloud.position=Vector3(signum*(.068+1.71*travel),.334+.221*opening,.668+.822*opening)
			cloud.scale=Vector3(1.237+opening*1.533,.742+.439*opening,1.)
			cloud.rotation.y=.231*signum
			cloud.material_override.set_shader_parameter("phase",lift+.792*i)
			cloud.material_override.set_shader_parameter("amount",_pulse(.732,1.243,2.757,lift)*.847)
	for side in [-1,1]:
		var base:float=side*(2.089*travel+recoil)
		stage.get_node("West" if side==-1 else "East").position.x=base
		stage.get_node("PinsW" if side==-1 else "PinsE").position.x=base+side*.258*release
	stage.get_node("Veil").visible=_truth<.999
	var back_visible:=_truth>.001
	_room.visible=back_visible
	stage.get_node("Clinic").visible=back_visible
	stage.get_node("Archive").visible=back_visible
	stage.get_node("Records").visible=back_visible and (_name=="proof" or not _low)
	stage.get_node("Outpost").visible=back_visible and not _low
	stage.get_node("Tunnel").visible=_act!=5
	_scanner.visible=_act<5 or (_act>=6 and _name!="proof")
	_scan_label.text="欢迎回家" if _door>.677 else ("请靠近" if _scan<.22 else "核验中")
	_scan_label.modulate=AQUA if _door>.677 else BRASS
	if _implant.visible:
		# The injection cylinder is embedded in the neck port and travels laterally.
		var xf:Transform3D=hero.global_transform*hero.bones.neck
		var back:=xf*Transform3D(Basis(X,-.17),Vector3(.0,-.058,.135))
		_implant.global_transform=back
		var slide:=smoothstep(.264,.516,_u) if _name=="needle" else .0
		_real.set_shader_parameter("injection",slide)
		_needle.global_transform=back*Transform3D(Basis.IDENTITY,Vector3(.026-.019*slide,.004,.014))

# Smoothstep blocking and the feet share one clock. Integrate the changing
# stride rate from the start of the take, so a seek cannot change the plant.
func _walk(actor:Cast,path:Vector3,part:float,duration:float)->void:
	var t:=clampf(part,.0,1.)
	var local:=actor.basis.inverse()*path
	var slope:=Vector2(local.x,local.z)*(6./duration)
	var phase:=.0
	for i in 8:
		var k:=t*(i+.5)/8.
		phase+=Gait.cadence(slope*(k*(1.-k)))
	actor.locomotion(slope*(t*(1.-t)),phase*t*duration/8.)

func _entry()->void:
	var walk:=smoothstep(.0,.631,_u) if _name=="approach" else 1.
	var search:=_u if _name=="iris" else .0
	hero.position=Vector3(-.649,0.,4.693).lerp(CHAIR,walk)
	hero.rotation.y=lerpf(.414,.587,walk)
	hero.weapon("pistol")
	var lean:=smoothstep(.432,.897,_u) if _name=="approach" else 1.-.947*smoothstep(.58,1.,_u)
	# Lead the reader with the eyes, stop on the lens for the live scan,
	# then lower the chin toward the admission text after the projector cuts.
	var settle:=_pulse(.51,.641,.839,_u) if _name=="approach" else .0
	var inspect:=smoothstep(.352,.54,search)*(1.-smoothstep(.721,.97,search))
	var notice:=_pulse(.244,.326,.467,search)
	var looking:=-.173*smoothstep(.751,.997,search)
	hero.head_turn=Vector3(.054*lean-.073*settle-.144*inspect+.019*notice,
		looking+.058*settle-.035*notice,.035*lean+.027*notice)
	hero.chest_turn=Vector3(-.094*lean-.062*settle,.061+.36*looking,.027*settle)
	# Sample the feet and the aiming arms independently. All blends use a
	# source sampled at this same instant to allow arbitrary replay seeking.
	var rush:=smoothstep(.0,.079,walk)*(1.-smoothstep(.887,1.,walk))
	_walk(hero,CHAIR-Vector3(-.649,0.,4.693),_u/.631 if _name=="approach" else 1.,2.7*.631)
	hero.chest_turn+=Vector3(-.097,-.065*cos(walk*11.75),.019*sin(walk*11.75))*rush
	var phase:=_sec if _name=="approach" else 2.7+_sec
	hero.pose("idle",fposmod(phase*.27,1.),1.,.032)
	var blink:=_pulse(.398,.418,.451,search)
	_face(hero,"alert",.036*notice,blink,Vector2(.02-.305*notice,.07-.421*inspect))
	_scan=smoothstep(.622,.807,_u) if _name=="approach" else 1.-smoothstep(.396,.576,_u)
	_door=smoothstep(.186,.421,search)
	_scanbar.visible=_scan>.07
	var offset:=sin(search*8.11+1.62)*.049
	_scanbar.position=Vector3(.0,.093+offset,.184)
	_projector.visible=_name=="iris" and search<.398
	if _projector.visible:
		var at:Transform3D=hero.global_transform*hero.bones.eyes
		_projector.global_transform=at*Transform3D(Basis.IDENTITY,Vector3(.004,offset*.448,-.036))
		_reader_haze.visible=not _low
		_reader_haze.global_position=_scanner.to_global(Vector3(.0,.089+offset,.194))
		# Bind both ends, including when his head turns during the scan.
		var start:=_reader_haze.global_position
		var end:=_projector.global_position
		var axis:=end-start
		var normal:=axis.cross(Y).normalized()
		_ribbon.visible=true
		_ribbon.global_transform=Transform3D(Basis(axis,normal.cross(axis.normalized())*.031,normal),.5*(start+end))
		_ribbon.material_override.set_shader_parameter("amount",1.-smoothstep(.322,.396,search))
	if _name=="approach":
		var eye:=_blend(Vector3(.743,1.451,6.175),Vector3(-.064,1.563,6.414)).lerp(_blend(Vector3(-.684,1.706,3.582),Vector3(-.792,1.784,4.416)),_x)
		var at:=Vector3(-.253,1.982,.874).lerp(READER+X*(.513-.584*_portrait),_x)
		_take(eye,at,lerpf(43.7,37.,_x)+11.*_portrait,Vector2(.493,.435))
	else:
		# Profile of the living subject and optical reader in one plane.
		var lens:Vector3=_scanner.to_global(Vector3(.0,.089,.163))
		var face:Vector3=hero.point("eyes")
		if search<.465:
			var p:=smoothstep(.0,.48,search)
			var at:=lens.lerp(face,.477)
			var eye:=at+Vector3(.689,.036,-.574)-p*Vector3(.064,.021,.047)
			_take(eye,at,36.7+46.5*_portrait,Vector2(.52,.424),.174,1.827)
		else:
			var p:=smoothstep(.434,1.,search)
			# The second angle is the operator's look down at the display.
			# Remove the wearer from this subjective insert, like the wrist shot.
			hero.visible=false
			var eye:=lens+Vector3(.165,.006,.474).lerp(Vector3(.126,-.125,.347),p)
			_take(eye,lens-Y*(.129+.041*p),49.+_portrait*36.,Vector2(.5,.343),.153,1.83)
	_bright.visible=_scan>.087

func _open()->void:
	var tm:=_u*3.6
	var sidestep:=smoothstep(.392,2.187,tm)
	hero.position=CHAIR.lerp(FIRING,sidestep)
	hero.rotation.y=lerpf(.587,-.122,smoothstep(.103,.683,tm))
	hero.weapon("pistol")
	var track:=1.-smoothstep(.263,.791,tm)
	var duck:=_pulse(.246,.574,.948,tm)
	var catch:=_pulse(1.771,2.08,2.414,tm)
	var shoulder:=smoothstep(.625,1.593,tm)
	var stop:=_pulse(3.286,3.357,3.559,tm)
	hero.head_turn=Vector3(-.054*duck+.024*catch-.02*stop,
		-.173*track-.109*_pulse(.968,1.401,1.906,tm),.035*duck)
	hero.chest_turn=Vector3(-.081*duck-.035*catch,-.09*track,-.042*duck+.031*catch)
	_walk(hero,FIRING-CHAIR,(tm-.392)/1.795,1.795)
	# Leave the muzzle lowered while he waits for an answer. Sample the
	# jaw on both tracks so starting in the middle of this line also works.
	hero.pose("idle",fposmod((7.35+tm)*.27,1.),1.,.0,_voice)
	if shoulder>.0:
		hero.blend_step(.124*shoulder)
		hero.pose("carry",.0,1.,-.216+.024*catch-.013*stop,_voice)
	_face(hero,"alert",_voice,_pulse(1.33,1.37,1.46,tm),Vector2(.042,-.073))
	heavy.position=BUNKER
	heavy.rotation.y=PI+.081
	heavy.head_turn=Vector3(-.067,-.079+.117*_pulse(1.566,2.346,3.369,tm),.0)
	heavy.chest_turn=Vector3(-.028*_pulse(1.634,3.107,3.578,tm),.0,.0)
	heavy.offering=.0
	heavy.pose("hold_up",.039)
	_unit_prop(heavy,box,true)
	if tm<.856:
		var eye:=Vector3(.718,.22,1.863)+Vector3(-.448,.169,-.63)*smoothstep(0.,.943,tm)
		var target:=Vector3(.023,.522,.497)+X*(.146*_portrait)
		_take(eye,target,32.+24.*_portrait,Vector2(.479,.434),.324,1.45,-.024)
	else:
		var w:=smoothstep(.851,3.741,tm)
		var eye:=_blend(Vector3(1.902,.831,4.724),Vector3(.451,.884,5.621)).lerp(_blend(Vector3(.544,1.458,2.747),Vector3(.266,1.533,3.521)),w)
		var aim:=Vector3(.063,1.801,-.43).lerp(Vector3(.0,1.379,-2.038),w)
		_take(eye,aim,lerpf(55.,35.6,w)+14.*_portrait,Vector2(.548,.439))

func _unit_prop(actor:Cast,prop:Relic,filtered:bool)->void:
	var at:Transform3D=actor.global_transform*actor.bones.hand_r
	at.basis=at.basis.orthonormalized()
	var shift:=Raised.OFFSET if filtered else Vector3(-.008,-.012,-.008)
	prop.global_transform=at*Transform3D(Basis(Y,PI).scaled(Vector3.ONE*(Raised.MAGNIFICATION if filtered else 1.0)),shift)
	prop.visible=true
	if filtered:
		_view=prop.to_global(Vector3(.0,.056,.0))
		_warning_dot.visible=(_name=="threat" and _u>.44) or (_name=="trigger" and _u<.362)
		_warning_dot.position=prop.to_global(Vector3(.0,.057,.02))

func threat_point()->Vector2:
	if not _name in ["threat","trigger"] or cam.is_position_behind(_view):return cam.get_viewport().get_visible_rect().size*.5
	return cam.unproject_position(_view)

func _breech(sight:float,drop:float,fixation:float)->Vector3:
	# Low ready in the tall frame keeps the pistol off the raised hand
	# and his visor. Both points stay visible even at a 320:720 aspect.
	var x:=lerpf(.062,.041,_portrait)
	var y:=-.175-.004*sight-drop+(.066-.036*_portrait)*fixation
	return Vector3(x,y,-.398)+Basis.from_euler(PISTOL_REST).y*TIP.y

func _decision()->void:
	var hit:=_name=="trigger"
	var sec:=2.2*_u if hit else .0
	var gait:=3.3 if hit else _u*3.3
	var raise_hand:=smoothstep(.814,2.39,gait)
	var approach:=smoothstep(.212,1.647,gait)
	var shock:=smoothstep(.2,.46,sec)
	var falling:=clampf((sec-.211)/1.145,.0,1.)
	heavy.position=BUNKER.lerp(SITE,approach)
	# Unfiltered replay and the visor must tell the same story: she checks
	# her raised hand once, then searches the face behind the sidearm.
	var check_hand:=_pulse(1.305,1.561,1.946,gait)
	var lift:=_pulse(.84,1.288,1.906,gait)
	var plant:=_pulse(1.207,1.544,1.911,gait)
	var wait:=_pulse(2.44,2.857,3.293,gait)
	var impact:=_pulse(.21,.308,.548,sec)
	var release:=1.-smoothstep(.27,.893,falling)
	heavy.rotation.y=PI+.081*release
	heavy.head_turn=Vector3(-.067+.128*shock-.113*check_hand+.029*wait,
		-.079-.152*check_hand+.047*wait,.033*raise_hand-.162*impact)*release
	var hurry:=smoothstep(.0,.11,approach)*(1.-smoothstep(.774,1.,approach))
	heavy.chest_turn=Vector3(-.056*hurry-.032*plant+.041*impact,-.081*lift,-.031*hurry-.019*wait)
	heavy.offering=gait
	if falling<.122:
		_walk(heavy,SITE-BUNKER,(gait-.212)/1.435,1.435)
		heavy.pose("hold_up",.039+.894*raise_hand)
	if sec>.216:
		if falling<.122:heavy.blend_step(.085*falling/.122)
		heavy.pose("collapse",falling)
	_unit_prop(heavy,box,true)
	hero.visible=false
	hero.weapon("pistol")
	hero.pose("aim",.0,1.,-.068)
	# Camera and sidearm share a line of sight, with the recoil independent.
	var kick:=_pulse(.2,.246,.392,sec)
	var jolt:=_pulse(1.608,1.732,2.018,sec)
	var sight:=smoothstep(.997,2.868,gait)
	var drop:=smoothstep(.391,1.356,sec)
	var eye:=Vector3(-.367,1.625,1.325).lerp(Vector3(-.28,1.599,.913),sight)
	eye+=Vector3(.146,-.19,-.554)*drop
	var fixation:=smoothstep(2.057,3.159,gait)*(1.-smoothstep(.215,.684,sec))
	var aim:=heavy.position+Vector3(-.117-.049*fixation,1.068+.407*sight+.193*raise_hand-.051*fixation,.033)
	aim=aim.lerp(SITE+Vector3(-.025,.161,.0),drop)
	if not _still:aim+=Vector3(.018,.178,.0)*kick+Vector3(.075,.08,.0)*jolt
	var zoom:=lerpf(32.,19.2,sight)+drop*14.2+_portrait*(12.+sight*5.)-fixation*(1.872+2.135*_portrait)
	_take(eye,aim,zoom,Vector2(.501,.462),1.429,1.03,.041*kick-.058*jolt if not _still else 0.)
	var shift:=lerpf(.0,.137,drop)
	sidearm.visible=sec<1.487
	var lens:=cam.global_transform
	var rest:=Basis.from_euler(PISTOL_REST)
	var breech:=_breech(sight,shift,fixation)
	# He lowered the muzzle to hear an answer. Even after the box is
	# recognised he is deliberately holding it down, until the drill cue.
	var stand_down:=1.-smoothstep(.0,.197,sec)
	breech+=Vector3(.013,-.058,.016)*stand_down
	# Fix the bore axis on the coat before recoil. The trigger event and the
	# ray share an authored instant. Later samples use the same world points,
	# including when the frame is reached by seeking instead of playing.
	var mark:=SITE+STRIKE
	var aim_local:=cam.to_local(mark)-breech
	var snap:=Basis(Quaternion(-rest.z,aim_local.normalized()))*rest
	var follow:=(1.-stand_down)*(1.-smoothstep(.214,.916,sec))
	var line:=(rest*Basis(X,-.124*stand_down)).slerp(snap,follow)
	# The support arm catches the climb after the shot. This secondary
	# return is zero at the firing sample and has no effect on registration.
	var recover:=_pulse(.278,.409,.681,sec)
	var weight:=_pulse(.812,1.198,1.543,sec)
	var roll:=.037*_pulse(.229,.289,.417,sec)-.024*recover-.098*weight
	var actual:=line*Basis.from_euler(Vector3(.131*kick-.026*recover,.014*recover,roll))
	var offset:=Z*(.026*kick-.009*recover)+Vector3(.031,-.024,.0)*weight
	sidearm.global_transform=lens*Transform3D(actual,breech-actual.y*TIP.y+offset)
	_sleeves.visible=sidearm.visible
	_sleeves.transform=hero.bones.weapon.affine_inverse()
	if hit:
		if sec>=.2 and sec<1.635:
			_final_shot(sec-.2,mark)
		_emp=_pulse(1.617,1.765,2.006,sec)*(.38 if _still else 1.)
		_power=1.-.824*smoothstep(1.695,1.924,sec)
		_beam.visible=_emp>.05
		if _beam.visible:_beam.scale=Vector3(1.,_emp*1.97,.77)
		_revealed=drop
		if sec>=1.661:_short(sec)

func _final_shot(age:float,mark:Vector3)->void:
	# Freeze the camera at t=.2 to recover the very same muzzle origin even
	# on random seek. The subsequent puff and armour sparks remain in world
	# space when the sidearm recoils, and the camera follows the collapse.
	var eye:=Vector3(-.28,1.599,.913)
	if not _still:
		eye+=.0019*Vector3(sin(_seed+.656),sin(_seed+.1428),sin(.434))
	var aim:=SITE+Vector3(-.166,1.617,.033)
	var zoom:=19.2+17.*_portrait-(1.872+2.135*_portrait)
	var d:=tan(deg_to_rad(.5*zoom))
	var ray:=Vector3(.002*_aspect*d,.076*d,-1.).normalized()
	var eyes:=Basis.looking_at(aim-eye,Y)*Basis(Quaternion(ray,Vector3.FORWARD))
	var breech:=_breech(1.,.0,1.)
	var anchor:=eye+eyes*breech
	_firing_at=anchor-anchor.direction_to(mark)*TIP.z
	_struck_at=mark
	_fx.fx("shot",_firing_at,mark,Color("ffe0a8"))
	_fx.tick(.0)
	if age>=.006:
		_fx.tick(.006)
		_fx.fx("metal",mark,mark+Vector3(-.022,.049,.197),Color("ffd697"))
		_fx.tick(.0)
		_fx.tick(age-.006)
	else:_fx.tick(age)
	_flash.position=_firing_at
	_flash.light_energy=_pulse(.0,.015,.074,age)*(.687 if _still else 2.21)

func _short(tm:float)->void:
	# The only opaque mechanism between him and her comes off in his left hand.
	hero.visible=true
	sidearm.visible=false
	_beam.visible=false
	heavy.visible=false
	box.visible=false
	var recoil:=_pulse(1.659,1.738,1.968,tm)
	var grasp:=smoothstep(1.651,1.873,tm)
	var loose:=smoothstep(1.865,2.206,tm)
	var tug:=smoothstep(1.851,2.091,tm)
	hero.head_turn=Vector3(.314*recoil-.227*loose,-.076-.173*loose,-.079*recoil-.082*loose)
	hero.chest_turn=Vector3(.026*recoil,-.076,.0)
	hero.pose("idle",.23)
	var head:Transform3D=hero.global_transform*hero.bones.head
	var hand0:Transform3D=hero.global_transform*hero.bones.hand_l
	# He lets go of the grip at chest height as the visor cuts out.
	hand0.origin=hero.to_global(Vector3(-.224,1.094,-.314))
	var pivot:=Vector3(.0,.105,-.17)
	var twist:=_pulse(1.866,1.981,2.167,tm)
	var swing:=Vector3(-.072*loose-.061*twist,-.288*loose*loose+.021*twist,-.244*tug)
	var rotate:=Basis.from_euler(Vector3(-.475,.371,.23)*loose+Vector3(.017,.145,-.121)*twist)
	var lens:=head*Transform3D(rotate,pivot-rotate*pivot+swing)
	var pinch:=lens*Transform3D(Basis.from_euler(Vector3(.077,-.146,.239)),Vector3(-.18,.105,-.161))
	var hand:=hand0.interpolate_with(pinch,grasp)
	hand.origin+=Vector3(-.103,.046,-.117)*sin(PI*grasp)
	hero.grip(true,hand,.206+.604*smoothstep(1.743,1.873,tm))
	hero.pose("idle",.23)
	var center:=hero.point("eyes")
	if hero.face:hero.face.visor.global_transform=lens
	var refocus:=smoothstep(1.962,2.157,tm)
	_face(hero,"fear",.348-.167*refocus,.983*_pulse(1.663,1.731,2.087,tm),
		Vector2(-.291+.333*refocus,-.086-.276*refocus))
	var brittle:=_pulse(1.68,1.793,1.961,tm)
	_sparks.visible=not _still and brittle>.019
	if _sparks.visible:
		_sparks.position=lens*Vector3(.148,.106,-.204)
		_sparks.rotation=Vector3(.185,-.64,tm*3.7)
		_sparks.scale=Vector3.ONE*(.094+.583*brittle)
	var eye:=center+Vector3(.441+.069*loose,-.054,-.427-.011*loose)
	_take(eye,center-Y*.025,55.+27.*_portrait,Vector2(.534,.395),.213,2.13,-.046*recoil if not _still else .0)

func _let_go(tm:float)->void:
	# The close-up rig uses the cast wrist as its root. Its +Y follows the
	# extended fingers, +Z is the palm normal and +X is the thumb side.
	doctor.close_up(true)
	_hand.visible=true
	var xf:Transform3D=doctor.global_transform*doctor.bones.wrist_r
	var axes:=xf.basis.orthonormalized()
	var orient:=Basis(-axes.z,-axes.y,-axes.x)
	_hand.global_transform=Transform3D(orient,xf.origin)
	var flex:=smoothstep(2.129,2.768,tm)
	var last:=smoothstep(2.518,2.818,tm)
	# The index opens first, the little finger carries the last corner.
	var opening:=Vector4(smoothstep(2.129,2.513,tm),smoothstep(2.219,2.571,tm),
		smoothstep(2.302,2.664,tm),smoothstep(2.373,2.768,tm))
	var held:=Vector4(.254,.293,.321,.379)
	_hand.hand.fingers(held+(Vector4(.079,.066,.105,.189)-held)*opening,.317+.31*last)
	_hand.hand.thumb(Vector3(33.,82.,44.).lerp(Vector3(57.,81.,21.),last),Vector3(36.,45.,14.))
	var pivot:=Y*.029
	var q:=clampf((tm-2.603)/.247,.0,1.)
	var center:=xf.origin+orient*Vector3(.006+.004*flex,.078+.007*flex,.0326)
	var bearing:=orient*Basis(Z,X,Y)*Basis(Y,.286+.146*flex)
	var up:=Basis(Y,-.281)*Basis(-Z,-X,Y)*Basis(Y,-.294)
	var tilt:=bearing.slerp(up,smoothstep(.0,1.,q))
	center+=Vector3(-.106*q,.019*q-(center.y-.061)*q*q,.068*q)
	lighter.global_transform=Transform3D(tilt,center-tilt*pivot)

	_hand.hand.contact(lighter,lighter.cap)

func _remove_filter()->void:
	var tm:=_u*2.85
	var fade:=smoothstep(.671,2.163,tm)
	_revealed=1.
	_truth=smoothstep(.017,1.139,tm)
	_power=.179+.692*smoothstep(.224,1.217,tm)
	_emp=.534*_pulse(.156,.51,.996,tm)*(.37 if _still else 1.)
	hero.visible=false
	doctor.pose("down",1.)
	heavy.pose("down",1.)
	var seam:=lerpf(.951,-1.071,fade)
	heavy.cutline=seam
	doctor.reveal_from=seam-.048
	heavy.visible=fade<1.
	doctor.visible=fade>.013
	_face(doctor,"fear",.124,.618+.279*_x,Vector2(.22,.03))
	_stained(smoothstep(.91,1.584,tm))
	if tm<1.533:
		_unit_prop(heavy,box,true)
	else:
		_unit_prop(doctor,lighter,false)
		if tm>=2.066:_let_go(tm)
	# A diegetic lens lift, steel shell peeling into the same clinical aisle.
	if tm<.591:
		_sparks.visible=not _still
		_sparks.position=Vector3(-.131*tm,1.2-.37*tm,-.27-.772*tm)
		_sparks.rotation.z=2.4*tm
		_sparks.scale=Vector3.ONE*maxf(.1,.431+.573*tm)
	var eye:=_blend(Vector3(-1.358,1.178,-1.378),Vector3(-.736,1.897,-.63))
	eye=eye.lerp(_blend(Vector3(-1.558,1.019,-2.806),Vector3(-.857,1.651,-3.827)),smoothstep(.936,2.096,tm))
	var at:=SITE+Vector3(-.067,.179,-.129-.17*_x)
	if tm<.952:
		# First the room, from his unassisted sightline. The inner door is gone.
		var progress:=smoothstep(.0,1.19,tm)
		var moving:=Vector3(-.121,1.337,.58).lerp(Vector3(-.773,1.011,-.484),progress)
		var across:=Vector3(.05,1.214,-4.402).lerp(Vector3(.173,.987,-3.813),progress)
		_take(moving,across,60.9-9.*progress+18.*_portrait,Vector2(.5,.43),.0,1.42,-.024*(1.-progress) if not _still else 0.)
	elif tm<2.066:
		_take(eye,at,lerpf(46.,36.,_x)+_portrait*23.,Vector2(.5,.43),.742,1.84,-.07*(1.-_x))
	else:
		var palm:=doctor.point("hand_r")
		var lens:=palm+Vector3(-.222,.184,.194)
		var spill:=smoothstep(2.409,2.943,tm)
		var case_center:=lighter.to_global(Y*.029)
		var aim:=palm.lerp(case_center,.384+.481*spill)
		var eye_end:=lens+Vector3(-.097,.039,.031)*spill
		_take(eye_end,aim,37.+_portrait*19.,Vector2(.502,.483),.065,2.17,-.048)

func _stained(amount:float)->void:
	# Keep the coat mark bound to the cloth from collapse to the embrace.
	doctor.stain=amount
	_floor.visible=amount>.134
	_floor.scale=Vector3(maxf(.011,amount),1.,maxf(.011,amount))

func _recognise()->void:
	var tm:=4.*_u
	var dash:=smoothstep(1.203,4.,tm)
	var initial:=Rescuer.ARRIVAL
	hero.position=FIRING.lerp(initial,dash)
	hero.rotation.y=lerpf(-.023,Rescuer.HEADING,dash)
	hero.weapon("pistol")
	# He finds her eyes after looking at the lighter. The head follows the
	# eye movement; the first breath stops just before he says her name.
	var focus:=smoothstep(.356,.827,tm)
	var inhale:=_pulse(.703,1.106,1.537,tm)
	var stumble:=_pulse(1.274,1.608,2.075,tm)
	var brace:=smoothstep(3.406,3.957,tm)
	hero.head_turn=Vector3(-.383+.057*focus-.218*dash+.036*inhale-.043*stumble,
		.083*(1.-focus)-.051*inhale+.094*dash,-.069+.041*focus-.036*stumble-.028*brace)
	hero.chest_turn=Vector3(.033*inhale-.099*stumble,-.048*stumble,.022*inhale)
	_walk(hero,initial-FIRING,(tm-1.203)/2.797,2.797)
	hero.pose("idle",.248+.11*dash)
	var shift:=smoothstep(.266,.412,tm)
	var shiver:=_pulse(.379,.417,.482,tm)
	_face(hero,"fear",.081+_voice+.084*inhale+.038*(1.-focus),shiver,
		Vector2(-.327+.493*shift-.117*inhale,-.49+.364*shift-.216*dash))
	# Keep the last visible eyelid movement passive. Her head stays against
	# the resin, with no answering nod or turn toward the camera.
	var close:=smoothstep(.322,3.873,tm)
	doctor.pose("down",1.)
	_face(doctor,"sad",.112-.022*close,.368+.585*close,
		Vector2(.199-.083*close,.346-.128*close))
	_stained(1.)
	if tm<1.904:
		# He recognises her first, holding the reverse until he says her name.
		var gaze:=hero.point("eyes")-.044*Y
		var eye:=gaze+Vector3(.494-.238*_x,-.127,.0)+Vector3(0.,.0,-.719+.073*_x)
		_take(eye,gaze,29.3+_portrait*15.,Vector2(.542,.374),.143,2.17,-.049)
	else:
		var at:=doctor.point("eyes")
		var eye:=at+Vector3(.378,.429,.082).lerp(Vector3(.264,.387,.126),_x)
		_take(eye,at+.033*Z,37.+_portrait*22.,Vector2(.479,.419),.183,2.439,-.156)

func _loose_weapon(q:float)->void:
	var travel:=clampf(q/.493,0.,1.)
	# Follow the centre of mass, not the empty grip. The slide hits on
	# the .69 cue. Its small second impact rolls it flat on the dust cover.
	var axis:=Basis.from_euler(Vector3(.0,.573,-1.563))
	var from:=_weapon_start.basis.orthonormalized()
	var roll:=from.slerp(axis,travel*(.71+.29*travel))
	var mass:=Vector3(.0,.034,-.056)
	var center:=_weapon_start*mass
	var stop:=_drop_at+axis*mass
	var arc:=center.lerp(stop,travel)
	arc.y=lerpf(center.y,stop.y,travel*travel)
	var bounce:=clampf((q-.493)/.198,.0,1.)
	var recoil:=4.*bounce*(1.-bounce)
	roll*=Basis.from_euler(Vector3(.028,-.058,.103)*recoil)
	arc.y+=.045*recoil
	arc.z+=smoothstep(.488,.729,q)*.102
	sidearm.visible=true
	sidearm.global_transform=Transform3D(roll,arc-roll*mass)

func _release()->void:
	var tm:=3.4*_u
	doctor.pose("down",1.)
	_face(doctor,"sad",.089,.953+.028*_x)
	_stained(1.)
	var step:=smoothstep(.333,1.179,tm)
	var down:=smoothstep(.732,1.49,tm)
	var impact:=_pulse(1.317,1.466,1.745,tm)
	var catch:=_pulse(.372,.862,1.284,tm)
	var brace:=smoothstep(2.941,3.4,tm)
	var scoop:=smoothstep(1.743,2.946,tm)
	hero.position=Rescuer.ARRIVAL.lerp(FINAL,step)
	hero.rotation.y=lerpf(Rescuer.HEADING,-HALF,step)
	hero.landing=tm
	# The right hand lands first. The shoulder yields under his weight as
	# he slides his open left palm under her neck, then takes the strain.
	var right:=smoothstep(1.203,2.31,tm)
	var left:=smoothstep(1.509,2.903,tm)
	var pressure:=_pulse(2.127,2.375,2.936,tm)
	hero.chest_turn=Vector3(-1.008*scoop-.085*catch-.092*impact+.215*brace,
		.048*scoop+.055*catch-.078*pressure,.016*scoop+.044*catch-.054*pressure)
	hero.head_turn=Vector3(-.544+.023*down+.35*scoop-.154*catch-.051*impact,
		.094+.363*down+.292*scoop,-.056+.031*impact-.023*pressure)
	hero.head_turn=hero.head_turn.lerp(Vector3(-.152,.791,-.05),brace)
	if tm<.541:
		hero.weapon("pistol")
		hero.pose("idle",.248)
	if tm>=.191:
		_loose_weapon(tm-.19)
		hero.weapon("none")
		if tm<.541:hero.blend_step(.087*(tm-.191)/.35)
		hero.pose("kneel",_u,down)
		if right>.0:
			_carry_grips(.0,left,right,pressure)
			hero.pose("kneel",_u,down)
			if brace>.0:
				hero.blend_step(.086*brace)
				hero.pose("cradle",1.,1.,-.06)
	_face(hero,"fear",.114+.053*catch,.553*_pulse(1.381,1.453,1.562,tm),
		Vector2(-.146-.138*pressure,-.357-.147*catch))
	if tm<.991:
		var e:=smoothstep(.175,.683,tm)
		var at:=_weapon_start.origin.lerp(_drop_at+Y*.053,e)
		if sidearm.visible:at=at.lerp(sidearm.to_global(Vector3(.0,.03,-.093)),.79)
		_take(Vector3(.525,.341,-.416),at,39.-e*11.+_portrait*20.,Vector2(.466,.512),.44,1.648,-.042)
	else:
		var center:=doctor.point("eyes").lerp(hero.point("eyes"),.522)
		var eye:=Vector3(1.651,.891,-3.173).lerp(Vector3(1.254,.781,-3.235),_x)
		var wide:=Vector3(1.673,.884,-3.81).lerp(Vector3(1.459,.755,-3.894),_x)
		_take(_blend(wide,eye),center,49.+_portrait*23.,Vector2(.491,.422),.548,2.021,-.027)

func _carry_grips(lift:float,left:float,right:float,squeeze:float=.0)->void:
	# Targets follow the live collar and the tangent plane of her coat.
	var under:Vector3=doctor.point("neck")+Vector3(-.007,-.074,.081)
	var coat:Transform3D=doctor.global_transform*doctor.bones.chest
	var palm:Vector3=coat*Vector3(.065,-.15,-.153)
	var up:Vector3=-coat.basis.z.normalized()
	var across:Vector3=coat.basis.x.normalized()
	var l:=Transform3D(Basis.from_euler(Vector3(-.18+lift*.17,-1.193,1.112)),under)
	var r:=Transform3D(Basis(up,across.cross(up).normalized(),across),palm)
	if left<1.:
		var left0:Transform3D=hero.global_transform*hero.bones.hand_l
		l=left0.interpolate_with(l,left)
		l.origin+=Vector3(-.093,-.044,-.098)*sin(PI*left)
	if right<1.:
		var right0:Transform3D=hero.global_transform*hero.bones.hand_r
		r=right0.interpolate_with(r,right)
		r.origin+=Vector3(-.082,.016,.061)*sin(PI*right)
	hero.grip(true,l,.25-.147*sin(PI*left)+.071*left+.105*squeeze)
	hero.grip(false,r,lerpf(.905,.134,smoothstep(.0,.43,right))+.134*squeeze)

func _embrace()->void:
	var plead:=_name=="hold"
	var confess:=_name=="truth"
	var weep:=_name=="grief"
	var last:=_name=="needle"
	var lift:=smoothstep(.032,.728,_u) if plead else 1.
	var bend:=smoothstep(.225,.875,_u) if weep else (1. if last else 0.)
	var fold:=smoothstep(.837,1.,_u) if weep else (1. if last else 0.)
	# Each intake has a short lift of the rib cage, followed by a softer,
	# longer collapse. Leave room for the two catches in the spoken line.
	var first:=_pulse(2.328,2.794,3.447,_sec) if weep else .0
	var second:=_pulse(4.189,4.592,5.412,_sec) if weep else .0
	var catch:=first+.79*second
	var gasp:=_pulse(2.023,2.387,2.687,_sec)+.63*_pulse(3.914,4.168,4.506,_sec) if weep else .0
	var tremor:=.019*sin(21.8*_sec)*catch if not _still else .0
	var grip:=_pulse(.263,.471,.724,_u)+.71*_pulse(.698,.772,.965,_u) if plead else .0
	var check:=_pulse(.582,.684,.87,_u) if confess else .0
	var listen:=_pulse(.388,.572,.995,_u) if confess else .0
	var concede:=_pulse(.089,.306,.479,_u) if confess else .0
	var ask:=_pulse(.077,.142,.227,_u)+.68*_pulse(.51,.617,.796,_u) if plead else .0
	var searching:=_pulse(.067,.217,.394,_u) if weep else .0
	var surrender:=_pulse(.278,.412,.608,_u) if last else .0
	var exhale:=smoothstep(.684,.919,_u) if last else .0
	# Taper the keyed motion at the edit points. The needle shot starts in
	# the exact pose of the final embrace, even on an out-of-order seek.
	var envelope:=smoothstep(.0,.147,_u)*(1.-smoothstep(.848,1.,_u))
	var breath:=envelope*(.012*sin(3.53*_sec)+.008*sin(1.236*_sec)) if not last else .0
	var scoop:=1.-smoothstep(.0,.937,lift)
	var fade_out:=smoothstep(.251,.883,_u) if plead else 1.
	var weight:=.024*grip-.014*ask+.019*catch-.011*gasp+.029*fold
	doctor.support=weight
	doctor.head_turn=Vector3(.196*lift-.58*weight,-.822*lift+.043*grip,.037*lift+.036*catch)
	doctor.pose("embraced",lift)
	_face(doctor,"closed" if fade_out>.5 else "sad",.089,.981+.019*fade_out)
	_stained(1.)
	hero.transform=Transform3D(Basis(Y,-HALF),FINAL)
	# At first he is looking almost straight down, past his left shoulder.
	# As the collar comes up he can finally meet her face. A glance goes
	# to the terminal on the scan, and back to her hand on the last line.
	var pitch:=-.219+.067*scoop-.161*bend+.133*listen-.063*catch+.081*fold
	var yaw:=.567+.224*scoop-.041*bend-.231*check-.185*searching
	var bank:=-.05-.079*bend-.08*fold+.042*concede-.027*ask
	hero.head_turn=Vector3(pitch+.063*ask+.082*gasp-.045*concede-.036*exhale,yaw,bank)
	var rock:=.066*gasp-.049*catch-.043*grip+.034*listen+.026*surrender-.029*exhale
	hero.chest_turn=Vector3(.075*lift-.793*scoop-.093*bend-.192*fold+breath+tremor+rock,
		.048+.098*fold-.065*check-.029*searching,
		.016+.083*bend+.023*catch-.036*ask+.02*concede)
	_carry_grips(lift,1.,1.,.75*grip+.971*catch+.317*concede)
	var cycles:=.0 if last else (1. if plead else (2. if weep else 3.))
	hero.pose("cradle",fposmod(_u*cycles,1.),1.,-.06)
	var blink:=.0
	if plead:blink=maxf(_pulse(.092,.106,.139,_u),_pulse(.483,.498,.53,_u))
	if confess:blink=maxf(_pulse(.365,.376,.398,_u),_pulse(.755,.766,.788,_u))
	if weep or last:
		blink=maxf(_pulse(.269,.281,.304,_u),minf(.99,bend*.875+.48*catch+.15*fold))
	var glance:=_pulse(.493,.569,.838,_u) if confess else .0
	var away:=_pulse(.036,.155,.349,_u) if weep else .0
	var glance_at:=Vector2(-.149+.584*glance+.441*away,-.393+.634*glance+.146*ask-.242*away)
	var mouth:=.071+.159*bend+3.*tremor+.214*catch+.108*fold+.098*gasp+.063*ask
	_face(hero,"anguish" if weep or last else "sad",maxf(_voice,mouth),blink,glance_at)
	if hero.face!=null and "tears" in hero.face:hero.face.tears=.22+.759*bend
	_loose_weapon(2.)

	var his:Vector3=hero.point("eyes")
	var hers:Vector3=doctor.point("eyes")
	var mid:Vector3=his.lerp(hers,.517)
	var deep:=.517
	match _name:
		"hold":
			var from:=_blend(Vector3(1.619,.826,-4.123),Vector3(1.562,.659,-3.811))
			var to:=_blend(Vector3(.981,.812,-3.827),Vector3(1.044,.763,-3.306))
			_take(from.lerp(to,_x),mid,39.+_portrait*13.,Vector2(.481,.409),deep,2.357,-.041)
		"proof":
			# A physical terminal and papers in the room, no player interface here.
			var cam_start:=Vector3(.339,2.08,-5.974)
			var cam_stop:=Vector3(1.934,1.763,-4.691)
			var at:Vector3=_vitals.to_global(Vector3(.0,1.571,-.056))
			var near:=smoothstep(.0,.419,_u)
			if _u<.456:
				_take(_blend(cam_start,Vector3(-.403,1.866,-4.856)).lerp(_blend(cam_stop,Vector3(.967,1.834,-4.628)),near),at,42.-6.*near+_portrait*28.,Vector2(.501,.389),.501,1.211)
			elif _u<.623:
				var tilt:=smoothstep(.456,.649,_u)
				var sheet:Vector3=_vitals.to_global(Vector3(-.757,1.005,.352))
				var lens:Vector3=_vitals.to_global(Vector3(-.663-.098*tilt,1.562,.782-.176*tilt))
				_take(lens,sheet,55.+_portrait*28.,Vector2(.513,.44),.287,2.29,-.043)
			else:
				var pull:=smoothstep(.613,1.,_u)
				var print_at:Vector3=_vitals.to_global(Vector3(-.589,1.102,-.017))
				var lens:Vector3=_vitals.to_global(Vector3(-.389-.186*pull,1.324-.141*pull,.446-.068*pull))
				_take(lens,print_at+Y*.01,40.7+_portrait*41.-2.2*pull,Vector2(.496,.464),.108,2.464,.018-.058*pull)
		"truth":
			var a:=Vector3(.382,2.228,.861)
			var z:=Vector3(1.791,1.176,-1.262)
			var near:=smoothstep(.173,1.,_u)
			var nudge:=Vector3(.171*sin(PI*_x),.0,.0)
			_take(a.lerp(z,_x)+nudge,mid,49.-15.*_x+_portrait*17.,Vector2(.477+.046*near,.592-.179*near),.0 if _u<.42 else .741,1.558*near,-.016)
		"grief":
			var eye:=Vector3(.963,.813,-3.623).lerp(Vector3(.512,.526,-2.931),_x)
			_take(eye,mid.lerp(his,.918*_x),46.-9.*_x+_portrait*21.,Vector2(.501,.421),.425-.267*_x,2.66,-.038)
		"needle":
			# Slide along the collar. The last movement is entirely mechanical.
			var neck:Transform3D=hero.global_transform*hero.bones.neck
			var at:=neck*Vector3(.0,-.058,.137)
			var normal:Vector3=neck.basis.z.normalized()
			var eye:Vector3=at+normal*lerpf(.286,.181,_x)-neck.basis.y*.037+neck.basis.x*lerpf(-.086,-.022,_x)
			# His nape faces almost straight up. The shot uses the local collar
			# normal so the implant cannot flip as his shoulders shudder.
			var roll:=lerpf(-.21,-.05,_x) if not _still else -.06
			_take(eye,at,35.+_portrait*21.,Vector2(.503,.411),.034,2.18,roll,neck.basis.y.normalized())
			_flash.position=at+normal*.132+.06*Y
			_flash.light_color=Color("ffd3a5")
			_flash.light_energy=.21+.64*_pulse(.231,.353,.482,_u)
