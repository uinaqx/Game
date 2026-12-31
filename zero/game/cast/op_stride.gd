## Retarget the measured run in the actor's -Z frame. This class owns no
## gameplay position, collision shape, vertical velocity or attack clock.
extends RefCounted

const Run=preload("res://cast/op_run.gd")
const Gait=preload("res://cast/op_gait.gd")
const ANKLE:=.084
const TOE:=-.190
const HEEL:=.088
const CMU_STANCE:=.295
const UP:=Vector3.UP
const RIGHT:=Vector3.RIGHT

var planted:Array[bool]=[false,false]
var moving:=false
var _walk_power:=.0
var _stance:=.0
var _phase:=[.0,.0]
var _angle:=[.0,.0]
var _yaw:=[.0,.0]
var _root:=Transform3D.IDENTITY
var _dt:=-1.
var _bound:=[false,false]
var _base:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
var _tail:=[Vector3.ZERO,Vector3.ZERO]
var _twist:=[.0,.0]
var _lift_time:=[.0,.0]
var _last_phase:=[.0,.0]
var _last_root:=Transform3D.IDENTITY
var _stop_origin:=Vector3.ZERO
var _released:=[false,false]
var _was_moving:=false
var _last_foot:=[Vector3.ZERO,Vector3.ZERO]
var _last_hip:=Vector3.ZERO
var _root_yaw:=.0
var _turn_rate:=.0
var _stationary:=false
var _flat_yaw:=[.0,.0]
var _pivoting:=-1
var _turn_start:=.0
var _turn_phase:=.0
var _bank:=.0
var _speed:=.0
var _run_mix:=.0
var _sprint_mix:=.0
var _travel:=Vector2.ZERO
var _segment:=0
var _fraction:=.0

func reset()->void:
	moving=false
	planted.fill(false)
	_bound.fill(false)
	_tail.fill(Vector3.ZERO)
	_twist.fill(.0)
	_lift_time.fill(.0)
	_speed=.0
	_bank=.0
	_turn_rate=.0
	_travel=Vector2.ZERO
	_was_moving=false
	_stationary=false
	_pivoting=-1
	_released.fill(false)

func step(frame:Transform3D,dt:float)->void:
	_root=frame
	_dt=dt
	_was_moving=moving
	var yaw:=frame.basis.get_euler().y
	if dt<=.0 or frame.origin.distance_squared_to(_last_root.origin)>1.96:
		reset()
	else:
		_turn_rate=wrapf(yaw-_root_yaw,-PI,PI)/dt
		_bank=lerpf(_bank,clampf(.046*_turn_rate,-.197,.197),1.-exp(-dt*11.))
	if _was_moving:_stop_origin=_last_root.origin
	_root_yaw=yaw
	_last_root=frame

func brake_shift()->Vector3:
	# Residual translation below the walking threshold still matters
	# during the first stationary frame of a stop or direction reversal.
	var delta:=_stop_origin-_root.origin
	delta.y=.0
	if delta.length_squared()>.0049:return Vector3.ZERO
	return _root.basis.inverse()*delta

func _seek(phase:float)->void:
	var t:=fposmod(phase,1.)*Run.SAMPLES.size()
	_segment=floori(t)
	_fraction=t-_segment

func _curve(k:int)->Vector3:
	var n:=Run.SAMPLES.size()
	var a:Vector3=Run.SAMPLES[_segment][k]
	return a.cubic_interpolate(Run.SAMPLES[(_segment+1)%n][k],
		Run.SAMPLES[(_segment+n-1)%n][k],Run.SAMPLES[(_segment+2)%n][k],_fraction)

static func _pivot(tilt:float)->Vector3:
	return Vector3(0.,-ANKLE,TOE if tilt<.0 else HEEL)

static func _sole(tilt:float)->float:
	return ANKLE*cos(tilt)+maxf(HEEL*sin(tilt),TOE*sin(tilt))

static func _roll(tilt:float)->Vector3:
	# Rotate the ankle around the heel on entry and the toe on exit. The
	# intervening flat part of stance makes the change of pivot continuous.
	var pivot:=_pivot(tilt)
	return Vector3(0.,0.,pivot.z)-Basis(RIGHT,tilt)*pivot

