## Tide lock, lower perimeter. Y=0 is the coping. Three real cuts in
## the apron expose the sea. A relief dock to starboard at the entrance,
## two parallel routes around the flooded lock chamber, then a dry sill.
extends RefCounted
const K=preload("res://world/fabric.gd")
const Cutter=preload("res://world/lockport_cutter.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const LOCK:=Rect2(-4.8,-33.6,8.8,18.6)
const BERTH:=Rect2(4.6,-12.4,11.4,14.4)
const SPILL:=Rect2(-16.,-27.,6.2,10.)
const SEA:=-.93
const CUTTER_AT:=Vector3(8.32,.0,-5.3)
const CUTTER_YAW:=-.107
const GATE:=5.6
const INK:="191e1f"
const TAR:="272d2b"
const MARINE:="265967"
const BRASS:="ca964f"
const STEEL:="414b4b"
const ZINC:="737e77"
const SALT:="91a197"
const BONE:="dedbca"
const CONCRETE:="777b70"
const OXIDE:="9c4131"
const DEEP:="6c302b"
const PINE:="375144"
const DARK_GLASS:="213334"
const FIRE:="fc6452"
const GREEN:="acf1bb"
const WHITE:="e4e8da"
const PEARL:="e1cfaf"
const SEAL:="13191a"
var k:K

# Share the location's clock and texture. No new viewport, screen copy or
# independent process loop. A camera cut resets to the requested instant.
class Tide extends MeshInstance3D:
	var paint:ShaderMaterial
	var previous:=-1.
	var economy:=false

	func seek(t:float,reduced:bool)->void:
		var low:bool=get_parent().get("quality")==0
		if previous<.0 or low!=economy:
			economy=low
			paint.set_shader_parameter("economy",low)
		var phase:=.0 if reduced else (floorf(t*16.)/16. if low else t)
		if phase==previous:return
		previous=phase
		paint.set_shader_parameter("tide",phase)

static func sea(scene:Node3D)->Node3D:
	var surface:=Tide.new()
	surface.name="TidalBasin"
	# Skip the hidden water underneath the 32 by 64 m slab. Three open
	# cuts and three outside strips share one draw, even on the low tier.
	var sheet:=K.new()
	for patch:Rect2 in [LOCK,BERTH,SPILL,Rect2(-75.,-54.,59.,64.),Rect2(16.,-54.,59.,64.),Rect2(-75.,10.,150.,48.)]:
		var at:=patch.get_center()
		sheet.face(Vector3(at.x,.0,at.y),X*patch.size.x,-Z*patch.size.y,Color.WHITE)
	surface.mesh=sheet.structure.mesh()
	surface.position.y=SEA
	surface.paint=ShaderMaterial.new()
	surface.paint.shader=preload("res://world/lockport_water.gdshader")
	surface.paint.set_shader_parameter("weave",scene.get("_paint").get_shader_parameter("weave"))
	surface.material_override=surface.paint
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.layers=2
	scene.add_child(surface)
	surface.seek(.0,false)
	return surface

static func plan()->Dictionary:
	return {
		"bounds":Rect2(-14.,-43.,28.,49.),"spawn":Vector3(.0,.0,4.),"gate_x":GATE,
		"rows":[
			[-4.,.2,3.4,.8,1.04,"road"],
			[-10.75,-1.07,6.44,3.8,5.26,"switchroom"],
			[10.3,-10.22,11.4,4.36,.55,"berth"],
			[-6.71,-8.,2.54,5.1,2.72,"container"],
			[3.72,-6.27,1.31,3.63,1.17,"case"],
			[-2.7,-14.,3.73,.77,1.04,"road"],
			[-.4,-24.3,8.8,18.6,.66,"lock"],
			[-12.9,-22.,6.2,10.,.61,"spill"],
			[-8.38,-19.56,1.66,2.64,1.17,"case"],
			[-6.05,-25.01,1.84,3.81,2.74,"container"],
			[-11.44,-30.44,3.02,2.7,2.44,"winch"],
			[7.66,-19.44,5.44,2.57,2.72,"container"],
			[12.1,-23.5,3.77,3.52,5.26,"switchroom"],
			[6.34,-24.22,2.02,1.526,1.17,"case"],
			[8.677,-29.194,2.32,4.69,2.72,"container"],
			[-2.06,-36.55,5.63,2.52,2.72,"container"],
			[-9.74,-39.28,2.05,4.5,1.16,"case"],
			[11.34,-37.81,3.61,2.79,2.44,"winch"],
			# Partition the berth to catch shots on the pilothouse, while
			# still allowing rounds to fly clear over the surrounding sea.
			[10.3,-1.05,11.4,6.1,.55,"berth"],
			[5.7875,-6.07,2.375,3.94,.55,"berth"],
			[8.435,-6.07,2.92,3.94,2.556,"cutter"],
			[12.9475,-6.07,6.105,3.94,.55,"berth"]
		],
		"patrol":[
			[[.03,-3.85],[-8.48,-3.85],[-9.24,-8.25],[-8.48,-3.85]],
			[[-3.95,-11.55],[8.85,-13.94],[12.51,-14.28],[8.85,-13.94]],
			[[10.21,-32.71],[5.29,-32.9],[5.29,-26.24],[5.29,-32.9]],
			[[-6.32,-40.89],[9.75,-40.8],[12.66,-41.32],[9.75,-40.8]]
		],
		"ports":[-6.57,-15.37,-34.26,-32.86],
		"holes":[LOCK,BERTH,SPILL],"water_level":SEA,
		"line":[[.0,-9.8],[-4.8,-12.26],[-6.21,-14.04],[-6.21,-21.96],[-8.03,-23.19],[-8.03,-34.64],[-4.19,-34.43],[2.26,-34.49],[5.62,-42.08]],
		"ceiling":.0
	}

func build(kit:K,layout:Dictionary)->void:
	k=kit
	Cutter.new().build(k,CUTTER_AT,CUTTER_YAW)
	_switchroom(Vector3(-10.75,0.,-1.07),PI,6.44,3.80,"B1")
	_switchroom(Vector3(12.1,0.,-23.5),-PI*.5,3.52,3.77,"P4")
	# Only deck fixtures and the launch have surveyed hit volumes.
	# Keep the open water and overhead works out of the impact mesh.
	layout.surface_limit=k.structure.idx.size()
	_berths()
	_perimeter(layout)
	_safety()
	_wall_gate()
	_gantry()
	_service()
	_horizon()
	k.layer=k.structure

# The tender sits at the outer lip. Inside the building, an open-water
# cut splits the route in two. On the west side a discharge slot narrows
# the towing path to a service catwalk.
func _berths()->void:
	k.layer=k.background
	# Natural water edges retain dark tidal staining under the ledge.
	for hole:Rect2 in [LOCK,BERTH,SPILL]:
		var center:=hole.get_center()
		for s:float in [-1.,1.]:
			var x:float=center.x+s*hole.size.x*.5
			if absf(x)<15.99:
				k.push(Vector3(x,.0,center.y),-s*PI*.5)
				_coping(hole.size.y,hole==LOCK)
				k.pop()
			k.push(Vector3(center.x,.0,center.y+s*hole.size.y*.5),PI if s>0. else .0)
			_coping(hole.size.x,hole==LOCK)
			k.pop()
	# Belay a single spring to each shore post. Lines stay within the
	# berth, over the water, so the bow and stern remain accessible.
	for n in 2:
		var x:=4.827
		var z:=-10.85 if n==0 else .237
		_bitt(Vector3(x,.0,z),-1.)
		var end:Vector3=CUTTER_AT+Cutter.PORT_CLEATS[n].rotated(Y,CUTTER_YAW)
		_cable(Vector3(x,.267,z),end,.198,.051,"a4987e")
	for n in 3:
		for s:float in [-1.,1.]:
			var c:=Vector3(-.4+4.096*s,.0,-18.11-6.089*n)
			_bitt(c,s)
	for z in [-17.92,-24.11,-31.07]:
		k.push(Vector3(3.848,.0,z),-.5*PI)
		_ladder(Vector3.ZERO,.451,-1.212)
		k.pop()
	# The inactive lower gates still show their counterweights and tide
	# marks when viewed sideways from the apron.
	k.layer=k.background
	for s:float in [-1.,1.]:
		for j in 2:
			k.push(Vector3(-.4+s*3.994,-.032,-16.327-j*15.93),-PI*s*.5)
			k.box(Y*(-.527),Vector3(1.078,1.981,.339),TAR,F.RUBBER,.033)
			k.box(Vector3(.0,-.592,.145),Vector3(.719,1.983,.27),PINE,F.ENAMEL,.045)
			k.face(Vector3(.0,-.352,.292),X*.15,Y*1.421,BONE,F.PAINT)
			for i in 9:
				k.face(Vector3(-.048,.29-.143*i,.30),X*(.177 if i%2==0 else .12),Y*.051,INK)
			k.pop()
	for j in 4:
		var x:=(-.4+2.09*(j-1.5))
		k.box(Vector3(x,-.76,-33.245),Vector3(2.073,1.627,.356),DEEP,F.ROLLER)
		k.box(Vector3(x,.077,-33.23),Vector3(2.09,.112,.401),STEEL)
		k.box(Vector3(x-.949,-.23,-33.02),Vector3(.125,1.5,.151),OXIDE)
	k.layer=k.structure

# Local +Z points toward water. Flush gratings share the same plane as
# the raised bolts and brass-inset route chevrons, below the player feet.
func _coping(w:float,lock:bool)->void:
	k.layer=k.background
	k.box(Vector3(.0,-1.16,-.186),Vector3(w,2.31,.366),CONCRETE,F.CAST)
	k.face(Vector3(.0,-.587,.003),X*w,Y*.583,"384e44",F.RIB)
	k.face(Vector3(.0,-.805,.008),X*w,Y*.098,"728574",F.CAST)
	k.box(Vector3(.0,-.116,.04),Vector3(w,.243,.156),TAR,F.RUBBER)
	k.box(Vector3(.0,.045,.046),Vector3(w,.084,.196),ZINC,F.ENAMEL)
	k.face(Vector3(.0,.008,-.134),X*w,-Z*.24,STEEL,F.GRILLE)
	k.face(Vector3(.0,.009,-.335),X*w,-Z*.066,PEARL,F.PAINT)
	var count:=maxi(1,roundi(w/2.432))
	var step:=w/count
	for j in count:
		var x:=step*(j+.5)-w*.5
		k.layer=k.background
		_fender(x)
		k.box(Vector3(x,.181,.054),Vector3(.228,.237,.204),TAR,F.ENAMEL)
		k.box(Vector3(x,.314,.051),Vector3(.24,.039,.213),ZINC)
		k.face(Vector3(x,.20,-.054),-X*.149,Y*.061,GREEN if lock else PEARL,F.LIT)
		k.layer=k.fine
		k.face(Vector3(x,.011,-.153),X*.379,-Z*.216,ZINC,F.ENAMEL)
		for s:float in [-1.,1.]:
			k.face(Vector3(x+s*.111,.014,-.168),X*.042,-Z*.046,TAR)
		# Several low rails around the chamber, with open towing gaps.
		if j%3==1:
			k.layer=k.background
			k.box(Vector3(x,.273,.118),Vector3(.113,.493,.119),TAR)
			k.box(Vector3(x,.515,.118),Vector3(.21,.065,.214),SALT)
			k.face(Vector3(x,.445,.055),X*.094,Y*.084,BONE,F.ENAMEL)
		elif j%3==0:
			k.face(Vector3(x,.015,-.422),X*.41,-Z*.071,SALT,F.PAINT)
		for n in 8:
			var x1:=x+(n-3.5)*step/8.
			k.face(Vector3(x1,.009,-.132),X*.021,-Z*.194,INK,F.RUBBER)
	k.layer=k.structure

# The submerged tips and backs of the rubbing strips are never exposed.
# A folded front keeps the two bevel highlights along the full height.
func _fender(x:float)->void:
	var p:=Vector3(x,-.46,.274)
	k.face(p,X*.302,Y*1.114,INK,F.RUBBER)
	k.face(p+Vector3(.0,.557,-.084),X*.379,-Z*.162,TAR,F.RUBBER)
	for s:float in [-1.,1.]:
		k.face(p+Vector3(.17*s,.0,-.019),Vector3(.038,.0,-s*.038),Y*1.114,INK,F.RUBBER)
		k.face(p+Vector3(.189*s,.0,-.104),-Z*.132*s,Y*1.114,INK,F.RUBBER)

func _bitt(at:Vector3,bank:float)->void:
	k.push(at)
	k.layer=k.background
	# Each socket projects over the cut. A shelf cast into the coping
	# transfers tension back into the quay, including the launch springs.
	k.box(Vector3(.138*bank,-.088,.0),Vector3(.842,.19,.567),STEEL,F.CAST)
	k.face(Vector3(-.286*bank,-.083,.0),Z*.504*bank,Y*.098,BRASS,F.CAUTION)
	k.layer=k.fine
	for s:float in [-1.,1.]:
		k.beam(Vector3(-.149*bank,-.126,s*.195),Vector3(.349*bank,-.517,s*.195),.084,.088,TAR)
	k.layer=k.background
	k.box(Y*.079,Vector3(.453,.15,.476),STEEL,F.ENAMEL)
	k.tube(Y*.131,Y*.376,.162,TAR,10,F.STEEL,false)
	k.cylinder(Y*.392,.237,.092,OXIDE,10,F.ENAMEL)
	k.layer=k.fine
	k.tube(Y*.436,Y*.447,.178,DEEP,8)
	for i in 2:
		k.tube(Y*(.174+i*.046),Y*(.219+i*.046),.171,"918056",10,F.RUBBER,false)
	k.pop()
	k.layer=k.background

func _cable(a:Vector3,b:Vector3,sag:float,r:float,col:String)->void:
	var last:=a
	for i in 9:
		var t:float=(i+1)/9.
		var p:=a.lerp(b,t)-Y*4.*sag*t*(1.-t)
		k.beam(last,p,r,r,col,F.RUBBER)
		last=p

func _ladder(at:Vector3,high:float,low:float)->void:
	k.push(at)
	for s:float in [-1.,1.]:
		var p:=Vector3(.267*s,.0,.138)
		k.box(p+Y*((high+low)*.5),Vector3(.056,high-low,.073),ZINC,F.INOX)
		for y in [low+.18,high-.097]:k.box(p+Y*y-Z*.133,Vector3(.071,.073,.31),STEEL)
	var n:=floori((high-low)/.284)
	for i in n:k.box(Vector3(.0,low+.179+.284*i,.138),Vector3(.541,.046,.06),ZINC,F.INOX)
	k.pop()

func _strip(p:Vector3,width:float,tone:String=WHITE,amount:float=.91)->void:
	k.box(p,Vector3(width+.166,.214,.272),TAR,F.ENAMEL)
	k.face(p+Z*.142,X*width,Y*.101,tone,F.LIT)
	k.face(p-Y*.108,X*width,Z*.149,tone,F.LIT)
	k.halo(p-Y*.145+Z*.151,tone,amount)

func _pane(p:Vector3,w:float,h:float,n:int,glow:int=4)->void:
	k.box(p,Vector3(w+.128,h+.161,.192),TAR,F.ENAMEL)
	var step:=w/n
	for i in n:
		var x:=step*(i+.5)-w*.5
		var lit:=glow>0 and (i+1)%glow==0
		k.face(p+Vector3(x,.0,.098),X*(step-.052),Y*h,"b1b4a3" if lit else DARK_GLASS,F.LIT if lit else F.GLASS)
	k.box(p+Vector3(.0,.279*h,.102),Vector3(w+.162,.067,.035),STEEL)
	k.box(p+Vector3(.0,-.52*h,.124),Vector3(w+.252,.077,.26),ZINC)

func _switchroom(at:Vector3,yaw:float,w:float,d:float,stamp:String)->void:
	k.push(at,yaw)
	k.layer=k.structure
	k.box(Y*1.442,Vector3(w-.223,2.871,d-.232),CONCRETE,F.CAST,.045)
	k.box(Y*.211,Vector3(w-.094,.426,d-.063),STEEL,F.RUBBER)
	k.box(Y*4.019,Vector3(w-.361,2.25,d-.346),PINE,F.RIB)
	for h in [2.823,5.17]:k.box(Y*h,Vector3(w,.185,d),TAR,F.ENAMEL,.036)
	for n in 4:
		k.push(Vector3.ZERO,n*PI*.5)
		var edge:float=(d if n%2==0 else w)*.5
		var span:float=w if n%2==0 else d
		_pane(Vector3(.0,4.018,edge-.144),span-.482,1.267,4 if span<4. else 7,5)
		k.face(Vector3(.0,2.62,edge-.109),X*(span-.384),Y*.161,TAR,F.PAINT)
		k.box(Vector3(.0,1.48,edge-.105),Vector3(span*.72,1.367,.097),STEEL,F.ENAMEL)
		k.face(Vector3(.0,1.453,edge-.052),X*(span*.659),Y*1.188,INK,F.GRILLE)
		if n==0 or n==1:
			var sign_at:=Vector3(.0,1.472,edge-.026)
			k.box(sign_at,Vector3(1.528,.769,.048),DEEP,F.ENAMEL,.017)
			k.text(stamp,sign_at+Z*.032,.491,BONE,1.31)
			_strip(Vector3(.0,2.792,edge-.058),1.946,PEARL,.79)
		if n==2:_ladder(Vector3(.0,.0,edge-.057),5.17,.15)
		k.pop()
	for s:float in [-1.,1.]:
		k.box(Vector3(s*(w*.5-.136),2.577,d*.5-.112),Vector3(.199,5.177,.186),ZINC,F.INOX)
		for y in [1.242,2.343]:
			k.box(Vector3(s*(w*.5-.134),y,d*.5-.109),Vector3(.25,.111,.219),STEEL,F.ENAMEL)
	k.pop()


# The inshore concrete service galleries face the towing paths. The cuts are
# deliberately open to daylight and water. Door rebates coincide with the
# independently animated shutters in world/access.gd.
func _perimeter(layout:Dictionary)->void:
	for s:float in [-1.,1.]:
		var fore:=float(layout.ports[0 if s<.0 else 1])
		var aft:=float(layout.ports[2 if s<.0 else 3])
		var mouth:=SPILL if s<.0 else BERTH
		var intervals:=[]
		# Four shore gates. Leave room for the moving leaf, side returns and
		# copper mesh in front of the opening.
		var edges:=[-44.23,9.93,mouth.position.y,mouth.end.y,fore-1.22,fore+1.22,aft-1.22,aft+1.22]
		edges.sort()
		for i in range(1,edges.size()):
			var far_z:float=edges[i-1]
			var near_z:float=edges[i]
			var z:float=(near_z+far_z)*.5
			if z<mouth.end.y and z>mouth.position.y:continue
			if absf(z-fore)<1.22 or absf(z-aft)<1.22:continue
			intervals.append(Vector2(far_z,near_z))
		for span:Vector2 in intervals:
			var w:=span.y-span.x
			k.push(Vector3(s*14.994,.0,(span.x+span.y)*.5),-s*.5*PI)
			_bulkhead(w,span.x< -26. or s<.0)
			k.pop()
		for p:float in [fore,aft]:
			k.push(Vector3(s*14.993,.0,p),-s*.5*PI)
			k.layer=k.structure
			k.box(Vector3(.0,4.5,-.37),Vector3(2.456,2.95,.715),CONCRETE,F.CAST)
			k.box(Vector3(.0,5.863,.077),Vector3(2.451,.243,.354),TAR)
			k.box(Vector3(.0,3.763,.16),Vector3(3.385,.312,.867),STEEL,F.ENAMEL)
			_strip(Vector3(.0,3.603,.431),1.861,PEARL)
			k.pop()
		# The crane rails run above the window bands. A travel opening at
		# the starboard pier frames the tower and the moored cutter.
		var z_front:=2.04 if s>0. else 9.96
		var z_rear:=-12.583 if s>0. else -27.02
		k.layer=k.background
		for p:Vector2 in [Vector2(-44.42,z_rear),Vector2(z_front,9.97)]:
			if p.y-p.x<1.:continue
			var dz:=p.y-p.x
			k.box(Vector3(16.13*s,6.,(p.x+p.y)*.5),Vector3(2.986,.229,dz),STEEL)
			k.box(Vector3(16.13*s,6.213,(p.x+p.y)*.5),Vector3(.378,.228,dz),ZINC)
		for end in [mouth.position.y,mouth.end.y]:
			k.box(Vector3(s*15.464,-1.628,end),Vector3(2.016,3.073,.552),STEEL,F.CAST)
			k.cylinder(Vector3(s*16.576,2.27,end),.417,6.972,TAR,10)
			k.cylinder(Vector3(s*16.576,5.639,end),.496,.417,SALT,10,F.ENAMEL)
			k.cylinder(Vector3(s*16.576,6.138,end),.235,.687,OXIDE,10,F.ENAMEL)
			k.cylinder(Vector3(s*16.576,6.53,end),.179,.285,FIRE if s<0. else GREEN,10,F.LIT)
	# Sea entrance, seen over the stern when looking back. Outside this
	# concrete collar the breakwater and harbour stay visible.
	k.layer=k.structure
	k.push(Vector3(.0,.0,9.661),PI)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*10.711,3.326,-1.271),Vector3(9.411,8.193,2.517),CONCRETE,F.CAST)
		k.box(Vector3(s*10.711,5.615,.0),Vector3(9.484,1.553,.248),PINE,F.RIB)
		k.box(Vector3(s*6.484,4.193,.0),Vector3(.747,9.661,.347),MARINE,F.ENAMEL)
		k.box(Vector3(s*6.449,2.31,.191),Vector3(.301,4.627,.172),ZINC,F.CAUTION)
		_pane(Vector3(s*10.,3.98,.049),5.43,1.244,5)
		_strip(Vector3(s*10.073,2.882,.247),3.67)
	k.box(Vector3(.0,8.096,-.94),Vector3(31.,1.621,2.918),STEEL,F.ENAMEL)
	_rail(Vector3(.0,8.928,.561),30.474,1.,ZINC)
	if k.arrival==12:
		for s:float in [-1.,1.]:_rail(Vector3(3.94*s,.0,.2),4.12,1.13,STEEL)
	else:_rail(Vector3(.0,.0,.2),12.,1.13,STEEL)
	_intake()
	k.pop()
	k.layer=k.structure

