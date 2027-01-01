## Fourteen illustrated pages, eight transitions. The trip from the greenhouse
## to the hill is interrupted by the road, the aircraft and the crossing.
## A route is a pair of stable cut IDs, so loading a checkpoint inside a
## destination cannot accidentally play an earlier arrival.
extends RefCounted
const Lines=preload("res://story/script18.gd")
const View=preload("res://ui/interlude_view.gd")
const ROOT:="res://story/panels/"
const ROUTES:={
	"inspection":{"dest":"f14","pages":["runway","apron"]},
	"f14":{"dest":"f20","pages":["flyover","lookout"]},
	"f16":{"dest":"f02","pages":["market","quay"]},
	"roofs":{"dest":"f17","pages":["escape","yard"]},
	"mirrors":{"dest":"f18","pages":["green","recognition"]},
	"f18":{"dest":"f21","pages":["rally"]},
	"overwatch":{"dest":"f22","pages":["air","landing"]},
	"lift_up":{"dest":"f19","pages":["climb"]}
}

# Existing opening exchanges stay linked to the game script. The radio
# suppresses only those lines which the player has actually reached.
const LEAVES:={
	"runway":["货运机场","停机坪",["f14_opening_01","f14_opening_02"]],
	"apron":["货运机场","机尾",["f14_opening_03","f14_opening_04","f14_opening_05"]],
	"flyover":["机场外环","高架桥下",["panel_card","panel_pocket"]],
	"lookout":["潮汐大桥","引航楼",["panel_watch","panel_tower"]],
	"market":["旧城早市","鱼市后门",["panel_board","panel_medicine"]],
	"quay":["干船坞","系船桩边",["panel_nausea","panel_head"]],
	"escape":["北楼","消防梯",["panel_stairs","f17_opening_01"]],
	"yard":["北楼车辆段","货运线",["f17_opening_02","f17_opening_03","panel_chase"]],
	"green":["海堤温室","求救灯",["f18_opening_01","f18_opening_02"]],
	"recognition":["海堤温室","隔离门内",["f18_opening_03","panel_stain"]],
	"rally":["岬湾公路","车队集结点",["panel_road","panel_join","panel_ride"]],
	"air":["白塔渡场","隧道出口",["panel_feed","panel_reverse"]],
	"landing":["白塔渡场","渡轮坡道",["panel_eyes","panel_smoke"]],
	"climb":["海岬雷达站","山顶平台",["panel_answer","panel_echo","panel_rest"]]
}
static var EXTRAS:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://story/comic_lines.json"))

var preparing:=false
var confirmed:=false
var fraction:=.0
var source:=""
var dest:=""
var index:=0
var consumed:Array[String]=[]
var _images:Dictionary={}
var _pending:Dictionary={}
var _wanted:=""
var _bad:Dictionary={}
var _shown_at:=.0
var _previous:Texture2D
var _renderer:=View.new()
var _drawn_by:WeakRef

static func line(id:String)->Dictionary:
	if EXTRAS.has(id):return EXTRAS[id]
	return Lines.read(id)

func count()->int:
	return ROUTES[source].pages.size() if source!="" else 0

func _key()->String:
	return ROUTES[source].pages[index] if source!="" else ""

func current_ids()->Array[String]:
	var ids:Array[String]=[]
	if source!="":ids.assign(LEAVES[_key()][2])
	return ids

func _remember()->void:
	for id in current_ids():
		if not EXTRAS.has(id) and id not in consumed:consumed.append(id)

# A maximum of one spread (one or two pages) stays resident. Retired
# requests are collected without blocking input, even across a fast skip.
func _poll()->void:
	if _pending.is_empty():return
	for key in _pending.keys():
		var path:String=_pending[key]
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		_pending.erase(key)
		if status!=ResourceLoader.THREAD_LOAD_LOADED:
			_bad[key]=true
			continue
		var page=ResourceLoader.load_threaded_get(path)
		if _wanted!="" and key in ROUTES[_wanted].pages and page is Texture2D:
			_images[key]=page

func prefetch(from:String)->void:
	_poll()
	if _wanted==from or not ROUTES.has(from) or (source!="" and source!=from):return
	_wanted=from
	_images.clear()
	for name:String in ROUTES[from].pages:
		if _pending.has(name) or _bad.has(name):continue
		var path:=ROOT+name+".webp"
		if not ResourceLoader.exists(path):
			_bad[name]=true
		elif OS.has_feature("web"):
			# Single-threaded Toy builds request a page only under the reader.
			continue
		elif ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
			_pending[name]=path
		else:_bad[name]=true

func begin(g,from:String,to:String)->bool:
	if not ROUTES.has(from) or ROUTES[from].dest!=to:return false
	if source!="" and source!=from:clear()
	prefetch(from)
	preparing=false
	confirmed=false
	fraction=.0
	source=from
	dest=to
	index=0
	_previous=null
	_shown_at=g.clock
	consumed.clear()
	_remember()
	return true

func turn(g,delta:int)->bool:
	if source=="":return false
	if index+signi(delta)>=count():return true
	var next:=maxi(index+signi(delta),0)
	if index!=next:
		_previous=_images.get(_key())
		index=next
		_shown_at=g.clock
		_remember()
	return false

func clear()->void:
	# A canvas keeps its last draw list until requested to redraw. Retire
	# it with the page so a reused texture slot cannot paint a stale panel.
	if _drawn_by:
		var old=_drawn_by.get_ref()
		if old:old.queue_redraw()
		_drawn_by=null
	preparing=false
	confirmed=false
	fraction=.0
	source=""
	dest=""
	index=0
	_wanted=""
	_previous=null
	_images.clear()
	consumed.clear()
	_retire()

# A player can skip before both pages finish, then pause or return to
# the title. Collect those threaded requests without delaying the exit.
func _retire()->void:
	_poll()
	if _pending.is_empty() or _wanted!="":return
	var tree:=Engine.get_main_loop() as SceneTree
	if tree and not tree.process_frame.is_connected(_retire):
		tree.process_frame.connect(_retire,CONNECT_ONE_SHOT)

# On game shutdown no more frames are guaranteed. Reap the last outstanding
# page requests here, never on a normal skip, turn, pause or checkpoint load.
func shutdown()->void:
	var tree:=Engine.get_main_loop() as SceneTree
	if tree and tree.process_frame.is_connected(_retire):
		tree.process_frame.disconnect(_retire)
	for path:String in _pending.values():
		ResourceLoader.load_threaded_get(path)
	_pending.clear()
	clear()

func paint(ui)->void:
	if source.is_empty():return
	if not _drawn_by:_drawn_by=weakref(ui)
	_poll()
	var name:=_key()
	if OS.has_feature("web") and not _images.has(name) and not _bad.has(name):
		_images[name]=load(ROOT+name+".webp")
	var rows:Array[Dictionary]=[]
	for id in current_ids():rows.append(line(id))
	var alpha:=1. if ui.g.shelf.prefs.reduced else smoothstep(.0,.17,ui.g.clock-_shown_at)
	if alpha>=1.:_previous=null
	_renderer.paint(ui,_images.get(name),_previous,LEAVES[name],rows,index,count(),alpha)
