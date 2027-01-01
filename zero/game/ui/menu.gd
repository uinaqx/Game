extends "res://ui/story.gd"

# Preserve the title screen's hit target and keyboard path at every width.
func _title_link(id:String,label:String,ico:String,r:Rect2,score:="")->void:
	if id!="operations":
		super._title_link(id,label,ico,r,score)
		return
	var hot:=zone(id,r)
	if hot:_marker(r)
	var x:=r.position.x
	var y:=r.get_center().y
	var size:=26 if tall else 22
	_glyph(ico,x+29.,y-8.,size*.95,WHITE if hot else VERMILION)
	txt(label,x+58.,y-9.,size,WHITE,-1,r.size.x-66.,2)
	txt("七号车 · 新剧情",x+58.,y+15.,18 if tall else 16,AMBER,-1,r.size.x-66.,2,true)

func _choice()->void:
	draw_rect(frame,SMOKE)
	veil(frame,Color("233027a6"),false,true)
	_edge()
	var width:=minf(w-86.,782.)
	var x:=(w-width)*.5
	var y:=h*.5-(268. if tall else 225.)
	mono("REC   /   00:17.4",x+21.,y,17,MOSS)
	dot(x+4.,y,4.5,VERMILION)
	ring_icon("pause","pause",w-48.,46.,56.)
	for i in int(width/5.):
		var noise:=sin(i*.77+2.1)*sin(i*.23+clock*.02)
		var span:=1.+absf(noise)*23.
		var off:=x+5.*i
		line(off,y+56.-span,off,y+56.+span,MOSS if off<x+width*.33 else Color(TEXT,.38),1.6)
	line(x+width*.33,y+24.,x+width*.33,y+87.,VERMILION,2.)
	txt("未识别的声音",x,y+129.,37,WHITE)
	vert(g.beat.prompt,x,y+184.,width,24,35.,TEXT,2)
	var y1:=y+(279. if tall else 254.)
	var pitch:=141. if tall else 109.
	for i in 2:
		var r:=Rect2(x,y1+pitch*i,width,pitch-6.)
		var id:="pick"+str(i)
		var hot:=_lit(id,zone(id,r,i==0),i==0)
		var mid:=r.position.y+(31. if tall else 26.)
		if hot:_marker(Rect2(x,r.position.y,width,2.*(mid-r.position.y)))
		mono("0"+str(i+1),x+18.,mid,19,MOSS if hot else QUIET)
		txt(g.beat.options[i][0],x+65.,mid,26,WHITE,-1,width-121.)
		vert(g.beat.options[i][1],x+65.,mid+37.,width-76.,19,24.,TEXT,2)
		if hot:icon("next",r.end.x-24.,mid,25.,MOSS)

