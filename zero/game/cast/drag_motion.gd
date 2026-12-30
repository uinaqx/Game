## Both actors face -Z. The simulation supplies two roots, one lift weight
## and a shared distance clock. Sample the same shoulder frame on either
## side of the grip so pose order, quality and seeking cannot open a gap.
extends RefCounted

const GAP:=1.02
const CYCLE:=.88
const STANCE:=.603
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const FLAT:=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)

static func _body(lift:float,angle:float)->Transform3D:
	# First take the slack out of the vest, then lift at the hips. The
	# shoulders carry the walking rhythm. The pelvis follows half a beat later.
	var high:=smoothstep(.06,1.,lift)
	var bob:=-.011*lift*cos(2.*angle-1.17)
	var sway:=.017*lift*sin(angle-.87)
	var hip:=Vector3(sway,.178+.132*high+bob,.114*high-.009*lift*cos(2.*angle-.71))
	var lean:=-.789*lift-.017*lift*cos(2.*angle-.94)
	var twist:=Vector3(lean,.033*lift*sin(angle-.68),.024*lift*cos(angle))
	return Transform3D(FLAT*Basis.from_euler(twist),hip)

static func _dragged(m,lift:float,angle:float,body:Transform3D)->void:
	# The starting pose is the stock supine pose, including the hands.
	# Leave the pelvis on its back and hinge only the chest up to the grip.
	m.hip=body.origin
	m.chest=FLAT.inverse()*body.basis
	var late:=angle-.92
	m.head=m.chest*Basis.from_euler(Vector3(-.042-.134*lift+.027*lift*cos(2.*late),
		.199-.097*lift+.087*lift*sin(late),.041+.09*lift+.04*lift*cos(late)))
	for i in 2:
		var side:=2.*i-1.
		var swing:=sin(late+side*.42)
		# Open the boots under load. The heels stay on the ground and
		# the projection of each leg shortens as the pelvis comes up.
		var toe:=PI*.5-.349+lift*(.077*side+.055*swing)
		var sole:=.084*cos(toe)+.088*sin(toe)
		var x:=side*(.166+.037*lift)+.015*swing*lift
		var rest:float=m.feet[i].origin.distance_to(X*(side*.092))
		var length:=rest-lift*(.014+.008*side*swing)
		var h:float=sole-m.hip.y
		var width:float=x-m.hip.x-side*.092
		var reach:=-sqrt(maxf(.0,length*length-width*width-h*h))
		var boot:=Basis.from_euler(Vector3(toe,-side*(.52+.107*lift)+.06*swing*lift,.0))
		m.feet[i]=Transform3D(FLAT.inverse()*boot,FLAT.inverse()*Vector3(x-m.hip.x,h,reach))
		m.knees[i]=Vector3(side*(.195+.207*lift),0.,-1.)
		# A relaxed arm trails the shoulder. Place each wrist just above
		# the floor rather than letting its swing pull the fingers through it.
		var drop:=Vector3(side*(.131+.036*swing),.0,-.203+.066*cos(late+side))
		drop.y=-sqrt(.552*.552-drop.x*drop.x-drop.z*drop.z)
		var palm:=Basis.from_euler(Vector3(-1.211+.126*swing,-side*.19,-side*.74))
		var offset:=palm*Vector3(side*.034,.0,.077)
		var hang:=body*Vector3(.208*side,.465,.0)+drop-offset
		hang.y=maxf(.097,hang.y)
		var loose:=Transform3D(FLAT.inverse()*palm,FLAT.inverse()*(hang-m.hip))
		m.hands[i]=m.hands[i].interpolate_with(loose,lift)
		m.poles[i]=m.poles[i].lerp(Vector3(side*.65,.41,.075),lift)
		m.curls[i]=.212+lift*(.123+.039*swing)

