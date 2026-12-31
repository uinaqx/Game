## Weapon selection stays with the player who interacted. Ground swaps use
## live simulation time, the rack borrows the director's paused overlay.
extends RefCounted
const Kit=preload("res://combat/loadout.gd")
const Arsenal=preload("res://combat/arsenal.gd")
const H=preload("res://ui/console.gd")
const LABEL:={"rifle":"中距离点射","sniper":"六倍镜 · 栓动","shotgun":"近身破盾","smg":"移动扫射","lmg":"持续压制"}
const NONE:=-100000
const ACT:="confirm"
var first:=false
var second:=false
var choices:Array=[]
var pair:Array=[]
var index:=0
var focus:=""
var _press:=NONE
var _holding:=.0
var _message:=""
var _held:=[NONE,NONE]
var _meter:=[.0,.0]
var _tip:=["",""]
var _expires:=[.0,.0]
var _rack:=""
var _tilted:=false
var _stock_spent:=false
var _carry:=""

func _start(g,who:bool,stock:Array)->void:
	second=who
	index=0
	pair=[]
	choices=stock.duplicate()
	focus="item0"
	_message=""
	_tilted=false
	if not first:
		var rack:Dictionary=g.drops.near(second)
		_rack=str(rack.get("id",""))
		_stock_spent=rack.get("used",false)
		var sim=_sim(g)
		_carry=sim.ally.hand if second else sim.player.hand
	g.push("locker")

func open_first(g)->void:
	if g.mode!="walk" or g.run.armed:return
	first=true
	_start(g,false,Kit.PRIMARY)

func open_rack(g,who:int,stock:Array)->void:
	if g.mode not in ["walk","fight","passage"] or stock.size()!=2:return
	if stock[0] not in Kit.PRIMARY or stock[1] not in Kit.PRIMARY:return
	first=false
	_start(g,who==1,stock)

func _sim(g):
	if is_instance_valid(g.passage):return g.passage.arms.sim
	return g.fight.sim

func _slots(g)->Array:
	return Kit.slots(_sim(g),second)

func _supply_only(g)->bool:
	return not first and (_stock_spent or _carry not in Kit.PRIMARY or choices[index] in _slots(g))

func _task(g,p2:bool)->bool:
	if g.mode not in ["walk","fight","passage"] or g.transfer.active:return true
	if g.mode=="passage":return g.prompt()!="" or p2
	if not is_instance_valid(g.fight) or g.fight.is_range:return true
	var sim=g.fight.sim
	if not sim.weapons_ready or sim.lost:return true
	if p2:
		return not g.duo.active or g.mode!="fight" or not g.fight.is_operation or sim.ally.down or sim.partner.waiting or sim.partner.can_operate(sim) or sim.partner.can_revive(sim)
	if g.fight.is_operation and (sim.confirmed or sim.rescue_time>.0):return true
	return g.prompt()!=""

func _near(g,p2:bool)->Dictionary:
	if g.get("drops")==null or not g.drops.active():return {}
	var candidate:Dictionary=g.drops.near(p2)
	if candidate.is_empty() or _task(g,p2):return {}
	return candidate

func _stop(g,p2:bool)->void:
	var i:=int(p2)
	if _held[i]!=NONE:g.drops.hold(.0,p2,false)
	_held[i]=NONE
	_meter[i]=.0

func _release(g)->void:
	if _press!=NONE and not first:g.drops.hold(.0,second,false,index)
	_press=NONE
	_holding=.0

func cancel_holds(g)->void:
	_stop(g,false)
	_stop(g,true)
	_release(g)

func ground(g,p2:bool,token:int,down:bool)->bool:
	var i:=int(p2)
	if not down:
		if _held[i]!=token:return false
		_stop(g,p2)
		return true
	if _held[i]!=NONE:return true
	var target:=_near(g,p2)
	if target.is_empty():return false
	_tip[i]=""
	if target.host:
		open_rack(g,i,target.options)
	else:
		_held[i]=token
		# Pin the object on the input edge, before either player moves.
		_step_ground(g,p2,.0)
	return true

func _step_ground(g,p2:bool,dt:float)->void:
	var i:=int(p2)
	if _held[i]==NONE:return
	if _task(g,p2):
		_stop(g,p2)
		return
	var state:Dictionary=g.drops.hold(dt,p2,true)
	_meter[i]=float(state.get("progress",.0))
	if state.get("done",false):
		_tip[i]=str(state.get("msg",""))
		if _tip[i].ends_with("选要换下的枪"):_tip[i]="先切到要换下的主武器"
		_expires[i]=g.clock+1.35
		_stop(g,p2)

