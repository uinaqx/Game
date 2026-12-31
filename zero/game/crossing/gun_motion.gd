## First-person grip and ejected brass share the receiver's steel shader.
extends "res://crossing/skiff_kit.gd"
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const LEATHER = Color("252b2c")
const PAD = Color("414849")
const SEAM = Color("626963")

func grips() -> ArrayMesh:
	for side:float in [-1.,1.]:
		var out := X*side
		var p := Vector3(.32*side,.146,.485)
		# Squared palm, padded fingers curled over the front of each spade grip.
		_chamfer(p+out*.034+Z*.046,Vector3(.135,.194,.116),.03,.014,LEATHER,.14)
		for i in 4:
			var joint := p + Y*(.075-i*.049)
			_chamfer(joint+out*.061,Vector3(.079,.053,.146),.019,.007,LEATHER,.18)
			_chamfer(joint+out*.012-Z*.062,Vector3(.128,.049,.069),.015,.008,PAD,.14)
			_box(joint+out*.087-Z*.018,Vector3(.034,.036,.071),INK,.22)
		# The thumbs reach in towards the firing paddle.
		var root := p-out*.011+Y*.042+Z*.078
		var tip := p-out*.084+Y*.105+Z*.057
		_stick(root,tip,.064,.068,LEATHER,.18)
		_chamfer(tip,Vector3(.064,.06,.079),.015,.01,PAD,.18)
		_chamfer(p+out*.046+Y*.097+Z*.028,Vector3(.076,.019,.082),.012,.006,PAD,.16)
		for k in 3:
			_box(p+out*.05+Y*.106+Z*(.012+k*.016),Vector3(.046,.007,.005),SEAM,.15)
		var wrist := p+out*.058+Z*.119-Y*.024
		var forearm := (out*.51+Z-Y*.49).normalized()
		_stick(wrist-forearm*.069,wrist+forearm*.099,.134,.136,LEATHER,.1)
		_stick(wrist+forearm*.074,wrist+forearm*.48,.175,.167,PAD,.1)
		_stick(wrist+forearm*.064,wrist+forearm*.124,.181,.174,INK,.12)
		_stick(wrist+forearm*.115,wrist+forearm*.126,.183,.175,SEAM,.12)
	return _out()

func brass() -> ArrayMesh:
	# Spin around the centre of mass. Leave a dark open mouth and a rim
	# bright enough to read at the edge of the operator's peripheral vision.
	_cyl(-Z*.069,Z*.055,.024,Color("b88437"),9,.026,1.1)
	_cyl(Z*.055,Z*.065,.021,Color("684222"),9,-1.,.68)
	_cyl(Z*.065,Z*.077,.027,Color("e3bd67"),9,-1.,1.1)
	_cyl(Z*.077,Z*.078,.012,Color("744220"),7)
	_cyl(Z*.078,Z*.079,.009,ZINC,7,-1.,.62)
	_cyl(Z*.079,Z*.08,.004,Color("443027"),6)
	_cyl(-Z*.069,-Z*.082,.024,Color("deaf58"),9,.019,.81)
	_cyl(-Z*.082,-Z*.083,.016,BLACK,9)
	return _out()
