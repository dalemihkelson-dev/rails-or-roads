@ -2460,0 +2461,122 @@
/* ================= v6: draw your own lines, demand flows, newspaper, challenges, Toronto events ================= */
// ---------- sim side (no DOM): custom lines ----------
const LKIND={subway:{n:'Subway (tunnel)',k:'subway',rate:1.1,yrs:11,w:1,col:'#00838f'},elev:{n:'Elevated metro',k:'subway',rate:.45,yrs:7,w:.95,col:'#6a3d9a'},lrt:{n:'LRT',k:'lrt',rate:.28,yrs:8,w:1,col:'#2b8a86'},brt:{n:'BRT busway',k:'brt',rate:.045,yrs:4,w:1,col:'#b5651d'},rail:{n:'Regional rail',k:'go',rate:.06,yrs:6,w:1,col:'#5b6e7a'}};
const uniq=a=>[...new Set(a)];
function lineLenKm(pts){let L=0;for(let i=1;i<pts.length;i++)L+=km(pts[i-1],pts[i]);return L}
function customCost(type,pts){const t=LKIND[type],L=lineLenKm(pts);const stations=pts.length;return{L,cost:+(L*t.rate+stations*(type==='subway'?.12:type==='elev'?.06:type==='lrt'?.03:.005)).toFixed(2),yrs:t.yrs+(L>25?2:0),opex:+(L*t.rate*.012+.01).toFixed(3)}}
function ridersOn(l,net,m){const w=KW[l.kind]*(l.w||1);let r=0;for(const i of l.zs){const tot=l.kind==='go'||l.kind==='up'?net.GO[i]:net.RT[i];if(tot>0)r+=m.ridesZ[i]*Math.min(1,w/tot)*(l.kind==='go'?.45:1)}return Math.round(r*2e6)}
function forecastLine(type,pts){if(!st||!st.last||pts.length<2)return null;const t=LKIND[type];
 const m0=travel(network());const l={id:'__fc',name:'',kind:t.k,color:'#000',status:'open',pts,zs:uniq(pts.map(nearest)),w:t.w};LINES.push(l);let m1,n1;try{n1=network();m1=travel(n1)}finally{LINES.pop()}
 const d=Math.max(0,m1.rides-m0.rides);return{perDay:ridersOn(l,n1,m1),newTrips:Math.round(d*2e6),zones:l.zs,share:m1.share.map((s,i)=>s-m0.share[i])}}
function lineRidersNow(id){const l=LINE_BY_PROJ[id];if(!l||!st.last||!st.last.net||st.proj[id].status!=='open')return 0;return ridersOn(l,st.last.net,st.last.m)}
{const _rg=registerGen;registerGen=function(g){_rg(g);if(g.line&&g.line.custom){const l=LINE_BY_PROJ[g.p.id];if(l)l.zs=uniq(l.zs)}}}
function addCustomLine(type,pts,name,color,build){const t=LKIND[type],c=customCost(type,pts),y=st.year;const id='gu'+st.gen.length+'_'+y;
 const g={p:{id,name,side:'t',by:'you',cost:c.cost,yrs:c.yrs,opex:c.opex,risk:type==='subway'?1.1:.8,line:id,desc:`Your own ${t.n.toLowerCase()}: ${Math.round(c.L)} km, ${pts.length} stations.`,gen:1,custom:1},line:{id,name,kind:t.k,color,status:'proposed',pts,proj:id,custom:1,w:t.w,stns:pts.length}};
 st.gen.push(g);registerGen(g);st.proj[id]={status:'proposed',spent:0,by:null};if(build)startProject(id,'you');return id}
