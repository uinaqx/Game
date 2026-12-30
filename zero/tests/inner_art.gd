## Inspect the four interior sectors in the game renderer with staff, patrols,
## access equipment, and the player's original entry view. Run with
## --path game --script ../tests/inner_art.gd -- [folder] [7,9,10,11] [tier]
extends SceneTree

const Stage=preload("res://combat/stage.gd")
const Plan=preload("res://combat/sim_plan.gd")
const Flight=preload("res://combat/specialists.gd")
const VIEWS:={
	7:[
		["elbow", Vector3(-.23,2.34,2.78), Vector3(1.62,2.49,-9.98)],
		["load", Vector3(2.94,2.11,-9.83), Vector3(3.91,2.83,-19.83)],
		["bend", Vector3(4.16,2.32,-20.11), Vector3(-2.07,2.73,-24.4)],
		["wash", Vector3(-3.26,2.4,-33.85), Vector3(4.19,2.67,-32.45)],
		["lift", Vector3(-1.08,2.3,-35.55), Vector3(-.28,2.4,-45.4)],
		["sling",Vector3(-3.53,2.15,-39.636),Vector3(-8.24,3.92,-47.13)],
		["cases",Vector3(3.98,2.29,-21.09),Vector3(5.929,2.186,-26.628)]],
	9:[
		["staff",Vector3(1.39,1.8,1.97),Vector3(-.64,1.65,-3.21)],
		["lock",Vector3(4.97,2.12,-4.17),Vector3(3.49,2.44,-11.61)],
		["line",Vector3(-.86,2.13,-14.51),Vector3(-.74,2.57,-24.06)],
		["well",Vector3(-7.97,2.11,-18.56),Vector3(-12.79,2.72,-22.23)],
		["plant",Vector3(-9.33,2.11,-16.14),Vector3(-7.32,2.51,-24.49)],
		["dispatch",Vector3(3.32,2.25,-31.85),Vector3(.42,2.31,-36.67)]],
	10:[
		["desk",Vector3(1.29,2.11,1.52),Vector3(-.68,1.78,-5.14)],
		["atrium",Vector3(-2.84,2.44,-8.34),Vector3(.16,3.76,-20.)],
		["east",Vector3(6.27,2.12,-12.),Vector3(4.72,2.55,-24.26)],
		["west",Vector3(-10.41,2.24,-10.65),Vector3(-10.12,2.44,-23.55)],
		["reception",Vector3(-3.184,2.18,-11.663),Vector3(8.714,2.395,-18.01)],
		["westlamp",Vector3(-9.25,2.23,-14.921),Vector3(-14.774,2.106,-19.283)],
		["hall",Vector3(-3.51,2.54,-30.06),Vector3(3.02,2.19,-36.68)]],
	11:[
		["entry",Vector3(-1.2,2.01,2.72),Vector3(.0,1.99,-6.8)],
		["hub",Vector3(-.7,2.35,-6.56),Vector3(.0,3.52,-19.44)],
		["aisle",Vector3(-11.69,2.13,-9.99),Vector3(-11.69,2.35,-21.36)],
		["sorter",Vector3(-11.383,2.08,-16.474),Vector3(-16.612,2.331,-19.933)],
		["vessels",Vector3(11.423,2.31,-19.433),Vector3(16.461,2.498,-16.445)],
		["door",Vector3(3.13,2.07,-25.2),Vector3(1.45,2.46,-32.5)],
		["exit",Vector3(.06,2.13,-34.09),Vector3(1.45,2.37,-40.75)]]
}
const LIMITS:={7:[37500,60000],9:[41300,69500],10:[29500,43500],11:[40000,55000]}
var failures:=0
var checks:=0

func _initialize()->void:run.call_deferred()
func silent(_cue:String,_gain:float,_pitch:float)->void:pass

func verify(valid:bool,label:String)->void:
	checks+=1
	if not valid:
		failures+=1
		push_error(label)

