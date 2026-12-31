extends "res://ui/console.gd"
const SFX_LABEL={
 "holdfire":[.47,2.22,"耳机里只有电流声"],
 "slash":[.25,1.41,"左手"],
 "clear":[.11,1.73,"护目镜断电"],
 "lighter":[1.24,2.43,"咔哒。"],
 "pocket":[2.44,3.50,"咔哒。"],
 "needle":[.70,1.74,"颈后传来一声轻响"],
}
func _edge(factor:=.68)->void:
	var b:=minf(h*.4,212.)
	blend(Rect2(left,top,frame.size.x,b),Color(BLACK,.40*factor),Color(BLACK,.0))
	blend(Rect2(left,bottom-b,frame.size.x,b),Color(BLACK,.0),Color(BLACK,.67*factor))
	for x in [left,right-b]:
		blend(Rect2(x,top,b,frame.size.y),Color(BLACK,.27*factor) if x==left else Color(BLACK,0.),Color(BLACK,0.) if x==left else Color(BLACK,.27*factor),false)
# Keep the two lines close in length, preferring a spoken pause. A long
# sentence should never leave just a full stop or one glyph on the next row.
var _caption_cache:Dictionary={}
func _caption_layout(text:String,width:float,px:int)->PackedStringArray:
	var cache:=str(px)+"/"+str(roundi(width))+"/"+text
	if _caption_cache.has(cache):return _caption_cache[cache]
	if _caption_cache.size()>=48:_caption_cache.clear()
	var lines:=_balanced(text,width,px)
	_caption_cache[cache]=lines
	return lines
func _balanced(text:String,width:float,px:int)->PackedStringArray:
	if "\n" in text:return wrapped(text,width,px)
	if measure(text,px)<=width:return PackedStringArray([text])
	if measure(text,px)>width*2.+2.:return _paragraph(text,width,px)
	var lines:=PackedStringArray()
	var best:=INF
	for boundary in range(1,text.length()):
		var before:=text[boundary-1]
		var after:=text[boundary]
		if before in "“‘（「《【(" or after in "”’）》】」)，、；：。？！…—":continue
		if before in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789" and after in "+0123456789":continue
		var a:=text.left(boundary).strip_edges()
		var b:=text.substr(boundary).strip_edges()
		if a.is_empty() or b.is_empty():continue
		var w1:=measure(a,px)
		var w2:=measure(b,px)
		if maxf(w1,w2)>width+1.:continue
		var penalty:float=absf(w1-w2)
		if before in "。？！…":penalty-=px*12.
		elif before in "，；：、—":penalty-=px*8.
		elif after in "从把往被要再和也就":penalty-=px*2.5
		elif after in "厨极那":penalty-=px*1.6
		if before in "从把往你我的那这他她就" or after in "的了着吗呢吧过掉":penalty+=px*3.
		if before+after in ["平时","这个","那个","压力","测试","战术","复仇","实验","记忆","坏掉","不会","没有","极端","倒在","厨房","到了","理战","心理","力测"]:penalty+=px*6.
		if after=="敌" or b.begins_with("极端") or b.begins_with("心理战"):penalty-=px*4.
		if minf(w1,w2)<px*4.:penalty+=px*9.
		if penalty<best:
			best=penalty
			lines=PackedStringArray([a,b])
	return _paragraph(text,width,px) if lines.is_empty() else lines

# A long note is allowed more than two rows. Keep punctuation with its
# preceding phrase and distribute the last few words across the paragraph.
func _paragraph(text:String,width:float,px:int)->PackedStringArray:
	var rows:=PackedStringArray()
	var s:=text
	while not s.is_empty():
		var count:=ceili(measure(s,px)/maxf(width,1.))
		if count<=1:
			rows.append(s)
			break
		var target:=measure(s,px)/count
		var best:=INF
		var split:=1
		for j in range(1,s.length()):
			var line_w:=measure(s.left(j),px)
			if line_w>width+.1:break
			if s[j-1] in "“‘（「《【(" or s[j] in "”’）》】」)，、；：。？！…—":continue
			var penalty:=absf(line_w-target)
			if measure(s.substr(j),px)>(count-1)*width+.1:penalty+=px*10.
			if s[j-1] in "。？！…，、—":penalty-=px*2.1
			if penalty<best:
				best=penalty
				split=j
		rows.append(s.left(split))
		s=s.substr(split)
	return rows