func _leg(m,i:int,direction:Vector2,distance:float,run:float,sprint:float,low:float)->void:
	var s:=float(i*2-1)
	var q:float=_phase[i]
	var side:=absf(direction.x)
	var front:=maxf(.0,-direction.y)
	var back:=maxf(.0,direction.y)
	var axis:=Vector3(direction.x,0.,direction.y)
	var span:=distance*_stance
	var reach:=span*lerpf(.485,.251,front*run*(1.-.49*side))
	var width:=lerpf(.104,.056,run)+.04*low+.036*back+.023*side
	# Open the lane by the actual sideways excursion. A post-hoc clamp on
	# the planted foot would cause a visible skid near the centreline.
	width+=absf(direction.x)*(span-reach if direction.x*s>0. else reach)
	var lane:=Vector3(s*width,.0,s*(.074*side+.094*low))
	var yaw:=-s*(.062+.097*low+.073*side)-direction.x*.365
	var swivel:=Basis(UP,yaw)
	var u:=q/_stance
	var land:=(front*.177*(1.-run)-back*.183)*_walk_power
	var drive:=(-front*(.675+.216*run+.146*sprint)+back*.173)*_walk_power
	drive*=1.-.36*side
	var p:=land*(1.-smoothstep(.0,.205,u))
	var start:=lerpf(.626,.37,run)
	p+=drive*pow(clampf((u-start)/(1.-start),0.,1.),1.76)
	var goal:=lane+axis*(reach-distance*q)+swivel*_roll(p)
	var knee:=Vector3(.048*s+direction.x*.48,0,-1.)
	planted[i]=q<_stance
	if not planted[i]:
		var df:=q-_stance
		var swing:=df/(1.-_stance)
		# Walk and shuffle follow a cubic arc with matching velocities at
		# toe-off and landing. Contact buffers also guide the captured leg.
		var horiz:=lerpf(reach-span,reach,smoothstep(.0,1.,swing))
		var soften:=lerpf(.271,.071,side)
		var leave:=distance*df*exp(-distance*df/soften)*(1.-smoothstep(.0,.52,swing))
		var arrive:=distance*(1.-q)*exp(-distance*(1.-q)/soften)*smoothstep(.48,1.,swing)
		horiz+=arrive-leave
		var lift:=sin(PI*swing)
		var h:=(.064+.137*run-.062*low*run-.034*side)*lift*_walk_power*smoothstep(.0,.057,df)
		var extend:=drive*(1.+1.76*leave/(span*(1.-start)))
		p=lerpf(extend,land,smoothstep(.02,.74,swing))
		var sole:=lane+axis*horiz+swivel*_roll(p)+UP*h
		var blend:=run*front*(1.-side*.83)*smoothstep(.0,.034+.078*sprint+.064*(1.-run),df)*(1.-smoothstep(.887,1.,q))
		goal=sole
		if blend>.0:
			# Quicker runs release earlier. Sample the measured flexion and
			# heel recovery, lining up mid-flight and the next contact in time.
			var pc:=q+(CMU_STANCE-_stance)*(1.-smoothstep(.0,.285,df))
			_seek(pc)
			var upper:=_curve(6).normalized()
			var shank:=_curve(7).normalized()
			var hinge:=shank.cross(upper)
			var side_bend:=clampf(hinge.z/maxf(.17,hinge.x),-.191,.191)
			var free:Vector3=m.hip+m.pelvis*Vector3(.092*s,0,0)
			var delta:=.448*upper+.442*shank
			free+=Vector3(delta.x*s,delta.y,delta.z)
			free.x=s*maxf(.066,s*free.x)
			var tilt:=clampf(_curve(1).x+.365,-2.03,.131)
			# The runner wears a long, rigid boot. Measure clearance at the
			# lowest end, keeping airtime even when the toe passes the vertical.
			free.y=maxf(free.y,_sole(tilt)+.022*lift)
			free.y+=sprint*(.121*lift+.042*sin(TAU*swing))
			free.z*=1.+.085*sprint
			p=lerpf(p,tilt,blend)
			goal=sole.lerp(free,blend)
			goal.y=maxf(_sole(p),goal.y)
			knee=knee.lerp(Vector3(s*side_bend,0.,-1.),blend)
	_angle[i]=p
	_yaw[i]=yaw
	m.feet[i]=Transform3D(swivel*Basis(RIGHT,p),goal-m.hip)
	m.knees[i]=knee

