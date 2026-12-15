// World space position based dynamics. A 15 x 17 panel and two independent
// streamers share the same 17 section drop. Integrate only on simulation time.
// No frame-rate dependent stepping during the shadow pass, reflection or hitstop.
const Mantle=(()=>{
 const W=15,H=17,R=H-1,N=(W+2)*H,F=W*H;
 const links=[],weights=new Float32Array(N),depth=new Float32Array(N);
 const edge=(a,b,length,stiffness)=>{
  let s=stiffness/(weights[a]+weights[b]||1);
  links.push(3*a,3*b,length,s*weights[a],s*weights[b])
 };
 const width=q=>.218+.297*q;
 for(let j=0;j<H;j++){
  let t=j/R,xw=2*width(t)/(W-1);
  for(let i=0;i<W;i++){
   let a=j*W+i;
   depth[a]=t;weights[a]=j?.29+.71*t:0;
   if(i)edge(a-1,a,xw*1.057,.83);
   if(i>1)edge(a-2,a,xw*2,.21);
   if(!j)continue;
   let v=1.216/R;
   edge(a-W,a,v,.99);
   if(j>1)edge(a-2*W,a,2*v,.34);
   let d=sqrt(v*v+xw*xw);
   if(i)edge(a-W-1,a,d,.237);
   if(i<W-1)edge(a-W+1,a,d,.237)
  }
 }
 for(let n=0;n<2;n++)for(let j=0;j<H;j++){
  let a=F+n*H+j;depth[a]=j/R;weights[a]=j?1:0;
  if(j)edge(a-1,a,1.149/R,.998);
  if(j>1)edge(a-2,a,2.276/R,.47)
 }
 const bars=new Float32Array(links);
 function solve(p,rev){
  for(let z=0;z<bars.length;z+=5){
   let i=rev?bars.length-5-z:z,a=bars[i],b=bars[i+1];
   let x=p[b]-p[a],y=p[b+1]-p[a+1],v=p[b+2]-p[a+2];
   let r=sqrt(x*x+y*y+v*v);
   if(r<1e-6)continue;
   let f=1-bars[i+2]/r,fa=f*bars[i+3],fb=f*bars[i+4];
   p[a]+=x*fa;p[a+1]+=y*fa;p[a+2]+=v*fa;
   p[b]-=x*fb;p[b+1]-=y*fb;p[b+2]-=v*fb
  }
 }
 function tether(p){
  // Long-range strain limits avoid propagating acceleration through 16
  // springs one solver iteration at a time during a dive or a rapid cut.
  for(let i=0;i<N;i++)if(weights[i]){
   let strip=i>=F,k=3*i,root=3*(strip?F+(i<F+H?0:H):i%W),prev=k-(strip?3:3*W);
   let step=strip?1.169/R:1.267/R;
   let x=p[k]-p[root],y=p[k+1]-p[root+1],z=p[k+2]-p[root+2];
   let d2=x*x+y*y+z*z,L=step*R*depth[i];
   if(d2>L*L){
    let w=L/sqrt(d2);
    p[k]=p[root]+x*w;p[k+1]=p[root+1]+y*w;p[k+2]=p[root+2]+z*w
   }
   x=p[k]-p[prev];y=p[k+1]-p[prev+1];z=p[k+2]-p[prev+2];
   d2=x*x+y*y+z*z;L=step*1.074;
   if(d2>L*L){
    let w=L/sqrt(d2);
    p[k]=p[prev]+x*w;p[k+1]=p[prev+1]+y*w;p[k+2]=p[prev+2]+z*w
   }
  }
 }
 function fresh(){
  return {p:new Float64Array(N*3),v:new Float64Array(N*3),old:new Float64Array(N*3),
   prev:null,wind:0,lift:0,twirl:0,lateral:0,run:0,kick:0,roll:0,age:0,turn:0,up:0}
 }
 function collide(s,a,roll){
  let p=s.p,base=a.pos[1]+.042;
  // The upper back, hips, legs and moving arm are capsules in the animated pose.
  const capsule=(m,from,to,r)=>{
   let A=xf(m,...from),B=xf(m,...to),[x,y,z]=A,[dx,dy,dz]=sub(B,A);
   let dd=1/max(1e-7,dx*dx+dy*dy+dz*dz);
   for(let k=W*3;k<p.length;k+=3){
    if(!weights[k/3])continue;
    let i=p[k]-x,j=p[k+1]-y,l=p[k+2]-z;
    let t=clamp((i*dx+j*dy+l*dz)*dd);
    i-=t*dx;j-=t*dy;l-=t*dz;
    let r2=i*i+j*j+l*l;
    if(r2>=r*r||r2<1e-10)continue;
    let push=r/sqrt(r2)-1;
    p[k]+=push*i;p[k+1]+=push*j;p[k+2]+=push*l
   }
  };
  let M=a.mats;
  capsule(M.body,[0,-.088,-.027],[0,.32,-.027],.206);
  capsule(M.body,[-.145,-.083,0],[.145,-.083,0],.16);
  for(let d of ['L','R']){
   capsule(M['thigh'+d],[0,-.01,0],[0,-.421,0],.123);
   capsule(M['shin'+d],[0,0,0],[0,-.409,0],.114);
   capsule(M['arm'+d],[0,-.018,0],[0,-.29,0],.109)
  }
  if(a.act==='idle'||roll<.05&&a.act==='guard')capsule(M.blade,[0,0,-.185],[0,0,-1.59],.072);
  if(roll>.035){
   capsule(M.head,[0,0,0],[0,.234,0],.188);
   // The two free ends flare outwards around the folded knees.
   const c=cos(a.rollYaw||0),d=sin(a.rollYaw||0);
   for(let k=F;k<N;k++){
    let j=3*k,side=k<F+H?-1:1;
    let local=side*((p[j]-a.pos[0])*c-(p[j+2]-a.pos[2])*d);
    let inc=max(0,.326-local)*smooth(depth[k]*3)*.73*roll;
    p[j]+=c*inc*side;p[j+2]-=d*inc*side;
    p[j+1]=max(p[j+1],base+.049*roll*smooth(depth[k]*2))
   }
  }
  for(let i=0;i<N;i++)if(weights[i]){
   let k=3*i+1;if(p[k]<base)p[k]=base
  }
 }
 function update(a,dt,hard=false){
  if(!a.mats?.body)return;
  let b=a.mats.body,t=elapsed,m=a.mats.cape;
  let s=a.mantle||(a.mantle=fresh()),p=s.p,v=s.v,o=s.old;
  let head=[m[12],m[13],m[14]],cur=[a.pos[0],b[13],a.pos[2]],prev=s.prev||cur;
  let dx=cur[0]-prev[0],dy=cur[1]-prev[1],dz=cur[2]-prev[2];
  let inv=1/max(dt,.001),speed=hypot(dx,dz)*inv;
  let first=hard||!s.prev||speed>134||abs(dy)>1.05;
  const spin=a.act==='strike',cast=a.act==='rain',roll=a.act==='roll',guard=a.act==='guard',fall=a.act==='dead';
  let yaw=roll?a.rollYaw:atan2(b[8],b[10]);
  // Avoid an instant face flip when the spine goes horizontal.
  if(!roll&&b[5]<.18)yaw=a.yaw;
  if(first){
   s.heading=yaw;s.prevYaw=yaw;dx=dy=dz=0;s.lateral=s.turn=s.up=s.run=s.roll=s.kick=0;
   s.lift=.29;v.fill(0)
  }
  s.prev=cur;s.age+=dt;
  const ease=k=>1-exp(-dt*k);
  let ang=turn(s.prevYaw,yaw);s.prevYaw=yaw;
  let right=cos(yaw),back=sin(yaw),lateral=(dx*right-dz*back)*inv;
  s.heading+=turn(s.heading,yaw)*ease(roll?28:spin?13.5:10);
  s.turn=mix(s.turn,clamp(ang*inv/10,-1,1),ease(16));
  s.lateral=mix(s.lateral,clamp(-lateral*.116,-1,1),ease(13));
  let forward=clamp((-dx*back-dz*right)*inv/8.67);
  s.run=mix(s.run,forward,ease(13));
  let vy=clamp(dy*inv,-18,18);
  s.up=mix(s.up,vy/14,ease(vy<0?17:11));
  s.roll=mix(s.roll,roll?1:0,ease(roll?20:11));
  if(s.up<-.39&&vy>-.5&&cur[1]<a.pos[1]+1.27)s.kick=max(s.kick,.7);
  if(a.mantleKick){s.kick=max(s.kick,a.mantleKick);a.mantleKick=0}
  if(a.act==='hurt'&&s.last!=='hurt')s.kick=.725;
  s.last=a.act;
  s.kick*=exp(-dt*7.1);
  let gust=sin(t*1.69+cur[0]*.04)*.064+.043*sin(t*3.26+cur[2]*.08);
  let drive=.278+gust+.784*s.run+.398*abs(s.lateral)+.173*abs(s.turn);
  if(guard)drive+=.105;if(spin)drive+=.247;if(cast)drive+=.324;if(fall)drive=.94;
  drive+=.78*s.kick-.761*s.up;
  s.lift=mix(s.lift,mix(clamp(drive,.141,1.96),1.309,s.roll),ease(12));
  let zFloor=a.pos[1]+.042;
  
  let accel=clamp(speed,0,15),inert=first?0:clamp(.106+.02*accel,.11,.41);
  let twist=s.turn*.379+s.lateral*.317;
  o.set(p);
  // Targets supply gravity-compensated bending resistance. Constraints handle
  // tension and shear. The hanging edge follows changes considerably later.
  for(let j=0;j<H;j++){
   let q=j/R,low=q*q;
   let ang=s.heading+turn(s.heading,yaw)*(1-q)**2+twist*q;
   let cx=cos(ang),cz=sin(ang),movement=TAU*(a.gait||0)-4.6*q;
   let flap=.067*s.run*sin(movement*2)+.066*sin(4*t-5*q)+.066*s.turn;
   let angle=s.lift+(.26*q-.113)*(1-s.run)+flap*q;
   let dz0=q*1.184*sin(angle),dy0=-q*1.184*cos(angle);
   let sway=q*(.104*sin(t*2.2-q*3)+.26*s.lateral+.113*s.turn-.179*s.run);
   for(let i=0;i<W+2;i++){
    let strip=i>=W,u=strip?(i===W?-1:1):i*2/(W-1)-1;
    let k=3*(strip?F+(i-W)*H+j:j*W+i);
    let fold=(.036+.018*q)*cos(13*u+q*1.38+t*.12)+.014*cos(u*6+q*2.69)-.05*u*u;
    let x=u*(strip?.151:.218),z=(strip?.081:.067)+fold*(strip?.3:1);
    let ax=head[0]+b[0]*x+b[8]*z,ay=max(zFloor,head[1]+b[1]*x+b[9]*z+(strip?.031:0)),az=head[2]+b[2]*x+b[10]*z;
    if(j===0){p[k]=ax;p[k+1]=ay;p[k+2]=az;v[k]=v[k+1]=v[k+2]=0;continue}
    let lateral=u*width(q)+sway+.06*low*s.turn;
    let flow=dz0+fold+.066+low*(.058*cos(3*u-t*3)-u*.092*s.turn);
    let sy=dy0+(s.run*.073*sin(movement+u*2.78)+.072*sin(t*3.78-q*5.44+u*2.1)+.09*s.turn*u)*low;
    if(strip){
     let aa=clamp(angle+.465+.173*sin(t*4-u*2-q*4),.41,1.98);
     lateral=u*(.149+.451*q+.118*s.roll*q)+sway*1.28+.114*low*sin(7.52*t-6*q+u);
     flow=.08+1.014*q*sin(aa);sy=.033-.99*q*cos(aa)+q*.119*sin(6.11*t+2*u-q*8)
    }
    let attach=(1-q)**4,tx=head[0]+cx*lateral+cz*flow,ty=head[1]+sy,tz=head[2]+cx*flow-cz*lateral;
    tx+=attach*(ax-head[0]-x*cx-z*cz);tz+=attach*(az-head[2]-z*cx+x*cz);
    ty+=attach*(ay-head[1]);
    if(strip&&s.roll>.025)ty+=s.roll*q*.18;
    let ground=max(0,zFloor-ty);
    if(ground>0){tx+=cz*ground*.78;tz+=cx*ground*.78;ty=zFloor}
    if(first){p[k]=tx;p[k+1]=ty;p[k+2]=tz;continue}
    let spring=(strip?72:99)+(1-q)**3*240+86*s.roll+28*abs(s.turn),drag=exp(-dt*(strip?6.6:8.21));
    let transfer=1-inert*q*ease(12);
    let rx=p[k]+dx*transfer,ry=p[k+1]+dy*(1-.42*q*ease(15)),rz=p[k+2]+dz*transfer;
    let breeze=(1.39*sin(t*2.43-4*q)+2.34*sin(t*5.125+4*u-6*q)+3*s.turn)*q;
    p[k]=rx+dt*(drag*v[k]+dt*((tx-rx)*spring+breeze*cx));
    p[k+1]=ry+dt*(drag*v[k+1]+dt*((ty-ry)*spring-(strip?7:8.81)+breeze*.55+14*s.kick*q));
    p[k+2]=rz+dt*(drag*v[k+2]+dt*((tz-rz)*spring-breeze*cz))
   }
  }
  for(let j=0;j<4;j++){
   solve(p,j&1);
   if(j===1||j===3){collide(s,a,s.roll);tether(p)}
  }
  if(!first)for(let i=0;i<N;i++)if(weights[i]){
   let k=i*3;
   let x=p[k]-o[k]-dx,y=p[k+1]-o[k+1]-dy,z=p[k+2]-o[k+2]-dz;
   let r=min(inv,6.52/max(1e-8,sqrt(x*x+y*y+z*z)));
   if(p[k+1]<=zFloor+.0003)r*=.59;
   v[k]=x*r;v[k+1]=y*r;v[k+2]=z*r
  }
 }
 let vao,buf,skin,cells,mixers,normal=new Float32Array(3*N);
 function init(bytes){
  let g=meshes.hero_cape;
  skin=new Float32Array(g.n*10);cells=new Int32Array(g.n*4);mixers=new Float32Array(g.n*5);
  let view=new DataView(bytes.buffer,bytes.byteOffset);
  for(let i=0;i<g.n;i++){
   let k=20*(i+g.start),x=view.getFloat32(k,true),y=view.getFloat32(k+4,true),z=view.getFloat32(k+8,true),tail=bytes[k+19]===8;
   let d=clamp(tail?(z-.072)/1.05:-y/1.18),u=clamp(x/(.218+.303*d),-1,1);
   let col=(u*.5+.5)*(W-1),row=d*R,a=min(W-2,Math.floor(col)),b=min(R-1,Math.floor(row));
   let c=tail?F+(x>0?H:0)+b:b*W+a;
   cells.set([c*3,3*(tail?c:c+1),3*(c+(tail?1:W)),3*(c+(tail?1:W+1))],i*4);
   let l=tail?0:col-a,m=row-b;
   let offset=tail?y-.021+.486*d-.037*sin(d*6.8):z-(.065+.298*d+.089*d*d+.025*cos(13*u+d)-.053*u*u);
   mixers.set([(1-l)*(1-m),l*(1-m),(1-l)*m,l*m,offset],i*5);
   for(let j=0;j<4;j++)skin[i*10+6+j]=bytes[k+16+j]
  }
  vao=gpu.createVertexArray();gpu.bindVertexArray(vao);buf=gpu.createBuffer();gpu.bindBuffer(gpu.ARRAY_BUFFER,buf);
  gpu.bufferData(gpu.ARRAY_BUFFER,skin.byteLength,gpu.DYNAMIC_DRAW);
  for(let j=0;j<3;j++){gpu.enableVertexAttribArray(j);gpu.vertexAttribPointer(j,j===2?4:3,gpu.FLOAT,false,40,j*12)}
 }
 function prepare(){
  if(!P.mantle||hypot(P.mantle.prev[0]-P.pos[0],P.mantle.prev[2]-P.pos[2])>1.8)update(P,.008,true);
  let p=P.mantle.p;
  for(let i=0;i<N;i++){
   let c=i%W,r=Math.floor(i/W),strip=i>=F;
   let a=3*(i-(c>0?1:0)),b=3*(i+(c<W-1?1:0));
   let d=strip?3*(i-((i-F)%H?1:0)):3*(i-(r>0?W:0)),e=strip?3*(i+((i-F)%H<R?1:0)):3*(i+(r<R?W:0));
   let X=strip?0:p[b]-p[a],Y=strip?1:p[b+1]-p[a+1],Z=strip?0:p[b+2]-p[a+2];
   let x=p[e]-p[d],y=p[e+1]-p[d+1],z=p[e+2]-p[d+2];
   let l=y*Z-z*Y,m=z*X-x*Z,n=x*Y-y*X;
   let len=1/max(1e-8,sqrt(l*l+m*m+n*n));
   normal[3*i]=l*len;normal[3*i+1]=m*len;normal[3*i+2]=n*len
  }
  for(let i=0,k=0,j=0,m=0;k<skin.length;i++,k+=10,j+=4,m+=5){
   let a=cells[j],b=cells[j+1],c=cells[j+2],d=cells[j+3],u=mixers[m],v=mixers[m+1],w=mixers[m+2],t=mixers[m+3],offset=mixers[m+4];
   for(let h=0;h<3;h++){
    let n=normal[a+h]*u+normal[b+h]*v+normal[c+h]*w+normal[d+h]*t;
    skin[k+3+h]=n;
    let value=p[a+h]*u+p[b+h]*v+p[c+h]*w+p[d+h]*t+(a>=3*F?(h===1?offset:0):n*offset);
    skin[k+h]=h===1?max(P.pos[1]+.039,value):value
   }
  }
  gpu.bindBuffer(gpu.ARRAY_BUFFER,buf);gpu.bufferSubData(gpu.ARRAY_BUFFER,0,skin)
 }
 function draw(){
  gpu.bindVertexArray(vao);matrix('world',move());f1('draped',1);
  gpu.drawArrays(gpu.TRIANGLES,0,meshes.hero_cape.n);
  f1('draped',0);gpu.bindVertexArray(geo)
 }
 return {update,prepare,draw,init,W,H,bars,depth}
})();
