## Four keyed tones. Every tap has an equivalent number key; a handheld player
## can play the entire sequence without sound. Replaying preserves the prefix.
extends RefCounted

signal cue(name:String,volume:float,pitch:float)

const Parts=preload("res://jobs/bells_hardware.gd")
const AMBER=Parts.AMBER
const WHITE=Parts.WHITE
const RED=Parts.RED
const MINT=Parts.MINT
const STEEL=Parts.STEEL
const BLACK=Parts.BLACK
const DARK=Color("0c161a")
const REPLAY:="job_bell_play"
const KEY:="job_bell_"
const PITCH:=[.74,.90,1.099,1.353]
const SIGNALS:=["24314","32142"]
const GAPS:=[.65,.63,.82,.62,.57]

enum Mode {LISTEN, ANSWER, COMPLETE}

var done:=false
var total:=1
var stage:=0
var mistakes:=0
var score:=0
var reduced:=false

var _mode:=Mode.LISTEN
var _notes:=PackedInt32Array()
var _pulses:=PackedFloat32Array()
var _buttons:=PackedFloat32Array()
var _progress:=0
var _read:=-1
var _next:=0.
var _pulse_time:=0.
var _since:=-1.
var _elapsed:=0.
var _cursor:=0
var _replay_focus:=false
var _cursor_visible:=false
var _assist:=false
var _bad:=-1
var _wrong:=0.
var _early:=0.
var _release:=0.
var _pressed_replay:=0.
var _bounds:=Rect2()
var _plan:Dictionary
var _parts:Dictionary={}
var _first:=true

func setup(_city:int,side:int,start_stage:int=0)->void:
	stage=clampi(start_stage,0,total-1)
	score=0
	done=false
	mistakes=0
	_notes.clear()
	_pulses.resize(4)
	_pulses.fill(0.)
	_buttons.resize(4)
	_buttons.fill(0.)
	for digit in SIGNALS[clampi(side,0,1)]:
		_notes.append(int(digit)-1)
	_progress=0
	_cursor=0
	_cursor_visible=false
	_elapsed=0.
	_assist=false
	_first=true
	_release=0.
	_pressed_replay=0.
	_playback(.58)

func _playback(lead:float)->void:
	_mode=Mode.LISTEN
	_read=-1
	_next=lead
	_wrong=0.
	_bad=-1
	_early=0.
	_replay_focus=false
	_since=-1.
	_pulses.fill(0.)
	_pulse_time=0.

func _ready_to_answer()->void:
	_mode=Mode.ANSWER
	_since=-1.
	_early=0.
	_next=0.
	_replay_focus=false
	_first=false

func _strike(note:int,bad:=false)->void:
	_pulses[note]=1.
	_pulse_time=1.
	if _mode!=Mode.LISTEN:
		_buttons[note]=.18
		cue.emit("pad_deny" if bad else "pad_press",.78 if bad else .67,.92+note*.051)
	cue.emit("tone",.45 if bad else (.80 if _mode==Mode.LISTEN else .90),PITCH[note])

func tick(dt:float)->void:
	if dt<=0. or _notes.is_empty():return
	_elapsed+=dt
	if _since>=0.:_since+=dt
	_early=maxf(_early-dt,0.)
	_wrong=maxf(_wrong-dt,0.)
	_pressed_replay=maxf(_pressed_replay-dt,0.)
	_pulse_time=maxf(0.,_pulse_time-2.28*dt)
	for i in 4:
		_pulses[i]=maxf(0.,_pulses[i]-dt*2.24)
		_buttons[i]=maxf(0.,_buttons[i]-dt)
	if _mode==Mode.COMPLETE:
		_release=1. if reduced else minf(1.,_release+dt*2.42)
		return
	if _mode==Mode.ANSWER:return
	# Keep each audible cue on its own tick even at a very low frame rate.
	_next-=dt
	if _next>0.:return
	if _read+1>=_notes.size():
		_ready_to_answer()
		return
	_read+=1
	_strike(_notes[_read])
	_next=maxf(.40,_next+GAPS[_read])

