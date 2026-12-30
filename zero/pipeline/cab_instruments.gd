## Offline atlas of the two physical displays beside the neural chair.
## Use the Compatibility renderer with a display, at any window size:
## godot --path game --script ../pipeline/cab_instruments.gd
extends SceneTree

class Displays extends Node2D:
	const CJK=preload("res://ui/body.otf")
	const MONO=preload("res://ui/mono.ttf")
	const BASE=Color("091922")
	const SEA=Color("0d2936")
	const PANEL=Color("112b35")
	const LINE=Color("385968")
	const MID=Color("759ca6")
	const PAPER=Color("c9e5e7")
	const MINT=Color("75e7d6")
	const GOLD=Color("ffb455")
	const PIN=Color("ff8057")

	func text(s:String,x:float,y:float,size:int,c:Color,mono:=false,align:=0)->void:
		var face:Font=MONO if mono else CJK
		var length:=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		draw_string(face,Vector2(x-align*length*.5,y+(face.get_ascent(size)-face.get_descent(size))*.5),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

	func line(a:Vector2,b:Vector2,c:Color,width:=1.)->void:
		draw_line(a,b,c,width,true)

	func grid(origin:Vector2,span:Vector2,step:int,weight:float)->void:
		for i in range(0,int(span.x)+1,step):
			var start:=origin+Vector2.RIGHT*i
			line(start,start+Vector2.DOWN*span.y,Color(LINE,weight*(1. if i%(step*4)==0 else .42)))
		for j in range(0,int(span.y)+1,step):
			var start:=origin+Vector2.DOWN*j
			line(start,start+Vector2.RIGHT*span.x,Color(LINE,weight*(1. if j%(step*4)==0 else .42)))

	func halo(p:Vector2,r:float,color:Color)->void:
		draw_circle(p,r*2.6,Color(color,.08),true,-1.,true)
		draw_circle(p,r*1.74,Color(color,.13),true,-1.,true)
		draw_circle(p,r,color,true,-1.,true)

	func header(title:String,tag:String,code:String)->void:
		draw_rect(Rect2(0,0,1024,576),BASE)
		draw_rect(Rect2(0,0,1024,76),PANEL)
		for j in 5:
			var h:float=[9.,18.,31.,15.,8.][j]
			draw_rect(Rect2(31.+7.*j,38.-h*.5,4.,h),MINT)
		text(title,88,36,33,PAPER)
		text(tag,249,39,20,MID,true)
		halo(Vector2(816,38),4.,MINT)
		text(code,985,39,19,MINT,true,2)
		line(Vector2(27,76),Vector2(997,76),LINE,2.)
		line(Vector2(28,76),Vector2(181,76),MINT,3.)
		for x in range(32,996,12):
			line(Vector2(x,551),Vector2(x,551-(14. if (x-32)%60==0 else 6.)),MID,1.7)

	func metric()->void:
		header("战神计划","/  A02    NEURAL RESPONSE","LINK  /  04")
		draw_rect(Rect2(26,99,661,411),Color("0c222d"))
		grid(Vector2(38,111),Vector2(636,380),19,.79)
		text("周恪",53,137,29,PAPER)
		text("/  极端压力测试",141,138,22,MID)
		text("REC   01",664,138,17,MINT,true,2)
		line(Vector2(43,174),Vector2(665,174),LINE)
		line(Vector2(43,337),Vector2(665,337),LINE)
		for j in 2:
			var hue:=MINT if j==0 else GOLD
			var baseline:=277. if j==0 else 432.
			text("心率" if j==0 else "神经活动",53,198+j*163,18,hue)
			text("ECG   /   01" if j==0 else "EEG   /   02",657,198+j*163,16,MID,true,2)
			var wave:=PackedVector2Array()
			for k in 613:
				var a:=fposmod((k+20.)*.054,TAU)
				var v:=exp(-pow((a-2.)/.45,2.))*.15-exp(-pow((a-2.73)/.18,2.))*.33+exp(-pow((a-3.04)/.145,2.))*.93-exp(-pow((a-3.39)/.21,2.))*.39+exp(-pow((a-4.79)/.49,2.))*.25
				if j==1:
					var envelope:=.45+.25*sin(k*.081)+.21*cos(k*.15)
					v=(sin(k*.206)*.69+.23*cos(k*.49)+.38*cos(k*.984)+.13*sin(k*2.1))*envelope
				wave.append(Vector2(51+k,baseline-v*58.))
			draw_polyline(wave,Color(hue,.09),11.,true)
			draw_polyline(wave,Color(hue,.19),6.,true)
			draw_polyline(wave,hue,2.75 if j==0 else 1.91,true)
		draw_rect(Rect2(712,99,285,411),PANEL)
		text("综合评级",854,133,23,PAPER,false,1)
		var center:=Vector2(854,248)
		for i in 52:
			var d:=Vector2.from_angle(PI*.76+1.48*PI*i/51.)
			line(center+d*(80 if i%4 else 74),center+d*88.,GOLD if i<49 else LINE,3.)
		draw_arc(center,67,PI*.76,PI*2.24,60,Color(GOLD,.49),1.6,true)
		text("S+",856,245,79,GOLD,true,1)
		text("战术表现",854,354,25,PAPER,false,1)
		text("400%",854,411,67,MINT,true,1)
		for i in 24:
			draw_rect(Rect2(748+i*9,470,6,13),MID if i<6 else MINT)
		draw_rect(Rect2(744,461,61,31),PAPER,false,1.4)
		for i in 3:
			draw_rect(Rect2(668,228+40*i,7,16),MINT)

	func route()->void:
		header("港区地下","/  04   SERVICE CHANNEL","NORTH  /  04")
		draw_rect(Rect2(25,97,974,413),SEA)
		for k in 10:
			var coast:=PackedVector2Array()
			for i in 118:
				var x:=i*8.+42.
				var y:=169.+k*28.+34.*cos(x*.009+.047*k)+15.*sin(.023*x)+18.*cos(.035*x+.244*k)
				coast.append(Vector2(x,y))
			draw_polyline(coast,Color("1a4151"),1.75,true)
		# Quay teeth, warehouses and two breakwaters, drawn in plan.
		var land:=Color("21424d")
		var road:=Color("315461")
		var pier:=Color("52727b")
		var dry:=Color("172e3b")
		draw_rect(Rect2(25,97,311,109),land)
		draw_rect(Rect2(25,188,172,66),land)
		draw_rect(Rect2(450,97,549,117),land)
		draw_rect(Rect2(742,171,257,339),land)
		draw_rect(Rect2(358,387,489,123),land)
		draw_rect(Rect2(536,315,264,96),land)
		for j in 4:
			draw_rect(Rect2(54+j*78,192,44,94),land)
			draw_rect(Rect2(59+j*78,122,34,112),dry)
			draw_rect(Rect2(67+j*78,122,5,126),pier)
		for i in 7:
			var x:=463+i*76
			draw_rect(Rect2(x,115,65,37),road)
			draw_rect(Rect2(x,162,65,24),dry)
		for j in 4:
			for i in 2:draw_rect(Rect2(880+i*53,218+j*71,42,49),road)
		for j in 8:draw_rect(Rect2(386+j*55,442,43,48),road)
		draw_polyline(PackedVector2Array([Vector2(358,510),Vector2(358,387),Vector2(536,387),Vector2(536,315),Vector2(742,315),Vector2(742,214),Vector2(450,214),Vector2(450,97)]),pier,4.)
		for x in [739,837,859]:line(Vector2(x,123),Vector2(x,482),road,4.)
		line(Vector2(575,410),Vector2(973,410),road,8.)
		line(Vector2(575,419),Vector2(973,419),pier,2.)
		grid(Vector2(25,97),Vector2(968,408),32,.44)
		var target:=Vector2(808,264)
		var course:=PackedVector2Array([Vector2(142,425),Vector2(231,425),Vector2(360,347),Vector2(451,347),Vector2(513,264),target])
		draw_polyline(course,Color(MINT,.14),17.,true)
		draw_polyline(course,MINT,4.,true)
		for i in range(1,course.size()):
			var a:=course[i-1]
			var b:=course[i]
			var f:=a.lerp(b,.65)
			var d:=(b-a).normalized()
			var p:=d.orthogonal()
			draw_colored_polygon([f+d*11.,f-d*9.+p*10.,f-d*6.,f-d*9.-p*10.],PAPER)
		halo(course[0],8.,MINT)
		draw_circle(course[0],16.,MINT,false,2.,true)
		draw_circle(course[3],16.,GOLD,false,2.5,true)
		halo(course[3],7.,GOLD)
		halo(target,10.,PIN)
		draw_circle(target,23.,PIN,false,2.6,true)
		for i in 4:
			var d:=Vector2.from_angle(PI*.5*i)
			line(target+d*20.,target+d*34.,PIN,4.)
		var labels:=[["快艇",Vector2(140,374),MINT],["入口",Vector2(418,302),GOLD],["检修线",Vector2(628,222),PAPER],["指挥部",Vector2(807,336),PIN]]
		for row in labels:
			var s:String=row[0]
			var p:Vector2=row[1]
			var w:=s.length()*29.+30.
			draw_rect(Rect2(p-Vector2(w*.5,21),Vector2(w,42)),Color(BASE,.95))
			text(s,p.x,p.y,28,row[2],false,1)
		text("N",963,135,20,PAPER,true,1)
		draw_colored_polygon([Vector2(963,153),Vector2(950,193),Vector2(963,185),Vector2(976,193)],PAPER)

	func _draw()->void:
		metric()
		draw_set_transform(Vector2(0,576))
		route()

func _initialize()->void:build.call_deferred()

func build()->void:
	var canvas:=SubViewport.new()
	canvas.size=Vector2i(1024,1152)
	canvas.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	canvas.add_child(Displays.new())
	for i in 3:await RenderingServer.frame_post_draw
	var art:=canvas.get_texture().get_image()
	var path:="res://shots/cab_instruments.webp"
	if art==null or art.save_webp(path,false)!=OK:
		push_error("Display texture export failed")
		quit(1)
		return
	print("Printed ",path,"  ",art.get_size())
	canvas.free()
	quit()
