## Two full-height bays outside the weighbridge. The upper balcony and
## lower inspection lights look into the same space from different levels.
extends "res://world/shaft_atrium_landing.gd"

const WEST:=[Vector2(-19.8,5.71),Vector2(-2.66,3.52),Vector2(4.,5.81),Vector2(20.,5.78)]
const EAST:=[Vector2(-20.,5.81),Vector2(-4.,5.8),Vector2(12.,5.81),Vector2(20.,5.76)]
const SILL:=1.104
const HEAD:=3.697
const BAY_WIDTH:=54.78
const BAY_TOP:=11.571
const WINTER:="9bc8c8"
const STRAW:="f5cb92"
const CONTROL:=Vector3(-5.92,7.526,-44.32)
const CONTROL_SPAN:=12.64
const CONTROL_H:=2.606
const SIDE_X:=15.91
const SIDE_Z:=-17.
const WALL_FACE:=.11

static func _shutter(west:bool,bay:int)->bool:
	return bay==4 or bay==(1 if west else 0)

# Transparent panes are batched independently of the opaque reveal. All
# are fixed to the surveyed wall planes. No screen copy or extra lights.
static func _glazing(scene:Node3D)->void:
	var sheet:=K.new()
	sheet.push(Z*LOCK_Z,PI)
	for s:float in [-1.,1.]:
		sheet.face(Vector3(PANE_X*s,PANE_Y,.0),X*PANE_W,Y*PANE_H,"68847b")
	sheet.pop()
	for s:float in [-1.,1.]:
		sheet.push(Vector3(s*SIDE_X,.0,SIDE_Z),-s*PI*.5)
		for at:Vector2 in WEST if s<.0 else EAST:
			sheet.face(Vector3(at.x,(SILL+HEAD)*.5,WALL_FACE),X*at.y,Y*(HEAD-SILL),"ae8051" if s<.0 else "5b9398")
		for j in 6:
			if _shutter(s<.0,j):continue
			sheet.face(Vector3((j-2.5)*8.,7.421,WALL_FACE),X*7.902,Y*3.165,"866749" if s<.0 else "4d7977")
		sheet.pop()
	sheet.face(CONTROL+Z*.36,X*CONTROL_SPAN,Y*CONTROL_H,"789791")
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://world/shaft_atrium_glass.gdshader")
	mat.set_shader_parameter("weave",load("res://world/weave.png"))
	var glass:=MeshInstance3D.new()
	glass.name="LaminatedGlass"
	glass.mesh=sheet.structure.mesh()
	glass.material_override=mat
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(glass)

func _pier(lo:float,hi:float,side:float)->void:
	var p:=X*((lo+hi)*.5)
	var span:=X*(hi-lo)
	k.face(p+Y*((HEAD+SILL)*.5)-Z*.091,span,Y*(HEAD-SILL),CONCRETE,F.CAST)
	k.face(p+Y*1.554-Z*.052,span,Y*.963,"545c51",F.PAINT)
	k.face(p+Y*2.053,span,Y*.205,RUST if side<0. else SAGE,F.PAINT)
	k.face(p+Y*2.271,span,Y*.086,ECRU,F.PAINT)

