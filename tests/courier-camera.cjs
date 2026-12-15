// Sample the chase camera without submitting thousands of frames to SwiftShader.
// A narrow field of view and full travel on both axes are the most demanding case.
module.exports=async p=>{
 console.log(await p.evaluate(()=>{
  const draw=render,previous=lensAngle;
  const peak=[0,0,0],details=[],was=!!isPad;
  let frames=0;
  try{
   render=()=>{};lensAngle=.83;
   page('courier');
   for(const r of FlightPost.manifest()){
    FlightPost.brief(r.i);FlightPost.begin();
    const q=courier;
    for(let i=0;i<r.length;i+=1.15){
     if(q.done)break;
     keys={KeyD:Math.sin(i*.025)>0,KeyA:Math.sin(i*.025)<=0,KeyS:Math.cos(i*.047)>0,KeyW:Math.cos(i*.047)<=0,ShiftLeft:true};
     FlightPost.advance(.085);
     if(i%7>=1.15)continue;
     courierFrame(0);frames++;
     const {p,yaw,pitch,fov,roll}=camera;
     const f=[-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch)];
     const side=[cos(yaw),0,-sin(yaw)],up=cross(side,f);
     const R=plus(mul(side,cos(roll)),mul(up,sin(roll))),U=sub(mul(up,cos(roll)),mul(side,sin(roll)));
     function probe(pt,k,name){
      const v=sub(pt,p),d=dot(v,f)*fov;
      const value=Math.max(Math.abs(dot(v,U)/d),Math.abs(dot(v,R)/(d*aspect)));
      if(!Number.isFinite(value))throw Error('NaN in flight projection');
      if(value>peak[k]){
       peak[k]=value;details[k]=[r.i,Math.round(q.s),name]
      }
     }
     probe(P.pos,0,'body');
     probe(xf(P.mats.plume3,0,.54,4.4),1,'tail');
     for(const side of ['L','R'])probe(xf(P.mats['fan'+side],side==='R'?4.56:-4.56,3.48,1.48),1,'wing');
     for(const obj of q.visible)if(obj.active&&obj.d>6&&obj.d<14)probe(obj.c,2,'target');
     for(const a of actorList)for(const [part,m] of Object.entries(a.mats))if(!m.every(Number.isFinite))throw Error('NaN '+a.skin+part)
    }
   }
   if(peak[0]>.65||peak[1]>1)throw Error('courier lost '+JSON.stringify({peak,details}));
   return {frames,peak,details}
  }finally{
   keys={};render=draw;lensAngle=previous;usePad(was);FlightPost.leave()
  }
 }))
}
