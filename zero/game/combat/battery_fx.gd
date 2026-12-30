## One transient world-space draw for fuses, tracers, ropes and the
## current detonation envelopes. Reuse the stage's depth-tested atlas.
extends "res://combat/impact_marks.gd"
const Flight=preload("res://combat/specialists.gd")
const ORANGE:=Color("ff5c2e")
const WHITE:=Color("fff8da")
const CHAR:=Color("1e1c1a")
const SMOKE:=Color("71665d")
const FLAME:=Color("ff9c32")
const FACE:=Vector3.FORWARD

func egress(hand:Vector3,waist:Vector3,perch:Vector3,edge:Vector3)->void:
	var eye:=perch+edge*.52+UP*2.602
	var foot:=waist+Vector3.DOWN*.84+edge*.058
	for link in [[eye,hand],[hand,waist],[waist,foot]]:
		var a:Vector3=link[0]
		var b:Vector3=link[1]
		_segment(a,b,.041,CHAR)
		_segment(a,b,.018,Color("bfa678"))
	_segment(hand,hand+hand.direction_to(eye)*.093,.044,FLAME)

func _segment(a:Vector3,b:Vector3,width:float,hue:Color,fade:float=-1.)->void:
	var side:=(_camera-a).cross(b-a).normalized()*(width*.5)
	_quad(a-side,a+side,b-side,b+side,hue,Batch.SOLID,fade)

func _threat(target:Vector3,radius:float,left:float)->void:
	var floor_pos:=target.slide(UP)+UP*FLOOR
	var level:=1.-smoothstep(.0,1.55,left)
	_arc(floor_pos,FACE,radius,.0,TAU,ORANGE,level,level,true)
	var ratio:=clampf(left/1.32,.0,1.)
	var length:=radius*(.086+.91*ratio)
	for i in 4:
		var dir:=FACE.rotated(UP,i*PI*.5)
		var cross:=dir.cross(UP)
		var center:=floor_pos+dir*length
		for s:float in [-1.,1.]:
			_bar(center,center+dir*.131+cross*.149*s,.055,Color(WHITE,.87))
		_bar(floor_pos+dir*(radius-.18),floor_pos+dir*radius,.074,WHITE)

func charge(f:Dictionary,hand:Vector3)->void:
	var order:Array=f.get("salvo",[])
	var i:int=f.get("volley",0)
	if i>=order.size():return
	var shell:Dictionary=order[i]
	var warm:float=(1.-f.phase)*(f.release if i==0 else Flight.GAP)
	_threat(shell.target,shell.radius,shell.left+warm)
	if shell.kind=="grenade" and f.phase<=.136:return
	var size:=clampf(.34+.016*_camera.distance_to(hand),.34,1.16)
	var spot:=hand.move_toward(_camera,.081)
	if shell.kind=="rocket":
		_laser(hand,shell.target,.049,Color(ORANGE,.7))
		size*=1.57
		spot=hand.move_toward(_camera,.16)
		_sprite(spot,size*1.35,size*.13,Batch.GLINT,Color(ORANGE,.56))
	_sprite(spot,size,size,Batch.GLOW,Color(ORANGE,.97))
	_sprite(spot,size*.21,size*.21,Batch.CORE,HEAT)

func flight(shell:Dictionary,t:float)->void:
	_threat(shell.target,shell.radius,shell.left)
	var rocket:bool=shell.kind=="rocket"
	var point:Vector3=shell.pos
	var glow:=clampf(.45+.023*_camera.distance_to(point),.42,1.25)
	var corner:=point.move_toward(_camera,.14 if rocket else .069)
	_sprite(corner,glow,glow,Batch.GLOW,Color(ORANGE,.74))
	_sprite(corner,glow*.25,glow*.25,Batch.CORE,ORANGE)
	_sprite(corner,glow*.095,glow*.095,Batch.CORE,HEAT)
	if rocket:
		var jet:Vector3=point-shell.dir*.29
		var length:float=minf(1.21,t*shell.start.distance_to(shell.target))
		_segment(jet,jet-shell.dir*length,.169,Color(FLAME,.95),.0)
		_segment(jet,jet-shell.dir*length*.73,.094,WHITE,.0)
		_sprite(jet,.98,.97,Batch.GLOW,Color(FLAME,.91))
		if not _low and not _reduced:
			for i in 16:
				var w:=float(i)/16.
				var at:Vector3=shell.start.lerp(jet,w)
				_sprite(at+UP*.13*(1.-w),.66-.34*w,.56-.25*w,Batch.VAPOUR,Color(Color.LIGHT_GRAY,.25*w))
	elif shell.left>.32:
		# The fade samples the same parabola even if a frame was skipped.
		var last:=point
		for i in (5 if _low else 10):
			var s:=float(i+1)/(5. if _low else 10.)
			var next:=Flight._arc(shell.start,shell.target,shell.rise,maxf(.0,t-.483*s))
			_segment(last,next,.046*(1.-.63*s),Color(ORANGE,.9*(1.-s)))
			if not _low:_segment(last,next,.017,Color(WHITE,.86*(1.-s)))
			if next==shell.start:break
			last=next
	else:
		_sprite(corner,.53,.112,Batch.GLINT,HEAT)

