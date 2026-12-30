## Collision and information-flow checks. Build sight lines on the real
## surveys. Separate tests drive the unmodified patrol through each gate.
extends SceneTree
const Sim=preload("res://combat/infiltration.gd")
const Map=preload("res://world/layout.gd")
const Store=preload("res://story/storage.gd")
const Sight=preload("res://cast/op_sight.gd")
const STEP:=1./60.
var checks:=0
var failures:=0
var label:=""
var cues:=[]
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		if failures<24:printerr("FAIL ",label,": ",what)
		failures+=1
func fresh(n:int=7,d:int=1)->Sim:
	var s=Sim.new()
	s.setup(n,d,{},Map.map(n),92)
	s.cue.connect(func(k,_a,_b):cues.append(k))
	for f in s.foes:
		f.vel=Vector3.ZERO;f.dwell=5.3
	cues.clear()
	return s
func frames(s:Sim,n:int,held:Dictionary={},move:=Vector2.ZERO)->void:
	for i in n:s.tick(STEP,move,Vector3.INF,held)
func peek(edge:float,gun:String)->void:
	label="wall/%s/%d"%[gun,edge]
	var s:=fresh()
	s.equip(gun)
	var p:=s.player
	p.pos=Vector3(-4.3,0.,1.25)
	p.yaw=.0
	p.mount=edge
	s.press("cover")
	check(s.wall.block==0 and not s.wall.low and p.braced,"high wall")
	frames(s,20)
	check(p.in_cover and not p.exposed and p.cover_weight<.04,"standing tucked")
	s.press("attack")
	frames(s,18,{"attack":true,"aim":true})
	check(s.stats.shot==0 and s.wall.hint>.0 and not p.exposed,"no barrel through wall")
	frames(s,74,{},Vector2.RIGHT*edge)
	var hidden:Vector3=p.pos
	check(s.wall.side==edge and absf(hidden.x+4.3)>2.47,"at edge %s"%hidden)
	var pt:=Vector3(hidden.x+edge*.75,1.5,-4.67)
	var cam:Vector3=pt+Vector3.BACK*7.
	s.set_aim_ray(cam,Vector3.FORWARD)
	frames(s,15,{"aim":true})
	check(p.exposed and not p.in_cover and s.wall.can_fire(),"exposed with sights")
	check((p.pos.x-hidden.x)*edge>.71 and p.lean*edge>.99,"real body translation")
	check(s.space.clear(p.pos) and s.space.can_shoot(p.pos,pt),"sees around corner")
	check(not s.space.can_shoot(hidden,Vector3(hidden.x,.0,-4.67)),"hidden blocks reciprocal shot")
	s.press("attack")
	frames(s,2,{"aim":true})
	check(s.stats.shot==1 and not s.last_shot.obstructed,"round clears the high wall")
	check(s.last_shot.suppressed==(gun=="pistol"),"weapon noise")
	frames(s,29)
	check(p.in_cover and p.pos.distance_to(hidden)<.025 and absf(p.lean)<.01,"retracted")
	s.press("reload");frames(s,5)
	check(p.in_cover and p.reload>.0 and not p.exposed,"reload behind cover")
	frames(s,102)
	check(p.ammo==p.capacity and p.in_cover,"reload seated")
	if s.wall._blocked:
		# A flanker can reach the corner while the rifle is reloading.
		# Do not let a quick tap teleport either actor through the other.
		var near:Vector3=hidden+Vector3.RIGHT*.756*edge
		var closing:=s.foes.filter(func(f):return f.hp>.0 and f.pos.distance_squared_to(near)<.71)
		check(not closing.is_empty(),"occupied by live flanker")
		for f in closing:
			f.pos=Vector3(8.96,.0,-12.77)
			f.stun=.8
	s.press("attack")
	frames(s,15)
	check(s.stats.shot==2,"tap buffered through peek")
	s.press("dodge");frames(s,3)
	check(not s.wall.active() and not p.braced and p.lean==.0,"dodge releases")