func counts(stage:Stage,id:int)->void:
	var full:=0
	var detail:=0
	var shell:=0
	for m in stage.scene.get_children():
		if not m is MeshInstance3D:continue
		var faces:int=m.mesh.surface_get_array_index_len(0)/3 if m.mesh is ArrayMesh else 2
		if m.name=="Detail":detail=faces
		if m.name=="Shell":shell=faces
		if m.name!="Silhouettes":full+=faces
	print("Sector %d  base %d  battery %d  shell %d  lamps %d"%[id,full,full-detail,shell,stage.scene.geography.lamps.size()])
	verify(full<=LIMITS[id][1] and full-detail<=LIMITS[id][0] and shell<=27000,"Sector %d exceeds geometry limits"%id)
	var room=stage.scene
	var original:int=room.quality
	var retained:Mesh=room.get_node("Horizon").mesh
	for quality in 4:
		room.set_quality(quality)
		room.seek(.0)
		verify(room.get_node("Horizon").visible and room.get_node("Horizon").mesh==retained,"Missing window interiors in sector %d setting %d"%[id,quality])
		verify(room.get_node("Detail").visible==(quality>0),"Detail visibility in sector %d setting %d"%[id,quality])
	room.set_quality(original)

# Intersect actual draw triangles, including decorative details which are
# absent from the collision map. Full geometry covers the low-tier subset.
func check_sight(stage:Stage,id:int,target:Vector3,label:String)->void:
	var lens:=stage.camera.global_position
	for batch in ["Shell","Horizon","Detail"]:
		var mesh:Mesh=stage.scene.get_node(batch).mesh
		var points:=mesh.get_faces()
		for i in range(0,points.size(),3):
			var hit=Geometry3D.segment_intersects_triangle(lens,target,points[i],points[i+1],points[i+2])
			if hit!=null:
				verify(false,"Sector %d %s obstructed by %s at %s"%[id,label,batch,hit])
				return
	verify(true,"clear sight")

# Isolate a reserve rifleman on the actual maintenance walk. Look up
# from the combat lane at the same angle as a tracked shoulder shot.
func reserve(stage:Stage,id:int)->void:
	var pos:Vector3=Plan.PERCHES[id]
	var ground:Vector3={7:Vector3(1.65,.0,-3.95),10:Vector3(5.44,.0,-19.12),11:Vector3(2.86,.0,-7.13)}[id]
	var s=stage.sim
	s._join("marksman",pos,0,-1)
	var f:Dictionary=s.foes.back()
	f.action="aim"
	f.phase=.68
	f.wait=.0
	f.perch=pos
	f.fixed=true
	f.aim=ground
	f.shoot_dir=pos.direction_to(ground).slide(Vector3.UP).normalized()
	f.yaw=atan2(-f.shoot_dir.x,-f.shoot_dir.z)
	Flight.sight(f,ground+Vector3.UP*1.31)
	stage._pose(f,.0)
	stage.battery_view.present(stage,.016)
	stage.camera.fov=29.
	stage.camera.look_at_from_position(ground+Vector3.UP*1.72,pos+Vector3.UP,Vector3.UP)
	check_sight(stage,id,stage.actors[f.uid].point("head"),"upper rifleman")

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var folder:=args[0] if args.size()>0 and DisplayServer.get_name()!="headless" else ""
	var ids:=(args[1] if args.size()>1 else "7,9,10,11").split(",")
	var tier:=int(args[2]) if args.size()>2 else 1
	if folder!="":DirAccess.make_dir_recursive_absolute(folder)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.near=.075
	cam.far=190.
	for sector in ids:
		var id:=int(sector)
		var stage:=Stage.new()
		root.add_child(stage)
		stage.setup(cam,id,1,{},753,tier,false,silent)
		counts(stage,id)
		if id>=9:
			var staff=stage.people._cast
			verify(staff.size()==2,"Incomplete shift in sector %d"%id)
			if not staff.is_empty():check_sight(stage,id,staff[0].point("head"),"entry staff")
		if folder=="" and Plan.PERCHES.has(id):reserve(stage,id)
		if folder!="":
			var shots:Array=[["start"]]+VIEWS[id]
			if Plan.PERCHES.has(id):shots.append(["marksman"])
			for shot in shots:
				if args.size()>3 and shot[0] not in args[3].split(","):continue
				if shot[0]=="marksman":reserve(stage,id)
				elif shot.size()>1:
					cam.fov=60.
					cam.look_at_from_position(shot[1],shot[2],Vector3.UP)
					stage.scene.seek(1.45)
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_jpg("%s/%02d-%s.jpg"%[folder,id,shot[0]],.94)!=OK:failures+=1
		cam.environment=null
		stage.free()
	cam.free()
	print("Interior views ",checks," checks, ",failures," failures")
	quit(int(failures>0))
