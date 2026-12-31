## One optical interlock. The same ray tracer drives the visible reflections,
## the lock contacts, the next-turn hint and the optional guided demonstration.
extends RefCounted

signal cue(name:String,volume:float,pitch:float)

const Parts=preload("res://jobs/bells_hardware.gd")
const AMBER=Parts.AMBER
const WHITE=Parts.WHITE
const RED=Parts.RED
const MINT=Parts.MINT
const STEEL=Parts.STEEL
const BLACK=Parts.BLACK
const DARK=Color("0a141b")
const LIGHT:=[Color("82949c"),Color("ffb048"),Color("62e8dc"),Color("f7ede2")]
const WALL:=-2
const SOURCE:=-1
const SINK:=16
const DIR:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
# E / w are the two emitters. A and B are the triangular and round pickups.
# Every mirror carries light when the two circuits are closed.
const BOARD:=["..m.m..", ".m....w", "E.m....", "Bm..m.A"]
const START:=[25,20]

var done:=false
var stage:=0
var total:=1
var mistakes:=0
var score:=0
var reduced:=false
var _nodes:Dictionary={}
var _links:Dictionary={}
var _mirrors:Array[Vector2i]=[]
var _sinks:Array[Vector2i]=[]
var _lamps:Array[Vector4i]=[]
var _rays:Array[Vector4i]=[]
var _ends:Array[Vector2i]=[]
var _via:Array[int]=[]
var _opposed:=PackedInt32Array()
var _powered:=PackedInt32Array()
var _spin:=PackedFloat32Array()
var _from:=PackedFloat32Array()
var _angles:=PackedFloat32Array()
var _flare:=PackedFloat32Array()
var _time:=0.
var _settle:=0.
var _last_click:=-1.
var _goal:=0
var _mask:=0
var _received:=0
var _lit:=0
var _wrong:=0
var _visible_light:=0
var _visible_count:=0
var _cursor:=0
var _keys:=false
var _solution:=-1
var _hint:=-1
var _hint_ray:=Vector4i.ZERO
var _hint_until:=0.
var _parts:Dictionary={}
var _upright:=false
var _dimensions:=Rect2()
var _body:=Rect2()
var _strip:=Rect2()
var _tray:=Rect2()
var _pitch:=Vector2.ONE
var _radius:=28.

func setup(_city:int,side:int,start_stage:int=0)->void:
	stage=clampi(start_stage,0,total-1)
	var route:=clampi(side,0,1)
	done=false
	mistakes=0
	score=0
	_nodes.clear()
	_links.clear()
	_mirrors.clear()
	_sinks.clear()
	_lamps.clear()
	_parts.clear()
	_dimensions=Rect2()
	_goal=0
	_mask=START[route]
	_settle=0.
	_time=0.
	_last_click=-1.
	_solution=-1
	_hint=-1
	_cursor=0
	_keys=false
	_upright=false
	for y in 4:
		for x in 7:
			var token:String=BOARD[y][x]
			if token==".":continue
			var cell:=Vector2i(x if route==0 else 6-x,y)
			if token=="m":
				_nodes[cell]=_mirrors.size()
				_mirrors.append(cell)
			elif token=="A" or token=="B":
				_nodes[cell]=SINK+_sinks.size()
				_goal|=(1 if token=="A" else 2)<<(2*_sinks.size())
				_sinks.append(cell)
			else:
				var dir:=0 if token=="E" else 2
				_nodes[cell]=SOURCE
				_lamps.append(Vector4i(cell.x,cell.y,(dir+2*route)%4,1 if token=="E" else 2))
	if route==1:_mask^=(1<<_mirrors.size())-1
	for cell:Vector2i in _nodes:
		for d in 4:
			var next:Vector2i=cell+DIR[d]
			while next.x in range(7) and next.y in range(4) and not _nodes.has(next):
				next+=DIR[d]
			_links[Vector3i(cell.x,cell.y,d)]=next
	_powered.resize(_mirrors.size())
	_spin.resize(_mirrors.size())
	_spin.fill(0.)
	_angles.resize(_mirrors.size())
	for i in _mirrors.size():
		_angles[i]=PI*.25 if _mask&(1<<i) else -PI*.25
	_from=_angles.duplicate()
	_flare.resize(_sinks.size())
	_flare.fill(0.)
	_refresh()
	_cursor=_nodes.get(_ends[0],0)
	if _cursor<0 or _cursor>=_mirrors.size():_cursor=0

