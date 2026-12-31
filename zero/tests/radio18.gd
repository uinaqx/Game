## Godot --headless --path game --script ../tests/radio18.gd
## Traverse every field and conditional v2 call without starting the renderer.
extends SceneTree
const Radio=preload("res://front/radio.gd")
const Lines=preload("res://story/script18.gd")
const DT:=1./30.
var checks:=0
var failed:=0
var reached:Dictionary={}

class Director:
	var shelf:={"prefs":{"large":false}}
	var run:={"radio_log":[]}
	var convoy:=false
	var line_left:=.0
	var line_span:=.0
	var spoken:Array=[]
	var durations:Array=[]
	func _cue(_what,_volume,_pitch):pass
	func _say_while_moving(s:String,t:float)->void:
		spoken.append(s)
		durations.append(t)
		line_left=t
		line_span=t

class Combat:
	var pair:=0
	var assigned:=-1
	var ready:=false
	var alarm:=false
	var marked:=-1
	var tanks:=[{"down":false},{"down":false}]
	var aid:={"saved":false,"rear":false,"requested":false}
	func clear_armor()->bool:return tanks[0].down and tanks[1].down
	func blocked(s)->bool:return s.task==1 and not clear_armor()

class Sim:
	var battle
	var partner:={"local":false}
	var index:=14
	var task:=0
	var called:=false
	var complete:=false
	var boss:=-1
	var elapsed:=.0
	var ally:={"down":false}
	var rescue_time:=.0
	var player:={"pos":Vector3.ZERO}
	var sortie:={"clock":0.}
	var confirmations:=0
	var confirmed_at:=.0
	func point()->Vector3:return Vector3(0.,0.,-35.)
	func _live(id:int)->bool:return boss==id
	func confirm_pharmacy()->void:
		confirmations+=1
		confirmed_at=elapsed

