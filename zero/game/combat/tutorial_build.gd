## Pack the induction hall into terrain, lettering, detail and an overhead
## backdrop. The same kit is surveyed offline for the projected light volume.
extends RefCounted
const Room=preload("res://combat/tutorial_plan.gd")
const K=preload("res://world/fabric.gd")
const Service=preload("res://world/service.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FRAME:="293837"
const DARK:="172124"
const TRIM:="6e766e"
const BOARD:="aaa996"
const PEARL:="e5e2d2"
const LAMP:="f7efde"
const SIGNAL:="a6e6c3"
const WINE:="8c3d35"
var k:K

func build(kit:K)->int:
	k=kit
	_equipment()
	var count:=k.structure.idx.size()
	_lanes()
	_control_room()
	_hall()
	return count

func _equipment()->void:
	for i in Room.COVER.size():
		var a:Array=Room.COVER[i]
		k.push(Vector3(a[0],0.,a[1]))
		var w:float=a[2]
		var d:float=a[3]
		var h:float=a[4]
		var c:=Y*h*.5
		if i in [0,1]:
			var tall:=i==1
			k.box(c,Vector3(w,h,d),FRAME if tall else "5d6b60",F.ENAMEL,.048)
			for side:float in [1.,-1.]:
				k.push(Z*side*d*.5,PI if side<.0 else .0)
				k.face(Y*.107+Z*.004,X*(w-.05),Y*.124,DARK,F.RUBBER)
				k.face(Y*(h-.101)+Z*.004,X*(w-.099),Y*.088,PEARL,F.PAINT)
				k.face(Y*(h-.21)+Z*.004,X*(w-.104),Y*.047,WINE,F.PAINT)
				if tall:
					for j in [-1,0,1]:
						k.box(Vector3(j*1.72,1.21,.014),Vector3(1.62,1.82,.044),"3c4a46",F.RIB,.021)
						k.face(Vector3(j*1.72,1.91,.042),X*1.47,Y*.25,"2a3432",F.GRILLE)
						k.face(Vector3(j*1.72,.51,.042),X*1.47,Y*.19,"2a3432",F.GRILLE)
						k.face(Vector3(j*1.72,1.27,.041),X*1.21,Y*.61,"182120")
					k.text("07",Vector3(0.,1.27,.055),.46,PEARL,.86)
					for edge:float in [-1.,1.]:
						for shift in [-.10,.10]:
							var start:=Vector3(1.72*edge+shift,1.27,.053)
							for up in [-1.,1.]:
								k.beam(start+X*.07*edge,start-X*.094*edge+Y*.149*up,.042,.018,SIGNAL,F.LIT)
				else:
					k.face(Y*.52+Z*.009,X*1.51,Y*.45,DARK)
					k.text("03",Y*.53+Z*.017,.303,PEARL,.649)
					for u:float in [-1.,1.]:
						k.face(Vector3(u*1.41,.50,.006),X*.89,Y*.43,"2d3835",F.GRILLE)
				for x in [-1.,1.]:
					k.push(X*x*(w*.5-.21))
					k.box(c+Z*.016,Vector3(.181,h-.032,.067),TRIM,F.ENAMEL,.016)
					k.face(c+Z*.051,X*.15,Y*(h*.48),DARK,F.RUBBER)
					for y in [.162,h-.145]:
						k.tube(Y*y+Z*.056,Y*y+Z*.069,.026,"a4aaa1",6,F.INOX)
					k.pop()
				k.pop()
				k.push(X*side*w*.5,side*PI*.5)
				k.box(c+Z*.01,Vector3(d*.77,h-.112,.034),TRIM,F.ENAMEL,.01)
				k.face(c+Z*.029,X*(d*.66),Y*.237,DARK,F.GRILLE)
				k.box(Y*(h-.24)+Z*.036,Vector3(d*.56,.062,.041),PEARL,F.LIT)
				k.pop()
			k.box(Y*(h-.01),Vector3(w-.16,.049,d-.083),DARK,F.RUBBER,.017)
		elif i in [2,3]:
			k.box(c,Vector3(w,h,d),DARK,F.ENAMEL,.024)
			k.box(Y*.13,Vector3(.48,.067,.35),TRIM,F.INOX)
			k.face(Y*.083+Z*.239,X*.46,Y*.034,PEARL,F.LIT)
		elif i in [4,5]:
			k.box(c,Vector3(w,h,d),BOARD,F.CAST)
			k.face(Y*2.1+Z*1.104,X*(w-.22),Y*2.53,FRAME,F.RIB)
			k.face(Y*1.48+Z*1.11,X*(w-.68),Y*.65,DARK,F.GRILLE)
			for x in [-1.82,-.77,.44,1.63]:
				k.box(Vector3(x,1.55,1.16),Vector3(.087,3.1,.122),TRIM,F.STEEL)
			k.face(Y*3.19+Z*1.112,X*(w-.12),Y*.11,WINE)
		else:
			for j in 3:
				var step:=d/3.
				k.push(Z*(j-1)*step)
				k.box(c,Vector3(w,h,step-.041),"555c4a" if j!=1 else "706654",F.ENAMEL,.046)
				for level in [.066,h-.066]:
					k.box(Y*level,Vector3(w+.04,.102,step-.01),DARK,F.RUBBER,.017)
				for side:float in [-1.,1.]:
					k.push(X*side*w*.5,side*PI*.5)
					k.face(c+Z*.003,X*step*.68,Y*h*.41,FRAME,F.RIB)
					k.box(c+Z*.024,Vector3(.28,.064,.063),TRIM,F.INOX,.016)
					k.pop()
				k.pop()
		k.pop()

func _lanes()->void:
	for x in [-6.35,6.35]:
		k.face(Vector3(x,.006,-15.58),X*.069,-Z*47.5,"a2a195",F.PAINT)
		k.face(Vector3(x*.967,.005,-15.58),X*.234,-Z*47.5,DARK,F.GRILLE)
	for j in 9:
		var z:=3.91-j*1.5
		k.face(Vector3(0.,.008,z),X*.105,-Z*1.41,PEARL,F.PAINT)
		for x in [-1.31,1.31]:
			k.face(Vector3(x,.009,z),X*.062,-Z*.137,PEARL,F.PAINT)
	for z in [.0,-4.]:
		for sign_x in [-1.,1.]:
			var p:=Vector3(sign_x*1.29,.009,z)
			k.box(p,Vector3(.53,.018,.208),DARK,F.RUBBER)
			k.face(p+Y*.011,X*.432,-Z*.096,"848779")
	k.face(Vector3(0.,.004,-6.34),X*3.18,-Z*4.59,"303638",F.RUBBER)
	for sign_x in [-1.,1.]:
		k.face(Vector3(1.59*sign_x,.012,-6.34),X*.079,-Z*4.59,WINE,F.PAINT)
		var x:float=3.49*sign_x
		k.face(Vector3(x,.007,-16.53),X*.052,-Z*16.89,BOARD,F.PAINT)
		k.face(Vector3(x,.009,-8.48),X*1.26,-Z*.11,PEARL,F.PAINT)
		for j in 6:
			var p:=Vector3(x,.011,-9.9-j*2.28)
			for side in [-1.,1.]:
				k.beam(p,p+X*.121*side+Z*.13,.032,.018,PEARL,F.PAINT)
		for z in [-8.16,-23.93]:
			for i in 13:
				k.face(Vector3((i-6)*.426,.007,z),X*.25,-Z*.031,BOARD,F.PAINT)
	# Replaceable gun rests on a rubber mat, not on the floor texture.
	k.push(Room.MAT)
	k.box(Y*.009,Vector3(1.84,.018,1.04),"101918",F.RUBBER)
	k.face(Y*.019,X*1.61,-Z*.86,"3f4b47",F.GRILLE)
	for s in [-1.,1.]:
		k.face(X*s*.857+Y*.023,X*.038,-Z*.89,PEARL,F.PAINT)
		k.face(Z*s*.47+Y*.024,X*1.76,-Z*.038,PEARL,F.PAINT)
	k.pop()
	for z in [-32.3,-33.9,-35.5,-37.1]:
		var p:=Vector3(0.,.012,z)
		for side in [-1.,1.]:k.beam(p,p+X*.21*side+Z*.21,.066,.023,PEARL,F.PAINT)

func _control_room()->void:
	for i in [-1.,1.]:
		k.push(Vector3(6.90*i,0.,-7.86),-i*PI*.5)
		k.box(Y*2.82,Vector3(8.87,4.48,.18),FRAME,F.ENAMEL)
		k.face(Y*2.99+Z*.093,X*8.47,Y*2.24,"485850",F.GLASS)
		for j in 6:k.box(Vector3(-4.1+1.64*j,3.,.115),Vector3(.049,2.44,.074),TRIM,F.INOX)
		k.box(Vector3(0.,1.78,.153),Vector3(8.82,.118,.223),TRIM,F.STEEL)
		k.face(Vector3(0.,1.24,.108),X*8.48,Y*.52,DARK,F.GRILLE)
		k.face(Vector3(0.,1.58,.11),X*8.51,Y*.069,WINE)
		for j in [-1,0,1]:
			k.face(Vector3(j*2.91,4.30,.11),X*2.63,Y*.087,LAMP,F.LIT)
		k.pop()
	k.push(Vector3(0.,0.,-37.29))
	k.box(Y*4.51,Vector3(14.,3.98,1.41),FRAME,F.RIB)
	k.box(Y*3.47+Z*.727,Vector3(3.85,1.24,.138),DARK,F.ENAMEL,.034)
	k.text("安全出口",Vector3(0.,3.51,.813),.371,PEARL,2.21)
	k.face(Vector3(0.,3.052,.813),X*3.34,Y*.08,SIGNAL,F.LIT)
	k.halo(Vector3(.0,3.02,.90),SIGNAL,1.36)
	for x in [-1.46,1.46]:
		k.box(Vector3(x,1.44,.116),Vector3(.18,2.88,.364),TRIM,F.INOX,.018)
		k.face(Vector3(x,1.46,.303),X*.058,Y*2.46,LAMP,F.LIT)
		k.face(Vector3(x,.42,.304),X*.089,Y*.47,WINE,F.PAINT)
	k.face(Vector3(.0,1.49,-2.204),X*3.06,Y*2.87,LAMP,F.LIT)
	k.pop()

func _hall()->void:
	# Floating-backed ceiling tiles do not shadow the entire training hall.
	k.layer=k.background
	k.box(Vector3(0.,6.62,-15.51),Vector3(14.4,.24,48.4),DARK,F.RIB)
	k.layer=k.structure
	for edge in [-7.12,7.12]:
		k.box(Vector3(edge,3.25,-15.51),Vector3(.24,6.5,48.),"858c80",F.CAST)
		k.box(Vector3(edge*.981,.37,-15.51),Vector3(.25,.74,48.),FRAME,F.RUBBER)
		k.box(Vector3(edge*.963,.66,-15.51),Vector3(.053,.104,48.),WINE,F.ENAMEL)
		for h in [4.51,4.88]:
			k.tube(Vector3(edge*.941,h,8.4),Vector3(edge*.941,h,-39.45),.129,"51574f",10)
	for z in [-39.61,8.61]:
		k.box(Vector3(0.,3.25,z),Vector3(14.,6.5,.21),TRIM,F.RIB)
	for i in 8:
		var z:=5.32-i*6.
		k.box(Vector3(0.,5.96,z),Vector3(14.,.33,.31),FRAME,F.STEEL)
		for sign_x in [-1.,1.]:
			var x:float=6.812*sign_x
			k.box(Vector3(x,3.05,z),Vector3(.294,6.1,.304),FRAME,F.ENAMEL,.021)
			k.push(Vector3(x,0.,z-2.18),-sign_x*PI*.5)
			if i not in [1,2]:
				k.face(Y*2.61,X*3.68,Y*3.31,"333e39",F.GRILLE)
				k.box(Y*3.06,Vector3(1.31,.86,.093),DARK,F.ENAMEL,.031)
				k.text("%02d"%(i+1),Y*3.06+Z*.056,.49,BOARD,1.03)
				k.face(Y*1.17,X*3.56,Y*.101,WINE,F.PAINT)
			k.pop()
			k.box(Vector3(3.32*sign_x,5.77,z),Vector3(3.36,.14,.58),"485451",F.ENAMEL,.027)
			k.face(Vector3(3.32*sign_x,5.679,z),X*3.09,Z*.41,LAMP,F.LIT)
			k.halo(Vector3(3.32*sign_x,5.61,z),LAMP,1.09)
			for shift in [-1.57,1.57]:
				k.beam(Vector3((3.32+shift)*sign_x,5.83,z),Vector3((3.32+shift)*sign_x,6.48,z),.043,.047,TRIM)
	for z in [-6.08,-20.26,-29.94]:
		k.box(Vector3(.0,5.48,z),Vector3(3.26,.108,.387),DARK,F.ENAMEL)
		k.face(Vector3(.0,5.41,z),X*3.03,Z*.291,"d1eadb",F.LIT)
		k.halo(Vector3(.0,5.35,z),"d1eadb",1.53)