func _bulkhead(w:float,upper:bool)->void:
	k.layer=k.structure
	k.box(Vector3(.0,1.744,-.815),Vector3(w,8.439,1.615),CONCRETE,F.CAST)
	k.box(Vector3(.0,.264,.018),Vector3(w,.528,.265),TAR)
	k.box(Vector3(.0,5.856,.038),Vector3(w,.237,.396),STEEL,F.ENAMEL)
	k.face(Vector3(.0,1.064,.003),X*w,Y*.28,PINE,F.PAINT)
	k.face(Vector3(.0,1.339,.004),X*w,Y*.047,BONE,F.PAINT)
	var n:=maxi(1,roundi(w/4.392))
	var l:=w/n
	for j in n:
		var a:=l*(j+.5)-w*.5
		k.box(Vector3(a-l*.493,2.928,.055),Vector3(.172,5.856,.131),ZINC,F.ENAMEL)
		if l>2.08:
			k.push(Vector3(a,.0,.0))
			if j%3==1:
				k.box(Vector3(.0,2.37,.036),Vector3(l*.76,1.583,.16),TAR,F.ENAMEL)
				k.face(Vector3(.0,2.37,.117),X*(l*.698),Y*1.421,INK,F.GRILLE)
				for s:float in [-1.,1.]:
					k.box(Vector3(.523*s,2.37,.12),Vector3(.091,1.54,.128),STEEL)
			else:
				_pane(Vector3(.0,2.285,.016),l*.777,1.27,3,6)
			k.box(Vector3(.0,4.597,.0),Vector3(l*.854,1.278,.155),PINE,F.RIB)
			k.face(Vector3(.0,4.173,.08),X*(l*.86),Y*.078,SALT,F.PAINT)
			k.layer=k.fine
			for s:float in [-1.,1.]:
				k.box(Vector3(l*s*.418,3.197,.086),Vector3(.063,3.12,.114),TAR)
				k.box(Vector3(l*s*.418,2.995,.106),Vector3(.105,.226,.145),ZINC,F.INOX)
			var hue:=PEARL if j%2==0 else GREEN
			if j%3==2:_strip(Vector3(.0,3.467,.237),l*.483,hue,.831)
			k.layer=k.structure
			k.pop()
	k.layer=k.background
	if upper:
		k.box(Vector3(.0,8.372,-3.097),Vector3(w,4.781,2.591),STEEL,F.RIB)
		k.box(Vector3(.0,10.799,-3.184),Vector3(w+.084,.235,3.086),TAR)
		if w>1.75:
			_pane(Vector3(.0,8.371,-1.751),w*.919,1.487,maxi(2,ceili(w/1.531)),7)
			_rail(Vector3(.0,5.972,.07),w,1.13,ZINC)
			k.layer=k.fine
			# Projecting metal awnings and short knee braces over the
			# upper glazing, clear of both crane travel rails.
			k.box(Vector3(.0,9.332,-1.328),Vector3(w*.983,.134,1.187),PINE,F.ENAMEL)
			k.box(Vector3(.0,9.308,-.753),Vector3(w*.986,.199,.078),TAR)
			for s:float in [-1.,1.]:
				k.box(Vector3(s*w*.43,8.336,-1.62),Vector3(.089,4.627,.138),ZINC)
				k.beam(Vector3(s*w*.43,8.659,-1.624),Vector3(s*w*.43,9.281,-.774),.071,.079,ZINC)
	k.layer=k.structure

