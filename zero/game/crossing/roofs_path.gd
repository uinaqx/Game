## 港北物流场 | Playable solids. Coordinates map directly to the visual meshes.
## Feet and deck heights in metres. The distance column increases toward -Z.
extends RefCounted

enum { ROOF, PLANT, HOIST, TRUSS, TANK, CABINET, DUCT, CRATE, EXIT }
const PLANS := [
# east, distance, elevation, width, depth, construction
	[   .0,  3.0,  .00,13.0,17.0,ROOF],
	[   .9, 19.0, -.25,10.0,10.0,ROOF],
	[  4.9, 31.6,  .28,11.6,10.0,PLANT],
	[  8.0, 44.7,  .10, 9.0, 9.0,ROOF],
	[  3.8, 58.0, -.40,20.0,12.0,PLANT],
	[ -4.2, 69.6, -.05, 5.2, 6.0,TRUSS],
	[ -8.0, 79.9,  .36, 5.7, 8.0,ROOF],
	[ -4.8, 94.4,  .30,20.0,14.0,PLANT],
	[-10.0,106.9,  .10, 4.2, 6.0,HOIST],
	[ -7.6,116.2,  .75, 4.5, 6.8,TRUSS],
	[ -4.6,128.9,  .80,11.0,11.6,ROOF],
	[  1.0,139.8, 1.10, 7.0, 4.4,TRUSS],
	[  6.4,149.6, 1.40, 7.0, 8.0,PLANT],
	[  9.8,163.7,  .50,12.0,12.0,ROOF],
	[  9.3,175.0,  .20, 4.2, 4.8,TRUSS],
	[  4.3,184.1,  .15, 5.0, 7.4,ROOF],
	[   .6,193.1,  .80, 4.3, 5.0,HOIST],
	[ -1.0,205.5,  .30,16.0,12.2,PLANT],
	[ -6.0,217.4,  .55, 4.0, 5.2,TRUSS],
	[-10.0,227.5, 1.00, 7.0, 8.8,PLANT],
	[ -5.7,239.8, 1.45,14.0, 9.4,ROOF],
	[ -3.5,252.9,  .75, 7.0, 9.0,ROOF],
	[   .5,267.4,  .20,14.0,13.0,PLANT],
	[   .0,283.0,  .75,13.0,12.8,ROOF],
	[   .0,300.0,  .40,19.0,15.0,ROOF],
# Parallel maintenance girders. Narrower, longer jumps; each saves one landing.
	[  2.0, 75.7,  .04, 1.9,14.3,TRUSS],
	[  -.8,223.4,  .77, 1.8,14.5,TRUSS]
]
const LAST := 24
const FINISH := Vector3(0., .4, -302.4)
const SPURS := {4:25,17:26}
const MERGE := {25:7,26:20}
const SECTORS := ["港北货运站", "检修栈桥", "冷库机械层", "装卸线", "值勤室"]
const FALL_Y := -5.2
const BELOW := -26.0

class Surface:
	var id:int
	var type:int
	var center:Vector3
	var shift:=0.
	var round_shape:=false
	var width:float
	var depth:float
	var bottom:float
	var base_x:float
	var reach:float
	var speed:float
	var phase:float
	var x0:float
	var x1:float
	var front:float
	var rear:float
	var top:float

	func _init(serial:int,kind:int,at:Vector3,w:float,d:float,y0:float):
		id=serial
		type=kind
		base_x=at.x
		center=at
		width=w
		depth=d
		bottom=y0
		top=at.y
		x0=at.x-w*.5
		x1=at.x+w*.5
		front=at.z-d*.5
		rear=at.z+d*.5
		round_shape=type==TANK
		if type==HOIST:
			reach=.77 if id==8 else .94
			speed=1.03 if id==8 else 1.21
			phase=.44 if id==8 else 2.92

	func x_at(t:float)->float:
		return base_x+reach*sin(speed*t+phase)

	func move(t:float)->void:
		var nx:=x_at(t)
		shift=nx-center.x
		center.x=nx
		x0=nx-width*.5
		x1=nx+width*.5

	func supports(p:Vector3,margin:float)->bool:
		if round_shape:
			var r:=width*.5+margin
			return (p.x-center.x)*(p.x-center.x)+(p.z-center.z)*(p.z-center.z)<=r*r
		return p.x>=x0-margin and p.x<=x1+margin and p.z>=front-margin and p.z<=rear+margin

	func clearance(p:Vector3)->float:
		if round_shape:
			return width*.5-Vector2(p.x-center.x,p.z-center.z).length()
		return minf(minf(x1-p.x,p.x-x0),minf(p.z-front,rear-p.z))

var pieces:Array[Surface]=[]
var bodies:Array[Surface]=[]
var props:Array[Surface]=[]
var moving:Array[Surface]=[]
var near:Dictionary={}
var time:=0.

