## Each contact is projected from the same moving XZ path as the player.
## A rocket flies to its locked impact point. Splash tests positions at
## detonation, so a manoeuvring launch can leave the centre of a blast.
extends RefCounted
const Arsenal=preload("res://combat/arsenal.gd")
const Channel=preload("res://crossing/skiff_harbor.gd")
const Effects=preload("res://crossing/deck_fx.gd")
const Mount=preload("res://crossing/heavy_kit.gd")
const MG_TIME:=.094
const REARM:=2.85
const RADIUS:=8.6
const Y=Vector3.UP
const Z=Vector3.BACK
const CREW:=["shore","launch","tank"]
const PLAN:=[
	[686.,-12.1,0],[690.,-12.1,0],[699.,6.6,1],
	[727.,11.3,2],[748.,-5.5,1],[762.,-12.3,0],[766.,-12.3,0],
	[792.,11.3,2],[812.,-6.7,1],[841.,6.4,1],
	[865.,-11.2,0],[869.,-11.2,0],[889.,6.1,1],[911.,-10.2,2],
	[943.,5.5,1],[967.,11.1,0],[971.,11.1,0],[999.,-6.1,1],
	[1025.,10.55,2],[1058.,-5.7,1],[1079.,11.2,0],[1083.,11.2,0],
	[1101.,-10.67,2]]
var units:Array[Dictionary]=[]
var traces:Array[Dictionary]=[]
var bursts:Array[Dictionary]=[]
var shells:Array[Dictionary]=[]
var bearing:=.0
var elevation:=.0
var camera_origin:=Vector3.ZERO
var pivot:=Vector3.ZERO
var aim:=Vector3.FORWARD
var muzzle:=Vector3.ZERO
var forward:=Vector3.FORWARD
var yaw:=.0
var cd:=.0
var rapid:=.0
var continuous:=false
var flash:=.0
var hit:=.0
var kill:=.0
var tap:=false
var rocket:=false
var hurt:=Vector3.INF
var shots:=0
var fired_rockets:=0
var spent:=0.
var aperture:=.0
var _last_hit:=-1
var _alert:=.0
# Age each impulse independently. A switch back to the belt cannot cancel
# a launcher recovery, and a graphics-tier change preserves both clocks.
var mg_age:=1.
var rocket_age:=1.
var bore:=Basis.IDENTITY
var _target:=-1
var _timing:=.0

func install(g)->void:
	for i in PLAN.size():
		var p:Array=PLAN[i]
		var kind:int=p[2]
		var hp:float=[45.,145.,255.][kind]
		# The subgrade has two actual fired positions on the same apron.
		var floor_height:float=[1.96,.0,2.39][kind]
		var box:Vector3=[Vector3(.736,1.11,.665),Vector3(1.62,1.347,3.12),Vector3(1.923,1.56,3.08)][kind]
		var row:={"id":i,"kind":kind,"s":float(p[0]),"x":float(p[1]),"pos":Vector3.ZERO,
			"aim":Vector3.ZERO,"foot":floor_height,"base":float(p[0]),"pos_x":float(p[1]),
			"rot":.0,"hp":hp,"max":hp,"ext":box,"wait":1.25+(i%3)*.283,"flash":.0,"hurt":.0,
			"age":.0,"dead":.0,"align":.0,"served":false,"on":false,"volley":0,"next":.0,
			"damage_age":1.,"trail":1.,"trail_start":1.}
		units.append(row)
		_locate(g,row,.0)