func _rail(at:Vector3,w:float,h:float,tone:String)->void:
	var count:=ceili(w/2.19)
	for i in count+1:
		var p:=at+X*(w*i/count-w*.5)
		k.box(p+Y*h*.5,Vector3(.066,h,.068),tone)
	for y:float in [h,h*.46,.065]:
		k.box(at+Y*y,Vector3(w+.074,.06 if y>.1 else .122,.068),tone)
	k.layer=k.fine
	for i in count+1:
		var p:=at+X*(w*i/count-w*.5)
		k.box(p+Y*.177,Vector3(.118,.188,.104),TAR)
	k.layer=k.background

func _safety()->void:
	# A faded white split in the lane directs traffic around both sides of
	# the chamber. Bare drainage slots and chain covers carry the same width.
	k.layer=k.background
	for seg in [
		[.0,5.31,.0,-7.91],[.0,-7.91,-6.09,-13.62],[.0,-7.91,4.463,-12.98],
		[-6.09,-13.62,-6.09,-21.48],[-6.09,-21.48,-8.33,-23.456],
		[-8.33,-23.456,-8.33,-34.53],[-8.33,-34.53,2.17,-34.53],
		[2.17,-34.53,5.61,-37.976],[5.61,-37.976,5.61,-42.681],
		[4.463,-12.98,11.225,-17.032],[11.225,-17.032,11.225,-20.31],
		[11.225,-20.31,9.076,-22.022],[9.076,-22.022,9.076,-25.682],
		[9.076,-25.682,5.686,-28.991],[5.686,-28.991,5.686,-38.25]]:
		var a:=Vector3(seg[0],.0051,seg[1])
		var b:=Vector3(seg[2],.0051,seg[3])
		var along:=a.direction_to(b)
		var normal:=along.cross(Y)
		var length:=a.distance_to(b)
		var count:=maxi(1,roundi(length/2.3))
		var step:=length/count
		for n in count:
			var p:=a+along*(n+.5)*step
			k.face(p,normal*.087,along*step*.565,"c6c4b3",F.PAINT)
			if n==0 and length>4.:
				for side:float in [-1.,1.]:
					k.face(p+normal*side*.191+along*.231+Y*.002,normal*.38-along*.334*side,along*.105,"c6c4b3",F.PAINT)
	for z in [-1.76,-10.96,-14.62,-34.05,-42.38]:
		var w:=16.33 if z> -13. else 26.927
		var c:=Vector3(-4.38 if z> -13. else .0,.004,z)
		k.face(c,X*w,-Z*.212,STEEL,F.GRILLE)
		for s:float in [-1.,1.]:
			k.face(c+Z*.116*s,X*w,-Z*.022,ZINC,F.INOX)
		k.layer=k.fine
		for j in floori(w/.179):
			k.face(c+X*(.179*j-w*.5)+Y*.004,X*.027,-Z*.174,INK)
		k.layer=k.background
	for s:float in [-1.,1.]:
		for n in 16:
			var p:=Vector3(5.6+2.77*s,.018,-38.43-.231*n)
			k.face(p,X*.194,-Z*.096,BONE,F.PAINT)
		for i in 4:
			var at:=Vector3(s*12.87,.01,-14.5-.444*i)
			k.face(at,X*1.851,-Z*.236,SALT,F.PAINT)
	# Drain gates straddle each expansion joint, with machined access covers.
	k.layer=k.fine
	for side:float in [-1.,1.]:
		for z:float in [-4.59,-14.34,-33.457,-39.9]:
			if z== -4.59 and side>0.:continue
			k.push(Vector3(side*10.931,.006,z))
			k.box(Y*.003,Vector3(1.176,.013,.763),TAR,F.RIB)
			k.face(Y*.011,X*1.047,-Z*.657,ZINC,F.ENAMEL)
			for s:float in [-1.,1.]:
				k.face(X*(s*.393)+Y*.014,X*.084,-Z*.184,INK,F.RUBBER)
			k.pop()
	k.layer=k.structure


