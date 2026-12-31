## Shares the port aircraft's working gun and rotor rig. The attack airframe
## carries dark panels, a bare tail boom and an orange recognition stripe.
extends "res://front/escort.gd"

func _outfit(k:Kit)->void:
	super._outfit(k)
	for i in k.background.colors.size():
		var p:Vector3=k.background.points[i]
		var c:Color=k.background.colors[i]
		if roundi(c.a*255.)==F.LIT:continue
		if c.b>c.r*1.25 and c.b>.24:
			k.background.colors[i]=Color(Color("3d4240") if c.g>.32 else Color("272e31"),c.a)
		elif c.r>.59 and c.g>.59 and c.b>.59:
			k.background.colors[i]=Color(Color("b86840") if p.y<1.8 else Color("79745f"),c.a)
	for side:float in [-1.,1.]:
		k.box(Vector3(side*1.249,2.356,-1.767),Vector3(.06,.214,2.254),"e66a34",F.FAIR)
		k.box(Vector3(side*1.262,2.376,-1.41),Vector3(.072,.629,.241),"e66a34",F.FAIR)
		k.box(Vector3(side*2.35,1.317,-.782),Vector3(.84,.148,.612),"d76e39",F.ENAMEL,.04)
		for i in 3:
			var p:=Vector3(side*(1.7+.29*i),1.018,-.88)
			k.tube(p-Z*.92,p+Z*1.42,.129,INK,8,F.STEEL)
			k.tube(p+Z*1.42,p+Z*1.76,.128,"dd9366",8,F.STEEL,true,.036)
			k.tube(p+Z*1.142,p+Z*1.256,.134,PEARL,8,F.FAIR)

func fly(flight,steady:bool)->void:
	visible=flight!=null and flight.pictured()
	if not visible:return
	transform=flight.pose(steady)
	var axis:Vector3=global_basis.transposed()*(global_transform*TRUNNION).direction_to(flight.bearing())
	_gun.transform=Transform3D(_along(axis),TRUNNION)
	var tip:=TRUNNION+axis*BORE
	_tip=transform*tip
	var where:=Vector3(.0,.93,3.444)
	_optic.transform=Transform3D(_along(global_basis.transposed()*(flight.bearing()-global_transform*where)),where)
	var t:float=flight.clock
	_rotors.set_shader_parameter("phase",Vector2(t*25.23,t*-87.63))
	var power:=smoothstep(.0,.125,flight.flash)
	_flash.visible=power>.0 and not steady
	if _flash.visible:_flash.transform=Transform3D(_gun.basis*Basis(Z,float(flight.fire)*2.19)*(.44+.56*power),tip)
	_lights.set_shader_parameter("muzzle",tip)
	_lights.set_shader_parameter("light",Vector3(power*(.29 if steady else 1.),t,0. if steady else 1.))
