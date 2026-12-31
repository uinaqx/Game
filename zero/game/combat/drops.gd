## Equipment on the present floor only. An enemy's original roster ticket
## (never the order of death) owns at most one loose weapon at a time.
extends RefCounted

signal changed
const Kit=preload("res://combat/loadout.gd")
const Props=preload("res://combat/supply_props.gd")
const MAG:=Kit.Arsenal.MAG_SIZE
const NAMES:={"rifle":"步枪","sniper":"狙击枪","shotgun":"霰弹枪","smg":"冲锋枪","lmg":"轻机枪"}
const ISSUED:={"sentry":"rifle","grenadier":"rifle","marksman":"sniper","gunner":"lmg","smg":"smg","shotgun":"shotgun"}
const HOLD:=.45
const REACH:=1.35
const ROWS:=36
const UP:=Vector3.UP
# Station number, surveyed face, yaw, local stock. These clip onto the front
# of existing solid equipment. No extra obstacle spans the approach lane.
const STATIONS:={
	13:[1,Vector3(-2.78,0,-45.28),PI*.5,["rifle","shotgun"]],
	14:[2,Vector3(-5.06,0,1.63),0.,["sniper","lmg"]],
	2:[3,Vector3(2.89,0,.83),0.,["shotgun","smg"]],
	17:[4,Vector3(-3.37,0,.7),0.,["rifle","lmg"]],
	5:[5,Vector3(3.63,0,.05),0.,["shotgun","rifle"]],
	6:[6,Vector3(-3.43,0,.6),0.,["smg","sniper"]],
	8:[7,Vector3(-3.81,0,2.34),0.,["lmg","sniper"]],
	18:[8,Vector3(-5.,0,2.92),PI*.5,["shotgun","rifle"]],
	10:[9,Vector3(-.97,0,-.75),0.,["lmg","shotgun"]],
	21:[10,Vector3(-9.,0,1.05),0.,["lmg","sniper"]],
	22:[11,Vector3(5.,0,1.82),-PI*.5,["rifle","shotgun"]]
}

var _sim
var _root:Node3D
var _host:Node3D
var _stock:Array=[]
var _normal:=Vector3.BACK
var _face:=Vector3.INF
var _spent:=[[],[]]
var _issued:=0
var _items:Dictionary={}
var _press:=[{},{}]
var _serial:=0
var _site:=-1
var _clock:=.0
var _last_kills:=-1
var _team:=false

func active()->bool:
	return _sim!=null and is_instance_valid(_root)

func clear()->void:
	if is_instance_valid(_root):
		if _root.get_parent():_root.get_parent().remove_child(_root)
		_root.queue_free()
	_root=null
	_host=null
	_sim=null
	_team=false
	_clock=.0
	_site=-1
	_last_kills=-1
	_items.clear()
	_stock=[]
	_spent=[[],[]]
	_press=[{},{}]
	_issued=0
	_serial=0

# Stage calls prepare with the camera still in the preceding area, so the
# first visible render includes the stocked rack and the weapon shaders.
static func prepare(fight)->bool:
	if fight.is_range or fight.sim.index<=0:return true
	if not Props.prime():return false
	if fight.sim.index in STATIONS and not fight.has_node("FieldStores"):
		var floor_root:=Node3D.new()
		floor_root.name="FieldStores"
		fight.add_child(floor_root)
		var spec:Array=STATIONS[fight.sim.index]
		var frame:=Props.locker(spec[0],spec[3])
		frame.position=spec[1]
		frame.rotation.y=spec[2]
		floor_root.add_child(frame)
	return true

