extends SceneTree
const Stage=preload("res://combat/stage.gd")
const Pilot=preload("pilot.gd")
func _initialize():run.call_deferred()
func silent(_a:String,_b:float,_c:float):pass
func run():
	var args:=OS.get_cmdline_user_args()
	var frames:=not args.is_empty()
	var cam:=Camera3D.new()
	root.add_child(cam)
	var checks:=0
	for i in range(12):
		var a=Stage.new()
		root.add_child(a)
		a.setup(cam,i,1,{},457,1,false,silent)
		var pilot=Pilot.new()
		for t in 3600:
			pilot.step(a.sim,1./30.)
			if t%2==0:a.visual(1./15.)
			checks+=1
			assert(cam.position.is_finite())
			if frames and t in [1,112,218,301]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%02d-%03d.jpg"%[args[0],i,t],.92)
			if a.sim.won or a.sim.lost:break
		print(i," ",a.sim.won," ticks ",checks)
		a.free()
	print("Stage checks ",checks)
	quit()
