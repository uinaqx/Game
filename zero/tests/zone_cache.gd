## Each transition can reuse the physical set, and nothing animated.
extends SceneTree
const Site=preload("res://world/location.gd")
var checks:=0
var failures:=0
var cold:=[]
var warm:=[]
func _initialize()->void:run.call_deferred()
func check(value:bool,label:String)->void:
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL ",label)

func same_deck(id:int)->void:
	var one:=Site.new()
	var two:=Site.new()
	root.add_child(one)
	root.add_child(two)
	two.geography=one.geography
	var t:=Time.get_ticks_usec()
	one.setup(id,0)
	cold.append(Time.get_ticks_usec()-t)
	one.reduced=true
	one.seek(19.)
	t=Time.get_ticks_usec()
	two.setup(id,2)
	warm.append(Time.get_ticks_usec()-t)
	check(two.geography.id==id and two.geography.air.size()==3,"pattern key")
	check(one._ground!=two._ground and one._print!=two._print and one._paint!=two._paint,"independent materials")
	check(one._weather.mat!=two._weather.mat and two._clock==0. and one._clock>0.,"weather clock")
	check(one.fixture_indices==two.fixture_indices and two.fixture_indices>0,"same cover prefix")
	check(not one._detail.visible and two._detail.visible,"independent tier")
	for key in one.geography.meshes:
		var a:MeshInstance3D=one.get_node(NodePath(key))
		var b:MeshInstance3D=two.get_node(NodePath(key))
		check(a!=b and a.mesh==b.mesh and a.mesh==one.geography.meshes[key],"shared geometry")
		check(a.material_override!=b.material_override and a.layers==b.layers,"fresh rendering")
		check((a.layers&16==16)==(key!=&"Detail"),"reflection mask")
		check(a.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no live shadow on low")
		check((b.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED)==(key==&"Shell"),"caster")
	for q in 3:
		one.set_quality(q)
		two.set_quality(q)
		check(one._weather.mesh==two._weather.mesh,"weather distribution")
	one.free()
	check(two.get_node("Shell").mesh!=null,"next scene remains drawable")
	two.free()

func run()->void:
	for id in 12:same_deck(id)
	same_deck(13)
	var g=load("res://main.tscn").instantiate()
	g.capture=true
	g.shelf.testing=true
	root.add_child(g)
	g.set_process(false)
	g.shelf.prefs.quality=0
	var cache:Dictionary=g.film.geography
	check(cache.is_empty(),"menu")
	g.enter(g.lookup.failure)
	var shell:WeakRef=weakref(g.film.stage._location.get_node("Shell").mesh)
	var mat:WeakRef=weakref(g.film.stage._location._paint)
	g.enter(g.lookup.f00)
	check(cache.id==0 and shell.get_ref()==g.fight.scene.get_node("Shell").mesh,"cut to gameplay")
	check(mat.get_ref()==null,"released lighting")
	var fx:WeakRef=weakref(g.fight.sparks)
	g.enter(g.lookup.f00)
	check(fx.get_ref()==null and shell.get_ref()==g.fight.scene.get_node("Shell").mesh,"retry reset")
	g.enter(g.lookup.holdfire)
	check(shell.get_ref()==g.film.stage._location.get_node("Shell").mesh,"gameplay to cut")
	g.enter(g.lookup.f06)
	check(shell.get_ref()==null and cache.id==6,"return in daylight has new geometry")
	g.enter(g.lookup.splinter)
	shell=weakref(g.film.stage._location.get_node("Shell").mesh)
	g.enter(g.lookup.reload)
	g.enter(g.lookup.grip)
	check(shell.get_ref()==g.film.stage._location.get_node("Shell").mesh,"held across insert")
	g.enter(g.lookup.awake)
	check(cache.is_empty() and shell.get_ref()==null,"switch interior")
	g.practice_fight(5)
	g.practice_range()
	check(cache.is_empty(),"isolated range")
	g.practice_fight(0)
	g.practice("roofs")
	check(cache.is_empty(),"isolated trial")
	g.practice_fight(9)
	g.menu()
	check(cache.is_empty(),"return to title")
	g.purge()
	g.free()
	cold.sort()
	warm.sort()
	print("Same deck setup us, cold ",cold," reused ",warm)
	print("Zone cache ",checks," checks, ",failures," failures")
	quit(int(failures>0))