func tick(g,dt:float)->void:
	if g.mode=="locker":
		if first:return
		if (second and not g.duo.active) or str(g.drops.near(second).get("id",""))!=_rack:
			_exit(g)
			return
		if _press==NONE:return
		var state:Dictionary=g.drops.hold(dt,second,true,index)
		_holding=float(state.get("progress",.0))
		if state.get("done",false):
			_message=str(state.get("msg",""))
			_release(g)
			if state.get("ok",false):
				_tip[int(second)]=_message
				_expires[int(second)]=g.clock+1.3
				_exit(g)
		return
	_step_ground(g,false,dt)
	_step_ground(g,true,dt)

func _exit(g)->void:
	_release(g)
	g.pop()

func _undo(g)->void:
	if first and not pair.is_empty():
		focus="item"+str(choices.find(pair.pop_back()))
		_message=""
	else:_exit(g)

func _toggle(g,n:int)->void:
	if n<0 or n>=choices.size():return
	focus="item"+str(n)
	index=n
	_message=""
	if first:
		var gun:String=choices[n]
		if gun in pair:pair.erase(gun)
		elif pair.size()>=2:_message="已选两把，点一下要放回的枪。"
		else:
			pair.append(gun)
			if pair.size()==2:focus=ACT
			else:focus="item"+str(posmod(n+1,choices.size()))
	g._cue("ui",.58)

func _commit(g)->void:
	if pair.size()!=2 or pair[0]==pair[1]:
		_message="还差一把主武器" if pair.size()==1 else "先选两把主武器"
		return
	var result:=pair.duplicate()
	_exit(g)
	g.accept_pair(result)

func handle(g,id:String,token:=NONE)->void:
	if g.mode!="locker":return
	if id in ["back","undo"]:
		if _press!=NONE:_release(g)
		elif id=="undo":_undo(g)
		else:_exit(g)
		return
	if _press!=NONE:return
	if id.begins_with("item"):
		_toggle(g,int(id.trim_prefix("item")))
	elif id=="swap" and first and pair.size()==2:
		pair.reverse()
		g._cue("ui",.54)
	elif id=="refill" and not first:
		_message=str(g.drops.refill(second,index))
	elif id==ACT:
		if first:_commit(g)
		elif _supply_only(g):_message=str(g.drops.refill(second,index))
		elif token!=NONE:
			_press=token
			_message=""
			_holding=.0

func _up(g,token:int)->void:
	if _press!=token:return
	# A short press supplies ammunition, never exchanges a carried weapon.
	_release(g)
	_message=str(g.drops.refill(second,index))

func _move(g,delta:int)->void:
	if _press!=NONE:return
	var options:=[]
	for i in choices.size():options.append("item"+str(i))
	if first and pair.size()==2:options.append("swap")
	if first:options.append(ACT)
	focus=options[posmod(options.find(focus)+delta,options.size())]
	if focus.begins_with("item"):index=int(focus.trim_prefix("item"))
	_message=""
	g._cue("ui",.4)

func pad_input(g,e:InputEvent)->void:
	if e is InputEventJoypadMotion:
		if e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			if absf(e.axis_value)<.28:_tilted=false
			elif absf(e.axis_value)>.68 and not _tilted:
				_tilted=true
				_move(g,1 if e.axis_value>0. else -1)
	elif e is InputEventJoypadButton:
		var b:int=e.button_index
		if not e.pressed:
			_up(g,-100-b)
			return
		match b:
			JOY_BUTTON_B:handle(g,"undo")
			JOY_BUTTON_X:handle(g,"swap" if first else "refill")
			JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_LEFT:_move(g,-1)
			JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_RIGHT:_move(g,1)
			JOY_BUTTON_A:handle(g,focus if first or focus=="refill" else ACT,-100-b)