func _arm(m,i:int,direction:Vector2,run:float,sprint:float)->void:
	_seek(_phase[i])
	var s:=float(i*2-1)
	var carry:bool=i==1 and m._weapon=="knife"
	# The original upper and lower arm directions define both the wrist
	# position and the elbow plane. They already oppose the same-side knee.
	var up:=_curve(4)
	var fore:=_curve(5)
	var front:=maxf(.0,-direction.y)
	var walk:=cos(TAU*(_phase[i]-.018))*_walk_power
	var walk_u:=Vector3(.123,-1.,-.051-direction.y*.323*walk)
	var walk_f:=Vector3(-.065,-.94,-.298-direction.y*.263*walk)
	var amount:=run*(.33+.67*front)
	up=walk_u.lerp(up,amount)
	fore=walk_f.lerp(fore,amount)
	var power:=(fore.y+.24)*sprint
	up.x=s*(up.x+.063+.027*float(carry))
	fore.x=s*(fore.x+.028+.042*float(carry))
	up=up.normalized().rotated(RIGHT,power*.261)
	fore=fore.normalized().rotated(RIGHT,power*.173+.092*sprint)
	swing_arm(m,i,up,fore,.6 if carry else .173,1. if carry else .365+.275*run)

func swing_arm(m,i:int,up:Vector3,fore:Vector3,roll:float,curl:float)->void:
	var s:=float(i*2-1)
	var shoulder:Vector3=m.chest*Vector3(.208*s,.465,0)
	var wrist:=shoulder+.308*up+.264*fore
	# A forward-pointing thumb at rest continues smoothly past vertical.
	var z:=-fore
	var y:=z.cross(RIGHT).normalized()
	var palm:=Basis(y.cross(z),y,z)*Basis(Vector3.BACK,-s*roll)
	var hand:=wrist-palm*Vector3(s*.034,0,.077)
	m.poles[i]=up
	m._pose(i,hand,palm,curl)

## Retarget the captured right forearm to a two-handed chest carry. Both
## hands ride one rigid receiver. Wrist travel lags the shoulder turn by
## about 30 ms and cushions the impact of the lead boot on landing.
func _sprint(m,direction:Vector2,trunk:Vector3,look:Vector3)->void:
	var front:=maxf(.0,-direction.y)
	var side:=direction.x
	var drive:=smoothstep(1.25,5.8,_speed)
	var power:=drive*(.69+.31*front)
	var lean:=lerpf(-.152,trunk.x-.129,front*drive)
	var twist:=-.117+trunk.y*power*(1.26-.55*absf(side))-.155*side
	var bank:=trunk.z*power*1.35-.129*side+_bank*.91
	m.chest=Basis.from_euler(Vector3(lean,twist,bank))
	m.head=Basis.from_euler(Vector3(m._pitch-.074+look.x*.87,look.y*.56-.092*side,look.z*.68+_bank*.25))
	_seek(_phase[1]-.048)
	var arm:=_curve(5)
	var swing:=clampf((arm.y+.17)*1.79,-1.,1.)*power
	var rise:float=(.931-m.hip.y)*.42
	var long_gun:bool=m._weapon=="rifle"
	var weight:=.71 if m._model in ["lmg","sniper"] else 1.
	var frame:=Basis.from_euler(Vector3(lean,twist*.84,bank*.77))
	var offset:Vector3
	var tilt:Vector3
	if long_gun:
		offset=Vector3(.089-.083*swing*weight,.463+rise+.039*swing,-.371-.018*swing)
		tilt=Vector3(-.198-.079*swing*weight,1.288+.238*swing*weight,-.231+.118*swing)
	else:
		offset=Vector3(.034-.065*swing,.455+rise+.042*swing,-.393-.036*swing)
		tilt=Vector3(-.231-.128*swing,.421+.167*swing,-.154+.08*swing)
	m._brace(Transform3D(frame*Basis.from_euler(tilt),frame*offset))
	m.poles[1]=Vector3(.66-.059*swing,-.86,.66)
	m.poles[0]=Vector3(-.48-.074*swing,-.97,.37)