// ---------- sim side: challenges with stars ----------
const CHAL=[
 ['relief','🚇','Downtown relief','Get downtown trains under 92% full',2040,()=>(st.crowd||1)<.92],
 ['tame','🛣️','Tame the traffic','Bring rush-hour delay under +25%',2045,()=>st.tti&&st.hist[st.hist.length-1].tti<1.25],
 ['barrie','🏞️','Barrie on board','Get Barrie & South Simcoe to a 10% transit share',2050,()=>st.last.m.share[ZI.ba]>=.10],
 ['carbon','🌿','Half the carbon','Cut transport CO₂ in half',2060,()=>st.hist[st.hist.length-1].co2<=st.hist[0].co2*.5],
 ['builder','🏗️','Build, build, build','Open 8 new rapid transit projects with debt under $25B',2045,()=>Object.entries(st.proj).filter(([id,s])=>s.status==='open'&&s.opened>2026&&PI[id]&&PI[id].side==='t'&&(PI[id].line||PI[id].custom)).length>=8&&st.debt<25],
 ['mine','✏️','Your own line','Open a line you drew yourself, carrying 50,000 riders a day',2045,()=>Object.entries(st.proj).some(([id,s])=>s.status==='open'&&PI[id]&&PI[id].custom&&lineRidersNow(id)>=50000)]];
function v6Ensure(){if(!st.v6)st.v6={chal:null,stars:0,fc:{},paperY:null}}
function chalYear(){v6Ensure();const C=st.v6.chal;if(!C||C.done)return;const d=CHAL.find(x=>x[0]===C.id);if(!d)return;let ok=false;try{ok=d[5]()}catch(e){}
 if(ok){let s=1;if(st.year<=d[4]-5)s=2;if(s===2&&st.approval>=55)s=3;C.done=st.year;C.stars=s;st.buzz+=2;news(`Challenge complete: ${d[2]} in ${st.year}, ${s} star${s>1?'s':''}.`);if(st.v5)st.v5.chron.unshift({y:st.year,ic:'⭐',t:'Challenge complete: '+d[2],c:'★'.repeat(s)});C.toast=1}
 else if(st.year>d[4]){C.done=st.year;C.stars=0;news(`Challenge failed: ${d[2]} was not done by ${d[4]}.`)}}
function v6Year(){v6Ensure();chalYear()}
// ---------- more Toronto-flavoured decision events ----------
EVT.push(
 ['raccoon','🦝','Raccoons in the signal room',y=>true,c=>`A family of raccoons has moved into a signal room and chewed through cables. Trains are running on manual control and the internet is in love with them.`,[
  ['Raccoon-proof every signal room','$0.05B. No more furry outages, and a viral thank-you video.',c=>{st.debt+=.05;st.buzz+=.5}],
  ['Patch it and hope','Free today. Expect more delays and more raccoons.',c=>{if(st.v4)st.v4.backlog+=.5;st.shareShock-=.05}]],0],
 ['gardiner','🚧','The expressway is closed again',y=>true,c=>`Emergency repairs close the downtown expressway for three weekends in a row. Talk radio is melting down.`,[
  ['Run free trains during closures','$0.06B. Some drivers try the train and like it.',c=>{st.debt+=.06;st.shareShock+=.1;st.buzz+=.5}],
  ['Let drivers find their own way','Free, but the traffic jams are legendary.',c=>{st.buzz-=1.5}]],0],
 ['cell','📶','No cell service underground',y=>y>2026,c=>`Riders still lose signal between stations, and safety advocates say it is dangerous.`,[
  ['Pay for full coverage','$0.1B. Riders feel safer and happier.',c=>{st.debt+=.1;if(st.v4)st.v4.safe+=3;st.buzz+=1}],
  ['Leave it to the phone companies','Free. Coverage arrives slowly, if at all.',c=>{}]],0],
 ['bunch','🚌','Buses arriving in packs',y=>true,c=>`Riders wait 25 minutes, then three buses show up at once. The photos are everywhere.`,[
  ['Signal priority and headway control','$0.08B. Buses spread out and trips get faster.',c=>{st.debt+=.08;for(let i=0;i<N;i++)st.asc[i]+=.006}],
  ['Add more buses','$0.12B. Shorter waits, though the packs remain.',c=>{st.debt+=.12;st.buzz+=1}]],0],
 ['parade','🏆','A championship parade',y=>true,c=>`A local team finally won it all. A million fans are heading downtown tomorrow.`,[
  ['Run every train and bus','A little overtime and an unforgettable day.',c=>{st.debt+=.02;st.buzz+=2;st.shareShock+=.05}],
  ['Normal service','Packed platforms and angry fans.',c=>{st.buzz-=1;if(st.v4)st.v4.safe-=2}]],0]);