func feed(g,e:InputEvent)->void:
	if second:
		# Local player two owns this rack. Allow escape if a device vanishes.
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:handle(g,"back")
		return
	if e is InputEventJoypadMotion or e is InputEventJoypadButton:
		g.hud.selected=""
		g.controls.pad=true
		g.controls.pad_id=e.device
		pad_input(g,e)
		return
	if e is InputEventKey:
		g.hud.selected=""
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if not e.pressed:
			_up(g,k)
			return
		if e.echo or e.alt_pressed or e.meta_pressed:return
		g.controls.pad=false
		match k:
			KEY_ESCAPE:handle(g,"undo")
			KEY_LEFT,KEY_UP,KEY_W,KEY_A:_move(g,-1)
			KEY_RIGHT,KEY_DOWN,KEY_S,KEY_D:_move(g,1)
			KEY_X:handle(g,"swap" if first else "refill")
			KEY_F,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				handle(g,focus if first or (focus=="refill" and k!=KEY_F) else ACT,k)
			_:
				var n:=k-KEY_1 if k>=KEY_1 and k<=KEY_5 else k-KEY_KP_1
				if n>=0 and n<choices.size():_toggle(g,n)
		return
	if e is InputEventMouseMotion:
		g.hud.hover(g.hud.to_local_ui(e.position))
		if _press==-5 and g.hud.selected!=ACT:_release(g)
		return
	if e is InputEventScreenDrag:
		if _press==-40-e.index and g.hud.hit(g.hud.to_local_ui(e.position))!=ACT:_release(g)
		return
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		var touch:=e is InputEventScreenTouch
		if not touch and e.button_index!=MOUSE_BUTTON_LEFT:
			if e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:handle(g,"undo")
			return
		var token:int=-40-e.index if touch else -5
		if not e.pressed or (touch and e.canceled):
			if touch and e.canceled and _press==token:_release(g)
			else:_up(g,token)
			return
		g.controls.touch=touch
		g.controls.pad=false
		handle(g,g.hud.hit(g.hud.to_local_ui(e.position)),token)

func _row(ui,rect:Rect2,n:int)->void:
	var hand:String=choices[n]
	var at:=rect.position
	var end:=rect.end
	var y:=rect.get_center().y
	var id:="item"+str(n)
	var active:bool=ui.zone(id,rect) or (ui.selected=="" and focus==id)
	var chosen:=pair.has(hand) if first else index==n
	var ink:Color=H.WHITE if active or chosen else H.TEXT
	if active or chosen:
		ui.blend(rect,Color(H.WHITE,.118 if active else .054),Color(H.WHITE,.0),false)
		ui.line(at.x,at.y+4.,at.x,end.y-4.,H.VERMILION if active else H.MOSS,3.)
	ui.line(at.x,end.y,end.x,end.y,H.RULE)
	if first:ui.mono("0%d"%(1+n),at.x+16.,y,15,H.MOSS)
	var gw:=minf(rect.size.x*.25,139.)
	var margin:=51. if first else 23.
	var glyph:=Vector2(at.x+margin+gw*.5,y+3.)
	ui._arms.glyph(ui,hand,glyph+Vector2(2.,2.),gw,Color(H.DARK,.76))
	ui._arms.glyph(ui,hand,glyph,gw,ink)
	var x:=at.x+margin+gw+23.
	var span:=end.x-x-78.
	ui.txt(ui._arms.gun_name(hand),x,y-13.,21,ink,-1,span,1)
	var rounds:int=Arsenal.MAG_SIZE[hand]
	var desc:String="%d 发   /   %d m   /   %s"%[rounds,Arsenal.GUNS[hand].reach,LABEL[hand]]
	ui.txt(desc,x,y+14.,16,H.TEXT,-1,span,0,true)
	if chosen:
		if first:
			ui.txt("主武器",end.x-47.,y-13.,15,H.MOSS,0)
			ui.mono("%d"%(pair.find(hand)+3),end.x-47.,y+12.,23,H.WHITE,0)
		else:ui.icon("check",end.x-37.,y,24.,H.MOSS)
	elif active:ui.icon("next",end.x-37.,y,22.,H.WHITE)

func _slot(ui,rect:Rect2,n:int)->void:
	var y:=rect.get_center().y
	var x:=rect.position.x
	var hand:String=pair[n] if n<pair.size() else ""
	ui.mono("%d"%(n+3),x+14.,y,22,H.MOSS,0)
	ui.line(x+37.,y-11.,x+37.,y+11.,H.RULE)
	var col:=H.WHITE if hand!="" else H.QUIET
	var gw:=minf(72.,rect.size.x*.25)
	if hand!="":ui._arms.glyph(ui,hand,Vector2(x+54.+gw*.5,y+1.),gw,col)
	else:
		for j in 5:
			var pos:=x+54.+gw*.2*j
			ui.line(pos,y,pos+gw*.106,y,H.RULE,2.)
	var name:String="待选择" if hand=="" else ui._arms.gun_name(hand)
	var px:=x+gw+67.
	ui.txt(name,px,y,18,col,-1,rect.end.x-px-5.)

