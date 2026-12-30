## Squad poster with staged actors, radar site and original aircraft.
## godot --path game --resolution 1920x1080 --script ../pipeline/field_keyart.gd -- /tmp/posters
## Repeat at 1350x1800 for a portrait layout.
extends SceneTree
const Actor=preload("res://cast/operator.gd")
const Kit=preload("res://front/mate_kit.gd")
const World=preload("res://front/field_scene.gd")
const Aircraft=preload("res://front/escort.gd")
class Art extends "res://ui/console.gd":
	func _draw()->void:
		fit()
		var col:=Color("bbe2c4")
		var x:=w*.062
		var y:=h*.338
		var size:=w*.418
		if tall:
			y=h*.659
			x=w*.088
			size=w*.822
			blend(Rect2(left,h*.45,frame.size.x,h*.55),Color("050d1500"),Color("071515fb"))
			blend(Rect2(left,h*.56,frame.size.x,h*.44),Color("10181b00"),Color("061516d2"))
		else:
			blend(frame,Color("060f19df"),Color("0c172000"),false)
			blend(Rect2(left,top,w*.562,frame.size.y),Color("050c14ef"),Color("06131400"),false)
			blend(Rect2(left,h*.65,frame.size.x,h*.35),Color("06121900"),Color("050c16ae"))
		var cy:=y-size*.076
		var ax:=x+5.
		stamp(ax+11,cy,22.,col)
		mono("ZERO  POINT  TWO",ax+44.,cy,17,col)
		line(ax+232.,cy,x+size-91.,cy,Color(col,.49),1.3)
		mono("1.7.1",x+size-18.,cy,18,col,1)
		title_art(Vector2(x-6.,y),size)
		var yy:=y+size*.236+(37. if tall else 47.)
		txt("小队行动",ax,yy,38,WHITE,-1,200.,2,false)
		line(ax+176.,yy-12.,ax+176.,yy+12.,Color(col,.58),1.6)
		mono("FIELD  OPS",ax+205.,yy,20,col)
		var base:=h*.914 if tall else h*.90
		mono("01",ax,base,20,col)
		line(ax+39.,base,ax+89.,base,Color(col,.78),1.5)
		txt("白袖标，别开枪。是我，邵宁。",ax+108.,base,20,WHITE,-1,size-89.,2,false)

func _initialize():capture.call_deferred()
func capture():
	var args=OS.get_cmdline_user_args()
	var path:String=args[0] if not args.is_empty() else OS.get_user_data_dir()+"/posters"
	DirAccess.make_dir_recursive_absolute(path)
	var g=load("res://main.tscn").instantiate()
	g.shelf.testing=true;g.desktop=true;g.capture=true
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=3
	g.shelf.prefs.sound=false
	g.apply()
	g._resample()
	g.hud.hide()
	g.purge()
	g.set_mode("fight")
	var card=Art.new()
	var layer=CanvasLayer.new()
	layer.layer=30
	root.add_child(layer)
	card.g=g
	layer.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	var p:=root.size.aspect()<1.12
	var units:=[Actor.new(),Actor.new()]
	for k in 2:
		root.add_child(units[k])
		units[k].setup("hero" if k==0 else "guard",3)
	var team=Kit.new()
	team.actor=units[1];team._dress()
	var light=DirectionalLight3D.new()
	root.add_child(light);light.light_color=Color("ffe2ca");light.light_energy=.68
	light.light_cull_mask=1
	light.look_at(Vector3(.8,-.48,-1.2),Vector3.UP)
	var rim=DirectionalLight3D.new()
	root.add_child(rim)
	rim.light_color=Color("ffd1a2");rim.light_energy=1.37;rim.light_cull_mask=1
	rim.look_at(Vector3(-.72,-.32,1.25),Vector3.UP)
	var world=World.new()
	root.add_child(world)
	world.setup(19,3)
	world.combat_key()
	cam.environment=world.environment()
	var heli=Aircraft.new()
	root.add_child(heli)
	var stage={"scene":world,"reduced":false,"sim":{"player":{"pos":Vector3.ZERO},"ally":{"pos":Vector3.ZERO}}}
	heli.setup(stage);heli.present(stage,6.64,Vector3.INF)
	heli.position=Vector3(1.85,11.9,-31.2) if p else Vector3(-8.05,11.55,-34.1)
	var a=units[0]
	var b=units[1]
	a.weapon("sniper")
	b.weapon("rifle")
	a.position=Vector3(.47,0.,2.8)
	b.position=Vector3(1.40,.0,2.21)
	a.rotation.y=-2.42
	b.rotation.y=2.18
	a.head_turn=Vector3(-.148,-.16,.026)
	b.head_turn=Vector3(-.12,.37,-.031)
	a.mood="alert";b.mood="alert"
	if p:
		b.position.x=1.53
		a.position.x=.66
	a.pose("carry",.26,1.,.01)
	b.pose("carry",.27,1.,-.05)
	if p:
		cam.look_at_from_position(Vector3(1.115,1.013,6.15),Vector3(1.115,1.172,2.54),Vector3.UP)
		cam.fov=46.
	else:
		cam.look_at_from_position(Vector3(.24,1.102,4.84),Vector3(.181,1.44,2.61),Vector3.UP)
		cam.fov=37.
	world.seek(1.34)
	card.queue_redraw()
	for n in 4:await RenderingServer.frame_post_draw
	var f=path+"/"+("tall" if p else "wide")+".jpg"
	var ok=root.get_texture().get_image().save_jpg(f,.976)
	if ok!=OK:
		print("failed file ",f," code ",ok)
		quit(1);return
	print(f," ",root.size)
	heli.free();world.free()
	for k in units:k.free()
	cam.free();layer.free();rim.free();light.free()
	g.purge();g.free()
	quit()
