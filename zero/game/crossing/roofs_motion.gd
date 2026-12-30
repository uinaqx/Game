## Kinematic capsule for the player and the pursued guard. Integrate the same
## unrestricted two-axis input for every run, including the accessibility demo.
extends RefCounted
const Route=preload("res://crossing/roofs_path.gd")
const Gait=preload("res://cast/op_gait.gd")
const JOG:=5.62
const SPRINT:=8.08
const JUMP:=7.35
const G_UP:=19.05
const G_DOWN:=21.7
const G_TAP:=27.4
const AIR_TURN:=18.6
const COAST:=3.3
const MIN_RISE:=.074
const COYOTE:=.124
const BUFFER:=.157
const FOOT:=.146
const RADIUS:=.242
const HEIGHT:=1.59
const STEP:=.159
const MAX_FALL:=24.
const EPS:=.00001

var track:Route
var pos:=Vector3.ZERO
var velocity:=Vector3.ZERO
var face:=0.
var grounded:=false
var support:Route.Surface
var last_floor:=0
var checkpoint:=0
var best:=0.
var shortcuts:=0
var distance:=0.
var stride:=0.
var air:=0.
var landed:=0.
var launched:=false
var footstep:=false
var jumps:=0
var impact:=0.
var lock:=0.
var won:=false
var failed:=false
var mistakes:=0
var leave:=0.
var xz:=Vector2.ZERO
var run:=false
var held:=false
var buffer:=0.
var _coyote:=.0
var lift_time:=.0
var _step_len:=.0
var _takeoff:=Vector3.ZERO

func _init(layout:Route,deck:int=0):
	track=layout
	checkpoint=deck
	last_floor=deck
	respawn()

func respawn()->void:
	pos=track.start(checkpoint)
	support=track.pieces[checkpoint]
	velocity=Vector3.ZERO
	face=0.
	grounded=true
	held=false
	xz=Vector2.ZERO
	run=false
	landed=0.
	air=0.
	lock=0.
	_step_len=0.
	stride=0.
	lift_time=0.
	_coyote=COYOTE
	buffer=0.
	last_floor=checkpoint
	_takeoff=pos
	failed=false

func jump()->void:
	if lock<=0.:buffer=BUFFER

func steer(axis:Vector2,is_held:bool,is_running:bool)->void:
	xz=axis.limit_length()
	run=is_running
	if is_held and not held:jump()
	held=is_held

func _launch()->void:
	lift_time=0.
	air=0.
	_takeoff=pos
	velocity.y=JUMP
	_coyote=0.
	buffer=0.
	grounded=false
	support=null
	launched=true
	landed=0.
	jumps+=1

func _land(s:Route.Surface)->void:
	if not grounded:
		impact=maxf(0.,-velocity.y)
		leave=pos.distance_to(_takeoff)
		_step_len=Gait.landing(_step_len)
		if air>.108:landed=.166
	air=0.
	grounded=true
	pos.y=s.top
	velocity.y=0.
	_coyote=COYOTE
	support=s
	last_floor=s.id
	if s.id in Route.MERGE:
		shortcuts|=(1<<(s.id-25))
	if track.pieces[checkpoint].center.z>s.center.z:
		checkpoint=s.id
	best=maxf(best,-s.center.z)

func _unclip(s:Route.Surface)->void:
	if pos.y+HEIGHT<=s.bottom or pos.y>=s.top-.002:return
	if s.top-pos.y<=STEP and velocity.y<=0. and (grounded or _coyote>0.):return
	var foot:=Vector2(pos.x,pos.z)
	var edge:=Vector2(clampf(pos.x,s.x0,s.x1),clampf(pos.z,s.front,s.rear))
	if s.round_shape:
		var center:=Vector2(s.center.x,s.center.z)
		var direction:=center.direction_to(foot)
		if direction.length_squared()<EPS:direction=Vector2.LEFT
		edge=center+direction*s.width*.5
	var offset:=foot-edge
	var gap:=offset.length_squared()
	if gap>=RADIUS*RADIUS:return
	# Keep the normal geometrical at corners so sliding never adds energy.
	if gap<EPS:
		if s.supports(pos,0.):
			var d:=s.clearance(pos)
			if absf(d-(pos.x-s.x0))<EPS:offset=Vector2.LEFT
			elif absf(d-(s.x1-pos.x))<EPS:offset=Vector2.RIGHT
			elif absf(d-(pos.z-s.front))<EPS:offset=Vector2.UP
			else:offset=Vector2.DOWN
			edge=foot+offset*d
		else:return
	else:offset/=sqrt(gap)
	var outside:=edge+offset*RADIUS
	pos.x=outside.x
	pos.z=outside.y
	var towards:=offset.x*velocity.x+offset.y*velocity.z
	if towards<0.:
		velocity.x-=offset.x*towards
		velocity.z-=offset.y*towards

