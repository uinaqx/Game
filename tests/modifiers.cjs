// Compare the values described in the jade and tide menus with the actual
// drop and block events. Keep character, skill cost and distances constant.
module.exports=async p=>{
 console.log(await p.evaluate(()=>{
  const results=[];
  const exact=(name,actual,expected)=>{
   if(actual!==expected)throw Error(name+' expected '+expected+', got '+actual);
   results.push([name,actual])
  };
  function drop(name,expected){
   const health=B.hp,fire=P.fire;
   P.q=100;startRain();collapse();collapse();
   exact(name,health-B.hp,expected);
   exact(name+' energy',P.q,0);
   exact(name+' moonlight',P.fire,fire);
   endRain()
  }
  standard=true;openKing();stopVoice();
  quest.cleared=[8,30,47];quest.testaments=['rollcall'];
  for(const [jades,hp,hurt,expected] of [
   [[],110,false,396],[[11],110,false,535],[[11],110,true,396],
   [[7],43,true,523],[[7],44,true,396],[[2,11],110,false,535],
   [[7,11],43,false,Math.round(396*1.32*1.35)]
  ]){
   quest.jades=jades;duel=false;zone=13;
   P.pos=plus(centre(13),[0,0,3.1]);prepareFoe();tour(.01);
   P.hp=hp;P.wounded=hurt;
   drop('jades '+jades+' @'+hp+(hurt?' wounded':''),expected)
  }
  toMenu();
  for(const tier of [true,false]){
   standard=tier;beginSea(0,true);takePassage(0);
   B.damage=40;B.unblock=false;
   for(const curse of [0,2])for(const alloy of [false,true]){
    expedition.current.curse=curse;bonus=alloy?['alloy']:[];
    P.hp=P.maxhp;P.inv=0;act(P,'guard',1);P.t=.83;P.guardTime=.6;
    enemyHit(true);
    const full=40*(tier?1.26:.567)*(curse===2?1.25:1);
    exact('tier '+tier+' curse '+curse+' alloy '+alloy,P.maxhp-P.hp,Math.round(full*(alloy?.1:.3)))
   }
   seaExit()
  }
  standard=true;beginSea(0,true);
  for(const [hp,expected] of [[58,574],[59,396]]){
   expedition.turn=2;mode='sail';takePassage(0);
   bonus=['broken'];P.hp=hp;
   drop('crescent @'+hp,expected)
  }
  return {checked:results.length,values:results.filter(([label])=>!/(energy|moonlight)$/.test(label))}
 }))
}
