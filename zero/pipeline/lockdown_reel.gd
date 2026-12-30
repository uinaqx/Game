## Camera study for the 1.4 release. Matched character and camera marks,
## scripted key presses and two staged melee contacts in real game scenes.
## --write-movie PATH.avi --fixed-fps 30 -- 1 PATH_STILLS
## To render only the storyboard add "board" at the end.
extends SceneTree
const Keys=preload("../tests/campaign_keys.gd")
const DT:=1./30.
const END:=1164
const Tactics=preload("res://combat/sim_ai.gd")
const Y=Vector3.UP
var opponent:Dictionary={}
var clash_frames:=0
var aim_bout:=-1
var doors:=0
var quick:=false
var g
var keys:Keys
var frame:=-1
var mode:=""
var sim
var series:=false
var aim_age:=0
var prev_aim:=-1
var snapshots:=""
var frames_to_save:=[3,28,57,356,365,370,375,636,641,646,688,694,698,75,109,130,152,179,211,237,261,289,310,330,356,379,406,421,432,439,443,451,466,484,506,520,551,577,608,627,646,657,666,675,705,722,742,762,781,807,816,824,832,861,882,907,928,950,975,998,1020,1034,1051,1079,1102,1129,1151]
func _initialize()->void:start.call_deferred()
func start()->void:
	seed(71874)
	g=load("res://main.tscn").instantiate()
	g.capture=true;g.shelf.testing=true
	root.add_child(g);g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	g.shelf.prefs.quality=1 if args.is_empty() else int(args[0])
	if args.size()>1:
		snapshots=args[1]
		DirAccess.make_dir_recursive_absolute(snapshots)
	g.shelf.prefs.difficulty=1
	g.shelf.prefs.music=3;g.shelf.prefs.effects=4;g.shelf.prefs.voice=0
	quick=args.has('board')
	g.apply()
	g.sound._rng.seed=783
	g.sound.unlock()
	g.controls.touch=false;g.controls.pad=false
	g.run=g.Store.start(1304)
	g.run.choice=0
	keys=Keys.new(g)
	g.shelf.taught={"bunker":true,"gun":true,"blade":true,"pickup":true,"gates":true,"yard":true,"walk":true}
	g.shelf.taught.bunker=true
	frame=0

func seek_actor(position:Vector3,angle:float,tilt:float)->void:
	var stage=g.fight
	sim=stage.sim
	sim.player.pos=position;sim.player.yaw=angle;sim.player.vel=Vector3.ZERO
	stage.follow=position;stage.yaw=angle;stage.pitch=tilt
	stage._redraw(.0,true)

