## The three one-off civil structures in the open cut and pump galleries.
## All three share the quay's single painted surface and station frames.
extends "res://crossing/skiff_port.gd"

const OXIDE:=Color("a95239")
const BLUE:=Color("325e69")
const FOAM:=Color("d8e7e2")
const CONCRETE:=Color("8e9898")

func sluice()->ArrayMesh:
	# A raised storm barrier links the breakwaters to the road terminal.
	# The floating pipeline runs straight through the split pier shoes.
	for side:float in [-1.,1.]:
		var base:=X*13.45*side
		for flank:float in [-1.,1.]:
			var pad:=base+X*1.56*flank
			_box(pad+Y*2.55,Vector3(1.458,2.84,6.732),BUNKER,4.)
			_box(pad+Y*3.763,Vector3(1.63,.521,6.831),INK)
			_box(pad+Y*2.264+Z*3.383,Vector3(1.327,1.814,.124),TAR,6.4)
			_face(pad+Y*2.673+Z*3.463,X*1.322,Y*.614,WHITE)
		_box(base+Y*9.652,Vector3(4.568,13.862,6.468),CONCRETE,4.)
		_box(base+Y*15.374,Vector3(4.99,2.834,6.683),BLUE,6.4)
		_box(base+Y*16.793,Vector3(5.382,.561,7.187),INK)
		_box(base+Y*14.642,Vector3(5.225,.591,6.967),WHITE)
		var rail:=base-X*side*2.049
		_box(rail+Y*8.592,Vector3(.864,9.572,6.785),SLATE,6.49)
		_box(rail+Y*7.231+Z*3.479,Vector3(.546,5.819,.147),WHITE)
		for n in 3:
			_face(rail+Y*(4.996+1.796*n)+Z*3.583,X*.558,Y*.817,OXIDE)
		var slot:=base+Z*3.326
		_box(slot+Y*8.536,Vector3(2.46,7.864,.237),TAR,6.32)
		_box(slot+Y*6.615+Z*.154,Vector3(1.877,3.357,.159),RUBBER)
		_louvre(slot+Y*6.587+Z*.267,X,1.771,3.264,BUNKER,7)
		_box(slot+Y*9.557+Z*.397,Vector3(2.841,.563,1.161),INK)
		_box(slot+Y*9.385+Z*.978,Vector3(1.981,.163,.137),LAMP,.38,.97)
		_sails(slot+Y*10.963+Z*.171,X,1.353,WHITE)
		_box(base+Y*15.911+Z*3.461,Vector3(4.661,1.119,.338),GLASS,3.24)
		_box(base+Y*18.023,Vector3(3.313,2.162,4.533),BUNKER,2.39)
		_box(base+Y*19.146,Vector3(3.648,.272,4.827),STEEL)
		var anchor:=base-X*side*2.846
		_box(anchor+Y*10.759,Vector3(.364,5.969,1.157),TAR)
		_stick(anchor+Y*9.186,anchor-X*side*2.083+Y*11.357,.455,.521,OXIDE)
		if _quality>0:
			_haulers(base,side)
	# Closed housing for the lowered skirt, with two exposed service doors.
	_box(Y*12.536,Vector3(22.658,3.327,4.849),BLUE,6.41)
	_box(Y*14.292,Vector3(22.966,.323,5.556),WHITE)
	_box(Y*10.783,Vector3(22.942,.472,5.486),INK)
	_box(Y*10.731+Z*2.733,Vector3(22.388,.328,.114),GOLD,5.43)
	_box(Y*12.513+Z*2.491,Vector3(21.952,2.463,.273),TAR,2.113)
	for i in range(-4,5):
		var flange:=Vector3(2.36*i,12.546,2.683)
		_box(flange,Vector3(.168,3.182,.314),CONCRETE)
		if i%2:
			_box(flange+Z*.229,Vector3(.192,1.773,.168),OXIDE)
			_box(flange-Y*2.046-Z*2.672,Vector3(.883,.279,3.761),STEEL)
			_box(flange-Y*2.189-Z*2.638,Vector3(.278,.122,3.339),LAMP,.216,.88)
	_patch(Vector3(0.,12.52,2.936),X,4.731,2.517,BLUE)
	_sails(Vector3(-.937,12.51,2.981),X,1.542,WHITE)
	_louvre(Vector3(1.021,12.504,2.983),X,1.883,1.487,IRON_FORK,5)
	# The right gallery terminates in the causeway's service building.
	_box(Vector3(26.781,14.27,0.),Vector3(24.121,2.791,4.341),BUNKER,2.43)
	_box(Vector3(26.681,14.684,.0),Vector3(24.378,.713,4.437),GLASS,3.22)
	_box(Vector3(26.664,15.746,.0),Vector3(24.427,.434,4.791),WHITE)
	_box(Vector3(26.664,12.491,.0),Vector3(24.427,.836,4.117),OXIDE)
	return _out()

