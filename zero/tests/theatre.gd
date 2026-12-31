## Compare every shot, caption, log and choice of the story-only cut with
## the playable campaign. No unseen material is available before completion.
extends SceneTree
var g
var seen:={}
var lines:={}
var stats:={}
var notes:={}
var failed:=0
var count:=0
func _initialize()->void:main.call_deferred()
func verify(passable:bool,why:String):
	count+=1
	if passable:return
	if failed<13:printerr("FAILED ",why)
	failed+=1
func main()->void:
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true
	# The dummy sink would otherwise bypass audio altogether. Keep the
	# mixer and its stream players live so even a one-line leak is visible.
	g.sound.enabled=true
	root.add_child(g)
	g.sound.set_process(false)
	g.set_process(false)
	g.apply()
	g.sound.unlock()
	var no_dub:bool=g.sound.takes.is_empty()
	var speech_leak:=false
	g.shelf.prefs.auto=false
	# Simulate a post-tutorial save at the first dramatic shot. Unlocking
	# the theatre and seeing the full story must leave that slot untouched.
	g.run=g.Store.start(94233)
	g.enter(g.lookup.failure)
	var slot:Dictionary=g.shelf.slot.duplicate(true)
	g.menu()
	g.action("theatre")
	verify(g.mode=="menu" and not g.theatre,"locked")
	g.shelf.seen=g.cuts.size()-1
	g.shelf.watched=true
	g.action("chapters")
	g.action("theatre")
	verify(g.mode=="film" and g.beat.id=="failure" and g.theatre and g.automatic(),"open")
	g.action("auto");verify(not g.automatic(),"manual")
	g.push("settings")
	g.action("pref_auto")
	verify(g.automatic() and not g.shelf.prefs.auto,"theatre settings isolated")
	g.pop()
	var last:=""
	var t:=-1
	var dt:=1./30.
	for n in 19000:
		t=n
		var view:String=g.mode
		var id:String=g.beat.id
		if view=="complete":break
		if not view in ["film","logs","black","credits"]:
			verify(false,"unexpected "+view+" "+id);break
		if last!=id:
			verify(not seen.has(id),"duplicate "+id)
			seen[id]=n;last=id
		if view=="logs":
			var rec:Dictionary=g.entry()
			notes[rec.id]=1
			if g.rec_row>=0:lines[rec.lines[g.rec_row].uid]=true
		if view=="film":
			if not g.film.line.is_empty():lines[g.film.line.uid]=true
			if id in ["breathe","cover","pocket","scar","reply"]:
				verify(g.film.shot.music=="","silent conclusion")
		g.advance(dt)
		if no_dub and (g.sound.reading!="" or (g.sound._speech and g.sound._speech.playing)):speech_leak=true
	verify(g.mode=="complete","end")
	verify(not speech_leak,"no accidental voice on film, records or credits")
	verify(seen.keys()==g.cuts.filter(func(c):return c.kind in ["shot","logs","black","end"]).map(func(c):return c.id),"story order")
	verify(lines.erase("silence"),"silent reaction included")
	verify(lines.size()==105 and notes.size()==7,"all dialogue and records present")
	verify(g.shelf.slot==slot and not g.shelf.prefs.auto,"no overwrite")
	g.action("return");verify(g.mode=="library" and not g.theatre and g.tab==1,"exit")
	g.menu()
	g.resume()
	verify(not g.automatic() and g.mode=="film","original preference")
	# Only the interactive campaign waits for acknowledgement, including
	# when the player has enabled automatic dialogue.
	g.capture=false
	g.shelf.prefs.auto=true
	g.enter(g.lookup.explain)
	g.film.sample(g.film.marks[1].x,false)
	g.advance(2.)
	verify(g.film.waiting and g.film.line.get("uid")=="silence","wait for reaction")
	var held_at:float=g.film.elapsed
	g.advance(1.)
	verify(g.film.elapsed==held_at,"no automatic dismissal")
	g.controls.tap(0,Vector2(250.,266.),true)
	g.controls.tap(0,Vector2(250.,266.),false)
	verify(not g.film.waiting and g.film.line.get("uid")=="explain1","resume dialogue with tap")
	g.purge()
	g.free()
	print("Continuous playback ",seen.size()," nodes, ",lines.size()," lines, ",notes.size()," records, ",snappedf(t*dt,.001)," seconds, ",count," checks ",failed," failures")
	quit(int(failed>0))
