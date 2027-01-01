extends "res://ui/menu.gd"
const TOOLS={"attack":"攻击","heavy":"重击","guard":"格挡","dodge":"闪避","special":"特殊","ultimate":"终结","switch":"切换","target":"目标","aim":"瞄准","reload":"换弹","sprint":"疾跑","jump":"跳跃","center":"回正","shoulder":"换肩"}
const BADGES={"attack":"attack","heavy":"heavy","guard":"guard","dodge":"dodge","special":"skill","ultimate":"ultimate","switch":"switch","target":"target","aim":"aim","reload":"reload","sprint":"run","jump":"jump","center":"target","shoulder":"user"}
const KMAP={"attack":"J","heavy":"K","guard":"L","dodge":"空格","special":"E","ultimate":"Q","switch":"X","target":"T","aim":"RMB","reload":"R","sprint":"Shift","jump":"空格","center":"Home","shoulder":"C"}
const PMAP={"attack":"RB","heavy":"X","guard":"LB","dodge":"B","special":"Y","ultimate":"↑","switch":"←","target":"→","aim":"LT","reload":"A","sprint":"RB","jump":"A","center":"RS","shoulder":"LS"}

const Sights=preload("res://ui/sights.gd")
var _sights:=Sights.new()
var _optic_box:=Rect2()
var _arms:=preload("res://ui/arms_display.gd").new()
var _panels:Array[Rect2]=[]
var _meters:=preload("res://ui/combat_meters.gd").new()
var _vignette_tex:ImageTexture

func _low_hp_vignette()->ImageTexture:
	if _vignette_tex:return _vignette_tex
	var img:=Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
	var c_in:=Color("ff3b2f")
	var c_out:=Color("b80e0a")
	for j in 64:
		var v:float=float(j)/31.5-1.
		for i in 64:
			var u:float=float(i)/31.5-1.
			var d:=sqrt(u*u+v*v)
			var edge:=maxf(absf(u),absf(v))
			var r:=maxf(d*.86,edge)
			var glow:=smoothstep(.54,1.02,r)
			var corner:=smoothstep(.92,1.38,d)*.35
			var a:=clampf(glow+corner*(1.-glow*.5),.0,1.)
			var col:=c_in.lerp(c_out,smoothstep(.58,1.05,r))
			img.set_pixel(i,j,Color(col.r,col.g,col.b,a))
	_vignette_tex=ImageTexture.create_from_image(img)
	return _vignette_tex

func _low_hp_state(unit:Dictionary,sim)->Dictionary:
	if unit.is_empty() or unit.hp<=.0 or unit.get("down",false) or sim.lost or sim.won or sim.get("_ending")==true:
		return {}
	var life:=clampf(float(unit.hp)/maxf(1.,float(unit.max_hp)),.0,1.)
	if life>=.38:return {}
	var severity:=clampf((.38-life)/.28,.28,1.)
	var steady:bool=g.shelf.prefs.reduced
	var beat:=.68 if steady else (.76+.24*(.5+.5*sin(clock*(4.2+2.6*severity))))
	var recover_mul:=.74 if sim.recovering else 1.
	var alpha:=clampf(lerpf(.42,.82,severity)*beat*recover_mul,.24,.52 if steady else .84)
	return {"beat":beat,"alpha":alpha,"severity":severity}

func _low_hp_glow(unit:Dictionary,sim)->void:
	var st:=_low_hp_state(unit,sim)
	if st.is_empty():return
	draw_texture_rect(_low_hp_vignette(),frame,false,Color(1.,1.,1.,st.alpha))

func _low_hp_banner(unit:Dictionary,sim,split_view:bool=false)->void:
	var st:=_low_hp_state(unit,sim)
	if st.is_empty():return
	var msg:="你受伤了，快找掩体隐蔽"
	var px:int=21 if g.shelf.prefs.large else (18 if split_view else 20)
	var cy:=34.
	var infiltrating:bool=g.fight!=null and g.fight.infiltrating
	if split_view:cy=96.
	elif tall:cy=166. if infiltrating else 120.
	elif infiltrating:cy=108.
	var beat:float=st.beat
	var span:=minf(w-64.,measure(msg,px)+74.)
	var bar:=Rect2(w*.5-span*.5,cy-20.,span,40.)
	_shade_at(bar,.72)
	draw_rect(bar,Color("991612",.34*beat))
	var accent:=Color("ff5c4d",.85+.15*beat)
	line(bar.position.x,bar.position.y+2.,bar.position.x,bar.end.y-2.,accent,3.)
	line(bar.end.x,bar.position.y+2.,bar.end.x,bar.end.y-2.,accent,3.)
	_glyph("heart",bar.position.x+22.,cy,20.,accent)
	txt(msg,bar.position.x+42.,cy,px,WHITE,-1,span-54.,3)
	_panels.append(bar)

func _brief()->void:
	var id:String=g.job_id
	var trial:bool=id=="roofs" and g.training and not g.screening
	var wide:=id in ["skiff","gondola","roofs","overwatch"]
	if not wide:draw_rect(frame,Color("0a141c"))
	_edge()
	if not tall:
		blend(frame,Color("040d14fa"),Color("040d1435"),false)
		blend(Rect2(left,top,w*.57,frame.size.y),Color("030c12ee"),Color("08121d06"),false)
	else:
		blend(frame,Color("040c1617"),Color("041018ee"))
		blend(Rect2(left,h*.17,frame.size.x,h*.71),Color("09121800"),Color("06101899"))
	var width:=minf(w-70.,555.)
	var x:=(w-width)*.5 if tall else w*.082
	var y:=h-555. if tall else h*.5-205.
	if tall:y=clampf(h*.45,h*.28,h-512.)
	var ic:String=g.ICONS[id]
	var key:int=g.JOB_ORDER.find(id)
	if not wide and not tall:
		var cy:=h*.48
		var cx:=w*.77
		var z:=minf(w*.15,h*.28)
		for k in 3:stroke(cx,cy,z*(1.-k*.19),Color(QUIET,.14+k*.036),1.)
		for k in 56:
			var v:=Vector2.from_angle(TAU*k/56.)
			var p:=Vector2(cx,cy)+v*z
			draw_line(p,p-v*(16. if k%7==0 else 6.),Color(TEXT,.56 if k%7==0 else .24),1.)
		icon(ic,cx,cy,z*1.04,Color(MOSS,.73))
	ring_icon("pause","pause",w-47.,46.,54.)
	icon(ic,x+18.,y,38.,AMBER)
	txt(g.beat.place,x+49.,y,19,AMBER)
	mono("0%d"%[key+1],x+width-10.,y,15,QUIET,1)
	line(x,y+37.,x+width-10.,y+37.,RULE,1.5)
	txt(g.beat.title,x,y+91.,38 if id=="gondola" else 54,WHITE,-1,width-8.)
	var goal:String=g.beat.goal
	if trial:
		var won:bool=g.shelf.rooftop_plus>0.
		var best:String="最佳  "+g.Store.Race.clock(g.shelf.trial.time) if not g.shelf.trial.is_empty() else "起跑后计时"
		txt("302 米     /     "+best,x+1.,y+156.,21,TEXT,-1,width-11.)
		var accent:Color=MOSS if won else AMBER
		var band:=Rect2(x+1.,y+188.,width-9.,45.)
		_shade_at(band,.55,true)
		line(band.position.x,band.position.y+3.,band.position.x,band.end.y-3.,accent,2.)
		mono("S+",x+30.,y+210.,23,accent,0)
		var prize:="两条青色窄梁，零落空，%d 秒内冲线"%g.Store.Race.TARGET
		if won:prize="双窄梁零落空     "+g.Store.Race.clock(g.shelf.rooftop_plus)+"  /  %d 秒"%g.Store.Race.TARGET
		txt(prize,x+77.,y+210.,20,accent,-1,width-99.)
	elif id=="gondola":
		txt(goal,x,y+166.,24,WHITE,-1,width-14.)
	else:vert(goal,x,y+166.,width-14.,25 if tall else 23,36.,WHITE,3,false,false)
	var op:String=g.beat.controls
	if id=="roofs":
		op="左摇杆移动，按住 RB 冲刺。按 A 起跳。按得越久跳得越高，空中还能转向。" if pad else ("左侧摇杆移动，点疾跑切换跑速。按住跳跃能跳得更高，在空中也能转向。" if mobile else "WASD 移动，按住 Shift 冲刺，空格起跳。长按跳得更高，空中还能改方向。")
	elif id=="overwatch" and not mobile:
		op="右摇杆瞄准，方向键左、上、右切换武器，LT 放大，RT 开火。" if pad else "鼠标瞄准，左键开火，右键放大。1 机炮，2 火箭弹，3 重型导弹。"
	elif id=="skiff" and not mobile:op="左摇杆转舵，RT 开火，Y 切换武器。" if pad else "按住 A、D 转舵，S 减速。左键开火，E 切换火箭弹。"
	elif id=="gondola":
		var move:="按十字键上或下" if pad else "点前进或后退" if mobile else "按 W 或 S"
		var lower:="按 A 下放" if pad else "点下放" if mobile else "按空格下放"
		op=move+"，避开红框。"
		txt("到站后，把白线移进黄线，停稳后"+lower+"。",x,y+298.,21,TEXT,-1,width-8.,0,true)
	var skip:=("从上次落点继续" if id=="roofs" and g.run.deck>0 else ("继续航行" if id=="skiff" and g.run.stage>0 else "开始"))
	vert(op,x,y+267.,width-8.,21,31.,TEXT,3)
	btn("launch",skip,Rect2(x,y+354.,width-4.,70.),"play",true,true,24,"A" if pad else ("" if mobile else "ENTER"))
	if trial and g.job and g.job.race and not g.job.race.prior.is_empty():
		hud_button("pace","最佳残影   "+("开" if g.shelf.show_pace else "关"),Rect2(x,y+439.,width*.50,48.),g.shelf.show_pace)
		hud_button("return","返回独立训练",Rect2(x+width*.52,y+439.,width*.48-4.,48.))
	elif g.training and not g.screening and y+493.<h:
		hud_button("return","返回独立训练",Rect2(x,y+445.,width-4.,48.))