func _haulers(base:Vector3,side:float)->void:
	var head:=base+Y*19.283
	_cyl(head,head+Y*2.342,.091,INK,6)
	_cyl(head+Y*2.342,head+Y*2.641,.193,FIRE,6,-1.,.441,.94)
	for i in 2:
		var pipe:=base+X*side*(1.419+.411*i)+Z*3.435
		_sleeve(pipe+Y*3.676,Y*10.614,.161,OXIDE if i else STEEL)
		for k in 3:
			_sleeve(pipe+Y*(4.779+k*3.41),Y*.205,.221,METAL)
	for i in 5:
		var post:=base+Z*3.593+X*(i-2)*1.247
		_face(post+Y*17.537,X*.093,Y*1.022,METAL)
	_box(base+Y*18.013+Z*3.584,Vector3(5.267,.118,.131),SIGNAL)
	_slack(base+Y*13.564+Z*3.362,base-X*side*9.69+Y*13.859+Z*3.184,.772,.083)
	_bleed(base+Y*14.161+Z*3.261-X*side*.794,X,.416,1.592,CONCRETE)

func ventilation()->ArrayMesh:
	# A double-height vent well takes the place of a complete 16 m bay.
	# Both turbines face upstream. Their intake plenums end above the
	# adjoining ceiling, leaving the bore open below the lower sill.
	_box(Y*23.52,Vector3(34.,1.,18.),BUNKER,4.)
	for s:float in [-1.,1.]:
		_box(Vector3(0.,19.92,s*7.817),Vector3(34.,7.44,.848),TAR,4.)
		var shell:=X*s*15.694
		_box(shell+Y*10.895,Vector3(1.296,24.892,18.631),BUNKER,4.)
		_box(shell+Y*16.47,Vector3(1.628,11.861,14.964),FOAM,.41,.659)
		for i in 8:
			var fin:=shell+Y*(11.316+1.43*i)
			_box(fin-X*s*1.46,Vector3(1.886,.361,15.722),STEEL)
		_box(shell+Y*5.123-X*.62*s,Vector3(1.182,12.557,18.163),BLUE,6.419)
		_box(shell+Y*1.121-X*1.211*s,Vector3(1.148,3.763,18.446),TAR,4.)
		_box(shell+Y*2.967-X*1.464*s,Vector3(1.337,.421,18.344),OXIDE)
		_box(shell+Y*8.956-X*1.964*s,Vector3(2.81,.724,18.481),TAR)
		_box(shell+Y*8.867-X*3.354*s,Vector3(.194,.321,18.417),GOLD,5.418)
		for i in range(-2,3):
			var foot:=Vector3(s*14.329,5.823,i*3.327)
			_louvre(foot-X*s*.11,Z*s,3.256,4.887,IRON_FORK,8)
			_box(foot+Z*1.616,Vector3(.637,5.689,.247),STEEL)
		for j:float in [-1.,1.]:
			var leg:=Vector3(s*13.537,6.521,j*6.613)
			_box(leg,Vector3(1.551,15.529,1.388),BUNKER,4.)
			_box(leg-X*s*.821,Vector3(.173,3.648,.247),GLINT,.493,.87)
			_box(leg-X*s*.821-Y*4.556,Vector3(.137,.51,.417),GLOW,.421,.89)
			_stick(leg+Y*1.231,leg-X*s*3.917+Y*5.114,.712,.622,STEEL)
			_box(leg-X*s*1.819+Y*4.194,Vector3(3.911,.431,1.456),TAR)
		var hub:=Vector3(s*8.457,11.493,-1.916)
		# Two vertical uptake ducts, fixed saddles and braces support the
		# hanging intakes. The recess behind each grille stays dark.
		_box(hub-Z*4.243+Y*4.171,Vector3(7.434,15.714,5.369),TAR,6.45)
		_box(hub-Z*4.112+Y*1.736,Vector3(7.687,.536,5.956),STEEL)
		_box(hub-Z*4.112+Y*3.827,Vector3(7.861,.421,6.072),OXIDE)
		_box(hub+Y*4.393,Vector3(6.171,2.256,2.192),STEEL,6.4)
		_box(hub+Y*3.483,Vector3(6.341,.489,2.432),INK)
		_box(hub+Y*3.446+Z*1.273,Vector3(5.843,.287,.121),SIGNAL,5.41)
		for j:float in [-1.,1.]:
			_box(hub+X*j*2.709+Y*6.817,Vector3(.613,6.786,.696),TAR,6.36)
			_box(hub+X*j*2.709+Y*4.027,Vector3(.751,.546,.849),OXIDE)
		_stick(hub+X*s*3.387-Y*1.727,hub+X*s*5.326-Y*2.578,.46,.472,STEEL)
		_cyl(hub-Z*3.319,hub,3.711,TAR,18)
		_cyl(hub,hub+Z*.151,3.453,GLINT,18,-1.,.411,.781)
		_rim(hub+Z*.337,Z,3.659,.37,CONCRETE,22)
		_rim(hub+Z*.661,Z,3.476,.129,OXIDE,22)
		var mount:=hub+Z*.959
		for k in 4:
			var end:=mount+X.rotated(Z,k*PI*.5)*3.557
			_stick(mount,end,.156,.143,SLATE)
		_cyl(mount-Z*.074,mount+Z*.269,.782,BLUE,12,.718)
		_cyl(mount+Z*.269,mount+Z*.367,.557,OXIDE,10)
		if _quality>0:
			_rim(mount,Z,2.98,.091,STEEL,22)
			_rim(mount,Z,1.833,.064,STEEL,16)
			_slack(mount+Y*3.38,mount+Y*3.53-X*s*5.879,1.324,.114)
			var pipe:=shell-X*s*1.932+Y*1.69
			_sleeve(pipe-Z*8.832,Z*17.664,.372,OXIDE)
			for k in range(-2,3):_sleeve(pipe+Z*(3.47*k),Z*.213,.467,STEEL)
	# Daylight fanned by the roof baffles. Keep the edges solid so
	# the moving fog plane can never expose the outdoor sky.
	_face(Y*22.946,X*18.5,Z*13.411,FOAM,.45,.921)
	for i in range(-2,3):
		_box(Vector3(0.,21.76,2.981*i),Vector3(23.,1.311,.92),STEEL)
	return _out()

