/** Regression test for the Web Audio sample lifecycle in the shipped engine.
 * Reads the exact patched emitter from a local engine build, with a simulated
 * audio clock, worklet port and destination. No browser timing assumptions.
 * Run: node tests/web_audio.cjs [dist/post.js]
 */
'use strict';
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {join}=require('node:path');
const {runInNewContext}=require('node:vm');
const file=process.argv[2]||join(__dirname,'../dist/post.js');
const js=readFileSync(file,'utf8');
const begin=js.indexOf('class SampleNode{');
const end=js.indexOf('},deleteSampleNode:',begin);
assert.ok(begin>=0&&end>begin);
const samples=new Map();
const ctx={
  currentTime:0,
  createBufferSource:()=>new Source(),
};
let created=0,started=0,stopped=0,deleted=0;
class Source {
  constructor(){created++;this.events=new Set();this.playbackRate={value:1};this.links=new Set();}
  addEventListener(k,fn){assert.equal(k,'ended');this.events.add(fn);}
  removeEventListener(k,fn){assert.equal(k,'ended');this.events.delete(fn);}
  connect(to){this.links.add(to);}
  disconnect(){this.links.clear();}
  start(_,t){assert.equal(this.at,undefined);this.at=t;started++;}
  stop(){stopped++;}
  end(){for(const f of [...this.events])f();}
}
class AudioWorkletNode {
  constructor(){ this.port={postMessage(){}};this.parameters=new Map([['reset',{setValueAtTime(){}}]]); }
  disconnect(){}
}
const bus={},input={};
const audio={
  sampleNodes:new Map(),ctx, audioPositionWorkletPromise:Promise.resolve(),audioPositionWorkletNodes:[],
  Sample:{getSample:id=>samples.get(id)},
  Bus:{getBus:()=>bus},
  SampleNodeBus:{create:()=>({setVolume(){},getInputNode:()=>input,clear(){}})},
  deleteSampleNode(id){assert.ok(this.sampleNodes.delete(id));deleted++;},
};
audio.SampleNode=runInNewContext('('+js.slice(begin,end+1)+')',
  {GodotAudio:audio,AudioWorkletNode,GodotRuntime:{error:err=>{throw err}}});
const eps=(a,b)=>assert.ok(Math.abs(a-b)<1e-6,a+' vs '+b);
async function make(id,loopMode,duration,pitchScale=1){
  const wav={duration};
  samples.set(id,{_audioBuffer:wav,sampleRate:32000,loopMode,loopBegin:0,loopEnd:0});
  const player=audio.SampleNode.create({id,streamObjectId:id,busIndex:0},{start:true,offset:0,playbackRate:1,pitchScale});
  await new Promise(r=>setImmediate(r));
  assert.equal(player._source.buffer,wav);
  assert.equal(player._source.loop,loopMode==='forward');
  eps(player._source.playbackRate.value,pitchScale);
  return player;
}
(async()=>{
  const bed=await make(1,'forward',14.92);
  for(let i=0;i<120;i++)bed.pause(false);
  assert.equal(created,1,'a cut between playing scenes must not duplicate the bed');
  const loud=await make(2,'forward',30);
  const tap=await make(3,'disabled',.57,1.021);
  tap._source.end();
  assert.ok(!audio.sampleNodes.has(3));
  let elapsed=0;
  for(let i=0;i<180;i++){
    const step=.421+i%9*.13;
    ctx.currentTime+=step;
    elapsed+=step;
    const old=[bed._source,loud._source];
    for(const p of [bed,loud]){
      p.pause(true);p.pause(true);
      assert.ok(p.isPaused);
      p._source.end();
      assert.ok(audio.sampleNodes.has(p.id));
    }
    ctx.currentTime+=2.044;
    for(let j=0;j<2;j++){
      const p=[bed,loud][j];
      p.pause(false);p.pause(false);
      assert.equal(old[j].events.size,0);
      assert.equal(old[j].links.size,0);
      old[j].end();
      assert.equal(p._source.links.size,2);
      eps(p._source.at,elapsed%p._source.buffer.duration);
    }
  }
  assert.equal(created,3+360);
  assert.equal(started,created);
  assert.equal(stopped,1+360);
  bed.stop();loud.stop();
  const voice=await make(4,'disabled',2.7,1.12);
  for(let j=1;j<=3;j++){
    ctx.currentTime+=.13;
    voice.pause(true);
    ctx.currentTime+=.4;
    voice.pause(false);
    eps(voice._source.at,.13*j*1.12);
    eps(voice._source.playbackRate.value,1.12);
  }
  voice._source.end();
  assert.equal(audio.sampleNodes.size,0);
  assert.equal(deleted,4);
  console.log('Web Audio OK · 120 cuts, 180 paired pauses, 3 one-shot resumes, all channels retired');
})().catch(e=>{console.error(e);process.exitCode=1});