# Massive north flood door. A personnel shutter is cut into the right
# abutment. The cam and panel recesses leave room for the moving leaf.
func _wall_gate()->void:
	k.layer=k.background
	k.push(Vector3(.0,.0,-44.038))
	k.box(Vector3(.0,6.714,-1.31),Vector3(32.646,16.754,2.611),CONCRETE,F.CAST)
	k.box(Vector3(.0,15.38,-1.369),Vector3(32.806,.655,3.515),TAR,F.ENAMEL)
	k.box(Vector3(9.287,6.39,.18),Vector3(11.981,1.487,.339),STEEL,F.RIB)
	_pane(Vector3(9.427,9.216,.069),10.369,2.367,8,4)
	for i in 3:
		k.box(Vector3(10.596,11.447+.711*i,.123),Vector3(8.14,.294,.382),PINE,F.ENAMEL)
	k.box(Vector3(5.6,4.277,.21),Vector3(5.998,.899,.381),PINE,F.ENAMEL)
	_strip(Vector3(5.6,3.856,.574),3.886,GREEN,1.22)
	# The moving shutter carries the B1 stencil. Its lintel has a grille
	# and paired green lamps, visible even when the blade is retracted.
	k.face(Vector3(5.6,4.313,.41),X*3.728,Y*.335,TAR,F.GRILLE)
	for j in 8:
		k.box(Vector3(3.79+.518*j,4.313,.437),Vector3(.056,.342,.042),ZINC)
	for s:float in [-1.,1.]:
		k.face(Vector3(GATE+2.366*s,4.313,.41),X*.422,Y*.148,GREEN,F.LIT)
		var p:=Vector3(GATE+2.236*s,1.922,.207)
		k.box(p,Vector3(.371,3.844,.593),STEEL,F.INOX)
		k.box(p+Z*.31,Vector3(.221,3.643,.12),PINE)
		for j in 7:k.face(p+Z*.374+Y*(1.224-.411*j),X*.143,Y*.25,GREEN if j in [0,1,4] else ZINC,F.LIT if j in [0,1,4] else F.PAINT)
	for x in [8.66,14.21]:
		k.box(Vector3(x,4.487,.137),Vector3(.312,8.957,.222),STEEL)
	k.box(Vector3(11.552,2.425,.044),Vector3(4.712,3.014,.143),TAR,F.ENAMEL)
	k.face(Vector3(11.554,2.428,.121),X*4.437,Y*2.834,INK,F.GRILLE)
	for x:float in [10.419,12.631]:
		_extractor(Vector3(x,2.424,.125),1.035)
	for j in 6:
		k.box(Vector3(9.618+.766*j,2.42,.237),Vector3(.064,2.941,.068),ZINC)
	for y in [.689,3.886,4.149]:k.box(Vector3(11.513,y,.18),Vector3(4.977,.145,.187),STEEL)
	_strip(Vector3(11.526,4.393,.217),2.631,WHITE,.763)
	# Riveted vertical-lift gate with an iris-shaped circular inspection
	# hatch. The metallic silhouette stays legible from the entry berth.
	k.push(Vector3(-5.98,.0,.24))
	k.box(Vector3(.0,6.762,-.172),Vector3(16.12,13.531,.298),TAR,F.RUBBER)
	k.box(Vector3(.0,6.602,.003),Vector3(13.159,12.86,.253),DEEP,F.RIB)
	k.face(Vector3(.0,6.946,.141),X*12.724,Y*11.721,OXIDE,F.ROLLER)
	for i in 8:
		var h:=.718+1.661*i
		k.box(Vector3(.0,h,.259),Vector3(13.053,.228,.24),DEEP,F.ENAMEL)
		k.box(Vector3(.0,h,.391),Vector3(13.104,.128,.065),OXIDE,F.ENAMEL)
		for s:float in [-1.,1.]:
			for x in ([.0,3.,6.] if s>0. else [3.,6.]):
				k.box(Vector3(s*x,h,.44),Vector3(.225,.317,.047),DEEP)
	for s:float in [-1.,1.]:
		for x in [3.877,6.279]:
			k.box(Vector3(s*x,6.601,.292),Vector3(.389,13.102,.342),DEEP,F.ENAMEL)
			k.box(Vector3(s*x,6.601,.468),Vector3(.283,13.102,.083),OXIDE,F.ENAMEL)
		for sy:float in [-1.,1.]:
			var a:=Vector3(s*6.208,6.69+sy*6.123,.493)
			var b:=Vector3(s*1.61,6.69+sy*1.174,.493)
			k.beam(a,b,.373,.54,DEEP,F.ENAMEL)
			k.beam(a+Z*.23,b+Z*.23,.267,.139,OXIDE,F.ENAMEL)
		_counterweight(s)
	# Annular mounting, overlapping shutter leaves and painted detents.
	k.push(Vector3(.0,6.61,.56))
	k.tube(-Z*.262,Z*.181,3.966,TAR,48,F.RUBBER)
	k.ring(Z*.192,3.642,3.925,ZINC,48,F.INOX)
	k.ring(Z*.214,3.072,3.586,DEEP,48,F.ENAMEL)
	k.ring(Z*.225,2.769,3.097,"c8c5b5",48,F.ENAMEL)
	k.tube(Z*.236,Z*.332,2.741,PINE,40,F.INOX)
	k.ring(Z*.358,1.211,2.627,"354746",48,F.RIB)
	k.ring(Z*.375,1.08,1.221,ZINC,36,F.INOX)
	k.tube(Z*.388,Z*.447,1.074,STEEL,32)
	k.ring(Z*.455,.862,1.029,TAR,28,F.RUBBER)
	k.ring(Z*.466,.587,.828,ZINC,28,F.ENAMEL)
	k.tube(Z*.469,Z*.723,.586,PINE,28,F.ENAMEL,true,.482)
	k.ring(Z*.736,.211,.38,SALT,16,F.INOX)
	for i in 18:
		k.push(Vector3.ZERO)
		k.frame.basis=k.frame.basis*Basis(Z,TAU*i/18.+.13)
		k.face(Vector3(.0,3.339,.219),X*.25,Y*.164,INK)
		k.face(Vector3(.0,3.341,.22),X*.153,Y*.146,OXIDE,F.ENAMEL)
		if i%3==1:k.face(Vector3(.0,2.908,.23),X*.377,Y*.29,OXIDE,F.PAINT)
		var a:=Vector3(-.42,1.128,.39)
		var b:=Vector3(.29,2.594,.39)
		k.beam(a,b,.081,.142,STEEL,F.ENAMEL)
		k.layer=k.fine
		k.tube(Vector3(.0,3.339,.228),Vector3(.0,3.339,.315),.075,ZINC,6,F.INOX)
		k.layer=k.background
		k.pop()
	k.pop()
	k.box(Vector3(.0,13.61,.187),Vector3(14.423,.746,.871),STEEL,F.ENAMEL)
	k.box(Vector3(.0,13.6,.625),Vector3(13.157,.53,.112),PINE,F.ENAMEL)
	for s:float in [-1.,1.]:
		k.text("063" if s<.0 else "B1",Vector3(s*5.023,11.614,.547),.972,BONE,2.117)
		k.box(Vector3(4.983*s,.631,.556),Vector3(2.015,.586,.167),TAR)
		k.face(Vector3(4.982*s,.631,.644),X*1.934,Y*.468,PEARL,F.CAUTION)
		_strip(Vector3(s*4.336,13.239,.628),3.077,WHITE,.748)
	k.pop()
	k.box(Vector3(.0,14.836,.083),Vector3(32.116,.31,1.117),ZINC)
	_rail(Vector3(.0,15.026,.461),31.89,1.074,SALT)
	k.pop()
	k.layer=k.structure

func _counterweight(side:float)->void:
	k.push(Vector3(side*7.271,.0,.366))
	k.layer=k.background
	k.box(Y*7.329,Vector3(1.277,14.61,.689),STEEL,F.ENAMEL)
	k.box(Vector3(.0,1.769,.132),Vector3(1.541,3.521,.621),TAR,F.CAST,.043)
	k.cylinder(Vector3(.0,5.576,.296),.494,5.602,PINE,12,F.ENAMEL)
	k.cylinder(Vector3(.0,10.989,.296),.235,6.332,SALT,12,F.INOX)
	for i in 4:
		var h:=3.148+1.627*i
		k.cylinder(Vector3(.0,h,.296),.538,.186,TAR,12)
		k.cylinder(Vector3(.0,h+.086,.296),.576,.054,ZINC,12)
	k.box(Vector3(.0,13.396,.338),Vector3(1.173,1.913,.753),OXIDE,F.ENAMEL,.059)
	k.tube(Vector3(.0,13.696,.712),Vector3(.0,13.696,.791),.384,TAR,12)
	k.tube(Vector3(.0,13.696,.794),Vector3(.0,13.696,.835),.258,DEEP,10)
	k.layer=k.fine
	for i in 6:
		var x:=side*(.59+.048*(i%2))
		var v:=Vector3(x,2.67+i*1.801,.598)
		k.box(v,Vector3(.09,.27,.069),ZINC,F.INOX)
		k.box(v+Y*.84,Vector3(.071,1.644,.049),TAR,F.ENAMEL)
	k.layer=k.background
	k.pop()