func _move(dt:float)->void:
	var dragging:bool=grounded and support and support.type==Route.HOIST
	if dragging:pos.x+=support.shift
	if buffer>0. and _coyote>0.:_launch()
	buffer=maxf(0.,buffer-dt)
	_coyote=maxf(0.,_coyote-dt)
	var horizontal:=Vector2(velocity.x,velocity.z)
	var target:=xz*(SPRINT if run else JOG)
	var push:float=40. if run else 35.
	if not grounded:
		# The runner can still turn around in mid-air, but cannot cancel
		# momentum in a single frame as if constrained to a preset arc.
		push=AIR_TURN if xz.length_squared()>.008 else COAST
	elif xz.length_squared()<=.008:push=42.
	elif xz.dot(horizontal)<0.:push=47.
	horizontal=horizontal.move_toward(target,push*dt)
	var travel:=horizontal.length()
	if travel>.33:
		var angle:=atan2(-horizontal.x,-horizontal.y)
		face=lerp_angle(face,angle,1.-exp(-dt*(18. if grounded else 11.)))
	velocity.x=horizontal.x
	velocity.z=horizontal.y
	var prior:=pos
	if not grounded:
		air+=dt
		var g:=G_DOWN
		if velocity.y>0.:
			if not held and lift_time>MIN_RISE:lift_time=1.
			g=G_TAP if lift_time>=1. else G_UP
			if lift_time<1.:lift_time+=dt
		velocity.y=maxf(-MAX_FALL,velocity.y-g*dt)
	pos+=velocity*dt
	var prox:=track.nearby(pos.z)
	# One substep covers at most 6.8 cm, well below the smallest collider.
	for s:Route.Surface in prox:
		if not s.supports(pos,RADIUS):continue
		if velocity.y<0. and prior.y>=s.top-.002:continue
		if velocity.y>0. and pos.y+HEIGHT>=s.bottom and prior.y+HEIGHT<=s.bottom and s.supports(pos,FOOT):
			pos.y=s.bottom-HEIGHT
			velocity.y=0.
			continue
		_unclip(s)
	var floor_s:Route.Surface=null
	if velocity.y<=0.:
		var top:=prior.y+(STEP if grounded else .003)
		for s:Route.Surface in prox:
			if not s.supports(pos,FOOT) or s.top>top:continue
			if pos.y>s.top+.002:continue
			if not floor_s or s.top>floor_s.top:floor_s=s
	if floor_s:
		var touchdown:=not grounded
		_land(floor_s)
		# Measure the displacement after collision, excluding hoist motion.
		# A landing consumes the impact itself, not a second footstep.
		var local:=(pos-prior).rotated(Vector3.UP,-face)
		var walked:=Vector2(local.x,local.z)/dt
		var previous:=floori(_step_len*2.)
		if not touchdown and walked.length_squared()>.19*.19:
			_step_len+=dt*Gait.cadence(walked)
		stride=fposmod(_step_len,1.)
		footstep=floori(_step_len*2.)!=previous
		if last_floor==Route.LAST and absf(pos.x)<1.66 and pos.z<=Route.FINISH.z+.29:
			won=true
	else:
		if grounded:
			air=0.
			_takeoff=prior
		grounded=false
		support=null
	distance+=Vector2(pos.x-prior.x,pos.z-prior.z).length()
	if pos.y<Route.FALL_Y:
		mistakes+=1
		lock=.36
		failed=true
		buffer=0.
		xz=Vector2.ZERO
		velocity=Vector3.ZERO

## Read-only ballistic preview. An in-place hop, a box, an earlier
## roof, and either fork are valid predictions. A roof is never picked
## in advance as a destination. The small air loop models free flight
## only: an intervening wall can interrupt it on the next real step.
func projection(dt:float,t:float,reference:Route.Surface)->Dictionary:
	var v:=Vector2(velocity.x,velocity.z)
	var h:=JUMP if grounded else velocity.y
	var target:=xz*(SPRINT if run else JOG)
	var acceleration:=(AIR_TURN if xz.length_squared()>.008 else COAST)*dt
	var height:=pos.y
	var at:=pos
	var hold:=.0 if grounded else lift_time
	var mark:={}
	var solids:=track.nearby(pos.z)
	var cell:=floori(pos.z/8.)
	for i in 156:
		var old:=height
		if h>.0:
			if not grounded and not held and hold>MIN_RISE:hold=1.
			h-=(G_TAP if hold>=1. else G_UP)*dt
			if hold<1.:hold+=dt
		else:h=maxf(-MAX_FALL,h-G_DOWN*dt)
		height+=h*dt
		v=v.move_toward(target,acceleration)
		at.x+=v.x*dt
		at.z+=v.y*dt
		if h>0.:continue
		if height<Route.FALL_Y:break
		if old>=reference.top and height<=reference.top:
			at.y=reference.top+.054
			mark={"point":at,"safe":false,"id":-1}
		var section:=floori(at.z/8.)
		if section!=cell:
			cell=section
			solids=track.nearby(at.z)
		for s:Route.Surface in solids:
			if s.top>old+.003 or s.top<height-.002:continue
			var local:=at
			if s.type==Route.HOIST:
				local.x-=s.x_at(t+dt*(i+1))-s.center.x
			if not s.supports(local,FOOT):continue
			at.y=s.top+.054
			return {"point":at,"safe":true,"id":s.id}
	return mark

func advance(dt:float)->void:
	landed=maxf(0.,landed-dt)
	impact=0.
	footstep=false
	launched=false
	if won:return
	if lock>0.:
		lock=maxf(0.,lock-dt)
		if lock<=0.:
			# A jump held through a fall is not a new button press.
			var down:=held
			respawn()
			held=down
		return
	_move(dt)
