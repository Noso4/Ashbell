"""Make a single-file, offline Godot Web export with a data-backed Godot preloader."""

import base64
import gzip
import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
d = (root / ".cache" / "web") if len(sys.argv) < 2 else Path(sys.argv[1])
dest = (
    (root / ".cache" / "Ashbell-Web.html") if len(sys.argv) < 3 else Path(sys.argv[2])
)


def pack(raw):
    """Standard gzip stream. Prefer libdeflate to keep the offline file small.

    The browser never loads this library; both paths use the same built-in
    DecompressionStream and are byte-checked before embedding the payload.
    """
    import ctypes as c
    from ctypes.util import find_library

    path = find_library("deflate") if sys.platform.startswith("linux") else None
    if not path:
        return gzip.compress(raw, compresslevel=9, mtime=0)
    lib = c.CDLL(path)
    alloc = lib.libdeflate_alloc_compressor
    alloc.argtypes, alloc.restype = [c.c_int], c.c_void_p
    free = lib.libdeflate_free_compressor
    free.argtypes, free.restype = [c.c_void_p], None
    bound = lib.libdeflate_gzip_compress_bound
    bound.argtypes, bound.restype = [c.c_void_p, c.c_size_t], c.c_size_t
    compress = lib.libdeflate_gzip_compress
    compress.argtypes = [c.c_void_p, c.c_void_p, c.c_size_t, c.c_void_p, c.c_size_t]
    compress.restype = c.c_size_t
    ptr = alloc(10)
    if not ptr:
        raise MemoryError("Could not allocate gzip encoder")
    try:
        buf = c.create_string_buffer(bound(ptr, len(raw)))
        n = compress(ptr, raw, len(raw), buf, len(buf))
        if not n:
            raise RuntimeError("Invalid gzip length")
        return buf.raw[:n]
    finally:
        free(ptr)


def b64(b):
    return base64.b64encode(b).decode("ascii")


def inline(p):
    return "data:image/png;base64," + b64((root / "Ashbell" / "art" / p).read_bytes())


js = (d / "index.js").read_text()
assert js.count("return fetch(file).then(function") == 1
js = js.replace(
    "return fetch(file).then(function", "return ashbellResponse(file).then(function"
)
for k in ["audio.worklet.js", "audio.position.worklet.js"]:
    old = "return `${loadPath}." + k + "`;"
    assert old in js
    # Worklet modules must be JavaScript, loaded in the AudioWorklet thread, not the DOM.
    worklet = json.dumps(
        "data:text/javascript;base64," + b64((d / ("index." + k)).read_bytes())
    )
    js = js.replace(old, "return " + worklet + ";")