func _puff(center:Vector3,w:float,h:float,id:int,angle:float,hue:Color)->void:
	var x:=(_right*cos(angle)+_up*sin(angle))*.5*w
	var y:=(_up*cos(angle)-_right*sin(angle))*.5*h
	_quad(center-x+y,center+x+y,center-x-y,center+x-y,hue,id)

func blast(at:Vector3,radius:float,hue:Color,age:float)->void:
	var power:=clampf(radius/2.3,.73,1.25)
	var heat:=1.-smoothstep(.026,.333,age)
	var grow:=1.-pow(1.-clampf(age/.28,.0,1.),3.)
	var lift:=at+UP*.159
	var gain:=.52 if _reduced else 1.
	if heat>.0:
		var glare:=power*(2.6+grow*2.1)
		_sprite(lift,glare,glare,Batch.GLOW,Color(hue,heat*gain))
		if not _reduced:_sprite(lift,glare*1.02,glare*.24,Batch.GLINT,Color(HEAT,.94*heat*heat))
		var last:=FACE
		var n:=16 if _low else 32
		var r:=radius*(.19+grow*.81)
		for i in n:
			var next:=FACE.rotated(UP,TAU*(i+1)/n)
			var p:=at.slide(UP)+UP*.054
			_quad(p+last*r,p+next*r,p+last*r*.63,p+next*r*.63,Color(hue,heat*.58*gain),Batch.SOLID,.0)
			last=next
	# Ring of dust, rolling soot column, then a brief white core. Stagger
	# birth and rise to keep repeated throws from reading as a flat flash.
	for i in (6 if _low else 13):
		var angle:=2.39996*i+at.z*.214
		var ray:=FACE.rotated(UP,angle)
		var phase:=fposmod(i*.61803,.97)
		var t:=clampf((age-.11*phase)/.947,.0,1.)
		var spread:=.13+sqrt(t)
		var cloud:=lift+ray*spread*(.76+.66*phase)*power+UP*t*(.53+1.36*(1.-phase))
		var size:=power*(1.15+.91*phase)*spread
		var soot:=CHAR.lerp(SMOKE,.36+.62*phase).lerp(hue,heat*.5)
		var opacity:=smoothstep(.0,.078,t)*(1.-smoothstep(.2,.94,t))*.73
		_puff(cloud,size,size,Batch.SMOKE,angle+t*1.4,Color(soot,opacity*gain))
		if heat>.0:
			var tail:=lift+ray*(.17+.88*phase)*grow*power
			var rise:=UP*(.24+.91*(1.-phase))*grow*power
			var tone:=ORANGE.lerp(HEAT,heat*.15+phase*.28)
			var height:float=power*(.64+grow*1.58)*(1.-phase*.54)
			_puff(tail+rise*.69+UP*.214,height*.831,height,Batch.FLAME,ray.x*.97,Color(tone,heat*gain*.92))
	if heat>.0:
		var fire:=power*(.84+1.6*grow)
		_sprite(lift+UP*.45,fire,fire*.685,Batch.CORE,Color(HEAT,heat*gain*.72))
		_sprite(lift+UP*.167,fire*.66,fire*.31,Batch.CORE,Color(WHITE,heat*gain))
	if age>.56 or _reduced:return
	for i in (11 if _low else 33):
		var angle:=2.39996*i+at.x
		var axis:=FACE.rotated(UP,angle)
		var speed:=2.63+fposmod(i*2.714,7.47)
		var force:=(axis*speed+UP*(1.53+fposmod(i*3.05,5.83)))*power
		var span:=.258+fposmod(i*.311,.293)
		if age>=span:continue
		var point:=lift+force*(age/(1.+age*1.87))-UP*age*age*4.91
		var tail:=point-(force/(1.+age*1.87)-UP*age*9.81)*.051
		_segment(point,tail,.017,Color(HEAT,1.-age/span),.0)
		_sprite(point,.065,.065,Batch.CORE,Color(HEAT,1.-age/span))

func finish()->void:
	if _in_batch:_geometry.surface_end()
	visible=_in_batch