func _stick()->void:
	if g.mode in ["fight","walk","passage"]:
		_round("sprint",228.,h-280.,94.,MOSS,1.,"疾跑")
	var active:bool=g.controls.stick_id!=-1
	var rest:=Vector2(125.,h-(237. if g.job_id=="roofs" and tall else 194.)) if g.job_id=="roofs" else (Vector2(125.,h-152.) if tall else Vector2(132.,h-140.))
	var pivot:Vector2=g.controls.stick_center if active else rest
	dot(pivot.x,pivot.y,79.,Color(DARK,.50))
	if active and (g.controls.stick.length_squared()>.81 or g.controls.run_latch):
		stroke(pivot.x,pivot.y,79.,AMBER,2.6)
	stroke(pivot.x,pivot.y,75.,Color(WHITE,.38),1.8)
	for i in 4:
		var d:=Vector2.from_angle(i*PI*.5)
		var v:=pivot+d*68.
		draw_colored_polygon([v,v-d*8.+d.orthogonal()*6.,v-d*8.-d.orthogonal()*6.],Color(WHITE,.74))
	var delta:Vector2=g.controls.stick*65.
	var v:=pivot+delta
	dot(v.x,v.y,33.,Color(AMBER,.52) if active else Color(WHITE,.27))
	stroke(v.x,v.y,33.,AMBER if active else Color(WHITE,.59),1.6)
func _round(id:String,x:float,y:float,d:float,fg:Color=WHITE,frac:=1.,note:="",ico:="")->void:
	var hot:=zone(id,Rect2(x-.51*d,y-.51*d,d*1.02,d*1.02))
	var armed:bool=(id=="sprint" and g.controls.run_latch) or hot or g.controls.active.values().has(id)
	var cr:=DARK if armed else fg
	var rad:=d*.48
	dot(x,y+1.,rad+1.,Color(DARK,.58))
	dot(x,y,rad,AMBER if armed else Color(CHARCOAL,.88))
	stroke(x,y,rad-3.,Color(cr,.39),1.6)
	draw_arc(Vector2(x,y),rad-1.,-PI/2.,-PI/2.+TAU*maxf(frac,.001),40,Color(cr,.84 if frac<1. else .46),2.8,true)
	var name_:String=TOOLS[id] if note=="" else note
	var sz:=clampf(d*.47,27.,47.)
	icon(ico if ico!="" else BADGES[id],x,y-d*.086,sz,cr)
	txt(name_,x,y+d*.24,int(clampf(d*.206,14.,20.)),cr,0,d*.72)

func _roof_keys(game)->void:
	var y:=h-118.
	var x:=w*.5-228.
	var held:Dictionary=g.controls.held()
	var keys:Dictionary=g.controls.keys
	for key in [["W",42,0,-1,KEY_W],["A",0,0,0,KEY_A],["S",42,0,0,KEY_S],["D",84,0,0,KEY_D],["SHIFT",153,57,0,-1],["SPACE",264,58,0,-2]]:
		var active:bool=keys.has(key[4]) if key[4]>0 else held.has("run" if key[4]==-1 else "jump")
		var boxr:=Rect2(x+key[1],y+key[3]*38.,37.+key[2],33.)
		if active:line(boxr.position.x+3.,boxr.end.y-2.,boxr.end.x-3.,boxr.end.y-2.,VERMILION,2.4)
		draw_rect(boxr,AMBER if active else Color(TEXT,.46),false,1.)
		mono(key[0],boxr.get_center().x,boxr.get_center().y,17,DARK if active else WHITE,0)
		if key[4]<0:txt("冲刺" if key[4]==-1 else "跳跃",boxr.get_center().x,y-18.,16,WHITE,0,82.,4)
	var speed:=Vector2(game.velocity.x,game.velocity.z).length()
	var badge:=Rect2(x+378.,y-36.,96.,69.)
	_shade_at(badge,.6)
	mono("%.1f M/S"%speed,badge.get_center().x,y-17.,16,WHITE,0)
	txt("地面" if game.grounded else ("腾空" if game.velocity.y>0. else "下落"),badge.get_center().x,y+14.,17,MOSS if game.grounded else AMBER,0)
	progress(Vector2(badge.position.x,badge.end.y-2.),96.,speed/8.08,MOSS,2.)

func _gondola(game)->void:
	var touch:=mobile and not pad
	var tools:bool=touch or g.guide_timer>.0 or g.coach
	var edge:=24.
	var foot:=108. if tall else 72.
	var area:=Rect2(edge,14.,w-edge*2.,h-14.-(foot if tools else 20.))
	game.paint(self,area)
	ring_icon("pause","pause",area.end.x-26.,41.,56. if touch else 52.)
	if game.done:
		_interact_button()
		return
	if not tools:return
	var guide:=""
	if g.coach:guide="示范中，操作即可接手"
	elif g.guide_timer>.0:
		if g.first_tip=="hint":guide=game.instruction()
		elif game.volley<0 and not game.first_contact:guide="红框亮起时，前后移动躲开"
	var xs:=area.size.x/3. if tall else 128. if pad else 109.
	var start:=area.end.x-3.*xs
	var y:=h-39.
	if not guide.is_empty():
		var span:=area.size.x if tall else start-edge-16.
		txt(guide,w*.5 if tall else edge,h-88. if tall else y,21 if g.shelf.prefs.large else 19,WHITE,0 if tall else -1,span,3)
	var labels:=["提示","重试","接手" if g.coach else "示范"]
	for i in 3:
		var r:=Rect2(start+i*xs,y-28.,xs,56.)
		if not touch:labels[i]+="  "+str((["Y","X","Back"] if pad else ["H","R","C"])[i])
		_shade_at(r.grow(-10.),.49)
		chip(["hint","retry","coach"][i],labels[i],"",r,i==2 and g.coach)