# A 45-degree surface either swaps the cardinal axes or swaps and negates
# them. A counter-propagating beam is never treated as an obstruction.
static func _bounce(direction:int,slope:int)->int:
	return direction^(1 if slope else 3)

static func _channel(channels:int,index:int)->int:
	return (channels>>(index*2))&3

func _trace(mask:int,keep:bool=false)->int:
	var arrivals:=0
	for lamp in _lamps:
		var ray:=lamp
		var visited:={}
		var via:=0
		while not visited.has(ray):
			visited[ray]=true
			var dest:Vector2i=_links[Vector3i(ray.x,ray.y,ray.z)]
			var node:int=_nodes.get(dest,WALL)
			if keep:
				_rays.append(ray)
				_ends.append(dest)
				_via.append(via)
			if node>=SINK:
				arrivals|=ray.w<<(2*(node-SINK))
				break
			if node<0:break
			if keep:_powered[node]|=ray.w
			var bit:=1<<node
			via|=bit
			ray=Vector4i(dest.x,dest.y,_bounce(ray.z,mask&bit),ray.w)
	return arrivals

func _refresh()->void:
	_rays.clear()
	_ends.clear()
	_via.clear()
	_powered.fill(0)
	_received=_trace(_mask,true)
	_opposed.resize(_rays.size())
	_opposed.fill(-1)
	for i in _rays.size():
		var ray:=_rays[i]
		for j in i:
			var prior:=_rays[j]
			if ray.w!=prior.w and Vector2i(ray.x,ray.y)==_ends[j] and Vector2i(prior.x,prior.y)==_ends[i]:
				_opposed[i]=j
				_opposed[j]=i
				break
	_lit=0
	_wrong=0
	for i in _sinks.size():
		var arrived:=_channel(_received,i)
		if arrived==_channel(_goal,i):_lit+=1
		elif arrived:_wrong+=1

func _tip()->int:
	# At most 64 settings. Indicate the first wrong reflection reached
	# by a real beam, never a mirror with no visible light on it.
	if _solution<0:
		for setting in range(1<<_mirrors.size()):
			if _trace(setting)==_goal:
				_solution=setting
				break
	if _solution<0:return -1
	var delta:=_mask^_solution
	for i in _rays.size():
		var node:int=_nodes.get(_ends[i],WALL)
		if node>=0 and node<SINK and delta&(1<<node):
			var r:=_rays[i]
			var q:=_ends[i]
			_hint_ray=Vector4i(q.x,q.y,_bounce(r.z,_solution&(1<<node)),r.w)
			return node
	return -1

func pilot()->String:
	if done or _settle>0.:return ""
	var i:=_tip()
	return str(i+1) if i>=0 else ""

func tick(dt:float)->void:
	if dt<=0.:return
	_time+=dt
	if _time>=_hint_until:_hint=-1
	for i in _spin.size():_spin[i]=maxf(0.,_spin[i]-dt*7.3)
	for i in _flare.size():_flare[i]=maxf(0.,_flare[i]-dt*1.75)
	if _settle>0. and not done:
		_settle=maxf(0.,_settle-dt)
		if _settle==0.:
			done=true
			score=1 if mistakes==0 else 0

