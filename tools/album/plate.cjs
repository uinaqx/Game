// The player, light, courier bridge and cloth all come from the game renderer.
// Use a square viewport only after starting the normal desktop QA page.
const fs = require('node:fs'), path = require('node:path');
const rig = require('../keyart/scene.cjs');
const camera = { x:.747, y:.596, v:1.697, turnTo:2.356, roll:-.052,
  pitch:.204, fov:.411, time:3.2, yaw:.153, beam:2, scale:1 };
module.exports = async (p) => {
  const size = +(process.env.PLATE_SIZE||2160);
  if(!process.env.CAPTURES || size<720)throw Error('Set CAPTURES and PLATE_SIZE');
  await p.setViewportSize({width:size,height:size});
  await rig(p);
  const bytes=await p.evaluate(spec=>{
    composeCover(spec);
    return canvas.toDataURL('image/png').split(',')[1];
  },camera);
  fs.writeFileSync(path.join(process.env.CAPTURES,'plate.png'),Buffer.from(bytes,'base64'));
  console.log('WebGL plate',size,size);
};
