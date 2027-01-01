/* Run with node tests/bridge.cjs. No browser, SDK, server or real storage is used. */
'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { runInNewContext } = require('node:vm');
const source = readFileSync(join(__dirname, '../web/bridge.js'), 'utf8');
const settle = () => new Promise(resolve => setImmediate(resolve));

// Each iframe has its own event queue. Advance deadlines without real sleeps.
function makeClock() {
  let now = 0, counter = 0;
  const timers = new Map();
  return {
    time: () => now,
    setTimeout(fn, delay) {
      timers.set(++counter, { fn, at: now + delay });
      return counter;
    },
    clearTimeout(id) { timers.delete(id); },
    async advance(ms) {
      const end = now + ms;
      await settle();
      for (;;) {
        const first = [...timers].sort((a, b) => a[1].at - b[1].at)[0];
        if (!first || first[1].at > end) break;
        timers.delete(first[0]);
        now = first[1].at;
        first[1].fn();
        await settle();
      }
      now = end;
    }
  };
}

async function openPage(options = {}) {
  const clock = makeClock();
  const events = new EventTarget();
  const css = { ...options.css };
  const storage = options.storage || new Map();
  const fullscreen = [];
  const document = {
    addEventListener: events.addEventListener.bind(events),
    getElementById: id => id === 'game' ? options.canvas : null,
    exitPointerLock() { this.pointerLockElement=null; events.dispatchEvent(new Event('pointerlockchange')); },
    documentElement: {
      style: { setProperty(name, value) { css[name] = value; } },
      async requestFullscreen() { fullscreen.push('open'); }
    },
    async exitFullscreen() { fullscreen.push('exit'); }
  };
  const context = {
    document, Event, navigator: { maxTouchPoints: options.touch ? 5 : 0 }, visualViewport: new EventTarget(),
    innerWidth: 400, innerHeight: 800, matchMedia: () => ({ matches: false }),
    getComputedStyle: () => ({ getPropertyValue: k => css[k] || '0px' }),
    addEventListener: events.addEventListener.bind(events),
    dispatchEvent: events.dispatchEvent.bind(events),
    location: { pathname: options.path || '/toy/local-operation/index.html' },
    localStorage: { getItem: key => storage.get(key), setItem: (key, val) => storage.set(key, val) },
    Date: { now: clock.time }, setTimeout: clock.setTimeout, clearTimeout: clock.clearTimeout,
    toy: options.sdk,
  };
  if (options.denyStorage) {
    Object.defineProperty(context, 'localStorage', { get() { throw Error('access denied'); } });
  }
  context.window = context;
  // Deterministic jitter permits exact lower-bound checks on both retry delays.
  runInNewContext('Math.random = () => 0;\n' + source, context, { filename: 'web/bridge.js' });
  await settle();
  const fire = (name, attributes = {}) => events.dispatchEvent(Object.assign(new Event(name), attributes));
  return { bridge: context.PostOffice, win: context, storage, css, fire, clock, fullscreen };
}

test('A weapon retains aim on mouseup and releases on blur and escape, including a late promise',async()=>{
  let complete;
  const canvas={requestPointerLock(){return new Promise(resolve=>{complete=resolve;});}};
  const page=await openPage({canvas});
  const {bridge,win,fire}=page;
  function grant() {
    win.document.pointerLockElement=canvas;
    complete();
    fire('pointerlockchange');
  }
  for(const type of ['mouseup','blur']){
    bridge.aimMouse(true);
    grant();
    await settle();
    fire(type,{button:2});
    if(type==='mouseup'){assert.equal(win.document.pointerLockElement,canvas);bridge.aimMouse(false);}
    assert.equal(win.document.pointerLockElement,null);
    assert.equal(bridge.aimLost,false);
  }
  bridge.aimMouse(true);
  grant();
  win.document.exitPointerLock();
  assert.equal(bridge.aimLost,true);
  bridge.aimMouse(false);
  assert.equal(bridge.aimLost,false);
  bridge.aimMouse(true);
  bridge.aimMouse(false);
  grant();
  await settle();
  assert.equal(win.document.pointerLockElement,null);
});

