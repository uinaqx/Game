// Mesh simplification is offline. The near camera and all actors keep the Blender source.
// Reproject a single face colour, flat normal and shader type on each simplified triangle.
import {MeshoptSimplifier as opt} from 'meshoptimizer';
import fs from 'node:fs';
import {gzipSync,gunzipSync} from 'node:zlib';
await opt.ready;
const base=new URL('../work/',import.meta.url),desc={},body=[];
let before=0,after=0;
for(const file of ['kingdom','myth','South','Undertow','scene.bin']){
 const buf=gunzipSync(fs.readFileSync(new URL(file+'.gz',base))),len=buf.readUInt32LE(0);
 const head=JSON.parse(buf.subarray(4,4+len));
 let offset=4+len;
 for(const [key,[n,pos,parent]] of Object.entries(head)){
  let bytes=buf.subarray(offset,offset+n*20);
  offset+=20*n;
  if(n<800||key.startsWith('inset')||parent||/^(hero|sentinel|shade|oracle)_/.test(key)||key==='scroll'||key==='crane')continue;
  const coords=new Float32Array(n*3);
  for(let i=0;i<n;i++)for(let j=0;j<3;j++)coords[3*i+j]=bytes.readFloatLE(i*20+j*4);
  const target=3*Math.round(n*(key==='meadow'?.085:key==='world'?.226:key.startsWith('road')?.208:key==='trees'?.105:.162)/3);
  const points=opt.generatePositionRemap(coords,3);
  let [indices]=opt.simplify(points,coords,3,target,.031,['Prune','Permissive']);
  if(indices.length>target*1.8){
   const [coarse]=opt.simplifySloppy(points,coords,3,null,target,.024);
   if(coarse.length>target*.65&&coarse.length<indices.length)indices=coarse
  }
  // Floating paper leaves keep a distributed subset of whole faces to preserve their silhouette.
  if(['meadow','grass'].includes(key)||indices.length<target*.48||indices.length>n*.79){
   const top=[];
   for(let i=0;i<n;i+=3){
    let a=i*3,ab=0,ac=0,bc=0;
    for(let j=0;j<3;j++){
     ab+=(coords[a+j]-coords[a+3+j])**2;ac+=(coords[a+j]-coords[a+6+j])**2;bc+=(coords[a+3+j]-coords[a+6+j])**2
    }
    const area=Math.sqrt(Math.max(0,4*ab*ac-(ab+ac-bc)**2));
    const keep=area*(.22+((Math.imul(i+3,2654435761)>>>0)/4294967296));
    top.push([i,keep])
   }
   top.sort((a,b)=>b[1]-a[1]);
   indices=Uint32Array.from(top.slice(0,target/3).flatMap(([i])=>[i,i+1,i+2]))
  }
  if(!indices.length||indices.length>=n*.87)continue;
  let data=Buffer.alloc(20*indices.length);
  for(let i=0;i<indices.length;i+=3){
   const a=indices[i],b=indices[i+1],c=indices[i+2],u=[],v=[];
   for(let j=0;j<3;j++){
    u.push(coords[b*3+j]-coords[a*3+j]);v.push(coords[c*3+j]-coords[a*3+j])
   }
   const normal=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];
   const length=Math.hypot(...normal)||1;
   const representative=(bytes[20*b+19]===bytes[20*c+19]?b:a);
   for(let j=0;j<3;j++){
    const at=20*(i+j);
    bytes.copy(data,at,20*indices[i+j],20*indices[i+j]+12);
    for(let m=0;m<3;m++)data.writeInt8(Math.round(127*normal[m]/length),at+12+m);
    bytes.copy(data,at+16,20*representative+16,20*representative+20)
   }
  }
  before+=n;after+=indices.length;
  desc['distant_'+key]=[indices.length,pos,parent];body.push(data)
 }
}
const hdr=Buffer.from(JSON.stringify(desc)),size=Buffer.alloc(4);
size.writeUInt32LE(hdr.length);
fs.writeFileSync(new URL('distance.gz',base),gzipSync(Buffer.concat([size,hdr,...body]),{level:8}));
console.log('Proxy meshes',body.length,'triangles',before/3,'->',after/3)
