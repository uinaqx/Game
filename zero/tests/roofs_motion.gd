## Independent physical movement stress, guide pace and moving platform phase.
## Pass -- full to test 120 traversals, or -- fast to inspect the two spurs.
extends SceneTree
const Course=preload("res://crossing/roofs_path.gd")
const Motion=preload("res://crossing/roofs_motion.gd")
const Guide=preload("res://crossing/roofs_guide.gd")
const DT:=1./120.
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var fast:bool="fast" in args
	var runs:=1 if not ("full" in args) else 120
	var failures:=0
	var shortest:=9999.
	var longest:=0.
	for itr in runs:
		var course:=Course.new()
		var a:=Motion.new(course)
		var bot:=Guide.new(course)
		bot.fast=fast if runs==1 else bool(itr%2)
		bot.pace=7.04 if runs==1 else (6.44+1.62*float((itr*7)%19)/19.)
		var t:=float(itr)*.377
		var last:=0
		var max_edge:=100.
		var i:=0
		while not a.won and i<120*105:
			i+=1
			t+=DT
			course.update(t)
			bot.drive(a,DT)
			a.advance(DT)
			if runs==1 and (a.launched or last!=a.last_floor or a.failed or i%240==0):
				print("%5.2f"%[float(i)*DT]," #",a.last_floor," ",a.pos," ",a.velocity," ",["air","land","jump","miss"][3 if a.failed else 2 if a.launched else 1 if a.grounded else 0])
			if last!=a.last_floor:
				last=a.last_floor
				max_edge=minf(max_edge,a.support.clearance(a.pos))
			if a.failed:
				print("failed on ",itr," deck ",a.last_floor," speed ",bot.pace," at ",a.pos)
				break
		if not a.won:
			failures+=1
			print("incomplete ",itr," at ",a.pos," ",a.last_floor)
		else:
			shortest=minf(shortest,float(i)*DT)
			longest=maxf(longest,float(i)*DT)
			if runs==1:print("Done! ",i*DT," s, ",a.jumps," jumps, ",a.distance," metres, margin ",max_edge)
	print("Trials ",runs," time ",shortest,"…",longest," failures ",failures)
	quit(int(failures>0))
