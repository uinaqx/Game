## 海堤温室 · The old storm quay opens into two glasshouses. The service road
## along the seaward buttresses rejoins the main aisle at the ambulance bay.
extends RefCounted

const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const Aid=preload("res://front/garden_aid.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const INK:="22363a"
const DEPTH:="152830"
const PINE:="336059"
const SAGE:="77938b"
const STONE:="919e98"
const IVORY:="d4dac8"
const COPPER:="bf663a"
const MANGO:="f5b849"
const BRICK:="c83d2a"
const AQUA:="77dddb"
const PEARL:="fff6d6"

# Center, width, depth and solid height in metres. Main span bearings share
# their foundations with the feed tanks so there are no free standing posts.
const SURVEY:=[
	[-9.5,6.5,9.,11.,5.8,"wall","entry"],
	[9.5,6.5,9.,11.,5.8,"wall","entry"],
	[-10.5,-.5,1.25,3.8,5.8,"steel","rib"],
	[10.5,-3.,1.25,8.8,5.8,"steel","rib"],
	[-10.5,-14.,1.25,7.,5.8,"steel","rib"],
	[10.5,-16.,1.25,7.,5.8,"steel","rib"],
	[-10.5,-30.,1.25,6.8,5.8,"steel","rib"],
	[10.5,-29.,1.25,10.,5.8,"steel","rib"],
	[-10.5,-48.,1.25,9.,5.8,"steel","rib"],
	[10.5,-49.,1.25,8.,5.8,"steel","rib"],
	[-10.5,-61.,1.25,5.,5.8,"steel","rib"],
	[10.5,-61.,1.25,5.,5.8,"steel","rib"],
	[-4.55,-5.6,3.3,3.8,2.1,"concrete","tree"],
	[5.7,-8.,4.3,1.65,1.03,"concrete","bed"],
	[-16.5,-9.,3.1,4.,1.08,"concrete","bed"],
	[15.8,-13.,2.36,5.8,2.49,"steel","van"],
	[4.4,-19.,3.6,4.3,2.1,"concrete","tree"],
	[-4.3,-22.,5.6,2.,1.05,"concrete","bed"],
	[-17.8,-25.,4.1,2.65,2.55,"steel","chiller"],
	[16.65,-28.,3.6,1.1,1.1,"steel","case"],
	[6.2,-32.,2.6,6.1,1.11,"concrete","bed"],
	[-6.4,-37.25,5.2,1.9,2.23,"steel","valve"],
	[-15.7,-39.,3.75,4.7,2.1,"concrete","tree"],
	[3.55,-42.,4.15,1.85,1.06,"concrete","bed"],
	[15.75,-46.,2.36,5.8,2.49,"steel","van"],
	[-4.75,-52.,3.8,4.,2.1,"concrete","tree"],
	[-16.9,-55.,4.6,1.75,1.06,"concrete","bed"],
	[5.1,-57.,3.5,3.4,2.1,"concrete","tree"],
	[16.,-64.,4.5,1.5,1.08,"steel","case"],
	[-4.4,-68.5,5.6,1.,1.13,"concrete","roadblock"],
	[-15.85,-72.,2.36,5.8,2.49,"steel","van"],
	[6.65,-80.6,5.8,2.36,2.49,"steel","ambulance"],
	[11.65,-80.22,1.3,1.6,2.02,"steel","charger"],
	[-8.9,-84.,4.15,4.1,2.1,"concrete","tree"],
	[15.45,-90.,5.3,1.1,1.13,"concrete","roadblock"],
	[-1.75,-94.,6.3,1.15,1.13,"concrete","roadblock"],
	[-16.5,-98.,3.6,5.5,2.55,"steel","chiller"],
	[7.4,-100.,2.36,5.8,2.49,"steel","van"]
]

static func plan()->Dictionary:
	var blocks:=[]
	for row in SURVEY:
		blocks.append({"rect":Rect2(row[0]-row[2]*.5,row[1]-row[3]*.5,row[2],row[3]),"h":row[4],"type":row[5]})
	return {
		"name":"海堤温室","operation":true,"site":18,
		"bounds":Rect2(-21.,-110.,42.,122.),"spawn":Vector3(0.,0.,4.),
		"exit":Vector3(-3.,0.,-108.3),"gate_x":-3.,
		"blocks":blocks,
		"groups":[
			[Vector3(-6.4,0.,-13.2),Vector3(6.9,0.,-15.8),Vector3(-16.,0.,-18.),Vector3(13.5,0.,-21.7),Vector3(-2.1,0.,-24.5)],
			[Vector3(-12.7,0.,-41.),Vector3(4.,0.,-44.),Vector3(18.65,0.,-39.4),Vector3(-3.,0.,-49.),Vector3(-17.,0.,-57.6)],
			[Vector3(8.7,0.,-64.9),Vector3(.44,0.,-72.),Vector3(-12.9,0.,-70.7),Vector3(15.76,0.,-69.),Vector3(-5.5,0.,-75.)],
			[Vector3(17.,0.,-92.),Vector3(-13.9,0.,-89.),Vector3(-2.4,0.,-96.),Vector3(5.2,0.,-95.4)]
		],"snipers":[11,15],
		"stations":[[Vector3(-4.94,0.,-35.4),Vector3(-7.86,0.,-35.4)],
				[Vector3(8.61,0.,-78.45),Vector3(11.65,0.,-78.45)]],
		"handles":[[Vector3(-4.94,1.57,-36.116),Vector3(-7.86,1.57,-36.116)],
				[Vector3(8.616,1.063,-79.106),Vector3(11.65,1.028,-79.25)]],
		"ground":"686f6c","sky":"516671","horizon":"c3c4b8","sun":"eee6d7",
		"sun_dir":Vector3(.66,.76,-.39).normalized(),"fog":.0056,"wet":true,"slab":Rect2(-22.,-116.,44.,130.),"weather":"drizzle"
	}

var k:Kit
var rich:=false

func build(kit:Kit,_layout:Dictionary)->void:
	k=kit
	rich=k.tier>0
	k.rng.seed=1216
	_threshold()
	_nave()
	_experiment()
	_fence()
	_markings()
	for i in SURVEY.size():
		var row:Array=SURVEY[i]
		var size:=Vector3(row[2],row[4],row[3])
		k.rng.seed=3157+i*97
		k.layer=k.structure
		k.push(Vector3(row[0],0.,row[1]))
		match row[6]:
			"entry":_wall(signf(row[0]))
			"rib":_buttress(size,i)
			"bed","tree":_basin(size,row[6]=="tree",i)
			"chiller":_chiller(size)
			"case","roadblock":_divider(size,row[6]=="case")
			"valve":_manifold()
			"charger":_charger()
			"van","ambulance":
				var medical:bool=row[6]=="ambulance"
				k.push(O,-PI*.5 if medical else PI if i%2==0 else 0.)
				_vehicle(medical,i)
				k.pop()
		k.pop()
	k.layer=k.background
	_shore()
	k.layer=k.structure
	k=null

func _threshold()->void:
	# A covered receiving lock. The lamps deliberately stop at the threshold.
	k.box(Vector3(0.,5.72,6.5),Vector3(10.,.34,11.),STONE,F.CAST)
	k.box(Vector3(0.,2.85,12.3),Vector3(42.,5.8,.6),SAGE,F.CAST)
	k.push(Z*11.91,PI)
	k.box(Y*2.35,Vector3(8.,4.7,.25),INK,F.ROLLER)
	k.box(Y*4.74,Vector3(8.9,.4,.5),SAGE)
	k.face(Vector3(0.,1.3,.132),X*7.9,Y*.23,MANGO,F.CAUTION)
	k.text("样本转运",Vector3(0.,2.8,.134),.59,IVORY)
	k.pop()
	for x:float in [-17.5,17.5]:
		k.push(Vector3(x,0.,11.81),PI)
		k.box(Y*2.2,Vector3(5.,4.4,.5),INK,F.ROLLER)
		k.text("装卸区",Vector3(0.,3.3,.261),.48,IVORY)
		k.pop()
	for z:float in [1.17,6.5,11.3]:
		k.box(Vector3(0.,5.,z),Vector3(10.,1.14,.45),INK)
		k.box(Vector3(0.,4.45,z),Vector3(10.2,.13,.56),SAGE)
		k.box(Vector3(0.,4.27,z),Vector3(5.,.13,.32),PEARL,F.LIT)
		k.halo(Vector3(0.,4.2,z),PEARL,.65)
		for s:float in [-1.,1.]:
			k.beam(Vector3(4.94*s,3.,z),Vector3(3.4*s,4.81,z),.41,.54,SAGE)
	# The depot identification is readable on the return view.
	k.push(Vector3(0.,4.97,.92),PI)
	k.face(O,X*7.,Y*.81,PINE)
	k.text("港北物流",Z*.01,.48,IVORY)
	k.pop()

func _wall(s:float)->void:
	k.box(Y*2.9,Vector3(9.,5.8,11.),"637874",F.CAST)
	for side:float in [-1.,1.]:
		k.push(X*4.5*side,PI*.5*side)
		k.face(Vector3(0.,2.73,.012),X*10.98,Y*3.2,"94a59c",F.TILE)
		k.face(Vector3(0.,1.16,.027),X*10.97,Y*.23,COPPER,F.PAINT)
		for x:float in [-5.07,.0,5.07]:
			k.box(Vector3(x,2.88,.09),Vector3(.49,5.76,.18),INK)
			k.box(Vector3(x,1.25,.19),Vector3(.52,2.5,.1),MANGO,F.CAUTION)
			k.face(Vector3(x,2.98,.2),X*.19,Y*.55,PEARL,F.LIT)
		k.pop()
	k.push(Vector3(0.,0.,-5.5),PI)
	k.face(Y*2.3+Z*.011,X*8.9,Y*2.2,INK,F.GRILLE)
	k.text("检疫通道",Y*4.2+Z*.014,.51,IVORY)
	k.pop()
	if rich:
		k.tube(Vector3(-4.27*s,4.2,5.5),Vector3(-4.27*s,4.2,-5.5),.16,COPPER,8)
		k.tube(Vector3(-4.37*s,3.83,5.5),Vector3(-4.37*s,3.83,-5.5),.093,SAGE,7)

func _arc(i:int,z:float)->Vector3:
	# A segmental barrel vault. Both ends spring from 5.8 m.
	var t:float=(i-6)*.169
	return Vector3(sin(t)*12.36,5.8+(cos(t)-cos(1.014))*12.36,z)

func _annex(i:int,z:float)->Vector3:
	return Vector3(-21.+1.75*i,5.8+minf(i,6.-i)*.88,z)

func _nave()->void:
	for i in 13:
		var p:=_arc(i,-31.)
		k.box(p,Vector3(.26,.27,64.55) if i%6==0 else Vector3(.092,.132,64.1),SAGE if i%6 else PINE)
	for i in 6:
		k.box(_annex(i,-31.),Vector3(.125,.156,64.4),SAGE)
	for m in 17:
		var z:=1.-4.*m
		var heavy:=m%4==0
		var mid:=m%2==0
		if not rich and not mid:continue
		k.layer=k.structure if heavy or mid else k.fine
		for i in 12:
			var a:=_arc(i,z)
			var b:=_arc(i+1,z)
			var u:=.74 if heavy else .29
			var under:=a-Y*u
			var end:=b-Y*u
			if mid:
				k.beam(a,b,.32 if heavy else .154,.32 if heavy else .168,IVORY)
				if heavy:
					k.beam(under,end,.21,.16,PINE)
					k.beam(under if i%2==0 else a,b if i%2==0 else end,.09,.102,SAGE)
					if i%2==0:k.beam(a,under,.2,.174,INK)
			else:
				k.face((a+b)*.5-Y*.046,b-a,Z*.089,IVORY)
				k.face((a+b)*.5+Y*.046,b-a,-Z*.089,IVORY)
		for j in 2:
			k.beam(_annex(j*3,z),_annex(j*3+3,z),.18 if heavy else .09,.22,SAGE)
		if not heavy:continue
		for side:float in [-1.,1.]:
			k.beam(Vector3(10.48*side,3.58,z),_arc(6+int(side)*4,z)-Y*.71,.3,.33,COPPER)
			k.box(Vector3(10.5*side,4.95,z),Vector3(.57,2.15,.67),IVORY)
			k.beam(_arc(6+int(side)*2,z)-Y*.68,Vector3(3.85*side,6.27,z),.055,.064,INK)
			k.box(Vector3(3.85*side,6.28,z),Vector3(.29,.16,4.41),INK)
			k.face(Vector3(3.85*side,6.188,z),X*.246,Z*4.29,"effbdd",F.LIT)
		k.box(Vector3(0.,6.45,z),Vector3(21.,.17,.18),PINE)
		k.box(Vector3(-15.7,5.51,z),Vector3(10.62,.26,.19),IVORY)
	k.layer=k.structure
	for s:float in [-1.,1.]:
		k.box(Vector3(3.85*s,6.42,-31.),Vector3(.142,.18,64.1),INK)
		k.box(Vector3(10.5*s,5.13,-31.),Vector3(.64,.44,64.7),PINE)
		k.tube(Vector3(10.12*s,4.88,-63.),Vector3(10.12*s,4.88,1.),.134,COPPER,7)
		k.tube(Vector3(7.85*s,5.4,-63.),Vector3(7.85*s,5.4,1.),.071,SAGE,7)
		for m in 8:
			var p:=Vector3(7.85*s,5.4,-3.-m*8.)
			k.box(p-Y*.096,Vector3(.154,.241,.146),INK)
			k.box(p-Y*.233,Vector3(.28,.065,.28),COPPER)
			if rich:k.beam(p,_arc(6+int(s)*4,p.z),.047,.058,SAGE)
	# A pair of rolling fan shutters links the high points of the arches.
	for m in [1,3]:
		var z:float=1.-16.*m
		var p:=Vector3(0.,8.56,z)
		k.box(p,Vector3(5.5,3.27,.47),PINE,F.RIB)
		k.box(p-Y*2.2,Vector3(5.81,1.3,.56),INK)
		k.box(p-Y*2.79,Vector3(5.84,.10,.65),MANGO)
		k.text("东岸研究所" if m==1 else "转运区",p-Y*2.22+Z*.302,.68,IVORY)
		k.text("实验区",p-Y*2.23-Z*.303,.68,IVORY,0.,PI)
		for dx:float in [-1.27,1.27]:
			var hub:=p+X*dx
			k.tube(hub-Z*.27,hub+Z*.27,1.14,INK,16,F.GRILLE)
			for s:float in [-1.,1.]:
				k.push(hub+Z*.29*s,PI if s<0. else 0.)
				k.ring(O,.996,1.11,SAGE,18)
				for j in 5:
					var u:=Y.rotated(Z,j*TAU/5.)
					k.vane(O,u*.574,u*.79,u.rotated(Z,PI*.5)*.31,"8caba4")
				k.tube(Z*.01,Z*.104,.262,COPPER,8)
				k.pop()
	for z:float in [-63.,1.]:
		for i in 13:
			var pos:=_arc(i,z)
			k.beam(pos,Vector3(pos.x,5.2,z),.117,.12,SAGE)
		k.box(Vector3(0.,5.14,z),Vector3(21.,.36,.32),PINE)
		for side:float in [-1.,1.]:
			k.beam(Vector3(side*10.5,5.28,z),Vector3(side*5.8,9.44,z),.222,.196,SAGE)
	for j in 8:
		var p:=Vector3(10.5,4.34,-3.-j*8.)
		k.box(p,Vector3(.43,1.18,7.92),SAGE,F.GRILLE)
		k.box(p-Y*.64,Vector3(.49,.158,8.),IVORY)
		for side:float in [-1.,1.]:
			k.push(p+X*.255*side,PI*.5*side)
			k.face(O,X*1.69,Y*1.18,PINE)
			k.text("0"+str(j+1),Z*.01,.67,PEARL)
			k.pop()

func _buttress(s:Vector3,i:int)->void:
	k.box(Y*.624,Vector3(s.x,1.25,s.z),STONE,F.CAST)
	k.box(Y*3.46,Vector3(.82,4.67,s.z),PINE,F.RIB)
	k.box(Y*1.27,Vector3(s.x,.24,s.z),INK)
	for side:float in [-1.,1.]:
		k.push(X*.472*side,side*PI*.5)
		k.box(Y*2.85,Vector3(s.z-.37,2.71,.19),"345061",F.GLASS)
		k.box(Y*4.28,Vector3(s.z,.158,.21),SAGE)
		k.face(Vector3(0.,3.84,.098),X*(s.z-.38),Y*.07,"b5dacd",F.LIT)
		var span:=ceili(s.z/2.3)
		for j in span+1:
			var x:float=(float(j)/span-.5)*(s.z-.24)
			k.box(Vector3(x,2.69,.039),Vector3(.161,5.37,.25),IVORY if j==0 or j==span else SAGE)
		k.face(Vector3(0.,1.,.158),X*(s.z-.02),Y*.123,COPPER,F.PAINT)
		k.pop()
		k.push(Z*side*s.z*.5,PI if side<0. else 0.)
		k.face(Vector3(0.,2.82,.01),X*.71,Y*2.59,INK,F.GRILLE)
		k.face(Vector3(0.,1.79,.022),X*.685,Y*.118,MANGO,F.CAUTION)
		k.text("B"+str(1+i%2),Vector3(0.,2.67,.023),.306,IVORY)
		k.pop()

# Irregular two-tier crown. Unlike a solid sphere the lower skirt breaks
# the silhouette into individual lobes with a backlit fringe of leaf tips.
const GREENS:=["28594a","33714b","517e3d","75963e","93af4a","aab757"]
const BASIL:=["1a433c","2c694e","4f8c52","6e9d46","9aa945","b9c954"]
const TWIG:="685039"
func _lobe(p:Vector3,r:Vector3,n:int,tint:Color,steps:int=7)->void:
	var prev:=p+r*X
	var tip:=p+Y*r.y
	var root:=p-Y*r.y*.73
	for j in steps:
		var a:=TAU*(j+1)/steps
		var end:=p+r*Vector3(cos(a),k.rng.randf_range(-.38,.42),sin(a))*k.rng.randf_range(.79,1.19)
		if j==steps-1:end=p+r*X
		k.tri(tip,end,prev,tint.lightened(k.rng.randf()*.109),F.LEAF)
		k.tri(root,prev,end,tint.darkened(.22+.11*k.rng.randf()),F.LEAF)
		if n>0 and j%n==0:
			var u:=end-p
			var back:=end-u*.21
			var pt:=end+.34*u-Y*r.y*k.rng.randf_range(.46,.89)
			var rim:=u.cross(Y).normalized()*.124*r.x
			k.tri(back+rim,back-rim,pt,tint.lightened(.085),F.LEAF)
			k.tri(back-rim,back+rim,pt,tint.darkened(.08),F.LEAF)
		prev=end

func _tree(id:int)->void:
	var stem:=Vector3(k.rng.randf_range(-.44,.44),3.01,.36)
	var bend:=stem+Vector3(k.rng.randf_range(-.95,.32),1.4,-.7)
	k.tube(Y*1.1,stem,.391,TWIG,7,F.RUBBER,false,.24)
	k.tube(stem,bend,.243,"79543b",7,F.RUBBER,false,.152)
	var count:=7 if rich else 5
	for j in count:
		var a:=j*2.4+id
		var dir:=X.rotated(Y,a)
		var r:float=k.rng.randf_range(1.35,2.24)
		var branch:=stem.lerp(bend,j/float(count))
		var mid:=branch+dir*r*.69+Y*.57
		var end:=branch+dir*r+Y*(1.12+.85*j/float(count))
		k.tube(branch,mid,.139,TWIG,5,F.RUBBER,false,.083)
		k.tube(mid,end,.084,"765a3f",5,F.RUBBER,false,.047)
		_lobe(end,Vector3(1.48,.79,1.26),2,Color(GREENS[1+j%3]))
		if rich:
			var fork:=mid+dir.rotated(Y,1.24)*.94+Y*.49
			k.tube(mid,fork,.065,TWIG,4,F.RUBBER,false,.028)
			_lobe(fork,Vector3(1.,.57,.9),2,Color(BASIL[1+j%3]),6)
			_lobe(end+Y*.595+dir*.241,Vector3(.94,.46,1.04),2,Color(BASIL[3+j%2]),6)
			for m in 4:
				var pt:=end+dir.rotated(Y,1.6*m)*1.24
				_rosette(pt,.67,4,false)
		if j%2==0:_vine(end+dir*.85,k.rng.randf_range(.8,1.55))
	_lobe(bend+Y*2.,Vector3(2.44,1.44,2.41),1,Color(GREENS[2]),9)
	if rich:
		for j in 4:
			var start:=bend+Y*(1.41+.32*j)
			var dir:=X.rotated(Y,j*2.38)
			_lobe(start+dir*1.28,Vector3(1.51,.74,1.42),2,Color(GREENS[3+j%2]))

func _vine(p:Vector3,h:float)->void:
	var count:=int(h*(7. if rich else 4.))+1
	var start:=p
	for i in count:
		var t:=float(i+1)/count
		var end:=p-Y*t*h+X*.058*sin(9.*t)
		var dir:=X.rotated(Y,i*2.64)
		var len:=.23-.109*t
		var tip:=start+dir*len-Y*.197
		var edge:=end+dir.cross(Y)*len*.69
		var col:String=BASIL[2+(i%3)]
		k.tri(start,edge,tip,col,F.LEAF)
		k.tri(start,tip,edge,col,F.LEAF)
		if rich:k.face((start+end)*.5,X*.022,start-end,"627334",F.LEAF)
		start=end

func _rosette(p:Vector3,r:float,n:int,flower:bool)->void:
	var phase:=p.z*2.97+p.x
	for i in n:
		var dir:=X.rotated(Y,phase+i*2.397)
		var rise:=k.rng.randf_range(.47,1.14)
		var len:=r*k.rng.randf_range(.67,1.13)
		var elbow:=p+(dir*.42+Y*rise)*len*.78
		var rim:=dir.cross(Y)*len*.18
		var tip:=p+(dir+Y*(rise-.38))*len
		var tint:Color=Color(BASIL[i%5+1])
		if flower and i<2:
			tint=Color("e75930" if i==0 else "f3a91d")
			tip=p+dir*len*.39+Y*len*1.38
		if rich:
			var level:=elbow-Y*len*.106
			k.quad(k.frame*p,k.frame*(level+rim),k.frame*tip,k.frame*elbow,Y,k.shade(tint,F.LEAF))
			k.quad(k.frame*p,k.frame*elbow,k.frame*tip,k.frame*(level-rim),Y,k.shade(tint.darkened(.17),F.LEAF))
			k.quad(k.frame*p,k.frame*(level-rim),k.frame*tip,k.frame*(level+rim),-Y,k.shade(tint.darkened(.27),F.LEAF))
		else:
			k.quad(k.frame*p,k.frame*(elbow+rim),k.frame*tip,k.frame*(elbow-rim),Y,k.shade(tint,F.LEAF))
			k.quad(k.frame*p,k.frame*(elbow-rim),k.frame*tip,k.frame*(elbow+rim),-Y,k.shade(tint,F.LEAF))

func _basin(size:Vector3,tree:bool,id:int)->void:
	var h:=1.21 if tree else size.y-.08
	k.box(Y*.151,Vector3(size.x-.18,.302,size.z-.19),INK)
	k.box(Y*(h+.175)*.5,Vector3(size.x-.055,h-.175,size.z-.055),"afb4a1",F.CAST)
	k.box(Y*(h-.076),Vector3(size.x,.166,size.z),PINE,F.ENAMEL)
	k.face(Y*(h+.025),X*(size.x-.264),-Z*(size.z-.264),"38271d",F.RUBBER)
	for side:float in [-1.,1.]:
		k.push(Z*side*(size.z*.5-.022),PI if side<0. else 0.)
		k.face(Y*.348,X*(size.x-.054),Y*.114,COPPER,F.PAINT)
		k.face(Y*.62,X*(size.x-.34),Y*.383,SAGE,F.GRILLE)
		k.face(Y*.62+Z*.013,X*1.24,Y*.462,INK)
		k.text("0"+str(1+id%9),Y*.616+Z*.021,.294,IVORY)
		if rich:
			for x:float in [-.5,.5]:
				k.face(Vector3(x,.618,.027),X*.054,Y*.201,AQUA,F.LIT)
		k.pop()
		k.push(X*side*(size.x*.5-.022),PI*.5*side)
		k.face(Y*.348,X*(size.z-.06),Y*.114,COPPER,F.PAINT)
		k.face(Y*.599,X*(size.z-.381),Y*.266,INK,F.GRILLE)
		k.pop()
	if tree:
		_tree(id)
		# Thick root ball and runners fill the space below head height.
		_lobe(Y*1.61,Vector3(size.x*.428,.62,size.z*.432),2,Color("354f32"))
	var count:=int((size.x+size.z)*(2.6 if rich else 1.16))
	for i in count:
		var angle:=TAU*i/count
		var radius:=Vector3(cos(angle),0.,sin(angle))
		radius/=maxf(absf(radius.x),absf(radius.z))
		var center:=radius*(size-Vector3(.62,0.,.62))*.5+Y*(h+.024)
		var height:=k.rng.randf_range(.67,1.12) if tree else k.rng.randf_range(.26,.51)
		_rosette(center,height,8 if rich else 5,i%5==1)
		if rich and i%2==0:
			_rosette(center*.51+Y*.49*h,height*.75,6,i%3==0)
		if i%3==0:
			var p:=radius*(size*.5+Vector3(.016,0.,.016))+Y*h
			_vine(p,k.rng.randf_range(.21,.54))
	if rich:
		for i in 35:
			var at:=Vector3(k.rng.randf_range(-.5,.5),.026,k.rng.randf_range(-.5,.5))*(size+Vector3(3.14,0.,2.64))
			at.y=.024
			var u:=X.rotated(Y,i*2.397)
			k.tri(at+u*.157,at-u*.034+u.cross(Y)*.081,at-u*.077,BASIL[i%4+1],F.LEAF)

func _experiment()->void:
	# Window sill, shadow box and shared coolant loop behind the glass.
	k.push(Vector3(-21.,0.,-31.),PI*.5)
	k.box(Vector3(0.,.64,-1.9),Vector3(65.,1.28,3.82),SAGE,F.CAST)
	k.box(Vector3(0.,5.23,-1.98),Vector3(65.,1.73,3.96),PINE,F.RIB)
	k.box(Vector3(0.,2.82,-3.52),Vector3(65.,3.92,.38),DEPTH,F.GRILLE)
	k.tube(Vector3(-32.,3.86,-1.75),Vector3(32.,3.86,-1.75),.18,COPPER,7)
	for y:float in [1.21,3.45,4.38,5.8]:
		k.box(Vector3(0.,y,.02),Vector3(65.,.161,.209),IVORY)
	for j in 9:
		var p:=X*(j*8.-32.)
		k.box(p+Y*2.92,Vector3(.42,5.86,.42),SAGE)
		if j==8:break
		k.box(p+Y*2.77+X*4.,Vector3(.115,3.42,.17),SAGE)
		if j%3==0:
			k.box(p+X*4.+Y*2.4-Z*.15,Vector3(7.69,4.61,.31),INK,F.ROLLER)
			k.face(p+X*4.+Y*.79+Z*.028,X*7.69,Y*.186,MANGO,F.CAUTION)
			k.face(p+X*4.+Y*3.02+Z*.113,X*4.,Y*.84,PINE,F.ENAMEL)
			k.text("冷却循环" if j else "样本冷藏",p+X*4.+Y*3.02+Z*.126,.45,IVORY)
		else:
			for i in 3:
				var base:=p+Vector3(1.42+i*2.46,1.19,-1.66)
				var tip:=base+Y*(2.34-.2*i)
				k.tube(base,tip,.83,"658c85" if i else SAGE,9,F.INOX)
				k.tube(tip,tip+Y*.225,.82,IVORY,9,F.INOX,false,.51)
				k.tube(tip,base+Y*2.73,.123,COPPER,6)
				k.box(base+Vector3(0.,.97,.798),Vector3(.42,1.47,.18),INK)
				k.face(base+Vector3(0.,.97,.902),X*.132,Y*1.23,AQUA,F.LIT)
		k.box(p+Vector3(4.,4.26,-.64),Vector3(5.8,.114,.21),PEARL,F.LIT)
		k.text("实验区" if j%2 else "运维中心",p+Vector3(4.,5.12,.039),.51,IVORY)
	k.pop()
	# Strings of marked sample baskets hang from tracks over the left span.
	k.layer=k.background
	for x:float in [-16.8,-8.47,8.47]:
		k.box(Vector3(x,5.77,-31.),Vector3(.11,.14,64.),SAGE)
		for i in 12 if rich else 7:
			var p:=Vector3(x,5.77,k.rng.randf_range(-62.,.3))
			var base:=p-Y*k.rng.randf_range(.39,1.17)
			k.beam(p,base,.049,.05,INK)
			k.tube(base,base+Y*.38,.289,COPPER,6,F.ENAMEL,true,.435)
			_lobe(base+Y*.48,Vector3(.74,.35,.68),0,Color(BASIL[2+i%3]),6)
			_vine(base+Z*.421,k.rng.randf_range(.59,1.57))

func _fence()->void:
	k.layer=k.structure
	for side:float in [-1.,1.]:
		k.push(Vector3(side*21.26,0.,-49.),-side*PI*.5)
		k.box(Y*.38,Vector3(124.,.765,.52),"87938a",F.CAST)
		k.box(Y*.842,Vector3(124.,.16,.512),INK)
		k.box(Y*1.31,Vector3(124.,.102,.133),SAGE)
		for j in 32:
			var p:=X*(j*4.-62.)
			k.box(p+Y*.781,Vector3(.157,1.35,.178),PINE)
			if j%2==0:k.face(p+Y*.456+Z*.268,X*1.83,Y*.18,IVORY if j%4 else MANGO,F.PAINT)
			if j%6==0:_mast(p)
		k.pop()
	# An elevated service line leads around the laboratory's west retaining wall.
	k.box(Vector3(-21.64,2.73,6.82),Vector3(1.34,5.46,11.62),PINE,F.CAST)
	k.box(Vector3(-21.67,1.21,-86.8),Vector3(1.32,2.42,46.4),"87938a",F.CAST)
	for y:float in [1.46,1.83]:
		k.tube(Vector3(-21.02,y,-63.4),Vector3(-21.02,y,-110.),.147,COPPER,7)
	for j in 10:
		var p:=Vector3(-22.,2.3,-65.1-j*4.8)
		_lobe(p+Y*.38,Vector3(2.5,1.23,2.94),2,Color(GREENS[j%3]))
		if rich:_vine(p+X*1.19,1.33)
	# Split crash gates are parked on the wall. Leave the skyline unobstructed.
	k.push(Vector3(-3.,0.,-110.37))
	for side:float in [-1.,1.]:
		var span:float=17.+3.*side
		k.box(X*(span*.5+4.)*side+Y*1.1,Vector3(span,2.22,.73),STONE,F.CAST)
		k.box(X*(span*.5+4.)*side+Y*2.22,Vector3(span,.17,.81),PINE)
		k.push(X*side*4.86)
		k.box(Y*2.2,Vector3(1.61,4.41,1.23),INK,F.RIB)
		k.box(Y*4.27,Vector3(1.78,.23,1.44),IVORY)
		k.face(Y*2.173+Z*.638,X*1.16,Y*3.74,PINE,F.ENAMEL)
		k.face(Y*.88+Z*.661,X*1.115,Y*.966,MANGO,F.CAUTION)
		k.face(Y*3.73+Z*.667,X*.85,Y*.151,AQUA,F.LIT)
		k.halo(Y*3.73+Z*.731,AQUA,.64)
		k.text("R2",Y*2.53+Z*.664,.52,IVORY)
		k.text("安全出口",Y*1.918+Z*.664,.236,IVORY)
		k.box(Vector3(3.*side,1.67,.15),Vector3(4.4,3.34,.41),SAGE,F.RIB)
		k.box(Vector3(3.*side,1.35,.44),Vector3(4.4,.29,.13),MANGO,F.CAUTION)
		k.pop()
		k.box(Vector3(4.32*side,.62,-10.14),Vector3(.38,1.08,18.28),SAGE,F.CAST)
	k.box(Vector3(0.,-.07,-11.44),Vector3(9.14,.12,26.),STONE,F.CAST)
	k.pop()

func _mast(p:Vector3)->void:
	var at:=p+Y*7.17
	k.tube(p+Y*.64,at,.142,INK,6,F.STEEL,false,.084)
	k.beam(at,at+Vector3(0.,.31,1.52),.1,.092,SAGE)
	k.box(at+Vector3(0.,.32,1.76),Vector3(.5,.16,.98),INK)
	k.face(at+Vector3(0.,.231,1.76),X*.412,Z*.873,PEARL,F.LIT)

func _paint(x:float,z:float,w:float,d:float,c,y:float=.012)->void:
	k.face(Vector3(x,y,z),X*w,-Z*d,c,F.PAINT)

func _markings()->void:
	k.layer=k.background
	for s:float in [-1.,1.]:
		_paint(s*2.69,-26.,.105,75.,IVORY)
		_paint(s*2.94,-26.,.072,75.,MANGO)
		_paint(s*9.2,-31.,.267,63.8,INK)
		_paint(s*9.2,-31.,.168,63.8,SAGE,.022)
		_paint(s*3.93,-31.,.026,63.8,INK)
		_paint(16.+s*3.,-49.,.103,121.,IVORY)
		_paint(-3.+s*3.45,-101.,.147,17.7,MANGO)
		for z:float in [-1.,-29.,-62.,-84.,-107.]:
			for j in 4:
				_paint((.46+.741*j)*s-(3. if z<-84. else 0.),z,.51,1.97,IVORY,.025)
	for m in 18:
		_paint(0.,5.-m*4.,.086,1.3,"dbc776")
		_paint(16.,5.-m*6.,.124,2.55,IVORY)
	for z:float in [-78.7,-82.7,-86.7,-90.7]:
		_paint(7.39,z,9.9,.116,IVORY)
		_paint(2.49,z,.113,1.1,IVORY)
	_paint(12.3,-84.7,.12,12.,IVORY)
	for m in 14:
		_paint(12.93,-79.06-m*.814,1.,.381,MANGO)
	for z:float in [-3.,-13.,-36.,-60.,-96.]:
		k.push(Vector3(-3. if z<-90. else 0.,.031,z))
		k.tri(X*-.66,X*.66,-Z*1.15,IVORY,F.PAINT)
		k.face(Z*.569,X*.403,-Z*1.145,IVORY,F.PAINT)
		k.pop()
	for m in 9:
		_paint(0.,1.-m*8.,18.34,.028,INK)
		if rich:
			for j in 19:
				for s:float in [-1.,1.]:
					_paint(s*9.2,1.-m*8.-j*.423,.156,.112,INK,.029)

func _divider(s:Vector3,metal:bool)->void:
	k.box(Y*.183,Vector3(s.x,.36,s.z),INK if metal else STONE,F.CAST)
	k.box(Y*(s.y+.26)*.5,Vector3(s.x-.13,s.y-.26,s.z-.086),PINE if metal else "a6afa2",F.RIB if metal else F.CAST)
	k.box(Y*(s.y-.081),Vector3(s.x,.162,s.z),SAGE if metal else IVORY)
	for side:float in [-1.,1.]:
		k.push(Z*(s.z*.5-.015)*side,PI if side<0. else 0.)
		if metal:
			k.face(Y*.65,X*1.83,Y*.49,INK)
			k.text("样本冷藏",Y*.65+Z*.021,.248,IVORY)
			for dx:float in [-1.,1.]:k.box(X*(s.x*.5-.271)*dx+Y*.595,Vector3(.172,.71,.068),COPPER)
		else:
			k.face(Y*.703,X*(s.x-.21),Y*.231,MANGO,F.CAUTION)
			for dx:float in [-1.,1.]:k.face(X*(s.x*.5-.37)*dx+Y*.455,X*.417,Y*.148,BRICK)
		k.pop()

func _chiller(s:Vector3)->void:
	k.box(Y*1.24,Vector3(s.x,2.43,s.z),SAGE,F.RIB)
	k.box(Y*2.447,Vector3(s.x,.206,s.z),INK)
	k.box(Y*.24,Vector3(s.x,.471,s.z),INK,F.GRILLE)
	for side:float in [-1.,1.]:
		k.push(Z*(s.z*.5+.013)*side,PI if side<0. else 0.)
		k.face(Y*1.369,X*(s.x-.49),Y*1.56,INK,F.GRILLE)
		k.face(Y*1.369,X*.133,Y*1.62,SAGE)
		k.face(Y*2.205,X*(s.x-.49),Y*.06,COPPER)
		k.text("冷却循环",Y*1.52+Z*.021,.314,IVORY)
		k.pop()
		k.push(X*(s.x*.5+.01)*side,PI*.5*side)
		k.face(Y*1.28,X*(s.z-.617),Y*1.46,PINE,F.GRILLE)
		k.face(Y*1.83+Z*.004,X*1.61,Y*.083,MANGO,F.CAUTION)
		k.pop()
	for j in 2:
		var p:=Vector3(-.86+1.72*j,2.555,0.)
		k.cylinder(p,.762,.083,SAGE,10)
		k.cylinder(p+Y*.058,.661,.044,INK,10,F.GRILLE)

func _vehicle(medic:bool,id:int)->void:
	var shell:=("e4e5d3" if medic else "9ca990" if id%2==0 else "81a59e")
	var band:=("d34821" if medic else PINE)
	var window:="142c38"
	var trim:=.073 if rich else 0.
	# Deep sill, continuous box, separate cowl and raked windscreen.
	k.box(Y*.453,Vector3(2.18,.42,5.62),INK,F.RUBBER)
	if medic:
		k.push(O,PI*.5)
		Aid.new().cabin(k,shell,band)
		k.pop()
	else:
		k.box(Y*.937,Vector3(2.31,.916,5.71),shell,F.ENAMEL,trim)
		k.box(Vector3(0.,1.88,-.831),Vector3(2.3,1.121,4.032),shell,F.ENAMEL,trim)
	k.box(Vector3(0.,2.431,-.825),Vector3(2.22,.116,4.),IVORY,F.ENAMEL)
	k.box(Vector3(0.,1.395,2.495),Vector3(2.25,.135,.648),shell,F.ENAMEL,trim)
	k.box(Vector3(0.,1.806,1.506),Vector3(2.161,.827,.722),window,F.GLASS)
	k.orient(Vector3(0.,1.791,2.101),Basis(X,-.609))
	k.box(O,Vector3(2.166,.971,.137),window,F.GLASS)
	for side:float in [-1.,1.]:
		k.box(X*side*1.073,Vector3(.096,.985,.163),shell,F.ENAMEL)
	k.pop()
	k.box(Vector3(0.,2.227,1.504),Vector3(2.22,.154,.917),shell,F.ENAMEL,trim)
	k.box(Vector3(0.,.497,2.825),Vector3(2.34,.33,.15),INK,F.RUBBER)
	k.face(Vector3(0.,.986,2.863),X*1.172,Y*.608,INK,F.GRILLE)
	k.face(Vector3(0.,.971,2.878),X*1.083,Y*.052,SAGE,F.INOX)
	k.face(Vector3(0.,.582,2.908),X*.58,Y*.195,IVORY)
	k.text("B07-32",Vector3(0.,.582,2.917),.118,INK)
	k.box(Vector3(0.,.487,-2.782),Vector3(2.34,.24,.236),INK)
	for side:float in [-1.,1.]:
		k.box(Vector3(.855*side,1.1,2.836),Vector3(.492,.245,.084),INK)
		k.face(Vector3(.855*side,1.1,2.885),X*.428,Y*.161,PEARL,F.LIT)
		k.face(Vector3(.855*side,.845,2.87),X*.412,Y*.11,COPPER)
		k.box(Vector3(1.171*side,1.648,1.956),Vector3(.168,.263,.262),INK)
		k.push(X*side*1.158,PI*.5*side)
		if not medic or side<0.:
			k.face(Y*1.168,X*5.54,Y*.242,band,F.ENAMEL)
			k.face(Y*.951,X*5.544,Y*.068,band,F.ENAMEL)
		k.face(Vector3(-1.53*side,1.724,-.066),X*.658,Y*.618,window,F.GLASS)
		k.face(Vector3(-1.353*side,1.3,.008),X*.242,Y*.061,INK)
		k.face(Vector3(-1.129*side,1.391,.006),X*.022,Y*1.704,INK)
		if not medic or side<0.:
			k.face(Vector3(.117*side,1.823,.003),X*1.8,Y*.579,window,F.GLASS)
			k.face(Vector3(.117*side,1.823,.016),X*.046,Y*.571,INK)
		if medic:
			var mark:=Vector3(2.073*side,1.805,.014)
			for j in 3:
				var u:=Y.rotated(Z,j*PI/3.)
				k.face(mark+Z*.005*j,u.rotated(Z,-PI*.5)*.228,u*.889,"126493",F.ENAMEL)
			k.face(mark+Z*.018,X*.046,Y*.554,IVORY)
			if side<0.:k.text("应  急",Vector3(.117*side,1.824,.038),.247,IVORY)
			k.face(Vector3(1.938*side,1.19,.032),X*.616,Y*.421,INK)
		else:
			k.text("东岸研究所",Vector3(1.946*side,1.762,.015),.255,PINE)
		k.pop()
		k.push(Vector3(.456*side,0.,-2.863),PI)
		k.face(Y*1.49,X*.881,Y*1.72,INK)
		k.face(Y*1.49+Z*.012,X*.845,Y*1.694,shell)
		k.face(Y*1.84+Z*.024,X*.75,Y*.662,window,F.GLASS)
		k.face(Y*1.16+Z*.024,X*.843,Y*.228,band)
		k.face(X*(-.551*side)+Y*1.18+Z*.017,X*.162,Y*.447,BRICK)
		k.pop()
		for z:float in [-1.851,1.92]:
			var hub:=Vector3(side*1.18,.436,z)
			k.tube(hub-X*side*.287,hub,.436,"172024",12 if rich else 8,F.RUBBER)
			k.tube(hub,hub+X*side*.024,.261,SAGE,9 if rich else 6,F.INOX)
			if rich:
				k.tube(hub+X*side*.029,hub+X*side*.047,.157,INK,8,F.STEEL)
				for j in 5:
					var center:=hub+X*side*.052+Y.rotated(X,j*TAU/5.)*.118
					k.face(center,Y*.041,Z*.041*side,IVORY)
	if medic:
		k.box(Vector3(0.,2.347,1.612),Vector3(1.69,.11,.38),INK)
		k.box(Vector3(.467,2.439,1.612),Vector3(.752,.109,.345),"1970ae",F.GLASS)
		k.box(Vector3(-.467,2.439,1.612),Vector3(.752,.109,.345),BRICK,F.GLASS)
		for side:float in [-1.,1.]:
			k.face(Vector3(side*1.159,2.305,-.77),Z*(-3.88*side),Y*.077,band,F.ENAMEL)
	else:
		k.box(Vector3(0.,2.481,-1.34),Vector3(1.64,.143,1.89),SAGE,F.GRILLE)
		k.box(Vector3(0.,2.379,1.546),Vector3(.67,.16,.26),MANGO,F.ENAMEL)

func _manifold()->void:
	k.box(Vector3(0.,1.115,-.211),Vector3(5.2,2.23,1.478),PINE,F.RIB)
	k.box(Vector3(0.,.202,0.),Vector3(5.2,.408,1.9),INK,F.CAST)
	k.box(Y*2.119,Vector3(5.2,.223,1.9),IVORY,F.ENAMEL)
	k.face(Vector3(0.,1.26,.54),X*5.1,Y*1.71,DEPTH,F.GRILLE)
	k.face(Vector3(0.,.24,.959),X*4.8,Y*.075,MANGO,F.CAUTION)
	for z:float in [-.96,.55]:
		var d:=signf(z)
		k.push(Vector3(0.,1.23,z),PI if d<0. else 0.)
		k.box(O,Vector3(1.73,1.49,.134),SAGE,F.ENAMEL,.043)
		k.face(Z*.077,X*1.54,Y*1.31,INK)
		k.text("应急冲淋",Y*.404+Z*.087,.299,PEARL)
		k.face(Z*.085-Y*.117,X*1.29,Y*.459,PINE,F.SCAN)
		k.text("0.72 MPa",Z*.093-Y*.118,.195,AQUA)
		k.face(Z*.083-Y*.507,X*1.28,Y*.056,COPPER)
		k.pop()
	for dx:float in [-1.46,1.46]:
		var p:=Vector3(dx,0.,.71)
		k.tube(p+Y*.32,p+Y*2.017,.145,"638692",10,F.INOX)
		k.tube(p+Y*1.19-Z*.184,p+Y*1.19+Z*.166,.239,PINE,12,F.ENAMEL)
		k.tube(p+Y*1.19+Z*.16,p+Y*1.19+Z*.202,.164,SAGE,12,F.INOX)
		for h:float in [.59,1.749]:
			k.cylinder(p+Y*h,.206,.114,COPPER,10,F.ENAMEL)
		var gauge:=p+X*signf(dx)*.674+Y*1.473
		k.tube(gauge-Z*.246,gauge+Z*.101,.256,SAGE,14,F.INOX)
		k.tube(gauge+Z*.102,gauge+Z*.12,.196,IVORY,14)
		k.ring(gauge+Z*.126,.138,.152,INK,16)
		k.beam(gauge+Z*.134,gauge+Vector3(.092,.118,.134),.018,.017,BRICK)
		k.text("01" if dx>0. else "02",gauge-Y*.668+Z*.028,.197,IVORY)
		k.tube(gauge-Y*.373-Z*.166,gauge-Y*.373+Z*.033,.07,AQUA,8,F.LIT)
		# Paired rising mains turn into the sprinkler line overhead.
		k.tube(Vector3(dx,2.2,-.741),Vector3(dx,5.39,-.741),.119,SAGE,9,F.INOX)
		if dx>0.:k.tube(Vector3(dx,5.39,-.741),Vector3(-1.45,5.39,-.741),.119,SAGE,9,F.INOX)
		for y:float in [2.56,4.36,5.26]:
			k.cylinder(Vector3(dx,y,-.741),.181,.116,COPPER,10,F.ENAMEL)
	k.box(Vector3(0.,3.48,-.718),Vector3(3.411,.96,.227),PINE,F.ENAMEL)
	k.text("卸压阀",Vector3(0.,3.47,-.59),.468,PEARL)
	k.box(Vector3(0.,3.986,-.718),Vector3(3.59,.093,.31),IVORY)
	k.halo(Vector3(0.,1.24,.864),AQUA,.42)

func _charger()->void:
	k.box(Y*.132,Vector3(1.3,.264,1.6),INK)
	k.box(Y*1.1,Vector3(1.214,1.833,1.522),IVORY,F.ENAMEL,.081)
	k.box(Y*1.918,Vector3(1.27,.236,1.54),PINE,F.ENAMEL,.037)
	k.face(Vector3(0.,1.118,.773),X*1.081,Y*1.282,INK)
	k.text("应急电源",Vector3(0.,1.606,.784),.201,IVORY)
	k.face(Vector3(0.,1.318,.779),X*.827,Y*.241,PINE,F.GLASS)
	k.text("PWR",Vector3(-.1,1.32,.787),.121,AQUA)
	k.tube(Vector3(.231,1.32,.776),Vector3(.231,1.32,.794),.051,AQUA,7,F.LIT)
	k.face(Vector3(0.,.928,.778),X*.694,Y*.344,SAGE,F.GRILLE)
	# The two grips remain visible on battery mode as well.
	k.layer=k.background
	k.box(Vector3(0.,.945,.846),Vector3(.147,.17,.183),INK)
	k.box(Vector3(0.,1.028,.938),Vector3(.434,.091,.064),MANGO,F.ENAMEL)
	k.face(Vector3(0.,.617,.779),X*.436,Y*.071,MANGO,F.CAUTION)
	# The umbilical lies behind the interaction line, keeping the player
	# and medic on the same side of a continuous insulated charging lead.
	var last:=Vector3(-.601,1.227,.31)
	var route:=[Vector3(-.805,1.226,.31),Vector3(-.988,1.074,.319),Vector3(-1.17,.43,.396),
		Vector3(-1.29,.181,.451),Vector3(-1.51,.067,.568),Vector3(-1.903,.065,.953),
		Vector3(-2.533,.067,1.17),Vector3(-2.87,.144,1.107),Vector3(-3.034,.43,1.065),
		Vector3(-3.034,.982,1.062),Vector3(-3.034,1.187,.997),Vector3(-3.034,1.187,.786)]
	for i in route.size():
		var p:Vector3=route[i]
		k.tube(last,p,.057 if i in [0,11] else .046,INK if i in [0,11] else "ec822b",8,F.RUBBER)
		last=p
	k.tube(last,last+Z*.181,.143,INK,9)
	k.tube(last+Z*.18,last+Z*.271,.113,MANGO,9)
	k.beam(last+Z*.256,last+Z*.278-Y*.311,.132,.128,INK,F.RUBBER)
	k.face(Vector3(-3.247,1.204,.836),X*.065,Y*.122,AQUA,F.LIT)
	k.layer=k.structure

func _shore()->void:
	k.rng.seed=23183
	k.face(Vector3(0.,-4.96,-61.),X*530.,-Z*489.,"275161",F.SEA)
	k.box(Vector3(0.,-3.23,-51.),Vector3(44.,6.24,129.),"4b6262",F.CAST)
	for j in 17:
		var p:=Vector3(53.+37.*cos(j*2.),-4.87,-183.+j*15.)
		var size:=k.rng.randf_range(4.,22.)
		for i in 3:
			k.face(p+Z*.62*i,X*(size-i),-Z*.2,"abc7c2",F.SEA)
	# Three ragged tidal headlands, each with a separate silhouette.
	for i in 40:
		var a:=i*TAU/40.
		var r:=k.rng.randf_range(132.,178.)
		var high:=k.rng.randf_range(11.,26.)*(.85-.34*cos(a*4.))
		var p:=Vector3(r*cos(a),-4.4,-50.+r*sin(a))
		_lobe(p,Vector3(48.,high,52.),0,Color("244b45" if i%3 else "245858"),7)
	for i in 15:
		var p:=Vector3(-58.-k.rng.randf()*8.,-1.8,29.-13.8*i)
		_lobe(p,Vector3(27.,k.rng.randf_range(9.,23.),26.),0,Color(GREENS[i%3]),8)
		_pine(p+Y*7.8,k.rng.randf_range(9.,19.))
	for i in 14:
		var p:=Vector3(78.+14.*sin(i*2.8),-4.4,-183.+i*21.)
		_lobe(p,Vector3(21.,k.rng.randf_range(3.6,17.4),19.),0,Color("335542"),8)
		if rich:
			for j in 6:
				_pine(p+Y*3.+Vector3(4.*sin(i*2.5+j),0.,j*2.-5.),k.rng.randf_range(6.,14.))
	for i in 19:
		var p:=Vector3(-28.-k.rng.randf()*6.,0.,22.-i*7.6)
		_pine(p,k.rng.randf_range(6.,16.))
		if rich:_pine(p+X*3.-Z*3.,k.rng.randf_range(4.,12.))
	# Approach to the array climbs from the end of the seawall.
	_headland()
	k.push(Vector3(-3.,0.,-116.))
	k.box(Vector3(0.,4.2,-58.),Vector3(31.,9.,31.),"536756",F.CAST)
	_hill_edge()
	k.beam(Vector3(0.,-.31,0.),Vector3(0.,9.08,-47.),8.65,.613,"6c7671",F.CAST)
	for side:float in [-1.,1.]:
		k.beam(Vector3(side*3.43,.029,0.),Vector3(side*3.43,9.419,-47.),.17,.047,IVORY,F.PAINT)
		k.beam(Vector3(side*4.32,.69,0.),Vector3(side*4.32,10.08,-47.),.19,.22,SAGE)
		for j in 12:
			var p:=Vector3(side*4.32,.46+j*.798,-4.*j)
			k.box(p,Vector3(.207,1.31,.212),INK)
			k.face(p+Z*.118+Y*.51,X*.121,Y*.209,MANGO,F.LIT)
			var q:=Vector3((14.1+k.rng.randf_range(0.,3.))*side,-1.2+j*.8,-4.*j)
			_lobe(q,Vector3(11.,k.rng.randf_range(3.,6.55),9.),0,Color(GREENS[j%2]),8)
			if j%2==1 or rich:_pine(q-X*side*3.,k.rng.randf_range(5.,10.))
	k.pop()
	_dish(Vector3(-3.,19.5,-176.),11.83)
	_dish(Vector3(39.,16.,-186.),6.7)

func _pine(p:Vector3,h:float)->void:
	var sway:=Vector3(-.14,.98,-.059)*h
	k.tube(p-Y*6.,p+sway,.031*h,TWIG,5,F.RUBBER,false,.074)
	var color:=Color("204d3d") if k.rng.randf()>.48 else Color("345941")
	for i in 4:
		var radius:=h*(.29-i*.048)
		var s:=p+sway*(.37+.142*i)-X*.28*sin(p.z*i)
		_lobe(s,Vector3(radius,.243*h,radius*.74),0,color.lightened(.033*i),5)

func _dish(p:Vector3,r:float)->void:
	# Put the azimuth drum behind the paraboloid. The feed horn sits
	# forward on four thin struts; the elevation drives remain outside.
	var mount:=p+(X-Z)*r*.38
	k.tube(mount-Y*22.,mount-Y*3.,r*.42,SAGE,12,F.RIB,true,r*.241)
	k.tube(mount-Y*4.,mount-Y*2.,r*.34,INK,12)
	k.beam(mount-Y*2.18,p,r*.171,r*.16,COPPER)
	k.orient(p,Basis(Y,-.63)*Basis(X,-.34))
	for i in 24:
		var a:=X.rotated(Z,i*TAU/24.)
		var b:=X.rotated(Z,(i+1)*TAU/24.)
		var tint:=("becdca" if i%2==0 else "9db5b7")
		var last:=O
		for j in 3:
			var u:=float(j)/3.
			var v:=float(j+1)/3.
			var center:=Z*r*.29*u*u
			var edge:=Z*r*.29*v*v
			var e:=a*v*r+edge
			var f:=b*v*r+edge
			k.tri(last,e,f,tint)
			if j>0:k.tri(last,f,b*u*r+center,tint)
			if rich or i%3==0:k.beam(last,e,.097,.098,SAGE)
			last=e
		k.beam(last,b*r+Z*r*.29,.19,.18,INK)
		if i%6==0:k.beam(last,Z*r*.72,.19,.2,INK)
	k.tube(Z*r*.7,Z*r*.81,.097*r,INK,9)
	k.tube(Z*r*.813,Z*r*.84,.077*r,BRICK,8)
	if rich:
		for m in 24:
			var a:=X.rotated(Z,m*TAU/24.)
			var b:=X.rotated(Z,(m+1)*TAU/24.)
			for j in [1,2]:
				var t:float=j/3.
				var d:=Z*(r*.29*t*t+.037)
				k.beam(a*r*t+d,b*r*t+d,.096,.088,PINE)
	k.pop()

# Broken panes are actually cut out of the roof mesh. A separate unlit
# translucent pass tints the daylight but never occludes the aisle shadows.
const GLAZING:="""
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
varying vec3 axis;
void vertex(){
	pos=VERTEX;
	axis=NORMAL;
}
void fragment(){
	vec3 eye=CAMERA_POSITION_WORLD-pos;
	float distance_to_eye=max(.01,length(eye));
	eye/=distance_to_eye;
	vec3 ray=reflect(-eye,axis);
	vec2 uv=abs(axis.y)>.48?pos.xz:vec2(abs(axis.z)>.56?pos.x:pos.z,pos.y);
	vec3 salt=texture(grain,uv*vec2(.78,.27)).rgb;
	float sheen=1.-abs(dot(eye,axis));
	float cloud=smoothstep(.19,.71,salt.g*.64+ray.y*.7);
	float strip=1.-smoothstep(.01,.087,abs(ray.y-.117-.073*ray.x+.05*(salt.r-.5)));
	vec2 border=min(UV,1.-UV);
	float rim=1.-smoothstep(.0,.044,min(border.x,border.y));
	vec3 daylight=mix(vec3(.39,.61,.63),vec3(.86,.93,.88),cloud);
	ALBEDO=daylight*COLOR.rgb+vec3(.22,.23,.21)*(strip+rim);
	ALPHA=(.226+.129*salt.b+.31*sheen*sheen+.189*strip+.32*rim)*(1.-smoothstep(63.,148.,distance_to_eye));
}
"""

const DROPS:="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float clock;
uniform float cutoff;
varying float opacity;
void vertex(){
	float h=fract(COLOR.r+clock*(.74+.32*COLOR.g));
	float angle=6.28318*COLOR.b;
	float radius=h*(.72+1.57*COLOR.g);
	vec3 travel=vec3(sin(angle)*radius,-h*(1.24+3.83*h),cos(angle)*radius);
	vec3 drop=(INV_VIEW_MATRIX[0].xyz*(UV.x-.5)*.024+(1.-UV.y)*normalize(travel+vec3(.0,-.001,.0))*(.129+.145*h));
	VERTEX+=travel+drop;
	opacity=(.33+.34*COLOR.r)*step(cutoff*(.74+.32*COLOR.g),h);
}
void fragment(){
	ALBEDO=vec3(.78,.938,.98);
	ALPHA=opacity*(.22+.78*UV.y);
}
"""

var _valves:Array[MeshInstance3D]=[]
var _flash:MeshInstance3D
var _spray:MeshInstance3D
var _water:ShaderMaterial
var _energised:=false
var _time:=0.
var _isolated:=-1.
var _powered_at:=-1.
var _doctor:MeshInstance3D

func _part(root:Node3D,mesh:ArrayMesh,mat:Material,title:String)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.name=title
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node

func _pane(a:Vector3,b:Vector3,j:int,c:int)->void:
	var along:=b-a
	var z:=Z*(-4.)
	var tone:="9dd7d9" if (j+c)%3==0 else "c6ebec"
	var torn:=((j-2)*(j-2)+(c-6)*(c-6)<7 or (j-10)*(j-10)+(c-3)*(c-3)<6 or (j-12)*(j-12)+(c-10)*(c-10)<5)
	if not torn:
		k.face((a+b+z)*.5,along,z,tone)
		return
	if (j*3+c*5)%7==3:return
	for pair in [[a,b],[a+z,b+z],[a,a+z],[b,b+z]]:
		var start:Vector3=pair[0]
		var end:Vector3=pair[1]
		var center:=(a+b+z)*.5
		for i in 3:
			var point:=start.lerp(end,k.rng.randf_range(i/3.,(i+1)/3.))
			var tip:=point.lerp(center,k.rng.randf_range(.17,.97))-Y*k.rng.randf_range(.0,.25)
			k.tri(start.lerp(end,i/3.),start.lerp(end,(i+1)/3.),tip,"b8eaf2")

func _glass()->void:
	for i in 16:
		var z:=1.-i*4.
		for j in 12:
			_pane(_arc(j,z),_arc(j+1,z),i,j)
		for j in 6:
			var a:=_annex(j,z)
			var b:=_annex(j+1,z)
			if (i*2+j)%9!=0:k.face((a+b)*.5-Z*2.,b-a,-Z*4.,"a5e2dc")
		k.face(Vector3(-21.,2.84,z-2.),Z*4.,Y*3.13,"ceeaea")
	for z:float in [1.,-63.]:
		for i in 12:
			var a:=_arc(i,z)
			var b:=_arc(i+1,z)
			var base:=Vector3(a.x,5.18,z)
			k.tri(base,a,b,"b6e2dc")
			k.tri(base,b,Vector3(b.x,5.18,z),"b6e2dc")

func animate(root:Node3D,_data:Dictionary,paint:Material,tier:int)->void:
	_time=0.
	_isolated=-1.
	_powered_at=-1.
	_energised=false
	_doctor=_part(root,Aid.new().portrait(tier),paint,"Medic")
	_doctor.position=Aid.NECK
	_doctor.layers=1|16
	k=Kit.new()
	k.rng.seed=36042
	k.layer=k.background
	_glass()
	var glass:=ShaderMaterial.new()
	glass.shader=Shader.new()
	glass.shader.code=GLAZING
	glass.set_shader_parameter("grain",load("res://world/weave.png"))
	_part(root,k.background.mesh(),glass,"StormPanes")
	k=Kit.new()
	k.layer=k.background
	k.rng.seed=1480
	for side:float in [-1.,1.]:
		for j in 8:
			var p:=Vector3(side*7.85,5.12,-3.-8.*j)
			for i in (92 if tier else 32):
				var random:=Color(k.rng.randf(),k.rng.randf(),k.rng.randf())
				k.face(p,X*.001,Y*.001,random)
	_water=ShaderMaterial.new()
	_water.shader=Shader.new()
	_water.shader.code=DROPS
	_spray=_part(root,k.background.mesh(),_water,"Misters")
	_spray.extra_cull_margin=6.
	k=Kit.new()
	k.layer=k.background
	for j in 16:
		var u:=X.rotated(Z,TAU*j/16.)
		var v:=X.rotated(Z,TAU*(j+1)/16.)
		k.beam(u*.39,v*.39,.064,.068,"ef592f",F.ENAMEL)
		if j%4==0:k.beam(O,u*.39,.048,.056,COPPER,F.ENAMEL)
	k.tube(-Z*.047,Z*.071,.121,MANGO,10)
	k.tube(Z*.068,Z*.091,.06,INK,6)
	k.tube(Y*.38,Y*.38+Z*.153,.051,IVORY,8)
	var wheel:=k.background.mesh()
	_valves.clear()
	for j in 2:
		var hand:=_part(root,wheel,paint,"Brake"+str(j))
		hand.position=Vector3(-4.94-2.92*j,1.19,-36.269)
		_valves.append(hand)
	k=Kit.new()
	k.layer=k.background
	k.box(Vector3(5.038,2.439,-80.133),Vector3(.786,.129,.357),"54c5fe",F.LIT)
	k.box(Vector3(5.038,2.439,-81.067),Vector3(.786,.129,.357),"f23619",F.LIT)
	k.face(Vector3(11.47,1.32,-79.415),X*.333,Y*.111,"67d888",F.LIT)
	_flash=_part(root,k.background.mesh(),paint,"Siren")
	k=null

func react(step:int,complete:bool)->void:
	if step==0 and not complete:_isolated=-1.
	elif _isolated<0.:_isolated=_time
	_energised=step>=2 or complete
	if not _energised:_powered_at=-1.
	elif _powered_at<0.:_powered_at=_time
	seek(_time)

func seek(time:float)->void:
	_time=time
	# Finish the current turn of both wheels and let the last airborne
	# droplets reach the ground. A restart restores both feeds immediately.
	var elapsed:=0. if _isolated<0. else maxf(0.,time-_isolated)
	var turned:=-2.13*smoothstep(0.,.62,elapsed)
	for hand in _valves:hand.rotation.z=turned
	_spray.visible=elapsed<1.57
	if _spray.visible:
		_water.set_shader_parameter("clock",time)
		_water.set_shader_parameter("cutoff",maxf(0.,elapsed-.18))
	_flash.visible=_energised and fposmod(time,1.32)<.55
	Aid.watch(_doctor,time,_powered_at)

func _hill_edge()->void:
	# The cut road sits in a riprap trench. Keep the verge below the
	# centre of the reflector in the last sightline through the gates.
	for side:float in [-1.,1.]:
		for i in 22:
			var p:=Vector3(7.14*side,.39*i-1.15,-2.05*i)
			_lobe(p,Vector3(3.,2.39,3.41),0,Color("465d4c" if i%3 else "4b584f"),6)
			_lobe(p+Y*1.48,Vector3(2.56,k.rng.randf_range(1.,2.1),2.82),0,Color(GREENS[i%3]),6)
			if rich:
				for j in 4:
					var point:=p+Vector3(-side*k.rng.randf_range(.13,1.54),k.rng.randf_range(1.59,2.62),.62*j)
					_lobe(point,Vector3(.91,.79,.97),2,Color(BASIL[(i+j)%4]),6)
				if i%5==2:_pine(p+X*side,5.07)
			if i%3==2:k.beam(Vector3(0.,.42*i,-2.05*i),Vector3(0.,.42*i+.51,-2.05*i-2.57),.175,.043,MANGO,F.PAINT)
	# A weather mast, with insulated ladder cage and cross-stays.
	var base:=Vector3(-15.,6.,-38.)
	k.tube(base,base+Y*21.,.18,SAGE,6,F.STEEL,false,.094)
	for j in [0,1,2]:
		var x:=.86*cos(TAU*j/3.)
		var z:=.86*sin(TAU*j/3.)
		var foot:=base+Vector3(x,0.,z)
		k.beam(foot,base+Y*18.,.112,.14,IVORY)
		k.beam(foot+Vector3(5.*x,0.,5.*z),base+Y*14.,.054,.052,SAGE)
		k.beam(base+Y*(16.+j*1.51),base+Y*(16.+j*1.51)+X*(2.24-j*.32),.109,.128,INK)
		k.box(base+Y*(16.+j*1.51)+X*(2.24-j*.32),Vector3(.26,.761,.38),IVORY)
	k.box(base+Y*21.,Vector3(.26,.27,.26),"ff5d36",F.LIT)

func _headland()->void:
	# Low windblown shrubs at the gate and dark wave-breakers beneath
	# the windows break the straight line between the sea and the road.
	for i in 31:
		var p:=Vector3(26.3+k.rng.randf_range(-2.,5.),-3.91,12.-i*4.2)
		_lobe(p,Vector3(3.49,k.rng.randf_range(1.2,4.14),3.78),0,Color("485557" if i%2 else "405553"),6)
	for i in 14:
		var p:=Vector3(24.+k.rng.randf_range(2.,6.),-2.51,-112.-i*2.73)
		_lobe(p,Vector3(5.6,3.82,5.3),0,Color("394c4a"),7)
		if rich:
			_lobe(p+Y*2.88,Vector3(5.1,2.61,4.7),2,Color(GREENS[1+i%3]),7)
			_pine(p+Y*2.01,k.rng.randf_range(4.,10.8))
	for i in 26:
		var side:=1. if i%2 else -1.
		var p:=Vector3(-3.+side*(9.8+k.rng.randf()*8.),1.03,-114.4-k.rng.randf()*2.)
		_lobe(p,Vector3(2.66,1.34,2.83),0,Color(GREENS[i%3]),6)
		if rich:
			_lobe(p+Y*1.1,Vector3(1.46,1.34,1.66),2,Color(GREENS[1+i%3]),7)
			_rosette(p+Y+Z*1.72,1.29,6,i%6==1)
	# Beacon climbing out of the dunes beyond the parking apron.
	var pole:=Vector3(41.,-5.,-128.)
	k.tube(pole,pole+Y*13.,1.68,IVORY,10,F.CAST,true,.94)
	k.tube(pole+Y*13.,pole+Y*14.,1.21,BRICK,10,F.ENAMEL)
	k.tube(pole+Y*14.,pole+Y*15.,.87,PEARL,10,F.LIT)
	k.tube(pole+Y*15.,pole+Y*15.61,1.21,BRICK,10,F.ENAMEL,true,.26)
	k.box(pole+Y*6.44+X*2.,Vector3(6.5,4.73,4.88),SAGE,F.CAST)
	k.box(pole+Y*8.88+X*2.,Vector3(6.92,.5,5.23),BRICK)
	_lobe(pole,Vector3(14.,10.42,15.2),0,Color("445556"),9)
	_lobe(pole+X*5.+Y*3.,Vector3(8.,5.17,8.54),0,Color(GREENS[1]),7)
