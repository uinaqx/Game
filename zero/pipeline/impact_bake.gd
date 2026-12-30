## Deterministic one-channel VFX atlas, including paired coverage/value
## tiles for the three surface marks. Regenerate, then import in Godot.
## godot --headless --path game --script ../pipeline/impact_bake.gd
extends SceneTree

const CELL:=128
var cloud:=FastNoiseLite.new()
var grain:=FastNoiseLite.new()

func _initialize()->void:
	cloud.seed=317
	cloud.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cloud.frequency=.031
	cloud.fractal_octaves=5
	grain.seed=22
	grain.noise_type=FastNoiseLite.TYPE_SIMPLEX
	grain.frequency=.134
	grain.fractal_octaves=3
	var atlas:=Image.create(CELL*4,CELL*6,false,Image.FORMAT_L8)
	for y in CELL*6:
		for x in CELL*4:
			var u:=float((x%CELL)-4)/(CELL-9)
			var v:=float((y%CELL)-4)/(CELL-9)
			var slot:=(y/CELL)*4+x/CELL
			var a:=clampf(mask(slot,u,v),.0,1.)
			atlas.set_pixel(x,y,Color(a,a,a))
	var result:=atlas.save_png("res://combat/impact_mask.png")
	print("Impact atlas ",atlas.get_size()," ",error_string(result))
	quit(result)

func scar(mode:int,x:float,y:float,r:float,value:bool)->float:
	var d:=cloud.get_noise_2d(x*68.,y*68.)
	var e:=grain.get_noise_2d(x*77.,y*77.)
	var a:=atan2(y,x)
	var wave:=sin(7.*a+.84)+sin(13.*a+22.*d)*.46
	var hole:=r*(1.+wave*.094+e*.18)
	var rim:=r+d*.16+e*.125
	if mode==0: # bare steel, torn curls of chipped enamel and a central pit
		var peeled:=1.-smoothstep(.36,.43,rim+.056*sin(a*12.))
		var blink:=exp(-125.*pow(hole-.27,2.))
		if value:
			var shade:=.13+.57*peeled+.21*sin(a+.61)+e*.35
			return .035+smoothstep(.16,.23,hole)*shade+blink*.18
		return maxf(peeled,(1.-smoothstep(.24,.96,rim))*(.44+e*.28))
	if mode==1: # chipped aggregate, highlights on one lip and hairline cracks
		var flake:=r+d*.16+e*.13+.042*wave
		var chip:=1.-smoothstep(.53,.59,flake)
		var grit:=smoothstep(.12,.43,e+d*.22)
		var fissure:=pow(maxf(0.,cos(8.*a+8.*d+e*1.4)),11.)*(1.-smoothstep(.29,.89,r))
		if value:
			var bevel:=sin(a+.8)*.21+d*.63+e*.45
			var shade:=.63+bevel+.25*smoothstep(.27,.44,flake)
			return smoothstep(.13,.30,hole)*shade*(1.-fissure*.86)
		return maxf(chip,maxf(fissure,(.24+grit*.89)*(1.-smoothstep(.42,.94,r))))
	# Laminate fracture, staggered radial spokes linked by broken arcs.
	var theta:=a+.051*sin(6.*a+.11)+.027*d+.004*e
	var spoke:=maxf(pow(maxf(.0,cos(theta*13.)),16.),pow(maxf(.0,cos(theta*9.+.83)),43.))
	var bridge:=pow(maxf(.0,cos((r+.034*sin(a*7.)+d*.045)*46.)),14.)
	var edge:=1.-smoothstep(.35,.95,r)
	var web:=maxf(spoke*edge,bridge*smoothstep(.0,.31,d)*edge*.75)
	var core:=1.-smoothstep(.165,.25,rim)
	if value:return smoothstep(.046,.105,hole)*(.77+e*.43+d*.41)
	return maxf(web,core)

func mask(tile:int,u:float,v:float)->float:
	# Extrude around the continuous telegraph cells to protect their mips.
	if tile==14:return 1.
	if tile==13:return smoothstep(.08,.85,clampf(u,0.,1.))+exp(-360.*pow(u-.925,2.))*.55
	if tile==11:return minf(1.,exp(-10.*pow(u-.50,2.))*.54+exp(-240.*pow(u-.5,2.))*.80)
	if minf(minf(u,1.-u),minf(v,1.-v))<.0:return .0
	var x:=2.*u-1.
	var y:=2.*v-1.
	var r:=sqrt(x*x+y*y)
	var px:=x*64.+tile*37.
	var py:=y*64.+tile*151.
	match tile:
		0: # lens scatter
			return (exp(-6.*r*r)+exp(-34.*r*r)*.27)*(1.-smoothstep(.76,1.,r))
		1: # asymmetric, incandescent particle head with a fading tail
			var shape:=(1.-smoothstep(.04,.78,absf(x)/(.85-.69*v)))*exp(-2.03*v)
			return smoothstep(0.,.115,v)*shape*1.43*(1.-smoothstep(.74,1.,v))
		2,3,15,23: # rolled smoke, coarse dust and thin residual vapour
			var d:=cloud.get_noise_2d(px,py)
			var e:=grain.get_noise_2d(px,py)
			var curl:=cloud.get_noise_2d(px+d*26.,py-e*7.)
			var edge:=1.-smoothstep(.34,1.,r)
			if tile==15:
				return edge*smoothstep(-.28,.68,.27+curl+d*.28+e*.49)
			if tile==23:
				var band:=absf(r-.52+d*.23+.12*curl)
				return (1.-smoothstep(.0,.235,band))*edge*(.59+d*.62+e*.4)
			return edge*smoothstep(-.32,.72,.23+curl*.79+d*.47+e*.29)
		4,6: # hot centreline and turbulent tongues, narrow at the bore
			var t:=1.-v
			var d:=cloud.get_noise_2d(px*1.42,py*.81)
			var e:=grain.get_noise_2d(px,py*.71)
			var curl:=cloud.get_noise_2d(px+12.*d,py+10.*e)
			var w:=.104+.32*pow(sin(PI*minf(t,1.)),.61)+.24*t
			if tile==6:w=.078+.57*sin(pow(t,.74)*PI)
			var p:=absf(x+t*(d*.46+e*.09)+.029*sin(t*16.))
			var body:=1.-smoothstep(.11,1.06,p/w-.53*curl-.22*e)
			var tongue:=smoothstep(.0,.29,1.-t+curl*.34+e*.09-.094)
			return body*tongue*(1.-smoothstep(.94,1.,t))*(1.33+e*.4+d*.31-.38*t)
		5: # irregular grit
			return 1.-smoothstep(.70,.81,maxf(absf(x+y*.27),maxf(absf(y),absf(y-x)*.76)))
		7:
			return (1.-smoothstep(.59,.96,r))*(.34+.66*smoothstep(-.42,.75,x+y))
		8:return (1.-smoothstep(0.,1.,absf(x)))*exp(-24.*y*y)
		9:return 1.-smoothstep(.25,.93,r)
		10:return 1.-smoothstep(.81,.88,maxf(maxf(absf(x),absf(y)),minf(absf(x),absf(y))*2.86))
		12:
			var line:=exp(-8.80*x*x)*.37+exp(-52.*x*x)*.89
			return line*smoothstep(.0,.05,v)*(1.-smoothstep(.14,1.,v))
		16,17,18,20,21,22:
			return scar(tile%4,x,y,r,tile>=20)
		19: # irregular glass shard
			var shape:=maxf(absf(x+.28*y)-(.47+.38*y),absf(y-.21*x)-.79)
			return 1.-smoothstep(-.02,.055,shape)
	return .0
