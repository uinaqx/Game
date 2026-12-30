## Recesses behind the perimeter glass. In the local frame +Z points
## into the playable hall, Y=0 is the sill. All surfaces stay in Fabric's
## existing opaque batches, including the dark returns behind the jambs.
extends RefCounted
const K=preload("res://world/fabric.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const RIM:="36413e"
const RUBBER:="1c2625"
const ALLOY:="9aa49e"
const LID:="87443c"
const LINEN:="d6d7c8"

static func interior(k:K,w:float,h:float,d:float,wall:String,floor_color:String)->void:
	# The apron overlaps the opening by 5 cm so a grazing camera cannot
	# see the sky at a joint. Nothing outside the room has to render.
	var near:=.05
	var back:=-d
	var mid:=Z*(near+back)*.5
	k.face(Y*h*.5+Z*back,X*(w+.02),Y*(h+.02),wall,F.TILE)
	k.face(mid,X*(w+.02),-Z*(d+near),floor_color,F.RUBBER)
	k.face(mid+Y*h,X*(w+.02),Z*(d+near),RIM,F.GRILLE)
	for s:float in [-1.,1.]:
		k.face(mid+X*s*w*.5+Y*h*.5,Z*s*(d+near),Y*h,wall,F.CAST)

static func sash(k:K,w:float,h:float,n:int,trim:String,seal:String)->void:
	for dy:float in [.0,h]:
		k.box(Y*dy,Vector3(w+.14,.116,.246),trim,F.ENAMEL)
	for i in n+1:
		var x:=w*(float(i)/n-.5)
		k.box(X*x+Y*h*.5,Vector3(.092,h,.163),RUBBER,F.ENAMEL)
		k.face(X*x+Y*h*.5+Z*.084,X*.058,Y*h,ALLOY,F.INOX)
	# Low contrast safety film catches the light below the sight line.
	k.face(Y*h*.19+Z*.014,X*w,Y*(h*.26),seal,F.GLASS)
	k.face(Y*h*.34+Z*.015,X*w,Y*.038,LINEN,F.FAIR)
	k.face(Y*h*.37+Z*.012,X*w,Y*.015,seal,F.ENAMEL)

static func strip(k:K,p:Vector3,width:float,tint:String)->void:
	k.box(p,Vector3(width,.159,.386),RIM,F.ENAMEL)
	k.face(p-Y*.083,X*(width-.107),Z*.321,tint,F.LIT)
	k.face(p-Y*.042+Z*.197,X*(width-.111),Y*.053,tint,F.LIT)

# A particular consignment can be followed from the transfer bench to
# the sample reader. Burgundy lid, rubber skid and a vertical paper seal.
static func transit_case(k:K,p:Vector3,yaw:float,sealed:bool)->void:
	k.push(p,yaw)
	k.box(Y*.253,Vector3(.822,.49,.579),LINEN,F.FAIR)
	k.box(Y*.048,Vector3(.858,.096,.61),RUBBER,F.RUBBER)
	k.box(Y*.537,Vector3(.871,.128,.619),LID,F.FAIR)
	k.face(Y*.285+Z*.293,X*.603,Y*.201,RIM,F.ENAMEL)
	k.face(Y*.287+Z*.296,X*.538,Y*.152,"627875",F.GLASS)
	k.face(Y*.305+Z*.301,X*.536,Y*.026,LINEN,F.FAIR)
	for s:float in [-1.,1.]:
		k.face(X*s*.333+Y*.464+Z*.317,X*.091,Y*.167,ALLOY,F.INOX)
		k.face(X*s*.333+Y*.454+Z*.319,X*.061,Y*.107,RUBBER,F.RUBBER)
	k.face(Y*.498+Z*.316,X*.138,Y*(.174 if sealed else .065),"dfca92",F.PAINT)
	k.pop()

# Inward-facing wall with a single rectangular inset. The frame hides the
# perimeter seam. Cutting the sheet keeps the full depth on battery mode.
static func reveal(k:K,w:float,bottom:float,top:float,z:float,hole:Rect2,color:String,finish:int)->void:
	var lo:=hole.position
	var hi:=hole.end
	if lo.y>bottom:k.face(Vector3(.0,(bottom+lo.y)*.5,z),X*w,Y*(lo.y-bottom),color,finish)
	if hi.y<top:k.face(Vector3(.0,(top+hi.y)*.5,z),X*w,Y*(top-hi.y),color,finish)
	if lo.x> -.5*w:k.face(Vector3((lo.x-.5*w)*.5,(lo.y+hi.y)*.5,z),X*(lo.x+.5*w),Y*hole.size.y,color,finish)
	if hi.x<.5*w:k.face(Vector3((hi.x+.5*w)*.5,(lo.y+hi.y)*.5,z),X*(.5*w-hi.x),Y*hole.size.y,color,finish)