func _job()->void:
	var game=g.job
	if not game:return
	var name_:String=g.job_id
	if name_=="gondola":
		_gondola(game)
		return
	if name_ in ["skiff","overwatch"]:
		game.paint(self,frame)
		ring_icon("pause","pause",w-46. if mobile else w-44.,46. if mobile else 44.,64. if mobile else 49.)
		if game.done:_interact_button()
		return
	var art:bool=name_=="roofs"
	var running:bool=name_=="roofs"
	var dh:=78. if not tall else 99.
	var dash:=24. if not tall else 25.
	var span:=minf(w-dash*2.,maxf(1047.,(h-150.)*2.64)) if not art else w-dash*2.
	var l:=(w-span)*.5
	var r:=w-l
	var foot:=88. if not tall else 145.
	var area:=Rect2(l,dh,r-l,h-foot-dh)
	if not art:
		draw_rect(frame,DARK)
		blend(frame,Color("26352abd"),Color("0d100f00"))
		for k in range(0,int(bottom),61):line(left,k,right,k,Color(WHITE,.017))
		for k in range(0,int(right),61):line(k,top,k,bottom,Color(WHITE,.018))
	else:
		blend(Rect2(left,top,frame.size.x,dh-top+54.),Color("030b10e6"),Color(DARK,.0))
		blend(Rect2(left,h-foot-66.,frame.size.x,foot+bottom-h+66.),Color(DARK,0.),Color("030b10e6"))
	var y:=46. if tall else 39.
	var c:Color=MOSS if game.done else AMBER
	if not art or g.guide_timer>0.:
		icon(g.ICONS[name_],l+19.,y,38.,c)
		txt(g.beat.title,l+51.,y,26,WHITE,-1,(w-270.) if tall else 242.,3)
	ring_icon("pause","pause",r-26.,y,64. if mobile else 53.)
	if tall:
		mono(_game_stat(name_),r-76.,y,18,c,1,135.)
	else:
		var message0:String=g.beat.goal
		if name_=="roofs":message0="个人计时赛   /   302 米" if game.race else ""
		if not art and g.guide_timer>0.:txt(message0,l+270.,y,18,TEXT,-1,span-508.,3,true)
		mono(_game_stat(name_),r-79.,y,17,c,1,137.)
	if g.coach:
		txt("示范中  /  操作即可接手",w*.5,dh+84.,22,MOSS,0,w-180.,5)
	if running and g.guide_timer<=0.:area.position.y=22.;area.size.x-=71.
	game.paint(self,area)
	if game.done:
		_interact_button()
		return
	if running:
		if mobile and not pad:
			_stick()
			if tall:
				_round("jump",w-94.,h-232.,108.,AMBER)
				_round("sprint",w-204.,h-186.,82.)
				_round("center",w-67.,h-344.,65.)
			else:
				_round("jump",w-96.,h-176.,114.,AMBER)
				_round("sprint",w-216.,h-128.,88.)
				_round("center",w-72.,h-294.,72.)
		elif not pad and not tall and g.guide_timer>0.:_roof_keys(game)
		elif g.guide_timer>0.:
			var legend:="左摇杆  移动     RB  冲刺     A  跳跃" if pad else "WASD  移动     Shift  冲刺     空格  跳跃"
			txt(legend,w*.5,h-foot-16.,18,WHITE,0,span,4)
	var guide:String=game.instruction()
	if g.guide_timer<=0. and not g.coach:
		if not mobile or pad:return
		guide=""
	if g.guide_timer>0. and g.first_tip!="hint" and running:guide=""
	if g.guide_timer>0. and g.first_tip!="hint" and not running:guide=g.beat.controls
	var labels:=["提示","重试","接手" if g.coach else "示范"]
	if running and game.race:labels[1]="重跑"
	var acts:=["hint","retry","coach"]
	if not mobile or pad:
		for i in 3:
			labels[i]+="  "+str((["Y","X","Back"] if pad else ["H","R","C"])[i])
	if tall:
		var cy:=h-101.
		if running and mobile and not pad:cy=h-100.
		txt(guide,w*.5,cy,20,WHITE,0,span,4)
		var btn_w:=(span-16.)/3.
		for i in 3:chip(acts[i],labels[i],"",Rect2(l+i*(btn_w+8.),h-72.,btn_w,54.),i==2 and g.coach)
	else:
		var btn_w:=109. if not pad else 126.
		var bx:=r-(btn_w+8.)*3.+8.
		txt(guide,l,h-44.,20,WHITE,-1,bx-l-26.,4)
		for i in 3:chip(acts[i],labels[i],"",Rect2(bx+i*(btn_w+8.),h-69.,btn_w,50.),i==2 and g.coach)
func _game_stat(k:String)->String:
	if k=="roofs":return "%02d%%"%int(g.job.progress*100.)
	if k in ["skiff","pigeon"]:return "%d  /  %d"%[mini(g.job.stage+1,g.job.total),g.job.total]
	return format_time(g.job_clock)

## Combat panels are anchored to the usable area. The sight and incoming
## fire stay registered to the full viewport, including asymmetric insets.
func _status(sim)->void:
	_meters.update(sim)
	var p:Dictionary=sim.player
	var width:=minf(280.,w*.426)
	var x:=23.
	var y:=18.
	var life:=clampf(p.hp/p.max_hp,0.,1.)
	var col:=MOSS if sim.recovering else (ALERT if life<.38 else WHITE)
	var size_px:=19 if g.shelf.prefs.large else 17
	var main:=Rect2(x,y,width,76.)
	_panels.append(main)
	_shade_at(main,.63,true)
	_glyph("heart",x+24.,y+22.,23.,col)
	mono("%03d"%maxi(0,ceili(p.hp)),x+44.,y+20.,24,col)
	mono("/ %d"%int(p.max_hp),x+98.,y+21.,15,TEXT)
	if p.exposed:txt("探身",x+width-14.,y+21.,size_px,AMBER,1)
	elif p.in_cover:txt("掩护中",x+width-14.,y+21.,size_px,MOSS,1)
	elif sim.recovering:mono("+",x+width-15.,y+22.,22,MOSS,1)
	var width_hp:=width-28.
	_meters.paint(self,p.uid,Rect2(x+14.,y+39.,width_hp,7.),col)
	for mark in range(25,int(p.max_hp),25):
		var at:float=x+14.+width_hp*mark/p.max_hp
		line(at,y+39.,at,y+46.,Color(DARK,.7),1.5)
	var charge:=width_hp-64.
	progress(Vector2(x+14.,y+59.),charge,p.focus*.01,AMBER,4.)
	icon("ultimate",x+width-64.,y+61.,17.,AMBER)
	mono("%d%%"%int(p.focus),x+width-13.,y+61.,15,AMBER,1)
	if p.cooldown>0.:
		progress(Vector2(x,y+main.size.y+4.),width,1.-p.cooldown/p.special_max,MOSS,2.)
	_weapon(sim)

func _weapon(sim,training_range:=false)->void:
	_arms.paint(self,sim,training_range,_panels)

func _shoulder(x:float,y:float,size_px:float,tint:Color)->void:
	icon("user",x,y,size_px,tint)
	var side:float=g.fight.shoulder
	var dx:=x+side*size_px*.52
	line(dx,y-size_px*.24,dx,y+size_px*.24,AMBER if tint!=DARK else DARK,2.5)

func _offscreen(way:Vector2,warning:String,remaining:=.0)->void:
	if way.is_zero_approx() or not way.is_finite():return
	var center:=Vector2(w*.5,h*.5)
	var side:=(center.x-33.)/maxf(.0001,absf(way.x))
	var height:=(center.y-119.)/maxf(.0001,absf(way.y))
	var reach:=minf(side,height)
	var at:=center+way*reach
	var half:=Vector2.ONE*(16. if warning=="" else 33.)
	while reach>91. and not Sights.clear_area(Rect2(at-half,half*2.),_panels):
		reach-=19.
		at=center+way*reach
	if reach<=91.:return
	var tint:=Sights.DODGE if warning=="red" else (Sights.BLOCK if warning=="gold" else WHITE)
	var perp:=way.orthogonal()
	draw_colored_polygon([at+way*14.,at-way*10.+perp*11.,at-way*10.-perp*11.],Color(DARK,.86))
	draw_colored_polygon([at+way*10.,at-way*8.+perp*8.,at-way*8.-perp*8.],tint)
	if warning!="":
		_sights.flash(self,at-way*29.,warning=="red",remaining,14.)
		_panels.append(Rect2(at-way*14.-half,half*2.))

## During the last two tenths, accent the matching control only if the
## player is still in the threatened lane. No flashing sequence or timing
## state is driven by the renderer.
func _response(sim,f:Dictionary,col:Color)->bool:
	if f.warning_left>.2 or not sim.Tactics.danger(sim,f):return false
	var p:Dictionary=sim.player
	if not Sights.has_tell(f):return false
	var evade:bool=f.warning=="red"
	if p.stun>0. or (evade and sim.dodge_cd>0.) or (not evade and sim.guarding):return true
	var action:="dodge" if evade else "guard"
	for item in zones:
		if item[0]!=action:continue
		var r:Rect2=item[1]
		var center:=r.get_center()
		if mobile and not pad:
			stroke(center.x,center.y,r.size.x*.47,col,3.)
		else:
			var bar:=r.position.y+5.
			line(center.x-16.,bar,center.x+16.,bar,col,3.)
		break
	return true

## Use the camera-to-face segment, not a path to the floating label. A
## label can easily clear a wall that completely hides the actor below.
func _seen(sim,eye:Vector3)->bool:
	return eye.is_finite() and sim.space.cast(g.cam.global_position,eye).zone=="miss"

