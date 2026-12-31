## Fenders at the actual perimeter. The surveyed rear shutters of the street
## stand much farther back than those of the bunker. Keep the camera below
## the lintels, with the player's radius measured from the inboard face.
extends RefCounted
const Kit=preload("res://world/fabric.gd")
const Plan=preload("res://combat/sim_plan.gd")
const F=Kit.Finish
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FENDER_Z:=[16.3,15.68,16.14,16.,15.9,16.,9.31,9.34,9.12,9.06,8.94,9.21]
# The collision planes of the rigid rear walls remain behind their
# fenders. The harbour has an open centre span instead of a solid wall.
const SECTOR_WALL_Z:=[9.661,9.64,9.97,9.58,9.303,9.606]
const WIDTH:=.29
const HEIGHT:=.443
const ACCENTS:=["c59f61","ccb880","d9a86f","ca9053","a6afba","adc1a6",
	"aab79b","b6cfd4","c57d54","aeab79","c3bba3","bf7069"]

static func survey(layout:Dictionary)->Array[AABB]:
	var r:Rect2=layout.bounds
	var stops:Array[AABB]=[]
	if layout.get("arrival",-1)>=0:
		var gap:=1.35 if layout.arrival in [0,2,4,6,8,10] else 1.84
		for edge:float in [r.position.x-WIDTH,gap]:
			stops.append(AABB(Vector3(edge,0.,r.end.y),Vector3(r.end.x+WIDTH-gap,HEIGHT,WIDTH)))
	else:stops.append(AABB(Vector3(r.position.x-WIDTH,0.,r.end.y),Vector3(r.size.x+2.*WIDTH,HEIGHT,WIDTH)))
	# Main exit and side shutters need the full travel of their moving leaves.
	var gate:float=layout.get("gate_x",.0)
	var left:=r.position.x-WIDTH
	var right:=r.end.x+WIDTH
	for section:Vector2 in [Vector2(left,gate-2.145),Vector2(gate+2.145,right)]:
		stops.append(AABB(Vector3(section.x,.0,r.position.y-WIDTH),Vector3(section.y-section.x,HEIGHT,WIDTH)))
	var ports:=Plan.entrances(layout)
	for side:float in [-1.,1.]:
		var x:=left if side<.0 else r.end.x
		var breaks:=[r.position.y,r.end.y]
		for p in ports:
			if p.x*side>.0:breaks.append_array([p.z-1.27,p.z+1.27])
		for cut:Rect2 in layout.get("holes",[]):
			if cut.position.x<x+WIDTH and cut.end.x>x:
				breaks.append_array([cut.position.y,cut.end.y])
		breaks.sort()
		for j in range(0,breaks.size(),2):
			var length:float=breaks[j+1]-breaks[j]
			if length>.01:stops.append(AABB(Vector3(x,.0,breaks[j]),Vector3(WIDTH,HEIGHT,length)))
	return stops

static func build(k:Kit,layout:Dictionary)->void:
	var tint:String=ACCENTS[layout.deck+(6 if layout.second else 0)]
	if layout.get("stealth",false):
		# The wet slab stops at Z=10. Keep the shutter and both pallets
		# seated on steel behind the last bumper, all the way to the wall.
		k.layer=k.background
		k.box(Vector3(0.,-.128,10.97),Vector3(32.,.256,1.94),"474c48",F.GRILLE)
	for box:AABB in layout.fenders:
		var side:=is_equal_approx(box.size.x,WIDTH)
		var center:=box.get_center()
		var yaw:float=-signf(center.x)*PI*.5 if side else (PI if center.z>0. else .0)
		var length:=box.size.z if side else box.size.x
		var h:=box.size.y
		k.push(center,yaw)
		# Cast curb with a continuous rubber cap. Keep the hard silhouette
		# even on battery. The base is bedded flush against the slab.
		k.layer=k.background
		k.box(Vector3.ZERO,Vector3(length,h,WIDTH),"525754" if layout.second else "585852",F.CAST)
		k.face(Y*.121+Z*.15,X*length,Y*.083,tint,F.ENAMEL)
		k.layer=k.fine
		k.face(Y*.224,X*length,-Z*.205,"2d302e",F.RUBBER)
		k.face(Y*.163+Z*.152,X*length,Y*.012,"b7b8ac",F.INOX)
		var count:=maxi(1,roundi(length/2.96))
		var pitch:=length/count
		for j in count:
			var x:float=(j+.5)*pitch-length*.5
			k.face(Vector3(x,-.011,.151),X*(pitch-.058),Y*.131,"343935",F.RUBBER)
			k.face(Vector3(x,.226,.0),X*.131,-Z*.23,"898980",F.INOX)
			if pitch>1.:
				k.face(Vector3(x,.12,.154),X*.325,Y*.095,tint,F.CAUTION)
		k.pop()
	k.layer=k.structure
