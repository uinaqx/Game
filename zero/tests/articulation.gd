## Validate the sampled shader inputs, including a hard skip, switching
## speakers in a single shot and re-entering a set with another costume.
extends SceneTree
var g
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,key:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<40:printerr("FAIL ",key)

# Collision volumes stop at walkable geometry. Test the actual rendered
# meshes too, especially the canopy above the guard on tall displays.
func _set_visibility(f)->void:
	var id:String=f.shot.id
	if not id in ["holdfire","splinter","corner_a","corner_b","wire","call"]:return
	var field=f.stage
	var shell:Array[TriangleMesh]=[]
	for key in [&"Shell",&"Detail"]:
		if field.geography.meshes.has(key):
			shell.append(field.geography.meshes[key].generate_triangle_mesh())
	check(not shell.is_empty(),id+" has set")
	var old:=root.size
	for size in [Vector2i(310,1000),Vector2i(390,844),Vector2i(540,960),Vector2i(675,1000),Vector2i(1280,720)]:
		root.size=size
		var at:float={"holdfire":2.062,"splinter":.352,"wire":3.892}.get(id,f.length*.618)
		f.sample(at,false)
		var sight:Array[Vector3]=[]
		match id:
			"holdfire":sight.assign([field._hero.point("eyes"),field._other.point("eyes"),field._spall.global_position])
			"splinter":sight.append(field._hero.point("hand_l"))
			"wire":sight.append(field._receiver.global_position)
			"corner_a","corner_b":sight.append(Vector3(5.31,1.443,-5.208))
			"call":sight.append(field._hero.point("eyes"))
		for mark in sight:
			var eye:Vector3=g.cam.global_position
			for mesh in shell:
				var hit:=mesh.intersect_segment(eye,mark)
				check(hit.is_empty() or hit.position.distance_to(mark)<.119,id+" clear clue "+str(size))
	root.size=old
	f.sample(.0,false)

func run()->void:
	g=load("res://main.tscn").instantiate()
	g.capture=true
	g.shelf.testing=true
	root.add_child(g)
	g.set_process(false)
	var f=g.film
	var present:=0
	var voiced:=0
	var no_dub:bool=g.sound.takes.is_empty()
	g.sound.unlock()
	var mouth:=0
	var lip:=0
	for cut in g.cuts:
		if cut.kind!="shot":continue
		f.begin(cut)
		_set_visibility(f)
		for actor in f._speakers.values():check(actor.articulation==Vector3.ZERO,cut.id+" reset")
		for i in f.marks.size():
			var l:Dictionary=cut.lines[i]
			var limits:Vector2=f.marks[i]
			check(limits.y>limits.x and limits.y<=f.length+.0002,l.uid+" within shot")
			if i>0:check(limits.x>=f.marks[i-1].y-.0002,l.uid+" sequential subtitles")
			f.sample(limits.x+.1,true)
			check(f.line.get("uid","")==l.uid,l.uid+" subtitle present")
			if no_dub:
				check(not f.spoken and not f.recorded(l) and g.sound.reading=="",l.uid+" no speech")
				var at:float=f.elapsed
				f.again()
				check(f.elapsed==at,l.uid+" no replay of absent voice")
			if l.get("hold",false):
				check(l.uid=="silence" and l.text=="……" and not f.recorded(l),"unvoiced reaction")
				for ratio in [.01,.5,.99]:
					f.sample(lerpf(limits.x,limits.y,ratio),false)
					check(not f.spoken and f._speakers.he.articulation==Vector3.ZERO,"still lips during silence")
				continue
			# Protect two-line readability on a phone, including in large type.
			for width_px in [Vector2(536.,29.),Vector2(536.,25.),Vector2(872.,26.),Vector2(922.,23.)]:
				var parts:PackedStringArray=g.hud._caption_layout(l.text,width_px.x,int(width_px.y))
				check(parts.size() in [1,2] and "".join(parts).replace(" ","")==l.text.replace(" ",""),l.uid+" no subtitle loss")
				for part in parts:
					check(not part.is_empty() and g.hud.measure(part,int(width_px.y))<width_px.x+width_px.y*1.1,l.uid+" full width")
					check((part==parts[0] or not part.left(1) in "”’）》】」)，、；：。？！…—") and not part.right(1) in "“‘（「《【(",l.uid+" safe punctuation")
			var on_set:bool=l.channel=="" and l.role!="gate"
			if not on_set:
				f.sample(limits.x+.1,false)
				check(f._last_face==null,l.uid+" off screen")
				continue
			present+=1
			if g.sound.takes.has(l.uid):voiced+=1
			var body=f._speakers.get(l.role)
			if not is_instance_valid(body):
				check(false,l.uid+" speaker "+l.role+" "+str(f._speakers.keys()))
				continue
			var amp:=.0
			var jaw:=.0
			var times:=maxi(12,roundi((limits.y-limits.x)*13.))
			for j in times:
				var point:=lerpf(limits.x,limits.y,(j+.37)/times)
				f.sample(point,false)
				var v:Vector3=body.articulation
				var x:float=body._features.y
				check(v.is_finite() and v.abs().length_squared()<=3.01 and x>=0. and x<=1.,l.uid+" shape")
				check(f._last_face==body,l.uid+" selected speaker")
				amp=maxf(amp,v.length())
				jaw=maxf(jaw,x)
			var stamp:=lerpf(limits.x,limits.y,.367)
			f.sample(stamp,false)
			var at_rest:Vector3=body.articulation
			f.sample(limits.y-.002,false)
			check(body.articulation.length()<=.025,l.uid+" lips close on hold")
			f.sample(stamp,false)
			check(body.articulation.is_equal_approx(at_rest),l.uid+" repeatable seek")
			for other in f._speakers.values():
				if other!=body:check(other.articulation==Vector3.ZERO,l.uid+" listener")
			if amp>.04:lip+=1
			else:check(false,l.uid+" phonemes")
			if jaw>.01:mouth+=1
			else:print("No jaw ",l.uid," ",body.name)
	f.purge()
	check(f._last_face==null and f._speakers.is_empty(),"purge")
	check(present==73 and lip==present and mouth==present,"on-screen casts")
	if no_dub:check(not f._lip_loaded and f._lip_sheet.is_empty() and voiced==0,"no archived performance loaded")
	else:check(f._lip_sheet.size()==voiced,"manual dub tracks")
	print("Dialogue ",present," voiced ",voiced," lip ",lip," jaw ",mouth," checks ",checks," failures ",failures)
	g.free()
	quit(int(failures>0))
