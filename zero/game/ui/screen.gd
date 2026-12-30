extends "res://ui/action.gd"
var _operations:=preload("res://front/board.gd").new()
var _missions:=preload("res://front/command_hud.gd").new()
func _failed()->void:
	_curtain(true)
	_edge()
	var wd:=minf(w-74.,556.)
	var x:=(w-wd)*.5
	var y:=h*.5-174.
	mono("SIGNAL LOST     /     %02d"%(g.beat.get("index",g.run.stage)+1),x,y,16,ALERT)
	txt("行动中断" if g.job_id in ["skiff","gondola"] or g.beat.id=="inspection" else "交战中断",x,y+56.,42,WHITE)
	line(x,y+101.,x+wd,y+101.,RULE)
	var desc:String="快艇受损  /  从上个航段继续" if g.job_id=="skiff" else "吊台被击中。火箭弹出膛后，往空轨道挪。" if g.job_id=="gondola" else g.beat.task
	vert(desc,x,y+144.,wd-12.,22,32.,TEXT,3)
	btn("retry","从这里重试",Rect2(x,y+238.,wd,67.),"retry",true,true,24,"A" if pad else "" if mobile else "R")
	btn("settings","调整难度",Rect2(x,y+317.,wd*.49,60.),"gear",false,false,20)
	btn("leave","离开",Rect2(x+wd*.51,y+317.,wd*.49,60.),"exit",false,false,20)
func _race_result()->void:
	var lap:Dictionary=g.summary.lap
	var old:Dictionary=g.summary.prior
	var stats:bool=not old.is_empty()
	var width:=minf(w-72.,803.)
	var x:=(w-width)*.5
	var y:=h*.5-(383. if tall else 268.)
	var gap:=66. if tall else 43.
	var span:=width*.70
	var col:Color=MOSS if g.new_best else AMBER
	mono("TIME TRIAL   /   302 M",x,y,17,col)
	txt("刷新个人最佳" if g.new_best else "计时赛完成",x+width,y,20,col,1)
	var award:bool=g.Store.Race.awarded(lap.time,lap.route,g.summary.faults)
	txt("天台竞速",x,y+63.,39,WHITE)
	if award:
		var r:=Rect2(x+176.,y+41.,69.,46.)
		slat(r,AMBER,7.)
		mono("S+",r.get_center().x,r.get_center().y,28,DARK,0)
	mono(g.Store.Race.clock(lap.time),x+width,y+63.,46,WHITE,1,width*.56)
	txt("跳跃 %d 次     落空 %d 次"%[g.job.player.jumps,g.summary.faults],x,y+122.,20,TEXT,-1,width*.64)
	txt("两次抄近路" if lap.route==3 else "全程常规道" if lap.route==0 else "一次抄近路",x+width,y+122.,19,MOSS,1)
	y+=174. if tall else 165.
	line(x,y-20.,x+width,y-20.,RULE)
	txt("路段",x,y,17,QUIET)
	txt("分段用时",x+span,y,17,QUIET,1)
	txt("与最佳局相比" if stats else "累计用时",x+width,y,17,QUIET,1)
	for i in 5:
		var part:float=lap.splits[i]-(lap.splits[i-1] if i else 0.)
		var label:String=g.Store.Race.SECTION[i]
		if i in [1,3]:
			label=("检修梁" if lap.route&(1 if i==1 else 2) else "常规道")+"  "+str(1 if i==1 else 2)
		var dy:=y+gap*(i+1)
		line(x,dy+gap*.47,x+width,dy+gap*.47,Color(WHITE,.109))
		mono("0%d"%(i+1),x,dy,17,QUIET)
		txt(label,x+41.,dy,21,WHITE,-1,width*.43-41.)
		mono(g.Store.Race.clock(part),x+span,dy,20,WHITE,1,width*.24)
		if stats:
			var before:float=old.splits[i]-(old.splits[i-1] if i else 0.)
			mono(g.Store.Race.diff(part-before),x+width,dy,21,MOSS if part<=before else AMBER,1,width*.25)
		else:mono(g.Store.Race.clock(lap.splits[i]),x+width,dy,20,TEXT,1,width*.25)
	y+=gap*5.+(64. if tall else 44.)
	var beam_count:int=int(bool(lap.route&1))+int(bool(lap.route&2))
	var badge:=Rect2(x,y-17.,52.,34.)
	draw_rect(badge,AMBER if award else Color("253c46"))
	mono("S+",badge.get_center().x,y,19,DARK if award else TEXT,0)
	var segment:=(width-64.)/3.
	for i in 3:
		var label:String=["%d 秒内"%g.Store.Race.TARGET,"零落空","窄梁  %d / 2"%beam_count][i]
		var ok:bool=[lap.time<=g.Store.Race.TARGET+.00001,g.summary.faults==0,beam_count==2][i]
		var left0:=x+64.+i*segment
		var hue:Color=MOSS if ok else QUIET
		var tx:=left0+14.
		if ok:
			line(tx-6.,y,tx-2.,y+4.,hue,2.7)
			line(tx-2.,y+4.,tx+6.,y-5.,hue,2.7)
		else:line(tx-6.,y,tx+6.,y,QUIET,2.)
		txt(label,tx+18.,y,18,hue,-1,segment-40.)
	y+=41. if tall else 36.
	if stats:txt("全程比上次最佳"+("快 " if g.new_best else "慢 ")+"%.2f 秒"%absf(lap.time-old.time) if absf(lap.time-old.time)>.005 else "追平个人最佳",x,y,20,col)
	elif lap.tape!="":txt("本机已保存最佳残影，下次可以跟自己竞速。",x,y,18,MOSS,-1,width)
	y+=43. if tall else 31.
	btn("return","返回训练",Rect2(x,y,width*.43,64.),"back")
	btn("retry","再跑一局",Rect2(x+width*.45,y,width*.55,64.),"retry",true,true)