func input(cmd:String)->void:
	if done or _settle>0. or _mirrors.is_empty():return
	if cmd=="hint":
		_hint=_tip()
		_hint_until=_time+7.
		if _hint>=0:_cursor=_hint
		return
	var d:=["right","down","left","up"].find(cmd)
	if d>=0:
		_keys=true
		_navigate(Vector2(DIR[d]))
		return
	var idx:=_cursor
	if cmd!="ok":
		var raw:=cmd.trim_prefix("job_").trim_prefix("mirror_")
		if raw.length()!=1 or not raw.is_valid_int():return
		idx=raw.to_int()-1
	if idx<0 or idx>=_mirrors.size():return
	_keys=not cmd.contains("mirror_")
	_cursor=idx
	_hint=-1
	var old_lit:=_lit
	var old_wrong:=_wrong
	var old:=_received
	_mask^=1<<idx
	# Repeated quick quarter turns start from the visible angle, avoiding
	# a jump when another command arrives before the previous animation ends.
	_from[idx]=_visual(idx)
	_angles[idx]+=PI*.5
	_spin[idx]=0. if reduced else 1.
	_refresh()
	if _lit<old_lit or _wrong>old_wrong:
		mistakes+=1
	for i in _sinks.size():
		var channel:=_channel(_goal,i)
		if _channel(_received,i)==channel and _channel(old,i)!=channel:
			_flare[i]=1.
	if _time-_last_click>=.045:cue.emit("detent",.61,.93+.031*idx)
	if _received==_goal:
		_settle=.50
		cue.emit("tone",.84,1.14)
	elif _lit>old_lit:
		cue.emit("tone",.61,.96)
	elif _time-_last_click>=.045:
		cue.emit("glass",.62 if _powered[idx] else .47,.82+.068*idx)
	_last_click=_time

func _coord(cell:Vector2i)->Vector2:
	return Vector2(3-cell.y,cell.x) if _upright else Vector2(cell)

func _at(cell:Vector2i)->Vector2:
	return _tray.position+(_coord(cell)+Vector2(.5,.5))*_pitch

func _navigate(dir:Vector2)->void:
	var at:=_coord(_mirrors[_cursor])
	var best:=-1
	var weight:=INF
	for i in _mirrors.size():
		if i==_cursor:continue
		var diff:=_coord(_mirrors[i])-at
		var forward:=diff.dot(dir)
		if forward<=0.:continue
		var trial:=forward+1.81*absf(diff.cross(dir))
		if trial<weight:
			best=i
			weight=trial
	_cursor=best if best>=0 else posmod(_cursor+int(dir.x+dir.y),_mirrors.size())

func instruction()->String:
	if done or _settle>0.:return "两路接通。门开了。"
	if _hint>=0:
		var q:Vector2i=_links[Vector3i(_hint_ray.x,_hint_ray.y,_hint_ray.z)]
		var n:int=_nodes[q]
		var dest:="三角接口" if _hint_ray.w==1 else "圆形接口"
		if n>=0 and n<SINK:dest="%d 号镜"%(n+1)
		return "转动 %d 号镜，让光照到%s。"%[_hint+1,dest]
	if _wrong>0:return "接口不匹配。让两束光各自照到同形接口。"
	if _lit==1:return "接通一路了，把另一束光引到同形接口。"
	return "转动镜片，让两束光分别照到同形接口。"

func _visual(i:int)->float:
	if reduced or _spin[i]<=0.:return _angles[i]
	return lerpf(_angles[i],_from[i],smoothstep(.0,1.,_spin[i]))

func _angle(i:int)->float:
	return _visual(i)+(PI*.5 if _upright else 0.)

func _layout(b:Rect2)->void:
	if _dimensions==b:return
	_dimensions=b
	_parts.clear()
	var w:=minf(1280.,b.size.x-4.)
	var h:=minf(1270.,b.size.y-4.)
	_upright=h>w*1.08
	if _upright:h=minf(h,w*2.08)
	else:w=minf(w,h*2.5)
	_body=Rect2(b.get_center()-Vector2(w,h)*.5,Vector2(w,h))
	var rail:=clampf(h*.13,51.,67.)
	_strip=Rect2(_body.position+Vector2(29.,8.),Vector2(w-58.,rail))
	_tray=Rect2(_body.position+Vector2(23.,rail+14.),Vector2(w-46.,h-rail-37.))
	_pitch=_tray.size/(Vector2(4.,7.) if _upright else Vector2(7.,4.))
	_radius=clampf(minf(_pitch.x,_pitch.y)*.325,18.,46.)

