## Outdoor cover fittings, local to the eight surveyed footprints on each
## deck. Keep the same lifting sockets, twist locks and service panels under
## both optical filters. The narrow decorative strips skip the shadow pass.
extends RefCounted
const K=preload("res://world/fabric.gd")
const F=K.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:="2b302b"
const OIL:="191e1b"
const ALLOY:="919187"
const GALV:="bcc3be"
const LINEN:="dedbc6"
const AMBER:="b89d6e"
var k:K

func dress(kit:K,id:int,kind:String,w:float,d:float,h:float)->void:
	k=kit
	var prev:=k.layer
	match kind:
		"road":_casting(id,w,d,h)
		"container":
			k.push(Vector3.ZERO,PI*.5 if d>w else 0.)
			_freight(maxf(w,d),minf(w,d),h,id)
			k.pop()
		"case":_transit(w,d,h)
		"booth":_inspection(w,d)
		"winch":_brake(w,d)
		"pillar":_riser(w,d,h)
		"planter":_foliage(w,d,id)
	k.layer=prev

func _casting(id:int,w:float,d:float,h:float)->void:
	# Reinforced ends, drain-through slots and embedded lifting irons. Keep
	# the centre bare for the sentry's deliberate miss in the opening shot.
	var top:=.59+(h-.19)*.5
	var rail:=k.swap("535652","4f676e")
	var nose:=d*.265
	for turn in [0.,PI]:
		k.push(Vector3.ZERO,turn)
		k.layer=k.structure
		var p:=Vector3(.5*w-.275,.425,nose+.005)
		k.face(p,X*.31,Y*.139,rail)
		k.text("0"+str(id%8+1),p+Z*.005,.081,LINEN,.24)
		k.layer=k.fine
		k.face(Vector3(-.15,.704,nose+.006),X*.024,Y*.292,"746b59",F.CAST)
		for s in [-1.,1.]:
			var x:float=s*(.5*w-.607)
			var at:=Vector3(x,.124,d*.5+.004)
			k.face(at,X*.398,Y*.121,OIL,F.RUBBER)
			k.face(at+Y*.049+Z*.002,X*.405,Y*.019,rail)
			k.box(Vector3(s*(w*.5-.107),.664,nose+.004),Vector3(.074,.619,.019),rail,F.ENAMEL)
			for y in [.408,.915]:
				k.face(Vector3(s*(w*.5-.107),y,nose+.016),X*.032,Y*.03,GALV,F.INOX)
		k.face(Vector3(.0,.568,nose+.004),X*(w-.341),Y*.022,"bca876",F.PAINT)
		k.push(Vector3(.5*w,0.,0.),PI*.5)
		k.face(Vector3(.0,.692,-.032),X*(d*.36),Y*.59,rail,F.ENAMEL)
		k.face(Vector3(.0,.728,-.029),X*.115,Y*.226,OIL)
		k.face(Vector3(.0,.465,-.029),X*.141,Y*.048,ALLOY)
		k.pop()
		k.pop()
	for s in [-1.,1.]:
		var p:=Vector3((w*.5-.646)*s,top+.004,0.)
		k.face(p,X*.315,-Z*.197,rail)
		k.face(p+Y*.004,X*.245,-Z*.124,OIL)
		k.box(p+Y*.011,Vector3(.027,.023,.132),GALV,F.INOX)
		k.box(p+Y*.009-X*.083,Vector3(.141,.019,.03),ALLOY)
	k.layer=k.structure

