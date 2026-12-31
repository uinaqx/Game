## Each page borrows one stage at a time. The two feeds of a pair share the
## same normalized clock, so the player may compare a pose or a duct at will.
extends RefCounted
const FRAMES={
	"leave":[["vault","proof",.473,.616,13.54,"未签的同意书"],["vault","proof",.676,.994,13.54,"两人的合照"]],
	"filter":[["initial","failure",.503,.746,13.60,"收到的死讯"],["initial","holdfire",.381,.819,3.,"偏开的枪口"]],
	"captain":[["chief","jam",.027,.076,5.79,"短距干扰器"],["inserts","slash",.137,.991,1.6,"左手掌心"]],
	"raw":[["chief","jam",.139,.827,5.79,"护卫长孟川"],["initial","holdfire",.041,.401,3.,"外圈警卫"]],
	"chair":[["wake","awake",.36,.967,3.15,"脑机接口椅"],["wake","helmet",.062,.971,3.65,"指挥官在场"]],
	"return":[["echo","corner_a",.232,.989,2.6,"第一次行动"],["echo","corner_b",.232,.989,2.6,"第二次行动"]],
	"lock":[["vault","threat",.291,.981,3.3,"目镜画面"],["vault","before",.291,.981,3.3,"室内录像"]]
}
var g
var key:=""
var index:=0
var forced:=-1
var expanded:=false
var elapsed:=.0
var span:=1.
var boundary:=.47
var _frozen:=false
var _performance:=preload("res://story/line_motion.gd").new()
var _personal:=false

# The recording has its own time code. Leave room for the first-person
# note below it, without altering the time code or advancing the next page.
static func reading_time(doc:Dictionary,recording:float)->float:
	var chars:int=doc.excerpt.length()
	for row in doc.lines:chars+=row.text.length()
	return maxf(recording,chars/6.5+.6)

func reset(doc:Dictionary,length:float)->void:
	key=doc.id
	if key=="raw":
		_personal=g.film.recorded(doc.lines[0])
		_performance.set_text(doc.lines[0],doc.lines[0].seconds)
	forced=-1
	expanded=false
	span=length
	boundary={"captain":.306,"chair":.461,"lock":.389,"return":.474,"raw":.702}.get(key,.445)
	elapsed=0.
	_frozen=false
	sample(.0,true)
func label(which:int)->String:
	return FRAMES[key][which][5] if FRAMES.has(key) else ""
func switch()->void:
	forced=1-index
	sample(elapsed,true)
func zoom()->void:
	expanded=not expanded
	sample(elapsed,true)
func _orient(focus:Vector2)->void:
	var cam:Camera3D=g.cam
	var vp:=cam.get_viewport().get_visible_rect().size
	var screen=g.shelf.host
	var usable:=vp
	var insets:=Vector2.ZERO
	if screen:
		insets=Vector2(screen.left,screen.top)
		usable*=Vector2(1.-screen.left-screen.right,1.-screen.top-screen.bottom)
	var portrait:=usable.aspect()<1.12
	var compact:=smoothstep(.48,.84,usable.aspect()) if portrait else 0.
	# Reframe the centre of the original camera in the open part of the
	# screen. Rotating rays leaves close objects on the same side of the lens.
	var aim:=Vector2(.5,.432) if expanded else Vector2(.5,.235-.079*compact) if portrait else Vector2(.76,.464)
	aim=insets+aim*usable/vp
	var lens:=tan(deg_to_rad(cam.fov*.5))
	var original:=Vector3((focus.x-.5)*2.*vp.aspect()*lens,(.5-focus.y)*2.*lens,-1.).normalized()
	var widen:float=1. if expanded else (1.38 if portrait else 1.27)
	if key=="lock":
		widen=.797 if expanded else (1.09+.421*compact if portrait else 1.17)
	elif key=="return" and not portrait and not expanded:widen=1.70
	elif not expanded:widen+=compact*.39
	var desired:float=minf(1.88,lens*widen)
	var ray:=Vector3((aim.x-.5)*2.*vp.aspect()*desired,(.5-aim.y)*2.*desired,-1.).normalized()
	cam.global_basis=cam.global_basis*Basis(Quaternion(ray,original))
	cam.fov=rad_to_deg(2.*atan(desired))

func sample(t:float,force:=false)->void:
	if not FRAMES.has(key):return
	elapsed=t
	var rel:=clampf(t/span,.0,1.)
	var which:=forced if forced>=0 else (0 if rel<boundary else 1)
	var paired:=key in ["return","lock"]
	if not force and which==index and (_frozen or (g.shelf.prefs.reduced and rel<1.)):return
	index=which
	var node:Array=FRAMES[key][index]
	var phase:float=clampf(rel/boundary if index==0 else (rel-boundary)/(1.-boundary),.0,1.)
	if forced>=0 or paired:phase=rel
	var u:=lerpf(node[2],node[3],phase)
	if key=="lock" and g.shelf.prefs.reduced:u=.916
	var q:=u*float(node[4])
	g.film.prepare(node[0])
	var who:="" if key!="raw" else "孟川"
	var opening:=.0
	if key=="raw" and index==0 and t>.26:
		opening=g.sound.mouth(t-.26) if _personal else _performance.sample(t-.26).x
	g.film.stage.frame(node[1],q,u,who,opening)
	var point:Vector2={
		"failure":Vector2(.50,.426),"proof":Vector2(.5,.46),"holdfire":Vector2(.52,.411),
		"awake":Vector2(.55,.397),"helmet":Vector2(.372 if u>.534 else .631,.431),"jam":Vector2(.48,.42),
		"threat":Vector2(.472,.439),"before":Vector2(.472,.439),
		"corner_a":Vector2(.46,.485),"corner_b":Vector2(.46,.485)}.get(node[1],Vector2(.5,.46))
	_orient(point)
	_frozen=rel>=1.