func _subtitles(row:Dictionary,is_waiting:bool,age:float)->void:
	var name_:String=row.who
	var text:String=row.text
	var channel:String=row.channel
	var px:int=(29 if tall else 26) if g.shelf.prefs.large else (25 if tall else 23)
	var regular:float=px*1.45
	var full:=minf((w-64.) if tall else (w-168.),922.)
	var parts:=_caption_layout(text,full,px)
	var n:=parts.size()
	var y:=h-(77. if tall else 60.)-(n-1)*regular
	var top_edge:=y-55.
	blend(Rect2(left,top_edge-55.,frame.size.x,bottom-top_edge+55.),Color(BLACK,0.),Color("000000ea"))
	var name_size:=20 if tall else 17
	var width:=measure(name_,name_size)
	var nw:=0.
	if channel in ["radio","archive","leak","mask"]:nw=29.
	var speaker_color:=MOSS if name_=="许棠" else AMBER if name_!="周恪" else Color("e0e4de")
	var cx:=w*.5
	var x:=cx-(width+nw)*.5
	var sy:=y-px*.74-17.
	if nw>0:
		var fixed:bool=g.shelf.prefs.reduced or not g.film.recorded(row)
		for i in 5:
			var amp:float=.4+.26*sin(PI*i*.25) if fixed else (.46+.43*cos(age*15.+i*1.744))
			line(x+i*4.,sy-8.*amp,x+i*4.,sy+8.*amp,speaker_color,2.)
	txt(name_,x+nw,sy,name_size,speaker_color,-1,0.,5)
	line(x-47.,sy,x-14.,sy,Color(speaker_color,.55),1.1)
	line(2.*cx-x+14.,sy,2.*cx-x+47.,sy,Color(speaker_color,.55),1.1)
	for part in parts:
		txt(part,cx,y,px,WHITE,0,full+12.,6)
		y+=regular
	if is_waiting:
		icon("next",w-50.,h-32.+(0. if g.shelf.prefs.reduced else sin(clock*4.)*2.5),27.,AMBER)
func _film_buttons()->void:
	var d:=56. if tall or mobile else 44.
	var y:=40. if not tall else 46.
	ring_icon("pause","pause",w-44.,y,d)
	ring_icon("skip","skip",w-51.-d,y,d)
	if not g.film.fixed:
		var ar:=Rect2(w-63.-2.*d-82.,y-d*.5,85.,d)
		hud_button("auto","自动" if g.automatic() else "手动",ar,g.automatic())
		if g.film.recorded(g.film.line):
			ring_icon("voice","sound",ar.position.x-d*.5-8.,y,d)
