// Export the browser game's static data tables to JSON for the Godot port.
const {JSDOM}=require('jsdom');const fs=require('fs');
const [,,file,outdir]=process.argv;
const NAMES='ZD CITIES LINES HW PJ PROV_PARTIES FED_PARTIES DIST MID KW CARP TRP PRESETS FED_POL EXPO HUB SEC FN LN MODEN MOMENTS CAMPUS HOSP JOBSITE PLANT LM REG WS0 EMS0 BB0 PMIN0 SHORE SIMCOE GB DAYS POLN PRESET_N FAMILY WHATIF GOEX GDP0 MODELS WXN MONTHS TRKC BENCH'.split(' ');
let html=fs.readFileSync(file,'utf8').replace(/<link[^>]*fonts[^>]*>/g,'');
html=html.replace('/* ============ boot ============ */',`window.__D={${NAMES.map(n=>`${n}:(typeof ${n}!=='undefined'?${n}:null)`).join(',')}};\n/* ============ boot ============ */`);
const dom=new JSDOM(html,{runScripts:'dangerously',url:'https://local/',beforeParse(w){
  const ctx=new Proxy({},{get:(t,k)=>k in t?t[k]:(k==='measureText'?()=>({width:10}):/^create/.test(k)?()=>({addColorStop(){}}):k==='getImageData'?()=>({data:new Uint8ClampedArray(4)}):typeof k==='string'&&/^[a-z]/.test(k)&&!/Style|font|line|global|text|shadow|image|direction|filter/.test(k)?()=>{}:undefined),set:(t,k,v)=>{t[k]=v;return true}});
  w.HTMLCanvasElement.prototype.getContext=()=>ctx;w.Path2D=class{moveTo(){}lineTo(){}closePath(){}rect(){}arc(){}addPath(){}};
  w.ResizeObserver=class{observe(){}};w.matchMedia=()=>({matches:false,addEventListener(){}});w.requestAnimationFrame=()=>0;w.fetch=()=>Promise.reject('offline');
  w.DecompressionStream=globalThis.DecompressionStream;w.Response=globalThis.Response;w.Blob=globalThis.Blob;w.localStorage.setItem('ror-tour-done','1');
}});
setTimeout(()=>{const D=dom.window.__D;const missing=NAMES.filter(n=>D[n]==null);if(missing.length)console.log('missing',missing);
 // drop generated projects, keep only base data
 D.PJ=D.PJ.filter(p=>!p.gen);D.LINES=D.LINES.filter(l=>!(l.id||'').match(/^g\d/));D.HW=D.HW.filter(h=>!(h.id||'').match(/^g\d/));
 fs.writeFileSync(outdir+'/tables.json',JSON.stringify(D));console.log('wrote',fs.statSync(outdir+'/tables.json').size);process.exit(0)},800);
