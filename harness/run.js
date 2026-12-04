// Headless reference run of the browser game: node run.js <htmlfile> <seed> <years> <out.json>
const {JSDOM}=require('jsdom');const fs=require('fs');
const [,,file,seed='2026',years='100',out='ref.json']=process.argv;
let html=fs.readFileSync(file,'utf8').replace(/<link[^>]*fonts[^>]*>/g,'');
const dom=new JSDOM(html,{runScripts:'dangerously',pretendToBeVisual:true,url:'https://local/',beforeParse(w){
  const ctx=new Proxy({},{get:(t,k)=>k in t?t[k]:(k==='measureText'?()=>({width:10}):k==='createLinearGradient'||k==='createRadialGradient'||k==='createPattern'?()=>({addColorStop(){}}):k==='getImageData'?()=>({data:new Uint8ClampedArray(4)}):typeof k==='string'&&/^[a-z]/.test(k)&&!/Style|font|line|global|text|shadow|image|direction|filter/.test(k)?()=>{}:undefined),set:(t,k,v)=>{t[k]=v;return true}});
  w.HTMLCanvasElement.prototype.getContext=()=>ctx;
  w.Path2D=class{moveTo(){}lineTo(){}closePath(){}rect(){}arc(){}addPath(){}};w.ResizeObserver=class{observe(){}};w.matchMedia=()=>({matches:false,addEventListener(){}});
  w.requestAnimationFrame=()=>0;w.AudioContext=undefined;w.fetch=()=>Promise.reject('offline');
  w.DecompressionStream=globalThis.DecompressionStream;w.Response=globalThis.Response;w.Blob=globalThis.Blob;
  w.localStorage.setItem('ror-tour-done','1');
}});
const w=dom.window;
(async()=>{
  await new Promise(r=>setTimeout(r,500));
  const R=w.ROR;R.newGame(+seed,2026+ +years);
  for(let i=0;i<+years;i++){await R.step();}
  const st=R.st;
  fs.writeFileSync(out,JSON.stringify({seed:+seed,hist:st.hist,year:st.year},null,0));
  const h=st.hist[st.hist.length-1];console.log('year',st.year,'hist',st.hist.length,JSON.stringify(h).slice(0,600));
  process.exit(0);
})().catch(e=>{console.error(e);process.exit(1)});