func _film()->void:
	var f=g.film
	var shot=f.shot
	var code:String=shot.id
	var t:float=f.elapsed
	var u:float=t/f.length
	var screen:bool=code in g.HUDLESS
	var box_h:=clampf(h*.046,20.,44.)
	_edge(.9 if code!="awake" and code!="awake2" else .36)
	draw_rect(Rect2(left,top,frame.size.x,-top+box_h*.55),BLACK)
	draw_rect(Rect2(left,h-box_h*.59,frame.size.x,bottom-h+box_h*.59),BLACK)
	if not screen:
		_film_buttons()
		if shot.banner!="" and t<5.:
			var fade:=1.-smoothstep(4.,5.,t)
			var l:=31.
			var y:=119. if tall else 51.
			var px:=21 if tall else 18
			var width:=minf(measure(shot.banner,px)+38.,w-(56. if tall else 418.))
			_shade_at(Rect2(l,y-19.,width,38.),.52*fade,true)
			line(l,y-11.,l,y+11.,Color(VERMILION,fade),2.5)
			txt(shot.banner,l+18.,y,px,Color(WHITE,fade),-1,width-26.)
	if shot.wash=="white" and t<.92:
		draw_rect(frame,Color(Color("f1fbff"),(.36 if g.shelf.prefs.reduced else .96)*(1.-smoothstep(.14,.81,t))))
	if shot.wash=="warm" and t<.51:draw_rect(frame,Color(Color("f5b87f"),.13*(1.-smoothstep(.0,.5,t))))
	if code=="trigger" and t>1.63 and t<1.94:
		draw_rect(frame,Color(WHITE,(.19 if g.shelf.prefs.reduced else .63)*(1.-smoothstep(1.68,1.9,t))))
	if not f.line.is_empty():_subtitles(f.line,f.waiting,t)
	elif SFX_LABEL.has(code) and g.shelf.prefs.captions:
		var q:Array=SFX_LABEL[code]
		if t>=q[0] and t<=q[1]:
			txt(q[2],w*.5,h-(84. if tall else 57.),24,WHITE,0,w-70.,6,true)
	if code=="failure" and u>.82 and not mobile:
		txt("空格  继续     /     F  跳过这场戏",w-31.,h-37.,14,TEXT,1,254.,3,true)
	if code=="congratulate" and u<.47:
		var x:=w*.087
		var y:=h*(.50 if tall else .52)
		mono("S+",x,y,63,AMBER)
		line(x,y+39.,x+90.,y+39.,AMBER,2.)
	if code=="iris" and t<2.:
		var width:=minf(424.,w-48.)
		var x:=(w-width)*.5
		var y:=h*(.68 if tall else .63)
		_shade_at(Rect2(x,y-24.,width,48.),.73)
		var granted:=t>1.72
		progress(Vector2(x,y+24.),width,t/1.72,MOSS,2.)
		icon("eye",x+27.,y,29.,MOSS if granted else TEXT)
		txt("欢迎回家" if granted else "虹膜及生物特征匹配",w*.5+11.,y,22,MOSS if granted else WHITE,0)
	if code in ["threat","trigger"]:_target(code,t)
	if shot.close=="fade":
		var fade:=smoothstep(f.length-.50,f.length,t) if code=="kit" else smoothstep(.88,1.,u)
		if fade>0.:draw_rect(frame,Color(BLACK,fade))
	if shot.close=="snap" and u>.955:draw_rect(frame,Color(BLACK,smoothstep(.955,1.,u)))
func _target(code:String,t:float)->void:
	var trigger:=code=="trigger"
	if (not trigger and t<1.37) or (trigger and t>1.62):return
	var target:Vector2=to_local_ui(g.film.alert())
	var r:float=clampf(h*.099,48.,90.)*(1.+(.63*(1.-smoothstep(1.37,2.52,t)) if not trigger else 0.))
	var lead:=trigger or t>2.60
	var danger:=trigger and t<1.6
	var alpha:=1.-smoothstep(.24,1.60,t) if trigger else 1.
	var col:=Color(ALERT if lead else AMBER,alpha)
	if target.is_finite():
		braces(Rect2(target-Vector2.ONE*r*.5,Vector2.ONE*r),col,r*.25,2.45)
		var cy:=target.y
		line(target.x-r*.71,cy,target.x-r*.28,cy,col)
		line(target.x+r*.71,cy,target.x+r*.28,cy,col)
		draw_circle(target,3.,col)
	if lead:
		var span:=minf(790.,w-55.)
		var y:=h*.727
		var x:=(w-span)*.5
		var critical:=danger
		if critical:
			var alarm:=Color("ff5549",alpha)
			_shade_at(Rect2(x,y-27.,span,54.),.79*alpha)
			draw_texture_rect(_feather(false),Rect2(x-22.,y-41.,span+44.,82.),false,Color(Color("840e0b"),alpha*.54))
			for side in [-1.,1.]:
				var px:float=w*.5+side*(span*.5-4.)
				line(px,y-9.,px-side*6.,y,alarm,3.)
				line(px,y+9.,px-side*6.,y,alarm,3.)
			txt("【高危预警：手持式自毁引爆器！立刻击毙！】",w*.5,y,31,Color(WHITE,alpha),0,span-28.,2)
		if trigger:
			blend(Rect2(left,top,frame.size.x,h*.27),Color(Color("b1160e"),alpha*.4),Color(ALERT,.0))
