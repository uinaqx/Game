## The companion flights share the two main stair pitches. At each end a
## full-width bridge connects them, so returning across never changes Y.
extends "res://world/passage_kit.gd"
const PETROL:=Color("2d6164")
const OCHRE:=Color("e79c51")
const LACQUER:=Color("984435")
const FROST:=Color("c4e7df")
const BULB:=Color("ffdaa0")
const DARK_BLUE:=Color("1c3037")
const GRID:=8.
const INSTRUMENT:=9.
const GUIDE:=10.
const RUNS:=[-1.,1.]
const WING:=7.62
var lamps:Array=[]
var decks:Array[Rect2]=[]
var obstacles:Array[Rect2]=[]

# Register only the level strips and flights supported by the actual mesh.
# Overlap the strips across portals to leave space for a full shoulder.
func _deck(left:float,right:float,far:float,near:float)->void:
	decks.append(Rect2(left,far,right-left,near-far))

func _reserve(center:Vector3,w:float,d:float)->void:
	obstacles.append(Rect2(center.x-w*.5,center.z-d*.5,w,d))

func fits(at:Vector3,r:float)->bool:
	var xz:=Vector2(at.x,at.z)
	for deck in decks:
		if not deck.grow(-r).has_point(xz):continue
		for block in obstacles:
			if block.grow(r).has_point(xz):return false
		return true
	return false

func _face(p:Vector3,u:Vector3,v:Vector3,tone:Color,polish:float=.28,lit:float=.0)->void:
	_quad(p-.5*(u+v),p+.5*(u-v),p+.5*(u+v),p+.5*(v-u),tone,polish,lit)

func _halo(p:Vector3,tone:Color,size:float)->void:
	lamps.append([p,tone,size])

func _rail(a:Vector3,b:Vector3,paint:Color=RAIL,lit:bool=false)->void:
	var span:=a.distance_to(b)
	var pieces:=ceili(span/1.68)
	_stick(a+Y*.105,b+Y*.105,.097,.21,ASH)
	for h:float in [.604,1.127]:_cyl(a+Y*h,b+Y*h,.041,paint,6)
	for k in pieces+1:
		var p:=a.lerp(b,float(k)/pieces)
		_box(p+Y*.092,Vector3(.141,.211,.141),GRAPHITE)
		_box(p+Y*.615,Vector3(.077,1.058,.077),STEEL,.41)
		if lit and k%3==0:
			_box(p+Y*1.146,Vector3(.158,.133,.163),GRIME)
			_box(p+Y*1.266,Vector3(.115,.156,.12),BULB,.19,.83)
			_box(p+Y*1.354,Vector3(.171,.034,.174),STEEL)
			_halo(p+Y*1.279,BULB,.728)

func _arrow(p:Vector3,u:Vector3,v:Vector3,color:Color,lit:float=.0)->void:
	for s:float in RUNS:
		_face(p+u*.216*s,u*.436*s-v*.364,v*.149,color,.29,lit)

func _edge_stripe(p:Vector3,u:Vector3,v:Vector3,count:int)->void:
	_face(p,u,v,GRAPHITE)
	var step:=u/count
	for j in count:
		_face(p+step*(j+.369-.5*count)+u.cross(v).normalized()*.002,step*.447,v+step*.227,OCHRE)

func _catwalk(left:float,right:float,far:float,near:float,h:float)->void:
	var box:=Vector3(right-left,.249,near-far)
	var p:=Vector3((left+right)*.5,h,(near+far)*.5)
	_box(p-Y*.137,box,STEEL)
	var cols:=ceili(box.x/1.72)
	var rows:=ceili(box.z/1.36)
	for x in cols:
		for z in rows:
			var cell:=Vector3(box.x/cols,.018,box.z/rows)
			var q:=Vector3(left+(x+.5)*cell.x,h-.009,far+(z+.5)*cell.z)
			_box(q,cell-Vector3(.021,0.,.022),COAT.darkened(.089*((x+z)%2)),GRID)
	for s:float in RUNS:
		var at:=p+X*s*(box.x*.5-.12)
		_box(at-Y*.23,Vector3(.22,.387,box.z),ASH)
		_box(at+Y*.003,Vector3(.066,.009,box.z),GOLD)