func _press(note:int)->void:
	if _mode==Mode.LISTEN:
		if _read==_notes.size()-1 and _next<.32:
			_ready_to_answer()
		else:
			_early=.74
			return
	if _mode!=Mode.ANSWER:return
	_replay_focus=false
	_cursor=note
	if _notes[_progress]!=note:
		if _bad==note and _wrong>.48:return
		_bad=note
		mistakes+=1
		_wrong=.76
		_strike(note,true)
		if mistakes>=2:
			_assist=true
			_cursor=_notes[_progress]
		return
	_wrong=0.
	_bad=-1
	_previous_off()
	_strike(note)
	_progress+=1
	_since=0.
	if _assist and _progress<_notes.size():_cursor=_notes[_progress]
	if _progress==_notes.size():
		_mode=Mode.COMPLETE
		done=true
		score=1 if mistakes==0 else 0

func _previous_off()->void:
	# If a player enters the sequence quickly, leave older LEDs faintly lit.
	for i in 4:
		_pulses[i]=minf(.24,_pulses[i])

func _move(cmd:String)->void:
	_cursor_visible=true
	var columns:=int(_plan.get("cols",4))
	if cmd=="up":
		if _cursor>=columns:_cursor-=columns
		else:_replay_focus=true
	elif cmd=="down":
		if _replay_focus:_replay_focus=false
		elif _cursor+columns<4:_cursor+=columns
	else:
		_replay_focus=false
		_cursor=posmod(_cursor+(1 if cmd=="right" else -1),4)

func input(cmd:String)->void:
	if done or _notes.is_empty():return
	if cmd=="hint":
		_assist=true
		_wrong=0.
		_replay_focus=false
		_cursor=_notes[_progress]
		if _mode==Mode.ANSWER:_pulses.fill(0.)
		return
	if cmd in [REPLAY,"bell_play"] or (cmd=="ok" and _replay_focus):
		_pressed_replay=.18
		cue.emit("pad_press",.71,.91)
		if _mode==Mode.LISTEN and not _first:_ready_to_answer()
		else:_playback(.32)
		return
	if cmd in ["left","right","up","down"]:
		_move(cmd)
		return
	if cmd=="ok":
		_cursor_visible=true
		_press(_cursor)
		return
	var raw:=cmd.trim_prefix("job_").trim_prefix("bell_")
	if raw.length()==1 and raw in ["1","2","3","4"]:
		_cursor_visible=not cmd.contains("bell_")
		_press(raw.to_int()-1)

func pilot()->String:
	if _mode!=Mode.ANSWER or (_since>=0. and _since<.32):return ""
	return str(_notes[_progress]+1)

func instruction()->String:
	if done:return "门锁已开。"
	if _mode==Mode.LISTEN:
		if _early>0.:return "等五个信号放完再按。"
		return "记住亮键顺序。等信号放完再按。"
	if _wrong>0.:return "这个数字不对，从亮格接着按。"
	if _assist:return "跟着橙框按，速度不限。"
	if _replay_focus:return "确认后重听，保留已输入的数字。"
	return "照刚才的顺序按键，记不清可以重听。"

