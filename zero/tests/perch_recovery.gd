## godot --headless --path game --script ../tests/perch_recovery.gd
## Walk under the bridge while the rear guard is still at his post. Recover
## from the blind spot using only the ordinary gun or knife controls.
extends SceneTree

const Sim=preload("res://combat/infiltration.gd")
const Map=preload("res://world/layout.gd")
const Pilot=preload("pilot.gd")
const DT:=1./30.
var failures:=0

func check(ok:bool,label:String)->void:
	if ok:return
	printerr("FAIL ",label)
	failures+=1

func approach(s:Sim,pilot:Pilot)->Dictionary:
	for tick in 75*30:
		if s.kills<s.total-2 and s.target>=0 and s.foes[s.target].has("perch"):
			# Leave the elevated guard to the end using the real target key.
			s.press("target")
			for _take in s.foes.size():
				if s.target<0:break
				var next:=s.foes[s.target]
				if next.kind!="marksman" and not next.has("perch"):break
				s.press("target")
		if s.kills==s.total-2 and s.target>=0 and not s.foes[s.target].has("perch"):
			for _take in s.foes.size():
				s.press("target")
				if s.target>=0 and s.foes[s.target].has("perch"):break
		if s.won or s.lost:break
		var parry:=false
		for f in s.foes:
			if f.hp>.0 and f.kind=="marksman" and f.action=="aim" and f.pattern=="shot" and f.phase>.91:
				parry=true
		if parry:
			s.tick(DT,Vector2.ZERO,Vector3.INF,{"guard":true})
			continue
		if s.kills!=s.total-2 or s.target<0 or not s.foes[s.target].has("perch"):
			pilot.step(s,DT)
			continue
		var upper:=s.foes[s.target]
		var offset:Vector3=upper.pos-s.player.pos
		var move:=Vector2(offset.x,offset.z)
		if move.length()<.2:return upper
		var below:Vector3=upper.pos.slide(Vector3.UP)
		var route:=s.space.corner(s.player.pos,below)
		var dir:Vector3=route-s.player.pos
		move=Vector2(dir.x,dir.z)
		s.tick(DT,move.normalized(),Vector3.INF,{"run":true})
	return {}

func recover(knife:bool)->void:
	var s:=Sim.new()
	s.setup(7,2,{},Map.map(7),753)
	s.mobilize()
	var pilot:=Pilot.new()
	var upper:=approach(s,pilot)
	check(not upper.is_empty() and upper.fixed and s.aim_blocked,"blocked directly below the marksman")
	if upper.is_empty():return
	if knife:pilot.style=Pilot.Style.KNIFE
	var shots:int=s.stats.shot
	var clear_shot:=false
	var descended:=false
	var ground_lock:=false
	var fired_blind:=false
	for tick in roundi((75.-s.elapsed)/DT):
		if s.won or s.lost:break
		pilot.step(s,DT)
		if s.aim_id==upper.uid-1 and upper.fixed and not upper.get("descending",false):clear_shot=true
		if not clear_shot and s.stats.shot>shots:fired_blind=true
		if s.kills==s.total-2 and s.target>=0 and s.player.hand=="knife" and not s.foes[s.target].fixed:ground_lock=true
		if upper.get("descending",false) and s.kills==s.total-1:descended=true
	var label:="knife=%s @%.2fs"%[knife,s.elapsed]
	check(s.won and s.kills==9 and s.kills==s.total and s.foes.filter(func(f):return f.kind=="marksman" and f.hp<=.0).size()==2,label+" clear both marksmen")
	if knife:
		check(ground_lock and descended and s.stats.shot==shots,label+" ground target then rappel without firing")
	else:
		check(clear_shot and not fired_blind and s.stats.shot>shots,label+" regain a clear shot before firing")
	print("Perch ",label," kills ",s.kills,"/",s.total," shots after approach ",s.stats.shot-shots)

func _initialize()->void:
	recover(false)
	recover(true)
	print("Perch recovery ",failures," failures")
	quit(int(failures>0))
