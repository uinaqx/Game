extends SceneTree
var out:=""
var g
var checks:=0
var failures:=0
func verify(pass0:bool,key:String):
	checks+=1
	if not pass0:
		printerr("FAILED ",key)
		failures+=1
func photo(key:String):
	if out=="":return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out+"/"+key+".jpg",.958)
func _initialize():main.call_deferred()
func main():
	var args=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	root.add_child(g)
	g.set_process(false)
	g.controls.touch=root.size.aspect()<1.1
	g.apply()
	g.practice("roofs")
	g.action("launch")
	g.action("comic")
	verify(not g.shelf.prefs.comic and not g.comic.visible and not g.comic.material,"locked")
	g.shelf.watched=true
	g.action("comic")
	g.message_time=0.
	for i in 44:
		g.job.demo_tick(1./30.)
		g.job.tick(1./30.)
	verify(g.comic.visible,"active")
	await photo("run")
	g.menu()
	verify(not g.comic.visible,"home clear")
	g.push("settings")
	await photo("options")
	g.action("pref_comic")
	verify(not g.shelf.prefs.comic,"settings switch")
	g.action("pref_comic")
	g.menu()
	g.practice_fight(2)
	for i in 87:g.fight.drive(1./45.,Vector2.UP*.6,Vector2.ZERO,{"attack":true},Vector2.INF)
	verify(g.comic.visible,"battle")
	await photo("combat")
	g.enter(g.lookup.habit)
	verify(not g.comic.visible,"readable inserts")
	g.practice("bells")
	g.action("launch")
	verify(not g.comic.visible,"panel exempt")
	g.menu()
	g.purge()
	g.free()
	if out!="":
		for i in 3:await RenderingServer.frame_post_draw
	print("Print ",checks," checks, ",failures," failures")
	quit(int(failures>0))