func look_delta(v:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.relative=v
	g._input(e)

func button(id:int,state:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=g.get_viewport().get_visible_rect().get_center()
	e.button_index=id;e.pressed=state
	g._input(e)

func cut(n:int,where:Vector3,angle:float,tilt:float=-.09)->void:
	g._load_override=false
	g.hud.visible=true
	g.run.weapon="rifle"
	g.enter(g.lookup["f%02d"%n])
	sim=g.fight.sim
	seek_actor(where,angle,tilt)
	series=false;prev_aim=-1;aim_age=0

func guide(id:int,at:Vector3,limit:float,damp:float=.3)->float:
	var view:Camera3D=g.cam
	var ray:=view.global_position.direction_to(at)
	var basis:Basis=view.global_basis
	var local:=basis.transposed()*ray
	var err:=Vector2(atan2(local.x,-local.z),-asin(local.y))
	var step:=atan(tan(deg_to_rad(view.fov)*.5)*2./720.)*1.68
	if prev_aim!=id:aim_age=0
	prev_aim=id
	aim_age+=1
	look_delta((err*damp).limit_length(limit)/step)
	return err.length()

func engage()->void:
	var view:Camera3D=g.cam
	var best:=INF
	var id:=-1
	var aim:=Vector3.ZERO
	for i in sim.foes.size():
		var f:Dictionary=sim.foes[i]
		if f.hp<1. or f.entry>=0:continue
		var pt:Vector3=f.pos+Vector3.UP*1.49
		var delta:=pt-view.global_position
		if -view.global_basis.z.dot(delta)<.5 or sim.space.cast(view.global_position,pt).zone!="miss":continue
		var cost:=delta.length()+5.4*delta.angle_to(-view.global_basis.z)-(8. if i==prev_aim else .0)
		if cost<best:best=cost;id=i;aim=pt
	var shoot:=false
	if id>=0:
		var err:=guide(id,aim,.064)
		shoot=aim_age>4 and err<.062 and sim.player.ammo>0
	if shoot!=series:button(MOUSE_BUTTON_LEFT,shoot)
	series=shoot

func capture(name:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(snapshots+"/"+name+".jpg",.955)

func passage(source:int,progress:int=0)->void:
	g._load_override=false
	g.hud.visible=true
	series=false;aim_age=0;prev_aim=-1
	var id:String=g.Store.LINKS.find_key(source)
	g.run.weapon="rifle"
	g._transition(g.lookup[id])
	for tick in progress:
		keys.walk(DT);g.advance(DT)

func doorway()->void:
	if not g.transfer.active:
		if g.mode=="passage":
			if g.prompt()=="":keys.walk(DT)
			else:
				keys.steer(Vector2.ZERO,false)
				g._load_override=true
				# In the movie, hold the same matched shot length independent
				# of the export machine's shader compilation speed.
				g._finish_link_work(true)
				g.transfer.Site.commit(g.film.geography,g.transfer.Site.survey(g.beat.index))
				keys.tap(KEY_F)
				assert(g.transfer.crossing)
				doors+=1
		else:
			sim=g.fight.sim
			g._load_override=false
			if g.beat.id=="f07" and sim.stats.shot==0:keys.key(KEY_W,true)
	g.advance(DT)

func contact(gun:bool,t:int)->void:
	var f=g.fight
	var at:=Vector3(.0,.0,2.89)
	if t==0:
		g.run.hot_from=7
		cut(7,at,.0,-.1)
		f=g.fight
		g.hud.visible=false
		sim.player.hand="knife"
		sim.player.action="guard";sim.player.phase=.62
		sim.guarding=true;sim.parry_left=.2
		opponent={}
		for unit in sim.foes:
			unit.hp=.0;unit.archived=true
			if unit.kind==("sentry" if gun else "blade"):opponent=unit
		assert(not opponent.is_empty())
		opponent.hp=100.;opponent.archived=false
		opponent.pos=at+Vector3(.0,.0,-7.5 if gun else -1.15)
		opponent.yaw=PI;opponent.misfire=false
		sim.target=opponent.uid-1
		Tactics._telegraph(sim,opponent,"shot" if gun else "slash",at.distance_to(opponent.pos))
	if t<25:
		opponent.warning_left=.44-.017*t
		Tactics._watch(sim,opponent,.016)
		f._redraw(.016,t==0)
	elif t==25:
		opponent.warning_left=.001
		Tactics._watch(sim,opponent,.016)
		f._redraw(.016)
		assert(sim.stats.parries==1)
		var kind: String=f.sparks._active[-1].key
		assert(kind==("deflect" if gun else "parry"))
		print("CONTACT ",frame," ",kind)
		clash_frames+=1
	else:
		var elapsed:float=(t-25)*.0069
		sim.player.phase=clampf((elapsed-.06)*.47/.224,.0,1.)
		opponent.phase=clampf((elapsed-.052)*2.,.0,1.)
		f._redraw(.0069)
	var move:float=t/57.
	if gun:
		g.cam.fov=46.
		var eye:=Vector3(1.38+move*.104,1.616,.423-move*.475)
		var target:=Vector3(.0,1.317,-.654).lerp(Vector3(-.561,1.31,-1.207),smoothstep(.54,1.,move))
		g.cam.look_at_from_position(at+eye,at+target,Y)
	else:
		g.cam.fov=44.5
		g.cam.look_at_from_position(at+Vector3(2.33-.21*move,1.47,.627-.926*move),at+Vector3(.0,1.19,-.605),Y)

func interior(n:int,eye:Vector3,dest:Vector3,point:Vector3,t:float,angle:float)->void:
	if n!=aim_bout:
		cut(n,Vector3(.0,.0,4.),.0)
		aim_bout=n
		g.hud.visible=false
	g.fight.visual(DT)
	g.cam.fov=angle
	g.cam.look_at_from_position(eye.lerp(dest,t),point,Y)

func tick()->void:
	if frame<73:
		if frame==0:passage(4,15)
		keys.walk(DT)
		g.advance(DT)
	elif frame<139:
		if frame==73:passage(2)
		keys.walk(DT);g.advance(DT)
	elif frame<218:
		if frame==139:
			cut(6,Vector3(1.68,.0,2.77),-.765,-.108)
			keys.tap(KEY_CTRL)
		if frame>151 and frame<196:look_delta(Vector2(-4.16,-.36))
		keys.key(KEY_W,true);g.advance(DT)
	elif frame<302:
		if frame==218:
			passage(6,3)
		doorway()
	elif frame<466:
		if frame==308:
			assert(g.mode=="fight" and g.beat.id=="f07")
			sim=g.fight.sim
			keys.key(KEY_W,false)
			keys.tap(KEY_2);keys.key(KEY_A,true)
		if frame==320:keys.key(KEY_A,false)
		if frame==330:keys.tap(KEY_Z)
		if frame==349:button(MOUSE_BUTTON_RIGHT,true)
		if frame>349 and frame<=376:
			var target:Dictionary=sim.foes[1]
			guide(1,target.pos+Y*1.616,.048,.247)
		if frame==360:print("CORNER ",sim.wall.active()," ",sim.player.pos);assert(sim.wall.active())
		if frame==369 and sim.wall.active() and not sim.breached:keys.tap(KEY_J)
		if frame==379:
			button(MOUSE_BUTTON_RIGHT,false)
			if sim.wall.active():keys.tap(KEY_Z)
			keys.tap(KEY_3)
		if frame==379:print("PISTOL ",sim.stats.masked," contact ",sim.last_shot.get("zone","none")," alarm ",sim.breached)
		if frame==396:
			keys.key(KEY_D,true)
		if frame==404:
			keys.key(KEY_D,false)
			button(MOUSE_BUTTON_RIGHT,true)
		if frame==407:keys.tap(KEY_J)
		if frame>=409 and frame<461:engage()
		if frame==430:
			assert(g.run.hot_from==7)
			print("LOCKDOWN f07 ",sim.breached)
		if frame==461:button(MOUSE_BUTTON_LEFT,false);button(MOUSE_BUTTON_RIGHT,false)
		g.advance(DT)
	elif frame<609:
		if frame==466:
			cut(8,Vector3(.0,.0,4.),.0,.007)
			assert(sim.inherited)
			keys.key(KEY_W,true)
		if frame==492:keys.key(KEY_W,false)
		if frame==513:button(MOUSE_BUTTON_RIGHT,true)
		if frame>=521 and frame<577:
			if frame==530:keys.key(KEY_A,true)
			if frame==547:keys.key(KEY_A,false)
			engage()
		if frame==576:print("hits ",sim.stats.shot_hits)
		if frame==577:
			button(MOUSE_BUTTON_RIGHT,false);button(MOUSE_BUTTON_LEFT,false)
			keys.tap(KEY_R)
		if frame==607:print("FIRE f08 ",sim.stats.shot," shots  kills ",sim.kills," hp ",sim.player.hp)
		g.advance(DT)
	elif frame<667:contact(false,frame-609)
	elif frame<725:contact(true,frame-667)
	elif frame<842:
		if frame==725:
			passage(8)
		doorway()
	elif frame<915:
		if frame==842:
			assert(g.mode=="fight" and g.beat.id=="f09" and sim.inherited)
			keys.key(KEY_W,false)
			button(MOUSE_BUTTON_RIGHT,true)
		if frame<906:engage()
		if frame==906:
			button(MOUSE_BUTTON_LEFT,false);button(MOUSE_BUTTON_RIGHT,false)
		g.advance(DT)
	elif frame<993:
		if frame==915:passage(9,8)
		keys.walk(DT)
		g.advance(DT)
	elif frame<1050:
		interior(10,Vector3(2.61,9.17,-15.331),Vector3(.712,6.445,-12.68),
			Vector3(.03,1.567,-21.204),(frame-993)/57.,68.)
	elif frame<1113:
		interior(11,Vector3(-6.193,5.46,-9.536),Vector3(-4.134,5.66,-10.758),
			Vector3(-.2,2.34,-19.37),(frame-1050)/63.,68.)
	else:
		interior(11,Vector3(-1.996,1.633,-36.667),Vector3(-.95,1.71,-37.652),
			Vector3(1.166,1.85,-40.7),(frame-1113)/51.,61.)
	if frame%30==0:
		if g.mode=="fight":
			sim=g.fight.sim
			print("FRAME ",frame," ",g.beat.id," ",sim.player.pos," ",sim.player.hand," ",sim.player.action," shot ",sim.stats.shot," alert ",sim.breached)
		else:print("FRAME ",frame," ",g.mode," ",g.beat.id)
	if not quick and snapshots!="" and frame in frames_to_save:capture("%04d"%frame)

func _process(_dt:float)->bool:
	if frame<0:return false
	if frame>=END:
		assert(clash_frames==2 and doors==2)
		print("Lockdown film complete ",frame," doors ",doors," clashes ",clash_frames)
		g.purge();g.free()
		return true
	if quick:
		while frame<END and frame not in frames_to_save:
			tick();frame+=1
		if frame>=END:return false
	tick()
	if quick:capture("%04d"%frame)
	frame+=1
	return false