// ---------- UI: draw-a-line tool ----------
let DRAW=null;
const LCOLS=['#00838f','#6a3d9a','#d81b60','#2e7d32','#ef6c00','#1565c0','#8d6e63','#c62828'];
function drawStart(){if(DRAW)return drawCancel();DRAW={type:'subway',pts:[],name:'',color:LCOLS[(st.gen.filter(g=>g.p.custom).length)%LCOLS.length],fc:null};const b=$('#bDraw');if(b)b.setAttribute('aria-pressed','true');if(speed>0)setSpeed(0);drawPanel();CV.dirty=true}
function drawCancel(){DRAW=null;const p=$('#drawP');if(p)p.remove();const b=$('#bDraw');if(b)b.setAttribute('aria-pressed','false');CV.dirty=true}
function snapPt(sx,sy){if(OSM.stn&&ZL()>=2.4){for(const sn of OSM.stn){if(sn.f)continue;const [x,y]=toScr(sn.x,sn.y);if(Math.hypot(x-sx,y-sy)<10)return{ll:[sn.x/KX+LON0,LAT1-sn.y/K],n:sn.n}}}const [wx,wy]=toWorld(sx,sy);return{ll:[wx/KX+LON0,LAT1-wy/K],n:null}}
function drawAdd(p){const s=snapPt(p[0],p[1]);DRAW.pts.push(s.ll);DRAW.names=DRAW.names||[];DRAW.names.push(s.n);drawUpdate()}
function drawUpdate(){const D=DRAW;D.fc=D.pts.length>=2?forecastLine(D.type,D.pts):null;drawPanel();CV.dirty=true}
function autoName(){const D=DRAW;if(D.pts.length<2)return'';const a=ZD[nearest(D.pts[0])].name.split(/[ ,&]/)[0],b=ZD[nearest(D.pts[D.pts.length-1])].name.split(/[ ,&]/)[0];const n=st.gen.filter(g=>g.p.custom).length+7;return a===b?`Line ${n} ${a}`:`Line ${n} ${a}–${b}`}
function drawPanel(){const D=DRAW;let el=$('#drawP');if(!el){el=document.createElement('div');el.id='drawP';el.className='drawp';$('#mapbox').appendChild(el);el.addEventListener('click',drawClick);el.addEventListener('change',drawChange);el.addEventListener('input',e=>{if(e.target.id==='dName')DRAW.name=e.target.value})}
 const c=D.pts.length>=2?customCost(D.type,D.pts):null,f=D.fc;const fin=st.last.fin;const zs=f?f.zones.map(i=>ZD[i].name.split(/[,&]/)[0].trim()):[];
 const cpk=c&&f?c.cost*1e9/Math.max(1,f.perDay*300*30):null;const nt=f?f.newTrips:0; // capital cost per ride over 30 years
 const grade=cpk==null?'':cpk<4?['A','Great value','good']:cpk<9?['B','Solid','good']:cpk<18?['C','Pricey','warn']:['D','Very expensive per rider','bad'];
 el.innerHTML=`<div class="dhead"><b>✏️ Draw a line</b><button class="btn" data-d="x" aria-label="Close">✕</button></div>
 <div class="dtypes">${Object.entries(LKIND).map(([k,t])=>`<button class="btn" data-type="${k}" aria-pressed="${D.type===k}">${t.n}</button>`).join('')}</div>
 ${D.pts.length<2?`<p class="note">Click the map to place stations, in order. Clicking near an existing station makes it a transfer point. Zoom in for precision.</p>`:`
 <div class="dstats"><div><span>Length</span><b>${c.L.toFixed(1)} km</b></div><div><span>Stations</span><b>${D.pts.length}</b></div><div><span>Cost</span><b>${B(c.cost)}</b></div><div><span>Build time</span><b>${c.yrs}+ yrs</b></div><div><span>Riders</span><b>${f?(f.perDay/1000).toFixed(f.perDay<10000?1:0)+'k/day':'…'}</b></div><div><span>Value</span><b class="${grade[2]||''}">${grade[0]||''}</b></div></div>
 <p class="note">${grade[1]?grade[1]+'. ':''}${nt?`About ${(nt/1000).toFixed(nt<10000?1:0)}k of those are new transit trips. `:''}Serves ${esc(zs.join(', '))}. ${D.names&&D.names.filter(Boolean).length?'Transfers at '+esc(uniq(D.names.filter(Boolean)).slice(0,4).join(', '))+'. ':''}Real projects here usually open late.</p>
 <div class="drow"><input id="dName" placeholder="${esc(autoName())}" value="${esc(D.name)}" aria-label="Line name" maxlength="40"><span class="dcols">${LCOLS.map(cl=>`<button data-col="${cl}" aria-label="Colour" aria-pressed="${D.color===cl}" style="background:${cl}"></button>`).join('')}</span></div>`}
 <div class="dbtns"><button class="btn" data-d="undo" ${D.pts.length?'':'disabled'}>Undo</button><button class="btn" data-d="prop" ${D.pts.length<2?'disabled':''}>Save as proposal</button><button class="btn go" data-d="build" ${D.pts.length<2?'disabled':''}>Start building</button></div>`}
