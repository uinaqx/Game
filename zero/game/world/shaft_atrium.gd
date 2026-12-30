## Twin freight shafts. The north-south weighbridge crosses a narrow
## maintenance traverse, leaving four sight lines into the lift wells.
extends "res://world/shaft_atrium_service.gd"

const OPENINGS:=[
	Rect2(-8.8,-15.5,7.15,9.5),Rect2(1.65,-15.5,7.15,9.5),
	Rect2(-8.8,-29.,7.15,10.5),Rect2(1.65,-29.,7.15,10.5)
]

static func plan()->Dictionary:
	var rows:=[
		[-4.13,1.56,3.05,1.56,1.17,"case"],
		[4.5,.16,4.36,1.68,1.16,"case"],
		[-9.56,.18,2.25,7.79,5.83,"wall"],
		[10.15,-1.42,3.66,2.59,2.44,"winch"],
		[-11.19,-13.23,2.35,3.56,2.62,"container"],
		[11.53,-9.48,2.05,2.11,1.14,"case"],
		[.82,-16.82,1.48,1.44,1.15,"case"],
		[-11.87,-22.26,2.34,1.89,1.09,"case"],
		[11.19,-22.5,2.27,5.33,3.7,"wall"],
		[-10.63,-32.18,2.25,2.66,2.44,"winch"],
		[-2.97,-32.58,4.11,1.21,1.14,"case"],
		[6.16,-32.6,5.76,2.72,2.67,"container"],
		[.16,-37.91,2.24,3.98,6.52,"wall"],
		[9.55,-39.63,7.63,5.11,6.65,"wall"],
		[-12.13,-39.38,3.62,5.37,4.33,"wall"],
	]
	for r:Rect2 in OPENINGS:
		var c:=r.get_center()
		rows.append([c.x,c.y,r.size.x,r.size.y,1.07,"pit"])
	return {
		"bounds":Rect2(-15.,-43.,30.,49.),"spawn":Vector3(.0,.0,4.),
		"gate_x":-4.55,"ceiling":TOP,"cam_y":3.72,"holes":OPENINGS.duplicate(),"rows":rows,
		"patrol":[
			[[-.42,-4.61],[-12.7,-4.61],[-12.7,-8.57],[-12.7,-4.61]],
			[[-13.77,-11.44],[-13.77,-33.6],[-13.77,-36.2],[-13.77,-18.01],[-9.71,-18.01],[-13.77,-18.01]],
			[[13.64,-11.67],[13.64,-17.96],[-3.8,-17.96],[13.64,-17.96],[13.44,-26.98],[13.64,-17.96]],
			[[-8.13,-30.33],[2.44,-30.33],[2.44,-35.45],[12.22,-35.45],[12.22,-30.33],[2.44,-30.33]]
		],
		"ports":[-8.56,-13.11,-27.81,-28.11],
		"line":[[.0,-9.4],[-.72,-14.],[-.72,-30.05],[.98,-30.48],[1.03,-34.84],[-5.98,-35.22],[-5.98,-42.1]],
	}

func build(kit:K,layout:Dictionary)->void:
	k=kit
	_machines(layout)
	_bearing_wall(false)
	_bearing_wall(true)
	for i in OPENINGS.size():_well(OPENINGS[i],i)
	_bridge()
	_wall(-1.,[layout.ports[0],layout.ports[2]])
	_wall(1.,[layout.ports[1],layout.ports[3]])
	_vault()
	_crane(Vector3(.0,14.47,-10.75),true)
	_crane(Vector3(.0,14.47,-23.75),false)

const HoistKit=preload("res://world/shaft_atrium_roof.gd")

# Four falls of line, each reeved through a sheave on the lower pickup.
# Horizontal coordinates are fixed. Only the drop between the head beam
# and each saddle changes. Every sample is absolute and can be rewound.
class Hoist extends Node3D:
	const ANCHOR:=12.271
	const SADDLE:=3.385
	const LOW:=4.58
	const HIGH:=7.334
	var carrier:Node3D
	var cables:MeshInstance3D
	var last:=-1.

	static func ramp(t:float)->float:
		var f:=clampf(t,.0,1.)
		# Ease under tension before moving at constant line speed.
		if f<.2:return f*f*3.125
		if f>.8:return 1.-(1.-f)*(1.-f)*3.125
		return (f-.1)*1.25

	func seek(t:float,reduced:bool)->void:
		var time:=.0 if reduced else fposmod(t,13.6)
		var lift:=ramp((time-.62)/4.31)-ramp((time-7.09)/4.96)
		if is_equal_approx(last,lift):return
		last=lift
		# Even the lower transfer beams clear the maximum camera height
		# by more than half a metre at the bottom of the stroke.
		var y:=lerpf(LOW,HIGH,lift)
		carrier.position=Y*y
		cables.position=Y*(y+SADDLE)
		cables.scale=Vector3(1.,ANCHOR-y-SADDLE,1.)

static func rig(scene:Node3D)->Node3D:
	_glazing(scene)
	var hoist:=Hoist.new()
	hoist.name="TransferHoist"
	scene.add_child(hoist)
	hoist.position=Vector3(-5.225,.0,-10.75)
	hoist.rotation.y=PI*.5
	hoist.carrier=Node3D.new()
	hoist.carrier.name="Spreader"
	hoist.add_child(hoist.carrier)
	var frame:=K.new()
	frame.configure(8,1)
	HoistKit.new().payload(frame)
	K.mount(frame.bake(),hoist.carrier,scene.get("_paint"),scene.get("_print"))
	for child in hoist.carrier.get_children():
		if child is MeshInstance3D:
			child.layers=2
			child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lines:=K.new()
	lines.layer=lines.background
	for s:float in [-1.,1.]:
		for sx:float in [-1.,1.]:
			var tie:=Vector3(sx*2.866,.0,s*1.176)
			lines.tube(tie,tie+Vector3(sx*.43,1.,s*1.33),.052,INK,6,F.RUBBER,false)
			lines.tube(tie,tie+Vector3(sx*.27,1.,s*1.154),.035,STEEL,6,F.RUBBER,false)
	hoist.cables=MeshInstance3D.new()
	hoist.cables.name="Ropes"
	hoist.cables.material_override=scene.get("_paint")
	hoist.cables.layers=2
	hoist.cables.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hoist.cables.mesh=lines.background.mesh()
	hoist.add_child(hoist.cables)
	hoist.seek(.0,false)
	return hoist