## Reserve a shoulder beside the attacker. A tight lens can cut off the
## bar while the attack itself is still clearly inside the viewport.
func _glint(f:Dictionary,eye:Vector3,head:Vector2,used:Array[Rect2],remaining:float)->bool:
	var cam:Camera3D=g.cam
	var size:=clampf(1./ui_scale,1.,1.3)*(30. if g.shelf.prefs.large else 26.)
	var shoulder:=to_local_ui(cam.unproject_position(eye+cam.global_basis.x*.34))
	var offset:=clampf(shoulder.x-head.x,size*.65,size*3.4)
	var bounds:=Rect2(.0,.0,w,h)
	var half:=Vector2(size*1.22,size)
	# Once forced to switch sides, stay there until this wind-up ends.
	var primary:float=g.fight.shoulder if f.pattern in ["slash","smash","charge"] else -1.
	if f.pattern=="grenade":primary=1. # opposite the rifle, on the throwing arm
	var last:Vector2i=_sights._attack_side.get(f.uid,Vector2i(-1,0))
	var prefer:float=last.y if last.x==f.attacks else primary
	for side:float in [prefer,-prefer]:
		var at:=head+Vector2(side*(size+offset),offset*.67)
		var area:=Rect2(at-half,half*2.)
		if not bounds.encloses(area) or (g.fight.sim.player.hand!="knife" and area.grow(15.).has_point(frame.get_center())):continue
		if not Sights.clear_area(area,_panels) or not Sights.clear_area(area,used):continue
		_sights._attack_side[f.uid]=Vector2i(f.attacks,int(side))
		_sights.flash(self,at,f.warning=="red",remaining,size)
		used.append(area)
		return true
	return false

## After launch the hazard belongs to the projectile, even if its owner
## has been defeated. Show one fuse for the earliest exposed blast only.
func _fuse(sim,shell:Dictionary,other:Camera3D=null)->void:
	var v:Vector3=shell.target-(sim.ally.pos if other else sim.player.pos)
	if v.slide(Vector3.UP).length_squared()<.16:v=-shell.dir
	var way:=Sights.bearing(other.global_basis if other else g.cam.global_basis,v)
	if way.is_zero_approx():way=Vector2.UP
	var radius:=clampf(minf(w,h)*.135,80.,121.)
	var at:=frame.get_center()+way*radius
	var tint:=Sights.DODGE
	var across:=way.orthogonal()*7.
	var area:=Rect2(at-Vector2(36.,36.),Vector2(72.,72.))
	if not Sights.clear_area(area,_panels):
		_offscreen(way,"red",shell.left)
		return
	dot(at.x,at.y,21.,Color(DARK,.75))
	stroke(at.x,at.y,19.,Color(tint,.4),2.)
	arc(at.x,at.y,19.,clampf(shell.left,.0,1.),tint,2.8)
	draw_colored_polygon([at+way*32.,at+way*23.+across,at+way*23.-across],tint)
	_sights.flash(self,at,true,shell.left,14.)
	_panels.append(area)

func _threatens_player(foe:Dictionary)->bool:
	return Sights.has_tell(foe)

func _tells(sim)->void:
	var cam:Camera3D=g.cam
	var focus_id:int=sim.aim_id if sim.player.hand!="knife" and sim.manual_aim else sim.target
	var used:Array[Rect2]=[]
	var order:Array[int]=[]
	var imminent:Dictionary={}
	for i in sim.foes.size():
		var enemy:Dictionary=sim.foes[i]
		if not sim._ending and not sim.lost and not sim.won and not enemy.munitions.is_empty():
			for shell in enemy.munitions:
				if shell.kind!="grenade":continue # rockets use the world landing arc only
				if (imminent.is_empty() or shell.left<imminent.left) and sim.Tactics.Special._exposed(sim,shell):imminent=shell
		if enemy.hp<=0. or enemy.get("archived",false):continue
		if _threatens_player(enemy):order.push_front(i)
		elif enemy.boss or i==focus_id or enemy.hit>0. or _meters.draining(enemy.uid):order.append(i)
	if not imminent.is_empty():_fuse(sim,imminent)
	for i in order:
		var f:Dictionary=sim.foes[i]
		var focus:bool=focus_id==i
		var danger:=_threatens_player(f)
		if f.get("entry",-1)>=0 and f.get("entry_t",0.)<.34:continue
		var red:bool=danger and f.warning=="red"
		var remaining:float=f.release-f.cast_age if danger and f.pattern=="grenade" else f.warning_left
		var col:=Sights.DODGE if red else (Sights.BLOCK if danger else WHITE)
		var explain:bool=g.guide_timer>0. and g.first_tip in ["刀","枪"]
		var now:=danger and explain and _response(sim,f,col)
		var eye:=Sights.face_point(g.fight,f)
		var bearing:=Sights.bearing(cam.global_basis,f.pos-sim.player.pos)
		if not _seen(sim,eye) or (sim.get("smoke")!=null and sim.smoke.blocks(sim.player.pos,f.pos)):
			if danger and sim.Tactics.danger(sim,f):_offscreen(bearing,f.warning,remaining)
			continue
		var head:=Vector2.INF if cam.is_position_behind(eye) else to_local_ui(cam.unproject_position(eye))
		if not frame.has_point(head):
			if head.is_finite():bearing=(head-frame.get_center()).normalized()
			if danger:_offscreen(bearing,f.warning,remaining)
			continue
		if danger and not _glint(f,eye,head,used,remaining):
			_offscreen(bearing,f.warning,remaining)
		# Ignore ordinary footfall oscillation while a guard is upright.
		var drop:=clampf(f.pos.y+1.54-eye.y,0.,.6)
		var pt:Vector3=f.pos.lerp(eye,smoothstep(0.,.4,drop))
		pt.y=f.pos.y+2.08-drop
		var behind:=cam.is_position_behind(pt)
		var v:=Vector2.INF if behind else to_local_ui(cam.unproject_position(pt))
		if not v.is_finite() or v.x<31. or v.x>w-31. or v.y<89. or v.y>h-115.:continue
		var distance:float=sim.player.pos.distance_to(f.pos)
		var width:=146. if f.boss else clampf(675./maxf(5.,distance),56.,87.)
		v.x=clampf(v.x,width*.5+8.,w-width*.5-8.)
		var extra:float=(25. if f.boss else 0.)+(43. if danger and explain else 0.)
		var area:=Rect2(v.x-width*.5-6.,v.y-9.-extra,width+12.,22.+extra)
		# Keep the icon and name together as figures pass in projection.
		for k in used.size():
			var prior:=area.position.y
			for prev in used:
				if prev.intersects(area):area.position.y=prev.position.y-area.size.y-1.
			if area.position.y==prior:break
		if area.position.y<76. or not Sights.clear_area(area,_panels):continue
		used.append(area)
		var x:=v.x-width*.5
		var y:=area.end.y-13.
		var thick:=7. if f.boss else 5.
		var hp:=Rect2(x,y-thick*.5,width,thick)
		var readout:=hp.grow(2.)
		if f.armor>0.:readout.size.y+=4.
		draw_rect(readout,Color(DARK,.94))
		_meters.paint(self,f.uid,hp,Color("ff7457"))
		if f.armor>0.:progress(Vector2(x,hp.end.y+2.),width,f.armor/maxf(1.,f.max_armor),MOSS,2.)
		if focus:
			var bracket:=readout.grow(3.)
			braces(bracket,Color(DARK,.55),5.,3.)
			braces(bracket,Color(col,.93),5.,1.45)
		if f.boss:txt(f.label,v.x,y-23.,18,WHITE,0,width,4)
		if danger and explain:
			var yy:=y-27.-(25. if f.boss else 0.)
			dot(v.x,yy,16.5,Color(DARK,.92))
			stroke(v.x,yy,14.5,Color(col,.33),1.6)
			arc(v.x,yy,14.5,f.wind,col,2.8)
			var invert:bool=now and not g.shelf.prefs.reduced
			if invert:dot(v.x,yy,11.7,col)
			elif now:stroke(v.x,yy,11.7,WHITE,1.4)
			icon("dodge" if red else "guard",v.x,yy,19.,DARK if invert else col)
	_panels.append_array(used)

func arc(x:float,y:float,rad:float,rate:float,c:Color,sw:float)->void:
	if rate>0.:draw_arc(Vector2(x,y),rad,-PI*.5,TAU*clampf(rate,0.,1.)-PI*.5,36,c,sw,true)