test('An armed page retries a denied lock on the next click only while needed', async () => {
  let attempts = 0;
  const canvas = {
    async requestPointerLock() {
      attempts++;
      if (attempts === 1) throw Error('user gesture required');
    }
  };
  const { bridge, win, fire } = await openPage({ canvas });
  fire('mousedown', { button: 0 });
  assert.equal(attempts, 0);
  bridge.aimMouse(true);
  await settle();
  assert.equal(attempts, 1);
  assert.equal(bridge.aimLost, false);
  fire('mousedown', { button: 0 });
  assert.equal(attempts, 2);
  win.document.pointerLockElement = canvas;
  fire('pointerlockchange');
  for (const button of [0, 2]) {
    fire('mousedown', { button });
    fire('mouseup', { button });
    assert.equal(win.document.pointerLockElement, canvas);
    assert.equal(attempts, 2);
  }
  bridge.aimMouse(false);
  fire('mousedown', { button: 2 });
  assert.equal(win.document.pointerLockElement, null);
  assert.equal(attempts, 2);
});

test('Embedded games can aim and release without pointer lock support',async()=>{
  for(const canvas of [{},{requestPointerLock(){throw Error('sandbox');}},
        {requestPointerLock:async()=>{throw Error('locked by parent');}}]){
    const page=await openPage({canvas});
    page.bridge.aimMouse(true);
    page.fire('pointerlockchange');
    await settle();
    assert.equal(page.bridge.aimLost,false);
    page.bridge.aimMouse(false);
  }
});

function mockHost(extra = {}) {
  const db = {};
  const probes = [], calls = [];
  let listener;
  const host = {
    async isSupport(k) { probes.push(k); return true; },
    async getContainerState() {
      calls.push(['snapshot']);
      return { deviceType: 'phone', safeArea: { top: 44, left: 0, right: 14, bottom: 29 } };
    },
    onContainerChange(fn) {
      calls.push(['listen']);
      listener = fn;
      return () => { calls.push(['off']); listener = undefined; };
    },
    async setContainerMode(pref) { calls.push(['expand', pref]); },
    async setCloudStorage(data) { calls.push(['put', data]); Object.assign(db, data); },
    async getCloudStorage(keys) {
      calls.push(['get', keys]);
      return Object.fromEntries(keys.filter(k => k in db).map(k => [k, db[k]]));
    },
    ...extra,
  };
  return {
    sdk: host, probes, calls, db,
    push(state) { listener?.(state); },
    count(action) { return calls.filter(([op]) => op === action).length; }
  };
}
const pending = () => new Promise(() => {});

test('plain browser: CSS safe area, ready event, no host dependency, local saves scoped by slug', async () => {
  const page = await openPage({ css: { '--inset-top': '16px' } });
  const { bridge, clock, storage, fullscreen } = page;
  await clock.advance(6000);
  assert.equal(bridge.safeArea.top, 16);
  assert.equal(bridge.touch, false);
  assert.equal(bridge.cloudReady, false);
  bridge.backup('mock');
  bridge.recover();
  assert.equal(bridge.busy, false);
  let ready = false;
  page.win.addEventListener('post-ready', () => { ready = true; });
  bridge.ready();
  assert.equal(ready, true);
  await bridge.expand();
  page.win.document.fullscreenElement = {};
  await bridge.expand();
  assert.deepEqual(fullscreen, ['open', 'exit']);
  assert.equal(bridge.readLocal(), '');
  const save = '{"step":8,"note":"指挥舱"}';
  assert.equal(bridge.storageKey, 'zero02-v1:/toy/local-operation/');
  assert.equal((await openPage({path:'/toy/local-operation/index.htm'})).bridge.storageKey,bridge.storageKey);
  assert.notEqual((await openPage({path:'/toy/other/'})).bridge.storageKey,bridge.storageKey);
  assert.notEqual((await openPage({path:'/toy/local-operation/solo.html'})).bridge.storageKey,bridge.storageKey);
  assert.equal(bridge.writeLocal(save), true);
  assert.equal(bridge.readLocal(), save);
  assert.equal((await openPage({ storage, path: '/toy/local-operation/' })).bridge.readLocal(), save);
  assert.equal((await openPage({ storage, path: '/toy/other/index.htm' })).bridge.readLocal(), '');
});

