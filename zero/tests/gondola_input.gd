## Run the shared input dispatcher over the public commands and touch regions.
## The fixture rotates between each pointer press and reserves host insets.
## godot --headless --path game --script ../tests/gondola_input.gd
extends SceneTree
const T=preload("res://crossing/gondola.gd")
const Controls=preload("res://ui/input.gd")
const NAMES:=["W/S","gamepad","mouse","touch","arrows","A/D","left/right"]
const CODES={
	0:{"ok":KEY_SPACE,"up":KEY_W,"down":KEY_S},
	4:{"ok":KEY_SPACE,"up":KEY_UP,"down":KEY_DOWN},
	5:{"ok":KEY_SPACE,"up":KEY_D,"down":KEY_A},
	6:{"ok":KEY_SPACE,"up":KEY_RIGHT,"down":KEY_LEFT},
}
const PAD={"ok":JOY_BUTTON_A,"up":JOY_BUTTON_DPAD_UP,"down":JOY_BUTTON_DPAD_DOWN}
const ZONES={"ok":"job_lower","up":"job_run","down":"job_rewind"}
class Shell extends "res://ui/paper.gd":
	var sample
	func _draw()->void:
		if not sample:return
		fit()
		var bd:=Rect2(21,101,w-42,h-260) if tall else Rect2(30,85,w-60,h-172)
		sample.paint(self,bd)
var controls:=Controls.new()
var game:T
var job:T:
	get:return game
var mode:="work"
var job_id:="gondola"
var hud:=Shell.new()
var clock:=.0
var shelf:={"host":{"left":.047,"right":.027,"top":.034,"bottom":.049}}
var transitions:=0
var tally:=0
var fault:=0
var fight=null
func _initialize()->void:run.call_deferred()
func action(s:String)->void:
	if not s.begins_with("job_"):fault+=1
	else:work_command(s.trim_prefix("job_"))
func work_command(cmd:String)->void:
	tally+=1
	game.input(cmd)
func run()->void:
	controls.g=self
	hud.g=self
	var vp:=SubViewport.new()
	root.add_child(vp)
	vp.add_child(hud)
	for k in NAMES.size():
		controls.reset()
		controls.pad=k==1
		controls.touch=k==3
		game=T.new()
		vp.add_child(game)
		game.setup(null,k%2,0,1)
		hud.sample=game
		for frame in 415:
			if game.done:break
			var cmd:=game.pilot()
			if cmd!="":
				var e
				if CODES.has(k):
					e=InputEventKey.new()
					e.physical_keycode=CODES[k][cmd]
				elif k==1:
					e=InputEventJoypadButton.new()
					e.button_index=PAD[cmd]
				else:
					vp.size=[Vector2i(390,844),Vector2i(853,390),Vector2i(1280,720),Vector2i(768,1024)][tally%4]
					transitions+=1
					hud.queue_redraw()
					await process_frame
					await process_frame
					var x:=Vector2.INF
					for z in hud.zones:
						if z[0]==ZONES[cmd]:x=hud.origin+z[1].get_center()*hud.ui_scale
					if not x.is_finite() or not Rect2(Vector2.ZERO,Vector2(vp.size)).has_point(x):
						fault+=1
						push_error("Missing or unreachable action "+cmd)
						break
					if k==2:
						e=InputEventMouseButton.new()
						e.button_index=MOUSE_BUTTON_LEFT
					else:
						e=InputEventScreenTouch.new()
						e.index=2
					e.position=x
				var initial:=tally
				e.pressed=true
				controls.feed(e)
				e.pressed=false
				controls.feed(e)
				if tally!=initial+1:fault+=1
			game.tick(.117)
		if not game.done or game.mistakes or game.score!=1 or controls.fingers.size()>0:fault+=1
		print(NAMES[k]," completed ",game.done," time %.2f"%game.clock," score ",game.score)
		hud.sample=null
		game.free()
	vp.free()
	print("Gondola inputs ",tally,", viewport changes ",transitions,", errors ",fault)
	quit(1 if fault>0 else 0)
