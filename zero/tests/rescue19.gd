## Guard pairs, terrain, manual fire, suppression, armour, objectives and old saves.
## No altered combat stats, no renderer required. Test the same fixed-tick paths
## used by the P1 camera and the second player's gamepad.
extends SceneTree
const Op=preload("res://front/operation.gd")
const Layout=preload("res://front/routes.gd")
const Opt=preload("res://combat/sim_targets.gd")
const Kit=preload("res://combat/loadout.gd")
const Store=preload("res://story/storage.gd")
const Board=preload("res://front/coast.gd")
const DT:=1./60.
const UP:=Vector3.UP
var shape:=Opt.new()
var fails:=0
var checks:=0
var events:=[]
var store:=Store.new()
var _book:Dictionary

func ok(valid:bool,note:String)->void:
	checks+=1
	if valid:return
	fails+=1
	if fails<25:printerr("FAIL ",note)

func _initialize()->void:
	_book=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json"))
	store.cuts=_book.cuts
	store.testing=true
	_legacy()
	_loadouts()
	for level in 3:
		for sign_x in [0,1]:
			_pairs(level,sign_x,false)
			_pairs(level,sign_x,true)
	_noise()
	_columns()
	print("Shooting and rescue ",checks," checks, ",fails," failures")
	quit(int(fails>0))

func _save(s)->Dictionary:
	var r:=Store.start(9456)
	r.armed=true
	r.at=store.cuts.find_custom(func(b):return b.id=="f%d"%s.index)
	r.choice=1 if s.index>=21 else -1
	r.weapon=s.player.hand
	r.loadout=Kit.snapshot(s)
	r.partner_kit=Kit.snapshot(s,true)
	r.patrol=s.snapshot()
	store.slot=r
	ok(store.good(r),"valid patrol %d"%s.index)
	var out:=store.restore(JSON.stringify(r))
	ok(JSON.stringify(out)==JSON.stringify(r),"cloud bytes %d"%s.index)
	return out

func _legacy()->void:
	var old:=store.cuts.filter(func(b):return b.id not in Store.COAST)
	ok(old.size()==87 and store.cuts.size()==93,"v5 to v6 manifest")
	for n in old.size():
		var r:=Store.start(9507)
		r.at=n
		r.version=5
		r.erase("rescue")
		r.erase("case_kit")
		r.armed=n>1
		r.choice=0 if n>=20 else -1
		if r.armed:r.loadout=Kit.fresh("smg","shotgun","smg")
		if old[n].kind=="operation":
			r.patrol={"task":1,"mask":7,"seconds":25.46,"x":.0,"z":-14.}
		var raw:=JSON.stringify({"story":"0.2","run":r,"revision":5,"seen":n,"best":{"battleSet_0":842.}})
		ok(store.read(raw),"migrate "+str(n))
		if store.slot.is_empty():continue
		ok(store.cuts[store.seen].id==old[n].id and store.seen==store.slot.at,"old map "+str(n))
		ok(store.slot.patrol==r.patrol and store.slot.version==6 and store.records.battleSet_0==842.,"old mask and record")
		if r.armed:ok(store.slot.loadout==r.loadout,"old gear")
		var raw2:=store.dump()
		ok(store.read(raw2) and raw2==store.dump(),"migration stable")
	for test in [-1,87,91,1.23]:
		var bad:=Store.start(91)
		bad.version=5
		bad.at=test
		ok(store.restore(JSON.stringify(bad)).is_empty(),"out of range legacy "+str(test))

func _loadouts()->void:
	for a in Kit.PRIMARY:
		for b in Kit.PRIMARY:
			if a==b:continue
			for h in [a,b,"knife","pistol"]:
				var kit:=Kit.fresh(a,b,h)
				kit.magazines[a][0]=2
				kit.magazines[b][0]=1
				var use:=Board.issue(kit)
				ok(use.slots.size()==4 and use.hand=="sniper" and use.slots.has("sniper"),"mission issue")
				use.magazines.sniper[0]=0
				var after:=Board.stow(kit,use)
				ok(after.slots==kit.slots and not after.slots.has(""),"all 20 inventory orders")
				for k in kit.magazines:
					if k!="sniper":ok(after.magazines[k]==kit.magazines[k],"unaffected magazine")
				ok(after.hand in after.slots and after.gun in after.slots,"correct selection")

func _sim(id:int,level:=1,c:Dictionary={},prior:Dictionary={}):
	events.clear()
	var s:=Op.new()
	s.setup(id,level,{"patrol":c,"rescue":prior},Layout.plan(id),36253)
	s.event.connect(func(x):events.append(x))
	for p in [false,true]:Kit.restore(s,Kit.fresh("rifle","sniper","sniper"),p)
	ok(s.space.used_bake,"uses graph "+str(id))
	ok(s.total==[14,26,28][id-20] and s.roster.size()==s.total,"surveyed roster")
	return s