func impeller()->ArrayMesh:
	for i in 8:
		var u:=X.rotated(Z,TAU*i/8.)
		var v:=Z.cross(u)
		var tip:=u*2.98+v*1.163
		_quad(u*.34-v*.226,u*2.969-v*.442,tip,u*.338+v*.287,SLATE,.42)
		_tri(u*2.969-v*.442,tip+u*.131-v*.454,tip,TAR,.51)
		_tri(u*2.969-v*.442,u*.511-v*.281,u*.34-v*.226,CONCRETE,.52)
	return _out()

func outfall()->ArrayMesh:
	# A second, warmer opening. Paired waste-water outlets turn through
	# the wall above an isolated grated walk. Water arcs are a single draw.
	_box(Vector3(2.438,8.4,.0),Vector3(2.644,22.472,18.18),TAR,4.)
	_box(Vector3(.591,1.021,.0),Vector3(1.646,3.688,18.17),BUNKER,4.)
	_box(Vector3(.857,6.873,.0),Vector3(.764,7.412,14.42),OXIDE,6.31)
	_box(Vector3(.477,10.567,.0),Vector3(2.334,.714,18.239),STEEL)
	_box(Vector3(-.699,10.586,.0),Vector3(.197,.367,17.991),GOLD,5.4)
	_box(Vector3(-.747,11.961,.0),Vector3(.097,.101,17.787),SIGNAL)
	for i in range(-4,5):
		_box(Vector3(-.741,11.461,i*1.979),Vector3(.095,1.114,.108),METAL)
	_box(Vector3(.127,3.664,.0),Vector3(.716,5.61,1.927),TAR,6.44)
	_print(Vector3(-.272,4.251,.0),Z,Y,"P4",.893)
	for s:float in [-1.,1.]:
		var p:=Vector3(.0,6.691,s*6.718)
		_box(p,Vector3(1.983,16.448,1.846),BUNKER,4.)
		_box(p-X*1.044-Y*.586,Vector3(.191,6.783,.623),INK)
		_box(p-X*1.168-Y*.491,Vector3(.173,5.883,.213),GLOW,.422,.941)
		_stick(p+Y*3.779,p+Y*8.349-X*3.163,.816,.79,STEEL)
		_box(p-X*1.044+Y*3.664,Vector3(.213,.717,1.981),SIGNAL,5.43)
		var elbow:=Vector3(-.466,5.472,s*3.314)
		_box(elbow+X*.864,Vector3(.541,5.836,4.113),INK,6.38)
		_louvre(elbow+X*.558+Y*2.193,Z,3.484,.953,IRON_FORK,4)
		_cyl(elbow+X*.619,elbow-X*1.04,1.57,BLUE,12)
		_cyl(elbow-X*.996,elbow-X*1.196,1.752,TAR,14)
		_cyl(elbow-X*1.173,elbow-X*1.328,1.493,BLACK,14)
		_box(elbow+Y*1.717-X*.337,Vector3(1.928,.227,3.968),OXIDE,6.412)
		_box(elbow-Y*2.339-X*.443,Vector3(1.964,.391,3.968),SLATE)
		_rim(elbow-X*1.297,X,1.457,.198,OXIDE,14)
		_box(elbow+Y*4.753,Vector3(1.578,.181,4.924),INK)
		_box(elbow+Y*4.587-X*.61,Vector3(.197,.171,4.057),LAMP,.331,.97)
		if _quality>0:
			for i in 10:
				var radial:=Y.rotated(X,i*TAU*.1)*1.617
				_face(elbow-X*1.42+radial,Z*.121,Y*.163,METAL)
			_sleeve(p+Y*4.217-Z*s*2.28,Y*6.312,.468,OXIDE)
			_sleeve(p+Y*5.671-Z*s*2.28,Y*.262,.592,STEEL)
			_slack(p+Y*4.854-X*.61,p+Y*4.854-X*.61-Z*s*5.981,.397,.092)
			_slack(p-X*.577+Y*5.746,p-X*.61+Y*5.811-Z*s*6.687,.779,.132)
	return _out()

