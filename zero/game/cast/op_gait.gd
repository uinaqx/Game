## Shared clock for human locomotion, impact sounds and the recorded roof race.
## Velocity is in local XZ metres per second. One cycle contains two steps,
## with left touchdown at phase 0 and right touchdown at phase 0.5.
extends RefCounted

# CMU 09_01 covers ~2.70 m per 88 frames for this rig's 89 cm leg.
# Retain its cadence at capture speed. Change both length and rate away
# from that speed, using shorter, quicker steps to shuffle sideways.
static func cadence(velocity:Vector2)->float:
	var speed:=velocity.length()
	if speed<.065:return 0.
	var rate:=lerpf(.58+.28*speed,.855+.138*speed,smoothstep(1.,2.1,speed))
	var shuffle:=(.203*absf(velocity.x)+.127*maxf(.0,velocity.y))/speed
	return minf(2.28,rate+shuffle*smoothstep(.4,4.,speed))

## Pick the leading knee at takeoff. At ~17% of a cycle the planted leg
## is moving behind the hip while the opposite knee is already passing it.
## This marker affects animation only. The simulation owns the jump arc.
static func landing(phase:float)->float:
	return floorf(phase*2.+.657)*.5