func _init():
	for id in PLANS.size():
		var d:Array=PLANS[id]
		var suspended:bool=d[5] in [TRUSS,HOIST]
		var depth:float=(.38 if d[5]==HOIST else .58)
		var plate:=Surface.new(id,d[5],Vector3(d[0],d[2],-d[1]),d[3],d[4],d[2]-depth if suspended else BELOW)
		pieces.append(plate)
		if plate.type==HOIST:moving.append(plate)
		_index(plate)
	# HVAC, battery boxes, low ducts, barriers. Every body stands on a roof.
	# End offsets are absolute in X so the route stays legible near forks.
	_prop(0,CABINET,-4.65,1.8,2.40,5.4,2.08)
	_prop(0,DUCT,-4.65,-2.7,1.75,3.6,.73)
	_prop(0,CRATE,4.48,-4.7,1.9,1.48,1.02)
	_prop(0,TANK,4.45,5.46,2.77,2.77,4.15)
	_prop(1,CABINET,-2.83,.0,1.74,3.62,1.55)
	_prop(1,CRATE,4.62,2.9,1.44,1.24,.84)
	_prop(2,CABINET,9.1,-.24,2.44,8.2,2.26)
	_prop(2,DUCT,1.04,-2.31,2.75,1.21,.77)
	_prop(3,CRATE,11.21,.31,1.21,2.5,1.04)
	_prop(4,CABINET,11.65,.7,2.73,8.41,1.8)
	_prop(4,CRATE,-4.73,2.77,2.17,1.47,1.05)
	_prop(4,TANK,8.35,-3.52,3.47,3.47,5.18)
	_prop(6,CRATE,-10.,-1.63,1.11,1.78,.98)
	_prop(7,TANK,-1.7,-4.06,3.9,3.9,4.27)
	_prop(7,CABINET,-13.18,2.96,2.14,5.19,2.3)
	_prop(7,DUCT,3.83,-.01,1.38,4.5,.63)
	_prop(7,CRATE,-3.1,4.45,1.3,2.,1.06)
	_prop(10,CABINET,-8.61,-2.2,2.29,4.,1.64)
	_prop(10,CRATE,-.42,3.58,1.71,1.9,1.)
	_prop(12,DUCT,8.92,.72,1.14,3.35,.76)
	_prop(13,TANK,5.94,-1.64,2.86,2.86,4.32)
	_prop(13,CABINET,13.65,2.15,2.14,5.37,1.69)
	_prop(13,CRATE,14.77,-2.34,1.42,1.81,1.14)
	_prop(17,CABINET,5.01,-3.8,2.57,3.1,2.08)
	_prop(17,DUCT,4.73,.31,1.92,5.2,.8)
	_prop(17,TANK,-7.13,3.54,2.74,2.74,4.)
	_prop(19,CRATE,-12.2,1.54,1.55,1.37,1.08)
	_prop(20,CABINET,-11.46,.0,1.81,4.96,1.8)
	_prop(20,DUCT,.4,.25,1.04,3.84,.61)
	_prop(21,CRATE,-5.81,-1.15,1.38,1.64,1.15)
	_prop(22,CABINET,5.33,.2,3.,6.67,1.8)
	_prop(22,DUCT,-4.6,1.62,2.4,4.05,.65)
	_prop(22,CRATE,-4.7,-3.4,2.06,1.89,.89)
	_prop(23,TANK,-4.53,-1.98,3.42,3.42,5.1)
	_prop(23,TANK,4.49,-2.34,3.42,3.42,4.36)
	_prop(23,CRATE,3.94,3.1,1.63,2.04,.84)
	_prop(24,EXIT,0.,-5.34,9.67,4.28,3.72)
	_prop(24,CRATE,-6.9,1.26,2.18,2.7,1.06)
	_prop(24,CABINET,6.79,-.31,2.41,5.88,1.88)
	update(0.)

func _prop(id:int,kind:int,x:float,z:float,w:float,d:float,h:float)->void:
	var p:=pieces[id]
	var s:=Surface.new(id,kind,Vector3(x,p.top+h,p.center.z+z),w,d,p.top)
	props.append(s)
	_index(s)

func _index(s:Surface)->void:
	bodies.append(s)
	for j in range(floori((s.front-2.)/8),floori((s.rear+2.)/8)+1):
		if not near.has(j):near[j]=[]
		near[j].append(s)

func update(t:float)->void:
	time=t
	for m in moving:m.move(t)

func nearby(z:float)->Array:
	return near.get(floori(z/8.),[])

func below(p:Vector3,drop_limit:float=100.)->Surface:
	var hit:Surface=null
	var y:float=p.y-drop_limit
	for s:Surface in nearby(p.z):
		if s.top<=p.y+.03 and s.top>y and s.supports(p,0.):
			y=s.top
			hit=s
	return hit

static func next(id:int,spur:bool=false)->int:
	if MERGE.has(id):return MERGE[id]
	if spur and SPURS.has(id):return SPURS[id]
	return mini(LAST,id+1)

static func sector(id:int)->int:
	if MERGE.has(id):id=MERGE[id]-1
	if id>=21:return 4
	if id>=15:return 3
	if id>=9:return 2
	if id>=4:return 1
	return 0

func start(id:int)->Vector3:
	if id==0:return Vector3.ZERO
	var p:=pieces[id]
	var x:=p.center.x
	if id==4:x=2.6
	if id==7:x=-6.7
	if id==20:x=-5.74
	if id==17:x=-2.8
	# A respawn always leaves room for a running start.
	return Vector3(x,p.top,p.rear-minf(1.21,.20*p.depth))

func next_goal(id:int,from:Vector3)->int:
	if SPURS.has(id):
		# The right-hand lane includes the full girder and its approach
		# stripes. A runner on the left stripe is still taking the cut.
		# The returned ID is only used for the camera and visual guidance.
		var beam:Surface=pieces[SPURS[id]]
		if from.x>=beam.x0-.20:return beam.id
	return next(id)
