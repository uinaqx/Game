## Walk and shoot with the real camera on all shared arrivals. Optional
## output directory for small stills at each end of every physical seam.
extends SceneTree
const Keys=preload("campaign_keys.gd")
const S=preload("res://story/storage.gd")
const DT:=1./30.
var g
var keys:Keys
var failed:=0
var checks:=0
var out:=""
var step:=-1
func _initialize():run.call_deferred()

func verify(ok:bool,desc:String)->void:
	checks+=1
	if ok:return
	if failed<16:push_error(str(step)+" "+desc)
	failed+=1

func photo(label:String)->void:
	if out=="":return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"/%02d_%s.jpg"%[step,label],.953)

# Entry meshes remain present after crossing. Check the whole combat
# rectangle, not just the first few metres where the checkpoint changes.
func check_backdrop(stage,path)->void:
	var area:Rect2=stage.data.bounds
	var attrs:Array=path.shell.mesh.surface_get_arrays(0)
	var indices:PackedInt32Array=attrs[Mesh.ARRAY_INDEX]
	var points:PackedVector3Array=attrs[Mesh.ARRAY_VERTEX]
	var world:Transform3D=stage.global_transform.affine_inverse()*path.shell.global_transform
	# Door casing, jambs and bridge rails can straddle the sill itself.
	var boundary:=area.end.y-(.5 if path.open_end() else .9)
	var intrusions:=0
	for i in range(0,indices.size(),3):
		var p:Vector3=world*points[indices[i]]
		var q:Vector3=world*points[indices[i+1]]
		var r:Vector3=world*points[indices[i+2]]
		var lo:=p.min(q).min(r)
		var hi:=p.max(q).max(r)
		if hi.y<.16 or lo.y>3. or lo.z>=boundary or hi.z<=area.position.y:continue
		if hi.x<=area.position.x or lo.x>=area.end.x:continue
		intrusions+=1
	verify(intrusions==0,"entry triangles inside combat floor: "+str(intrusions))
	if step!=3:return
	# The fire escape used to draw a false horizon across the car
	# and both exterior aisles. Probe its own BVH, including the exit
	# direction and the corridor beyond the normal approach trace range.
	for x:float in [-10.,.0,5.4,9.4,16.]:
		for h:float in [.55,1.54,2.24]:
			var a:=Vector3(x,h,-33.)
			var b:=Vector3(x,h,-77.)
			verify(path.arms.route.cast(a,b).zone=="miss" and path.arms.route.cast(b,a).zone=="miss","freight sightline "+str(a))

