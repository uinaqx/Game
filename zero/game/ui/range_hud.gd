## Replaces only the campaign health readout. Shared weapon,
## reticle, damage confirmations and controls still come from ui/action.gd.
extends RefCounted
const H=preload("res://ui/console.gd")

static func paint(ui:H,sim)->void:
	var live:bool=sim.remaining>0
	var result:bool=sim.result_left>0.
	var touch:=ui.mobile and not ui.pad
	var large:bool=touch or ui.g.shelf.prefs.large
	var data:Dictionary=sim.lap if live or result else sim.practice
	var panel:=Rect2(23.,19.,253.,79.)
	var ink:=H.MOSS if result and sim.improved else H.AMBER
	var size:=19 if large else 17
	ui._shade_at(panel,.68,true)
	if live:
		var sec:float=float(sim.remaining)/60.
		var hue:=H.ALERT if sec<=5. else H.WHITE
		ui.mono("%.1fs"%(.1*ceilf(10.*sec)),37.,41.,26,hue)
		ui.progress(Vector2(37.,91.),225.,sec/30.,hue,2.)
	elif result:
		ui.txt("新纪录" if sim.improved else "本次得分",37.,41.,20,ink)
	else:
		ui.txt("自由练习",37.,41.,20,H.WHITE)
	if live or result:
		ui.mono("%03d"%data.points,239.,41.,27,ink,1,113.)
		ui.txt("分",262.,43.,18,ink,1)
	else:
		var accuracy:="--" if data.shots==0 else "%d%%"%roundi(100.*data.hits/data.shots)
		ui.mono(accuracy,262.,41.,23,H.MOSS,1)
		if sim.last_shot.get("weapon","")==sim.player.hand:_impact(ui,sim.last_shot,sim.shot_age,touch)
	ui.txt("命中  %d / %d"%[data.hits,data.shots],37.,73.,size,H.TEXT,-1,137.)
	ui.txt("爆头  %d"%data.heads,262.,73.,size,H.TEXT,1,82.)
	var button:=Rect2(ui.w-267.,19.,184.,54.)
	var hot:=ui.zone("special",button)
	ui._shade_at(button,.71 if hot else .53)
	var label:="停止挑战" if live else "30 秒挑战"
	var x:=button.get_center().x
	if not touch:
		ui.keycap("Y" if ui.pad else "E",x-62.,46.,29.,hot)
		x+=18.
	ui.txt(label,x,46.,21 if large else 19,H.WHITE if live else H.AMBER,0,126.)
	if sim.record>0:
		ui._shade_at(Rect2(button.end.x-143.,79.,136.,31.),.36)
		ui.txt("纪录   %d"%sim.record,button.end.x-75.,94.,size,H.MOSS,0,121.)
	if live and sim.remaining>sim.RUN_TICKS-300:
		var center:=ui.w*.5
		var top:=38.
		if ui.tall:
			center=ui.w-157.
			top=140.
		var area:=262. if ui.tall else 370.
		ui.txt("命中 +5    爆头 +10    移动靶 ×2",center,top,19,H.WHITE,0,area,4)
		ui.txt("手动瞄准  ·  拖动开火键" if touch else ("手动瞄准  ·  右摇杆" if ui.pad else "手动瞄准  ·  鼠标或方向键"),center,top+27.,17,H.MOSS,0,area,3)
	elif not live and not result and sim.player.hand=="sniper" and not sim.aiming:
		var cx:=ui.w-149. if ui.tall else ui.w*.5
		var cy:=140. if ui.tall else 46.
		ui.txt("检查站左侧有远距离靶",cx,cy,size,H.MOSS,0,224.,4)
	if ui.g.guide_timer>0. and not touch and not live and not result and sim.elapsed<7. and data.shots<3 and sim.stats.switch==0:
		_guide(ui,sim)
	if sim.player.exposed:
		ui.txt("探身",ui.w*.5,ui.h*.63,19,H.AMBER,0,132.,4)
	elif sim.player.at_lip:
		ui.txt("掩护中  ·  开火探身",ui.w*.5,ui.h*.63,19,H.MOSS,0,220.,4)

static func _impact(ui:H,hit:Dictionary,age:float,touch:bool)->void:
	if age>1.65 or hit.get("target",-1)<0 or hit.has("points"):return
	var y:=198. if touch else (237. if ui.tall else 124.)
	var alpha:=1.-smoothstep(1.25,1.65,age)
	var distance:float=hit.origin.distance_to(hit.point)
	ui._shade_at(Rect2(23.,y-18.,253.,36.),.49*alpha,true)
	ui.icon("target",47.,y,20.,Color(H.MOSS,alpha))
	ui.mono("%.1f m"%distance,66.,y,17,Color(H.WHITE,alpha))
	ui.txt("伤害",152.,y,16,Color(H.TEXT,alpha))
	ui.mono("%.1f"%hit.damage,262.,y,20,Color(H.AMBER if hit.zone=="head" else H.WHITE,alpha),1)

static func _guide(ui:H,sim)->void:
	var x:=ui.w*.5-(183. if ui.tall else 225.)
	var y:=ui.h-(146. if ui.tall else 58.)
	var px:=19 if ui.g.shelf.prefs.large else 17
	ui._shade_at(Rect2(x,y-24.,366.,48.),.58)
	ui.keycap("RT" if ui.pad else "左键",x+37.,y,29.,sim.shot_age<.16)
	ui.txt("开火",x+70.,y,px,H.WHITE)
	ui.icon("aim",x+137.,y,26.,H.AMBER if sim.aiming else H.TEXT)
	ui.txt("按住 LT 瞄准" if ui.pad else "按住右键瞄准",x+157.,y,px,H.WHITE,-1,111.)
	ui.keycap("←" if ui.pad else "2-7",x+300.,y,29.)
	ui.txt("切枪",x+327.,y,px,H.WHITE)
