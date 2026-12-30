## Concise millimetre-scale mesh tool for the insert unit. Work in mm so
## joinery does not lose detail at the size of a pin or a fold in cloth.
extends RefCounted
enum { PAINT, BRASS, STEEL, SKIN, GLOVE, CLOTH, RUBBER, CUT, LIGHT, TILE, WOOD, ENAMEL, GAS, REFLECT, NAIL, CORD, ARMOR, PORCELAIN, LIGHTER, LID, CLOISONNE, HONED }
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const O:=Vector3.ZERO
static var _finish:ShaderMaterial
static var _armature:Shader
const SHADE:="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 p;
#ifdef ARTICULATED
uniform highp vec4 finger_pose[45];
#endif
uniform bool contact=false;
uniform mat4 by_shell;
uniform mat4 by_cover;
varying vec3 shell;
varying vec3 cover;
void vertex(){
	p=VERTEX*1000.;
#ifdef ARTICULATED
	int i=int(UV.y)*3;
	int j=min(i+3,42);
	float blend=fract(UV.y);
	vec4 a=mix(finger_pose[i],finger_pose[j],blend);
	vec4 b=mix(finger_pose[i+1],finger_pose[j+1],blend);
	vec4 c=mix(finger_pose[i+2],finger_pose[j+2],blend);
	vec4 u=vec4(VERTEX,1.);
	vec3 n=vec3(dot(a.xyz,NORMAL),dot(b.xyz,NORMAL),dot(c.xyz,NORMAL));
	float radius=clamp(1.-length(n),0.,.45);
	NORMAL=normalize(n);
	VERTEX=vec3(dot(a,u),dot(b,u),dot(c,u))+NORMAL*radius*.0083;
	if(i>=36){
		// Carry the palm tangent into the base of the thenar eminence.
		float web=(1.-smoothstep(8.,39.,p.y))*smoothstep(.005,.022,VERTEX.z);
		vec3 palm=normalize(vec3(sign(VERTEX.x)*.27,-.11,1.));
		NORMAL=normalize(mix(NORMAL,palm,.78*web));
	}
#endif
	if(contact){
		shell=(by_shell*vec4(VERTEX,1.)).xyz*1000.-vec3(0.,19.4,0.);
		cover=(by_cover*vec4(VERTEX,1.)).xyz*1000.-vec3(20.12,9.4,0.);
	}
}
float grain(vec2 n){
	vec3 p3=fract(n.xyx*vec3(.1231,.1039,.1157));
	p3+=dot(p3,p3.yzx+31.32);
	return fract((p3.x+p3.y)*p3.z)-.5;
}
float spray(vec2 xy){
	vec2 g=floor(xy);
	vec2 m=fract(xy);
	m=m*m*(3.-2.*m);
	return mix(mix(grain(g),grain(g+vec2(1,0)),m.x),mix(grain(g+vec2(0,1)),grain(g+vec2(1)),m.x),m.y);
}
float occlude(vec3 point,vec3 radius){
	vec3 d=abs(point)-radius;
	return length(max(d,vec3(0.)));
}
void fragment(){
	float kind=UV.x;
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.)n=-n;
	NORMAL=n;
	vec3 r=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
	float fresnel=pow(1.-max(0.,dot(n,VIEW)),2.);
	vec3 base=COLOR.rgb;
	vec3 bounce=vec3(0.);
	float spec=.35,metal=0.,rough=.57;
	vec2 st=p.xy+p.zz*vec2(.13,.74);
	float coarse=spray(st*.132);
	vec2 footprint=fwidth(st);
	float coverage=1.-smoothstep(.14,.85,max(footprint.x,footprint.y));
	float fine=grain(floor(st*3.6))*coverage;
	if(kind<.5){
		base*=1.+.065*coarse+.05*fine;
		bounce+=base*.07+fresnel*vec3(.026,.054,.062);
	}else if(kind<2.5 || (kind>17.5 && kind<19.5) || kind>20.5){
		float brass=(kind<1.5 || (kind>17.5 && kind<19.5)) ? 1. : 0.;
		metal=.61+.075*brass;
		spec=.56;
		float brushed=spray(st*vec2(.14,8.))*coverage;
		float patch=coarse+.4*spray(st*.65)+.4*brushed;
		rough=clamp(.31+.15*patch+.085*fine,.15,.49);
		base*=1.+.25*patch+.09*fine;
		vec3 tint=mix(vec3(.81,.92,1.),vec3(1.,.77,.43),brass);
		float reflectivity=.62+.38*dot(base,vec3(.36,.43,.21));
		float stripe=(r.x+r.y*.43+r.z*.05)+.025*patch;
		float sill=pow(max(0.,1.-abs(stripe+.24)),11.);
		float edge=1.-smoothstep(.007,.045,abs(stripe+.335));
		float room=.5+.5*sin(8.7*stripe+2.);
		float wall=.5+.5*sin(r.y*19.+r.z*7.+.035*patch);
		vec3 env=tint*(.066+.056*room+.042*wall+.35*sill+.21*edge+.17*fresnel);
		bounce+=env*reflectivity+base*(.055+.18*fresnel+.12*room);
		if(kind>17.5 && kind<19.5){
			// Burnishing follows the rolled rim of the two folds. Tarnish
			// stays in the recess around the enamel, even during the tumble.
			bool lid=kind>18.5;
			vec2 local=p.xy-(lid ? vec2(20.12,9.51) : vec2(0.,19.7));
			vec2 rim=abs(local)-vec2(17.38,lid ? 6.76 : 16.54);
			float worn=smoothstep(-.94,.88,max(rim.x,rim.y)+patch*1.55);
			float patina=smoothstep(-.21,.384,coarse+.63*spray(local*.44)+.13*fine);
			float streak=pow(max(.0,1.-abs(2.*fract(.651*st.y+.147*st.x+.046*patch)-1.)),15.);
			base*=mix(vec3(.892,.739,.647),vec3(1.079,.923,.817),patina);
			base=mix(base,vec3(.859,.618,.314),worn*.33);
			if(!lid && p.z>5.7)base*=.672+.328*smoothstep(11.9,13.92,length(local));
			rough=clamp(.398+.073*patina-.172*worn-.082*streak,.17,.62);
			metal=.631+.137*worn;
			float edge_light=pow(max(.0,1.-abs(r.y+.27*r.x-.36+.086*patch)),17.);
			bounce*=.817+.296*worn;
			bounce+=vec3(.246,.184,.101)*edge_light*(.291+.611*worn);
			bounce+=vec3(.124,.078,.037)*streak*coverage*(.488+.549*coarse);
		}else if(kind>20.5){
			float grind=spray(vec2(st.x*2.455,st.y*.023));
			float flash=pow(max(.0,1.-abs(r.y-.63*r.z+.355+grind*.041)),9.);
			base*=.92+.197*grind*coverage;
			bounce+=vec3(.142,.201,.241)*(flash+.15*grind);
			rough=.274+.061*grind;
			metal=.738;
		}
	}else if(kind<3.5){
		float pores=spray(st*vec2(2.17,1.96))*coverage;
		float warmth=spray(st*.046+coarse*.016);
		float peach=pow(1.-clamp(dot(n,VIEW),.0,1.),3.4);
		base*=.914+.068*coarse+.05*fine+.046*pores;
		base*=1.+vec3(.042,-.054,-.061)*warmth;
		spec=.216+.044*coarse;
		rough=.67+.083*pores;
		bounce=vec3(.237,.112,.078)*peach+base*vec3(.086,.048,.037);
		bounce+=vec3(.044,.027,.02)*max(0.,-r.z);
	}else if(kind<5.5){
		float kevlar=1.-step(4.5,kind);
		vec2 thread=vec2(st.x+st.y*.56,st.x*.56-st.y);
		float weave=.5+.5*cos(thread.x*8.5)*cos(thread.y*9.23);
		float twill=cos(thread.x*3.06+.56*floor(thread.y*1.17));
		float satin=sin(thread.y*17.6)*coverage;
		base*=1.+.194*coarse+(.27*(weave-.5)+.064*twill+.031*satin)*coverage+.095*fine;
		rough=.84-.173*kevlar;
		spec=.187+.063*kevlar;
		bounce+=(.079+.102*kevlar)*base+vec3(.079,.128,.155)*fresnel*(.57+.21*weave*coverage);
	}else if(kind<6.5){
		base*=1.+.12*coarse+.1*fine;
		rough=.49; spec=.23;
		bounce=.07*base+vec3(.083,.116,.143)*fresnel;
	}else if(kind<7.5){
		rough=.17+.15*coarse;
		spec=.42;
		base*=.92+.27*coarse;
		bounce+=base*.29+vec3(.09,.055,.045)*fresnel;
	}else if(kind<8.5){
		bounce=base;
		base*=.11;
	}else if(kind<9.5){
		base*=1.+.07*coarse+.17*spray(st*.018)+.19*fine;
		spec=.39;
		rough=.31+coarse*.075;
		bounce+=base*.06+vec3(.19,.235,.25)*fresnel;
	}else if(kind<10.5){
		float line=sin(st.x*.24+st.y*1.4+4.*coarse);
		base*=1.+.05*line+.18*coarse+.06*fine;
		bounce+=vec3(.10,.05,.024)*fresnel;
	}else if(kind<11.5){
		rough=.25;
		metal=.28;
		bounce=vec3(.10,.22,.21)*fresnel+base*.13;
	}else if(kind<12.5){
		bounce=COLOR.rgb*1.12;
		base=vec3(0.);
	}else if(kind<13.5){
		float band=.5+.5*cos(14.*r.y+5.*r.x+.04*r.z);
		bounce=vec3(.055,.16,.205)*(.3+.84*fresnel+.37*band);
		metal=.54;
		rough=.135;
	}else if(kind<14.5){
		base*=.931+fine*.034;
		bounce=base*vec3(.094,.065,.053)+vec3(.141,.083,.058)*fresnel;
		bounce+=vec3(.185,.165,.145)*pow(max(0.,1.-abs(r.x+r.z*.23-.562)),21.);
		spec=.287;
		rough=.349;
	}else if(kind<15.5){
		float fiber=.5+.5*cos(st.x*17.1-st.y*7.2);
		base*=.83+.18*fiber*coverage+.12*fine;
		bounce=base*.18+vec3(.08,.123,.134)*fresnel;
		rough=.67;
		spec=.193;
	}else if(kind<16.5){
		vec2 grip=vec2(st.x+st.y*.48,st.y-st.x*.48)*.42;
		grip.x+=.5*mod(floor(grip.y),2.);
		float grooves=smoothstep(.169,.353,length(fract(grip)-.5));
		base*=.91+.197*coarse+.114*fine+coverage*.147*grooves;
		bounce=base*.113+vec3(.074,.091,.099)*fresnel;
		rough=.51+.073*grooves;
		spec=.251;
	}else if(kind<17.5){
		float sky=1.-smoothstep(.025,.098,abs(r.x-.62+.21*r.y));
		bounce=base*.119+vec3(.148,.168,.149)*(fresnel+.67*sky);
		rough=.21;
		spec=.31;
	}else{
		float radius=length(p.xy-vec2(0.,19.85))*.087;
		float film=pow(max(.0,1.-abs(r.x-r.y*.62+.39+p.x*.019)),12.);
		base*=.77+.33*radius+.14*coarse;
		bounce=vec3(.041,.144,.158)*(.14+.42*radius+film*.64)+base*.112;
		spec=.31;
		rough=.218;
		metal=.312;
	}
	if(contact){
		float d=min(occlude(shell,vec3(19.6,19.1,6.6)),occlude(cover,vec3(19.6,9.1,6.7)));
		float shade=exp(-d*.151);
		base*=1.-vec3(.341,.44,.491)*shade;
		bounce*=1.-.692*shade;
	}
	if(!OUTPUT_IS_SRGB){
		base=pow(max(base,vec3(0.)),vec3(2.2));
		bounce=pow(max(bounce,vec3(0.)),vec3(2.2));
	}
	ALBEDO=base;
	EMISSION=bounce;
	SPECULAR=spec;
	ROUGHNESS=rough;
	METALLIC=metal;
}
"""
var positions:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var attrs:=PackedVector2Array()
var indices:=PackedInt32Array()

static func hand_surface(weighted:bool)->ShaderMaterial:
	if not weighted:return finish().duplicate()
	if not _armature:
		_armature=Shader.new()
		_armature.code=SHADE.replace("shader_type spatial;","shader_type spatial;\n#define ARTICULATED")
	var surface:=ShaderMaterial.new()
	surface.shader=_armature
	return surface

static func finish()->ShaderMaterial:
	if _finish==null:
		var program:=Shader.new()
		program.code=SHADE
		_finish=ShaderMaterial.new()
		_finish.shader=program
	return _finish

# Store only immutable meshes and local transforms, never live scene nodes
# or animation state. A switch of graphics tier drops the old set. The
# left glove reappears after two hard cuts and both floor reflections use
# the same geometry as the foreground lighter.
static var _tier:=-1
static var _moulds:={}

static func _snapshot(parent:Node3D)->Array:
	var children:=[]
	for child in parent.get_children():
		if child is MeshInstance3D:
			children.append([child.name,child.transform,child.mesh,child.cast_shadow])
		elif child is Node3D:
			children.append([child.name,child.transform,_snapshot(child)])
	return children

static func _restore(parent:Node3D,rows:Array,links:Dictionary)->void:
	for item in rows:
		if item.size()==4:
			var mesh:=MeshInstance3D.new()
			mesh.name=item[0]
			mesh.transform=item[1]
			mesh.mesh=item[2]
			mesh.cast_shadow=item[3]
			parent.add_child(mesh)
		else:
			var bone:=Node3D.new()
			bone.name=item[0]
			bone.transform=item[1]
			parent.add_child(bone)
			links[String(bone.name)]=bone
			_restore(bone,item[2],links)

static func reuse(id:String,tier:int,parent:Node3D)->Dictionary:
	if _tier!=tier:
		_tier=tier
		_moulds.clear()
	var links:={}
	if _moulds.has(id):_restore(parent,_moulds[id],links)
	return links

static func retain(id:String,parent:Node3D)->void:
	_moulds[id]=_snapshot(parent)

func flush(parent:Node3D, tag:String="Details", shadows:bool=true)->MeshInstance3D:
	if positions.is_empty():return null
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=positions
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=attrs
	data[Mesh.ARRAY_INDEX]=indices
	var newmesh:=ArrayMesh.new()
	newmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	newmesh.surface_set_material(0,finish())
	var result:=MeshInstance3D.new()
	result.mesh=newmesh
	result.name=tag
	if not shadows:result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	positions=PackedVector3Array()
	normals=PackedVector3Array()
	colors=PackedColorArray()
	attrs=PackedVector2Array()
	indices=PackedInt32Array()
	return result

func v(p:Vector3,n:Vector3,c:Color,m:int)->int:
	var j:=positions.size()
	positions.append(p*.001)
	normals.append(n)
	colors.append(c)
	attrs.append(Vector2(m,0))
	return j

func face(a:int,b:int,d:int)->void:
	indices.append(a)
	indices.append(b)
	indices.append(d)

func tri(a:Vector3,b:Vector3,d:Vector3,c:Color,m:int=0)->void:
	var n:=(b-a).cross(d-a).normalized()
	if n.length_squared()<.71:return
	face(v(a,n,c,m),v(d,n,c,m),v(b,n,c,m))

func quad(a:Vector3,b:Vector3,d:Vector3,e:Vector3,c:Color,m:int=0)->void:
	var n:=(b-a).cross(d-a).normalized()
	if n.length_squared()<.71:n=(d-a).cross(e-a).normalized()
	if n.length_squared()<.71:return
	var start:=v(a,n,c,m)
	face(start,v(d,n,c,m),v(b,n,c,m))
	face(start,v(e,n,c,m),start+1)

func stripe(a:Vector3,b:Vector3,w:float,c:Color,m:int=0,n:Vector3=Z)->void:
	var across:=n.cross(b-a).normalized()*(.5*w)
	quad(a+across,a-across,b-across,b+across,c,m)

func ring(mid:Vector3,r:float,w:float,c:Color,m:int=0,n:Vector3=Z,count:int=48,s:float=0.,e:float=TAU)->void:
	var u:=axis(n)
	var v1:=n.cross(u)
	var a0:=u*cos(s)+v1*sin(s)
	for k in count:
		var f:=lerpf(s,e,float(k+1)/count)
		var a1:=u*cos(f)+v1*sin(f)
		quad(mid+a0*(r-w),mid+a0*r,mid+a1*r,mid+a1*(r-w),c,m)
		a0=a1

func axis(dir:Vector3)->Vector3:
	return (Y if absf(dir.dot(Y))<.91 else X).cross(dir).normalized()

func bar(a:Vector3,b:Vector3,r:float,c:Color,m:int=0,count:int=10,other:float=-1.,caps:bool=true)->void:
	var dir:=(b-a).normalized()
	if dir.length_squared()<.7:return
	var u:=axis(dir)
	var v1:=dir.cross(u)
	var radius:=r if other<0. else other
	var lean:=(r-radius)/a.distance_to(b)
	var start:=positions.size()
	for k in count:
		var t:=TAU*float(k)/count
		var d:=u*cos(t)+v1*sin(t)
		var n:=(d+dir*lean).normalized()
		var i:=v(a+d*r,n,c,m)
		v(b+d*radius,n,c,m)
		var j:=start+2*((k+1)%count)
		face(i,i+1,j)
		face(i+1,j+1,j)
	if caps:
		disk(a,r,c,m,-dir,count)
		disk(b,radius,c,m,dir,count)

func disk(center:Vector3,r:float,c:Color,m:int=0,n:Vector3=Z,count:int=32,ratio:float=1.)->void:
	if r<.001:return
	var u:=axis(n)
	var v1:=n.cross(u)
	var mi:=v(center,n,c,m)
	for j in count:
		var f:=TAU*j/count
		var i:=v(center+(u*cos(f)+v1*sin(f)*ratio)*r,n,c,m)
		face(mi,mi+1+(j+1)%count,i)

func egg(mid:Vector3,size:Vector3,c:Color,m:int=0,count:int=12,rings:int=8,b:Basis=Basis.IDENTITY)->void:
	var i0:=positions.size()
	for i in range(rings+1):
		var f:=PI*i/rings
		var s:=sin(f)
		var ct:=cos(f)
		for j in count:
			var t:=TAU*j/count
			var d:=Vector3(s*cos(t),ct,s*sin(t))
			var k:=v(mid+b*(d*size),b*(d/size).normalized(),c,m)
			if i==rings:continue
			var q:=i0+i*count+(j+1)%count
			if i!=0:face(k,k+count,q)
			if i!=rings-1:face(k+count,q+count,q)

# Rounded solid with a true surface bevel in xyz. Patches share tangential
# normals with the faces. 'size' is the full width, height and depth.
func block(at:Vector3,size:Vector3,c:Color,m:int=0,bevel:float=0.,b:Basis=Basis.IDENTITY,steps:int=2)->void:
	var h:=size*.5
	var r:=minf(bevel,.99*minf(h.x,minf(h.y,h.z)))
	var core:=h-Vector3.ONE*r
	for i in 3:
		var j:=(i+1)%3
		var k:=(i+2)%3
		for signum in [-1.,1.]:
			var o:=O
			o[i]=h[i]*float(signum)
			var sx:=O
			sx[j]=core[j]
			var sy:=O
			sy[k]=core[k]*float(signum)
			quad(at+b*(o-sx-sy),at+b*(o+sx-sy),at+b*(o+sx+sy),at+b*(o-sx+sy),c,m)
		if r<.001:continue
		for aa in [-1.,1.]:
			for bb in [-1.,1.]:
				var start:=positions.size()
				for n in range(steps+1):
					var theta:=.5*PI*n/steps
					var normal:=O
					normal[j]=float(aa)*cos(theta)
					normal[k]=float(bb)*sin(theta)
					var p:=O
					p[j]=float(aa)*core[j]
					p[k]=float(bb)*core[k]
					p+=normal*r
					var extend:=O
					extend[i]=core[i]
					var now:=v(at+b*(p-extend),b*normal,c,m)
					v(at+b*(p+extend),b*normal,c,m)
					if n>0:
						if float(aa)*float(bb)>0.:
							face(now-2,now-1,now)
							face(now-1,now+1,now)
						else:
							face(now-2,now,now-1)
							face(now-1,now,now+1)
	if r<.001:return
	for aa in [-1.,1.]:
		for bb in [-1.,1.]:
			for cc in [-1.,1.]:
				var corner:=core*Vector3(aa,bb,cc)
				var start:=positions.size()
				for i in range(steps+1):
					var f:=.5*PI*i/steps
					for j in range(steps+1):
						var t:=.5*PI*j/steps
						var n:=Vector3(float(aa)*cos(t)*cos(f),float(bb)*sin(f),float(cc)*sin(t)*cos(f))
						var q:=v(at+b*(corner+n*r),b*n,c,m)
						if i==0 or j==0:continue
						var d:=steps+1
						if float(aa)*float(bb)*float(cc)>0.:
							face(q-d-1,q,q-d)
							if i<steps:face(q-d-1,q-1,q)
						else:
							face(q-d-1,q-d,q)
							if i<steps:face(q-d-1,q,q-1)

# Tapered anatomical cross sections along Y, with smoothed gradients.
# Each station is [center:Vector3, radius_x, radius_z, Color, material].
func sweep(stations:Array,count:int=16,boxiness:float=.92)->void:
	var first:=positions.size()
	for i in stations.size():
		var section:Array=stations[i]
		var start:=positions.size()
		for j in count:
			var t:=TAU*j/count
			var h:=cos(t)
			var a:=sin(t)
			var p:Vector3=section[0]+Vector3(section[1]*signf(h)*pow(absf(h),boxiness),0,section[2]*signf(a)*pow(absf(a),boxiness))
			v(p,Y,section[3],section[4])
			if i>0:
				var x:=start+j
				var y:=start+(j+1)%count
				face(x-count,y-count,x)
				face(y-count,y,x)
	for i in stations.size():
		for j in count:
			var q:=first+i*count
			var dx:=positions[q+(j+1)%count]-positions[q+posmod(j-1,count)]
			var dy:=positions[first+mini(i+1,stations.size()-1)*count+j]-positions[first+maxi(i-1,0)*count+j]
			normals[q+j]=dy.cross(dx).normalized()
	for i in [0,stations.size()-1]:
		var p:Vector3=stations[i][0]
		for j in count:
			var a:=first+int(i)*count+j
			var b:=first+int(i)*count+((j+1)%count)
			if int(i)==0:tri(p,positions[a]*1000.,positions[b]*1000.,stations[i][3],stations[i][4])
			else:tri(p,positions[b]*1000.,positions[a]*1000.,stations[i][3],stations[i][4])