test('storage denied or full: report failure and keep the last known good value', async () => {
  const blocked = await openPage({ denyStorage: true });
  assert.equal(blocked.bridge.readLocal(), '');
  assert.equal(blocked.bridge.writeLocal('123'), false);
  const page = await openPage();
  page.bridge.writeLocal('old');
  page.win.localStorage.setItem = () => { throw Error('quota exceeded'); };
  assert.equal(page.bridge.writeLocal('new'), false);
  assert.equal(page.bridge.readLocal(), 'old');
});

test('absent, negative, throwing and rejected ability checks must never invoke gated operations', async () => {
  for (const isSupport of [undefined, () => false, () => { throw Error(); }, async () => { throw Error(); }]) {
    const h = mockHost({ isSupport });
    const page = await openPage(h);
    await page.bridge.expand();
    page.bridge.backup('test');
    page.bridge.recover();
    await settle();
    assert.deepEqual(h.calls, []);
    assert.equal(page.bridge.cloudReady, false);
    assert.deepEqual(page.fullscreen, ['open']);
  }
});

test('a late SDK lays out the whole surface in CSS px and supersedes the fallback insets', async () => {
  const h = mockHost();
  const page = await openPage({ css: { '--inset-top': '18px', '--inset-left': '12px' } });
  const { win, bridge, css, fire } = page;
  win.toy = h.sdk;
  await page.clock.advance(260);
  assert.deepEqual([...h.probes].sort(), ['getCloudStorage','getContainerState','onContainerChange','setCloudStorage','setContainerMode']);
  assert.equal(bridge.touch, true);
  assert.equal(h.count('expand'), 1);
  assert.deepEqual({ ...h.calls.find(([op]) => op === 'expand')[1] }, { orientation: 'landscape', immersive: true });
  assert.equal(bridge.safeArea.top, 44);
  assert.deepEqual([bridge.width,bridge.height],[727,386]);
  assert.deepEqual([bridge.left,bridge.top,bridge.right,bridge.bottom],[0,0,0,0],'no double margins');
  assert.equal(css['--stage-x'],'0px');
  assert.equal(bridge.turned,true);
  assert.equal(css['--stage-y'], '44px');
  win.innerWidth = 800;
  win.innerHeight = 400;
  h.push({ safeArea: { top: 0, left: 48, right: 52, bottom: 20 } });
  assert.equal(bridge.turned,false);
  assert.deepEqual([bridge.width,bridge.height],[700,380]);
  assert.equal(css['--stage-x'],'48px');
  assert.equal(css['--stage-y'],'0px');
  css['--inset-bottom'] = '28px';
  win.visualViewport.dispatchEvent(new Event('resize'));
  assert.equal(bridge.safeArea.bottom,20,'app insets supersede CSS including zero');
  await bridge.expand();
  assert.equal(h.probes.at(-1), 'setContainerMode');
  assert.deepEqual({ ...h.calls.at(-1)[1] }, { orientation: 'landscape', immersive: true });
  fire('pagehide');
  assert.equal(h.count('off'), 1);
  assert.equal(bridge.cloudReady, false);
  fire('pageshow', { persisted: true });
  await settle();
  assert.equal(h.count('listen'), 2);
  assert.equal(bridge.cloudReady, true);
});

test('a stalled cloud capability cannot block safe-area setup', async () => {
  const h = mockHost({ isSupport: name => name === 'setCloudStorage' ? pending() : true });
  const { bridge } = await openPage(h);
  assert.equal(h.count('listen'), 1);
  assert.equal(bridge.safeArea.top, 44);
  assert.equal(bridge.cloudReady, false);
});

test('late container snapshots cannot overwrite a newer live update or resurrect a hidden page', async () => {
  let resolve;
  const h = mockHost({ getContainerState: () => new Promise(r => { resolve = r; }) });
  const page = await openPage(h);
  h.push({ safeArea: { top: 62 } });
  assert.equal(page.bridge.safeArea.top, 62);
  resolve({ safeArea: { top: 25 } });
  await settle();
  assert.equal(page.bridge.safeArea.top, 62);
  page.fire('pagehide');
  page.fire('pageshow', { persisted: true });
  await settle();
  page.fire('pagehide');
  resolve({ safeArea: { top: 5 } });
  await settle();
  assert.equal(page.bridge.cloudReady, false);
  assert.equal(h.count('listen'), h.count('off'));
});

