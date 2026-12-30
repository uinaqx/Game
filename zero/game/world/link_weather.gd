## One atmosphere draw per link. Rain hits the exposed runs and leaves
## gaps below the awnings. Steam rises from pressure drains and spray bars.
extends "res://world/weather.gd"

func set_quality(detail:int)->void:
	super.set_quality(clampi(detail,0,_patterns.size()-1))

func _scatter(id:int,lamps:Array)->void:
	_rand.seed=231454+31*id
	for lamp in lamps:_card(lamp[0],FX.HALO,lamp[1],lamp[2])
	if id in [1,2,3,11]:
		_rain(id)
		return
	# Spread flecks over the actual levels of the stairwell or pipe run.
	var low:float={8:-3.2,9:-5.1,10:-.9}.get(id,.0)
	var high:=9.1 if id==4 else 4.4
	for j in 168:
		var p:=Vector3(_rand.randf_range(-12. if id==9 else -4.,8. if id==4 else 4.),_rand.randf_range(low,high),_rand.randf_range(-18.,5.))
		_card(p,FX.FLAKE,Color("ecd2a5") if id<6 else Color("b3dae3"),_rand.randf_range(.008,.021))
	if id==6:
		for z:float in [-2.42,-4.85,-11.766]:
			for s:float in [-1.,1.]:
				for k in 5:_card(Vector3(s*1.365,.074,z),FX.STEAM,Color("a9ccce"),.468,k*.2)
	if id==14:
		const Landing=preload("res://world/cross_terminal.gd")
		for j in 29:_card(Landing.VENT_AT,FX.STEAM,Color("eff8fc"),.558,j/29.)
	if id in [8,9]:
		for x:float in ([-3.37,2.36] if id==8 else [-7.31,-3.81,1.813]):
			for k in 9:_card(Vector3(x,low-1.011,-8.461),FX.STEAM,Color("d2e6e9"),.857,k/9.)

func _rain(id:int)->void:
	for i in 688:
		var x:=_rand.randf_range(-6.231,6.21)
		var z:=_rand.randf_range(-22.419,3.717)
		var inside:=absf(x)<2.619
		var height:=.0
		match id:
			11:
				if (absf(x)<2.45 and z>-.88) or (x>5.3 and z> -15.4 and z< -8.2):continue
			1:
				if inside and (z< -12.494 or z> -.987):continue
				height=1.34*clampf((-z-3.2)/8.6,.0,1.)
			2:
				if inside and (z< -11.695 or z> -.917):continue
				# Suppress stationary impact rings on a moving deck.
				height=1.68 if z< -10.42 else .0
			3:
				if x< -1.718 or z< -20.741:continue
				height=-.5*(clampf(-z-2.3,.0,5.18)+clampf(-z-10.86,.0,5.18))
		var point:=Vector3(x,height+.048,z)
		var phase:=_rand.randf()
		var color:=Color("a6b9c1").lerp(Color("f1e8db"),_rand.randf())
		_card(point,FX.RAIN,color,_rand.randf_range(.006,.013),phase)
		if absf(x)<1.523 and (id in [1,11] or (id==3 and z> -2.3)):
			_card(point,FX.RING,Color("c2d1d5"),_rand.randf_range(.074,.126),phase)