func _sash(at:Vector2,side:float)->void:
	k.push(X*at.x+Z*(WALL_FACE+.009))
	var w:=at.y
	var h:=HEAD-SILL
	_ledge(Vector3(.0,SILL,-.08),Vector3(w+.27,.189,.546),STEEL)
	_ledge(Vector3(.0,HEAD,-.08),Vector3(w+.27,.237,.546),INK,-1.)
	k.face(Vector3(.0,HEAD-.061,.196),X*(w-.054),Y*.043,SLATE,F.INOX)
	k.face(Vector3(.0,SILL+.033,.196),X*(w-.054),Y*.031,CHROME,F.INOX)
	for sx:float in [-1.,1.]:
		_channel(Vector3(sx*w*.5,SILL+h*.5,-.079),Vector3(.257,h+.174,.536),STEEL,F.ENAMEL)
		_channel(Vector3(sx*(w*.5-.153),SILL+h*.5,-.05),Vector3(.067,h,.218),INK)
	k.face(Y*(SILL+.248),X*w,Y*.203,SLATE,F.GLASS)
	k.face(Y*(SILL+.408),X*w,Y*.044,ECRU,F.PAINT)
	k.face(Y*(HEAD-.38),X*w,Y*.077,INK)
	var count:=3 if w>5. else 2
	for i in range(1,count):
		var x:=w*(float(i)/count-.5)
		_channel(Vector3(x,SILL+h*.5,.015),Vector3(.106,h,.185),INK)
		k.face(Vector3(x,SILL+h*.5,.109),X*.069,Y*h,SLATE,F.INOX)
	_fine()
	for sx:float in [-1.,1.]:
		var x:=sx*w*.5
		for j in 5:
			var a:=Vector3(x,SILL+.213+j*.531,.191)
			k.face(a,X*.073,Y*.073,INK)
			k.face(a+Z*.006,X*.044,Y*.044,CHROME)
		var p:=Vector3(x,.781,-.162)
		k.face(p,X*.314,Y*.116,RUST if side<0. else SAGE,F.PAINT)
		k.face(p+Z*.009,X*.217,Y*.059,ECRU,F.CAUTION)
	_far()
	k.pop()