# A molded four-key unit with a glass strip, loudspeaker and sliding deadbolt.
# Every location is relative to the parent's safe-area rectangle.
func _layout(b:Rect2)->Dictionary:
	var wide:=(b.size.x>=735. and b.size.aspect()>1.29) or b.size.y<532.
	var max_w:=minf(b.size.x-4.,1250. if wide else 830.)
	var max_h:=minf(b.size.y-4.,645. if wide else 1030.)
	if wide:max_w=minf(max_w,max_h*2.70)
	else:max_h=minf(max_h,max_w*1.6)
	var body:=Rect2(b.get_center()-Vector2(max_w,max_h)*.5,Vector2(max_w,max_h))
	var margin:=clampf(max_w*.047,30.,60.)
	var inner:=body.grow(-margin)
	inner.position.y=body.position.y+27.
	inner.size.y=body.size.y-56.
	var head_h:=clampf(inner.size.y*(.38 if wide else .325),99. if wide else 119.,203.)
	var spacer:=clampf(max_h*.036,9.,22.)
	var head:=Rect2(inner.position,Vector2(inner.size.x,head_h))
	var bolt_h:=clampf(inner.size.y*.127,43.,66.)
	var bolt:=Rect2(inner.position.x,inner.end.y-bolt_h,inner.size.x,bolt_h)
	var bed:=Rect2(inner.position.x,head.end.y+spacer,inner.size.x,bolt.position.y-head.end.y-2.*spacer)
	var replay_w:=minf(177.,head.size.x*.17) if wide else minf(142.,head.size.x*.252)
	var screen:=Rect2(head.position,Vector2(head.size.x-replay_w-16.,head_h))
	var replay:=Rect2(screen.end.x+16.,head.position.y,replay_w,head_h)
	var key_area:=bed.grow(-7.)
	var cols:=4 if wide else 2
	var rows:=4/cols
	var gap:=clampf(body.size.x*.015,9.,16.)
	var keys:Array[Rect2]=[]
	var size:=(key_area.size-Vector2((cols-1)*gap,(rows-1)*gap))/Vector2(cols,rows)
	for i in 4:
		keys.append(Rect2(key_area.position+Vector2(i%cols,i/cols)*(size+Vector2(gap,gap)),size))
	return {"r":body,"head":head,"display":screen,"replay":replay,"bolt":bolt,"bed":bed,"cols":cols,"keys":keys}

func _body()->ArrayMesh:
	var m:=Parts.new()
	var r:Rect2=_plan.r
	m.casing(r)
	var edge:float=_plan.bed.position.x-r.position.x
	var scr:Rect2=_plan.display
	var replay:Rect2=_plan.replay
	var bolt:Rect2=_plan.bolt
	var upper:=r.position.y+35.
	var lower:=r.end.y-35.
	for x in [r.position.x+edge*.5+2.,r.end.x-edge*.5-2.]:
		m.line(Vector2(x,upper),Vector2(x,lower),Color("0e1a20"),2.1)
		m.line(Vector2(x+1.4,upper),Vector2(x+1.4,lower),Color("74868c"),1.3)
		for y in [_plan.bed.position.y+12.,_plan.bed.end.y-12.]:
			m.screw(Vector2(x,y),5.,.48)
	m.recess(scr,Color("091518"),Color("0c2122"))
	m.recess(replay)
	m.recess(_plan.bed,Color("152127"),Color("2c3439"))
	m.recess(bolt,Color("111b1d"),Color("1a2a2e"))
	# Glass upper edge and a faint reflection crossing the display.
	var face:=scr.grow(-6.)
	var a:=face.position
	var b:=face.end
	var h:=face.size.y
	var w:=face.size.x
	m.polygon([a,a+Vector2(w*.56,0.),a+Vector2(w*.22,h),a+Vector2(0.,h)],Color("b3e4e50b"))
	m.polygon([a+Vector2(w*.584,0.),a+Vector2(w*.632,0.),a+Vector2(w*.278,h),a+Vector2(w*.23,h)],Color("b3e4e506"))
	m.blend(Rect2(a,Vector2(w,8.)),Color("b4e6ed12"),Color("b4e6ed00"))
	var offset:=clampf(w*.041,12.,25.)
	var line_y:=a.y+clampf(h*.31,32.,47.)
	m.line(Vector2(a.x+offset,line_y),Vector2(b.x-offset,line_y),Color("456565"),1.)
	# Coarse LCD lines are milder than one display pixel after scaling.
	for j in int(h/5.):
		m.rect(Rect2(a.x,a.y+5.*j,w,1.),Color("030b0c20"))
	m.edge_ticks(Rect2(bolt.position.x+16.,r.position.y+12.,bolt.size.x-32.,r.size.y-24.),22)
	var span:float=bolt.size.x*.46
	var start:float=bolt.get_center().x-span*.5
	var well:=Rect2(start,bolt.position.y+8.,span,bolt.size.y-16.)
	m.recess(well,BLACK,Color("1c252a"))
	for dx in [-1.,1.]:
		var x:float=well.get_center().x+dx*(well.size.x*.5+17.)
		var y:=bolt.get_center().y
		m.screw(Vector2(x,y),5.,.3+dx*.59)
	var speaker:=Rect2(bolt.position.x+17.,bolt.position.y+7.,bolt.size.x*.21,bolt.size.y-14.)
	for j in 3:
		var n:=floori((speaker.size.x-8.)/9.)
		for i in n:
			m.bore(speaker.position+Vector2(5.+9.*i+.5*(j%2)*9.,(j+.5)*speaker.size.y/3.),2.3)
	return m.mesh()

