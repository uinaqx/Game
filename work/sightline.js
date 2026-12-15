// The camera boom is a presentation transform, separate from the actor and the
// camera used for movement. A pinched boom is never fed back into cameraStep.
const openSight=(()=>{
 // Share one collision mesh across all instances of each physical obstacle.
 // Keep the space inside arches, between pillars and under branches open.
 const solids=new Set(('camp shrineGate maple bamboo inkPine arch moonDoor sconce votive grave cenotaph arcade harborPost chapel regalia press riddleBell stacks treasure mirrorTable scroll fossil redShop tideShop lotus rail buttress nacre redFan iceFan crystal kiln banner loft deckTower').split(' '));
 const landGrid=new Map(),arena=[],cellSize=14;
 const cell=(x,z)=>Math.floor(x/cellSize)+8192*Math.floor(z/cellSize);
 let owner=null,pinch=0,hold=0,lift=0,previousYaw=0,previousX=0,previousY=0,previousZ=0;
 // Fixed runs keep neighbouring triangles of one wall, branch or post together.
 // Each record stores the origin and its two edge vectors. The source blob can
 // be collected immediately after the normal GPU upload.
 function readSolid(data,id){
  const mesh=meshes[id];
  if(!mesh)return null;
  const end=(mesh.start+mesh.n)*20,triangles=[],bounds=[];
  const ring=id==='world'||id==='trees';
  let inner2=Infinity;
  let lx,ly,lz,hx,hy,hz;
  function finish(){
   bounds.push(lx,ly,lz,hx,hy,hz,triangles.length);
   lx=ly=lz=Infinity;hx=hy=hz=-Infinity
  }
  lx=ly=lz=Infinity;hx=hy=hz=-Infinity;
  for(let i=mesh.start*20;i<end;i+=60){
   const material=data.getUint8(i+19);
   if(material===4||material===5||material>=7)continue; // wind, textiles, leaves
   const y=data.getFloat32(i+4,true),b=data.getFloat32(i+24,true),f=data.getFloat32(i+44,true);
   if(max(y,b,f)<.18||min(y,b,f)>(ring?4.75:8.5))continue;
   const x=data.getFloat32(i,true),a=data.getFloat32(i+20,true),e=data.getFloat32(i+40,true);
   const z=data.getFloat32(i+8,true),c=data.getFloat32(i+28,true),g=data.getFloat32(i+48,true);
   if(ring&&(min(x,a,e)>18||max(x,a,e)<-18||min(z,c,g)>18||max(z,c,g)<-18))continue;
   const u=a-x,v=b-y,w=c-z,j=e-x,k=f-y,l=g-z;
   const nx=v*l-w*k,ny=w*j-u*l,nz=u*k-v*j;
   if(nx*nx+ny*ny+nz*nz<.00001)continue; // tiny carving / metal trim
   // A segment within this conservative interior radius cannot hit a face.
   if(ring){
    const vx=max(min(x,a,e),-max(x,a,e),0),vz=max(min(z,c,g),-max(z,c,g),0);
    inner2=min(inner2,vx*vx+vz*vz)
   }
   triangles.push(x,y,z,u,v,w,j,k,l);
   lx=min(lx,x,a,e);ly=min(ly,y,b,f);lz=min(lz,z,c,g);
   hx=max(hx,x,a,e);hy=max(hy,y,b,f);hz=max(hz,z,c,g);
   if(triangles.length%144===0)finish()
  }
  if(triangles.length%144)finish();
  return triangles.length?{points:new Float32Array(triangles),bounds:new Float32Array(bounds),inner2}:null
 }
 function add(item,box){
  // Each query starts in the player's cell. Pad by the longest ordinary boom;
  // a very long scripted shot will have its own camera and never call this.
  const loX=Math.floor((box[0]-box[3]-9)/cellSize),hiX=Math.floor((box[0]+box[3]+9)/cellSize);
  const loZ=Math.floor((box[2]-box[5]-9)/cellSize),hiZ=Math.floor((box[2]+box[5]+9)/cellSize);
  for(let x=loX;x<=hiX;x++)for(let z=loZ;z<=hiZ;z++){
   const key=x+8192*z;
   let bucket=landGrid.get(key);
   if(!bucket){bucket={solids:[],decks:[],floors:[]};landGrid.set(key,bucket)}
   if(item.mesh)bucket.solids.push(item);
   else if(item.v)bucket.decks.push(item);
   else bucket.floors.push(item)
  }
 }
 function init(bytes){
  const data=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength),models=new Map();
  landGrid.clear();arena.length=0;owner=null;
  for(const obj of scenery){
   const {id,box,T}=obj;
   if(!solids.has(id)||!box)continue;
   if(!models.has(id))models.set(id,readSolid(data,id));
   const mesh=models.get(id);if(!mesh)continue;
   const inv=1/(T[5]*T[5]);
   add({obj,mesh,c:T[0]*inv,s:T[8]*inv,y:1/T[5]},box)
  }
  for(const land of lands)add(land,[land[0],land[1],land[2],land[3],0,land[3]]);
  for(const road of roads){
   const {a,b,lo,hi,v}=road;
   add(road,[a[0]+v[0]*(lo+hi)*.5,0,a[2]+v[2]*(lo+hi)*.5,
    abs(v[0])*(hi-lo)*.5+5,0,abs(v[2])*(hi-lo)*.5+5])
  }
  for(const id of ['world','trees']){
   const mesh=readSolid(data,id);
   if(mesh)arena.push(mesh)
  }
 }
 // Double-sided ray against bounded triangle runs in model space. Both ends
 // are in the same affine space, so t is also the fraction of the world boom.
 function cast(mesh,x,y,z,dx,dy,dz,limit){
  const {bounds:b,points:v}=mesh;
  const x1=x+dx*limit,y1=y+dy*limit,z1=z+dz*limit;
  const lx=min(x,x1),ly=min(y,y1),lz=min(z,z1),hx=max(x,x1),hy=max(y,y1),hz=max(z,z1);
  for(let i=0;i<b.length;i+=7){
   if(b[i]>hx||b[i+3]<lx||b[i+1]>hy||b[i+4]<ly||b[i+2]>hz||b[i+5]<lz)continue;
   for(let n=i?b[i-1]:0;n<b[i+6];n+=9){
    const ax=v[n+3],ay=v[n+4],az=v[n+5],bx=v[n+6],by=v[n+7],bz=v[n+8];
    const hx=dy*bz-dz*by,hy=dz*bx-dx*bz,hz=dx*by-dy*bx;
    const det=ax*hx+ay*hy+az*hz;
    if(abs(det)<1e-9)continue;
    const sx=x-v[n],sy=y-v[n+1],sz=z-v[n+2];
    const u=(sx*hx+sy*hy+sz*hz)/det;
    if(u<0||u>1)continue;
    const qx=sy*az-sz*ay,qy=sz*ax-sx*az,qz=sx*ay-sy*ax;
    const t=(dx*qx+dy*qy+dz*qz)/det;
    if(t<0||t>1-u)continue;
    const r=(bx*qx+by*qy+bz*qz)/det;
    if(r>.005&&r<limit)limit=r
   }
  }
  return limit
 }
 function probe(group,x,y,z,dx,dy,dz){
  let best=1;
  if(!quest){
   const reach2=max(x*x+z*z,(x+dx)*(x+dx)+(z+dz)*(z+dz));
   for(const mesh of arena)if(reach2>=mesh.inner2)best=cast(mesh,x,y,z,dx,dy,dz,best);
   return best
  }
  if(!group)return best;
  const lx=min(x,x+dx),hx=max(x,x+dx),ly=min(y,y+dy),hy=max(y,y+dy),lz=min(z,z+dz),hz=max(z,z+dz);
  for(const item of group.solids){
   const obj=item.obj,b=obj.box;
   if(b[0]+b[3]<lx||b[0]-b[3]>hx||b[2]+b[5]<lz||b[2]-b[5]>hz||b[1]+b[4]<ly||b[1]-b[4]>hy)continue;
   if(obj.id==='treasure'&&quest.taken.some(i=>rangeXZ(loot(i),obj.p)<1))continue;
   const u=x-obj.p[0],w=z-obj.p[2],c=item.c,s=item.s;
   best=cast(item.mesh,c*u-s*w,(y-obj.p[1])*item.y,s*u+c*w,c*dx-s*dz,dy*item.y,s*dx+c*dz,best)
  }
  return best
 }
 // Ramps have no single island height. Test the actual deck at the optical
 // centre and on the boom. Don't mistake a higher crossing for the road under
 // the player. The extra lip ahead of the railing prevents a last-frame pop.
 function clearance(group,x,y,z,dx,dy,dz){
  let raise=0,nearest=10;
  if(!group)return raise;
  for(const road of group.decks){
   const {a,b,v,lo,hi}=road,u=x-a[0],w=z-a[2],s=u*v[0]+w*v[2],side=w*v[0]-u*v[2];
   if(s<lo-9||s>hi+9||abs(side)>13)continue;
   const start=mix(a[1],b[1],clamp((s-lo)/(hi-lo)));
   if(abs(start-y+1.24)>1.68)continue;
   const slope=dx*v[0]+dz*v[2],cross=dz*v[0]-dx*v[2];
   // The former cutaway tested against a constant island Y. On the lower
   // half that erased the road itself. On the upper half it kept even the
   // post touching the lens. The fragment plane uses the same clamped ramp
   // as worldStep, evaluated relative to the eye for precision.
   const score=abs(side)+max(0,lo-s,s-hi)+abs(start-y+1.24)*2;
   if((road.i===zone||road.j===zone)&&score<nearest&&abs(side)<5.2){
    const gradient=(b[1]-a[1])/(hi-lo);
    camera.ramp=[v[0]*gradient,v[2]*gradient,a[1]+(s+slope-lo)*gradient,zone===road.i?b[1]:a[1]];
    nearest=score
   }
   for(let k=1;k>.35;k-=.2){
    const along=s+slope*k,across=abs(side+cross*k);
    if(along<lo-3||along>hi+3||across>5.13)continue;
    const height=mix(a[1],b[1],clamp((along-lo)/(hi-lo)));
    const edge=smooth((across-2.72)/.96);
    // Along the boom only the line of sight needs clearance. Treating each
    // sample as the full camera housing amplifies a small side movement by
    // 1/k and bobs the camera every time a post enters at an angle.
    const rim=.14+(.41+.63*edge)*k*k;
    const deck=height+rim-2.4*smooth(across-4.13)-max(0,lo-along-.71,along-hi-.71)*.83;
    raise=max(raise,(deck-y-dy*k)/k)
   }
  }
  for(const floor of group.floors){
   if(abs(floor[1]-y+1.24)>5.8)continue;
   const u=x+dx-floor[0],v=z+dz-floor[2],r=floor[3]+.6;
   // Start lifting before touching the rim. A hard radius switch otherwise
   // jumps by more than a metre on a diagonal approach to the upper landing.
   if(u*u+v*v<(r+6)**2){
    const skirt=max(0,sqrt(u*u+v*v)-r);
    raise=max(raise,floor[1]+.52-y-dy-skirt*.87)
   }
  }
  return clamp(raise,0,6)
 }
 function solve(dt){
  if(mode!=='play'||rain||closing||!P||P.portrait||P.special||(P.kata||camRig.active)&&shakes>0||P.act==='strike'&&P.type==='deluge'){
   owner=null;return
  }
  const x=P.pos[0],y=P.pos[1]+1.24,z=P.pos[2];
  const eye=camera.p,dx=eye[0]-x,dy=eye[1]-y,dz=eye[2]-z;
  const forward=dx*sin(camera.yaw)+dz*cos(camera.yaw);
  const span=hypot(dx,dz);
  if(span<2.35||span>8.65||forward<span*.63){owner=null;return}
  const fresh=owner!==P||dt<=0||abs(turn(previousYaw,camera.yaw))>1.12||
   abs(previousX-x)+abs(previousY-y)+abs(previousZ-z)>2.15;
  owner=P;previousX=x;previousY=y;previousZ=z;previousYaw=camera.yaw;
  const group=quest?landGrid.get(cell(x,z)):null;
  // Do not follow the head's idle bob or its attack animation. Two shoulder
  // feelers soften the leading edge of a pillar entering the line of sight.
  const step=clamp(dt,0,.1);
  const sx=dz*.26/span,sz=-dx*.26/span;
  const centre=probe(group,x,y,z,dx,dy,dz);
  const crown=probe(group,x,y+.43,z,dx,dy-.43,dz);
  const left=probe(group,x-sx,y+.09,z-sz,dx,dy,dz);
  const right=probe(group,x+sx,y+.09,z+sz,dx,dy,dz);
  const near=min(centre,crown);
  const floorDist=roaming()?2.92:3.18;
  // At touching distance, the existing foreground cutaway keeps the face
  // visible. Never push the camera inside the cape to chase a post.
  const compression=t=>t>=1?0:min(max(0,span-floorDist),(1-t)*span+.21);
  const wanted=max(compression(near),compression(left)*.53,compression(right)*.53);
  if(fresh){pinch=wanted;hold=0;lift=0}
  if(wanted>pinch){
   pinch=mix(pinch,wanted,1-exp(-step*19));hold=.062;
  }else if((hold-=step)<=0)pinch=mix(pinch,wanted,1-exp(-step*6));
  if(pinch<.001)pinch=0;
  const k=1-clamp(pinch,0,max(0,span-floorDist))/span;
  const h=clearance(group,x,y,z,dx*k,dy*k,dz*k);
  // Hard floor safety beats lag. Only the last quarter metre of the entry
  // and the return to the regular view use the spring.
  if(fresh)lift=h;
  else lift=max(h-.24,mix(lift,h,1-exp(-step*(h>lift?25:8))));
  if(lift<.001)lift=0;
  if(k===1&&!lift)return;
  // Preserve shoulder offset and screen-space aim as the eye changes height.
  // A slight widening restores room for the character's feet and the foe.
  camera.p=[x+dx*k,y+dy*k+lift,z+dz*k];
  camera.pitch+=atan2(dy,forward)-atan2(dy*k+lift,forward*k)-.107*(1-k);
  camera.fov*=1+.52*(1-k)
 }
 solve.init=init;return solve
})();
