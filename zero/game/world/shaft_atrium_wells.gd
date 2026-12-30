## The walking floor is cut by Location to the surveyed rectangles.
## Everything on this side of the rim is built in its real depth order.
extends RefCounted

const K=preload("res://world/fabric.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STEEL:="46524f"
const CONCRETE:="88887f"
const IRON:="343835"
const INK:="1b2221"
const RUST:="9f4236"
const ECRU:="dbd6bc"
const MILK:="ececd5"
const MINT:="add5be"
const SLATE:="626e65"
const BLACK:="111615"
const CHROME:="a4ada6"
const RED:="b84b37"
const DARK_RED:="652e27"
const STOP:="ee6246"
const SAGE:="41655a"
const TOP:=22.4
var k:K

func _fine()->void:k.layer=k.fine
func _far()->void:k.layer=k.background
func _near()->void:k.layer=k.structure

# Retain the visible faces of channels embedded into the masonry. The
# camera is always above a well, below a gantry and inside the perimeter.
func _channel(p:Vector3,size:Vector3,tint:String,kind:int=F.STEEL)->void:
	k.face(p+Z*size.z*.5,X*size.x,Y*size.y,tint,kind)
	for s:float in [-1.,1.]:
		k.face(p+X*(s*size.x*.5),-Z*(s*size.z),Y*size.y,tint,kind)

func _ledge(p:Vector3,size:Vector3,tint:String,up:float=1.,kind:int=F.STEEL)->void:
	k.face(p+Z*size.z*.5,X*size.x,Y*size.y,tint,kind)
	k.face(p+Y*(up*size.y*.5),X*size.x,-Z*(up*size.z),tint,kind)

# A far disc with its back against the machine housing.
func _disc(p:Vector3,r:float,sides:int,tint:String,kind:int=F.STEEL)->void:
	var prev:=X*r
	for i in sides:
		var next:=prev.rotated(Z,TAU/sides)
		k.tri(p,p+prev,p+next,tint,kind)
		prev=next

# Flush, chipped deck paint with the same depth as the floor markings
# on the first visit. The direction triangles point north (-Z) by default.
func _stripe(p:Vector3,w:float,d:float,color:String)->void:
	k.face(p+Y*.008,X*w,-Z*d,color,F.PAINT)

func _chevron(p:Vector3,w:float,color:String)->void:
	for side:float in [-1.,1.]:
		var v:Vector3=(X*side+Z*.55)*w
		var a:=p+Y*.012
		var b:=a+Z*(w*.28)
		var c:=b+v
		var d:=a+v
		if side<0.:
			k.tri(a,d,c,color,F.PAINT)
			k.tri(a,c,b,color,F.PAINT)
		else:
			k.tri(a,b,c,color,F.PAINT)
			k.tri(a,c,d,color,F.PAINT)

func _light(p:Vector3,span:float,color:String,glow:float=.0)->void:
	k.box(p,Vector3(span+.188,.257,.188),INK)
	k.face(p+Z*.096,X*span,Y*.126,color,F.LIT)
	if glow>.0:k.halo(p+Z*.155,color,glow)

func _sill(p:Vector3,w:float,h:float,d:float,tint:String)->void:
	k.box(p,Vector3(w,h,d),tint,F.ENAMEL)
	k.box(p+Vector3(.0,h*.5,d*.5-.013),Vector3(w,.043,.039),CHROME,F.INOX)

# Each safety gate has a fixed curb and a thick grab rail. The red
# return on the underside and the repeating service sockets are visible
# when looking into the void over a corner.
func _guard(w:float,id:int)->void:
	var count:=ceili(w/2.28)
	var pitch:=w/count
	var nose:=.086
	_near()
	k.box(Vector3(0.,.09,nose),Vector3(w,.18,.166),IRON,F.ENAMEL)
	k.box(Vector3(0.,.263,nose),Vector3(w,.166,.094),SLATE,F.STEEL)
	k.box(Vector3(.0,.965,nose),Vector3(w,.171,.145),RUST,F.ENAMEL)
	k.box(Vector3(.0,1.046,nose),Vector3(w,.035,.114),RED,F.ENAMEL)
	k.box(Vector3(.0,.815,nose),Vector3(w,.051,.083),INK)
	for i in count+1:
		var x:float=clampf(-.5*w+pitch*i,-.5*w+.089,.5*w-.089)
		_channel(Vector3(x,.578,nose),Vector3(.113,.943,.127),SLATE,F.ENAMEL)
		k.face(Vector3(x,.578,nose-.0635),-X*.113,Y*.943,SLATE,F.ENAMEL)
		k.box(Vector3(x,.2,nose),Vector3(.218,.38,.154),STEEL,F.ENAMEL)
		k.box(Vector3(x,.921,nose),Vector3(.168,.227,.161),DARK_RED)
		for sign_z:float in [-1.,1.]:
			var q:=Vector3(x,.485,nose+.066*sign_z)
			k.face(q,X*.064*sign_z,Y*.136,CHROME,F.INOX)
		_fine()
		# Most of each fixing sits inside the rail. The two exposed
		# screw heads are enough at this size, even from the bridge.
		for side:float in [-1.,1.]:
			for y in [.09,.291,.92]:
				var head:=Vector3(x,y,nose+side*(.086 if y<.16 else .081))
				k.face(head,X*.043*side,Y*.043,CHROME,F.INOX)
				k.face(head+Z*.002*side,X*.027*side,Y*.009,INK)
		_near()
	for i in count:
		var x:float=(float(i)+.5)*pitch-w*.5
		var p:=Vector3(x,.558,nose)
		# Armoured belt on alternating spans. The other spans have a
		# narrow slit over a punched metal skirt.
		var sealed:bool=(i+id)%3==1
		var mid:=p-Y*(.0 if sealed else .067)
		var height:=.479 if sealed else .34
		k.face(mid+Y*(height*.5),X*(pitch-.12),-Z*.051,STEEL)
		for s:float in [-1.,1.]:
			k.face(mid+Z*(s*.0255),X*((pitch-.12)*s),Y*height,STEEL,F.GRILLE)
			k.face(Vector3(x,.134,nose+s*.085),X*((pitch-.185)*s),Y*.043,INK,F.RUBBER)
			k.face(Vector3(x,.955,nose+s*.074),X*((pitch-.22)*s),Y*.039,ECRU,F.PAINT)
			if sealed:
				k.face(p+Z*(s*.029),X*(pitch*.78*s),Y*.292,"636157",F.ENAMEL)
				k.face(p+Z*(s*.033),X*(pitch*.62*s),Y*.159,ECRU,F.CAUTION)
			elif i==0 or i==count-1:
				k.face(p+Z*(s*.029)-Y*.08,X*(pitch*.58*s),Y*.213,INK)
				k.face(p+Z*(s*.034)-Y*.08,X*(pitch*.47*s),Y*.091,MINT,F.LIT)
			_fine()
			for dx in [-.33,.33]:
				k.face(p+Vector3(dx*pitch,-.105,s*.03),X*.039*s,Y*.038,CHROME)
			for n in 3:
				k.face(p+Vector3(-pitch*.23+.041*n,.189,s*.085),X*.021*s,Y*.031,CHROME,F.INOX)
			_near()
	_fine()
	for i in count:
		var mid:float=(i+.5)*pitch-w*.5
		for s:float in [-1.,1.]:
			k.face(Vector3(mid,.249,nose+s*.049),X*.102*s,Y*.118,IRON)
		k.box(Vector3(mid,.773,nose),Vector3(pitch-.113,.017,.078),CHROME,F.INOX)
	# Bedplates bridge the small expansion joint in the floor.
	for i in count+1:
		var x:float=-.5*w+pitch*i
		k.face(Vector3(x,.015,-.064),X*.24,-Z*.247,STEEL)
		for dx in [-.081,.081]:
			k.face(Vector3(x+dx,.017,-.132),X*.041,-Z*.041,CHROME,F.INOX)
			k.face(Vector3(x+dx,.019,-.132),X*.025,-Z*.009,INK)
	_near()

func _well_wall(w:float,id:int)->void:
	_far()
	k.face(Vector3(.0,-10.21,-.001),X*w,Y*20.42,"282d29",F.CAST)
	_ledge(Vector3(.0,-.29,-.012),Vector3(w,.574,.18),IRON)
	_ledge(Vector3(.0,-.11,.06),Vector3(w,.172,.095),INK)
	for s:float in [-1.,1.]:
		var x:=s*w*.366
		_channel(Vector3(x,-9.8,.174),Vector3(.389,19.6,.382),STEEL)
		k.face(Vector3(x,-9.8,.369),X*.186,Y*19.6,CHROME,F.INOX)
		_channel(Vector3(x+s*.373,-9.9,.113),Vector3(.127,19.8,.26),IRON)
	# Loading faces alternate with the guide walls. One continuous
	# ladder per shaft connects the inspection lights to the lower decks.
	if id%4==1:
		for s:float in [-1.,1.]:
			_channel(Vector3(.457*s,-9.917,.261),Vector3(.087,18.614,.122),"93754c")
		for i in 48:
			_ledge(Vector3(.0,-.911-.384*i,.307),Vector3(.926,.061,.116),CHROME)
			if i%9==0:
				for s:float in [-1.,1.]:
					_ledge(Vector3(.457*s,-.911-.384*i,.134),Vector3(.173,.134,.244),IRON)
	for level in 4:
		var h:=-2.47-level*4.26
		var lx:=w*.262*(-1. if level%2 else 1.)
		var tone:=RUST if level==0 else STEEL
		var lamp:String=[MILK,"b7cabb","8ca19b","637977"][level]
		_ledge(Vector3(.0,h-.52,.097),Vector3(w,.43,.264),tone)
		if id%2==0:
			k.face(Vector3(.0,h,.008),X*(w*.552),Y*2.31,"272d29",F.ROLLER)
			k.face(Vector3(.0,h+.72,.019),X*(w*.5),Y*.095,lamp,F.LIT)
			k.face(Vector3(lx,h,.024),X*.336,Y*.49,RUST,F.PAINT)
			k.face(Vector3(lx,h,.032),X*.209,Y*.14,STOP,F.LIT)
			if level<2:k.text("0"+str(level+2),Vector3(.0,h,.032),.56,CHROME,.76)
		else:
			for side:float in [-1.,1.]:
				var p:=Vector3(side*w*.18,h,.006)
				k.face(p,X*(w*.181),Y*2.433,STEEL,F.GRILLE)
				k.face(p+Z*.031+Y*.427,X*(w*.159),Y*.17,INK)
				k.face(p+Z*.035+Y*.427,X*(w*.137),Y*.092,lamp,F.LIT)
		_fine()
		for s:float in [-1.,1.]:
			_ledge(Vector3(s*w*.366,h,.422),Vector3(.46,.27,.228),INK)
			k.face(Vector3(s*w*.366,h,.54),X*.332,Y*.093,CHROME)
			k.face(Vector3(s*w*.226,h-1.42,.17),X*.062,Y*1.46,INK)
		_far()
	_guard(w,id)

func _well(r:Rect2,index:int)->void:
	var c:=r.get_center()
	k.push(Vector3(c.x,.0,c.y))
	_far()
	k.face(Vector3(.0,-20.,.0),X*r.size.x,-Z*r.size.y,BLACK,F.RUBBER)
	for edge in 4:
		var rot:=edge*PI*.5
		var width:float=r.size.x if edge%2==0 else r.size.y
		var depth:float=r.size.y if edge%2==0 else r.size.x
		k.push(-Z.rotated(Y,rot)*depth*.5,rot)
		_well_wall(width,edge+index)
		k.pop()
	_far()
	var h:float=[-12.52,-3.69,-6.3,-10.3][index]
	k.box(Vector3(.0,h-.28,.0),Vector3(5.68,.56,r.size.y-1.6),STEEL)
	k.face(Vector3(.0,h+.002,.0),X*5.16,-Z*(r.size.y-1.8),IRON,F.TILE)
	for side:float in [-1.,1.]:
		k.box(Vector3(side*2.71,h+.32,.0),Vector3(.093,.77,r.size.y-1.99),RUST)
		k.face(Vector3(side*2.4,h+.018,.0),X*.16,-Z*(r.size.y-2.2),MILK,F.LIT)
		if index!=0:
			for sz:float in [-1.,1.]:
				# The long lifts have the same axle centers as the short pair.
				var p:=Vector3(side*2.51,h+.25,sz*3.31)
				k.box(p,Vector3(.263,.55,.263),IRON)
				k.tube(p,p+Y*(12.021-h),.031,INK,5,F.RUBBER,false)
				k.box(p+Y*.227,Vector3(.22,.165,.154),RED,F.ENAMEL)
	if index==1:
		k.push(Vector3(.0,h,.0),PI*.5)
		_cargo(6.06,2.52,2.67,SLATE,"R2")
		k.pop()
	elif index==2:
		for side:float in [-1.,1.]:
			k.push(Vector3(side*1.34,h,.0),PI*.5)
			_cargo(6.06,2.35,2.39,SAGE,"K-07")
			k.pop()
	_near()
	k.pop()

func _cargo(w:float,d:float,h:float,tone:String,serial:String)->void:
	k.box(Vector3(.0,h*.5,.0),Vector3(w-.06,h-.12,d-.08),tone,F.RIB)
	for sx:float in [-1.,1.]:
		for sz:float in [-1.,1.]:
			k.box(Vector3(sx*(w*.5-.071),h*.5,sz*(d*.5-.071)),Vector3(.148,h,.152),STEEL)
		for y:float in [.095,h-.095]:
			k.box(Vector3(.0,y,sx*(d*.5-.038)),Vector3(w,.191,.097),IRON)
			k.box(Vector3(sx*(w*.5-.062),y,.0),Vector3(.114,.191,d),IRON)
		k.push(Vector3(.0,.0,sx*d*.5),.0 if sx>0. else PI)
		k.face(Vector3(.0,h*.53,.005),X*(w*.72),Y*(h*.56),tone,F.ENAMEL)
		k.text(serial,Vector3(-w*.098,h*.59,.016),.51,ECRU,w*.38)
		k.face(Vector3(.0,h*.33,.018),X*(w*.56),Y*.11,ECRU,F.PAINT)
		k.pop()
		k.push(Vector3(sx*(w*.5),.0,.0),sx*PI*.5)
		k.face(Vector3(.0,h*.5,.0),X*(d-.25),Y*(h-.28),tone,F.ENAMEL)
		for i in 4:
			var x:float=(i-1.5)*d*.194
			k.box(Vector3(x,h*.5,.04),Vector3(.046,h-.21,.055),CHROME)
			k.face(Vector3(x,h*.33,.087),X*.163,Y*.057,INK)
		k.pop()

func _bridge()->void:
	# A surviving pair of rails continues into the old quay's service line.
	# Leave the middle unpainted and keep the scale marks physically flat.
	_near()
	for s:float in [-1.,1.]:
		_stripe(Vector3(s*1.43,.0,-17.5),.129,23.6,RUST)
		_stripe(Vector3(s*1.16,.0,-17.5),.22,23.37,IRON)
		_stripe(Vector3(s*1.16,.009,-17.5),.084,23.22,CHROME)
		for z in [-5.69,-15.87,-18.15,-29.32]:
			_stripe(Vector3(s*5.19,.0,z),7.04,.145,ECRU)
			_stripe(Vector3(s*5.19,.002,z-.21),7.14,.038,RUST)
		for i in 6:
			var z:float=-6.5-i*4.272
			k.face(Vector3(s*1.43,.023,z),X*.086,-Z*.202,MINT,F.LIT)
		_fine()
		for i in 48:
			var z:float=-6.12-i*.484
			k.box(Vector3(s*1.17,.014,z),Vector3(.291,.029,.074),INK)
			k.box(Vector3(s*1.17,.031,z),Vector3(.164,.027,.082),CHROME)
		_near()
	for z in [-4.87,-13.07,-21.42,-28.17]:
		_chevron(Vector3(.0,.01,z),.514,ECRU)
		_chevron(Vector3(.0,.01,z-.52),.514,ECRU)
	for z in [-5.57,-15.82,-18.22,-29.43]:
		k.face(Vector3(.0,.012,z),X*2.108,-Z*.184,STEEL,F.GRILLE)
		_fine()
		for i in 19:k.face(Vector3((i-9)*.108,.018,z),X*.04,-Z*.172,INK)
		_near()
	for x in [-11.93,11.93]:
		_stripe(Vector3(x,.0,-17.48),.136,35.85,ECRU)
		_stripe(Vector3(x+.243,.0,-17.48),.069,35.85,STEEL)
		for z in [-3.95,-7.63,-17.22,-30.38,-34.3]:
			_chevron(Vector3(x-.74,.01,z),.447,ECRU)
	# Keep the door swing clear in front of the north air lock.
	_stripe(Vector3(-6.36,.0,-37.96),.15,8.55,MINT)
	_stripe(Vector3(-2.63,.0,-37.96),.15,8.55,MINT)
	for z in [-36.42,-40.26]:_chevron(Vector3(-4.55,.01,z),.56,ECRU)