func _cap(size:Vector2,down:bool,focused:bool,small:bool)->ArrayMesh:
	var m:=Parts.new()
	var box:=Rect2(Vector2.ZERO,size)
	var r:=box.grow(-5.)
	var lip:=clampf(r.size.y*.068,5.,10.)
	var drop:=lip*.62 if down else 0.
	r.size.y-=lip
	r.position.y+=drop
	m.plate(box,8.,Color("05090c"),Color("283338"))
	m.rim(box,8.,2.,Color("0a1014"),Color("687276"))
	m.plate(box.grow(-2.),6.,BLACK,Color("11171b"))
	m.plate(Rect2(r.position,Vector2(r.size.x,box.end.y-r.position.y-4.)),6.,Color("43535a"),Color("29353b"))
	var upper:=Color("6d8088") if small else Color("566870")
	var lower:=Color("354850") if small else Color("303e46")
	m.plate(r,6.,upper,lower)
	m.rim(r,6.,3.6,Color("aebbb9"),Color("263137"))
	m.rim(r.grow(-4.),3.,1.,Color("364146"),Color("6c787b"))
	m.plate(r.grow(-5.),3.,upper.darkened(.17),lower.darkened(.18))
	m.satin(r.grow(-10.),52,.56)
	if focused:m.rim(r,6.,2.6,AMBER,AMBER)
	var dx:=r.size.x*.5
	var line_y:=r.position.y+10.
	var slot:=Rect2(r.position.x+dx*.36,line_y,dx*1.28,6.5)
	m.recess(slot.grow(.8))
	return m.mesh()

func _draw_cap(ui,r:Rect2,down:bool,focused:bool,small:bool)->void:
	var key:=1+int(down)+int(focused)*2+int(small)*4
	if not _parts.has(key):_parts[key]=_cap(r.size,down,focused,small)
	ui.draw_mesh(_parts[key],null,Transform2D(0.,r.position))

static func _lamp(ui,center:Vector2,r:float,col:Color)->void:
	ui.dot(center.x,center.y+1.,r+2.,Color("081014"))
	ui.dot(center.x,center.y,r,col)
	ui.dot(center.x-.25*r,center.y-.4*r,r*.35,Color(WHITE,.46))

func _display(ui)->void:
	var face:Rect2=_plan.display.grow(-6.)
	var offset:=clampf(face.size.x*.041,12.,25.)
	var x:=face.position.x+offset
	var y:=face.position.y
	var right:=face.end.x-offset
	var h:=face.size.y
	var divide:=y+clampf(h*.31,32.,47.)
	var mid:=(y+divide)*.5
	var hot:=_mode==Mode.LISTEN
	var col:=RED if _wrong>0. else (AMBER if hot else MINT)
	var label:="已解锁" if done else ("接收信号" if hot else ("按键有误" if _wrong>0. else "等待复现"))
	var size:=20 if face.size.x<570. else 22
	var gap:=6.
	for i in 7:
		var energy:=.5+.5*sin(i*2.31-(_elapsed*24. if not reduced else .5))
		var v:=4. if not hot else 5.+(4.+_pulse_time*13.)*energy
		ui.box(Rect2(x+i*gap,mid-v*.5,3.,v),col)
	ui.txt(label,x+50.,mid,size,col,-1,face.size.x*.45)
	ui.txt("%02d   /   05"%(5 if done else (_read+1 if hot else _progress)),right,mid,size,col,1,face.size.x*.31)
	var ink_top:=divide
	var ink_h:=face.end.y-ink_top
	var width:=(right-x)/5.
	var py:=ink_top+ink_h*.45
	var line_y:=ink_top+ink_h*.81
	for i in 5:
		var px:=x+(i+.5)*width
		var filled:=i<_progress
		var here:=i==(_read if hot else _progress)
		var show:=filled or (hot and i<=_read) or (_assist and here)
		var tint:=MINT if filled or done else (RED if _wrong>0. and here else AMBER)
		if hot and i==_read:tint=AMBER
		if i<4:
			ui.line(px+width*.5,ink_top+ink_h*.18,px+width*.5,ink_top+ink_h*.79,Color("244045"))
		if here:
			ui.box(Rect2(px-width*.46,ink_top+3.,width*.92,ink_h*.9),Color(tint,.094))
		var px_size:=roundi(clampf(minf(ink_h*.57,width*.71),23.,61.))
		if show:
			var num:=str(_notes[i]+1)
			ui.txt(num,px,py,px_size,tint if here or filled else Color(tint,.62),0,width*.81)
		elif not hot:
			# Retain the pulse shape to help the hearing-impaired. The
			# stepped marks engraved into each physical key match this trace.
			_steps(ui,Vector2(px,py),_notes[i]+1,minf(width*.15,11.),Color("88adb1"))
		else:
			ui.dot(px,py,2.7,Color("335556"))
		var active:=filled or here
		ui.box(Rect2(px-width*.32,line_y,width*.64,3. if active else 2.),tint if active else Color("335556"))

