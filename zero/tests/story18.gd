## Cinematic compatibility for post-training equipment, direct seeking and saves.
extends SceneTree
const V2=preload("res://story/script18.gd")
var game
var checks:=0
var failures:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=12:printerr("FAIL ",what)

func run()->void:
	game=load("res://main.tscn").instantiate()
	game.shelf.testing=true
	game.capture=true
	root.add_child(game)
	game.set_process(false)
	game.run.armed=true
	var f=game.film
	for gun in ["shotgun","sniper","smg","lmg","rifle"]:
		var pair:=["knife","pistol",gun,"smg" if gun!="smg" else "lmg"]
		game.run.loadout={"slots":pair,"hand":gun}
		game.run.weapon=gun
		var before:Dictionary=game.run.duplicate(true)
		f.begin(game.cuts[game.lookup.kit])
		check(f.marks.size()==3 and is_equal_approx(f.marks[0].x,3.1),"gear lead")
		f.sample(1.2,false)
		check(not f.advance() and f.current==-1 and is_equal_approx(f.elapsed,1.2),"do not skip physical latch")
		for i in 3:
			var key:="A02"+str(i+3)
			var mark:Vector2=f.marks[i]
			f.sample((mark.x+mark.y)*.5,false)
			var cast=f.stage.other if i!=1 else f.stage.hero
			check(f.line.uid==key and f.line.who==V2.who(key) and f.line.text==V2.text(key),"matching dialogue "+key)
			check(absf(mark.y-mark.x-V2.duration(key))<.0001,"line duration "+key)
			check(f.stage.hero.loadout==gun and f.stage.hero.face.visor.visible,"visible issued "+gun)
			check(game.cam.is_position_in_frustum(cast.point("eyes")),"active speaker in frame")
		check(before==game.run,"gear scene isolated")
	game.run.loadout={"slots":["knife","pistol","sniper","smg"],"hand":"knife"}
	game.run.weapon="knife"
	var original:Dictionary=game.run.duplicate(true)
	for key in ["holdfire","kneel","grip","wire"]:
		f.begin(game.cuts[game.lookup[key]])
		f.sample(f.length*.72,false)
		check(f.stage._hero.loadout=="sniper","draw issued primary at "+key)
	game.run.weapon="smg"
	f.begin(game.cuts[game.lookup.holdfire])
	f.sample(2.,false)
	check(f.stage._hero.loadout=="smg","second primary")
	game.run.weapon="knife"
	f.begin(game.cuts[game.lookup.trigger])
	f.sample(.199,false)
	check(f.stage._fx._active.is_empty(),"no hit yet")
	f.sample(.2,false)
	check(f.stage.sidearm.visible and f.stage.hero.loadout=="pistol","only the fixed sidearm fires")
	check(f.stage._firing_at.distance_to(f.stage.sidearm.to_global(f.stage.TIP))<.001,"muzzle")
	f.sample(1.73,false)
	check(not f.stage.sidearm.visible and f.stage.hero.visible,"EMP reverse")
	check(game.run==original,"final shot does not take a weapon or change ammo")
	game.purge()
	game.free()
	print("Story v2 ",checks," checks, ",failures," failures")
	quit(int(failures>0))