function drawClick(e){const b=e.target.closest('button');if(!b)return;const D=DRAW;if(b.dataset.type){D.type=b.dataset.type;drawUpdate();return}if(b.dataset.col){D.color=b.dataset.col;drawPanel();CV.dirty=true;return}
 const a=b.dataset.d;if(a==='x')return drawCancel();if(a==='undo'){D.pts.pop();D.names&&D.names.pop();return drawUpdate()}
 if(a==='prop'||a==='build'){const name=(D.name||autoName()).trim();const id=addCustomLine(D.type,D.pts,name,D.color,a==='build');v6Ensure();if(D.fc)st.v6.fc[id]=D.fc.perDay;const ok=a==='build'&&st.proj[id].status!=='proposed';drawCancel();
  toast(`<b>${esc(name)}</b>${ok?'Construction starts. Watch for it in the outliner.':'Saved to Projects as a proposal.'}`,'big');if(typeof chime==='function')try{chime()}catch(e){}render()}}
function drawChange(e){}
{const _cc=cvClick;cvClick=function(p){if(DRAW){drawAdd(p);return}_cc(p)}}
// draft drawing and custom station dots
{const _co=cvDrawOverlays;cvDrawOverlays=function(c,z,s,v){_co(c,z,s,v);try{v6Overlay(c)}catch(e){}}}
function v6Overlay(c){const z=ZL();scrCtx(c);
 // flows map mode
 if($('#selLayer').value==='flows'&&st.last){const m=st.last.m,F=[];for(let i=0;i<N;i++)for(let j=0;j<N;j++){if(i===j)continue;const f=st.z[i].pop*st.z[j].jobs*Math.exp(-DIST[i][j]/22);F.push([f,i,j])}F.sort((a,b)=>b[0]-a[0]);const top=F.slice(0,46),mx=top[0][0];
  for(const [f,i,j] of top.reverse()){const [x1,y1]=toScr(...P(ZD[i].lo,ZD[i].la)),[x2,y2]=toScr(...P(ZD[j].lo,ZD[j].la));const sh=m.sp&&m.sp[i]?m.sp[i][j]:m.share[i];const mxp=(x1+x2)/2+(y2-y1)*.18,myp=(y1+y2)/2-(x2-x1)*.18;c.strokeStyle=colorScale(1-sh/.5);c.globalAlpha=.75;c.lineWidth=1.2+7*f/mx;c.lineCap='round';c.beginPath();c.moveTo(x1,y1);c.quadraticCurveTo(mxp,myp,x2,y2);c.stroke();
   const ax=.25*x1+.5*mxp+.25*x2,ay=.25*y1+.5*myp+.25*y2;c.globalAlpha=.9;c.fillStyle=c.strokeStyle;c.beginPath();c.arc(ax,ay,1.5+2*f/mx,0,7);c.fill()}c.globalAlpha=1}
 // stations on your own lines
 for(const g of st.gen){if(!g.p.custom)continue;const l=LINE_BY_PROJ[g.p.id];if(!l)continue;const s_=st.proj[g.p.id].status;if(s_==='cancelled')continue;const r=z>2?5:3.5;
  l.pts.forEach((q,k)=>{const [x,y]=toScr(...P(q[0],q[1]));c.fillStyle=s_==='open'?'#fff':PAL.land;c.strokeStyle=l.color;c.lineWidth=2.4;c.beginPath();c.arc(x,y,r,0,7);c.fill();c.stroke()});
  if(z>=1){const q=l.pts[Math.floor(l.pts.length/2)],[x,y]=toScr(...P(q[0],q[1]));cvLabels(c,[{x,y:y-10,t:l.name+(s_==='open'?` · ${(lineRidersNow(g.p.id)/1000).toFixed(0)}k riders/day`:s_==='building'?' (building)':' (proposed)'),pri:70,sz:12,w:700,al:'center',col:l.color}],1)}}
 // the draft line
 if(DRAW&&DRAW.pts.length){const D=DRAW,sp=D.pts.map(q=>toScr(...P(q[0],q[1])));c.lineJoin='round';c.lineCap='round';c.strokeStyle='#fff';c.lineWidth=9;c.beginPath();sp.forEach(([x,y],k)=>k?c.lineTo(x,y):c.moveTo(x,y));c.stroke();c.strokeStyle=D.color;c.lineWidth=5;c.setLineDash(D.type==='brt'?[10,6]:[]);c.stroke();c.setLineDash([]);
  sp.forEach(([x,y],k)=>{c.fillStyle='#fff';c.strokeStyle=D.color;c.lineWidth=3;c.beginPath();c.arc(x,y,k===0||k===sp.length-1?7:5.5,0,7);c.fill();c.stroke()});
  if(D.fc){const lab=D.fc.zones.slice(0,6).map(i=>{const [x,y]=toScr(...P(ZD[i].lo,ZD[i].la));const d=D.fc.share[i]*100;return{x,y:y+22,t:(d>=0?'+':'')+d.toFixed(1)+' pts transit',pri:40,sz:11,w:700,al:'center',col:'#1f6fb2'}});cvLabels(c,lab,1)}}}