func _dodge_duration(sim)->float:
	return .82

func _action_button(id:String,x:float,y:float,d:float,fg:Color=WHITE,frac:=1.,note:="",ico:="")->void:
	var hot:=zone(id,Rect2(x-.51*d,y-.51*d,d*1.02,d*1.02))
	var armed:bool=hot or g.controls.active.values().has(id) or (id=="aim" and g.controls.aim_latch)
	var cr:=DARK if armed else fg
	var rad:=d*.47
	var zoom:float=g.passage.arms.scope if is_instance_valid(g.passage) else g.fight.scope
	var alpha:=.63 if g.shelf.prefs.large or g.shelf.prefs.reduced else lerpf(.63,.5,zoom)
	dot(x,y,rad+1.,Color(DARK,alpha))
	if armed:dot(x,y,rad,AMBER)
	elif id=="attack":dot(x,y,rad,Color(DARK,.56))
	stroke(x,y,rad-1.,Color(cr,.32 if frac<1. else .49),1.7)
	if frac<1. or id=="attack":arc(x,y,rad-1.,frac,Color(cr,.8),3.)
	var label:String=TOOLS[id] if note=="" else note
	var sz:=clampf(d*.44,26.,45.)
	if id=="shoulder":_shoulder(x,y-d*.093,sz,cr)
	elif id=="attack" and ico in WEAPONS:_arms.glyph(self,ico,Vector2(x,y-d*.093),d*.64,cr)
	else:icon(ico if ico!="" else BADGES[id],x,y-d*.093,sz,cr)
	var min_size:=18. if g.shelf.prefs.large or ui_scale<.6 else 16.
	txt(label,x,y+d*.23,int(clampf(d*.215,min_size,21.)),cr,0,d*.77,0 if armed else 2)

func _fight_touch(sim,training_range:=false)->void:
	_stick()
	var p:Dictionary=sim.player
	var gun:bool=p.hand!="knife"
	var ready:bool=p.focus>=99.99
	var attack_tint:=AMBER if not gun or p.ammo>0 else (TEXT if p.reload>0. else ALERT)
	var stealth:bool=g.fight.infiltrating and (not sim.alert or sim._searching)
	var training:bool=training_range or sim.layout.get("tutorial",false)
	if not tall:
		var bx:=w-96.
		var by:=h-104.
		if gun:
			_action_button("attack",92.,h-294.,86.,attack_tint,1.,"开火",p.hand)
			_action_button("attack",bx,by,122.,attack_tint,1.,"开火",p.hand)
			_action_button("aim",bx+8.,by-122.,96.)
			_action_button("dodge",bx-128.,by+10.,96.,WHITE,1.-sim.dodge_cd/_dodge_duration(sim))
			if p.gun!="":
				var loading:bool=p.reload>0.
				var hue:=AMBER if loading or Sights.low_ammo(p) else MOSS
				_action_button("reload",bx-104.,by-96.,84.,hue,Sights.reload_fraction(p) if loading else 1.,"装填" if loading else "换弹")
				_action_button("switch",bx+12.,by-222.,76.)
				_action_button("shoulder",bx-76.,by-208.,74.)
			if p.gun!="" and not training_range and sim.wall.near(sim) and (not g.fight.infiltrating or not sim.haul.active()):
				var active:bool=sim.wall.active()
				_action_button("cover",bx-172.,by-194.,78.,MOSS if active else WHITE,1.,"松开" if active else "贴靠","guard")
			if stealth:
				_action_button("crouch",bx-220.,by-56.,82.,MOSS if sim.low else WHITE,1.,"站起" if sim.low else "蹲下","user")
				_action_button("distract",bx-266.,by-152.,80.,AMBER,1.-sim.case_timer/sim.CASING_COOLDOWN,"投掷" if sim.case_timer<=0. else "%.1f"%sim.case_timer,"sound")
				_action_button("guard",bx-246.,by+34.,76.,MOSS,1.,"掩护" if p.at_lip else "")
			elif not training:
				_action_button("guard",bx-220.,by-56.,82.,MOSS,1.,"掩护" if p.at_lip else "")
				_action_button("special",bx-258.,by+34.,80.,AMBER,1.-p.cooldown/p.special_max,"%.1f"%p.cooldown if p.cooldown>0. else "特殊")
				_action_button("ultimate",bx-270.,by-156.,84.,AMBER if ready else TEXT,p.focus*.01,"终结" if ready else "%d%%"%p.focus)
				_action_button("heavy",bx-324.,by-46.,76.)
			else:
				_action_button("guard",bx-220.,by-56.,82.,MOSS,1.,"掩护" if p.at_lip else "")
		else:
			_action_button("attack",bx,by,122.,attack_tint,1.,"攻击",p.hand)
			_action_button("guard",bx+8.,by-122.,98.,MOSS,1.,"掩护" if p.at_lip else "")
			_action_button("dodge",bx-128.,by+10.,98.,WHITE,1.-sim.dodge_cd/_dodge_duration(sim))
			if stealth:
				_action_button("crouch",bx-104.,by-96.,86.,MOSS if sim.low else WHITE,1.,"站起" if sim.low else "蹲下","user")
				_action_button("distract",bx-214.,by-66.,84.,AMBER,1.-sim.case_timer/sim.CASING_COOLDOWN,"投掷" if sim.case_timer<=0. else "%.1f"%sim.case_timer,"sound")
			elif not training:
				_action_button("heavy",bx-104.,by-96.,86.)
				_action_button("special",bx-214.,by-66.,84.,AMBER,1.-p.cooldown/p.special_max,"%.1f"%p.cooldown if p.cooldown>0. else "特殊")
				_action_button("ultimate",bx-102.,by-204.,88.,AMBER if ready else TEXT,p.focus*.01,"终结" if ready else "%d%%"%p.focus)
			if p.gun!="":
				_action_button("switch",bx+12.,by-226.,78.)
				if not training_range and sim.wall.near(sim) and (not g.fight.infiltrating or not sim.haul.active()):
					var active:bool=sim.wall.active()
					_action_button("cover",bx-206.,by-180.,78.,MOSS if active else WHITE,1.,"松开" if active else "贴靠","guard")
		if g.fight.get("is_operation")==true:
			_action_button("command",w-437. if sim.loadout.is_empty() else w-306.,94.,74.,MOSS,1.,"指令","signal")
			if sim.get("smoke")!=null:
				var t:float=sim.smoke.cooldown[0]
				_action_button("smoke",w-517. if sim.loadout.is_empty() else w-392.,94.,74.,MOSS,1.-t/sim.smoke.RECHARGE,"烟幕" if t<=.0 else "%ds"%ceili(t),"gear")
		if stealth:return
		if training_range and sim.remaining>0:
			_action_button("center",w-48.,128.,70.)
		else:_action_button("target",w-48.,128.,70.)
		return
	var x:=w-95.
	var y:=h-119.
	_action_button("attack",x,y,112.,attack_tint,1.,"开火" if gun else "攻击",p.hand)
	_action_button("dodge",x-119.,y+16.,96.,WHITE,1.-sim.dodge_cd/_dodge_duration(sim))
	_action_button("guard",x+18.,y-114.,90.,MOSS,1.,"掩护" if p.at_lip else "")
	if stealth:
		_action_button("crouch",x-81.,y-96.,82.,MOSS if sim.low else WHITE,1.,"站起" if sim.low else "蹲下","user")
		_action_button("distract",x-185.,y-74.,82.,AMBER,1.-sim.case_timer/sim.CASING_COOLDOWN,"投掷" if sim.case_timer<=0. else "%.1f"%sim.case_timer,"sound")
	elif not training:
		_action_button("heavy",x-81.,y-96.,82.)
		_action_button("special",x-185.,y-74.,82.,AMBER,1.-p.cooldown/p.special_max,"%.1f"%p.cooldown if p.cooldown>0. else "特殊")
		_action_button("ultimate",x-125.,y-189.,85.,AMBER if ready else TEXT,p.focus*.01,"终结" if ready else "%d%%"%p.focus)
	if p.gun!="" and not training_range and sim.wall.near(sim) and (not g.fight.infiltrating or not sim.haul.active()):
		var active:bool=sim.wall.active()
		_action_button("cover",x-186.,y-272.,71.,MOSS if active else WHITE,1.,"松开" if active else "贴靠","guard")
	if p.gun!="":
		_action_button("switch",x-30.,y-200.,74.)
		if gun:
			var loading:bool=p.reload>0.
			var hue:=AMBER if loading or Sights.low_ammo(p) else MOSS
			_action_button("reload",x-209.,y-173.,73.,hue,Sights.reload_fraction(p) if loading else 1.,"装填" if loading else "换弹")
			_action_button("aim",x-25.,y-277.,69.)
			_action_button("shoulder",x-107.,y-277.,69.)
	if g.fight.get("is_operation")==true:
		_action_button("command",w-138.,217.,72.,MOSS,1.,"指令","signal")
		if sim.get("smoke")!=null:
			var t:float=sim.smoke.cooldown[0]
			_action_button("smoke",w-221.,217.,70.,MOSS,1.-t/sim.smoke.RECHARGE,"烟幕" if t<=.0 else "%ds"%ceili(t),"gear")
	if stealth:return
	if training_range and sim.remaining>0:
		_action_button("center",w-56.,217.,66.)
	else:_action_button("target",w-56.,217.,66.)