func _upper(m,direction:Vector2,run:float,sprint:float,trunk:Vector3,look:Vector3)->void:
	var depth:=-direction.y
	var front:=maxf(.0,depth)
	var side:=direction.x
	var lean:=lerpf(-.079,trunk.x,run)*front-.086*(1.-front)-.095*sprint
	var yaw:=trunk.y*(.62+.38*run)*depth-side*.134
	var roll:=trunk.z*(.57+.43*run)-.082*side+_bank*run
	var carry:bool=m._action=="carry" and m._weapon in ["rifle","pistol"]
	var running:bool=m._action=="sprint" and m._weapon in ["rifle","pistol"]
	if running:
		_sprint(m,direction,trunk,look)
	elif carry:
		# Follow the shoulders with a delay in the wrists. Cushion the
		# bounce of the weapon as the hips rise between foot contacts.
		var power:=_walk_power*(.39+.61*run)
		var sway:=power*trunk.y
		var lift:float=power*(.931-m.hip.y)
		var hand:Transform3D=m.hands[1]
		var rifle:bool=m._weapon=="rifle"
		var tuck:=power*(.75+.25*sprint)
		hand.origin+=Vector3(.113*sway,.24*lift+.014*tuck,.084*sway-.059*tuck)
		hand.basis=Basis.from_euler(Vector3(.29*lift+.24*look.x,.284*sway,.43*roll))*hand.basis
		hand.basis*=Basis.from_euler((Vector3(.135,.344,-.125) if rifle else Vector3(.042,.101,-.06))*tuck)
		m._brace(hand)
		yaw=.59*yaw-.102
	elif m._weapon=="rifle":
		# The fore-end and main grip move as one rigid transform.
		m._fire(.24,.0,.0)
		var drift:=Transform3D(Basis.from_euler(Vector3(look.x*.32,trunk.y*.22,roll*.39)),
			Vector3(.045*trunk.y,-.123*(m.hip.y-.932),.008*trunk.y))
		for i in 2:m.hands[i]=drift*m.hands[i]
		yaw=.59*yaw-.102
	if not running:
		m.chest=Basis.from_euler(Vector3(lean,yaw,roll))
		m.head=Basis.from_euler(Vector3(m._pitch-.023+look.x*.84,look.y*.61-side*.077,look.z*.74+_bank*.26))
	if m._weapon=="rifle" or carry or running:
		# Bring both grips in together just before the support elbow
		# straightens. This applies to any travel and lean direction.
		var shoulder:Vector3=m.chest*Vector3(-.208,.465,0.)
		var extension:Vector3=m.hands[0]*Vector3(-.034,0.,.077)-shoulder
		var pull:=extension.limit_length(.566)-extension
		for hand in 2:m.hands[hand].origin+=pull
		return
	_arm(m,0,direction,run,sprint)
	if m._weapon=="pistol":
		m.poles[1]=Vector3(.263,-.817,.764)
		var grip:=Vector3(.245+.016*trunk.y,.225+.118*trunk.y,-.448+.132*trunk.y)
		if m.shield:grip+=Vector3(.065,.0,.119)
		m._pose(1,grip,Basis.from_euler(Vector3(-.132+trunk.y*.27,.026,-.154)),1.)
	else:_arm(m,1,direction,run,sprint)

