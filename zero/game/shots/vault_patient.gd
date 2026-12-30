## The laboratory coat has no ballistic pack. Settle the shoulder blades and
## head against the resin while retaining the same foot and wrist contacts as
## the masked figure. This also applies to the first instant of the lift.
extends "res://cast/operator.gd"

const Raised=preload("res://shots/vault_target.gd")
var offering:=-1.
var support:=.0

func _mix()->void:
	super._mix()
	if _action=="hold_up":
		Raised.ease_stride(_m)
		Raised.reach_out(_m,offering)
		return
	if _action not in ["down","embraced"]:return
	var lift:=_progress if _action=="embraced" else .0
	var rest:=1.-smoothstep(.0,.64,lift)
	var depth:=.014
	_m.hip.y-=depth
	_m.chest*=Basis(Vector3.RIGHT,.094*rest+support)
	var offset:Vector3=_m.rotation.inverse()*Vector3.UP*depth
	for i in 2:
		_m.feet[i].origin+=offset
		_m.hands[i].origin+=offset
		_m.poles[i].z-=.189*rest
	# The shoulders follow the collar. The head tips into the supporting
	# palm a little later, while the lower arm trails on the resin.
	var drag:=smoothstep(.046,.438,lift)*(1.-smoothstep(.438,.99,lift))
	var turn:=smoothstep(.287,.704,lift)*(1.-smoothstep(.704,1.,lift))
	_m.head*=Basis.from_euler(Vector3(.103*drag,.089*turn,-.061*drag))
	_m.hands[0].origin+=Vector3(-.019*turn,-.027*drag,.051*turn)
	_m.hands[1].origin+=Vector3(.026*drag,-.065*drag,.043*drag)
	_m.hands[1].basis*=Basis(Vector3.BACK,.117*turn)
	_m.curls[1]=.196-.104*smoothstep(.028,.584,lift)

func close_up(value:bool)->void:
	_material.set_shader_parameter("omit_right_hand",value)
