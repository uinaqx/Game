## A 43-second take. Use the same key, button and relative-mouse events as the
## game. The targets only inform where to move the mouse. Neither ballistics,
## simulation time nor the camera are overridden by the recording.
extends RefCounted
const Face=preload("res://combat/range_targets.gd")
const DURATION:=1290
const START:=300
const STEP:=1./30.
const STILLS:=[6,25,39,49,63,81,94,109,136,153,166,185,202,222,241,265,280,
	311,334,383,440,523,559,582,635,697,725,754,784,819,882,913,968,
	1004,1038,1069,1102,1133,1164,1195,1212,1245,1273]
const PLATES:=[0,2,6,7,4,1,3,5,0,1,4,7,6,5,2,4,0,3,1,7,5,6,2,4,1,0,7,3,4,5,6,2,7,4,1,3]
var g
var trigger:=false
var raised:=false
var grip:=Vector2.ZERO
var n:=0
var fired:=0
var hits:=0
var selected:=-1
var log:=[]
var moving_hits:=0
var dry:=0
var aimed:=0
var head:=false
var events:={}

func _init(game:Node)->void:
	g=game
	g.practice_range()
	g.fight.sim.shot.connect(_shot)

func _shot(info:Dictionary)->void:
	var t:int=info.target
	fired+=1
	if info.manual:aimed+=1
	if t>=0:
		hits+=1
		if g.fight.sim.foes[t].moving:moving_hits+=1
	if g.fight.sim.player.ammo==0:dry+=1
	log.append([n,info.weapon,selected,"H" if head else "B",t,info.zone])
	var target=g.fight.sim.foes[selected]
	var point:Vector3=target.panel*(Face.HEAD_CENTER if head else Face.BODY_CENTER)
	var offset:Vector2=g.cam.unproject_position(point)-g.get_viewport().get_visible_rect().get_center()
	print("Shot ",n," ",selected," ",info.zone," err ",offset.snapped(Vector2.ONE*.01)," hit ",info.point.snapped(Vector3.ONE*.01)," desired ",point.snapped(Vector3.ONE*.01))

func key(code:int,on:bool)->void:
	var c=g.controls
	if (c.keys.has(code) or c.active.has(code))==on:return
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=on
	c.feed(e)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func button(b:int,on:bool)->void:
	if b==MOUSE_BUTTON_RIGHT:
		if raised==on:return
		raised=on
	else:
		if trigger==on:return
		trigger=on
	var e:=InputEventMouseButton.new()
	e.button_index=b
	e.pressed=on
	e.position=grip
	g.controls.feed(e)

func point(pos:Vector2,relative:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.position=pos
	e.relative=relative
	e.button_mask=MOUSE_BUTTON_MASK_RIGHT if raised else 0
	g.controls.feed(e)
	grip=pos

func track(id:int,high:bool=true,zoom:bool=true,force:float=1.)->void:
	var cam:Camera3D=g.cam
	var dim:=cam.get_viewport().get_visible_rect().size
	var target:Dictionary=g.fight.sim.foes[id]
	selected=id
	head=high
	var q:Vector3=target.panel*(Face.HEAD_CENTER if high else Face.BODY_CENTER)
	button(MOUSE_BUTTON_RIGHT,zoom)
	# Hip fire and ADS both use relative motion. Limit turn speed and leave
	# time for recoil and target movement between the sample and the shot.
	var v:Vector3=cam.to_local(q)
	var error:=Vector2(atan2(v.x,-v.z),atan2(-v.y,Vector2(v.x,v.z).length()))
	var rotation:Vector2=(error*force*.47).limit_length(.105*force)
	var angle:=atan(2.*tan(deg_to_rad(cam.fov)*.5)/720.)*1.68
	point(dim*.5,rotation/angle)

func practice()->void:
	if n<14:
		grip=g.get_viewport().get_visible_rect().get_center()
	elif n<64:
		track(0,n>=41)
	elif n<100:
		if n==64:tap(KEY_C)
		track(2,false)
	elif n<151:
		button(MOUSE_BUTTON_RIGHT,false)
		if n==108:tap(KEY_R)
		if n==127:tap(KEY_C)
	elif n<168:
		if n==151:tap(KEY_2)
		track(3,false,false)
	elif n<237:
		track(3 if n<197 else 7)
	else:
		button(MOUSE_BUTTON_RIGHT,false)
		if n==238:tap(KEY_3)
		if n==241:tap(KEY_SHIFT)
		if n>270:track(0,true,false)
	key(KEY_D,n>=236 and n<250)
	key(KEY_A,n>=256 and n<277)
	button(MOUSE_BUTTON_LEFT,n in [35,50,188,225] or n>=83 and n<97)

func challenge()->void:
	var at:=n-START
	if at==0:tap(KEY_E)
	if at>=900:
		button(MOUSE_BUTTON_LEFT,false)
		button(MOUSE_BUTTON_RIGHT,false)
		return
	var t:=at%25
	var i:=floori(at/25.)
	var id:int=PLATES[i]
	if t==0 and i in [4,11,18,24,30]:tap(KEY_C)
	if t==0 and i in [21,29]:tap(KEY_2 if i==21 else KEY_3)
	key(KEY_A,at>=204 and at<218 or at>=739 and at<748)
	key(KEY_D,at>=273 and at<287 or at>=809 and at<818)
	if t<=16:track(id,i%4!=1)
	button(MOUSE_BUTTON_LEFT,t==16)

func play(frame:int)->void:
	n=frame
	if n<START:practice()
	else:challenge()
	g.advance(STEP)
	var s=g.fight.sim
	var action:String=s.player.action
	events[action]=events.get(action,0)+1

func finish()->bool:
	var s=g.fight.sim
	print("Range take ",fired," rounds ",aimed," manual ",hits," hits ",moving_hits," moving ",dry," dry ",s.lap," ",events)
	print("Hits ",log)
	return s.lap.points>=190 and hits>=24 and moving_hits>=6 and dry>=1 and fired==aimed and s.remaining==0 and s.improved and g.shelf.range_best==s.lap.points
