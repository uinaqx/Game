## Two sections of three on each flank. A section bounds past its partner
## to the next breastwork. Rows name actual firing steps or transit points
## between the shelters. Movement between rows uses the live survey.
extends RefCounted
const UP:=Vector3.UP
const ROAD:=[
	[[-3.4,2.7],[-5.2,-.92],[-5.6,-10.],[-4.2,-20.15],
	[-7.5,-29.],[-5.6,-37.15],[-9.3,-45.74],[-14.8,-53.95],
	[-12.6,-65.2],[-6.9,-76.55],[-15.3,-86.4],[-5.4,-94.35],
	[-5.6,-107.7],[-15.2,-116.4],[-5.7,-122.25],[-4.5,-136.52]],
	[[3.7,1.2],[5.4,-4.95],[12.,-16.7],[10.7,-28.],[11.,-41.38],
	[4.1,-55.37],[5.3,-69.45],[4.,-80.],[3.3,-92.],[3.9,-102.95],
	[11.3,-113.],[10.9,-124.],[6.1,-132.55],[12.,-139.2]]]
const WHARF:=[
	[[-3.,1.,1.28],[-4.8,-4.46],[-6.3,-17.22],[-7.,-27.5],
	[-4.2,-40.46],[-5.3,-53.12],[-3.8,-62.,1.44],[-2.,-72.32],
	[-8.8,-84.45],[-7.2,-97.06],[-12.6,-107.32],[-11.4,-117.5],[-2.,-124.46]],
	[[3.,1.9,1.25],[5.,-6.36,2.64],[17.,-12.46],[15.1,-23.],
	[6.2,-33.32],[5.3,-44.7],[4.8,-56.96],[10.,-69.2,1.46],
	[16.,-82.96],[21.4,-91.32],[13.,-101.],[7.7,-112.8],[9.,-121.32],[16.8,-127.]]]

var lanes:Array=[]
var posts:=PackedInt32Array()
# Progress is toward -Z. Both section boundaries include every surviving
# soldier, even a defender still waiting for an order. The human operators
# remain free to outflank them or double back to a casualty.
const SEPARATION:=6.
const ARMS:=["smg","rifle","lmg","rifle","smg","rifle"]
var front:=.0
var friend_z:=INF
var enemy_z:=-INF
var _clock:=.0

func _post(index:int,row:int)->Vector3:
	var lane:Array=lanes[index/6]
	var point:Array=lane[row]
	var offset:=index%3-1
	var spacing:float=point[2] if point.size()>2 else 1.66
	var stagger:=.0 if row>0 else (.65 if offset>0 else -.64)
	return Vector3(point[0]+spacing*offset,.0,point[1]+stagger*offset)

func _assign(soldier:Dictionary,i:int,row:int)->void:
	soldier.post=_post(i,row)
	soldier.depart=_clock+.28*((i+row)%3)+.13*(i/6)
	soldier.goal=Vector3.INF
	soldier.shelter=Vector3.INF

func _enemy_edge(sim)->float:
	var z:=-INF
	for f in sim.foes:
		if f.hp>.0:z=maxf(z,f.pos.z)
	return z

func _friendly_edge(troops:Array[Dictionary])->float:
	var z:=INF
	for a in troops:
		if a.hp>.0:z=minf(z,a.pos.z)
	return z

func begin_tick(sim,troops:Array[Dictionary])->void:
	friend_z=_friendly_edge(troops)
	for f in sim.foes:
		if f.hp>.0:f.line_start=f.pos

# The last stage of a charge, the navigation solver and actor separation
# can all move a guard. Resolve once after all three using the same line.
func guard_line(sim)->void:
	var limit:=friend_z-SEPARATION
	for f in sim.foes:
		if f.hp<=.0 or f.pos.z<=limit:continue
		var old:Vector3=f.line_start
		var next:=Vector3(f.pos.x,.0,limit)
		if not sim.space.clear(next) or not sim.space.can_run(old,next):next=old
		f.pos=next
		f.vel=(next-old)/sim.DT
		f.nav_left=.0
		f.bound_time=.0
		f.seek_time=.0
		if f.rush_left>.0:
			f.rush_left=.0
			f.pattern=""
			f.action="guard"
			f.wait=.62
	enemy_z=_enemy_edge(sim)

func setup(sim,troops:Array[Dictionary])->void:
	lanes=ROAD if sim.index==21 else WHARF
	_clock=.0
	front=sim.player.pos.z
	enemy_z=_enemy_edge(sim)
	posts.clear()
	for group in 4:
		var row:=group%2
		var lane:Array=lanes[group/2]
		# On a retry both bounds are already near the saved objective.
		while row+2<lane.size() and lane[row+2][1]>=maxf(front-8.,enemy_z+SEPARATION):row+=2
		posts.append(row)
		for i in range(group*3,group*3+3):
			var at:=_post(i,row)
			var a:Dictionary=sim._person(400+i,"guard",at,82.,ARMS[i%6])
			_assign(a,i,row)
			a.yaw=(.06+.105*(i%3))*(1. if group>=2 else -1.)
			troops.append(a)
	friend_z=_friendly_edge(troops)