func steer(s,i:int,fire:=false,mate:=-1,second:=false)->void:
	shape.clear()
	var eye:Vector3=s.player.pos+UP*1.575
	var at:Vector3=shape.pose(s.foes[i]).sternum
	s.set_aim_ray(eye,eye.direction_to(at))
	if mate>=0:
		var a:Vector3=s.ally.pos+UP*1.575
		var dir:Vector3=a.direction_to(shape.pose(s.foes[mate]).sternum)
		s.partner.control(s,{"move":Vector2.ZERO,"eye":a,"ray":dir,"aim":true,"attack":second,
			"look_yaw":atan2(-dir.x,-dir.z),"look_pitch":asin(dir.y)})
	s.tick(DT,Vector2.ZERO,at,{"aim":true,"attack":fire})

func _pairs(diff:int,side:int,manual:bool)->void:
	var s=_sim(20,diff)
	s.partner.take_control(s,manual)
	var b=s.battle
	for idx in 2:
		var posts:Array=s.layout.stations[0] if idx==0 else s.layout.relay
		s.player.pos=posts[side]
		s.ally.pos=posts[1-side]
		var lead:int=[0,6][idx]+side
		var mate:int=[0,6][idx]+1-side
		for i in 164:steer(s,lead if manual else mate,false,mate if manual else -1)
		ok(b.pair==idx and s.stats.partner_shots==idx*int(manual),"no premature shot")
		if not manual:
			s.command()
			ok(b.assigned==mate,"actor bound to mark")
			for i in 110:
				steer(s,lead)
				if b.ready:break
			ok(b.ready,"buddy has physical shot")
		ok(not s.use() and not s.confirmed and s.prompt()=="","skip not possible")
		for j in 30:steer(s,lead,j==0,mate if manual else -1,manual and j==6)
		ok(s.stats.shot==idx+1,"hero shot")
		ok(s.stats.support_kills==idx+1 and s.ally.ammo==4-idx,"partner fired only once")
		ok(s.stats.paired_hits==idx+1 and b.pair==idx+1 and not b.alarm,"sync "+str([idx,diff,manual,side,s.kills,b.doubles]))
		ok(s.task==idx and s.kills==2+idx*2,"two observers per relay")
		var out:=_save(s)
		var again=_sim(20,diff,out.patrol)
		ok(again.lost_mask==s.lost_mask and again.kills==s.kills and again.battle.doubles==idx+1,"stable pair restore")
		ok(again.battle.pair==idx+1 and not again.battle.alarm,"post order on resume")
		if idx==0:
			var both:Array=again.battle.objectives(again)
			ok(both.size()==2 and again.foes[both[0]].ticket==6 and again.foes[both[1]].ticket==7,"tickets independent of actor index")

func _noise()->void:
	var s=_sim(20)
	s.set_aim_ray(s.player.pos+UP*1.5,Vector3.UP)
	s.tick(DT,Vector2.ZERO,Vector3.INF,{"aim":true,"attack":true})
	ok(s.battle.alarm and "alarm" in events,"unsuppressed miss alarms")
	for j in 70:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok(not s.lost and s.task==0 and s.elapsed>1.,"fight continues")
	var late=_sim(20)
	for i in 30:steer(late,1)
	steer(late,1,true)
	for i in 35:steer(late,1)
	ok(late.kills==1 and late.battle.alarm and late.stats.paired_hits==0,"no false double")
	var wall=_sim(20)
	wall.set_aim_ray(wall.player.pos+UP*1.575,Vector3.FORWARD)
	wall.tick(DT,Vector2.ZERO,Vector3.INF,{"aim":true})
	wall.command()
	ok(wall.battle.assigned<0,"wall isn't a target")
	for i in 45:steer(wall,1)
	wall.command()
	for i in 140:steer(wall,0)
	ok(wall.battle.ready,"spotter ready")
	var pos:Vector3=wall.ally.pos
	wall.player.pos=pos.lerp(wall.foes[1].pos,.056)
	for i in 24:steer(wall,0)
	ok(not wall.battle.ready,"friendly blocks muzzle")
	var duel=_sim(20)
	duel.partner.take_control(duel,true)
	for i in 18:steer(duel,0,false,1)
	steer(duel,0,true,1)
	for i in 10:steer(duel,0,false,1)
	duel.partner.take_control(duel,false)
	for i in 45:steer(duel,0)
	ok(duel.battle.alarm and duel.kills==1,"unplug cannot auto-kill")
	var old=_sim(21,1,{},{"alarm":true,"doubles":0})
	var now=_sim(21,1,{},{"alarm":false,"doubles":2})
	for j in 180:
		for a in [old,now]:a.tick(DT,Vector2.ZERO,Vector3.INF,{})
	ok(old.battle.ambulance_z>now.battle.ambulance_z+8.,"night outcome changes evacuation")

