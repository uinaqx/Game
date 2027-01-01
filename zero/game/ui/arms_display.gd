## Persistent weapon silhouettes and ammunition. Gun order belongs to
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

# Slots are stored in save order (knife, sidearm, primary A, primary B).
# Iterate them in visual order without reordering the magazines or controls.
const RAIL:=Color("bde7ce")
const DORMANT:=Color("c7d1cbcb")
const CAUTION:=Color("ffd698")
var area:=Rect2()
var cells:Dictionary={}

func _shade(ui:H,r:Rect2,alpha:float)->void:
	# Mirror the feathered edge treatment used by the life meter.
	# At an inset touch rack use both falloffs instead of ending a dark
	# strip abruptly at the last icon. Otherwise bleed past the viewport.
	if ui.w-r.end.x>65.:
		ui._shade_at(r.grow(12.),alpha)
		return
	var start:=r.position-Vector2(58.,41.)
	var width:=maxf(ui.frame.end.x,ui.w)-start.x+2.
	ui.draw_texture_rect(ui._feather(true),Rect2(start,Vector2(-width,r.size.y+82.)),false,Color(H.BLACK,alpha))

func _switched(ui:H,sim,hand:String)->float:
	if _source!=sim.get_instance_id():
		_source=sim.get_instance_id()
		_changed=-INF
	elif _hand!=hand:_changed=ui.clock
	_hand=hand
	return .0 if ui.g.shelf.prefs.reduced else 1.-smoothstep(.0,.25,ui.clock-_changed)

func _magazine(ui:H,unit:Dictionary,at:Vector2,width:float,ink:Color,small:bool)->void:
	var cap:=int(unit.capacity)
	if cap<=0:return
	if unit.reload>.0:
		ui.progress(at,width,Sights.reload_fraction(unit),RAIL,3.)
		return
	# The last segment is partial on an LMG. Grouping prevents subpixel
	# shimmer on a long belt when two players share a small display.
	var group:=5 if cap>40 and width*ui.ui_scale/cap<3. else 1
	var stride:=width*group/cap
	for i in range(0,cap,group):
		var notch:=minf(stride*.4,2.8 if (i+group)%5==0 else 1.35)
		var notch_rect:=Rect2(at.x+stride*i/group,at.y,stride-notch,2.6 if small else 3.)
		var part:=clampf(float(unit.ammo-i)/group,.0,1.)
		if part<1.:ui.draw_rect(notch_rect,Color(H.WHITE,.22))
		if part>.0:
			notch_rect.size.x*=part
			ui.draw_rect(notch_rect,ink)
	if unit.get("reload_saved",.0)>.0 and unit.ammo<cap:
		ui.progress(at+Vector2.DOWN*4.,width,unit.reload_saved,CAUTION,1.75)

func _key(ui:H,key:String,at:Vector2,selected:bool,ink:Color)->void:
	var half:=10.5
	if selected:
		ui.slat(Rect2(at-Vector2.ONE*half,Vector2.ONE*2.*half),ink,3.)
	else:
		ui.draw_rect(Rect2(at-Vector2.ONE*half,Vector2.ONE*2.*half),Color(H.SMOKE,.28))
		ui.draw_rect(Rect2(at-Vector2.ONE*half,Vector2.ONE*2.*half),Color(ink,.55),false,1.)
	ui.mono(key,at.x,at.y,15,H.DARK if selected else H.WHITE,0)