func _freight(w:float,d:float,h:float,id:int)->void:
	var edge:=k.swap("794334" if id%3 else "465342","62695b")
	var cold:=k.swap("b9a27c","9caa9a")
	for turn in [0.,PI]:
		k.push(Vector3(0.,0.,d*.5-.09).rotated(Y,turn),turn)
		# Welded corner castings and the fork pockets cut into the bottom rail.
		for s in [-1.,1.]:
			k.face(Vector3(s*.948,.112,.081),X*.371,Y*.124,OIL)
			k.face(Vector3(s*.948,.057,.084),X*.359,Y*.019,ALLOY)
			k.face(Vector3((w*.5-.316)*s,h-.123,.081),X*.39,Y*.117,LINEN,F.CAUTION)
			k.face(Vector3((w*.5-.43)*s,.112,.082),X*.262,Y*.063,cold)
		k.layer=k.fine
		for s in [-1.,1.]:
			for y in [.111,h-.111]:
				var p:=Vector3((w*.5-.117)*s,y,.0)
				k.box(p,Vector3(.244,.218,.185),edge,F.ENAMEL)
				k.face(p+Z*.096,X*.123,Y*.078,OIL)
		# Raised ribs either side of the painted identity and under the sill.
		for i in 12:
			var x:float=(w-.85)*(i/11.-.5)
			var ht:=1.688 if i<2 or i>9 else .524
			k.face(Vector3(x,.205+ht*.5,.034),X*.071,Y*ht,edge,F.ENAMEL)
			for side in [-1.,1.]:
				k.face(Vector3(x+.054*side,.205+ht*.5,.018),X*.037-Z*.032*side,Y*ht,edge)
		k.pop()
		k.layer=k.structure
		k.push(Vector3(w*.5-.073,0.,0.).rotated(Y,turn),turn+PI*.5)
		# Split doors, weather gaskets, secured cams and an intact numbered seal.
		for s in [-1.,1.]:
			var mid:float=s*(.25*d-.015)
			k.face(Vector3(mid,1.328,.005),X*(d*.5-.349),Y*1.992,edge,F.ROLLER)
			k.face(Vector3(s*.173,1.334,.009),X*.018,Y*2.114,OIL)
			k.face(Vector3(s*(d*.5-.265),1.298,.009),X*.036,Y*2.29,OIL)
			var x:float=s*(d*.5-.429)
			k.box(Vector3(x,h*.5,.031),Vector3(.043,h-.361,.05),ALLOY,F.INOX)
			k.face(Vector3(mid,.536,.014),X*.422,Y*.183,OIL)
			k.text(k.swap("HKL","B07"),Vector3(mid,.536,.018),.101,LINEN,.329)
			k.layer=k.fine
			for y in [.398,.97,1.76,2.307]:
				k.box(Vector3(s*(d*.5-.199),y,.05),Vector3(.28,.097,.049),edge,F.ENAMEL)
				k.box(Vector3(s*(d*.5-.171),y,.071),Vector3(.062,.136,.036),ALLOY,F.INOX)
				for rod in [s*.37,x]:
					k.box(Vector3(rod,y,.054),Vector3(.104,.069,.04),GALV)
			k.box(Vector3(s*.603,1.036,.072),Vector3(.464,.046,.053),ALLOY,F.INOX)
			k.box(Vector3(s*.623,1.036,.094),Vector3(.217,.069,.03),OIL,F.RUBBER)
			k.box(Vector3(s*.467,.954,.086),Vector3(.085,.156,.035),cold,F.ENAMEL)
			k.layer=k.structure
		k.face(Vector3(0.,1.188,.009),X*.03,Y*1.843,OIL)
		k.pop()

func _transit(w:float,d:float,h:float)->void:
	var count:=2 if w>2.55 else 1
	var step:=w/count
	var span:=step-.085
	var depth:=d-.089
	for i in count:
		k.push(X*(-w*.5+step*(i+.5)))
		for a in [0.,PI]:
			k.push(Vector3.ZERO,a)
			var z:=depth*.5
			k.face(Vector3(0.,h-.19,z+.005),X*(span-.116),Y*.029,OIL)
			k.face(Vector3(0.,.206,z+.005),X*(span-.104),Y*.026,DARK)
			var p:=Vector3(-span*.29,h*.535,z+.005)
			k.face(p,X*.115,Y*.178,LINEN)
			k.face(p+Z*.002+Y*.013,X*.094,Y*.107,OIL,F.GRILLE)
			k.layer=k.fine
			for s in [-1.,1.]:
				for y in [.229,h-.158]:
					var q:=Vector3(s*(span*.5-.075),y,z-.04)
					k.box(q,Vector3(.168,.187,.13),DARK,F.ENAMEL)
					k.face(q+Z*.068,X*.042,Y*.046,ALLOY)
				k.box(Vector3(s*.267*span,.34,z+.01),Vector3(.034,.192,.031),DARK,F.ENAMEL)
				k.face(Vector3(s*.361*span,.41,z+.032),X*.047,Y*.073,ALLOY)
			k.face(Vector3(0.,.338,z+.006),X*(span*.44),Y*.023,ALLOY)
			# Flush handle beds and stacking lips on the lid. The clipboard
			# on the second box still has a flat mounting surface.
			k.face(Vector3(0.,h+.004,z-.191),X*.429,-Z*.123,DARK,F.RUBBER)
			k.box(Vector3(0.,h+.019,z-.19),Vector3(.339,.03,.036),ALLOY,F.INOX)
			for s in [-1.,1.]:
				k.box(Vector3(s*span*.327,h+.009,z-.236),Vector3(.065,.048,.343),DARK)
			k.layer=k.structure
			k.pop()
		k.pop()