func pace(m,velocity:Vector2,cycle:float,upper:bool)->void:
	var speed:=velocity.length()
	if speed<.065:return
	moving=true
	var direction:=velocity/speed
	if _dt>.0 and _was_moving:
		# Inertial heading is visual only. A braked reversal first folds
		# the stride before opening the new lane, without delaying input.
		var follow:=1.-exp(-_dt*26.)
		speed=lerpf(_speed,speed,follow)
		direction=Vector2.from_angle(lerp_angle(_travel.angle(),direction.angle(),follow))
	_speed=speed
	_travel=direction
	var distance:float=speed/(maxf(.1,Gait.cadence(direction*speed))*m.character_scale)
	var run:=smoothstep(1.48,3.23,speed)
	var sprint:=smoothstep(4.02,8.08,speed)*maxf(.0,-direction.y)
	if _dt>.0 and _was_moving:
		run=move_toward(_run_mix,run,6.92*_dt)
		sprint=move_toward(_sprint_mix,sprint,6.68*_dt)
	_run_mix=run
	_sprint_mix=sprint
	var side:=absf(direction.x)
	var back:=maxf(.0,direction.y)
	var low:=clampf((.905-m.hip.y)/.217,.0,1.) if m._action in ["guard","cover"] else .0
	_walk_power=smoothstep(.0,1.27,speed)
	var span:=lerpf(.835,.798+.043*sprint,run)-.464*side-.187*back-.132*low
	_stance=minf(lerpf(.603,.364,run),maxf(.316,span)/distance)
	_phase[0]=fposmod(cycle,1.)
	_phase[1]=fposmod(cycle+.5,1.)
	_seek(_phase[1])
	var pelvis:=_curve(0)
	var waist:=_curve(1)
	var chest:=_curve(2)
	var gaze:=_curve(3)
	var walk:=TAU*cycle
	var sway:=lerpf(-.026*cos(walk-1.15)*_walk_power,pelvis.x,run)
	var h:=lerpf(.923-.021*cos(2.*walk-.314)*_walk_power,.939-.014*sprint+.812*(pelvis.y-.944),run)
	h-=(.063*side+.037*back)*_walk_power
	if low>.0:h=lerpf(h,m.hip.y+.24*(pelvis.y-.944),low)
	h-=.073*m.compression
	m.hip=Vector3(sway,h,pelvis.z*run)
	m.pelvis=Basis.from_euler(Vector3(.0,waist.y*.77-direction.x*.288*_walk_power,waist.z*.74))
	for i in 2:_leg(m,i,direction,distance,run,sprint,low)
	if upper:_upper(m,direction,run,sprint,chest,gaze)

func _plant(m,i:int)->void:
	# A transient speed change may lengthen the nominal support window.
	# Once a foot lifts, it must finish its swing before planting again.
	var q:float=_phase[i]
	if not _was_moving or q<_last_phase[i]-.1:
		_bound[i]=_stationary
		_released[i]=false
		_twist[i]=.0
		_tail[i]=Vector3.ZERO
		_lift_time[i]=.0
	_last_phase[i]=q
	if not planted[i]:_released[i]=true
	var target:Vector3=m.hip+m.feet[i].origin
	if not _released[i]:
		var swivel:=Basis(UP,_yaw[i])
		var lift:=_roll(_angle[i])
		var sole:=target-swivel*lift
		sole.y=.0
		if not _bound[i]:
			_base[i]=_root*Transform3D(swivel,sole)
			_bound[i]=true
		# Store a flat footprint. Resolve pitch from this same frame every
		# tick so the heel can rise on a stationary toe through a turn.
		var flat:Transform3D=_root.affine_inverse()*_base[i]
		flat.origin.y=.0
		var at:=flat*lift
		var socket:Vector3=m.hip+m.pelvis*Vector3((i*2-1)*.092,0,0)
		var reach:=Vector2(at.x-socket.x,at.z-socket.z)
		var turn:=wrapf(flat.basis.get_euler().y-_yaw[i],-PI,PI)
		if reach.length_squared()<.348 and absf(turn)<1.12 and at.x*(i*2-1)>-.054:
			_tail[i]=at-target
			_tail[i].y=.0
			_twist[i]=turn
			m.feet[i]=Transform3D(flat.basis*Basis(RIGHT,_angle[i]),at-m.hip)
			return
		_released[i]=true
	planted[i]=false
	# Lift away from the actual, turned footprint. In particular, do not
	# snap the ankle to the nominal yaw on the first airborne frame.
	if _bound[i]:
		var flat:Transform3D=_root.affine_inverse()*_base[i]
		_tail[i]=flat*_roll(_angle[i])-target
		_tail[i].y=.0
		_twist[i]=wrapf(flat.basis.get_euler().y-_yaw[i],-PI,PI)
		_bound[i]=false
		_lift_time[i]=.0
	var fade:=1.-smoothstep(.0,.086,_lift_time[i])
	_lift_time[i]+=_dt
	target+=_tail[i]*fade
	if _was_moving:
		var last:Vector3=_last_foot[i]
		target=last.move_toward(target,_dt*maxf(4.8,_speed*1.34))
	var clearance:=.021*smoothstep(.0,.054,_lift_time[i])*(1.-smoothstep(.867,1.,q))
	target.y=maxf(_sole(_angle[i])+clearance,target.y)
	m.feet[i].basis=Basis(UP,_yaw[i]+_twist[i]*fade)*Basis(RIGHT,_angle[i])
	m.feet[i].origin=target-m.hip

