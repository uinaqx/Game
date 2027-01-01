/* The platform SDK is optional. Local game assets work without a network.
 * Saves are local. The optional cloud buttons make one batched call per user action.
 */
(() => {
  'use strict';
  const doc = document.documentElement;
  const storeKey = 'zero02-v1:' + location.pathname.replace(/index\.html?$/i, '');
  let host = null, disconnect = null, lastUse = -Infinity, generation = 0;
  let browserLockTried = false;
  const later = ms => new Promise(resolve => setTimeout(resolve, ms));
  async function guard(promise, ms = 7000) {
    let timer;
    const deadline = new Promise((_, reject) => {
      timer = setTimeout(() => reject(Error('timeout')), ms);
    });
    try { return await Promise.race([promise, deadline]); }
    finally { clearTimeout(timer); }
  }
  const supported = async (sdk, name) => {
    try {
      return typeof sdk?.isSupport === 'function' && typeof sdk[name] === 'function' &&
        (await guard(sdk.isSupport(name), 2200)) === true;
    } catch { return false; }
  };
  // The weapon owns pointer lock until holstered or paused. Relative mouse motion
  // still works inside the page if an embedded host denies the request.
  let wantsAim=false, locked=false;
  function releaseAim() {
    const canvas=document.getElementById?.('game');
    if (canvas && document.pointerLockElement===canvas) {
      try { document.exitPointerLock?.(); } catch {}
    }
  }
  function aimMouse(on) {
    wantsAim=!!on;
    bridge.aimLost=false;
    if (!on) { locked=false; releaseAim(); return; }
    const canvas=document.getElementById?.('game');
    try {
      const result=canvas?.requestPointerLock?.();
      if (result?.then) result.then(()=>{ if (!wantsAim) releaseAim(); },()=>{});
    } catch { /* The host keeps its native cursor behaviour. */ }
  }
  document.addEventListener?.('pointerlockchange',()=>{
    if (!wantsAim) { releaseAim(); return; }
    const canvas=document.getElementById?.('game');
    const present=!!canvas && document.pointerLockElement===canvas;
    // Escape may be consumed by the browser. Only cancel a lock that was
    // actually acquired. Sandboxed frames keep their normal drag fallback.
    if (locked && !present) { wantsAim=false; bridge.aimLost=true; }
    locked=present;
  });
  addEventListener('blur',()=>aimMouse(false));
  document.addEventListener?.('mousedown',()=>{
    if (wantsAim && !locked) aimMouse(true);
  });
  // Use the actual viewport for layout. An accepted SDK call is not proof
  // that a nested WebView has rotated. A touchscreen laptop can still use a mouse.
  const coarse = !!window.matchMedia?.('(pointer: coarse)')?.matches;
  const mobile = coarse || /Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent || '') ||
    (!!navigator.maxTouchPoints && !window.matchMedia?.('(pointer: fine)')?.matches);
  const bridge = window.PostOffice = {
    // The engine uses the same deployment key for its persistent fallback.
    // The directory URL and its explicit index document share one profile.
    storageKey: storeKey,
    aimMouse, aimLost:false,
    touch: mobile, turned:false, width:innerWidth, height:innerHeight,
    // Invert the clockwise CSS rotation before scaling to the Godot framebuffer.
    position(event, rect, canvas) {
      const u=(event.clientX-rect.left)/rect.width;
      const v=(event.clientY-rect.top)/rect.height;
      return bridge.turned ? [v*canvas.width,(1-u)*canvas.height] : [u*canvas.width,v*canvas.height];
    },
    // No in-canvas padding. The outer stage already excludes all four insets.
    left: 0, top: 0, right: 0, bottom: 0,
    cloudReady: false, cloudState: '', cloudValue: '', busy: false,
    readLocal() {
      try { return localStorage.getItem(storeKey) || ''; } catch { return ''; }
    },
    writeLocal(raw) {
      try { localStorage.setItem(storeKey, raw); return true; } catch { return false; }
    },
    vibrate(ms) {
      if (navigator.userActivation?.hasBeenActive && typeof navigator.vibrate === 'function') {
        try { navigator.vibrate(Math.max(0,Math.min(38, ms))); } catch {}
      }
    },
    ready() { window.dispatchEvent(new Event('post-ready')); },
    backup(value) { void cloud('setCloudStorage', value); },
    recover() { void cloud('getCloudStorage', ''); },
    async expand() {
      try {
        const sdk = host;
        if (sdk && await supported(sdk,'setContainerMode')) {
          if (sdk === host) await requestLandscape(true);
          return;
        }
        if (document.fullscreenElement) await document.exitFullscreen();
        else if (doc.requestFullscreen) {
          await doc.requestFullscreen();
          if (bridge.touch) {
            try { await screen.orientation?.lock?.('landscape'); } catch {}
          }
        }
      } catch { /* The local landscape surface stays active. */ }
    }
  };
  const keyAt = i => 'zero02_part_' + i;
  async function cloud(ability, raw) {
    if (bridge.busy || !bridge.cloudReady) return;
    if (Date.now() - lastUse < 4500) {
      // Preserve a pending restore until the game has shown its confirmation.
      if (bridge.cloudState !== 'loaded') bridge.cloudState = 'cool';
      return;
    }
    const sdk = host, token = generation;
    lastUse=Date.now();
    bridge.busy=true;
    bridge.cloudValue='';
    bridge.cloudState='wait';
    try {
      if (!(await supported(sdk,ability))) throw Error('unavailable');
      const reading=ability==='getCloudStorage';
      let request;
      if (reading) {
        request=['zero02_size',...Array.from({length:16},(_,i)=>keyAt(i))];
      } else {
        // URI encoding makes each part ASCII. Respect the per-key UTF-8 size limit.
        const parts=encodeURIComponent(raw).match(/.{1,960}/g);
        if (!parts?.length || parts.length>16) throw Error('size');
        request={zero02_size:String(parts.length)};
        parts.forEach((txt,i)=>{request[keyAt(i)]=txt;});
      }
      for (let attempt=0;attempt<3;attempt++) {
        try {
          if (token !== generation) return;
          const result=await guard(sdk[ability](request));
          if (token !== generation) return;
          if (!reading) { bridge.cloudState='saved'; return; }
          const count=Number(result?.zero02_size);
          if (!Number.isInteger(count)||count<1||count>16){bridge.cloudState='none';return;}
          const parts=Array.from({length:count},(_,i)=>result[keyAt(i)]);
          if (parts.some(txt=>typeof txt!=='string')) throw Error('incomplete');
          bridge.cloudValue=decodeURIComponent(parts.join(''));
          bridge.cloudState='loaded';
          return;
        } catch (err) {
          if (token !== generation) return;
          if (Number(err?.code)!==307044) throw err;
          bridge.cloudState='limit';
          if (attempt===2) return;
          await later(1700*2**attempt+Math.random()*400);
        }
      }
    } catch { if (token === generation) bridge.cloudState='offline'; }
    finally { if (token === generation) bridge.busy=false; }
  }
  // CSS pixels in the physical WebView. The game, loader, hit tests and
  // renderer all use this same safe rectangle. Never add these insets again
  // in the Godot HUD or scale them by devicePixelRatio.
  let state = null, revision = 0, readId = 0, canRead = false;
  let listenerReady = false, requesting = false, attempts = 0;
  let resizeTimer, verifyTimer, retryTimer, hidden = false;
  const isCurrent = (sdk, token) => sdk === host && token === generation && !hidden;
  const positive = (number, fallback) => Number.isFinite(number) && number > 0 ? number : fallback;
  const mobileHost = () => ['phone','tablet','mobile'].includes(state?.deviceType);
  const desktopHost = () => ['desktop','pc'].includes(state?.deviceType);
  const applied = () => state?.orientation === 'landscape' && state?.immersive === true;
  function refresh() {
    const visual = window.visualViewport;
    const visibleW = Math.min(innerWidth, positive(visual?.width,innerWidth));
    const visibleH = Math.min(innerHeight, positive(visual?.height,innerHeight));
    const mobileLayout = mobileHost() || (bridge.touch && !desktopHost());
    const portraitView = mobileLayout && visibleH > visibleW;
    const viewport = state?.viewport;
    const hasSize = positive(viewport?.width,0) && positive(viewport?.height,0);
    // During system rotation a native event may arrive before (or after)
    // the WebView has resized. Map its coordinates to the current glass.
    const nativePortrait = hasSize ? viewport.height > viewport.width :
      state?.orientation ? state.orientation === 'portrait' : portraitView;
    const swap = mobileLayout && nativePortrait !== portraitView;
    const width = hasSize ? Math.min(visibleW,swap ? viewport.height : viewport.width) : visibleW;
    const height = hasSize ? Math.min(visibleH,swap ? viewport.width : viewport.height) : visibleH;
    const area = state?.safeArea || state?.safeAreaInsets;
    const css = getComputedStyle(doc);
    const order = !swap ? ['top','right','bottom','left'] : portraitView
      ? ['left','top','right','bottom'] : ['right','bottom','left','top'];
    const [top,right,bottom,left] = ['top','right','bottom','left'].map((side,i) => {
      const value = area?.[order[i]];
      if (Number.isFinite(value)) return Math.max(0,value);
      return Math.max(0,parseFloat(css.getPropertyValue('--inset-'+side)) || 0);
    });
    const w = Math.floor(width - left - right), h = Math.floor(height - top - bottom);
    if (w < 1 || h < 1) return; // Ignore a transient zero-size system surface.
    const turned = mobileLayout && h > w;
    bridge.turned = turned;
    bridge.width = turned ? h : w;
    bridge.height = turned ? w : h;
    bridge.modeApplied = applied();
    bridge.safeArea = {top,right,bottom,left};
    for (const [key,value] of Object.entries({
      'stage-x':left + (visual?.offsetLeft || 0), 'stage-y':top + (visual?.offsetTop || 0),
      'surface-width':bridge.width, 'surface-height':bridge.height,
      'unit-w':bridge.width/100, 'unit-h':bridge.height/100
    })) doc.style.setProperty('--'+key,value+'px');
    doc.classList?.toggle('mobile',mobileLayout);
    doc.classList?.toggle('turned',turned);
    doc.classList?.toggle('compact',bridge.height<245);
  }

  function update(next) {
    if (!next || typeof next !== 'object') return;
    const wasApplied = applied();
    const wasMobile = mobileHost();
    state = next;
    revision++;
    if (mobileHost()) bridge.touch = true;
    refresh();
    if (applied()) {
      clearTimeout(verifyTimer);
      clearTimeout(retryTimer);
      attempts = 0;
    } else if (wasApplied || (!wasMobile && mobileHost()) || attempts===0) {
      void requestLandscape();
    }
  }
  async function snapshot() {
    if (!canRead || !host) return;
    const sdk=host, token=generation, stamp=revision, call=++readId;
    try {
      const next = await guard(sdk.getContainerState(),2200);
      if (isCurrent(sdk,token) && stamp===revision && call===readId) update(next);
    } catch { /* A live change may still supply the safe area. */ }
  }
  function resize() {
    refresh();
    clearTimeout(resizeTimer);
    if (canRead) resizeTimer=setTimeout(snapshot,160);
  }
  async function requestLandscape(explicit=false) {
    const sdk=host, token=generation;
    if (!sdk || !listenerReady || requesting || hidden) return;
    if (!explicit && (desktopHost() || !bridge.touch || applied() || attempts>=2)) return;
    requesting=true;
    try {
      // A missing container API on ordinary mobile Web must not trigger a
      // capability probe on every shot or joystick touch.
      const canSet=explicit || await supported(sdk,'setContainerMode');
      if (!isCurrent(sdk,token) || applied() || (!explicit && desktopHost())) return;
      if (!canSet) { attempts=2; return; }
      attempts++;
      // A resolved Promise is not a mode acknowledgement. Confirm with
      // a live event or a fresh snapshot, including on older clients.
      clearTimeout(verifyTimer);
      clearTimeout(retryTimer);
      verifyTimer=setTimeout(snapshot,400);
      retryTimer=setTimeout(() => {
        if (isCurrent(sdk,token) && !applied()) void requestLandscape();
      },2600);
      await guard(sdk.setContainerMode({orientation:'landscape',immersive:true}),2200);
    } catch { /* Retain the horizontal surface even if the request is denied. */ }
    finally { if (isCurrent(sdk,token)) requesting=false; }
  }
  async function attach() {
    const token=generation;
    for (let i=0;i<22 && !window.toy && token===generation && !hidden;i++) await later(250);
    const sdk=window.toy;
    if (!sdk || sdk===host || token!==generation || hidden) return;
    host=sdk;
    // Cloud access must never delay layout or the other way around.
    Promise.all(['setCloudStorage','getCloudStorage'].map(k=>supported(sdk,k))).then(([push,pull])=>{
      if (isCurrent(sdk,token)) bridge.cloudReady=push&&pull;
    });
    const read=supported(sdk,'getContainerState');
    const listen=await supported(sdk,'onContainerChange');
    if (!isCurrent(sdk,token)) return;
    if (listen) {
      try {
        // The SDK returns off() synchronously and may immediately call fn.
        disconnect=sdk.onContainerChange(next=>{
          if (isCurrent(sdk,token)) update(next);
        });
      } catch { /* Fall back to getContainerState on resize. */ }
    }
    listenerReady=true;
    const supportedRead=await read;
    if (!isCurrent(sdk,token)) return;
    canRead=supportedRead;
    if (!state) void snapshot();
    void requestLandscape();
  }
  function detach() {
    generation++;
    hidden=true;
    host=null;
    listenerReady=canRead=requesting=false;
    state=null;
    attempts=0;
    for (const id of [resizeTimer,retryTimer,verifyTimer]) clearTimeout(id);
    bridge.cloudReady=bridge.busy=false;
    bridge.cloudState=bridge.cloudValue='';
    try { if (typeof disconnect==='function') disconnect(); } catch {}
    disconnect=null;
    refresh();
  }
  function tryLandscapeGesture(event) {
    if ((event?.type==='touchstart'||event?.pointerType==='touch') && !bridge.touch) {
      bridge.touch=true;
      refresh();
    }
    if (!bridge.touch || hidden) return;
    if (!host && window.toy) { void attach(); return; }
    if (host) { void requestLandscape(); return; }
    if (!browserLockTried && innerHeight>innerWidth) {
      browserLockTried=true;
      try { screen.orientation?.lock?.('landscape')?.catch(()=>{}); } catch {}
    }
  }
  refresh();
  addEventListener('resize',resize);
  addEventListener('orientationchange',resize);
  window.screen?.orientation?.addEventListener?.('change',resize);
  window.visualViewport?.addEventListener('resize',resize);
  window.visualViewport?.addEventListener('scroll',refresh);
  addEventListener('pointerdown',tryLandscapeGesture,{passive:true});
  addEventListener('touchstart',tryLandscapeGesture,{passive:true});
  addEventListener('pagehide',detach);
  addEventListener('pageshow',evt=>{
    if (!evt.persisted) return;
    hidden=false;
    refresh();
    void attach();
  });
  document.getElementById?.('toy-sdk')?.addEventListener?.('load',()=>void attach());
  void attach();
})();
