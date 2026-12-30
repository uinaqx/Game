## Outdoor route selector and the two surveys of the approach street.
extends "res://world/quay_works.gd"
const Berth=preload("res://world/quay_berth.gd")
const Walk=preload("res://world/quay_walk.gd")
const Links=preload("res://world/outer_quays.gd")

func build(kit:K,plan:Dictionary)->void:
	match plan.deck:
		0:
			_start(kit,plan)
			_drainage()
			_customs()
			k.layer=k.background
			_skyline()
			k.layer=k.structure
		2:Berth.new().build(kit,plan)
		4:Walk.new().build(kit,plan)
	if not plan.second:Links.new().build(kit,plan)

func _fence(p:Vector3,length:float,h:float,high:bool=false)->void:
	# Security fencing sits above a short cast plinth.
	var low:=.624 if high else .279
	k.box(p+Vector3(length*.5,low*.5,0.),Vector3(length,low,.325),paint,F.CAST)
	var count:=ceili(length/3.12)
	var step:=length/count
	for i in count+1:
		var x:=step*i
		k.box(p+Vector3(x,h*.498,0.),Vector3(.108,h,.102),STEEL)
		if high:
			k.beam(p+Vector3(x,h,0.),p+Vector3(x,h+.388,.312),.062,.064,STEEL)
		if i==count:continue
		if k.tier>0:
			var prev:=k.layer;k.layer=k.fine
			for n in 6:
				var xx:=step*(n+1)/7.
				k.face(p+Vector3(x+xx,(h+low)*.5,.017),X*.035,Y*(h-low),STEEL)
				k.face(p+Vector3(x+xx,(h+low)*.5,-.017),-X*.035,Y*(h-low),STEEL)
			k.layer=prev
	for y in [low+.028,h-.724,h-.026]:
		k.box(p+Vector3(length*.5,y,0.),Vector3(length,.053,.054),TIN)
	if high:
		k.box(p+Vector3(length*.5,h+.375,.311),Vector3(length,.028,.031),STEEL)

func _signal(p:Vector3,state:bool)->void:
	k.push(p)
	k.box(Y*2.972,Vector3(.126,5.947,.137),STEEL)
	k.box(Vector3(0.,3.336,.061),Vector3(.636,1.704,.42),BLACK,F.RUBBER,.048)
	for i in 3:
		var on:bool=state and i==2 or not state and i==0
		var color:String=([STOP,WARM,GREEN] as Array)[i] if on else STEEL
		var base:=Vector3(0.,3.838-i*.507,.272)
		k.tube(base,base+Z*.038,.186,color,12,F.LIT if on else F.STEEL)
		if on:k.halo(base+Z*.125,color,1.085)
		k.box(base+Vector3(.0,.197,.09),Vector3(.45,.058,.231),INK)
	k.pop()