func _gallery(side:float)->void:
	_far()
	var west:=side<.0
	var depth:=15.4 if west else 18.5
	# Actual openings between the existing posts. Never cut into a
	# reinforcement shutter. Their roller guides have their own geometry.
	var lo:=-BAY_WIDTH*.5
	for at:Vector2 in WEST if west else EAST:
		_pier(lo,at.x-at.y*.5,side)
		_sash(at,side)
		lo=at.x+at.y*.5
	_pier(lo,BAY_WIDTH*.5,side)
	k.face(Vector3(.0,SILL*.5,-.052),X*BAY_WIDTH,Y*SILL,"545c51",F.PAINT)
	k.face(Vector3(.0,4.519,-.091),X*BAY_WIDTH,Y*1.644,CONCRETE,F.CAST)
	k.face(Vector3(.0,15.773,-.091),X*BAY_WIDTH,Y*13.604,"6f746a",F.CAST)
	k.box(Vector3(.0,.14,.018),Vector3(53.4,.286,.151),IRON,F.RUBBER)
	# Return the liner into the hall, behind each corner girder.
	for sx:float in [-1.,1.]:
		k.face(Vector3(sx*25.83,7.117,-.091),X*3.12,Y*3.987,STEEL,F.RIB)
		k.face(Vector3(sx*BAY_WIDTH*.5,BAY_TOP*.5,-depth*.5),Z*(sx*depth),Y*BAY_TOP,IRON,F.CAST)
	k.face(-Z*(depth*.5),X*BAY_WIDTH,-Z*(depth+.34),"546161" if west else "465955",F.TILE)
	k.face(Y*BAY_TOP-Z*(depth*.5),X*BAY_WIDTH,Z*(depth+.34),INK,F.RIB)
	k.face(Y*(BAY_TOP*.5)-Z*depth,X*BAY_WIDTH,Y*BAY_TOP,"594d40" if west else "354641",F.CAST)
	var lamp:=STRAW if west else WINTER
	for j in 6:
		var x:=(j-2.5)*8.
		var point:=Vector3(x,7.,.0)
		# Service lights are tucked into the far side, behind the upper rail.
		var q:=point+Vector3(.0,1.375,-depth+.061)
		k.face(q,X*7.62,Y*4.29,"d2ac79" if west else "80b9c5",F.LIT)
		k.face(q-Y*5.68,X*7.54,Y*4.471,"bb8549" if west else "65acbf",F.LIT)
		for y in [-7.2,-5.57,-4.263]:k.face(q+Y*y+Z*.009,X*7.74,Y*.127,INK)
		for u in [-2.,.0,2.]:k.face(q+X*u-Y*5.68+Z*.014,X*.119,Y*4.63,INK)
		# The inspection bay has a high luminous monitor. It is seen
		# behind the steel braces, above the direct sight line to guards.
		var roof:=Vector3(x,BAY_TOP-.061,-6.158)
		k.face(roof,X*6.842,Z*6.793,"b58352" if west else "648e92",F.LIT)
		k.face(roof-Y*.066,X*.154,Z*6.937,INK)
		for n in 5:
			k.face(roof+Vector3(.0,-.076,(n-2)*1.26),X*6.94,Z*.149,INK)
		for y in [-1.47,.0,1.47]:k.face(q+Y*y+Z*.009,X*7.74,Y*.131,INK)
		for u in [-2.,.0,2.]:k.face(q+X*u+Z*.014,X*.124,Y*4.36,INK)
		_channel(Vector3(x+4.,5.7,-depth+.332),Vector3(.64,11.399,.68),IRON)
		var light:=point+Vector3(.0,1.209,-3.514)
		k.box(light,Vector3(4.723,.229,.527),IRON)
		k.face(light-Y*.117,X*4.32,Z*.393,lamp,F.LIT)
		k.face(light+Z*.266-Y*.056,X*4.32,Y*.081,lamp,F.LIT)
		for s:float in [-1.,1.]:
			k.face(light+Vector3(s*1.817,1.728,.0),X*.078,Y*3.481,IRON)
		k.halo(light-Y*.191,lamp,1.221)
		if _shutter(west,j):
			# Two solid interlocks in each gallery. The remainder is an
			# open passage through to the machinery on the same level.
			var post:=point-Z*.117
			k.face(post,X*7.981,Y*4.214,STEEL,F.RIB)
			k.face(post+Z*.015,X*6.862,Y*2.961,INK,F.ROLLER)
			k.face(post+Z*.022-Y*.461,X*6.878,Y*.177,RUST if west else TEAL,F.ENAMEL)
			k.face(post+Z*.028+Y*1.724,X*2.676,Y*.117,lamp,F.LIT)
			k.face(post+Z*.028+Y*.614,X*1.912,Y*.35,IRON,F.GRILLE)
		else:
			var knee:=point-Y*1.496
			k.face(knee-Z*.028,X*8.02,Y*.667,STEEL,F.ENAMEL)
			k.face(knee+Y*.21,X*7.98,Y*.126,OCHRE if west else CHROME,F.PAINT)
			k.face(point+Y*1.563+Z*.149,X*7.878,Y*.064,STEEL)
			_channel(point+Y*.397+Z*.093,Vector3(.107,3.224,.237),IRON)
			_fine()
			for n:float in [-1.,1.]:
				var b:=point+X*(n*3.873)
				k.beam(b+Y*1.984-X*n*1.959,b+Y*.377,.261,.164,IRON)
			_far()
	# Crosswise bracing and service run, visible through both lower and
	# upper windows. The deck front and its underside are seen from below.
	_ledge(Vector3(.0,5.079,-1.31),Vector3(54.46,.378,2.932),IRON,-1.)
	_ledge(Vector3(.0,4.572,-2.621),Vector3(54.46,.611,.355),STEEL,-1.)
	k.face(Vector3(.0,4.632,-2.437),X*54.39,Y*.113,RUST if west else TEAL,F.ENAMEL)
	for j in 7:
		var p:=Vector3((j-3)*8.,5.55,-2.804)
		_channel(Vector3(p.x,7.152,.016),Vector3(.344,3.858,.437),STEEL)
		k.box(p,Vector3(.424,11.116,.457),IRON)
		k.beam(p-Y*2.041,p-Y*.661+Z*2.55,.284,.338,SLATE)
	for at:Vector2 in WEST if west else EAST:
		var p:=Vector3(at.x,3.773,-2.744)
		_ledge(p,Vector3(at.y*.67,.211,.471),INK,-1.)
		k.face(p+Z*.239-Y*.039,X*(at.y*.584),Y*.079,lamp,F.LIT)
		k.face(p-Y*.108,X*(at.y*.584),Z*.388,lamp,F.LIT)
	if west:_warehouse()
	else:_accumulators()
	_far()