func low_wall()->void:
	label="low"
	var s:=fresh(6)
	var p:=s.player
	p.pos=Vector3(-4.,.0,1.34)
	p.yaw=.0
	s.brace()
	frames(s,20)
	check(s.wall.low and p.in_cover and p.cover_weight>.96 and p.at_lip,"kneeling")
	var base:Vector3=p.pos
	check(s.space.shield_from(Vector3(-4.,.0,-2.9),p.pos).is_finite(),"shield in lane")
	s.set_aim_ray(base+Vector3.UP*1.54,Vector3.FORWARD)
	s.press("attack");frames(s,9,{"aim":true})
	check(p.exposed and not p.in_cover and s.stats.shot==1 and not s.last_shot.obstructed,"pop up shot")
	frames(s,28)
	check(p.in_cover and p.cover_weight>.95 and not p.exposed,"returns to cover")
	frames(s,8,{},Vector2.DOWN)
	check(not s.wall.active() and not p.braced,"retreat")
func data()->void:
	label="save"
	var s:=fresh(13)
	var f:=s.foes[0]
	s.stealth_count=1;s.power=0
	f.pos=Vector3(-3.99,.0,3.31);f.yaw=1.348;f.fall_axis=-.65;f.subdued=true;f.hp=.0
	var store=Store.new();store.testing=true
	store.cuts=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json")).cuts
	var slot:=Store.start(751)
	for k in store.cuts.size():
		if store.cuts[k].id=="inspection":slot.at=k
	slot.reader=0;slot.bypassed=1;slot.hides=s.stash()
	var parsed:=store.restore(JSON.stringify(slot))
	check(parsed.hides.size()==1,"checkpoint includes location")
	var r:=fresh(13)
	r.restore_reader(parsed.reader,parsed.incidents,parsed.bypassed,parsed.hides)
	check(r.foes[0].pos.is_equal_approx(f.pos) and is_equal_approx(r.foes[0].yaw,f.yaw) and not r.foes[0].archived,"same location")
	slot.hides=[[.5,1,2,3,4,0],[0,"bad",0,0,0,0]]
	parsed=store.restore(JSON.stringify(slot))
	check(parsed.hides.is_empty(),"malformed positions never applied")
	slot.erase("hides");slot.erase("covert")
	parsed=store.restore(JSON.stringify(slot))
	r=fresh(13);r.restore_reader(0,0,1,parsed.hides)
	check(r.foes[0].archived and parsed.covert==0,"older checkpoints stay inert")
func carry()->void:
	label="haul"
	var s:=fresh(7)
	var p:=s.player
	var f:=s.foes[0]
	f.pos=Vector3(.0,.0,.0);f.yaw=.0
	p.pos=Vector3(.0,.0,1.19)
	check(s.prompt()=="无声制服","prompt")
	s.use();frames(s,70)
	check(s.stats.quiet==1 and f.subdued and s.prompt()=="拖动守卫","available")
	var initial:Vector3=f.pos
	s.use()
	frames(s,36)
	check(s.haul.active() and f.action=="dragged" and p.action=="drag" and s.prompt()=="放下守卫","animated grip")
	for n in 97:
		frames(s,1,{},Vector2.DOWN)
		check(absf(p.pos.distance_to(f.pos)-1.02)<.003 and s.space.clear(f.pos),"span")
	check(f.pos.distance_to(initial)>2.25 and s.stats.drags==1,"moved")
	frames(s,78,{},Vector2.LEFT)
	check(p.pos.x< -1. and s.space.can_run(p.pos,f.pos),"turn with body")
	s.use();frames(s,25)
	var after:Vector3=f.pos
	check(not s.haul.active() and f.action=="death" and f.phase==1.,"lay flat")
	frames(s,8)
	check(after==f.pos and not s.alert and s.haul.closest(s)==0,"body stays")
	check(cues.has("haul_grip") and cues.has("haul_slide") and cues.has("haul_lay"),"foley")
	s.take_body();frames(s,37)
	s.press("rifle");frames(s,2)
	check(not s.haul.active() and p.hand=="rifle","drop to switch")
	s.take_body();frames(s,37)
	s._trigger();frames(s,2)
	check(not s.haul.active() and not s.low and s.alert,"drop on alarm")
func report_scene(level:int)->Sim:
	var s:=fresh(7,level)
	s.player.pos=Vector3(-4.,.0,1.2)
	s.low=true;s.kills=1
	var fallen:=s.foes[0]
	fallen.pos=Vector3(1.,.0,-4.);fallen.hp=.0;fallen.death_age=1.;fallen.subdued=true;fallen.action="death"
	var partner:=s.foes[1]
	partner.pos=Vector3(1.,.0,-8.);partner.yaw=PI
	return s
