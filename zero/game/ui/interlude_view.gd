## Fitted original artwork with game typesetting. Portrait displays move
## the dialogue below the drawing instead of cropping a speaker away.
extends RefCounted
const PAPER:=Color("fff9eb")
const GLASS:=Color("afdbbd")
const STEEL:=Color("bad3ea")
const OIL:=Color("11191e")
const SHADE:=Color("080d12")
const TINT:={"邵宁":GLASS,"周恪":Color("ffdda4"),"郑班长":STEEL}

func _picture(ui,art:Texture2D,prior:Texture2D,alpha:float,tall:bool)->Rect2:
	var screen:Rect2=ui.frame
	var scale:=minf(screen.size.x/16.,screen.size.y/9.)
	var size:=Vector2(16.,9.)*scale
	var page:=Rect2(screen.position+Vector2((screen.size.x-size.x)*.5,(screen.size.y-size.y)*(.36 if tall else .31)),size)
	ui.blend(screen,OIL,SHADE)
	if art and (tall or size.x<screen.size.x-3.):
		# Project a single narrow, mip-filtered colour strip under the
		# letterbox. It follows the scene without an extra viewport.
		var sample_area:=Rect2(art.get_size()*.43,art.get_size()*.14)
		ui.draw_texture_rect_region(art,screen,sample_area,Color(.39,.46,.48,.23))
		ui.blend(screen,Color(SHADE,.25),Color(SHADE,.74))
	if prior and alpha<1.:ui.draw_texture_rect(prior,page,false)
	if art:ui.draw_texture_rect(art,page,false,Color(Color.WHITE,alpha if prior else 1.))
	if size.x<screen.size.x-2.:
		var trim:=size.x*.094
		ui.veil(Rect2(page.position.x,page.position.y,trim,size.y),Color(OIL,.83))
		ui.veil(Rect2(page.end.x-trim,page.position.y,trim,size.y),Color(OIL,.83),false,true)
	if not tall:
		var dim:float=minf(ui.h*.236,164.)
		ui.veil(Rect2(ui.left,ui.top,screen.size.x,dim),Color(SHADE,.80),true)
	else:
		ui.blend(Rect2(ui.left,page.end.y,screen.size.x,ui.bottom-page.end.y),Color("18252b"),SHADE)
	return page

func _header(ui,page:Rect2,leaf:Array,left:float,right:float,portrait:bool)->void:
	var h:=61. if portrait else 54.
	var y:float=maxf(52.,page.position.y-54.) if portrait else 43.
	var small:=21 if portrait else 18
	var hover:bool=ui.zone("skip",Rect2(right-130.,y-h*.5,144.,h))
	ui.stamp(left+13.,y,21.,ui.VERMILION)
	var book=ui.g.pages20
	var load_width:=170. if book.preparing and right-left>675. else .0
	if book.preparing:
		var end:=right-158. if load_width>0. else right-12.
		var base:=y+17. if load_width>0. else y+24.
		if load_width>0.:
			ui.txt("加载后自动进入" if book.confirmed else "正在加载",end,y,small-1,ui.TEXT,1,156.,2)
		elif book.confirmed:
			ui.txt("已确认",right-145.,y,small-2,ui.TEXT,1,82.,2)
		ui.line(end-137.,base,end,base,STEEL,2.)
		ui.line(end-137.,base,end-137.+maxf(2.,137.*book.fraction),base,ui.VERMILION,3.)
	var start:=left+43.
	var title:String=leaf[0]
	var limit:=minf(ui.measure(title,small),right-start-304.)
	ui.txt(title,start,y,small,PAPER,-1,limit,2)
	var bar:=start+limit+17.
	ui.line(bar-3.,y+9.,bar+3.,y-9.,ui.VERMILION,2.)
	ui.txt(leaf[1],bar+18.,y,small,ui.TEXT,-1,maxf(1.,right-154.-bar-load_width),2,true)
	var col:Color=PAPER if not hover else GLASS
	if not ui.mobile or ui.pad:ui.mono("Y" if ui.pad else "F",right-94.,y,16,col,0)
	ui.txt("跳过",right-38.,y,small,col,1,66.,2)
	ui._glyph("skip",right-10.,y,22.,col)
	if hover:ui.line(right-75.,y+20.,right,y+20.,ui.VERMILION,2.)