func _warehouse()->void:
	# Alternate the stowage depth so a long look through a side light
	# picks up a second row of container ends and the returning crane.
	for j in 6:
		var x:=(j-2.5)*8.11
		var depth:=-11.983 if j%2 else -9.943
		for level in [2,1,3,1,2,2][j]:
			var center:=Vector3(x,1.244+2.511*level,depth)
			var color:String=["724034","716554","394e4a","87513d","634637"][(j+level)%5]
			_channel(center,Vector3(6.749,2.477,2.59),color,F.RIB)
			var p:=center+Z*1.299
			for side:float in [-1.,1.]:
				k.face(p+Y*(side*1.162),X*6.73,Y*.167,INK,F.ENAMEL)
				k.face(p+X*(side*3.243),X*.229,Y*2.477,STEEL)
			k.face(p+X*1.761+Y*.19,X*2.879,Y*.817,color,F.ENAMEL)
			k.face(p+X*2.047+Y*.061+Z*.01,X*1.871,Y*.084,"b6b09c",F.PAINT)
			k.face(p+X*2.048+Y*.326+Z*.01,X*1.669,Y*.289,IRON,F.GRILLE)
			k.face(p+X*2.047+Y*.291+Z*.021,X*.947,Y*.096,"c7a779",F.PAINT)
			if level==0:k.face(center+Y*1.245,X*6.749,-Z*2.59,STEEL,F.TILE)
			_fine()
			for s:float in [-1.,1.]:
				k.push(center+X*(s*3.38),s*PI*.5)
				k.face(Vector3.ZERO,X*2.417,Y*2.239,color,F.ENAMEL)
				for i in 4:
					k.face(Vector3((i-1.5)*.525,.0,.019),X*.084,Y*2.272,SLATE)
				k.pop()
			if level==0:
				var tag:=p+Vector3(-2.467,.597,.012)
				k.face(tag,X*.573,Y*.388,"988d7a",F.PAINT)
				k.face(tag+Z*.006,X*.479,Y*.213,INK,F.GRILLE)
			_far()
	for x:float in [-19.8,-1.26,5.364,18.41]:
		# Safety chain across the loading berth and a recessed task light.
		var p:=Vector3(x,1.382,-5.493)
		k.box(p-Y*.295,Vector3(4.714,.439,1.149),SLATE)
		for leg:float in [-1.,1.]:
			k.box(p+Vector3(1.867*leg,-.939,.0),Vector3(.393,.906,.879),IRON)
		for s:float in [-1.,1.]:
			k.box(p+X*(2.084*s)+Y*.54,Vector3(.181,1.436,.239),OCHRE)
			k.face(p+X*(2.084*s)+Y*.971+Z*.124,X*.184,Y*.347,STRAW,F.LIT)
			k.beam(p+Y*1.211+X*(s*2.084),p+Y*.812+X*(s*.992),.047,.047,INK)
			k.beam(p+Y*.812+X*(s*.992),p+Y*.71,.047,.047,INK)
			k.face(p+X*1.97*s+Z*.58-Y*.221,X*.534,Y*.257,OCHRE,F.CAUTION)
	k.box(Vector3(.0,8.448,-7.196),Vector3(53.72,.698,.791),RUST,F.ENAMEL)
	k.face(Vector3(.0,8.3,-6.794),X*53.41,Y*.111,ECRU,F.PAINT)
	for x:float in [-14.34,7.394]:
		k.push(Vector3(x,7.713,-7.256))
		k.box(Vector3.ZERO,Vector3(3.189,.818,1.853),STEEL)
		_ledge(-Y*1.096,Vector3(2.733,1.436,1.61),IRON,-1.)
		k.face(Vector3(.0,-1.12,.815),X*2.612,Y*1.27,"253734",F.GLASS)
		k.face(Vector3(.0,-.696,.82),X*2.257,Y*.126,STRAW,F.LIT)
		k.face(Vector3(.0,-.047,.936),X*2.933,Y*.393,OCHRE,F.CAUTION)
		for s:float in [-1.,1.]:
			k.beam(X*(s*1.435),X*(s*2.674)-Y*3.169,.071,.071,INK)
		k.box(-Y*3.139,Vector3(5.928,.336,1.889),OCHRE,F.ENAMEL)
		_fine()
		for i in 4:
			k.box(Vector3((i-1.5)*1.728,-3.341,.0),Vector3(.184,.225,2.34),INK)
		k.pop()
		_far()