func _inspection(w:float,d:float)->void:
	var wall:=k.swap("464b40","737665")
	var hue:=k.swap("8a4241","869789")
	for j in 4:
		k.push(Vector3.ZERO,PI*.5*j)
		var z:float=(d if j%2==0 else w)*.5
		var span:=w if j%2==0 else d
		# Recessed outer frame, storm cowl and shoulder below the glass.
		k.box(Vector3(0.,2.859,z-.033),Vector3(span-.195,.099,.101),DARK)
		k.box(Vector3(0.,1.24,z-.057),Vector3(span-.249,.066,.097),ALLOY)
		for side in [-1.,1.]:
			k.box(Vector3(side*(span*.5-.145),1.397,z-.091),Vector3(.145,2.571,.155),wall,F.ENAMEL)
			k.face(Vector3(side*(span*.5-.145),.458,z-.01),X*.117,Y*.345,LINEN,F.CAUTION)
		if j%2==1:
			k.box(Vector3(-.556,.47,z-.061),Vector3(.888,.294,.069),DARK)
			k.face(Vector3(-.556,.47,z-.021),X*.817,Y*.249,ALLOY,F.GRILLE)
			k.face(Vector3(.412,.821,z-.054),X*.913,Y*.36,wall)
		k.layer=k.fine
		for side in [-1.,1.]:
			# Partially lowered blinds. On the passage side a speaker grille
			# and a paper handover docket flank the sliding window.
			var x:float=side*span*.297
			for n in range(3 if side>0. else 5):
				k.face(Vector3(x,2.233-.062*n,z-.094),X*.663,Y*.044-Z*.026,"758b8d")
			k.face(Vector3(x,1.439,z-.083),X*.657,Y*.032,hue)
			k.face(Vector3(side*span*.418,1.784,z-.061),X*.013,Y*.988,ALLOY)
		k.face(Vector3(-.176,1.806,z-.093),X*.024,Y*1.1,ALLOY)
		k.box(Vector3(-.121,1.634,z-.055),Vector3(.037,.274,.067),DARK)
		k.box(Vector3(-.901,1.604,z-.081),Vector3(.236,.265,.062),DARK,F.ENAMEL)
		k.face(Vector3(-.901,1.604,z-.045),X*.182,Y*.186,ALLOY,F.GRILLE)
		if j==0 or j==2:
			k.face(Vector3(-.94,.82,z+.022),X*.136,Y*.019,LINEN,F.LIT)
			for n in 3:
				k.face(Vector3(-.983+.073*n,.758,z+.022),X*.049,Y*.026,hue)
		for n in 5:
			k.face(Vector3(-.094+.138*n,.456,z-.057),X*.061,Y*.138,wall,F.GRILLE)
		k.layer=k.structure
		k.pop()