static func _steps(ui,center:Vector2,n:int,unit:float,col:Color)->void:
	for i in n:
		var height:=unit*(.94+.55*i)
		var px:=center.x+unit*(i-(n-1)*.5)
		ui.box(Rect2(px-unit*.3,center.y+unit*1.28-height,unit*.6,height),col,1.4)

func _replay(ui)->void:
	var r:Rect2=_plan.replay
	var over:bool=not done and ui.zone(REPLAY,r)
	var down:=not reduced and _pressed_replay>0.
	var focused:=over or (_replay_focus and _cursor_visible)
	_draw_cap(ui,r,down,focused,true)
	var center:=r.get_center()+Vector2(0.,4. if down else 0.)
	var size:=minf(r.size.x,r.size.y)*.13
	var icon_center:=center-Vector2(0,size*.48)
	var col:=AMBER if focused else WHITE
	if _mode==Mode.LISTEN and not _first:
		ui.box(Rect2(icon_center-Vector2.ONE*size*.82,Vector2.ONE*size*1.64),col,2.)
	else:
		ui.draw_arc(icon_center,size,-PI*1.15,PI*.55,24,col,3.3,true)
		var tip:=icon_center+Vector2.from_angle(-PI*1.15)*size
		ui.draw_colored_polygon([tip+Vector2(-.39,-.55)*size,tip+Vector2(.57,-.26)*size,tip+Vector2(.08,.37)*size],col)
	var text:="停止" if _mode==Mode.LISTEN and not _first else "重听"
	ui.txt(text,center.x,center.y+size*1.55,21,col,0,r.size.x-18.)
	ui.box(Rect2(r.position.x+r.size.x*.20,r.position.y+(19. if down else 15.),r.size.x*.60,6.),Color("63757a") if not focused else AMBER)

