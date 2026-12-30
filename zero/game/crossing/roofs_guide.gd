## Steering controller used by the fleeing captain and optional demo. Reads
## contact/velocity state and produces stick + button inputs only.
extends RefCounted
const Motion=preload("res://crossing/roofs_motion.gd")
const Course=preload("res://crossing/roofs_path.gd")
var route:Course
var pace:=7.1
var fast:=false
var _leg:=-1
var _next:=0
var _idle:=0.
var _path:=PackedVector3Array()
var _recovery:=-1
var _head:=0

func _init(layout:Course):
	route=layout

func _controls(a:Motion,v:Vector2,up:bool)->void:
	a.steer(v/Motion.SPRINT,up,true)

func _lift(a:Motion,b:Course.Surface)->float:
	var apex:=a.velocity.y/Motion.G_UP
	var gain:=a.pos.y-b.top
	if apex>0.:
		var drop:=maxf(0.,gain+.5*a.velocity.y*apex)
		return apex+sqrt(2.*drop/Motion.G_DOWN)
	else:
		return maxf(0.,(a.velocity.y+sqrt(maxf(0.,a.velocity.y*a.velocity.y+2.*Motion.G_DOWN*gain)))/Motion.G_DOWN)

# A manual run can hand the demo control with the player behind a solid
# chiller. Follow visible corners to a clear run-up. This is enabled only by
# the demo; manual input never calls it and the motor has no waypoints.
func _visible(a:Vector3,b:Vector3,blocks:Array[Course.Surface])->bool:
	const RAD:=Motion.RADIUS-.006
	for solid in blocks:
		if solid.round_shape:
			var offset:=Vector2(solid.center.x,solid.center.z)
			var nearest:=Geometry2D.get_closest_point_to_segment(offset,Vector2(a.x,a.z),Vector2(b.x,b.z))
			if offset.distance_to(nearest)<solid.width*.5+RAD:return false
		else:
			var shape:=AABB(Vector3(solid.x0,solid.bottom-.36,solid.front),Vector3(solid.width,4.,solid.depth)).grow(RAD)
			if shape.intersects_segment(a,b) is Vector3:return false
	return true

func _detour(a:Motion,b:Course.Surface)->void:
	_recovery=a.last_floor
	_idle=.0
	_head=0
	_path.clear()
	var obstacles:Array[Course.Surface]=[]
	var points:=[a.pos,route.start(a.last_floor)]
	for solid in route.props:
		if solid.id!=a.last_floor:continue
		obstacles.append(solid)
		for x:float in [solid.x0-.375,solid.x1+.375]:
			for z:float in [solid.front-.375,solid.rear+.375]:
				var v:=Vector3(x,b.top,z)
				if b.supports(v,-.086):points.append(v)
	# Dijkstra over the handful of free corners on this deck only.
	var cost:=PackedFloat32Array()
	var parent:=PackedInt32Array()
	cost.resize(points.size())
	parent.resize(points.size())
	cost.fill(INF)
	parent.fill(-1)
	cost[0]=0.
	var closed:={}
	for i in points.size():
		var best:=INF
		var row:=-1
		for j in points.size():
			if j not in closed and cost[j]<best:
				row=j
				best=cost[j]
		if row<0 or row==1:break
		closed[row]=true
		var from:Vector3=points[row]
		for j in points.size():
			if closed.has(j):continue
			var next:Vector3=points[j]
			var via:=best+from.distance_to(next)
			if via<cost[j] and _visible(from,next,obstacles):
				cost[j]=via
				parent[j]=row
	if parent[1]<0:
		# A player wedged against the side of a low box can still vault it.
		_path.append(route.start(a.last_floor))
		a.jump()
	else:
		var u:=1
		while u>0:
			_path.append(points[u])
			u=parent[u]
		_path.reverse()