func _fight_hint(sim)->void:
	var touch:=mobile and not pad
	if g.guide_timer<=0. or sim.won or sim.lost or _optic_box.has_area():return
	# A radio line or nearby item owns the lower band while it is present.
	if g.line_left>.0 or (g.get("drops")!=null and not g.drops.near().is_empty()):return
	var text:String=""
	var tint:=WHITE
	if g.first_tip=="刀":
		text="按住攻击连斩    金光格挡    红光闪避" if touch else ("RB 连斩   LB 格挡   B 闪避" if pad else "按住左键连斩    右键弹反    空格闪避    Shift 疾跑")
	elif g.first_tip=="枪":
		text="点右侧图标换枪    拖动开火键瞄准" if touch else ("RT 开火    LT 瞄准    十字左换武器" if pad else "3、4 主武器    2 消音手枪    V 切刀    R 换弹")
	if text=="":return
	var x:=w*.5
	var y:=h-144.
	var width:=minf(w-336.,680.)
	if tall:
		y=215. if touch else h-151.
		width=w-75. if not touch else w-172.
		if touch:x=(w-76.)*.5
	elif touch:
		x=(w-186.)*.5
		y=h-54.
		width=clampf(w-634.,320.,560.)
	var sz:=22 if g.shelf.prefs.large or touch else 19
	var rows:=wrapped(text,width-20.,sz)
	var dy:=sz+5.
	var height:=rows.size()*dy+14.
	var span:=minf(width,measure(text,sz)+40.)
	var bar:=Rect2(x-span*.5,y-height*.5,span,height)
	_panels.append(bar)
	_shade_at(bar,.5)
	if sim.counter>0. and not sim.won and not sim.lost:
		progress(Vector2(bar.position.x+7.,bar.end.y-2.),bar.size.x-14.,sim.counter/1.08,MOSS,2.)
	for i in rows.size():txt(rows[i],x,bar.position.y+7.+dy*(i+.5),sz,tint,0,width-10.,3)

# Keep normal subtitles on one line. For a narrow phone allow two rows;
# if the cue still does not fit, change clauses on the authored timer.
# Layout is cached for the whole cue, including when the game is paused.
var _words_key:=""
var _words_layout:Dictionary={}

func _field_layout(text:String,width:float,rows:int,large:bool)->Dictionary:
	var key:="%d/%d/%d/"%[floori(width),rows,int(large)]+text
	if _words_key==key:return _words_layout
	_words_key=key
	var stop:=22 if large else 18
	var size:=26 if large else 22
	var whole:=_caption_layout(text,width,size)
	while size>stop and whole.size()>rows:
		size-=1
		whole=_caption_layout(text,width,size)
	var pages:Array=[whole]
	if whole.size()>rows:
		var best:=INF
		# A page turn should be at a natural pause, never strand the
		# speaker label or a closing quotation mark by itself.
		var middle:=text.length()*.5
		for i in range(ceili(middle*.64),floori(middle*1.36)+1):
			if text[i] in "。？！、，：…—”」）" or text[i-1] in "“「（　":continue
			var score:=absf(middle-i)-(4. if text[i-1] in "。？！、，：…—" else .0)
			if score>=best:continue
			var left_lines:=_caption_layout(text.left(i),width,size)
			if left_lines.size()>rows:continue
			var right_lines:=_caption_layout(text.substr(i),width,size)
			if right_lines.size()>rows:continue
			best=score
			pages=[left_lines,right_lines]
		if best==INF:
			pages.clear()
			for i in range(0,whole.size(),rows):pages.append(whole.slice(i,i+rows))
	_words_layout={"size":size,"pages":pages}
	return _words_layout

func _field_words()->void:
	var alpha:=minf(smoothstep(.0,.15,g.line_span-g.line_left),smoothstep(.0,.32,g.line_left))
	var message:String=g.field_line
	var touch:=mobile and not pad
	var span:=w-(380. if tall and touch else 108. if tall else maxf(320.,w-634.) if touch else 530.)
	var center:=Vector2(w*.5,h-103.)
	if g.mode=="fight" and g.fight.get("is_operation")==true and g.get("duo")!=null and g.duo.active:center.y=h-41.
	if touch:
		# The vertical gap between the upper edge of the stick and the
		# aim controls has room for a pair of short lines in portrait.
		center=Vector2((w-346.)*.5,h-304.) if tall else Vector2((w-186.)*.5,h-62.)
	var layout:=_field_layout(message,span,2 if tall and touch else 1,g.shelf.prefs.large)
	var size:int=layout.size
	var lines:PackedStringArray=layout.pages.back()
	var elapsed:float=1.-g.line_left/maxf(.001,g.line_span)
	var count:=0
	for page_lines:PackedStringArray in layout.pages:
		for line_text in page_lines:count+=line_text.length()
		if elapsed<=count/float(maxi(1,message.length())):
			lines=page_lines
			break
	# Stay clear of the gun and status. No dialogue box, no input capture.
	var tw:=.0
	for row in lines:tw=maxf(tw,minf(measure(row,size,Serif)+64.,span+60.))
	var height:=50.+(lines.size()-1)*(size+5.)
	var area:=Rect2(center.x-.5*tw,center.y-height*.5,tw,height)
	# A line can start mid-zoom next to an open door. Leave both the
	# distance and the interaction in place, and lift the caption alone.
	var fixed:Array[Rect2]=[]
	if _optic_box.has_area():fixed.append(_optic_box)
	for item in zones:
		if item[0] in ["breach","take_drop"]:fixed.append(item[1])
	fixed.sort_custom(func(a:Rect2,b:Rect2):return a.position.y>b.position.y)
	for rect in fixed:
		if rect.intersects(area):area.position.y=rect.position.y-area.size.y-7.
	_shade_at(area,.54*alpha)
	for i in lines.size():
		txt(lines[i],center.x,area.position.y+25.+i*(size+5.),size,Color(WHITE,alpha),0,span,4,true)

func _lens(rig)->bool:
	var scoped:=_sights.optic(self,rig)
	_optic_box=_sights.optic_panel(self) if scoped and rig.magnify>.5 else Rect2()
	return scoped

func _fight()->void:
	var sim=g.fight.sim
	_edge(.56)
	_lens(g.fight)
	if g.mode=="walk":
		_door()
		return
	_panels.clear()
	if _optic_box.has_area():_panels.append(_optic_box)
	_sights.observe(sim)
	var training_range:bool=sim.layout.get("range",false)
	var lesson:bool=sim.layout.get("tutorial",false)
	if lesson:_weapon(sim)
	elif training_range:_weapon(sim,true)
	else:
		_low_hp_glow(sim.player,sim)
		_sights.incoming(self,sim)
		_status(sim)
		_low_hp_banner(sim.player,sim)
		_fight_hint(sim)
	ring_icon("pause","pause",w-46. if mobile else w-44.,46.,64. if mobile else 54.)
	if mobile and not pad:
		_fight_touch(sim,training_range)
		var pivot:Vector2=g.controls.stick_center if g.controls.stick_id!=-1 else (Vector2(125.,h-152.) if tall else Vector2(132.,h-140.))
		_panels.append(Rect2(pivot-Vector2(83.,83.),Vector2(166.,166.)))
	elif not training_range and sim.counter>0.:
		progress(Vector2(23.,103.),212.,sim.counter/1.08,MOSS,2.)
	if training_range or lesson:sim.draw_hud(self)
	if g.fight.infiltrating:_inspection(sim)
	if not g.fight.infiltrating and (sim.index==4 or g.fight.get("is_operation")==true or sim.get("approaching")==true or g.fight.get("approach_deck")!=null) and g.prompt()!="":
		_interact_button()
	for item in zones:_panels.append(item[1])
	if not (training_range or lesson) and sim.index>0:_wall_state(sim)
	if not (training_range or lesson) and (not g.fight.infiltrating or (sim.alert and not sim._searching)):_tells(sim)
	_sights.paint(self,sim,_panels)

