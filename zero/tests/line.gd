## Test-only keyboard replay. Uses game control keys for the two valid routes.
extends RefCounted
const Route=preload("res://crossing/roofs_path.gd")
const Roofs=preload("res://crossing/roofs.gd")
const Controller=preload("res://ui/input.gd")
# Surveyed aim points to describe a possible human line, never positions sent
# to the game. Steering is quantized to WASD at the chosen input sampling rate.
const TAKEOFF:=[.4,3.32,6.37,5.26,-2.72,-5.66,-7.6,-9.28,-8.37,-6.32,-.6,3.25,7.42,9.32,7.85,2.72,-.18,-4.89,-7.31,-7.85,-4.22,-1.72,.16,.18,0.,1.56,-1.07]
const LANDING:=[0.,1.7,4.9,7.33,3.7,-4.4,-7.28,-7.42,-9.5,-7.7,-4.6,1.40,4.58,9.35,9.23,4.41,.84,-1.76,-6.29,-8.74,-7.,-3.74,.0,.0,.0,2.,-.8]

var hold:=0.
var late:=0
var presses:=0
var fast:=false
var c:Controller
var g:Roofs
func _init(person:Controller,level:Roofs,shortcut:bool)->void:
	c=person;g=level;fast=shortcut
func key(code:int,on:bool)->void:
	var was_down:bool=c.keys.has(code) or c.active.has(code)
	if on==was_down:return
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=on
	c.feed(event)
	if on:presses+=1
func step(dt:float)->void:
	key(KEY_SHIFT,true)
	var id:=g.player.last_floor
	var next:=Route.next(id,fast)
	var deck:Route.Surface=g.route.pieces[id]
	var target:Route.Surface=g.route.pieces[next]
	var edge:=g.runner_pos.z-deck.front
	var dest:float=TAKEOFF[id]
	var press:=false
	var x:=g.runner_pos.x
	var cut:=next>24 or id>24
	if next>24:dest=LANDING[next]
	var ahead:=true
	if g.grounded:
		var gap:=deck.front-target.rear
		var offset:=absf(x-dest)
		if offset>edge*.67+.11 and edge<2.24:ahead=false
		var early:=clampf(1.66-.46*(gap-2.5)-.48*(target.top-deck.top),.81,1.6)
		if cut:early=.72 if id in [4,25] else .6
		if id==11:early=.74
		if edge<early and offset<.9 and id!=24:press=true
	else:
		# Digital steering can overshoot the jump line by a frame.
		if edge<0. and edge>-.76 and hold<=0. and g.velocity.y> -2.:
			press=true
			late+=1
		dest=LANDING[next]
		if id==25:dest=1.45
		if id==26:dest=-1.4
	var horizontal:=dest-x-g.velocity.x*(.112 if g.grounded else .19)
	if press:hold=.46
	key(KEY_W,ahead)
	key(KEY_A,horizontal<-.24)
	key(KEY_D,horizontal>.24)
	key(KEY_SPACE,hold>0.)
	hold-=dt
