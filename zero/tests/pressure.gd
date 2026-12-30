extends SceneTree
const F=preload("res://combat/engagement.gd")
const Patrol=preload("res://combat/infiltration.gd")
const Map=preload("res://world/layout.gd")
const Pilot=preload("pilot.gd")
func _initialize()->void:
	var count:=0
	for i in 12:
		var s=Patrol.new() if i>=6 else F.new()
		s.setup(i,1,{},Map.map(i),39)
		if i>=6:s.mobilize()
		var p=Pilot.new()
		var births:int=s.foes.size()
		var overlap:=0
		for port in s._ports:
			assert(s.space.clear(port),str(port))
		assert((i==0)==(s.player.gun==""))
		for k in 3600:
			p.step(s,1./30.)
			if s.foes.size()>births:
				if births>s.kills:overlap+=1
				births=s.foes.size()
			if s.won or s.lost:break
		if not s.won or s.kills!=s.total or overlap<=0:
			push_error("Encounter stalled or no overlapping reinforcement at "+str(i));quit(1);return
		count+=s.kills
		print(i, " total ",s.total," overlap ",overlap," killed ",s.kills," won ",s.won," hp ",snappedf(s.player.hp,.1)," duration ",snappedf(s.elapsed,.1)," doors ",s._ports)
	print("Door entries 12/12, total ",count)
	quit()