func _transcript(text:String,x:float,y:float,width:float,px:int,step:float,col:Color)->float:
	for part in _caption_layout(text,width,px):
		txt(part,x,y,px,col,-1,width,0,true)
		y+=step
	return y
func _archives()->void:
	var doc:Dictionary=g.entry()
	var eyes=g.archive
	var last:int=g.unlocked_files().size()
	var count:int=g.rec_page
	var pair:bool=doc.id in ["return","lock"]
	var index:int=eyes.index
	var label:String=eyes.label(index)
	var alter:String=eyes.label(1-index)
	var grow:bool=eyes.expanded
	var ox:=26.
	var y_top:=32.
	var field_w:=minf(w*.486,776.) if not tall else minf(w-60.,725.)
	var x:=clampf(w*.061,34.,120.) if not tall else (w-field_w)*.5
	var pane_h:=clampf(h-65.,512.,644.) if not tall else clampf(h*.54,538.,688.)
	var y:=(h-pane_h)*.5 if not tall else h-32.-pane_h
	var view_x:=ox if tall or grow else x+field_w+47.
	var view_w:=w-view_x-ox
	var time_bar:=(y-65. if tall else h-69.) if not grow else h-88.
	var aside:=minf((view_w-11.)*.36,166.)
	if not grow:
		if tall:
			blend(Rect2(left,y-168.,frame.size.x,207.),Color(SMOKE,.0),Color(SMOKE,.923))
			blend(Rect2(left,y+39.,frame.size.x,bottom-y-39.),Color(SMOKE,.923),Color(SMOKE,.992))
		else:
			var stop:=x+field_w-16.
			blend(Rect2(left,top,stop-left,frame.size.y),Color(SMOKE,.986),Color(SMOKE,.923),false)
			blend(Rect2(stop,top,196.,frame.size.y),Color(SMOKE,.923),Color(SMOKE,.0),false)
	else:
		_edge()
		ring_icon("inspect","close",w-53.,52.,55.)
	if label!="":
		var mark_x:=view_x+4.
		var wid:=measure(label,20)+64.
		var accent:=AMBER if index==0 else MOSS
		_shade_at(Rect2(mark_x,y_top-8.,wid,46.),.68)
		draw_rect(Rect2(mark_x,y_top-8.,3.,46.),accent)
		dot(mark_x+21.,y_top+15.,4.,accent)
		txt(label,mark_x+37.,y_top+15.,20,WHITE)
		# A single touch changes the matching source, using just one stage.
		var bw:=minf(view_w-aside-14.,288.)
		if grow:bw=minf(319.,view_w)
		var px:=w-ox-bw
		if grow:px=w*.5-bw*.5
		elif not grow:px-=aside+12.
		var caption:=("对照" if pair else "查看")+"  "+alter
		if not mobile and not pad:caption+="    X"
		if pad:caption+="    RB"
		chip("swap",caption,"switch",Rect2(px,time_bar,bw,50.),pair)
		if not grow:
			chip("inspect","放大" if mobile else ("放大  Y" if pad else "放大  Z"),"expand",Rect2(w-ox-aside,time_bar,aside,50.))
	if grow:return
	var accent0:=AMBER
	mono("REC  /  %02d - %02d"%[count+1,last],x,y+17.,16,accent0)
	txt("通讯缓存",x+176.,y+17.,18,TEXT)
	ring_icon("pause","pause",x+field_w-24.,y+20.,48.)
	if doc.lines.any(func(row):return g.film.recorded(row)):
		ring_icon("voice","sound",x+field_w-84.,y+20.,48.)
	var dy:=y+65.
	var pitch:float=(field_w+7.)/float(last)
	for j in last:
		var hot:=zone("doc_"+str(j),Rect2(x+j*pitch,dy-20.,pitch-7.,43.))
		var c:=AMBER if j==count or hot else (MOSS if int(g.run.heard)&(1<<j) else QUIET)
		progress(Vector2(x+j*pitch,dy-13.),pitch-7.,g.rec_time/maxf(.1,g.rec_total) if j==count else 1.,c,3.)
		mono("%02d"%(j+1),x+j*pitch,dy+7.,15,c)
	dy+=44.
	txt(doc.stamp+"     /     "+doc.source,x,dy,18,QUIET,-1,field_w)
	dy+=37.
	txt(doc.title,x,dy,34,WHITE,-1,field_w)
	dy+=44.
	var tight:=pane_h<566.
	var full:bool=g.shelf.prefs.large or tall
	var size0:=23 if full else 21
	var size1:=22 if full else 20
	var room:=y+pane_h-69.-dy
	var tallies:=0
	var rows:=0
	var names:=72.
	var spacing:=27. if tight else 31.
	var gaps:=6. if tight else 9.
	for p in 10:
		tallies=_caption_layout(doc.excerpt,field_w-6.,size0).size()
		rows=0
		for line0 in doc.lines:rows+=_caption_layout(line0.text,field_w-names,size1).size()
		if tallies*spacing+rows*(spacing-1.)+gaps*doc.lines.size()+39.<=room:break
		if size1>17:
			size0-=1;size1-=1
		spacing=maxf(21.,spacing-1.3)
	for j in doc.lines.size():
		var row:Dictionary=doc.lines[j]
		var hot:bool=j==maxi(0,g.rec_row)
		var col:=AMBER if hot else QUIET
		if hot:draw_rect(Rect2(x,dy-10.,3.,22.),col)
		txt(row.who,x+10.,dy,17,col,-1,names-13.)
		dy=_transcript(row.text,x+names,dy,field_w-names,size1,spacing-1.,WHITE if hot else TEXT)
		dy+=gaps
	# The document speaks first. Zhou’s own annotation belongs below the
	# transcript, and becomes legible on its own once the last line ends.
	txt("周恪的记录",x,dy+1.,16,MOSS)
	line(x+93.,dy+1.,x+field_w,dy+1.,RULE)
	dy+=34.
	_transcript(doc.excerpt,x,dy,field_w-6.,size0,spacing,TEXT)
	var foot:=y+pane_h-27.
	var prev:=116.
	if count>0:chip("prev","上一份","back",Rect2(x,foot-25.,prev,50.))
	hud_button("auto","自动" if g.automatic() else "手动",Rect2(x+(prev+8. if count>0 else 0.),foot-25.,85.,50.),g.automatic())
	btn("next","下一份" if count+1<last else "离开终端",Rect2(x+field_w-185.,foot-26.,185.,52.),"next",true,true)
