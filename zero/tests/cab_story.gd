## Inspect the real subtitles, screen safe margins and action with the live game.
## godot --path game --resolution 1280x720 --script ../tests/cab_story.gd -- out 1
extends SceneTree
var game

const CALLS={
	"title":[.11],"fidget":[.27],"dinner":[.184,.333,.594],"farewell":[.914,.946],
	"awake":[.149,.336,.923],"helmet":[.632],"explain":[.677],"orders":[.391],
	"kit":[.332,.778],"awake2":[.149,.336,.923],"water":[.584,.638,.84],
	"report":[.936],"breathe":[.888],"cover":[.971],"reply":[.73]
}
func _initialize()->void:run.call_deferred()

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		printerr("Run with display and provide a capture directory.")
		quit(1)
		return
	var folder:=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	game=load("res://main.tscn").instantiate()
	game.shelf.testing=true
	game.capture=true
	root.add_child(game)
	game.set_process(false)
	game.shelf.prefs.quality=int(args[1]) if args.size()>1 else 1
	game.shelf.prefs.sound=false
	game.controls.touch=root.size.aspect()<1.1
	game.apply()
	await RenderingServer.frame_post_draw
	game._resample()
	game.advance(2.42)
	var chosen:=args[2].split(",") if args.size()>2 else PackedStringArray()
	var count:=0
	var errors:=0
	for id in CALLS:
		if not chosen.is_empty() and id not in chosen:continue
		if id!="title":game.enter(game.lookup[id])
		for time in CALLS[id]:
			if id!="title":
				game.age=game.film.length*time
				game.film.sample(game.age,false)
			game.hud.queue_redraw()
			for j in 3:await RenderingServer.frame_post_draw
			var path:String=folder+"/"+id+"-%03d.jpg"%roundi(100.*time)
			var pic:=root.get_texture().get_image()
			if not pic or pic.get_size()!=root.size or pic.save_jpg(path,.96)!=OK:
				errors+=1
				printerr("Could not save ",path)
			else:
				count+=1
				print(path," ",pic.get_size())
	game.purge()
	game.free()
	for j in 3:await RenderingServer.frame_post_draw
	print("Captured ",count," frames, ",errors," errors")
	quit(int(errors!=0))
