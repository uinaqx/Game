// The city on the whale is a single rigid saddle. Only its fins and tail flex.
function drawInkSea(depth,mir){
 if(depth&&!beamLevel)return;
 let realmMap=landscape(),t=elapsed,low=quality===0||mir<0||depth;
 function visible(x,z,d,r,alt=0){
  let dx=x-camera.p[0],dz=z-camera.p[2];
  if(depth){
   const o=xf(lightM,x,alt,z);
   return Math.abs(o[0])<=1+r/23.5&&Math.abs(o[1])<=1+r/23.5;
  }
  return dx*dx+dz*dz<d*d&&dx*camF[0]+dz*camF[2]>-r;
 }
 let x=19+12*cos(t*.142+.763),y=20.4+.891*sin(t*1.235),z=realmMap?86+4*sin(t*.17): -61;
 if(visible(x,z,316,23,y)){
  f1('skyBeast',1);
  drawMesh(lightweight||low&&(!realmMap||depth||mir<0||rangeXZ([x,y,z],camera.p)>118)?'distant_leviathan':'leviathan',chain(move(x,y,z),ry(.25+.21*sin(.38*t)),rz(.063*sin(1.03*t)-.04),scale(1.12)));
  f1('skyBeast',0)
 }
 if(realmMap){
  if(!depth&&mir>0){if(waterDepth()>.3)drawShoal(t,visible);else drawCranes(t,visible)}
  return
 }
 let items=[[-34,14,-59,.92],[57,22,1,.82],[-51,11,39,.77]];
 for(let [x,y,z,s] of items){
  if(!visible(x,z,mir<0?105:247,32,y))continue;
  let h=y+sin(t*.424+x)*.611;
  drawMesh(low?'distant_moonShrine':'moonShrine',chain(move(x,h,z),ry(x*.23),scale(s)));
  for(let j=0;j<3;j++){
   let a=j*2.15+x;
   drawMesh(low?'distant_bellRock':'bellRock',chain(move(x+cos(a)*(10+5*j),h-7+j*4+1.05*sin(t*.79+a),z+sin(a)*14),ry(a),scale(.621+j*.31)))
  }
 }
}
function drawCranes(t,visible){
 // Motions on long ellipses, with each bird banking independently in the turn.
 for(let [x0,y0,z0,phase] of [[0,14,110,.11],[-98,32,-53,4],[107,18,-16,1.77],[17,43,-164,.34]]){
  if(!visible(x0,z0,132,48))continue;
  for(let i=0;i<(lightweight?4:9);i++){
   let side=i%2?-1:1,h=Math.ceil(i/2),a=t*.236+phase-.077*h-.026*sin(t+i*1.73);
   let rxLength=38+h*side*1.091,rzLength=22+h*side*1.321;
   let x=x0+rxLength*cos(a),z=z0+rzLength*sin(a),y=y0+2.11*sin(2*a+.1*i)+.276*h+.381*sin(t*2+i);
   if(!visible(x,z,122,2))continue;
   let bank=-.173-.128*sin(t+phase+.87*i),yaw=atan2(rxLength*sin(a),-rzLength*cos(a));
   f1('wingBeat',1.+.72*sin(4.91*t+2.043*i+.173*sin(i+t*.19)));
   drawMesh('crane',chain(move(x,y,z),ry(yaw),rx(.12*cos(2*a)),rz(bank),scale(.794+.163*cos(i))))
  }
 }
 f1('wingBeat',0)
}
