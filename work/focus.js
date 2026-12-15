// Geometry-based navigation follows what the player sees, even on a two-column shelf
// or the irregular grid of a light puzzle. Tab is always the linear fallback.
let lastNavigation=0;
const navCodes={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowDown:[0,1],ArrowUp:[0,-1],KeyA:[-1,0],KeyD:[1,0],KeyS:[0,1],KeyW:[0,-1]};
const navPad={12:'ArrowUp',13:'ArrowDown',14:'ArrowLeft',15:'ArrowRight',20:'ArrowUp',21:'ArrowDown',22:'ArrowLeft',23:'ArrowRight'};
function stepSelection(delta){
 for(let i=1;i<=opts.length;i++){
  const j=(selected+delta*i+opts.length)%opts.length,el=opts[j];
  if(el.disabled||el.hidden)continue;
  const b=el.getBoundingClientRect();
  if(b.width&&b.height){select(j);return}
 }
}
function moveSelection(code){
 const vector=navCodes[code];
 if(!vector||!opts.length||!opts[selected])return;
 const [dx,dy]=vector;
 const rect=el=>{const b=el.getBoundingClientRect();return [b.x+b.width*.5,b.y+b.height*.5,b.width,b.height]};
 const [x,y,w,h]=rect(opts[selected]);
 let next=-1,cost=Infinity;
 for(let i=0;i<opts.length;i++){
  if(i===selected||opts[i].disabled)continue;
  const [a,b,width,height]=rect(opts[i]);
  if(!width||!height)continue;
  let proj=(a-x)*dx+(b-y)*dy;
  if(proj<3)continue;
  const perpendicular=abs((a-x)*dy-(b-y)*dx);
  // Prefer controls in the same row or column, with a little tolerance for text metrics.
  const slack=dx?.43*(h+height):.38*(w+width);
  const off=max(0,perpendicular-slack);
  if(off>max(40,proj*1.27))continue;
  const price=proj+.413*perpendicular+off*2.4+off*off/proj;
  if(price<cost){next=i;cost=price}
 }
 if(next>=0)select(next);else stepSelection(dx+dy)
}
function navRepeat(event){
 if(!event.repeat)return false;
 if(capturingCode||!opts.length||!navCodes[event.code]||['play','photo','courierRace','panorama'].includes(mode))return true;
 const now=performance.now();
 if(now-lastNavigation<123)return true;
 lastNavigation=now;return false
}