func _button(ui,id:String,label:String,r:Rect2,primary:bool)->void:
	var lit:bool=ui.zone(id,r,primary) or (ui.selected=="" and id==focus)
	var at:=r.get_center()
	if primary:
		ui.slat(r,H.WHITE if lit else H.MOSS if not first or pair.size()==2 else Color(H.TEXT,.2),9.)
		if _holding>.0:ui.progress(Vector2(r.position.x+10.,r.end.y-6.),r.size.x-20.,_holding,H.OXBLOOD,4.)
		ui.txt(label,at.x,at.y,20,H.DARK if lit or not first or pair.size()==2 else H.WHITE,0,r.size.x-20.)
	else:
		ui.txt(label,at.x,at.y,18,H.WHITE if lit else H.TEXT,0,r.size.x-9.)
		if lit:ui.line(r.position.x+8.,r.end.y-4.,r.end.x-8.,r.end.y-4.,H.VERMILION,2.)

func _supply(ui,box:Rect2,only_ammo:bool,key:String)->void:
	# Use the same top-to-bottom comparison as a drop in the field.
	# A second visit (or a gun we already own) can only refill.
	var hand:String=choices[index]
	var width:=box.size.x
	var center:=box.get_center()
	var h:=minf(171.,box.size.y-60.)
	var y:=center.y-21.
	var note:=""
	if only_ammo:
		ui._arms.emblem(ui,hand,Vector2(center.x,y-16.),minf(158.,width*.48),H.WHITE)
		ui.txt(ui._arms.gun_name(hand),center.x,y+30.,21,H.WHITE,0,width,2)
		if _stock_spent:note="这里已经换过枪了，还能补充弹药。"
		elif _carry not in Kit.PRIMARY:note="先离开武器仓，切到要换下的主武器。"
		else:note="这把枪已经带着了，可以补满弹药。"
	else:
		ui._arms.comparison(ui,Rect2(box.position.x,y-h*.5,width,h),hand,_carry,_holding,key)
		note="换下的枪留在这里。"
	if _message!="":note=_message
	ui.txt(note,center.x,y+h*.5+29.,17,H.AMBER if _message!="" else H.TEXT,0,width,1,true)

func paint(ui)->void:
	var g=ui.g
	var tall:bool=ui.tall
	var pad:bool=second or ui.pad
	var touch:bool=ui.mobile and not pad
	var width:=minf(1060.,ui.w-(64. if tall else 112.))
	var height:=minf(ui.h-(66. if tall else 62.),866. if tall else 596.)
	var left:float=(ui.w-width)*.5
	var top:float=(ui.h-height)*.5
	var right:=left+width
	var bottom:=top+height
	ui._curtain(false)
	var tag:="LOADOUT" if first else "SUPPLY"
	ui.line(left,top+6.,left+21.,top+6.,H.VERMILION,3.)
	ui.mono(tag,left+34.,top+6.,15,H.MOSS)
	ui.txt("选两把主武器" if first else ("邵宁" if second else "周恪")+"的武器仓",left,top+53.,32 if tall else 36,H.WHITE,-1,width-102.)
	ui.ring_icon("back","close",right-22.,top+33.,60.)
	var base:=top+103.
	var list_px:=width if tall else width*.55
	var step:=minf(92. if tall else 97.,(height-(393. if tall else 103.))/5.)
	var list_start:=base if first else base+step*.5
	var line_height:=step if first else step*1.32
	ui.line(left,list_start,left+list_px,list_start,H.RULE)
	for i in choices.size():
		_row(ui,Rect2(left,list_start+i*line_height,list_px,line_height),i)
	var x:=left if tall else left+list_px+minf(66.,width*.06)
	var info_w:=right-x
	var y:=base+5.*step+14. if tall else base
	if not tall:ui.line(x,y,right,y,H.RULE)
	var control:="A" if pad else "" if touch else "F"
	var supply:=_supply_only(g)
	if not first:
		var y_extra:=list_start+line_height*choices.size()+31.
		ui.txt("每人只能换一把，弹药可单独补满。",left,y_extra,17,H.TEXT,-1,list_px,1,true)
		if tall:y=y_extra+19.
		_supply(ui,Rect2(x,y,info_w,bottom-y-105.),supply,control)
	else:
		if not tall:
			ui.txt("携行装备",x,y+28.,17,H.MOSS)
			ui.txt("按选择顺序装入",right,y+28.,17,H.TEXT,1,info_w*.58)
			y+=59.
		var row_h:=56. if tall else 64.
		for i in 2:
			_slot(ui,Rect2(x+(info_w*.5*i if tall else 0.),y+(row_h*i if not tall else 0.),info_w*.5 if tall else info_w,row_h),i)
		y+=row_h*(1. if tall else 2.)
		ui.line(x,y,right,y,H.RULE)
		ui.icon("lock",x+9.,y+26.,17.,H.MOSS)
		ui.txt("战术刀    消音手枪" if pad or touch else "V  战术刀     2  消音手枪",x+28.,y+26.,17,H.TEXT,-1,info_w-110.)
		ui.txt("常备",right,y+26.,16,H.MOSS,1)
		var note:="离开后，只能用路上找到的枪替换。"
		if pair.size()==1:note="还差一把主武器"
		elif pair.size()==2:note="确认后，途中只能靠缴获或武器仓换枪。"
		if _message!="":note=_message
		ui.vert(note,x,y+(62. if tall else 79.),info_w,19,25.,H.AMBER if _message!="" else H.WHITE,2)
	var keyline:=""
	if first:keyline="十字键选择    A 确认    B 撤回" if pad else "再点一次即可放回" if touch else "方向键选择    Enter 确认    Esc 撤回"
	elif supply:keyline="点按补满弹药" if touch else "左右选择    "+control+" 补弹    "+("B" if pad else "Esc")+" 返回"
	else:keyline="点按补满弹药，长按换枪" if touch else "左右选择    短按 "+control+" 补弹    长按 "+control+" 换枪"
	ui.txt(keyline,x,bottom-83.,16,H.TEXT,-1,info_w,1,true)
	var minor:=info_w*.34
	var small:="对调顺序" if first else "补满弹药"
	if first and pair.size()!=2:small="撤回" if not pair.is_empty() else "返回"
	var side:="swap" if first and pair.size()==2 else "undo" if first else "refill"
	if supply:
		small="返回"
		side="back"
	_button(ui,side,small,Rect2(x,bottom-57.,minor,57.),false)
	var main:="确认带走" if first else "补满弹药" if supply else "长按换枪"
	if _holding>.0:main="更换中"
	_button(ui,ACT,main,Rect2(x+minor+10.,bottom-57.,info_w-minor-10.,57.),true)

