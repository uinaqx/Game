## Key art from the same actor, physical dock, camera and type as the game.
## Run at the desired window size, e.g.
## godot --path game --resolution 1920x1080 --script ../pipeline/cover.gd -- /tmp/covers
extends SceneTree
class Art extends "res://ui/console.gd":
	var compact:=false
	func _draw()->void:
		fit()
		var margin:=.071*w
		var wid:=w*.448
		var x:=margin
		var y:=h*.399
		if tall:
			wid=w*.832
			x=(w-wid)*.5
			y=h*.65
			blend(Rect2(left,h*.435,frame.size.x,h*.565),Color("050d1900"),Color("050e17fe"))
			blend(Rect2(left,h*.54,frame.size.x,h*.46),Color("04131c00"),Color("05131de6"))
		else:
			blend(frame,Color("05111dcc"),Color("08141e00"),false)
			blend(Rect2(left,top,w*.536,frame.size.y),Color("06111987"),Color("05131c00"),false)
			blend(Rect2(left,h*.672,frame.size.x,h*.328),Color("04121a00"),Color("06111bba"))
		# The second audio transient is exactly 200 ms behind the first.
		var cy:=y-wid*.062
		var xx:=x+8.
		stamp(xx+10.,cy,23.,AMBER)
		mono("ZERO  POINT  TWO",xx+35.,cy,17,AMBER)
		line(xx+216.,cy,x+wid-24.,cy,Color(AMBER,.43),1.65)
		title_art(Vector2(x-5.,y),wid)
		var bottom_y:=y+wid*.235+43.
		if tall:
			txt("你真的醒了吗？",w*.5,bottom_y,30,WHITE,0,wid,2,false)
		else:
			txt("你真的醒了吗？",xx,bottom_y,32,WHITE,-1,wid,2,false)
		if not compact:
			var len0:=wid*.31
			var px:=x+10. if not tall else (w-len0-148.)*.5
			var py:=h*.894 if not tall else h*.912
			for i in 66:
				var u:=i/65.
				var q:=maxf(0.,(u-.227)*38.)
				var t:=maxf(0.,(u-.627)*38.)
				var amplitude:=1.+(exp(-q)*19. if q>0. else .0)+(exp(-t)*16. if t>0. else .0)+.48*absf(sin(i*1.37))
				var col:=AMBER if i in [15,41] else Color(TEXT,.74)
				line(px+u*len0,py-amplitude,px+u*len0,py+amplitude,col,1.55)
			mono("00:00:00.200",px+len0+18.,py,16,TEXT)
func _initialize():capture.call_deferred()
func capture()->void:
	var args:=OS.get_cmdline_user_args()
	var out:=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(14)
	var g=load("res://main.tscn").instantiate()
	g.shelf.testing=true
	g.capture=true
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=2
	g.shelf.prefs.sound=false
	g.apply()
	await RenderingServer.frame_post_draw
	g._resample()
	g.advance(2.115)
	g.hud.hide()
	var board:=CanvasLayer.new()
	board.layer=3
	root.add_child(board)
	var card:=Art.new()
	card.g=g
	board.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var focus=g.film.stage
	var portrait:=root.size.aspect()<1.12
	focus.frame("title",2.115,.5,"",0.)
	var eyes:Vector3=focus.hero.point("eyes")
	var lens:=Vector3(.116,1.555,-1.326)
	if portrait:
		focus._shoot(lens,eyes,40.3,Vector2(.554,.343),.361,3.14,-.041)
	else:
		focus._shoot(lens,eyes,29.6,Vector2(.745,.432),.39,3.0,-.029)
	card.compact="compact" in args
	for j in 5:await RenderingServer.frame_post_draw
	var path:=out+"/零点二秒-"+("竖版" if portrait else "横版")+"封面.jpg"
	var pic:=root.get_texture().get_image()
	if pic.get_size()!=root.size or pic.save_jpg(path,.978)!=OK:
		printerr("ERROR: unable to export key art")
		quit(1);return
	print(path," ",pic.get_size())
	card.queue_free()
	g.purge()
	g.free()
	for j in 3:await RenderingServer.frame_post_draw
	quit()