func _library()->void:
	var tab:int=g.tab
	var r:=pane(["独立训练","章节回放","交战演练"][tab],["TRAINING","REPLAY","COMBAT"][tab],Vector2(578,606))
	var x:=r.position.x
	var y:=r.position.y
	var width:=r.size.x
	var boxw:=width/3.
	for i in 3:
		chip("tab"+str(i),["练习","章节","战斗"][i],["target","archive","rifle"][i],Rect2(x+i*boxw,y+78.,boxw,56.),i==tab)
	var text_y:=y+(178. if tall else 161.)
	if tab==2:
		# Both specialist drills stay in reach on either page of encounters.
		var entry:=Rect2(x,text_y-25.,width*.54,50.)
		var best:String="battle13_%d"%g.shelf.prefs.difficulty
		var time:=format_time(g.shelf.records[best]) if g.shelf.records.has(best) else ""
		var score:="%04d"%g.shelf.range_best if g.shelf.range_best>0 else ""
		var medal:="潜行 · 查验场"
		if best+"N" in g.shelf.records:
			medal="查验场   /   无接触"
			time=format_time(g.shelf.records[best+"N"])
		elif best+"Q" in g.shelf.records:
			medal="查验场   /   无声"
			time=format_time(g.shelf.records[best+"Q"])
		btn("op_13",medal,entry,"eye",false,false,21,time)
		btn("range","射击训练",Rect2(x+width*.55,entry.position.y,width*.45,50.),"aim",false,false,21,score)
		txt("战斗难度   /   "+g.DIFF[int(g.shelf.prefs.difficulty)],r.end.x-(65. if tall else .0),y+34.,17,MOSS,1,width-(397. if tall else 352.),1,true)
	else:
		var subtitle:String=["每项都能直接进入，训练不会覆盖主线。","只能跳到已经经历过的段落。回放不会改写进度。"][tab]
		txt(subtitle,x,text_y,19,TEXT,-1,width,1,true)
	var data:=[]
	if tab==0:
		data.append(["tutorial","基础训练","移动、掩体与换枪  /  8 项","target",true])
		for key in g.JOB_ORDER:
			var b:Dictionary=g.PIGEON if key=="pigeon" else g.cuts[int(g.lookup[key])]
			var label:String="独立彩蛋" if key=="pigeon" else b.place
			if key=="roofs":
				label="最佳  "+g.Store.Race.clock(g.shelf.trial.time) if not g.shelf.trial.is_empty() else "个人计时赛"
				if g.shelf.rooftop_plus>0.:label="S+   "+g.Store.Race.clock(g.shelf.rooftop_plus)
			elif g.shelf.records.has(key):label="最佳  "+format_time(g.shelf.records[key])
			data.append(["train_"+key,b.title,label,g.ICONS[key],true])
	elif tab==1:
		if g.shelf.watched:data.append(["theatre","剧情连播","完整对白与七份现场记录","memory",true])
		for item in g.PORTALS:
			var key:int=g.lookup[item[0]]
			var ok:bool=g._authorized(key)
			var cut:Dictionary=g.cuts[key]
			var mark:String=g.ICONS.get(cut.id,{"logs":"memory","passage":"route","fight":"target","inspection":"eye"}.get(cut.kind,"play"))
			var tag:String=cut.get("tag",cut.get("title",""))
			if tag==item[1]:tag=cut.get("place","")
			if tag=="" and cut.has("task"):tag=cut.task.get_slice("，",0)
			data.append(["jump_"+str(key),item[1] if ok else "未解锁",tag if ok else "",mark if ok else "lock",ok])
	else:
		for i in 12:
			var b:Dictionary=g.cuts[g.lookup["f%02d"%i]]
			var key:="battle%d_%d"%[i,g.shelf.prefs.difficulty]
			var text:String=("最佳  "+format_time(g.shelf.records[key])) if g.shelf.records.has(key) else b.task.get_slice("，",0)
			if i>=6:
				var extra:String="N" if g.shelf.records.has(key+"N") else "Q"
				if g.shelf.records.has(key+extra):text=("无接触  " if extra=="N" else "零警报  ")+format_time(g.shelf.records[key+extra])
				elif not g.shelf.records.has(key):text="潜入 / 强攻"
			data.append(["op_"+str(i),b.place,text,"knife" if i<6 else "eye",true])
		var tactics:={20:"同步狙击",21:"护送车队",22:"坚守渡场"}
		for i in g.Coast.ORDER:
			var key:="battle%d_%d"%[i,g.shelf.prefs.difficulty]
			var text:String="最佳  "+format_time(g.shelf.records[key]) if g.shelf.records.has(key) else tactics.get(i,"与邵宁协作")
			data.append(["op_"+str(i),g.Coast.TITLES[i-g.Coast.FIRST],text,"signal",true])
	_pager(r,data.size())
	var y0:=text_y+(47. if tall else 32.)
	var pitch:=(r.end.y-y0-(61. if pages>1 else .0))/PAGESIZE
	for j in mini(PAGESIZE,data.size()-g.page*PAGESIZE):
		var i:int=g.page*PAGESIZE+j
		var info:Array=data[i]
		var row:=Rect2(x,y0+pitch*j,width,pitch-1.)
		var primary:bool=info[4] and default_focus==""
		var active:bool=info[4] and _lit(info[0],zone(info[0],row,primary),primary)
		var fg:=WHITE if active else (TEXT if info[4] else QUIET)
		var yc:=row.get_center().y
		if active:_marker(row)
		line(x+13.,row.end.y,r.end.x,row.end.y,Color(WHITE,.115))
		mono("%02d"%(i+1),x+19.,yc,16,AMBER if active else QUIET)
		_glyph(info[3],x+78.,yc,31. if tall else 27.,MOSS if info[4] else QUIET)
		txt(info[1],x+112.,yc,25 if tall else 23,fg,-1,width*.68-166.,2,not active)
		txt(info[2],r.end.x-39.,yc,19 if tall else 18,TEXT if info[4] else QUIET,1,width*.32,2,true)
		if active:icon("next",r.end.x-12.,yc,21.,MOSS)

