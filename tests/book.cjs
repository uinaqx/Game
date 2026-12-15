module.exports=async(p,shot)=>{
 await p.evaluate(()=>{openKing();quest.papers=[0,1,4,6,7,15,18,20,31];quest.seen=[0,1,4,6,7,15,18,20,31];recordings.clear();for(const id of Object.keys(reels))recordings.add(id);openBook()});
 const snap=async name=>{await p.evaluate(()=>Promise.all([...document.querySelectorAll('img')].map(img=>img.decode())));await shot(name)};
 await snap('logbook');
 for(let k of ['screen','medals','album','info','scrolls']){
  await p.evaluate(k=>changeShelf(k),k);
  await snap(k)
 }
 await p.evaluate(()=>openLeaf(0));await snap('paper0');
 await p.evaluate(()=>{closeBook();closeBook();toMenu();page('hunts')});await snap('huntMenu');
 console.log(await p.evaluate(()=>{toMenu();openGallery();projectReel('arrival');endReel();if(mode!=='library')throw Error('mode');closeBook();return [mode,document.images.length]}))
}