func paint_pickup(ui,p2:=false,duo:=false)->void:
	var g=ui.g
	var i:=int(p2)
	var msg:bool=_tip[i]!="" and g.clock<_expires[i]
	var item:=_near(g,p2)
	if item.is_empty() and (not msg or _task(g,p2)):return
	var touch:bool=ui.mobile and not ui.pad
	var key:="A" if p2 or ui.pad else "" if touch else "F"
	var note:String=_tip[i] if msg else ""
	var gun:=""
	var can_hold:=false
	if not msg:
		if item.host:
			note="武器仓  ·  补弹" if item.used else "武器仓  ·  补弹与换枪"
		else:
			gun=item.hand
			var sim=_sim(g)
			var current:String=sim.ally.hand if p2 else sim.player.hand
			if current not in Kit.PRIMARY:note="先切到主武器"
			elif gun not in Kit.slots(sim,p2):
				ui._arms.exchange(ui,gun,current,_meter[i],true,duo,p2)
				return
			elif item.ammo<=0:note="空弹匣"
			else:
				note="长按补充弹药"
				can_hold=true
	var r:Rect2=ui._arms.pickup_rect(ui,false,duo)
	if not item.is_empty() and not duo:ui.zone("take_drop",r)
	ui._panels.append(r)
	ui._shade_at(r.grow(9.),.72)
	var mid:=r.get_center()
	var scale:=r.size.x/226.
	var left:=r.position.x+12.*scale
	var right:=r.end.x-12.*scale
	if msg:
		ui.txt(note,mid.x,mid.y,18,H.WHITE,0,right-left,3)
		return
	if item.host or can_hold:
		ui.stroke(left+12.,mid.y,13.,Color(H.WHITE,.72),1.7)
		if _meter[i]>.0:ui.arc(left+12.,mid.y,16.,_meter[i],H.MOSS,3.)
		if key=="":ui.icon("ammo",left+12.,mid.y,18.,H.WHITE)
		else:ui.mono(key,left+12.,mid.y,16,H.WHITE,0)
		left+=36.
	if item.host:
		ui.txt(note,left,mid.y,18,H.WHITE,-1,right-left,3)
	else:
		ui._arms.emblem(ui,gun,Vector2(left+34.*scale,mid.y),68.*scale,H.MOSS)
		left+=80.*scale
		ui.txt(ui._arms.gun_name(gun),left,mid.y-11.,18,H.WHITE,-1,right-left,3)
		ui.txt(note,left,mid.y+11.,16,H.TEXT,-1,right-left,2)