func setup(fight,data:Dictionary={})->void:
	clear()
	if not is_instance_valid(fight) or fight.is_range:return
	var sim=fight.sim
	if sim.index<=0 or not sim.weapons_ready or sim.loadout.size()!=4:return
	_sim=sim
	_site=sim.index
	_team=fight.is_operation
	_root=fight.get_node_or_null("FieldStores")
	if not _root:
		_root=Node3D.new()
		_root.name="FieldStores"
		fight.add_child(_root)
	if _site in STATIONS:
		var info:Array=STATIONS[_site]
		_stock=info[3]
		_normal=Vector3.BACK.rotated(UP,info[2])
		_face=info[1]+_normal*.34
		_host=_root.get_node_or_null("Locker%02d"%info[0])
		if not _host:
			_host=Props.locker(info[0],_stock)
			_host.position=info[1]
			_host.rotation.y=info[2]
			_root.add_child(_host)
	var saved:=clean(data)
	if saved.get("site",-1)!=_site:return
	_issued=saved.mask
	_spent=saved.racks
	if _host:
		for old in _spent:
			if not old.is_empty():Props.return_gun(_host,old[0],old[1])
	for rec in saved.rows:
		var point:=Vector3(rec[2],0,rec[3])
		if not _legal(point):point=_landing(point,.0,false)
		if point.is_finite():_spawn(rec[0],rec[1],point,rec[4],rec[5],rec[6],rec[7],rec[8],rec[9])

static func _num(x,lo:float,hi:float,whole:=false)->bool:
	return (x is float or x is int) and is_finite(x) and x>=lo and x<=hi and (not whole or floor(x)==x)

# No Nodes, Vector3s, per-frame ids or arbitrary filenames from a save.
# JSON integers arrive as floats. A malformed table never grants a weapon.
static func clean(data)->Dictionary:
	if not (data is Dictionary) or not _num(data.get("site"),1,22,true) or data.site==12:return {}
	if not _num(data.get("mask"),0,(1<<ROWS)-1,true):return {}
	if not (data.get("racks") is Array) or data.racks.size()!=2:return {}
	if not (data.get("rows") is Array) or data.rows.size()>ROWS:return {}
	var out:={"site":int(data.site),"mask":int(data.mask),"racks":[[],[]],"rows":[]}
	for i in 2:
		var record:Variant=data.racks[i]
		if not (record is Array):return {}
		if record.is_empty():continue
		if out.site not in STATIONS or record.size()!=2 or not _num(record[0],0,1,true) or record[1] not in Kit.PRIMARY:return {}
		out.racks[i]=[int(record[0]),record[1]]
	var seen:=0
	for r in data.rows:
		if not (r is Array) or r.size()!=10 or not _num(r[0],0,ROWS-1,true) or r[1] not in Kit.PRIMARY:return {}
		var bit:=1<<int(r[0])
		if seen&bit or not (int(out.mask)&bit):return {}
		if not _num(r[2],-35.,35.) or not _num(r[3],-160.,21.) or not _num(r[4],0,MAG[r[1]],true):return {}
		if not _num(r[5],0.,.821) or not _num(r[6],0.,1.041) or not _num(r[7],0.,.601):return {}
		if not (r[8] is bool) or (r[8] and r[1]!="lmg") or not _num(r[9],-TAU,TAU):return {}
		seen|=bit
		# Both coordinates originate in a single-precision world vector.
		# Recreate that precision after JSON decimal parsing, even when
		# the object lands almost exactly on the world centre line.
		var pos:=Vector2(float(r[2]),float(r[3]))
		out.rows.append([int(r[0]),r[1],pos.x,pos.y,int(r[4]),float(r[5]),float(r[6]),float(r[7]),r[8],float(r[9])])
	return out

func snapshot()->Dictionary:
	if not active():return {}
	_collect()
	var rows:=[]
	for key in _items:
		var item:Dictionary=_items[key]
		var p:Vector3=item.pos
		rows.append([key,item.hand,p.x,p.z,item.ammo,item.progress,item.cycle,item.lock,item.mounted,item.yaw])
	return {"site":_site,"mask":_issued,"racks":_spent.duplicate(true),"rows":rows}

func _legal(p:Vector3)->bool:
	if not _sim.space.clear(p) or _sim.space._open(Vector2(p.x,p.z)):return false
	if _host and _face.distance_squared_to(p)<2.25:return false
	if _sim.layout.has("exit") and _sim.layout.exit.distance_squared_to(p)<4.:return false
	if _team:
		for ends in _sim.layout.stations:
			for at:Vector3 in ends:
				if p.distance_squared_to(at)<4.2:return false
	if _site==4 and p.distance_squared_to(Vector3(4.13,.0,-.7))<4.:return false
	if _site==13 and (p.distance_squared_to(Vector3(-8.15,0,-18.39))<4. or p.distance_squared_to(Vector3(7.88,0,-23.12))<4.):return false
	return true

