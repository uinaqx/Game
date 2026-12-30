## Cross-shoulder bracing, including steep elevation. The weapon and
## corresponding trace must keep the same offset through a side change.
extends SceneTree
const Actor=preload("res://cast/operator.gd")
const Sight=preload("res://cast/op_sight.gd")
const Sim=preload("res://combat/engagement.gd")
const Survey=preload("res://world/layout.gd")
var rig:=Actor.new()
var n:=0
var fails:=0
var peak:=Vector3.ZERO
var bad:Dictionary={}
var stream:=[]

func check(v:bool,why:String)->void:
	n+=1
	if not v:
		fails+=1
		if fails<8:printerr("FAIL ",why)

func sample(gun:String,m:float,elevation:float)->void:
	rig._m.mount=m
	var support:=Vector3(.0,.017,-.245) if gun=="rifle" else Vector3(-.019,-.017,-.027)
	for t in [.0,.156,.63,.8,1.]:
		rig.pose("shoot",t,1.,elevation)
		var actual:Vector3=rig.bones.weapon*support
		var error:=actual.distance_to(rig.point("hand_l"))
		if error>peak.x:
			peak.x=error
			bad.hand=[gun,m,elevation,t]
		if t>0. and t<1.:continue
		var gap:=rig.point("muzzle").distance_to(Sight.muzzle(gun,elevation,m))
		if gap>peak.y:
			peak.y=gap
			bad.bore=[gun,m,elevation,t]
		var eye:Vector3=rig.bones.weapon.affine_inverse()*(rig.bones.head*Vector3(.068*m,.105,-.1505))
		var height:=.149 if gun=="rifle" else .089
		var delta:=Vector2(eye.x,eye.y-height).length()
		if delta>peak.z:
			peak.z=delta
			bad.eye=[gun,m,elevation,t]
		check(eye.z>.126,"eye behind lens")
		check((-rig.bones.weapon.basis.z).distance_to(Vector3.FORWARD.rotated(Vector3.RIGHT,elevation))<.0001,"barrel pitch")

func _initialize()->void:run.call_deferred()
func run()->void:
	root.add_child(rig)
	rig.setup("hero",2)
	for gun in ["rifle","pistol"]:
		rig.weapon(gun)
		for k in 11:
			var m:float=k*.2-1.
			for j in 27:sample(gun,m,j*.1-1.3)
		print(gun," errors (support, barrel, eye) ",peak," ",bad)
		check(peak.x<.001 and peak.y<.0002 and peak.z<.0002,"grips")
		peak=Vector3.ZERO;bad.clear()
	# Paired camera images may see past this same corner. The barrel is
	# free only on the left, regardless of which enemy has been selected.
	var map:=Survey.map(6)
	map.blocks=[{"rect":Rect2(.022,-.88,.76,.34),"h":2.1,"type":"panel"}]
	var s:=Sim.new()
	s.setup(6,1,{},map,25)
	s.player.pos=Vector3.ZERO
	for m in [1.,-1.]:
		s.player.mount=m
		var eye:=Vector3(-.86,1.83,.71)
		s.set_aim_ray(eye,eye.direction_to(Vector3(-.15,1.2,-8.)))
		s._sights()
		check(s.aim_blocked==(m>0.),"muzzle clearance on side "+str(m))
	rig.free()
	print("Mount ",n," checks ",fails," failures")
	quit(int(fails>0))
