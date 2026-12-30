## godot --path game --resolution 1280x720 --script ../tests/gondola_frames.gd -- <output directory> <prefix> [comma-separated seconds] [quality] [clean]
extends SceneTree

const Game=preload("res://crossing/gondola.gd")

class Instruments extends "res://ui/paper.gd":
	var sample
	func zone(id:String,r:Rect2,primary:bool=false) -> bool:
		zones.append([id,r])
		return primary
	func _draw()->void:
		zones.clear()
		var px:=get_viewport().get_visible_rect().size
		tall=px.aspect()<1.12
		mobile=tall or px.x<1080
		ui_scale=minf(px.x/600.,px.y/925.) if tall else minf(px.x/1040.,px.y/600.) if mobile else minf(px.x/1240.,px.y/710.)
		w=px.x/ui_scale
		h=px.y/ui_scale
		draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*ui_scale)
		var r:=Rect2(21.,101.,w-42.,h-260.) if tall else Rect2(30.,85.,w-60.,h-172.)
		sample.paint(self,r)
		blend(Rect2(0.,r.end.y,w,h-r.end.y),Color("09111722"),Color("091117ce"))
		txt(sample.instruction(),w*.5,r.end.y+33.,21,Color("f9f4df"),0,r.size.x-10.,4)


func _initialize()->void:_show.call_deferred()


func _show()->void:
	var args:=OS.get_cmdline_user_args()
	var out:=args[0]+"/" if args.size()>0 else "user://"
	var tag:=args[1] if args.size()>1 else "pump"
	var moments:=(args[2] if args.size()>2 else "0,2.32,5.88,7.38,10.9,14.42,15.6,21.7,24.1,26.6,29.9").split_floats(",")
	var quality:=int(args[3]) if args.size()>3 else 1
	if quality==2:root.msaa_3d=Viewport.MSAA_2X
	DirAccess.make_dir_recursive_absolute(out)
	var cam:=Camera3D.new()
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("111d27")
	root.add_child(cam)
	var g:=Game.new()
	root.add_child(g)
	var start:=Time.get_ticks_msec()
	g.setup(cam,int("right" in args),0,quality)
	print("Build ",Time.get_ticks_msec()-start," ms")
	var panel:=Instruments.new()
	panel.sample=g
	root.add_child(panel)
	if "clean" in args:panel.hide()
	var n:=0
	var delta:=0.
	for moment in moments:
		while not g.done and g.clock<moment:
			if delta<=0.:
				g.input(g.pilot())
				delta+=.117
			g.tick(1./60.)
			delta-=1./60.
		panel.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out+tag+"-%02d.jpg"%n,.97)
		print("frame ",n,"   t=%.2f  x=%.1f "%[g.clock,g.cart],g.instruction(),"   draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"   primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		n+=1
	quit()