# Route a subdued guard's gear beyond the radius of the higher-priority
# body interaction. A high platform projects to dry ground at its foot.
func _landing(at:Vector3,yaw:float,quiet:bool)->Vector3:
	var origin:=at.slide(UP)
	var direct:bool=at.y<.4 and _sim.space.clear(origin)
	var right:=Vector3.RIGHT.rotated(UP,yaw)
	var alt:=Vector3.INF
	var radius:float=2.17 if quiet else .97
	for r:float in [radius,radius+.61,1.46,.72,2.7,3.5,4.5,6.,8.]:
		for i in 16:
			var pos:=origin+right.rotated(UP,TAU*((i*7)%16)/16.)*r
			if not _legal(pos):continue
			if direct and not _sim.space.can_cut(origin,pos):continue
			if not alt.is_finite():alt=pos
			var free:=true
			for other in _items.values():
				if other.pos.distance_squared_to(pos)<.66:free=false;break
			if free:
				# Prefer clearance for the entire rifle, not just its centre.
				if not _sim.space.clear(pos+Vector3.RIGHT*.26) or not _sim.space.clear(pos-Vector3.RIGHT*.26):continue
				return pos
	if alt.is_finite():return alt
	if _legal(origin):return origin
	var best:=INF
	for pos:Vector3 in _sim.space.corners:
		if pos.distance_squared_to(origin)<best and _legal(pos):
			best=pos.distance_squared_to(origin)
			alt=pos
	return alt

func _spawn(source:int,hand:String,at:Vector3,ammo:int,progress:float,cycle:float,lock:float,mounted:bool,yaw:float,from:Vector3=Vector3.INF)->void:
	_issued|=1<<source
	_serial+=1
	var body:=Props.cradle() if mounted else Props.gun(hand)
	body.rotation.y=yaw
	_root.add_child(body)
	var duration:=.0
	if from.is_finite() and not mounted:
		duration=clampf(sqrt(.18*from.y),.24,1.18)
		body.position=from
	else:body.position=at
	_items[source]={"id":"G%d_%d"%[source,_serial],"hand":hand,"ammo":ammo,"source":source,"pos":at,
		"progress":progress,"cycle":cycle,"lock":lock,"mounted":mounted,"yaw":yaw,"body":body,
		"from":from,"span":duration,"fall":duration}

func _collect()->void:
	if _last_kills==_sim.kills:return
	_last_kills=_sim.kills
	for foe in _sim.foes:
		if foe.hp>.0:continue
		var kind:String=foe.get("issued_kind",foe.kind)
		if not ISSUED.has(kind):continue
		var source:=int(foe.get("ticket",foe.uid-1))
		if source<0 or source>=ROWS:continue
		if kind!="gunner":foe.hand="none"
		if _issued&(1<<source):continue
		_issued|=1<<source
		if foe.get("archived",false):continue
		var hand:String=ISSUED[kind]
		var post:Vector3=foe.get("gun_post",foe.pos) if kind=="gunner" else foe.pos
		if not post.is_finite():post=foe.pos
		var p:=_landing(post,foe.yaw,foe.get("subdued",false))
		if not p.is_finite():continue
		var cap:int=MAG[hand]
		var rounds:=clampi(int(foe.get("ammo",ceili(cap*.5))),0,cap)
		var from:=post+UP*(.23 if foe.get("subdued",false) else .98)
		if post.y>1.:from.x=p.x;from.z=p.z
		var yaw:=wrapf(float(foe.yaw)+source*.653,-PI,PI)
		_spawn(source,hand,p,rounds,.0,.0,.0,kind=="gunner",yaw,from)

