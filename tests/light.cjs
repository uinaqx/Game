module.exports=async (p,shot)=>{
 await p.evaluate(()=>{quality=2;setQuality();if(beamLevel||quality||!lightweight)throw Error('preset');render()});
 await shot('liteMenu');
 await require('./framecost.cjs')(p);
 await p.evaluate(()=>{openKing();render()});
 await shot('liteCape');
 await p.evaluate(()=>{arrive(25);render()});
 await shot('liteRain');
 await p.evaluate(()=>{startHunt(6);render()});
 await shot('liteBird');
 await p.evaluate(()=>{setBeam(2);if(lightweight)throw Error('regular');render()});
 await shot('restoredShadows')
}