func attempt(id:String)->void:
	g.menu()
	g.run=S.start(854)
	g.run.armed=true
	g.run.choice=1
	g.run.weapon="rifle"
	g._transition(g.lookup[id])
	var stage=g.fight
	var sim=stage.sim
	var path=stage.approach_deck
	check_backdrop(stage,path)
	var head=stage.actors[0]
	var entry:Vector3=sim.player.pos
	var enemies:Array[Object]=[]
	for f in sim.foes:enemies.append(stage.actors[f.uid])
	verify(not enemies.is_empty() and enemies.all(func(actor):return actor.is_visible_in_tree()),"live defenders from first frame")
	verify(path.shared and path.link==step and not path.actor and not path.arms.effect,"one actor and one FX rig")
	verify(g.run.link==step and g.shelf.good(g.shelf.slot),"clean arrival checkpoint")
	verify(path==sim.space.approach and g._service_path()==null,"one stage, no distant switch")
	var aisle:=Vector3(.0,1.42,path.threshold_z)
	var near:=aisle+Vector3.BACK*2.65
	var far:=aisle+Vector3.FORWARD*1.41
	if not path.open_end():
		verify(sim.space.cast(near,far).zone!="miss","closed door stops bullets")
		verify(not sim.space.can_shoot(near-Vector3.UP*1.37,far-Vector3.UP*1.37),"no AI shooting through closed doors")
	if step==2:
		for i in 165:g.advance(DT)
		verify(stage.people.chief.is_finite() and stage.people._clock==.0 and not g._chief_seen,"target waits for entry")
	if step==3:
		var ally_pos:Vector3=sim.ally.pos
		for i in 65:g.advance(DT)
		verify(ally_pos.is_equal_approx(sim.ally.pos) and sim.kills==0,"partner waits at the stairs")
	var eye:Vector3=g.cam.global_position
	var peak:=.0
	var crossed_at:=-1
	var seen:=false
	var photos:={}
	print("walk ",id," ",entry," rear=",path.threshold_z," enemies=",enemies.size()," camera=",eye)
	for i in 430:
		keys.joined_deck()
		if g.mode=="comic_read":
			verify(step==3 and not seen and g.pages20.source=="roofs","once on stairs")
			seen=true
			keys.tap(KEY_RIGHT)
			keys.tap(KEY_RIGHT)
			keys.steer(Vector2.UP)
		if g.mode!="fight":break
		var y:float=sim.player.pos.y
		var before:Vector3=sim.player.pos
		g.advance(DT)
		var here:Vector3=sim.player.pos
		if g.cam.global_position.distance_to(eye)>.66:print("camera step ",i," ",eye," -> ",g.cam.global_position," feet ",here)
		peak=maxf(peak,g.cam.global_position.distance_to(eye))
		eye=g.cam.global_position
		verify(g.cam.global_transform.is_finite(),"finite camera")
		verify(stage==g.fight and sim==g.fight.sim and stage.actors[0]==head and not g.transfer.active,"uninterrupted")
		verify(absf(here.y-y)<.34 and here.distance_to(before)<.61,"feet stay on surface")
		if g.mode!="fight":continue
		var progress:float=path.progress()
		for k in [0,23,50,75,94,100]:
			if progress*100.+.01>=k and not photos.has(k):
				photos[k]=true
				await photo("A%03d"%k)
		if path.crossed:
			if crossed_at<0:crossed_at=i
			if here.z<path.threshold_z-3.01:break
	verify(crossed_at>=0 and g.mode=="fight" and g.run.link<0,"walkable threshold")
	verify(seen==(step==3),"mid-flight comic")
	verify(g.shelf.good(g.shelf.slot) and g.shelf.slot.link<0,"clean floor checkpoint")
	print("entered ",id," frame=",crossed_at," at=",sim.player.pos," peakΔ=",snappedf(peak,.001))
	if crossed_at<0:return
	verify(sim.space.cast(near,far).zone=="miss","open aperture from approach")
	verify(sim.space.cast(far,near).zone=="miss","open aperture facing back")
	keys.steer(Vector2.ZERO,false)
	verify(peak<.66,"continuous boom across boundary")
	if step==2:
		for i in 33:g.advance(DT)
		verify(stage.people._clock>.85 and stage.people.chief.is_finite(),"target starts after crossing")
	await photo("B")
	for f in sim.foes:
		verify(f.uid>enemies.size() or stage.actors[f.uid]==enemies[f.uid-1],"no enemy was replaced")
	for i in 120:
		keys.steer(Vector2.DOWN)
		g.advance(DT)
		if sim.player.pos.z>=path.threshold_z+2.24:break
		if sim.lost:break
	keys.steer(Vector2.ZERO,false)
	verify(sim.player.pos.z>path.threshold_z+.77,"walk back onto visible bridge "+str(sim.player.pos))
	verify(g.mode=="fight" and not g.transfer.active and g.run.link==-1 and g.fight==stage,"backtrack does not reset")
	await photo("C")
	var ammo:int=sim.player.ammo
	keys.key(KEY_J,true)
	for i in 9:g.advance(DT)
	keys.key(KEY_J,false)
	verify(sim.stats.shot>0 and sim.player.ammo<ammo and g.fight==stage,"a real shot from the walk-in")
	for q in [0,3]:
		g.shelf.prefs.quality=q
		g.apply()
		check_backdrop(stage,path)
		verify(path==stage.approach_deck and path.is_visible_in_tree() and path.shell.mesh!=null,"change quality while backtracking")
	g.menu()
	verify(not is_instance_valid(head) and not is_instance_valid(path),"floor and deck freed as one")

# A shot while still standing at the back of a walk-in must wake enemies
# when appropriate, without moving a save, revealing a page or using ammo
# from a dummy weapon. This used to skip the whole walk on reload.
func premature(id:String)->void:
	g.menu()
	g.run=S.start(854)
	g.run.armed=true
	g.run.choice=1
	g.run.weapon="rifle"
	g._transition(g.lookup[id])
	var stage=g.fight
	var sim=stage.sim
	var deck=stage.approach_deck
	var count:int=sim.player.ammo
	keys.key(KEY_J,true)
	for i in 7:g.advance(DT)
	keys.key(KEY_J,false)
	verify(sim.stats.shot>0 and sim.player.ammo<count and g.mode=="fight","valid shot and no forced cut")
	verify(not deck.crossed and sim.approaching and g.run.link==step and g.shelf.slot.link==step,"pre-fire preserves origin")
	if step==3:
		verify(g._stair_page and g.pages20.source=="","no premature meeting")
		keys.steer(Vector2.UP)
		for i in 160:
			g.advance(DT)
			if g.mode!="fight":break
		keys.steer(Vector2.ZERO,false)
		verify(g.mode=="comic_read" and deck.progress()>=.68 and not deck.crossed,"page tied to stair position even after firing")
		keys.tap(KEY_F)
		verify(g.mode=="fight" and g.fight==stage,"return to the exact stage after the page")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.capture=true;g.sound.enabled=false
	root.add_child(g)
	g.set_process(false)
	keys=Keys.new(g)
	if not args.is_empty() and args[0]!="none":
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	for id in S.LINKS:
		if S.LINKS[id]==13:continue
		if args.size()>2 and id not in args:continue
		step=g.Store.LINKS[id]
		g.shelf.prefs.quality=int(args[1]) if args.size()>1 else 0
		await attempt(id)
		await process_frame
		premature(id)
		await process_frame
	g.free()
	for i in 3:await process_frame
	print("Physical entries ",checks," checks ",failed," failed")
	quit(int(failed>0))