func _dials(p:Vector3,r:float,angle:float)->void:
	_cyl(p-Z*.131,p+Z*.072,r,GRAPHITE,16)
	_cyl(p+Z*.068,p+Z*.081,r*.83,LIGHT,16,-1.,.57,.287)
	_rim(p+Z*.083,Z,r*.883,r*.053,ZINC,16)
	var glass:=p+Z*.092
	for k in 11:
		var d:=Y.rotated(Z,(k-5)*.47)
		_face(glass+d*r*.666,d*r*.196,d.rotated(Z,PI*.5)*r*.046,GRIME)
	_cyl(glass,glass+Z*.031,r*.093,INK,7)
	_stick(glass+Z*.01,glass+Z*.01+Y.rotated(Z,angle)*r*.663,.031,.024,RED)

# Repeat the blue return main and the warm red intake impeller seen in the
# upper pumping station. The bypass and pressure taps face the cross aisle.
func _pump(p:Vector3,tint:Color,id:String)->void:
	_reserve(p,3.28,1.14)
	_chamfer(p+Y*1.695,Vector3(3.238,3.39,.777),.095,.061,STEEL)
	_box(p+Y*3.28,Vector3(3.352,.282,.822),tint)
	_box(p+Y*.238,Vector3(3.35,.437,.89),GRAPHITE)
	for edge:float in RUNS:
		var a:=p+X*edge*1.42+Z*.396
		_box(a+Y*1.728,Vector3(.233,2.848,.197),ASH)
		_box(a+Y*2.881+Z*.104,Vector3(.102,.353,.027),FROST,.28,.76)
		_halo(a+Y*2.867+Z*.174,FROST,.76)
		_cyl(a+Y*.493+Z*.143,a+Y*2.414+Z*.143,.065,TIN,6)
		for y:float in [.581,1.855,2.389]:
			_cyl(a+Y*y+Z*.143,a+Y*(y+.067)+Z*.143,.099,GRAPHITE,6)
	var hub:=p+Y*1.773+Z*.425
	_cyl(hub-Z*.068,hub+Z*.058,1.265,INK,20)
	_rim(hub+Z*.061,Z,1.143,.098,tint,24)
	_rim(hub+Z*.087,Z,.82,.043,COAT,20)
	for i in 10:
		var a:=X.rotated(Z,i*TAU*.1)
		var b:=a.rotated(Z,.389)
		_face(hub+a*.662+Z*.079,b*.791,b.rotated(Z,PI*.5)*.244,tint.lightened(.149))
		_cyl(hub+a*1.151+Z*.101,hub+a*1.151+Z*.186,.052,METAL,6)
	_dials(hub+Z*.156,.334,-.639 if id=="R2" else 1.01)
	_print(p+Y*3.286+Z*.414,X,Y,id,.203)
	_cyl(p+Y*3.326,p+Y*5.25,.434,tint,12)
	_cyl(p+Y*4.059,p+Y*4.227,.501,ASH,12)
	_cyl(p+Y*4.101,p+Y*4.173,.512,METAL,12)

func _booth(p:Vector3)->void:
	_reserve(p,2.853,1.064)
	_chamfer(p+Y*.491,Vector3(2.774,.972,.889),.074,.043,PETROL)
	_box(p+Y*1.019,Vector3(2.818,.1,1.001),TIN,.611)
	_box(p+Y*.128,Vector3(2.782,.246,.917),GRIME)
	for j in 3:
		var a:=p+X*(j-1)*.866
		_box(a+Y*.623+Z*.451,Vector3(.805,.646,.053),ASH)
		for k in 6:_box(a+Y*(.429+k*.048)+Z*.483,Vector3(.602,.019,.041),TIN)
		var b:=a+Y*1.431-Z*.264
		_box(b,Vector3(.831,.794,.243),GRIME)
		if j==1:_dials(b+Z*.141,.284,-1.256)
		else:
			_face(b+Z*.124,X*.742,Y*.539,DARK_BLUE,INSTRUMENT,.29)
			for k in 6:
				_box(b+Vector3(-.287+.114*k,-.329,.119),Vector3(.078,.038,.048),FROST if k<3 else RED,.19,.606)
		for n in 4:
			var key:=a+Vector3(-.279+.184*n,1.079,.132)
			_box(key,Vector3(.143,.026,.263),GRIME)
			for k in 3:_box(key+Z*.073*(k-1),Vector3(.098,.052,.048),LINEN if n<3 else RED)
		_box(a+Y*1.081+Z*.384,Vector3(.696,.038,.083),GRIME)
	for i in 2:
		var r:=p+X*(i-.5)*2.628-Z*.413
		_box(r+Y*1.657,Vector3(.051,1.389,.06),TIN)
	_box(p+Y*2.353-Z*.331,Vector3(2.846,.124,.471),ASH)
	_box(p+Y*2.288-Z*.185,Vector3(2.47,.048,.103),BULB,.1,.95)
	_halo(p+Y*2.237-Z*.114,BULB,1.52)