func _wall_state(sim)->void:
	if sim.won or sim.lost or (g.fight.infiltrating and (sim.knock>=0 or sim.haul.active())):return
	var touch:=mobile and not pad
	var active:bool=sim.wall.active()
	var text:=""
	if sim.wall.failed>0.:text="走近掩体"
	elif active and sim.wall.hint>.0:text="移到墙角" if sim.wall.side==.0 else "这一侧被挡住了"
	elif active and sim.wall.side!=.0 and sim.wall.peek<.02:text="左侧" if sim.wall.side<0. else "右侧"
	elif not active and not touch and sim.stats.braces==0 and sim.wall.near(sim) and g.prompt()=="" and (not g.fight.infiltrating or sim.net.caller<0):
		text="十字右  贴靠" if pad else "Z   贴靠"
	if text=="" or sim.player.exposed:return
	var center:=frame.get_center()
	var x:=center.x
	var y:=center.y+94.
	if text in ["左侧","右侧"]:
		var sign_x:float=sim.wall.side
		var p:=center+Vector2(41.*sign_x,.0)
		for dy:float in [-5.,5.]:
			var to:=p+Vector2(-5.*sign_x,dy)
			draw_line(p,to,Color(BLACK,.68),4.,true)
			draw_line(p,to,MOSS,1.8,true)
	else:txt(text,x,y,17,WHITE,0,220.,4)

func _interact_button()->void:
	var action:String=g.prompt()
	if action=="":return
	var width:=maxf(159.,measure(action,22)+89.)
	var touch:=mobile and not pad
	var ay:=h-(153. if touch else 123.)
	var x:=w*.5
	if touch and not tall:
		x=(w-186.)*.5
		ay=h-216. if g.sneaking() else h-148.
	elif g.sneaking() and touch:
		ay=191.
		x=w*.5
	elif touch and tall and g.mode in ["fight","walk","passage"]:
		# Put the interaction below the stick, clear of dodge and reload.
		x=(w-272.)*.5
		ay=h-68.
		width=minf(width,w-290.)
	if g.sneaking() and not touch:
		if g.fight.sim.haul.active():ay=h-81.;x=w*.5+minf(147.,w*.13)
		elif action=="拖动守卫":ay=h-88.;x=w*.5+minf(128.,w*.1)
	var r:=Rect2(x-width*.5,ay,width,61.)
	if g.mode in ["fight","walk","passage"] and _optic_box.intersects(r):
		r.position.y=_optic_box.position.y-68.
	var hot:=zone("breach",r,true)
	var tint:=MOSS if hot else WHITE
	var x0:=r.position.x+17.
	_shade_at(r,.63)
	var size:=15.5
	var y:=r.get_center().y
	if touch:_glyph("next",x0+13.,y,25.,tint)
	else:
		stroke(x0+13.,y,size,Color(tint,.72),1.6)
		mono("A" if pad else "F",x0+13.,y,19,tint,0)
	txt(action,x0+43.,y,22,tint,-1,width-60.,3)
	line(x0+43.,y+18.,x0+43.+minf(width-63.,measure(action,22)),y+18.,Color(VERMILION if hot else MOSS,.85),1.5)

# Quiet light pools use real geometry; the HUD reads the same simulation
# as the lamps. Keep warnings near the reticle, not pasted over a guard.
func _inspection(sim)->void:
	var touch:=mobile and not pad
	var ready:bool=g.prompt()!=""
	var center:=frame.get_center()
	var shade:=ALERT if sim.alert or sim.suspicion>.72 else Color("e6c987") if sim.suspicion>.29 else MOSS
	var mark:=Vector2(w*.5,43. if not tall else (112. if not touch else 49.))
	if tall and touch:mark.x=w*.72
	var state:="交火" if sim.alert else "蹲行" if sim.low else "潜行"
	var gauge:=1. if sim.alert else float(sim.suspicion)
	if not sim.alert and gauge>.2:state="警觉"
	if sim.lit and not sim.alert:state="暴露"
	if sim.alert and sim._searching:
		state="搜索"
		shade=Color("e6c987")
		gauge=1.-sim._unseen/sim.SEARCH_TIME
	if sim.breached:
		state="交火" if sim._unseen<1.65 else "封锁"
		shade=Color("ff8a71")
		gauge=.68
	if not sim.alert:
		if sim.haul.active():state="转移"
		if sim.net.caller>=0:
			state="上报" if sim.power!=1 else "呼救"
			gauge=1.-sim.net.remaining/sim.net.window
			shade=Color("f39178")
		elif sim.wall.active() and gauge<.2:state="隐蔽" if not sim.player.exposed else "探头"
	var r:=Rect2(mark.x-101.,mark.y-21.,202.,51.)
	_shade_at(r,.52)
	_glyph("eye",mark.x-25.,mark.y,24.,shade)
	txt(state,mark.x-3.,mark.y,18,shade,-1,74.,3)
	if sim.breached and sim.notice_left>.0:
		var weight:=smoothstep(.0,.38,sim.notice_left)
		var px:=w*.5 if not tall else mark.x
		var py:=mark.y+36.
		var width:=minf(344.,w-28.)
		if tall:py=197.;px=w*.5
		var span:=measure("已经惊动敌人",21)*.5+15.
		for dir:float in [-1.,1.]:
			var start:=px+dir*span
			line(start,py,start+dir*24.,py,Color(shade,.81*weight),1.7)
		txt("已经惊动敌人",px,py,21,Color(WHITE,weight),0,width,4)
		var sub:="警报传到了下一层" if sim.index<11 else "守卫封住了密室入口"
		if sim.inherited:sub=["码头的守卫在等你","转运廊两头都有人","当心桥对面的枪手","泵站的门已上锁","他们守住了内环","密室外还有人把守"][sim.index-6]
		txt(sub,px,py+25.,16,Color(shade,weight),0,width,4)
	elif sim.net.caller>=0:
		txt("发现倒地的队友",mark.x,mark.y+29.,16,shade,0,210.,3)
	elif sim.net.last_body>.0 and sim.power==1:
		txt("通讯中断",mark.x,mark.y+29.,16,MOSS,0,210.,3)
	if gauge>.01:
		for sign_x:float in [-1.,1.]:
			var xx:=mark.x+sign_x*49.
			line(xx,mark.y,xx+sign_x*43.*gauge,mark.y,Color(BLACK,.86),4.2)
			line(xx,mark.y,xx+sign_x*43.*gauge,mark.y,shade,2.2)
		if not sim.alert:
			var theta:=-PI*.5
			var witness:int=sim.net.caller if sim.net.caller>=0 else sim.seen_by
			if witness>=0:
				var obj:Vector3=sim.foes[witness].pos
				theta=Sights.bearing(g.cam.global_basis,obj-sim.player.pos).angle()
			var span:float=.09+.61*gauge
			draw_arc(center,66.,theta-span,theta+span,24,Color(BLACK,.76),5.,true)
			draw_arc(center,66.,theta-span,theta+span,24,shade,2.4,true)
	if not touch and (not sim.alert or sim._searching):
		var cy:=h-54.
		var cx:=w-339. if not tall else w-55.
		_glyph("sound",cx,cy,26.,MOSS if sim.case_timer<=0. else TEXT)
		if sim.case_timer>.0:arc(cx,cy,19.,1.-sim.case_timer/sim.CASING_COOLDOWN,MOSS,2.)
		elif g.guide_timer>.0:txt("十字下" if pad else "G",cx-21.,cy,16,TEXT,1,60.,3)
	if not ready and not sim.haul.active():
		if sim.fortress:
			var point:Vector3=sim.exit_point()
			var distance:float=sim.player.pos.distance_to(point)
			var objective:String=["出口","吊台","门锁","电源","重甲兵","门禁"][sim.index-6]
			if sim.index==10 and sim.boss>=0 and sim.foes[sim.boss].hp<=.0:objective="通讯器"
			var warden:bool=sim.index==10 and sim.boss>=0 and sim.foes[sim.boss].hp>.0
			var quiet:bool=not sim.alert or sim._searching
			var lost_contact:bool=sim._unseen>3.5 and distance>10. and sim.player.vel.length()<1.2
			if not quiet and sim.notice_left<=.0 and sim.gate_near():
				txt("还有守卫，门打不开",mark.x,mark.y+29.,17,TEXT,0,210.,3)
			elif quiet or (sim.notice_left<=.0 and lost_contact):
				if not warden or _seen(sim,Sights.face_point(g.fight,sim.foes[sim.boss])):
					_yard_mark(point+Vector3.UP*2.15,objective,MOSS if quiet else Color("d8b3a1"),distance)
		elif sim.power<0:
			for i in 2:
				var pt:Vector3=sim.READERS[i]+Vector3.UP*2.11
				_yard_mark(pt,"灯" if i==0 else "通讯",shade if sim.alert else WHITE,sim.player.pos.distance_to(pt))
		else:
			_yard_mark(sim.EXIT+Vector3.UP*2.24,"北门",MOSS,sim.player.pos.distance_to(sim.EXIT))
	if sim.blocked_drag>.0:
		txt("换一侧拖动",w*.5,h-148.,17,WHITE,0,190.,4)
	if ready:_interact_button()
	elif not sim.alert and g.line_left<=.0 and (sim.flash_key>0. or g.guide_timer>0. and sim.power<0):
		var msg:="两侧门禁选一处，解除北门封锁"
		var op:="Ctrl 蹲下    G 投掷弹壳    F 交互"
		if pad:op="按右摇杆蹲下    十字下投掷    A 交互"
		if touch:op="蹲下绕行，投掷弹壳引开巡逻"
		if sim.fortress:
			msg="一旦交火，后面几层都会戒备"
			if g.guide_timer<3.65:
				msg="2 消音手枪    Z 贴靠    右键探头"
				if pad:msg="十字左切枪    十字右贴靠    LT 探头"
				if touch:msg="切换至消音手枪，贴靠墙角后瞄准"
		elif sim.power>=0:
			msg="灯已关闭，前往北门" if sim.power==0 else "已截断增援，前往北门"
		elif g.guide_timer<3.65:msg=op
		var y:=h-119. if not touch else (177. if tall else h-52.)
		var x:=w*.5 if not touch or tall else w*.43
		var max_width:=minf(470.,w-66. if not touch or tall else w-555.)
		var width:=minf(max_width,measure(msg,19)+34.)
		_shade_at(Rect2(x-width*.5,y-22.,width,44.),.52)
		txt(msg,x,y,19,WHITE,0,width-18.,4)