# Crane supports sit over the water, not in a path. The offset trolley and
# suspended double-hook occupy the deep centre of the lock chamber.
func _gantry()->void:
	k.push(Vector3(-.4,.0,-24.284))
	k.layer=k.structure
	for s:float in [-1.,1.]:
		for side:float in [-1.,1.]:
			var foot:=Vector3(s*3.79,-1.012,side*3.146)
			var shoulder:=Vector3(s*3.526,7.552,side*1.074)
			k.box(foot+Y*.474,Vector3(.832,1.248,.981),STEEL,F.CAST,.046)
			k.beam(foot+Y*.981,shoulder,.435,.612,DEEP,F.ENAMEL)
			k.beam(foot+Vector3(-s*.21,.967,-side*.117),shoulder+Vector3(-s*.21,.0,-side*.117),.276,.526,OXIDE,F.ENAMEL)
			k.box(foot+Y*1.46,Vector3(.782,.694,.917),OXIDE,F.ENAMEL,.036)
			k.box(foot+Y*1.827,Vector3(.842,.145,.937),ZINC)
			k.box(shoulder-Y*.42,Vector3(.886,1.146,1.111),OXIDE,F.ENAMEL)
	for z_side:float in [-1.,1.]:
		# Overhang the quays without placing a foot in the run-in lanes.
		var at:=Vector3(.0,8.284,z_side*1.124)
		k.box(at,Vector3(28.878,1.331,.423),OXIDE,F.ENAMEL)
		k.box(at-Y*.652,Vector3(28.967,.185,.623),DEEP,F.ENAMEL)
		k.box(at+Y*.677,Vector3(28.979,.17,.583),DEEP)
		k.box(at+Y*.822,Vector3(28.789,.094,.176),ZINC,F.INOX)
		for j in 16:
			var a:=at+X*(j-7.5)*1.767
			k.box(a+Z*(z_side*.247),Vector3(.068,1.271,.119),DEEP)
		k.box(at+Z*(z_side*.253),Vector3(4.86,.98,.114),DEEP)
		k.push(at+Z*(z_side*.319),.0 if z_side>0. else PI)
		k.text("80 t",Vector3.ZERO,.78,BONE,3.371)
		k.pop()
	# Box cross-ties and an overhead footway.
	k.layer=k.structure
	for j in 11:
		k.box(Vector3((j-5)*2.736,7.915,.0),Vector3(.274,.486,2.205),DEEP)
	k.box(Vector3(.0,8.944,1.71),Vector3(28.79,.127,.881),TAR,F.GRILLE)
	k.layer=k.background
	_rail(Vector3(.0,9.023,2.079),28.68,1.161,BONE)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*13.891,7.338,.0),Vector3(1.003,.694,2.944),STEEL,F.ENAMEL)
		k.box(Vector3(s*13.896,6.675,.0),Vector3(.786,.638,2.584),TAR)
		k.box(Vector3(s*13.895,6.361,.0),Vector3(.792,.117,2.57),ZINC)
		k.box(Vector3(s*13.895,6.17,.0),Vector3(.464,.299,2.427),STEEL)
		# Extend the longitudinal runway to the support at the right pump bay.
		k.box(Vector3(s*14.198,6.08,.0),Vector3(.531,.324,20.61),DEEP,F.ENAMEL)
		k.box(Vector3(s*14.206,5.716,.0),Vector3(.687,.429,20.61),TAR)
		for j in 4:
			var p:=Vector3(s*14.189,5.424,-9.58+6.16*j)
			k.beam(p+X*(s*1.448)-Y*1.448,p,.225,.284,STEEL)
			if s<.0 and j==2:
				var pier:=p-X*1.448
				k.box(pier-Y*3.178,Vector3(.646,7.495,.64),PINE,F.RIB)
				k.box(pier-Y*5.364,Vector3(.891,2.81,.914),TAR,F.RUBBER)
				k.box(pier-Y*3.854,Vector3(.953,.261,.984),ZINC)
				k.box(pier+X*.867-Y*.047,Vector3(2.41,.346,.766),STEEL,F.ENAMEL)
		_strip(Vector3(s*9.741,7.473,1.304),2.494,PEARL,1.267)
		_strip(Vector3(s*9.741,7.473,-1.019),2.494,PEARL,1.267)
		k.cylinder(Vector3(13.506*s,9.28,1.129),.135,.491,TAR,8)
		k.cylinder(Vector3(13.506*s,9.565,1.129),.113,.179,FIRE,8,F.LIT)
	# A side-mounted control box facing the player and water.
	k.push(Vector3(7.33,8.14,1.995))
	k.box(Vector3(.0,-.409,.0),Vector3(3.093,.786,1.459),DEEP,F.ENAMEL,.024)
	k.box(Vector3(.0,.492,.0),Vector3(3.065,1.223,1.452),DARK_GLASS,F.GLASS)
	k.box(Vector3(.0,1.101,.0),Vector3(3.33,.192,1.646),OXIDE,F.ENAMEL)
	for s:float in [-1.,1.]:
		for dx in [.522,1.472]:
			k.box(Vector3(s*dx,.482,.735),Vector3(.081,1.196,.111),BONE,F.ENAMEL)
		k.box(Vector3(1.496*s,.486,-.688),Vector3(.064,1.217,.081),DEEP)
		k.face(Vector3(.923*s,-.42,.739),X*.748,Y*.158,PEARL,F.CAUTION)
	k.text("03",Vector3(.0,-.362,.738),.456,BONE,.787)
	k.pop()
	_festoon()
	k.push(Vector3(-.616,.0,.0))
	k.layer=k.structure
	k.box(Vector3(.0,9.31,.0),Vector3(2.934,.56,2.917),STEEL,F.ENAMEL)
	k.box(Vector3(.0,9.645,.0),Vector3(2.5,.176,2.844),TAR)
	k.box(Vector3(.0,7.496,.0),Vector3(2.123,.59,1.986),OXIDE,F.ENAMEL,.099)
	for s:float in [-1.,1.]:
		k.tube(Vector3(.972*s,9.143,-.782),Vector3(.972*s,9.143,.773),.316,DEEP,10)
		k.tube(Vector3(1.52*s,7.44,-1.133),Vector3(1.52*s,7.44,1.133),.398,STEEL,12,F.INOX)
		for n in 2:
			var z:float=.441 if n==0 else -.38
			k.beam(Vector3(1.417*s,7.373,z),Vector3(.618*s,4.286,z*.626),.045,.045,INK,F.RUBBER)
			k.beam(Vector3(1.583*s,7.366,z),Vector3(.806*s,4.286,z*.626),.044,.044,INK,F.RUBBER)
		k.box(Vector3(s*.668,4.263,.021),Vector3(.569,.981,.773),TAR,F.ENAMEL,.11)
		k.tube(Vector3(s*.671,4.346,.412),Vector3(s*.671,4.346,.522),.211,ZINC,10)
	k.box(Vector3(.0,3.888,.0),Vector3(2.065,.418,.734),OXIDE,F.ENAMEL)
	k.face(Vector3(.0,3.887,.373),X*1.975,Y*.246,PEARL,F.CAUTION)
	k.cylinder(Vector3(.0,3.491,.0),.207,.368,TAR,10)
	var tip:=Vector3(.0,3.331,.0)
	for i in 10:
		var a:float=PI*.199*i
		var p:=Vector3(-.329*sin(a),3.031+.3*cos(a),.0)
		if i>0 and i<8:k.tube(tip,p,.121,OXIDE,8,F.ENAMEL)
		tip=p
	k.pop()
	k.pop()
	k.layer=k.structure

