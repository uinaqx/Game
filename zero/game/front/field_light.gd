## A small world-space ground atlas made from the collision survey. No editor
## bake or rendering context required. Channels are contact, sun, warm and
## cool lamp spill. Only texels near the objects need work.
extends RefCounted
const SCALE:=5.
var width:int
var depth:int
var origin:Vector2
var pixels:=PackedByteArray()

func _block(r:Rect2,offset:Vector2)->void:
	var low:=(r.position-origin)*SCALE-Vector2(.5,.5)
	var high:=low+r.size*SCALE
	# Ambient occlusion has a short dense core with a softer surround.
	var radius:=1.63*SCALE
	var left:=maxi(0,ceili(low.x-radius))
	var right:=mini(width,floori(high.x+radius)+1)
	for z in range(maxi(0,ceili(low.y-radius)),mini(depth,floori(high.y+radius)+1)):
		var dz:=maxf(0.,maxf(low.y-z,z-high.y))
		var row:=z*width*4
		for x in range(left,right):
			var dx:=maxf(0.,maxf(low.x-x,x-high.x))
			var d:=sqrt(dx*dx+dz*dz)
			if d>=radius:continue
			var value:=1.-d/radius
			var i:=row+x*4
			pixels[i]=maxi(pixels[i],int(255.*value*value/(1.+.53*d)))
	# Intersect each row with the box swept along the projected sun ray.
	# Two subpixel ramps soften the end and side of long shadows.
	var ray:=offset*SCALE
	var bottom:=low.y+minf(ray.y,0.)
	var top:=high.y+maxf(ray.y,0.)
	for z in range(maxi(0,floori(bottom)),mini(depth,ceili(top)+1)):
		var a:=0.
		var b:=1.
		if absf(ray.y)>.001:
			var t0:=(z-low.y)/ray.y
			var t1:=(z-high.y)/ray.y
			a=clampf(minf(t0,t1),0.,1.)
			b=clampf(maxf(t0,t1),0.,1.)
		var start:=low.x+minf(a*ray.x,b*ray.x)
		var end:=high.x+maxf(a*ray.x,b*ray.x)
		var fade:=clampf(minf(z-bottom,top-z)+.5,0.,1.)
		var row:=z*width*4+1
		for x in range(maxi(0,floori(start)),mini(width,ceili(end)+1)):
			var i:=row+x*4
			var weight:=clampf(minf(x-start,end-x)+.5,0.,1.)
			pixels[i]=maxi(pixels[i],int(255.*fade*weight))

func _lamp(p:Vector3,color:Color,extent:float)->void:
	if p.y>15. or extent<.18:return
	var c:=(Vector2(p.x,p.z)-origin)*SCALE-Vector2(.5,.5)
	var r:=clampf(extent*2.16+p.y*.21,.7,5.)*SCALE
	var strength:=minf(215.,307.*extent/(.63+p.y*.26))*color.v
	var channel:=2 if color.r>color.b else 3
	var left:=maxi(0,ceili(c.x-r))
	var right:=mini(width,floori(c.x+r)+1)
	for z in range(maxi(0,ceili(c.y-r)),mini(depth,floori(c.y+r)+1)):
		var distance:=(z-c.y)*(z-c.y)
		var row:=z*width*4+channel
		for x in range(left,right):
			var d:=((x-c.x)*(x-c.x)+distance)/(r*r)
			if d>=1.:continue
			var i:=row+x*4
			pixels[i]=mini(255,pixels[i]+int(strength*(1.-d)*(1.-d)/(1.+d*5.)))

# The same pixels are produced by the desktop worker and the web loader.
# In a single-threaded WebView return control between small groups of lights.
var _block_index:=0
var _lamp_index:=0

func begin(plan:Dictionary)->void:
	_block_index=0
	_lamp_index=0
	var region:Rect2=plan.bounds.grow(5.)
	origin=region.position
	width=ceili(region.size.x*SCALE)
	depth=ceili(region.size.y*SCALE)
	pixels.resize(width*depth*4)
	pixels.fill(0)

func step(plan:Dictionary,lamps:Array,budget:int)->bool:
	var sun:Vector3=plan.sun_dir
	while _block_index<plan.blocks.size() and budget>0:
		var item:Dictionary=plan.blocks[_block_index]
		_block_index+=1
		if item.get("movable",false):continue
		_block(item.rect,-Vector2(sun.x,sun.z)*item.h/maxf(.165,sun.y))
		budget-=1
	while _lamp_index<lamps.size() and budget>0:
		var source=lamps[_lamp_index]
		_lamp_index+=1
		_lamp(source[0],Color(source[1]) if source[1] is String else source[1],source[2])
		budget-=1
	return _block_index==plan.blocks.size() and _lamp_index==lamps.size()

func finish()->Dictionary:
	return {"image":Image.create_from_data(width,depth,false,Image.FORMAT_RGBA8,pixels),
		"domain":Vector4(origin.x,origin.y,SCALE/width,SCALE/depth)}

func bake(plan:Dictionary,lamps:Array)->Dictionary:
	begin(plan)
	step(plan,lamps,plan.blocks.size()+lamps.size())
	return finish()
