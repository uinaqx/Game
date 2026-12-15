module.exports=async(p,shot)=>{
 await p.evaluate(()=>{window.requestAnimationFrame=()=>1});await p.waitForTimeout(100);
 await p.evaluate(()=>{openKing();quality=1;resize();document.querySelectorAll('body>*:not(canvas)').forEach(e=>{e.style.visibility='hidden'})});
 const take=async(name,js)=>{await p.evaluate(j=>{eval(j);render();if(gl.getError())throw Error('GL')},js);await shot(name)};
 await p.evaluate(()=>{window.setcam=(o,target,f=.531)=>{let v=sub(target,o);camera={p:o,yaw:atan2(-v[0],-v[2]),pitch:atan2(v[1],hypot(v[0],v[2])),roll:0,fov:f}}});
 for(let i=0;i<4;i++)await take('sky'+i,'mode="panorama";surveyT='+(i*8+3)+';skyView(0)');
 await take('sky4','mode="play";arrive(2);freeYaw=.64;cameraStep(0,true)');
 await take('sky5','arrive(6);freeYaw=-.63;cameraStep(0,true)');
 await take('sky6','arrive(1);setcam([1,11,109],[-29,9,88],.498)');
 await take('sky7','arrive(0);elapsed=8;setcam([5,10.6,129],[18,25,83],.401)');
 await take('sky8','arrive(0);elapsed=14;setcam([.02,7.56,130],[0,10,82],.557)');
 await take('sky9','arrive(3);setcam([-123,24,-36],[-165,23,-65],.481)');
 let r=await p.evaluate(()=>{
  let near=[],dt=1,IDS=['inkPine','gallery','votive','shrineGate','moonShrine','bellRock'];
  for(let {id,p,T} of scenery){
   if(!IDS.includes(id)||id==='shrineGate')continue;
   let scale=hypot(T[0],T[1],T[2]);
   let dd=1e4, sample=id==='gallery'?24:0;
   for(let k=-sample;k<=sample;k+=1){
    let pos=xf(T,k,0,0);
    for(let {a,v,lo,hi} of roads){
     let u=clamp(dot(sub(pos,a),v),lo,hi);dd=min(dd,rangeXZ(pos,plus(a,mul(v,u))))
    }
   }
   if(dd<3+scale*({inkPine:.56,votive:.45,gallery:3,moonShrine:6.5,bellRock:3.6}[id]||1))near.push([id,p,dd])
  }
  return {near:near.slice(0,7),count:near.length,newMeshes:IDS.map(k=>[k,meshes[k].n/3,scenery.filter(x=>x.id===k).length]),size:scenery.length};
 });console.log(JSON.stringify(r));
}
