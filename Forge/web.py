"""Make a single-file, offline Godot Web export with a data-backed Godot preloader."""

import gzip, json, base64, sys, re, html
from pathlib import Path

root = Path(__file__).resolve().parents[1]
d = (root / ".cache" / "web") if len(sys.argv) < 2 else Path(sys.argv[1])
dest = root / "Ashbell-Web.html" if len(sys.argv) < 3 else Path(sys.argv[2])


def b64(b):
    return base64.b64encode(b).decode("ascii")


def inline(p):
    return "data:image/png;base64," + b64((root / "Ashbell" / "art" / p).read_bytes())


js = (d / "index.js").read_text()
assert js.count("return fetch(file).then(function") == 1
js = js.replace("return fetch(file).then(function", "return ashbellResponse(file).then(function")
for k in ["audio.worklet.js", "audio.position.worklet.js"]:
    old = "return `${loadPath}." + k + "`;"
    assert old in js
    # Worklet modules must be JavaScript, loaded in the AudioWorklet thread, not the DOM.
    worklet = json.dumps("data:text/javascript;base64," + b64((d / ("index." + k)).read_bytes()))
    js = js.replace(old, "return " + worklet + ";")
js = js.replace(
    "navigator.serviceWorker.getRegistration().then(GodotPWA.updateState.bind(null,cb))", "void cb"
)  # No PWA in an embedded export.
js = js.replace("</script", "<\\/script")
html = (
    '''<!doctype html><html lang="ru"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no"><meta name="theme-color" content="#0c0a18">
<title>Пепельный звон</title><link rel="icon" href="'''
    + inline("icon.png")
    + '''">
<style>
*{box-sizing:border-box}html,body,#canvas{margin:0;padding:0;overflow:hidden;touch-action:none;width:100%;height:100%;background:#0b0a15;color:#ffeabf;outline:0}#canvas{display:block;image-rendering:pixelated}#entrance{background:radial-gradient(ellipse at center,#251828,#0f0d1b 41%,#090811);position:fixed;inset:0;display:flex;justify-content:center;align-items:center;flex-direction:column;text-align:center;z-index:5;padding:20px}#entrance img{image-rendering:pixelated;height:min(22vh,126px)}h1{font:small-caps 600 clamp(24px,4.3vw,59px)/1 Georgia,serif;letter-spacing:1px;margin:19px 0 25px}#row{height:4px;width:min(48vw,300px);background:#3a2933;box-shadow:0 0 0 1px #5b3a29}#amount{height:100%;width:4%;background:#e5b667;box-shadow:0 0 8px #cb702e8a;transition:width .3s ease}#msg{font:14px/1.6 system-ui;letter-spacing:1px;color:#ceb997;max-width:590px;margin-top:21px}#entrance.off{opacity:0;pointer-events:none;transition:opacity .36s ease}#entrance.error #row{display:none}#entrance.error #msg{color:#fdb47f;font-size:16px}noscript{position:fixed;inset:0;background:#0c0c1a;color:#ffd990;font:22px Georgia,serif;z-index:1000;padding:4em}
</style></head><body>
<canvas id="canvas" tabindex="0" aria-label="Пепельный звон. Полноценная игра Godot 4."></canvas>
<div id="entrance"><img alt="" src="'''
    + inline("sigil.png")
    + """"/><h1>Пепельный звон</h1><div id="row"><div id="amount"></div></div><div id="msg">Пробуждение долины…</div></div>
<noscript>Включите JavaScript, чтобы запустить игру.</noscript>
<script>
'use strict';
const assets={};
const shell=document.querySelector('#entrance'),notice=document.querySelector('#msg'),canvasEl=document.getElementById('canvas');
const progress=p=>document.querySelector('#amount').style.width=Math.max(8,Math.min(100,p))+'%';
async function ashbellResponse(file) {
  const dat=assets[file]; if(!dat)throw new Error('Файл не найден: '+file);
  const raw=atob(dat); const bytes=new Uint8Array(raw.length);
  for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i);
  const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream,{headers:{'Content-Type':file.endsWith('.wasm')?'application/wasm':'application/octet-stream','Content-Length':String(sizes[file])}});
}
function showError(error){console.error(error);shell.className='error';notice.textContent='Не удалось запустить веб-версию. Откройте файл в актуальном Chrome или Firefox с WebGL 2 либо запустите сборку для компьютера. '+(error.message||String(error))}
</script>
<script>"""
    + js
    + """</script>
"""
)
sizes = {}
for key in ["index.wasm", "index.pck"]:
    f = (d / key).read_bytes()
    sizes[key] = len(f)
    z = gzip.compress(f, compresslevel=7, mtime=0)
    html += '<script>assets["' + key + '"]="' + b64(z) + '";document.currentScript.remove()</script>\n'
html += (
    """<script>
const sizes="""
    + json.dumps(sizes)
    + """;
(async function(){
  if(typeof DecompressionStream==='undefined')throw new Error('Не поддерживается DecompressionStream.');
  const missing=Engine.getMissingFeatures({threads:false}); if(missing.length)throw new Error(missing.join(' '));
  let persistent=false;try{persistent=!!indexedDB&&localStorage!==undefined}catch(e){}
  progress(10);
  const framed=window.self!==window.top && (!persistent||window.origin==='null');
  const engine=new Engine({canvas:canvasEl,canvasResizePolicy:2,args:framed?['--','--drag-look']:[],executable:'index',ensureCrossOriginIsolationHeaders:false,gdextensionLibs:[],focusCanvas:true,experimentalVK:false,persistentPaths:persistent?['/userfs']:[],fileSizes:sizes});
  const watcher=setTimeout(()=>{if(!shell.classList.contains('off'))notice.textContent='Идёт подготовка мира. Первый запуск может занять немного времени…'},5800);
  await engine.startGame({onProgress:(now,max)=>{if(max>0)progress(15+79*now/max)}});
  clearTimeout(watcher);progress(100);canvasEl.focus();
  requestAnimationFrame(()=>requestAnimationFrame(()=>{shell.classList.add('off');setTimeout(()=>shell.remove(),440)}));
  canvasEl.addEventListener('contextmenu',e=>e.preventDefault());
  canvasEl.addEventListener('pointerdown',()=>canvasEl.focus());
  window.addEventListener('keydown',e=>{if(e.key==='F5' && document.activeElement===canvasEl)e.preventDefault()},true);
})().catch(showError);
</script></body></html>"""
)
html = html.replace(
    "</head>",
    "<!--" + (root / "Ashbell/licenses/godot-license.txt").read_text().replace("--", "—") + "-->\n</head>",
)
dest.write_text(html, encoding="utf8")
print(dest.name, dest.stat().st_size)
