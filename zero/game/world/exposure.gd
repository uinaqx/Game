## The static sets integrate their own fog in the surface shaders. Standard
## materials and rigs instead use Environment fog, mixed *before* conversion
## to sRGB by the compatibility renderer. A bright linear haze at point blank
## washes blue-black cloth to grey. Keep the first bay completely clear.
extends RefCounted

const SUBJECTS:=1|2048|4096
const YARD_KEY:=Vector3(-.61,.79,-.69)
const KEYS=[
	Vector3(-.56,.76,-.76),Vector3(-.53,1.2,.26),Vector3(.75,.79,-.82),
	Vector3(.45,1.,.16),Vector3(-.64,.72,-.68),Vector3(-.6,1.27,.38),
	Vector3(.76,.78,-.62),Vector3(.38,1.3,-.22),Vector3(-.74,1.02,-.46),
	Vector3(-.46,1.28,.38),Vector3(.7,.96,-.39),Vector3(.36,1.15,.42)]
const INDOOR:=Color("bcb9b2")
const DECK:=Color("b0b9bd")
const WALK_COLOR:=Color("b1b6b4")
const WALK_ENERGY:=.773

static func air(env:Environment,haze:Color,outside:bool,density:float)->void:
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=1.
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=8.5 if outside else 6.
	env.fog_depth_end=147. if outside else 106.
	env.fog_depth_curve=1.15
	env.fog_light_color=haze
	env.fog_light_energy=.78
	env.fog_density=clampf(density*74.,.21,.62)
	env.fog_sky_affect=.0

static func relay(key:DirectionalLight3D,tier:int,length_m:float)->void:
	# Short links fit one orthographic map, including their upper landing.
	# Their close shadow response should match the first combat cascade.
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance=length_m
	key.shadow_normal_bias=1.02 if tier==3 else 1.22
	key.shadow_opacity=.84
	key.shadow_bias=.028
	key.shadow_enabled=tier>0
	# The static deck already includes direct light on the lowest preset.
	key.light_cull_mask=SUBJECTS if tier==0 else SUBJECTS|2

static func side_light(host:Node3D,label:String,mask:int,source:Vector3,color:Color,power:float)->void:
	# The reflection is aligned to the hangar wall, never the viewpoint.
	# No per-eye lights, additional shadow passes, or camera tracking.
	var fill:=DirectionalLight3D.new()
	fill.name=label
	fill.light_cull_mask=mask
	fill.light_color=color
	fill.light_energy=power
	fill.light_specular=.36
	fill.shadow_enabled=false
	host.add_child(fill)
	fill.look_at(-source,Vector3.UP)

# Doors use the receiving bay's actual key vector. On the return
# stair the entire local frame is reversed, including the light source.
const RECEIVER:={0:1,2:3,4:5,6:7,8:9,9:10,10:11,11:2,12:6,14:8}
const RAIL_KEY:=Vector3(-.44,.63,-.64)
static func approach(serial:int)->Vector3:
	match serial:
		1:return YARD_KEY.normalized()
		3:return RAIL_KEY.normalized()
		13:return Vector3(-.61,.86,-.44).normalized()
	var source:Vector3=KEYS[RECEIVER[serial]]
	if serial==4:source=source.rotated(Vector3.UP,PI)
	return source.normalized()
