// Validate every course, medals and controls at widescreen and 4:3 desktop sizes.
module.exports=async p=>{
 const original=p.viewportSize();
 await p.evaluate(()=>page('courier'));
 const issues=[];
 for(const [width,height] of [[640,360],[960,540],[1280,720],[1920,1080],[1024,768],[2560,1080]]){
  await p.setViewportSize({width,height});
  const errors=await p.evaluate(()=>{
   const issues=[];
   function inspect(section){
    const box=$('sheet');
    const over=[box.scrollWidth-box.clientWidth,box.scrollHeight-box.clientHeight];
    if(over.some(v=>v>1))issues.push([section,over]);
    const buttons=Array.from(box.querySelectorAll('button'));
    if(buttons.some(b=>b.scrollWidth>b.clientWidth+1||b.scrollHeight>b.clientHeight+1))issues.push([section,'button']);
   }
   if(mode!=='courier')FlightPost.list();
   inspect('board');
   for(const r of FlightPost.manifest()){
    FlightPost.brief(r.i);inspect('brief-'+r.i);
    if(r.i===0||r.i===6||r.i===9){
     FlightPost.begin(true);FlightPost.pause();inspect('pause-'+r.i);
     FlightPost.resume();FlightPost.advance(180);inspect('failed-'+r.i)
    }
   }
   FlightPost.list();
   return issues
  });
  if(errors.length)issues.push([width,height,...errors])
 }
 console.log('courier layout',JSON.stringify(issues));
 await p.setViewportSize(original);
 await p.evaluate(()=>FlightPost.leave());
 if(issues.length)throw Error('courier clipping');
}
