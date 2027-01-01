/* All requests remain inside the host. A plain static origin works without the SDK.
 * Saves are local. The optional cloud buttons make one batched call per user action.
 */
(() => {
  'use strict';
  const doc = document.documentElement;
  const storeKey = 'zero02-v1:' + location.pathname.replace(/index\.html?$/i, '');
  const safe = {top: 0, right: 0, bottom: 0, left: 0};
  let host = null, disconnect = null, lastUse = -Infinity, generation = 0;
  let landscapeSent = false, browserLockTried = false;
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
        if (await supported(sdk,'setContainerMode')) {
          if (sdk === host) {
            landscapeSent = true;
            await guard(sdk.setContainerMode({orientation:'landscape', immersive:true}),2200);
          }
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
  function refresh() {
    const turned=bridge.touch && innerHeight>innerWidth;
    bridge.turned=turned;
    bridge.width=Math.max(1,turned?innerHeight:innerWidth);
    bridge.height=Math.max(1,turned?innerWidth:innerHeight);
    doc.style.setProperty('--surface-width',bridge.width+'px');
    doc.style.setProperty('--surface-height',bridge.height+'px');
    doc.classList?.toggle('turned',turned);
    const css=getComputedStyle(doc);
    const edges=turned ? {top:'right',right:'bottom',bottom:'left',left:'top'} :
                         {top:'top',right:'right',bottom:'bottom',left:'left'};
    for (const [edge, physical] of Object.entries(edges)) {
      const pad=parseFloat(css.getPropertyValue('--inset-'+physical))||0;
      const span=edge==='top'||edge==='bottom'?bridge.height:bridge.width;
      const inset=Math.min(.22*span,Math.max(0,pad,safe[physical]));
      bridge[edge]=inset/span;
      doc.style.setProperty('--pad-'+edge,inset+'px');
    }
  }
  async function requestLandscape(sdk = host, token = generation) {
    if (!sdk || sdk !== host || token !== generation || !bridge.touch || landscapeSent) return;
    landscapeSent = true;
    try {
      if (await supported(sdk, 'setContainerMode')) {
        if (sdk === host && token === generation) {
          await guard(sdk.setContainerMode({orientation:'landscape', immersive:true}),2200);
        }
      }
    } catch {
      if (token === generation) landscapeSent = false;
    }
  }
  function update(state) {
    const area=state?.safeArea || state?.safeAreaInsets;
    if (area) for (const edge of Object.keys(safe)) {
      const inset = Number(area[edge]);
      safe[edge]=Number.isFinite(inset) ? Math.max(0,inset) : 0;
      doc.style.setProperty('--host-'+edge,safe[edge]+'px');
    }
    if (['phone','tablet','mobile'].includes(state?.deviceType)) {
      bridge.touch=true;
      void requestLandscape();
    }
    refresh();
    window.dispatchEvent(new Event('resize'));
  }
  async function attach() {
    const token = generation;
    for (let i=0;i<22 && !window.toy && token===generation;i++) await later(250);
    const sdk=window.toy;
    if (!sdk || sdk===host || token!==generation) return;
    host=sdk;
    if (bridge.touch) void requestLandscape(sdk, token);
    // Let each container ability proceed independently of cloud support. A live
    // change takes priority over a slower initial snapshot after a rotation.
    let changed = false;
    supported(sdk, 'onContainerChange').then(async ok => {
      if (!ok || token !== generation) return;
      try {
        const off = await sdk.onContainerChange(state => {
          if (token !== generation) return;
          changed = true;
          update(state);
        });
        if (token === generation) disconnect = off;
        else if (typeof off === 'function') off();
      } catch { /* CSS and the initial snapshot still work. */ }
    });
    supported(sdk, 'getContainerState').then(async ok => {
      if (!ok || token !== generation) return;
      try {
        const state = await guard(sdk.getContainerState(), 2200);
        if (!changed && token === generation) update(state);
      } catch { /* A live change may still supply the safe area. */ }
    });
    const [canPush,canPull] = await Promise.all(
      ['setCloudStorage','getCloudStorage'].map(k=>supported(sdk,k)));
    if (token === generation) bridge.cloudReady=canPush&&canPull;
  }
  function detach() {
    generation++;
    host = null;
    landscapeSent = false;
    bridge.cloudReady = bridge.busy = false;
    bridge.cloudState = bridge.cloudValue = '';
    try { if (typeof disconnect === 'function') disconnect(); }
    catch { /* Some WebViews have already released their native listener. */ }
    disconnect = null;
    for (const edge of Object.keys(safe)) {
      safe[edge] = 0;
      doc.style.setProperty('--host-'+edge, '0px');
    }
    refresh();
  }
  function tryLandscapeGesture(event) {
    if ((event?.type==='touchstart'||event?.pointerType==='touch') && !bridge.touch) {
      bridge.touch=true;
      refresh();
    }
    if (!bridge.touch || innerHeight <= innerWidth) return;
    if (!host && window.toy) { void attach(); return; }
    if (host) {
      if (!landscapeSent) void requestLandscape();
      return;
    }
    if (!browserLockTried) {
      browserLockTried = true;
      try {
        const p = screen.orientation?.lock?.('landscape');
        if (p && typeof p.catch === 'function') p.catch(() => {});
      } catch {}
    }
  }
  refresh();
  addEventListener('resize',refresh);
  addEventListener('orientationchange',()=>setTimeout(refresh,180));
  window.screen?.orientation?.addEventListener?.('change',()=>setTimeout(refresh,180));
  window.visualViewport?.addEventListener('resize',refresh);
  addEventListener('pointerdown',tryLandscapeGesture,{passive:true});
  addEventListener('touchstart',tryLandscapeGesture,{passive:true});
  addEventListener('pagehide',detach);
  addEventListener('pageshow',evt=>{if(evt.persisted)void attach();});
  void attach();
})();