func _settings()->void:
	var r:=pane("设置","PREFERENCES",Vector2(992,624))
	var rows:=[["quality","画面品质"],["reduced","减少闪光与震动"],["look","镜头灵敏度"],["large","大号字幕"],["captions","关键音效字幕"],["fps","显示帧率"],
		["sound","声音总开关"],["voice","人声"],["effects","音效"],["music","音乐"],["auto","对白自动继续"],["vibration","触屏振动"]]
	if g.desktop:
		rows[5]=["frame_limit","帧率上限"]
		rows[11]=["fps","显示帧率"]
		if g.sound.takes.is_empty():rows[7]=["fullscreen","全屏显示   F11"]
	var cloud:bool=g.shelf.host!=null and bool(g.shelf.host.cloudReady) and g.overlay[0].mode=="menu"
	var y:=r.position.y+(62. if mobile and not tall else 77.)
	var x:=r.position.x
	var extra:bool=g.shelf.watched
	var gutter:=62.
	var col_w:=r.size.x if tall else (r.size.x-gutter)*.5
	var count:=(15 if tall else 8)+int(extra)
	var heading:=35. if tall else (34. if mobile else 48.)
	var reserve:=heading*(2. if tall else 1.)+(65. if cloud else 0.)
	var ph:=(r.end.y-y-reserve)/count
	_setting("difficulty","战斗难度",Rect2(x,y,r.size.x,ph))
	y+=ph
	for group in 2:
		var tx:=x if tall else x+group*(col_w+gutter)
		var ty:=y+group*(heading+ph*6.) if tall else y
		var label:String=["画面与操作","声音与辅助"][group]
		var name_y:=ty+heading*.55
		txt(label,tx+15.,name_y,17,MOSS)
		blend(Rect2(tx+121.,name_y,col_w-121.,1.),Color(MOSS,.49),Color(MOSS,.07),false)
		for row in 6:
			var pair:Array=rows[group*6+row]
			if pair[0]=="voice" and g.sound.takes.is_empty():
				var center:=ty+heading+(row+.5)*ph
				txt("剧情对白",tx+15.,center,18,TEXT,-1,col_w*.55)
				txt("字幕",tx+col_w-38.,center,18,MOSS,1,col_w*.39)
				continue
			_setting(pair[0],pair[1],Rect2(tx,ty+heading+row*ph,col_w,ph))
	y+=(heading+6.*ph)*(2. if tall else 1.)
	if tall:
		_setting("cheat","开挂模式 / 一枪秒杀",Rect2(x,y,r.size.x,ph))
		y+=ph
		_setting("god","锁血模式 / 无敌不死",Rect2(x,y,r.size.x,ph))
		y+=ph
	else:
		_setting("cheat","开挂模式 / 一枪秒杀",Rect2(x,y,col_w,ph))
		_setting("god","锁血模式 / 无敌不死",Rect2(x+col_w+gutter,y,col_w,ph))
		y+=ph
	if extra:
		_setting("comic","片尾彩蛋   /   漫画画面",Rect2(x,y,r.size.x,ph))
	if cloud:
		var wid:=(r.size.x-10.)*.5
		if not g.shelf.slot.is_empty():btn("backup","备份主线",Rect2(x,r.end.y-57.,wid,57.),"cloud")
		btn("restore","读取备份",Rect2(x+wid+10.,r.end.y-57.,wid,57.),"save")