func orders(sim,troops:Array[Dictionary],dt:float)->void:
	_clock+=dt
	enemy_z=_enemy_edge(sim)
	front=minf(front,sim.player.pos.z)
	if sim.partner.local:front=minf(front,sim.ally.pos.z)
	for side in 2:
		var first:=side*2
		var rear:=first if posts[first]<posts[first+1] else first+1
		var next:=posts[rear]+2
		var lane:Array=lanes[side]
		if next>=lane.size() or lane[next][1]<maxf(front-13.5,enemy_z+SEPARATION):continue
		var lead:=rear^1
		if lane[posts[lead]][1]<front+9.:
			var moving:=0
			for j in range(lead*3,lead*3+3):
				var unit:=troops[j]
				if unit.hp>.0 and unit.pos.distance_squared_to(unit.post)>2.25:moving+=1
			if moving>=2:continue
		posts[rear]=next
		for j in range(rear*3,rear*3+3):_assign(troops[j],j,next)

# Find the safe edge of a nearby divider along the incoming bearing.
func shelter(sim,a:Dictionary,from:Vector3)->Vector3:
	var best:=9.
	var pick:=Vector3.INF
	var foot:=Vector2(a.pos.x,a.pos.z)
	for r:Rect2 in sim.space.low:
		var edge:=foot.clamp(r.position,r.end)
		if foot.distance_squared_to(edge)>72.25:continue
		var at:=Vector3(clampf(edge.x,r.position.x+.19,r.end.x-.19),.0,r.end.y+.94)
		if from.z>r.end.y:at.z=r.position.y-.94
		var distance:float=at.distance_to(a.pos)
		if distance>=best or at.z<enemy_z+SEPARATION or not sim.space.clear(at):continue
		if not sim.space.shield_from(from,at).is_finite() or not sim.space.can_run(a.pos,at):continue
		best=distance
		pick=at
	return pick

# The baked graph already knows all paths between obstacle corners.
# Only link either end of this hop to nearby visible corners. The full
# survey is the fallback when an endpoint lies on an empty apron.
func _waypoint(space,start:Vector3,end:Vector3)->Vector3:
	if space.can_run(start,end):return end
	var points:PackedVector3Array=space.corners
	var visible:=PackedInt32Array()
	var best:=INF
	var pick:=Vector3.INF
	for i in points.size():
		var c:=points[i]
		if c.distance_squared_to(end)<72. and space.can_run(c,end):visible.append(i)
	for i in points.size():
		var c:=points[i]
		var distance:=start.distance_to(c)
		if distance<.10 or distance+c.distance_to(end)>=best:continue
		if not space.can_run(start,c):continue
		if space.can_run(c,end):
			pick=c
			best=distance+c.distance_to(end)
			continue
		var cost:PackedFloat32Array=space.costs[i]
		for j in visible:
			var length:=distance+cost[j]+points[j].distance_to(end)
			if length<best:
				pick=c
				best=length
	return pick if pick.is_finite() else space.corner(start,end)

func walk(sim,troops:Array[Dictionary],a:Dictionary,dest:Vector3,dt:float)->void:
	var at:Vector3=a.pos
	var delta:=Vector3.ZERO
	var goal:Vector3=a.goal
	if at.distance_squared_to(dest)>.014 and _clock>a.depart:
		if not goal.is_finite() or dest.distance_squared_to(goal)>.09 or at.distance_squared_to(a.nav_point)<.004:
			a.goal=dest
			a.nav_point=_waypoint(sim.space,at,dest)
		var speed:=5.67+float(a.uid%5)*.21
		if at.z>front+14.:speed=7.58
		var pace:=minf(speed,a.vel.length()+dt*29.)
		delta=(a.nav_point-at).limit_length(dt*pace)
	# Neither player, nor the AI companion, ever receives a displacement.
	# Pass on the nearer shoulder even when the player stands dead ahead.
	var adjust:=Vector3.ZERO
	for p:Vector3 in [sim.player.pos,sim.ally.pos]:
		var away:=at-p
		if away.length_squared()>2.56:continue
		var tangent:=delta.normalized().cross(UP)
		if tangent.dot(away)<.0:tangent=-tangent
		if away.is_zero_approx():away=Vector3.RIGHT
		if delta.dot(away)<.0:adjust+=tangent*3.35
		adjust+=away.normalized()*5.9*(1.-smoothstep(.64,1.6,away.length()))
	for b in troops:
		if b.uid==a.uid or b.hp<=.0:continue
		var away:Vector3=at-b.pos
		if away.length_squared()>.92:continue
		adjust+=away.normalized()*3.8*(1.-smoothstep(.48,.96,away.length()))
	if not adjust.is_zero_approx():
		delta=(delta+adjust*dt).limit_length(7.6*dt)
		a.nav_left-=dt
		if a.nav_left<=.0:
			a.nav_left=.42
			if not sim.space.can_run(at,a.nav_point):a.goal=Vector3.INF
	# The shortest graph path around a wreck may briefly cross the line
	# even when the order itself is valid. Slide laterally at that point.
	delta.z=maxf(delta.z,enemy_z+SEPARATION-at.z)
	if delta.length_squared()>.0000004:
		a.pos=sim.space.slide(at,delta)
		if a.pos.z<enemy_z+SEPARATION-.0001:
			a.pos=at
			a.goal=Vector3.INF
		if a.pos.distance_squared_to(at+delta)>.00025:a.goal=Vector3.INF
	a.vel=(a.pos-at)/dt