func _lower_room()->void:
	# A transverse machine hall opens onto the two bottom flights.
	_deck(-9.67,9.67,-3.15,4.409)
	_catwalk(-9.8,-2.215,-3.27,4.6,.0)
	_catwalk(2.215,9.8,-3.27,4.6,.0)
	_catwalk(5.44,9.8,-4.,-3.27,.0)
	_rail(Vector3(-9.7,0.,-3.205),Vector3(-2.131,0.,-3.205))
	_rail(Vector3(2.132,0.,-3.205),Vector3(5.524,0.,-3.205))
	_box(Vector3(.0,2.64,4.565),Vector3(19.893,5.412,.232),PETROL)
	_box(Vector3(.0,5.303,.617),Vector3(19.95,.263,8.012),ASH)
	for s:float in RUNS:
		var rear:=Vector3(s*5.901,.0,4.39)
		_box(rear+Y*2.49,Vector3(7.789,4.361,.211),STEEL)
		for k in 5:
			var pane:=rear+X*(k-2)*1.46
			_box(pane+Y*2.36,Vector3(1.343,3.269,.387),PINE if k%2 else ASH)
			_box(pane+Y*3.392,Vector3(1.257,.977,.434),GLASS,.72)
			_box(pane+Y*2.624,Vector3(1.334,.15,.403),RAIL)
		_box(Vector3(9.843*s,2.661,.616),Vector3(.244,5.473,8.004),STEEL)
		for j in 4:
			var at:=Vector3(9.634*s,2.27,3.354-1.914*j)
			_box(at,Vector3(.243,4.62,.167),ASH)
			_cyl(at+Z*.343-Y*2.282,at+Z*.343+Y*2.844,.155,PETROL,8)
			_cyl(at+Z*.343-Y*.531,at+Z*.343-Y*.397,.186,METAL,8)
		for z:float in [2.25,-1.59]:
			var beam:=Vector3(5.82*s,4.93,z)
			_box(beam,Vector3(7.782,.397,.321),STEEL)
			_track_light(beam-Y*.397,2.494)
			_halo(beam-Y*.593,FROST,1.451)
	# Seen when looking back. This is the return face of the paired pump door.
	for s:float in RUNS:
		var leaf:=Vector3(s*.796,1.677,4.296)
		_box(leaf,Vector3(1.564,3.354,.183),Color("40564e"))
		_box(leaf+Y*.248-Z*.109,Vector3(.971,1.261,.083),GRAPHITE)
		_box(leaf+Y*.248-Z*.137,Vector3(.831,1.104,.064),GLASS,.71)
		_box(leaf-Y*1.426-Z*.107,Vector3(1.538,.405,.048),TIN)
		_box(leaf+X*s*.931,Vector3(.25,3.436,.31),INK)
	_box(Vector3(.0,3.654,4.292),Vector3(3.796,.623,.312),INK)
	_print(Vector3(0.,3.661,4.129),-X,Y,"03",.438)
	_pump(Vector3(-7.305,0.,-2.667),LACQUER,"PWR")
	_pump(Vector3(-4.033,0.,-2.667),PETROL,"R2")
	_booth(Vector3(-5.562,0.,1.211))
	_booth(Vector3(3.954,0.,-2.45))
	_edge_stripe(Vector3(7.627,.017,-3.425),X*3.724,-Z*.246,12)

