// Test the Q/RT gauge through normal combat input, including fractional
// progress loaded from the old (0..100) voyage save format.
const {withStandardPad}=require('./pad-travel.cjs');
module.exports=async page=>{
 const totals=await page.evaluate(()=>{
  const ok=(x,msg)=>{if(!x)throw Error(msg+' '+JSON.stringify([mode,P.act,P.type,P.t,P.st,P.q,queue?.type,P.stance,!!rain,B.act,B.hp]))};
  const close=(a,b)=>abs(a-b)<1e-7;
  const run=(t,h=1/120)=>{for(let i=0;i<Math.ceil(t/h);i++)tick(h)};
  const setup=(q,st=0,stance=0)=>{
   quest=hunt=drill=expedition=null;mode='play';bonus=[];standard=true;streak=0;
   stats={hits:0,parries:0,ripostes:0,dodges:0};spawn(0);opening=0;
   B.hp=B.ghost=B.maxhp=20000;B.wait=100;B.pos=[0,0,-.9];P.pos=[0,0,1.35];
   P.q=q;P.st=st;P.stance=stance;P.fire=42;P.stDelay=20;
   pose(P,false);pose(B,false);cameraStep(0,true)
  };
  let checks=0;
  for(const [energy,segments] of [[0,0],[33,0],[100/3-1e-5,0],[100/3,1],[50.25,1],[66.66,1],[200/3,2],[99.99,2],[100,3]]){
   for(const stance of [0,1])for(const stamina of [0,69.99,100]){
    setup(energy,stamina,stance);
    updateBattleHUD();
    ok(qSegments()===segments&&$('finNumber').textContent===segments+' / 3','gauge display');
    ok($('finisher').classList.contains('full')===(segments===3),'full marker');
    push('ultimate');
    if(segments===3){
     ok(P.act==='rain'&&!!rain&&P.q===0,'full must take precedence');
     push('ultimate');run(4.1);
     ok(!rain&&stats.finals===1&&P.q===0&&B.maxhp-B.hp===396,'one finisher')
    }else if(segments){
     ok(P.type==='surge'&&P.special&&close(P.q,energy-100/3),'exact fractional debit');
     for(let n=0;n<4;n++)push('ultimate');
     run(1.96);
     ok(P.act==='idle'&&stats.hits===3&&B.maxhp-B.hp===199,'one three-hit special');
     ok(close(P.q,energy-100/3)&&qSegments()===segments-1,'no free energy or double spend')
    }else{
     ok(!rain&&P.act==='idle'&&P.q===energy&&noticeT>0&&notice.includes('一段'),'no segment')
    }
    ok(P.st===stamina&&P.stance===stance,'no stamina cost or implicit swap');checks++
   }
  }
  for(const hz of [60,100,120,144]){
   const h=1/hz;
   setup(200/3);
   push('ultimate');run(1.54,h);push('ultimate');
   ok(queue?.type==='special'&&close(P.q,100/3),'reserve through recovery');
   run(2.3,h);ok(stats.hits===6&&P.q===0&&P.act==='idle','two consecutive segments');
   setup(50);push('roll');run(.46,h);push('ultimate');
   ok(queue?.type==='special'&&P.q===50,'reserve through roll');
   push('guard');run(.75,h);ok(!queue&&P.q===50&&!stats.hits,'cancelled before launch');
   setup(50);push('ultimate');run(.45,h);push('guard');run(2,h);
   ok(stats.hits===1&&close(P.q,50-100/3),'no refund after launch, no phantom hit');
   setup(50);push('ultimate');push('stance');run(1.99,h);
   ok(P.stance===1&&stats.hits===3,'queued swap after paid move');
   setup(50,100);push('light');run(.028,h);push('stance');run(.204,h);
   ok(P.stance===1&&P.link,'early swap after contact');
   setup(50,100);push('light');push('stance');run(.02,h);
   ok(P.stance===1&&P.type==='dot','same-frame attack retained');
   checks+=7
  }
  for(const energy of [100/3,100]){
   setup(energy);act(B,'change');push('ultimate');
   ok(!rain&&P.act==='idle'&&P.q===energy,'phase change holds charge');
   setup(energy);mode='pause';push('ultimate');ok(!rain&&P.q===energy,'pause holds charge');
   setup(energy);B.hp=0;push('ultimate');ok(!rain&&P.q===energy,'dead target holds charge');
   checks+=3
  }
  const saved=readValue(seaKey);
  try{
   toMenu();beginSea(1,true);expedition.energy=85.125;expedition.stance=1;
   seaExit();resumeSea();takePassage(0);
   ok(P.q===85.125&&P.stance===1,'legacy voyage load');
   push('ultimate');ok(P.type==='surge'&&close(P.q,85.125-100/3),'fractional voyage use');
   seaExit()
  }finally{writeValue(seaKey,saved)}
  startStudy(-1);ok(qSegments()===1,'practice starts with a segment');
  push('ultimate');ok(P.type==='surge'&&!rain,'practice special');
  run(2);ok(qSegments()>=1,'practice replenishes');
  chargeQ(100);push('ultimate');ok(!!rain&&P.q===0,'practice can also finish');
  endRain(true);leaveStudy();toMenu();
  return {checks,legacy:true,practice:true}
 });
 console.log('Q segments',totals);
 await withStandardPad(page,async()=>{
  await page.evaluate(()=>{
   const {tap,poll,check}=padQA;
   startHunt(0);opening=0;P.q=85;P.st=0;B.wait=10;const prior=P.stance;
   tap(13);check(P.stance!==prior&&P.q===85,'D-pad swap');
   poll(7);poll(7);poll(7);poll();
   check(P.type==='surge'&&abs(P.q-(85-100/3))<1e-7&&P.st===0,'RT single debit');
   tap(4);P.q=100;tap(7);
   check(!!rain&&P.q===0,'RT full meter');
   endRain(true);huntReturn();toMenu()
  })
 });
 console.log('Controller stance and Q action passed')
};
