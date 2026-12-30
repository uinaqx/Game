## Export the two measured running lines for the optional creator guide.
## Does not write to the game directory or to the user's save.
extends SceneTree
const Roofs=preload("res://crossing/roofs.gd")
const Route=preload("res://crossing/roofs_path.gd")
const Controls=preload("res://ui/input.gd")
const Line=preload("../tests/line.gd")
const STEP=1./30.

class Receiver:
	var mode:="work"
	var job_id:="roofs"
	var shelf:={"prefs":{"look":1}}
	var job
	var fight
	func action(key:String)->void:job.input(key)
	func manual()->void:pass

func a(x:float)->float:return snappedf(x,.001)
func line(fast:bool)->Dictionary:
	var level:=Roofs.new()
	level.setup(null,0)
	level.time_trial({},false)
	var controls:=Controls.new()
	controls.g=Receiver.new()
	controls.g.job=level
	var pilot:=Line.new(controls,level,fast)
	var samples:=[]
	var jumps:=[]
	var was:=0
	var last:=true
	var begin:=[]
	for n in 3000:
		pilot.step(STEP)
		var held:=controls.held()
		var pad:=controls.movement()
		var keys:=""
		for k in [[KEY_W,"W"],[KEY_A,"A"],[KEY_S,"S"],[KEY_D,"D"]]:
			if controls.keys.has(k[0]):keys+=k[1]
		if held.get("jump",false):keys+="J"
		level.steer(pad,Vector2.ZERO,held.get("jump",false),held.get("run",false))
		level.tick(STEP)
		var player=level.player
		var speed:=Vector2(level.velocity.x,level.velocity.z).length()
		samples.append([a(level.elapsed),a(player.pos.x),a(-player.pos.z),a(player.pos.y),a(speed),keys,player.last_floor,int(player.grounded)])
		if player.jumps!=was:
			assert(player.jumps==was+1 and not player.grounded and begin.is_empty())
			was=player.jumps
			begin=[player.last_floor,n]
		if player.grounded and not last:
			assert(not begin.is_empty())
			jumps.append([begin[0],player.last_floor,begin[1],n])
			begin=[]
		last=player.grounded
		if level.done:break
	var result:=level.race.result()
	assert(level.done and level.mistakes==0 and level.elapsed<48 and level.race.eligible(level.elapsed)==fast)
	assert(jumps.size()==(22 if fast else 24))
	print("Measured ",jumps.size()," jumps, ",samples.size()," samples, ",result.time," seconds")
	level.free()
	return {"samples":samples,"jumps":jumps,"splits":result.splits,"time":result.time}

func _initialize()->void:
	var route=Route.new()
	var props:=[]
	var hoists:=[]
	for p in route.props:
		props.append([p.id,p.type,p.center.x,-p.center.z,p.top,p.width,p.depth,p.round_shape])
	for p in route.moving:
		hoists.append([p.id,p.reach,p.speed,p.phase])
	var data:={"decks":Route.PLANS,"props":props,"hoists":hoists,"finish":-Route.FINISH.z,"runs":[line(false),line(true)]}
	var file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	file.store_string(JSON.stringify(data));file.close()
	quit()