# The wash along all three cuts is part of the sea shader, sharing the
# wave samples and the same clock as the open channel.
func _service()->void:
	# Drain lids and low inset guiding lights. These stay flush so they
	# can't catch the player, the shoulder camera or a dragged guard.
	for pos in [
		Vector2(1.54,2.12),Vector2(1.54,-3.943),Vector2(1.54,-8.26),
		Vector2(-6.978,-15.98),Vector2(-8.91,-22.048),Vector2(-9.44,-27.653),
		Vector2(-9.33,-32.18),Vector2(11.86,-16.72),Vector2(11.86,-21.205),
		Vector2(5.211,-20.919),Vector2(4.617,-27.84),Vector2(4.617,-32.981),
		Vector2(2.823,-37.23),Vector2(8.368,-37.23),
		Vector2(2.823,-41.713),Vector2(8.368,-41.713)]:
		k.push(Vector3(pos.x,.012,pos.y))
		k.layer=k.background
		k.face(Vector3.ZERO,X*.248,-Z*.568,STEEL,F.ENAMEL)
		k.face(Y*.002,X*.181,-Z*.428,TAR,F.RUBBER)
		k.face(Y*.004,X*.096,-Z*.33,PEARL if pos.y>= -14. else GREEN,F.LIT)
		k.layer=k.fine
		for s:float in [-1.,1.]:
			k.face(Y*.003+Z*.24*s,X*.053,-Z*.023,ZINC,F.INOX)
		k.pop()
	# The conduits climb the starboard pump house. On the west quay they
	# snake along the gallery, ending in an isolator near each work door.
	for i in 2:
		var x:=14.994 if i==0 else -14.994
		var s:float=signf(x)
		k.push(Vector3(x,.0,-23.5 if i==0 else -12.711),-s*PI*.5)
		k.layer=k.background
		for j in 2:
			var offset:=(j-.5)*.52
			var a:=Vector3(-4.163,4.413+offset,.503)
			var b:=Vector3(3.795,4.413+offset,.503)
			k.tube(a,b,.196,PINE if j==0 else DEEP,10,F.ENAMEL)
			for n in 6:
				var p:=a.lerp(b,(n+.5)/6.)
				k.box(p-Z*.32,Vector3(.167,.251,.513),STEEL)
				k.layer=k.fine
				k.tube(p-X*.067,p+X*.067,.229,ZINC,8,F.INOX)
				k.layer=k.background
			var end:=(a if i==0 else b)+X*(.379+.566*j)*(1. if i==0 else -1.)
			k.tube(end-Y*3.725,end,.172,PINE if j==0 else DEEP,10,F.ENAMEL)
			k.box(end,Vector3(.486,.452,.461),STEEL,F.ENAMEL)
			k.box(end-Y*3.687,Vector3(.783,.253,.729),TAR)
		k.layer=k.fine
		for j in 4:
			var a:=Vector3(-3.91+j*2.02,5.262,.273)
			_cable(a,a+X*2.02,.267,.043,TAR)
		k.pop()
	# Life rings beside the work doors have four reflective bands and an
	# independent rescue line. Nothing projects past the door jamb.
	for item in [[-14.994,-4.471],[-14.994,-36.43],[14.994,-17.634],[14.994,-30.193]]:
		k.push(Vector3(item[0],.0,item[1]),-signf(item[0])*.5*PI)
		k.layer=k.background
		k.box(Vector3(.0,1.388,.132),Vector3(1.12,1.589,.241),PINE,F.ENAMEL)
		k.box(Vector3(.0,1.634,.263),Vector3(.881,.876,.043),TAR)
		var c:=Vector3(.0,1.624,.377)
		k.ring(c,.259,.386,"bf472f",20,F.ENAMEL)
		k.ring(c+Z*.004,.327,.351,BONE,20,F.PAINT)
		k.face(Vector3(.0,.973,.261),X*.894,Y*.329,INK,F.GRILLE)
		k.layer=k.fine
		for j in 4:
			var outward:=X.rotated(Z,j*PI*.5+.787)
			var anchor:=c+outward*.32+Z*.006
			k.face(anchor,outward*.124,Z.cross(outward)*.141,BONE,F.ENAMEL)
			k.box(anchor-Z*.075,Vector3(.097,.095,.121),OXIDE)
		k.ring(c-Z*.024,.266,.405,DEEP,20)
		k.ring(c-Z*.026,.429,.451,"b6aa85",18)
		k.pop()
	# Communications lines between the two watch stations. Limited to the
	# outer berth so the crane and the route under the jib remain legible.
	k.layer=k.background
	for s:float in [-1.,1.]:
		var base:=Vector3(14.915*s,5.96,-13.109)
		k.box(base+Y*1.322,Vector3(.295,2.683,.279),TAR)
		k.box(base+Y*2.37,Vector3(.466,.166,1.892),STEEL)
		for i in 2:
			k.cylinder(base+Vector3(.0,2.567,.582*(2.*i-1.)),.098,.242,BONE,6)
	for s:float in [-1.,1.]:
		var a:=Vector3(-14.915,8.544,-13.109+s*.582)
		_cable(a,a+X*29.83,1.421+s*.192,.045,INK)
	# The suspended work lamp is braced from both messenger wires.
	var c:=Vector3(-4.23,7.245,-13.109)
	k.box(c-Y*.831,Vector3(1.792,.221,.216),STEEL)
	for s:float in [-1.,1.]:
		for side:float in [-1.,1.]:
			var at:=c+X*(side*.727)
			var sag:float=(1.421+s*.192)*(1.-pow(at.x/14.915,2.))
			k.beam(Vector3(at.x,8.563-sag,at.z+.582*s),at-Y*.842,.041,.041,INK)
	_strip(c-Y*1.,1.634,WHITE,.936)

# Outside the gates. The counterbalanced luffing cranes sit on separate
# caissons. Their booms break up the skyline when looking past the launch.
func _derrick(pivot:Vector3,yaw:float)->void:
	k.push(pivot,yaw)
	k.layer=k.background
	k.box(-Y*1.223,Vector3(5.283,3.087,6.11),STEEL,F.CAST)
	k.box(Y*.324,Vector3(5.671,.42,6.57),CONCRETE,F.CAST)
	for s:float in [-1.,1.]:
		for side:float in [-1.,1.]:
			k.beam(Vector3(2.052*s,.454,2.285*side),Vector3(.922*s,6.37,.82*side),.662,.623,STEEL)
		k.beam(Vector3(2.*s,1.,2.18),Vector3(s*1.21,5.541,-1.124),.214,.182,TAR)
	k.box(Y*6.284,Vector3(3.07,.684,3.23),DEEP)
	k.cylinder(Y*7.02,1.36,1.047,TAR,8)
	k.box(Vector3(1.311,7.989,.0),Vector3(6.322,1.342,3.57),OXIDE,F.ENAMEL)
	k.box(Vector3(3.838,9.614,.0),Vector3(2.956,2.219,3.422),STEEL,F.RIB)
	k.box(Vector3(-.949,8.999,1.531),Vector3(1.871,1.483,1.386),DARK_GLASS,F.GLASS)
	k.box(Vector3(-.949,9.874,1.531),Vector3(2.103,.277,1.537),SALT)
	var toe:=Vector3(-1.432,8.456,.0)
	var head:=Vector3(-14.811,18.363,.0)
	var tower:=Vector3(2.943,15.886,.0)
	var up:=Z.cross(toe.direction_to(head))*-1.306
	for s:float in [-1.,1.]:
		k.beam(Vector3(.41,8.416,s*1.046),tower+Z*.34*s,.273,.221,DEEP)
		k.beam(Vector3(4.292,8.416,s*1.046),tower+Z*.34*s,.265,.146,OXIDE)
		k.beam(tower+Z*.34*s,head+Z*.241*s+up,.062,.079,TAR)
		k.beam(toe+Z*1.096*s,head+Z*.464*s,.254,.243,OXIDE)
		k.beam(toe+Z*1.096*s+up,head+Z*.464*s+up,.224,.194,DEEP)
		k.beam(head+X*.25*s,head-Y*14.779+X*.12*s,.052,.067,TAR,F.RUBBER)
	k.box(head-Y*14.845,Vector3(.691,.68,.656),OXIDE)
	k.box(head+up,Vector3(.836,.602,1.333),DEEP)
	k.box(head+up+Y*.451,Vector3(.265,.332,.241),FIRE,F.LIT)
	k.layer=k.fine
	for j in 14:
		var a:=j/14.
		var b:=(j+1)/14.
		for s:float in [-1.,1.]:
			var left:=toe.lerp(head,a)+Z*s*lerpf(1.096,.464,a)
			var right:=toe.lerp(head,b)+Z*s*lerpf(1.096,.464,b)
			k.beam(left+up*(j%2),right+up*((j+1)%2),.111,.101,OXIDE)
		if j%3==0:k.beam(toe.lerp(head,a)-Z*(1.-.43*a),toe.lerp(head,a)+Z*(1.-.43*a),.146,.137,TAR)
	for i in 5:
		k.box(Vector3(-1.81+.427*i,9.028,2.237),Vector3(.049,1.44,.077),SALT)
	k.pop()

func _horizon()->void:
	_stacks()
	_pipe_span()
	for s:float in [-1.,1.]:
		# The supply channel continues behind the stop gates. Islands of
		# concrete break the reflected line of the opposite sea wall.
		k.push(Vector3(46.231*s,.0,-14.103),-.5*PI*s)
		k.box(Vector3(.0,-1.,-5.886),Vector3(112.6,4.371,11.794),STEEL,F.CAST)
		k.box(Vector3(.0,1.147,.416),Vector3(112.49,.423,1.325),CONCRETE)
		_tank_line()
		for j in 8:
			var p:=X*(j-3.6)*12.618
			k.box(p+Z*.354,Vector3(.985,3.641,1.19),TAR)
			k.box(p+Z*.418+Y*1.819,Vector3(.634,.271,.647),SALT)
			if j%3==0:
				k.box(p+Vector3(.0,5.829,-5.311),Vector3(8.31,9.076,8.957),PINE,F.RIB)
				k.box(p+Vector3(.0,10.441,-5.311),Vector3(8.57,.366,9.371),TAR)
				_pane(p+Vector3(.0,8.17,-.787),6.981,1.293,6,4)
			else:
				var h:=4.38+3.746*(j%3)
				k.tube(p+Vector3(.0,1.06,-4.85),p+Vector3(.0,h+1.07,-4.85),3.623,SALT,10,F.ENAMEL,false)
				k.tube(p+Vector3(.0,h+.658,-4.85),p+Vector3(.0,h+1.114,-4.85),3.776,DEEP,10,F.STEEL,false)
				k.box(p+Vector3(.0,h+1.342,-4.85),Vector3(1.6,.615,1.52),STEEL)
		k.pop()
		# Lighted channel marks float between the channel and the moorings.
		for i in 3:
			k.push(Vector3(s*(21.622+i*3.457),SEA,(1.-i)*16.731-6.62))
			k.cylinder(Y*.076,.684,.491,OXIDE,8,F.ENAMEL)
			k.tube(Y*.231,Y*1.36,.226,SALT,8,F.STEEL,false)
			k.cylinder(Y*1.454,.328,.272,TAR,8)
			k.tube(Y*1.576,Y*1.904,.185,GREEN if s>0. else FIRE,8,F.LIT,false)
			k.layer=k.fine
			k.tube(Y*.786,Y*1.154,.264,OXIDE,8,F.ENAMEL,false)
			for j in 3:
				var rim:=X.rotated(Y,TAU*j/3.)*.546
				k.beam(rim+Y*.309,rim*.387+Y*1.554,.064,.051,TAR)
			k.layer=k.background
			k.pop()
	k.box(Vector3(.0,-1.,48.996),Vector3(93.343,3.81,6.824),STEEL,F.CAST)
	for i in 4:
		var at:=Vector3((i-1.5)*17.163,2.107,47.887)
		k.box(at,Vector3(8.756,2.493,3.031),PINE if i%2==0 else DEEP,F.RIB)
		if i in [0,3]:k.box(at+Y*2.435,Vector3(8.756,2.392,3.016),ZINC,F.RIB)
	_derrick(Vector3(31.423,.0,4.064),-.853)
	_derrick(Vector3(-33.639,.0,-26.713),PI-.687)
	k.layer=k.background

