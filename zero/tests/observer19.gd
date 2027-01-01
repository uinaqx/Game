## Field rescue. Use the same drag solver, interruption inputs and checkpoints
## as the protagonist. The force on the eastern ramp stays physically present.
extends SceneTree
const Store=preload("res://story/storage.gd")
const Sites=preload("res://front/routes.gd")
const Op=preload("res://front/operation.gd")
const DT:=1./60.
var events:=[]
var checks:=0
var fails:=0
var store:=Store.new()
func ok(v:bool,note:String)->void:
	checks+=1
	if v:return
	fails+=1
	if fails<14:printerr("FAIL ",note)

func scenario(index:int,prior:Dictionary={},check:Dictionary={}):
	var s:=Op.new()
	var fallback:={"task":1,"mask":(1<<34)-1,"seconds":22.,"armor":1,"route_time":1.,"van":-39.} if index==21 else {}
	s.setup(index,1,{"patrol":check if not check.is_empty() else fallback,"rescue":prior},Sites.plan(index),25)
	s.event.connect(func(e):events.append(e))
	return s

# An idle rifle can receive an artillery or withdrawal order before its
# first AI tick. It must enter combat with both its suppression and timers.
func _early_pressure()->void:
	for site in [21,22]:
		var op=Op.new()
		op.setup(site,1,{},Sites.plan(site),25)
		var ticket:int=op._pool.find_custom(func(row):return row.kind=="sentry" or row.kind=="smg")
		ok(ticket>=0,"reserve on approach")
		if ticket<0:continue
		var f:Dictionary=op.foes[op._pool[ticket].actor]
		ok(not f.has("age_on_post"),"post is still idle")
		f.pressure=1.55
		op._wake(ticket)
		op.defence.tick(op,f,DT)
		ok(f.has("depth") and f.has("respond_cd") and f.has("age_on_post"),"suppressed guard has cover and response state")
		ok(f.pressure>1.50 and f.pressure<1.55,"first tick preserves suppression")
		f.respond_cd=.7
		for n in 6:op.defence.tick(op,f,DT)
		ok(is_equal_approx(f.respond_cd,.6),"timer initialized only once")

func _initialize()->void:
	_early_pressure()
	store.cuts=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json")).cuts
	store.testing=true
	var s=scenario(21)
	var a=s.battle.aid
	var dest:Vector3=a.SAFE
	for x in range(-14,4):
		ok(s.space.clear(Vector3(x,0,-66.4)),"crossing "+str(x))
	s.player.pos=a.START+Vector3.LEFT*1.08
	s.player.yaw=-PI*.5
	for i in 15:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok(s.prompt()=="拖到医护员身边" and "man" in events,"optional prompt")
	s.use()
	ok(a.haul.active() and not s.confirmed,"entered drag")
	for i in 124:s.tick(DT,Vector2.LEFT,Vector3.INF,{})
	ok(a.patient.pos.distance_to(a.START)>1.4 and s.player.action=="drag" and a.patient.action=="dragged","moving pair")
	s.press("dodge")
	ok(not a.haul.active(),"evade releases")
	var dropped:Vector3=a.patient.pos
	for i in 67:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok(a.patient.pos==dropped and s.player.action!="drag","stays on ground")
	s.player.pos=dropped+Vector3.LEFT
	s.use()
	for i in 93:s.tick(DT,Vector2.LEFT,Vector3.INF,{})
	s.tick(DT,Vector2.ZERO,Vector3.INF,{"attack":true})
	ok(not a.haul.active(),"attack releases")
	for i in 45:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	s.use()
	for i in 740:
		s.tick(DT,Vector2.LEFT,Vector3.INF,{})
		if a.saved:break
	ok(a.saved and not a.haul.active() and a.patient.pos.distance_to(dest)<a.RADIUS,"safe delivery "+str(a.patient.pos))
	ok(s.stats.evacuated==1 and events.count("rescued")==1 and s.prompt()=="" and "rescue_checkpoint" in events,"no repeat")
	var run:=Store.start(17)
	run.at=store.cuts.find_custom(func(b):return b.id=="f21")
	run.choice=1
	run.patrol=s.snapshot()
	run.rescue={"doubles":1,"alarm":true,"observer":true}
	ok(store.good(run),"road checkpoint format")
	var read:=store.restore(JSON.stringify(run))
	ok(read.rescue==run.rescue and JSON.stringify(read.patrol)==JSON.stringify(run.patrol),"serialized rescue")
	var q=scenario(21,read.rescue,read.patrol)
	ok(q.battle.aid.saved and q.battle.aid.patient.pos==dest,"patient stayed safe")
	var t=scenario(21)
	t._finish_station()
	for i in 4:t.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok(not t.battle.aid.saved and t.battle.aid.rear and "later" in events,"bypass available")
	events.clear()
	var cp:={"task":1,"mask":(1<<23)-1,"seconds":20.,"armor":1,"route_time":.0,"van":7.}
	var east=scenario(22,read.rescue,cp)
	var base=scenario(22,{},cp)
	ok(east.battle.observer and not base.battle.observer,"choice carries")
	east.player.pos=Vector3(-22,0,-108)
	base.player.pos=east.player.pos
	for i in 48:
		east.tick(DT,Vector2.ZERO,Vector3.INF,{})
		base.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok(east.battle.tanks[1].cool>6. and "observer" in events,"spotter delays gun")
	for i in range(23,28):ok(not east.posts.has(i),"no guard at retired ramp post "+str(i))
	east.battle.tanks[1].down=true
	east._finish_station()
	for i in 162:east.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok("east" not in events,"no phantom east assault")
	var spy=scenario(20)
	spy.battle.pair=1
	spy.player.pos=Vector3(-10.6,0.,-25.7)
	spy.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok(not spy.battle.alarm,"empty relay walk cannot raise the alarm")
	for i in range(2,6):ok(not spy.posts.has(i),"no frozen flank guard")
	var legacy=scenario(20,{},{"task":1,"pair":2,"mask":255})
	ok(legacy.lost_mask==195 and legacy.kills==4 and legacy.foes.size()==6,"old side post kills are not counted twice")
	var pier=scenario(22,{},{"task":1,"mask":(31<<23)|(1<<35),"section":[]})
	ok(pier.lost_mask==(1<<35) and pier.kills==1 and pier.foes.size()==30,"legacy east row ignored without shifting the flank")
	print("Road aid and reserve ",checks," checks ",fails," failures")
	quit(int(fails>0))
