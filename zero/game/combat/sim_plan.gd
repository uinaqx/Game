## The first and second visits now have separate routes. The garrison
## uses different firing lanes and has time to prepare its response.
extends RefCounted

# archetype: [display name, rig, primary, health, frontal plate, walking speed]
const PROFILES:={
	"blade":["巡防员","guard","knife",91.,0.,3.9],
	"sentry":["警卫","guard","rifle",94.,0.,3.35],
	"smg":["冲锋枪手","guard","smg",86.,0.,4.12],
	"shotgun":["霰弹兵","guard","shotgun",104.,0.,3.62],
	"marksman":["狙击手","guard","rifle",83.,0.,3.53],
	"gunner":["机枪手","guard","rifle",111.,0.,3.08],
	"grenadier":["投弹兵","guard","rifle",94.,0.,3.35],
	"shield":["重装警卫","heavy","pistol",153.,90.,3.36],
	"chief":["护卫长","chief","pistol",595.,102.,4.56],
	"warden":["重甲卫士","heavy","rifle",685.,134.,3.65],
	"anchor":["内卫队长","heavy","rifle",375.,102.,3.825],
}

# Guards on patrol at contact. Additional defenders are dispatched
# independently from physical access doors with a bounded local headcount.
const PATROL:=[
	["sentry:0","blade:1"],["blade:0","sentry:3","gunner:4"],
	["blade:0","sentry:1","gunner:9"],["sentry:0","marksman:6","gunner:3"],
	["blade:0","shield:3","gunner:4"],["sentry:1","gunner:8","shield:4"],
	["sentry:0","blade:1","sentry:4"],["blade:0","sentry:3","shield:4"],
	["shield:0","sentry:2","marksman:6"],["sentry:1","marksman:5","shield:4"],
	["sentry:0","blade:2","shield:3"],["blade:0","sentry:3","marksman:4"]
]
const BACKUP:=[
	"blade grenadier","grenadier smg marksman blade","shield grenadier shotgun marksman",
	"shield grenadier blade marksman smg","marksman grenadier smg shield blade",
	"grenadier marksman chief","blade grenadier marksman gunner shield",
	"marksman marksman grenadier gunner shield shotgun sentry","marksman gunner blade shield grenadier sentry sentry",
	"blade grenadier marksman shield shotgun blade gunner shield","marksman gunner sentry grenadier shield blade warden",
	"marksman grenadier blade gunner blade anchor sentry shield shotgun"
]
# The inner patrol stays on its authored quiet route. Once the radio calls
# the reserve, a rifleman from these floors takes the upper maintenance walk.
const PERCHES:={
	7:Vector3(5.97,7.917,-11.90),
	8:Vector3(-13.05,5.231,-17.0),
	10:Vector3(5.44,5.628,-28.12),
	11:Vector3(12.75,5.156,-11.92)
}

# These are suspended solids, never extra ground footprints. Firing up,
# firing down, and the camera ray all see the same lip and service ducts.
static func _girder(space,center:Vector3,size:Vector3)->void:
	space._add_box("steel",center-size*.5,size)

static func upper_walk(space,index:int)->void:
	match index:
		7:
			# East service bridge and the high elbow over the vent bank.
			_girder(space,Vector3(6.441,7.825,-12.219),Vector3(8.252,.184,1.522))
			_girder(space,Vector3(6.441,7.825,-11.476),Vector3(8.252,.514,.145))
			_girder(space,Vector3(6.036,5.199,-7.108),Vector3(2.318,2.71,1.718))
			_girder(space,Vector3(6.036,6.865,-7.108),Vector3(2.459,.846,1.856))
			_girder(space,Vector3(8.746,6.927,-7.108),Vector3(5.536,.793,1.756))
		10:
			# The ring hall's lower gallery projects ahead of the soffit.
			_girder(space,Vector3(.0,5.462,-28.3775),Vector3(21.764,.332,1.577))
			_girder(space,Vector3(.0,5.624,-27.564),Vector3(21.764,.419,.127))
			_girder(space,Vector3(.0,5.635,-35.808),Vector3(26.12,.455,12.98))
			_girder(space,Vector3(.0,9.362,-29.634),Vector3(25.84,7.572,.07))
		8,11:
			var at:Vector3=PERCHES[index]
			var edge:=Vector3.LEFT*signf(at.x)
			_girder(space,at-edge*.213-Vector3.UP*.089,Vector3(1.446,.177,2.384))
			_girder(space,at+edge*.443-Vector3.UP*.195,Vector3(.128,.278,2.421))

