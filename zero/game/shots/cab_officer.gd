## Close-up hand poses for the command unit. All corrections live in the
## rig's hip space, before the skin and public joint markers are published.
extends "res://cast/operator.gd"

var rail:=0.
var drink:=0.
var relaxed:=[.0,.0]

func _arm(side:int,s:float)->void:
	super._arm(side,s)
	var j:=5+side*6
	var follow:float=relaxed[side]
	if follow>0.:
		# During travel keep the palm in line with the solved forearm. The
		# wrist remains planted and the hand rotates as one articulated unit.
		var pivot:=_rig[j].origin
		var arm:=pivot-_rig[j-1].origin
		var turn:=Quaternion(-_arms[side].basis.z.normalized(),arm.normalized())
		var basis:=Basis(Quaternion.IDENTITY.slerp(turn,.76*follow))
		var swing:=Transform3D(basis,pivot-basis*pivot)
		for k in range(j,j+4):_rig[k]=swing*_rig[k]
		_arms[side]=swing*_arms[side]
	# The stock thumb opposes a narrow rifle grip. Open the web for the
	# wide glass, settling the base closer to the wrist than on the rail.
	var spread:=rail if side==0 else drink
	if spread<=0.:return
	var wrist:=_rig[j].basis
	var thumb:=_rig[j+3]
	thumb.basis=Basis(-wrist.z,s*spread)*thumb.basis
	if side==1:thumb.origin+=wrist.y*(.026/1.36)*spread
	_rig[j+3]=thumb