test('cloud save: one batch per action, UTF-8 boundaries, per-key limits, throttle, and shorter overwrites', async () => {
  const h = mockHost();
  const { bridge, clock } = await openPage(h);
  assert.equal(bridge.cloudReady, true);
  assert.equal(h.count('put') + h.count('get'), 0);
  const text = JSON.stringify({ title: '许棠&周恪🎧%/?'.repeat(129), level: 7 });
  bridge.backup(text);
  assert.equal(bridge.cloudState, 'wait');
  assert.equal(bridge.busy, true);
  bridge.backup('ignored');
  bridge.recover();
  await settle();
  assert.equal(bridge.busy, false);
  assert.equal(bridge.cloudState, 'saved');
  assert.equal(h.count('put'), 1);
  assert.equal(h.count('get'), 0);
  assert.ok(+h.db.zero02_size > 1);
  for (const [key, value] of Object.entries(h.db)) {
    assert.match(key, /^zero02_[a-z0-9_]+$/);
    assert.ok(key.length <= 128);
    assert.equal(typeof value, 'string');
    assert.ok(Buffer.byteLength(value) <= 1024);
  }
  await clock.advance(4499);
  bridge.recover();
  assert.equal(bridge.cloudState, 'cool');
  assert.equal(h.count('get'), 0);
  await clock.advance(1);
  bridge.recover();
  await settle();
  assert.equal(bridge.cloudState, 'loaded');
  assert.equal(bridge.cloudValue, text);
  assert.equal(h.count('get'), 1);
  assert.ok(h.calls.at(-1)[1].includes('zero02_size'));
  await clock.advance(4500);
  bridge.backup('short');
  await settle();
  assert.equal(h.db.zero02_size, '1');
  await clock.advance(4500);
  bridge.recover();
  await settle();
  assert.equal(bridge.cloudValue, 'short');
  assert.equal(h.count('put'), 2);
  assert.equal(h.count('get'), 2);
});

test('overflow and partial cloud replies do not corrupt a prior local save', async () => {
  const h = mockHost();
  const { bridge, clock } = await openPage(h);
  bridge.writeLocal('unchanged');
  bridge.backup('x'.repeat(16 * 960 + 1));
  await settle();
  assert.equal(bridge.cloudState, 'offline');
  assert.equal(h.count('put'), 0);
  for (const [reply, state] of [
    [{}, 'none'],
    [{zero02_size: '2', zero02_part_0: 'a'}, 'offline'],
    [{zero02_size: '1', zero02_part_0: '%E0'}, 'offline'],
  ]) {
    Object.assign(h.db, reply);
    await clock.advance(4500);
    bridge.recover();
    await settle();
    assert.equal(bridge.cloudState, state);
    assert.equal(bridge.busy, false);
    assert.equal(bridge.cloudValue, '');
    assert.equal(bridge.readLocal(), 'unchanged');
  }
});

test('307044: delayed exponential backoff, no concurrent calls, success on third attempt', async () => {
  const times = [];
  const h = mockHost({ async setCloudStorage(req) {
    times.push(clock.time());
    if (times.length < 3) throw { code: 307044 };
    Object.assign(h.db, req);
  } });
  const { bridge, clock } = await openPage(h);
  bridge.backup('final');
  await settle();
  assert.equal(bridge.cloudState, 'limit');
  bridge.backup('ignored');
  await clock.advance(1699);
  assert.deepEqual(times, [0]);
  await clock.advance(1);
  assert.deepEqual(times, [0, 1700]);
  await clock.advance(3399);
  assert.equal(times.length, 2);
  assert.equal(bridge.busy, true);
  await clock.advance(1);
  assert.deepEqual(times, [0, 1700, 5100]);
  assert.equal(h.db.zero02_part_0, 'final');
  assert.equal(bridge.cloudState, 'saved');
  assert.equal(bridge.busy, false);
});

test('307044 on reads stops after three attempts, reports the rate limit and releases busy state', async () => {
  let n = 0;
  const h = mockHost({ async getCloudStorage() { n++; throw { code: '307044' }; } });
  const { bridge, clock } = await openPage(h);
  bridge.recover();
  await clock.advance(30000);
  assert.equal(n, 3);
  assert.equal(bridge.cloudState, 'limit');
  assert.equal(bridge.busy, false);
});

