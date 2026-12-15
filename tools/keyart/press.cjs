// This runs inside the local QA renderer, using its WebGL drawing surface directly.
// Work in an oversampled scratch plate. Typography stays in vector outlines until draw().
module.exports=async function press({kind,w,h,svg,paper,ink,mini=false}){
 const titleOnly=kind==='logo',hero=kind==='hero',tall=w<h;
 const ss=titleOnly?2:canvas.width/w;
 const sx=w*ss,sy=h*ss;
 const random=(()=>{let u=0xeb2f3d;return ()=>((u=Math.imul(214013,u)+2531011>>>0)/4294967296)})();
 const surface=(wid=sx,hei=sy)=>{const c=document.createElement('canvas');c.width=wid;c.height=hei;return c};
 const makePlate=(wid=sx,hei=sy)=>{const g=surface(wid,hei).getContext('2d',{alpha:true});g.imageSmoothingEnabled=true;g.imageSmoothingQuality='high';return g};
 const load=async url=>{const image=new Image();image.src=url;await image.decode();return image};
 const g=makePlate();
 const image=async str=>await load('data:image/svg+xml,'+encodeURIComponent(str));
 const gradient=(g,x,y,x2,y2,tones)=>{
  const m=g.createLinearGradient(x,y,x2,y2);
  for(const [f,c] of tones)m.addColorStop(f,c);
  return m
 };
 const blend=(fn,ctx,mode,alpha=1)=>{
  ctx.save();ctx.globalAlpha=alpha;ctx.globalCompositeOperation=mode;fn(ctx);ctx.restore()
 };
 const texture=(src,ctx,scale=1)=>{
  ctx.save();ctx.scale(scale,scale);
  ctx.fillStyle=ctx.createPattern(src,'repeat');ctx.fillRect(0,0,sx/scale,sy/scale);ctx.restore()
 };
 function wake(ctx,x,y,k,opacity=1,depth=1){
  // Original carving. Turning a strand over the crest breaks it into thin, irregular foam.
  const R=[0,13,25,37,48,59,71,84,96];ctx.save();ctx.translate(x,y);ctx.scale(k,Math.abs(k));ctx.globalAlpha*=opacity;
  ctx.lineCap='round';ctx.lineJoin='round';ctx.lineWidth=1.32;
  for(const n of R){
   const q=n/100;
   ctx.beginPath();ctx.moveTo(-42+n,114);
   ctx.bezierCurveTo(62*q,92,13+68*q,16+34*q,77+19*q,8+55*q);
   ctx.stroke()
  }
  const path=(d,fill=false)=>{
   const v=new Path2D(d);
   if(fill)ctx.fill(v);else ctx.stroke(v)
  };
  path('M-49 116 C 5 106 14 15 71 5 Q 123 -4 136 34 Q 124 24 122 33 Q 120 37 115 36 Q 112 31 115 27 Q 116 22 109 23 Q 103 24 101 19 Q 90 16 87 23 Q 79 22 74 33 Q 68 46 76 52 C 67 52 62 47 59 40 C 55 54 70 64 71 71 Q 54 64 54 60 L 55 76 Q 49 63 46 56 Q 49 94 67 102 Q 45 100 39 66 C 36 88 18 106 -5 114 Q 25 97 24 75 Q 16 99 -49 116Z',true);
  path('M75 29Q98 12 103 31C108 46 90 44 92 36L98 36Q96 30 89 35Q80 40 85 49C73 48 77 31 81 29',true);
  path('M133 41q-18-7-16 7q3 10 11 1M102 54q14-2 8-10M54 15q-29 9-40 44M67 1Q44 3 29 23M129 20q9-5 16 5');
  for(let i=0;i<45*depth;i++){
   const xx=21+random()*127,yy=-.15*(xx-91)+(xx-91)**2*.006+random()**2*28-18,r=.29+random()**2*1.6;
   ctx.beginPath();ctx.arc(xx,yy,r,0,Math.PI*2);ctx.fill()
  }
  ctx.restore()
 }
 function cloud(ctx,x,y,k){
  ctx.save();ctx.translate(x,y);ctx.scale(k,k);ctx.lineCap='round';ctx.lineWidth=1.73;
  const lines=['M-28 50h94q18 0 18-8t-12-7q-11 1-5 7M-22 40h76q7-15 19-12q11-32 32-19q20 3 15 19q-5 11-15 7q-6-3-1-7q2-3 7 0M96 19q-4 20 11 21q13 0 19-9q10-3 15 7h67M83 49h137M114 44h53M133 29q-7-8-10-8M82 31q4 12 11 13M24 30h26M132 57h103M110 63h40M160 64h6'];
  lines.forEach(d=>ctx.stroke(new Path2D(d)));
  ctx.restore()
 }
 function leaves(ctx,positions){
  for(let [x,y,r,s] of positions){
   ctx.save();ctx.translate(sx*x,sy*y);ctx.rotate(r);ctx.scale(s,s*.69);
   ctx.fillStyle='#a92c17';ctx.strokeStyle='#752014';ctx.lineWidth=.01;
   const p=new Path2D('M-.65 .04Q-.41 .015-.34 .01L-.5-.27-.18-.19-.24-.54.09-.31.17-.45.57-.13.93 .03.56 .18.43 .36.13 .26-.15 .55-.17 .23-.51 .33-.36 .09Z');
   ctx.fill(p);ctx.stroke(p);ctx.fillStyle='#dc6626';ctx.fill(new Path2D('M-.39 .05-.15 .36-.15 .17.06 .25.04 .17.35 .19.9 .03Z'));
   ctx.strokeStyle='#ffc767';ctx.lineWidth=.024;ctx.beginPath();ctx.moveTo(-.79,.077);ctx.lineTo(.41,.027);ctx.stroke();ctx.restore()
  }
 }
 function horizontal(pap){
  const wash=makePlate();texture(pap,wash,sy/578);
  blend(c=>{
   c.fillStyle=gradient(c,.09*sx,0,.523*sx,.015*sy,[[0,'#f3ce8421'],[.6,'#fff1bd50'],[1,'#cc974324']]);
   c.fillRect(0,0,sx,sy)
  },wash,'source-atop');
  const anchor=mini?.524:.54;
  const fade=gradient(wash,0,0,sx*anchor,.047*sy,[[0,'#000f'],[.39,'#000e'],[.6,'#000c'],[.76,'#0009'],[.86,'#0004'],[1,'#0000']]);
  wash.globalCompositeOperation='destination-in';wash.fillStyle=fade;wash.fillRect(0,0,sx,sy);
  g.drawImage(wash.canvas,0,0);
  const L=sx/(mini?1860:1480);
  g.save();g.fillStyle=g.strokeStyle='#78502b';
  wake(g,-55*L,sy-210*L,2.16*L,.32,1.7);
  wake(g,320*L,sy-134*L,-1.4*L,.22);
  wake(g,315*L,sy-77*L,1.07*L,.21);
  wake(g,530*L,sy-62*L,-.81*L,.18);
  g.strokeStyle='#a67834';g.globalAlpha=.51;
  cloud(g,-.032*sx,.057*sy,L*1.06);cloud(g,.302*sx,.1*sy,-.86*L);
  g.restore();
  if(!mini)leaves(g,[[.334,.16,.73,.012*sx],[.049,.222,-.46,.009*sx],[.387,.79,.387,.013*sx],[.976,.318,.435,.015*sx],[.815,.074,-.435,.009*sx]])
 }
 function vertical(coal){
  // An ink wash rises from the lower margin to carry the pale title, like a night tide.
  const wash=makePlate();
  texture(coal,wash,sy/602);
  const y0=sy*(kind==='library'?.535:.486);
  const fade=gradient(wash,0,y0,.048*sx,sy,[[0,'#0000'],[.13,'#0002'],[.28,'#0008'],[.47,'#000d'],[.831,'#000f'],[1,'#000f']]);
  wash.globalCompositeOperation='destination-in';wash.fillStyle=fade;wash.fillRect(0,0,sx,sy);
  g.drawImage(wash.canvas,0,0);
  const s=sx/760;g.save();g.strokeStyle=g.fillStyle='#d4a869';
  wake(g,-116*s,sy-246*s,2.6*s,.42,1.5);
  wake(g,200*s,sy-78*s,-1.44*s,.31);
  wake(g,sx+63*s,sy-170*s,-1.69*s,.39);
  wake(g,sx-128*s,sy-78*s,-.984*s,.32);
  g.globalAlpha=.46;
  cloud(g,-47*s,.893*sy,.527*s);
  cloud(g,sx+36*s,.816*sy,-.611*s);
  g.restore();
  leaves(g,[[.098,.129,.68,.038*sx],[.732,.059,-.38,.025*sx],[.218,.487,.621,.035*sx],[.944,.319,.335,.029*sx],[.803,.558,-.61,.032*sx]]);
 }
 if(!titleOnly)g.drawImage(canvas,0,0);
 if(!hero){
  const mark=await image(svg);
  if(titleOnly){g.drawImage(mark,0,0,sx,sy)}
  else if(tall){
   const coal=await load(ink);
   vertical(coal);
   const tw=(kind==='library'?.798:.736)*sx,th=tw*9/16;
   const tx=(sx-tw)*.5,ty=sy-th-sy*.053;
   g.drawImage(mark,tx,ty,tw,th);
  }else{
   const pap=await load(paper);
   horizontal(pap);
   const tw=(mini?.445:kind==='header'?.415:.421)*sx,th=tw*9/16;
   const tx=mini?.003*sx:.018*sx,ty=sy*(mini?.464:.469)-.5*th;
   g.drawImage(mark,tx,ty,tw,th)
  }
 }
 const dst=makePlate(w,h);dst.drawImage(g.canvas,0,0,w,h);
 return dst.canvas.toDataURL('image/png').split(',')[1]
}
