## Actual rooftop input replay and HUD at selected timestamps, not an authored path.
## godot --path game --resolution 1280x720 --script ../tests/roofs_frames.gd -- DIR 1 0 1.9 7 12.3 18
extends SceneTree
const Roofs=preload("res://crossing/roofs.gd")
class Frame extends "res://ui/paper.gd":
	var game
	var use_hud:=true
	func _draw()->void:
		if not use_hud:return
		fit()
		var area:=Rect2(21.,101.,w-42.,h-260.) if tall else Rect2(30.,85.,w-60.,h-172.)
		game.paint(self,area)
func _initialize()->void:render.call_deferred()
func render()->void:
	var args:=OS.get_cmdline_user_args()
	var folder:=args[0].trim_suffix("/")
	var quality:=int(args[1]) if args.size()>1 else 1
	var scene:=Roofs.new()
	var cam:=Camera3D.new()
	root.add_child(cam)
	root.add_child(scene)
	var t:=Time.get_ticks_usec()
	scene.setup(cam,0,0,quality)
	print("Built scene in ",(Time.get_ticks_usec()-t)*.001," ms, batches ",scene.scene.batches,", tris ",scene.scene.triangles)
	var overlay:=Frame.new()
	overlay.game=scene
	overlay.g={"shelf":{"host":null},"controls":{"touch":false,"pad":false,"fingers":{}},"clock":.0}
	overlay.use_hud=not ("bare" in args)
	var cut:="cut" in args
	scene._coach.fast=cut
	root.add_child(overlay)
	var tick:=0
	var dt:=1./30.
	for input in args.slice(2):
		if not input.is_valid_float():continue
		var up:=roundi(float(input)/dt)
		while tick<up:
			scene.demo_tick(dt)
			scene.tick(dt)
			tick+=1
		overlay.g.clock=scene.clock
		overlay.queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var number:="%04d"%tick
		root.get_texture().get_image().save_jpg(folder+"/frame-"+number+".jpg",.949)
		var shown:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("Shot ",number," id ",scene.player.last_floor," v ",scene.velocity," at ",scene.runner_pos," front ",scene.captain.pos," displayed ",shown)
	scene.free()
	overlay.free()
	cam.free()
	quit()