test('unavailable, denied, revoked and timed-out reads report offline without retrying', async () => {
  for (const getCloudStorage of [() => { throw Error('denied'); }, async () => { throw { code: 500 }; }, pending]) {
    const h = mockHost({ getCloudStorage });
    const { bridge, clock } = await openPage(h);
    bridge.recover();
    await clock.advance(7001);
    assert.equal(bridge.cloudState, 'offline');
    assert.equal(bridge.busy, false);
    assert.equal(bridge.cloudValue, '');
    h.sdk.isSupport = () => false;
    await clock.advance(4500);
    bridge.backup('discard');
    await settle();
    assert.equal(bridge.cloudState, 'offline');
    assert.equal(h.count('put'), 0);
  }
});

test('cloud requires both methods, while a missing listener still permits a one-off inset read', async () => {
  const h = mockHost({ onContainerChange: undefined, getCloudStorage: undefined });
  const { bridge } = await openPage(h);
  assert.equal(bridge.cloudReady, false);
  assert.equal(bridge.safeArea.top, 44);
  bridge.backup('ignored');
  await settle();
  assert.equal(h.count('put'), 0);
  assert.ok(!h.probes.includes('onContainerChange'));
});

test('a timed-out state query and faulty unsubscribe do not disable live events or the next page', async () => {
  let trigger;
  const first = mockHost({
    getContainerState: pending,
    onContainerChange(fn) { trigger = fn; return () => { throw Error('host closed'); }; }
  });
  const page = await openPage(first);
  await page.clock.advance(2500);
  trigger({ safeAreaInsets: { top: 31, left: -25, right: Infinity } });
  assert.equal(page.bridge.safeArea.top, 31);
  assert.equal(page.bridge.left, 0);
  assert.equal(page.bridge.right, 0);
  page.fire('pagehide');
  const next = mockHost();
  page.win.toy = next.sdk;
  page.fire('pageshow', { persisted: true });
  await settle();
  trigger({ safeArea: { top: 155 } });
  assert.equal(page.bridge.safeArea.top, 44);
  assert.equal(next.count('listen'), 1);
});

test('a pending rate-limit retry cannot write to a different SDK after a page reload', async () => {
  let attempts = 0;
  const old = mockHost({ async setCloudStorage() { attempts++; throw { code: 307044 }; } });
  const page = await openPage(old);
  page.bridge.backup('first page');
  await settle();
  assert.equal(page.bridge.cloudState, 'limit');
  page.fire('pagehide');
  const next = mockHost();
  page.win.toy = next.sdk;
  page.fire('pageshow', { persisted: true });
  await page.clock.advance(7000);
  assert.equal(attempts, 1);
  assert.equal(next.count('put'), 0);
  assert.equal(page.bridge.busy, false);
  assert.equal(page.bridge.cloudState, '');
  page.bridge.backup('second page');
  await settle();
  assert.equal(next.count('put'), 1);
  assert.equal(page.bridge.cloudState, 'saved');
});

test('a late old read cannot replace a current restore, even if the user double-taps', async () => {
  let resolve;
  const page = await openPage(mockHost({ getCloudStorage: () => new Promise(r => { resolve = r; }) }));
  page.bridge.recover();
  await settle();
  page.fire('pagehide');
  const next = mockHost();
  Object.assign(next.db, { zero02_size: '1', zero02_part_0: 'fresh' });
  page.win.toy = next.sdk;
  page.fire('pageshow', { persisted: true });
  await page.clock.advance(4500);
  page.bridge.recover();
  await settle();
  page.bridge.recover();
  resolve({ zero02_size: '1', zero02_part_0: 'stale' });
  await settle();
  assert.equal(next.count('get'), 1);
  assert.equal(page.bridge.cloudState, 'loaded');
  assert.equal(page.bridge.cloudValue, 'fresh');
  assert.equal(page.bridge.busy, false);
});