func _columns()->void:
	for idx in [21,22]:
		var cp:={"task":1,"x":0.,"z":-46.,"mask":(1<<int([26,28][idx-21]))-1,"seconds":32.5,"van":-38.,"route_time":.0}
		var s=_sim(idx,1,cp)
		var b=s.battle
		ok(b.platoon.troops.size()==12 and b.tanks.size()==idx-20,"landing force")
		ok(not s.won and not s.complete and b.blocked(s),"clearing infantry does not neutralise armour")
		var shots:=[]
		b.blast.connect(func(p,r,kind):shots.append([kind,r,p]))
		for j in b.tanks.size():
			var veh:Dictionary=b.tanks[j]
			var center:Vector3=b.tank_center(veh)
			var pos:=Vector3(8.,0.,-53.) if idx==21 else Vector3(8.,0.,-101. if j==1 else -43.)
			s.player.pos=pos
			if j==0:
				for i in 162:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
				ok(veh.lock>.0,"enemy acquired a clear lane")
				for i in 175:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
				ok(s.stats.near_shells>=1 and s.stats.injury>0.,"shell has gameplay damage")
			var eye:Vector3=pos+UP*1.52
			center=b.tank_center(veh)
			ok(b.visible(s,eye,center),"firing point")
			# Use the gameplay ray, including the registered tank's actual
			# clock. A hull impact, turret interruption and near miss differ.
			var rays=preload("res://combat/sim_targets.gd").new()
			var muzzle:=center+Vector3.LEFT*5.
			var body:Dictionary=rays.trace(s.space,[],muzzle-UP,center-UP+Vector3.RIGHT*4.)
			ok(body.get("machine",-1)==j and not body.get("turret",true) and body.normal.x<-.9,"physical hull hit")
			var gap:Dictionary=rays.trace(s.space,[],muzzle+UP,center+UP+Vector3.RIGHT*2.)
			ok(not gap.has("machine"),"no invisible armour")
			var sight:Dictionary=rays.trace(s.space,[],muzzle,center+Vector3.RIGHT*3.)
			ok(sight.get("machine",-1)==j and sight.get("turret",false) and sight.point.x<center.x-1.2,"gun stops at turret")
			body.weapon="sniper"
			sight.weapon="sniper"
			veh.cool=.1;veh.lock=.4
			b._on_round(s,body)
			ok(veh.lock==.4,"hull hit cannot stop gun")
			b._on_round(s,sight)
			ok(veh.lock==.0 and veh.cool>=2.5 and not veh.down,"gun suppression, never destruction")
			var cover=s.layout.blocks[13 if idx==21 else 4]
			var box:Vector2=cover.rect.get_center()
			var dummy:=Vector3(box.x,1.,box.y)
			ok(not b.command(s,0,eye,Vector3.BACK),"miss cannot tag")
			b.command(s,0,dummy,dummy.direction_to(center))
			ok(b.marked<0,"cannot tag behind a wall")
			s.set_aim_ray(eye,eye.direction_to(center))
			s.command()
			ok(b.marked==j,"mark verified")
			if j==0 and idx==22:
				var p2:Vector3=b.tank_center(b.tanks[1])
				b.command(s,1,eye,eye.direction_to(p2))
				ok(b.marked==0,"simultaneous command debounced")
			for i in 132:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
			ok(veh.down and b.marked<0 and b.support_cd>0.,"delayed fire")
			var stamp:float=veh.age
			for i in 260:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
			ok(veh.age==stamp and b.support_cd<=.0,"wreck cannot drift")
		ok(b.clear_armor() and b.hits==idx-20,"armour eliminated")
		var save:=_save(s)
		var again=_sim(idx,1,save.patrol)
		ok(again.battle.clear_armor() and not again.battle.blocked(again),"vehicles persist")
		for t in b.tanks:
			ok(is_equal_approx(t.age,again.battle.tanks[t.slot].age),"location of wreck")
		s.player.pos=s.layout.stations[1][0]
		s.ally.pos=s.layout.stations[1][1]
		s.use()
		for i in 220:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
		ok(s.task==2 and not s.complete,"bridge and ferry need time")
		for i in 1140:s.tick(DT,Vector2.ZERO,Vector3.INF,{})
		ok(s.complete and b.objective_met(s) and s.won,"evacuation completed after animation")
		ok(s.stats.saved_vans==2,"two vehicles out")
		var r:=_save(s)
		ok(_sim(idx,1,r.patrol).complete,"clear persists")
		ok(shots.size()>1,"artillery action")