func relay(level:int)->void:
	label="report %s"%level
	var s:=report_scene(level)
	var f:=s.foes[1]
	var at:Vector3=s.foes[0].pos
	check(s.net._see(s,f,s.foes[0]),"sees unobstructed body")
	f.yaw=.0
	check(not s.net._see(s,f,s.foes[0]),"rear blind spot")
	f.pos=Vector3(-4.,.0,-3.44);f.yaw=PI
	s.foes[0].pos=Vector3(-4.,.0,1.43)
	check(not s.net._see(s,f,s.foes[0]),"warehouse blocks")
	s=report_scene(level);frames(s,3)
	check(s.net.caller==1 and s.net.remaining>.0 and s.stats.bodies==1 and not s.alert,"local check")
	var signal_time:=s.net.remaining
	s.foes[1].stun=.56
	frames(s,3)
	check(not s.alert and s.net.caller==-1 and s.stats.reports==0,"radio can be interrupted")
	s=report_scene(level)
	frames(s,ceili(signal_time*60.)+9)
	check(s.stats.reports==1 and s.alert and s._searching and s.alarms==1 and s.stats.bodies==1,"relay completed")
	check(s.foes[0].reported and s._contact==at and s._contact.distance_to(s.player.pos)>2.,"remembered location")
	check(s._reinforcements.is_empty() and not s._reserve,"do not spawn on report alone")
	check(s.foes[1].plan=="check" and s.foes[2].sector!=s.foes[3].sector,"distributed sectors")
	check(cues.has("net_up") and cues.has("net_reply"),"radio voices")
	s._lose_contact();frames(s,22)
	check(s.net.caller==-1 and not s.alert,"same discovery does not loop")
	s=report_scene(level);s.power=1;frames(s,128)
	check(not s.alert and s.stats.reports==0 and s.foes[0].reported,"disconnected relay")
func hush(level:int)->void:
	label="suppressed %s"%level
	var s:=fresh(7,level)
	s.equip("pistol")
	s.player.pos=Vector3(.55,.0,4.)
	var f:=s.foes[0]
	f.pos=Vector3(.55,.0,-4.59);f.yaw=.0
	var point:Vector3=s._barrel.targets.pose(f).head.origin+Vector3.UP*.075
	var eye:Vector3=s.player.pos+Vector3.UP*1.63
	s.set_aim_ray(eye,eye.direction_to(point))
	s.press("attack");frames(s,2,{"aim":true})
	check(s.stats.shot==1 and s.last_shot.suppressed and s.stats.masked==1,"report")
	check(s.stats.headshots==1 and f.hp<=0. and not s.alert,"quiet head shot")
	check(is_equal_approx(s._barrel._length,.78+Sight.PISTOL_CAN),"physical suppressor")
	s=fresh(7,level)
	s.equip("pistol")
	s.player.pos=Vector3(-4.,.0,1.08)
	eye=Vector3(-4.,1.45,3.)
	s.set_aim_ray(eye,Vector3.FORWARD)
	s.press("attack");frames(s,2,{"aim":true})
	check(s.last_shot.obstructed and s.last_shot.zone=="cover" and not s.alert,"suppressed muzzle blocked")
	s=fresh(6,level)
	s.equip("pistol")
	s.player.pos=Vector3(.0,.0,4.)
	f=s.foes[0];f.pos=Vector3(1.53,.0,3.1);f.yaw=0.
	s.set_aim_ray(Vector3(.0,1.56,4.),Vector3.FORWARD)
	s.press("attack");frames(s,3,{"aim":true})
	check(f.heard and f.listen>0. and not s.alert,"nearby listener")
	check(s.foes[3].listen<=.0,"remote patrol unaffected")
	s=fresh(6,level)
	s.equip("pistol");s.press("attack");frames(s,4)
	check(s.alert and s._reserve and s.stats.shot_hits==1,"wounded guard responds")
	for hand in ["rifle","sniper","shotgun","smg","lmg"]:
		s=fresh(6,level)
		s.equip(hand)
		s.set_aim_ray(Vector3(.0,1.56,4.),Vector3.FORWARD)
		s.press("attack");frames(s,4)
		check(s.last_shot.get("weapon")==hand and not s.last_shot.suppressed,hand+" unsuppressed")
		check(s.alert and s.alarms==1 and s._reserve and s._reinforcements.size()>0,hand+" alarm")
