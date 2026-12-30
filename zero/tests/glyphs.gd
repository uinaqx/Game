## Run with --resolution 1240x980 --script ../tests/glyphs.gd -- /path/to/output-prefix
## Or run headless with no prefix to check the indices and atlas geometry.
extends SceneTree
const Icons = preload("res://ui/icons.gd")
const MUST_HAVE := "knife rifle pistol attack heavy reload guard dodge skill ultimate switch target heal aim jump run pause play gear back close check sound mute eye expand skip retry exit save cloud journal route timer memory lamp gates boat crane roof signal mirror pigeon difficulty headphones caption shield chip bolt med lock plus light archive wave info arrow warning"

class Contact extends Control:
	var sheet := 0
	var keys: Array[String] = []
	const WHITE := Color("e8ece7")
	const GREY := Color("92a6ab")
	const YELLOW := Color("ffbc60")
	const AQUA := Color("87ded0")
	const RED := Color("e05245")
	const NIGHT := Color("091117")
	const TILE_DARK := Color("101d24")
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
		var font: Font = ThemeDB.fallback_font
		for i in keys.size():
			var key: String = keys[i]
			var pos := Vector2((i % 10) * 122 + 12, floori(i / 10.0) * 120 + 12)
			draw_rect(Rect2(pos, Vector2(118,116)), TILE_DARK)
			if sheet == 0:
				Icons.paint(self, key, pos + Vector2(59,49), 76., WHITE)
			else:
				var color: Color = RED if key=="warning" else YELLOW
				Icons.paint(self, key, pos + Vector2(30,32), 38., color)
				Icons.paint(self, key, pos + Vector2(86,32), 22., WHITE)
				Icons.paint(self, key, pos + Vector2(30,74), 18., AQUA)
				Icons.paint(self, key, pos + Vector2(86,74), 14., WHITE)
			draw_string(font, pos + Vector2(1,108), key, HORIZONTAL_ALIGNMENT_CENTER, 116., 14, GREY)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var ui := Contact.new()
	var failed := 0
	var ordered := {}
	var actions := {}
	for k in MUST_HAVE.split(" "):
		if not Icons.has_icon(k):
			push_error("Missing required glyph "+k)
			failed += 1
		elif actions.has(Icons.INDEX[k]):
			push_error("Required controls share the same glyph "+k)
			failed += 1
		else:
			actions[Icons.INDEX[k]]=k
	for key in Icons.INDEX:
		var index := int(Icons.INDEX[key])
		if index<0 or index>=Icons.COUNT:
			failed += 1
			push_error(str(key)+" has invalid tile index")
		if not ordered.has(index):
			ordered[index]=key
	for i in Icons.COUNT:
		if not ordered.has(i):
			failed += 1
			push_error("Missing tile index "+str(i))
		ui.keys.append(ordered.get(i,""))
	var w := Icons.TILE*Icons.COLUMNS
	var h := Icons.TILE*ceili(Icons.COUNT/float(Icons.COLUMNS))
	if Icons.ART.get_size() != Vector2(w,h):
		failed += 1
		push_error("Texture resolution changed")
	if DisplayServer.get_name()!="headless":
		var atlas: Image = Icons.ART.get_image()
		var masks := {}
		for i in Icons.COUNT:
			var x := (i % Icons.COLUMNS)*Icons.TILE
			var y := floori(i / float(Icons.COLUMNS))*Icons.TILE
			var glyph := atlas.get_region(Rect2i(x,y,Icons.TILE,Icons.TILE))
			var pixels := glyph.get_used_rect()
			var signature := hash(glyph.get_data())
			if masks.has(signature):
				failed += 1
				push_error("Duplicate stencil "+str(ordered[i]))
			masks[signature]=true
			if pixels.size.x<18 or pixels.size.y<18 or pixels.position.x<3 or pixels.position.y<3 or pixels.end.x>Icons.TILE-3 or pixels.end.y>Icons.TILE-3:
				push_error("Blank or clipped tile %s %s" % [ordered[i],pixels])
				failed += 1
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		root.add_child(ui)
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for n in 2:
			ui.sheet=n
			ui.queue_redraw()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var result := root.get_texture().get_image().save_png(args[0]+"-"+str(n)+".png")
			if result!=OK:
				push_error("Saving contact sheet failed")
				failed+=1
	ui.free()
	print("Glyphs ", Icons.COUNT, " keys ", Icons.INDEX.size(), " size ", w, "x", h, " failures ",failed)
	quit(1 if failed>0 else 0)