func _outer_flight(n:int)->void:
	var s:=1. if n==0 else -1.
	var p:=Vector3(WING*s,4.4*n,-4.-11.*n)
	_deck(p.x-1.98,p.x+1.98,p.z-10.457,p.z+2.156)
	# A serrated steel flight has open gaps at the risers. From the outside
	# the bottom of the pit is visible between the two carriage beams.
	for j in 24:
		var tread:=p+Vector3(.0,(j+1)*4.4/24.,-(j+.5)/3.)
		_box(tread-Y*.054,Vector3(4.346,.108,.332),TIN,GRID)
		_box(tread+Z*.144-Y*.054,Vector3(4.348,.074,.067),GRIME)
		for side:float in RUNS:
			var mark:=tread+X*1.765*side+Z*.141
			_box(mark,Vector3(.403,.021,.062),OCHRE,.194,.163)
	var run:=Vector3(.0,4.4,-8.)
	for side:float in RUNS:
		var line:=p+X*2.083*side
		_stick(line-Y*.155,line+run-Y*.155,.224,.419,STEEL)
		_stick(line+Y*.105,line+run+Y*.105,.177,.127,PETROL)
		for h:float in [.609,1.161]:_cyl(line+Y*h,line+Y*h+run,.042,RAIL)
		for j in 7:
			var post:=line+run*j/6.
			_cyl(post,post+Y*1.18,.041,TIN,6)
			_box(post+Y*.201,Vector3(.157,.24,.152),ASH)
			if j%2==1:
				_box(post+Y*.314,Vector3(.141,.102,.135),BULB,.31,.73)
				_halo(post+Y*.343,BULB,.655)
		for j in 3:
			var at:=line+run*j*.5+X*.244*side
			var foot:=Vector3(at.x,-5.42,at.z)
			_box((foot+at)*.5,Vector3(.262,at.y-foot.y+.323,.264),STEEL)
			_box(at-Y*.407,Vector3(.492,.147,.544),GRIME)
			_stick(at-Y*2.22,at-Y*.398-X*1.569*side,.163,.186,STEEL)
			if j>0:_stick(at-Y*.491,at-run*.5-Y*3.681,.174,.17,ASH)
	# Amber work lamps below a services main feeding the far tank.
	for j in 3:
		var high:=p+X*s*2.368+run*(j*.5)
		_box(high+Y*2.046,Vector3(.234,4.412,.246),PETROL)
		_stick(high+Y*2.931,high-X*s*1.309+Y*4.168,.125,.16,ASH)
		_box(high-X*1.326*s+Y*4.174,Vector3(2.918,.195,.242),STEEL)
		var light:=high-X*1.945*s+Y*3.891
		_track_light(light,1.19)
		_halo(light-Y*.213,FROST,1.29)
	var main:=p+X*s*2.371+Y*4.431
	_cyl(main,main+run,.231,PETROL,10)
	for j in 5:
		var pt:=main+run*j*.25
		_cyl(pt,pt+run*.009,.296,METAL,10)

func _middle()->void:
	_deck(-9.648,9.648,-14.238,-12.473)
	for s:float in RUNS:
		_catwalk(minf(s*9.8,s*2.215),maxf(s*9.8,s*2.215),-15.,-12.,4.4)
		_rail(Vector3(2.376*s,4.4,-12.117),Vector3(5.53*s,4.4,-12.117))
		_rail(Vector3(2.376*s,4.4,-14.865),Vector3(5.53*s,4.4,-14.865))
		_rail(Vector3(9.684*s,4.4,-14.881),Vector3(9.684*s,4.4,-12.068),RAIL,true)
		var cross:=Vector3(s*3.827,4.424,-13.394)
		_arrow(cross,Z*.718,-X*.718*s,PEARL)
		_arrow(cross+X*s*.468,Z*.718,-X*.718*s,PEARL)
		_edge_stripe(Vector3(7.584*s,4.422,-13.5-1.226*s),X*3.842,-Z*.183,13)
	_rail(Vector3(-9.703,4.4,-12.116),Vector3(-5.486,4.4,-12.116),RAIL,true)
	_rail(Vector3(5.487,4.4,-14.866),Vector3(9.701,4.4,-14.866),RAIL,true)
	# An enamel direction plate faces the person reaching the top of the
	# outer flight. The three chevrons lead back to the centre crossover.
	var sign:=Vector3(7.676,5.728,-14.82)
	_box(sign,Vector3(2.782,.664,.072),PETROL)
	_print(sign+Z*.041+X*.751,X,Y,"01",.428)
	for j in 3:_arrow(sign+Z*.042+X*(.021-j*.448),Y*.471,-X*.527,FROST,.32)
	for s:float in RUNS:_box(sign+X*s*1.277-Y*.66,Vector3(.062,1.339,.056),ASH)