func _cell(ui:H,r:Rect2,hand:String,active:bool,ammo:int,unit:Dictionary,key:String,pulse:float,accent:Color,duo:bool)->void:
	var touch:=ui.mobile and not ui.pad
	var hot:=false
	cells[hand]=r
	if touch:hot=ui.zone("blade_slot" if hand=="knife" else hand,r)
	var fixed:=hand in Kit.FIXED
	var compact:=touch or duo or ui.tall
	var mute:bool=hand=="pistol" and unit.get("suppressed",false)
	var selected:=active or hot
	var ink:=H.WHITE if selected else DORMANT
	var hue:=accent if selected else ink
	var right:=r.end.x-9.
	var x:=r.position.x
	var cy:=r.get_center().y
	var key_room:=.0
	if key!="" and not touch and not ui.pad:
		_key(ui,key,Vector2(x+12.,cy),selected,hue)
		key_room=29.
	var gw:=minf(98. if not compact else 81.,r.size.x-key_room-(11. if hand=="knife" else 40. if fixed else 64. if compact else 87.))
	if hand=="knife":gw=minf(gw,65.)
	elif fixed:gw=minf(gw,67.)
	var cx:=x+key_room+gw*.5
	if selected:
		var mark:=r.end.x-3.
		var leg:=r.size.y*.29
		ui.blend(Rect2(x,cy-leg-4.,r.size.x-3.,leg*2.+8.),Color(accent,.0),Color(accent,.12+.19*pulse),false)
		ui.line(mark,cy-leg,mark,cy+leg,accent,2.7)
		cx-=pulse*4.
	emblem(ui,hand,Vector2(cx,cy),gw*(1. if selected else .92),ink,mute)
	if hand=="knife":return
	var loading:bool=active and unit.reload>.0
	var low:=active and Sights.low_ammo(unit)
	var ammo_color:=CAUTION if loading or low else ink
	if ammo<=0 and not loading:ammo_color=H.ALERT
	if not fixed:
		var px:=16 if (ui.g.shelf.prefs.large or touch) and not duo else 14
		var name:=gun_name(hand)
		ui.txt(name,right-1.,cy-11.,px,hue,1,right-x-key_room-gw-4.,2)
		cy+=7.
	var count:="%.1fs"%(.1*ceilf(unit.reload*10.)) if loading else "%02d"%ammo
	var px:=19 if fixed or duo else (23 if active else 19)
	var cap:=int(unit.capacity) if active else int(Kit.Arsenal.MAG_SIZE[hand])
	var full:=not fixed and not loading
	var suffix:=28. if full else .0
	var space:=right-x-key_room-gw-4.
	ui.mono(count,right-1.-suffix,cy,px,ammo_color,1,maxf(14.,space-suffix))
	if full:ui.mono("/%02d"%cap,right,cy+2.,14,Color(ink,.83),1,27.)
	if active:
		var length:=r.size.x-key_room-11.
		_magazine(ui,unit,Vector2(x+key_room,r.end.y-5.),length,ammo_color,duo or fixed)

# Four-slot campaign, including the virtual training, walking and both
# halves of local co-op. Distinct seats supply their own actual magazines.
func paint(ui:H,sim,training_range:bool,panels:Array[Rect2],seat:int=-1)->void:
	var duo:=seat>=0
	var actor:Dictionary=sim.ally if seat==1 else sim.player
	var touch:=ui.mobile and not ui.pad
	var ready:bool=sim.weapons_ready and actor.get("gun","")!=""
	var slots:=Kit.slots(sim,seat==1)
	var hand:String=actor.hand
	var accent:=Color("ffe6ad") if seat==0 else RAIL
	var pulse:=_switched(ui,sim,hand)
	cells.clear()
	if not ready:
		area=Rect2(ui.w-(252. if touch and not ui.tall else 177.),84. if touch or ui.tall else ui.h-81.,145.,47.)
		panels.append(area)
		_shade(ui,area,.54)
		emblem(ui,hand,area.position+Vector2(36.,25.),65.,accent)
		ui.txt(H.WEAPONS[hand],area.end.x-5.,area.get_center().y,18,H.WHITE,1,68.,2)
		return
	if slots.size()>4:
		_gallery(ui,actor,slots,training_range,panels)
		return
	var bank:Dictionary=actor.magazines if seat==1 else sim.magazines
	var row:=41. if duo else (52. if touch and not ui.tall else 58. if touch else 53.)
	var width:=147. if duo else (156. if touch and not ui.tall else 150. if touch else 184. if ui.tall else 222.)
	var bottom:=39. if duo else (52. if touch and not ui.tall else 58. if touch else 43.)
	var size:=Vector2(width,row*2.+bottom)
	var origin:=Vector2(ui.w-size.x-31.,ui.h-size.y-32.)
	if duo:origin=Vector2(ui.w-size.x-19.,7.)
	elif touch:
		if ui.tall and ui.h>=885.:origin=Vector2(ui.w-size.x-14.,261.)
		elif not ui.tall:
			origin=Vector2(ui.w-size.x-96.,8.)
		else:
			# Keep the bottom row above the top edge of the aim buttons
			# even on the shortest landscape safe area.
			origin=Vector2(ui.w-size.x-94.,clampf(ui.h-423.-size.y,3.,9.))
	elif ui.tall:origin=Vector2(ui.w-size.x-22.,257.)
	area=Rect2(origin,size)
	panels.append(area)
	_shade(ui,area,.75 if touch else .65)
	var keycaps:=not ui.pad and not touch and not duo
	for i in 4:
		var slot:int=[2,3,1,0][i]
		var model:String=slots[slot]
		var active:=model==hand
		var ammo:=int(actor.ammo) if active else 0
		if not active and model!="knife":ammo=bank.get(model,[Kit.Arsenal.MAG_SIZE[model]])[0]
		var position:=origin+Vector2(.0,minf(i,2)*row)
		var span:=Vector2(width,row)
		if i>=2:
			span.y=bottom
			var sidearm:=floorf(width*.565)
			span.x=sidearm if i==2 else width-sidearm
			if i==3:position.x+=sidearm
		var r:=Rect2(position,span)
		var key:="V" if model=="knife" else str(slot+1)
		_cell(ui,r,model,active,ammo,actor,key if keycaps else "",pulse,accent,duo)
		if i<2:ui.line(r.position.x,r.end.y,r.end.x,r.end.y,Color(H.WHITE,.2))
	if not touch and not duo:ui.zone("switch",cells.get(hand,area))