// keep the dynamic layer drawing while drafting
{const t=setInterval(()=>{if(DRAW)CV.dirty=CV.dirty||false},500)}
document.addEventListener('keydown',e=>{if(!DRAW)return;if(e.key==='Escape')drawCancel();else if((e.key==='z'&&(e.ctrlKey||e.metaKey))||e.key==='Backspace'){if(e.target.closest('input'))return;e.preventDefault();DRAW.pts.pop();DRAW.names&&DRAW.names.pop();drawUpdate()}});
// ---------- UI: newspaper front page ----------
const TEAMS=[['Leafs','lose in the first round again, and fans say next year is the year'],['Raptors','win a thriller at the buzzer'],['Blue Jays','sell out the dome for a playoff run'],['TFC','draw at home in the rain'],['Argos','win the Grey Cup and hold a parade'],['Leafs','actually win a playoff round, and the city loses its mind']];
const CLASS=['FOR RENT: parking spot near Union. $450/month. Serious inquiries only.','LOST: one Presto card, sentimental value.','WANTED: roommate who does not mind the streetcar bell at 5 AM.','FOR SALE: winter tires, used once (the city plowed that year).','FREE: couch on the curb. You will need a truck. Good luck.','SEEKING: anyone who has seen the 501 on time.'];
function paper(force){if(!st||!st.hist.length)return;v6Ensure();const y=st.year,r=R(st.seed,'paper',y),h=st.hist[st.hist.length-1],p=st.hist[st.hist.length-2]||h;
 const ny=st.news.filter(n=>n.y===y).map(n=>n.txt);const pri=t=>/opens|open\b|ribbon/i.test(t)?5:/strike|blackout|flood|derail|stabbing|failure/i.test(t)?4:/elect|premier|mayor|wins/i.test(t)?3:/Challenge|Ambition|chose/i.test(t)?2:1;
 const sorted=ny.slice().sort((a,b)=>pri(b)-pri(a));const lead=sorted[0]||`A quiet year on the roads and rails`;const split=s=>{const m=s.match(/^(.+?[.!?])\s+(.*)$/);return m?[m[1],m[2]]:[s,'']};const [hl,sub]=split(lead);
 const ag=st.agents.find(a=>a.log&&a.log[0]&&a.log[0].y===y)||st.agents[Math.floor(r()*st.agents.length)];const tm=TEAMS[Math.floor(r()*TEAMS.length)],cl=CLASS[Math.floor(r()*CLASS.length)];
 const dd=(a,b,f,g)=>{const x=a-b;return`${f(a)} <small class="${(x>0)===g?'up':'dn'}">${x>=0?'▲':'▼'}${f(Math.abs(x))}</small>`};
 $('#modal').innerHTML=`<div class="modal" id="papM"><div class="paper"><div class="mast"><div class="mtop"><span>Vol. ${y-2025}</span><span>${y}</span><span>$${(2.5+(y-2026)*.06).toFixed(2)}</span></div><h1>The Horseshoe Herald</h1><div class="mtop"><span>Toronto · Hamilton · Barrie · Waterloo · Niagara · Durham · Peterborough</span></div></div>
 <h2 class="hl">${esc(hl.replace(/\.$/,''))}</h2>${sub?`<p class="dek">${esc(sub)}</p>`:''}
 <div class="pcols"><div class="pc"><h4>Also this year</h4>${sorted.slice(1,5).map(t=>`<p>${esc(split(t)[0])}</p>`).join('')||'<p>Commuters commuted. Nothing else of note.</p>'}</div>
 <div class="pc"><h4>By the numbers</h4><table class="pnum"><tr><td>People</td><td>${dd(h.pop,p.pop,v=>v.toFixed(2)+'M',true)}</td></tr><tr><td>Transit share</td><td>${dd(h.share*100,p.share*100,v=>v.toFixed(1)+'%',true)}</td></tr><tr><td>Rush-hour delay</td><td>${dd((h.tti-1)*100,(p.tti-1)*100,v=>Math.round(v)+'%',false)}</td></tr><tr><td>Commute</td><td>${dd(h.avgT,p.avgT,v=>v.toFixed(1)+'m',false)}</td></tr><tr><td>Debt</td><td>${B(h.debt)}</td></tr><tr><td>Approval</td><td>${Math.round(h.appr)}%</td></tr></table><h4>Sports</h4><p>The ${tm[0]} ${tm[1]}.</p></div>
 <div class="pc"><h4>Letters</h4><p class="ltr">“${esc(ag&&ag.log&&ag.log[0]?ag.log[0].txt:'I just want my bus to come on time.')}”<br><span>— ${esc(ag?ag.n:'A reader')}, ${esc(ag&&ag.h!=null?ZD[ag.h].name.split(/[,&]/)[0]:'Toronto')}</span></p><h4>Classifieds</h4><p class="cls">${esc(cl)}</p></div></div>
 <div class="pfoot"><label><input type="checkbox" id="papAuto" ${store.get('ror-paper-off')?'':'checked'}> Deliver every five years and when lines open</label><button class="btn go" id="papX">Back to work</button></div></div></div>`;
 $('#papX').onclick=()=>$('#modal').innerHTML='';$('#papAuto').onchange=e=>store.set('ror-paper-off',e.target.checked?0:1);$('#papM').onclick=e=>{if(e.target.id==='papM')$('#modal').innerHTML=''};st.v6.paperY=y}