func verify(ok:bool,what:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<=20:printerr("FAIL ",what)

func advance(r,g,s,n:int)->void:
	for i in n:
		g.line_left=maxf(.0,g.line_left-DT)
		s.elapsed+=DT
		var count:int=g.spoken.size()
		r.tick(g,s,DT)
		if count!=g.spoken.size():
			var id:String=r._current_id
			reached[id]=true
			verify(g.spoken.back()==Lines.who(id)+"　"+Lines.text(id),id+" script")
			var factor:=1.13 if g.shelf.prefs.large else 1.
			verify(is_equal_approx(g.line_left,Lines.duration(id)*factor),id+" duration")

func field(site:int,chain:bool)->void:
	var r:=Radio.new()
	var g:=Director.new()
	var s:=Sim.new()
	s.index=site
	g.convoy=chain
	r.arrive(g,s)
	var scenes:Array=[]
	if site==17 or site==18:
		verify(r._sent.has("bridge")==chain,"separate chain dialogue")
	verify(not r._sent.has("first"),"no spoilers")
	advance(r,g,s,32*30)
	verify(r._sent.has("help"),"late objective hint "+str(site))
	if site==16:
		r.trigger(g,s,"A012")
		advance(r,g,s,125)
	for part in 2:
		s.called=true
		r.trigger(g,s,"prep%d"%(part+1))
		advance(r,g,s,110)
		if site==16 and part==1:
			r.trigger(g,s,"A013")
			advance(r,g,s,109)
			r.trigger(g,s,"A014")
		s.task=part+1
		if site==16 and part==0:
			r.trigger(g,s,"pharmacy")
			advance(r,g,s,250)
			verify(s.confirmations==0 and not "f16_first_05" in r.archive_ids(),"no early gate")
			advance(r,g,s,490)
			verify(s.confirmations==1,"gate confirmed after revelation")
		for j in 2:r.trigger(g,s,["first","second"][part])
		advance(r,g,s,1100)
		if site==19 and part==0:
			r.trigger(g,s,"escort")
			advance(r,g,s,160)
			s.boss=9
			advance(r,g,s,160)
			r.trigger(g,s,"heavy_down")
			s.boss=-1
			advance(r,g,s,230)
	s.complete=true
	r.trigger(g,s,"clear")
	for row in r.dialogue.leave:
		verify(r.transcript().has(row),"fast exit keeps unlocked dialogue")
	advance(r,g,s,10*30)
	var ids:=r.archive_ids()
	verify(ids.size()==g.spoken.size(),"all route cues play once "+str(site)+" "+str(g.spoken.size())+" / "+str(ids.size()))
	if site==19:
		verify(Lines.text("f19_first_03").contains("签字单") and Lines.text("f19_second_02").contains("卡"),"one evidence card")
	for part in [1,2]:
		var retry:=Radio.new()
		var p:=Director.new()
		p.shelf.prefs.large=true
		s.task=part
		s.complete=false
		retry.arrive(p,s)
		advance(retry,p,s,6*30)
		verify(p.spoken.size()==1 and retry._current_id=="f%d_rest%d_01"%[site,part],"resume one line")
		verify(not retry._sent.has("bridge") and not retry._sent.has("help"),"no stale entry")
	var readback:=Radio.new()
	var restored:Array=JSON.parse_string(JSON.stringify(ids))
	restored.append_array(["invalid_id","failure0",12,ids[0]])
	readback.restore(restored)
	verify(readback.archive_ids()==ids and readback.transcript()==r.transcript(),"cross-site and safe reload")
	for id in ids:
		if id in scenes:verify(false,"repeated "+id)
		scenes.append(id)

func timed_gate(skip:bool)->void:
	var r:=Radio.new()
	var g:=Director.new()
	var sim:=Sim.new()
	g.shelf.prefs.large=true
	sim.index=16
	r.arrive(g,sim)
	advance(r,g,sim,12)
	sim.called=true
	sim.task=1
	r.trigger(g,sim,"pharmacy")
	if skip:
		advance(r,g,sim,100)
		r.trigger(g,sim,"pharmacy_skip")
		verify(sim.confirmations==1 and "f16_first_06" in r.archive_ids(),"skipped call unlocks and is archived")
		var spoken_count:=g.spoken.size()
		r.trigger(g,sim,"first")
		advance(r,g,sim,300)
		verify(g.spoken.size()==spoken_count,"no repeated call after skip")
	else:
		advance(r,g,sim,27*30)
		verify(sim.confirmations==1 and sim.confirmed_at>=18. and sim.confirmed_at<=25.,"large-type call safety")
		verify(r._current_id=="f16_first_06","commander cuts connection")

func partner()->void:
	var r:=Radio.new()
	var g:=Director.new()
	var s:=Sim.new()
	s.task=1
	r.arrive(g,s)
	advance(r,g,s,130)
	for id in Radio._groups.XX.aid+Radio._groups.XX.order:
		s.ally.down=id in ["fXX_aid_02","fXX_aid_03"]
		s.rescue_time=5. if id=="fXX_aid_01" else .0
		var n:=g.spoken.size()
		r.chatter(Lines.who(id),id)
		r.chatter(Lines.who(id),id)
		advance(r,g,s,140)
		verify(g.spoken.size()==n+1 and r._current_id==id,"single response "+id)
	var count:=g.spoken.size()
	r.chatter("邵宁","fXX_aid_03")
	advance(r,g,s,150)
	verify(count==g.spoken.size(),"already rescued, no stale call")

func relay()->void:
	var r:=Radio.new()
	var g:=Director.new()
	var s:=Sim.new()
	s.task=1
	r.arrive(g,s)
	r.trigger(g,s,"second")
	r.trigger(g,s,"clear")
	var tail:=r.handoff(g)
	verify(tail.size()==8 and tail.front()=="f14_second_01" and tail.back()=="f14_leave_02","recorder review and farewell")
	g.run.radio_log=r.archive_ids()
	s.index=15
	s.task=0
	var r2:=Radio.new()
	r2.arrive(g,s,tail)
	advance(r2,g,s,50*30)
	verify(g.spoken[0]==Lines.who(tail[0])+"　"+Lines.text(tail[0]),"carry into bridge")
	verify(r2.archive_ids().count(tail[0])==1,"no duplicate transcript on relay")
	s.index=19
	s.task=1
	var r3:=Radio.new()
	r3.arrive(g,s)
	r3.trigger(g,s,"second")
	r3.trigger(g,s,"clear")
	verify(r3.handoff(g,4)==["f19_second_01","f19_second_02","f19_second_03","f19_second_04"],"card has priority")

func coast(site:int,path:int,retry:int=-1)->void:
	var r:=Radio.new()
	var g:=Director.new()
	var s:=Sim.new()
	s.index=site
	if site==19:g.run.rescue={"doubles":2,"alarm":false,"observer":true}
	else:s.battle=Combat.new()
	var b=s.battle
	g.shelf.prefs.large=path!=0
	if retry>=0:
		s.task=retry
		if site==20:
			b.pair=1 if retry==0 else 2
			b.alarm=path!=0
	r.arrive(g,s)
	advance(r,g,s,32*30)
	if retry>=0:
		verify(g.spoken.size()==1 and r._current_id not in Radio._groups[str(site)].opening,"no stale assignment after retry")
		return
	if site==19:
		s.task=1
		r.trigger(g,s,"first")
		advance(r,g,s,31*30)
		verify("f19_promise_02" in r.archive_ids(),"let the person answer")
		return
	if site==20:
		b.ready=true
		b.assigned=0
		r.trigger(g,s,"lock")
		advance(r,g,s,135)
		b.ready=false
		b.assigned=-1
		b.pair=1
		if path!=0:
			b.alarm=true
			r.trigger(g,s,"alarm")
		else:
			r.trigger(g,s,"double")
			s.player.pos.z=-7.
			advance(r,g,s,320)
			s.player.pos.z=-27.
			r.trigger(g,s,"relay")
		advance(r,g,s,420)
		b.pair=2
	else:
		if site==21:
			r.trigger(g,s,"safe" if path==0 else "late")
			advance(r,g,s,300)
		r.trigger(g,s,"prep1")
		advance(r,g,s,220)
	if site==22:
		if path==1:b.tanks[0].down=true
		if path==2:b.tanks[0].down=true;b.tanks[1].down=true
	s.task=1
	r.trigger(g,s,"first")
	if site==20 and path==0:r.trigger(g,s,"search")
	advance(r,g,s,460)
	if site==22 and path==2:
		verify(r._current_id=="f22_unarmed_01" and "f22_first_01" not in r.archive_ids(),"preemptive strike")
	if site==21:
		r.trigger(g,s,"under")
		advance(r,g,s,400)
		r.trigger(g,s,"man")
		advance(r,g,s,300)
		if path==0:
			r.trigger(g,s,"hauling")
			b.aid.requested=true
			advance(r,g,s,300)
			r.trigger(g,s,"rescued")
			b.aid.saved=true
			advance(r,g,s,440)
		else:
			r.trigger(g,s,"later")
			b.aid.rear=true
			advance(r,g,s,240)
	if site>=21:
		b.marked=0
		r.trigger(g,s,"tank")
		advance(r,g,s,240)
		b.marked=-1
		if site==22 and path==0:
			r.trigger(g,s,"observer")
			advance(r,g,s,440)
			r.trigger(g,s,"rear")
		if site==22 and path==1:r.trigger(g,s,"clear_lane")
		advance(r,g,s,220)
		b.tanks[0].down=true
		b.tanks[1].down=true
		r.trigger(g,s,"broken")
		advance(r,g,s,640)
		if site==21:
			r.trigger(g,s,"rush")
			advance(r,g,s,520)
	r.trigger(g,s,"prep2")
	advance(r,g,s,250)
	s.task=2
	r.trigger(g,s,"second")
	if site==22:
		r.trigger(g,s,"east")
		advance(r,g,s,180)
		r.trigger(g,s,"rotor")
		advance(r,g,s,210)
		if path==0:
			r.trigger(g,s,"tagged")
			advance(r,g,s,160)
			r.trigger(g,s,"repel")
		else:r.trigger(g,s,"grazed")
	advance(r,g,s,720)
	s.complete=true
	r.trigger(g,s,"clear")
	advance(r,g,s,260)
	verify(r._current_id=="f%d_leave_01"%site,"leave "+str(site))

func _initialize()->void:
	coast(19,0)
	for site in [20,21,22]:
		for path in (3 if site==22 else 2):coast(site,path)
		for retry in [1,2]:coast(site,0,retry)
	for path in 2:coast(20,path,0)
	for site in range(14,20):field(site,true)
	for site in [17,18]:field(site,false)
	timed_gate(true)
	timed_gate(false)
	partner()
	relay()
	for id in Radio._valid:verify(reached.has(id),"unreached "+id)
	verify(reached.size()==Radio._valid.size() and reached.size()>=234,"full coverage")
	print("Field radio v2: ",reached.size()," cues, ",checks," checks, failures ",failed)
	quit(1 if failed else 0)