func tick(dt:float)->void:
	if not active():return
	_clock+=dt
	# A discarded bolt-action weapon stays uncycled until it is picked
	# back up. Only its pickup lockout and physical fall can advance.
	for key in _items:
		var item:Dictionary=_items[key]
		if item.lock>.0:item.lock=maxf(.0,item.lock-dt)
		if item.fall<=.0:continue
		item.fall=maxf(.0,item.fall-dt)
		var t:float=1.-item.fall/item.span
		var p:Vector3=item.from.lerp(item.pos,t)
		p.y+=(.23+item.from.y)*t*(1.-t)
		item.body.position=p
		item.body.rotation=Vector3((1.-t)*.57,item.yaw-(1.-t)*.89,(t-1.)*.91)
	_collect()

func _actor(p2:bool)->Dictionary:
	if not active() or _sim.lost or not _sim.weapons_ready:return {}
	# A spent lookout can drop a weapon by the relay. Do not exchange
	# either shooter's loan rifle while a synchronised shot is pending.
	if _team and _sim.battle and _sim.battle.hold_posts():return {}
	if p2:
		if not _team or not _sim.partner.local or not _sim.partner.is_up(_sim) or _sim.partner.waiting:return {}
		if _sim.partner.can_operate(_sim) or _sim.partner.can_revive(_sim):return {}
	elif _team and (_sim.confirmed or _sim.rescue_time>.0 or _sim.carrying() or (_sim.battle and _sim.battle.aid and _sim.battle.aid.close(_sim))):return {}
	elif _sim.has_method("take_body") and (_sim.haul.active() or _sim.knock>=0):return {}
	var a:Dictionary=_sim.ally if p2 else _sim.player
	if a.hp<=.0 or a.get("down",false) or a.action in ["dodge","slide","restrain","kneel","down","death"]:return {}
	return a

func _view(a:Dictionary,p2:bool)->Vector3:
	var front:=Vector3.FORWARD.rotated(UP,a.yaw)
	if p2:
		var yaw:float=_sim.partner._manual._heading
		return Vector3.FORWARD.rotated(UP,yaw) if is_finite(yaw) else front
	if _sim._held.has("view_forward"):return _sim._held.view_forward
	# A paused rack resets combat input. Keep the last camera heading
	# even if the operator's hips still face along the previous wall.
	var stage:=_root.get_parent()
	if stage and stage.has_method("rotate_view"):return stage.direction
	return front

func near(p2:=false)->Dictionary:
	var a:=_actor(p2)
	if a.is_empty():return {}
	var pos:Vector3=a.pos
	var facing:=_view(a,p2)
	if _host:
		var dist:=pos.distance_to(_face)
		if dist<1.68 and (pos-_face).dot(_normal)>=-.01 and _sim.space.can_cut(pos,_face):
			if dist<.68 or facing.dot(pos.direction_to(_face))>.16:
				return {"id":"K%d"%STATIONS[_site][0],"host":true,"options":_stock,"used":not _spent[int(p2)].is_empty(),"dist":dist,"hand":"","ammo":0}
	var best:=INF
	var target:Dictionary={}
	for key in _items:
		var obj:Dictionary=_items[key]
		if obj.lock>.0 or obj.fall>.0:continue
		var gap:float=pos.distance_squared_to(obj.pos)
		if gap>REACH*REACH:continue
		var dot:=facing.dot(pos.direction_to(obj.pos))
		if gap>.28 and dot<.37:continue
		var score:=gap*.35-dot
		if score>=best or not _sim.space.can_cut(pos,obj.pos):continue
		best=score
		target={"id":obj.id,"host":false,"hand":obj.hand,"ammo":obj.ammo,"dist":sqrt(gap),"source":obj.source,"options":[],"used":false}
	return target

func describe(p2:=false,slot:=-1)->String:
	var target:=near(p2)
	if target.is_empty():return ""
	if target.host and slot<0:return "武器仓 · 补弹与换枪" if not target.used else "武器仓 · 补充弹药"
	if target.host and target.used:return "本仓已换过武器"
	if target.host and slot not in [0,1]:return ""
	var belt:=Kit.slots(_sim,p2)
	var at:=belt.find(_actor(p2).hand)
	if at<2:return "按 3 或 4 选要换下的枪" if not p2 else "按 Y 选要换下的枪"
	var weapon:String=target.options[slot] if target.host else target.hand
	if weapon in belt:
		return "%s已携带 · 补充弹药"%NAMES[weapon] if target.host or target.ammo>0 else "%s · 空弹匣"%NAMES[weapon]
	return "用%s替换 %d %s"%[NAMES[weapon],at+1,NAMES[belt[at]]]