# The optional range carries all six firearms. Its rack remains visible
# too, but does not invent two campaign slots or a blade for this drill.
func _gallery(ui:H,unit:Dictionary,slots:Array,range_only:bool,panels:Array[Rect2])->void:
	var touch:=ui.mobile and not ui.pad
	var count:=slots.size()-(1 if range_only else 0)
	var cols:=(ceili(count*.5) if ui.tall or not range_only else count) if touch else 1
	var rows:=ceili(float(count)/cols)
	var pitch:=Vector2(74.,58.) if touch else Vector2(159.,39.)
	var size:=Vector2(cols,rows)*pitch
	var origin:=Vector2(ui.w-size.x-28.,ui.h-size.y-34.)
	if touch:
		if ui.tall and ui.h>=885.:origin=Vector2(ui.w-size.x-14.,260.)
		elif range_only:origin=Vector2(ui.w-size.x-94.,113.)
		else:origin=Vector2(ui.w-size.x-94.,9.)
	elif ui.tall:origin.y=260.
	area=Rect2(origin,size)
	panels.append(area)
	_shade(ui,area,.73)
	for i in count:
		var n:=i+1 if range_only else i
		var hand:String=slots[n]
		var r:=Rect2(origin+Vector2(i%cols,i/cols)*pitch,pitch)
		var p:=r.get_center()
		var active:bool=hand==unit.hand
		var ink:=H.WHITE if active else DORMANT
		cells[hand]=r
		if touch:ui.zone("blade_slot" if hand=="knife" else hand,r)
		elif active:ui.zone("switch",r)
		if active:
			ui.blend(r,Color(RAIL,.0),Color(RAIL,.21),false)
			ui.line(r.end.x-2.,r.position.y+6.,r.end.x-2.,r.end.y-6.,RAIL,2.4)
		var muffled:bool=hand=="pistol" and unit.get("suppressed",false)
		if touch:
			emblem(ui,hand,p-Vector2(0.,8.),61.,ink,muffled)
			ui.mono("%02d"%unit.ammo if active and hand!="knife" else str(n+1),p.x,p.y+14.,17,RAIL if active else ink,0)
		else:
			_key(ui,"V" if hand=="knife" else str(n+1),Vector2(r.position.x+12.,p.y),active,RAIL if active else ink)
			emblem(ui,hand,r.position+Vector2(61.,19.),62.,ink,muffled)
			ui.txt(H.WEAPONS[hand],r.end.x-6.,p.y-7. if active and hand!="knife" else p.y,15,ink,1,57.,2)
			if active and hand!="knife":
				ui.mono("%02d/%02d"%[unit.ammo,unit.capacity],r.end.x-6.,p.y+9.,15,RAIL,1)

# The exchange is read from the floor down to the operator's hands.
# Only an actual replacement gets an arrow. Same-model drops supply rounds.
const EXCHANGE_IN:=Color("c4ebd8")
const EXCHANGE_OUT:=Color("deded6")