func _turn_in_place(m)->void:
	# Keep a standing shooter planted. Once the trunk turns beyond a
	# comfortable twist, unload one foot, pivot and bring the other around.
	if not _stationary:
		_flat_yaw.fill(_root_yaw)
		_stationary=true
		_pivoting=-1
		return
	var l:=wrapf(_root_yaw-_flat_yaw[0],-PI,PI)
	var r:=wrapf(_root_yaw-_flat_yaw[1],-PI,PI)
	if _pivoting<0 and maxf(absf(l),absf(r))>.242:
		_pivoting=0 if absf(l)>absf(r) or (is_equal_approx(l,r) and l>.0) else 1
		_turn_start=_flat_yaw[_pivoting]
		_turn_phase=.0
	if _pivoting>=0:
		_turn_phase=minf(1.,_turn_phase+_dt*clampf(6.3+1.21*absf(_turn_rate),6.3,18.))
		_flat_yaw[_pivoting]=lerp_angle(_turn_start,_root_yaw,smoothstep(.0,1.,_turn_phase))
		m.feet[_pivoting].origin.y+=.061*sin(PI*_turn_phase)
		if _turn_phase>=1.:_pivoting=-1
	var twist:=.0
	for i in 2:
		var lag:=clampf(wrapf(_flat_yaw[i]-_root_yaw,-PI,PI),-.75,.75)
		var foot:Transform3D=m.feet[i]
		var yaw:=Basis(UP,lag)
		m.feet[i]=Transform3D(yaw*foot.basis,yaw*(foot.origin+m.hip)-m.hip)
		m.knees[i]=yaw*m.knees[i]
		twist+=lag
	m.pelvis=Basis(UP,twist*.34)

func finish(m)->void:
	if _dt>=.0:
		if moving:
			if _was_moving:m.hip=_last_hip.move_toward(m.hip,_dt*1.83)
			for i in 2:_plant(m,i)
			_stationary=false
		else:
			_tail.fill(Vector3.ZERO)
			_bound.fill(false)
			if m._action in ["carry","idle","stand","aim","shoot","reload","guard","hesitate"]:
				_turn_in_place(m)
				for i in 2:
					var at:Vector3=m.hip+m.feet[i].origin
					at.y=.0
					_base[i]=_root*Transform3D(Basis(UP,m.feet[i].basis.get_euler().y),at)
			else:_stationary=false
		# Slerping ankles during a transition can push the sole just past
		# the floor even when the two source poses are both clear.
		if moving or _stationary or m._action in ["jump","fall","land","slide"]:
			for i in 2:
				var b:Basis=m.feet[i].basis
				var ground:=ANKLE*b.y.y+.053*absf(b.x.y)+maxf(-TOE*b.z.y,-HEEL*b.z.y)
				m.feet[i].origin.y=maxf(m.feet[i].origin.y,ground-m.hip.y)
	if not moving:return
	if _dt<.0:
		# A direct seek does not inherit anchors, but a timed frame after
		# the seek must be able to continue from the displayed footprint.
		for i in 2:
			_last_phase[i]=_phase[i]
			_bound[i]=planted[i]
			if planted[i]:
				var swivel:=Basis(UP,_yaw[i])
				var sole:Vector3=m.hip+m.feet[i].origin-swivel*_roll(_angle[i])
				_base[i]=_root*Transform3D(swivel,sole)
	# Limit the pelvis before solving either leg. Clamping the IK reach
	# afterwards would lift the support foot away from the floor.
	var drop:=.0
	var correction:=Vector2.ZERO
	for i in 2:
		var q:float=_phase[i]
		var pressure:=maxf(1.-smoothstep(_stance,_stance+.03,q),smoothstep(.954,1.,q))
		var d:Vector3=m.feet[i].origin-m.pelvis*Vector3((2*i-1)*.092,0,0)
		var limit:=sqrt(maxf(.01,.8883*.8883-d.x*d.x-d.z*d.z))
		var margin:=limit+d.y
		correction[i]=.5*(sqrt(margin*margin+.000015)-margin)
		drop=maxf(drop,pressure*correction[i])
	m.hip.y-=drop
	# During swing shorten only the airborne leg. This avoids a one-frame
	# knee snap at full extension and a second dip in the centre of mass.
	for i in 2:m.feet[i].origin.y+=maxf(drop,correction[i])
	_last_hip=m.hip
	for i in 2:_last_foot[i]=m.hip+m.feet[i].origin