func _roof_threshold()->void:
	# Instead of a parapet behind the leaves, carry the eye out onto the
	# actual roof. The white feed, red elbow and striped vessel match the
	# reverse view from the start of the chase.
	_box(Vector3(.0,8.631,-37.019),Vector3(13.744,.326,8.106),STEEL)
	for s:float in RUNS:
		_rail(Vector3(s*1.621,8.8,-32.911),Vector3(s*4.491,8.8,-32.911),LACQUER)
		_box(Vector3(s*1.369,8.804,-35.796),Vector3(.073,.011,5.586),LIGHT)
	var tank:=Vector3(2.829,8.796,-35.609)
	_cyl(tank,tank+Y*3.198,1.165,PLASTER,24)
	_cyl(tank+Y*2.092,tank+Y*2.426,1.173,LACQUER,24)
	for h:float in [.103,.339,2.047,2.481,3.132]:
		_rim(tank+Y*h,Y,1.181,.044,TIN,24)
	_cyl(tank+Y*3.177,tank+Y*3.319,1.186,COAT,24,1.069)
	for k in 2:
		var a:=Vector3(-4.26+.862*k,8.767,-34.638)
		var b:=a+Y*(2.832+.611*k)
		_tube([a,b,b+Y*.247-Z*.102,b+Y*.347-Z*.353,b+Y*.347-Z*5.431],X,.279,LINEN if k==0 else LACQUER,10)
		for j in 3:
			var clamp_at:=a+Y*(.416+j*1.064)
			_cyl(clamp_at,clamp_at+Y*.127,.311,ASH,10)
	for j in 9:
		var center:=Vector3(-36.6+j*9.17,.0,-51.15-5.41*sin(5.359*j))
		var h:=9.27 if j==4 else 22.8+sin(j*2.141)*6.1
		_box(center+Y*(h*.5-1.9),Vector3(8.785,h+3.81,6.463),ASH if j%2 else TIN)
		_box(center+Y*h,Vector3(9.084,.237,6.697),STEEL)
		_box(center+Y*(h+.874),Vector3(5.123,1.621,4.448),COAT)
		for k in 6:
			var row:=center+Y*(h-1.393-k*2.185)+Z*3.248
			_face(row+Z*.033,X*8.797,Y*1.363,GLASS,.657)
			_box(row-Y*.716,Vector3(8.886,.193,.187),STEEL)
			for n in 5:
				var pane:=row+X*(n-2)*1.661
				_face(pane+X*.733+Z*.048,X*.094,Y*1.393,STEEL)
				if (j*11+k*7+n*3)%13<3:
					var glow:=BULB if k%3 else FROST
					_face(pane+Z*.067,X*1.397,Y*1.197,glow.darkened(.249),.597,.369)
					_face(pane+Z*.074+Y*.412,X*1.399,Y*.155,glow,.52,.718)
					_face(pane+Z*.084-X*.302,X*.072,Y*1.227,ASH)

func _skyline()->void:
	# The left stack and starboard port crane are on the same sightlines as
	# the first roof. The stack can still be seen through the closed wicket.
	var stack:=Vector3(-4.177,-5.32,-45.952)
	_cyl(stack,stack+Y*34.172,2.113,Color("c2b9a6"),18,1.261)
	for j in 4:
		var a:=stack+Y*(31.833-4.712*j)
		_cyl(a,a+Y*2.313,1.344+.116*j,LACQUER,18,1.288+.116*j)
		_rim(a,Y,1.542+.116*j,.114,ASH,16)
	_cyl(stack+Y*34.137,stack+Y*34.673,1.383,GRIME,16)
	for s:float in RUNS:_box(stack+Y*34.728+X*1.161*s,Vector3(.176,.314,.191),FIRE,.2,.89)
	_gantry(Vector3(14.612,8.267,-39.9),7.206,LACQUER)
	var pivot:=Vector3(14.612,17.005,-39.9)
	var crane_top:=pivot+Y*8.278
	var nose:=pivot-X*14.15+Y*3.702
	_box(pivot+Y*1.736,Vector3(5.677,3.774,5.169),TIN)
	_box(pivot+Y*2.169,Vector3(5.745,1.683,5.248),GLASS,.74)
	for s:float in RUNS:
		_stick(pivot+X*2.035*s,crane_top,.483,.51,LACQUER)
		_stick(crane_top,nose+Z*1.316*s,.084,.086,GRAPHITE)
		_stick(crane_top,nose+Z*1.316*s+X*21.,.108,.116,GRAPHITE)
		_box(nose+Z*1.316*s+X*10.5,Vector3(21.37,.824,.512),LACQUER)
		for j in 6:_box(nose+Z*1.316*s+X*(1.194+j*3.37),Vector3(1.436,.865,.561),PEARL)
		_stick(nose+X*2.023+Z*.666*s,nose+X*2.023-Y*6.,.051,.042,ASH)
		var support:=pivot+X*7.096*s
		_box(support-Y*13.51,Vector3(1.76,14.48,1.894),ASH)
	_box(nose+X*2.023-Y*6.,Vector3(.809,.812,.938),OCHRE)
	_rim(nose+X*2.023-Y*6.695,Z,.456,.111,TIN)
	for j in 17:
		var h:=12.61+sin(7.154*j)*4.228
		var b:=Vector3((j-8)*7.11,-5.51,-62.144+cos(j*2.743)*4.017)
		_box(b+Y*h*.5,Vector3(7.642,h,10.253),COAT if j%2 else ASH)
		_box(b+Y*(h+.576),Vector3(2.58,1.157,2.245),STEEL)
		for k in 3:_box(b+Vector3(.0,h-1.432-k*2.162,5.177),Vector3(6.608,.639,.155),BULB if (j+k)%7==0 else GLASS,.63,.41 if (j+k)%7==0 else .0)

