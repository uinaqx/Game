## Real-time cinematic stills and matched-angle regression checks.
## godot --path game --resolution 1280x720 --script ../tests/cab_frames.gd -- <output> [groups] [samples]
extends SceneTree

const Cinema=preload("res://shots/cabin.gd")
const KEYS={
	"title":["title"],
	"home":["fidget","dinner","farewell"],
	"wake":["awake","helmet","congratulate","subject","explain","doubt","interfere","relief","orders","kit"],
	"repeat":["awake2","water","report","breathe","cover","reply"]
}
const SPAN={"title":22.,"awake":3.15,"awake2":3.15,"helmet":3.65,"kit":3.1,"water":5.1,"reply":5.9,"cover":2.7,"breathe":4.}
var cam:Camera3D
var pack
var dest:=""
var errors:=0
var snaps:=0

func _initialize()->void:start.call_deferred()

func start()->void:
	var options:=OS.get_cmdline_user_args()
	var capture:=DisplayServer.get_name()!="headless"
	dest=options[0] if not options.is_empty() else ""
	if dest!="" and capture:DirAccess.make_dir_recursive_absolute(dest)
	var keys:=options[1].split(",") if options.size()>1 else PackedStringArray(["all"])
	var phases:=options[2].split(",") if options.size()>2 else PackedStringArray([".5"])
	var q:=int(options[3]) if options.size()>3 else 1
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	for group in KEYS:
		for id in KEYS[group]:
			if "all" not in keys and group not in keys and id not in keys:continue
			if not pack:
				pack=Cinema.new()
				root.add_child(pack)
				var before:=Time.get_ticks_usec()
				pack.setup(cam,q,false,group)
				print("Set ",group," setup ",(Time.get_ticks_usec()-before)*.001," ms")
			for raw in phases:
				var phase:=float(raw)
				var seconds:=phase*float(SPAN.get(id,7.))
				pack.frame(id,seconds,phase,"",.0)
				var p:Vector3=pack.hero.point("eyes")
				var screen:=cam.unproject_position(p)/root.get_visible_rect().size
				if not p.is_finite() or not cam.global_transform.is_finite():errors+=1
				var code:String=id+"-%03d"%roundi(phase*100.)
				print(code," eye ",screen, " camera ",cam.global_position)
				if capture and dest!="":
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					var err:=root.get_texture().get_image().save_jpg(dest+"/"+code+".jpg",.959)
					if err!=OK:errors+=1
					print("Draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
					snaps+=1
		if pack:
			pack.free()
			pack=null
	print("Cabin scenes, ",snaps," captures, ",errors," errors.")
	quit(int(errors>0))