func _locate(g,u:Dictionary,dt:float)->void:
	var advance:float=u.s-g.course
	if advance>133. or advance< -39.:
		u.on=false
		return
	u.on=true
	if u.hp<=0.:
		u.dead+=dt
		return
	var p:=Vector3.ZERO
	if u.kind==1:
		var t:float=maxf(.0,(g.course+75.-u.base)/11.)
		# Fast patrol craft run in the same direction, then peel seaward.
		u.s=u.base+minf(28.,t*2.953)
		u.x=u.pos_x+1.71*sin(t*1.68+u.id)
		u.rot=Channel.heading(u.s)-.31*cos(t*1.68+u.id)
		p=Channel.path(u.s,u.x,.061*sin(g.clock*3.71+u.id))
	else:
		p=Channel.path(u.s,u.x,u.foot)
		u.rot=atan2(p.x-camera_origin.x,p.z-camera_origin.z)
	u.pos=p
	u.aim=p+Y*float([1.15,1.18,1.48][u.kind])
	u.flash=maxf(.0,u.flash-dt)
	u.hurt=maxf(.0,u.hurt-dt)
	u.damage_age+=dt
	u.trail=lerpf(u.trail_start,u.hp/u.max,smoothstep(.18,.58,u.damage_age))

func swap(g)->void:
	continuous=false
	rocket=not rocket
	tap=false
	g.cue.emit("switch",.94,.863 if rocket else 1.13)

func lock_camera(g)->void:
	bearing=.0
	elevation=.012
	_view(g)

func _view(g)->void:
	var anchor:=Channel.path(g.course,g.x,.0)
	var angle:=Channel.heading(g.course)
	forward=Vector3.FORWARD.rotated(Y,angle)
	pivot=anchor+Y*(2.112+.024*sin(g.clock*2.43))-Vector3.BACK.rotated(Y,angle)*2.237
	# Track the bend a short way down the channel. Mouse bearing is additive,
	# independent of shoulder zoom or whether the trigger is held.
	var track:=Channel.path(g.course+34.,.0)-anchor
	yaw=atan2(-track.x,-track.z)+bearing
	aim=Vector3(.0,sin(elevation),-cos(elevation)).rotated(Y,yaw)
	var right:=aim.cross(Y).normalized()
	camera_origin=pivot+Y*(.827-g.zoom*.062)-aim*(1.635-.514*g.zoom)
	# Correct for the displacement between the eyepiece and barrel.
	var objective:=camera_origin+aim*39.
	var offset:=right*Mount.ROCKET_TIP.x if rocket else Vector3.ZERO
	bore=Basis.looking_at(objective-pivot-offset,Y)
	muzzle=pivot+bore*(Mount.ROCKET_TIP if rocket else Mount.BARREL_TIP)

func _trace()->Dictionary:
	# Test oriented contact volumes. A water hit is resolved at the same
	# sea plane the hull rides, including shots which skip below a target.
	var dist:=minf(114.,-camera_origin.y/aim.y) if aim.y<-.001 else 114.
	var victim:=-1
	var terrain:=false
	for u in units:
		if not u.on or u.hp<=0.:continue
		var inv:=Basis(Y,-u.rot)
		var a:Vector3=inv*(camera_origin-u.aim)
		var v:Vector3=inv*aim
		var h:Vector3=u.ext
		var strike=AABB(-h,h*2.).intersects_ray(a,v)
		if strike!=null and strike.distance_to(a)<dist:
			dist=strike.distance_to(a)
			victim=u.id
	# Limit fire to the plotted harbour, preventing shots through a bend.
	for k in range(1,ceili(dist/1.6)):
		var t:=k*1.6
		var p:=camera_origin+aim*t
		var s:float=-p.z
		var half_width:=13.89 if s<829. else 13.32
		var side:=absf(p.x-Channel.center(s))*cos(Channel.heading(s))
		if side>half_width and p.y<12.0 or p.y>12.58 and s>829.:
			dist=t;victim=-1;terrain=true;break
	return {"at":camera_origin+aim*dist,"id":victim,"solid":terrain}

func _explosion(g,at:Vector3,scale:float)->void:
	bursts.append({"at":at,"age":.0,"life":1.25,"scale":scale,"spray":false})
	g.cue.emit("blast",.87*scale,.875+.18*scale)

func _damage(g,u:Dictionary,amount:float)->void:
	if u.hp<=0.:return
	u.damage_age=.0
	u.trail_start=u.trail
	u.hp=maxf(0.,u.hp-amount)
	u.hurt=.136
	_last_hit=u.id
	hit=.135
	if u.hp<=0.:
		g.score+=1
		u.align=.0
		u.flash=.0
		kill=.29
		if u.kind>0:_explosion(g,u.aim,.834)
		else:g.cue.emit("softplate",.73,.963)
	elif u.kind>0:g.cue.emit("hardplate",.44,1.09)

