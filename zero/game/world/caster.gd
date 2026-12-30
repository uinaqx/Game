## Shadow silhouettes for the middle graphics preset. Preserve the surveyed
## cover and conspicuous overhead shadows without submitting the mouldings,
## louvers and window frames to the light pass. Dynamic actors cast separately.
extends MeshInstance3D
const K=preload("res://world/fabric.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const C:="ffffff"

func setup(plan:Dictionary)->void:
	var k:=K.new()
	var deck:int=plan.deck
	var half:float=plan.bounds.size.x*.5
	for row in plan.blocks:
		var r:Rect2=row.rect
		var p:=r.get_center()
		var w:=r.size.x
		var d:=r.size.y
		var h:float=row.h
		k.push(Vector3(p.x,0.,p.y))
		match row.type:
			"berth","lock","spill":
				# Navigation owns the dock rectangle. Water has no solid lid.
				if not plan.has("water_level"):k.box(Y*h*.5,Vector3(w-.063,h,d-.072),C)
			"pit":
				for side:float in [-1.,1.]:
					k.box(X*side*(w-.16)*.5+Y*h*.5,Vector3(.146,h,d),C)
					k.box(Z*side*(d-.16)*.5+Y*h*.5,Vector3(w-.28,h,.146),C)
			"road":
				k.box(Y*.13,Vector3(w-.074,.25,d-.045),C)
				k.box(Y*(h*.489),Vector3(w-.111,h*.971,d*.482),C)
			"pump":
				k.box(Y*.133,Vector3(w-.08,.246,d-.052),C)
				k.cylinder(Vector3(0.,1.44,-.216),.782,2.79,C,10)
				k.cylinder(Vector3(0.,2.995,-.216),.504,.365,C,8)
				for sx in [-1.,1.]:
					k.cylinder(Vector3(sx*.84,1.24,.667),.138,2.413,C,6)
			"winch":
				k.box(Y*.232,Vector3(w-.105,.454,d-.081),C)
				var span:=w*.5-.529
				k.tube(Vector3(-span,1.406,0),Vector3(span,1.406,0),.791,C,10)
				for sx in [-1.,1.]:
					k.box(Vector3((span+.189)*sx,.773,0.),Vector3(.413,1.51,d*.619),C)
					k.tube(Vector3(sx*(span-.06),1.406,0),Vector3(sx*(span+.069),1.406,0),.962,C,10)
			"duct":
				if plan.get("second",false):k.box(Y*(h-.061),Vector3(w,.122,d),C)
				k.box(Y*.19,Vector3(w-.063,.37,d-.04),C)
				for sx in [-1.,1.]:
					k.tube(Vector3(-w*.48,.68,d*.234*sx),Vector3(w*.48,.68,d*.234*sx),.31,C,8)
			"vent":
				k.box(Vector3(0.,1.86,-.491),Vector3(w-.074,3.714,2.096),C)
				k.box(Vector3(.968,1.711,1.021),Vector3(1.42,3.34,1.112),C)
				k.cylinder(Vector3(-.7,1.183,1.041),.454,2.34,C,10)
				k.box(Vector3(0.,3.745,0.),Vector3(w-.061,.237,d-.038),C)
			_:
				var safe:=.926 if row.type=="planter" else h-.048
				k.box(Y*(safe*.5),Vector3(w-.103,safe,d-.104),C)
		k.pop()
	if deck in [1,3,5]:
		var roof:=10.32 if deck==5 else (13.17 if deck==3 else 11.73)
		for i in 7:
			k.box(Vector3(.0,roof-.532,10.-i*6.028),Vector3(half*2.+4.8,.791,.521),C)
		if deck==1:
			k.box(Vector3(.0,9.685,-14.712),Vector3(half*2.+4.8,.716,.93),C)
		if deck!=5:
			for s in [-1.,1.]:
				k.box(Vector3((half+1.69)*s,4.669,-6.),Vector3(1.846,.18,45.174),C)
	if deck==0:
		# The van and the high street lamps have long silhouettes under the
		# morning key. Approximate the cab with two hulls, each pole with
		# a mast and cross arm. Nuts, wheels and cables stay out of this pass.
		k.box(Vector3(-12.091,1.391,-6.73),Vector3(1.951,2.098,3.663),C)
		k.box(Vector3(-12.091,.918,-4.088),Vector3(1.826,1.17,1.726),C)
		for z in [-15.7,.78,11.322]:
			for s in [-1.,1.]:
				var x:float=-11.148 if s<0. else 10.98
				var depth:float=z if s<0. else z-5.
				k.box(Vector3(x,4.45,depth),Vector3(.129,8.9,.129),C)
				k.box(Vector3(x-1.335*s,8.91,depth),Vector3(2.613,.171,.389),C)
		k.box(Vector3(-17.93,6.,-6.),Vector3(8.,12.,46.),C)
		k.box(Vector3(18.94,4.24,-22.),Vector3(8.,8.46,23.42),C)
		k.box(Vector3(20.31,7.89,8.),Vector3(8.,15.78,18.),C)
		k.box(Vector3(0.,3.6,-29.83),Vector3(27.,7.1,3.01),C)
		k.box(Vector3(0.,7.64,-28.442),Vector3(24.375,.627,3.157),C)
	if deck==2:
		for sx in [-1.,1.]:
			for z in [10.,-3.,-15.4]:
				k.box(Vector3(12.39*sx,4.59,z),Vector3(.127,9.16,.127),C)
				k.box(Vector3(12.39*sx,9.127,z),Vector3(5.048,.172,.334),C)
			for sz in [-1.,1.]:
				k.beam(Vector3(sx*14.52,-2.,-19.37+sz*4.78),Vector3(sx*12.13,13.705,-19.37+sz*1.844),.995,1.23,C)
		k.box(Vector3(0.,14.859,-19.36),Vector3(30.91,2.25,3.54),C)
		k.box(Vector3(.0,3.49,-31.55),Vector3(25.,6.89,4.43),C)
		if not plan.second:
			k.box(Vector3(-21.,1.4,-5.14),Vector3(10.43,8.82,48.),C)
	if deck==4:
		k.box(Vector3(-17.5,8.71,-6.),Vector3(11.36,35.,46.),C)
		k.box(Vector3(-.7,7.,-32.87),Vector3(22.3,17.,7.21),C)
		for z in [-5.7,-17.8]:
			k.box(Vector3(-3.495,9.167,z),Vector3(16.364,.662,2.91),C)
		k.box(Vector3(-.995,9.112,-12.),Vector3(12.26,.485,2.42),C)
		k.box(Vector3(-5.926,9.521,-11.581),Vector3(1.9,.263,14.629),C)
	# A position/index-only depth mesh keeps the shadow pass cheap.
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=k.structure.points
	data[Mesh.ARRAY_INDEX]=k.structure.idx
	var contour:=ArrayMesh.new()
	contour.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh=contour
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	layers=2