func _setting(id:String,key:String,r:Rect2)->void:
	var opt=g.automatic() if id=="auto" else g.shelf.prefs[id]
	var lit:=_lit("pref_"+id,zone("pref_"+id,r,id=="difficulty"),id=="difficulty")
	var y:=r.get_center().y
	var x:=r.position.x
	var val:=""
	var volume:=id in ["effects","music","voice"]
	var toggle:=typeof(opt)==TYPE_BOOL
	match id:
		"difficulty":val=g.DIFF[opt]
		"quality":val=g.TIERS[opt]
		"frame_limit":val=str(g.FRAME_LIMITS[opt])+" FPS"
		"look":val=["慢","中","快"][opt]
		"effects","music","voice":val="静音" if opt==0 else str(opt*25)+"%"
		_:val="开" if bool(opt) else "关"
	if lit:_marker(r)
	var head:=id=="difficulty"
	var tint:=WHITE if lit else (MOSS if not toggle or opt else QUIET)
	var margin:=r.end.x-39.
	if not toggle:
		var n:=4 if volume or id=="quality" else 3
		var v:=int(opt)+(0 if volume else 1)
		var l:=margin-99.
		for i in n:
			var at:=l-(n-i)*18.
			line(at,y,at+13.,y,tint if i<v else Color(WHITE,.19),3.)
	else:
		var at:=margin-49.
		line(at-15.,y,at+15.,y,Color(tint,.46),2.)
		dot(at+(13. if opt else -13.),y,5.1,tint)
	txt(key,x+15.,y,23 if head else 21,WHITE if lit else TEXT,-1,r.size.x-225.,1,not head and not lit)
	if head and not tall:txt("从下一场交战开始生效",x+147.,y,17,QUIET,-1,r.size.x-409.,1,true)
	txt(val,margin,y,21,tint,1,92.,1)
	if lit:icon("next",r.end.x-12.,y,18.,AMBER)
	line(x+15.,r.end.y,r.end.x,r.end.y,Color(WHITE,.145 if head else .078))