func _zone(i:int)->Rect2:
	var reach:Vector2=Vector2.ONE*maxf(63.,_radius*3.08)
	reach=reach.min(_pitch-Vector2(2.,2.))
	return Rect2(_at(_mirrors[i])-reach*.5,reach)

func _visible(turning:int)->void:
	_visible_light=0
	_visible_count=0
	for i in _rays.size():
		if _via[i]&turning:continue
		var slot:int=_nodes.get(_ends[i],WALL)
		if slot>=SINK:_visible_light|=_rays[i].w<<(2*(slot-SINK))
	for i in _sinks.size():
		if _channel(_visible_light,i)==_channel(_goal,i):_visible_count+=1

static func _center(p:Vector2,w:float,h:float)->Rect2:
	return Rect2(p-Vector2(w,h)*.5,Vector2(w,h))

func _back()->ArrayMesh:
	var m:=Parts.new()
	m.casing(_body)
	var r:=_tray
	m.recess(r.grow(6.),Color("15292e"),Color("0a181d"))
	m.satin(r.grow(-7.),230,.61)
	# Recessed alignment tracks make it possible to plan a turn while
	# the next lens has no light on it yet.
	for i in 7:
		for j in 4:
			var p:=_at(Vector2i(i,j))
			if not i:
				if _upright:
					m.line(Vector2(p.x,r.position.y),Vector2(p.x,r.end.y),Color("46626a"),1.4)
				else:
					m.line(Vector2(r.position.x,p.y),Vector2(r.end.x,p.y),Color("46626a"),1.4)
			if not j:
				if _upright:
					m.line(Vector2(r.position.x,p.y),Vector2(r.end.x,p.y),Color("46626a"),1.4)
				else:
					m.line(Vector2(p.x,r.position.y),Vector2(p.x,r.end.y),Color("46626a"),1.4)
			if _nodes.has(Vector2i(i,j)):continue
			var t:=minf(7.,_radius*.21)
			m.line(p-Vector2(t,0),p+Vector2(t,0),Color("84979a"),1.5)
			m.line(p-Vector2(0,t),p+Vector2(0,t),Color("84979a"),1.5)
			m.bore(p,minf(3.,_radius*.102))
	# Blocked light ends at the inner lip. Small machined scales mark the
	# pitch of the lens carriers on the horizontal and vertical rails.
	for horizontal in [true,false]:
		var count:=(4 if _upright else 7) if horizontal else (7 if _upright else 4)
		var u:=Vector2.RIGHT if horizontal else Vector2.DOWN
		var v:=Vector2.DOWN if horizontal else Vector2.RIGHT
		for side in [0.,1.]:
			var origin:Vector2=r.position+side*v*r.size
			var inward:Vector2=v if side==0. else -v
			for i in count*10:
				var p:Vector2=origin+u*r.size*(float(i)/(count*10.))
				var center:=i%10==5
				m.line(p,p+inward*(7. if center else 3.),Color("719398") if center else Color("37525b"),1.65 if center else 1.)
	var status:=_status()
	m.recess(status)
	for k in 2:
		var p:=_channel_hub(k)
		m.recess(_center(p,_badge_width(),status.size.y-2.))
	var x1:=_strip.position.x
	var x2:=_strip.end.x
	for x in [x1,x2]:
		m.screw(Vector2(x,_strip.get_center().y),5.2,.31)
	# Slots under each numbered carrier reduce light bounce.
	for p in _mirrors:
		var at:=_at(p)
		m.disk(at+Vector2.DOWN*_radius*.10,_radius*1.09,Color("091015d0"))
		m.disk(at,_radius*1.045,BLACK)
	return m.mesh()

func _small()->bool:
	return _strip.size.x<688.

func _status()->Rect2:
	var width:=111. if _small() else 164.
	return _center(Vector2(_strip.end.x-18.-width*.5,_strip.get_center().y),width,_strip.size.y*.84)