func _customs_gate()->void:
	# Two inspection rooms look over the screened roller. The gallery is a
	# storey behind the projecting roof, so its depth reads from the street.
	k.push(Vector3(0.,0.,-28.527))
	k.box(Vector3(.0,3.524,-2.762),Vector3(28.366,7.11,1.913),paint,F.CAST)
	k.box(Vector3(.0,2.666,-.612),Vector3(9.345,5.353,2.037),paint,F.CAST)
	k.box(Vector3(.0,5.372,-.653),Vector3(27.843,1.587,2.336),STEEL,F.RIB)
	k.box(Vector3(.0,7.66,-.081),Vector3(25.911,.561,3.384),STEEL)
	k.box(Vector3(.0,6.766,.57),Vector3(22.719,1.735,2.201),stripe,F.ENAMEL)
	k.box(Vector3(.0,6.763,1.678),Vector3(12.394,1.655,.146),INK,F.ENAMEL)
	k.face(Vector3(0.,6.761,1.772),X*11.83,Y*1.242,STEEL,F.GRILLE)
	k.box(Vector3(0.,7.71,1.648),Vector3(24.424,.117,.146),TIN)
	k.face(Vector3(0.,5.964,1.693),X*22.765,Y*.077,accent,F.LIT)
	_shutter(Vector3(.0,0.,.466),7.285,4.681,"")
	k.box(Vector3(0.,5.452,.671),Vector3(7.241,.568,.486),INK,F.ENAMEL)
	for sx in [-1.,1.]:
		k.push(Vector3(sx*4.838,0.,-.079))
		_mullion(7.64,1.097)
		k.box(Vector3(0.,.321,0.),Vector3(1.148,.632,1.688),INK)
		k.face(Vector3(0.,3.253,.637),X*.19,Y*2.611,lamp,F.LIT)
		k.pop()
		k.box(Vector3(8.624*sx,.614,-.714),Vector3(6.973,1.287,2.261),STEEL,F.CAST)
		k.box(Vector3(8.624*sx,4.36,-.714),Vector3(6.973,.703,2.261),paint,F.CAST)
		_office(Vector3(sx*8.624,2.593,.384),6.074,2.661,2.075,3 if sx>0. else 0,sx>0 or after,after)
		k.box(Vector3(sx*8.624,4.251,.563),Vector3(6.274,.116,1.281),INK)
		k.box(Vector3(sx*12.939,3.617,-.864),Vector3(2.431,7.259,3.427),STEEL,F.RIB)
		_downpipe(Vector3(12.277*sx,.0,1.002),7.662,TIN,.121)
		_lamp(Vector3(sx*3.958,5.876,1.333),2.361,lamp)
		if sx<0.:k.text("HKL",Vector3(sx*7.626,6.712,1.702),.557,LIGHT,1.798)
		_signal(Vector3(sx*4.168,0.,.794),sx>0 and after)
		k.face(Vector3(sx*9.397,6.683,1.688),X*2.207,Y*.473,GOLD,F.CAUTION)
		k.box(Vector3(8.634*sx,1.246,.601),Vector3(6.322,.12,.611),TIN,F.INOX)
		k.box(Vector3(8.634*sx,.57,.471),Vector3(5.149,.447,.127),INK,F.GRILLE)
		_flood(Vector3(11.814*sx,5.157,1.223),-.326*sx,lamp,1.13)
		k.layer=k.fine
		for i in 5:
			var x:float=6.411+i*1.177
			k.box(Vector3(sx*x,1.679,.594),Vector3(.067,1.147,.063),TIN)
		k.box(Vector3(8.623*sx,2.245,.594),Vector3(5.251,.066,.063),TIN)
		for i in 3:
			k.box(Vector3(sx*(11.859+i*.397),3.671,.874),Vector3(.287,2.403,.14),INK,F.GRILLE)
		k.layer=k.structure
	# Oncoming traffic sees a closed lane at night and one permitted lane
	# on the return visit. The two signals below share this status.
	for s in [-1.,1.]:
		var open:bool=after and s>0.
		var tint:=GREEN if open else "d64c42"
		for j in [-1.,1.]:
			k.face(Vector3(1.943*s+(.099*j if open else 0.),5.467,.931),Vector3(.202,-.249*j,0.),Y*.093,tint,F.LIT)
	k.box(Vector3(.0,8.479,-1.992),Vector3(14.379,1.134,3.291),STEEL,F.RIB)
	_office(Vector3(0.,10.241,-.272),11.96,2.421,2.956,2,true,after)
	k.box(Vector3(0.,11.517,-1.718),Vector3(14.668,.247,4.831),INK)
	k.face(Vector3(0.,11.51,.709),X*14.432,Y*.09,accent)
	_handrail(Vector3(-7.242,7.934,1.412),14.53,1.151,TIN)
	k.layer=k.fine
	for s in [-1.,1.]:
		k.beam(Vector3(s*6.423,8.691,.063),Vector3(s*7.092,11.337,.254),.337,.39,STEEL)
		k.box(Vector3(5.947*s,8.148,.559),Vector3(1.982,.159,1.783),INK)
	k.layer=k.structure
	k.pop()

func _yard()->void:
	# A pump line, crash guards and a motor-control cabinet outside the
	# fence. The high point of each return line feeds the elevated manifold.
	k.push(Vector3(15.284,0.,-2.046),-PI*.5)
	k.box(Vector3(0.,.203,-.953),Vector3(5.928,.421,2.293),STEEL,F.CAST)
	for j in range(3):
		var x:=1.513*(j-1)
		var h:=4.377+j*.539
		var hue:=k.swap("6d8791","7d979c") if j!=1 else stripe
		k.tube(Vector3(x,.307,.44),Vector3(x,h,.44),.212,hue,10,F.INOX)
		k.bend(Vector3(x,h,.064),Z,Y,.376,.212,hue,5,8,F.INOX)
		k.tube(Vector3(x,h+.376,-3.646),Vector3(x,h+.376,.064),.212,hue,8,F.INOX,false)
		k.layer=k.fine
		for y in [.642,2.877,h-.243]:
			k.tube(Vector3(x,y,.44),Vector3(x,y+.158,.44),.265,INK,10)
		k.tube(Vector3(x,1.905,.534),Vector3(x,1.905,1.043),.154,STEEL,8)
		k.ring(Vector3(x,1.905,1.082),.298,.347,GOLD,14)
		for n in 3:
			var axis:=X.rotated(Z,PI*n/3.)
			k.face(Vector3(x,1.905,1.083),axis*.641,axis.rotated(Z,PI*.5)*.038,GOLD)
		k.layer=k.structure
	k.box(Vector3(.0,3.672,.081),Vector3(5.329,.306,.273),INK)
	for s in [-1.,1.]:
		k.box(Vector3(2.501*s,1.928,.081),Vector3(.162,3.873,.129),INK)
	_marque(Vector3(.0,3.682,.768),4.326,.924,"0.72 MPa",lamp)
	k.pop()
	k.push(Vector3(11.451,.0,-18.885),-PI*.5)
	k.box(Vector3(0.,.839,-.336),Vector3(2.076,1.671,.737),STEEL,F.ENAMEL,.077)
	k.face(Vector3(-.481,.932,.041),X*.792,Y*1.238,INK,F.GRILLE)
	k.face(Vector3(.416,1.208,.039),X*.826,Y*.511,INK)
	k.text("10 kV",Vector3(.402,1.217,.044),.18,BONE,.682)
	k.face(Vector3(.452,.624,.041),X*.714,Y*.134,GOLD,F.CAUTION)
	k.pop()

