module.exports=async p=>console.log(await p.evaluate(()=>{
 let calls=0,tri=0,old=gl.drawArrays.bind(gl),instances=0,oldi=gl.drawArraysInstanced.bind(gl),hist={};
 const inv=Object.fromEntries(Object.entries(meshes).map(([k,v])=>[v.start+'_'+v.n,k]));
 function log(n,i,k){tri+=i*n/3;if(k)hist[k]=(hist[k]||0)+i*n/3}
 gl.drawArrays=(m,l,n)=>{if(m===gl.TRIANGLES)log(n,1,inv[l+'_'+n]);calls++;old(m,l,n)};
 gl.drawArraysInstanced=(m,l,n,i)=>{if(m===gl.TRIANGLES)log(n,i,inv[l+'_'+n]);instances+=i;calls++;oldi(m,l,n,i)};
 const data=[];
 function check(label){
  gl.finish();let start=performance.now(),u=new Uint8Array(4);
  render();gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,u);
  data.push({label,W,H,calls,instances,tri,ms:Math.round(performance.now()-start),big:Object.entries(hist).sort((a,b)=>b[1]-a[1]).slice(0,6)});
  calls=tri=instances=0;hist={}
 }
 check('menu');check('menu warm');openKing();check('cape');arrive(16);check('port');arrive(31);check('whale');startHunt(5);check('fox');return JSON.stringify(data)
}))