func _badge_width()->float:
	return clampf(_strip.size.x*.16,76.,148.)

func _channel_hub(i:int)->Vector2:
	return _strip.get_center()+Vector2((_badge_width()+8.)*(i-.5)+(7. if _small() else 18.),0.)

static func _mark(ui,p:Vector2,r:float,ch:int,col:Color)->void:
	if ch==2:
		ui.stroke(p.x,p.y,r*.86,col,maxf(2.2,r*.25))
	else:
		var v:=PackedVector2Array([
			p+Vector2(-.93,.74)*r,p+Vector2(0.,-.93)*r,p+Vector2(.93,.74)*r,p+Vector2(-.93,.74)*r])
		ui.draw_polyline(v,col,maxf(2.2,r*.24),true)

func _readout(ui)->void:
	var y:=_strip.get_center().y
	var x:=_strip.position.x+17.
	var lens:=Vector2(x+13.,y)
	# The arrow is separate from the glass angle so it remains readable.
	ui.draw_arc(lens,10.4,-1.19,3.18,19,AMBER,2.6,true)
	ui.draw_colored_polygon([lens+Vector2(-15.,4.),lens+Vector2(-10.,-6.),lens+Vector2(-5.,4.)],AMBER)
	var guide:="转镜 90°" if _small() else ("方向键选择，确认转动" if ui.pad else ("点镜片转动 90°" if ui.mobile else "点镜片或按数字键"))
	var left_width:=_channel_hub(0).x-_badge_width()*.5-x-40.
	ui.txt(guide,x+34.,y,20,WHITE,-1,left_width)
	var bd:=_badge_width()*.29
	for i in 2:
		var hub:=_channel_hub(i)
		var tint:Color=LIGHT[i+1]
		var sink_idx:=0 if _channel(_goal,0)==i+1 else 1
		var got:=_channel(_visible_light,sink_idx)
		var dest:Color=tint if got==i+1 else (RED if got else STEEL)
		_mark(ui,hub-Vector2(bd,0.),10.,i+1,tint)
		_mark(ui,hub+Vector2(bd,0.),10.,i+1,dest)
		var reach:=bd-13.
		ui.draw_line(hub-Vector2(reach,0.),hub+Vector2(reach,0.),dest,2.,true)
		if got==i+1:
			ui.dot(hub.x,hub.y,9.,MINT)
			ui.draw_polyline(PackedVector2Array([hub+Vector2(-5.,0.),hub+Vector2(-1.,4.),hub+Vector2(5.,-4.)]),BLACK,2.2,true)
		else:
			ui.draw_polyline(PackedVector2Array([hub+Vector2(reach-4.,-4.),hub+Vector2(reach,0.),hub+Vector2(reach-4.,4.)]),dest,1.6,true)
	var tag:=_status()
	var active:=_visible_count==2
	var title:="已开" if active else "接通"
	var tone:=MINT if active else WHITE
	ui.txt(title,tag.position.x+12.,y,18,tone,-1,tag.size.x*.39)
	ui.txt("%d / 2"%_visible_count,tag.end.x-12.,y,20,tone,1,tag.size.x*.43)

func _mount_mesh(active:int)->ArrayMesh:
	var m:=Parts.new()
	var p:=Vector2.ZERO
	var r:=_radius
	m.disk(p,r,Color("5b696a"))
	m.arc(p,r*.95,-2.68,-.24,Color("aec0bd"),r*.062,21)
	m.arc(p,r*.95,.34,2.97,Color("222d31"),r*.064,24)
	m.disk(p,r*.89,Color("1f2e33"))
	for j in 24:
		var u:=Vector2.from_angle(j*TAU/24.)
		var t:=.90 if j%3 else .82
		m.line(p+u*r*t,p+u*r*.99,Color("13232b"),1.2)
	m.disk(p,r*.83,Color("090e11"))
	m.disk(p,r*.78,Color("15242b"))
	m.arc(p,r*.64,-2.95,-.43,Color("304248"),1.8,17)
	if active:m.bloom(p,r*.94,Color(LIGHT[active],.32))
	for i in 4:
		var d:=Vector2.from_angle(PI*(i*.5+.25))
		m.line(p+d*r*.80,p+d*r*1.045,Color("98a9a8"),1.65)
	return m.mesh()

