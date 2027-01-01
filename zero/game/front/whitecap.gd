## 白塔渡场 · The breakwater forks around the beacon, then the wrecked terminal.
## Both working faces look across water. Only the apron is walkable.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const F=Kit.Finish
const Coach=preload("res://front/motor_coach.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
const TOWER:=Vector3(-19.,0.,-57.)
const FERRY:=Vector3(-44.,0.,-91.)
const SEA:=-2.15
# The relief road runs in +Z. Its outside kerb and the ferry apron form
# the two solid abutments. Keep the observation lane open behind the net.
const NET_Z:=-35.6
const NET_X:=36.45
const PIERS:=[30.46,42.44]

# x, z, width, depth, solid height, collision material and local fixture.
const SITE:=[
	[-11.,6.,12.,12.,4.2,"wall","gate"],
	[11.,6.,12.,12.,4.2,"wall","gate"],
	[-4.8,-6.,4.8,1.15,1.04,"concrete","divider"],
	[5.1,-9.5,3.6,3.6,2.7,"steel","buoy"],
	[-16.5,-12.,2.55,6.25,2.68,"container","cargo"],
	[17.,-14.,6.,1.15,1.04,"concrete","divider"],
	[-6.3,-18.9,4.8,1.45,1.1,"case","stores"],
	[10.7,-22.,2.55,6.25,2.68,"container","cargo"],
	[23.,-24.,3.6,3.6,2.7,"steel","buoy"],
	[-21.,-26.,6.,1.15,1.04,"concrete","divider"],
	[.6,-27.,4.8,1.15,1.04,"concrete","divider"],
	[-10.6,-31.8,3.6,3.6,2.7,"steel","buoy"],
	[6.2,-35.,4.8,1.45,1.1,"case","stores"],
	[19.4,-34.8,6.,1.15,1.04,"concrete","divider"],
	[-21.,-39.,2.55,6.25,2.68,"container","cargo"],
	[-4.2,-42.,5.8,1.15,1.04,"concrete","divider"],
	[12.,-51.1,1.92,5.1,1.32,"steel","release"],
	[22.4,-51.6,4.8,1.45,1.1,"case","stores"],
	[-19.,-57.,10.,10.,8.1,"concrete","beacon"],
	[-5.3,-54.8,4.8,1.45,1.1,"case","stores"],
	[4.8,-58.5,5.,1.15,1.04,"concrete","divider"],
	[22.,-60.5,2.55,6.25,2.68,"container","cargo"],
	[-9.1,-66.4,5.4,4.8,5.2,"wall","ticket"],
	[2.5,-66.,9.8,5.2,3.6,"concrete","collapse"],
	[14.5,-68.,4.,9.6,5.2,"wall","ticket"],
	[-21.8,-69.,5.8,1.15,1.04,"concrete","divider"],
	[-2.,-74.,5.4,1.45,1.1,"case","stores"],
	[8.9,-76.4,4.4,4.4,3.6,"concrete","collapse"],
	[-14.8,-77.3,9.1,5.2,3.6,"concrete","collapse"],
	[23.,-77.,4.8,1.45,1.1,"case","stores"],
	[.3,-82.,7.4,4.9,5.2,"wall","ticket"],
	[16.,-84.5,5.2,1.15,1.04,"concrete","divider"],
	[-8.8,-86.,4.8,1.15,1.04,"concrete","divider"],
	[-22.6,-90.5,2.44,6.2,2.78,"steel","ambulance"],
	[7.5,-92.1,3.6,3.6,2.7,"steel","buoy"],
	[21.4,-93.,4.8,1.45,1.1,"case","stores"],
	[-7.2,-98.6,6.,1.15,1.04,"concrete","divider"],
	[-24.,-109.6,1.92,5.1,1.32,"steel","warping"],
	[-12.6,-109.,4.8,1.45,1.1,"case","stores"],
	[3.4,-110.,5.,1.15,1.04,"concrete","divider"],
	[15.1,-113.,2.55,6.25,2.68,"container","cargo"],
	[-3.7,-117.,3.6,3.6,2.7,"steel","buoy"],
	[-18.,-121.,2.55,6.25,2.68,"container","cargo"],
	[9.,-123.,4.8,1.45,1.1,"case","stores"],
	[21.,-125.,5.8,1.15,1.04,"concrete","divider"],
	[-2.,-126.,5.8,1.15,1.04,"concrete","divider"],
	[-14.5,-134.,31.,8.,7.2,"wall","lift"],
	[19.5,-134.,21.,8.,7.2,"wall","lift"]
]

static func plan()->Dictionary:
	var blocks:=[]
	for m in SITE:
		blocks.append({"rect":Rect2(m[0]-m[2]*.5,m[1]-m[3]*.5,m[2],m[3]),"h":m[4],"type":m[5]})
	var fenders:Array[AABB]=[]
	for x:float in PIERS:
		fenders.append(AABB(Vector3(x-.39,.0,NET_Z-1.15),Vector3(.78,8.36,2.3)))
		fenders.append(AABB(Vector3(x-.32,.0,NET_Z+1.15),Vector3(.64,2.36,11.5)))
	return {
		"fenders":fenders,
		"name":"白塔渡场","operation":true,"site":22,"blocks":blocks,
		"bounds":Rect2(-30.,-138.,60.,150.),"slab":Rect2(-30.6,-138.6,61.2,151.2),
		"spawn":Vector3(0,0,4),"exit":Vector3(4,0,-136),"gate_x":4.,
		"groups":[
			[Vector3(-2.5,0,-14.),Vector3(8.6,0,-16.),Vector3(-17.,0,-19.),Vector3(19.,0,-21.),Vector3(-6.,0,-24.),Vector3(1.,0,-29.)],
			[Vector3(16.,0,-31.),Vector3(-15.,0,-35.),Vector3(4.,0,-38.),Vector3(23.,0,-45.),Vector3(-.3,0,-50.),Vector3(-9.,0,-52.)],
			[Vector3(15.,0,-60.),Vector3(-10.,0,-61.),Vector3(8.,0,-69.),Vector3(-6.,0,-73.),Vector3(18.,0,-78.),Vector3(-24.,0,-81.)],
			[Vector3(9.,0,-86.),Vector3(-14.,0,-91.),Vector3(19.,0,-96.),Vector3(-6.,0,-101.),Vector3(2.,0,-106.)]
		],"snipers":[10,17,22],
		# 23..27 were the five static guards in single file on the east ramp.
		"flank_start":28,
		"flank_posts":[
			[0,"sentry",Vector3(-11.,0,-15.4)],[0,"smg",Vector3(15.8,0,-24.5)],
			[1,"smg",Vector3(-23.,0,-32.4)],[1,"sentry",Vector3(-4.,0,-44.2)],
			[2,"grenadier",Vector3(11.8,0,-60.6)],[2,"gunner",Vector3(-4.,0,-71.)],
			[3,"sentry",Vector3(11.,0,-94.)],[3,"shotgun",Vector3(-18.,0,-103.8)]
		],
		"stations":[[Vector3(10.,0,-49.5),Vector3(10.,0,-52.7)],[Vector3(-22.,0,-108.),Vector3(-22.,0,-111.2)]],
		"handles":[[Vector3(10.81,1.34,-49.5),Vector3(10.81,1.34,-52.7)],[Vector3(-22.89,1.16,-108.),Vector3(-22.89,1.16,-111.2)]],
		"fires":[Vector4(3.7,3.1,-66.,.95),Vector4(-16.3,3.,-77.9,.62)],
		"ground":"797b78","sky":"427f9b","horizon":"ffdfbb","sun":"ffe5b9",
		"sun_dir":Vector3(-.645,.32,-.86).normalized(),"fog":.0044,"wet":true,"weather":"clear"
	}

const INK:="182f37"
const COAL:="111f24"
const SLATE:="425962"
const FOAM:="eef1e3"
const LIME:="a9b6ad"
const CEMENT:="878c88"
const JADE:="207976"
const DEEP:="194958"
const RED:="dc4927"
const ORANGE:="efa539"
const WARM:="ffe69e"
const CYAN:="80efdf"
var k:Kit
var rich:=true

func build(kit:Kit,_layout:Dictionary)->void:
	k=kit
	rich=k.tier>0
	k.rng.seed=221109
	k.layer=k.structure
	_approach()
	_quays()
	_apron()
	for i in SITE.size():
		var row:Array=SITE[i]
		var s:=Vector3(row[2],row[4],row[3])
		k.push(Vector3(row[0],0.,row[1]))
		k.rng.seed=32287+i*107
		match row[6]:
			"gate","lift":_wall(s,row[6]=="lift")
			"divider":_barrier(s,i)
			"buoy":_float_stack(i)
			"cargo":_container(i)
			"stores":_bins(s,i)
			"beacon":_lighthouse()
			"ticket":_office(s,i)
			"collapse":_wreck(s)
			"ambulance":Coach.new().parked(k,rich,21)
			"release","warping":_console(row[6]=="release")
		k.pop()
	_terminal()
	k.layer=k.background
	k.rng.seed=133213
	_waterfront()
	k.layer=k.structure
	k=null

func _approach()->void:
	for r in [[0.,12.27,60.,4.4,PI],[4.,-138.2,8.2,6.8,0.]]:
		k.push(Vector3(r[0],0.,r[1]),r[4])
		k.box(Y*r[3]*.5,Vector3(r[2],r[3],.46),CEMENT,F.CAST)
		k.box(Vector3(0.,2.1,.25),Vector3(7.3,4.2,.16),DEEP,F.ROLLER)
		for x in [-3.52,.0,3.52]:
			k.box(Vector3(x,2.1,.37),Vector3(.13,4.2,.11),INK)
		k.face(Vector3(.0,.93,.342),X*6.94,Y*.26,ORANGE,F.CAUTION)
		k.text("通行检查" if r[4]>0. else "专用梯",Vector3(-1.7,2.38,.35),.58,FOAM)
		k.pop()
	for i in 2:
		var w:=8. if i else 10.
		var h:=6.5 if i else 4.2
		k.push(Vector3(4.,0.,-134.) if i else Z*6.)
		k.box(Y*h,Vector3(w,.36,8.3 if i else 12.),LIME,F.CAST)
		for z in [-4.,.0,4.]:
			k.box(Vector3(0.,h-.34,z),Vector3(w,.38,.34),SLATE)
			k.box(Vector3(0.,h-.57,z),Vector3(3.6,.082,.28),WARM,F.LIT)
			k.halo(Vector3(0.,h-.6,z),WARM,1.)
		if i:
			k.box(Vector3(0.,5.37,4.),Vector3(9.3,1.58,.51),JADE)
			k.text("安全出口",Vector3(.0,5.36,4.27),.88,FOAM)
			for x in [-3.6,3.6]:
				k.box(Vector3(x,5.4,4.31),Vector3(.55,.26,.14),CYAN,F.LIT)
				k.halo(Vector3(x,4.53,4.33),CYAN,1.1)
		k.pop()

func _wall(s:Vector3,lift:bool)->void:
	k.box(Y*s.y*.5,s,CEMENT,F.CAST)
	var d:=s.z*.5
	var n:=floori(s.x/4.)
	for i in n:
		var x:=s.x*((i+.5)/n-.5)
		k.push(Vector3(x,0.,d))
		k.box(Y*s.y*.47,Vector3(s.x/n-.38,s.y*.94,.11),LIME,F.CAST)
		k.box(Y*1.78,Vector3(3.22,3.56,.18),SLATE,F.ROLLER)
		k.box(Y*3.76,Vector3(3.48,.43,.34),INK)
		if i%3!=1:
			k.text("0"+str(i+1),Vector3(.0,2.48,.104),.65,FOAM)
		else:
			# A service hatch, hose locker and hinged ladder interrupt
			# the repeated shutter bays beside the vehicle lift.
			k.box(Vector3(-.68,1.21,.117),Vector3(1.41,2.41,.125),INK)
			k.box(Vector3(-.68,1.19,.189),Vector3(1.22,2.31,.053),SLATE)
			k.face(Vector3(-.68,1.88,.223),X*.81,Y*.45,COAL,F.GLASS)
			k.face(Vector3(-.68,1.13,.229),X*1.14,Y*.091,FOAM)
			k.box(Vector3(.46,1.33,.145),Vector3(.64,.81,.25),RED)
			k.ring(Vector3(.46,1.34,.279),.184,.213,FOAM,12)
			for e:float in [-1.,1.]:k.box(Vector3(1.39+.33*e,s.y*.5,.203),Vector3(.055,s.y,.064),INK)
			for j in int(s.y/.39):k.box(Vector3(1.39,.31+j*.39,.224),Vector3(.704,.056,.063),SLATE)
		if rich:
			for e:float in [-1.,1.]:
				k.box(Vector3(e*1.65,1.86,.115),Vector3(.12,3.67,.129),INK)
				k.face(Vector3(e*1.65,1.19,.189),X*.116,Y*1.08,ORANGE,F.CAUTION)
			k.box(Vector3(.0,3.65,.19),Vector3(1.44,.11,.16),WARM if (i%3)!=2 else SLATE,F.LIT if i%3!=2 else F.STEEL)
			k.box(Vector3(-1.81,1.38,.154),Vector3(.157,.36,.136),COAL)
			k.face(Vector3(-1.81,1.417,.23),X*.078,Y*.055,RED,F.LIT)
		if lift:
			k.box(Y*5.29,Vector3(3.46,1.12,.15),DEEP,F.GRILLE)
			for j in [-1.,0.,1.]:k.box(Vector3(j,5.29,.12),Vector3(.06,1.24,.07),INK)
		k.pop()
	if lift:
		for h:float in [4.43,6.47]:
			k.tube(Vector3(-s.x*.5,h,d+.17),Vector3(s.x*.5,h,d+.17),.118,SLATE,6)
			for j in n:
				k.box(Vector3(s.x*((j+.15)/n-.5),h,d+.13),Vector3(.136,.36,.353),INK)
		for i in 3:
			k.push(Vector3((i-1.)*s.x*.27,s.y+.59,-.3))
			k.box(O,Vector3(3.26,1.19,2.34),LIME)
			k.box(Z*1.18,Vector3(2.98,.93,.05),SLATE,F.GRILLE)
			k.cylinder(Vector3(.73,.74,.04),.61,.51,INK,8)
			k.cylinder(Vector3(.73,1.,.04),.67,.15,CEMENT,8)
			k.pop()
	k.box(Y*(s.y+.09),Vector3(s.x+.15,.25,s.z+.28),DEEP)
	k.box(Y*.34,Vector3(s.x+.06,.68,s.z+.31),INK,F.CAST)
	if lift:return
	for dir in [-1.,1.]:
		k.push(X*dir*s.x*.5,dir*PI*.5)
		k.box(Y*2.4,Vector3(11.86,1.34,.15),INK,F.GLASS)
		for j in 8:k.box(Vector3(j*1.48-5.14,2.4,.1),Vector3(.075,1.47,.12),SLATE)
		k.box(Y*3.35,Vector3(12.,.32,.26),JADE)
		k.pop()

func _barrier(s:Vector3,i:int)->void:
	var tint:=RED if i%3==1 else JADE
	k.box(Y*.16,Vector3(s.x,.32,s.z),SLATE,F.CAST,.066)
	k.box(Y*.62,Vector3(s.x-.09,.85,.82),LIME,F.CAST,.055)
	for dir in [-1.,1.]:
		k.push(O,PI if dir<0. else .0)
		k.face(Vector3(0.,.59,.413),X*(s.x-.18),Y*.26,tint,F.PAINT)
		for end in [-1.,1.]:
			k.box(Vector3(end*(s.x*.5-.39),.63,.0),Vector3(.28,.87,.86),INK,F.RUBBER)
			k.face(Vector3(end*(s.x*.5-.39),.81,.436),X*.17,Y*.115,ORANGE,F.FAIR)
		if i%3==0:k.text("0"+str(1+i%8),Vector3(0.,.59,.419),.194,FOAM)
		if rich:
			for j in 9:
				var x:=k.rng.randf_range(-.431,.431)*s.x
				var p:=Vector3(x,k.rng.randf_range(.37,.913),.422)
				var grain:=.04+.054*(j%3)
				k.tri(p-X*grain,p+X*grain+Y*.032,p+Y*.081,CEMENT,F.CAST)
				if j%4==0:k.face(p+Z*.003,X*.076,Y*.051,INK,F.CAST)
		k.pop()

func _bins(s:Vector3,i:int)->void:
	var tone:=DEEP if i%2 else JADE
	var w:=s.x/3.
	k.box(Y*.102,Vector3(s.x,.204,s.z),INK,F.RIB)
	for j in 3:
		k.push(X*((j-1.)*w))
		k.box(Y*.598,Vector3(w-.08,.812,1.35),tone,F.ENAMEL)
		k.box(Y*1.016,Vector3(w-.041,.156,1.415),LIME,F.ENAMEL)
		for end in [-1.,1.]:
			k.box(Vector3(end*w*.321,.64,0.),Vector3(.081,.93,1.428),SLATE,F.INOX)
			k.box(Vector3(0.,.76,end*.676),Vector3(.44,.163,.049),COAL)
			k.box(Vector3(0.,.82,end*.71),Vector3(.351,.042,.049),ORANGE)
			if rich:
				k.face(Vector3(.33,.55,end*.681),X*end*.206,Y*.11,FOAM)
				k.face(Vector3(.33,.55,end*.686),X*end*.153,Y*.047,INK,F.GRILLE)
				k.box(Vector3(-w*.321,.51,end*.721),Vector3(.118,.17,.031),COAL)
				k.box(Vector3(-w*.321,.53,end*.741),Vector3(.073,.049,.018),LIME)
				k.face(Vector3(.0,.394,end*.681),X*end*.36,Y*.113,COAL,F.GRILLE)
		if rich:
			k.face(Vector3(-.02,1.101,.0),X*.69,-Z*.67,SLATE,F.RIB)
			k.face(Vector3(-.02,1.106,.0),X*.53,-Z*.085,FOAM)
		k.pop()

func _float_stack(i:int)->void:
	# Navigation buoy on a square shipping cradle.
	var tone:=RED if i%2 else JADE
	k.box(Y*.34,Vector3(3.56,.68,3.56),INK,F.RIB)
	for x in [-1.54,1.54]:
		k.box(X*x+Y*.46,Vector3(.256,.9,3.6),ORANGE,F.CAUTION)
	k.cylinder(Y*1.13,1.65,.96,tone,16,F.ENAMEL)
	k.cylinder(Y*1.41,1.68,.182,FOAM,16)
	k.tube(Y*1.61,Y*1.89,1.65,tone,16,F.ENAMEL,false,.67)
	k.cylinder(Y*2.,.64,.27,INK,12)
	k.cylinder(Y*2.36,.35,.56,WARM if i%2 else CYAN,12,F.LIT)
	k.cylinder(Y*2.65,.46,.12,tone,12)
	for j in 8:
		k.push(O,j*TAU/8.)
		k.box(Vector3(0.,1.22,1.63),Vector3(.16,.93,.12),COAL,F.RUBBER)
		if rich:k.beam(Vector3(0.,1.7,.98),Vector3(0.,2.66,.42),.06,.06,SLATE)
		k.pop()
	k.halo(Y*2.4,WARM if i%2 else CYAN,.63)

func _container(i:int)->void:
	var tint:String=[DEEP,RED,SLATE,JADE][i%4]
	k.box(Y*1.335,Vector3(2.52,2.64,6.17),tint,F.RIB)
	for dir in [-1.,1.]:
		k.push(O,PI if dir<0. else 0.)
		k.box(Vector3(0.,1.34,3.088),Vector3(2.28,2.42,.08),tint,F.ROLLER)
		for x in [-1.19,-.43,.43,1.19]:
			k.box(Vector3(x,1.34,3.134),Vector3(.08,2.68,.07),INK)
			if rich:k.box(Vector3(x,.98,3.17),Vector3(.21,.082,.068),LIME)
		for y in [.09,2.58]:k.box(Vector3(1.23,y,.0),Vector3(.11,.18,6.28),INK)
		k.text("KGTU 824391",Vector3(0.,1.95,3.17),.179,FOAM)
		if i%3!=0:k.text("港北物流",Vector3(1.273,1.73,.28),.59,FOAM,4.8,PI*.5)
		else:
			for j in 3:
				var p:=Vector3(1.278,1.36,1.37-j*1.171)
				k.beam(p+Y*.64,p-Z*.67,.044,.31,LIME)
				k.beam(p-Z*.67,p-Y*.64,.044,.31,LIME)
		if rich:
			k.box(Vector3(.0,1.33,3.131),Vector3(.052,2.48,.057),COAL)
			for y:float in [.426,1.34,2.19]:
				for e:float in [-1.,1.]:
					k.box(Vector3(e*1.053,y,3.15),Vector3(.31,.123,.074),SLATE)
					k.box(Vector3(e*.443,y,3.161),Vector3(.14,.079,.043),LIME)
			k.face(Vector3(.83,1.43,3.178),X*.43,Y*.319,LIME)
			k.face(Vector3(.83,1.43,3.182),X*.34,Y*.096,INK,F.GRILLE)
			k.face(Vector3(1.271,.64,2.61),-Z*.49,Y*.367,LIME)
			k.face(Vector3(1.277,.66,2.61),-Z*.39,Y*.129,COAL,F.GRILLE)
		k.pop()

func _lighthouse()->void:
	k.box(Y*2.07,Vector3(10.,4.14,10.),FOAM,F.CAST)
	k.box(Y*.4,Vector3(10.12,.8,10.12),INK,F.CAST)
	k.box(Y*4.15,Vector3(10.42,.34,10.42),DEEP)
	for i in 4:
		k.push(O,i*PI*.5)
		k.box(Vector3(0.,1.47,5.04),Vector3(2.1,2.94,.14),JADE,F.ROLLER)
		k.box(Vector3(0.,3.26,5.19),Vector3(3.,.21,.68),DEEP)
		k.text("值勤室",Vector3(0.,2.11,5.12),.394,FOAM)
		for x in [-3.19,3.19]:
			k.box(Vector3(x,2.25,5.),Vector3(1.46,1.83,.11),INK)
			k.face(Vector3(x,2.25,5.06),X*1.28,Y*1.62,WARM,F.FAIR)
			k.box(Vector3(x,2.25,5.09),Vector3(.083,1.83,.08),SLATE)
			k.box(Vector3(x,2.25,5.09),Vector3(1.46,.083,.08),SLATE)
		k.pop()
	k.tube(Y*4.26,Y*27.,4.63,FOAM,32,F.CAST,false,2.52)
	for a in [[4.25,5.06,4.74,4.68,JADE],[5.04,5.38,4.7,4.68,INK],[17.66,18.27,3.46,3.39,RED],
			[19.,22.7,3.31,2.965,RED],[23.42,23.94,2.93,2.86,RED],[26.97,28.6,2.57,4.03,FOAM],
			[28.59,29.05,4.1,4.1,INK],[29.06,30.,2.54,2.54,RED],[30.,30.33,2.75,2.75,INK],
			[30.29,33.2,1.83,1.83,WARM],[33.21,33.61,2.8,2.8,INK],[33.6,35.25,2.76,.55,RED],
			[35.24,35.94,.53,.22,INK],[35.92,38.,.095,.095,INK]]:
		k.tube(Y*a[0],Y*a[1],a[2],a[4],32,F.LIT if a[4]==WARM else F.ENAMEL,true,a[3])
	for i in 16:
		k.push(O,i*TAU/16.)
		k.box(Vector3(0.,31.76,2.08),Vector3(.116,3.05,.19),INK)
		k.beam(Vector3(.0,26.04,2.54),Vector3(.0,28.69,4.),.23,.26,LIME)
		k.box(Vector3(0.,29.72,3.94),Vector3(.095,1.58,.095),INK)
		for height in [29.28,29.78,30.48]:
			var post:=Vector3(0.,height,3.94)
			k.beam(post,post.rotated(Y,TAU/16.),.071,.09,INK)
		if i%4==0:
			for h in [7.24,11.24,15.24,20.97,25.28]:
				var p:=Vector3(.0,h,4.69-(h-4.26)*.0928)
				k.orient(p,Basis(X,-.092))
				k.box(O,Vector3(.76,1.9,.124),SLATE)
				k.box(.086*Z,Vector3(.61,1.69,.065),INK,F.GLASS)
				k.box(Vector3(0.,-.93,.085),Vector3(1.,.182,.31),LIME)
				k.pop()
		k.pop()
	for i in 5:k.cylinder(Y*(30.6+.588*i),1.94,.059,ORANGE,24,F.FAIR)
	k.cylinder(Y*38.,.19,.26,RED,8,F.LIT)

func _office(s:Vector3,i:int)->void:
	k.box(Y*s.y*.5,s,LIME,F.CAST)
	k.box(Y*.66,Vector3(s.x+.18,1.32,s.z+.18),JADE,F.TILE)
	k.box(Y*2.48,Vector3(s.x+.08,2.32,s.z+.08),INK)
	for j in 4:
		k.push(O,PI*.5*j)
		var w:=s.x if j%2==0 else s.z
		var d:=s.z if j%2==0 else s.x
		var n:=floori(w/1.3)
		k.push(Z*d*.5)
		for m in n+1:
			var x:=w*(float(m)/n-.5)
			k.box(Vector3(x,2.46,.067),Vector3(.091,2.42,.095),SLATE)
			if m==n:continue
			if (m+j+i)%4==1:
				for shard in 4:
					var t:=x+shard*w/n*.25
					var y:=k.rng.randf_range(1.72,3.5)
					k.tri(Vector3(t,3.64,.058),Vector3(t+w/n*.2,y,.058),Vector3(t+w/n*.25,3.64,.058),DEEP,F.GLASS)
					k.tri(Vector3(t,1.36,.058),Vector3(t+w/n*.25,1.36,.058),Vector3(t+w/n*.08,1.59,.058),LIME,F.GLASS)
			else:
				k.face(Vector3(x+w/n*.5,2.53,.053),X*(w/n-.1),Y*2.14,DEEP,F.GLASS)
		k.box(Vector3(0.,1.29,.11),Vector3(w,.13,.35),SLATE)
		k.box(Vector3(0.,4.23,.084),Vector3(w,1.08,.24),INK)
		# One sign per entrance, a departures board on the return side
		# and ventilation slots on the two service walls.
		if j==0:
			k.text(["单向放行","通行检查","临时停靠"][i%3],Vector3(.0,4.23,.216),.574,FOAM)
		elif j==2:
			k.face(Vector3(.0,4.23,.216),X*(w*.88),Y*.81,COAL)
			for line in 3:
				var row:=Vector3(-w*.31,4.47-.247*line,.221)
				for block in 5:
					k.face(row+X*(block*w*.152),X*w*(.112 if block%2 else .068),Y*.087,ORANGE if block==4 else LIME,F.FAIR)
		else:
			k.face(Vector3(.0,4.23,.216),X*(w*.88),Y*.74,SLATE,F.GRILLE)
		if rich:
			k.box(Vector3(.0,4.84,.172),Vector3(w+.1,.131,.378),SLATE)
			k.box(Vector3(.0,3.718,.166),Vector3(w,.077,.295),COAL)
			if j!=2:
				k.box(Vector3(.0,3.657,.247),Vector3(w*.61,.056,.104),WARM,F.LIT)
			for e:float in [-1.,1.]:
				k.box(Vector3(e*(w*.5-.117),2.526,.181),Vector3(.15,5.16,.116),SLATE)
				k.box(Vector3(e*(w*.5-.117),1.384,.195),Vector3(.192,.34,.141),INK)
			if j==0 or j==2:
				var t:=Vector3(-w*.29,.886,.134)
				k.box(t,Vector3(.78,.68,.124),INK)
				k.face(t+Y*.103+Z*.066,X*.514,Y*.244,SLATE,F.GLASS)
				k.face(t-Y*.144+Z*.066,X*.39,Y*.052,FOAM)
		k.pop()
		k.pop()

func _wreck(s:Vector3)->void:
	# Two broken floor plates resting at opposing angles. Edge fragments
	# are solid up to the surveyed face, splinters beyond it are walkable.
	k.box(Y*.49,Vector3(s.x,.98,s.z),SLATE,F.CAST)
	for i in 3:
		var tilt:=(.18 if i%2 else -.23)*minf(1.,6./s.x)
		k.orient(Y*(1.1+i*.89),Basis(Z,tilt)*Basis(Y,k.rng.randf_range(-.041,.041)))
		k.box(O,Vector3(s.x-.16,.79,s.z-.09),CEMENT if i%2 else INK,F.CAST,.11)
		k.box(Y*.24,Vector3(s.x,.153,s.z),JADE if i==0 else SLATE,F.RIB)
		k.pop()
	for j in 2:
		k.push(O,j*PI)
		var n:=ceili(s.x*1.13)
		for i in n:
			var w:=s.x/n
			var x:=w*(i+.5)-s.x*.5
			var p:=Vector3(x,k.rng.randf_range(.48,.76),s.z*.5-.226)
			k.orient(p,Basis(Z,k.rng.randf_range(-.42,.5))*Basis(X,k.rng.randf_range(-.18,.18)))
			k.box(O,Vector3(w+.19,1.27,.42),[LIME,SLATE,CEMENT][i%3],F.CAST)
			k.pop()
			var a:=Vector3(x,2.17,s.z*.5-.43)
			k.orient(a,Basis(Z,k.rng.randf_range(-1.,1.))*Basis(X,k.rng.randf_range(-.52,.19)))
			k.box(O,Vector3(w+.098,1.33,.83),[SLATE,INK,CEMENT,COAL][i%4],F.CAST)
			k.pop()
			var p1:=Vector3(x,.036,s.z*.5)
			k.tri(p1-X*w,p1+Z*k.rng.randf_range(.64,2.48),p1+X*w,SLATE,F.PAINT)
			if rich:
				k.beam(a+Y*.7,a+Vector3(.26,1.83,.84),.05,.05,INK)
				k.beam(a+Vector3(.26,1.83,.84),a+Vector3(-.09,1.52,1.64),.05,.05,INK)
		k.pop()
	for i in 13:
		var p:=Vector3(k.rng.randf_range(-.45,.45)*s.x,3.15,k.rng.randf_range(-.45,.45)*s.z)
		k.orient(p,Basis.from_euler(Vector3(k.rng.randf_range(-.48,.48),i*.78,k.rng.randf_range(-.56,.56))))
		k.box(O,Vector3(1.56,.62,.86),[LIME,SLATE,CEMENT][i%3],F.CAST)
		if rich:k.beam(-X*.8,X*1.19+Y*.15,.054,.054,INK)
		k.pop()
	k.beam(Vector3(-s.x*.32,3.12,.2),Vector3(-s.x*.15,5.23,.43),.51,.42,INK)
	for i in 68:
		k.push(Vector3(k.rng.randf_range(-1.,1.)*(s.x*.5+2.6),.034,k.rng.randf_range(-1.,1.)*(s.z*.5+3.4)),i*1.7)
		k.box(O,Vector3(k.rng.randf_range(.13,.69),.12,k.rng.randf_range(.12,.42)),[SLATE,CEMENT,INK][i%3],F.CAST)
		k.pop()

func _terminal()->void:
	# Tilted concrete cantilevers. Leave a hole over the rubble, retaining
	# individual broken trusses across the aisle between the two kiosks.
	for row in [[-10.,6.5,-65.2,13.,10.,-.107,.062],[.5,5.83,-66.3,10.4,8.,.244,.144],
			[14.15,6.94,-69.4,14.,17.,.112,-.034],[-13.1,5.08,-77.2,12.8,10.,.29,-.033],
			[1.9,6.18,-83.4,18.,10.,-.062,-.11],[11.3,4.56,-76.7,7.7,6.75,-.38,.078]]:
		k.orient(Vector3(row[0],row[1],row[2]),Basis(Z,row[5])*Basis(X,row[6]))
		var w:float=row[3]
		var d:float=row[4]
		k.box(O,Vector3(w,.49,d),CEMENT,F.CAST)
		for dir in [-1.,1.]:
			var p:=Vector3(dir*w*.25,.0,d*.46)
			k.beam(p,Vector3(.0,-1.21,.0),.27,.25,SLATE)
			k.beam(p,Vector3(dir*w*.25,-1.67,.0),.211,.29,INK)
			if rich:
				var a:=p
				for j in 9:
					var f:=(j+1.)/9.
					var b:=p+Vector3(w*.19*f,-1.46*sin(f*PI),.18*f)
					k.beam(a,b,.06,.056,COAL)
					a=b
		k.box(Y*.27,Vector3(w+.12,.17,d+.11),SLATE,F.RIB)
		for edge in [-1.,1.]:
			k.box(Z*d*.5*edge,Vector3(w,.64,.16),FOAM,F.ENAMEL)
			k.box(Z*d*.5*edge-Y*.31,Vector3(w,.18,.19),JADE)
		var n:=ceili(w/2.4)
		for i in n+1:
			var x:=w*(float(i)/n-.5)
			k.box(X*x-Y*.51,Vector3(.13,.69,d),SLATE)
			k.box(X*x-Y*.81,Vector3(.33,.13,d),INK)
			if i==n or not rich:continue
			for j in 2:
				var lamp:=Vector3(x+w/n*.5,-.315,(.5-j)*d*.5)
				k.orient(lamp,Basis(X,.418 if j==1 and i==1 else .0))
				k.box(O,Vector3(.29,.13,2.7),INK)
				k.box(-Y*.099,Vector3(.16,.081,2.58),WARM if i%2 else SLATE,F.LIT if i%2 else F.GRILLE)
				if i==1 and j==1:k.beam(Z*1.28+Y*.02,Z*1.23+Y*.653,.039,.04,SLATE)
				k.pop()
		if rich:
			for i in 9:
				var edge:=Vector3(w*(i/9.-.5),.0,d*.5+.11)
				var span:=w/9.
				k.tri(edge-Y*.26,edge+X*.7*span-Y*.14,edge+X*.45*span+Y*.13,CEMENT,F.CAST)
				if i%3==1:
					k.beam(edge,edge+X*.316-Y*.61,.071,.085,SLATE)
					k.beam(edge+X*.316-Y*.61,edge+X*.55-Y*.82,.073,.078,COAL)
		k.pop()
	for i in 3:
		var p:Vector3=[Vector3(-9.,3.73,-66.4),Vector3(14.,4.68,-68.),Vector3(.28,4.36,-82.)][i]
		k.box(p+Y*1.13,Vector3(1.54,3.7,1.6),LIME,F.CAST)
		k.halo(p+Z*3.18,WARM,1.1)
	k.orient(Vector3(-9.,5.67,-59.93),Basis(Z,-.107))
	k.box(O,Vector3(9.26,1.45,.36),JADE,F.ENAMEL)
	k.text("船坞平台",Z*.19,.91,FOAM)
	k.text("B2",Z*.19-X*3.54,.92,WARM)
	k.pop()
	for j in 3:
		var x:=10.62+1.84*j
		var y:=5.41+j*.17
		k.beam(Vector3(x,y,-61.32),Vector3(x,y+1.16,-61.32),.11,.13,INK)
		k.orient(Vector3(x,y,-61.32),Basis(Z,.126 if j!=1 else -.18))
		k.box(O,Vector3(1.66,1.47,.36),INK)
		k.text(["B","0","2"][j],Z*.19,.91,ORANGE)
		k.pop()

func _console(net:bool)->void:
	k.push(O,-PI*.5 if net else PI*.5)
	var tone:=ORANGE if net else JADE
	k.box(Y*.17,Vector3(5.1,.34,1.92),SLATE,F.CAST,.071)
	k.box(Y*.61,Vector3(5.,.64,1.814),INK,F.GRILLE)
	for dir in [-1.,1.]:
		k.push(X*dir*1.6)
		k.box(Y*.93,Vector3(1.56,.83,1.86),tone,F.ENAMEL,.061)
		k.box(Vector3(0.,1.081,.937),Vector3(1.36,.43,.102),INK)
		k.text("01" if dir<0. else "02",Vector3(-.537,1.18,1.),.141,FOAM)
		k.box(Vector3(.496,1.08,.993),Vector3(.184,.071,.03),WARM,F.LIT)
		if net:
			k.box(Vector3(.0,1.05,.984),Vector3(.68,.31,.13),SLATE,F.ROLLER)
		else:
			k.tube(Vector3(0.,1.16,.98),Vector3(0.,1.16,1.067),.162,FOAM,16)
			k.tube(Vector3(0.,1.16,1.062),Vector3(0.,1.16,1.111),.127,ORANGE,16,F.FAIR)
		for x in [-.61,.61]:
			k.cylinder(Vector3(x,1.378,-.42),.065,.107,INK,8)
		# Recessed bolts, gasket, cooling fins and two protective bars.
		for e:float in [-1.,1.]:
			k.box(Vector3(e*.713,1.059,.931),Vector3(.058,.569,.094),COAL)
			k.box(Vector3(e*.695,1.353,.0),Vector3(.116,.083,1.711),SLATE)
			for h:float in [.917,1.234]:
				k.tube(Vector3(e*.632,h,.981),Vector3(e*.632,h,1.012),.027,LIME,6,F.INOX)
		k.box(Vector3(.0,.776,.937),Vector3(1.221,.098,.043),COAL,F.GRILLE)
		k.face(Vector3(.0,1.353,.172),X*.87,-Z*.551,INK,F.GRILLE)
		k.face(Vector3(-.327,1.354,.68),X*.494,-Z*.18,FOAM)
		k.face(Vector3(-.327,1.357,.68),X*.381,-Z*.084,COAL,F.GRILLE)
		if rich:
			for b in 4:
				k.face(Vector3(.419+.043*b,.986,.995),X*.03,Y*(.037+.011*b),LIME)
			k.face(Vector3(-.519,1.045,.997),X*.159,Y*.06,SLATE,F.GRILLE)
			k.box(Vector3(.0,1.327,.95),Vector3(1.38,.053,.178),SLATE)
		k.pop()
	if net:k.tube(Vector3(-.778,.988,-.128),Vector3(.778,.988,-.128),.366,COAL,12,F.RIB)
	for dir in [-1.,1.]:
		k.tube(Vector3(dir*.697,.988,-.128),Vector3(dir*.779,.988,-.128),.463,tone,12)
	k.box(Vector3(0.,.981,.774),Vector3(1.66,.48,.25),DEEP)
	k.box(Vector3(.0,.649,.906),Vector3(1.44,.14,.072),SLATE,F.GRILLE)
	for d:float in [-1.,1.]:
		k.box(Vector3(d*.671,.481,.919),Vector3(.376,.093,.047),ORANGE,F.CAUTION)
		k.box(Vector3(d*2.391,.372,.414),Vector3(.133,.527,1.014),COAL)
		k.box(Vector3(d*2.397,.612,.417),Vector3(.149,.092,1.019),tone)
		for h:float in [.812,1.143]:
			k.tube(Vector3(d*.754,h,.881),Vector3(d*.754,h,.927),.024,LIME,6,F.INOX)
	if net:
		for j in 15:
			var x:=-.661+.091*j
			k.tube(Vector3(x,.988,-.128),Vector3(x+.068,.988,-.128),.382,SLATE if j%3 else LIME,10,F.INOX,false)
	k.text("注意升降" if net else "远程控制",Vector3(0.,1.03,.906),.234,FOAM)
	k.halo(Vector3(0.,1.35,1.),WARM,.83)
	k.pop()

func _stripe(x:float,z:float,w:float,d:float,tint,y:float=.018,kind:int=F.PAINT)->void:
	k.face(Vector3(x,y,z),X*w,-Z*d,tint,kind)

func _apron()->void:
	for dir in [-1.,1.]:
		for i in 3:
			var z:float=[-22.,-74.,-110.][i]
			var d:float=[72.,27.,41.][i]
			_stripe(dir*[4.4,22.,4.4][i],z,.14,d,FOAM)
			_stripe(dir*[4.68,22.28,4.68][i],z,.071,d,ORANGE)
		_stripe(dir*28.46,-62.,.31,148.,ORANGE,.022,F.CAUTION)
		_stripe(dir*26.1,-62.,.45,148.,INK,.019,F.GRILLE)
		for i in 6:
			_stripe(dir*17.,-4.8-i*8.6,17.5,.097,LIME)
	for i in 34:
		_stripe(.0,10.-i*4.23,.118,2.12,FOAM)
	for z in [-2.5,-38.,-104.,-122.]:
		k.push(Vector3(1.89,.026,z))
		k.face(O,X*.35,-Z*2.7,FOAM,F.PAINT)
		k.tri(Vector3(-.85,.0,-1.32),Vector3(.85,.0,-1.32),Vector3(.0,.0,-2.74),FOAM,F.PAINT)
		k.pop()
	for i in 2:
		var dir:=1.-2.*i
		var x:=dir*(11.+i*12.)
		var z:=-51.1-58.5*i
		_stripe(x-dir*.66,z,4.32,6.,DEEP,.02)
		for end in [-1.,1.]:
			_stripe(x-dir*.66,z+end*3.,4.32,.19,ORANGE,.029,F.CAUTION)
		_stripe(x-dir*2.8,z,.189,6.,WARM,.029,F.CAUTION)
		for a in [-.15,.15]:
			_stripe((x+dir*30.)*.5,z+a,30.-absf(x),.087,INK,.038)
	for z in [-97.,-104.]:
		_stripe(-18.,z,24.,.22,FOAM,.027)
	for i in 11:_stripe(-18.-i*.94,-100.5,.37,5.32,JADE,.031)
	for x in [-12.,12.]:
		_stripe(x,-71.3,1.3,34.,CEMENT,.011,F.TILE)

func _quays()->void:
	k.box(Vector3(.0,-1.65,-63.),Vector3(61.,3.26,151.),SLATE,F.CAST)
	k.box(Vector3(36.45,-1.67,-101.),Vector3(13.1,3.33,222.),CEMENT,F.CAST)
	# Crash walls and drive rails form one choke point across both lanes.
	for x:float in PIERS:
		k.push(Vector3(x,0.,NET_Z))
		k.box(Y*4.18,Vector3(.69,8.36,.62),INK)
		k.box(Y*1.21,Vector3(.78,2.42,2.3),CEMENT,F.CAST)
		k.box(Y*2.42,Vector3(.82,.17,2.32),ORANGE,F.CAUTION)
		for d:float in [-1.,1.]:
			k.beam(Vector3(.0,2.38,d*1.02),Vector3(.0,5.26,d*.17),.16,.15,SLATE)
			k.box(Y*5.32+Z*d*.31,Vector3(.74,5.3,.09),LIME,F.INOX)
		k.box(Y*8.46,Vector3(1.,.76,.96),ORANGE)
		k.cylinder(Y*9.01,.184,.36,RED,10,F.LIT)
		for j in 5:
			var at:=Z*(2.30+2.3*j)
			k.box(at+Y*1.18,Vector3(.64,2.36,2.28),CEMENT,F.CAST)
			k.box(at+Y*2.37,Vector3(.68,.12,2.29),SLATE)
			k.box(at+Y*1.45,Vector3(.66,.18,1.68),FOAM,F.PAINT)
		k.pop()
	k.box(Vector3(NET_X,8.42,NET_Z),Vector3(12.2,.42,.53),INK)
	k.box(Vector3(NET_X,8.17,NET_Z),Vector3(11.5,.27,.58),ORANGE,F.CAUTION)
	for d:float in [-1.,1.]:
		k.box(Vector3(NET_X+d*2.85,.018,NET_Z-1.4),Vector3(5.28,.02,.33),FOAM,F.PAINT)
	# A painted lead runs from the paired levers to the motor at the gate.
	for i in 6:
		k.box(Vector3(14.2+2.56*i,.036,-49.45),Vector3(1.88,.016,.15),ORANGE,F.PAINT)
	k.box(Vector3(29.,.036,-42.52),Vector3(.14,.016,13.98),ORANGE,F.PAINT)
	k.box(Vector3(29.67,.036,NET_Z),Vector3(1.48,.016,.16),ORANGE,F.PAINT)
	for i in 12:
		var z:=10.-i*12.
		if i in [4,5,9,10,11]:continue
		k.push(Vector3(30.37,0.,z-5.88))
		k.box(Y*.37,Vector3(.58,.74,11.88),LIME,F.CAST)
		k.box(Y*.71,Vector3(.66,.19,11.89),INK)
		k.face(Vector3(-.297,.451,0.),Z*1.39,Y*.168,FOAM,F.PAINT)
		for d:float in [-1.,1.]:
			k.box(Vector3(-.326,.703,d*4.41),Vector3(.081,.101,.347),ORANGE,F.FAIR)
		k.pop()
	for i in 26:
		var z:=7.-i*8.6
		k.box(Vector3(42.5,.32,z),Vector3(.68,.64,8.52),CEMENT,F.CAST)
		k.box(Vector3(42.5,.62,z),Vector3(.71,.11,8.54),ORANGE)
		k.face(Vector3(36.,.014,z),X*.134,Z*-4.67,FOAM,F.PAINT)
		if i%5==0:_light(Vector3(42.6,0.,z),-1.)
	for i in 18:
		var z:=8.-i*8.2
		k.push(Vector3(-30.32,0.,z))
		k.box(Y*.066,Vector3(.49,.132,8.15),LIME,F.CAST)
		k.box(Vector3(-.29,-1.37,0.),Vector3(.74,3.11,1.84),COAL,F.RUBBER)
		if i not in [13,14]:
			for dz in [-3.92,.0,3.92]:
				k.box(Vector3(0.,.51,dz),Vector3(.1,1.02,.1),SLATE)
			for y in [.51,1.06]:
				k.box(Y*y,Vector3(.083,.079,8.21),FOAM if y>1. else SLATE)
		if i in [2,6,9,16]:_light(O,1.)
		if i in [3,5,10,14,17]:
			k.cylinder(Y*.37,.36,.74,INK,10)
			k.cylinder(Y*.71,.45,.15,ORANGE,10)
		k.pop()
	for z in [-72.5,-114.7]:
		k.cylinder(Vector3(-30.84,.43,z),.29,.86,ORANGE,12)
		k.cylinder(Vector3(-30.84,.84,z),.44,.12,INK,12)
		k.cylinder(Vector3(-30.84,.114,z),.48,.19,SLATE,10)
		for i in 3:
			k.cylinder(Vector3(-30.84,.258+.118*i,z),.321,.067,"9e865b",10,F.RIB)
	# Metal tie-downs are inset, perfectly flush with the walking surface.
	for i in 9:
		var p:=Vector3(-27.2,.054,-61.-7.61*i)
		k.face(p,X*.62,-Z*1.14,SLATE)
		k.face(p+Y*.003,X*.418,-Z*.923,COAL,F.GRILLE)
		k.box(p+Y*.013,Vector3(.31,.057,.059),LIME,F.INOX)

func _light(base:Vector3,dir:float)->void:
	k.push(base)
	k.tube(O,Y*9.,.18,INK,8,F.STEEL,false,.1)
	k.beam(Y*8.89,Vector3(dir*2.,9.7,0.),.14,.17,SLATE)
	k.box(Vector3(dir*2.18,9.7,0.),Vector3(1.86,.23,.62),INK)
	k.box(Vector3(dir*2.18,9.58,0.),Vector3(1.61,.08,.54),WARM,F.LIT)
	k.pop()

func _headland(p:Vector3,width:float,h:float,depth:float,tint:String)->void:
	# Each buttress has an exposed dark foot, weathered upper scarp and
	# a wind-sheared cap of turf. Adjacent facets deliberately interlock.
	k.push(Vector3(p.x,0.,p.z),k.rng.randf_range(-.21,.21))
	var phase:=k.rng.randf_range(.0,PI)
	var foot:=PackedVector3Array()
	var brow:=PackedVector3Array()
	for j in 9:
		var a:=j*TAU/9.+phase
		var q:=Vector3(sin(a)*width,-3.,cos(a)*depth)
		foot.append(q)
		q*=k.rng.randf_range(.31,.74)
		q.y=k.rng.randf_range(.56,.98)*h
		brow.append(q)
	for j in 9:
		var n:=(j+1)%9
		k.tri(foot[j],foot[n],brow[n],tint,F.CAST)
		k.tri(foot[j],brow[n],brow[j],SLATE,F.CAST)
		k.tri(brow[j],brow[n],Y*h,"456555",F.LEAF)
	k.pop()

func _horizon()->void:
	# Two nested ranges. The lower one breaks into flooded saddles and the
	# higher one receives warm light above the remaining belt of blue haze.
	const N:=203
	for band in 2:
		var radius:=246.+band*117.
		var last:=[]
		for i in N+1:
			var a:=TAU*(i%N)/N
			var b:=a+.67*band
			var j:=.37*sin(5.*b)+.19*cos(13.*b)+.11*sin(21.*b)+.09*cos(39.*b)+.049*sin(67.*b)
			var h:=maxf(-5.,22.+band*24.+(55.+band*14.)*j)
			var ray:=Vector3(sin(a),.0,cos(a)*1.29)
			var base:=Vector3(.0,.0,-73.)
			var foot:=base+ray*(radius+17.*cos(7.*a))-Y*3.
			var fold:=base+ray*(radius+16.+14.*sin(9.*b))+Y*h*.5
			var crest:=base+ray*(radius+45.+13.*cos(18.*b))+Y*h
			if i>0:
				k.tri(last[0],last[1],fold,DEEP,F.CAST)
				k.tri(last[0],fold,foot,INK,F.CAST)
				k.tri(last[1],last[2],crest,SLATE,F.CAST)
				k.tri(last[1],crest,fold,DEEP,F.CAST)
			last=[foot,fold,crest]

func _fir(p:Vector3,h:float)->void:
	k.tube(p,p+Y*h*.82,h*.054,INK,5,F.CAST,false,h*.014)
	for i in 3:
		k.tube(p+Y*h*(.21+i*.206),p+Y*h*(.69+i*.175),h*(.286-i*.061),"234741" if i<2 else "345751",6,F.LEAF,false,.011)

func _high_road()->void:
	# A zigzag service road winds away from the head of the car lift.
	for i in 14:
		var p:=Vector3(-22.+(i%5)*9.,.0,-157.-(i/5)*18.+k.rng.randf_range(-2.,2.))
		var h:=k.rng.randf_range(9.,17.)+floorf(i/5.)*6.
		_headland(p,13.,h,14.,SLATE)
		for t in 6:
			var foot:=p+Vector3(k.rng.randf_range(-4.,4.),h*.63,k.rng.randf_range(-4.,4.))
			_fir(foot,k.rng.randf_range(5.,9.))
	for i in 6:
		var p:=Vector3(-23.-i*10.,0.,-181.+sin(i*2.34)*4.7)
		_headland(p,13.,12.+sin(i*1.73)*3.,17.,DEEP)
		k.box(Vector3(p.x,4.,-179.),Vector3(10.11,9.,14.),SLATE,F.CAST)
		k.box(Vector3(p.x,9.,-179.),Vector3(10.14,1.13,14.4),INK,F.CAST)
		k.box(Vector3(p.x,10.04,-175.),Vector3(7.26,.9,.92),LIME,F.CAST)
	for j in 2:
		var a:=Vector3(-24.,9.14,-145.) if j==0 else Vector3(22.,14.,-154.)
		var b:=Vector3(22.,14.,-154.) if j==0 else Vector3(-24.,23.,-178.)
		k.beam(a,b,4.58,1.15,CEMENT,F.CAST)
		k.beam(a-Y*.5,b-Y*.5,4.62,.33,SLATE)
		var prev:=a
		for i in 22:
			var p:=a.lerp(b,(i+1.)/22.)
			for dir in [-1.,1.]:
				var offset:Vector3=Z*dir*2.14
				k.box(p+offset+Y,Vector3(.081,1.18,.081),INK)
				k.beam(prev+offset+Y*1.58,p+offset+Y*1.58,.12,.128,INK)
			if i%3==0:k.box(p-Y*7.74,Vector3(1.64,15.6,1.6),INK)
			prev=p
	# The next chapter's receivers above the treeline.
	for i in 2:
		var p:=Vector3(-13.+i*23.,.0,-201.+i*6.)
		var h:=46.-i*11.
		k.tube(p,p+Y*h,1.22,INK,8,F.STEEL,false,.53)
		for j in 3:
			k.cylinder(p+Y*(h-j*3.7),1.56,.31,RED,10)
			k.box(p+Y*(h-j*3.7+.762),Vector3(5.61,1.45,.65),LIME,F.GRILLE)
		k.cylinder(p+Y*(h+1.96),.38,.72,RED,8,F.LIT)

func _waterfront()->void:
	k.face(Vector3(.0,SEA,-93.),X*1050.,-Z*950.,"14556a",F.SEA)
	_horizon()
	_high_road()
	const Port=preload("res://front/foreshore_kit.gd")
	Port.dockyard(k,Vector3(154.,1.4,-99.),-PI*.5,true)
	Port.dockyard(k,Vector3(-219.,.71,-115.),PI*.5,true)
	for i in 9:
		_headland(Vector3(-46.-i*10.,.0,26.+i*6.),18.,k.rng.randf_range(6.,24.),18.,SLATE)
	for i in 7:
		_headland(Vector3(-67.+k.rng.randf_range(-18.,18.),0.,k.rng.randf_range(-19.,-4.)),11.,k.rng.randf_range(1.,7.),9.,SLATE)
	# A high-water refuge, independent of the roll-on berth.
	k.push(Vector3(-62.,0.,-8.))
	for x in [-4.,4.]:
		for z in [-4.,4.]:
			k.tube(Vector3(x,-3.,z),Vector3(x,11.,z),.57,CEMENT,8,F.CAST)
			k.beam(Vector3(x,.0,z),Vector3(-x,9.8,z),.28,.4,SLATE)
			k.beam(Vector3(x,.0,z),Vector3(x,9.8,-z),.28,.4,SLATE)
	k.box(Y*10.8,Vector3(12.,.92,12.),CEMENT,F.CAST)
	k.box(Y*13.32,Vector3(8.4,4.12,8.4),FOAM,F.CAST)
	k.box(Y*13.78,Vector3(8.6,1.83,8.6),JADE,F.GLASS)
	k.box(Y*15.42,Vector3(10.67,.62,10.67),RED,F.RIB)
	k.tube(Y*15.5,Y*22.,.107,INK,8)
	k.text("应  急",Vector3(4.21,12.14,0.),.85,RED,4.7,PI*.5)
	for j in 4:
		k.push(O,j*PI*.5)
		for i in 9:
			var x:=(i-4.)*1.43
			k.box(Vector3(x,11.89,5.74),Vector3(.1,1.27,.1),SLATE)
			if i>1 and i<7:k.box(Vector3(x,13.78,4.35),Vector3(.11,1.88,.1),INK)
		k.box(Vector3(0.,12.46,5.74),Vector3(11.61,.1,.1),RED)
		k.pop()
	k.pop()

const Ferry=preload("res://front/whitecap_ferry.gd")
var _host:Node3D
var _ship:Ferry
var _net:MeshInstance3D
var _levers:MeshInstance3D
var _buttons:MeshInstance3D
var _spool:MeshInstance3D
var _beam:MeshInstance3D
var _clock:=.0
var _release:=-1.
var _departure:=-1.

func _part(root:Node3D,material:Material,label:String,at:Vector3)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.position=at
	node.mesh=k.background.mesh()
	node.material_override=material
	node.layers=2|16
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	k=Kit.new()
	k.layer=k.background
	return node

func animate(root:Node3D,_layout:Dictionary,paint:Material,tier:int)->void:
	_host=root
	_ship=Ferry.new()
	_ship.mount(root,paint,tier,FERRY)
	k=Kit.new()
	k.layer=k.background
	for z in [-1.6,1.6]:
		for offset in [-.23,.23]:
			k.beam(Z*(z+offset),Vector3(-.18,.35,z+offset),.061,.076,FOAM)
		k.tube(Vector3(-.18,.35,z-.32),Vector3(-.18,.35,z+.32),.071,RED,10,F.ENAMEL)
	_levers=_part(root,paint,"NetHandles",Vector3(10.99,.99,-51.1))
	for z in [-1.6,1.6]:
		k.tube(Vector3(.0,0.,z),Vector3(.075,0.,z),.133,CYAN,16,F.LIT)
	_buttons=_part(root,paint,"WinchLights",Vector3(-22.947,1.16,-109.6))
	k.tube(-Z*.73,Z*.73,.359,COAL,12)
	for i in 17:
		var z:=-.671+.084*i
		k.tube(Z*z,Z*(z+.072),.386,SLATE if i%5 else ORANGE,12,F.INOX,false)
	for i in 4:
		k.orient(O,Basis(Z,i*PI*.5))
		k.box(Y*.386,Vector3(.064,.028,1.38),FOAM)
		k.pop()
	_spool=_part(root,paint,"WinchDrum",Vector3(-24.128,.988,-109.6))
	for y in [.0,3.63]:
		k.box(Y*y,Vector3(11.46,.25,.22),ORANGE,F.CAUTION)
	for i in 17:
		for dir in [-1.,1.]:
			var x:float=-5.48+i*.685
			var top:=minf(3.61,(5.58-dir*x)*1.72)
			if top>.1:k.beam(Vector3(x,.05,0.),Vector3(x+dir*top/1.72,top,0.),.053,.051,SLATE)
	for i in 7:k.box(Vector3(-5.1+i*1.7,.0,0.),Vector3(.36,.41,.36),INK)
	_net=_part(root,paint,"LandingNet",Vector3(NET_X,4.23,NET_Z))
	var shaft:=ShaderMaterial.new()
	shaft.shader=Shader.new()
	shaft.shader.code="""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
varying float dist;
void vertex(){ dist=VERTEX.z; }
void fragment(){
	float edge = clamp(dot(normalize(NORMAL),VIEW),0.,1.);
	float fog = pow(1.-smoothstep(1.,115.,dist),1.46);
	ALBEDO=vec3(1.,.89,.56);
	ALPHA=(.10+.35*edge)*fog*smoothstep(.0,.58,edge);
}
"""
	k.tube(Z*1.72,Z*117.,.81,FOAM,24,F.LIT,false,7.4)
	_beam=_part(root,shaft,"BeaconRay",TOWER+Y*31.69)
	_beam.layers=2
	k=null
	_clock=.0
	_release=-1.
	_departure=-1.
	seek(.0)

func react(step:int,complete:bool)->void:
	if step==0 and not complete:
		_release=-1.
		_departure=-1.
	else:
		if _release<0.:_release=_clock
		if step>=2 or complete:
			if _departure<0.:_departure=_clock
		else:_departure=-1.
	seek(_clock)

func seek(t:float)->void:
	_clock=t
	if not _ship:return
	var drop:=t-_release if _release>=0. else -1.
	var cast_off:=t-_departure if _departure>=0. else -1.
	# Keep objective clocks identical while disabling idle wave motion
	# and light sweeps for players who reduce motion.
	var ambience:=.0 if _host.get("reduced") else t
	_levers.rotation.z=2.02*smoothstep(.0,.42,drop)
	_net.position.y=4.23-4.01*smoothstep(.28,1.57,drop)
	_buttons.visible=cast_off>=0.
	_spool.rotation.z=-TAU*2.75*smoothstep(.03,1.94,cast_off)
	_beam.basis=Basis(Y,.9+ambience*.63)*Basis(X,.041)
	_ship.seek(ambience,cast_off)