func _guide()->void:
	var r:=pane("操作指南","FIELD MANUAL",Vector2(964,615))
	var page0:int=g.info_page
	var tabs:=["交战","移动","辅助","射击","潜行","掩体","小队"]
	var entries:=[
		[["移动 / 疾跑","WASD / 按住 Shift","左摇杆推满自动疾跑","左摇杆"],["连击或射击","J / 鼠标左键","按住攻击","RB / RT"],["破甲重击","K","重击","X"],["格挡与弹反","L / 持刀时右键","盾牌","LB"],["闪避 / 前滑铲","空格 / W + 空格","闪避","B"],["特殊技 / 终结技","E / Q","技能 / 终结","Y / 十字上"],["切枪 / 切刀 / 换弹","滚轮或 2–4 / V / R","切换 / 弹匣","十字左 / A"],["瞄准 / 换肩","鼠标右键 / C","短按切镜 / 换肩","LT / LS"],["交互 / 开门","靠近后按 F","点按","A"]],
		[["天台移动","WASD","左侧摇杆","左摇杆"],["转动镜头","方向键 / 右键拖动","右侧拖动","右摇杆"],["起跳","空格","跳跃","A"],["天台冲刺","按住 Shift","点冲刺切换","按住 RB"],["回正视角","Home","回正","按下右摇杆"],["快艇转向","按住 A / D","按住左舵 / 右舵","左摇杆"],["快艇减速","S","减速","十字下"],["艇载武器切换","E","切换","Y"],["吊台移动 / 下放","W、S / 空格","前后 / 下放","上下 / A"]],
		[["门锁按键","数字键","点按设备","十字键与 A"],["关卡提示","H","提示","Y"],["重试","R","重试","X"],["示范 / 接手","C","示范","Back"],["继续对白","空格 / 点击","点空白处","A"],["切换自动对白","A","自动","自动"],["跳过场景","F","跳过","Y"],["暂停","Esc / P","暂停","Start"],["静音","M","设置","设置"]]]
	entries.append([
		["开火","左键 / J","双侧开火 / 拖动瞄准","RT / RB"],
		["瞄准","按住右键","短按切镜 / 按住瞄准","按住 LT"],
		["微调准星","移动鼠标","拖动开火或瞄准","右摇杆"],
		["左右换肩","C","换肩","按下左摇杆"],
		["艇载武器","左键开火 · E 切换","拖动开火","RT / Y"],
		["换弹","R","换弹","A"],
		["常备刀和手枪","V 刀 / 2 消音手枪","点切换或图标","十字左轮换"],
		["主武器一 / 二","3 / 4","点切换或图标","十字左轮换"],
		["换手中主武器","对准枪长按 F","长按拾取","长按 A"]])
	entries.append([
		["移动","WASD","左摇杆","左摇杆"],
		["蹲下 / 起身","Ctrl","蹲下","按下右摇杆"],
		["投掷弹壳","G","投掷","十字下"],
		["从背后制服警卫","靠近后按 F","交互","A"],
		["拖动 / 放下","F 或 H","交互","A"],
		["消音手枪","2","切换","十字左切换"],
		["操作终端 / 通过","F","交互","A"],
		["近处枪声可闻","打墙引开守卫","瞄准后开火","LT + RT"],
		["堡垒交火后","后续楼层会布防","沿途清场","沿途清场"]])
	entries.append([
		["贴住 / 松开","靠近掩体按 Z","贴靠 / 松开","十字右"],
		["横移到墙角","沿墙移动","左摇杆","左摇杆"],
		["探头瞄准","按住右键","按住瞄准","按住 LT"],
		["探头射击","左键或 J","开火","RT"],
		["缩回掩体","松开瞄准和开火","松开两键","松开双扳机"],
		["掩体内换弹","R","换弹","A"],
		["快速脱离","空格或后退","闪避或后退","B 或后退"],
		["矮墙上方射击","右键 + 左键","瞄准后开火","LT + RT"],
		["短时掩护","按住 L","按住格挡","按住 LB"]])
	entries.append([
		["跟随 / 坚守","G","指令","十字下"],
		["指定压制目标","瞄准敌人按 G","瞄准后按指令","LT + 十字下"],
		["前出到指定位置","瞄准地面按 G","瞄准后按指令","LT + 十字下"],
		["救起阿宁","贴近按 F","点按扶起","A"],
		["一起操作设备","靠近后按 F","点交互","A"],
		["同步狙击 · 先红后蓝","G 指一人，射击另一人","指令标一人，打另一人","LT + 十字下标记"],
		["引导炮火","瞄准坦克按 G","瞄准坦克点指令","LT + 十字下"],
		["投掷烟雾弹","H","点烟幕","按右摇杆"],
		["回看通话","暂停后选小队频道","小队频道","小队频道"]])
	if g.desktop:
		tabs.append("双人")
		entries.append([
			["九处小队战场","按 F2 加入或退出","键鼠配一个手柄","按 View 加入"],
			["移动 / 疾跑","WASD / Shift","周恪在左或上","左摇杆 / LB"],
			["瞄准 / 开火","右键 / 左键","邵宁在右或下","LT / RT"],
			["切枪 / 换弹","滚轮或 2–4 / R","弹匣各自保留","Y 或十字左 / X"],
			["闪避 / 滑铲","空格 / W 加空格","向前闪避可滑铲","B"],
			["换肩 / 标记","C / G","标记保持五秒","按右杆 / 十字下"],
			["烟雾掩护","H","各携一枚","十字上"],
			["分头操作 / 救援","靠近后按 F","周恪倒地限时 12 秒","靠近后按 A"],
			["暂停 / 继续","Esc","菜单由键鼠操作","Start"]])
	var width:=r.size.x
	var x:=r.position.x
	var dy:=r.position.y+76.
	var tab_width:=width/tabs.size()
	for i in tabs.size():
		chip("guide_"+str(i),tabs[i],"" if tab_width<106. else ["knife","run","gear","rifle","eye","guard","signal","play"][i],Rect2(x+tab_width*i,dy,tab_width,57.),i==page0)
	dy+=93.
	var col:=[.0,.29,.55,.806]
	var headings:=["操作","周恪 · 键鼠","配合","邵宁 · 手柄"] if page0==7 else ["操作","键鼠","触屏","手柄"]
	var active:=3 if pad else (2 if mobile else 1)
	if tall:
		txt("上行为周恪按键，下方是配合要点和邵宁按键。" if page0==7 else "上行为键鼠，下方依次为触屏、手柄。",x,dy,18,MOSS,-1,width,0,true)
	else:
		for j in 4:
			var xx:float=x+col[j]*width
			if j==active:dot(xx-12.,dy,3.4,VERMILION)
			txt(headings[j],xx,dy,17,WHITE if j==active else MOSS)
	line(x,dy+22.,r.end.x,dy+22.,RULE)
	dy+=22.
	var pitch:=(r.end.y-dy)/9.
	for i in 9:
		var data:Array=entries[page0][i]
		var center:=dy+pitch*.5
		if tall:
			txt(data[0],x,center,21,WHITE,-1,width*.37)
			txt(data[1],r.end.x,center-14.,19,TEXT,1,width*.6)
			txt(data[2]+"    /    "+data[3],r.end.x,center+14.,19,MOSS,1,width*.63,0,true)
		else:
			for j in 4:
				var hue:=WHITE if j==0 or active==j else TEXT
				txt(data[j],x+col[j]*width,center,20 if j==0 else 19,hue,-1,[.265,.242,.238,.194][j]*width,1,j!=0)
		dy+=pitch
		if i<8:line(x,dy,r.end.x,dy,Color(WHITE,.15 if (i+1)%3==0 else .064))

