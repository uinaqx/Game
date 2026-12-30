## Three quality levels on the same geometry. Run --headless for a geometry
## census or on a real display to include mirror and shadow passes.
extends SceneTree
const Site=preload("res://world/location.gd")
var count:=0
var failed:=0

func _initialize()->void:
	run.call_deferred()

func check(test:bool,reason:String)->void:
	count+=1
	if not test:
		failed+=1
		if failed<20:print("FAIL ",reason)

func run()->void:
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.near=.078
	cam.far=230.
	cam.fov=58.
	cam.look_at_from_position(Vector3(.21,3.21,7.93),Vector3(.0,1.11,-7.21),Vector3.UP)
	var actual:=DisplayServer.get_name()!="headless"
	var sums:=[0,0,0]
	for i in 12:
		var loc:=Site.new()
		root.add_child(loc)
		loc.setup(i,2)
		cam.environment=loc.environment()
		loc.combat_key()
		var shell:=loc.get_node("Shell") as MeshInstance3D
		check(loc.fixture_indices>0 and loc.fixture_indices%3==0 and
				loc.fixture_indices<shell.mesh.surface_get_array_index_len(0),"cover prefix")
		check((shell.layers&3)==2,"separate actor fill mask")
		var atlas:=loc._ground.get_shader_parameter("lightmap") as Texture2D
		check(atlas.get_size()==Vector2(320,864 if i<6 else 1152),"contact and irradiance atlas")
		check(loc._paint.get_shader_parameter("bounce_map")==atlas,"shared probe texture")
		# Re-entering an existing encounter shouldn't stack fill lights.
		loc.combat_key()
		var present:int=loc.get_children().filter(func(n):return n is OmniLight3D).size()
		check(present==(2 if i in [0,2,4] else 0),"light count")
		var gates:=loc.get_children().filter(func(n):return n is DirectionalLight3D and n!=loc._key)
		check(gates.size()==(0 if i in [0,2,4] else 1),"combat fill count")
		for fill in gates:check(fill.light_cull_mask==1 and not fill.shadow_enabled,"exclusive actor fill")
		var counts:=[]
		for q in [2,0,1]:
			loc.set_quality(q)
			loc.reduced=q==0
			loc.seek(9.73)
			loc.tick(1./30.)
			loc.seek(9.73)
			check(absf(loc._clock-9.73)<.00001,"clock")
			check(loc.quality==q and loc._key.shadow_enabled==(q>0),"shadow preset")
			var mirror:bool=actual and i in [0,2,4,6] and q==2
			check(loc._ground.get_shader_parameter("reflections")==mirror,"reflection preset "+str(i)+"/"+str(q))
			var total:=0;var base:=0;var caster:=0;var reflect:=0;var calls:=0
			for child in loc.get_children():
				if not child is MeshInstance3D or not child.visible:continue
				var m:=child as MeshInstance3D
				var n:int=m.mesh.surface_get_array_index_len(0)/3 if m.mesh is ArrayMesh else 2
				check(n>0,"mesh count")
				if m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					if q>0:caster+=n
					continue
				base+=n
				if q>0 and m.cast_shadow>0:caster+=n
				if mirror and m.layers & 16:reflect+=n
				calls+=1
			total=base+caster+reflect
			sums[q]+=total
			check(calls<=9,"batch limit")
			# The new galleries and outdoor props live largely in Detail. Limit
			# their cost independently from the battery and shadow passes.
			# One tight pair of measured budgets per physical interior. The
			# moving crane and large shaft span three independent crossing lanes.
			var limits:Array=[30000,55500] if i<6 else [[34500,61000],[37500,60000],[46500,85000],[41300,69500],[29500,43500],[40000,55000]][i-6]
			check(base<=int(limits[0 if q==0 else 1]),"triangle limit %d/%d"%[i,q])
			check(caster<=[0,1000,27000][q],"shadow geometry %d/%d"%[i,q])
			if actual:
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var batches:=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
				check(batches>0,"view has content")
				if i==0 and q==1:await _check_flash(loc,cam)
			counts.append([base,caster,reflect,calls])
		check(counts[1][0]<counts[0][0],"station "+str(i)+" battery detail")
		print("Station ",i," [high, battery, normal] geometry, casters, reflections, batches ",counts)
		cam.environment=null
		loc.free()
	cam.free()
	print("Location tiers ",count," checks, ",failed," issues. Geometry estimates (main + each eligible pass once) ",sums)
	quit(int(failed>0))

# Verify the warm transient on both materials with the same absolute clock.
# The far sample is beyond the flash radius and must retain its exposure.
func _check_flash(loc:Node3D,cam:Camera3D)->void:
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("ffae60")
	lamp.light_energy=2.2
	lamp.omni_attenuation=1.25
	lamp.omni_range=3.25
	lamp.position=Vector3(-4.,1.14,1.14)
	loc.add_child(lamp)
	var readings:=[]
	for mask in [1,3]:
		lamp.light_cull_mask=mask
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		var samples:=PackedColorArray()
		for at in [Vector3(-4.,.0,1.19),Vector3(-4.,.5,.216),Vector3(.0,.0,-2.)]:
			var p:=Vector2i(cam.unproject_position(at))
			if not Rect2i(Vector2i.ZERO,frame.get_size()).has_point(p):continue
			samples.append(frame.get_pixelv(p))
		readings.append(samples)
	lamp.free()
	# Very narrow portrait views may crop both samples on the left.
	var a:PackedColorArray=readings[0]
	var b:PackedColorArray=readings[1]
	check(a.size()>0 and a.size()==b.size(),"flash samples")
	for i in a.size()-1:
		check(b[i].r-a[i].r>.06 and b[i].r-a[i].r>b[i].b-a[i].b,"local warm flash")
	if not a.is_empty():check(absf(b[-1].r-a[-1].r)<.02,"flash falloff")