# The west and east side doors serve the security teams. This south gate
# faces the retractable passenger bridge. Keep the shot through the rail
# at Z 9.46 open to water on this side of the raised apron.
func _intake()->void:
	k.layer=k.background
	k.box(Vector3(.0,8.083,.552),Vector3(13.781,1.434,.242),MARINE,F.RIB)
	k.face(Vector3(.0,7.624,.679),X*11.975,Y*.357,BRASS,F.CAUTION)
	k.box(Vector3(.0,7.292,.02),Vector3(12.208,.214,1.251),TAR,F.ROLLER)
	for s:float in [-1.,1.]:
		k.box(Vector3(s*6.184,3.477,.163),Vector3(.214,6.954,.179),STEEL)
		k.face(Vector3(s*6.184,3.657,.256),X*.111,Y*5.475,PEARL,F.LIT)
		# The sliding rail latches onto the two original steel posts.
		k.box(Vector3(s*1.936,.746,.207),Vector3(.156,.747,.094),STEEL)
		k.face(Vector3(s*1.936,.893,.259),X*.137,Y*.355,BRASS,F.CAUTION)
		if k.arrival!=12:k.face(Vector3(s*1.034,1.132,.238),X*1.646,Y*.055,BRASS)
		k.box(Vector3(s*1.972,.543,.244),Vector3(.287,.203,.095),TAR)
		k.layer=k.fine
		for i in 4:
			var p:=Vector3(s*6.472,.762+1.873*i,.237)
			k.box(p,Vector3(.412,.121,.12),TAR)
			k.face(p+Z*.065,X*.192,Y*.068,ZINC)
		k.layer=k.background
	_bridge_tracks()
	if k.arrival==12:return
	k.push(Vector3(.0,.0,-11.403))
	_boarding_bridge()
	_sluice_hall()
	k.pop()

# The last 3.4 m section of the floating walk. Its nested steel channels
# terminate at the bridge sockets. This end stays clear of the waterway.
func _boarding_bridge()->void:
	k.layer=k.background
	k.box(Vector3(.0,-.127,1.68),Vector3(3.44,.264,3.444),STEEL,F.GRILLE)
	k.face(Vector3(.0,-.102,3.411),X*3.397,Y*.181,BRASS,F.CAUTION)
	for s:float in [-1.,1.]:
		var x:=s*1.684
		k.box(Vector3(x,-.181,1.729),Vector3(.263,.386,3.567),MARINE)
		k.box(Vector3(x,1.104,1.614),Vector3(.086,.088,3.584),BRASS)
		k.box(Vector3(x,.539,1.612),Vector3(.061,.057,3.587),ZINC)
		for j in 3:
			var p:=Vector3(x,.542,j*1.676)
			k.box(p,Vector3(.089,1.13,.086),TAR)
			k.face(p+Y*.326+Z*.048,X*.081,Y*.32,BRASS)
		k.layer=k.fine
		k.box(Vector3(x*.767,-.238,1.513),Vector3(.36,.257,3.213),TAR)
		k.box(Vector3(x*.767,-.204,1.891),Vector3(.239,.176,3.283),ZINC)
		k.face(Vector3(x*.801,.009,1.658),X*.096,-Z*3.326,BONE,F.PAINT)
		k.box(Vector3(x,-.14,3.572),Vector3(.228,.294,.186),INK,F.RUBBER)
		k.layer=k.background

# Reversed view of the pump chamber from the firing apron. The small
# blue portal at the far end opens back onto the landing in sector 04.
func _sluice_hall()->void:
	k.layer=k.background
	k.box(Vector3(.0,-.847,-7.),Vector3(13.48,1.67,14.218),STEEL,F.CAST)
	k.box(Vector3(.0,5.34,-7.),Vector3(13.931,1.637,14.64),STEEL,F.CAST)
	k.box(Vector3(.0,6.147,-7.),Vector3(14.116,.245,14.855),TAR)
	k.box(Vector3(.0,5.306,.347),Vector3(13.886,1.311,.246),MARINE,F.RIB)
	k.box(Vector3(.0,5.322,.488),Vector3(3.077,1.163,.091),INK)
	k.text("管廊",Vector3(.0,5.318,.541),.782,BONE,2.453)
	k.face(Vector3(.0,.006,-7.),X*3.448,-Z*13.981,TAR,F.GRILLE)
	for s:float in [-1.,1.]:
		k.box(Vector3(6.342*s,2.132,-7.),Vector3(.668,4.969,14.37),CONCRETE,F.CAST)
		k.box(Vector3(5.301*s,2.189,.116),Vector3(2.118,4.681,.833),STEEL,F.CAST)
		k.box(Vector3(3.977*s,2.209,-14.),Vector3(4.436,4.612,.244),TAR,F.RIB)
		k.box(Vector3(1.856*s,1.958,-13.826),Vector3(.242,3.951,.177),MARINE,F.ENAMEL)
		k.face(Vector3(1.853*s,1.837,-13.728),X*.109,Y*3.337,PEARL,F.LIT)
		k.face(Vector3(4.237*s,.876,-13.868),X*4.212,Y*.107,BRASS,F.PAINT)
		k.beam(Vector3(4.16*s,3.091,.12),Vector3(2.541*s,4.501,.12),.567,.816,STEEL)
		k.box(Vector3(4.253*s,1.549,.122),Vector3(.321,3.503,.894),MARINE)
		k.box(Vector3(5.186*s,.326,.571),Vector3(.88,3.224,.487),TAR,F.RUBBER)
		k.face(Vector3(5.185*s,1.596,.821),X*.79,Y*.411,BRASS,F.CAUTION)
		k.face(Vector3(5.25*s,3.209,.541),X*1.61,Y*1.585,INK,F.GRILLE)
		_extractor(Vector3(5.25*s,3.209,.549),.731)
		k.face(Vector3(1.461*s,.011,-7.),X*.081,-Z*13.987,BRASS,F.PAINT)
		k.tube(Vector3(s*3.431,3.526,-13.907),Vector3(s*3.431,3.526,-.293),.209,DEEP,8,F.ENAMEL,false)
		k.layer=k.fine
		for j in 4:
			var at:=Vector3(s*3.431,3.526,-1.104-j*3.489)
			k.box(at+Y*.492,Vector3(.133,1.04,.114),TAR)
			k.tube(at-Z*.087,at+Z*.087,.271,ZINC,8,F.INOX,false)
		k.layer=k.background
	k.box(Vector3(.0,3.876,-13.798),Vector3(4.101,1.154,.281),MARINE,F.RIB)
	k.face(Vector3(.0,3.884,-13.649),X*3.749,Y*.869,INK)
	k.text("04",Vector3(-.604,3.889,-13.637),.66,BONE,1.122)
	k.tri(Vector3(.192,3.663,-13.624),Vector3(.715,3.663,-13.624),Vector3(.844,4.142,-13.624),BONE)
	k.tri(Vector3(.821,3.662,-13.624),Vector3(1.317,3.662,-13.624),Vector3(.913,4.092,-13.624),BONE)
	for i in 3:
		var z:=-.821-4.736*i
		k.box(Vector3(.0,4.281,z),Vector3(8.321,.483,.289),MARINE)
		k.box(Vector3(.0,4.047,z),Vector3(1.867,.237,.473),TAR)
		k.face(Vector3(.0,4.019,z+.242),X*1.671,Y*.137,WHITE,F.LIT)
	# Cylindrical surge tank on the approach's left and the brake drum
	# opposite it. The door frame screens their hidden ends.
	k.cylinder(Vector3(3.19,1.612,-2.144),.916,3.237,MARINE,10,F.ENAMEL)
	k.box(Vector3(-3.033,.37,-1.739),Vector3(2.207,.768,1.841),TAR)
	k.tube(Vector3(-4.034,1.274,-1.739),Vector3(-2.132,1.274,-1.739),.698,DEEP,10,F.ROLLER)
	k.layer=k.fine
	for i in 2:
		var q:=Vector3(3.19,.479+i*2.426,-2.144)
		k.tube(q-Y*.063,q+Y*.063,.945,ZINC,10,F.STEEL,false)
		var p:=Vector3(-3.957+i*1.731,1.274,-1.739)
		k.tube(p-X*.085,p+X*.085,.864,OXIDE,10)
		k.box(p-Y*.407,Vector3(.121,1.323,.271),STEEL)
	k.layer=k.background

