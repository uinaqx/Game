## Current magazine and short-lived weapon selection. Gun order belongs to
## the simulation so direct taps always have the same meaning as number keys.
extends RefCounted
const H=preload("res://ui/console.gd")
const Kit=preload("res://combat/loadout.gd")
const Sights=preload("res://ui/sights.gd")

# Right-facing cutouts in an 80 × 36 view. Emphasise the stock, magazine,
# fore-end and sights so the outline still reads at phone resolution.
const PROFILE:={
	"knife":[3,13,7,11,9,13,25,13,26,8,30,8,31,13,58,13,62,15,79,15,
		68,20,56,23,34,23,31,21,30,27,26,27,25,22,20,22,18,20,15,22,6,22,3,20],
	"pistol":[17,6,21,6,21,3,25,3,25,6,55,6,55,4,58,4,58,6,61,6,61,15,
		46,15,42,18,40,24,30,24,27,34,13,34,19,18,15,17,15,13],
	"rifle":[1,11,17,11,19,13,24,13,24,9,28,9,28,6,34,6,34,10,53,10,57,6,
		59,6,59,12,73,12,73,11,79,11,79,16,73,16,73,15,59,15,57,18,
		44,18,45,24,49,29,40,33,36,21,30,21,27,31,20,30,24,19,19,17,14,18,2,25],
	"sniper":[1,16,11,13,16,13,16,16,22,16,25,12,27,12,27,8,18,8,18,3,
		25,3,25,5,32,5,32,2,36,2,36,5,41,5,46,2,48,2,48,10,41,8,39,8,39,12,
		52,12,54,14,73,14,73,12,79,12,79,18,73,18,73,17,52,17,49,19,41,19,
		40,26,32,26,32,20,27,20,25,30,19,30,21,20,13,21,2,27],
	"shotgun":[1,18,14,18,22,13,26,10,73,10,75,7,77,7,77,10,79,10,79,14,
		72,14,72,17,59,17,58,20,38,20,36,17,31,17,28,21,21,21,20,18,2,30],
	"smg":[7,11,26,11,28,7,33,7,34,4,42,4,42,8,57,8,59,5,62,5,62,12,
		70,12,70,16,62,16,60,20,53,20,55,31,49,31,46,19,38,19,34,34,24,34,
		28,20,25,17,12,17,10,25,7,25],
	"lmg":[1,10,15,10,18,12,22,12,24,8,33,8,36,3,48,3,51,8,58,8,61,11,
		66,11,66,8,68,8,68,13,78,13,78,17,66,17,64,19,62,19,68,28,65,30,57,20,
		52,20,52,33,34,33,34,21,28,21,26,30,19,30,22,19,16,18,2,24]
}
var _profiles:Dictionary={}
var _source:=0
var _hand:=""
var _changed:=-INF

func _init()->void:
	for name in PROFILE:
		var path:=PackedVector2Array()
		var points:Array=PROFILE[name]
		for i in range(0,points.size(),2):
			path.append(Vector2(points[i]-40.,points[i+1]-18.))
		_profiles[name]=path

func glyph(ui:H,hand:String,at:Vector2,width:float,tint:Color,muffled:=false)->void:
	var k:=width/80.
	if muffled:at.x-=6.*k
	var tx:=Transform2D(Vector2.RIGHT*k,Vector2.DOWN*k,at)
	var shape:PackedVector2Array=tx*_profiles[hand]
	ui.draw_colored_polygon(shape,tint)
	shape.append(shape[0])
	ui.draw_polyline(shape,tint,.81,true)
	var inset:=Color(H.SMOKE,.73*tint.a)
	match hand:
		"pistol":
			ui.draw_line(tx*Vector2(-9,2),tx*Vector2(-3,2),inset,4.*k,true)
			if muffled:ui.draw_line(tx*Vector2(20,-8),tx*Vector2(41,-8),tint,6.*k,true)
		"knife":ui.draw_line(tx*Vector2(-6,2),tx*Vector2(17,2),inset,1.6*k,true)
		"sniper":ui.draw_line(tx*Vector2(-10,-8),tx*Vector2(-4,-8),inset,3.*k,true)
		"lmg":ui.draw_line(tx*Vector2(-2,-11),tx*Vector2(7,-11),inset,3.*k,true)
		"shotgun":
			for i in 3:
				var start:=Vector2(3.+i*5.,-3)
				ui.draw_line(tx*start,tx*(start+Vector2.DOWN*5.),inset,1.6*k,true)