func _journal()->void:
	var r:=pane("行动记录","RECALL",Vector2(887,573))
	var bitmask:int=g.run.clues if g.overlay[0].mode!="menu" else g.shelf.badges
	var y:=r.position.y+113.
	var width:=r.size.x
	var x:=r.position.x
	var found:=[]
	for i in g.book.clues.size():
		if bitmask&(1<<i):found.append(i)
	if found.is_empty():
		txt("还没有记录下来的细节。",r.get_center().x,r.get_center().y,24,TEXT,0,width)
		return
	pages=7
	var id:int=g.page if found.has(g.page) else found[0]
	var pitch:=minf((r.end.y-y)/7.,58. if tall else 63.)
	var col:=width if tall else width*.39
	for j in found.size():
		var i:int=found[j]
		var row:=Rect2(x,y+j*pitch,col,pitch)
		var hover_now:=zone("clue_"+str(i),row)
		if hover_now or i==id:_marker(row,hover_now)
		var mid:=row.get_center().y
		mono("%02d"%(i+1),x+19.,mid,17,MOSS)
		txt(g.book.clues[i][1],x+63.,mid,22,WHITE if i==id or hover_now else TEXT,-1,col-105.,1,i!=id)
		if i==id:icon("next",row.end.x-19.,mid,22.,AMBER)
	var tx:=x if tall else x+col+59.
	var tw:=r.end.x-tx
	var dy:=y+pitch*found.size()+55. if tall else y+26.
	mono("%02d  /  07"%(id+1),tx,dy,17,MOSS)
	txt(g.book.clues[id][1],tx,dy+49.,34,WHITE,-1,tw)
	vert(g.book.clues[id][2],tx,dy+104.,tw,23,35.,TEXT,5 if tall else 8)