static func gun_name(hand:String)->String:
	return "狙击枪" if hand=="sniper" else "消音手枪" if hand=="pistol" else H.WEAPONS[hand]

func emblem(ui:H,hand:String,where:Vector2,width:float,ink:Color,muffled:=false)->void:
	glyph(ui,hand,where+Vector2(1.1,1.8),width,Color(H.SMOKE,.78*ink.a),muffled)
	glyph(ui,hand,where,width,ink,muffled)

func comparison(ui:H,r:Rect2,incoming:String,current:String,amount:float,key:String,long_press:=true)->void:
	var mid:=r.get_center()
	var k:=minf(r.size.x/226.,r.size.y/122.)
	var x:=mid.x-56.*k
	var delta:=39.*k
	var held:=amount>.0
	var ink:=EXCHANGE_IN.lerp(H.WHITE,clampf(amount,.0,1.))
	var large:bool=ui.g.shelf.prefs.large
	for n in 2:
		var hand:=incoming if n==0 else current
		var y:=mid.y+(-delta if n==0 else delta)
		var hue:=ink if n==0 else EXCHANGE_OUT
		emblem(ui,hand,Vector2(x,y+1.),(89. if n==0 else 79.)*k,hue)
		ui.txt(gun_name(hand),mid.x+8.*k,y,roundi((22. if large else 20.)*k),hue,-1,98.*k,3)
	var arrow:=Vector2(x,mid.y)
	ui.line(x,mid.y-10.*k,x,mid.y+9.*k,ink,2.2*k)
	for side:float in [-1.,1.]:
		ui.draw_line(arrow+Vector2(.0,10.*k),arrow+Vector2(8.,2.)*Vector2(side,1.)*k,ink,2.3*k,true)
	var tx:=mid.x+8.*k
	if key!="":
		ui.stroke(tx+11.*k,mid.y,12.*k,Color(H.WHITE,.78),1.5*k)
		if held:ui.arc(tx+11.*k,mid.y,14.5*k,amount,ink,2.8*k)
		ui.mono(key,tx+11.*k,mid.y,roundi(16.*k),H.WHITE,0)
		tx+=31.*k
	ui.txt("长按更换" if long_press else "更换",tx,mid.y,roundi(16.*k),H.WHITE,-1,76.*k,2)
	if held:ui.progress(Vector2(mid.x-102.*k,r.end.y-3.*k),204.*k,amount,ink,2.6*k)

# This exact placement is shared by the induction lane and both players.
# Leave room below it for dialogue, and keep touch controls out of its hitbox.
static func pickup_rect(ui:H,full:bool,duo:bool)->Rect2:
	var touch:=ui.mobile and not ui.pad
	var scale:=.87 if duo else 1.
	var w:=226.*scale
	var h:=(122. if full else 65.)*scale
	var x:=ui.w*.5
	var y:=ui.h-196.
	if duo:y=ui.h*.728
	elif touch:
		x=(ui.w-360.)*.5 if ui.tall else (ui.w-186.)*.5
		y=ui.h-325. if ui.tall else ui.h-176.
	elif ui.tall:y=ui.h-225.
	if touch and ui.tall and ui.h<=815.:
		x=(ui.w-272.)*.5
		y=ui.h-36.
		h=65.
	var rect:=Rect2(x-w*.5,y-h*.5,w,h)
	var optic:Rect2=ui._optic_box
	if rect.intersects(optic):
		rect.position.y=optic.position.y-h-9.
		# A short split-screen view has telemetry directly below the
		# crosshair. Put the prompt alongside it instead of over the sight.
		if duo and rect.position.y<ui.frame.get_center().y+40.:
			rect.position.x=12.
			rect.position.y=y-h*.5
			if rect.intersects(optic):rect.position.y=optic.position.y-h-9.
	return rect

func exchange(ui:H,incoming:String,current:String,amount:float,long_press:=true,duo:=false,p2:=false)->void:
	var r:=pickup_rect(ui,true,duo)
	if not duo:ui.zone("take_drop",r)
	ui._panels.append(r)
	ui._shade_at(r.grow(10.),.72)
	var key:="A" if p2 or ui.pad else "" if ui.mobile else "F"
	comparison(ui,r,incoming,current,amount,key,long_press)