func _magazine(ui:H,sim,at:Vector2,width:float)->void:
	var p:Dictionary=sim.player
	if p.reload>0.:
		ui.mono("%.1fs"%(.1*ceilf(p.reload*10.)),at.x+216.,at.y-24.,22,H.AMBER,1,72.)
		ui.progress(at,width,Sights.reload_fraction(p),H.AMBER,6.)
		return
	var ink:=H.WHITE
	if Sights.low_ammo(p):ink=H.ALERT if p.ammo<=0 else H.AMBER
	ui.mono("%02d"%p.ammo,at.x+147.,at.y-25.,31,ink)
	ui.mono("/%02d"%p.capacity,at.x+187.,at.y-22.,16,H.TEXT)
	# A long belt needs groups at small scales. The last partly filled
	# segment still measures the exact number of rounds in the belt.
	var group:=5 if p.capacity>40 and width*ui.ui_scale/p.capacity<3. else 1
	var stride:float=width*group/p.capacity
	var spent:=Color(H.WHITE,.24)
	var trail:=spent
	if ink==H.WHITE and not ui.g.shelf.prefs.reduced and sim.shot_age<.18 and not sim.last_shot.get("ability",false):
		trail=H.AMBER.lerp(spent,smoothstep(.0,.18,sim.shot_age))
	for i in range(0,p.capacity,group):
		var notch:=minf(stride*.42,3.4 if (i+group)%5==0 else 1.7)
		var segment:=Rect2(at.x+stride*i/group,at.y,stride-notch,5.)
		var fraction:=clampf(float(p.ammo-i)/group,0.,1.)
		if fraction<1.:ui.draw_rect(segment,trail if i==p.ammo else spent)
		if fraction>0.:
			segment.size.x*=fraction
			ui.draw_rect(segment,ink)
	if p.reload_saved>0. and p.ammo<p.capacity:
		ui.progress(at+Vector2.DOWN*8.,width,p.reload_saved,H.AMBER,2.)

func paint(ui:H,sim,training_range:bool,panels:Array[Rect2])->void:
	var p:Dictionary=sim.player
	var touch:=ui.mobile and not ui.pad
	var gun:bool=p.hand!="knife"
	var ready:bool=sim.weapons_ready and p.gun!=""
	var muffled:bool=p.hand=="pistol" and p.get("suppressed",false)
	var x:=23.
	var y:=109. if touch or ui.tall else ui.h-88.
	var width:=280. if gun else (203. if ready else 163.)
	var rect:=Rect2(x,y,width,62.)
	var hot:=ready and ui.zone("switch",rect)
	if not ready:panels.append(rect)
	ui._shade_at(rect,.7 if hot else .61,true)
	var cy:=y+(23. if gun else 31.)
	glyph(ui,p.hand,Vector2(x+42.,cy),58.,H.MOSS if muffled else H.AMBER,muffled)
	var title:String="消音手枪" if muffled else H.WEAPONS[p.hand]
	ui.txt(title,x+78.,cy,19 if ui.g.shelf.prefs.large else 18,H.WHITE,-1,76.,2)
	if gun:_magazine(ui,sim,Vector2(x+14.,y+48.),width-28.)
	if ready:
		if touch:ui.txt("切换",rect.end.x-25.,cy,17,H.AMBER if hot else H.TEXT,0,37.,2)
		else:ui.keycap("←" if ui.pad else "X",rect.end.x-25.,cy,28.,hot)
	# The combat timer stops when a room is clear. Use HUD time so the
	# strip also expires while walking to an exit or crossing a walkway.
	if _source!=sim.get_instance_id():
		_source=sim.get_instance_id()
		_changed=ui.clock if sim.stats.switch>0 else -INF
	elif _hand!=p.hand:_changed=ui.clock
	_hand=p.hand
	var age:=ui.clock-_changed
	var span:=2.3 if touch else 1.65
	if ready and age<span:_strip(ui,sim,training_range,1.-smoothstep(span-.28,span,age),panels)

func _strip(ui:H,sim,training_range:bool,alpha:float,panels:Array[Rect2])->void:
	var touch:=ui.mobile and not ui.pad
	var start:=1 if training_range else 0
	var slots:=Kit.slots(sim)
	var count:=slots.size()-start
	var step:=minf(80.,(ui.w-42.)/count)
	if touch and not ui.tall:step=minf(step,(ui.w-510.)/count)
	# On compact portrait / split-screen viewports, reserve the entire
	# right thumb column. A slot under the reload button loses that tap.
	var compact:=touch and ui.tall and ui.h<830.
	if compact:step=minf(step,(ui.w-350.)/count)
	var width:=count*step
	var x:=(ui.w-width)*.5
	var y:=ui.h-44.
	if compact:
		x=22.
		y=218.
	elif ui.tall:y=319.
	elif touch:
		x=318.
		y=134.
	elif ui.g.sneaking() and ui.g.fight.magnify<=.5 and ui.g.prompt()!="":y=ui.h-185.
	var area:=Rect2(x,y-31.,width,62.)
	panels.append(area)
	ui._shade_at(area.grow(8.),.65*alpha)
	for i in count:
		var hand:String=slots[start+i]
		var cell:=Rect2(x+i*step,y-31.,step,62.)
		var here:bool=hand==_hand
		var hot:=touch and alpha>.14 and ui.zone(hand,cell)
		var hue:=Color(H.WHITE if here or hot else H.TEXT,alpha)
		var cx:=cell.get_center().x
		var at:=Vector2(cx,y-8.)
		var length:=step*(.85 if here else .69)
		var muffled:bool=hand=="pistol" and sim.player.get("suppressed",false)
		glyph(ui,hand,at+Vector2(.7,1.6),length,Color(H.SMOKE,.78*alpha),muffled)
		glyph(ui,hand,at,length,hue,muffled)
		ui.mono(str(i+start+1),cx,y+17.,18 if touch or here else 16,hue,0)
		if here or hot:
			ui.line(cx-step*.34,y+29.,cx+step*.34,y+29.,Color(H.VERMILION,alpha),3.)