func _finish(i:int,msg:String,ok:=false)->Dictionary:
	_press[i]={"ended":true}
	return {"done":true,"ok":ok,"progress":1. if ok else .0,"msg":msg}

func _notify()->void:
	_sim.cue.emit("pickup",.8,1.02)
	changed.emit()

func refill(p2:bool,slot:=0)->String:
	var target:=near(p2)
	if not target.get("host",false) or slot not in [0,1]:return "请靠近武器仓"
	if not Kit.refill(_sim,p2):return "弹药已满"
	_notify()
	return "弹药已补满"

static func hand_available(obj:Dictionary,bag:Dictionary)->bool:
	if bag.is_empty():return false
	if obj.hand not in bag.slots:return true
	return obj.ammo>0 and bag.magazines[obj.hand][0]<MAG[obj.hand]

func hold(dt:float,p2:bool,down:bool,slot:=-1)->Dictionary:
	var i:=int(p2)
	if not down:
		_press[i]={}
		return {"done":false,"ok":false,"progress":.0,"msg":""}
	var state:Dictionary=_press[i]
	if state.has("ended"):return _finish(i,"")
	if state.has("taken"):return _finish(i,"已被搭档拿走")
	var target:=near(p2)
	if target.is_empty() or target.host!=(slot>=0) or slot>1:return _finish(i,"")
	var actor:=_actor(p2)
	if actor.hit>.0 or actor.stun>.0:return _finish(i,"换枪被打断")
	if state.is_empty():
		if actor.hand not in Kit.PRIMARY or target.used:return _finish(i,describe(p2,slot))
		state.merge({"start":_clock,"id":target.id,"slot":slot,"hand":actor.hand,"hp":actor.hp,"elapsed":.0})
	elif state.id!=target.id or state.slot!=slot or state.hand!=actor.hand or actor.hp<state.hp:
		return _finish(i,"")
	state.elapsed+=maxf(.0,dt)
	if state.elapsed<HOLD-.000001:
		return {"done":false,"ok":false,"progress":state.elapsed/HOLD,"msg":""}
	var other:Dictionary=_press[1-i]
	if not target.host and other.get("id","")==state.id:
		# The director samples P1 then P2. Respect an earlier start by P2
		# when a long render frame would otherwise invert the winner.
		if (other.start<state.start or (p2 and other.start==state.start)) and other.elapsed+dt>=HOLD-.000001:
			var rival:=near(not p2)
			if rival.get("id","")==state.id:
				var mate:=_actor(not p2)
				if mate.hit<=.0 and mate.stun<=.0 and mate.hp>=other.hp and mate.hand==other.hand:
					var bag:=Kit.snapshot(_sim,not p2)
					if hand_available(rival,bag):return _finish(i,"已被搭档拿走")
	var hand:String=target.options[slot] if target.host else target.hand
	var obj:Dictionary={} if target.host else _items[target.source]
	var result:=Kit.exchange(_sim,hand,int(obj.get("ammo",-1)),p2,float(obj.get("progress",.0)),float(obj.get("cycle",.0)))
	if not result.ok:
		if result.refill:return _finish(i,"弹药已满" if target.host or target.ammo>0 else "弹匣是空的")
		return _finish(i,"当前无法换枪")
	if target.host:
		if not result.refill:
			_spent[i]=[slot,result.weapon]
			Props.return_gun(_host,slot,result.weapon)
	else:
		if other.get("id","")==state.id:other.taken=true
		_items.erase(target.source)
		obj.body.queue_free()
		if not result.refill:
			_spawn(target.source,result.weapon,obj.pos,result.ammo,result.reload_saved,result.cycle,.6,false,obj.yaw,actor.pos+UP*.87)
	_notify()
	return _finish(i,"弹药已补充" if result.refill else "已换上"+NAMES[hand],true)