func _brake(w:float,d:float)->void:
	var tint:=k.swap("944139","676954")
	var hue:=k.swap("f6b85b","91c9d4")
	var len:=w-1.21
	# Leave the anchor turns visible when fine steel windings are hidden.
	for j in [1,5,9,13,16]:
		var p:=Vector3((j-8.5)*len/18.,1.407,.0)
		k.tube(p-X*.028,p+X*.028,.798,"53616a",14,F.INOX,false)
	# A roller fairlead across the drum. Its cable clears the shaft and
	# terminates in a bolted clamp, wholly inside the winch footprint.
	for a in [0.,PI]:
		k.push(Vector3.ZERO,a)
		var z:=d*.396
		var p:=Vector3(0.,.871,z)
		k.tube(p-X*(len*.43),p+X*(len*.43),.081,ALLOY,10,F.INOX,false)
		for s in [-1.,1.]:
			var x:float=s*len*.419
			k.box(Vector3(x,.742,z),Vector3(.166,.418,.259),DARK,F.ENAMEL)
			k.face(Vector3(x,.875,z+.132),X*.098,Y*.074,GALV)
		k.box(Vector3(-.549,.735,z),Vector3(.194,.184,.211),tint,F.ENAMEL)
		k.layer=k.fine
		for s in [-1.,1.]:
			var x:float=s*(w*.5-.46)
			k.box(Vector3(x,.447,d*.425),Vector3(.657,.122,.183),DARK,F.ENAMEL)
			for n in range(3):
				k.face(Vector3(x-.196+n*.196,.446,d*.425+.094),X*.061,Y*.066,ALLOY)
		k.layer=k.structure
		k.pop()
	for s in [-1.,1.]:
		var x:float=(w*.5-.55)*s
		k.push(Vector3(x,1.407,0.),PI*.5*s)
		k.layer=k.fine
		for n in 12:
			var v:=X.rotated(Z,TAU*n/12.)
			var t:=v.rotated(Z,PI*.5)
			k.face(v*.893+Z*.101,v*.11,t*.107,hue if n%3==0 else DARK)
			k.face(v*.687+Z*.116,v*.246,t*.095,"45525a")
			k.face(v*.428+Z*.365,v*.073,t*.091,ALLOY,F.INOX)
			k.face(v*.255+Z*.446,v*.062,t*.054,DARK)
		k.ring(Z*.367,.446,.479,GALV,20,F.INOX)
		k.ring(Z*.467,.046,.121,DARK,12)
		k.pop()
	k.layer=k.structure
	var p:=Vector3(.724,.562,d*.411)
	k.box(p+Y*.278,Vector3(.499,.567,.471),DARK,F.ENAMEL,.046)
	k.face(p+Vector3(0.,.35,.24),X*.399,Y*.284,"40595c")
	k.text("PWR",p+Vector3(-.09,.406,.244),.072,LINEN,.136)
	k.face(p+Vector3(.098,.404,.245),X*.115,Y*.033,"8ad5bf",F.LIT)
	k.layer=k.fine
	k.tube(p+Vector3(-.107,.266,.24),p+Vector3(-.107,.266,.291),.051,"aa4727",8)
	k.box(p+Vector3(.106,.261,.252),Vector3(.058,.091,.032),OIL)
	for i in 2:
		var a:=p+Vector3(.214,.418-.116*i,.0)
		k.tube(a,a+Vector3(.338,.0,-.158),.027,OIL,7,F.RUBBER)
		k.tube(a+Vector3(.338,.0,-.158),a+Vector3(.374,.173,-.513),.027,OIL,7,F.RUBBER)

func _riser(w:float,d:float,h:float)->void:
	var patina:=k.swap("586368","829a9e")
	var hue:=k.swap("bba798","b6b5a4")
	for j in 4:
		var z:float=(d if j%2==0 else w)*.5
		k.push(Vector3.ZERO,j*PI*.5)
		for s in [-1.,1.]:
			# Each fluted pilaster carries a shelf under the cantilever.
			var x:float=.787*s
			k.box(Vector3(x,4.36,z-.074),Vector3(.112,7.972,.127),DARK,F.ENAMEL)
			k.face(Vector3(x,1.657,z-.006),X*.046,Y*1.957,ALLOY,F.INOX)
			k.face(Vector3(x,6.55,z-.006),X*.053,Y*3.69,patina,F.INOX)
		k.box(Vector3(0.,3.655,z-.066),Vector3(1.423,.97,.104),patina,F.ENAMEL)
		k.face(Vector3(0.,3.66,z-.008),X*1.273,Y*.681,DARK,F.GRILLE)
		k.face(Vector3(0.,1.203,z-.04),X*.931,Y*.019,hue)
		k.layer=k.fine
		for s in [-1.,1.]:
			var x:float=.632*s
			k.box(Vector3(x,1.704,z-.034),Vector3(.047,1.874,.039),ALLOY,F.INOX)
			for y in [.858,2.574,3.277,4.03]:
				k.face(Vector3(x,y,z-.008),X*.028,Y*.034,LINEN)
			k.beam(Vector3(.165*s,h-.519,z-.066),Vector3(.739*s,6.224,z-.066),.076,.081,ALLOY)
			k.face(Vector3(.543*s,.479,z+.008),X*.083,Y*.117,hue)
		k.box(Vector3(0.,2.591,z-.013),Vector3(1.217,.066,.088),DARK)
		k.box(Vector3(0.,.831,z-.027),Vector3(1.242,.093,.062),DARK,F.ENAMEL)
		k.face(Vector3(0.,5.174,z-.066),X*.381,Y*.636,patina,F.RIB)
		k.layer=k.structure
		k.pop()

