## Keep Operator's measured gait, pivot and grip animation. Only the final
## two-bone solve changes on a slope. The soles meet the actual tread tops,
## while the torso, camera and simulation follow a continuous grade.
extends "res://cast/operator.gd"
var height_at:Callable
var on_grade:=false

func _leg(side:int)->void:
	if not on_grade:
		super._leg(side)
		return
	var saved:Transform3D=_m.feet[side]
	var body:=_world()*_frame*_hip
	var shoe:=body*saved
	var toe:=shoe*Vector3(.0,-ANKLE,-.19)
	var back:=shoe*Vector3(.0,-ANKLE,.088)
	var lo:=minf(toe.y,back.y)
	# The foot rotates around a moving point during toe-off. Solve for
	# the higher of the two support requirements to avoid burying a toe.
	var raised:=maxf(float(height_at.call(toe))-toe.y,float(height_at.call(back))-back.y)
	var lift:=lo-global_position.y
	var offset:=(raised+lift+.012)*(1.-.72*smoothstep(.144,.421,lift))
	var adjusted:=saved
	adjusted.origin+=body.basis.inverse().y*clampf(offset,-.186,.381)
	_m.feet[side]=adjusted
	super._leg(side)
	_m.feet[side]=saved
