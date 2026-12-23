'use strict';
const byId=id=>document.getElementById(id);
const canvas=byId('canvas'), curtain=byId('curtain'), note=byId('note'), retry=byId('retry');
let started=false,failed=false;
function progress(p){byId('progress').style.width=(Math.max(1,Math.min(p,1)*100))+'%';}
function finish(){
 if(started||failed)return;
 started=true;progress(1);
 curtain.classList.add('out');setTimeout(()=>curtain.remove(),420);
 canvas.focus({preventScroll:true});
}
retry.onclick=()=>location.reload();
window.aetherFailure=function(err){
 if(failed||started)return;
 failed=true;
 console.error(err);
 note.textContent='Не удалось загрузить игру. Попробуй открыть ссылку в Safari или повторить загрузку.';
 retry.hidden=false;
};
window.aetherFetch=async function(file){
 const type=file.endsWith('.wasm')?'wasm':'pck';
 const res=await fetch(type+'.bin');
 if(!res.ok)throw Error('HTTP '+res.status);
 const stream=res.body.pipeThrough(new DecompressionStream('gzip'));
 return new Response(stream,{headers:{'Content-Type':type==='wasm'?'application/wasm':'application/octet-stream'}});
};
async function run(){
 if(!window.Engine||Engine.getMissingFeatures({threads:false}).length||typeof WebAssembly==='undefined'||typeof DecompressionStream==='undefined')throw Error('WebGL 2 or WebAssembly not available');
 const engine=new Engine({
  executable:'engine',args:new URLSearchParams(location.search).get('flight')==='1'?['--','--flight']:[],canvas,canvasResizePolicy:2,focusCanvas:true,
  ensureCrossOriginIsolationHeaders:false,experimentalVK:false,gdextensionLibs:[],
  fileSizes:{'engine.wasm':32012415,'engine.pck':3190760},
  onProgress:(done,total)=>{if(total>0){progress(.93*done/total);if(done>=total)note.textContent='Запуск игры'}},
  onExit:()=>{if(!started)window.aetherFailure(Error('Engine stopped'))}
 });
 await engine.startGame();
 requestAnimationFrame(()=>requestAnimationFrame(finish));
}
window.addEventListener('contextmenu',e=>e.preventDefault());
document.addEventListener('gesturestart',e=>e.preventDefault(),{passive:false});
progress(.02);
run().catch(window.aetherFailure);
setTimeout(()=>{if(!started&&!failed){note.textContent='Загрузка занимает больше времени, чем обычно.';retry.hidden=false;}},25000);