test('a new episode shares neither local nor cloud saves with the previous project', async () => {
  const h=mockHost();
  const storage=new Map([['post8-v3:/toy/local-operation/','old local']]);
  Object.assign(h.db,{post8_size:'1',post8_part_0:'old%20cloud'});
  const {bridge,clock}=await openPage({...h,storage});
  assert.equal(bridge.readLocal(),'');
  bridge.recover();
  await settle();
  assert.equal(bridge.cloudState,'none');
  assert.equal(bridge.writeLocal('new local'),true);
  assert.equal(storage.get('zero02-v1:/toy/local-operation/'),'new local');
  assert.equal(storage.get('post8-v3:/toy/local-operation/'),'old local');
  await clock.advance(5000);
  bridge.backup('new cloud');
  await settle();
  assert.equal(h.db.zero02_part_0,'new%20cloud');
  assert.equal(h.db.post8_part_0,'old%20cloud');
});

test('failed capability probing does not block local play or call the cloud service', async () => {
  const h=mockHost({isSupport:()=>pending()});
  const {bridge,clock}=await openPage(h);
  await clock.advance(4000);
  assert.equal(bridge.cloudReady,false);
  assert.equal(bridge.writeLocal('save'),true);
  assert.equal(bridge.readLocal(),'save');
  bridge.backup('test');
  bridge.recover();
  assert.equal(h.count('put')+h.count('get'),0);
});

test('mobile host requests landscape automatically, desktop host does not', async () => {
  const desktop = mockHost({
    getContainerState: async () => ({ deviceType: 'pc', safeArea: { top: 0, left: 0, right: 0, bottom: 0 } })
  });
  const pcPage = await openPage(desktop);
  await settle();
  assert.equal(pcPage.bridge.touch, false);
  assert.equal(desktop.count('expand'), 0);
  assert.ok(!desktop.probes.includes('setContainerMode'));
  await pcPage.bridge.expand();
  assert.equal(desktop.count('expand'), 1);

  const phone = mockHost();
  const phonePage = await openPage(phone);
  await settle();
  assert.equal(phonePage.bridge.touch, true);
  assert.equal(phone.count('expand'), 1);
  assert.deepEqual({ ...phone.calls.find(([op]) => op === 'expand')[1] }, { orientation: 'landscape', immersive: true });
});

test('rejected pre-gesture setContainerMode retries on next touch gesture', async () => {
  let attempts = 0;
  const h = mockHost({
    async setContainerMode(pref) {
      attempts++;
      h.calls.push(['expand', pref]);
      if (attempts === 1) throw Error('gesture required');
    }
  });
  const page = await openPage(h);
  await settle();
  assert.equal(attempts, 1);
  page.fire('touchstart');
  await settle();
  assert.equal(attempts, 2);
  assert.deepEqual({ ...h.calls.at(-1)[1] }, { orientation: 'landscape', immersive: true });
});

test('portrait host without an SDK always shows a landscape surface, including before the first tap', async () => {
  const {win,bridge,fire}=await openPage({touch:true,css:{'--inset-top':'28px','--inset-bottom':'16px'}});
  assert.deepEqual([bridge.turned,bridge.width,bridge.height],[true,756,400]);
  const rect={left:5,top:7,width:400,height:800},canvas={width:1600,height:800};
  const point=(x,y)=>Array.from(bridge.position({clientX:x,clientY:y},rect,canvas));
  assert.deepEqual(point(405,7),[0,0]);
  assert.deepEqual(point(105,207),[400,600]);
  assert.deepEqual(point(5,807),[1600,800]);
  assert.deepEqual([bridge.safeArea.top,bridge.safeArea.bottom],[28,16]);
  win.innerWidth=800;win.innerHeight=400;
  fire('resize');
  assert.deepEqual([bridge.turned,bridge.width,bridge.height],[false,800,356]);
  assert.deepEqual(point(105,207),[400,200]);
  win.innerWidth=400;win.innerHeight=800;
  fire('resize');
  assert.equal(bridge.turned,true);
});

test('no portrait UI when setContainerMode is denied, stalls, or reports success without rotating', async () => {
  for(const fn of [pending,async()=>{throw new Error('blocked')},async()=>true]){
    const h=mockHost({setContainerMode:fn});
    const {bridge,clock}=await openPage(h);
    await clock.advance(2300);
    assert.deepEqual([bridge.turned,bridge.width,bridge.height],[true,727,386]);
    assert.equal(bridge.safeArea.top,44);
    assert.equal(bridge.safeArea.bottom,29);
  }
});

