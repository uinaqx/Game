// A fixed input sequence with GPU synchronization at the ends of each batch.
module.exports=async p=>{
 await p.evaluate(()=>window.requestAnimationFrame=()=>1);
 await p.waitForTimeout(130);
 const results=await p.evaluate(()=>{
    openKing();guideT=enterTime=0;elapsed=1.3;
    const pix=new Uint8Array(4);
    function batch(n) {
      const t=performance.now();
      for(let i=0;i<n;i++){tick(1/60);render()}
      gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pix);
      if(gl.isContextLost()||gl.getError())throw Error('GL');
      return +((performance.now()-t)/n).toFixed(2);
    }
    let rows=[];
    for(let level of typeof beamLevel==='undefined'?[-1]:[0,2]){
      if(level>=0)beamLevel=level;
      for(let detail of [1,0,2]) {
        quality=detail; elapsed=1.3; batch(4);
        rows.push([level,W,H,batch(16),batch(20),batch(19)])
      }
    }
    return rows
 });
 console.log(results)
};