func _result()->void:
	var complete:bool=g.mode=="complete"
	var training:bool=g.training
	var is_combat:bool=g.beat.kind in ["fight","inspection","operation"]
	var replay:bool=g.screening
	var width:=minf(w-72.,779.)
	var x:=(w-width)*.5
	var y:=h*.5-(243. if not tall else 326.)
	var stats:=[]
	_curtain(not complete)
	if complete:blend(frame,Color("19241aaa"),Color("100f0c44"))
	_edge()
	if not complete and g.summary.has("lap") and not g.summary.lap.is_empty():
		_race_result()
		return
	if complete:
		title_art(Vector2(x-4.,y),388.)
		y+=130.
		txt("片尾回放" if replay else "行动记录",x,y,24,AMBER)
		if not replay:stats=[["时长",format_time(g.run.elapsed)],["制敌",str(g.run.kills)],["完美防御",str(g.run.perfects)],["最高连击",str(g.run.best)]]
	else:
		var art:String="小队行动   /   全程" if g.summary.get("convoy",false) else g.beat.place if is_combat else g.beat.title
		mono("DEBRIEF   /   TRAINING",x,y,17,AMBER)
		txt(art,x,y+67.,42,WHITE,-1,width-45.)
		y+=127.
		var detail:String="已完成示范" if g.summary.aided else ("刷新纪录" if g.new_best else "训练完成")
		if g.summary.has("infiltrated"):
			detail="交火后脱身" if g.summary.infiltrated else "正面突破"
			if g.summary.faults==0:detail="零警报" if g.summary.contact>0 else "零警报   /   无接触"
			if g.summary.drags>0:detail+="    ·    转移守卫 %d"%g.summary.drags
		txt(detail,x,y,23,AMBER,-1,width-7.)
		stats=[["用时",format_time(g.summary.time)],["完美防御" if is_combat else "目标得分",str(g.summary.score)],["连击" if is_combat else "失误",str(g.summary.faults)]]
		if g.summary.has("infiltrated"):stats=[["用时",format_time(g.summary.time)],["无声制服",str(g.summary.score)],["触发警报",str(g.summary.faults)]]
		if g.summary.get("paired",false):
			stats=[["用时",format_time(g.summary.time)],["共同制敌",str(g.summary.score)],["救起队友",str(g.summary.faults)]]
	line(x,y+39.,x+width,y+39.,RULE)
	var stack:=tall
	var count:=maxi(1,stats.size())
	for i in stats.size():
		var xx:=x+(i%2 if stack else i)*(width/(2 if stack else count))
		var yy:=y+82.+(i/2*95. if stack else 0.)
		txt(stats[i][0],xx,yy,18,QUIET)
		mono(stats[i][1],xx,yy+37.,32,WHITE)
	y+=280. if stack and not replay else 181.
	if replay:y-=67.
	line(x,y-16.,x+width,y-16.,RULE)
	var txt1:="章节列表" if replay else ("返回首页" if complete else "返回小队行动" if g.get("_from_squad")==true else "返回训练")
	btn("return",txt1,Rect2(x,y+22.,width,65.),"back",true,true)
	if complete:
		var cw:=(width-24.)/3.
		for i in 3:
			btn(["theatre","view","again"][i],["剧情连播","重看密室","最后一幕"][i],Rect2(x+i*(cw+12.),y+100.,cw,60.),["memory","play","retry"][i],false,false,20)
	else:btn("retry","从机场重来" if g.summary.get("convoy",false) else "再来一次",Rect2(x,y+100.,width,60.),"retry")
func _draw()->void:
	if not g:return
	fit()
	pages=1
	if g.transfer.active and (g.transfer.crossing or g.transfer.board!=null or (g.transfer.phase<5 and g.transfer.age>=.14)):
		g.transfer.paint(self)
		return
	match g.mode:
		"menu":_menu()
		"work":_job()
		"brief":_brief()
		"fight","walk":
			if g.fight.get("is_operation")==true and g.get("duo")!=null and g.duo.active:
				_optic_box=Rect2()
				g.duo.paint(self)
			else:
				_fight()
				if g.fight.get("is_operation")==true:_missions.paint(self,g.fight)
		"pause":_pause()
		"squad":_operations.paint(self)
		"library":_library()
		"journal":_journal()
		"channel":_missions.transcript(self)
		"film":_film()
		"logs":_archives()
		"choice":_choice()
		"passage":_transit()
		"guide":_guide()
		"confirm":_confirm()
		"settings":_settings()
		"credits":_end()
		"failed":_failed()
		"result","complete":_result()
		"black":draw_rect(frame,BLACK)
	if g.mode in ["fight","walk","passage"] and g.line_left>0.:_field_words()
	if g.message_time>0.:
		var width:=minf(w-64.,measure(g.message,20)+80.)
		var r:=Rect2((w-width)*.5,h*.21-23.,width,55.)
		_shade_at(r,.74)
		line(r.position.x,r.position.y,r.end.x,r.position.y,MOSS,2.)
		txt(g.message,w*.5,r.get_center().y,20,WHITE,0,width-16.)
	elif not g.shelf.durable and g.mode=="menu":
		txt("当前设备无法保存进度",w*.5,h-92.,18,ALERT,0,w-66.,4)
	if g.shelf.prefs.fps and not g.mode in ["black","credits","film"]:
		mono(str(Engine.get_frames_per_second())+" FPS",w-8.,h-11.,12,MOSS,1)
	if g.transfer.active:g.transfer.paint(self)