func detonate(g,at:Vector3,direct:int)->void:
	_explosion(g,at,1.09)
	for u in units:
		if not u.on or u.hp<=0.:continue
		var d:float=u.aim.distance_to(at)
		if d>RADIUS and u.id!=direct:continue
		var strength:=1. if direct==u.id else 1.-smoothstep(1.,RADIUS,d)*.91
		_damage(g,u,u.hp if Arsenal.one_shot else strength*float([111.,276.,324.][u.kind]))

func _fire(g)->void:
	var info:=_trace()
	var end:Vector3=info.at
	var victim:int=info.id
	shots+=1
	if rocket:
		cd=REARM
		fired_rockets+=1
		g.cue.emit("launch",.97,.924)
		g.cue.emit("wind",.45,1.458)
		rocket_age=.0
		flash=.155
		shells.append({"from":muzzle,"at":end,"id":victim,"t":.0,"time":maxf(.082,muzzle.distance_to(end)/119.)})
	else:
		rapid+=MG_TIME
		g.cue.emit("deckshot",1.,1.)
		mg_age=.0
		flash=.069
		traces.append({"a":muzzle,"b":end,"age":.0,"enemy":false,"heavy":false})
		if victim>=0:
			var u:Dictionary=units[victim]
			_damage(g,u,u.hp if Arsenal.one_shot else float([27.,22.,7.8][u.kind])*Arsenal.PLAYER_HIT)
		elif end.y<=.17:
			bursts.append({"at":end,"age":.0,"life":.49,"scale":.41,"spray":true})
			g.cue.emit("splash",.314,.94)
		elif info.solid:
			bursts.append({"at":end,"age":.0,"life":.18,"scale":.192,"spray":false})

# Use the harbour spline for both directions of fire. A boat rotating
# into a bend can lose its shot even after a burst has begun.
static func clear_channel(a:Vector3,b:Vector3)->bool:
	var count:=ceili(a.distance_to(b)/1.6)
	for i in range(1,count):
		var p:=a.lerp(b,float(i)/count)
		var s:=-p.z
		var side:=absf(p.x-Channel.center(s))*cos(Channel.heading(s))
		if side>(13.89 if s<829. else 13.32) or p.y>12.58 and s>829.:return false
	return true

func _discharge(g,u:Dictionary)->void:
	var tank:bool=u.kind==2
	var pos:=Effects.muzzle_point(u,g.clock)
	var end:Vector3=pivot-Y*.456
	var miss:bool=u.id%4==0 and not u.served and not tank
	if tank:
		# Fire at the approaching bow. After release the gunner cannot
		# change the impact point, even if the shooter is destroyed.
		var travel:=clampf(pos.distance_to(end)/127.,.13,.45)
		end+=forward*g.speed*travel
		if not clear_channel(pos,end):return
		traces.append({"a":pos,"b":end,"age":.0,"enemy":true,"heavy":true,"duration":travel})
		u.flash=.11
		g.cue.emit("blast",.68,1.14)
		return
	if miss:end+=Vector3(3.3,.0,3.3)
	if not clear_channel(pos,end):return
	u.flash=.06
	if u.volley in [1,3]:
		traces.append({"a":pos,"b":end,"age":.0,"enemy":true,"heavy":false})
	g.cue.emit("inbound_l" if u.x<0 else "inbound_r",.41,1.08+.026*u.volley)
	if not miss:
		hurt=pos
		var round_damage:=1.56 if u.kind==0 else 2.45
		g.damage(round_damage*float([.71,1.,1.23][g.difficulty]))