static func _step(m,i:int,phase:float,bend:float,lift:float,power:float)->void:
	# Walking backwards, offload the forward boot, sweep it back and land
	# toe first. During stance z decreases one metre per metre of travel.
	var side:=2.*i-1.
	var q:=fposmod(phase+.5*(1-i),1.)
	var air:=maxf(.0,(q-STANCE)/(1.-STANCE))
	var rise:=sin(PI*air)
	var stroke:=CYCLE*(.5*STANCE-q+smoothstep(.0,1.,air))
	var pivot:=lerpf(-.19,.088,smoothstep(.2,.37,q)-smoothstep(.34,.61,air))
	var toe:=-.167*(1.-smoothstep(.0,.113,q))+.132*smoothstep(.422,STANCE,q)-.299*smoothstep(.04,.85,air)
	# Roll off the heel and on to the toe without skating the sole.
	# Step out around the helmet one foot at a time. The same path in
	# reverse narrows the stance after the shoulders return to the floor.
	var place:=smoothstep(.036,.409,m._a) if i==0 else smoothstep(.421,.964,m._a)
	var shuffle:=sin(PI*place)
	var pitch:=toe*lift*power
	var swivel:=Basis(UP,-side*lerpf(.14+.04*side,.209,place))
	var turn:=Basis(X,pitch)
	var anchor:=Vector3(.0,-.084,pivot)
	var roll:=swivel*(Z*pivot-turn*anchor)
	var width:=side*(.159+.067*place+.014*rise*lift+.023*shuffle)
	var stance:=Vector3(width,.0,lerpf(.104*side,stroke+.071,place))
	var foot:=stance+roll+UP*(.077*rise*rise*power*lift+.042*shuffle*shuffle)
	m.feet[i]=Transform3D(swivel*turn,foot-m.hip)
	m.knees[i]=Vector3(side*(.195+.836*bend-.59*lift),0.,-1.)

static func _drag(m,bend:float,grip:float,lift:float,angle:float,body:Transform3D)->void:
	var sway:=sin(angle-.72)*lift
	var bounce:=cos(2.*angle-.41)*lift
	var pull:=sin(lift*PI)
	m.hip=Vector3(.039*sway,.919-.404*bend+.207*lift-.019*bounce,.119*bend-.024*lift)
	m.pelvis=Basis.from_euler(Vector3(.0,-.086*sway,.041*sway))
	m.chest=Basis.from_euler(Vector3(-.115-.839*bend+.351*lift-.033*pull,-.182*(1.-bend)+.037*sway,-.043*sway))
	m.head=Basis.from_euler(Vector3(-.784*bend+.473*lift-.031*bounce,.136*sway-.084*pull,.029*sway))
	m.mood="stern"
	for i in 2:
		var side:=2.*i-1.
		_step(m,i,m._p,bend,lift,m.drag_step)
		# Fingers hook around the shoulder yokes, clear of the helmet.
		var yoke:=body*Vector3(.231*side,.511,-.074)-Z*GAP
		var hand:Vector3=m.hip+Vector3(.293*side,-.144,-.146)
		hand=hand.lerp(yoke,grip)+Vector3(side*.058,.085,-.042)*sin(PI*grip)
		var wrist:=Basis.from_euler(Vector3(-1.37+.343*grip+.234*lift,-side*.12,-side*(.431*grip-.03)))
		m.hands[i]=Transform3D(wrist,hand-m.hip)
		m.poles[i]=Vector3(side*(.61+.457*grip),-.79+.284*grip,.53-.193*grip)
		m.curls[i]=.43-.192*bend+.666*smoothstep(.273,.484,m._a)

static func sample(m)->void:
	var weight:=clampf(m._a,.0,1.)
	var lift:=smoothstep(.408,.973,weight)
	var angle:float=m._p*TAU
	var body:=_body(lift,angle)
	if m._action=="dragged":
		if lift>.0:_dragged(m,lift,angle,body)
	else:
		_drag(m,smoothstep(.0,.374,weight),smoothstep(.028,.397,weight),lift,angle,body)