func _foliage(w:float,d:float,id:int)->void:
	# Low seaside grass with a few broad leaves folded over the rim. Keep a
	# local seed so the second survey retains every tuft and the city skyline.
	var rng:=RandomNumberGenerator.new()
	rng.seed=193+id*743
	for a in [0.,PI]:
		k.push(Vector3.ZERO,a)
		var z:=d*.5
		k.box(Vector3(0.,.143,z-.037),Vector3(w-.104,.068,.055),DARK)
		k.face(Vector3(.0,.795,z-.021),X*(w-.218),Y*.027,ALLOY,F.INOX)
		k.layer=k.fine
		for s in [-1.,1.]:
			k.box(Vector3(s*(w*.5-.211),.511,z-.013),Vector3(.059,.594,.042),ALLOY,F.INOX)
		for i in int(w/.16)-3:
			var x:float=(i+.5)*.16-w*.5+.28
			k.face(Vector3(x,.581,z-.022),X*.031,Y*.331,"3b5053")
		k.pop()
		k.layer=k.structure
	var clusters:=int(w*6.1)
	for i in clusters:
		k.layer=k.structure if i%2==0 else k.fine
		var x:float=(i+.5)*((w-.23)/clusters)-w*.5+.115
		var lateral:=rng.randf_range(-d*.301,d*.301)
		var at:=Vector3(x,.939,lateral)
		var color:=Color("245355").lerp(Color("8a9c65"),rng.randf())
		for j in 7:
			var out:=X.rotated(Y,j*2.42+rng.randf_range(-.27,.27))
			var side:=out.rotated(Y,.5*PI)*rng.randf_range(.024,.059)
			var reach:=minf(rng.randf_range(.133,.348),minf(.5*w-absf(x),.5*d-absf(lateral)))
			var rise:=rng.randf_range(.117,.288)
			var crown:=at+Y*rise+out*reach*.514
			var tip:=at+Y*rise*rng.randf_range(.387,1.119)+out*reach
			var left:=crown-side-Y*.039
			var right:=crown+side-Y*.036
			var shade:=color.darkened(j*.049)
			k.tri(at,left,crown,shade,F.LEAF)
			k.tri(crown,left,tip,shade,F.LEAF)
			k.tri(at,crown,right,shade.lightened(.064),F.LEAF)
			k.tri(crown,tip,right,shade.lightened(.064),F.LEAF)
	# Low cover along the drip line prevents bare gaps between grass tufts.
	k.layer=k.fine
	for i in int(w*12.):
		var x:=rng.randf_range(-.439*w,.439*w)
		var z:float=(.317*d if i%2 else -.317*d)+rng.randf_range(-.04,.04)
		var root:=Vector3(x,.949,z)
		var lean:=X.rotated(Y,rng.randf()*TAU)
		var hue:=Color("3f715c").lerp(Color("607453"),rng.randf())
		for j in 3:
			var axis:=lean.rotated(Y,2.093*j)
			var side:=axis.rotated(Y,PI*.5)*.063
			var mid:=root+axis*.094+Y*.122
			var tip:=root+axis*.159+Y*rng.randf_range(.058,.179)
			k.tri(root,mid-side,tip,hue,F.LEAF)
			k.tri(root,tip,mid+side,hue.lightened(.087),F.LEAF)
