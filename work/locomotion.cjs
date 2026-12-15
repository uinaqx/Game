// Sample the game at three physics timesteps. Measure an actual toe in world space.
module.exports=async p=>{
 const results=await p.evaluate(()=>{
  window.requestAnimationFrame=()=>1;
  const ok=(v,m)=>{if(!v)throw Error(m)},data=[];
  for(let rate of [100,120,240]){
   openKing();P.pos=[4.56,6,143];P.yaw=freeYaw=0;keys={KeyW:true};
   let previous={},n=0,maxSpeed=0,samples=0,air=0,support=0,drift=0,lowest=1,oldY=0;
   for(let i=0;i<rate*2;i++){
    tick(1/rate);if(i<.55*rate)continue;
    let m=P.mats;ok(Object.values(m).every(M=>M.every(Number.isFinite)),'invalid matrix');
    let height=m.body[13];
    if(oldY)maxSpeed=Math.max(maxSpeed,rate*Math.abs(oldY-height));
    oldY=height;
    let standing=0;
    for(let k of ['R','L']){
     let toe=xf(m['foot'+k],0,-.077,-.196),heel=xf(m['foot'+k],0,-.077,.086);
     let h=Math.min(toe[1],heel[1])-P.pos[1];
     if(h<.008)standing++;
     lowest=Math.min(lowest,h);
     const phase=(P.gait+(k==='L'?.5:0))%1;
     if(phase>.021&&phase<.17){
      ok(Math.abs(toe[1]-6)<.004,'missed contact');
      if(previous[k]){drift+=hypot(...sub(toe,previous[k]));samples++}
      previous[k]=toe
     }else previous[k]=null;
    }
    n++;if(!standing)air++;if(standing===1)support++
   }
   ok(Math.abs(143-P.pos[2]-17.34)<.002,'speed changed');
   ok(maxSpeed<2.75&&lowest>-.004&&air/n>.24&&support/n>.25,'missing flight or ground '+[maxSpeed,lowest,air/n,support/n]);
   ok(samples>20&&rate*drift/samples<.035,'plant drift '+[rate*drift/samples,samples]);
   keys={};for(let j=0;j<rate*.5;j++)tick(1/rate);
   ok(P.drive<.005,'did not settle');
   data.push({rate,stance:support/n,flight:air/n,stanceDriftPerSecond:rate*drift/samples,lowest});
  }
  openKing();keys={KeyW:true};
  for(let key of ['KeyW','KeyA','KeyS','KeyD']){
   keys={[key]:true};for(let i=0;i<42;i++)tick(.01);
   ok(P.mats.blade.every(Number.isFinite),'turn');render();ok(!gl.getError(),'render')
  }
  push('guard');ok(guardLive(),'instant guard');push('roll');ok(P.act==='roll','instant roll');
  return data
 });console.log(results)
}
