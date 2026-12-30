## Presentation geometry for a successful guard. The combat simulation has
## already decided the outcome. Never trace damage or acquire a target here.
extends RefCounted

const Space=preload("res://combat/sim_space.gd")
const Surface=preload("res://combat/impact_surface.gd")
const UP:=Vector3.UP
const REACH:=22.
const EDGE_START:=.073
const EDGE_END:=.257

# Source and destination depend on the posed blade, not the torso proxy.
# Limit the sample to the metal portion between crossguard and point.
static func edge(actor:Node3D)->PackedVector3Array:
	if not is_instance_valid(actor) or not actor.has_method("point"):return []
	if "loadout" in actor and actor.loadout!="knife":return []
	var grip:Vector3=actor.point("hand_r")
	var tip:Vector3=actor.point("blade")
	var length:=grip.distance_to(tip)
	if not grip.is_finite() or not tip.is_finite() or length<.15 or length>.65:return []
	var blade:=tip-grip
	return [grip+blade*(EDGE_START/.271),grip+blade*(EDGE_END/.271)]

static func intercept(estimate:Vector3,source:Vector3,hero:Node3D,opponent:Node3D,round_hit:bool)->Transform3D:
	var attacker:=estimate.direction_to(source)
	if attacker.is_zero_approx():attacker=Vector3.FORWARD
	var contact:=estimate
	var across:=UP.cross(attacker).normalized()
	if across.length_squared()<.01:across=Vector3.RIGHT
	var edge_dir:=(across+UP*.82).normalized()
	var blade:=edge(hero)
	if not blade.is_empty() and blade[0].distance_squared_to(estimate)<2.:
		edge_dir=blade[0].direction_to(blade[1])
		contact=blade[0].lerp(blade[1],.612)
		if not round_hit:
			var other:=edge(opponent)
			if not other.is_empty():
				var close:=Geometry3D.get_closest_points_between_segments(blade[0],blade[1],other[0],other[1])
				if close[0].distance_squared_to(close[1])<.04:contact=close[0].lerp(close[1],.24)
	# +X runs along the blade. The remaining axes span the glancing
	# plane regardless of whether the attacker is in front or beside us.
	var tangent:=attacker.cross(edge_dir)
	if tangent.length_squared()<.001:
		tangent=(UP if absf(edge_dir.y)<.86 else Vector3.FORWARD).cross(edge_dir)
	tangent=tangent.normalized()
	return Transform3D(Basis(edge_dir,tangent,edge_dir.cross(tangent)),contact)

# With an edge-on incidence the blade has two possible bevels. Choose the
# outward one, away from the body. Shorten the outgoing path on the very
# first surface. The shared simulation survey includes slits and low walls.
static func trajectory(frame:Transform3D,source:Vector3,actor:Node3D)->Vector3:
	var incident:=source.direction_to(frame.origin)
	if incident.is_zero_approx():incident=-frame.basis.z
	var approach:=-incident
	var across:=approach.cross(UP).normalized()
	if across.length_squared()<.01:across=Vector3.RIGHT
	var face:=frame.basis.z
	if is_instance_valid(actor) and "bones" in actor and actor.bones.has("weapon") and "loadout" in actor and actor.loadout=="knife":
		var grip:Transform3D=actor.global_transform*actor.bones.weapon
		face=grip.basis.z.normalized()
	if face.dot(approach)<.0:face=-face
	var goal:=incident.bounce(face)
	# Keep some tangential velocity in shallow or near-normal contacts.
	# This is a stylised, nonlethal skid, never a shot back at a soldier.
	var hand:=signf(goal.dot(across))
	if hand==.0:hand=1.
	var side:=absf(goal.dot(across))
	var ahead:=goal.dot(approach)
	return (across*hand*clampf(side,.57,.93)+approach*clampf(ahead,.45,.82)-UP*clampf(-goal.y,.171,.41)).normalized()

static func reflect(frame:Transform3D,source:Vector3,actor:Node3D,space:Space,world:Surface)->Dictionary:
	var start:=frame.origin
	var dir:=trajectory(frame,source,actor)
	var end:=start+dir*REACH
	var report:={}
	if space:
		report=space.cast(start,end)
		end=report.point
	else:
		if start.y>.0 and end.y<=.0:end=start.lerp(end,start.y/(start.y-end.y))
		var hit:Dictionary=world.sweep(start,end)
		if not hit.is_empty():
			end=hit.position
			report={"zone":"cover","normal":hit.normal}
		elif absf(end.y)<.003:report={"zone":"floor","normal":UP}
	var landing:={}
	if report.get("zone","miss")!="miss" and start.distance_squared_to(end)>.017:
		landing=world.contact(end,start,report)
		if not landing.is_empty():
			end=landing.point
			if landing.key=="void":landing={}
	var life:=clampf(start.distance_to(end)/63.,.101,.143)
	return {"point":end,"incoming":source,"landing":landing,"duration":life}
