## Pier-side building fronts, staff flats, dry risers and service crossings.
## All occupy the outer quays or fully clear the approach and fall envelopes.
extends RefCounted
const Route=preload("res://crossing/roofs_path.gd")
const K=preload("res://crossing/roofs_mesh.gd")
const Sun=preload("res://crossing/roofs_shadow.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("282a2b")
const FRAME:=Color("3e403c")
const STEEL:=Color("676862")
const EDGE:=Color("929389")
const COOL:=Color("bdc8bd")
const TEAL:=Color("869887")
const CREAM:=Color("ceaf93")
const OXIDE:=Color("7d433b")
const RED:=Color("d44939")
const METAL:=Color("596259")
const BOTTOM:=Route.BELOW
const CANVAS:=[Color("888477"),Color("7c5249"),Color("c5bdaa"),Color("49534c")]
var quality:int
var halos:Array=[]
var steam:Array[Vector3]=[]
var shade:Sun

func _init(detail:int):
	quality=detail
	shade=Sun.new(detail)

func beacon(at:Vector3,warm:bool,width:float)->void:
	var color:=Color("f2c399ac") if warm else Color("b0d6c8a2")
	halos.append([at,color,width])

func crown(k:K,site:Vector3,w:float,d:float,id:int)->void:
	# Distinct parapets, antenna arrays and a recessed light band above
	# the far curtain walls. Heights are deterministic across tiers.
	if id%4==1:return
	var shape:=(id+14)%5
	if shape==0 or shape==2:
		var cap:=site+Y*w*.136
		k.box(cap,Vector3(w*.81,w*.276,d*.8),FRAME,K.RIBS)
		k.box(cap+Y*w*.181,Vector3(w*.585,w*.124,d*.492),STEEL)
		k.box(cap+Y*w*.149,Vector3(w*.84,.177,d*.85),TEAL if shape else CREAM,K.GLOW)
		k.box(cap+Y*w*.39,Vector3(.197,w*.613,.209),METAL)
		k.box(cap+Y*w*.698,Vector3(.269,.436,.284),RED,K.HAZARD)
	elif shape==3:
		var side:=site-X*w*.386+Z*d*.497
		k.box(side-Y*3.918,Vector3(w*.103,22.,.309),FRAME)
		k.box(side-Y*2.87+Z*.19,Vector3(.364,18.,.117),STEEL)
		k.box(side+Y*7.289,Vector3(.311,.52,.318),RED,K.HAZARD)
		var apex:=side+Y*6.943
		var low:=site+X*w*.448+Z*d*.497
		k.beam(apex,low,.68,.389,FRAME)
		k.triangle(side,low,apex,METAL,K.RIBS)
		k.triangle(side-Z*d,apex-Z*d,low-Z*d,FRAME)
		k.quad(apex,low,low-Z*d,apex-Z*d,STEEL,K.TIN)
	elif shape==4:
		k.box(site-Y*.469,Vector3(w+.147,.248,d+.362),TEAL,K.GLOW)
		k.box(site+Y*1.479,Vector3(w*.749,3.141,d*.788),FRAME,K.RIBS)
		k.box(site+Y*3.184,Vector3(w*.606,1.438,d*.633),METAL)
		k.box(site+Y*4.262,Vector3(w*.431,1.136,d*.449),FRAME)

func building(k:K,site:Vector3,w:float,d:float,id:int,side:float)->void:
	var height:=site.y-BOTTOM
	var rows:=ceili(height/3.24)
	var story:=height/rows
	var out:=-X*side
	var across:=Z*side
	var edge:=site+out*(w*.5+.193)
	var face:=Basis(across,Y,out)
	var housing:=(id+int(side))%3==0
	var tone:=Color("7c8b89") if housing else STEEL
	var row:=clampi(roundi((-BOTTOM-.92)/story),2,rows-1)
	var floor_pos:=Vector3(edge.x,BOTTOM+row*story,edge.z)
	for j in range(-2,2):
		if row+j>=rows:continue
		var sill:=floor_pos+Y*(j*story)
		k.box(sill,Vector3(.402,.192,d+.071),tone)
		k.box(sill-Y*.143,Vector3(.463,.096,d+.154),DARK)
		if quality>0 and housing and (quality>=2 or j in [-1,0]):_flats(k,sill,face,j,id)
	if quality>0 and not housing:
		_mechanical(k,floor_pos,face,story,id)
	var upper:=minf(site.y-.348,floor_pos.y+story*2.207)
	var post:=Vector3(edge.x,upper,edge.z)+across*d*.369
	var length:=upper-BOTTOM
	k.box(post-Y*length*.5,Vector3(.441,length,.768),FRAME,K.RIBS)
	k.box(post-Y*length*.5+out*.278,Vector3(.153,length,.168),OXIDE if id%2 else EDGE)
	var door:=floor_pos-across*d*.276+Y*story*.498+out*.498
	if not housing:
		var plaque:=door-Y*.042
		k.box(plaque,Vector3(5.547,1.285,.263),DARK,K.METAL,face)
		k.tile(plaque+out*.144,across*5.416,Y*1.151,Color("343533"),K.PLATE)
		var word:="R2" if id%2 else "P4"
		k.print_tag(plaque+out*.161,across*1.147,Y*.663,word,EDGE)
		k.tile(plaque+out*.171+Y*.514,across*5.311,Y*.061,TEAL,K.GLOW)
	if quality>=2:
		var stack:=floor_pos+out*.284-across*1.222
		var high:=Vector3(stack.x,site.y+.343,stack.z)
		var low:=Vector3(stack.x,BOTTOM,stack.z)
		k.pipe(low,high,.108,METAL,K.STAINLESS,6)
		for j in range(-3,1):
			k.box(stack+Y*j*story,Vector3(.594,.114,.359),FRAME)
		var screen:=edge-across*d*.313-out*2.006
		k.box(screen+Y*.576,Vector3(2.743,1.143,3.782),STEEL,K.TIN)
		k.tile(screen+Y*.653+out*1.383,across*3.378,Y*.76,DARK,K.INTAKE,9.)
		k.box(screen+Y*1.183,Vector3(2.941,.177,3.946),FRAME)

func _flats(k:K,at:Vector3,face:Basis,row:int,id:int)->void:
	var across:=face.x
	var out:=face.z
	var off:=1.398 if (id+row)%2 else -1.398
	var deck:=at+out*.409+across*off
	var rail:=deck+out*.543
	k.box(deck,Vector3(8.419,.162,1.148),FRAME,K.METAL,face)
	k.box(rail+Y*.375,Vector3(8.389,.696,.118),STEEL,K.RIBS,face)
	k.box(rail+Y*.994,Vector3(8.419,.053,.086),EDGE,K.METAL,face)
	for i in 5:
		k.box(rail+across*(i-2)*2.062+Y*.501,Vector3(.071,.992,.068),FRAME)
	var ac:=deck+across*(3.166 if row%2 else -3.095)+Y*1.682
	k.box(ac,Vector3(1.319,.877,.594),EDGE,K.METAL,face)
	k.tile(ac+out*.304+across*.197,across*.762,Y*.762,FRAME,K.AIR,id%3)
	k.tile(ac+out*.307-across*.483,across*.184,Y*.496,STEEL,K.INTAKE,9.)
	if quality<2:return
	if row==0 or row==-2:
		var eave:=deck+Y*2.751-out*.277
		var lip:=eave+out*1.231-Y*.363
		var shade:Color=CANVAS[id%CANVAS.size()]
		k.quad(lip-across*3.932,lip+across*3.932,eave+across*3.932,eave-across*3.932,shade,K.CANVAS)
		k.tile(lip-Y*.103,across*7.864,Y*.209,shade,K.CANVAS)
		for j in 6:
			var strut:=across*(j-2.5)*1.551
			k.beam(eave+strut,lip+strut,.054,.079,EDGE)
			if j==0 or j==5:k.beam(eave+strut-Y*.834,lip+strut,.071,.081,FRAME)
	if row==-1:
		var glow:=deck+Y*2.566+out*.116
		k.tile(glow,across*2.476,Y*.108,CREAM,K.GLOW)
		beacon(glow+out*.25,true,4.867)
	for j in 2:
		var sill:=rail+across*(float(j)*2.182-.814)+Y*.724
		k.box(sill,Vector3(.862,.258,.242),OXIDE,K.TIN,face)
		for v in 3:
			var leaf:=sill+across*(v-1)*.262
			k.tile(leaf+Y*.23,across*.237,Y*(.238+.113*v),Color("416656"),K.CANVAS)
	if row%2==0:
		var line:=deck+Y*2.282+out*.246-across*off
		k.beam(line-across*1.846,line+across*1.846,.038,.044,EDGE)
		for s:float in [-1.,1.]:
			k.beam(line+across*1.846*s,line+across*1.846*s-out*.91,.062,.057,DARK)
		for i in 4:
			var u:=line+across*(i-1.5)*.767
			var hem:=u-Y*(.781+.109*(i%3))+out*.117
			var shade:Color=CANVAS[(i+id)%4]
			k.quad(hem-across*.279,hem+across*.279,u+across*.295,u-across*.295,shade,K.CANVAS)
			k.tile(hem+Y*.096+out*.008,across*.51,Y*.034,EDGE,K.PAINT)

func _mechanical(k:K,at:Vector3,face:Basis,story:float,id:int)->void:
	var across:=face.x
	var out:=face.z
	for i in 2:
		var q:=at+across*(3.679+i*.459)+out*.446
		var base:=Vector3(q.x,BOTTOM,q.z)
		k.pipe(q+Y*1.431,base,.176,OXIDE if i else STEEL,K.METAL,6)
		k.pipe(q+Y*1.396,q+Y*1.396-out*.686,.176,STEEL,K.METAL,6)
		for j in range(-2,1):
			k.box(q+Y*j*story,Vector3(.748,.159,.439),FRAME)
	for j in range(-2,0):
		var duct:=at+Y*story*(j+.465)+out*.164
		k.box(duct,Vector3(6.296,1.662,.57),STEEL,K.RIBS,face)
		k.tile(duct+out*.294,across*5.723,Y*1.368,DARK,K.INTAKE,17.)
		for v:float in [-1.,1.]:
			k.box(duct+across*v*1.084+out*.316,Vector3(.139,1.559,.161),EDGE)
		var rim:=duct+Y*.944+out*.243
		k.box(rim,Vector3(6.57,.145,.823),FRAME,K.METAL,face)
		var practical:=rim+out*.412-Y*.109
		k.tile(practical,across*2.136,Y*.113,CREAM if id%2 else COOL,K.GLOW)
		beacon(practical,id%2==1,3.986)

func _mast_at(index:int,side:float)->Vector3:
	var z:=-19.5*index+5.32
	if index==4:z=-67.143
	return Vector3(side*22.712,-2.421+sin(index*5.79+side)*3.173,z)

func yard_lights(k:K,index:int,side:float)->void:
	var mast:=_mast_at(index,side)
	var h:=mast.y-BOTTOM
	var out:=-X*side
	var head:=mast+out*.894
	var warm:=(index+int(side))%3!=0
	var tint:=CREAM if warm else COOL
	k.box(mast-Y*h*.5,Vector3(.198,h,.193),FRAME)
	k.box(mast+out*.5-Y*.246,Vector3(1.483,.154,.204),METAL)
	k.beam(mast-Y*1.616,head-Y*.292,.096,.103,STEEL)
	k.box(head,Vector3(2.591,.493,.544),DARK)
	k.tile(head+Z*.281,X*2.419,Y*.341,tint,K.GLOW)
	k.tile(head+out*1.307,Z*side*.427,Y*.381,tint,K.GLOW)
	k.tile(head-Y*.252,X*2.427,Z*.437,tint,K.GLOW)
	for i in 2:
		k.box(head+Z*.281+X*(i-.5)*.873,Vector3(.071,.471,.121),FRAME)
	beacon(head+Z*.339,warm,7.117)
	if quality==0:return
	var next:=_mast_at(index+1,side)
	var prior:=mast
	for i in range(1,6):
		var t:=i/5.
		var q:=mast.lerp(next,t)-Y*6.27*t*(1.-t)
		k.pipe(prior,q,.035,DARK,K.RUBBER,3,false)
		prior=q
	var box:=mast-Y*2.738
	k.box(box,Vector3(.427,.862,.331),STEEL)
	k.tile(box+Z*.179,X*.268,Y*.491,OXIDE,K.GAUGE,3.)

func chimney(k:K,base:Vector3,h:float)->void:
	var top:=base+Y*h
	shade.block(base+Y*h*.5,Vector3(3.4,h,3.4))
	k.barrel(base+Y*h*.5,Y,2.067,h,Color("c1bfa9"),K.CONCRETE,16,1.594)
	for i in 4:
		var r:=1.66+.039*i
		k.barrel(top-Y*(1.069+i*3.313),Y,r,1.761,Color("b64533"),K.PAINT,16,r-.024,false)
	k.barrel(top-Y*.163,Y,1.749,.376,DARK,K.METAL,16)
	k.barrel(top+Y*.027,Y,1.328,.034,Color("111820"),K.RUBBER,16)
	steam.append(top+Y*.05)
	var walk:=top-Y*5.939
	k.barrel(walk,Y,2.167,.181,FRAME,K.METAL,16)
	k.barrel(walk+Y*.941,Y,2.127,.061,OXIDE,K.METAL,16,-1.,false)
	for j in 8:
		var dir:=X.rotated(Y,j*TAU/8.)
		k.box(walk+dir*2.101+Y*.502,Vector3(.081,1.059,.076),OXIDE)
		if j%2==0:
			k.box(top+dir*1.568+Y*.193,Vector3(.179,.449,.188),RED,K.HAZARD)
	if quality==0:return
	for j in 4:
		var dir:=X.rotated(Y,(j+.5)*TAU/4.)
		k.box(walk+dir*2.08-Y*.174,Vector3(.233,.168,.232),CREAM,K.GLOW)
		beacon(walk+dir*2.21-Y*.182,true,2.63)
	for side:float in [-1.,1.]:
		var riser:=base+X*side*2.212
		var outlet:=riser+Y*(h-5.937)
		k.pipe(riser,outlet,.123,OXIDE,K.METAL,7)
		k.pipe(outlet,outlet-X*side*.677,.126,STEEL,K.METAL,7)
		for j in 6:
			k.box(riser+Y*(h-5.957)*(float(j)/6.)-X*side*.236,Vector3(.963,.137,.387),FRAME)
	var cage:=base+Z*2.131
	for dx:float in [-.376,.376]:
		k.box(cage+Y*(h-6.)*.5+X*dx,Vector3(.077,h-6.,.077),OXIDE)
	for j in ceili((h-6.)/1.293):
		k.tile(cage+Y*1.293*j,X*.854,Y*.108,EDGE,K.METAL)
	var sign_at:=cage+Y*(h-8.116)
	k.box(sign_at,Vector3(1.164,.772,.127),DARK)
	k.print_tag(sign_at+Z*.069,X*.979,Y*.411,"K-07",EDGE)

func crossing(k:K,z:float,above:bool)->void:
	var y:=12.416 if above else -10.527
	var at:=Vector3(0.,y,z)
	var w:=48.294
	shade.block(at,Vector3(w,2.88,2.182))
	var ink:=Color("9b6246") if above else METAL
	k.box(at,Vector3(w,2.88,2.182),DARK,K.RIBS)
	for side:float in [-1.,1.]:
		var panel:=at+Z*side*1.102
		k.tile(panel,X*side*(w-.132),Y*2.783,STEEL,K.FACADE,absf(z),Vector2.ZERO,Vector2(23.,1.))
		k.box(panel-Y*1.271,Vector3(w,.368,.246),ink)
		k.box(panel+Y*1.379,Vector3(w,.343,.292),FRAME)
		var column:=at+X*side*(w*.5-1.156)
		k.box(column-Y*(y-BOTTOM)*.5,Vector3(1.362,y-BOTTOM,2.732),FRAME,K.CONCRETE)
		k.beam(column-Y*5.772,column-X*side*5.829-Y*1.418,.511,.559,ink)
		k.box(column+Y*1.824,Vector3(2.347,1.262,2.814),STEEL,K.RIBS)
		var pipetop:=at+Z*side*.571+Y*1.578
		k.pipe(pipetop-X*23.873,pipetop+X*23.873,.173,OXIDE if side>0. else STEEL,K.METAL,6)
	for j in 13:
		var leg:=at+X*(j-6)*3.892
		k.box(leg,Vector3(.18,3.085,2.438),ink)
		if quality>0:
			var a:=leg+Z*1.211
			if j<12:k.beam(a-Y*1.243,a+X*3.892+Y*1.291,.117,.139,STEEL)
			if j%3==0:
				var flood:=a-Y*1.559
				k.lamp(flood,1.344,CREAM)
				beacon(flood+Z*.112,true,4.967)
	if quality>0:
		for j:float in [-1.,1.]:
			var base:=at+X*j*(20.446 if above else 14.412)
			k.box(base-Y*(y-BOTTOM)*.5,Vector3(.852,y-BOTTOM,1.537),FRAME)
			k.beam(base-Y*4.668,base-X*j*3.16-Y*1.357,.391,.424,STEEL)

func docked(k:K,group:int)->void:
	if group==0:crossing(k,-25.217,false)
	if group==2:crossing(k,-77.94,true)
	if group==3:crossing(k,-121.646,false)
	if group==6:
		crossing(k,-235.776,true)
		crossing(k,-246.475,false)
	if group==8:crossing(k,-317.16,false)
	if group in [1,4,7]:
		var z:=-39.*group+4.016
		var level:=Vector3(.0,14.237,z)
		for side:float in [-1.,1.]:
			var mast:=level+X*side*22.763
			k.box(mast-Y*(mast.y-BOTTOM)*.5,Vector3(.333,mast.y-BOTTOM,.363),FRAME)
			k.box(mast-Y*.346,Vector3(.434,1.042,2.823),STEEL)
			k.box(mast+Y*.413,Vector3(.229,.521,.252),RED,K.HAZARD)
		for line in (3 if quality>0 else 1):
			var prior:=level-X*22.763+Z*(line-1)*1.027
			var sag:=1.826+line*.778
			for j in range(1,11):
				var t:=j/10.
				var end:=level+X*(t-.5)*45.526+Z*(line-1)*1.027-Y*4.*t*(1.-t)*sag
				k.pipe(prior,end,.049,DARK,K.RUBBER,3,false)
				prior=end
				if line==0 and j%2==1:
					k.box(end-Y*.149,Vector3(.492,.342,.376),DARK)
					k.box(end-Y*.342,Vector3(.396,.092,.296),CREAM,K.GLOW)
					beacon(end-Y*.366,true,4.46)

## Parked reefers along the quay access road. The centre lane and every
## cross-track remain clear. Only the roof, cab and wheel arches read at
## this height, so each recessed axle is a single dark undercarriage.
func truck(k:K,side:float,z:float)->void:
	var at:=Vector3(17.421*side,BOTTOM,z)
	var front:=Z*side
	var body:=at-front*.93
	var cab:=at+front*2.608
	var color:=Color("8f9387") if side>0. else Color("63767e")
	k.box(at+Y*.694,Vector3(2.112,.516,7.372),DARK)
	k.box(body+Y*1.972,Vector3(2.276,2.296,5.184),color,K.RIBS)
	k.box(body+Y*3.162,Vector3(2.364,.123,5.246),EDGE)
	k.box(body+Y*3.316+front*1.606,Vector3(1.628,.207,1.094),METAL)
	k.tile(body+Y*3.426+front*1.606,X*1.447,-Z*.998,DARK,K.INTAKE,11.)
	k.rimmed(cab+Y*1.457,Vector3(2.118,2.062,2.044),OXIDE,.181,K.METAL)
	k.tile(cab+front*1.029+Y*1.871,X*side*1.916,Y*.701,FRAME,K.GLASS)
	for offset:float in [-1.,1.]:
		var marker:=at+X*offset*.846
		k.box(marker+front*3.644+Y*.892,Vector3(.269,.234,.121),COOL,K.GLOW)
		k.box(marker-front*3.697+Y*.858,Vector3(.184,.214,.091),RED,K.GLOW)
		k.box(at+Y*.454+front*offset*2.846,Vector3(2.193,.911,1.104),DARK,K.RUBBER)
		k.tile(cab+X*offset*1.069+Y*1.816,-Z*offset*1.44,Y*.642,FRAME,K.METAL)