func _detouring(a:Motion,b:Course.Surface,dt:float)->bool:
	if a.last_floor!=_recovery:_path.clear()
	if not a.grounded or a.support!=b:
		_idle=.0
		return false
	if Vector2(a.velocity.x,a.velocity.z).length()<.61:
		_idle+=dt
	else:_idle=.0
	if _idle>.283:_detour(a,b)
	while _head<_path.size():
		var q:Vector3=_path[_head]-a.pos
		var axis:=Vector2(q.x,q.z)
		if axis.length()>.176:
			_controls(a,(axis*5.).limit_length(4.99),false)
			return true
		_head+=1
	_idle=minf(_idle,.29)
	return false

func drive(a:Motion,dt:float,halt:bool=false)->void:
	if a.won or a.failed:
		_idle=.0
		_path.clear()
		return
	if a.grounded and halt:
		_idle=.0
		_controls(a,Vector2.ZERO,false)
		return
	var k:=a.last_floor
	var b:=route.pieces[k]
	if _detouring(a,b,dt):return
	if k==Course.LAST:
		var d:=Course.FINISH-a.pos
		_controls(a,Vector2(d.x*5.,d.z*2.).limit_length(pace),false)
		return
	var can_cut:bool=fast and k in Course.SPURS
	if a.grounded or _leg!=k:
		_leg=k
		_next=Course.next(k,can_cut)
	var c:=route.pieces[_next]
	var z:=a.pos.z-b.front
	var gap:=b.front-c.rear
	var rush:=k in Course.MERGE or _next in Course.MERGE
	if a.grounded:
		if a.support and a.support!=b:
			# Roll down from equipment and rejoin the clear area.
			var rest:Vector3=b.center-a.pos
			_controls(a,Vector2(rest.x,rest.z).normalized()*3.24,false)
			return
		var speed:=8.03 if rush else pace
		var delta:=maxf(.0,z/speed-.095)
		var xx:=c.x_at(route.time+delta+.69)
		var ready:=b.x_at(route.time+delta)
		var near_left:=maxf(xx-c.width*.5+.91,ready-b.width*.5+.7)
		var near_right:=minf(xx+c.width*.5-.91,ready+b.width*.5-.7)
		var aim_x:=clampf(xx*.78+ready*.22,minf(near_left,near_right),maxf(near_left,near_right))
		if near_left>near_right:
			aim_x=clampf(xx,ready-b.width*.5+.62,ready+b.width*.5-.62)
		# Keep a line through the available gap between the two cooling towers.
		if k==7:aim_x=minf(-8.,aim_x)
		if k==19:aim_x=minf(-8.,aim_x)
		if k==20:aim_x=minf(-4.,aim_x)
		if k==4 and rush:aim_x=2.
		if k==17 and rush:aim_x=-.82
		var lateral:=aim_x-a.pos.x
		var required:=absf(lateral)/maxf(.1,delta+.045)
		var delay:=maxf(.0,absf(lateral)-z*.66)
		var vz:=speed*clampf(1.-delay*.46,.02,1.)
		var target_x:=clampf(lateral*6.6,-maxf(2.,required*1.41),maxf(2.,required*1.41))
		var goal:=Vector2(clampf(target_x,-speed*.94,speed*.94),-vz).limit_length(speed)
		var launch_zone:=clampf(1.33-.34*(gap-2.5)-.54*(c.top-b.top),.58,1.24)
		if rush:launch_zone=.40
		var air_ready:=z<=launch_zone and absf(lateral)<.58
		if z<.15:air_ready=true
		if air_ready:
			a.jump()
		_controls(a,goal,air_ready)
	else:
		var time_left:=maxf(.085,_lift(a,c))
		var xx:=c.x_at(route.time+time_left)
		var target_x:=xx
		if c.id==7:target_x=-7.6 if k!=25 else 1.47
		if c.id==4:target_x=3.77
		if c.id==17:target_x=-1.
		if c.id==20:target_x=-6.81 if k!=26 else -1.5
		var safe:=c.rear-minf(1.86,.34*c.depth)
		var velocity:=Vector2((target_x-a.pos.x)/time_left,(safe-a.pos.z)/time_left)
		if time_left<.17:velocity.y=minf(velocity.y,-1.2)
		_controls(a,velocity.limit_length(Motion.SPRINT),true)