func _mount(ui,p:Vector2,i:int,hot:bool)->void:
	var active:=_powered[i]
	var key:=10+active
	if not _parts.has(key):_parts[key]=_mount_mesh(active)
	ui.draw_mesh(_parts[key],null,Transform2D(0.,p))
	var chosen:=(i==_cursor and _keys) or hot
	var suggest:=i==_hint
	if suggest or chosen:
		var col:=AMBER if suggest else WHITE
		var alpha:=.82
		if suggest and not reduced:alpha=.78+.21*sin(_time*6.2)
		ui.stroke(p.x,p.y,_radius*1.14,Color(col,alpha),2.3)

func _rotor()->ArrayMesh:
	var m:=Parts.new()
	var r:=_radius
	var a:=Vector2.LEFT*r*.84
	var b:=Vector2.RIGHT*r*.84
	# Brushed hinged edge and a thin silvered glass strip with a cyan glint.
	m.line(a,b,BLACK,r*.53)
	m.line(a,b,Color("496070"),r*.394)
	m.line(a+Vector2(0.,-.015*r),b+Vector2(0.,-.015*r),Color("d6f6f4"),r*.245)
	m.line(a+Vector2(0.,-.08*r),b+Vector2(0.,-.08*r),Color("89d7df"),r*.103)
	m.line(a*.68,a*.23,WHITE,r*.115)
	for side in [-1,1]:
		var at:=Vector2(b.x*side,0.)
		m.disk(at,r*.212,BLACK)
		m.disk(at,r*.155,Color("627980"))
		m.screw(at,r*.11,side*.65)
	return m.mesh()

func _glass(ui,p:Vector2,i:int,hot:bool)->void:
	if not _parts.has(20):_parts[20]=_rotor()
	ui.draw_mesh(_parts[20],null,Transform2D(_angle(i),p))
	var chosen:=(i==_cursor and _keys) or hot
	var suggest:=i==_hint
	var col:=AMBER if suggest else (WHITE if chosen else Color("b3c2bf"))
	var r:=_radius
	var t:=clampf(r*.45,11.,17.)
	var pos:=p-Vector2(r*.975,r*.836)
	var id:=_center(pos,t*1.96,t*1.87)
	ui.box(id.grow(1.6),BLACK,3.)
	ui.box(id,col,2.)
	ui.txt(str(i+1),pos.x,pos.y-.45,roundi(t*1.48),DARK,0,t*1.9)
	if chosen or suggest:
		ui.draw_arc(p,r*1.25,.39,1.28,9,col,2.5,true)
		var a:=p+Vector2.from_angle(1.28)*r*1.25
		ui.draw_colored_polygon([a+Vector2(-.21,.086)*r,a+Vector2(.064,.065)*r,a+Vector2(-.035,-.14)*r],col)
	if suggest:
		ui.draw_arc(p,r*1.27,-1.,.08,8,col,2.1,true)

