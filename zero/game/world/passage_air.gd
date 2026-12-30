## Glare is depth-tested against the beams, people and the moving leaves.
## Inside the launch station only dust drifts. The exposed flights are wet.
extends "res://world/weather.gd"

func _scatter(site:int,lamps:Array)->void:
	_rand.seed=57317+site
	for row in lamps:_card(row[0],FX.HALO,row[1],row[2])
	if site==1:
		for i in 124:
			var p:=Vector3(_rand.randf_range(-10.81,4.2),_rand.randf_range(.71,3.31),_rand.randf_range(-11.29,3.6))
			_card(p,FX.FLAKE,Color("e4dec3"),_rand.randf_range(.008,.016))
		for x:float in [-17.74,17.74]:
			for k in 8:
				var m:=Vector3(x,23.7+signf(x)*5.31,-58.3-signf(x)*3.41)
				_card(m,FX.STEAM,Color("c6c6c1"),2.038,k*.125)
		return
	for i in 847:
		var x:=_rand.randf_range(-10.77,10.69)
		var z:=_rand.randf_range(-26.16,-4.239)
		var h:=clampf((-z-4.)*.55,0.,4.4)+clampf((-z-15.)*.55,0.,4.4)
		var p:=Vector3(x,h+.039,z)
		var phase:=_rand.randf()
		var tint:=Color("a5c1cc").lerp(Color("f1e9cc"),phase)
		_card(p,FX.RAIN,tint,.006+.005*phase,phase)
		if absf(x)<1.787 and (z< -23.21 or (z> -14.871 and z< -12.118)):
			_card(p,FX.RING,tint,.137,phase)
	for s:float in [-1.,1.]:
		for k in 8:
			_card(Vector3(s*4.147,9.942,-15.),FX.STEAM,Color("b0c7ce"),.977,k*.125)
