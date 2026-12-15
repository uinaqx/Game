// Optional COURIER_GATES=[[route, gate index, metres to gate, race ghost]].
// A gate index of -1 samples the final handover at the given age in seconds.
module.exports=async (p,shot)=>{
 await p.evaluate(()=>page('courier'));
 const scenes=JSON.parse(process.env.COURIER_GATES||'[[0,0,9],[3,2,10],[6,5,12]]');
 for(const [route,gate,distance,ghost=false] of scenes){
  console.log(await p.evaluate(([route,gate,distance,ghost])=>{
   function steer(d,boost){
    const q=courier;
    for(let i=0;i<6800&&q.s<d&&!q.done;i++){
     const g=q.r.gates[q.step]?.targets.at(-1);
     const [x,y]=g?FlightPost.target(g,q.t):[0,0];
     const dx=x-q.x-.054*q.vx,dy=y-q.y-.054*q.vy;
     keys={KeyA:dx<-.13,KeyD:dx>.13,KeyW:dy>.13,KeyS:dy<-.13,ShiftLeft:boost};
     FlightPost.advance(1/60)
    }
    keys={}
   }
   FlightPost.brief(route);FlightPost.begin();
   if(ghost){steer(courier.r.length,true);FlightPost.begin()}
   const q=courier;
   steer(gate<0?q.r.length:q.r.gates[gate].s-distance,!ghost);
   if(gate<0){courierFrame(0);FlightPost.advance(.16);courierFrame(0);FlightPost.advance(distance-.16)}
   courierFrame(0);
   if(fxcount>=fxdata.length||!fxdata.subarray(0,fxcount).every(Number.isFinite))throw Error('invalid particles');
   if(ghost&&!ghosts.length)throw Error('missing ghost');
   return [q.r.name,q.step,q.t,q.s,P.pos,zone,q.hidden.size,q.visible.length,fxcount]
  },[route,gate,distance,ghost]));
  await shot('courier-gate-'+route+'-'+gate+(ghost?'-ghost':''));
 }
 await p.evaluate(()=>FlightPost.leave());
}