func discharge()->ArrayMesh:
	# Constant horizontal speed and gravitational fall. The cross section
	# narrows along the stream. The short flare at its foot meets the ring
	# of turbulent foam computed in skiff_water.
	var rows:int=[5,7,10,13][_quality]
	var cols:int=[6,8,11,14][_quality]
	for s:float in [-1.,1.]:
		var start:=Vector3(-1.738,5.034,s*3.314)
		var prev:=PackedVector3Array()
		for i in rows+1:
			var t:=float(i)/rows
			var path:=start-X*(2.258*t)-Y*(5.447*t*t)
			var v:=(Y*2.258-X*10.894*t).normalized()
			var w:=1.-.47*t+.244*smoothstep(.847,.973,t)
			var edge:=PackedVector3Array()
			for j in cols+1:
				var phase:=float(j)/cols
				edge.append(path+(v*.796*cos(phase*TAU)+Z*1.078*sin(phase*TAU))*w)
				if i==0 or j==0:continue
				_quad(prev[j-1],prev[j],edge[j],edge[j-1],FOAM)
				for k in 4:
					_uv[-4+k]=Vector2(phase-(1./cols if k in [0,3] else .0),t-(1./rows if k<2 else .0))
			prev=edge
		# A low annular sheet breaks into small sprays on the outside
		# of the column. It is in the same surface as the falling water.
		var foot:=Vector3(-3.969,-.161,s*3.314)
		for j in cols:
			var u:=X.rotated(Y,j*TAU/cols)
			var v:=X.rotated(Y,(j+1)*TAU/cols)
			_quad(foot+u*.455,foot+v*.455,foot+v*1.36+Y*.934,foot+u*1.36+Y*.934,FOAM)
			for k in 4:
				_uv[-4+k]=Vector2(float(j+int(k==1 or k==2))/cols,2.+float(k>=2))
	return _out()
