## Run from game with godot --headless --script ../tests/hall_check.gd.
## The free-volume survey tests the building. This test checks the visible
## cover against that survey, and the two views of the warehouse clue.
extends SceneTree

const Plan=preload("res://world/layout.gd")
const Kit=preload("res://world/fabric.gd")
const Fixtures=preload("res://world/fixtures.gd")
const Hall=preload("res://world/hall.gd")
const F=Kit.Finish
var count:=0
var issues:=0
var reference:=PackedVector3Array()

func _check(test:bool,label:String)->void:
	count+=1
	if not test:
		issues+=1
		if issues<=16:printerr("FAIL ",label)

func _initialize()->void:
	for tier in [0,2]:
		for index in [1,7,3,9,5,11]:
			var plan:=Plan.map(index)
			var k:=Kit.new()
			k.configure(index,tier)
			Fixtures.new().build(k,plan)
			# The shared fixtures build only standard props. The site's own
			# machinery is checked below on the assembled geometry.
			var subset:Dictionary=plan.duplicate()
			subset.blocks=plan.blocks.filter(func(b):return b.type in Fixtures.TYPES)
			_cover(k,subset,index)
			if plan.deck==1:_echo(k)
			if index==5:_handover(k)
			var built=preload("res://world/location.gd").survey(index).kit
			_custom(built,plan,index)
			if index>=6:continue
			var hall:=Kit.new()
			hall.configure(index,tier)
			Hall.new().build(hall,plan)
			_check(hall.frame.is_equal_approx(Transform3D.IDENTITY) and hall.layer==hall.structure,"unbalanced building frame")
			if plan.deck==3:_rotors(hall)
	print("Interior survey ",count," checks, ",issues," issues.")
	quit(int(issues!=0))

func _cover(k:Kit,plan:Dictionary,index:int)->void:
	var nodes:=[k.structure,k.background]
	if k.tier>0:nodes.append(k.fine)
	var coverage:Array[AABB]=[]
	var boxes:Array[Rect2]=[]
	var grounded:={}

	for b in plan.blocks:
		# Include the sheet-metal lips and the logbook clip.
		boxes.append(b.rect.grow(.077))
		coverage.append(AABB())
	var escaped:=0
	var example:=Vector3.ZERO
	for batch in nodes:
		for pt:Vector3 in batch.points:
			var xz:=Vector2(pt.x,pt.z)
			if pt.y<=.016:
				# Painted brackets sit outside the surveyed rectangle.
				for i in boxes.size():
					if plan.blocks[i].rect.has_point(xz):grounded[i]=true
				continue
			var found:=false
			for i in boxes.size():
				if not boxes[i].has_point(xz):continue
				if not coverage[i].has_surface():coverage[i]=AABB(pt,Vector3.ONE*.0001)
				coverage[i]=coverage[i].expand(pt)
				found=true
				break
			if not found:
				escaped+=1
				example=pt
	_check(escaped==0,"extra cover outside plan %d at %s"%[index,example])
	for i in coverage.size():
		var size:=coverage[i].size
		var row:Dictionary=plan.blocks[i]
		var label:="%d, %s #%d, tier %d"%[index,row.type,i,k.tier]
		_check(grounded.has(i),"floating cover "+label)
		_check(size.x>=row.rect.size.x-.105 and size.z>=row.rect.size.y-.105,"missing cover width "+label)
		_check(coverage[i].end.y>=row.h-.071,"missing cover height "+label)
		# A few small items sit on the consoles. The tallest is the flask.
		var allowance:=.204 if row.type=="console" else .084
		_check(coverage[i].end.y<=row.h+allowance,"above cover "+label)

func _custom(kit:Kit,plan:Dictionary,index:int)->void:
	for b in plan.blocks:
		if b.type in Fixtures.TYPES:continue
		var r:Rect2=b.rect
		var envelope:=r.grow(.11)
		var box:=AABB()
		var contact:=false
		var found:=0
		for bin in [kit.structure,kit.background]:
			for p in bin.points:
				if p.y<-.12 or p.y>b.h+.23 or not envelope.has_point(Vector2(p.x,p.z)):continue
				if found==0:box=AABB(p,Vector3.ZERO)
				box=box.expand(p)
				if p.y<.23:contact=true
				found+=1
		var key:="%s %s %s"%[index,b.type,r.get_center()]
		_check(contact and found>=12,"absent or ungrounded custom "+key)
		_check(box.size.x>=r.size.x-.29 and box.size.z>=r.size.y-.29 and box.end.y>b.h-.36,
				"custom shape missing "+key+" "+str(box))

func _label(k:Kit,word:String,point:Vector3)->bool:
	var region:Rect2=Kit.Marks.REGIONS[word]
	for i in range(0,k.marks.points.size(),4):
		var center:=(k.marks.points[i]+k.marks.points[i+2])*.5
		if point.distance_to(center)>.018:continue
		var uv:=(k.marks.uv[i]+k.marks.uv[i+2])*1024.
		if uv.distance_to(region.get_center())<.01:return true
	return false

func _echo(k:Kit)->void:
	# Repainting the cabinet may change the wording. Inspect the actual
	# vertices at the yellow band, whose shape has to survive the match cut.
	var scratch:=PackedVector3Array()
	var band:=AABB(Vector3(4.81,1.164,-5.821),Vector3(.98,.553,.392))
	for i in k.structure.points.size():
		var p:=k.structure.points[i]
		if band.has_point(p) and roundi(k.structure.colors[i].a*255.)==F.RUBBER:scratch.append(p)
	_check(scratch.size()>20,"missing scrape")
	if reference.is_empty():reference=scratch
	else:_check(scratch==reference,"scrape changed between passes")
	_check(_label(k,"07",Vector3(6.97,2.34,-5.379)),"vent number")
	_check(_label(k,k.swap("风阀","样本冷藏"),Vector3(6.95,1.722,-5.379)),"vent lettering")
	_check(k.lamps.any(func(lamp):return lamp[0].distance_to(Vector3(5.23,3.151,-5.652))<.03 and lamp[2]>.8),"vent light")

func _handover(k:Kit)->void:
	var cup_center:=Vector3(-5.102,1.21,.0531)
	var rim:=0
	var nodes:=[k.structure,k.background]
	if k.tier>0:nodes.append(k.fine)
	for node in nodes:
		for p in node.points:
			if p.distance_to(cup_center)<.079:rim+=1
	_check(rim>8,"missing enamel cup next to the logbook")

func _rotors(k:Kit)->void:
	var hubs:={}
	for batch in [k.structure,k.background]:
		for i in batch.points.size():
			if roundi(batch.colors[i].a*255.)!=F.SPIN or batch.points[i].z>=-26.:continue
			hubs[Vector2i((batch.uv[i]*100.).round())]=true
	_check(hubs.size()==3 and hubs.has(Vector2i(0,892)),"three intake fans above the pressure doors")