static func entrances(layout:Dictionary)->Array[Vector3]:
	var width:float=layout.bounds.end.x-.491
	var out:Array[Vector3]=[]
	if layout.has("ports"):
		for i in 4:out.append(Vector3(width*(-1. if i%2==0 else 1.),.0,layout.ports[i]))
		return out
	# Search the outer strips along the walls for a clear two-metre run-in.
	for side in [-1.,1.]:
		for z in ([-14.,-41.] if layout.get("stealth",false) else [-7.5,-20.5]):
			var start:=Vector3(width*side,0.,z)
			for adjust in [.0,-1.,1.,-2.,2.,-3.,3.,-4.,4.,-5.,5.,-6.,6.]:
				var exit_z:float=z+adjust
				if exit_z<layout.bounds.position.y+2.15 or exit_z> -2.:continue
				var free:=true
				for b in layout.blocks:
					if b.rect.grow(.94).intersects(Rect2(minf((width-2.26)*side,width*side),exit_z-.32,2.26,.64)):
						free=false;break
				if free:
					start.z=exit_z;break
			out.append(start)
	return [out[0],out[2],out[1],out[3]]

static func inward(i:int)->Vector3:
	return Vector3.RIGHT if i%2==0 else Vector3.LEFT

# Set the tripod beyond the doorway return where the bay is deep enough.
# Keep 1.5 m in front of the operator for the carriage and the barrel.
static func station_depth(space,p:Vector3,port:int)->float:
	var limit:Vector3=space.first_hit(p,p+inward(port)*5.,true)
	var gap:=clampf(p.distance_to(limit)-1.5,1.92,3.5)
	var post:=p+inward(port)*gap
	# A narrow cross aisle between two tall stacks is a blind spot.
	# Keep the operator beside the outer through-lane in those bays.
	var probe:=Vector3.BACK*5.
	if not space.can_shoot(post,post+probe) and not space.can_shoot(post,post-probe):
		return 1.92
	return gap

# Close counters, wide attacks and sidearms belong to different phases of
# the encounter. Re-evaluate at the current distance before reserving a tell.
static func style(f:Dictionary,d:float)->String:
	var wide:bool=f.slam_cd<=0. and f.last_action!="slam"
	match f.kind:
		"blade":
			if d>3.25 and f.attacks%3==2:return "charge"
			return "slash"
		"shield":
			if d<2.58:return "slam" if wide and f.armor>0. else "slash"
			if f.armor<=0. and d<3.9:return "slash"
			return "shot" if f.last_action=="charge" or f.armor<=0. else "charge"
		"chief":
			if f.aggressive:
				if d>3.1 and f.last_action!="charge":return "charge"
				if d<2.64 and wide and f.last_action=="slash":return "slam"
				return "slash"
			if d<2.55:return "slash"
			return "charge" if f.attacks%3==2 else "shot"
		"grenadier":
			if d>=4.4 and d<=16.5 and f.get("ordnance_cd",0.)<=0.:return "grenade"
		"warden":
			if d<2.74:return "slam" if wide else "slash"
			if d>=4.65 and f.get("ordnance_cd",0.)<=0.:
				if d<=16.5 and (d<6. or f.get("last_salvo","")=="rocket"):return "grenade"
				return "rocket"
			if d<10. and f.last_action not in ["charge","rocket","grenade"]:return "charge"
			return "shot"
		"anchor":
			if d<2.68:return "slam" if wide and f.last_action=="slash" else "slash"
			if d<8.7 and f.last_action=="shot":return "charge"
	return "shot"