func _yard_mark(pt:Vector3,what:String,tint:Color,dist:float)->void:
	var cam:Camera3D=g.cam
	var dir:=Sights.bearing(cam.global_basis,pt-cam.global_position)
	var at:=to_local_ui(cam.unproject_position(pt)) if not cam.is_position_behind(pt) else Vector2(-1000.,0.)
	if at.x<32. or at.x>w-32. or at.y<112. or at.y>h-126.:
		if mobile and not pad and not tall and at.y>h-126.:return
		var x:float=w-46. if dir.x>=.0 else 46.
		var y:float=h*.43+dir.y*minf(h*.112,108.)
		at=Vector2(x,y)
		var q:=1. if dir.x>=.0 else -1.
		for k:float in [-1.,1.]:
			draw_line(at,at+Vector2(-q*7.,k*6.),Color(BLACK,.78),4.5,true)
			draw_line(at,at+Vector2(-q*7.,k*6.),tint,1.9,true)
		txt(what,at.x-q*13.,at.y-23.,16,tint,0,69.,3)
		return
	if at.distance_to(frame.get_center())<41.:at.y-=53.
	if dist<2.:return
	var v:=at-Vector2(.0,9.)
	var corners:=PackedVector2Array([v+Vector2(.0,-7.),v+Vector2(7.,.0),v+Vector2(.0,7.),v+Vector2(-7.,.0),v+Vector2(.0,-7.)])
	draw_polyline(corners,Color(BLACK,.67),4.3,true)
	draw_polyline(corners,tint,1.75,true)
	var label:=what if dist<8. else what+"  %d m"%ceili(dist)
	txt(label,clampf(v.x,61.,w-61.),v.y-24.,16,tint,0,110.,3)

func _walk_marker(point:Vector3,distance:float)->void:
	if g.prompt()!="":
		_interact_button()
		return
	if g.cam.is_position_behind(point):
		_offscreen(Sights.bearing(g.cam.global_basis,point-g.cam.global_position),"")
		return
	var at:=to_local_ui(g.cam.unproject_position(point))
	at.x=clampf(at.x,37.,w-37.)
	at.y=clampf(at.y,99.,h-157.)
	var tint:=Color("eceade")
	var v:=at-Vector2(.0,16.)
	for j:float in [-1.,1.]:
		var a:=v+Vector2(j*9.,-7.)
		draw_line(v,a,Color(DARK,.83),5.,true)
		draw_line(v,a,tint,2.6,true)
	if distance>5.:mono("%d m"%ceili(distance),at.x,at.y-44.,16,tint,0)

func _transit()->void:
	var p=g.passage
	if not p:return
	_edge(.36)
	var scoped:=_lens(p.arms)
	_panels.clear()
	ring_icon("pause","pause",w-46. if mobile else w-44.,46.,64. if mobile else 54.)
	var s=p.arms.sim
	_weapon(s)
	if s.player.hand!="knife" and not scoped:
		var middle:=frame.get_center()
		var spread_gap:float=3.5+minf(s.bloom*8.,8.)+s.spread*150.
		dot(middle.x,middle.y,1.65,WHITE)
		for dir:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
			draw_line(middle+dir*spread_gap,middle+dir*(spread_gap+5.),Color(DARK,.61),3.,true)
			draw_line(middle+dir*spread_gap,middle+dir*(spread_gap+5.),WHITE,1.4,true)
	if mobile and not pad:_road_touch(true)
	var marker:Vector3=p.goal()
	var gap:float=p.pos.distance_to(marker)
	if p.has_method("destination") and g.age<2.74:
		var alpha:=1.-smoothstep(1.78,2.74,g.age)
		var title:String=p.label_for(p.link)
		var tint:=Color(ALERT if p.danger else MOSS,alpha)
		line(34.,39.,54.,39.,tint,2.4)
		txt(title,66.,39.,21,Color(WHITE,alpha),-1,244.,2)
	if p.has_method("at_panel") and p.at_panel():_interact_button()
	elif gap<8. or (p.medical and p.open) or p.ready_at():_walk_marker(p.to_global(marker)+Vector3.UP*(1.47 if not p.open else .68),gap)

func _door()->void:
	_panels.clear()
	var dest:Vector3=g.fight.walk_goal()
	var gap:float=g.fight.sim.player.pos.distance_to(dest)
	var actor:=bool(g.fight.remain_target.is_finite())
	_walk_marker(dest+Vector3.UP*(.93 if actor or (g.beat.index==0 and not g.run.armed) else 1.705),gap)
	if g.guide_timer>0. and gap>2.:
		txt("走到枪架前" if g.beat.index==0 else "靠近后交互",w*.5,52.,20,WHITE,0,w-185.,4)
	ring_icon("pause","pause",w-46. if mobile else w-44.,46.,64. if mobile else 54.)
	var sim=g.fight.sim
	if sim.weapons_ready:
		_weapon(sim)
		_sights.observe(sim)
		_sights.paint(self,sim,_panels)
	if mobile and not pad:_road_touch(sim.weapons_ready)

func _road_touch(armed:bool)->void:
	_stick()
	if not tall:
		_action_button("dodge",w-224.,h-94.,96.)
		if not armed:return
		var hand:String=g.passage.arms.sim.player.hand if g.passage else g.fight.sim.player.hand
		if hand!="knife":
			_action_button("attack",92.,h-294.,86.,AMBER,1.,"开火",hand)
		_action_button("attack",w-96.,h-104.,122.,AMBER,1.,"攻击" if hand=="knife" else "开火",hand)
		_action_button("switch",w-84.,h-328.,76.)
		if hand!="knife":
			_action_button("aim",w-88.,h-226.,96.)
			_action_button("reload",w-200.,h-200.,84.)
		return
	_action_button("dodge",w-177.,h-95.,80.)
	if not armed:return
	var hand:String=g.passage.arms.sim.player.hand if g.passage else g.fight.sim.player.hand
	_action_button("attack",w-81.,h-135.,106.,AMBER,1.,"攻击" if hand=="knife" else "开火",hand)
	_action_button("switch",w-163.,h-278.,74.)
	if hand!="knife":
		_action_button("aim",w-72.,h-247.,80.)
		_action_button("reload",w-164.,h-191.,72.)