func _navigation(ui,left:float,right:float,index:int,total:int,portrait:bool)->void:
	var y:float=ui.h-(54. if portrait else 47.)
	var middle:float=ui.w*.5
	var active:bool=ui.zone("next",Rect2(.0 if index==0 else middle,.0,ui.w if index==0 else middle,ui.h),true)
	var back:bool=index>0 and ui.zone("prev",Rect2(.0,.0,middle,ui.h))
	var col:Color=GLASS if active else PAPER
	var px:=23 if portrait else 19
	var next:String="继续行动" if index==total-1 else "下一页"
	var label_x:=right-37.
	var lx:float=label_x-ui.measure(next,px)
	var lane:float=left if portrait else right-248.
	if total>1:
		if index>0:
			# The visible arrow is near the counter on desktop, outside
			# the left half of the screen. Give it a matching hit area.
			if not portrait:
				var prev:bool=ui.zone("prev",Rect2(lane-21.,y-29.,58.,58.))
				back=back or prev
			ui._glyph("back",lane+10.,y,23.,GLASS if back else PAPER)
			if portrait:ui.txt("上一页",lane+33.,y,px,PAPER,-1,100.,2)
		var cx:=middle if portrait else minf(lx-73.,right-164.)
		ui.mono("%02d"%(index+1),cx-12.,y,18,PAPER,1)
		ui.line(cx-4.,y+9.,cx+3.,y-9.,ui.VERMILION,2.)
		ui.mono("%02d"%total,cx+12.,y,16,ui.TEXT,-1)
	if ui.pad:ui.mono("A",lx-14.,y,17,col,1)
	ui.txt(next,label_x,y,px,col,1,120.,2)
	ui._glyph("next",right-10.,y,24.,col)
	ui.line(lx,y+21.,right,y+21.,ui.VERMILION if active else Color(PAPER,.54),2.)

func paint(ui,art:Texture2D,prior:Texture2D,leaf:Array,rows:Array[Dictionary],index:int,total:int,alpha:float)->void:
	var portrait:bool=ui.tall
	var page:=_picture(ui,art,prior,alpha,portrait)
	var left:float=maxf(32. if portrait else 49.,page.position.x+33.)
	var right:float=minf(ui.w-(32. if portrait else 49.),page.end.x-33.)
	var large:bool=ui.g.shelf.prefs.large
	var px:=30 if large and portrait else 27 if large or portrait else 24
	var small:=21 if portrait else 19
	var marks:=float(small*3+30)
	var step:=float(px)*1.34
	var gap:=14. if portrait else 6.
	var width:=right-left-marks-(.0 if portrait else 280.)
	var sets:=[]
	var lines:=0
	for row in rows:
		var parts:PackedStringArray=ui._caption_layout(row.text,width,px)
		sets.append(parts)
		lines+=parts.size()
	var height:=lines*step+gap*maxi(rows.size()-1,0)
	var y:float=ui.h-height-26.
	if portrait:y=page.end.y+maxf(22.,(ui.h-100.-page.end.y-height)*.34)
	if not portrait:
		var band:=minf(126.,ui.h*.19)
		ui.blend(Rect2(ui.left,y-band,ui.frame.size.x,band+step*.5),Color(SHADE,.0),Color(SHADE,.82))
		ui.blend(Rect2(ui.left,y+step*.5,ui.frame.size.x,ui.bottom-y-step*.5),Color(SHADE,.82),Color(SHADE,.96))
	for i in rows.size():
		var who:String=rows[i].who
		var tint:Color=TINT.get(who,STEEL)
		var cy:=y+step*.5
		ui.txt(who,left,cy,small,tint,-1,marks-28.,2)
		ui.line(left+marks-18.,cy-8.,left+marks-18.,cy+8.,Color(tint,.72),1.7)
		for text in sets[i]:
			ui.txt(text,left+marks,y+step*.5,px,PAPER,-1,width+3.,2)
			y+=step
		y+=gap
	# The arrow hit targets cover the entire sheet. Register the skip
	# control last, so its smaller hit area takes precedence.
	_navigation(ui,left,right,index,total,portrait)
	_header(ui,page,leaf,left,right,portrait)
