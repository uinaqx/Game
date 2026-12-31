## godot --headless --path game --script ../tests/arsenal_hud20.gd
## Exercise the actual campaign draw path without loading the environment.
extends SceneTree
const Kit=preload("res://combat/loadout.gd")
const Routes=preload("res://front/routes.gd")
const Mission=preload("res://front/operation.gd")
const Optic=preload("res://ui/optic.gd")

class Room extends RefCounted:
	var sim:=Mission.new()
	var is_range:=false
	var is_operation:=true
	var infiltrating:=false
	var scope:=.0
	var shoulder:=1.

class Ground extends RefCounted:
	var item:={"host":false,"hand":"sniper","ammo":4}
	func active()->bool:return true
	func near(_second:=false)->Dictionary:return item

class Display extends "res://ui/action.gd":
	var labels:={}
	var action_box:=Rect2()
	var actor:=-1
	var zoom:=false
	func _draw()->void:
		fit()
		_panels.clear()
		_optic_box=Optic.panel_rect(self) if zoom else Rect2()
		var sim=g.fight.sim
		if actor<0:
			_status(sim)
			ring_icon("pause","pause",w-44.,46.,54.)
			if mobile and not pad:_fight_touch(sim)
		else:_arms.paint(self,sim,false,_panels,actor)
		labels.clear()
		action_box=Rect2()
		var n:=_panels.size()
		g.locker.paint_pickup(self,actor==1,actor>=0)
		if _panels.size()>n:action_box=_panels.back()
	func txt(text:String,x:float,y:float,px:int=20,col:Color=PAPER,align:int=-1,limit:float=0.,outline:int=0,display:bool=false)->void:
		super.txt(text,x,y,px,col,align,limit,outline,display)
		labels[text]=Vector2(x,y)
	func mono(s:String,x:float,y:float,px:=15,c:Color=WHITE,side:=-1,bound:=0.)->void:
		super.mono(s,x,y,px,c,side,bound)
		labels[s]=Vector2(x,y)

var clock:=.0
var mode:="fight"
var job_id:=""
var passage
var shelf:={"host":{"left":.065,"top":.02,"right":.013,"bottom":.046},"prefs":{"large":true,"reduced":false}}
var controls:=preload("res://ui/input.gd").new()
var locker:=preload("res://ui/locker.gd").new()
var drops:=Ground.new()
var duo:={"active":false}
var transfer:={"active":false}
var fight:=Room.new()
var port:=SubViewport.new()
var ui:=Display.new()
var checks:=0
var failures:=0

func prompt()->String:return ""
func _check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note," at ",port.size," touch ",controls.touch," seat ",ui.actor)

func _frame()->void:
	clock+=7.
	ui.queue_redraw()
	await process_frame
	await process_frame
	var sim=fight.sim
	var bank:=Kit.slots(sim,ui.actor==1)
	var hand:String=sim.ally.hand if ui.actor==1 else sim.player.hand
	var cells:Dictionary=ui._arms.cells
	_check(cells.size()==4 and ui._arms._hand==hand,"visible and selected after 7s")
	if cells.size()!=4:return
	_check(cells[bank[2]].end.y<=cells[bank[3]].position.y and cells[bank[3]].end.y<=cells.pistol.position.y,"primary order")
	_check(cells.pistol.position.y==cells.knife.position.y and cells.pistol.end.x<=cells.knife.position.x,"fixed equipment row")
	var safe:=Rect2(.0,.0,ui.w,ui.h)
	_check(safe.encloses(ui._arms.area) and ui._arms.area.position.x>ui.w*.5,"right side")
	_check(safe.encloses(ui.action_box) and not ui.action_box.intersects(ui._optic_box),"swap clear of scope")
	_check(not ui.action_box.grow(36.).has_point(ui.frame.get_center()),"crosshair remains unobstructed")
	for model in bank:
		var cell:Rect2=cells[model]
		_check(cell.size.x>40. and not cell.intersects(ui.action_box),"clear "+model)
		if controls.touch:
			var id:String="blade_slot" if model=="knife" else model
			_check(ui.hit(cell.get_center())==id and minf(cell.size.x,cell.size.y)>=58.,"direct tap "+model)
			for z in ui.zones:
				if z[0]!=id:_check(not z[1].intersects(cell),model+" overlaps "+z[0])
	if ui.actor<0:
		_check(ui.hit(ui.action_box.get_center())=="take_drop","exchange action")
		for z in ui.zones:
			if z[0]!="take_drop":_check(not z[1].intersects(ui.action_box),"exchange overlaps "+z[0])
	if hand not in Kit.PRIMARY:_check(ui.labels.has("先切到主武器"),"fixed slot protected")
	elif drops.item.hand in bank:_check(ui.labels.has("长按补充弹药") and not ui.labels.has("长按更换"),"same gun supplies rounds")
	else:
		var a:String=ui._arms.gun_name(drops.item.hand)
		var b:String=ui._arms.gun_name(hand)
		var t:Dictionary=ui.labels
		_check(t.has(a) and t.has(b) and t.has("长按更换") and t[a].y<t["长按更换"].y and t["长按更换"].y<t[b].y,"incoming above current")
		_check((not t.has("A") and not t.has("F")) if controls.touch else t.has("A" if ui.pad else "F"),"correct device key")

func _initialize()->void:_run.call_deferred()
func _run()->void:
	var s:=fight.sim
	s.setup(14,1,{},Routes.plan(14))
	Kit.restore(s,Kit.fresh("shotgun","smg"))
	Kit.restore(s,Kit.fresh("lmg","rifle"),true)
	port.disable_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	ui.g=self
	port.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for size in [Vector2i(1280,720),Vector2i(844,390),Vector2i(390,844),Vector2i(480,480),Vector2i(320,568)]:
		port.size=size
		for touch in [false,true]:
			controls.touch=touch
			ui.zoom=false
			await _frame()
			ui.zoom=true
			await _frame()
	ui.zoom=false
	port.size=Vector2i(1280,720)
	controls.touch=false
	controls.pad=true
	for hand in ["smg","pistol","knife"]:
		Kit.restore(s,Kit.fresh("shotgun","smg",hand))
		await _frame()
	Kit.restore(s,Kit.fresh("sniper","lmg"))
	await _frame()
	Kit.restore(s,Kit.fresh("smg","shotgun"))
	duo.active=true
	for seat in 2:
		ui.actor=seat
		controls.pad=seat==1
		await _frame()
		ui.zoom=true
		await _frame()
		ui.zoom=false
	port.free()
	print("Arsenal HUD ",checks," checks, ",failures," errors")
	quit(int(failures>0))
