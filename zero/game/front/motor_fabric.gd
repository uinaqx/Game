## Panels, hull sections and painted markings for the road convoy.
## Each writer emits one rigid part for the common field material.
extends "res://world/fabric.gd"
const F=Finish
const O:=Vector3.ZERO
const Y:=Vector3.UP
const SIDES:=[-1.,1.]
const TIRE:="121a20"
const INK:="1e303a"
const CHAR:="314049"
const GRAY:="52616a"
const ZINC:="8da1a6"
const CREAM:="f3efd9"
const AMBER:="ffc054"
const LENS:="e2fff5"

func _init()->void:
	layer=background

func panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint,kind:int=0)->void:
	var n:=(b-a).cross(d-a).normalized()
	quad(frame*a,frame*b,frame*c,frame*d,frame.basis*n,shade(tint,kind))

# Cross-sections run from bottom to top. Each has a height, half width,
# back and front Z limits and the cut on each of the four corners.
func hull(sections:Array,tint,kind:int=F.ENAMEL)->void:
	var previous:PackedVector3Array
	for i in sections.size():
		var r:Array=sections[i]
		var h:float=r[0]
		var x:float=r[1]
		var a:float=r[2]
		var b:float=r[3]
		var e:float=r[4]
		var ring:=PackedVector3Array([
			Vector3(x-e,h,a),Vector3(x,h,a+e),Vector3(x,h,b-e),Vector3(x-e,h,b),
			Vector3(-x+e,h,b),Vector3(-x,h,b-e),Vector3(-x,h,a+e),Vector3(-x+e,h,a)])
		for j in 8:
			var m:=(j+1)%8
			if i>0:panel(previous[j],ring[j],ring[m],previous[m],tint,kind)
			if i==0:tri(Vector3(0.,h,(a+b)*.5),ring[j],ring[m],tint,kind)
			if i==sections.size()-1:tri(Vector3(0.,h,(a+b)*.5),ring[m],ring[j],tint,kind)
		previous=ring

# Stencilled strokes in the current XY plane, with mitred joins at bends.
func linework(points:Array,width:float,tint,kind:int=0)->void:
	var last:Vector3=points[0]
	var normal:=Z.cross(points[1]-last).normalized()
	var edge:=normal*width*.5
	for i in range(1,points.size()):
		var p:Vector3=points[i]
		var next:=Z.cross(points[i+1]-p).normalized() if i<points.size()-1 else normal
		var seam:=(normal+next).normalized()
		var end:=seam*width*.5/maxf(.36,seam.dot(normal))
		panel(last-edge,p-end,p+end,last+edge,tint,kind)
		normal=next
		last=p
		edge=end

func call_sign(p:Vector3,height:float,tint,number:int)->void:
	var width:=height*.58
	var stroke:=height*.155
	var a:=height*.5
	var b:=width*.5
	for i in 2:
		var n:=floori(number*.1) if i==0 else number%10
		push(p+X*(width+height*.098)*(i-.5))
		match n:
			7:
				linework([-X*b+Y*(a-stroke*.5),X*b+Y*(a-stroke*.5),X*b+Y*.22*height,
					-X*.12*height-Y*(a-.015*height)],stroke,tint)
			1:
				linework([-X*b+Y*.27*height,Y*(a-stroke*.5),-Y*a],stroke,tint)
				face(-Y*(a-stroke*.5),X*width,Y*stroke,tint)
			2:
				linework([-X*b+Y*(a-stroke*.5),X*(b-stroke*.5)+Y*(a-stroke*.5),
					X*(b-stroke*.5)+Y*.045*height,-X*(b-stroke*.5)-Y*.21*height,
					-X*(b-stroke*.5)-Y*(a-stroke*.5),X*b-Y*(a-stroke*.5)],stroke,tint)
			_:
				var dx:=X*(b-stroke*.5)
				var dy:=Y*(a-stroke*.5)
				var corner:=stroke*.36
				linework([dx,dx+dy-Y*corner,dx+dy-X*corner,-dx+dy+X*corner,
					-dx+dy-Y*corner,-dx-dy+Y*corner,-dx-dy+X*corner,
					dx-dy-X*corner,dx-dy+Y*corner,dx],stroke,tint)
		pop()

func mesh()->ArrayMesh:
	return background.mesh()

func halo_quad(p:Vector3,r:float,tint,cell:int,seed:float=.0)->void:
	quad(p,p,p,p,Vector3(r,1.,seed),shade(tint,cell))

func road_contact(armoured:bool,wet:bool)->ArrayMesh:
	face(Y*.037,X*(4.35 if armoured else 3.1),-Z*7.31,TIRE)
	for s:float in SIDES:
		if not armoured:
			face(Vector3(.929*s,.033,-5.617),-X*2.952,Z*5.121,"ecffee",8)
		var far:=2.61 if armoured else 1.83
		var x:=1.286 if armoured else .932
		for z:float in [-far,far]:
			face(Vector3(s*x,.039,z),X*.89,-Z*1.591,TIRE)
		for i in 6:
			var t:=fposmod(float(i)*.617+s*.5,1.)
			halo_quad(Vector3(x*s,.179,-far if armoured else far),.64+.28*t,
				"c2d5db" if wet else "dbba88",6,t)
	return mesh()

# Flush wheel inserts use one outward cap. The drum behind them supplies
# the depth and shadow without hidden cylinders for all 56 rotating hubs.
func disc(p:Vector3,radius:float,tint,steps:int,kind:int=F.STEEL)->void:
	var last:=Y*radius
	for j in steps:
		var next:=Y.rotated(X,TAU*(j+1)/steps)*radius
		tri(p,p+last,p+next,tint,kind)
		last=next
