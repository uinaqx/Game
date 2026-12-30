## Camera envelope alongside real world solids at all 45° bearings.
## Add -- full to test optional demonstrations starting behind equipment.
extends SceneTree
const Roofs=preload("res://crossing/roofs.gd")
const Route=preload("res://crossing/roofs_path.gd")

func _initialize()->void:
	test.call_deferred()

func test()->void:
	var stage:=SubViewport.new()
	stage.size=Vector2i(1136,640)
	root.add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.current=true
	var g:=Roofs.new()
	stage.add_child(g)
	g.setup(null,0)
	g.cam=camera
	var inspected:=0
	var clipped:=0
	var short_arms:=0
	var arm:=INF
	var low:=1.
	var high:=.0
	for size:Vector2i in [Vector2i(1280,720),Vector2i(390,844),Vector2i(1008,520)]:
		stage.size=size
		for s in g.route.props:
			if s.top-s.bottom<.91:continue
			var deck:=g.route.pieces[s.id]
			for j in 12:
				g.player.last_floor=s.id
				var dir:=Vector3.BACK.rotated(Vector3.UP,j*TAU/12.)
				var r:float=s.width*.5 if s.round_shape else minf(s.width*.5/maxf(.01,absf(dir.x)),s.depth*.5/maxf(.01,absf(dir.z)))
				var foot:=Vector3(s.center.x,deck.top,s.center.z)+dir*(r+.247)
				if not deck.supports(foot,.04):continue
				var bad:=false
				for h in g.route.props:
					if h.id==deck.id and h.supports(foot,.23):bad=true
				if bad:continue
				g.player.pos=foot
				for rot in 8:
					g.yaw=rot*PI*.25
					g.pitch=.0
					g._camera(.1,true)
					inspected+=1
					var base:=camera.unproject_position(foot)/Vector2(size)
					var head:=camera.unproject_position(foot+Vector3.UP*1.8)/Vector2(size)
					low=minf(low,head.y)
					high=maxf(high,base.y)
					if base.y>.978 or head.y<.02 or absf(base.x-.5)>.47 or not camera.global_position.is_finite():
						clipped+=1
						if clipped<8:printerr("Clipping on deck ",s.id," yaw ",g.yaw," feet ",foot)
					if g._cam_arm<2.18:short_arms+=1
					arm=minf(arm,g._cam_arm)
	var errors:=short_arms+clipped
	print("Parkour camera: %d poses · height ratio %.2f–%.2f · shortest %.2f m · %d failures"%[inspected,low,high,arm,errors])
	g.cam=null
	stage.free()
	if "full" in OS.get_cmdline_user_args():
		errors+=probes()
	quit(int(errors>0))

func probes()->int:
	var rng:=RandomNumberGenerator.new()
	rng.seed=702299
	var g:=Roofs.new()
	g.setup(null,0)
	var failures:=0
	var restarts:=0
	var total:=0
	for k in g.route.pieces.size():
		var s:=g.route.pieces[k]
		for qi in 14:
			for qj in 8:
				var px:float=s.x0+(.012+.976*float(qi)/13.)*s.width
				var pz:float=s.front+(.012+.976*float(qj)/7.)*s.depth
				var at:=Vector3(px,s.center.y,pz)
				var passable:=true
				for prop in g.route.props:
					if prop.id==k and prop.supports(at,.245):passable=false;break
				if not passable:continue
				total+=1
				g.resume_at(k,rng.randf_range(1.,51.))
				if s.type==Route.HOIST:
					at.x=s.x0+(.012+.976*float(qi)/13.)*s.width
				# Only the initial condition is set; takeover itself receives inputs.
				g.player.pos=at
				for j in 195:
					g.demo_tick(1./20.)
					g.tick(1./20.)
					if g.done or g.player.last_floor!=k:break
				if not g.done and g.player.last_floor==k:
					if failures<8:printerr("Stall on ",k," from ",at," ended ",g.player.pos)
					failures+=1
				elif g.mistakes>0:restarts+=1
	print("Parkour takeovers: %d points, %d needed a checkpoint, %d stalls"%[total,restarts,failures])
	g.free()
	return failures
