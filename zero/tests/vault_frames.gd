## Deterministic editorial contact sheets. Use a private import for review.
## godot --path game --resolution 1152x648 --script ../tests/vault_frames.gd -- <captures> 2
extends SceneTree
const Vault=preload("res://shots/vault.gd")
const CUTS={
	"approach":[.12,.81],"iris":[.26,.76],"open":[.12,.38,.78,.991],
	"threat":[.0,.433,.621,.97],"trigger":[.101,.377,.587,.836,.942],
	"clear":[.044,.297,.429,.552,.742,.951],"recognise":[.183,.81],
	"reach":[.09,.231,.402,.861],"hold":[.083,.71],
	"proof":[.05,.387,.538,.857],"truth":[.131,.895],"grief":[.236,.882],"needle":[.11,.693]
}
var count:=0

func _initialize()->void:run.call_deferred()

func run()->void:
	var timeline:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json"))
	var spans:={}
	for clip in timeline.cuts:
		if clip.get("group")!="vault":continue
		var duration:float=clip.span
		if duration<=.0:
			duration=clip.lead
			for row in clip.lines:
				if row.at>=.0:duration=row.at
				duration+=maxf(row.seconds,row.text.length()*.175+.42)+.263
			duration+=clip.tail-.263
		spans[clip.id]=duration
	var args:=OS.get_cmdline_user_args()
	var dst:String=args[0] if args.size()>0 else ""
	var q:=int(args[1]) if args.size()>1 else 1
	var mask:=args[2].split(",") if args.size()>2 else PackedStringArray()
	if dst!="":DirAccess.make_dir_recursive_absolute(dst)
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	var pack:=Vault.new()
	root.add_child(pack)
	pack.setup(cam,q,false,"vault")
	for key in CUTS:
		if not mask.is_empty() and key not in mask:continue
		var times:Array=CUTS[key]
		if args.size()>3:
			times=[]
			for pin in args[3].split(","):times.append(float(pin))
		for u in times:
			pack.frame(key,u*spans[key],u,"周恪",.095)
			var cap:="%02d_%s_%03d"%[Vault.KEYS.find(key),key,roundi(u*1000.)]
			if key=="threat" or key=="trigger":
				print("Target ",pack.threat_point()/Vector2(root.size)," ",cap)
			if dst!="":
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var photo:=root.get_texture().get_image()
				var file:=dst+"/"+cap+".jpg"
				var saved:=photo.save_jpg(file,.952)
				if saved!=OK:
					push_error("Cannot write %s (%s)"%[file,error_string(saved)])
					pack.free()
					cam.free()
					quit(1)
					return
			count+=1
			print("Shot ",cap)
	pack.free()
	cam.free()
	print("Frames ",count)
	quit()
