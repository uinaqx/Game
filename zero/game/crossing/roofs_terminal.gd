## Landmarks outside the roof route. Distances and elevations are shared by
## both runs and all graphics tiers. Only secondary steelwork drops out.
extends RefCounted

const K=preload("res://crossing/roofs_mesh.gd")
const Quarter=preload("res://crossing/roofs_quarter.gd")
const Route=preload("res://crossing/roofs_path.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const LOW:=Route.BELOW
const DARK:=Color("252d2d")
const GRAY:=Color("525a57")
const GRN:=Color("40564e")
const ENAMEL:=Color("65796f")
const CONCRETE:=Color("9e9e8f")
const WHITE:=Color("c4c2ab")
const OXIDE:=Color("984435")
const RED:=Color("b04c39")
const LAMP:=Color("efcf9e")
const LENS:=Color("b5d2c0")
var quay:Quarter
var quality:int

func _init(site:Quarter):
	quay=site
	quality=site.quality

# Cable-stayed road crossing beyond the north quay. Leave open water between
# the bridge and the fire stair so the towers silhouette against the sky.
func bridge(k:K)->void:
	var center:=Vector3(.0,-3.82,-406.)
	k.box(center,Vector3(296.,2.24,10.4),GRAY)
	k.box(center+Z*5.23+Y*.49,Vector3(296.,.51,.34),ENAMEL)
	for side:float in [-1.,1.]:
		var foot:=center+X*side*51.
		var head:=foot+Y*49.
		k.box(foot-Y*12.,Vector3(7.,24.,23.4),GRAY,K.CONCRETE)
		k.box(foot-Y*18.,Vector3(16.,8.,29.3),DARK)
		for d:float in [-1.,1.]:
			var base:=foot+Z*d*8.6
			var tip:=head+Z*d*2.
			k.beam(base-Y*1.6,tip,3.31,3.38,CONCRETE,K.CONCRETE)
			k.beam(tip,tip-Y*3.7+Z*d*.492,3.46,3.49,RED)
			k.box(tip+Y*.457,Vector3(.714,1.111,.68),K.RED,K.HAZARD)
			for j in (8 if quality else 6):
				var r:=(j+1.)/(8. if quality else 6.)
				var root:=head-Y*18.*(1.-r)
				var toe:=foot+X*d*(6.+42.*r)
				k.pipe(root+Z*(2.+2.43*(1.-r)),toe+Z*4.,.254,CONCRETE,K.METAL,3,false)
		k.box(foot+Y*14.,Vector3(2.8,3.19,14.32),CONCRETE)
	for i in range(-14,15):
		var at:=center+X*9.76*i
		k.box(at+Y*1.11+Z*4.68,Vector3(.902,.44,.577),LAMP,K.GLOW)
		if i%9==0 and i!=0:
			k.box(at-Y*11.3,Vector3(3.,23.,7.8),GRAY)

# Light rail runs through the cold stores at either end. Glazed service
# bays conceal the return of each train and carry the high voltage line.
func depot(k:K,grade:Vector3,side:float)->void:
	var out:=-X*side
	var across:=Z*side
	var paint:=OXIDE if grade.z<-100. else ENAMEL
	var at:=grade+X*side*55.
	var gate:=at+out*20.2
	var level:=at+Y*5.692
	quay.shade.block(level,Vector3(41.,1.48,10.39))
	k.box(level,Vector3(41.,1.48,10.39),paint,K.RIBS)
	k.box(level+Y*.944,Vector3(41.314,.539,10.581),GRAY)
	k.box(level+Y*1.781,Vector3(36.,1.54,8.413),GRN,K.RIBS)
	k.box(at-Y*8.87,Vector3(40.1,17.83,10.175),GRAY,K.CONCRETE)
	k.box(at-Y*.231,Vector3(41.,.34,10.43),DARK)
	k.box(gate+Y*4.972,Vector3(.918,.647,10.62),GRAY)
	k.tile(gate+Y*5.331+out*.486,across*6.148,Y*.411,WHITE,K.GAUGE,10.)
	k.tile(gate+Y*4.567+out*.131,across*3.472,Y*.162,LAMP,K.GLOW)
	quay.beacon(gate+Y*4.464+out*.412,true,5.37)
	for n:float in [-1.,1.]:
		var column:=gate+Z*4.182*n
		var wall:=at+Z*4.746*n
		k.box(column+Y*2.437,Vector3(.845,5.024,1.748),paint)
		k.box(wall+Y*2.461,Vector3(40.349,5.022,.518),GRAY,K.RIBS)
		k.tile(wall+Y*2.592+Z*.302*n,X*n*40.316,Y*4.748,paint,K.WAREHOUSE,31.+n,Vector2.ZERO,Vector2(16.,1.))
		k.box(column+Y*1.464+out*.532,Vector3(.376,2.682,.726),DARK)
		k.tile(column+Y*1.722+out*.737,across*.468,Y*.413,LENS if side*n>0. else K.RED,K.GLOW)
		k.tile(column+Y*.563+out*.737,across*.469,Y*.624,WHITE,K.GAUGE,2.)
		if quality==0:continue
		var balcony:=column+out*4.89-Y*.071
		k.box(balcony,Vector3(10.248,.572,3.61),ENAMEL,K.RIBS)
		k.tile(balcony+Y*.299-Z*n*1.612,X*10.,-Z*.183,WHITE,K.PAINT)
		for i in 3:
			var post:=balcony+out*(i-1)*4.816+Z*n*1.346
			k.box(post+Y*1.961,Vector3(.127,3.617,.144),GRAY)
			k.beam(post+Y*2.428,post+Y*3.486-Z*2.14*n,.135,.124,GRAY)
			k.beam(post-Y*4.378-Z*n*5.24,post-Y*.216,.519,.531,paint)
			k.box(post-Z*n*5.24-Y*8.664,Vector3(.628,17.364,.817),GRAY,K.CONCRETE)
		var canopy:=balcony+Y*3.688
		k.box(canopy,Vector3(10.476,.201,3.706),paint)
		k.box(canopy+Z*n*1.834,Vector3(10.552,.401,.168),GRN)
		k.box(canopy-Y*.152,Vector3(8.562,.12,.167),LENS,K.GLOW)
		k.box(balcony+Y*.876+Z*1.421*n,Vector3(9.752,.602,.111),GRAY,K.RIBS)
		k.box(balcony+Y*1.367+Z*1.421*n,Vector3(9.752,.069,.091),WHITE)

func _walls(k:K,roof:Vector3,w:float,d:float,paint:Color,id:int)->void:
	var h:=roof.y-LOW
	var core:=roof-Y*h*.5
	quay.shade.block(core,Vector3(w,h,d))
	for side:float in [-1.,1.]:
		k.tile(core+Z*d*.5*side,X*side*w,Y*h,paint,K.WAREHOUSE,id+side,Vector2.ZERO,Vector2(w*.394,roundf(h/3.48)))
		k.tile(core+X*w*.5*side,-Z*d*side,Y*h,paint,K.WAREHOUSE,id-side*3.,Vector2.ZERO,Vector2(d*.394,roundf(h/3.48)))
	k.box(roof,Vector3(w+.533,.573,d+.503),GRAY)

# The raised pump house backs onto the departure roof. Its stepped bank of
# impellers and the paired mains can be seen by looking back towards the door.
func pumps(k:K)->void:
	var wall:=Vector3(0.,.0,16.4)
	_walls(k,wall+Z*6.+Y*8.2,26.2,12.,ENAMEL,350)
	k.box(wall+Y*1.93-Z*.18,Vector3(14.2,4.73,.504),GRN,K.RIBS)
	k.box(wall+Y*4.175-Z*.58,Vector3(14.73,.253,1.248),DARK)
	k.box(wall-Y*.4-Z*.82,Vector3(14.68,.56,1.973),GRAY)
	# A low service gallery joins the buildings below the recovery height.
	# The folded gangway and gate are entirely on the far side of the gap.
	var entry:=wall-Z*1.762
	var channel:=Vector3(0.,-8.83,10.911)
	k.box(channel,Vector3(6.187,3.13,10.944),ENAMEL,K.RIBS)
	k.box(channel+Y*1.569,Vector3(6.43,.264,10.93),DARK)
	quay.shade.block(channel,Vector3(6.2,3.13,10.94))
	for j in 5:
		var brace:=channel+Y*1.769+Z*(j-2)*2.481
		k.box(brace,Vector3(6.027,.184,.206),GRAY)
		for side:float in [-1.,1.]:
			k.box(brace+X*2.658*side+Y*.471,Vector3(.251,.929,.26),GRN)
			k.box(brace+X*2.625*side+Y*.886,Vector3(.474,.094,.31),LAMP,K.GLOW)
	for j in 6:
		var toe:=entry-Y*(.224+j*.273)-Z*.13
		k.box(toe,Vector3(3.279,.269,.51),GRAY if j%2 else GRN,K.RIBS)
		k.tile(toe-Z*.263,-X*3.156,Y*.074,WHITE,K.PAINT)
	k.box(entry+Y*.597,Vector3(3.672,.162,.169),OXIDE)
	k.box(entry+Y*1.097,Vector3(3.672,.078,.089),OXIDE)
	for side:float in [-1.,1.]:
		var pivot:=entry+X*side*1.894
		k.box(pivot-Y*.281,Vector3(.264,2.977,.368),GRAY)
		k.tile(pivot-Y*.92-Z*.191,-X*.219,Y*1.482,WHITE,K.GAUGE,2.)
		k.beam(pivot-Y*1.679,pivot-Y*3.781+Z*1.816,.21,.248,OXIDE)
		k.pipe(pivot+Y*1.037,pivot+Y*3.531+Z*.984,.037,DARK,K.METAL,5)
		k.box(pivot+Y*1.212,Vector3(.244,.204,.196),RED,K.GLOW)
		var pipe_at:=channel+X*side*1.662+Y*2.248
		k.pipe(pipe_at-Z*5.436,pipe_at+Z*5.52,.389,OXIDE,K.METAL,10)
		k.pipe(pipe_at-X*side*.866-Z*5.436,pipe_at-X*side*.866+Z*5.52,.313,WHITE,K.METAL,10)
		var wing:=wall+X*side*4.4-Z*.566
		var gate:=wall+X*side*.763-Z*.47+Y*1.33
		k.box(gate,Vector3(1.493,2.886,.287),ENAMEL)
		k.tile(gate-Z*.15+Y*.471,-X*1.07,Y*.519,LENS,K.GLASS)
		for i in [-1.,1.]:
			k.tile(gate-Z*.159+Y*.471+X*float(i)*.206,-X*.044,Y*.527,GRN,K.METAL)
		k.tile(gate-Z*.151-Y*.239,-X*1.49,Y*.094,WHITE,K.PAINT)
		k.box(gate-Z*.164-X*side*.568,Vector3(.072,.473,.077),CONCRETE)
		k.box(gate+X*side*.864,Vector3(.216,3.179,.254),DARK)
		k.box(gate+X*side*.82+Y*1.502-Z*.205,Vector3(.784,.109,.167),LAMP,K.GLOW)
		quay.beacon(gate+X*side*.82+Y*1.486-Z*.41,true,4.31)
		k.box(wing+Y*1.915,Vector3(4.271,3.446,.284),GRAY)
		k.tile(wing-Z*.153+Y*1.911,-X*3.078,Y*3.078,DARK,K.AIR,side*7.)
		k.box(wing+Y*3.774-Z*.194,Vector3(2.067,.086,.177),LAMP,K.GLOW)
		quay.beacon(wing+Y*3.76-Z*.324,true,5.)
		for j in 2:
			var riser:=wall+X*(8.45+j*1.741)*side-Z*1.48
			var elbow:=riser+Y*(5.446-j*2.014)
			var paint:=OXIDE if j==0 else WHITE
			k.conduit([riser+Y*LOW,elbow-Y*.793,elbow-Y*.253+Z*.168,elbow+Z*.667,elbow+Z*1.56],.67,paint,K.METAL,10)
			for m in 3:
				k.barrel(elbow-Y*(1.26+m*4.17),Y,.768,.279,GRAY,K.METAL,10)
				k.box(elbow-Y*(1.26+m*4.17)+Z*.926,Vector3(.691,.21,1.263),GRAY)
		if quality==0:continue
		for j in 4:
			var run:=wall+X*side*(2.16+j*1.521)-Z*1.69
			k.box(run+Y*.54,Vector3(.072,1.166,.074),RED)
		k.box(wall+X*side*4.436+Y*1.102-Z*1.69,Vector3(4.646,.081,.086),RED)
	k.box(wall+Y*3.475-Z*.654,Vector3(3.541,.236,1.021),GRAY)
	k.tile(wall+Y*3.337-Z*.942,X*2.57,Z*.269,LAMP,K.GLOW)

# A pier office with a cantilevered watch room and an external escape. Keep
# its window bands to the right of the existing stair sign in the end shot.
func north(k:K)->void:
	var crown:=Vector3(12.2,7.08,-324.)
	_walls(k,crown,8.71,10.36,ENAMEL,388)
	var room:=crown+Y*1.77+Z*.933
	k.box(room,Vector3(13.76,3.54,14.7),DARK,K.RIBS)
	k.box(crown+Z*.933,Vector3(14.12,.88,15.09),OXIDE)
	k.box(room+Y*1.659,Vector3(14.351,.392,15.314),WHITE)
	k.box(room+Y*2.914,Vector3(8.32,2.08,6.4),GRAY,K.RIBS)
	k.box(room+Y*6.86,Vector3(.272,6.546,.293),WHITE)
	k.box(room+Y*10.27,Vector3(.404,.652,.404),K.RED,K.HAZARD)
	for side:float in [-1.,1.]:
		k.tile(room+X*side*6.91+Y*.183,-Z*side*14.668,Y*2.286,LENS,K.SCREEN)
		k.box(room+X*side*4.26-Y*8.,Vector3(.748,13.13,10.944),GRAY)
		k.box(room+X*side*5.87+Y*1.843+Z*6.916,Vector3(.137,.335,.143),K.RED,K.HAZARD)
	k.tile(room+Z*7.38+Y*.183,X*13.635,Y*2.286,Color("b7aa8b"),K.SCREEN)
	for i in range(-4,5):
		k.box(room+X*i*1.691+Z*7.43,Vector3(.106,2.89,.348),GRN)
	# North link span, one floor lower, continues out of the stair block.
	var link:=Vector3(8.41,-6.46,-311.26)
	k.box(link,Vector3(3.112,3.321,15.264),GRN,K.RIBS)
	k.box(link+Y*1.718,Vector3(3.514,.314,15.428),OXIDE)
	for i in 3:
		var rail:=crown-X*4.966-Y*(3.06*i+.51)
		k.box(rail,Vector3(1.808,.202,8.46),GRAY)
		k.box(rail-X*.821+Y*.777,Vector3(.111,.788,8.46),OXIDE,K.RIBS)
		var d:=1. if i%2 else -1.
		k.beam(rail+Z*d*3.32,rail-Z*d*3.32-Y*3.04,1.25,.302,GRAY)
		if quality>0:
			for v in 5:k.box(rail-X*.832+Z*2.06*(v-2)+Y*.52,Vector3(.076,1.18,.078),DARK)
			k.box(rail-X*.831+Y*1.092,Vector3(.076,.073,8.469),WHITE)
		k.box(rail+Z*4.26-Y*.234,Vector3(1.191,.12,.134),LENS,K.GLOW)

func silos(k:K,side:float,z:float)->void:
	var mid:=Vector3(32.4*side,3.94,z)
	_walls(k,mid+X*side*7.2-Y*5.99,11.2,15.6,ENAMEL,403)
	var n:=12 if quality else 8
	for j in 3:
		var top:=mid-X*side*4.05+Z*(j-1)*5.68+Y*(2.68+1.17*j)
		var h:=top.y-LOW
		k.barrel(top-Y*h*.5,Y,2.62,h,CONCRETE,K.CONCRETE,n)
		quay.shade.block(top-Y*h*.5,Vector3(4.86,h,4.86))
		k.barrel(top+Y*.61,Y,2.79,1.27,GRAY,K.METAL,n,.746)
		k.barrel(top-Y*2.401,Y,2.692,1.773,OXIDE,K.PAINT,n,-1.,false)
		k.barrel(top-Y*.19,Y,2.737,.251,WHITE,K.METAL,n,-1.,false)
		k.barrel(top-Y*6.184,Y,2.688,.39,GRN,K.METAL,n,-1.,false)
		k.pipe(top+Y*.984,top+Y*2.292,.494,DARK,K.METAL,n,false)
		k.pipe(top+Y*2.292,top+Y*2.292+X*side*7.32,.494,GRAY,K.METAL,n)
		k.pipe(top+Y*2.292+X*side*7.32,top-Y*10.+X*side*7.32,.494,GRAY,K.METAL,n,false)
		if quality>0:
			var conduit:=top-X*2.798*side
			k.pipe(conduit+Y*.18,conduit-Y*h,.091,OXIDE,K.METAL,5)
			for i in 4:k.box(conduit-Y*i*4.165,Vector3(.641,.17,1.031),GRN)
	var at:=mid-X*side*7.074-Y*3.123
	k.box(at,Vector3(2.685,.318,17.443),GRN)
	k.box(at-X*side*1.287+Y*.762,Vector3(.121,.084,17.377),OXIDE)
	for j in range(-4,5):
		k.box(at-X*side*1.287+Y*.343+Z*j*2.135,Vector3(.087,.924,.082),GRAY)
		if j%2:continue
		k.beam(at+Z*j*2.135,at+Z*j*2.135-Y*1.813+X*side*1.908,.239,.331,ENAMEL)
		k.box(at-X*side*1.326+Z*j*2.135-Y*.263,Vector3(.111,.173,1.352),LAMP,K.GLOW)
		quay.beacon(at-X*side*1.461+Z*j*2.135-Y*.292,true,4.2)