js = js.replace(
    "navigator.serviceWorker.getRegistration().then(GodotPWA.updateState.bind(null,cb))",
    "void cb",
)  # No PWA in an embedded export.
# Fractional desktop scaling can make canvas.width (an integer) differ from
# innerWidth * pixelRatio on *every* frame. Avoid reallocating the WebGL backbuffer,
# and avoid a 3x or 4x buffer on phones for a 1152 x 648 logical display.
old = "GodotDisplayScreen.hidpi?window.devicePixelRatio||1:1"
assert js.count(old) == 1
js = js.replace(
    old,
    "GodotDisplayScreen.hidpi?Math.min(2,Math.max(1,Math.floor(window.devicePixelRatio||1))):1",
)
js = js.replace("</script", "<\\/script")
html = (
    '''<!doctype html><html lang="ru"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no"><meta name="theme-color" content="#0c0a18">
<title>Пепельный ветер · 10.0</title><link rel="icon" href="'''
    + inline("icon.png")
    + '''">
<style>
*{box-sizing:border-box}html,body,#canvas{margin:0;padding:0;overflow:hidden;touch-action:none;width:100%;height:100%;background:#0b0a15;color:#ffeabf;outline:0}#canvas{display:block;image-rendering:pixelated}#entrance{background:radial-gradient(ellipse at center,#251828,#0f0d1b 41%,#090811);position:fixed;inset:0;display:flex;justify-content:center;align-items:center;flex-direction:column;text-align:center;z-index:5;padding:20px}#entrance img{image-rendering:pixelated;height:min(22vh,126px)}h1{font:small-caps 600 clamp(24px,4.3vw,59px)/1 Georgia,serif;letter-spacing:1px;margin:19px 0 25px}#row{height:4px;width:min(48vw,300px);background:#3a2933;box-shadow:0 0 0 1px #5b3a29}#amount{height:100%;width:4%;background:#e5b667;box-shadow:0 0 8px #cb702e8a;transition:width .3s ease}#msg{font:14px/1.6 system-ui;letter-spacing:1px;color:#ceb997;max-width:590px;margin-top:21px}#entrance.off{opacity:0;pointer-events:none;transition:opacity .36s ease}#entrance.error #row{display:none}#entrance.error #msg{color:#fdb47f;font-size:16px}#retry{display:none;font:600 17px Georgia,serif;padding:12px 28px;margin-top:20px;border:1px solid #c69555;color:#ffe8b6;background:#24181c;cursor:pointer}#retry:is(:hover,:focus-visible){outline:2px solid #ffe5b1;outline-offset:4px}#entrance.lost #retry{display:block}#entrance.lost{overflow:auto}#entrance.lost img{height:min(14vh,94px)}@media(max-height:460px){#entrance.lost img{display:none}#entrance.lost h1{margin:0}#entrance.lost #msg{margin-top:10px}}noscript{position:fixed;inset:0;background:#0c0c1a;color:#ffd990;font:22px Georgia,serif;z-index:1000;padding:4em}
</style></head><body>
<canvas id="canvas" tabindex="0" aria-label="Пепельный ветер. Полноценная игра Godot 4."></canvas>
<div id="entrance"><img alt="" src="'''
    + inline("sigil.png")
    + """"/><h1>Пепельный ветер</h1><div id="row"><div id="amount"></div></div><div id="msg">Пробуждение долины…</div><button id="retry" type="button">Перезапустить игру</button></div>
<noscript>Включите JavaScript, чтобы запустить игру.</noscript>
<script>
'use strict';
const assets={};
const editionTitle=document.title;
const shell=document.querySelector('#entrance'),notice=document.querySelector('#msg'),canvasEl=document.getElementById('canvas');
let lostGL=false;
// Godot 4.4 cannot recreate its GLES resources after a context reset. The default
// alert is suppressed by sandboxed frames. Offer a real action on a DOM layer
// independent of the lost context; never enter an automatic reload loop.
canvasEl.addEventListener('webglcontextlost',event=>{
  event.stopImmediatePropagation();
  lostGL=true;
  if(document.pointerLockElement===canvasEl)document.exitPointerLock();
  canvasEl.blur(); // Focus loss freezes a running game at the pause menu until reload.
  if(!shell.isConnected)document.body.append(shell);
  shell.className='error lost';
  shell.setAttribute('role','alert');
  notice.textContent='Браузер прервал отрисовку WebGL. Закройте лишние вкладки и запустите игру снова. Для кампании выберите «Продолжить», для своего мира — «Песочница». Несохранённый прогресс может быть потерян.';
  const again=shell.querySelector('#retry');
  again.onclick=()=>location.reload();
  again.focus();
},{capture:true,once:true});
const progress=p=>document.querySelector('#amount').style.width=Math.max(8,Math.min(100,p))+'%';
async function ashbellResponse(file) {
  const dat=assets[file]; if(!dat)throw new Error('Файл не найден: '+file);
  let bytes;
  if(Uint8Array.fromBase64)bytes=Uint8Array.fromBase64(dat);
  else {
    const raw=atob(dat);bytes=new Uint8Array(raw.length);
    for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i);
  }
  const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
  return new Response(stream,{headers:{'Content-Type':file.endsWith('.wasm')?'application/wasm':'application/octet-stream','Content-Length':String(sizes[file])}});
}
function showError(error){if(lostGL)return;console.error(error);shell.className='error';notice.textContent='Не удалось запустить веб-версию. Откройте файл в актуальном Chrome или Firefox с WebGL 2 либо запустите сборку для компьютера. '+(error.message||String(error))}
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
    z = pack(f)
    if gzip.decompress(z) != f:
        raise ValueError(f"Embedded file changed: {key}")
    html += (
        '<script>assets["'
        + key
        + '"]="'
        + b64(z)
        + '";document.currentScript.remove()</script>\n'
    )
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
  const touch=window.matchMedia('(pointer:coarse)').matches && navigator.maxTouchPoints>0;
  const args=touch?['--','--touch']:framed?['--','--drag-look']:[];
  const engine=new Engine({canvas:canvasEl,canvasResizePolicy:2,args:args,executable:'index',ensureCrossOriginIsolationHeaders:false,gdextensionLibs:[],focusCanvas:true,experimentalVK:false,persistentPaths:persistent?['/userfs']:[],fileSizes:sizes});
  const watcher=setTimeout(()=>{if(!shell.classList.contains('off')&&!lostGL)notice.textContent='Идёт подготовка мира. Первый запуск может занять немного времени…'},5800);
  await engine.startGame({onProgress:(now,max)=>{if(max>0)progress(15+79*now/max)}});
  clearTimeout(watcher);
  for(const name in assets)delete assets[name];
  if(lostGL)return;
  progress(100);canvasEl.focus();
  requestAnimationFrame(()=>requestAnimationFrame(()=>{if(lostGL)return;document.title=editionTitle;shell.classList.add('off');setTimeout(()=>{if(!lostGL)shell.remove()},440)}));
  canvasEl.addEventListener('contextmenu',e=>e.preventDefault());
  canvasEl.addEventListener('pointerdown',()=>canvasEl.focus());
  window.addEventListener('keydown',e=>{if(e.key==='F5' && document.activeElement===canvasEl)e.preventDefault()},true);
})().catch(showError);
</script></body></html>"""
)
html = html.replace(
    "</head>",
    "<!--"
    + (root / "Ashbell/licenses/godot-license.txt").read_text().replace("--", "—")
    + "-->\n</head>",
)
dest.write_text(html, encoding="utf8")
print(dest.name, dest.stat().st_size)