func _beam(ui,source:Vector4i,dest:Vector2i,paired:bool)->void:
	var p:=_at(Vector2i(source.x,source.y))
	var q:=_at(dest).clamp(_tray.position,_tray.end)
	var hue:Color=LIGHT[source.w]
	var dir:=(q-p).normalized()
	var width:=clampf(_radius*.118,3.4,5.4)
	if paired:
		var separation:=dir.orthogonal()*width*.77
		p+=separation
		q+=separation
		width*=.84
	var key:=30+source.w
	if not _parts.has(key):
		var m:=Parts.new()
		m.beam(hue)
		_parts[key]=m.mesh()
	ui.draw_mesh(_parts[key],null,Transform2D(q-p,dir.orthogonal()*width,p))
	var length:=p.distance_to(q)
	var edge:=_radius*1.18
	if length>edge*2.+14.:
		var dist:=length-2.*edge
		var count:=ceili(dist/230.)
		for j in count:
			var t:=.5 if reduced else fposmod(_time*.86+source.x*.21+source.y*.11,1.)
			var reach:=edge+dist*(j+t)/count
			var center:=p+dir*reach
			var v:=dir.orthogonal()*width*1.14
			var d:=dir*width*1.19
			ui.draw_colored_polygon([center+d,center-d+v,center-d-v],WHITE)
	var other:int=_nodes.get(dest,WALL)
	if other==WALL:
		var end:=q-dir*3.
		ui.dot(end.x,end.y,width*1.69,Color(hue,.27))
		ui.dot(end.x,end.y,width*.82,hue)
	elif other>=0 and other<SINK and _spin[other]>0. and not reduced:
		var tangent:=Vector2.from_angle(_angle(other))
		var reflected:=2.*tangent*tangent.dot(dir)-dir
		ui.draw_line(q,q+reflected*_radius*.88,WHITE,width,true)

func _preview(ui)->void:
	var p:=_at(_mirrors[_hint])
	var end:Vector2i=_links[Vector3i(_hint_ray.x,_hint_ray.y,_hint_ray.z)]
	var q:=_at(end)
	var u:=(q-p).normalized()
	var tint:Color=LIGHT[_hint_ray.w]
	var a:=p+u*_radius*1.25
	var b:=q-u*_radius*1.2
	ui.draw_line(a,b,DARK,7.,true)
	ui.draw_dashed_line(a,b,tint,3.7,6.,true,true)
	var v:=u.orthogonal()*6.
	ui.draw_colored_polygon([b+u*6.,b-u*4.5+v,b-u*4.5-v],tint)

func _laser(channel:int)->ArrayMesh:
	var m:=Parts.new()
	var r:=_radius
	var tint:Color=LIGHT[channel]
	# Finned laser head. Radial lens glint remains visible at phone sizes.
	var box:=Rect2(-1.15*r,-.82*r,1.81*r,1.64*r)
	m.plate(box.grow(2.2),5.,BLACK,BLACK)
	m.plate(box,4.,Color("8da0a1"),Color("3c4c52"))
	m.rim(box,4.,2.7,Color("a1aeae"),Color("182127"))
	m.plate(box.grow(-3.2),3.,Color("3e4c50"),Color("222c30"))
	for i in 4:
		var y:=r*(i-1.5)*.29
		m.line(Vector2(-r*1.07,y),Vector2(-r*.83,y),Color("13191d"),r*.132)
		m.line(Vector2(-r*1.07,y+r*.069),Vector2(-r*.83,y+r*.069),Color("738188"),1.)
	var exit:=_center(Vector2(r*.77,0.),r*.47,r*.88)
	m.plate(exit.grow(1.6),3.,BLACK,BLACK)
	m.plate(exit,2.,Color("728487"),Color("233238"))
	m.rect(_center(Vector2(r*.91,0.),r*.115,r*.80),tint)
	m.bloom(Vector2(r*1.013,0.),r*.62,Color(tint,.70))
	m.disk(Vector2(r*1.026,0.),r*.123,WHITE)
	m.disk(Vector2(-.15*r,0.),r*.618,BLACK)
	m.arc(Vector2(-.15*r,0.),r*.589,0.,TAU,tint,2.)
	m.bloom(Vector2(-.15*r,0.),r*.61,Color(tint,.22))
	return m.mesh()

func _source(ui,ray:Vector4i)->void:
	var p:=_at(Vector2i(ray.x,ray.y))
	var key:=40+ray.w
	if not _parts.has(key):_parts[key]=_laser(ray.w)
	var facing:=(ray.z+int(_upright))%4
	ui.draw_mesh(_parts[key],null,Transform2D(facing*PI*.5,p))
	var u:=Vector2(DIR[facing])
	_mark(ui,p-u*.15*_radius,_radius*.394,ray.w,LIGHT[ray.w])