func orders()->void:
	label="team"
	var s:=fresh(7)
	s._trigger()
	var spots:=[Vector3(2.,.0,-3.4),Vector3(.0,.0,-4.),Vector3(3.,.0,-5.),Vector3(1.,.0,-8.)]
	for i in 4:
		var f:=s.foes[i]
		f.pos=spots[i];f.saw=true
		var dir:Vector3=s.player.pos-f.pos
		f.yaw=atan2(-dir.x,-dir.z)
	s.net._orders(s)
	var flank:=s.foes.filter(func(f):return f.plan=="flank")
	var hold:=s.foes.filter(func(f):return f.plan=="cover")
	check(flank.size()==1 and hold.size()==1 and s.stats.flanks==1,"coordinated pair")
	if not flank.is_empty():
		var f:Dictionary=flank[0]
		var before:float=f.pos.distance_to(f.sector)
		frames(s,12)
		check(f.pos.distance_to(f.sector)<before,"runner moving to flank")
func investigate_noise()->void:
	label="impact"
	var s:=fresh(7)
	s.equip("pistol")
	s.player.pos=Vector3(.37,.0,4.41)
	var f:=s.foes[0]
	f.pos=Vector3(.6,.0,-5.1)
	f.yaw=0.
	var eye:=Vector3(.37,1.59,4.41)
	var wall:=Vector3(4.51,1.31,-5.4)
	s.set_aim_ray(eye,eye.direction_to(wall))
	s.press("attack");frames(s,4,{"aim":true})
	check(s.stats.masked==1 and s.last_shot.zone=="cover" and s.last_shot.target<0,"struck actual metal")
	check(f.listen>2.5 and f.notice>.14 and not s.alert,"investigating distant impact")
	check(f.check_pos.distance_to(s.player.pos)>7. and f.check_pos.distance_to(wall)<1.69,"checks impact not shooter")
	var start:float=f.pos.distance_to(wall)
	frames(s,39)
	check(f.pos.distance_to(wall)<start and not s.alert,"walk to sound")
func compare_hiding()->void:
	label="visibility after hauling"
	for hide in [false,true]:
		var s:=fresh()
		var f:=s.foes[0]
		f.pos=Vector3(-.04,.0,.0);f.yaw=.0;f.dwell=3.
		s.player.pos=Vector3(-.04,.0,1.19)
		s.use();frames(s,72)
		if hide:
			s.use();frames(s,30)
			frames(s,82,{},Vector2.DOWN)
			frames(s,201,{},Vector2.LEFT)
			s.use();frames(s,33)
			check(f.pos.x< -3. and f.pos.z>1.2,"physically moved behind obstacle %s"%f.pos)
		s.player.pos=Vector3(-5.8,.0,4.7)
		s.low=true
		# The same witness walks past the exposed aisle after each run.
		for j in range(1,s.foes.size()):
			s.foes[j].stun=5.
		var witness:=s.foes[1]
		witness.pos=Vector3(.0,.0,-4.6);witness.yaw=PI;witness.stun=.0;witness.dwell=3.
		check(s.net._see(s,witness,f)!=hide,"same position opposite visibility")
		frames(s,108)
		check(s.stats.reports==int(not hide) and s._searching!=hide,"hiding changes report outcome")
		if not hide:
			check(s._contact.distance_to(f.pos)<.02 and not s._reserve,"at scene, no reinforcements")
func disengage()->void:
	label="break sight and exit"
	var s:=fresh(7)
	s.player.pos=s.exit_point()
	s._trigger()
	check(not s.at_exit() and s.prompt()=="","cannot exit while seen")
	s._contact=Vector3(.0,.0,-8.)
	for f in s.foes:f.stun=2.4
	frames(s,59)
	check(s.breached and not s._searching and not s.at_exit(),"confirmed contact commits the garrison")
	frames(s,32)
	check(not s.at_exit() and not s.won,"door stays locked after losing pursuit")
	s.use()
	check(not s.escaped and s.alarms==1 and not s.won and s.foes.size()>s.kills,"no stealth exit during lockdown")
func _initialize()->void:
	for side:float in [1.,-1.]:
		for weapon in ["pistol","rifle"]:peek(side,weapon)
	low_wall();carry();data();orders();investigate_noise();compare_hiding();disengage()
	for level in 3:
		relay(level);hush(level)
	print("Fieldcraft ",checks," checks ",failures," failures")
	quit(int(failures>0))