func _overlook()->void:
	_deck(-9.656,8.696,-26.422,-23.478)
	for s:float in RUNS:
		var end:=9.8 if s<.0 else 8.84
		_catwalk(minf(4.72*s,end*s),maxf(4.72*s,end*s),-26.91,-23.,8.8)
		var corner:=Vector3((end-.09)*s,8.8,-26.789)
		_rail(corner,corner+Z*3.688,RAIL,true)
		_rail(corner,Vector3(s*4.618,8.8,-26.789),RAIL,true)
		_rail(Vector3(2.42*s,8.8,-23.101),Vector3((5.496 if s<.0 else end-.087)*s,8.8,-23.101))
		_box(Vector3(4.674*s,6.607,-25.03),Vector3(.318,4.102,3.202),STEEL)
		_stick(corner-Y*.244,corner-X*s*4.11-Y*4.231,.211,.261,ASH)
		var plate:=Vector3(4.113*s,10.746,-26.539)
		_box(plate,Vector3(1.013,1.317,.132),PETROL)
		_print(plate+Z*.078,X,Y,"01",.527)
		_face(plate+Z*.078-Y*.388,X*.798,Y*.057,OCHRE)
		for i in 2:
			var at:=Vector3((3.777+.536*i)*s,8.826,-24.91)
			_arrow(at,Z*.676,-X*s*.706,PEARL)
	var door:=Vector3(0.,8.8,-26.91)
	for s:float in RUNS:
		var lamp:=door+Vector3(1.436*s,3.287,.674)
		_halo(lamp,BULB,.844)
		_halo(door+Vector3(1.379*s,2.25,.428),FROST,.432)
	_halo(door+Vector3(0.,3.24,.712),BULB,1.564)
	# Three green indicators guide the eye to the shutter release.
	_box(door+Y*3.002+Z*.348,Vector3(.783,.303,.088),DARK_BLUE)
	for j in 3:_box(door+Y*3.005+X*.187*(j-1)+Z*.399,Vector3(.143,.044,.023),GREENLIT,.1,.841)
	_edge_stripe(door+Y*.013+Z*.51,X*2.473,-Z*.174,9)
	_roof_threshold()
	_skyline()

func pump_walks()->ArrayMesh:
	_deck(-1.989,1.989,-26.594,4.437)
	_lower_room()
	_middle()
	_overlook()
	for i in 2:
		_outer_flight(i)
		for j in 3:
			var p:=Vector3(.0,4.4*i+2.2*j,-4.-11.*i-4.*j)
			_halo(p+Y*4.706,FROST,1.457)
			for s:float in RUNS:
				_halo(p+Vector3(2.048*s,1.364,.0),BULB,.746)
				if j==0 and (i==1 or s>.0):
					var plate:=p+Vector3(3.151*s,2.507 if i==1 else 3.002,.693)
					_box(plate,Vector3(.781,.487,.112),PETROL if s>.0 else LACQUER)
					_print(plate+Z*.065,X,Y,"R2" if s>.0 else "PWR",.168)
					_box(plate-Z*.247,Vector3(.122,.249,.488),TIN)
	# Real wet sole marks appear on the landing only once the runner passes.
	for z:float in [-12.57,-13.662,-14.601,-23.582,-24.673,-25.736]:
		var p:=Vector3(-.42+.147*cos(z*PI),rise(z)+.008,z)
		for s:float in RUNS:
			var center:=p+Z*.074*s
			_face(center,X*.153,-Z*.121,GRAPHITE,GUIDE)
	return _out()