function paperAuto(){v6Ensure();const y=st.year;if(st.v6.paperY===y||store.get('ror-paper-off')||st.over||TL||$('#evbox')||($('#modal')&&$('#modal').innerHTML))return;const op=(st.justOpened||[]).some(id=>PI[id]&&PI[id].line);if(y>2026&&(y%5===0||op))paper()}
// ---------- UI: challenges card ----------
function starsGet(){return store.get('ror-stars')||{}}
function chalCard(){v6Ensure();const C=st.v6.chal,S=starsGet();
 if(C){const d=CHAL.find(x=>x[0]===C.id);const st_=C.done?(C.stars?'★'.repeat(C.stars)+'☆'.repeat(3-C.stars)+` · done in ${C.done}`:'Failed'):`${d[4]-st.year} years left · 2 stars if done by ${d[4]-5}, 3 stars with approval of 55% or more`;return`<div class="sec chal"><h3>${d[1]} Challenge: ${esc(d[2])}</h3><p class="note">${esc(d[3])} by ${d[4]}. ${st_}</p></div>`}
 if(st.year>2027)return'';
 return`<div class="sec chal"><h3>⭐ Take a challenge</h3><p class="note">Optional. Pick one now and earn up to three stars. Your best stars are kept on this device.</p><div class="chg">${CHAL.map(x=>`<button class="btn" data-chal="${x[0]}" title="${esc(x[3])} by ${x[4]}"><span>${x[1]} ${esc(x[2])}</span><em>${'★'.repeat(S[x[0]]||0)}${'☆'.repeat(3-(S[x[0]]||0))}</em></button>`).join('')}</div></div>`}
{const _pp=planPane;planPane=function(){return chalCard()+_pp()}}
$('#pane').addEventListener('click',e=>{const b=e.target.closest('[data-chal]');if(b){v6Ensure();st.v6.chal={id:b.dataset.chal,from:st.year};render()}});
function chalNotify(){v6Ensure();const C=st.v6.chal;if(C&&C.toast){C.toast=0;const d=CHAL.find(x=>x[0]===C.id);const S=starsGet();if((S[C.id]||0)<C.stars){S[C.id]=C.stars;store.set('ror-stars',S)}toast(`<b>${'⭐'.repeat(C.stars)} Challenge complete</b>${esc(d[2])}`,'big');if(typeof confetti==='function')try{confetti()}catch(e){}}}
// ---------- hooks ----------
{const _r=render;render=function(){_r();try{v6Ensure();chalNotify();paperAuto();v6Buttons()}catch(err){console.warn(err)}}}
function v6Buttons(){const mt=$('.maptools');if(mt&&!$('#bDraw')){const b=document.createElement('button');b.className='btn';b.id='bDraw';b.title='Draw your own line';b.setAttribute('aria-label','Draw your own line');b.setAttribute('aria-pressed','false');b.textContent='✏️';b.onclick=drawStart;mt.insertBefore(b,mt.children[3]||null)}
 if(!$('#bPaper')){const h=$('#bLedger');if(h){const b=document.createElement('button');b.className='btn';b.id='bPaper';b.title='This year\'s newspaper';b.setAttribute('aria-label','Newspaper');b.textContent='📰';b.onclick=()=>paper(true);h.before(b)}}}
{const sel=$('#selLayer');const o=document.createElement('option');o.value='flows';o.textContent='Colour: demand flows';sel.appendChild(o)}
MM.splice(2,0,['flows','🧭','Demand flows']);