func _pad(ui,i:int)->void:
	var r:Rect2=_plan.keys[i]
	var over:bool=not done and ui.zone(KEY+str(i+1),r)
	var suggest:=_assist and _mode==Mode.ANSWER and _notes[_progress]==i
	var active:=_cursor_visible and not _replay_focus and _cursor==i
	var down:=not reduced and _buttons[i]>.045
	var bad:=_bad==i and _wrong>0.
	var level:=_pulses[i]
	var signal_on:=level>.16
	var tint:=RED if bad else (MINT if done or _mode==Mode.ANSWER else AMBER)
	var focus:=not done and (suggest or ((over or active) and not _assist))
	_draw_cap(ui,r,down,focus,false)
	var drop:=clampf((r.size.y-10.)*.068,5.,10.)*.62 if down else 0.
	var midpoint:=r.get_center()+Vector2(0.,drop)
	var slot:=Rect2(midpoint.x-r.size.x*.28,r.position.y+15.+drop,r.size.x*.56,6.)
	ui.box(slot,tint if signal_on or done or bad else (AMBER if suggest else Color("172126")),1.)
	if signal_on or bad:
		ui.box(slot.grow(4.),Color(tint,.28*level),3.)
		ui.box(slot.grow(8.),Color(tint,.15*level),5.)
		ui.box(Rect2(slot.position+Vector2(1,1),Vector2(slot.size.x-2,1.6)),Color(WHITE,.82))
		ui.box(r.grow(-10.),Color(tint,.16*level),4.)
	if _assist and active and not suggest:
		ui.draw_rect(r.grow(-4.),Color(WHITE,.68),false,2.)
	if suggest:
		var blink:=1. if reduced else .78+.22*sin(_elapsed*7.)
		ui.draw_rect(r.grow(-4.),Color(AMBER,blink),false,4.)
	var p:=midpoint.y-4.
	var px:=roundi(clampf(r.size.y*.37,30.,76.))
	var shade:=tint if signal_on or done or bad else (AMBER if focus else WHITE)
	ui.txt(str(i+1),midpoint.x,p,px,shade,0,r.size.x*.56,1)
	var step_size:=clampf(r.size.y*.055,6.,10.)
	_steps(ui,midpoint+Vector2(0.,r.size.y*.215),i+1,step_size,shade if signal_on or done else Color("a5b4b6"))

func _deadbolt(ui)->void:
	var r:Rect2=_plan.bolt
	var a:=smoothstep(.0,.85,_release)
	var span:=r.size.x*.46
	var mid:=r.get_center()
	var well:=Rect2(mid.x-span*.5,mid.y-r.size.y*.5+8.,span,r.size.y-16.)
	# Sliding steel bolt uncovers the open channel at right.
	var travel:=well.size.x*.33
	var cover:=well.grow(-4.)
	var lag:=clampf(cover.size.y*.8,9.,22.)
	var latch:=Rect2(cover.end.x-lag,cover.position.y,lag,cover.size.y)
	ui.box(cover,BLACK)
	var head:=cover.end.x-lag*.61-a*travel
	var metal:=Rect2(cover.position.x,cover.position.y,head-cover.position.x,cover.size.y)
	ui.blend(metal,Color("879695"),Color("374750"))
	ui.box(Rect2(metal.position.x,metal.position.y+metal.size.y*.18,metal.size.x,2.1),Color("b6c1bd"))
	for j in 4:
		ui.line(head-9.-j*5.,metal.position.y+1.,head-9.-j*5.,metal.end.y-1.,Color("24363b"),2.)
	ui.box(latch,Color("1d272d"),2.)
	ui.blend(latch.grow(-2.),Color("7e8c8e"),Color("294046"))
	if a>.16:
		var light:=Rect2(head+3.,cover.position.y+2.,maxf(.1,latch.position.x-head-7.),cover.size.y-4.)
		ui.blend(light,Color(MINT,.82*a),Color(MINT,.27*a))
	var status:="已开" if done else "闭锁"
	var col:=MINT if done else AMBER
	var cx:=r.end.x-r.size.x*.116
	_lamp(ui,Vector2(cx-27.,mid.y),5.5,col)
	ui.txt(status,cx-13.,mid.y,19,col,-1,56.)

func paint(ui,b:Rect2)->void:
	if b.size.x<100. or b.size.y<160. or _notes.is_empty():return
	if _bounds!=b:
		_bounds=b
		_parts.clear()
		_plan=_layout(b)
		_parts[0]=_body()
	ui.draw_mesh(_parts[0],null)
	_display(ui)
	_replay(ui)
	for i in 4:_pad(ui,i)
	_deadbolt(ui)

# Only accepted notes survive. On a partial prefix the full reference
# plays again, then input resumes at the first missing note.
func save_code()->int:return _progress
func resume_code(prefix:int)->void:
	_progress=clampi(prefix,0,_notes.size())
	if _progress==_notes.size():
		_mode=Mode.COMPLETE
		done=true
		_release=1.
	elif _progress>0:
		_cursor=_notes[_progress]
		_playback(.36)