# Two tapered flues between the tank farm and the water, visible through
# the eastern berth. Narrow catwalks break the broad warning bands.
func _stacks()->void:
	k.layer=k.background
	for n in 2:
		k.push(Vector3(49.46,.0,-28.06+n*12.65),-PI*.5)
		var r:=1.974
		var h:=23.48+n*1.07
		var foot:=Y*1.32
		var levels:=[h-15.76,h-11.746,h-7.94,h-4.14,h]
		for i in levels.size():
			var tip:Vector3=Y*levels[i]
			var end:=1.997-.028*tip.y
			k.tube(foot,tip,r,OXIDE if i%2==0 else BONE,10,F.CAST,false,end)
			foot=tip
			r=end
		k.tube(Y*(h-.18),Y*(h+.36),r+.083,TAR,10,F.STEEL,false)
		k.box(Y*(h+.514)+Z*r,Vector3(.304,.385,.31),FIRE,F.LIT)
		k.box(Y*4.,Vector3(5.483,6.33,5.372),STEEL,F.RIB)
		k.face(Vector3(0.,4.674,2.694),X*4.837,Y*2.769,TAR,F.GRILLE)
		k.layer=k.fine
		for y:float in [h-15.76,h-1.37]:
			var radius:=2.62-.028*y
			k.tube(Y*(y-.177),Y*(y+.052),radius,STEEL,10)
			k.tube(Y*(y+.963),Y*(y+1.063),radius,TAR,10,F.STEEL,false)
			for j in 5:
				var stanchion:Vector3=Y*y+Z.rotated(Y,(j-2)*.6283)*radius
				k.box(stanchion+Y*.516,Vector3(.101,1.03,.105),TAR)
		k.beam(Vector3(.847,6.154,1.738),Vector3(.556,h-.256,1.076),.218,.118,STEEL)
		k.pop()
		k.layer=k.background

# A trussed pipe bridge over the mouth of the western spillway. The
# tie-in ends at the inshore gallery and the west-bank valve house.
func _pipe_span()->void:
	k.push(Vector3(-32.66,8.755,-15.37))
	k.layer=k.background
	k.box(Vector3(.0,-.992,.0),Vector3(29.824,.251,2.276),STEEL)
	k.tube(X*-14.89,X*14.899,.515,PINE,8,F.ENAMEL,false)
	for side:float in [-1.,1.]:
		for y:float in [-.866,1.141]:
			k.box(Vector3(.0,y,side*1.057),Vector3(29.917,.225,.247),TAR)
		for j in 12:
			var a:=Vector3(-14.892+2.482*j,-.854,1.057*side)
			var b:=a+X*2.482
			k.beam(a+Y*(1.99*(j%2)),b+Y*(1.99*((j+1)%2)),.161,.173,STEEL)
		k.layer=k.fine
		for j in 6:
			var x:=j*4.964-12.41
			k.box(Vector3(x,.121,side*1.072),Vector3(.108,2.133,.118),ZINC)
		k.layer=k.background
	k.pop()
	k.push(Vector3(-47.435,.0,-15.37),PI*.5)
	k.box(Y*5.666,Vector3(5.975,8.946,4.162),STEEL,F.RIB)
	k.box(Y*10.144,Vector3(6.617,.332,4.961),TAR)
	k.face(Vector3(.0,4.182,2.091),X*5.383,Y*3.89,TAR,F.ROLLER)
	k.face(Vector3(.0,6.156,2.097),X*5.381,Y*.429,BRASS,F.CAUTION)
	k.pop()

func _tank_line()->void:
	# Thin loading gallery below the tanks on the opposite bank.
	k.layer=k.background
	k.box(Vector3(-1.73,3.693,2.134),Vector3(94.783,.279,1.526),STEEL)
	k.box(Vector3(-1.73,4.826,2.747),Vector3(94.783,.109,.123),ZINC)
	for j in 8:
		var x:=12.618*(j-3.6)
		k.box(Vector3(x,1.523,2.171),Vector3(.569,4.183,.685),TAR)
		k.face(Vector3(x,2.356,2.523),X*.492,Y*1.409,BRASS,F.CAUTION)
		k.layer=k.fine
		for i in 3:
			if j==7 and i>0:break
			k.face(Vector3(x+4.206*i,4.285,2.748),X*.094,Y*1.093,ZINC)
		k.beam(Vector3(x,1.828,2.179),Vector3(x+1.979,3.62,2.179),.243,.269,STEEL)
		k.layer=k.background

# Twin travellers pull up the bridge nose. The top rails span an open
# stretch of water and align with the telescoping channels below them.
func _bridge_tracks()->void:
	k.layer=k.background
	for s:float in [-1.,1.]:
		var x:=1.681*s
		k.box(Vector3(x,6.91,-6.031),Vector3(.259,.468,11.786),MARINE)
		k.box(Vector3(x,7.117,-.273),Vector3(.518,.401,.521),STEEL)
		k.box(Vector3(x,6.653,-6.031),Vector3(.364,.123,11.749),TAR)
		k.box(Vector3(x,6.581,-7.996),Vector3(.612,.483,.987),OXIDE)
		k.box(Vector3(x,6.293,-7.996),Vector3(.421,.18,.624),TAR)
		k.face(Vector3(x,6.551,-7.493),X*.475,Y*.222,BRASS,F.CAUTION)
		k.beam(Vector3(x,6.24,-7.951),Vector3(x,.054,-7.951),.061,.059,INK)
		k.box(Vector3(x,.12,-7.978),Vector3(.202,.272,.236),ZINC)
		k.box(Vector3(x,6.406,-11.427),Vector3(.574,.717,.779),STEEL)
		# Feed from the tank house behind the landing. The pipe pair
		# continues outside the opening and visually anchors the pump bay.
		k.box(Vector3(s*9.162,1.31,-16.382),Vector3(5.391,5.217,8.771),STEEL,F.CAST)
		k.box(Vector3(s*9.162,4.071,-16.382),Vector3(5.681,.411,9.18),TAR)
		k.face(Vector3(s*9.242,2.387,-11.982),X*4.483,Y*1.606,INK,F.ROLLER)
		k.box(Vector3(s*8.726,4.572,-13.198),Vector3(3.793,.755,1.172),PINE,F.GRILLE)
		k.tube(Vector3(s*8.726,4.935,-13.185),Vector3(s*8.726,6.131,-13.185),.359,DEEP,8,F.ENAMEL,false)
		k.tube(Vector3(s*2.475,6.09,-13.185),Vector3(s*9.059,6.09,-13.185),.361,DEEP,8,F.ENAMEL,false)
		k.layer=k.fine
		for j in 3:
			var a:=Vector3(s*(3.582+1.983*j),6.09,-13.185)
			k.tube(a-X*.109,a+X*.109,.437,ZINC,8,F.INOX,false)
		k.beam(Vector3(x,6.231,-8.053),Vector3(x,.083,-8.069),.039,.041,TAR)
		k.box(Vector3(5.846*s,6.497,-1.064),Vector3(.481,.256,.276),STEEL)
		k.box(Vector3(5.697*s,5.921,-10.966),Vector3(.307,.314,.528),TAR)
		_cable(Vector3(5.657*s,6.489,-1.064),Vector3(s*5.657,5.945,-10.832),1.179,.061,TAR)
		k.layer=k.background
	k.box(Vector3(.0,6.712,-11.373),Vector3(5.923,.405,.52),STEEL)
	k.box(Vector3(.0,6.552,-3.317),Vector3(3.738,.181,.23),TAR)

# Local XY plane. Fabric's fan finish uses the location clock for these
# blades, keeping cuts deterministic and respecting reduced motion.
func _extractor(at:Vector3,r:float)->void:
	k.layer=k.background
	k.push(at)
	k.ring(Z*.016,r*.878,r,STEEL,20,F.ENAMEL)
	k.tube(Z*.004,Z*.075,r*.213,TAR,8,F.ENAMEL)
	for i in 6:
		var ray:=X.rotated(Z,i*TAU/6.+at.x*.143)
		var tangent:=Z.cross(ray)
		k.vane(Vector3.ZERO,ray*(r*.511)+Z*.029,(ray*.674+tangent*.194)*r,tangent*(r*.237),"596359")
	k.layer=k.fine
	k.ring(Z*.053,r*.839,r*.902,ZINC,20,F.INOX)
	k.ring(Z*.081,r*.104,r*.157,ZINC,12,F.INOX)
	k.ring(Z*.059,r*.599,r*.621,STEEL,20)
	k.ring(Z*.061,r*.384,r*.407,STEEL,20)
	for i in 3:
		var ray:=X.rotated(Z,i*PI/3.)
		k.face(Z*.063,ray*(r*1.874),Z.cross(ray)*.032,TAR)
	k.pop()
	k.layer=k.background

# The festoon feed hangs behind the cross beam, clear of the crane cab
# on the front footway. Short loops pick up the width of the retracted run.
func _festoon()->void:
	k.layer=k.background
	k.box(Vector3(-7.236,9.159,-1.662),Vector3(13.632,.148,.147),STEEL)
	k.box(Vector3(-12.716,8.466,-1.669),Vector3(1.532,1.465,.751),DEEP)
	k.face(Vector3(-12.712,8.481,-2.054),-X*1.217,Y*1.022,INK,F.GRILLE)
	for i in 6:
		var p:=Vector3(-11.54+i*2.141,9.114,-1.664)
		k.box(p,Vector3(.331,.306,.298),TAR)
		if i==5:break
		k.layer=k.fine
		_cable(p,p+X*2.141,1.19+.267*i,.072,INK)
		k.layer=k.background
	for s:float in [-1.,1.]:
		k.box(Vector3(s*11.841,9.023,-.23),Vector3(.146,.148,2.943),STEEL)
		# V-shaped compression struts under the overhang.
		k.beam(Vector3(s*3.56,6.071,1.439),Vector3(s*6.097,7.641,1.126),.239,.243,DEEP)
		k.box(Vector3(s*3.56,6.038,1.482),Vector3(.671,.243,.811),OXIDE)
		k.layer=k.fine
		for j in 5:
			var x:float=s*(2.79+2.542*j)
			k.beam(Vector3(x,8.866,2.024),Vector3(x,8.158,1.255),.078,.089,STEEL)
		k.layer=k.background