func _accumulators()->void:
	# Opposite the container stacks is a cool surge room. Tanks are
	# continuous from the lower inspection windows to the upper walkway.
	for j in 6:
		var x:=(j-2.5)*8.
		var p:=Vector3(x,.0,-11.572 if j%2 else -9.833)
		var r:=2.703 if j%2 else 2.312
		var color:="487f7c" if j%2 else "74999b"
		k.tube(p,p+Y*8.638,r,color,14,F.ENAMEL,false)
		k.tube(p+Y*8.638,p+Y*9.659,r,STEEL,14,F.ENAMEL,false,.84)
		for y:float in [.39,4.491,7.539]:
			k.tube(p+Y*y,p+Y*(y+.239),r+.063,RUST if y>4. and y<6. else IRON,14,F.STEEL,false)
		k.tube(p+Y*9.624,p+Y*11.697,.813,SLATE,8,F.STEEL,false)
		_fine()
		for side:float in [-1.,1.]:
			var stem:=p+Vector3(.438*side,.0,r+.31)
			k.tube(stem,stem+Y*8.729,.067,SLATE,6,F.STEEL,false)
		for n in 19:
			k.face(p+Vector3(.0,.7+n*.408,r+.36),X*.9,Y*.078,CHROME,F.INOX)
		for n in 3:
			var q:=p+Vector3(.0,1.248+n*3.542,r+.228)
			k.face(q,X*1.062,Y*.137,SLATE)
			for s in [-1.,1.]:
				k.box(q+Vector3(.427*s,.0,-.129),Vector3(.121,.199,.383),IRON)
		_far()
		var pipe:=Vector3(x+3.123,.0,-6.12)
		var marker:=pipe-X*.511+Y*2.721
		_channel(marker,Vector3(.44,2.835,.212),STEEL)
		k.face(marker+Z*.109,X*.274,Y*2.548,INK)
		k.face(marker+Z*.111-Y*.221,X*.191,Y*1.861,WINTER,F.LIT)
		_fine()
		for n in 7:
			k.face(marker+Vector3(.0,n*.328-.989,.121),X*.309,Y*.038,STEEL)
		_far()
		for sy:float in [-1.,1.]:
			_channel(marker+Y*sy*1.394+X*.223,Vector3(.89,.239,.343),IRON)
		k.tube(pipe,pipe+Y*9.393,.294,RED,9,F.ENAMEL,false)
		k.tube(pipe+Y*9.39,pipe+Y*11.639,.298,IRON,9,F.STEEL,false)
		for y in [2.97,6.868]:
			k.tube(pipe+Y*y,pipe+Y*(y+.278),.378,STEEL,8,F.STEEL,false)
	_ledge(Vector3(.0,4.448,-6.0),Vector3(53.941,.417,1.868),IRON,-1.)
	for y:float in [5.187,5.747]:
		k.box(Vector3(.0,y,-5.2),Vector3(53.62,.091,.11),CHROME if y<5.5 else TEAL)
	for i in 23:
		k.face(Vector3((i-11)*2.41,5.133,-5.138),X*.123,Y*1.273,STEEL,F.ENAMEL)
	k.tube(Vector3(-26.95,3.722,-5.398),Vector3(26.95,3.722,-5.398),.187,RUST,8,F.ENAMEL,false)
	for j in 6:
		var x:=(j-2.5)*8.+3.123
		k.tube(Vector3(x,3.722,-6.149),Vector3(x,3.722,-5.398),.182,RUST,8,F.ENAMEL,false)
		k.box(Vector3(x,4.03,-5.36),Vector3(.241,.643,.183),STEEL)

