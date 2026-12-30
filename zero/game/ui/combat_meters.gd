## The foreground is authoritative HP. Each hit leaves its own short-lived
## contribution to the trailing bar, so a burst can neither reset the old
## edge to full nor discard damage still draining from the previous hit.
extends RefCounted
const Hud=preload("res://ui/console.gd")
const HOLD:=.18

class Reading:
	var life:=1.
	var trail:=1.
	var hits:Array[Vector3]=[] # fraction, start of drain, end of drain

	func sample(value:float,at:float)->void:
		if value>life or value<=.0:
			hits.clear()
		elif value<life:
			var loss:=life-value
			hits.append(Vector3(loss,at+HOLD,at+HOLD+.38+.36*loss))
		life=value
		trail=life
		for i in range(hits.size()-1,-1,-1):
			var hit:=hits[i]
			if at>=hit.z:hits.remove_at(i)
			else:trail+=hit.x*(1.-smoothstep(hit.y,hit.z,at))
		trail=minf(trail,1.)

var _owner:Dictionary={}
var _clock:=-INF
var _bars:Dictionary[int,Reading]={}

## Sample everyone before projection, even during stealth. A returning
## target then shows the same drain phase as a continuously visible one.
func update(sim)->void:
	if not is_same(_owner,sim.player) or sim.elapsed<_clock:
		_owner=sim.player
		_bars.clear()
	_clock=sim.elapsed
	_sample(sim.player)
	for foe in sim.foes:
		if foe.hp<=.0:_bars.erase(foe.uid)
		else:_sample(foe)

func _sample(unit:Dictionary)->void:
	var key:int=unit.uid
	var hp:=clampf(unit.hp/maxf(unit.max_hp,.001),.0,1.)
	var bar:Reading=_bars.get(key)
	if not bar:
		bar=Reading.new()
		bar.life=hp
		_bars[key]=bar
	bar.sample(hp,_clock)

func draining(uid:int)->bool:
	var bar:Reading=_bars.get(uid)
	return bar!=null and not bar.hits.is_empty()

func paint(ui:Hud,uid:int,r:Rect2,tint:Color)->void:
	var bar:Reading=_bars[uid]
	ui.draw_rect(r,Color(Hud.WHITE,.16))
	var actual:=r.size.x*bar.life
	var loss:=r.size.x*bar.trail-actual
	if loss>.05:
		var lost:=Rect2(r.position.x+actual,r.position.y,loss,r.size.y)
		# The pale inner edge and darker outer edge distinguish lost health
		# even if the foreground is already the low-health warning colour.
		var hot:=Color("fff2c3") if uid!=0 else Color("ffb375")
		ui.blend(lost,hot,Color("f2b85d") if uid!=0 else Color("bd3735"),false)
	if actual>.0:
		var front:=Rect2(r.position,Vector2(actual,r.size.y))
		ui.blend(front,tint.lightened(.13),tint.darkened(.14))
