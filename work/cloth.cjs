// Sample every solver node during normal gameplay, including vertical and lateral acceleration.
module.exports=async(page)=>{
 await page.evaluate(()=>{window.requestAnimationFrame=()=>1});await page.waitForTimeout(70);
 console.log(await page.evaluate(()=>{
  const ok=(b,m)=>{if(!b)throw Error(m)};
  let summary=[];
  for(let hz of [100,120,240]){
   let cycles=0,reversals=0,drop=0,low=2,high=0,rise=2,swing=-2,total=0,peak=0,quiet=0;
   const simulate=(length,ref='')=>{
    for(let j=0;j<Math.round(length*hz);j++){
     tick(1/hz);let s=P.mantle,p=s.p,m=P.mats.cape;
     let tip=(Mantle.H-1)*Mantle.W*3+3*Math.floor(Mantle.W/2);
     for(let n=0;n<p.length;n+=3){
      let x=p[n]-m[12],y=p[n+1]-m[13],z=p[n+2]-m[14];
      let size=x*x+y*y+z*z;
      low=min(low,p[n+1]-P.pos[1]);
      ok(Number.isFinite(size)&&size<2.40,'stretch '+[hz,ref,j,n,size]);
      peak=max(peak,sqrt(size))
     }
     let rel=p[tip+1]-m[13];
     if(ref==='rest'&&j>hz*.28)quiet+=rel,total++;
     if(P.act==='rain')high=max(high,P.flight);
     if(ref==='down')rise=max(rise,rel);
     if(ref==='up')drop=min(drop,rel);
     if(ref==='run')swing=max(swing,rel);
     if(ref==='turn')reversals=max(reversals,abs(s.turn));
     cycles++
    }
    render();ok(gl.getError()===0,'render '+ref)
   };
   openKing();simulate(.58,'rest');keys={KeyW:true};simulate(.5,'run');
   keys={KeyD:true};simulate(.29,'turn');keys={KeyS:true};simulate(.256,'turn');
   keys={};simulate(.32,'brake');push('light');simulate(.184,'slash');
   push('guard');simulate(.212,'guard');keys={KeyW:true};push('roll');simulate(.608,'roll');
   keys={};startHunt(2);opening=0;P.q=Q_SEGMENT;B.wait=40;P.pos=[0,0,2.8];B.pos=[0,0,-1];push('ultimate');
   ok(P.type==='surge','charged art');simulate(.492,'cross');simulate(.458,'up');rise=-2;
   simulate(.353,'down');simulate(.445,'land');
   startHunt(2);opening=0;P.q=100;B.wait=40;P.pos=[0,0,2.8];B.pos=[0,0,-1];push('ultimate');
   simulate(.653,'ascent');simulate(.814,'hover');simulate(.458,'dive');simulate(1.49,'finish');
   takeDamage(8);simulate(.78,'recoil');P.hp=1;P.inv=0;takeDamage(8);simulate(1.4,'death');
   ok(low>=.039&&high>6&&swing-quiet/total>.25&&reversals>.2&&rise-drop>.37,'response '+[low,high,swing,quiet/total,reversals,rise,drop]);
   summary.push({hz,cycles,low,peak,high,drop,rise,quiet:quiet/total,swing})
  }
  return summary
 }))
}