func _port(channel:int,status:int)->ArrayMesh:
	var m:=Parts.new()
	var r:=_radius
	var tint:Color=LIGHT[channel]
	var trim:=RED if status<0 else tint
	var active:=status>0
	var box:=_center(Vector2.ZERO,r*2.03,r*1.99)
	m.plate(box.grow(2.5),6.,BLACK,BLACK)
	m.plate(box,5.,Color("4d5f67"),Color("28393f"))
	m.rim(box,5.,2.5,Color("97a8a9"),Color("1f2b31"))
	var slot:=box.grow(-r*.13)
	m.plate(slot,4.,tint if active else DARK,tint.darkened(.16) if active else BLACK)
	m.rim(slot,4.,2.,trim,trim)
	for i in 3:
		m.rect(_center(Vector2((i-1)*r*.285,r*.584),r*.21,r*.117),BLACK if active else tint)
	var led:=Vector2(.84,-.84)*r
	m.disk(led,r*.285+1.7,BLACK)
	m.disk(led,r*.285,MINT if active else (RED if status<0 else Color("516369")))
	if status==0:m.disk(led-Vector2(r*.06,r*.054),r*.083,Color("a2b3b4"))
	return m.mesh()

func _receiver(ui,p:Vector2,i:int)->void:
	var wanted:=_channel(_goal,i)
	var got:=_channel(_visible_light,i)
	var state:=1 if wanted==got else (-1 if got else 0)
	var r:=_radius
	var tint:Color=LIGHT[wanted]
	if state==1 and not reduced and _flare[i]>0.:
		ui.stroke(p.x,p.y,r*(1.18+.29*(1.-_flare[i])),Color(tint,_flare[i]*.84),2.5)
	var key:=50+wanted*4+state
	if not _parts.has(key):_parts[key]=_port(wanted,state)
	ui.draw_mesh(_parts[key],null,Transform2D(0.,p))
	_mark(ui,p-Vector2(0.,r*.105),r*.505,wanted,BLACK if state==1 else tint)
	var led:=p+Vector2(.84,-.84)*r
	if state>0:
		ui.draw_polyline(PackedVector2Array([led+Vector2(-.18,-.01)*r,led+Vector2(-.045,.134)*r,led+Vector2(.17,-.14)*r]),BLACK,1.9,true)
	elif state<0:
		for side in [-1.,1.]:
			var offset:=Vector2(.13,side*.13)*r
			ui.draw_line(led-offset,led+offset,BLACK,1.9,true)

func paint(ui,b:Rect2)->void:
	if _mirrors.is_empty() or b.size.x<120. or b.size.y<180.:return
	_layout(b)
	var turning:=0
	for i in _spin.size():
		if _spin[i]>0. and not reduced:turning|=1<<i
	_visible(turning)
	if not _parts.has(0):_parts[0]=_back()
	ui.draw_mesh(_parts[0],null)
	_readout(ui)
	var hovered:=PackedByteArray()
	for i in _mirrors.size():
		var over:bool=not done and ui.zone("job_mirror_"+str(i+1),_zone(i))
		hovered.append(int(over))
		_mount(ui,_at(_mirrors[i]),i,over)
	for i in _rays.size():
		if _via[i]&turning:continue
		var paired:=_opposed[i]
		_beam(ui,_rays[i],_ends[i],paired>=0 and not (_via[paired]&turning))
	if _hint>=0:_preview(ui)
	for emitter in _lamps:_source(ui,emitter)
	for i in _sinks.size():_receiver(ui,_at(_sinks[i]),i)
	for i in _mirrors.size():_glass(ui,_at(_mirrors[i]),i,hovered[i]>0)

func save_code()->int:return _mask
func resume_code(code:int)->void:
	if code<0 or code>=1<<_mirrors.size():return
	_mask=code
	for i in _mirrors.size():
		_angles[i]=PI*.25 if _mask&(1<<i) else -PI*.25
		_from[i]=_angles[i]
	_refresh()
	done=_received==_goal