func _pause()->void:
	var r:=pane("暂停","PAUSED",Vector2(393,526))
	var prev:String=g.overlay[0].mode
	var practice:bool=prev=="fight" and g.beat.get("id","")=="range"
	var entries:=[["resume","继续","play"]]
	if prev in ["fight","work","failed"] and not (prev=="work" and g.job.done):
		var trial:bool=prev=="work" and g.job_id=="roofs" and g.training and not g.screening
		entries.append(["retry","重置这一步" if g.beat.get("id","")=="tutorial" else "重新练习" if practice else ("重新起跑" if trial else "从检查点重试"),"retry"])
		if trial and g.job and g.job.race and not g.job.race.prior.is_empty():
			entries.append(["pace","最佳残影   "+("开" if g.shelf.show_pace else "关"),"eye"])
	elif prev in ["film","logs"]:entries.append(["skip","跳过这段","skip"])
	if g.fight and g.fight.is_operation:
		if g.desktop and prev=="fight":entries.append(["local","F2   交给电脑" if g.duo.active else "F2   本机双人","play"])
	if (g.fight and g.fight.is_operation) or not g.run.get("radio_log",[]).is_empty():
		entries.append(["channel","小队频道","signal"])
	if not practice:entries.append(["journal","行动记录","journal"])
	entries.append_array([["guide","操作指南","guide"],["settings","设置","gear"],["leave","返回小队行动" if g.get("_from_squad")==true else "返回训练" if g.training and not (practice and g.range_home) else "返回首页","exit"]])
	var y:=r.position.y+(139. if tall else 109.)
	var dh:=minf(89. if tall else 70.,(r.end.y-y)/entries.size())
	for i in entries.size():
		var e:Array=entries[i]
		var zone_rect:=Rect2(r.position.x,y+i*dh,r.size.x,dh)
		btn(e[0],e[1],zone_rect,e[2],i==0,i==0,29 if i==0 else 24)
		if i==0:blend(Rect2(r.position.x+19.,zone_rect.end.y,r.size.x-19.,1.),Color(MOSS,.31),Color(MOSS,.0),false)

func _confirm()->void:
	var data:Array={
		"reset":["重新开始？","当前主线进度将被替换。训练纪录和已解锁的回放保留。","开始新行动"],
		"home":["离开当前行动？","训练和回放不改变主线进度。" if g.training else "进度保存在最近的安全位置。未完成的战斗会从开头重试。","返回"],
		"skip":["跳过这段？","继续到下一个可操作的节点。想回看可在章节回放中另行查看。","跳过"],
		"coach":["观看示范？","示范使用正常操作。可以随时接手，示范成绩不记入最快纪录。","开始示范"],
		"cloud":["读取备份？","这将替换这台设备上的主线。训练纪录和设置不变。","确认读取"]}[g.confirm_for]
	_curtain(false)
	var width:=minf(w-68.,599.)
	var x:=(w-width)*.5
	var y:=h*.5-133.
	blend(Rect2(x,y,width,1.2),Color(WHITE,.28),Color(WHITE,.04),false)
	line(x,y,x+58.,y,OXBLOOD,3.5)
	txt(data[0],x,y+61.,36,WHITE,-1,width)
	vert(data[1],x,y+119.,width-4.,22,34.,TEXT,3)
	var wid:=(width-13.)*.5
	btn("back","取消",Rect2(x,y+224.,wid,65.),"",true)
	btn("accept",data[2],Rect2(x+wid+13.,y+224.,wid,65.),"",false,true)