func _end()->void:
	draw_rect(frame,Color("010304"))
	var t:float=g.credit_time
	if t<1.14:return
	var l:=w*.5
	var mid:=h*.5
	if t<6.56:
		var a:=smoothstep(1.15,1.92,t)*(1.-smoothstep(5.76,6.55,t))
		var width:=minf(w-92.,538.)
		title_art(Vector2(l-width*.5,mid-width*.15),width,Color(WHITE,a))
		mono("Z E R O   P O I N T   T W O",l,mid+width*.157,16,Color(AMBER,a),0)
	else:
		var a:=smoothstep(6.55,7.10,t)*(1.-smoothstep(13.39,14.19,t))
		var row_y:=mid-156.
		for pair in [["周  恪","行动员"],["许  棠","研究员"],["孟  川","护卫长"],["严  峥","指挥官"],["邵  宁","搭档"]]:
			txt(pair[0],l-26.,row_y,24,Color(WHITE,a),1)
			txt(pair[1],l+26.,row_y,21,Color(TEXT,a))
			row_y+=49.
		txt("制作工具    Godot  /  Blender  /  Sound",l,mid+108.,17,Color(QUIET,a),0,w-64.)
		txt("故事与人物均为虚构",l,mid+154.,18,Color(TEXT,a),0)
	if t>2.:hud_button("end","继续",Rect2(w-115.,h-68.,94.,46.))