func _utility_lines()->void:
	# The paired catenaries terminate at porcelain insulators, including
	# the diagonal run across the approach to the inspection gallery.
	k.push(Y*1.65)
	for p in [Vector3(-12.2,9.689,-2.884),Vector3(12.36,9.289,-9.908),Vector3(-11.87,8.278,-10.283),Vector3(10.154,7.567,-24.689)]:
		var west:bool=p.x<0.
		var s:=1. if west else -1.
		var root:Vector3=p-X*s*1.776
		k.beam(root,p,.154,.183,INK)
		k.beam(root-Y*1.067,p-X*s*.246,.102,.114,TIN)
		k.box(p,Vector3(.141,.141,1.279),STEEL)
		if not west:k.tube(Vector3(root.x,-1.65,root.z),root,.097,STEEL,8)
		k.layer=k.fine
		for j in [-1.,1.]:
			var q:Vector3=p+Z*.148*j
			k.tube(q-Y*.214,q+Y*.196,.082,INK,7)
			k.tube(q+Y*.074,q+Y*.141,.112,LIGHT,7)
		k.layer=k.structure
	_wire(Vector3(-12.2,9.84,-3.061),Vector3(12.36,9.312,-10.019),1.946)
	_wire(Vector3(-12.2,9.583,-3.061),Vector3(12.36,9.067,-10.019),2.103)
	_wire(Vector3(-12.2,9.618,-2.685),Vector3(12.36,9.461,-9.77),1.681)
	_wire(Vector3(-11.87,8.203,-10.242),Vector3(10.1,7.632,-24.689),1.32)
	_wire(Vector3(-11.87,8.351,-10.326),Vector3(10.1,7.329,-24.689),1.06)
	k.pop()

func _customs()->void:
	_shed(Vector3(-13.888,0.,-5.488),PI*.5,8,2,-1.)
	Service.transport(k,Vector3(-11.998,0.,-2.91))
	Service.forklift(k,Vector3(13.664,0.,-7.697),-.458)
	Service.surveillance(k,Vector3(4.82,4.857,-27.866),-.316)
	Service.surveillance(k,Vector3(-4.82,4.857,-27.866),.362)
	_shed(Vector3(14.817,0.,-23.385),-PI*.5,4,1,1.)
	_shed(Vector3(16.199,0.,8.12),-PI*.5,3,3,-1.)
	k.push(Vector3(11.653,0.,-5.796),-PI*.5)
	_fence(Vector3(-10.6,0.,0),25.57,2.472,true)
	_notice(Vector3(-4.159,1.394,.16),"危险",2.194,.687,RED_C)
	k.pop()
	_customs_gate()
	_yard()
	for z in [-15.7,.78,11.322]:
		_pole(Vector3(-11.148,0,z),true)
		_pole(Vector3(10.98,0,z-5.),false)
	_tower(Vector3(10.99,0.,-35.957),12.235)
	_tower(Vector3(-12.92,0.,-37.),8.885)
	_shed(Vector3(-4.4,0.,17.54),PI,6,1)
	_tower(Vector3(14.39,0.,20.242),13.063)
	_cooler(Vector3(-6.337,8.913,20.114),true)
	_cooler(Vector3(-6.775,8.327,-33.91),false)
	_crane(Vector3(-21.5,.0,-42.),.18,.76)
	_utility_lines()
	k.push(Vector3(-13.118,9.861,-16.837),PI*.5)
	_marque(Vector3.ZERO,6.013,1.571,k.swap("HKL","B1"),lamp)
	k.pop()
	k.push(Vector3(1.032,0.,16.29),PI)
	_marque(Y*6.349,8.711,1.683,k.swap("HKL","B1"),lamp)
	k.pop()
	k.layer=k.background
	_tanks(Vector3(18.227,0.,-6.038),3)
	k.box(Vector3(21.573,-.692,-4.13),Vector3(13.62,1.592,22.),paint,F.CAST)
	k.box(Vector3(23.726,1.832,-4.613),Vector3(6.22,4.12,23.61),STEEL,F.RIB)
	_crane(Vector3(26.9,.0,4.25),1.72,1.)
	_bridge(Vector3(-2.86,8.36,-58.786),.139,23.689,34.79)
	k.layer=k.structure

const RED_C:="723331"
