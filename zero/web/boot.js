(() => {
  'use strict';
  const get=id=>document.getElementById(id);
  const canvas=get('game');
  const splash=get('splash');
  const step=get('step');
  const ratio=get('ratio');
  const rail=get('rail');
  const bar=get('bar');
  const retry=get('retry');
  const orient=get('orient');
  const orientGo=get('orient-go');
  const orientClose=get('orient-close');
  const offline=false;
  const sizes=__POST_FILE_SIZES__;
  let complete=false, failed=false, stalled=false, orientDismissed=false, visible=0, detach=0, waitTimer=0;

  function syncOrient() {
    if (!orient) return;
    orient.hidden=!(complete && !failed && !orientDismissed && !!window.PostOffice?.touch && innerHeight>innerWidth);
  }

  function show(percent,message) {
    if (message!==step.textContent) step.textContent=message;
    ratio.textContent=percent+'%';
    rail.setAttribute('aria-valuenow',String(percent));
    bar.style.transform='scaleX('+(percent/100)+')';
  }
  function fail(message) {
    if (failed) return;
    failed=true;
    clearTimeout(waitTimer);
    clearTimeout(detach);
    if (!splash.isConnected) document.body.append(splash);
    splash.classList.remove('done');
    splash.classList.add('error');
    step.textContent=message;
    ratio.hidden=rail.hidden=true;
    retry.hidden=false;
    retry.focus({preventScroll:true});
  }
  function progress(current,total) {
    if (failed||complete) return;
    const next=total>0?Math.min(96,Math.round(current/total*96)):1;
    if (!Number.isFinite(next)||next<=visible) return;
    visible=next;
    show(visible,stalled?'仍在加载，可稍候或重新加载。':
      visible>90?'正在准备现场':visible>45?'正在载入场景':'正在读取任务记录');
  }
  retry.addEventListener('click',()=>location.reload());
  orientGo?.addEventListener('click',()=>{ void window.PostOffice?.expand(); });
  orientClose?.addEventListener('click',()=>{ orientDismissed=true; if (orient) orient.hidden=true; });
  addEventListener('resize',syncOrient);
  addEventListener('orientationchange',syncOrient);
  window.visualViewport?.addEventListener('resize',syncOrient);
  canvas.addEventListener('contextmenu',e=>e.preventDefault());
  addEventListener('keydown',e=>{
    if (document.activeElement===canvas && !e.altKey && !e.ctrlKey && !e.metaKey &&
        ['Tab','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Space'].includes(e.code)) e.preventDefault();
  },true);
  canvas.addEventListener('webglcontextlost',e=>{
    e.preventDefault();
    fail('图形设备已断开。请重新加载，从最近的存档继续。');
  });
  addEventListener('post-ready',()=>{
    if (failed) return;
    complete=true;
    clearTimeout(waitTimer);
    show(100,'准备就绪');
    retry.hidden=true;
    syncOrient();
    requestAnimationFrame(()=>{
      if (failed) return;
      splash.classList.add('done');
      canvas.focus({preventScroll:true});
      detach=setTimeout(()=>{if(!failed)splash.remove()},360);
    });
  },{once:true});
  function bootFailed(error) {
    if (complete||failed) return;
    console.error(error);
    if (offline) {
      fail('本地游戏数据未能载入。请检查文件是否完整，或换用新版 Chrome 或 Edge。');
    } else if (location.protocol==='file:') {
      fail('这是 Toy 发布目录。请通过静态服务器打开，或使用单文件试玩版。');
    } else {
      fail('游戏数据未能载入。请检查网络和可用内存后重试。');
    }
  }
  addEventListener('unhandledrejection',e=>bootFailed(e.reason));
  try {
    if (offline && !window.DecompressionStream) {
      fail('此浏览器不支持解压本地游戏，请使用新版 Chrome 或 Edge。');
      return;
    }
    if (!window.WebAssembly||!WebAssembly.Tag||!WebAssembly.validate||
        !WebAssembly.validate(Uint8Array.of(0,97,115,109,1,0,0,0,1,5,1,96,0,1,123,3,2,1,0,10,8,1,6,0,65,0,253,15,11))) {
      fail('游戏需要 WebAssembly SIMD 和异常处理支持。请更新浏览器或哔哩哔哩客户端。');
      return;
    }
    if (!window.Engine) {
      fail('游戏引擎未能载入。请检查网络和游戏文件后重试。');
      return;
    }
    if (!Engine.isWebGLAvailable(2)) {
      fail('无法启动 WebGL 2。请开启硬件加速，或更新浏览器后重试。');
      return;
    }
    waitTimer=setTimeout(()=>{
      if (complete||failed) return;
      stalled=true;
      step.textContent='仍在加载，可稍候或重新加载。';
      retry.hidden=false;
    },60000);
    const engine=new Engine({
      executable:'./post', mainPack:'./post.pck', fileSizes:sizes,
      focusCanvas:true, canvas, canvasResizePolicy:2,
      locale:'zh_CN', persistentPaths:['/userfs'],
      ensureCrossOriginIsolationHeaders:false,
      onProgress:progress,
      onExit:code=>{ if(code)fail('游戏已停止。请重新加载，从最近的存档继续。'); }
    });
    engine.startGame().catch(bootFailed);
  } catch(error) { bootFailed(error); }
})();