test('subscribe before mode request, even for synchronous native events and slow capability probes',async()=>{
  const order=[];
  let allowListen, emit;
  const h=mockHost({
    isSupport:k=>k==='onContainerChange'?new Promise(done=>{allowListen=done}):true,
    onContainerChange(fn){
      order.push('listen');emit=fn;
      fn({deviceType:'phone',orientation:'portrait',immersive:false,viewport:{width:400,height:800}});
      return ()=>{order.push('off')};
    },
    setContainerMode(mode){
      order.push('mode');
      emit({...mode,deviceType:'phone',viewport:{width:780,height:360},safeArea:{top:88,right:9,bottom:40,left:24}});
    }
  });
  const {bridge,win,css,clock,fire}=await openPage({...h,touch:true});
  fire('touchstart');
  assert.equal(order.length,0);
  allowListen(true);
  await settle();
  assert.deepEqual(order,['listen','mode']);
  assert.equal(bridge.modeApplied,true);
  assert.deepEqual([bridge.width,bridge.height],[747,232]);
  assert.deepEqual([css['--stage-x'],css['--stage-y']],['40px','24px']);
  win.innerWidth=800;win.innerHeight=400;
  fire('resize');
  assert.deepEqual([bridge.turned,bridge.width,bridge.height],[false,747,232]);
  assert.deepEqual([css['--stage-x'],css['--stage-y']],['24px','88px']);
  fire('pagehide');
  await clock.advance(8000);
  assert.deepEqual(order,['listen','mode','off']);
});

test('a resolved request is not success, retry is bounded and a live state can acknowledge it',async()=>{
  const h=mockHost();
  const {clock,bridge,fire}=await openPage(h);
  assert.equal(bridge.modeApplied,false);
  await clock.advance(12000);
  for(let i=0;i<9;i++) fire('touchstart');
  await settle();
  assert.equal(h.count('expand'),2);
  h.push({deviceType:'phone',orientation:'landscape',immersive:true,viewport:{width:800,height:400},safeArea:{top:49,bottom:31,right:0,left:0}});
  assert.equal(bridge.modeApplied,true);
  assert.deepEqual([bridge.width,bridge.height],[800,320]);
  h.push({deviceType:'phone',orientation:'portrait',immersive:false,viewport:{width:400,height:800},safeArea:{top:0,bottom:0,right:0,left:0}});
  await settle();
  assert.equal(h.count('expand'),3);
  assert.equal(bridge.modeApplied,false);
});

test('viewport is observed on snapshot-only clients and visualViewport can shrink below it',async()=>{
  let current={deviceType:'tablet',orientation:'portrait',immersive:false,viewport:{width:380,height:730},
    safeArea:{top:106,right:12,bottom:92,left:6}};
  const h=mockHost({onContainerChange:undefined,getContainerState:()=>current});
  const {clock,bridge,win,fire,css}=await openPage(h);
  assert.deepEqual([bridge.width,bridge.height],[532,362]);
  current={deviceType:'tablet',orientation:'landscape',immersive:true,viewport:{width:760,height:380},
    safeArea:{top:96,right:4,bottom:48,left:16}};
  win.innerWidth=800;win.innerHeight=400;
  fire('resize');
  await clock.advance(200);
  assert.deepEqual([bridge.width,bridge.height],[740,236]);
  assert.equal(bridge.modeApplied,true);
  Object.assign(win.visualViewport,{width:712,height:348,offsetLeft:2,offsetTop:8});
  win.visualViewport.dispatchEvent(new Event('resize'));
  assert.deepEqual([bridge.width,bridge.height],[692,204]);
  assert.deepEqual([css['--stage-x'],css['--stage-y']],['18px','104px']);
  await clock.advance(8100);
  assert.equal(h.count('expand'),1);
});

test('whole game follows inset-only changes without resizing the WebView',async()=>{
  const h=mockHost();
  const {bridge,css}=await openPage(h);
  h.push({deviceType:'phone',orientation:'portrait',immersive:true,viewport:{width:400,height:800},
    safeArea:{top:204,bottom:90,left:24,right:12},changedFields:['safeArea']});
  assert.deepEqual([bridge.width,bridge.height],[506,364]);
  assert.deepEqual([css['--stage-x'],css['--stage-y']],['24px','204px']);
  assert.deepEqual(Array.from(bridge.position({clientX:206,clientY:457},
    {left:24,top:204,width:364,height:506},{width:1518,height:1092})),[759,546]);
});