func _respond(g,u:Dictionary,dt:float)->void:
	var d:float=u.s-g.course
	var reach:float=[54.,61.,74.][u.kind]
	if d>reach or d<4. or u.hp<=.0:
		u.align=.0
		u.volley=0
		return
	u.age+=dt
	if u.volley>0:
		u.next-=dt
		if u.next>.0:return
		u.volley+=1
	elif u.align>.0:
		u.align=maxf(.0,u.align-dt)
		if u.align>.0:return
		u.volley=1
		u.next=.0
	else:
		if _alert<=.0:
			u.wait-=dt
			if u.wait<=.0:
				u.align=.76 if u.kind==2 else .48
				_alert=.261
		return
	_discharge(g,u)
	if u.kind==2 or u.volley>=3:
		u.volley=0
		u.served=true
		u.wait=float([1.85,2.,2.45][u.kind])
	else:u.next+=.115 if u.kind==0 else .102

func _resolve_shells(g)->void:
	for i in range(traces.size()-1,-1,-1):
		var t:=traces[i]
		if not t.heavy or t.age<t.duration:continue
		traces.remove_at(i)
		_explosion(g,t.b,.47)
		if pivot.distance_squared_to(t.b)<8.6:
			hurt=t.a
			g.damage(15.5*float([.71,1.,1.23][g.difficulty]))

func settle(dt:float)->void:
	flash=maxf(.0,flash-dt)
	hit=maxf(.0,hit-dt)
	kill=maxf(.0,kill-dt)
	rapid=maxf(-.2 if continuous else .0,rapid-dt)
	cd=maxf(.0,cd-dt)
	mg_age=minf(1.,mg_age+dt)
	rocket_age=minf(1.,rocket_age+dt)
	_alert=maxf(.0,_alert-dt)
	for i in range(traces.size()-1,-1,-1):
		traces[i].age+=dt
		if traces[i].age>.147 and not traces[i].heavy:traces.remove_at(i)
	for i in range(bursts.size()-1,-1,-1):
		bursts[i].age+=dt
		if bursts[i].age>bursts[i].life:bursts.remove_at(i)

func drive(g,dt:float,delta:Vector2,trigger:bool)->void:
	var sensitivity:float=.00231*(1.-g.zoom*.54)
	bearing=clampf(bearing-delta.x*sensitivity,-1.55,1.55)
	elevation=clampf(elevation-delta.y*sensitivity,-.58,.463)
	settle(dt)
	_view(g)
	_resolve_shells(g)
	for u in units:_locate(g,u,dt)
	if rocket:
		if (tap or trigger) and cd<=.0:_fire(g)
	elif trigger or tap:
		# Carry overshoot forward across 30/45/60 Hz frame boundaries.
		# The recording has a real report every 94 ms.
		if not continuous:rapid=maxf(.0,rapid)
		while rapid<=.000001:_fire(g)
	else:rapid=maxf(.0,rapid)
	continuous=trigger and not rocket and rapid>.0
	tap=false
	_advance_rockets(g,dt)
	for u in units:
		if u.on:_respond(g,u,dt)

# Opt-in demonstration only. No assisted turning or fire on normal runs.
func assist(g)->bool:
	var best:=INF
	var marked:Dictionary={}
	for u in units:
		if not u.on or u.hp<=0.:continue
		var gap:float=u.s-g.course
		if gap<7.1 or gap>69.:continue
		var weight:=gap-9.*float(u.kind==2)
		if weight<best:best=weight;marked=u
	if marked.is_empty():return false
	var dir:Vector3=camera_origin.direction_to(marked.aim)
	var base:=yaw-bearing
	bearing=clampf(wrapf(atan2(-dir.x,-dir.z)-base,-PI,PI),-1.55,1.55)
	elevation=asin(clampf(dir.y,-.56,.42))
	var want:bool=cd<=0. and marked.kind>0
	if want!=rocket:swap(g)
	return true

func _advance_rockets(g,dt:float)->void:
	for i in range(shells.size()-1,-1,-1):
		var r:Dictionary=shells[i]
		r.t+=dt
		if r.t>=r.time:
			detonate(g,r.at,r.id)
			shells.remove_at(i)

# Fire ceases at the first mooring. Shots already in flight still land.
func dock(g,dt:float)->void:
	settle(dt)
	_resolve_shells(g)
	for u in units:
		if u.on:
			_locate(g,u,dt)
			u.align=.0
	_advance_rockets(g,dt)
