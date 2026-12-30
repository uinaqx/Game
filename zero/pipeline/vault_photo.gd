## The print on the console comes from the same two rigs on the prologue set.
## godot --path game --resolution 624x528 --script ../pipeline/vault_photo.gd
extends SceneTree
const Set=preload("res://shots/cab_sets.gd")
const Cast=preload("res://cast/operator.gd")
const Relic=preload("res://shots/relic.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var world:=Node3D.new()

func _initialize()->void:shoot.call_deferred()

func player(role:String,pos:Vector3,angle:float)->Cast:
	var a:=Cast.new()
	world.add_child(a)
	a.setup(role,2)
	a.transform=Transform3D(Basis(Y,angle),pos)
	return a

func shoot()->void:
	var args:=OS.get_cmdline_user_args()
	var path:String=args[0] if args.size()>0 else "res://shots/vault_print.webp"
	root.add_child(world)
	var cam:=Camera3D.new()
	world.add_child(cam)
	cam.current=true
	root.msaa_3d=Viewport.MSAA_4X
	var set_piece:=Set.new(world,"home",2,false)
	cam.environment=set_piece.env
	for item in world.get_children():
		if item is Light3D:item.shadow_enabled=false
	var hero:=player("civil",Vector3(.181,0.,-.232),.294)
	var partner:=player("home",Vector3(-.359,.0,-.303),-.36)
	hero.head_turn=Vector3(.108,-.438,.112)
	hero.chest_turn=Vector3(-.107,.131,.123)
	hero.grip(false,Transform3D(Basis.from_euler(Vector3(-.379,.173,.614)),Vector3(.217,1.57,-.902)),.74)
	hero.grip(true,Transform3D(Basis.from_euler(Vector3(-.442,.104,-.348)),Vector3(-.488,1.31,-.312)),.308)
	hero.pose("stand",.164)
	hero.face.act("smile",.83,.148,.052,Vector2(.025,.012))
	partner.head_turn=Vector3(.151,.148,-.249)
	partner.chest_turn=Vector3(-.024,.094,-.041)
	partner.grip(false,Transform3D(Basis.from_euler(Vector3(.088,.993,-.094)),Vector3(-.065,1.363,-.611)),.848)
	partner.pose("stand",.39)
	partner.face.act("smile",.77,.286,.053,Vector2(.116,.033))
	var lighter:=Relic.new()
	world.add_child(lighter)
	lighter.setup("lighter",2)
	lighter.global_transform=Transform3D(Basis.from_euler(Vector3(-.018,PI-.092,.127)),partner.point("hand_r")+Vector3(-.041,.016,-.076))
	lighter.state(.976,.0,.0,.3)
	cam.near=.013
	cam.fov=44.
	var aim:Vector3=hero.point("eyes").lerp(partner.point("eyes"),.509)-Y*.085
	var eye:=aim+Vector3(.054,.153,-1.028)
	cam.look_at_from_position(eye,aim,Y)
	cam.rotate_object_local(Z,.067)
	set_piece.light.focus(cam,eye.distance_to(aim)+.264,2.47)
	set_piece.light.lamp(Vector3(-.031,2.004,-1.698),aim,Color("f7e4b1"),.63,3.455,64.)
	set_piece.tick(2.138)
	for j in 3:await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	var saved:=frame.save_webp(path,true,.931)
	if saved!=OK:
		push_error("Cannot write %s (%s)"%[path,error_string(saved)])
		world.free()
		quit(1)
		return
	print("Print ",path," ",frame.get_size())
	world.free()
	quit()
