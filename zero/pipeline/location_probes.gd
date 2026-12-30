## Offline companion to location_materials.py. Observe the exact transforms
## used by the mesh builder, including cover, practicals, and ceiling beams.
extends SceneTree
const Layout=preload("res://world/layout.gd")
const Fixtures=preload("res://world/fixtures.gd")
const Quay=preload("res://world/quay.gd")
const Hall=preload("res://world/hall.gd")
const Site=preload("res://world/location.gd")

class Survey extends "res://world/fabric.gd":
	var solids:Array=[]
	var windows:Array=[]
	func xyz(v:Vector3)->Array:
		return [v.x,v.y,v.z]

	func source(p:Vector3,tint,r:float,n:Vector3=Vector3.ZERO)->Array:
		var c:Color=shade(tint)
		return [xyz(p),[c.r,c.g,c.b],r,xyz(n)]

	func _solid(p:Vector3,s:Vector3,tint,kind:int,bevel:float)->void:
		# Only the silhouette batch can obstruct the key. The Horizon batch
		# includes the skylight itself. Ignore fasteners below one cell.
		if layer==structure and s.length_squared()>.093:
			var r:=frame.basis
			solids.append([xyz(frame*p),xyz(s.abs()*.5),[xyz(r.x),xyz(r.y),xyz(r.z)],false])
		super._solid(p,s,tint,kind,bevel)

	func tube(a:Vector3,b:Vector3,radius:float,tint,steps:int=12,kind:int=0,caps:bool=true,tip:float=-1.)->void:
		if layer==structure and radius>.11 and a.distance_squared_to(b)>.01:
			var p:=frame*a
			var q:=frame*b
			var u:=(q-p).normalized()
			var v:=u.cross(UP if absf(u.y)<.98 else Z).normalized()
			var r:=radius if tip<0. else (radius+tip)*.5
			solids.append([xyz((q+p)*.5),[r,r,q.distance_to(p)*.5],[xyz(v),xyz(u.cross(v)),xyz(u)],true])
		super.tube(a,b,radius,tint,steps,kind,caps,tip)

	func face(p:Vector3,u:Vector3,v:Vector3,tint,kind:int=0)->void:
		# Wide luminous panes also bounce light, but have no visible halo.
		var normal:=u.cross(v)
		var area:=normal.length()
		if kind==Finish.LIT and area>.19 and area<15.:
			windows.append(source(frame*p,tint,clampf(.68*sqrt(area),.32,1.7),frame.basis*(normal/area)))
		super.face(p,u,v,tint,kind)

func _initialize()->void:
	var out:=OS.get_cmdline_user_args()[0]
	for id in ([13] if "yard" in OS.get_cmdline_user_args() else range(12)):
		var kit:=Survey.new()
		kit.configure(0 if id==13 else id,2)
		var plan:=Layout.map(id)
		Fixtures.new().build(kit,plan)
		if id==13:preload("res://world/inspection.gd").new().build(kit,plan)
		elif id>=6:
			kit.layer=kit.structure
			Layout.SECTORS[id-6].new().build(kit,plan)
		else:
			if id%6 in [1,3,5]:Hall.new().build(kit,plan)
			else:Quay.new().build(kit,plan)
			kit.layer=kit.structure
			Layout.Outer.new().build(kit,plan)
		var lights:=kit.windows
		for lamp in kit.lamps:lights.append(kit.source(lamp[0],lamp[1],lamp[2]))
		var blocks:=[]
		for row in plan.blocks:
			var r:Rect2=row.rect
			var center:=r.get_center()
			blocks.append([center.x,center.y,r.size.x,r.size.y,row.h,row.type])
		var file:=FileAccess.open(out.path_join("%s.json"%id),FileAccess.WRITE)
		file.store_string(JSON.stringify({"footprints":blocks,"lamps":lights,"solids":kit.solids,"key":kit.xyz(Site._YARD_SUN if id==13 else Site._SUN[id])}))
		file.close()
	quit()