# The north control room overlooks the air lock and both crane rails.
func _wheelhouse()->void:
	_far()
	var h:=CONTROL_H
	var w:=CONTROL_SPAN
	var p:=Vector3(CONTROL.x,CONTROL.y,.0)
	var sill:=p.y-h*.5
	var top:=p.y+h*.5
	k.face(Y*sill*.5,X*32.42,Y*sill,CONCRETE,F.CAST)
	k.face(Y*((22.56+top)*.5),X*32.42,Y*(22.56-top),CONCRETE,F.CAST)
	for s:float in [-1.,1.]:
		var begin:=p.x+s*w*.5
		var end:=16.21*s
		k.face(Vector3((begin+end)*.5,p.y,.0),X*absf(end-begin),Y*h,CONCRETE,F.CAST)
	k.push(p)
	k.face(-Z*6.41,X*w,Y*4.62,"40544b",F.CAST)
	k.face(-Z*2.78+Y*2.206,X*w,Z*7.42,IRON,F.RIB)
	k.face(-Z*2.78-Y*2.206,X*w,-Z*7.42,STEEL)
	for side:float in [-1.,1.]:
		var x:=side*w*.5
		k.face(Vector3(x,.0,-2.811),Z*(side*7.47),Y*4.619,STEEL,F.TILE)
		_channel(Vector3(x,.0,.314),Vector3(.214,h+.17,1.212),INK)
		_ledge(Vector3(.0,side*h*.5,.298),Vector3(w+.36,.234,1.204),STEEL,-side)
		var light:=Vector3(side*2.992,1.359,-1.462)
		_ledge(light,Vector3(4.464,.191,.571),IRON,-1.)
		k.face(light-Y*.102,X*4.215,Z*.341,WASH,F.LIT)
		k.face(light-Y*.048+Z*.296,X*4.215,Y*.071,WASH,F.LIT)
		k.halo(light-Y*.128,WASH,.964)
	for j in 7:
		var x:=(j-3)*1.761
		k.face(Vector3(x,.2,-6.38),X*1.645,Y*3.924,"708e81" if j%3 else "658481",F.LIT)
		k.face(Vector3(x,.832,-6.363),X*1.721,Y*.118,IRON)
		if j in [1,5]:
			var station:=Vector3(x,-1.236,-2.481)
			_channel(station,Vector3(2.536,1.916,1.188),IRON)
			k.box(station+Y*1.372,Vector3(.207,.846,.247),INK)
			_channel(station+Y*1.686,Vector3(1.171,.746,.183),STEEL)
			k.face(station+Y*1.781+Z*.102,X*.741,Y*.236,INK,F.GRILLE)
			k.face(station+Y*1.482+Z*.106,X*.147,Y*.049,WINTER,F.LIT)
			_fine()
			for dx:float in [-.911,.853]:
				k.box(station+Vector3(dx,1.109,.163),Vector3(.36,.317,.327),STEEL)
			_far()
	for i in range(1,8):
		var x:=w*(i/8.-.5)
		_channel(Vector3(x,.0,.38),Vector3(.118,h,.31),INK)
		k.face(Vector3(x,.0,.539),X*.083,Y*h,SLATE,F.INOX)
	k.face(Vector3(.0,.893,.382),X*w,Y*.076,INK)
	k.face(Vector3(.0,-.981,.382),X*w,Y*.107,CHROME)
	k.pop()
