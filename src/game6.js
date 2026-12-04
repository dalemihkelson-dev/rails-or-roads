
{
/* ============ utilities ============ */
const $=s=>document.querySelector(s);
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const B=v=>(v<0?'−':'')+'$'+Math.abs(v).toFixed(Math.abs(v)>=10?1:2)+'B';
function mulberry(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
function hash(s){let h=2166136261;for(const c of String(s)){h^=c.charCodeAt(0);h=Math.imul(h,16777619)}return h>>>0}
const R=(...k)=>mulberry(hash(k.join('|')));
function poisson(mean,r){let L=Math.exp(-mean),k=0,p=1;do{k++;p*=r()}while(p>L&&k<200);return k-1}
const LON0=-80.62,LAT1=44.50,K=793.6,KX=0.723*K,MAPH=1190;
const P=(lo,la)=>[(lo-LON0)*KX,(LAT1-la)*K];
const km=(a,b)=>Math.hypot((a[0]-b[0])*80.4,(a[1]-b[1])*111.1);

/* ============ data: zones & cities (2026 base, millions) ============ */
const ZD=[
 {id:'tey',name:'Toronto & East York',lo:-79.385,la:43.665,pop:1.02,jobs:.98,share:.50,tti:1.55,intra:4,cap:1.35,green:0,art:1300,park:14,prj:1.0,act:0.32,bike:140,price:1.05},
 {id:'ny',name:'North York',lo:-79.415,la:43.765,pop:.76,jobs:.42,share:.30,tti:1.50,intra:6,cap:1.0,green:0,art:1500,park:4,prj:1.0,act:0.1,bike:45,price:1.1},
 {id:'sc',name:'Scarborough',lo:-79.24,la:43.775,pop:.70,jobs:.23,share:.27,tti:1.40,intra:7,cap:.88,green:5,art:1500,park:2,prj:1.0,act:0.07,bike:25,price:0.85},
 {id:'et',name:'Etobicoke & York',lo:-79.52,la:43.68,pop:.72,jobs:.29,share:.25,tti:1.45,intra:6,cap:.92,green:0,art:1300,park:2,prj:1.0,act:0.09,bike:30,price:0.95},
 {id:'mi',name:'Mississauga',lo:-79.65,la:43.59,pop:.79,jobs:.50,share:.15,tti:1.40,intra:8,cap:1.0,green:5,art:1700,park:3,prj:1.1,act:0.06,bike:70,price:0.95},
 {id:'br',name:'Brampton & Caledon',lo:-79.76,la:43.71,pop:.83,jobs:.25,share:.12,tti:1.35,intra:8,cap:1.0,green:250,art:1400,park:1,prj:1.6,act:0.04,bike:40,price:0.95},
 {id:'va',name:'Vaughan',lo:-79.53,la:43.83,pop:.36,jobs:.26,share:.07,tti:1.40,intra:8,cap:.45,green:120,art:1000,park:1,prj:1.4,act:0.03,bike:30,price:1.25},
 {id:'mk',name:'Markham',lo:-79.30,la:43.87,pop:.37,jobs:.21,share:.09,tti:1.35,intra:8,cap:.48,green:90,art:950,park:1,prj:1.4,act:0.04,bike:40,price:1.25},
 {id:'rh',name:'Richmond Hill, Aurora & Newmarket',lo:-79.43,la:43.90,pop:.55,jobs:.21,share:.08,tti:1.30,intra:9,cap:.65,green:200,art:1100,park:1,prj:1.3,act:0.04,bike:30,price:1.2},
 {id:'du',name:'Durham',lo:-78.95,la:43.90,pop:.79,jobs:.29,share:.07,tti:1.25,intra:10,cap:.90,green:350,art:1600,park:1,prj:2.0,act:0.04,bike:40,price:0.85},
 {id:'ha',name:'Halton',lo:-79.77,la:43.42,pop:.68,jobs:.34,share:.08,tti:1.30,intra:9,cap:.80,green:220,art:1400,park:1,prj:1.8,act:0.05,bike:50,price:1.15},
 {id:'hm',name:'Hamilton',lo:-79.88,la:43.24,pop:.60,jobs:.29,share:.10,tti:1.20,intra:7,cap:.70,green:150,art:1300,park:2,prj:1.1,act:0.1,bike:50,price:0.75},
 {id:'pb',name:'Peterborough',lo:-78.32,la:44.30,pop:.13,jobs:.06,share:.04,tti:1.10,intra:7,cap:.17,green:60,art:500,park:1,prj:0.8,act:0.1,bike:20,price:0.6},
 {id:'ba',name:'Barrie & South Simcoe',lo:-79.69,la:44.33,pop:.33,jobs:.14,share:.03,tti:1.15,intra:8,cap:.38,green:200,art:900,park:1,prj:1.7,act:.05,bike:25,price:0.75},
 {id:'gu',name:'Guelph & Wellington',lo:-80.25,la:43.55,pop:.17,jobs:.09,share:.06,tti:1.12,intra:7,cap:.2,green:60,art:600,park:1,prj:1.4,act:.09,bike:30,price:0.8},
 {id:'ni',name:'Niagara Region',lo:-79.24,la:43.12,pop:.50,jobs:.21,share:.03,tti:1.12,intra:10,cap:.58,green:120,art:1300,park:1,prj:.9,act:.06,bike:30,price:0.65},
 {id:'kw',name:'Waterloo Region',lo:-80.49,la:43.45,pop:.68,jobs:.36,share:.07,tti:1.20,intra:9,cap:.78,green:150,art:1300,park:1,prj:1.6,act:0.08,bike:70,price:0.75}
];
const ZI=Object.fromEntries(ZD.map((z,i)=>[z.id,i]));
const N=ZD.length;
const MODELS={opus:{id:'claude-opus-5-5',tier:'complex',label:'Opus 5.5'},sonnet:{id:'claude-sonnet-5-5',tier:'default',label:'Sonnet 5.5'},haiku:{id:'claude-haiku-5-5',tier:'quick',label:'Haiku 5.5'}};
const CITIES=[
 {id:'toronto',name:'City of Toronto',zones:['tey','ny','sc','et'],model:'opus',leader:'Mayor Olivia Chow',lean:.82,tax:.65,nimby:.40,grow:.5,blurb:'Progressive council: transit first, open to property tax increases, slowly legalizing multiplexes.'},
 {id:'mississauga',name:'Mississauga',zones:['mi'],model:'sonnet',leader:'Mayor Tedjo',lean:.55,tax:.40,nimby:.50,grow:.6,blurb:'Mature suburb turning urban around Square One and the Hazel McCallion LRT.'},
 {id:'brampton',name:'Brampton & Caledon',zones:['br'],model:'haiku',leader:'Mayor & council',lean:.50,tax:.35,nimby:.40,grow:.8,blurb:'Fast-growing, car-dependent, but has a strong bus system (Züm) and wants its downtown LRT.'},
 {id:'vaughan',name:'Vaughan',zones:['va'],model:'sonnet',leader:'Mayor & council',lean:.35,tax:.30,nimby:.60,grow:.7,blurb:'Highway-oriented, building a downtown at Vaughan Metropolitan Centre.'},
 {id:'markham',name:'Markham',zones:['mk'],model:'haiku',leader:'Mayor & council',lean:.45,tax:.25,nimby:.55,grow:.6,blurb:'Tax-averse tech suburb, likes the Yonge subway and Highway 7 rapidway.'},
 {id:'yorknorth',name:'Richmond Hill, Aurora & Newmarket',zones:['rh'],model:'sonnet',leader:'Mayors & councils',lean:.35,tax:.30,nimby:.65,grow:.6,blurb:'Wants the Yonge subway and the Bradford Bypass; wary of density.'},
 {id:'durham',name:'Durham Region',zones:['du'],model:'haiku',leader:'Regional council',lean:.30,tax:.30,nimby:.50,grow:.8,blurb:'Commuter shed east of Toronto; counts on the 401, the 407 and GO to Bowmanville.'},
 {id:'halton',name:'Halton Region',zones:['ha'],model:'sonnet',leader:'Regional council',lean:.30,tax:.35,nimby:.70,grow:.6,blurb:'Affluent and suburban; leans on Lakeshore West GO and the QEW.'},
 {id:'hamilton',name:'Hamilton',zones:['hm'],model:'opus',leader:'Mayor & council',lean:.62,tax:.45,nimby:.45,grow:.6,blurb:'Building its LRT; wants all-day GO to Toronto.'},
 {id:'peterborough',name:'Peterborough',zones:['pb'],model:'haiku',leader:'Mayor & council',lean:.40,tax:.30,nimby:.50,grow:.6,blurb:'Small city hoping Alto high-speed rail makes it a 40-minute commute to Toronto.'},
 {id:'barrie',name:'Barrie & South Simcoe',zones:['ba'],model:'haiku',leader:'Mayor & councils',lean:.30,tax:.30,nimby:.55,grow:.8,blurb:'Fast-growing commuter city at the end of the Barrie GO line and Highway 400.'},
 {id:'guelph',name:'Guelph',zones:['gu'],model:'sonnet',leader:'Mayor & council',lean:.55,tax:.40,nimby:.50,grow:.6,blurb:'University city on the Kitchener GO line, wants all-day trains.'},
 {id:'niagara',name:'Niagara Region',zones:['ni'],model:'haiku',leader:'Regional council',lean:.35,tax:.30,nimby:.50,grow:.5,blurb:'Tourism and wine country; slower growth, wants daily GO trains to Niagara Falls.'},
 {id:'waterloo',name:'Waterloo Region',zones:['kw'],model:'sonnet',leader:'Regional council',lean:.58,tax:.40,nimby:.45,grow:.7,blurb:'Tech hub with the ION LRT; wants two-way all-day GO and an Alto extension.'}
];
const CITY_OF=new Array(N);CITIES.forEach((c,ci)=>c.zones.forEach(id=>CITY_OF[ZI[id]]=ci));

/* ============ data: transit lines ============ */
const U=[-79.3806,43.6453];
const LINES=[];
const L=(id,name,kind,color,status,pts,o={})=>LINES.push({id,name,kind,color,status,pts,...o});
L('l1','Line 1 Yonge–University','subway','#f8c300','open',[[-79.5277,43.7942],[-79.5232,43.7832],[-79.5101,43.7775],[-79.5004,43.774],[-79.491,43.765],[-79.4782,43.7536],[-79.4625,43.7495],[-79.4499,43.734],[-79.4475,43.7246],[-79.4441,43.7158],[-79.441,43.7088],[-79.4355,43.6993],[-79.4154,43.684],[-79.4067,43.6748],[-79.4038,43.6672],[-79.3995,43.6683],[-79.3934,43.6672],[-79.3904,43.66],[-79.3883,43.6548],[-79.3867,43.6508],[-79.3846,43.6476],U,[-79.3779,43.6491],[-79.3792,43.6524],[-79.381,43.6561],[-79.3834,43.6613],[-79.3838,43.6652],[-79.3858,43.671],[-79.3888,43.677],[-79.3907,43.6823],[-79.3933,43.688],[-79.3972,43.6977],[-79.3985,43.7066],[-79.4025,43.7254],[-79.4062,43.7444],[-79.4108,43.7615],[-79.4126,43.7685],[-79.4147,43.7806]]);
L('l2','Line 2 Bloor–Danforth','subway','#00923f','open',[[-79.5359,43.6372],[-79.5248,43.6454],[-79.5114,43.648],[-79.4949,43.6501],[-79.4842,43.65],[-79.4762,43.6515],[-79.4664,43.6539],[-79.4594,43.6553],[-79.4527,43.6566],[-79.4428,43.659],[-79.4356,43.6604],[-79.4263,43.6623],[-79.4185,43.664],[-79.4111,43.666],[-79.4038,43.6672],[-79.3995,43.6683],[-79.39,43.6702],[-79.3858,43.671],[-79.3765,43.6722],[-79.3688,43.6739],[-79.3583,43.6768],[-79.3523,43.6783],[-79.3448,43.6799],[-79.3378,43.6812],[-79.3303,43.6826],[-79.3233,43.6843],[-79.3126,43.6863],[-79.3013,43.6891],[-79.2889,43.6947],[-79.2793,43.7114],[-79.2637,43.7323]]);
L('l4','Line 4 Sheppard','subway','#a21a68','open',[[-79.4108,43.7615],[-79.3866,43.767],[-79.3768,43.7693],[-79.3657,43.771],[-79.3466,43.7754]]);
L('l5','Line 5 Eglinton','lrt','#f37021','open',[[-79.488,43.688],[-79.474,43.69],[-79.4615,43.693],[-79.441,43.697],[-79.4355,43.6993],[-79.421,43.702],[-79.4067,43.7045],[-79.3985,43.7066],[-79.3905,43.7082],[-79.377,43.711],[-79.366,43.7135],[-79.3487,43.7165],[-79.339,43.7213],[-79.331,43.725],[-79.324,43.728],[-79.312,43.726],[-79.303,43.728],[-79.293,43.73],[-79.282,43.731],[-79.273,43.734],[-79.2637,43.7323]]);
L('l6','Line 6 Finch West','lrt','#8c8c8c','open',[[-79.491,43.765],[-79.5,43.763],[-79.517,43.7585],[-79.53,43.755],[-79.545,43.752],[-79.56,43.748],[-79.58,43.742],[-79.596,43.737],[-79.606,43.729]]);
L('ion','ION LRT (Waterloo)','lrt','#0a6fb4','open',[[-80.524,43.498],[-80.54,43.473],[-80.52,43.465],[-80.49,43.452],[-80.47,43.44],[-80.44,43.42]]);
L('hml','Line 10 Hazel McCallion','lrt','#00a5a8','building',[[-79.5852,43.5555],[-79.595,43.564],[-79.61,43.575],[-79.625,43.585],[-79.6425,43.5934],[-79.655,43.603],[-79.665,43.613],[-79.685,43.629],[-79.708,43.648],[-79.724,43.66]],{proj:'c_hml'});
L('ol','Ontario Line','subway','#1e88e5','building',[[-79.418,43.636],[-79.403,43.644],[-79.396,43.649],[-79.3867,43.6508],[-79.3792,43.6524],[-79.37,43.655],[-79.36,43.653],[-79.342,43.654],[-79.333,43.663],[-79.337,43.672],[-79.3448,43.6799],[-79.343,43.689],[-79.346,43.705],[-79.334,43.716],[-79.339,43.7213]],{proj:'c_ol'});
L('sse','Line 2 Scarborough extension','subway','#00923f','building',[[-79.2637,43.7323],[-79.245,43.753],[-79.2575,43.7744],[-79.2295,43.799]],{proj:'c_sse'});
L('ynse','Line 1 Yonge North extension','subway','#f8c300','building',[[-79.4147,43.7806],[-79.42,43.797],[-79.423,43.809],[-79.423,43.841],[-79.427,43.85]],{proj:'c_ynse'});
L('ew','Line 5 Eglinton West extension','lrt','#f37021','building',[[-79.488,43.688],[-79.503,43.6845],[-79.515,43.681],[-79.53,43.678],[-79.546,43.676],[-79.562,43.674],[-79.59,43.665]],{proj:'c_ew'});
L('wfe','Waterfront East LRT','lrt','#da251d','building',[U,[-79.377,43.642],[-79.37,43.643],[-79.364,43.645],[-79.358,43.647],[-79.353,43.643],[-79.342,43.654]],{proj:'c_wfe'});
L('bvs','Broadview & Commissioners streetcar','streetcar','#d0402b','building',[[-79.3525,43.659],[-79.35,43.652],[-79.348,43.645],[-79.342,43.646],[-79.335,43.648]],{proj:'c_bvs'});
L('hlrt','Hamilton LRT','lrt','#6a3fa0','building',[[-79.919,43.261],[-79.9,43.26],[-79.88,43.258],[-79.869,43.257],[-79.85,43.25],[-79.83,43.243],[-79.8,43.237],[-79.765,43.231]],{proj:'c_hlrt'});
L('dsb','Durham–Scarborough BRT','brt','#7a4b2a','building',[[-79.2575,43.7744],[-79.19,43.783],[-79.09,43.835],[-79.03,43.855],[-78.94,43.875],[-78.86,43.897]],{proj:'c_dsb'});
// GO
const GOEX=['go_lw','go_le','go_kit','go_bar','go_stf'];
L('go_lw','GO Lakeshore West','go','#98002e','open',[U,[-79.4185,43.6355],[-79.498,43.615],[-79.545,43.592],[-79.5852,43.5555],[-79.638,43.518],[-79.683,43.455],[-79.723,43.417],[-79.757,43.379],[-79.81,43.34],[-79.855,43.313],[-79.866,43.266]]);
L('go_le','GO Lakeshore East','go','#ee3124','open',[U,[-79.355,43.655],[-79.33,43.665],[-79.299,43.687],[-79.263,43.717],[-79.231,43.739],[-79.197,43.755],[-79.13,43.789],[-79.092,43.832],[-79.038,43.849],[-78.94,43.865],[-78.859,43.871]]);
L('go_bow','GO Lakeshore East to Bowmanville','go','#ee3124','building',[[-78.859,43.871],[-78.81,43.89],[-78.77,43.9],[-78.73,43.905],[-78.69,43.915]],{proj:'c_bow'});
L('go_nia','GO Lakeshore West to Niagara (limited)','go','#98002e','open',[[-79.866,43.266],[-79.75,43.23],[-79.56,43.19],[-79.25,43.15],[-79.07,43.11]],{w:.45});
L('go_mil','GO Milton','go','#f57f25','open',[U,[-79.43,43.645],[-79.455,43.66],[-79.49,43.645],[-79.5359,43.6372],[-79.59,43.61],[-79.62,43.584],[-79.655,43.57],[-79.713,43.585],[-79.75,43.598],[-79.788,43.585],[-79.882,43.516]]);
L('go_kit','GO Kitchener','go','#00853f','open',[U,[-79.448,43.656],[-79.518,43.7],[-79.57,43.706],[-79.636,43.705],[-79.687,43.724],[-79.76,43.686],[-79.825,43.676],[-79.93,43.65],[-80.04,43.63],[-80.25,43.545],[-80.49,43.455]]);
L('go_bar','GO Barrie','go','#003767','open',[U,[-79.43,43.665],[-79.4782,43.7536],[-79.5,43.838],[-79.511,43.86],[-79.527,43.92],[-79.477,44.0],[-79.462,44.05],[-79.455,44.08],[-79.56,44.115],[-79.66,44.33]]);
L('go_rh','GO Richmond Hill','go','#29a8e0','open',[U,[-79.357,43.665],[-79.355,43.7],[-79.36,43.74],[-79.363,43.766],[-79.373,43.793],[-79.423,43.838],[-79.428,43.877],[-79.407,43.94],[-79.407,43.98]]);
L('go_stf','GO Stouffville','go','#794500','open',[U,[-79.355,43.655],[-79.33,43.665],[-79.3,43.69],[-79.2637,43.7323],[-79.286,43.785],[-79.3,43.826],[-79.314,43.852],[-79.293,43.874],[-79.262,43.882],[-79.256,43.902],[-79.249,43.97],[-79.228,43.993]]);
L('up','UP Express','up','#6b2c91','open',[U,[-79.448,43.656],[-79.518,43.7],[-79.57,43.705],[-79.611,43.68]]);
// streetcars
const SC='#d0402b';
L('s501','501 Queen','streetcar',SC,'open',[[-79.535,43.592],[-79.475,43.63],[-79.449,43.639],[-79.4,43.648],[-79.379,43.6525],[-79.35,43.659],[-79.32,43.664],[-79.283,43.672]]);
L('s504','504 King','streetcar',SC,'open',[[-79.452,43.656],[-79.449,43.639],[-79.403,43.644],[-79.378,43.649],[-79.355,43.656],[-79.358,43.677]]);
L('s505','505 Dundas','streetcar',SC,'open',[[-79.4527,43.6566],[-79.43,43.651],[-79.38,43.656],[-79.35,43.663],[-79.358,43.677]]);
L('s506','506 Carlton','streetcar',SC,'open',[[-79.465,43.655],[-79.42,43.655],[-79.383,43.661],[-79.34,43.668],[-79.302,43.687]]);
L('s510','509/510 Spadina–Harbourfront','streetcar',SC,'open',[[-79.4038,43.6672],[-79.397,43.64],U,[-79.418,43.6355]]);
L('s511','511 Bathurst','streetcar',SC,'open',[[-79.4111,43.666],[-79.414,43.636]]);
L('s512','512 St Clair','streetcar',SC,'open',[[-79.3933,43.688],[-79.4154,43.684],[-79.445,43.678],[-79.476,43.672]]);
// frequent buses (others aggregated as each city's service level)
const BUS=[['7 Bathurst',[[-79.4111,43.666],[-79.419,43.7],[-79.429,43.75],[-79.446,43.796]]],['29 Dufferin',[[-79.428,43.635],[-79.4356,43.6604],[-79.447,43.71],[-79.461,43.78]]],['35 Jane',[[-79.4842,43.65],[-79.499,43.705],[-79.513,43.76],[-79.519,43.79]]],['39 Finch East',[[-79.4147,43.7806],[-79.35,43.793],[-79.28,43.807],[-79.205,43.824]]],['85 Sheppard East',[[-79.3466,43.7754],[-79.28,43.788],[-79.22,43.801],[-79.17,43.812]]],['52 Lawrence West',[[-79.4025,43.7254],[-79.46,43.713],[-79.52,43.705],[-79.58,43.69]]],['54 Lawrence East',[[-79.4025,43.7254],[-79.34,43.74],[-79.28,43.755],[-79.205,43.77]]],['25 Don Mills',[[-79.3448,43.6799],[-79.34,43.72],[-79.3466,43.7754],[-79.355,43.81]]],['24 Victoria Park',[[-79.2889,43.6947],[-79.3,43.74],[-79.316,43.8]]],['68 Warden',[[-79.2793,43.7114],[-79.29,43.77],[-79.305,43.815]]],['43 Kennedy',[[-79.2637,43.7323],[-79.278,43.78],[-79.292,43.825]]],['960 Steeles',[[-79.55,43.77],[-79.49,43.786],[-79.42,43.797],[-79.34,43.815],[-79.23,43.84]]],['96 Wilson',[[-79.4499,43.734],[-79.51,43.721],[-79.57,43.714]]],['45 Kipling',[[-79.5359,43.6372],[-79.56,43.695],[-79.585,43.75]]],['37 Islington',[[-79.5248,43.6454],[-79.545,43.7],[-79.57,43.76]]],['102 Markham Rd',[[-79.231,43.739],[-79.22,43.78],[-79.235,43.83]]],['900 Airport Express',[[-79.5359,43.6372],[-79.59,43.66],[-79.611,43.68]]],['Viva Blue (Yonge)',[[-79.4147,43.7806],[-79.423,43.841],[-79.44,43.89],[-79.46,43.99],[-79.462,44.05]]],['Viva Orange & Purple (Hwy 7)',[[-79.5277,43.7942],[-79.423,43.841],[-79.33,43.857],[-79.24,43.88]]],['Züm Queen (Brampton)',[[-79.81,43.68],[-79.76,43.686],[-79.7,43.72],[-79.63,43.755],[-79.5277,43.7942]]],['MiWay 109 Express',[[-79.75,43.598],[-79.7,43.6],[-79.6425,43.5934],[-79.5359,43.6372]]],['MiWay 1 Dundas',[[-79.5359,43.6372],[-79.6,43.61],[-79.64,43.585],[-79.72,43.55]]],['Pulse 900 Highway 2',[[-79.2575,43.7744],[-79.19,43.783],[-79.09,43.835],[-79.03,43.855],[-78.94,43.875],[-78.86,43.897]]],['GRT iXpress',[[-80.52,43.47],[-80.45,43.43],[-80.35,43.39]]],['HSR 10 B-Line',[[-79.919,43.261],[-79.869,43.257],[-79.765,43.231]]]];
BUS.forEach(([n,p],i)=>L('bus'+i,n,'bus','#7f8a93','open',p));
[['GO bus 40 Hamilton–Pearson–Richmond Hill',[[-79.869,43.254],[-79.8,43.37],[-79.611,43.68],[-79.535,43.792],[-79.423,43.84]]],['GO bus 88 Peterborough',[[-78.32,44.3],[-78.6,44.0],[-78.86,43.88],[-79.2575,43.7744],[-79.3466,43.7754]]],['GO bus 68 Barrie',[[-79.69,44.37],[-79.6,44.1],[-79.535,43.792],[-79.491,43.765]]],['GO bus 29 Guelph',[[-80.25,43.545],[-80.0,43.6],[-79.75,43.66],[-79.611,43.68],[-79.4910,43.765]]],['GO bus 12 Niagara',[[-79.07,43.11],[-79.24,43.16],[-79.56,43.2],[-79.8,43.33],[-79.6425,43.5934]]]].forEach(([n,p],i)=>L('gob'+i,n,'bus','#3d7a3d','open',p));
// proposed transit
L('p_oln','Ontario Line north to Sheppard','subway','#1e88e5','proposed',[[-79.339,43.7213],[-79.342,43.74],[-79.3466,43.7754]],{proj:'p_oln'});
L('p_sh4e','Line 4 Sheppard East extension','subway','#a21a68','proposed',[[-79.3466,43.7754],[-79.318,43.778],[-79.3,43.782],[-79.282,43.786],[-79.27,43.789],[-79.2295,43.799]],{proj:'p_sh4e'});
L('p_sh4w','Line 4 west to Sheppard West','subway','#a21a68','proposed',[[-79.4108,43.7615],[-79.432,43.757],[-79.4625,43.7495]],{proj:'p_sh4w'});
L('p_l5air','Line 5 to Pearson Airport','lrt','#f37021','proposed',[[-79.59,43.665],[-79.6,43.672],[-79.611,43.68]],{proj:'p_l5air'});
L('p_l6air','Line 6 to Pearson Airport','lrt','#8c8c8c','proposed',[[-79.606,43.729],[-79.62,43.71],[-79.611,43.68]],{proj:'p_l6air'});
L('p_eel','Eglinton East LRT','lrt','#f37021','proposed',[[-79.2637,43.7323],[-79.215,43.747],[-79.186,43.784],[-79.22,43.808]],{proj:'p_eel'});
L('p_wwl','Waterfront West LRT','lrt','#da251d','proposed',[[-79.418,43.6355],[-79.448,43.636],[-79.475,43.628],[-79.49,43.624],[-79.545,43.592]],{proj:'p_wwl'});
L('p_jane','Jane LRT','lrt','#2b8a86','proposed',[[-79.4842,43.65],[-79.495,43.686],[-79.505,43.72],[-79.517,43.758],[-79.5101,43.7775]],{proj:'p_jane'});
L('p_l1n','Line 1 north to Newmarket','subway','#f8c300','proposed',[[-79.427,43.85],[-79.437,43.866],[-79.447,43.9],[-79.455,43.95],[-79.463,43.995],[-79.462,44.05]],{proj:'p_l1n'});
L('p_rel','Relief Line West (Queen St subway)','subway','#00838f','proposed',[[-79.3792,43.6524],[-79.4,43.648],[-79.428,43.6435],[-79.449,43.639],[-79.4527,43.6566]],{proj:'p_rel'});
L('p_dbrt','Dundas BRT','brt','#7a4b2a','proposed',[[-79.5359,43.6372],[-79.6,43.61],[-79.62,43.585],[-79.7,43.54],[-79.75,43.48]],{proj:'p_dbrt'});
L('p_qbrt','Queen St–Hwy 7 BRT','brt','#7a4b2a','proposed',[[-79.8,43.68],[-79.76,43.686],[-79.7,43.72],[-79.62,43.75],[-79.5277,43.7942]],{proj:'p_qbrt'});
L('p_h7','Highway 7 rapidway to Cornell','brt','#7a4b2a','proposed',[[-79.5277,43.7942],[-79.423,43.84],[-79.33,43.857],[-79.22,43.89]],{proj:'p_h7'});
L('p_hmlb','Hazel McCallion LRT downtown Brampton loop','lrt','#00a5a8','proposed',[[-79.724,43.66],[-79.745,43.675],[-79.76,43.686]],{proj:'p_hmlb'});
L('p_mid','Midtown GO line','go','#5b6e7a','proposed',[[-79.455,43.665],[-79.42,43.675],[-79.3907,43.6823],[-79.36,43.705],[-79.33,43.735],[-79.286,43.785]],{proj:'p_mid'});
L('p_bol','Bolton GO line','go','#00853f','proposed',[[-79.518,43.7],[-79.57,43.74],[-79.62,43.79],[-79.68,43.84],[-79.73,43.88]],{proj:'p_bol'});
L('p_ptbo','Peterborough GO rail','go','#ee3124','proposed',[[-79.2637,43.7323],[-79.15,43.85],[-78.95,43.98],[-78.7,44.1],[-78.32,44.3]],{proj:'p_ptbo'});
// Alto high-speed rail
L('alto','Alto high-speed rail (Toronto–Peterborough–Ottawa…)','hsr','#111111','building',[U,[-79.25,43.78],[-79.0,43.93],[-78.7,44.1],[-78.32,44.3],[-78.18,44.38]],{proj:'f_alto2',stations:[0,4]});
L('altow','Alto West (Toronto–Pearson–Kitchener-Waterloo–London)','hsr','#111111','proposed',[U,[-79.611,43.68],[-79.9,43.6],[-80.2,43.52],[-80.49,43.455],[-80.62,43.4]],{proj:'f_altow',stations:[0,1,4]});

/* ============ data: highways ============ */
const HW=[];
const H=(id,name,lanes,pts,o={})=>HW.push({id,name,lanes,pts,status:'open',...o});
H('h401w','Highway 401 (Kitchener–Milton)',6,[[-80.42,43.42],[-80.2,43.49],[-79.95,43.5],[-79.87,43.535]]);
H('h401m','Highway 401 (Milton–Mississauga)',6,[[-79.87,43.535],[-79.78,43.58],[-79.7,43.625]]);
H('h401c','Highway 401 (central)',14,[[-79.7,43.625],[-79.64,43.655],[-79.575,43.692],[-79.53,43.725],[-79.47,43.733],[-79.405,43.757],[-79.34,43.765],[-79.28,43.775],[-79.22,43.79],[-79.16,43.8]]);
H('h401e','Highway 401 (Durham)',8,[[-79.16,43.8],[-79.08,43.83],[-79.0,43.855],[-78.86,43.88],[-78.68,43.905],[-78.18,43.97]]);
H('hqew','QEW',7,[[-79.79,43.3],[-79.78,43.35],[-79.73,43.41],[-79.68,43.46],[-79.6,43.57],[-79.545,43.615]]);
H('hgard','Gardiner Expressway',6,[[-79.545,43.615],[-79.48,43.63],[-79.42,43.636],[-79.38,43.641],[-79.355,43.651]]);
H('hdvp','Don Valley Parkway',6,[[-79.355,43.651],[-79.36,43.68],[-79.345,43.715],[-79.335,43.765]]);
H('h404','Highway 404',6,[[-79.335,43.765],[-79.345,43.8],[-79.37,43.85],[-79.39,43.95],[-79.42,44.06],[-79.43,44.09]]);
H('h400','Highway 400',7,[[-79.53,43.725],[-79.535,43.79],[-79.54,43.9],[-79.57,44.0],[-79.595,44.08],[-79.66,44.3],[-79.7,44.42]]);
H('h427','Highway 427',8,[[-79.545,43.615],[-79.555,43.66],[-79.575,43.692],[-79.6,43.75],[-79.62,43.8],[-79.63,43.84]]);
H('h410','Highway 410',6,[[-79.68,43.64],[-79.72,43.69],[-79.75,43.75],[-79.79,43.8]]);
H('h403','Highway 403',6,[[-79.7,43.625],[-79.63,43.59],[-79.66,43.53],[-79.72,43.47],[-79.83,43.37],[-79.87,43.3]]);
H('h407','407 ETR (tolled)',6,[[-79.8,43.37],[-79.82,43.45],[-79.84,43.52],[-79.78,43.59],[-79.74,43.665],[-79.6,43.755],[-79.535,43.792],[-79.42,43.835],[-79.37,43.85],[-79.25,43.88],[-79.12,43.9],[-78.95,43.93],[-78.8,43.97],[-78.68,43.99]],{toll:true});
H('hqewn','QEW (Niagara)',6,[[-79.79,43.3],[-79.6,43.21],[-79.4,43.18],[-79.25,43.16],[-79.08,43.12]]);
H('h115','Highway 115 to Peterborough',4,[[-78.62,43.93],[-78.55,44.05],[-78.45,44.17],[-78.34,44.27]]);
H('hallen','Allen Road',4,[[-79.4475,43.7246],[-79.445,43.698]]);
H('hlinc','Linc & Red Hill parkways',4,[[-79.93,43.22],[-79.84,43.2],[-79.79,43.23],[-79.78,43.29]]);
// committed & proposed roads
H('c_413','Highway 413',6,[[-79.56,43.875],[-79.65,43.86],[-79.74,43.8],[-79.8,43.73],[-79.85,43.62],[-79.86,43.555]],{status:'building',proj:'c_413'});
H('c_bbp','Bradford Bypass',4,[[-79.595,44.08],[-79.5,44.09],[-79.43,44.09]],{status:'building',proj:'c_bbp'});
H('x_bvr','Broadview Avenue extension',2,[[-79.3525,43.659],[-79.35,43.652],[-79.348,43.645]],{status:'building',proj:'c_bvr'});
H('x_401m','401 widening (Credit River)',2,[[-79.78,43.58],[-79.7,43.625]],{status:'building',proj:'c_401m',add:true});
H('x_401t','401 express tunnel',6,[[-79.575,43.692],[-79.53,43.725],[-79.47,43.733],[-79.405,43.757],[-79.34,43.765],[-79.28,43.775]],{status:'proposed',proj:'r_401t',add:true,tunnel:true});
H('x_401m2','401 widening to Milton',2,[[-79.87,43.535],[-79.78,43.58]],{status:'proposed',proj:'r_401m2',add:true});
H('x_400','400 widening north',2,[[-79.54,43.9],[-79.57,44.0],[-79.595,44.08],[-79.66,44.3]],{status:'proposed',proj:'r_400',add:true});
H('x_dvp','DVP widening',2,[[-79.355,43.651],[-79.36,43.68],[-79.345,43.715],[-79.335,43.765]],{status:'proposed',proj:'r_dvp',add:true});
H('x_410','410 widening',2,[[-79.68,43.64],[-79.72,43.69],[-79.75,43.75],[-79.79,43.8]],{status:'proposed',proj:'r_410',add:true});
H('x_404','404 widening north',2,[[-79.37,43.85],[-79.39,43.95],[-79.42,44.06]],{status:'proposed',proj:'r_404',add:true});
H('x_qew','QEW widening (Oakville–Burlington)',2,[[-79.79,43.3],[-79.78,43.35],[-79.73,43.41],[-79.68,43.46]],{status:'proposed',proj:'r_qew',add:true});
H('x_427','Highway 427 to Caledon',4,[[-79.63,43.84],[-79.66,43.9],[-79.69,43.95]],{status:'proposed',proj:'r_427'});
H('x_scx','Scarborough Expressway',6,[[-79.355,43.651],[-79.3,43.68],[-79.24,43.72],[-79.19,43.785]],{status:'proposed',proj:'r_scx'});
H('x_spx','Spadina Expressway completion',6,[[-79.445,43.698],[-79.42,43.68],[-79.405,43.668],[-79.398,43.64]],{status:'proposed',proj:'r_spx'});
H('x_hw7','Highway 7 New (Kitchener–Guelph)',4,[[-80.45,43.47],[-80.3,43.53],[-80.22,43.56]],{status:'proposed',proj:'r_hw7'});

/* ============ data: projects ============ */
// by: mx = Metrolinx/Province transit, prov = Province highways, fed = Canada, city:<id>
const PJ=[
 // under construction (funded by senior governments; opening dates are official estimates and can slip)
 {id:'c_hml',name:'Line 10 Hazel McCallion LRT',side:'t',by:'mx',status:'building',open:2028,cost:4.6,costTxt:'≈$4.6B',opex:.07,risk:.5,line:'hml',desc:'Port Credit to Brampton Gateway along Hurontario. Originally due 2024.'},
 {id:'c_ol',name:'Ontario Line',side:'t',by:'mx',status:'building',open:2031,cost:19,costTxt:'≈$19B+',opex:.17,core:.30,risk:1,line:'ol',desc:'Exhibition to Science Centre through downtown. Main relief for crowded Line 1.'},
 {id:'c_sse',name:'Scarborough Subway Extension',side:'t',by:'mx',status:'building',open:2031,cost:5.5,costTxt:'≈$5.5B+',opex:.06,risk:1,line:'sse',desc:'Line 2 from Kennedy to Sheppard & McCowan, replacing the retired SRT.'},
 {id:'c_ynse',name:'Yonge North Subway Extension',side:'t',by:'mx',status:'building',open:2032,cost:5.6,costTxt:'≈$5.6B+',opex:.06,core:-.04,risk:1,line:'ynse',desc:'Line 1 from Finch to Richmond Hill Centre. Adds riders to an already full Line 1.'},
 {id:'c_ew',name:'Eglinton Crosstown West Extension',side:'t',by:'mx',status:'building',open:2031,cost:4.7,costTxt:'≈$4.7B',opex:.05,risk:.9,line:'ew',desc:'Line 5 from Mount Dennis to Renforth, mostly tunnelled.'},
 {id:'c_wfe',name:'Waterfront East LRT',side:'t',by:'city:toronto',status:'building',open:2032,cost:2.1,costTxt:'≈$2B',opex:.02,core:.03,risk:1,line:'wfe',desc:'Union to East Harbour along Queens Quay, serving the new waterfront neighbourhoods.'},
 {id:'c_bvs',name:'Broadview & Commissioners streetcar to East Harbour',side:'t',by:'city:toronto',status:'building',open:2032,cost:.4,costTxt:'≈$0.4B (est.)',opex:.01,risk:.9,line:'bvs',desc:'Streetcar tracks down the new Broadview extension and along Commissioners St into the Port Lands and East Harbour. Date is an estimate.'},
 {id:'c_bvr',name:'Broadview Avenue extension (road)',side:'r',by:'city:toronto',status:'building',open:2027,cost:.25,costTxt:'≈$0.25B (est.)',risk:.5,hwy:'x_bvr',desc:'New street from Queen and Eastern south to Commissioners, opening up the Port Lands. Date is an estimate.'},
 {id:'c_hlrt',name:'Hamilton LRT',side:'t',by:'mx',status:'building',open:2031,cost:3.4,costTxt:'≈$3.4B',opex:.04,risk:1,line:'hlrt',desc:'McMaster to Eastgate along King and Main.'},
 {id:'c_goex',name:'GO Expansion (all-day 15-minute service)',side:'t',by:'mx',status:'building',open:2032,cost:15,costTxt:'≈$15B+ program',opex:.35,core:.12,risk:1.2,upg:{go:GOEX},desc:'Electrified two-way all-day service on Lakeshore, Kitchener (to Bramalea), Barrie and Stouffville.'},
 {id:'c_bow',name:'GO Lakeshore East to Bowmanville',side:'t',by:'mx',status:'building',open:2030,cost:.8,costTxt:'≈$0.8B',opex:.02,risk:.7,line:'go_bow',desc:'Four new stations east of Oshawa.'},
 {id:'c_dsb',name:'Durham–Scarborough BRT',side:'t',by:'mx',status:'building',open:2030,cost:.9,costTxt:'≈$0.9B',opex:.02,risk:.8,line:'dsb',desc:'36 km of bus rapid transit along Ellesmere and Highway 2.'},
 {id:'c_413',name:'Highway 413',side:'r',by:'prov',status:'building',open:2033,cost:10,costTxt:'≈$10B (est.)',risk:1,hwy:'c_413',green:{br:80,va:40,ha:40},cancel:true,desc:'New 52 km freeway from Highway 400 to the 401/407 near Milton. Opens farmland to development.'},
 {id:'c_bbp',name:'Bradford Bypass',side:'r',by:'prov',status:'building',open:2030,cost:2.5,costTxt:'≈$2–3B (est.)',risk:.8,hwy:'c_bbp',green:{rh:100},cancel:true,desc:'16 km link between Highways 400 and 404 north of Newmarket.'},
 {id:'c_401m',name:'401 widening at the Credit River',side:'r',by:'prov',status:'building',open:2028,cost:.9,costTxt:'≈$0.9B',risk:.5,hwy:'x_401m',desc:'Adds lanes between Mississauga and Milton.'},
 {id:'c_gard',name:'Gardiner Expressway rehabilitation',side:'r',by:'city:toronto',status:'building',open:2027,cost:1.2,costTxt:'≈$1.2B',risk:.4,desc:'Lane closures until the rebuild finishes.'},
 // Alto (federal)
 {id:'f_alto1',name:'Alto phase 1: Ottawa–Laval–Montréal',side:'t',by:'fed',status:'building',open:2038,cost:20,costTxt:'part of $60–90B',risk:1.1,desc:'First high-speed segment, off the map. Construction starts around 2030.',offmap:true},
 {id:'f_alto2',name:'Alto: Toronto–Peterborough–Ottawa and Montréal–Québec City',side:'t',by:'fed',status:'building',open:2043,cost:45,costTxt:'part of $60–90B',risk:1.1,line:'alto',hsr:['pb'],core:-.02,desc:'300+ km/h trains. Toronto to Peterborough in about 40 minutes, Ottawa 2h09, Montréal 3h07.'},
 // proposed transit
 {id:'p_oln',name:'Ontario Line north to Sheppard',side:'t',by:'mx',cost:9.5,yrs:10,opex:.07,core:.03,risk:1,line:'p_oln',desc:'Extends the Ontario Line through Don Mills to Line 4.'},
 {id:'p_sh4e',name:'Line 4 Sheppard East extension',side:'t',by:'mx',cost:7,yrs:10,opex:.06,risk:1,line:'p_sh4e',desc:'Closes the Sheppard gap to the Scarborough extension.'},
 {id:'p_sh4w',name:'Line 4 west to Sheppard West',side:'t',by:'city:toronto',cost:2.4,yrs:7,opex:.03,risk:1,line:'p_sh4w',desc:'Links Line 4 to the University branch of Line 1.'},
 {id:'p_l5air',name:'Line 5 to Pearson Airport',side:'t',by:'mx',cost:3.2,yrs:8,opex:.04,risk:1,line:'p_l5air',desc:'Brings the Crosstown into the airport employment area.'},
 {id:'p_l6air',name:'Line 6 to Pearson Airport',side:'t',by:'mx',cost:2.4,yrs:7,opex:.03,risk:.9,line:'p_l6air',desc:'Extends Finch West from Humber College to the airport.'},
 {id:'p_eel',name:'Eglinton East LRT',side:'t',by:'city:toronto',cost:5,yrs:9,opex:.06,risk:1,line:'p_eel',desc:'Kennedy to U of T Scarborough and Malvern.'},
 {id:'p_wwl',name:'Waterfront West LRT',side:'t',by:'city:toronto',cost:3.2,yrs:8,opex:.04,core:.03,risk:1,line:'p_wwl',desc:'Exhibition to Humber Bay and Long Branch.'},
 {id:'p_jane',name:'Jane LRT',side:'t',by:'city:toronto',cost:4.2,yrs:8,opex:.05,risk:1,line:'p_jane',desc:'Jane station to Pioneer Village through Jane and Finch.'},
 {id:'p_l1n',name:'Line 1 north to Newmarket',side:'t',by:'mx',cost:16,yrs:13,opex:.12,core:-.05,risk:1.1,line:'p_l1n',desc:'Huge subway extension up Yonge. Loads even more riders onto Line 1.'},
 {id:'p_rel',name:'Relief Line West (Queen St subway)',side:'t',by:'mx',cost:9,yrs:11,opex:.07,core:.20,risk:1.1,line:'p_rel',desc:'A second downtown subway west of Yonge, taking pressure off Line 1.'},
 {id:'p_dbrt',name:'Dundas BRT',side:'t',by:'city:mississauga',cost:1.4,yrs:5,opex:.03,risk:.6,line:'p_dbrt',desc:'Kipling to Halton along Dundas.'},
 {id:'p_qbrt',name:'Queen St–Hwy 7 BRT',side:'t',by:'city:brampton',cost:1.7,yrs:5,opex:.03,risk:.6,line:'p_qbrt',desc:'Brampton to Vaughan Metropolitan Centre.'},
 {id:'p_h7',name:'Highway 7 rapidway to Cornell',side:'t',by:'city:markham',cost:.9,yrs:4,opex:.02,risk:.5,line:'p_h7',desc:'Finishes York Region\'s Viva rapidways.'},
 {id:'p_hmlb',name:'Hazel McCallion LRT downtown Brampton loop',side:'t',by:'city:brampton',cost:1.6,yrs:6,opex:.02,risk:1,line:'p_hmlb',desc:'Takes the LRT the last stretch into downtown Brampton.'},
 {id:'p_kit',name:'Kitchener line all-day to Kitchener',side:'t',by:'mx',cost:3.8,yrs:8,opex:.08,risk:1,upg:{go:['go_kit']},desc:'Two-way all-day electrified service to Waterloo Region.'},
 {id:'p_mil',name:'Milton line all-day two-way',side:'t',by:'mx',cost:5,yrs:9,opex:.08,risk:1.1,upg:{go:['go_mil']},desc:'Needs new track beside the CP freight line.'},
 {id:'p_mid',name:'Midtown GO line',side:'t',by:'mx',cost:4.5,yrs:9,opex:.06,core:.05,risk:1,line:'p_mid',desc:'Uses the CP North Toronto corridor across midtown.'},
 {id:'p_bol',name:'Bolton GO line',side:'t',by:'mx',cost:1.9,yrs:6,opex:.03,risk:.8,line:'p_bol',desc:'New service to Bolton through northwest Brampton.'},
 {id:'p_ptbo',name:'Peterborough GO rail',side:'t',by:'mx',cost:1.6,yrs:6,opex:.03,risk:.8,line:'p_ptbo',desc:'Commuter rail on the Havelock line. A cheaper, slower option than Alto.'},
 {id:'p_sc',name:'Streetcar transit priority (King-style malls)',side:'t',by:'city:toronto',cost:.8,yrs:3,opex:.04,core:.04,risk:.4,upg:{sc:1},desc:'Transit priority on Queen, Dundas, Spadina and St Clair.'},
 {id:'f_altow',name:'Alto West: Toronto–Pearson–Kitchener-Waterloo–London',side:'t',by:'fed',cost:28,yrs:12,risk:1.2,line:'altow',hsr:['kw'],desc:'Concept only. Extends high-speed rail west through Pearson and Waterloo Region to London and possibly Windsor.'},
 // proposed roads
 {id:'r_401t',name:'401 express tunnel (427 to Victoria Park)',side:'r',by:'prov',cost:55,yrs:15,risk:1.5,hwy:'x_401t',desc:'A tolled-or-free bored tunnel under the 401, floated by the province in 2025. Enormous and risky.'},
 {id:'r_401m2',name:'401 widening to Milton (phase 2)',side:'r',by:'prov',cost:1.8,yrs:5,risk:.6,hwy:'x_401m2',desc:'More lanes west of the Credit River.'},
 {id:'r_400',name:'Highway 400 widening north',side:'r',by:'prov',cost:2.6,yrs:6,risk:.6,hwy:'x_400',desc:'More lanes from Major Mackenzie toward Barrie.'},
 {id:'r_dvp',name:'Don Valley Parkway widening',side:'r',by:'city:toronto',cost:3,yrs:7,risk:1,hwy:'x_dvp',appr:-2,desc:'Squeezes a lane each way into the ravine. Unpopular with neighbours.'},
 {id:'r_410',name:'Highway 410 widening',side:'r',by:'prov',cost:1.3,yrs:4,risk:.5,hwy:'x_410',desc:'Brampton\'s main freeway gets more lanes.'},
 {id:'r_404',name:'Highway 404 widening north',side:'r',by:'prov',cost:1.1,yrs:4,risk:.5,hwy:'x_404',desc:'More lanes through York Region.'},
 {id:'r_qew',name:'QEW widening (Oakville–Burlington)',side:'r',by:'prov',cost:1.5,yrs:5,risk:.6,hwy:'x_qew',desc:'Adds lanes on the Halton stretch.'},
 {id:'r_427',name:'Highway 427 extension to Caledon',side:'r',by:'prov',cost:1.6,yrs:5,risk:.6,hwy:'x_427',green:{br:60},desc:'Opens more greenfield land in Caledon.'},
 {id:'r_407',name:'Buy out the 407 ETR and remove tolls',side:'r',by:'prov',cost:48,yrs:3,risk:.2,upg:{u407:1},appr:6,desc:'Makes the underused 407 free. Very expensive, very popular.'},
 {id:'r_scx',name:'Scarborough Expressway (revived 1960s plan)',side:'r',by:'prov',cost:9.5,yrs:10,risk:1.2,hwy:'x_scx',appr:-5,hit:{sc:.02,tey:.01},desc:'East extension of the Gardiner to the 401. Demolishes homes.'},
 {id:'r_spx',name:'Spadina Expressway completion',side:'r',by:'prov',cost:13,yrs:12,risk:1.3,hwy:'x_spx',appr:-10,hit:{tey:.06,et:.01},desc:'Finishes the expressway cancelled in 1971, through the Annex to the Gardiner.'},
 {id:'r_hw7',name:'New Highway 7 (Kitchener–Guelph)',side:'r',by:'prov',cost:1.4,yrs:5,risk:.7,hwy:'x_hw7',desc:'Long-promised four-lane freeway in Waterloo Region.'}
];
const PI=Object.fromEntries(PJ.map(p=>[p.id,p]));
const LINE_BY_PROJ=Object.fromEntries(LINES.filter(l=>l.proj).map(l=>[l.proj,l]));
const HW_BY_PROJ=Object.fromEntries(HW.filter(h=>h.proj).map(h=>[h.proj,h]));
const PROV_PARTIES={
 PC:{name:'Progressive Conservative',split:.45,cap:1.1,bans:{toll:1,fuel:1,hst:1,cordon:1},hwy:['r_401m2','r_400','r_410','r_404','r_qew','r_427','r_hw7','r_401t'],mx:['p_oln','p_l1n','p_sh4e','p_kit','p_mil','p_l5air','p_ptbo'],blurb:'Builds highways and subways, opposes tolls and new taxes.'},
 LIB:{name:'Liberal',split:.65,cap:1.0,bans:{},hwy:['r_401m2','r_qew','r_hw7'],mx:['p_kit','p_mil','p_rel','p_l5air','p_mid','p_oln','p_bol'],cancel:['c_413'],blurb:'Favours GO and transit, would cancel Highway 413, lets the region choose its own revenue tools.'},
 NDP:{name:'New Democratic',split:.75,cap:1.05,bans:{toll:1},hwy:['r_hw7'],mx:['p_rel','p_kit','p_mil','p_mid','p_oln','p_sh4e','p_bol','p_ptbo'],cancel:['c_413','c_bbp'],blurb:'Transit and lower fares first, no highway tolls, cancels new highways.'},
 GRN:{name:'Green',split:.85,cap:1.0,bans:{},hwy:[],mx:['p_rel','p_kit','p_mil','p_mid','p_bol','p_ptbo'],cancel:['c_413','c_bbp','r_401t'],blurb:'Transit, road pricing and farmland protection.'}
};
const FED_PARTIES={LIB:{name:'Liberal',imm:1,transit:1.0,road:.35,alto:1,blurb:'Permanent transit fund, backs Alto high-speed rail.'},CPC:{name:'Conservative',imm:.75,transit:.45,road:.8,alto:0,blurb:'Ties transit money to housing, more for roads, has called for cancelling Alto.'},NDP:{name:'New Democratic',imm:1.05,transit:1.4,road:.2,alto:1,blurb:'Bigger transit fund and Alto.'}};

/* ============ geometry precompute ============ */
const DIST=[],MID=[];
const nearest=p=>{let b=0,bd=1e9;ZD.forEach((z,i)=>{const d=Math.hypot((p[0]-z.lo)*.723,p[1]-z.la);if(d<bd){bd=d;b=i}});return b};
for(let i=0;i<N;i++){DIST[i]=[];MID[i]=[];for(let j=0;j<N;j++){DIST[i][j]=Math.max(4,km([ZD[i].lo,ZD[i].la],[ZD[j].lo,ZD[j].la])*1.15);MID[i][j]=nearest([(ZD[i].lo+ZD[j].lo)/2,(ZD[i].la+ZD[j].la)/2])}}
LINES.forEach(l=>l.zs=l.pts.map(nearest));
HW.forEach(h=>{h.seg=[];for(let i=0;i<h.pts.length-1;i++){const a=h.pts[i],b=h.pts[i+1],len=km(a,b),n=Math.max(1,Math.ceil(len/2));for(let k=0;k<n;k++){const t=(k+.5)/n;h.seg.push([nearest([a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t]),len/n])}}});
const KW={subway:1,lrt:.55,brt:.3,streetcar:.12,bus:.05,go:.5,up:.3,hsr:0};

/* ============ state ============ */
let st=null;
const SAVEKEY='ror-save-v3',RUNKEY='ror-runs-v2';
const store={get(k){try{return JSON.parse(localStorage.getItem(k))}catch(e){return null}},set(k,v){try{localStorage.setItem(k,JSON.stringify(v))}catch(e){}}};

function defaultPol(){return{split:50,fare:3.3,fuel:0,toll:0,cordon:0,park:0,hst:0,reg:0,dc:0,lvc:0,borrow:0,bike:5,ev:0,go:100,integ:0}}
function evShare(y){const sh=st?(st.pol.fuel*.05+(st.evShift||0)+(st.fed?((st.fed.evm??.5)-.3)*3:0)+(st.glob?(st.glob.oil-1)*4:0)):0;return .95/(1+Math.exp(-(y-2045+sh)/7))}

function newGame(seed,horizon,opt){
 opt=opt||{};const r=R(seed,'init');
 st={v:3,scn:opt.scn||'free',whatIf:opt.wi||'today',ach:{},agents:[],stories:[],glob:{us:1,oil:1,rate:.0225,cad:.72,mat:1,tariff:.12},gev:[],seed,horizon,year:2026,over:false,pol:defaultPol(),sandbox:false,live:false,
  z:ZD.map(z=>({pop:z.pop,jobs:z.jobs,intPop:z.pop,greenPop:0,green:z.green,cap:z.cap,artSpent:0,artAdd:0,brtSpent:0,brt:0,upz:0,bike:z.bike,busX:0})),evShift:0,gen:[],tripRate:1,remote:1,clock:{day:0,hour:7},autoPause:true,
  tti:ZD.map(z=>z.tti),asc:new Array(N).fill(0),k:new Array(N).fill(1),
  proj:{},debt:0,approval:52,hist:[],news:[],crowd:1,crowdF:1,shareShock:0,carTimeMul:1,capMul:1,
  fx:{rec:0,oil:0,imm:0,immSign:0,grantT:0,grantR:0,storm:0},
  farmland:0,unmet:0,lastDP:.13,buzz:0,reform:0,flags:{goex:[],sc:1,u407:.55,hsr:[]},
  city:CITIES.map(c=>({lean:c.lean,tax:c.tax,nimby:c.nimby,levy:Math.round(c.tax*4),bus:100,upzone:c.nimby<.45,roadShare:+(1-c.lean).toFixed(2),leader:c.leader,statement:'',src:'personality',deficit:0})),
  prov:{party:'PC',leader:'Premier Doug Ford',split:.45,cap:1.1,bans:{...PROV_PARTIES.PC.bans},statement:'',src:'personality',next:2029+(r()<.4?0:1)},
  fed:{party:'LIB',leader:'Prime Minister Mark Carney',transit:1,road:.35,alto:1,statement:'',src:'personality',next:2029},
  mx:{priorities:[...PROV_PARTIES.PC.mx],reformInvest:1,statement:'',src:'personality'},
  pots:{},life:null,events:[]
 };
 for(const p of PJ){
  const s={status:p.status||'proposed',spent:0,by:null};
  if(p.status==='building'){const rr=R(seed,'delay',p.id);const lateMean=(p.side==='r'?1.3:2.2)*p.risk;let d=Math.round(Math.min(lateMean*2.6,-Math.log(1-rr()*.98)*lateMean));if(p.id==='c_gard')d=0;s.official=p.open;s.open=p.open;s.actual=p.open+d;s.by=p.by;}
  st.proj[p.id]=s;
 }
 // macro event schedule (depends only on seed, not on choices)
 const er=R(seed,'events');
 for(let y=2027;y<=2126;y++){
  if(er()<.07)st.events.push({y,t:'rec'});
  if(er()<.04)st.events.push({y,t:'fedT'});
  if(er()<.04)st.events.push({y,t:'provR'});
  if(er()<.08)st.events.push({y,t:'tbm',r:er()});
  if(er()<.05)st.events.push({y,t:'infl'});
  if(er()<.012)st.events.push({y,t:'pand'});
  if(er()<.05)st.events.push({y,t:'oil'});
  if(er()<.05)st.events.push({y,t:er()<.5?'immUp':'immDn'});
  if(er()<.05)st.events.push({y,t:'reformWin',r:er()});
  if(er()<.04)st.events.push({y,t:er()<.5?'remoteUp':'remoteDn'});
  if(er()<.06)st.events.push({y,t:'strike',r:er()});
  if(er()<.05)st.events.push({y,t:'labour'});
  if(er()<.04+(y-2026)*.0006)st.events.push({y,t:'fail',r:er()});
  if(er()<.06)st.events.push({y,t:'land',r:er()});
  if(er()<.04)st.events.push({y,t:'greenbelt'});
 }
 const gr2=R(seed,'gev');for(let y=2027;y<=2126;y++){const x=gr2();if(x<.04)st.gev.push({y,t:'tariffUp'});else if(x<.075)st.gev.push({y,t:'tariffDn'});else if(x<.12)st.gev.push({y,t:'rateUp'});else if(x<.17)st.gev.push({y,t:'rateDn'});else if(x<.2)st.gev.push({y,t:'boom'});else if(x<.23)st.gev.push({y,t:'supply'})}
 st.events.push({y:2040+Math.floor(er()*16),t:'av'});
 if(er()<.35)st.events.push({y:2070+Math.floor(er()*35),t:'demo'});
 fedApply('LIB');initSocial();
 calibrate();
 applyWhatIf(st.whatIf);
 const net=network(),m=settle(net);
 rebaseSocial(m);
 st.life=lifeYear(m,net,2026);
 economy(m);
 const fin=finance(m,net,st.life,true);
 st.last={m,fin,net};
 initAgents();v3Init();v4Init();
 record(m,fin,net);v3Record();v4Record();
 news('Welcome to 2026. Line 5 Eglinton and Line 6 Finch West have just opened. Ontario Line, the Scarborough and Yonge North subway extensions, Eglinton West, the Hazel McCallion LRT, Highway 413 and the Bradford Bypass are under construction.');
 news('Your role: chair of a new GTHA Transportation Authority. You control regional taxes, borrowing and where regional capital goes. Cities, Queen\'s Park, Ottawa and Metrolinx are run by AI players with their own goals.');
}

/* ============ network ============ */
function isOpen(l){if(!l.proj)return l.status==='open';return st.proj[l.proj]&&st.proj[l.proj].status==='open'}
function hwOpen(h){if(!h.proj)return true;return st.proj[h.proj].status==='open'}
function network(){
 const RT=new Array(N).fill(0),GO=new Array(N).fill(0),CAP=ZD.map((z,i)=>z.art*(1+st.z[i].artAdd));
 for(const l of LINES){
  if(!isOpen(l)||l.kind==='hsr')continue;
  let w=KW[l.kind];
  if(l.w)w*=l.w;if(l.kind==='go'&&st.flags.goex.includes(l.id))w*=1.8;if(l.kind==='go')w*=st.pol.go/100*v3goRel(l.id);
  if(l.kind==='streetcar')w*=st.flags.sc;
  l.zs.forEach(zi=>{if(l.kind==='go'||l.kind==='up')GO[zi]+=w;else RT[zi]+=w});
 }
 let laneKm=0;
 for(const h of HW){
  if(!hwOpen(h))continue;
  let lanes=h.lanes;
  if(h.id==='hgard'&&st.proj.c_gard.status!=='open')lanes-=2;
  const util=h.toll?st.flags.u407:1;
  for(const [zi,len] of h.seg){CAP[zi]+=lanes*len*3*util;laneKm+=lanes*len}
 }
 const hsr=st.flags.hsr;
 return{RT,GO,CAP:CAP.map(c=>c*st.capMul),laneKm:laneKm+ZD.reduce((a,z,i)=>a+z.art*(1+st.z[i].artAdd)*.3,0),hsr};
}

/* ============ travel model ============ */
function travel(net){
 const Z=st.z,T=st.tti,RT=net.RT,GO=net.GO,pol=st.pol,y=st.year,ev=evShare(y),oil=st.glob?st.glob.oil:1,cm=st.carTimeMul,carb=(st.fed&&st.fed.carbon||0)*.00018,nf=Z.map((z,i)=>st.nf0?(z.newc||0)/z.pop-st.nf0[i]:0);
 const bans=st.sandbox?{}:st.prov.bans;
 const toll=bans.toll?0:pol.toll,fuel=bans.fuel?0:pol.fuel,cordon=bans.cordon?0:pol.cordon;
 const out={share:[],avgT:[],acc:[],carAcc:[],lab:new Array(N).fill(0),L:new Array(N).fill(0),rides:0,fareFlow:0,vkt:0,interVKT:0,delay:0,carTrips:0,carTEY:0,trTEY:0,tripsTot:0};
 const park=ZD.map(z=>z.park+pol.park/250*.6);
 const hsrPairs=new Set(net.hsr.map(id=>ZI[id]));
 out.trOnly=[];out.act=[];out.ct=[];out.tt=[];out.sp=[];out.ac=[];out.vktZ=new Array(N).fill(0);out.ridesZ=new Array(N).fill(0);out.actTrips=0;out.bikeKm=0;
 const A=ZD.map((z,i)=>clamp(z.act*Math.pow(st.z[i].bike/z.bike,.5)*Math.pow(st.z[i].pop/z.pop,.25)*(1+.25*Math.tanh((y-2026)/25))*(1+.15*((st.z[i].culture||0)-(st.cul0?st.cul0[i]:0))),0,.6));
 for(let i=0;i<N;i++){
  const zi=Z[i],c=st.city[CITY_OF[i]];
  const busEff=c.bus/100*(1+zi.brt+zi.busX)*(1-(st.aust||0))*v3busM(i);
  let W=0,CA=0;const rows=[];out.ct[i]=[];out.tt[i]=[];out.sp[i]=[];out.ac[i]=[];
  for(let j=0;j<N;j++){
   const same=i===j,d=same?ZD[i].intra:DIST[i][j];
   const tti=same?T[i]:(T[i]+T[j])/2;
   const ff=5+d/(same?28:55)*60;
   const carT=(5+(ff-5)*tti)*cm;
   const vT=same?10+17*Math.tanh(RT[i]/30):12+12*Math.tanh(RT[i]/30)+12*Math.tanh(RT[j]/30)+(d>12?26*Math.tanh(GO[i]/3)*Math.tanh(GO[j]/3):0);
   let trT=5+11/busEff+d/vT*60;
   let trC=pol.fare*(same?1:1+(pol.integ?Math.min(.5,d/70):Math.min(1.3,d/30)));
   if(!same&&((i===0&&hsrPairs.has(j))||(j===0&&hsrPairs.has(i)))){if(trT>58){trT=58;trC=Math.max(trC,28)}}
   if(j===0)trT*=st.crowdF;
   const carC=d*.16*oil+fuel/100*.08*d*(1-ev)+carb*d*(1-ev)+(same?0:d*.45*toll)+park[j]+(j===0?cordon*(i===0?.5:1):0);
   const sh=1/(1+Math.exp(-(.06*(carT-trT)+.11*(carC-trC)+st.asc[i]+v3asc(i)+v4asc(i)+st.shareShock+1.0*nf[i])));out.ct[i][j]=carT;out.tt[i][j]=trT;out.sp[i][j]=sh;
   const act=same?A[i]:(d<14?A[i]*.25:0);out.ac[i][j]=act;
   const t=act*(5+d/11*60)+(1-act)*(sh*trT+(1-sh)*carT);
   const w=Z[j].jobs*Math.exp(-t/20)*(same?1.8:1);
   W+=w;CA+=Z[j].jobs*Math.exp(-carT/20);
   out.lab[j]+=zi.pop*Math.exp(-t/20);
   rows.push([j,d,sh,t,w,trC,carT,(5+(ff-5))*cm,act,trT]);
  }
  let S=0,TT=0,AC=0,TO=0;
  for(const [j,d,sh0,t,w,trC,carT,ffT,act,trT] of rows){
   const f=w/W,p=zi.pop*f*st.tripRate,sh=sh0*(1-act),cs=(1-sh0)*(1-act);
   S+=f*sh;TT+=f*t;AC+=f*act;TO+=f*trT;
   out.rides+=p*sh;out.ridesZ[i]+=p*sh;out.fareFlow+=p*sh*trC;out.tripsTot+=p;out.actTrips+=p*act;
   const cv=p*cs*d;out.vkt+=cv;out.vktZ[i]+=cv;out.carTrips+=p*cs;out.delay+=p*cs*Math.max(0,carT-ffT);
   if(i===j)out.L[i]+=cv;else{out.L[i]+=cv*.35;out.L[j]+=cv*.35;out.L[MID[i][j]]+=cv*.3;out.interVKT+=cv}
   if(j===0){out.carTEY+=p*cs;out.trTEY+=p*sh}
  }
  out.act[i]=AC;out.trOnly[i]=TO;out.share[i]=S;out.avgT[i]=TT;out.acc[i]=W;out.carAcc[i]=CA;
 }
 return out;
}
function settle(net){
 const gj=st.base?totals().jobs/st.base.jobs:1;
 for(let k=0;k<4;k++){const m=travel(net);for(let i=0;i<N;i++){const fr=st.base?st.base.L[i]*.16*gj*v3truck()*(st.fx.rec>0?.92:1):0;const v=(m.L[i]*v4load(i)+fr)/(st.k[i]*net.CAP[i]);st.tti[i]=st.tti[i]*.5+clamp(1+.15*v**4,1,3.2)*.5}}
 return travel(net);
}
function calibrate(){
 const net=network();
 for(let it=0;it<40;it++){const m=travel(net);ZD.forEach((z,i)=>{const lg=p=>Math.log(p/(1-p));st.asc[i]+=lg(z.share)-lg(clamp(m.share[i],.001,.999))})}
 const m=travel(net);
 st.k=ZD.map((z,i)=>m.L[i]*1.16/(net.CAP[i]*Math.pow((z.tti-1)/.15,.25)));
 const g=totals();
 st.base={pop:g.pop,jobs:g.jobs,rides:m.rides,fareFlow:m.fareFlow,vkt:m.vkt,interVKT:m.interVKT,delay:m.delay,carTEY:m.carTEY,trTEY:m.trTEY,carTrips:m.carTrips,laneKm:net.laneKm,assetT:60,acc:[...m.acc],carAcc:[...m.carAcc],lab:[...m.lab],RT:[...net.RT],avgT:popAvg(m.avgT),share:popAvg(m.share),tti:popAvg(st.tti),act:popAvg(m.act),avgTz:[...m.avgT],L:[...m.L],trOnly:popAvg(m.trOnly),occ:ZD.map((z,i)=>st.z[i].pop/(st.z[i].cap+z.green*.0045)),actTrips:m.actTrips,vktZ:[...m.vktZ],ridesZ:[...m.ridesZ]};
}
function totals(){let pop=0,jobs=0;st.z.forEach(z=>{pop+=z.pop;jobs+=z.jobs});return{pop,jobs}}
function popAvg(a){let s=0,p=0;st.z.forEach((z,i)=>{s+=a[i]*z.pop;p+=z.pop});return s/p}

/* ============ daily life: rush hour, events, weather ============ */
const CARP=[.6,.4,.3,.3,.5,1.5,3.5,6.5,7.6,5.5,4.5,4.8,5,5,5.3,6.6,7.8,8,6.5,5,4,3.3,2.5,1.5];
const TRP=[.3,.2,.1,.1,.4,1.5,4.5,9,10,6,4,4,4.2,4.2,4.5,6,8.6,9,6,4,3,2.5,2,1];
function climate(y){const t=(y-2026)/74;return{snow:Math.max(2,6.5-3.5*t),frz:Math.max(1.5,3-1*t),rain:8+9*t,heat:Math.min(48,12+28*t),flood:.06+.14*t}}
function lifeYear(m,net,y){
 const r=R(st.seed,'life',y),cl=climate(y);
 const days=Array.from({length:365},(_,d)=>({d,w:(d+3)%7<5,wx:null,ev:[]}));
 const pick=(n,from,to,filter)=>{for(let k=0;k<n;k++){for(let t=0;t<20;t++){const d=Math.floor(from+r()*(to-from+1))%365;if(!filter||filter(days[d])){return days[d]}}}return null};
 const place=(n,from,to,fn)=>{for(let k=0;k<n;k++){const dd=Math.floor(from+r()*(to-from))%365;fn(days[(dd+365)%365])}};
 const wx={snow:poisson(cl.snow,r),frz:poisson(cl.frz,r),rain:poisson(cl.rain,r),heat:poisson(cl.heat,r)};
 place(wx.snow,-60,80,d=>d.wx=d.wx||'snow');
 place(wx.frz,-45,75,d=>d.wx=d.wx||'frz');
 place(wx.rain,95,300,d=>d.wx=d.wx||'rain');
 place(wx.heat,152,243,d=>d.wx=d.wx||'heat');
 const flood=r()<cl.flood*(1+(st.farmland||0)/1500);if(flood){const d=days[180+Math.floor(r()*40)];d.wx='flood'}
 const cnt={leafs:41+poisson(4,r),raptors:41+(r()<.4?poisson(6,r):0),jays:81+(r()<.25?poisson(7,r):0),tfc:17,argos:9,concerts:45+poisson(10,r)};
 place(cnt.leafs,-90,105,d=>d.ev.push('Leafs'));place(cnt.raptors,-90,105,d=>d.ev.push('Raptors'));place(cnt.jays,95,272,d=>d.ev.push('Jays'));place(cnt.tfc,65,300,d=>d.ev.push('TFC'));place(cnt.argos,160,300,d=>d.ev.push('Argos'));place(cnt.concerts,120,280,d=>d.ev.push('Concert'));
 for(let d=228;d<246;d++)days[d].ev.push('CNE');
 days[213].ev.push('Caribana');days[178].ev.push('Pride');
 const champ=r()<.03?['Leafs','Raptors','Jays'][Math.floor(r()*3)]:null;
 if(champ)days[170].ev.push(champ+' parade');
 // effects
 let wsum=0,vcA=0;for(let i=0;i<N;i++){const v=m.L[i]/(st.k[i]*net.CAP[i]);vcA+=m.L[i]*v;wsum+=m.L[i]}vcA/=wsum;
 const rtTot=net.RT.reduce((a,b)=>a+b,0)+net.GO.reduce((a,b)=>a+b,0);
 const res=Math.tanh(rtTot/180);
 const tti=v=>1+.15*v**4;
 const base=tti(vcA);
 let rd=0,tr=0,eventRiders=0,worst={x:0};
 for(const day of days){
  const k=dayFx(day);
  const dem=(day.w?1:.68)*k.dem*(1+k.down*.25);
  const v=vcA*dem/k.cap;
  const x=tti(v)/(day.w?base:tti(vcA*.68))-1;
  const tx=(1-k.tcap)*(1-.65*res)+k.down*.12*st.crowd;
  rd+=x;tr+=tx;
  if(k.down)eventRiders+=k.down*30000*m.share[0];
  if(x+tx>worst.x)worst={x:x+tx,day};
 }
 const champTxt=champ?champ:null;
 return{dayList:days.map(d=>[d.wx||'',d.ev.join('|')]),wx,cnt,flood,champ:champTxt,road:rd/365,transit:tr/365,eventRiders,worst:{d:worst.day?worst.day.d:0,wx:worst.day?worst.day.wx:null,ev:worst.day?worst.day.ev:[]},res,vcA,stormCost:(flood?.35:0)+wx.frz*.02+wx.snow*.015};
}
function dayFx(day){
 let cap=1,dem=1,tcap=1,down=0;
 switch(day.wx){case 'snow':cap=.66;dem=.88;tcap=.8;break;case 'frz':cap=.55;dem=.85;tcap=.7;break;case 'rain':cap=.86;tcap=.95;break;case 'heat':cap=.97;tcap=.9;break;case 'flood':cap=.7;tcap=.75;break}
 for(const e of day.ev){if(/parade/.test(e))down+=2.5;else if(e==='CNE'||e==='Caribana'||e==='Pride')down+=.8;else if(e==='Jays'||e==='Concert')down+=.45;else down+=.35}
 return{cap,dem,tcap,down};
}

/* ============ finance ============ */
function cityShares(){const t=totals();return CITIES.map(c=>{let p=0,j=0;c.zones.forEach(id=>{p+=st.z[ZI[id]].pop;j+=st.z[ZI[id]].jobs});return{p:p/t.pop,a:(p/t.pop)*.6+(j/t.jobs)*.4}})}
function newOpex(){let o=0;for(const p of PJ){if(p.opex&&st.proj[p.id].status==='open'&&p.status!=='open')o+=p.opex*(p.by==='mx'||p.by==='fed'?.5:1)}return o}
function finance(m,net,life,preview){
 const pol=st.pol,b=st.base,y=st.year,t=totals(),g=t.pop/b.pop,gj=t.jobs/b.jobs,ev=evShare(y),ev0=evShare(2026),rec=st.fx.rec>0?.93:1;
 const eI=st.eIdx||1,assess=Math.pow(g,.85)*Math.pow(gj,.15)*rec*eI;
 const bans=st.sandbox?{}:st.prov.bans;
 const R={},X={},tools={};
 R.muni=4.3*assess;
 R.fares=2.45*(m.fareFlow/b.fareFlow)+life.eventRiders*pol.fare*1e-9*0.7;
 R.prov=2.9*Math.sqrt(g)*eI;
 R.fed=.4*Math.sqrt(g)*eI;
 tools.fuel=bans.fuel?0:pol.fuel*.075*(m.vkt/b.vkt)*(1-ev)/(1-ev0)*rec;
 tools.toll=bans.toll?0:pol.toll*22*(m.interVKT/b.interVKT);
 tools.cordon=bans.cordon?0:pol.cordon*.075*(m.carTEY/b.carTEY);
 tools.park=pol.park*.0015*gj;
 tools.hst=bans.hst?0:pol.hst*1.35*g*rec;
 tools.reg=pol.reg*.0047*Math.sqrt(m.carTrips/b.carTrips);
 tools.dc=pol.dc*st.lastDP*.385;
 let lvcBase=0;st.z.forEach((z,i)=>{lvcBase+=(z.lastDP||0)*Math.tanh(net.RT[i]/15)*(z.upz>0?1:.3)});
 tools.lvc=pol.lvc/100*25*lvcBase;
 const busBase=3.0*Math.sqrt(g);
 const wage=Math.pow(1.003,y-2026),aus=st.aust||0;X.bus=busBase*wage*(1-aus);
 X.rail=(1.9+newOpex()+1.0*(pol.go-100)/100)*wage*(1-aus*.5);
 let assetT=b.assetT;for(const p of PJ)if(p.side==='t'&&p.status!=='open'&&st.proj[p.id].status==='open'&&p.by!=='fed')assetT+=(st.proj[p.id].true||p.cost)*(p.by==='mx'?.4:1);
 X.trSOGR=(2.1+.018*(assetT-b.assetT))*(1-aus*.6);
 const lk=net.laneKm/b.laneKm;
 X.rdOps=1.3*Math.pow(lk,.8);X.rdSOGR=1.8*Math.pow(lk,.8)*(1-aus*.6);
 X.weather=life.stormCost+st.fx.storm;
 X.ev=pol.ev;
 const rate=(st.glob?st.glob.rate+.012:.043)-(st.fed&&st.fed.cib?.008:0)+(st.debt>4*sum(R)?.015:0);
 X.debt=st.debt*rate+st.debt/30;
 const own=sum(R)+sum(tools),need=sum(X);
 const borrow=st.debt>(st.fed&&st.fed.cib?3.5:3)*own?0:pol.borrow;
 let free=own-need+borrow,emergency=0;if(free<0){emergency=-free;free=0}
 // cities: extra levy and bus service above/below 100%
 const sh=cityShares(),city=CITIES.map((c,ci)=>{const s=st.city[ci];const lev=s.levy*.145*sh[ci].a*assess/eI*(st.cityE?st.cityE[ci]:1);const busX=busBase*sh[ci].p*(s.bus-100)/100;return{lev,busX,net:lev-busX}});
 // senior governments
 const provBase=(y<=2029?1.5:Math.min(5,1.5+(y-2029)*.7))*Math.sqrt(g)*rec;
 const provCap=provBase*(st.sandbox?1:st.prov.cap);
 const fp=st.sandbox?{transit:1,road:.35}:st.fed;
 const comp=compliance(),fedT=.9*fp.transit*Math.sqrt(g)*comp,fedR=.6*fp.road*Math.sqrt(g);
 return{R,tools,X,own,need,borrow,emergency,free,rate,city,provCap,fedT,fedR,comp,assetT,preview:!!preview};
}
const sum=o=>Object.values(o).reduce((a,b)=>a+b,0);

/* ============ household costs (average citizen) ============ */
function household(m,fin){
 const y=st.year,ev=evShare(y),pol=st.pol,b=st.base,bans=st.sandbox?{}:st.prov.bans;
 const KKM=18000/(b.vkt/b.pop*2.6),KTR=1100/(3.3*b.rides/b.pop*2.6);
 const hhs=totals().pop/2.6;
 const taxes=(fin.R.muni+sum(fin.tools)+st.city.reduce((a,s,ci)=>a+fin.city[ci].lev,0))/hhs*1e3;
 let agg={car:0,fuel:0,park:0,transit:0,bike:0,tax:0,total:0,hours:0,cars:0},P=0;
 const zones=ZD.map((z,i)=>{
  const Zp=st.z[i].pop,sh=m.share[i],ac=m.act[i];
  const cars=clamp(.35+1.6*Math.pow(Math.max(0,1-sh-ac),1.3),.3,2.2);
  const km=m.vktZ[i]/Zp*2.6*KKM;
  const own=cars*(7800+pol.reg);
  const run=km*((1-ev)*(.13*(st.glob?.7+.3*st.glob.oil:1)+(bans.fuel?0:pol.fuel)/100*.08+(st.fed.carbon||0)*.00018*.1)+ev*.035+.05)+km*.35*(bans.toll?0:pol.toll);
  const park=km/18000*380+pol.park/250*.6*250*cars*.45+(i===0?(bans.cordon?0:pol.cordon)*60*cars:0);
  const transit=m.ridesZ[i]/Zp*2.6*KTR*pol.fare;
  const bike=ac*2.6*260;
  const hours=m.avgT[i]*2*240/60*1.3;
  const total=own+run+park+transit+bike+taxes;
  const o={cars,car:own,fuel:run,park,transit,bike,tax:taxes,total,hours};
  for(const k in agg)agg[k]+=o[k]*Zp;P+=Zp;return o});
 for(const k in agg)agg[k]/=P;
 return{zones,avg:agg};
}
function homePrice(i){const z=st.z[i],cap=intCap(i)+z.green*.0045+z.greenPop,occ=z.pop/cap,o0=st.base.occ[i],acc=st.last?st.last.m.acc[i]/st.base.acc[i]:1;return ZD[i].price*Math.pow(occ/o0,1.2)*Math.pow(acc,.3)*clamp(1+(.0225-(st.glob?st.glob.rate:.0225))*5,.75,1.25)*Math.pow(z.prod||1,.5)}
function equity(m,fin){const pol=st.pol,KTR=1100/(3.3*st.base.rides/st.base.pop*2.6);const tOnly=popAvg(m.trOnly);const pass=pol.fare*47*12*1.6;const carFree=pass+260;const lowCar=5200+12000*((1-evShare(st.year))*(.13+(st.sandbox||!st.prov.bans.fuel?pol.fuel/100*.08:0))+evShare(st.year)*.035+.05)+pol.reg;return{tOnly,carFree,lowCar,carFreeShare:carFree/45000,lowCarShare:lowCar/45000}}
function deaths(m){const bk=st.z.reduce((a,z)=>a+z.bike,0),bk0=ZD.reduce((a,z)=>a+z.bike,0);return 230*Math.pow(m.vkt/st.base.vkt,.9)*(1-.25*Math.tanh((bk-bk0)/1500))*(st.av?.75:1)}

/* ============ politics & AI players ============ */
function news(txt,y){st.news.unshift({y:y||st.year,txt});if(st.news.length>400)st.news.length=400}
function provApply(party,leader){const P=PROV_PARTIES[party];st.prov.party=party;st.prov.leader=leader;st.prov.split=P.split;st.prov.cap=P.cap;st.prov.bans={...P.bans};st.mx.priorities=[...P.mx];
 for(const id of (P.cancel||[])){const s=st.proj[id];if(!s)continue;if(s.status==='building'){const prog=projProgress(id);if(prog<.65){s.status='cancelled';news(`The new ${P.name} government cancels ${PI[id].name}.`);const l=LINE_BY_PROJ[id];}}}
}
function projProgress(id){const p=PI[id],s=st.proj[id];if(s.status==='open')return 1;if(s.official){const span=Math.max(1,s.official-2022);return clamp((st.year-2022)/span,0,1)}if(s.status==='building')return clamp(s.spent/(s.true||p.cost),0,1);return 0}
function elections(y){
 const r=R(st.seed,'elect',y);
 const appr=st.approval;
 // Ontario (no fixed date after 2025; must be held by early 2030)
 if(y===st.prov.next){
  const late=PJ.filter(p=>st.proj[p.id].official&&st.proj[p.id].open>st.proj[p.id].official+1).length;st.prov.appr=clamp(appr-late*1.5,5,95);const inc=st.prov.party;const hpI=st.hist.length?st.hist[st.hist.length-1].homePrice/st.hist[0].homePrice:1,hv=CITIES.reduce((a,c,ci)=>a+voters(ci).housing,0)/CITIES.length;const keep=r()<clamp(.42+(st.prov.appr-50)/70+(inc==='PC'&&y<2031?.08:0)-Math.max(0,hpI-1.1)*hv*.8,.12,.85);
  let party=inc;if(!keep){const pool=Object.keys(PROV_PARTIES).filter(p=>p!==inc);const w={PC:.48,LIB:.34,NDP:.26,GRN:.06};let tot=pool.reduce((a,p)=>a+w[p],0),x=r()*tot;for(const p of pool){x-=w[p];if(x<=0){party=p;break}}}
  const leader=party==='PC'&&inc==='PC'&&y<2031?'Premier Doug Ford':(`${PROV_PARTIES[party].name} Premier`);
  if(party!==inc){provApply(party,leader);news(`Ontario election: a ${PROV_PARTIES[party].name} government takes power. ${PROV_PARTIES[party].blurb}`)}else{st.prov.leader=leader;news(`Ontario election: the ${PROV_PARTIES[party].name} government is re-elected.`)}
  st.prov.next=y+4+(r()<.25?-1:0);st.prov.due=true;st.alert='Ontario election';
 }
 if(y===st.fed.next){
  const inc=st.fed.party;const hpI=st.hist.length?st.hist[st.hist.length-1].homePrice/st.hist[0].homePrice:1;const debate=hpI>1.12&&(st.fed.imm||1)>=.95;if(debate)news('Housing costs and immigration levels dominate the federal campaign.');const keep=r()<(debate?.4:.5);let party=inc;
  if(!keep){const pool=Object.keys(FED_PARTIES).filter(p=>p!==inc);party=r()<.7?(pool.includes('CPC')?'CPC':pool[0]):pool[pool.length-1]}
  const F=FED_PARTIES[party];st.fed.party=party;st.fed.transit=F.transit;st.fed.road=F.road;st.fed.alto=F.alto;fedApply(party);if(debate)st.fed.imm*=.9;st.fed.leader=party==='LIB'&&inc==='LIB'&&y<2031?'Prime Minister Mark Carney':`${F.name} Prime Minister`;
  news(party!==inc?`Federal election: a ${F.name} government wins. ${F.blurb}`:`Federal election: the ${F.name} government is re-elected.`);
  if(!F.alto){for(const id of ['f_alto1','f_alto2','f_altow']){const s=st.proj[id];if(s.status==='building'&&r()<.6){s.status='cancelled';news(`Ottawa cancels ${PI[id].name}. Sunk design and early-works money is written off.`)}}}
  st.fed.next=y+4;st.fed.due=true;st.alert=(st.alert?st.alert+' · ':'')+'Federal election';
 }
 // municipal elections every 4 years from 2026 (Toronto re-elected Olivia Chow in Oct 2026)
 if((y-2026)%4===0){
  CITIES.forEach((c,ci)=>{const s=st.city[ci];const zs=c.zones.map(id=>ZI[id]);const h=st.hist;const prev=h.length>4?h[h.length-4]:h[0];
   const tNow=zs.reduce((a,i)=>a+(st.last?st.last.m.avgT[i]:0),0)/zs.length;const tPrev=prev?prev.cityT[ci]:tNow;
   s.appr=clamp(55-(tNow-tPrev)*3-s.levy*.8+(s.bus-100)*.05,10,90);const upset=r()<clamp(.25+(50-s.appr)/80,.08,.75);
   const vt=voters(ci);if(upset){const dir=(vt.housing+vt.transit)-(vt.roads+vt.cost)+(r()-.5)*.4>0?1:-1;s.nimby=clamp(s.nimby-(vt.housing-.25)*.3,.1,.9);s.lean=clamp(s.lean+dir*(.12+r()*.18),.1,.95);s.tax=clamp(s.tax+(r()-.55)*.2,.1,.9);s.nimby=clamp(s.nimby+(r()-.5)*.2,.1,.9);s.leader='New mayor/council ('+y+')';news(`${c.name} elects new leadership leaning ${s.lean>.55?'toward transit':s.lean<.4?'toward roads':'to the centre'}.`)}
   else if(y>2026)news(`${c.name} re-elects its council.`);
   s.due=true});
 }
}
function ruleCity(ci,y,term){
 const c=CITIES[ci],s=st.city[ci],zs=c.zones.map(id=>ZI[id]),m=st.last.m;
 const tti=zs.reduce((a,i)=>a+st.tti[i],0)/zs.length,share=zs.reduce((a,i)=>a+m.share[i],0)/zs.length;
 const room=zs.reduce((a,i)=>a+Math.max(0,intCap(i)-st.z[i].intPop)+st.z[i].green*.0045,0);
 const fin=st.last.fin.city[ci];
 if(term){
  s.levy=Math.round(clamp(s.tax*9+(tti-1.3)*6-(st.approval<40?2:0),0,15));
  s.bus=Math.round(clamp(85+s.lean*70+(share>.3?10:0),70,200)/5)*5;
  s.upzone=s.nimby<.5||(room<.15&&s.lean>.4);
  s.roadShare=+clamp(1-s.lean+(tti>1.5&&s.lean<.5?.1:0),0,1).toFixed(2);
  s.statement=s.lean>.6?`We'll keep growing transit service and push buses into dedicated lanes.`:s.lean<.4?`Our residents drive; we'll widen arterials and fix intersections first.`:`A balanced approach: some road fixes, some bus priority.`;
  s.src='personality';
 } else if(fin&&fin.net<-.05){s.bus=Math.max(70,s.bus-5);s.levy=Math.min(15,s.levy+1)}
}
function ruleProv(term){const P=PROV_PARTIES[st.prov.party];if(term){st.prov.statement=st.prov.party==='PC'?'We are building highways and subways and we will not bring in road tolls or new taxes.':P.blurb;st.prov.src='personality'}}
function ruleFed(term){if(term){st.fed.statement=FED_PARTIES[st.fed.party].blurb;st.fed.src='personality'}}
function ruleMx(term){
 const late=Object.values(st.proj).filter(s=>s.official&&s.actual>s.official).length;
 if(term){st.mx.reformInvest=late>=4?3:late>=2?2:1;st.mx.statement=st.mx.reformInvest>=2?'Delivery reform is our priority: more in-house engineering, standard station designs and alliance contracts instead of risky P3s.':'We are focused on getting the current program open.';st.mx.src='personality'}
}

/* Live AI: each player runs on its own Claude model at the start of each term */
let sampleFn=null,liveBusy=false;
(async()=>{try{if(window.claude&&window.claude.use){sampleFn=await window.claude.use('sample')}}catch(e){sampleFn=null}render()})();
function snapshotFor(kind,ci){
 const h=st.hist[st.hist.length-1],m=st.last.m;
 const reg=`Region ${st.year}: population ${h.pop.toFixed(2)}M, avg commute ${h.avgT.toFixed(1)} min, transit share ${(h.share*100).toFixed(1)}%, congestion index ${h.tti.toFixed(2)}, transport CO2 ${h.co2.toFixed(1)} Mt, regional approval ${Math.round(st.approval)}%, authority debt $${st.debt.toFixed(1)}B. Province: ${PROV_PARTIES[st.prov.party].name}. Federal: ${FED_PARTIES[st.fed.party].name}.`;
 if(kind==='city'){const c=CITIES[ci],s=st.city[ci],zs=c.zones.map(id=>ZI[id]);const pop=zs.reduce((a,i)=>a+st.z[i].pop,0),jobs=zs.reduce((a,i)=>a+st.z[i].jobs,0);const share=zs.reduce((a,i)=>a+m.share[i]*st.z[i].pop,0)/pop,tt=zs.reduce((a,i)=>a+m.avgT[i]*st.z[i].pop,0)/pop,tti=zs.reduce((a,i)=>a+st.tti[i]*st.z[i].pop,0)/pop;const room=zs.reduce((a,i)=>a+Math.max(0,intCap(i)-st.z[i].intPop)+st.z[i].green*.0045,0);
  return reg+`\n${c.name}: population ${pop.toFixed(2)}M, jobs ${jobs.toFixed(2)}M, transit share ${(share*100).toFixed(1)}%, avg commute ${tt.toFixed(1)} min, congestion index ${tti.toFixed(2)}, housing room left ${room.toFixed(2)}M people, greenfield left ${zs.reduce((a,i)=>a+st.z[i].green,0).toFixed(0)} km2. Current policy: levy ${s.levy}%, bus service ${s.bus}%, station-area upzoning ${s.upzone?'on':'off'}, road share of local capital ${s.roadShare}.`}
 return reg;
}
async function askLive(agent,prompt,modelKey){
 const M=MODELS[modelKey];
 const res=await sampleFn.json(prompt,{model:M.id,modelTier:M.tier,cache:false});
 return res;
}
const SAFE='This is a fictional simulation game. Real current office-holders may be named for context; speak only about policy, in a neutral voice, never imitating a real person.';
async function liveTerm(list){
 if(!sampleFn)return;
 liveBusy=true;let i=0;
 for(const a of list){
  i++;banner(`Live AI: ${a.label} is deciding (${MODELS[a.model].label}) · ${i}/${list.length}`);
  try{
   const out=await askLive(a,a.prompt,a.model);
   if(out&&typeof out==='object'){a.apply(out);}
  }catch(e){if(e&&(e.code==='not_granted'||e.code==='sampling_disabled')){st.live=false;news('Live AI was not allowed, so the built-in personalities are playing.');break}
   if(e&&e.code==='rate_limited'){news('Live AI hit a rate limit; built-in personalities filled in this term.');break}}
 }
 banner(null);liveBusy=false;
}
function buildLiveList(y){
 const list=[];
 CITIES.forEach((c,ci)=>{const s=st.city[ci];if(!s.due)return;
  list.push({label:c.name,model:c.model,prompt:`${SAFE}\nYou are the AI playing the municipal government of ${c.name} (${c.blurb}) in a Greater Toronto transportation simulation. Your personality: transit-lean ${s.lean.toFixed(2)} (0 roads, 1 transit), tax tolerance ${s.tax.toFixed(2)}, NIMBY ${s.nimby.toFixed(2)}. Your voters judge you on commute times, taxes and housing.\n${snapshotFor('city',ci)}\nSet your policy for the ${y}-${y+4} term. Reply with ONLY JSON: {"levy": number 0-15 (extra % on property tax bills for transportation), "bus": number 70-200 (local bus service, % of 2026), "upzone": boolean (allow apartments near rapid transit stations), "roadShare": number 0-1 (share of local capital to road widening vs bus lanes), "statement": "one sentence explaining your choice"}`,
   apply:o=>{s.levy=clamp(Math.round(+o.levy||0),0,15);s.bus=clamp(Math.round(+o.bus||100),70,200);s.upzone=!!o.upzone;s.roadShare=clamp(+o.roadShare||0,0,1);s.statement=String(o.statement||'').slice(0,280);s.src=MODELS[c.model].label}})});
 if(st.prov.due)list.push({label:'Government of Ontario',model:'opus',prompt:`${SAFE}\nYou are the AI playing the Government of Ontario (${PROV_PARTIES[st.prov.party].name} party; ${PROV_PARTIES[st.prov.party].blurb}) in a Greater Toronto transportation simulation.\n${snapshotFor('prov')}\nHighway projects you may prioritise: ${PJ.filter(p=>p.side==='r'&&p.by==='prov'&&st.proj[p.id].status==='proposed').map(p=>p.id+' ('+p.name+', $'+p.cost+'B)').join('; ')}.\nCancellable: ${PJ.filter(p=>p.cancel&&st.proj[p.id].status==='building').map(p=>p.id).join(', ')||'none'}.\nReply with ONLY JSON: {"transitSplit": 0.2-0.9 (share of provincial capital to transit), "capitalMultiplier": 0.7-1.4, "allowTolls": bool, "allowFuelTax": bool, "allowSalesTax": bool, "allowCordon": bool, "highwayPriorities": [project ids], "cancel": [project ids], "statement": "one sentence"}`,
  apply:o=>{st.prov.split=clamp(+o.transitSplit||.5,.2,.9);st.prov.cap=clamp(+o.capitalMultiplier||1,.7,1.4);st.prov.bans={toll:o.allowTolls?0:1,fuel:o.allowFuelTax?0:1,hst:o.allowSalesTax?0:1,cordon:o.allowCordon?0:1};if(Array.isArray(o.highwayPriorities))st.prov.hwyPri=o.highwayPriorities.filter(id=>PI[id]&&PI[id].side==='r');if(Array.isArray(o.cancel))o.cancel.forEach(id=>{if(PI[id]&&PI[id].cancel&&st.proj[id].status==='building'){st.proj[id].status='cancelled';news(`Ontario cancels ${PI[id].name}.`)}});st.prov.statement=String(o.statement||'').slice(0,280);st.prov.src=MODELS.opus.label}});
 if(st.mx.due)list.push({label:'Metrolinx',model:'opus',prompt:`${SAFE}\nYou are the AI running Metrolinx, the provincial transit agency, in a Greater Toronto transportation simulation. Current projects are running late (${PJ.filter(p=>st.proj[p.id].official&&st.proj[p.id].status==='building').map(p=>p.name+' official '+st.proj[p.id].open).join('; ')}). Delivery reform index ${st.reform.toFixed(2)} (0-1).\n${snapshotFor('mx')}\nTransit projects you may prioritise: ${PJ.filter(p=>p.side==='t'&&p.by==='mx'&&st.proj[p.id].status==='proposed').map(p=>p.id+' ('+p.name+', $'+p.cost+'B)').join('; ')}.\nReply with ONLY JSON: {"priorities": [up to 6 project ids in order], "reform": 0-3 (yearly delivery-reform effort; costs $0.1B per level), "statement": "one sentence"}`,
  apply:o=>{if(Array.isArray(o.priorities))st.mx.priorities=o.priorities.filter(id=>PI[id]&&PI[id].side==='t').slice(0,6);st.mx.reformInvest=clamp(Math.round(+o.reform||1),0,3);st.mx.statement=String(o.statement||'').slice(0,280);st.mx.src=MODELS.opus.label}});
 if(st.fed.due)list.push({label:'Government of Canada',model:'sonnet',prompt:`${SAFE}\nYou are the AI playing the Government of Canada (${FED_PARTIES[st.fed.party].name}; ${FED_PARTIES[st.fed.party].blurb}) in a Greater Toronto transportation simulation. Alto high-speed rail status: ${st.proj.f_alto2.status}.\n${snapshotFor('fed')}\nCurrent levers: housing conditions on transit money ${(st.fed.hcond||0).toFixed(2)}, consumer carbon price $${st.fed.carbon||0}/t, EV sales mandate ${(st.fed.evm||0).toFixed(2)}, Canada Infrastructure Bank lending ${st.fed.cib?"on":"off"}, immigration ${(st.fed.imm||1).toFixed(2)} of 2026 levels.\nReply with ONLY JSON: {"transitFund": 0.3-1.6 (multiplier on the permanent Canada Public Transit Fund), "roadFund": 0-1, "supportAlto": bool, "housingConditions": 0-1 (how much transit money is withheld from cities that block apartments near stations), "carbonPrice": 0-200 (consumer carbon price, $/tonne, 90% rebated), "evMandate": 0-1, "infrastructureBank": bool (low-cost loans for transit), "immigration": 0.6-1.3 (multiplier on 2026 immigration levels), "statement": "one sentence"}`,
  apply:o=>{st.fed.transit=clamp(+o.transitFund||1,.3,1.6);st.fed.road=clamp(+o.roadFund||.3,0,1);if(o.housingConditions!=null)st.fed.hcond=clamp(+o.housingConditions||0,0,1);if(o.carbonPrice!=null)st.fed.carbon=clamp(+o.carbonPrice||0,0,200);if(o.evMandate!=null)st.fed.evm=clamp(+o.evMandate||0,0,1);if(o.infrastructureBank!=null)st.fed.cib=o.infrastructureBank?1:0;if(o.immigration!=null)st.fed.imm=clamp(+o.immigration||1,.6,1.3);if(o.supportAlto===false){for(const id of ['f_alto1','f_alto2']){if(st.proj[id].status==='building'){st.proj[id].status='cancelled';news(`Ottawa cancels ${PI[id].name}.`)}}}st.fed.statement=String(o.statement||'').slice(0,280);st.fed.src=MODELS.sonnet.label}});
 return list;
}
async function aiTurn(y){
 if(y===2027||(y-2027)%4===0){st.mx.due=true}
 if(y===2027){st.prov.due=true;st.fed.due=true;st.city.forEach(s=>s.due=true)}
 // rule-based first (also the fallback)
 st.city.forEach((s,ci)=>ruleCity(ci,y,!!s.due));
 ruleProv(!!st.prov.due);ruleFed(!!st.fed.due);ruleMx(!!st.mx.due);
 if(st.live&&sampleFn&&!st.sandbox){const list=buildLiveList(y);if(list.length)await liveTerm(list)}
 st.city.forEach(s=>s.due=false);st.prov.due=st.fed.due=st.mx.due=false;
 if(st.sandbox){st.city.forEach((s,ci)=>{s.levy=st.sbCity.levy;s.bus=st.sbCity.bus;s.upzone=st.sbCity.upzone;s.roadShare=1-st.pol.split/100})}
 st.z.forEach((z,i)=>{z.upz=clamp(z.upz+(st.city[CITY_OF[i]].upzone?.1:-.05),0,1)});
}

/* ============ events ============ */
function macro(y){
 const fx=st.fx;['rec','oil','imm'].forEach(k=>{if(fx[k]>0)fx[k]--});st.shareShock*=.7;
 for(const e of st.events.filter(e=>e.y===y)){
  switch(e.t){
   case 'rec':fx.rec=2;news('Recession: tax revenue falls and growth slows for two years.');break;
   case 'fedT':fx.grantT+=3;news('Ottawa announces a $3B one-time transit infrastructure top-up for the region.');break;
   case 'provR':fx.grantR+=2.5;news('Queen\'s Park announces a $2.5B one-time "Get It Built" roads fund.');break;
   case 'tbm':{const b=PJ.filter(p=>st.proj[p.id].status==='building'&&p.side==='t'&&p.line);if(b.length){const p=b[Math.floor(e.r*b.length)],s=st.proj[p.id];if(s.official)s.actual+=1;else{s.extra=(s.extra||0)+1;s.true*=1.06}news(`Tunnelling and utility problems hit ${p.name}. Expect another year of delay.`)}break}
   case 'infl':PJ.forEach(p=>{const s=st.proj[p.id];if(s.status==='building'&&!s.official){s.true*=1.12}});news('Construction cost spike: steel, labour and concrete push active project budgets up 12%.');break;
   case 'pand':st.shareShock=-1.3;st.tripRate=.75;news('A pandemic empties offices. Transit ridership collapses before slowly recovering.');break;
   case 'oil':fx.oil=3;news('Oil shock: gas prices jump for three years, pushing some drivers onto transit.');break;
   case 'immUp':fx.imm=3;fx.immSign=1;news('Immigration targets rise: faster population growth for three years.');break;
   case 'immDn':fx.imm=3;fx.immSign=-1;news('Immigration targets are cut: slower population growth for three years.');break;
   case 'remoteUp':st.remote=clamp(st.remote-.06,.8,1.05);news('Remote work surges again: fewer people commute every day.');break;
   case 'remoteDn':st.remote=clamp(st.remote+.05,.8,1.05);news('Return-to-office mandates spread: more daily commuters.');break;
   case 'strike':{const who=e.r<.5?'TTC':e.r<.8?'GO Transit':'905 transit';st.shareShock-=.5;st.strikes=(st.strikes||0)+1;st.buzz-=4;news(`${who} workers strike for several weeks. Riders scramble to drive or work from home.`);st.alert=`${who} strike`;break}
   case 'labour':PJ.forEach(p=>{const s=st.proj[p.id];if(s.status==='building'){if(s.official)s.actual+=R(st.seed,'lab',p.id,y)()<.4?1:0;else s.true*=1.06}});news('Skilled trades shortage: construction wages jump, projects slow down and cost more.');break;
   case 'fail':{const opts=['A Line 2 signal failure shuts the subway east of Yonge for days. The old system is past its life.','A chunk of concrete falls from the Gardiner; emergency lane closures for a month.','A water main break floods a major intersection and shuts a streetcar line for weeks.','A bridge on the 401 collector lanes needs emergency repairs.'];news(opts[Math.floor(e.r*opts.length)]);fx.storm+=.3;st.buzz-=2;break}
   case 'land':{const b=PJ.filter(p=>st.proj[p.id].status==='building'&&(p.line||p.hwy));if(b.length){const p=b[Math.floor(e.r*b.length)],s=st.proj[p.id];if(s.official)s.actual+=1;else{s.extra=(s.extra||0)+1;s.true*=1.04}news(`Expropriation dispute: landowners take ${p.name} to the tribunal. One more year and higher land costs.`)}break}
   case 'greenbelt':if(!st.sandbox&&st.prov.party==='PC'){const room=st.z.reduce((a,z)=>a+z.green,0);if(room<500){['br','va','du','rh'].forEach(k=>st.z[ZI[k]].green+=40);st.greenbelt=(st.greenbelt||0)+160;st.buzz-=4;news('Ontario removes 160 km² from the Greenbelt for housing, setting off a public backlash.')}}break;
   case 'demo':st.demo=-.004;news('Birth rates keep falling and immigration slows for good. The region\'s population could start to shrink.');break;
   case 'av':st.av=true;news('Self-driving cars go mainstream. Roads carry more cars per lane, but people tolerate longer drives, so they drive more.');break;
   case 'reformWin':if(st.mx.reformInvest>=2&&e.r<.7){st.reform=clamp(st.reform+.15,0,1);news('Metrolinx delivery reform pays off: a new project finishes on budget. Future delays should shrink.')}break;
  }
 }
 st.tripRate+=(st.remote-st.tripRate)*.35;
 if(st.av){st.capMul=Math.min(1.15,st.capMul+.015);st.carTimeMul=Math.max(.82,st.carTimeMul-.02)}
}

/* ============ construction: openings, delays ============ */
function construction(y){
 for(const p of PJ){
  const s=st.proj[p.id];
  if(s.status!=='building'||!s.official)continue;
  if(y>=s.open-1&&s.actual>s.open){const slip=Math.max(1,Math.ceil((s.actual-s.open)/2));s.open+=slip;news(`${p.name} is delayed again. New target: ${s.open}${s.open-s.official>=3?` (${s.open-s.official} years late)`:''}.`)}
  if(y>=s.open&&y>=s.actual){openProject(p,y)}
 }
 // reform shrinks remaining delays slightly
 if(st.reform>0)for(const p of PJ){const s=st.proj[p.id];if(s.status==='building'&&s.official&&s.actual>s.open&&R(st.seed,'rf',p.id,y)()<st.reform*.25)s.actual--}
}
function openProject(p,y){
 const s=st.proj[p.id];s.status='open';s.opened=y;st.buzz+=p.side==='t'?4:3;
 if(p.upg){if(p.upg.bus)p.upg.bus.forEach(i=>st.z[i].busX+=.08);if(p.upg.go)st.flags.goex.push(...p.upg.go);if(p.upg.sc)st.flags.sc=1.7;if(p.upg.u407)st.flags.u407=1}
 if(p.green)for(const [z,k] of Object.entries(p.green))st.z[ZI[z]].green+=k;
 if(p.hsr)st.flags.hsr.push(...p.hsr);
 const late=s.official&&y>s.official?` (${y-s.official} year${y-s.official>1?'s':''} late)`:'';
 news(`${p.name} opens${late}.`);st.alert=`${p.name} opens${late}`;
 st.justOpened=(st.justOpened||[]).concat(p.id);
}
function startProject(id,by){
 const p=PI[id],s=st.proj[id];if(s.status!=='proposed')return;
 const r=R(st.seed,'start',id,st.year);
 const rf=1-.6*st.reform;
 s.status='building';s.by=by;s.start=st.year;s.spent=0;
 s.true=p.cost*(1+(p.side==='t'?.32:.18)*p.risk*(.2+1.6*r())*rf)*(st.glob?st.glob.mat:1);
 s.extra=Math.round(Math.min(p.yrs,p.yrs*.45*p.risk*-Math.log(1-r()*.97)*rf));
 if(p.appr)st.buzz+=p.appr;
 if(p.hit)for(const [z,k] of Object.entries(p.hit)){st.z[ZI[z]].cap-=k}
 news(`${byName(by)} starts ${p.name}. Budget ${B(p.cost)}, planned opening ${st.year+p.yrs}.`);
}
function byName(by){if(by==='you')return'The Transportation Authority';if(by==='mx')return'Metrolinx';if(by==='prov')return'Ontario';if(by==='fed')return'Ottawa';const c=CITIES.find(c=>'city:'+c.id===by);return c?c.name:by}

/* ============ new ideas: AI players invent projects ============ */
function registerGen(g){
 const p=g.p;PJ.push(p);PI[p.id]=p;
 if(g.line){const l={...g.line};l.zs=l.pts.map(nearest);LINES.push(l);LINE_BY_PROJ[p.id]=l}
 if(g.hw){const h={...g.hw};h.seg=[];for(let i=0;i<h.pts.length-1;i++){const a=h.pts[i],b=h.pts[i+1],len=km(a,b),n=Math.max(1,Math.ceil(len/2));for(let k=0;k<n;k++){const t=(k+.5)/n;h.seg.push([nearest([a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t]),len/n])}}HW.push(h);HW_BY_PROJ[p.id]=h}
}
function genProject(by,side){
 const y=st.year,r=R(st.seed,'gen',by,side,y,st.gen.length),m=st.last.m;
 const pool=by.startsWith('city:')?CITIES.find(c=>'city:'+c.id===by).zones.map(id=>ZI[id]):ZD.map((_,i)=>i);
 const need=i=>side==='t'?st.z[i].pop*(1-m.share[i])*(st.tti[i]-.9):st.z[i].pop*(st.tti[i]-1);
 const i=pool.slice().sort((a,b)=>need(b)-need(a))[Math.floor(r()*Math.min(2,pool.length))];
 const others=ZD.map((_,j)=>j).filter(j=>j!==i).sort((a,b)=>DIST[i][a]-DIST[i][b]);
 const j=others[Math.floor(r()*2)];
 const a=[ZD[i].lo+(r()-.5)*.06,ZD[i].la+(r()-.5)*.04],bb=[ZD[j].lo,ZD[j].la];
 const t=.55+r()*.3,end=[a[0]+(bb[0]-a[0])*t,a[1]+(bb[1]-a[1])*t];
 const mid=[(a[0]+end[0])/2+(r()-.5)*.03,(a[1]+end[1])/2+(r()-.5)*.03];
 const pts=[[a[0]-(end[0]-a[0])*.15,a[1]-(end[1]-a[1])*.15],a,mid,end];
 const L=km(pts[0],pts[3])*1.1;
 const id='g'+st.gen.length+'_'+y;
 const nm=n=>ZD[n].name.split(/[ ,&]/)[0];
 let g;
 if(side==='t'){
  const dense=i<5;
  if(by.startsWith('city:')&&r()<.5){g={p:{id,name:`${nm(i)} frequent bus network expansion`,side:'t',by,cost:+(.15+st.z[i].pop*.1).toFixed(2),yrs:2,opex:+(.03+st.z[i].pop*.03).toFixed(3),risk:.2,upg:{bus:[i]},desc:'New all-day frequent bus routes with transit signal priority.',gen:1}}}
  else{const kind=by==='mx'?(dense&&r()<.5?'subway':(r()<.6?'lrt':'go')):(r()<.6?'brt':'lrt');
   const rate={subway:1.0,lrt:.28,brt:.045,go:.06}[kind],yrs={subway:11,lrt:8,brt:4,go:6}[kind];
   const suffix={subway:'subway',lrt:'LRT',brt:'BRT',go:'GO rail line'}[kind];
   const col={subway:'#00838f',lrt:'#2b8a86',brt:'#7a4b2a',go:'#5b6e7a'}[kind];
   g={p:{id,name:`${nm(i)}–${nm(j)} ${suffix}`,side:'t',by,cost:+(L*rate).toFixed(2),yrs,opex:+(L*rate*.012).toFixed(3),risk:kind==='subway'?1.1:.8,line:id,desc:`A new ${suffix} idea from ${byName(by)}, about ${Math.round(L)} km.`,gen:1},line:{id,name:`${nm(i)}–${nm(j)} ${suffix}`,kind,color:col,status:'proposed',pts,proj:id}}}
 } else {
  const widen=r()<.65;
  g={p:{id,name:widen?`${nm(i)} road widening & interchange package`:`${nm(i)}–${nm(j)} expressway`,side:'r',by,cost:+(L*(widen?.05:.16)).toFixed(2),yrs:widen?4:9,risk:widen?.5:.9,hwy:id,desc:widen?'More lanes and rebuilt interchanges where traffic is worst.':`A new ${Math.round(L)} km expressway link.`,gen:1,green:widen?null:{[ZD[j].id]:25}},hw:{id,name:widen?`${nm(i)} widening`:`${nm(i)}–${nm(j)} expressway`,lanes:widen?2:4,pts,status:'proposed',proj:id,add:widen}};
 }
 st.gen.push(g);registerGen(g);st.proj[id]={status:'proposed',spent:0,by:null};
 return id;
}

/* ============ capital ============ */
function capital(fin){
 const y=st.year,pots={};
 const sp=st.pol.split/100;
 pots.you={t:fin.free*sp+fin.fedT+st.fx.grantT,r:fin.free*(1-sp)+fin.fedR+st.fx.grantR};
 st.fx.grantT=0;st.fx.grantR=0;st.fx.storm=0;
 const bikeMoney=Math.max(0,pots.you.t)*st.pol.bike/100;pots.you.t-=bikeMoney;bikeProgram(ZD.map((_,i)=>i),bikeMoney);
 const ps=st.sandbox?sp:st.prov.split;
 const reformCost=st.sandbox?0:st.mx.reformInvest*.1;
 pots.mx={t:Math.max(0,fin.provCap*ps-reformCost),r:0};
 pots.prov={t:0,r:fin.provCap*(1-ps)};
 CITIES.forEach((c,ci)=>{const n=fin.city[ci].net;const s=st.city[ci];if(n<0){s.deficit=-n;st.debt+=-n;pots['city:'+c.id]={t:0,r:0}}else{s.deficit=0;const bk=n*(1-s.roadShare)*clamp(s.lean*.25,0,.3);bikeProgram(c.zones.map(id=>ZI[id]),bk);pots['city:'+c.id]={t:n*(1-s.roadShare)-bk,r:n*s.roadShare}}});
 if(!st.sandbox){st.reform=clamp(st.reform+st.mx.reformInvest*.018-.006,0,1)}
 // AI players start projects when they have money and capacity
 if(!st.sandbox){
  const active=by=>PJ.filter(p=>st.proj[p.id].status==='building'&&st.proj[p.id].by===by&&!st.proj[p.id].official).length;
  if(pots.mx.t>1.2&&active('mx')<3){let id=st.mx.priorities.find(id=>st.proj[id]&&st.proj[id].status==='proposed')||PJ.find(p=>p.by==='mx'&&p.side==='t'&&st.proj[p.id].status==='proposed'&&!p.gen)?.id;if(!id&&R(st.seed,'mxg',y)()<.5)id=genProject('mx','t');if(id)startProject(id,'mx')}
  const hp=st.prov.hwyPri||PROV_PARTIES[st.prov.party].hwy;
  if(pots.prov.r>.8&&active('prov')<3){let id=hp.find(id=>st.proj[id]&&st.proj[id].status==='proposed');if(!id&&R(st.seed,'pvg',y)()<.4)id=genProject('prov','r');if(id)startProject(id,'prov')}
  CITIES.forEach((c,ci)=>{const by='city:'+c.id,pt=pots[by],cr=R(st.seed,'cg',c.id,y)();
   if(pt.t>.2&&active(by)<1&&st.city[ci].lean>.45){let p=PJ.find(p=>p.by===by&&p.side==='t'&&st.proj[p.id].status==='proposed'&&p.cost<pt.t*12);let id=p?p.id:(cr<.35?genProject(by,'t'):null);if(id&&PI[id].cost<pt.t*12)startProject(id,by)}
   else if(pt.r>.2&&active(by)<1&&st.city[ci].lean<.45&&cr<.3){const id=genProject(by,'r');if(PI[id].cost<pt.r*10)startProject(id,by)}});
 }
 const spent={t:0,r:0,gen:{t:0,r:0}};
 for(const [by,pot] of Object.entries(pots)){
  for(const side of ['t','r']){
   let money=pot[side];
   const list=PJ.filter(p=>p.side===side&&st.proj[p.id].status==='building'&&st.proj[p.id].by===by&&!st.proj[p.id].official).sort((a,b)=>st.proj[a.id].start-st.proj[b.id].start);
   for(const p of list){const s=st.proj[p.id];const need=Math.min(s.true-s.spent,s.true/p.yrs*1.15);const pay=Math.min(need,money);s.spent+=pay;money-=pay;spent[side]+=pay;
    if(s.spent>=s.true-1e-6&&y-s.start+1>=p.yrs+s.extra)openProject(p,y+1>st.horizon?y:y);
    else if(!s.lateNews&&y-s.start+1>=p.yrs&&s.extra>0){s.lateNews=1;news(`${p.name} is running late. Now expected around ${s.start+p.yrs+s.extra}.`)}}
   if(money>0){spent.gen[side]+=money;generic(by,side,money)}
  }
 }
 st.pots=pots;st.spent=spent;
}
function bikeProgram(zs,money){if(money<=0)return;const tw=zs.reduce((a,i)=>a+st.z[i].pop,0);zs.forEach(i=>{const pc=(!st.sandbox&&st.prov.party==='PC'&&CITY_OF[i]===0)?.004:.0025;st.z[i].bike+=money*st.z[i].pop/tw/pc})}
function generic(by,side,money){
 const zs=by.startsWith('city:')?CITIES.find(c=>'city:'+c.id===by).zones.map(id=>ZI[id]):ZD.map((_,i)=>i);
 const w=zs.map(i=>side==='t'?st.z[i].pop:st.z[i].pop*Math.max(.05,st.tti[i]-1)),tw=w.reduce((a,b)=>a+b,0);
 zs.forEach((i,k)=>{const z=st.z[i],m=money*w[k]/tw;if(side==='t'){z.brtSpent+=m;z.brt=.45*(1-Math.exp(-z.brtSpent/(1.4*z.pop)))}else{z.artSpent+=m;z.artAdd=.35*(1-Math.exp(-z.artSpent/(2.2*z.pop)))}});
}

/* ============ growth & land use ============ */
function intCap(i){const z=st.z[i],RT=st.last?st.last.net.RT[i]:0;return z.cap*Math.pow(1.003,st.year-2026)+.022*RT*z.upz*(1+.25*(st.fed&&st.fed.hcond||0))+.006*Math.max(0,RT-st.base.RT[i])}
function growth(m,net){
 const y=st.year,t=totals();
 let gr=y<2056?.017-(y-2026)*.0003:Math.max(.003,.008-(y-2056)*.00007);
 if(st.fx.rec>0)gr-=.004;if(st.fx.imm>0)gr+=.005*st.fx.immSign;gr+=st.demo||0;gr+=((st.fed.imm||1)-1)*.012;gr+=((st.eIdx||1)-1)*.02;gr*=1-Math.max(0,(st.glob?st.glob.rate:.03)-.035)*3;
 let acc=0;st.z.forEach((z,i)=>acc+=z.pop*m.acc[i]/st.base.acc[i]);acc/=t.pop;
 gr*=(.8+.2*acc)*(1-.004*st.pol.dc/10);
 // people leaving: long commutes, no housing, recessions
 let left=0;
 st.z.forEach((z,i)=>{const stress=Math.max(0,(m.avgT[i]-st.base.avgTz[i])/8)+Math.max(0,z.intPop/intCap(i)-.97)*20+(st.fx.rec>0?.3:0);const out=z.pop*.0025*stress;const fi=z.intPop/z.pop;z.intPop-=out*fi;z.greenPop-=out*(1-fi);z.pop=z.intPop+z.greenPop;left+=out});
 st.leavers=(st.leavers||0)+left;
 const dP=t.pop*gr;
 if(dP<0){const tw=st.z.reduce((a,z)=>a+z.pop,0);st.z.forEach(z=>{const out=-dP*z.pop/tw,fi=z.intPop/z.pop;z.intPop-=out*fi;z.greenPop-=out*(1-fi);z.pop=z.intPop+z.greenPop;z.lastDP=-out});st.lastDP=0;const t3=totals();st.z.forEach(z=>z.jobs*=t3.pop/(t3.pop-dP));return}
 const wI=[],wG=[],roomI=[],roomG=[];
 st.z.forEach((z,i)=>{roomI[i]=Math.max(0,intCap(i)-z.intPop)*v3wsF(i);roomG[i]=z.green*.0045*v3wsF(i);const a=(m.acc[i]/st.base.acc[i])**2,ca=(m.carAcc[i]/st.base.carAcc[i])**2;const pj=(ZD[i].prj/1.4)**1.5;const at=v3attr(i);wI[i]=a*roomI[i]*pj*at;wG[i]=ca*roomG[i]*.45*pj*at});
 const W=wI.reduce((a,b)=>a+b,0)+wG.reduce((a,b)=>a+b,0);
 let placed=0;
 st.z.forEach((z,i)=>{const ai=W>0?Math.min(roomI[i],dP*wI[i]/W):0,ag=W>0?Math.min(roomG[i],dP*wG[i]/W):0;z.intPop+=ai;z.greenPop+=ag;z.green-=ag/.0045;st.farmland+=ag/.0045;z.lastDP=ai+ag;z.pop=z.intPop+z.greenPop;placed+=ai+ag});
 st.unmet+=Math.max(0,dP-placed);st.lastDP=placed;
 // jobs follow labour access; downtown limited by transit crowding
 const t2=totals(),dJ=.49*placed+(.49*t2.pop-t2.jobs)*.05;
 const wj=st.z.map((z,i)=>z.jobs**.7*(m.lab[i]/st.base.lab[i])**2*(z.prod||1)**3*(i===0?1/Math.max(1,st.crowd)**3*1.1:1)*(st.flags.hsr.includes(ZD[i].id)?1.15:1));
 const tw=wj.reduce((a,b)=>a+b,0);st.z.forEach((z,i)=>z.jobs=Math.max(.01,z.jobs+dJ*wj[i]/tw));
}

/* ============ approval ============ */
function painOf(){const p=st.pol,b=st.sandbox?{}:st.prov.bans;return{levy:st.city.reduce((a,s,ci)=>a+s.levy*cityShares()[ci].p,0)*.55,fuel:(b.fuel?0:p.fuel)*.22,toll:(b.toll?0:p.toll)*110,cordon:(b.cordon?0:p.cordon)*.45,park:p.park/100*.4,hst:(b.hst?0:p.hst)*6,reg:p.reg/50*1.2,fare:clamp((p.fare-3.3)*5,-8,20),dc:p.dc/10*.3,lvc:p.lvc*.04,upzone:st.city.reduce((a,s,ci)=>a+(s.upzone?3*cityShares()[ci].p:0),0)}}
function approval(m,life,fin){
 const h=st.hist[0],avgT=popAvg(m.avgT);
 const pain=sum(painOf());
 const building=Object.values(st.proj).filter(s=>s.status==='building').length;
 let target=54-pain+(h.avgT-avgT)*1.4+st.buzz-building*.3-Math.max(0,st.crowd-1)*25-(life.road+life.transit)*30-(st.fx.rec>0?4:0)-(st.debt>4*fin.own?(st.debt/fin.own-4)*3:0)-(fin.emergency>0?3:0);
 st.buzz*=.6;
 st.approval=clamp(st.approval+(target-st.approval)*.35,3,97);
}

/* ============ yearly step ============ */
async function step(){
 if(st.over||liveBusy)return;
 const y=++st.year;st.justOpened=[];
 macro(y);globalYear(y);moments(y);
 st.evShift=Math.min(8,(st.evShift||0)+st.pol.ev*.4);
 elections(y);
 await aiTurn(y);
 construction(y);
 const net=network();
 let m=settle(net);
 economy(m);
 const core=1+PJ.reduce((a,p)=>a+(p.core&&st.proj[p.id].status==='open'?p.core:0),0);
 st.crowd=(m.trTEY/st.base.trTEY)/core;st.crowdF=1+.6*Math.max(0,st.crowd-1);
 const life=lifeYear(m,net,y);st.life=life;
 const fin=finance(m,net,life);
 st.debt=Math.max(0,st.debt+fin.borrow+fin.emergency-st.debt/30);
 {const a0=st.aust||0;st.aust=fin.emergency>.2?Math.min(.4,a0+.05):Math.max(0,a0-.02);if(st.aust>a0&&a0===0)news(`Budget crunch: the authority can't cover its bills, so it cuts bus and train service and puts off repairs until the books balance.`);if(st.aust===0&&a0>0)news('Service cuts end as the budget balances again.')}
 st.last={m,fin,net};
 capital(fin);
 growth(m,net);
 immigration(m,net);
 v3Year(m);v4Year(m);v5Year();v6Year();
 approval(m,life,fin);
 record(m,fin,net);v3Record();v4Record();
 agentsYear();checkAch();checkScn();
 st.splitSum=(st.splitSum||0)+st.pol.split;st.splitN=(st.splitN||0)+1;
 if(y%10===0)decadeRecap();
 if(life.champ)news(`The ${life.champ} win the championship! A million people pack downtown for the parade.`);
 if(life.flood)news('A summer cloudburst floods the Don Valley Parkway and part of Union Station.');
 if(y>=st.horizon){st.over=true;saveRun();}
 save();
}
function record(m,fin,net){
 const t=totals(),ev=evShare(st.year);
 const tev=.9/(1+Math.exp(-(st.year-2058+(st.evShift||0)*.5)/8));
 const co2=m.vkt/st.base.vkt*60e9*(.21*(1-ev)+.012*ev)/1e9+5*(t.jobs/st.base.jobs)*(1-tev);
 const hh=household(m,fin);st.hh=hh;const eq=equity(m,fin);const dth=deaths(m);let hp=0;st.z.forEach((z,i)=>hp+=homePrice(i)*z.pop);hp/=t.pop;const crash=(dth*10+dth*65*.15)/(t.pop/2.6)*1e3;const freight=m.delay/st.base.delay*3.2;
 st.hist.push({y:st.year,gdp:st.gdp||GDP0,gdpPC:(st.gdp||GDP0)/t.pop*1000,imm:(st.immFlow||.115)*1000,pop:t.pop,jobs:t.jobs,avgT:popAvg(m.avgT),share:popAvg(m.share),tti:popAvg(st.tti),co2,farm:st.farmland,debt:st.debt,appr:st.approval,rides:m.rides/st.base.rides*720,delayCost:m.delay/st.base.delay*11*(1+(st.life?st.life.road:0)),unmet:st.unmet,crowd:st.crowd,cityT:CITIES.map(c=>{const zs=c.zones.map(id=>ZI[id]);return zs.reduce((a,i)=>a+m.avgT[i],0)/zs.length}),own:fin.own,free:fin.free,act:popAvg(m.act),ev,hhCost:hh.avg.total,hhCar:hh.avg.car+hh.avg.fuel+hh.avg.park,hhTransit:hh.avg.transit,hhTax:hh.avg.tax,hhHours:hh.avg.hours,cars:hh.avg.cars,deaths:dth,injuries:dth*65,crashHH:crash,homePrice:hp,carFreeT:eq.tOnly,carFreeCost:eq.carFree,lowCarCost:eq.lowCar,freightCost:freight,tripRate:st.tripRate,pearson:46*Math.pow(t.pop/st.base.pop,1.1)*(st.flags.hsr.includes('pb')?.93:1)*(st.flags.hsr.includes('kw')?.97:1),wetland:st.farmland*.08+(st.proj.c_413.status==='open'?4:0),bikeKm:st.z.reduce((a,z)=>a+z.bike,0),leavers:st.leavers||0,reform:st.reform,road:st.life?st.life.road:0,transit:st.life?st.life.transit:0});
}
function save(){store.set(SAVEKEY,st)}
function saveRun(){
 const runs=store.get(RUNKEY)||[];
 const avgSplit=st.splitSum/Math.max(1,st.splitN);const label=`${avgSplit>=65?'Transit-heavy':avgSplit<=35?'Roads-heavy':'Mixed'} (${Math.round(avgSplit)}% transit) · seed ${st.seed} · ${st.hist[0].y}–${st.year}`;
 runs.unshift({label,hist:st.hist.map(h=>{const o={};for(const k of ['y','gdp','gdpPC','pop','avgT','share','tti','co2','farm','debt','appr','rides','delayCost','act','ev','hhCost','homePrice','deaths','carFreeT','freightCost','bikeKm','hhCar','hhTransit','hhTax','hhHours','cars','carFreeCost','lowCarCost','crashHH','unmet','leavers','wetland','pearson'])o[k]=h[k];return o})});
 store.set(RUNKEY,runs.slice(0,6));
}

/* ============ presets ============ */
const PRESETS={
 status:{label:'Status quo',pol:{split:50,fare:3.3,fuel:0,toll:0,cordon:0,park:0,hst:0,reg:0,dc:0,lvc:0,borrow:0},build:[]},
 roads:{label:'All-in on roads',pol:{split:8,fare:3.3,fuel:0,toll:0,cordon:0,park:0,hst:.5,reg:60,dc:5,lvc:0,borrow:2},build:['r_401m2','r_410','r_404','r_400','r_qew','r_427','r_dvp','r_hw7','r_401t','r_407']},
 transit:{label:'All-in on transit',pol:{split:92,fare:3.3,fuel:10,toll:0,cordon:0,park:400,hst:.5,reg:0,dc:15,lvc:30,borrow:2},build:['p_sc','p_h7','p_dbrt','p_qbrt','p_eel','p_kit','p_rel','p_oln','p_sh4e','p_l5air','p_mid','p_jane','p_wwl','p_mil','p_sh4w','p_l6air','p_hmlb','p_bol','p_ptbo','p_l1n']},
 pricing:{label:'Road pricing + transit',pol:{split:72,fare:3.0,fuel:5,toll:.06,cordon:12,park:300,hst:0,reg:0,dc:10,lvc:25,borrow:1},build:['p_sc','p_rel','p_kit','p_eel','p_dbrt','p_qbrt','p_mid','r_401m2','r_hw7']}
};


/* ============ rendering ============ */
let tab='plan',dayType='typical',cmpRun=0;
const vb={x:370,y:303,w:720,h:560};
function colorScale(t){t=clamp(t,0,1);const a=[46,158,91],b=[217,148,30],c=[214,58,42];const [p,q,u]=t<.5?[a,b,t*2]:[b,c,(t-.5)*2];return`rgb(${p.map((v,i)=>Math.round(v+(q[i]-v)*u)).join(',')})`}
function zoneMetric(i){const m=st.last.m,z=st.z[i];switch($('#selLayer').value){case 'tti':return{t:(st.tti[i]-1.1)/.7,label:'+'+Math.round((st.tti[i]-1)*100)+'%'};case 'share':return{t:1-m.share[i]/.55,label:Math.round(m.share[i]*100)+'%'};case 'growth':{const g=z.pop/ZD[i].pop-1;return{t:1-g/1.2,label:'+'+Math.round(g*100)+'%'}}case 'price':{const p=homePrice(i);return{t:(p-.6)/1.2,label:'$'+p.toFixed(2)+'M'}}case 'active':return{t:1-m.act[i]/.35,label:Math.round(m.act[i]*100)+'% walk/bike'};case 'cars':{const c=st.hh?st.hh.zones[i].cars:1;return{t:(c-.5)/1.4,label:c.toFixed(1)+' cars/household'}}default:return{t:(m.avgT[i]-25)/30,label:Math.round(m.avgT[i])+' min'}}}
function pathOf(pts){return pts.map((p,i)=>(i?'L':'M')+P(p[0],p[1]).map(v=>v.toFixed(1)).join(',')).join('')}
const SHORE=[[-79.88,43.29],[-79.8,43.31],[-79.76,43.33],[-79.7,43.39],[-79.65,43.44],[-79.6,43.49],[-79.57,43.54],[-79.53,43.58],[-79.49,43.61],[-79.46,43.625],[-79.42,43.63],[-79.39,43.636],[-79.36,43.64],[-79.33,43.643],[-79.32,43.635],[-79.33,43.652],[-79.3,43.663],[-79.25,43.69],[-79.2,43.725],[-79.16,43.76],[-79.12,43.782],[-79.08,43.805],[-79.03,43.825],[-78.95,43.85],[-78.88,43.86],[-78.8,43.87],[-78.7,43.885],[-78.5,43.91],[-78.18,43.95],[-78.1,43.95],[-78.1,43.37],[-78.6,43.33],[-79.07,43.265],[-79.25,43.205],[-79.56,43.2],[-79.75,43.235],[-79.8,43.25],[-79.88,43.29]];
const SIMCOE=[[-79.72,44.45],[-79.62,44.33],[-79.55,44.24],[-79.52,44.18],[-79.48,44.23],[-79.42,44.26],[-79.3,44.28],[-79.2,44.32],[-79.1,44.45]];
function initSvg(){$('#map').innerHTML='<g id="gBase"></g><g id="gRoads"></g><g id="gHw"></g><g id="gBld"></g><g id="gLocal"></g><g id="gTrk"></g><g id="gDyn"></g><g id="gStn"></g><g id="gLife"></g><g id="gLbl"></g>';staticKey='';drawStatic(true)}
function drawMap(){
 if(!$('#gDyn'))initSvg();
 const svg=$('#map'),showProp=$('#chkProp').checked,showBus=$('#chkBus').checked,u=unitsPerPx(),w=vb.w,live=speed>0&&speed<=2;
 const o=[],lb=[];
 const fo=w<160?0:w<320?.1:.2;
 ZD.forEach((z,i)=>{const [x,y]=P(z.lo,z.la),r=Math.sqrt(TL?TL.h.zp[i]:st.z[i].pop)*42,mt=TL?tlMetric(i):zoneMetric(i),c=colorScale(mt.t);o.push(`<circle cx="${x}" cy="${y}" r="${r.toFixed(1)}" fill="${c}" fill-opacity="${fo}" stroke="${c}" stroke-opacity="${w<160?0:.5}" stroke-width="1.5"${i===selZone?' stroke-dasharray="5 4"':''}><title>${esc(z.name)}: ${mt.label}</title></circle>`)});
 // real highways coloured by congestion
 const hw=[];
 if(OSM.ready){const by={};for(const rd of visHw){const zi=rd.z,t=((live?ttiNow(zi):st.tti[zi])-1.1)/.7,c=colorScale(t);(by[c]=by[c]||[]).push(rd.d)}
  const wd=w<300?4.8:w<700?3.6:2.9;hw.push(`<path d="${visHw.map(r=>r.d).join('')}" fill="none" stroke="#2f3439" stroke-width="${wd+2.4}" stroke-linecap="round" stroke-linejoin="round" opacity=".8"/>`);for(const [c,ds] of Object.entries(by))hw.push(`<path d="${ds.join('')}" fill="none" stroke="${c}" stroke-width="${wd}" stroke-linecap="round" stroke-linejoin="round" opacity=".92"/>`)}
 $('#gHw').innerHTML=hw.join('');
 for(const h of HW){
  const s=TL?tlStat(h,'open'):h.proj?st.proj[h.proj].status:'open';
  if(s==='cancelled')continue;if(s==='proposed'&&!showProp)continue;
  if(s==='open'&&OSM.ready&&!h.gen&&!h.proj)continue;
  const zi=h.seg.length?h.seg[Math.floor(h.seg.length/2)][0]:0,c=s==='open'?colorScale(((live?ttiNow(zi):st.tti[zi])-1.1)/.7):'#8a8f94';
  const wd=h.add?(s==='open'?0:2.4):2+h.lanes*.32;if(wd===0)continue;
  o.push(`<path d="${pathOf(h.pts)}" fill="none" stroke="${c}" stroke-width="${wd}" stroke-linecap="round" stroke-linejoin="round" ${s!=='open'?'stroke-dasharray="7 5" opacity=".75"':'opacity=".8"'}${h.tunnel?' stroke-dasharray="2 4"':''}><title>${esc(h.name)} · ${s}</title></path>`);
 }
 const order=['bus','streetcar','go','up','hsr','brt','lrt','subway'];
 const lines=LINES.slice().sort((a,b)=>order.indexOf(a.kind)-order.indexOf(b.kind));
 const zoomK=w<120?1.35:w<400?1.15:1;
 for(const l of lines){
  const s=TL?tlStat(l):l.proj?st.proj[l.proj].status:l.status;
  if(s==='cancelled')continue;if(l.kind==='bus'&&(!showBus||(OSM.ready&&w<460)))continue;if(s==='proposed'&&!showProp)continue;
  if(OSM.ready&&OSM.trk.length&&w<200&&s!=='proposed'&&l.kind!=='hsr'&&l.kind!=='brt'&&l.kind!=='bus'&&!l.proj?.startsWith('g'))continue;
  const wd={subway:4.6,lrt:3.6,go:3,up:2.4,brt:2.6,streetcar:1.8,bus:1.1,hsr:3.4}[l.kind]*zoomK;
  const dash=s==='open'?'':`stroke-dasharray="${s==='building'?'6 4':'2 4'}"`;
  const op=s==='open'?1:s==='building'?.8:.55;
  if(l.kind!=='bus'&&s==='open')o.push(`<path d="${pathOf(l.pts)}" fill="none" stroke="var(--land)" stroke-width="${wd+2.4}" stroke-linecap="round" stroke-linejoin="round"/>`);
  o.push(`<path d="${pathOf(l.pts)}" fill="none" stroke="${l.color}" stroke-width="${wd}" stroke-linecap="round" stroke-linejoin="round" opacity="${op}" ${dash}${l.kind==='hsr'?' class="hsr"':''}><title>${esc(l.name)} · ${s==='building'&&l.proj&&st.proj[l.proj].official?'target '+st.proj[l.proj].open:s}</title></path>`);
  const sr=(w<200?3.4:2.4)*u;
  if((l.kind==='subway'||l.kind==='lrt')&&s==='open')l.pts.forEach(p=>{const [x,y]=P(p[0],p[1]);o.push(`<circle cx="${x.toFixed(2)}" cy="${y.toFixed(2)}" r="${sr.toFixed(3)}" fill="var(--land)" stroke="${l.color}" stroke-width="1.6"/>`)});
  if(s==='open'&&speed>0&&(l.kind==='subway'||l.kind==='lrt'||l.kind==='go'||l.kind==='hsr'||l.kind==='up')){const d=pathOf(l.pts),n=l.kind==='go'?2:3,dur=(l.kind==='go'?30:20)/Math.max(1,speed);for(let k=0;k<n;k++)o.push(`<circle r="${((l.kind==='go'?3.4:3)*u).toFixed(3)}" fill="#fff" stroke="${l.color}" stroke-width="1.8"><animateMotion dur="${dur}s" begin="-${(dur*k/n).toFixed(1)}s" repeatCount="indefinite" path="${d}" keyPoints="0;1;0" keyTimes="0;.5;1" calcMode="linear"/></circle>`)}
  if(l.kind==='hsr')(l.stations||[]).forEach(k=>{const [x,y]=P(l.pts[k][0],l.pts[k][1]),q=4.5*u;o.push(`<rect x="${(x-q).toFixed(2)}" y="${(y-q).toFixed(2)}" width="${(2*q).toFixed(2)}" height="${(2*q).toFixed(2)}" fill="var(--land)" stroke="#111" stroke-width="2"/>`)});
 }
 const ts=(px)=>`font-size="${(px*u).toFixed(3)}" style="stroke-width:${(3.2*u).toFixed(3)}px"`;
 {const [x,y]=P(-78.2,44.37);if(st.proj.f_alto2.status!=='cancelled'&&w>300)lb.push(`<text x="${x-6*u}" y="${y+18*u}" text-anchor="end" ${ts(13)} fill="var(--ink)" font-weight="600">Alto → Kingston?, Ottawa, Laval, Montréal, Trois-Rivières, Québec</text>`)}
 if(w>=150)ZD.forEach((z,i)=>{const [x,y]=P(z.lo,z.la);lb.push(`<text x="${x}" y="${y-Math.sqrt(st.z[i].pop)*42-4*u}" text-anchor="middle" ${ts(i<4?12:13.5)} font-weight="600" fill="var(--ink)">${esc(i<4?z.name.split(' ')[0]:z.name.split(',')[0])}</text>`)});
 {const v=v3Overlay(u,w);o.push(v.o);lb.push(v.lb)}
 $('#gDyn').innerHTML=o.join('');$('#gLbl').innerHTML=lb.join('');
 svg.setAttribute('viewBox',`${vb.x} ${vb.y} ${vb.w} ${vb.h}`);
 const lm={tti:'Congestion (extra travel time)',share:'Transit share',growth:'Growth since 2026',commute:'Commute time',price:'Home prices',active:'Walking & cycling',cars:'Cars per household',lean:'Local politics',disp:'Displacement',flows:'Transit share'}[$('#selLayer').value]||'This map mode';
 $('#legend').innerHTML=`<span><i style="background:#f8c300"></i>Subway</span><span><i style="background:#f37021"></i>LRT</span><span><i style="background:#98002e"></i>GO</span><span><i style="background:#111"></i>Alto</span><span><i style="background:linear-gradient(90deg,#2e9e5b,#d9941e,#d63a2a)"></i>Highways & ${esc(lm.toLowerCase())}: good → bad</span>${w<460&&OSM.ready?'<span><i style="background:#7a5aa8"></i>Local buses</span>':''}${w<140&&OSM.ready?'<span>● walkers <b style="color:#2e9e5b">●</b> cyclists ▬ cars</span>':''}<span>Dashed: under construction</span>`;
 scaleBar();skyFx();
}
function kpis(){
 const h=st.hist[st.hist.length-1],h0=st.hist[0];
 const d=(v,v0,good,fmt)=>{const x=v-v0;if(Math.abs(x)<1e-9)return'';const cls=(x>0)===good?'up':'dn';return`<em class="${cls}">${x>0?'+':'−'}${fmt(Math.abs(x))}</em>`};
 const it=[['Population',h.pop.toFixed(2)+'M',d(h.pop,h0.pop,true,v=>v.toFixed(2)+'M')],['Avg commute',h.avgT.toFixed(1)+' min',d(h.avgT,h0.avgT,false,v=>v.toFixed(1))],['Transit share',(h.share*100).toFixed(1)+'%',d(h.share*100,h0.share*100,true,v=>v.toFixed(1)+' pts')],['Rush-hour delay','+'+Math.round((h.tti-1)*100)+'%',d(h.tti*100,h0.tti*100,false,v=>v.toFixed(0)+' pts')],['Transport CO₂',h.co2.toFixed(1)+' Mt',d(h.co2,h0.co2,false,v=>v.toFixed(1))],['Walk & bike',(h.act*100).toFixed(1)+'%',d(h.act*100,h0.act*100,true,v=>v.toFixed(1)+' pts')],['Household transport cost','$'+Math.round(h.hhCost/100)/10+'k/yr',d(h.hhCost/1000,h0.hhCost/1000,false,v=>'$'+v.toFixed(1)+'k')],['Avg home price','$'+h.homePrice.toFixed(2)+'M',d(h.homePrice,h0.homePrice,false,v=>'$'+v.toFixed(2)+'M')],['Farmland paved',Math.round(h.farm)+' km²',''],['Road deaths',Math.round(h.deaths)+'/yr',d(h.deaths,h0.deaths,false,v=>v.toFixed(0))],['Authority debt',B(h.debt),''],['Approval',Math.round(h.appr)+'%',d(h.appr,h0.appr,true,v=>v.toFixed(0))]];
 $('#kpis').innerHTML=it.map(([a,b,c])=>`<div class="kpi"><span>${a}</span><b class="num">${b}</b>${c||'<em>&nbsp;</em>'}</div>`).join('');
}
function slider(id,label,min,max,stepv,val,fmt,help,blocked){return`<div class="row${blocked?' blocked':''}"><label for="${id}">${label}</label><span class="v" id="${id}v">${fmt(val)}</span><input type="range" id="${id}" min="${min}" max="${max}" step="${stepv}" value="${val}" ${blocked?'disabled':''}><span class="h" id="${id}h">${help}</span></div>`}
function recalcPreview(){if(!st.last)return;st.last.fin=finance(st.last.m,st.last.net,st.life,true)}
function planPane(){
 const f=st.last.fin,p=st.pol,bans=st.sandbox?{}:st.prov.bans,pain=painOf();
 const tl=[['fuel','Regional fuel tax',0,30,1,p.fuel,v=>v+'¢/L','fuel',bans.fuel],['toll','Tolls on 400-series highways',0,.2,.01,p.toll,v=>'$'+(+v).toFixed(2)+'/km','toll',bans.toll],['cordon','Downtown congestion charge',0,25,1,p.cordon,v=>'$'+v+'/day','cordon',bans.cordon],['park','Commercial parking levy',0,1500,50,p.park,v=>'$'+v+'/space/yr','park'],['hst','Regional sales tax',0,2,.25,p.hst,v=>(+v).toFixed(2)+' pts','hst',bans.hst],['reg','Vehicle registration tax',0,300,10,p.reg,v=>'$'+v+'/yr','reg'],['dc','Transit development charge',0,40,1,p.dc,v=>'$'+v+'k/home','dc'],['lvc','Land value capture near stations',0,50,5,p.lvc,v=>v+'%','lvc']];
 const capT=f.free*p.split/100+f.fedT,capR=f.free*(1-p.split/100)+f.fedR;
 const revTot=f.own,expTot=f.need;
 return`<div class="sec"><h3>Quick plans</h3><p class="note">Each sets your levers and starts a project list. Same seed = same weather, elections and shocks, so plans compare fairly.</p><div class="daybtns">${Object.entries(PRESETS).map(([k,v])=>`<button class="btn" data-preset="${k}">${v.label}</button>`).join('')}</div></div>
 <div class="sec"><h3>This year's money</h3>
 <div class="bar" title="Revenue mix"><i style="width:${f.R.muni/revTot*100}%;background:#5b6e7a"></i><i style="width:${f.R.fares/revTot*100}%;background:#da251d"></i><i style="width:${(f.R.prov+f.R.fed)/revTot*100}%;background:#1f6fb2"></i><i style="width:${sum(f.tools)/revTot*100}%;background:#d9941e"></i></div>
 <div class="bud"><div>City property-tax contributions</div><div>${B(f.R.muni)}</div><div>Fares</div><div>${B(f.R.fares)}</div><div>Provincial and federal operating grants</div><div>${B(f.R.prov+f.R.fed)}</div><div>Your revenue tools</div><div>${B(sum(f.tools))}</div><div class="t">Operating revenue</div><div class="t">${B(revTot)}</div>
 <div>Bus & streetcar service</div><div>−${B(f.X.bus)}</div><div>Subway, LRT & GO operations</div><div>−${B(f.X.rail)}</div><div>Transit repair (always funded)</div><div>−${B(f.X.trSOGR)}</div><div>Road operations & repair (always funded)</div><div>−${B(f.X.rdOps+f.X.rdSOGR)}</div><div>Weather damage</div><div>−${B(f.X.weather)}</div><div>Debt payments</div><div>−${B(f.X.debt)}</div><div class="t">Left for new building${f.emergency>0?' (emergency borrowing '+B(f.emergency)+')':''}</div><div class="t">${B(f.free-f.borrow)}</div></div>
 <p class="note">Plus borrowing ${B(f.borrow)}, federal transit ${B(f.fedT)} and federal roads ${B(f.fedR)}. Queen's Park separately spends ${B(f.provCap)} through Metrolinx and its highway program.</p></div>
 <div class="sec"><h3>Where your capital goes</h3>${slider('split','Roads ↔ Transit',0,100,1,p.split,v=>v+'% transit',`Transit ${B(capT)} · Roads ${B(capR)}. Money left after your projects goes to bus lanes or road widening.`)}
 <div class="split"><span>All roads</span><span>All transit</span></div></div>
 <div class="sec"><h3>Walking & cycling</h3>${slider('bike','Share of transit capital for bike lanes & sidewalks',0,30,1,p.bike,v=>v+'%',`Region now has ${Math.round(st.z.reduce((a,z)=>a+z.bike,0))} km of bike lanes. ${!st.sandbox&&st.prov.party==='PC'?'Ontario\'s 2024 bike lane law makes Toronto lanes that take a car lane cost more.':''}`)}</div>
 <div class="sec"><h3>Fares & service</h3>${slider('fare','Base fare',0,6,.1,p.fare,v=>'$'+(+v).toFixed(2),'Lower fares win riders and votes but cost fare revenue. $0 = free transit.')}
 ${slider('go','GO train frequency',60,160,5,p.go,v=>v+'%','Of 2026 GO service. Each 10% costs about $0.1B a year to run.')}
 <div class="row"><label for="integ">Full fare integration (one fare across TTC, GO and 905 systems)</label><input type="checkbox" id="integ" ${p.integ?'checked':''}><span class="h">Goes beyond today's One Fare free transfers: long trips cost little more than short ones. Wins riders in the suburbs, costs fare revenue.</span></div></div>
 <div class="sec"><h3>Electric vehicles</h3>${slider('ev','EV incentives & public chargers',0,2,.1,p.ev,v=>'$'+(+v).toFixed(1)+'B/yr',`EVs are ${Math.round(evShare(st.year)*100)}% of cars on the road. Spending pulls adoption forward, cutting emissions but also fuel-tax revenue.`)}</div>
 <div class="sec"><h3>Revenue tools</h3><p class="note">Approval cost now: −${sum(pain).toFixed(1)} pts. ${st.sandbox?'Sandbox mode: the province cannot block anything.':Object.keys(bans).length?`The ${PROV_PARTIES[st.prov.party].name} government blocks some tools.`:'Queen\'s Park allows all tools.'}</p>
 ${tl.map(([id,l,mn,mx,s,v,fm,key,bl])=>slider(id,l,mn,mx,s,v,fm,`≈ ${B(f.tools[key]||0)}/yr · approval −${(pain[key]||0).toFixed(1)}`,bl&&!st.sandbox)).join('')}</div>
 <div class="sec"><h3>Borrowing</h3>${slider('borrow','New borrowing',0,8,.25,p.borrow,v=>'$'+(+v).toFixed(2)+'B/yr',`Debt ${B(st.debt)} at ${(f.rate*100).toFixed(1)}%. Rates rise above 4× revenue; lenders stop at 7×.`)}</div>
 <div class="sec"><h3>Game settings</h3>
 <div class="row"><label for="chkLive">Live AI players (Claude)</label><input type="checkbox" id="chkLive" ${st.live?'checked':''} ${sampleFn?'':'disabled'}><span class="h">${sampleFn?'Each city, Ontario, Ottawa and Metrolinx run on their own Claude model (Opus, Sonnet or Haiku) at the start of each term. Uses your Claude usage and takes 1–3 minutes per term.':'Not available in this view, so the built-in personalities play.'}</span></div>
 <div class="row"><label for="chkSandbox">Sandbox: you decide everything</label><input type="checkbox" id="chkSandbox" ${st.sandbox?'checked':''}><span class="h">Turns off politics: no provincial vetoes, Queen's Park follows your roads/transit split, and every city uses the settings below.</span></div>
 ${st.sandbox?slider('sbLevy','All cities: transport levy',0,15,1,st.sbCity.levy,v=>v+'%','Extra % on property tax bills.')+slider('sbBus','All cities: bus service',70,200,5,st.sbCity.bus,v=>v+'%','Of 2026 service.')+`<div class="row"><label for="sbUp">All cities: apartments near stations</label><input type="checkbox" id="sbUp" ${st.sbCity.upzone?'checked':''}></div>`:''}
 <div class="row"><label>Seed</label><span class="v">${st.seed}</span></div></div>`;
}
function projCard(p){
 const s=st.proj[p.id],l=p.line?LINES.find(x=>x.id===p.line):null,color=l?l.color:p.side==='r'?'#8a8f94':'#5b6e7a';
 let meta=[],btn='';
 if(s.status==='building'&&s.official){meta.push(`Official ${s.official}`);meta.push(`Target ${s.open}`);}
 else if(s.status==='building'){const exp=s.start+p.yrs;const prog=s.spent/s.true;meta.push(`${byName(s.by)}`);meta.push(`Spent ${B(s.spent)} of ${B(s.true)}`);meta.push(`Planned ${exp}${s.lateNews?` → now ~${exp+s.extra}`:''}`);if(s.by==='you')btn=`<button class="btn" data-cancel="${p.id}">Cancel</button>`;return`<div class="pj"><h4><i style="background:${color}"></i>${esc(p.name)}${s.lateNews?'<span class="tag late">late</span>':''}</h4><div class="prog"><i style="width:${(prog*100).toFixed(0)}%"></i></div><div class="meta">${meta.map(esc).join(' · ')}</div>${btn}</div>`}
 else if(s.status==='proposed'){meta.push(`Budget ${B(p.cost)}`);meta.push(`${p.yrs} yrs planned`);if(p.opex)meta.push(`Runs ${B(p.opex)}/yr`);btn=`<button class="btn" data-build="${p.id}">Fund it</button>`}
 else if(s.status==='open')meta.push(`Opened ${s.opened||'before 2026'}${s.official&&s.opened>s.official?` · ${s.opened-s.official} yrs late`:''}`);
 else meta.push('Cancelled');
 if(s.status==='building'&&s.official&&p.cancel&&st.sandbox)btn=`<button class="btn" data-cancel="${p.id}">Cancel</button>`;
 const late=s.official&&s.open>s.official;
 return`<div class="pj"><h4><i style="background:${color}"></i>${esc(p.name)}${late?`<span class="tag late">+${s.open-s.official} yrs</span>`:''}${p.costTxt?`<span class="tag">${esc(p.costTxt)}</span>`:''}</h4><p>${esc(p.desc)}</p>${s.official&&s.status==='building'?`<div class="prog"><i style="width:${(projProgress(p.id)*100).toFixed(0)}%"></i></div>`:''}<div class="meta">${meta.map(esc).join(' · ')}</div>${btn}</div>`;
}
function projPane(){
 const g=f=>PJ.filter(f);
 const com=g(p=>st.proj[p.id].official&&st.proj[p.id].status==='building'&&p.by!=='fed');
 const mine=g(p=>st.proj[p.id].status==='building'&&!st.proj[p.id].official);
 const alto=g(p=>p.by==='fed');
 const pt=g(p=>p.side==='t'&&st.proj[p.id].status==='proposed'&&p.by!=='fed');
 const pr=g(p=>p.side==='r'&&st.proj[p.id].status==='proposed');
 const op=g(p=>st.proj[p.id].status==='open'||st.proj[p.id].status==='cancelled');
 const avgLate=(()=>{const o=PJ.filter(p=>st.proj[p.id].official&&st.proj[p.id].opened);return o.length?(o.reduce((a,p)=>a+st.proj[p.id].opened-st.proj[p.id].official,0)/o.length).toFixed(1):'—'})();
 return`<div class="sec"><h3>Under construction</h3><p class="note">Paid for by Ontario, Canada and Toronto. Each opens on its official date at the earliest and usually slips. In Toronto, Crosstown opened about 6 years late, Finch West 2.5, Hurontario will be about 4 and the Spadina extension was 2. Metrolinx delivery reform: ${Math.round(st.reform*100)}%. Average lateness so far: ${avgLate} yrs.</p>${com.map(projCard).join('')||'<p class="note">Nothing left from the 2026 program.</p>'}</div>
 <div class="sec"><h3>New projects in progress</h3>${mine.map(projCard).join('')||'<p class="note">None yet. Fund one below, or wait for Metrolinx, Ontario and the cities to start their own.</p>'}</div>
 <div class="sec"><h3>Alto high-speed rail</h3><p class="note">Federal project, $60–90B in total. Stops: Toronto (Union, maybe a second GTA station), Peterborough, Kingston (being studied), Ottawa, Laval, Montréal, Trois-Rivières and Québec City. Construction starts on Ottawa–Montréal around 2030, the Toronto leg around 2032.</p>${alto.map(projCard).join('')}</div>
 <div class="sec"><h3>Transit you can fund</h3>${pt.map(projCard).join('')}</div>
 <div class="sec"><h3>Roads you can fund</h3>${pr.map(projCard).join('')}</div>
 <div class="sec"><h3>Finished or cancelled</h3>${op.map(projCard).join('')||'<p class="note">Nothing yet.</p>'}</div>`;
}
function playersPane(){
 const ag=(name,model,leader,src,stmt,rows)=>`<div class="agent"><h4><span>${esc(name)}</span><span class="m">${esc(model)}</span></h4><div class="s">${esc(leader)} · decided by ${esc(src)}</div>${stmt?`<q>${esc(stmt)}</q>`:''}<div class="s">${rows}</div></div>`;
 const P=PROV_PARTIES[st.prov.party],F=FED_PARTIES[st.fed.party];
 const bl=Object.keys(st.prov.bans).filter(k=>st.prov.bans[k]);
 return`<div class="sec"><h3>Who's playing</h3><p class="note">${st.live&&sampleFn?'Live AI is on: each player below runs on the Claude model shown when its term starts.':'Built-in personalities are playing. Turn on Live AI in Your plan to hand each player to its own Claude model.'} ${st.sandbox?'Sandbox mode overrides them.':''}</p></div>
 ${ag('Government of Ontario',MODELS.opus.label,st.prov.leader+' · '+P.name,st.prov.src,st.prov.statement,`Approval ~${Math.round(st.prov.appr||st.approval)}% · capital ${B(st.last.fin.provCap)}/yr · ${Math.round(st.prov.split*100)}% transit · blocks: ${bl.length?bl.join(', '):'nothing'} · next election by ${st.prov.next}`)}
 ${ag('Government of Canada',MODELS.sonnet.label,st.fed.leader+' · '+F.name,st.fed.src,st.fed.statement,`Immigration ${Math.round((st.fed.imm||1)*100)}% of today's level · transit fund ${B(st.last.fin.fedT)}/yr (${Math.round((st.last.fin.comp||1)*100)}% paid out; cities that block apartments near stations lose up to ${Math.round((st.fed.hcond||0)*60)}%) · roads ${B(st.last.fin.fedR)}/yr · consumer carbon price $${st.fed.carbon||0}/t · EV mandate ${Math.round((st.fed.evm||0)*100)}% · Infrastructure Bank loans ${st.fed.cib?'on (cheaper borrowing)':'off'} · Alto ${st.proj.f_alto2.status} · next election ${st.fed.next}`)}
 ${ag('Metrolinx',MODELS.opus.label,'Provincial transit agency',st.mx.src,st.mx.statement,`Priorities: ${st.mx.priorities.slice(0,4).map(id=>PI[id]?PI[id].name:id).join(', ')} · reform effort ${st.mx.reformInvest}/3 · reform index ${Math.round(st.reform*100)}%`)}
 ${CITIES.map((c,ci)=>{const s=st.city[ci];return ag(c.name,MODELS[c.model].label,s.leader,s.src,s.statement||c.blurb,`Approval ~${Math.round(s.appr||55)}% · levy +${s.levy}% · bus service ${s.bus}% · upzoning ${s.upzone?'on':'off'} · local capital ${Math.round((1-s.roadShare)*100)}% transit${s.deficit>0?` · deficit ${B(s.deficit)}`:''} · leans ${s.lean>.55?'transit':s.lean<.4?'roads':'centre'}`)}).join('')}`;
}
const DAYS={typical:{label:'Typical weekday'},game:{label:'Leafs + Jays game night',ev:['Leafs','Jays']},snow:{label:'Snowstorm',wx:'snow'},frz:{label:'Freezing rain',wx:'frz'},heat:{label:'Heat wave',wx:'heat'},flood:{label:'Flash flood',wx:'flood'},cne:{label:'CNE Saturday',ev:['CNE'],we:1},parade:{label:'Championship parade',ev:['Leafs parade']}};
function dayPane(){
 const L=st.life;
 return`<div class="sec"><h3>A day in the GTHA, ${st.year}</h3><p class="note">The yearly model runs every day of the year: rush hours, ${L.cnt.leafs} Leafs, ${L.cnt.raptors} Raptors, ${L.cnt.jays} Jays, ${L.cnt.tfc} TFC and ${L.cnt.argos} Argos home games, ${L.cnt.concerts} big concerts, the CNE, Caribana and Pride, plus the weather. Rail lines shrug off weather that cripples roads and buses.</p>
 <div class="daybtns">${Object.entries(DAYS).map(([k,v])=>`<button class="btn" data-day="${k}" aria-pressed="${k===dayType}">${v.label}</button>`).join('')}</div>
 <div class="dayfig" id="dayfig"></div>
 <p class="note">Red: road travel time vs empty roads. Blue: crowding on transit into downtown (100% = full).</p></div>
 <div class="sec"><h3>This year's weather and events</h3><div class="bud"><div>Snowstorms</div><div>${L.wx.snow}</div><div>Freezing rain days</div><div>${L.wx.frz}</div><div>Heavy rain days</div><div>${L.wx.rain}</div><div>Days over 32°C</div><div>${L.wx.heat}</div><div>Flash flood</div><div>${L.flood?'Yes':'No'}</div><div>Extra road delay from weather & events</div><div>+${(L.road*100).toFixed(1)}%</div><div>Extra transit delay from weather & events</div><div>+${(L.transit*100).toFixed(1)}%</div><div>Rail network resilience</div><div>${Math.round(L.res*100)}%</div><div>Weather repair bill</div><div>${B(L.stormCost)}</div></div><p class="note">Climate trend: heat days rise from about 12 a year now to 40+ by the 2090s; snow becomes rarer but heavy rain and flooding become more common.</p></div>`;
}
function drawDay(){
 const el=$('#dayfig');if(!el)return;
 const W=el.clientWidth,Hh=el.clientHeight,mL=38,mR=40,mT=14,mB=24;
 const def=DAYS[dayType],k=dayFx({wx:def.wx||null,ev:def.ev||[]});
 const vc=st.life.vcA,res=st.life.res;
 const road=[],crowd=[];
 for(let h=0;h<24;h++){
  let prof=CARP[h]/8,tp=TRP[h]/10;if(def.we){prof=Math.min(1,.45+.5*Math.sin((h-6)/18*Math.PI))*.8;tp=Math.max(.2,.5*Math.sin((h-7)/17*Math.PI))}
  const evening=h>=17&&h<=23?1:0;
  const dem=k.dem*(1+k.down*.25*evening);
  const v=vc*prof*dem/k.cap;road.push(1+.15*v**4);
  crowd.push(100*st.crowd*.95*tp*(1+k.down*.6*evening)*(1+(1-k.tcap)*(1-.65*res)));
 }
 const ymax=Math.max(2,...road)*1.05,cmax=Math.max(120,...crowd)*1.05;
 const x=h=>mL+(W-mL-mR)*h/23,y1=v=>mT+(Hh-mT-mB)*(1-(v-1)/(ymax-1)),y2=v=>mT+(Hh-mT-mB)*(1-v/cmax);
 const pl=(a,f)=>a.map((v,h)=>(h?'L':'M')+x(h).toFixed(1)+','+f(v).toFixed(1)).join('');
 const ticks=[0,6,12,18,23].filter((t,i)=>W>420||i%2===0);
 el.innerHTML=`<svg viewBox="0 0 ${W} ${Hh}"><line x1="${mL}" x2="${W-mR}" y1="${y2(100)}" y2="${y2(100)}" stroke="var(--rule)" stroke-dasharray="4 3"/><path d="${pl(road,y1)}" fill="none" stroke="#d63a2a" stroke-width="2.5"/><path d="${pl(crowd,y2)}" fill="none" stroke="#1f6fb2" stroke-width="2.5"/>${ticks.map(t=>`<text x="${x(t)}" y="${Hh-6}" text-anchor="middle" font-size="12" fill="var(--mut)">${t===0?'12 AM':t===12?'12 PM':t<12?t+' AM':(t-12)+' PM'}</text>`).join('')}<text x="${mL-4}" y="${y1(ymax*.98)+4}" text-anchor="end" font-size="12" fill="#d63a2a">${ymax.toFixed(1)}×</text><text x="${mL-4}" y="${y1(1)}" text-anchor="end" font-size="12" fill="#d63a2a">1×</text><text x="${W-mR+4}" y="${y2(100)+4}" font-size="12" fill="#1f6fb2">100%</text><text x="${x(8)}" y="${y1(road[8])-8}" text-anchor="middle" font-size="12" fill="var(--ink)">AM rush</text><text x="${x(17)}" y="${y1(road[17])-8}" text-anchor="middle" font-size="12" fill="var(--ink)">PM rush</text></svg>`;
}
const SERIES=[['pop','Population (M)',v=>v.toFixed(2)],['avgT','Average commute (min)',v=>v.toFixed(1)],['share','Transit share (%)',v=>(v*100).toFixed(1),100],['tti','Rush-hour delay (% over free flow)',v=>((v-1)*100).toFixed(0),100,-1],['co2','Transport CO₂ (Mt/yr)',v=>v.toFixed(1)],['farm','Farmland paved (km²)',v=>v.toFixed(0)],['rides','Transit trips (M/yr)',v=>v.toFixed(0)],['delayCost','Congestion cost ($B/yr)',v=>v.toFixed(1)],['debt','Authority debt ($B)',v=>v.toFixed(1)],['appr','Approval (%)',v=>v.toFixed(0)],['act','Walking & cycling share (%)',v=>(v*100).toFixed(1)],['ev','EVs on the road (%)',v=>(v*100).toFixed(0)],['hhCost','Household transport cost ($/yr)',v=>'$'+Math.round(v).toLocaleString()],['homePrice','Average home price ($M)',v=>v.toFixed(2)],['deaths','Road deaths per year',v=>v.toFixed(0)],['carFreeT','Car-free commute time (min)',v=>v.toFixed(1)],['freightCost','Freight delay cost ($B/yr)',v=>v.toFixed(1)],['bikeKm','Bike lanes (km)',v=>v.toFixed(0)],['pearson','Pearson Airport passengers (M/yr)',v=>v.toFixed(0)],['wetland','Wetlands lost (km²)',v=>v.toFixed(0)],['gdp','Regional GDP ($B/yr)',v=>Math.round(v).toLocaleString()],['gdpPC','GDP per person ($k)',v=>v.toFixed(1)],['imm','Newcomers per year (k)',v=>v.toFixed(0)]];
function trendsPane(){const runs=store.get(RUNKEY)||[];return`<div class="sec"><h3>Trends since 2026</h3><p class="note">Dashed line: a finished game for comparison. Play the same seed with a different plan to compare.</p>${runs.length?`<div class="row"><label for="selCmp">Compare with</label><select id="selCmp"><option value="-1">None</option>${runs.map((r,i)=>`<option value="${i}" ${i===cmpRun?'selected':''}>${esc(r.label)}</option>`).join('')}</select></div>`:'<p class="note">Finish a game to unlock comparisons.</p>'}</div><div class="charts">${SERIES.map(([k,t])=>`<div class="chart"><h4>${t}</h4><div class="fig" data-k="${k}"></div></div>`).join('')}</div>`}
function drawCharts(){
 const runs=store.get(RUNKEY)||[],cmp=runs[cmpRun]?runs[cmpRun].hist:null;
 document.querySelectorAll('.fig[data-k]').forEach(el=>{
  const k=el.dataset.k,s=SERIES.find(s=>s[0]===k),W=el.clientWidth,Hh=el.clientHeight,mL=6,mR=46,mT=8,mB=18;
  const a=st.hist.filter(h=>h[k]!=null).map(h=>[h.y,h[k]]),b=cmp?cmp.filter(h=>h[k]!=null).map(h=>[h.y,h[k]]):[];if(!a.length){el.innerHTML='';return}
  const all=a.concat(b).map(p=>p[1]);let lo=Math.min(...all),hi=Math.max(...all);if(hi-lo<1e-6){hi+=1;lo-=1}const pad=(hi-lo)*.1;lo-=pad;hi+=pad;
  const x0=2026,x1=Math.max(st.horizon,x0+1);
  const X=v=>mL+(W-mL-mR)*(v-x0)/(x1-x0),Y=v=>mT+(Hh-mT-mB)*(1-(v-lo)/(hi-lo));
  const pl=arr=>arr.map((p,i)=>(i?'L':'M')+X(p[0]).toFixed(1)+','+Y(p[1]).toFixed(1)).join('');
  const last=a[a.length-1];
  el.innerHTML=`<svg viewBox="0 0 ${W} ${Hh}">${b.length?`<path d="${pl(b)}" fill="none" stroke="var(--mut)" stroke-width="1.5" stroke-dasharray="4 3"/>`:''}<path d="${pl(a)}" fill="none" stroke="var(--red)" stroke-width="2.4"/><circle cx="${X(last[0])}" cy="${Y(last[1])}" r="3" fill="var(--red)"/><text x="${X(last[0])+5}" y="${Y(last[1])+4}" font-size="12" fill="var(--ink)" font-weight="600">${s[2](last[1])}</text><text x="${mL}" y="${Hh-4}" font-size="11" fill="var(--mut)">2026</text><text x="${W-mR}" y="${Hh-4}" font-size="11" fill="var(--mut)" text-anchor="end">${x1}</text></svg>`;
 });
}
let selZone=-1;
function citiesPane(){
 const m=st.last.m;
 return`<div class="sec"><h3>Cities and districts</h3><p class="note">Tap a row to highlight it on the map. Congestion is extra rush-hour travel time over empty roads.</p><div class="scroll"><table><thead><tr><th>Area</th><th>Pop</th><th>Growth</th><th>Jobs</th><th>Transit</th><th>Walk/bike</th><th>Commute</th><th>Delay</th><th>Cars/hh</th><th>Transport $/hh</th><th>Home</th></tr></thead><tbody>${ZD.map((z,i)=>{const hz=st.hh?st.hh.zones[i]:null;const g=st.z[i].pop/z.pop-1;return`<tr data-z="${i}" class="${i===selZone?'sel':''}"><td>${esc(z.name)}</td><td>${st.z[i].pop.toFixed(2)}M</td><td class="${g<0?'dn':''}">${g<0?'−':'+'}${Math.abs(Math.round(g*100))}%</td><td>${st.z[i].jobs.toFixed(2)}M</td><td>${Math.round(m.share[i]*100)}%</td><td>${Math.round(m.act[i]*100)}%</td><td>${Math.round(m.avgT[i])}m</td><td>+${Math.round((st.tti[i]-1)*100)}%</td><td>${hz?hz.cars.toFixed(1):''}</td><td>${hz?'$'+(hz.total/1000).toFixed(1)+'k':''}</td><td>$${homePrice(i).toFixed(2)}M</td></tr>`}).join('')}</tbody></table></div>${familyCard()}<p class="note">People who could not find housing and moved elsewhere: ${(st.unmet*1000).toFixed(0)}k. Downtown transit crowding: ${Math.round(st.crowd*100)}% of 2026. People who moved away because of long commutes or no housing: ${((st.leavers||0)*1000).toFixed(0)}k.</p></div>`;
}
const FAMILY={zone:'br',name:'The Okafor-Silva household',desc:'two working adults and two kids in Brampton; one parent works downtown, the other in Mississauga'};
function familyCard(){
 const i=ZI[FAMILY.zone],h=st.hh?st.hh.zones[i]:null;if(!h)return'';const m=st.last.m;
 const trips=[[0,'downtown'],[ZI.mi,'Mississauga']].map(([j,n])=>{const d=DIST[i][j],tt=(st.tti[i]+st.tti[j])/2,car=5+d/55*60*tt*st.carTimeMul;return`${n}: about ${Math.round(car)} min by car`});
 return`<div class="sec"><h3>Follow a family: ${esc(FAMILY.name)}</h3><p class="note">A fictional ${esc(FAMILY.desc)}.</p><div class="bud"><div>Cars owned</div><div>${h.cars.toFixed(1)}</div><div>Car ownership & insurance</div><div>$${Math.round(h.car).toLocaleString()}</div><div>Fuel, charging, upkeep, tolls</div><div>$${Math.round(h.fuel).toLocaleString()}</div><div>Parking</div><div>$${Math.round(h.park).toLocaleString()}</div><div>Transit fares</div><div>$${Math.round(h.transit).toLocaleString()}</div><div>Their share of transportation taxes</div><div>$${Math.round(h.tax).toLocaleString()}</div><div class="t">Total per year</div><div class="t">$${Math.round(h.total).toLocaleString()}</div><div>Hours commuting per year</div><div>${Math.round(h.hours)}</div><div>Typical home price nearby</div><div>$${homePrice(i).toFixed(2)}M</div></div><p class="note">${trips.join(' · ')}.</p></div>`;
}
function decadeRecap(){const h=st.hist[st.hist.length-1],p=st.hist[Math.max(0,st.hist.length-11)];news(`Decade in review (${p.y}–${h.y}): population ${p.pop.toFixed(1)}M → ${h.pop.toFixed(1)}M, average commute ${p.avgT.toFixed(0)} → ${h.avgT.toFixed(0)} min, transit share ${(p.share*100).toFixed(0)}% → ${(h.share*100).toFixed(0)}%, household transport cost $${(p.hhCost/1000).toFixed(1)}k → $${(h.hhCost/1000).toFixed(1)}k, CO₂ ${p.co2.toFixed(1)} → ${h.co2.toFixed(1)} Mt.`);st.alert='Decade in review'}
function newsPane(){return`<div class="sec"><h3>News</h3><ul class="news">${st.news.slice(0,150).map(n=>`<li><b>${n.y}</b>${esc(n.txt)}</li>`).join('')}</ul></div>`}
function render(){
 if(!st)return;
 $('#yr').innerHTML=`${st.year}<small>of ${st.horizon}</small>`;
 $('#selHorizon').value=String(st.horizon);
 $('#bNext').disabled=st.over||liveBusy;setSpeed(speed);$('#bSkip').disabled=st.over||liveBusy;
 drawMap();kpis();tickerUI();
 const panes={plan:planPane,proj:projPane,players:playersPane,day:dayPane,trends:trendsPane,cities:citiesPane,people:peoplePane,economy:economyPane,systems:systemsPane,regions:regionsPane,life:lifePane,lab:labPane,goals:goalsPane,news:newsPane};
 const pane=$('#pane'),sc=pane.scrollTop;pane.innerHTML=panes[tab]();pane.scrollTop=sc;
 document.querySelectorAll('#tabs button').forEach(b=>b.setAttribute('aria-selected',b.dataset.t===tab));
 if(tab==='trends')drawCharts();if(tab==='day')drawDay();
 if(st.over)showReport();
 (st.toasts||[]).slice(-3).forEach(t=>toast(`<b>${esc(t.t)}</b>${esc(t.d)}`));st.toasts=[];
 if(st.justOpened&&st.justOpened.length&&st.celebrated!==st.year){st.celebrated=st.year;ribbon(st.justOpened.map(id=>PI[id].name))}
}
function banner(t){const b=$('#banner');if(t){b.textContent=t;b.hidden=false}else b.hidden=true}
function outcomeRows(h,h0){
 const $k=v=>'$'+Math.round(v).toLocaleString();
 return[
  ['Daily life',null],
  ['Average one-way commute',v=>v.avgT.toFixed(1)+' min','avgT',-1],
  ['Hours commuting per household per year',v=>Math.round(v.hhHours),'hhHours',-1],
  ['Rush-hour delay on roads',v=>'+'+Math.round((v.tti-1)*100)+'%','tti',-1],
  ['Commute by transit only (car-free)',v=>v.carFreeT.toFixed(1)+' min','carFreeT',-1],
  ['Trips by transit',v=>(v.share*100).toFixed(1)+'%','share',1],
  ['Trips on foot or by bike',v=>(v.act*100).toFixed(1)+'%','act',1],
  ['Money (2026 dollars, per household per year)',null],
  ['Cars owned',v=>v.cars.toFixed(2),'cars',-1],
  ['Car costs: buying, insurance, fuel, parking, tolls',v=>$k(v.hhCar),'hhCar',-1],
  ['Transit fares',v=>$k(v.hhTransit),'hhTransit',-1],
  ['Transportation taxes',v=>$k(v.hhTax),'hhTax',-1],
  ['Total transportation cost',v=>$k(v.hhCost),'hhCost',-1],
  ['Average home price',v=>'$'+v.homePrice.toFixed(2)+'M','homePrice',-1],
  ['Equity (household earning $45k)',null],
  ['Car-free: transit passes + bike',v=>$k(v.carFreeCost)+' ('+Math.round(v.carFreeCost/450)+'% of income)','carFreeCost',-1],
  ['One cheap used car',v=>$k(v.lowCarCost)+' ('+Math.round(v.lowCarCost/450)+'% of income)','lowCarCost',-1],
  ['Region',null],
  ['Population',v=>v.pop.toFixed(2)+'M','pop',1],
  ['Road deaths per year',v=>Math.round(v.deaths),'deaths',-1],
  ['Crash cost per household',v=>$k(v.crashHH),'crashHH',-1],
  ['Transport CO₂',v=>v.co2.toFixed(1)+' Mt','co2',-1],
  ['Farmland paved',v=>Math.round(v.farm)+' km²','farm',-1],
  ['Wetlands lost',v=>Math.round(v.wetland)+' km²','wetland',-1],
  ['Pearson passengers',v=>Math.round(v.pearson)+'M/yr','pearson',1],
  ['Congestion cost (people)',v=>'$'+v.delayCost.toFixed(1)+'B','delayCost',-1],
  ['Freight delay cost',v=>'$'+v.freightCost.toFixed(1)+'B','freightCost',-1],
  ['Authority debt',v=>'$'+v.debt.toFixed(1)+'B','debt',-1],
  ['People who moved away',v=>Math.round(v.leavers*1000)+'k','leavers',-1]
 ];
}
function showReport(){
 if(st.reported){$('#modal').innerHTML='';return}
 const h=st.hist[st.hist.length-1],h0=st.hist[0],runs=store.get(RUNKEY)||[];
 const other=runs.slice(1).find(r=>r.hist&&r.hist.length===st.hist.length&&r.label.split(' ')[0]!==runs[0].label.split(' ')[0])||runs[1];
 const oh=other?other.hist[other.hist.length-1]:null;
 const rows=outcomeRows(h,h0).map(r=>{if(!r[1])return`<tr><th colspan="${oh?4:3}" style="text-align:left;padding-top:12px;color:var(--ink)">${r[0]}</th></tr>`;const [n,f,k,dir]=r;let cls='';if(oh&&h[k]!==undefined&&oh[k]!==undefined){const better=(h[k]-oh[k])*dir>0;cls=Math.abs(h[k]-oh[k])/(Math.abs(oh[k])+1e-9)<.02?'':better?'up':'dn'}return`<tr><td>${n}</td><td>${h0[k]!==undefined?f(h0):''}</td><td class="${cls}"><b>${h[k]!==undefined?f(h):''}</b></td>${oh?`<td>${oh[k]!==undefined?f(oh):''}</td>`:''}</tr>`}).join('');
 const avgSplit=st.splitSum/Math.max(1,st.splitN);
 const lines=[];
 lines.push(`On average you sent ${Math.round(avgSplit)}% of regional capital to transit.`);
 lines.push(h.avgT<h0.avgT?`The average commute fell by ${(h0.avgT-h.avgT).toFixed(1)} minutes.`:`The average commute grew by ${(h.avgT-h0.avgT).toFixed(1)} minutes.`);
 lines.push(h.hhCost<h0.hhCost?`A typical household spends $${Math.round(h0.hhCost-h.hhCost).toLocaleString()} less a year on getting around.`:`A typical household spends $${Math.round(h.hhCost-h0.hhCost).toLocaleString()} more a year on getting around.`);
 if(oh)lines.push(`Compared with "${other.label}": commute ${h.avgT<oh.avgT?'shorter':'longer'} by ${Math.abs(h.avgT-oh.avgT).toFixed(1)} min, household cost ${h.hhCost<oh.hhCost?'lower':'higher'} by $${Math.abs(Math.round(h.hhCost-oh.hhCost)).toLocaleString()}, ${Math.abs(Math.round(h.deaths-oh.deaths))} ${h.deaths<oh.deaths?'fewer':'more'} road deaths a year.`);
 $('#modal').innerHTML=`<div class="modal"><div class="card"><h2>${st.year}: what it meant for the average person</h2><p>${esc(lines.join(' '))}</p><div class="scroll"><table><thead><tr><th></th><th>2026</th><th>${st.year}</th>${oh?`<th>${esc(other.label.split(' ·')[0])}</th>`:''}</tr></thead><tbody>${rows}</tbody></table></div><p class="note">${oh?'Green and red compare this game with the other one.':'Play the same seed again with a different plan to see the two side by side.'} Every finished game is saved in Trends.</p><div class="daybtns" style="margin-top:12px"><button class="btn" id="rSame">Replay same seed</button><button class="btn" id="rNew">New seed</button><button class="btn" id="rClose">Look around</button></div></div></div>`;
 $('#rSame').onclick=()=>{const s=st.seed,hz=st.horizon;$('#modal').innerHTML='';newGame(s,hz);tab='plan';render()};
 $('#rNew').onclick=()=>{$('#modal').innerHTML='';newGame(Math.floor(Math.random()*9999)+1,st.horizon);tab='plan';render()};
 $('#rClose').onclick=()=>{$('#modal').innerHTML='';st.reported=true;save()};
}

/* ============ controls ============ */
async function doStep(n=1){for(let i=0;i<n&&!st.over;i++){await step();if(i%3===2||i===n-1)render();await new Promise(r=>setTimeout(r,0))}render()}
$('#bNext').onclick=async()=>{st.clock.day=0;st.clock.hour=7;await doStep(1)};
$('#bSkip').onclick=async()=>{st.clock.day=0;await doStep(10)};
/* grand-strategy clock: pause, 1 hour/s ... 1 year/s; the yearly model runs every Jan 1 */
const SPEEDS=[0,1,24,168,730,8760];let speed=0,stepping=false,lastTs=0,lastHour=-1,lastDay=-1,lastDraw=0;
const MONTHS=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'],DOW=['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
function dateOf(day,year){const d=new Date(year,0,1+day);return`${DOW[d.getDay()]} ${MONTHS[d.getMonth()]} ${d.getDate()}`}
function hourTxt(h){h=Math.floor(h);return h===0?'12 AM':h<12?h+' AM':h===12?'12 PM':(h-12)+' PM'}
function today(){const L=st.life;if(!L||!L.dayList)return{wx:null,ev:[]};const d=L.dayList[st.clock.day]||['',''];return{wx:d[0]||null,ev:d[1]?d[1].split('|'):[]}}
function nowFx(){const t=today(),k=dayFx(t),h=Math.floor(st.clock.hour),we=new Date(st.year,0,1+st.clock.day).getDay()%6===0;const prof=we?Math.max(.15,Math.min(1,.45+.5*Math.sin((h-6)/18*Math.PI))*.8):CARP[h]/8;const ev=h>=17&&h<=23?1:0;return{f:prof*k.dem*(1+k.down*.25*ev)/k.cap,t,k,we,tp:(we?.4:TRP[h]/10)*(1+k.down*.6*ev)*(1+(1-k.tcap)*(1-.65*(st.life?st.life.res:.5)))}}
function ttiNow(i){const n=nowFx(),v=st.last.m.L[i]/(st.k[i]*st.last.net.CAP[i]);return 1+.15*(v*n.f)**4}
const WXN={snow:'Snowstorm',frz:'Freezing rain',rain:'Heavy rain',heat:'Heat wave',flood:'Flash flood'};
function tickerUI(){
 $('#clock').textContent=`${dateOf(st.clock.day,st.year)} · ${hourTxt(st.clock.hour)}`;
 const n=nowFx(),bits=[];if(n.t.wx)bits.push(WXN[n.t.wx]);n.t.ev.forEach(e=>bits.push(/parade/.test(e)?e:e==='CNE'||e==='Caribana'||e==='Pride'?e:e==='Concert'?'Big concert':e+' home game'));
 let w=0,v=0;ZD.forEach((z,i)=>{w+=st.last.m.L[i];v+=st.last.m.L[i]*ttiNow(i)});
 skyFx();$('#ticker').innerHTML=`<b>${esc(dateOf(st.clock.day,st.year))}, ${hourTxt(st.clock.hour)}</b>${n.we?' · weekend':''}<br>${bits.length?esc(bits.join(' · ')):'Ordinary day'}<br>Roads now +${Math.round((v/w-1)*100)}% · transit into downtown ${Math.round(100*st.crowd*.95*n.tp)}% full`;
}
function setSpeed(k){speed=k;document.querySelectorAll('#speeds button').forEach(b=>b.setAttribute('aria-pressed',+b.dataset.sp===k))}
$('#speeds').onclick=e=>{const b=e.target.closest('button');if(b)setSpeed(+b.dataset.sp)};
async function frame(ts){
 const dt=lastTs?Math.min(.25,(ts-lastTs)/1000):0;lastTs=ts;
 if(speed>0&&!stepping&&!st.over&&!liveBusy){
  st.clock.hour+=dt*SPEEDS[speed];
  while(st.clock.hour>=24){st.clock.hour-=24;st.clock.day++;
   if(st.clock.day>=365){st.clock.day=0;stepping=true;st.alert=null;await step();stepping=false;render();if(st.alert&&st.autoPause){setSpeed(0);banner('Paused: '+st.alert);setTimeout(()=>banner(null),5000)}break}}
  const h=Math.floor(st.clock.hour);
  if(h!==lastHour||st.clock.day!==lastDay){const nd=st.clock.day!==lastDay;lastHour=h;lastDay=st.clock.day;tickerUI();if(speed<=2&&ts-lastDraw>220){lastDraw=ts;drawMap();if(nd||h%3===0)drawLife()}}
 }
 requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
$('#bNew').onclick=()=>newGameModal();
$('#selHorizon').onchange=e=>{st.horizon=Math.max(st.year+1,+e.target.value);st.over=false;render()};
$('#selLayer').onchange=render;$('#chkProp').onchange=render;$('#chkBus').onchange=()=>{staticKey='';render();drawStatic(true)};$('#chkBld').onchange=()=>drawStatic(true);$('#chkGb').onchange=()=>drawStatic(true);
$('#bPhoto').onclick=()=>photoMode(!document.body.classList.contains('photo'));document.addEventListener('keydown',e=>{if(e.key==='Escape'&&document.body.classList.contains('photo'))photoMode(false)});
$('#bBig').onclick=()=>{const on=!document.body.classList.contains('bigmap');document.body.classList.toggle('bigmap',on);$('#bBig').setAttribute('aria-pressed',on);scheduleStatic()};
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&document.body.classList.contains('bigmap')){document.body.classList.remove('bigmap');$('#bBig').setAttribute('aria-pressed','false');scheduleStatic()}});
$('#bTL').onclick=()=>timeLapse();$('#bCmp').onclick=()=>compareModal();$('#bSound').onclick=()=>soundToggle();$('#chkPlaces').onchange=()=>drawMap();
$('#tabs').onclick=e=>{const b=e.target.closest('button');if(!b)return;tab=b.dataset.t;render()};
$('#pane').addEventListener('input',e=>{
 const id=e.target.id,v=+e.target.value;
 if(id in st.pol){st.pol[id]=v;recalcPreview();const f=st.last.fin;const el=$('#'+id+'v');if(el){const fmt={bike:v=>v+'%',go:v=>v+'%',ev:v=>'$'+v.toFixed(1)+'B/yr',split:v=>v+'% transit',fare:v=>'$'+v.toFixed(2),fuel:v=>v+'¢/L',toll:v=>'$'+v.toFixed(2)+'/km',cordon:v=>'$'+v+'/day',park:v=>'$'+v+'/space/yr',hst:v=>v.toFixed(2)+' pts',reg:v=>'$'+v+'/yr',dc:v=>'$'+v+'k/home',lvc:v=>v+'%',borrow:v=>'$'+v.toFixed(2)+'B/yr'}[id];el.textContent=fmt(v)}
  const pain=painOf();if(f.tools[id]!==undefined){const h=$('#'+id+'h');if(h)h.textContent=`≈ ${B(f.tools[id])}/yr · approval −${(pain[id]||0).toFixed(1)}`}
  if(id==='split'){const h=$('#splith');h.textContent=`Transit ${B(f.free*v/100+f.fedT)} · Roads ${B(f.free*(1-v/100)+f.fedR)}. Money left after your projects goes to bus lanes or road widening.`}
  kpis();save();return}
 if(id==='sbLevy'||id==='sbBus'){st.sbCity[id==='sbLevy'?'levy':'bus']=v;$('#'+id+'v').textContent=id==='sbLevy'?v+'%':v+'%';save()}
});
$('#pane').addEventListener('change',e=>{
 const id=e.target.id;
 if(id in st.pol){render();return}
 if(id==='integ'){st.pol.integ=e.target.checked?1:0;recalcPreview();render();return}
 if(id==='chkLive'){st.live=e.target.checked;if(st.live)news('Live AI on: each player will be handed to its own Claude model at its next term.');render()}
 if(id==='chkSandbox'){st.sandbox=e.target.checked;st.sbCity=st.sbCity||{levy:3,bus:100,upzone:true};news(st.sandbox?'Sandbox on: you now decide for every government.':'Sandbox off: the AI players are back in charge.');recalcPreview();render()}
 if(id==='sbUp'){st.sbCity.upzone=e.target.checked;save()}
 if(id==='selCmp'){cmpRun=+e.target.value;drawCharts()}
});
$('#pane').addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b)return;
 if(b.dataset.preset)applyPreset(b.dataset.preset);
 if(b.dataset.build){startProject(b.dataset.build,'you');render()}
 if(b.dataset.cancel){const s=st.proj[b.dataset.cancel];s.status=s.official?'cancelled':'proposed';news(`${PI[b.dataset.cancel].name} is cancelled${s.spent?`; ${B(s.spent)} already spent is lost`:''}.`);s.spent=0;render()}
 if(b.dataset.day){dayType=b.dataset.day;render()}
 const tr=e.target.closest('tr[data-z]');
});
$('#pane').addEventListener('click',e=>{const tr=e.target.closest('tr[data-z]');if(!tr)return;selZone=+tr.dataset.z;const z=ZD[selZone],[x,y]=P(z.lo,z.la);vb.w=Math.min(vb.w,600);vb.h=vb.w*560/720;vb.x=x-vb.w/2;vb.y=y-vb.h/2;render();drawStatic()});
// map zoom & pan
const zoom=(f,cx,cy)=>{const nw=clamp(vb.w*f,8,1500),nh=nw*vb.h/vb.w;cx=cx??vb.x+vb.w/2;cy=cy??vb.y+vb.h/2;vb.x=cx-(cx-vb.x)*nw/vb.w;vb.y=cy-(cy-vb.y)*nh/vb.h;vb.w=nw;vb.h=nh;$('#map').setAttribute('viewBox',`${vb.x} ${vb.y} ${vb.w} ${vb.h}`);scheduleDraw()};
$('#zIn').onclick=()=>zoom(.7);$('#zOut').onclick=()=>zoom(1.4);$('#zAll').onclick=()=>{Object.assign(vb,{x:0,y:0,w:1400,h:MAPH});zoom(1)};
const svgEl=$('#map');
const toSvg=(cx,cy)=>{const r=svgEl.getBoundingClientRect(),s=Math.max(vb.w/r.width,vb.h/r.height);return[vb.x+(cx-r.left-(r.width-vb.w/s)/2)*s,vb.y+(cy-r.top-(r.height-vb.h/s)/2)*s]};
svgEl.addEventListener('wheel',e=>{e.preventDefault();const [x,y]=toSvg(e.clientX,e.clientY);zoom(e.deltaY>0?1.15:.87,x,y)},{passive:false});
let drag=null;
svgEl.addEventListener('pointerdown',e=>{drag={x:e.clientX,y:e.clientY,vx:vb.x,vy:vb.y};svgEl.setPointerCapture(e.pointerId)});
svgEl.addEventListener('pointermove',e=>{if(!drag)return;const r=svgEl.getBoundingClientRect(),s=Math.max(vb.w/r.width,vb.h/r.height);vb.x=drag.vx-(e.clientX-drag.x)*s;vb.y=drag.vy-(e.clientY-drag.y)*s;svgEl.setAttribute('viewBox',`${vb.x} ${vb.y} ${vb.w} ${vb.h}`);scheduleStatic()});
svgEl.addEventListener('pointerup',()=>drag=null);svgEl.addEventListener('pointercancel',()=>drag=null);
let rto;new ResizeObserver(()=>{clearTimeout(rto);rto=setTimeout(()=>{if(tab==='trends')drawCharts();if(tab==='day')drawDay();scheduleDraw()},120)}).observe(document.body);

/* ============ real map layers (OpenStreetMap data, © OpenStreetMap contributors, ODbL) ============ */
const OSM={ready:false,roads:[],bld:[],bus:[],agencies:[],water:[],parks:[],rivers:[],stn:[],trk:[],prot:[],esc:[]};
async function unpackB64(b64){const bin=Uint8Array.from(atob(b64),c=>c.charCodeAt(0));const s=new Blob([bin]).stream().pipeThrough(new DecompressionStream('gzip'));return JSON.parse(await new Response(s).text())}
function decPts(a,o,sc){const pts=[];let x=a[o],y=a[o+1];pts.push([x/sc,y/sc]);for(let k=o+2;k<a.length;k+=2){x+=a[k];y+=a[k+1];pts.push([x/sc,y/sc])}return pts}
function bbOf(pts){let a=1e9,b=1e9,c=-1e9,d=-1e9;for(const p of pts){if(p[0]<a)a=p[0];if(p[1]<b)b=p[1];if(p[0]>c)c=p[0];if(p[1]>d)d=p[1]}return[a,b,c,d]}
const dOf=(pts,close)=>pts.map((p,i)=>(i?'L':'M')+p[0].toFixed(2)+' '+p[1].toFixed(2)).join('')+(close?'Z':'');
async function loadOSM(){
 try{
  const el=document.getElementById('osmdata');if(!el||!window.DecompressionStream)return;
  const D=await unpackB64(el.textContent.trim());
  D.roads.r.forEach((cls,c)=>cls.forEach(a=>{const pts=decPts(a,1,10);let len=0;for(let i=1;i<pts.length;i++)len+=Math.hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1]);const mp=pts[Math.floor(pts.length/2)];OSM.roads.push({c,n:D.roads.n[a[0]],pts,bb:bbOf(pts),d:dOf(pts),len,z:nearestXY(mp[0],mp[1])})}));
  OSM.bld=D.bld.b.map(a=>{const pts=decPts(a,2,100);return{h:a[0],n:a[1]>=0?D.bld.n[a[1]]:'',pts,bb:bbOf(pts)}}).sort((p,q)=>p.bb[3]-q.bb[3]);
  OSM.agencies=D.bus.a;OSM.bus=D.bus.l.map(a=>{const pts=decPts(a,1,10);return{a:a[0],pts,bb:bbOf(pts),d:dOf(pts)}});
  OSM.water=D.water.map(a=>{const pts=decPts(a,1,10);return{w:a[0],pts,bb:bbOf(pts),d:dOf(pts,true)}});
  OSM.parks=D.parks.map(a=>{const pts=decPts(a,1,10);return{n:D.parkNames[a[0]]||'',pts,bb:bbOf(pts),d:dOf(pts,true)}});
  OSM.rivers=D.rivers.map(a=>{const pts=decPts(a,0,10);return{pts,bb:bbOf(pts),d:dOf(pts)}});
  OSM.stn=(D.stn?D.stn.s:[]).map(a=>({t:a[0],f:a[1],x:a[2]/10,y:a[3]/10,n:D.stn.n[a[4]]}));
  OSM.trk=(D.trk||[]).map(a=>{const pts=decPts(a,2,10);return{t:a[0]>>1,f:a[0]&1,c:a[1],pts,bb:bbOf(pts),d:dOf(pts)}});
  OSM.prot=(D.prot||[]).map(a=>{const pts=decPts(a,1,10);return{k:a[0],bb:bbOf(pts),d:dOf(pts,true)}});OSM.esc=(D.esc||[]).map(a=>{const pts=decPts(a,0,10);return{bb:bbOf(pts),d:dOf(pts)}});
  OSM.labels=(D.labels||[]).map(a=>({x:a[0]/10,y:a[1]/10,n:a[2]}));
  OSM.ready=true;staticKey='';drawStatic(true);drawMap();
 }catch(e){console.warn('map data',e)}
}
function unitsPerPx(){const r=svgEl.getBoundingClientRect();return Math.max(vb.w/Math.max(1,r.width),vb.h/Math.max(1,r.height))}
const KM_PER_UNIT=111.2/K;
let staticKey='',visRoads=[],visHw=[];
function viewBB(mf){const m=vb.w*(mf||.12);return[vb.x-m,vb.y-m,vb.x+vb.w+m,vb.y+vb.h+m]}
const inBB=(bb,v)=>bb[2]>=v[0]&&bb[0]<=v[2]&&bb[3]>=v[1]&&bb[1]<=v[3];
function drawStatic(force){
 const gB=$('#gBase');if(!gB)return;
 const u=unitsPerPx(),v=viewBB(.25),w=vb.w;
 const key=[Math.round(vb.x/(w*.2)),Math.round(vb.y/(w*.2)),Math.round(Math.log2(w)*3),$('#chkBus').checked,OSM.ready,$('#chkBld')?$('#chkBld').checked:1].join('|');
 if(!force&&key===staticKey)return;staticKey=key;
 // base: land, water, parks, rivers
 const b=[`<defs>${[['0','#3f8f3f'],['1','#6a8f2f'],['2','#8a6d3b']].map(([k,c])=>`<pattern id="hatch${k}" width="${(7*u).toFixed(3)}" height="${(7*u).toFixed(3)}" patternUnits="userSpaceOnUse" patternTransform="rotate(${45+k*30})"><line x1="0" y1="0" x2="0" y2="${(7*u).toFixed(3)}" stroke="${c}" stroke-width="${(1*u).toFixed(3)}" stroke-opacity=".35"/></pattern>`).join('')}</defs><rect x="-300" y="-300" width="2000" height="1800" fill="var(--land)"/>`];
 const bigLake=OSM.ready&&OSM.water.some(p=>p.w&&p.bb[2]-p.bb[0]>500);
 if(!bigLake)b.push(`<path d="${pathOf(SHORE)}Z" fill="var(--lake)"/>`);
 if(OSM.ready){for(const p of OSM.water)if(inBB(p.bb,v))b.push(`<path d="${p.d}" fill="${p.w?'var(--lake)':'var(--land)'}"/>`)}
 if(!OSM.ready||!OSM.water.some(p=>p.w&&p.bb[0]>650&&p.bb[2]<800&&p.bb[1]<200))b.push(`<path d="${pathOf(SIMCOE)}Z" fill="var(--lake)"/>`);
 if(OSM.ready){
  const minA=w>600?2:w>250?.6:w>90?.25:0;const pk=[];
  for(const p of OSM.parks)if(inBB(p.bb,v)&&(p.bb[2]-p.bb[0])*(p.bb[3]-p.bb[1])>=minA)pk.push(p.d);
  if(pk.length)b.push(`<path d="${pk.join('')}" fill="var(--park)" stroke="none"/>`);
  if(w<70){const vv=viewBB(-.05);let n=0;for(const p of OSM.parks){if(!p.n||n>30)continue;const cx=(p.bb[0]+p.bb[2])/2,cy=(p.bb[1]+p.bb[3])/2;if(cx<vv[0]||cx>vv[2]||cy<vv[1]||cy>vv[3])continue;if((p.bb[2]-p.bb[0])/u<40&&!/Bear Creek/i.test(p.n))continue;n++;b.push(`<text x="${cx.toFixed(2)}" y="${cy.toFixed(2)}" text-anchor="middle" font-size="${(10.5*u).toFixed(3)}" font-style="italic" fill="#3d7a3a" style="stroke-width:${(3*u).toFixed(3)}px">${esc(p.n)}</text>`)}}
  if(!$('#chkGb')||$('#chkGb').checked){const PC=['#3f8f3f','#6a8f2f','#8a6d3b'];for(const g of GB)b.push(`<path d="${pathOf(g)}Z" fill="url(#hatch0)" stroke="#3f8f3f" stroke-width="1" stroke-opacity=".55" stroke-dasharray="4 3" class="ns"><title>Greenbelt (approximate outline): protected from development unless the province opens it up</title></path>`);for(const p of OSM.prot)if(inBB(p.bb,v))b.push(`<path d="${p.d}" fill="url(#hatch${p.k})" stroke="${PC[p.k]}" stroke-width="1.2" stroke-opacity=".7" class="ns"><title>${['Greenbelt (protected from development)','Oak Ridges Moraine (protected)','Niagara Escarpment (protected)'][p.k]}</title></path>`);
   const es=OSM.esc.filter(e=>inBB(e.bb,v)).map(e=>e.d);if(es.length)b.push(`<path d="${es.join('')}" fill="none" stroke="#8a6d3b" stroke-width="${w<150?3:2}" stroke-dasharray="1 3" stroke-linecap="round" class="ns"><title>Niagara Escarpment: steep climbs make roads and rail costlier</title></path>`)}
  if(w<160)for(const q of OSM.labels||[])if(q.x>v[0]&&q.x<v[2]&&q.y>v[1]&&q.y<v[3])b.push(`<text x="${q.x}" y="${q.y}" text-anchor="middle" font-size="${(12*u).toFixed(3)}" font-style="italic" font-weight="600" fill="#2e7bb0" style="stroke-width:${(3*u).toFixed(3)}px">${esc(q.n)}</text>`);
  const rv=[];for(const r of OSM.rivers)if(inBB(r.bb,v))rv.push(r.d);
  if(rv.length)b.push(`<path d="${rv.join('')}" fill="none" stroke="var(--lake)" stroke-width="${w<150?2.2:1.2}" class="ns"/>`);
 }
 gB.innerHTML=b.join('');
 // roads
 const r=[],cls=[[],[],[],[]];visRoads=[];visHw=[];
 if(OSM.ready){
  const show=[true,true,w<820,w<300];
  for(const rd of OSM.roads){if(!show[rd.c]||!inBB(rd.bb,v))continue;cls[rd.c].push(rd.d);if(rd.c<=1)visHw.push(rd);if(rd.c>=2||w<200)visRoads.push(rd)}
  const st0=[['var(--rd0)',w<300?3.2:2.2],['var(--rd1)',w<300?2.8:1.8],['var(--rd2)',w<150?3.2:w<300?2.4:w<560?1.5:1.1],['var(--rd3)',w<150?2:1.2]];
  for(let c=3;c>=0;c--)if(cls[c].length)r.push(`<path d="${cls[c].join('')}" fill="none" stroke="var(--rdc)" stroke-width="${st0[c][1]+(w<560?1.8:1.2)}" stroke-linecap="round" stroke-linejoin="round" class="ns"/>`);
  for(let c=3;c>=2;c--)if(cls[c].length)r.push(`<path d="${cls[c].join('')}" fill="none" stroke="${st0[c][0]}" stroke-width="${st0[c][1]}" stroke-linecap="round" stroke-linejoin="round" class="ns"/>`);
  if(w<110){const seen=new Set();let n=0;const vv=viewBB(-.05);
   for(const rd of visRoads.slice().sort((a,b)=>a.c-b.c||b.len-a.len)){if(n>=45)break;if(!rd.n||seen.has(rd.n)||rd.len<w*.12)continue;
    let acc=0,k=1;for(;k<rd.pts.length;k++){acc+=Math.hypot(rd.pts[k][0]-rd.pts[k-1][0],rd.pts[k][1]-rd.pts[k-1][1]);if(acc>=rd.len/2)break}
    k=Math.min(k,rd.pts.length-1);const a=rd.pts[k-1],c=rd.pts[k],mx=(a[0]+c[0])/2,my=(a[1]+c[1])/2;if(mx<vv[0]||mx>vv[2]||my<vv[1]||my>vv[3])continue;
    let ang=Math.atan2(c[1]-a[1],c[0]-a[0])*180/Math.PI;if(ang>90)ang-=180;if(ang<-90)ang+=180;
    seen.add(rd.n);n++;r.push(`<text x="${mx.toFixed(2)}" y="${my.toFixed(2)}" transform="rotate(${ang.toFixed(1)} ${mx.toFixed(2)} ${my.toFixed(2)})" font-size="${(10.5*u).toFixed(3)}" text-anchor="middle" dy="${(3.5*u).toFixed(3)}" fill="var(--mut)" style="stroke-width:${(3*u).toFixed(3)}px">${esc(rd.n)}</text>`)}}
 }
 $('#gRoads').innerHTML=r.join('');
 // local bus systems
 const lb=[];
 if(OSM.ready&&$('#chkBus').checked&&w<460){const by={};for(const s of OSM.bus)if(inBB(s.bb,v))(by[s.a]=by[s.a]||[]).push(s.d);
  for(const [a,ds] of Object.entries(by)){const A=OSM.agencies[a];lb.push(`<path d="${ds.join('')}" fill="none" stroke="${A[1]}" stroke-width="${w<120?1.5:1}" stroke-opacity=".55" stroke-dasharray="${w<120?'5 3':'3 2'}" stroke-linecap="round" stroke-linejoin="round" class="ns"><title>${esc(A[0])} bus routes</title></path>`)}}
 $('#gLocal').innerHTML=lb.join('');
 // buildings (2.5D)
 const bl=[];
 if(OSM.ready&&w<120&&(!$('#chkBld')||$('#chkBld').checked)){const vv=viewBB(.08);let n=0;
  for(const bd of OSM.bld){if(!inBB(bd.bb,vv))continue;if(w>=50&&bd.h<40)continue;if(++n>4500)break;bl.push(bldSVG(bd))}}
 $('#gBld').innerHTML=bl.join('');
 // real tracks and every station
 const tk=[],sn=[];
 if(OSM.ready&&w<300){const TC=TRKC;const TW=[1.6,2.6,2.4,1.5];const by={};for(const t of OSM.trk)if(inBB(t.bb,v)&&(t.t!==3||w<160)){const k=t.t*2+t.f+'|'+t.c;(by[k]=by[k]||[]).push(t.d)}
  for(const [kk,ds] of Object.entries(by)){const [k0,c]=kk.split('|'),k=+k0,t=k>>1,f=k&1;tk.push(`<path d="${ds.join('')}" fill="none" stroke="${TC[c]}" stroke-width="${TW[t]*(w<80?1.4:1)}" ${f?'stroke-dasharray="5 4" opacity=".7"':'opacity=".85"'} stroke-linecap="round" class="ns"/>`)}
  const vv=viewBB(0),showT=[w<300,w<300,w<300,w<90],lab=[w<130,w<130,w<110,w<35];let nl=0;
  for(const q of OSM.stn){if(!showT[q.t]||q.x<vv[0]||q.x>vv[2]||q.y<vv[1]||q.y>vv[3])continue;const rr=(q.t===3?2:q.t===0?3.6:3.2)*u*(w<80?1.3:1);
   sn.push(`<circle cx="${q.x}" cy="${q.y}" r="${rr.toFixed(3)}" fill="${q.f?'var(--panel)':'#fff'}" stroke="${['#00853f','#222','#f37021','#da251d'][q.t]}" stroke-width="${q.t===3?1.2:2}" ${q.f?'stroke-dasharray="2 1.5"':''}><title>${esc(q.n)}${q.f?' (future)':''}</title></circle>`);
   if(lab[q.t]&&nl<140){nl++;sn.push(`<text x="${(q.x+rr+2*u).toFixed(2)}" y="${(q.y+3.5*u).toFixed(2)}" font-size="${((q.t===3?9.5:11)*u).toFixed(3)}" font-weight="${q.t===3?500:600}" fill="var(--ink)" style="stroke-width:${(3*u).toFixed(3)}px">${esc(q.n.replace(/ (GO|Station)$/,''))}${q.f?' (future)':''}</text>`)}}}
 $('#gTrk').innerHTML=tk.join('');$('#gStn').innerHTML=sn.join('');
 drawLife();
}
const EXAG=1.6;
// Greenbelt Plan area, hand-traced approximation (not in OpenStreetMap): Oak Ridges Moraine, Niagara Escarpment strip, Rouge, Niagara fruit lands
const GB=[[[-80.05,43.88],[-79.8,43.92],[-79.55,43.95],[-79.35,43.97],[-79.1,43.98],[-78.85,44.0],[-78.6,44.02],[-78.35,44.05],[-78.35,44.13],[-78.6,44.12],[-78.85,44.1],[-79.1,44.09],[-79.35,44.06],[-79.55,44.04],[-79.8,44.02],[-80.05,43.98]],
 [[-79.04,43.14],[-79.3,43.16],[-79.55,43.18],[-79.78,43.22],[-79.92,43.26],[-79.98,43.38],[-79.98,43.52],[-80.02,43.7],[-80.1,43.88],[-80.16,44.06],[-80.2,44.3],[-80.1,44.3],[-80.04,44.06],[-79.97,43.88],[-79.9,43.7],[-79.86,43.52],[-79.86,43.4],[-79.8,43.29],[-79.7,43.26],[-79.5,43.23],[-79.3,43.21],[-79.06,43.2]],
 [[-79.21,43.79],[-79.13,43.79],[-79.1,43.86],[-79.13,43.95],[-79.21,43.95],[-79.2,43.86]],
 [[-79.6,43.19],[-79.3,43.165],[-79.07,43.17],[-79.06,43.24],[-79.3,43.215],[-79.6,43.23]]];
const TRKC=['#98002e','#555e66','#f37021','#da251d','#f8c300','#00923f','#a21a68','#f37021','#8f8f8f','#1e90ff','#00a3e0','#6cbe45'];
function bldSVG(bd){
 const dz=bd.h/1000/KM_PER_UNIT*EXAG,p=bd.pts,n=p.length-(p[0][0]===p[p.length-1][0]&&p[0][1]===p[p.length-1][1]?1:0);
 if(n<3)return"";if(dz<.004)return`<path d="${dOf(p,true)}" class="bf"/>`;
 let ar=0;for(let i=0;i<n;i++){const a=p[i],c=p[(i+1)%n];ar+=a[0]*c[1]-c[0]*a[1]}
 const sgn=ar>0?1:-1;let walls='';
 for(let i=0;i<n;i++){const a=p[i],c=p[(i+1)%n];const ny=-(c[0]-a[0])*sgn;if(ny<=0)continue;walls+=`M${a[0].toFixed(3)} ${a[1].toFixed(3)}L${c[0].toFixed(3)} ${c[1].toFixed(3)}L${c[0].toFixed(3)} ${(c[1]-dz).toFixed(3)}L${a[0].toFixed(3)} ${(a[1]-dz).toFixed(3)}Z`}
 const roof=p.slice(0,n).map((q,i)=>(i?'L':'M')+q[0].toFixed(3)+' '+(q[1]-dz).toFixed(3)).join('')+'Z';
 const t=clamp(bd.h/300,0,1);
 return`<g><path d="${walls}" class="bw"/><path d="${roof}" class="br" style="fill:color-mix(in srgb,var(--bldR) ${Math.round(100-t*35)}%,var(--bldT))"><title>${esc(bd.n?bd.n+' · ':'')}${Math.round(bd.h)} m${bd.n?'':' building'}</title></path></g>`;
}
/* street life: cars, bikes and pedestrians moving on real streets when zoomed in */
function drawLife(){
 const g=$('#gLife');if(!g)return;
 const w=vb.w;if(!OSM.ready||w>140||!st||!st.last){g.innerHTML='';return}
 const u=unitsPerPx(),cx=vb.x+vb.w/2,cy=vb.y+vb.h/2;
 const zi=nearestXY(cx,cy),m=st.last.m,h=Math.floor(st.clock.hour),day=h>=6&&h<=21;
 const busy=clamp((CARP[h]||3)/8,.15,1),dens=clamp(st.z[zi].pop/1.2,.3,1.4);
 const r=R(st.seed,'life',Math.round(cx),Math.round(cy),h);
 const segs=visRoads.filter(rd=>inBB(rd.bb,viewBB(0)));
 const nCar=Math.round(42*busy*dens*(1-m.share[zi]*.8)),nBike=Math.round(26*(day?1:.25)*dens*m.act[zi]*2.2+st.z[zi].bike/st.z[zi].pop*.004),nPed=Math.round(60*(day?1:.3)*dens*(m.act[zi]*2+m.share[zi]));
 const tti=st.tti[zi],o=[];
 const pick=len=>{if(!segs.length)return null;const rd=segs[Math.floor(r()*segs.length)];let s=Math.floor(r()*(rd.pts.length-1)),pts=[rd.pts[s]],acc=0;while(s<rd.pts.length-1&&acc<len){const a=rd.pts[s],b=rd.pts[s+1];acc+=Math.hypot(b[0]-a[0],b[1]-a[1]);pts.push(b);s++}if(pts.length<2)return null;if(r()<.5)pts.reverse();return{d:dOf(pts),len:Math.max(acc,.01)}};
 const sp=speed>0?1:.35;
 for(let k=0;k<nCar;k++){const p=pick(w*.5);if(!p)continue;const pxs=46/tti*sp,dur=p.len/u/pxs;const col=['#4a5560','#a33','#e8e8e8','#2b5d8a','#6b6b6b','#d6b14a'][Math.floor(r()*6)];
  o.push(`<rect x="${(-3.2*u).toFixed(3)}" y="${(-1.6*u).toFixed(3)}" width="${(6.4*u).toFixed(3)}" height="${(3.2*u).toFixed(3)}" rx="${(.9*u).toFixed(3)}" fill="${col}" stroke="#111" stroke-width=".5" class="ns"><animateMotion dur="${dur.toFixed(1)}s" begin="-${(r()*dur).toFixed(1)}s" repeatCount="indefinite" rotate="auto" path="${p.d}"/></rect>`)}
 for(let k=0;k<nBike;k++){const p=pick(w*.3);if(!p)continue;const dur=p.len/u/(16*sp);o.push(`<circle r="${(1.9*u).toFixed(3)}" fill="#2e9e5b" stroke="#fff" stroke-width=".6" class="ns"><animateMotion dur="${dur.toFixed(1)}s" begin="-${(r()*dur).toFixed(1)}s" repeatCount="indefinite" path="${p.d}"/></circle>`)}
 for(let k=0;k<nPed;k++){const p=pick(w*.08);if(!p)continue;const dur=p.len/u/(5*sp);const off=(r()-.5)*5*u;o.push(`<g transform="translate(${off.toFixed(3)} ${off.toFixed(3)})"><circle r="${(1.6*u).toFixed(3)}" fill="${r()<.5?'#c0392b':'#2c3e50'}" stroke="var(--land)" stroke-width=".5" class="ns"><animateMotion dur="${dur.toFixed(1)}s" begin="-${(r()*dur).toFixed(1)}s" repeatCount="indefinite" keyPoints="0;1;0" keyTimes="0;.5;1" calcMode="linear" path="${p.d}"/></circle></g>`)}
 // trains and streetcars running on the real tracks
 {const tv=OSM.trk.filter(t=>!t.f&&inBB(t.bb,viewBB(0))).slice(0,40);
  for(const t of tv){let L=0;for(let i=1;i<t.pts.length;i++)L+=Math.hypot(t.pts[i][0]-t.pts[i-1][0],t.pts[i][1]-t.pts[i-1][1]);const n=Math.min(3,Math.max(1,Math.round(L/(w*.4))));const pxs=(t.t===3?22:t.t===0?60:45)*sp,dur=L/u/pxs;const ln=(t.t===0?16:t.t===3?9:12)*u;
   for(let j=0;j<n;j++)o.push(`<rect x="${(-ln/2).toFixed(3)}" y="${(-1.9*u).toFixed(3)}" width="${ln.toFixed(3)}" height="${(3.8*u).toFixed(3)}" rx="${(1.2*u).toFixed(3)}" fill="${TRKC[t.c]}" stroke="#fff" stroke-width="1" class="ns"><animateMotion dur="${dur.toFixed(1)}s" begin="-${(dur*j/n+r()*3).toFixed(1)}s" repeatCount="indefinite" rotate="auto" keyPoints="0;1;0" keyTimes="0;.5;1" calcMode="linear" path="${t.d}"/></rect>`)}}
 // riders walking to and from stations, with platform crowds
 const vv=viewBB(0),tp=clamp((TRP[h]||3)/10,.1,1)*Math.min(1.6,st.crowd||1);let ns=0;
 for(const q of OSM.stn){if(ns>=40||q.f||q.x<vv[0]||q.x>vv[2]||q.y<vv[1]||q.y>vv[3])continue;if(q.t===3&&w>60)continue;ns++;
  const big=q.t===3?.4:1,ring=(4+10*tp*big)*u;
  o.push(`<circle cx="${q.x}" cy="${q.y}" r="${ring.toFixed(3)}" fill="#1f6fb2" fill-opacity="${(.08+.18*tp).toFixed(2)}" stroke="none"><title>${esc(q.n)}: ${tp>.7?'packed platforms':tp>.4?'busy':'quiet'}</title></circle>`);
  const k=Math.round((2+8*tp)*big*(m.share[zi]*3+.4));
  for(let j=0;j<k;j++){const ang=r()*Math.PI*2,dist=(14+r()*26)*u,x0=q.x+Math.cos(ang)*dist,y0=q.y+Math.sin(ang)*dist,inb=r()<.5;const d=inb?`M${x0.toFixed(3)} ${y0.toFixed(3)}L${q.x} ${q.y}`:`M${q.x} ${q.y}L${x0.toFixed(3)} ${y0.toFixed(3)}`;const dur=(dist/u/(5*sp)).toFixed(1);
   o.push(`<circle r="${(1.1*u).toFixed(3)}" fill="${inb?'#1f6fb2':'#2c3e50'}" stroke="var(--land)" stroke-width=".5" class="ns"><animateMotion dur="${dur}s" begin="-${(r()*dur).toFixed(1)}s" repeatCount="indefinite" path="${d}"/></circle>`)}}
 g.innerHTML=o.join('');
}
function nearestXY(x,y){let b=0,bd=1e9;ZD.forEach((z,i)=>{const [zx,zy]=P(z.lo,z.la),d=Math.hypot(zx-x,zy-y);if(d<bd){bd=d;b=i}});return b}
function scaleBar(){const el=$('#scale');if(!el)return;const u=unitsPerPx(),kmpx=u*KM_PER_UNIT;const nice=[.05,.1,.2,.5,1,2,5,10,20,50,100];let L=nice[0];for(const n of nice)if(n/kmpx<=130)L=n;el.innerHTML=`<i style="width:${Math.round(L/kmpx)}px"></i>${L<1?Math.round(L*1000)+' m':L+' km'}`}
let drawT=0,staticT=0;
function scheduleDraw(){clearTimeout(drawT);drawT=setTimeout(()=>{drawStatic();drawMap()},60)}
function scheduleStatic(){clearTimeout(staticT);staticT=setTimeout(()=>{drawStatic();drawMap()},140)}
/* ribbon cutting, toasts, photo mode */
function toast(html,cls){const t=document.createElement('div');t.className='toast '+(cls||'');t.innerHTML=html;$('#toasts').appendChild(t);setTimeout(()=>t.classList.add('out'),4200);setTimeout(()=>t.remove(),5000)}
function ribbon(names){
 const box=$('#mapbox');const c=document.createElement('div');c.className='confetti';
 const cols=['#da251d','#f8c300','#00923f','#1f6fb2','#f37021','#fff'];
 for(let i=0;i<70;i++){const s=document.createElement('i');s.style.left=(Math.random()*100)+'%';s.style.background=cols[i%cols.length];s.style.animationDelay=(Math.random()*.8)+'s';s.style.animationDuration=(1.8+Math.random()*1.6)+'s';s.style.transform=`rotate(${Math.random()*360}deg)`;c.appendChild(s)}
 box.appendChild(c);setTimeout(()=>c.remove(),4200);
 toast(`<b>Ribbon cutting</b>${names.map(n=>esc(n)).join('<br>')} is now open.`,'big');
}
function photoMode(on){document.body.classList.toggle('photo',on);$('#photoCap').innerHTML=on?`<b>${st.year}</b> · ${esc(dateOf(st.clock.day,st.year))}, ${hourTxt(st.clock.hour)}<br>${(st.hist[st.hist.length-1].pop).toFixed(1)}M people · ${Math.round(st.hist[st.hist.length-1].share*100)}% transit · ${esc(PROV_PARTIES[st.prov.party].name)} Ontario`:'';setTimeout(()=>{scheduleDraw()},50)}
/* sky: time of day, season and weather tint over the map */
function skyFx(){
 const el=$('#sky');if(!el||!st)return;const h=st.clock.hour,mo=new Date(st.year,0,1+st.clock.day).getMonth();
 const sunrise=mo<2||mo>9?7.6:mo<4||mo>7?6.6:5.7,sunset=mo<2||mo>9?17:mo<4||mo>7?19:20.8;
 let dark=h<sunrise-1||h>sunset+1?1:h<sunrise?(sunrise-h):h>sunset?(h-sunset):0;dark=clamp(dark,0,1);
 const t=today();const wx=t.wx;
 el.style.background=`rgba(30,45,95,${(dark*.2).toFixed(2)})`;
 el.className='sky'+(wx==='snow'||(wx==='frz')?' snow':wx==='rain'||wx==='flood'?' rain':wx==='heat'?' heat':'')+((mo<2||mo===11)&&!wx?' winter':'');
}

/* ============ federal policy levers ============ */
const FED_POL={LIB:{hcond:.5,carbon:0,evm:.5,cib:1,imm:1},CPC:{hcond:.8,carbon:0,evm:0,cib:0,imm:.75},NDP:{hcond:.3,carbon:0,evm:1,cib:1,imm:1.05}};
function fedApply(party){Object.assign(st.fed,FED_POL[party])}
function compliance(){if(st.sandbox)return 1;const sh=cityShares();return CITIES.reduce((a,c,ci)=>a+sh[ci].p*(st.city[ci].upzone?1:1-(st.fed.hcond||0)*.6),0)}

/* ============ global economy (background) ============ */
const EXPO={tey:.15,ny:.2,sc:.25,et:.25,mi:.45,br:.5,va:.45,mk:.35,rh:.3,du:.55,ha:.35,hm:.55,pb:.3,ba:.35,gu:.5,ni:.4,kw:.5};
function globalYear(y){
 const g=st.glob,r=R(st.seed,'glob',y);
 g.us=clamp(g.us+(1-g.us)*.35+(r()-.5)*.04,.85,1.15);
 g.oil=clamp(g.oil+(1-g.oil)*.3+(r()-.5)*.18,.6,2.2);
 g.rate=clamp(g.rate+(.0275-g.rate)*.25+(r()-.5)*.008,.01,.09);
 g.cad=clamp(g.cad+(.75-g.cad)*.2+(r()-.5)*.03,.62,.92);
 g.mat=clamp(g.mat+(1-g.mat)*.2+(r()-.5)*.04,.85,1.5);
 g.tariff=clamp(g.tariff+(.05-g.tariff)*.08,0,.4);
 for(const e of st.gev.filter(e=>e.y===y)){switch(e.t){
  case 'tariffUp':g.tariff=clamp(g.tariff+.1,0,.4);g.us-=.03;news('Washington raises tariffs on Canadian goods. Factories in Brampton, Oshawa, Hamilton and Windsor-bound supply chains feel it first.');break;
  case 'tariffDn':g.tariff=Math.max(0,g.tariff-.12);g.us+=.02;news('A new Canada–US trade deal cuts tariffs. Exporters across the 905 breathe again.');break;
  case 'rateUp':g.rate=Math.min(.09,g.rate+.02);news(`The Bank of Canada hikes rates to ${(g.rate*100).toFixed(2)}% to fight inflation. Borrowing and mortgages get pricier.`);break;
  case 'rateDn':g.rate=Math.max(.01,g.rate-.015);news(`The Bank of Canada cuts rates to ${(g.rate*100).toFixed(2)}%. Housing starts pick up.`);break;
  case 'boom':g.us=Math.min(1.15,g.us+.06);news('A global tech and trade boom lifts demand for everything the region makes.');break;
  case 'supply':g.mat=Math.min(1.5,g.mat+.15);news('Global supply chains snarl again. Steel, cement and tunnel-boring parts cost more.');break;
 }}
 if(st.fx.oil>0)g.oil=Math.max(g.oil,1.5);if(st.fx.rec>0)g.us=Math.min(g.us,.93);
}

/* ============ immigration, culture and voter priorities ============ */
const HUB={tey:.9,ny:1.2,sc:1.5,et:.8,mi:1.4,br:1.7,va:1,mk:1.4,rh:1.1,du:.6,ha:.6,hm:.8,pb:.35,ba:.45,gu:.6,ni:.45,kw:.9};
function initSocial(){st.z.forEach((z,i)=>{z.newc=z.pop*clamp(.13*HUB[ZD[i].id],.03,.25);z.culture=.3+2*z.newc/z.pop;z.prod=1});st.nf0=st.z.map(z=>z.newc/z.pop);st.cul0=st.z.map(z=>z.culture)}
function immW(m){return st.z.map((z,i)=>HUB[ZD[i].id]*Math.max(.02,intCap(i)-z.intPop+z.green*.003)/Math.max(.5,homePrice(i)/ZD[i].price)*Math.sqrt(m.acc[i]/st.base.acc[i]))}
function rebaseSocial(m){const w=immW(m),W=w.reduce((a,b)=>a+b,0);st.z.forEach((z,i)=>{z.newc=Math.min(z.pop*.3,1.15*w[i]/W);z.culture=.3+2*z.newc/z.pop});st.nf0=st.z.map(z=>z.newc/z.pop);st.cul0=st.z.map(z=>z.culture)}
function immigration(m,net){
 const fx=st.fx,eI=st.eIdx||1;
 const flow=.115*(st.fed.imm||1)*(fx.imm>0?1+.3*fx.immSign:1)*(st.demo?.6:1)*clamp(1+(eI-1)*1.5,.6,1.4);
 st.immFlow=flow;
 const w=immW(m);const W=w.reduce((a,b)=>a+b,0);
 st.z.forEach((z,i)=>{z.newc=z.newc*.9+flow*w[i]/W;const nf=z.newc/z.pop;z.culture=z.culture*.93+.07*(.3+2*nf+.25*Math.tanh(net.RT[i]/30))});
 if(R(st.seed,'cul',st.year)()<.35){const i=st.z.map((z,i)=>[z.culture-st.cul0[i],i]).sort((a,b)=>b[0]-a[0])[Math.floor(R(st.seed,'cul2',st.year)()*3)][1];
  const opts=['a new night market draws crowds every summer weekend','a food district of family restaurants turns a strip-mall stretch into a destination','a community festival now fills the streets every August','new community centres, places of worship and sports leagues open','a cricket and soccer complex hosts regional finals','small businesses fill empty storefronts along the main street'];
  news(`In ${ZD[i].name}, ${opts[Math.floor(R(st.seed,'cul3',st.year)()*opts.length)]}. Evening and weekend trips rise.`)}
}
function voters(ci){
 const zs=CITIES[ci].zones.map(id=>ZI[id]),m=st.last.m;let p=0,nf=0,pr=0,sh=0,car=0;
 zs.forEach(i=>{const w=st.z[i].pop;p+=w;nf+=w*st.z[i].newc/st.z[i].pop;pr+=w*homePrice(i)/ZD[i].price;sh+=w*m.share[i];car+=w*(1-m.share[i]-m.act[i])});
 nf/=p;pr/=p;sh/=p;car/=p;const age=(st.year-2026)/100*.3;const cost=st.hh?st.hh.avg.total/15000-1:0;
 const v={housing:.25+1.5*nf+.6*Math.max(0,pr-1),transit:.2+nf+sh,cost:.25+.5*Math.max(0,cost)+.5*nf,roads:.2+.6*car+age};const t=sum(v);for(const k in v)v[k]/=t;return v;
}

/* ============ regional economy ============ */
const GDP0=650;
// sector mix by area: offices & commerce, industry & logistics, farming (share of local GDP, 2026)
const SEC={tey:[.93,.07,0],ny:[.82,.18,0],sc:[.7,.3,0],et:[.65,.35,0],mi:[.62,.38,0],br:[.45,.53,.02],va:[.48,.5,.02],mk:[.72,.26,.02],rh:[.75,.2,.05],du:[.55,.38,.07],ha:[.66,.3,.04],hm:[.55,.42,.03],pb:[.62,.28,.1],ba:[.6,.3,.1],gu:[.55,.38,.07],ni:[.55,.3,.15],kw:[.6,.36,.04]};
function economy(m){
 const g=st.glob,y=st.year;let J=0,JP=0;
 st.z.forEach((z,i)=>{const agg=Math.pow(m.lab[i]/st.base.lab[i],.06),cong=1-.05*Math.max(0,st.tti[i]-ZD[i].tti),cul=1+.08*(z.culture-st.cul0[i]);
  const trade=1+EXPO[ZD[i].id]*((g.us-1)*.7-(g.tariff-.1)*.9+(.74-g.cad)*.4)+((ZD[i].id==='ni'||ZD[i].id==='tey')?(.75-g.cad)*.25:0);
  const cyc=(st.fx.rec>0?.97:1)*(1-(g.oil-1)*.03)*(st.shareShock<-1?.97:1);
  z.prod=(z.prod||1)*.6+agg*cong*cul*trade*cyc*v3prod(i)*.4;J+=z.jobs;JP+=z.jobs*z.prod});
 st.eIdx=JP/J;st.cityE=CITIES.map(c=>{let a=0,b=0;c.zones.forEach(id=>{const z=st.z[ZI[id]];a+=z.jobs*z.prod;b+=z.jobs});return a/b});
 const tr=Math.pow(1.009,y-2026);st.gdpZ=st.z.map(z=>GDP0*z.jobs/st.base.jobs*z.prod*tr);st.gdp=sum(st.gdpZ);
 // sectors: offices want workers who can reach them (transit), industry wants free-flowing highways and open trade, farms need farmland
 const farmLeft=clamp(1-st.farmland/1800-(st.greenbelt||0)/3000,.3,1),heat=1-.002*Math.max(0,y-2040)*(st.fed&&st.fed.carbon>50?.5:1);
 st.sec=st.z.map((z,i)=>{const sh=SEC[ZD[i].id],g=st.gdpZ[i];const off=sh[0]*Math.pow(st.last?st.last.m.lab[i]/st.base.lab[i]:1,.05)*(i===0?1/Math.max(1,st.crowd)**.5:1);const ind=sh[1]*(1-.08*Math.max(0,st.tti[i]-ZD[i].tti))*(1+EXPO[ZD[i].id]*(st.glob.us-1)*.5);const farm=sh[2]*farmLeft*heat;const t=off+ind+farm;return[g*off/t,g*ind/t,g*farm/t]});
 st.secT=[0,1,2].map(k=>st.sec.reduce((a,v)=>a+v[k],0));
}

/* ============ residents: a sample of people with habits and quirks ============ */
const FN=['Priya','Daniel','Mei','Omar','Sofia','Kwame','Liam','Fatima','Raj','Chloe','Diego','Aisha','Noah','Yuki','Marco','Grace','Hassan','Olivia','Arjun','Zoe','Tariq','Emma','Jin','Amara','Lucas','Leila','Ethan','Nadia','Mateo','Hana','Samuel','Ava','Kofi','Isabella','Wei','Elena','Ibrahim','Maya','Andre','Sara','Tomás','Ji-woo','Ravi','Hannah','Malik','Lucia','Owen','Anjali','Gabriel','Ming','Yasmin','Jacob','Adaeze','Nikhil','Rosa','Kenji','Bianca','Farah','Connor','Thanh','Bogdan','Ines','Callum','Dev','Marisol','Pierre','Naomi','Sunil','Ayaan','Helen'];
const LN=['P.','K.','M.','S.','T.','R.','D.','L.','A.','B.','C.','G.','H.','N.','O.','W.'];
const MODEN={car:'drives',transit:'takes transit',walk:'walks',bike:'cycles',wfh:'works from home',none:'retired'};
function zname(i){return ZD[i].name.split(',')[0]}
function pickW(r,ws){const t=ws.reduce((a,b)=>a+b,0);let x=r()*t;for(let i=0;i<ws.length;i++){x-=ws[i];if(x<=0)return i}return ws.length-1}
function newAgent(r,opt){
 const h=opt&&opt.h!=null?opt.h:pickW(r,st.z.map(z=>z.pop));const age=opt&&opt.age?opt.age:20+Math.floor(r()*58);
 const w=age>=67&&r()<.85?null:pickW(r,st.z.map((z,j)=>z.jobs*Math.exp(-DIST[h][j]/14)*(h===j?2:1)));
 const a={id:st.agN++,n:FN[Math.floor(r()*FN.length)]+' '+LN[Math.floor(r()*LN.length)],age,h,w,kids:age>28&&age<55&&r()<.45,t:{car:r(),green:r(),thrift:r(),habit:.3+r()*.7,odd:r()},bad:{car:0,transit:0},mode:'car',cars:0,log:[],since:st.year,newc:!!(opt&&opt.newc),bk0:st.z[h].bike,ev:false};
 a.mode=w==null?'none':agentChoose(a,true);a.cars=a.mode==='car'?(a.kids?2:1):(a.t.car>.6?1:0);return a;
}
function initAgents(){st.agN=0;const r=R(st.seed,'agents');st.agents=[];for(let k=0;k<260;k++)st.agents.push(newAgent(r))}
function agentTimes(a){const m=st.last.m;if(a.w==null)return null;const i=a.h,j=a.w;const ct=m.ct?m.ct[i][j]:40,tt=m.tt?m.tt[i][j]:55,d=i===j?ZD[i].intra*.6:DIST[i][j];return{ct,tt,d}}
function agentChoose(a,init){
 const T=agentTimes(a);if(!T)return'none';if(a.mode==='wfh'&&!init)return'wfh';
 const m=st.last.m,i=a.h,j=a.w,sp=m.sp?m.sp[i][j]:.2,ac=m.ac?m.ac[i][j]:.05;
 if(!a.e){const rr=R(st.seed,"eps",a.id),g=()=>-Math.log(-Math.log(Math.min(.999,Math.max(.001,rr()))));a.e={car:g(),transit:g(),walk:g(),bike:g()}}
 const wf=T.d<2.5?.75:T.d<5?.45:.1,bk=Math.tanh((st.z[i].bike-a.bk0)/250)*.6;
 const U={car:Math.log(Math.max(1e-4,(1-sp)*(1-ac)))+(a.t.car-.5)*1.4+(a.kids?.4:0)-a.bad.car*.8+(a.cars>0?.25:-.35)+a.e.car,
  transit:Math.log(Math.max(1e-4,sp*(1-ac)))+(a.t.green-.5)*.7-a.bad.transit*.9+(a.newc?.35:0)+a.e.transit,
  walk:Math.log(Math.max(1e-5,ac*wf))+(a.t.green-.5)*.4+a.e.walk,
  bike:Math.log(Math.max(1e-5,ac*(1-wf)))+(a.t.green-.5)*.6+bk-(a.age>62?.8:0)+a.e.bike};
 let best='car',bu=-1e9;for(const k in U)if(U[k]>bu){bu=U[k];best=k}
 if(!init&&U[a.mode]!==undefined&&U[a.mode]>bu-a.t.habit*.8)return a.mode;
 return best;
}
function say(a,txt,big){a.log.unshift({y:st.year,txt});if(a.log.length>6)a.log.length=6;st.stories.push({a:a.id,n:a.n,age:a.age,z:zname(a.h),txt,big:!!big})}
function agentsYear(){
 const r=R(st.seed,'agy',st.year),m=st.last.m;st.stories=[];
 const opened=(st.justOpened||[]).map(id=>({id,l:LINE_BY_PROJ[id]})).filter(o=>o.l&&o.l.zs);
 const strike=st.news.slice(0,30).some(n=>n.y===st.year&&/strike/.test(n.txt));
 for(const a of st.agents){
  a.age++;a.bad.car=Math.max(0,a.bad.car-1);a.bad.transit=Math.max(0,a.bad.transit-1);
  const T=agentTimes(a),tti=st.tti[a.h],x=r();let ev=false;
  const old=a.mode;
  if(a.w!=null&&a.age>=65&&x<.25){a.w=null;a.mode='none';if(a.cars>1)a.cars=1;say(a,'Retired! Sold the second car and got a seniors\' Presto card.');continue}
  if(a.mode==='transit'&&(st.crowd>1.05||strike)&&x<.07){a.bad.transit=3;if(a.cars===0)a.cars=1;a.mode='car';say(a,strike?'The strike was the last straw. Bought a used Corolla.':`Stuck between stations for 40 minutes, again. I bought a car. ${a.t.odd>.7?'I named it "Never Again".':''}`,true);ev=true}
  else if(a.mode==='car'&&tti>1.45&&x<.06){a.bad.car=3;a.mode='transit';say(a,`I spent ${Math.round(T.ct*2*230/60)} hours in traffic last year. I take the train now and read books.`,true);ev=true}
  else if(a.mode!=='bike'&&T&&T.d<12&&st.z[a.h].bike>a.bk0+150&&a.age<58&&x<.06){a.mode='bike';a.bk0=st.z[a.h].bike;say(a,'The new bike lane on my street changed everything. The e-bike paid for itself in a year.',true);ev=true}
  else if(!a.kids&&a.age>=26&&a.age<=40&&x<.07){a.kids=true;if(a.t.car>.3&&a.cars===0){a.cars=1;if(a.mode!=='wfh'&&a.mode!=='none')a.mode='car'}say(a,a.cars?'Daycare drop-off, groceries, hockey practice... we got a minivan.':'New baby! We\'re figuring out the stroller on the streetcar.');ev=true}
  else if(a.t.thrift>.6&&a.age<70&&homePrice(a.h)>ZD[a.h].price*1.2&&x<.06&&st.z.some((z,i)=>homePrice(i)<homePrice(a.h)*.85)){const opts=st.z.map((z,i)=>[homePrice(i),i]).filter(p=>p[0]<homePrice(a.h)*.85).sort((p,q)=>p[0]-q[0]);const cheap=opts[Math.floor(r()*Math.min(3,opts.length))][1];const from=zname(a.h),rural=ZD[cheap].pop<ZD[a.h].pop;a.h=cheap;a.mode=agentChoose(a,true);say(a,rural?`We sold our place in ${from} and moved to ${zname(cheap)}. Longer commute, but a real backyard.`:`Prices in ${from} got silly. We found a cheaper place in ${zname(cheap)}.`,true);ev=true}
  else if(T&&a.mode!=='wfh'&&Math.min(T.ct,T.tt)>60&&x<.08){const from=zname(a.h);a.h=a.w;a.mode=agentChoose(a,true);say(a,`Moved from ${from} to be near work in ${zname(a.w)}. Got ten hours a week of my life back.`);ev=true}
  else if(a.mode==='car'&&x<.004*st.hist[st.hist.length-1].deaths/200){if(a.t.car<.5){a.cars=0;a.mode=agentChoose(a,true);say(a,'After the crash I sold the car. Turns out I don\'t miss it.',true)}else say(a,'Rear-ended on the 401. Insurance went up again.');ev=true}
  else if(a.w!=null&&a.mode!=='wfh'&&st.remote<1&&x<.04){a.mode='wfh';say(a,'My office is my kitchen table now. I go in on Tuesdays.');ev=true}
  else if(a.mode==='wfh'&&st.remote>=1&&x<.12){a.mode=agentChoose({...a,mode:'car'},true);say(a,'Back to the office five days a week. I miss my sweatpants.');ev=true}
  if(!ev){const o=opened.find(o=>!o.told&&(o.l.zs.includes(a.h)||(a.w!=null&&o.l.zs.includes(a.w))));if(o&&r()<.4){o.told=1;a.mode=a.w!=null?'transit':a.mode;a.bad.transit=0;say(a,`Rode the ${PI[o.id].name} on opening day with my grandma. She cried. ${a.w!=null?'It\'s my commute now.':''}`,true);ev=true}}
  if(!ev&&a.mode==='walk'&&a.h<2&&r()<.03){say(a,'Got a jaywalking ticket crossing Spadina. The light takes forever.');ev=true}
  if(!ev&&a.mode==='car'&&!a.ev&&r()<evShare(st.year)*.12){a.ev=true;say(a,'Bought an EV. Charging for $8 a week feels illegal.');ev=true}
  if(!ev&&a.t.odd>.9&&r()<.05){const q=['commute by canoe on the Humber every summer','rollerblade the Martin Goodman Trail to work, even in October','drive to the subway, then ride it exactly one stop','ride the 501 Queen end to end on Sundays, just for fun','walk 12 km to work to train for the Toronto Marathon','take the UP Express "for the Wi-Fi" though they live nowhere near it','still drive even with a station next door: "it\'s my thinking time"'];say(a,'Neighbours say they '+q[Math.floor(r()*q.length)]+'.');ev=true}
  if(!ev&&a.t.car>.85&&st.z[a.h].bike>a.bk0+250&&r()<.08){a.bk0=st.z[a.h].bike;say(a,'Spoke at council against the new bike lane. Lost. Honestly, traffic isn\'t worse.');ev=true}
  if(!ev&&a.w!=null){const nm=agentChoose(a);if(nm!==a.mode){a.mode=nm;if(nm==='car'&&a.cars===0)a.cars=1}}
  if(a.mode!==old&&a.mode!=='car'&&a.cars>1&&a.t.thrift>.5)a.cars--;
 }
 // ageing out and newcomers
 st.agents=st.agents.filter(a=>!(a.age>80&&r()<.3));
 {let work=st.agents.filter(a=>a.age<65).length;while(work/st.agents.length<.74&&st.agents.length>50){const k=st.agents.reduce((b,a,ix)=>a.age>st.agents[b].age?ix:b,0);st.agents.splice(k,1);st.agents.push(newAgent(r,{age:20+Math.floor(r()*12)}));work++}}
 const nNew=Math.round(260*(st.immFlow||.1)/totals().pop*1.6+(260-st.agents.length)*.5);
 for(let k=0;k<nNew;k++){const a=newAgent(r,{newc:r()<.7,age:22+Math.floor(r()*18)});st.agents.push(a);if(a.newc&&k<2){const tr=a.mode==='transit'||a.mode==='walk';say(a,`Landed at Pearson in March. ${tr?'Took the UP Express and two buses to my cousin\'s place':'Moved in with family'} in ${zname(a.h)}. ${tr?'I know the bus map by heart now.':'Already looking for my own place.'}`,true)}}
 while(st.agents.length>300)st.agents.shift();
 // citizen voices
 const big=st.stories.filter(s=>s.big),pool=big.length>=3?big:st.stories;
 for(let k=0;k<Math.min(3,pool.length);k++){const s=pool[Math.floor(r()*pool.length)];if(s.used)continue;s.used=1;news(`“${s.txt}” · ${s.n}, ${s.age}, ${s.z}`)}
}
function agentMix(){const c={car:0,transit:0,walk:0,bike:0,wfh:0};let n=0;for(const a of st.agents){if(a.mode==='none')continue;c[a.mode]++;n++}for(const k in c)c[k]=n?c[k]/n:0;return c}

/* ============ Toronto moments ============ */
const MOMENTS=[
 ['A raccoon chews through a signal cable at Bloor-Yonge. Line 1 shuts for two hours and the raccoon becomes a local celebrity.',-.5,0],
 ['A gaggle of Canada geese marches across a Gardiner on-ramp at rush hour. Traffic stops and the video goes viral.',0,0],
 ['The Leafs make a deep playoff run. Bars, Union Station and GO trains are packed every game night.',1,.05],
 ['The Blue Jays reach the World Series. Fifty thousand fans ride the subway to every home game.',1.5,.05],
 ['A "snowmageddon" dumps 50 cm overnight. Schools close and the jokes about calling in the army are back.',-1,-.05],
 ['The Don Valley Parkway floods again. Someone paddles a kayak past the stranded cars.',-1,0],
 ['A TTC operator who sings every stop on the 504 King becomes a national sensation.',1,.02],
 ['A film crew turns downtown into New York City for the 400th time. Six streets close for a week.',-.3,0],
 ['A coyote is filmed trotting across the Bloor Viaduct at dawn.',0,0],
 ['Pigeons build a nest inside a Presto machine at Kipling station.',0,0],
 ['Oktoberfest packs the ION trains in Kitchener-Waterloo for nine days straight.',.3,.02],
 ['A long weekend and the Niagara Falls fireworks jam the QEW for six hours.',-.5,0],
 ['Hamilton\'s escarpment stairs challenge goes viral; thousands climb them every weekend.',.3,0],
 ['A beaver dam floods a side road in Barrie. The beaver wins.',0,0],
 ['A record heat day buckles a streetcar track on Queen Street.',-.5,-.02],
 ['The CNE breaks its attendance record. Exhibition GO station has lines out the door.',.5,.03],
 ['A resident builds park stairs for a few hundred dollars after the city quotes tens of thousands. Council promises to review costs.',.2,0],
 ['Peterborough\'s Lift Lock hosts a summer festival that brings in day-trippers from across the region.',.2,0],
 ['A burst of ice on the Leslie Street Spit draws photographers at sunrise; traffic on Lake Shore crawls.',0,0],
 ['A pothole on the Allen Road is so deep someone plants a tree in it. It gets its own social media account.',-.3,0]
];
function moments(y){const r=R(st.seed,'mom',y);const n=r()<.5?1:2;for(let k=0;k<n;k++){const mo=MOMENTS[Math.floor(r()*MOMENTS.length)];news('Toronto moment: '+mo[0]);st.buzz+=mo[1]*.5;st.shareShock+=mo[2]}}

/* ============ achievements ============ */
const ACH=[
 ['shovel','First shovel','Start a project yourself',()=>Object.values(st.proj).some(s=>s.by==='you')],
 ['ribbon5','Ribbon cutter','Open 5 projects',()=>Object.values(st.proj).filter(s=>s.opened).length>=5],
 ['ontime','On time for once','Open a project on or before its official date',()=>Object.values(st.proj).some(s=>s.official&&s.opened&&s.opened<=s.official)],
 ['ol','Ontario Line rider','The Ontario Line opens',()=>st.proj.c_ol.status==='open'],
 ['alto','High-speed','Alto reaches Toronto',()=>st.proj.f_alto2.status==='open'],
 ['share30','Transit town','Transit share reaches 30%',h=>h.share>=.3],
 ['grid','Gridlock','Rush-hour delay hits +60%',h=>h.tti>=1.6],
 ['bike','Bike city','Add 1,000 km of bike lanes',h=>h.bikeKm-st.hist[0].bikeKm>=1000],
 ['co2','Clean air','Transport CO₂ under 5 Mt',h=>h.co2<5],
 ['debt0','Debt-free','No authority debt after 2040',h=>h.y>2040&&h.debt<.01],
 ['m15','15 million','Population reaches 15 million',h=>h.pop>=15],
 ['shrink','Shrinking','Population falls in a year',h=>st.hist.length>1&&h.pop<st.hist[st.hist.length-2].pop],
 ['toll','Toll pioneer','Charge a road toll or cordon fee',()=>(st.pol.toll>0&&!st.prov.bans.toll)||(st.pol.cordon>0&&!st.prov.bans.cordon)],
 ['loved','Beloved','Approval above 75%',h=>h.appr>75],
 ['hated','Everyone\'s a critic','Approval below 25%',h=>h.appr<25],
 ['boom','Boomtown','GDP per person up 50%',h=>h.gdpPC&&st.hist[0].gdpPC&&h.gdpPC>=st.hist[0].gdpPC*1.5],
 ['century','Century','Play to 2126',h=>h.y>=2126]
];
function checkAch(){const h=st.hist[st.hist.length-1];st.ach=st.ach||{};for(const [id,name,desc,f] of ACH){if(st.ach[id])continue;let ok=false;try{ok=f(h)}catch(e){}if(ok){st.ach[id]=st.year;st.toasts=(st.toasts||[]).concat({k:'ach',t:name,d:desc});news(`Achievement unlocked: ${name} (${desc.toLowerCase()}).`)}}}

/* ============ scenarios and what-if starts ============ */
const SCN={
 free:{label:'Free play',desc:'No goal. See where your choices lead.'},
 netzero:{label:'Clean air by 2050',desc:'Get transport CO₂ under 4 Mt a year by 2050.',by:2050,test:h=>h.co2<4,prog:h=>clamp((st.hist[0].co2-h.co2)/(st.hist[0].co2-4),0,1)},
 afford:{label:'Affordable getting around',desc:'Average household transport cost under $13,000 by 2060.',by:2060,test:h=>h.hhCost<13000,prog:h=>clamp((st.hist[0].hhCost-h.hhCost)/(st.hist[0].hhCost-13000),0,1)},
 carfree:{label:'Car-light Toronto',desc:'Over 55% of trips in the City of Toronto by transit, foot or bike by 2076.',by:2076,test:()=>torontoGreen()>=.55,prog:()=>clamp((torontoGreen()-.3)/.25,0,1)},
 boom:{label:'Golden Horseshoe boom',desc:'17 million people by 2076 with average homes under $1.3M.',by:2076,test:h=>h.pop>=17&&h.homePrice<1.3,prog:h=>clamp((h.pop-st.hist[0].pop)/(17-st.hist[0].pop),0,1)*(h.homePrice<1.3?1:.5)},
 frugal:{label:'Frugal chair',desc:'Keep debt under $25B every year, and by 2076 commutes no longer than today.',by:2076,test:h=>!st.scnFail&&h.avgT<=st.hist[0].avgT,fail:h=>h.debt>25,prog:h=>st.scnFail?0:clamp(1-(h.avgT-st.hist[0].avgT)/5,0,1)}
};
function torontoGreen(){const m=st.last.m,zs=CITIES[0].zones.map(id=>ZI[id]);let p=0,s=0;zs.forEach(i=>{p+=st.z[i].pop;s+=st.z[i].pop*(m.share[i]+m.act[i])});return s/p}
function checkScn(){const S=SCN[st.scn||'free'];if(!S.test||st.scnDone)return;const h=st.hist[st.hist.length-1];
 if(S.fail&&S.fail(h)){st.scnFail=true}
 if(S.test(h)&&!st.scnFail&&h.y<=S.by){st.scnDone='won';news(`Scenario complete: ${S.label}! You did it in ${h.y}.`);st.toasts=(st.toasts||[]).concat({k:'scn',t:'Scenario complete',d:S.label})}
 else if(h.y>=S.by||st.scnFail){st.scnDone='lost';news(`Scenario missed: ${S.label}. The game carries on.`)}}
const WHATIF={
 today:{label:'2026, as it is',desc:'Today\'s real network.'},
 ew95:{label:'1995: Eglinton West subway isn\'t cancelled',desc:'The Eglinton West subway, filled in by Mike Harris in 1995, was finished in the early 2000s.',open:['c_ew']},
 tc07:{label:'2007: Transit City gets built',desc:'The 2007 Transit City LRT plan went ahead: Eglinton East, Sheppard East, Jane and Waterfront West lines are already running.',open:['p_eel','p_sh4e','p_jane','p_wwl']},
 rel85:{label:'1985: the Downtown Relief Line is built',desc:'The Queen Street relief subway planned in the 1980s was built.',open:['p_rel']},
 u407:{label:'1999: Highway 407 stays public',desc:'The 407 was never sold, so tolls stayed low and trucks use it.',flag:'u407'},
 spx:{label:'1971: the expressways get finished',desc:'The Spadina and Scarborough expressways were built after all.',open:['r_spx','r_scx']},
 rer:{label:'2015: GO Regional Express Rail arrives on time',desc:'All-day, two-way 15-minute GO service was delivered by 2025.',open:['c_goex']}
};
function applyWhatIf(k){const W=WHATIF[k];if(!W||k==='today')return;
 for(const id of W.open||[]){const s=st.proj[id];if(!s)continue;openProject(PI[id],2026);s.opened=null;s.official=null;s.hist=true}
 if(W.flag==='u407')st.flags.u407=1;
 st.alert=null;st.justOpened=[];st.news=st.news.filter(n=>!/opens/.test(n.txt));news(`What if: ${W.desc}`)}

/* ============ plans need local buy-in: only a majority of cities go along ============ */
function projCity(id){const l=LINE_BY_PROJ[id],h=HW_BY_PROJ[id];const zs=l?l.zs:h?h.seg.map(s=>s[0]):[];if(!zs.length)return -1;const c={};zs.forEach(z=>{const ci=CITY_OF[z];c[ci]=(c[ci]||0)+1});return +Object.entries(c).sort((a,b)=>b[1]-a[1])[0][0]}
function applyPreset(k){
 const p=PRESETS[k];Object.assign(st.pol,p.pol);
 const dir=p.pol.split>=60?'t':p.pol.split<=40?'r':null;
 const hold=new Set();
 if(dir&&!st.sandbox){
  const r=R(st.seed,'buyin',k,st.year);
  const sc=CITIES.map((c,ci)=>{const s=st.city[ci];const v=voters(ci);const fit=dir==='t'?s.lean+v.transit+v.housing*.5-s.nimby*.3:(1-s.lean)+v.roads+v.cost*.5;return[ci,fit+(r()-.5)*.6]}).sort((a,b)=>b[1]-a[1]);
  const nIn=Math.round(CITIES.length*(.62+r()*.2));
  sc.forEach(([ci],idx)=>{const s=st.city[ci];if(idx<nIn){s.lean=clamp(s.lean+(dir==='t'?.15:-.15),.05,.95);if(dir==='t')s.upzone=true;s.roadShare=+clamp(s.roadShare+(dir==='t'?-.2:.2),0,1).toFixed(2)}else{hold.add(ci);s.lean=clamp(s.lean+(dir==='t'?-.05:.05),.05,.95)}});
  const names=[...hold].map(ci=>CITIES[ci].name);
  if(names.length)news(`Not everyone is on board: ${names.join(', ')} ${names.length>1?'refuse':'refuses'} to back the "${p.label}" plan and will keep doing things their own way.`);
  st.holdouts=[...hold];
 }
 let skipped=[];
 for(const id of p.build){if(st.proj[id].status!=='proposed')continue;const ci=projCity(id);if(ci>=0&&hold.has(ci)&&PI[id].by!=='prov'){skipped.push(PI[id].name);continue}startProject(id,'you')}
 if(skipped.length)news(`Held up by local opposition: ${skipped.join(', ')}.`);
 news(`You adopt the "${p.label}" plan.`);recalcPreview();render();
}

/* ============ new panes ============ */
function peoplePane(){
 const mix=agentMix(),m=st.last.m;const reg={transit:popAvg(m.share),act:popAvg(m.act)};
 const feat=st.agents.filter(a=>a.log.length).slice(-14).reverse().concat(st.agents.filter(a=>!a.log.length)).slice(0,12);
 const bar=Object.entries({car:'#d63a2a',transit:'#1f6fb2',walk:'#8a6d3b',bike:'#2e9e5b',wfh:'#7f8c8d'}).map(([k,c])=>`<i style="width:${(mix[k]*100).toFixed(1)}%;background:${c}" title="${MODEN[k]} ${Math.round(mix[k]*100)}%"></i>`).join('');
 const card=a=>{const T=agentTimes(a);const t=T?Math.round(a.mode==='car'?T.ct:a.mode==='transit'?T.tt:a.mode==='walk'?T.d/5*60:a.mode==='bike'?T.d/16*60:0):0;
  const tr=[a.t.car>.75?'loves driving':'',a.t.green>.75?'eco-minded':'',a.t.thrift>.75?'penny-pincher':'',a.t.habit>.85?'creature of habit':'',a.t.odd>.85?'a bit unusual':'',a.newc?'newcomer':'',a.kids?'has kids':''].filter(Boolean);
  return`<div class="agent"><h4><span>${esc(a.n)}, ${a.age}</span><span class="s">${esc(zname(a.h))}${a.w!=null?' → '+esc(zname(a.w)):''}</span></h4><div class="s">${esc(MODEN[a.mode])}${t?` · ${t} min each way`:''} · ${a.cars} car${a.cars===1?'':'s'}${a.ev?' (electric)':''}${tr.length?' · '+esc(tr.join(', ')):''}</div>${a.log.slice(0,3).map(l=>`<q>${l.y}: ${esc(l.txt)}</q>`).join('')}${a.w!=null&&a.mode!=='wfh'?`<div class="daybtns"><button class="btn" data-v3="follow:${a.id}">Follow on map</button></div>`:''}</div>`};
 return`<div class="sec"><h3>The people</h3><p class="note">A sample of ${st.agents.length} residents, each with their own home, job, family and personality. They choose how to get around from the real travel times in the model, but habits, bad experiences, babies, house prices and plain quirkiness push them around. Some drive even with a subway next door.</p>
 <div class="bar" style="height:16px">${bar}</div><div class="split"><span>Car ${Math.round(mix.car*100)}% · Transit ${Math.round(mix.transit*100)}% · Walk ${Math.round(mix.walk*100)}% · Bike ${Math.round(mix.bike*100)}% · Home ${Math.round(mix.wfh*100)}%</span></div><p class="note">The full model for the whole region: ${Math.round(reg.transit*100)}% transit, ${Math.round(reg.act*100)}% walking and cycling.</p></div>
 <div class="sec"><h3>This year</h3><ul class="news">${(st.stories||[]).slice(0,10).map(s=>`<li><b>${esc(s.n)}</b>${esc(s.txt)}</li>`).join('')||'<li>Quiet year.</li>'}</ul></div>
 <div class="sec"><h3>Meet some residents</h3>${feat.map(card).join('')}</div>
 <div class="sec"><h3>Newcomers, culture and politics</h3><p class="note">About ${Math.round((st.immFlow||.115)*1000)}k newcomers a year settle here under ${esc(FED_PARTIES[st.fed.party].name)} immigration targets. In their first years newcomers ride transit more and own fewer cars. Neighbourhoods where many settle grow new businesses, festivals and evening life, and voters there care more about housing and transit.</p>
 <div class="scroll"><table><thead><tr><th>City</th><th>Housing</th><th>Transit</th><th>Cost of living</th><th>Roads</th></tr></thead><tbody>${CITIES.map((c,ci)=>{const v=voters(ci);const top=Object.entries(v).sort((a,b)=>b[1]-a[1])[0][0];return`<tr><td>${esc(c.name)}</td>${['housing','transit','cost','roads'].map(k=>`<td${k===top?' style="font-weight:700"':''}>${Math.round(v[k]*100)}%</td>`).join('')}</tr>`}).join('')}</tbody></table></div><p class="note">What voters care about most. Bold is the top issue; it steers which way new councils lean.</p></div>`;
}
function economyPane(){
 const g=st.glob,h=st.hist[st.hist.length-1],h0=st.hist[0];
 const arrow=(v,good)=>v>0.001?`<span class="${good?'up':'dn'}">▲</span>`:v<-.001?`<span class="${good?'dn':'up'}">▼</span>`:'';
 return`<div class="sec"><h3>The regional economy</h3><p class="note">Each area's economy grows with how many workers can reach it, shrinks with congestion, and rides the global cycle. Stronger economies pay more property, sales and income tax, so cities and the province have more to spend. Weak ones squeeze budgets.</p>
 <div class="bud"><div>Regional GDP</div><div>${B(st.gdp||GDP0)}/yr</div><div>GDP per person</div><div>$${Math.round((st.gdp||GDP0)/totals().pop*1000).toLocaleString()}</div><div>Economic strength vs trend</div><div>${((st.eIdx||1)*100).toFixed(1)}%</div><div>Effect on tax revenue</div><div>${(((st.eIdx||1)-1)*100).toFixed(1)}%</div></div></div>
 <div class="sec"><h3>What the region makes</h3>${st.secT?`<div class="bar" style="height:16px"><i style="width:${(st.secT[0]/st.gdp*100).toFixed(1)}%;background:#1f6fb2"></i><i style="width:${(st.secT[1]/st.gdp*100).toFixed(1)}%;background:#8a6d3b"></i><i style="width:${(st.secT[2]/st.gdp*100).toFixed(1)}%;background:#2e9e5b"></i></div><div class="bud"><div>Offices, shops and services</div><div>${B(st.secT[0])}/yr</div><div>Industry, warehouses and trucking</div><div>${B(st.secT[1])}/yr</div><div>Farms (Holland Marsh, Niagara fruit and wine, Greenbelt)</div><div>${B(st.secT[2])}/yr</div></div>`:''}<p class="note">Offices and shops grow where transit and roads bring in the most workers, and suffer when downtown trains are packed. Industry and warehouses need moving highways and open US trade. Farms shrink as sprawl paves farmland and as summers get hotter.</p></div>
 <div class="sec"><h3>The world outside</h3><div class="bud">
 <div>US demand for our exports</div><div>${(g.us*100).toFixed(0)}% ${arrow(g.us-1,true)}</div>
 <div>US tariffs on Canadian goods</div><div>${(g.tariff*100).toFixed(0)}%</div>
 <div>Oil price (2026 = 100)</div><div>${(g.oil*100).toFixed(0)} ${arrow(g.oil-1,false)}</div>
 <div>Bank of Canada rate</div><div>${(g.rate*100).toFixed(2)}%</div>
 <div>Canadian dollar</div><div>${(g.cad*100).toFixed(1)}¢ US</div>
 <div>Construction materials (2026 = 100)</div><div>${(g.mat*100).toFixed(0)} ${arrow(g.mat-1,false)}</div></div>
 <p class="note">Tariffs hit factory towns hardest (Oshawa, Brampton, Hamilton, Guelph). Oil prices push people out of cars and speed up EVs. Interest rates set what the authority's debt costs and how fast housing gets built. A cheap dollar helps tourism in Niagara and downtown. Material costs set the price of new projects.</p></div>
 <div class="sec"><h3>By area</h3><div class="scroll"><table><thead><tr><th>Area</th><th>GDP</th><th>Jobs</th><th>Strength</th><th>Newcomers (10 yr)</th></tr></thead><tbody>${ZD.map((z,i)=>`<tr><td>${esc(z.name)}</td><td>${B(st.gdpZ?st.gdpZ[i]:0)}</td><td>${st.z[i].jobs.toFixed(2)}M</td><td class="${(st.z[i].prod||1)<.99?'dn':(st.z[i].prod||1)>1.01?'up':''}">${(((st.z[i].prod||1))*100).toFixed(0)}%</td><td>${Math.round(st.z[i].newc/st.z[i].pop*100)}%</td></tr>`).join('')}</tbody></table></div></div>`;
}
function goalsPane(){
 const S=SCN[st.scn||'free'],h=st.hist[st.hist.length-1];st.ach=st.ach||{};
 return`<div class="sec"><h3>Scenario: ${esc(S.label)}</h3><p class="note">${esc(S.desc)}</p>${S.prog?`<div class="prog" style="height:12px"><i style="width:${Math.round(S.prog(h)*100)}%"></i></div><p class="note">${st.scnDone==='won'?'Complete!':st.scnDone==='lost'||st.scnFail?'Missed this time.':`${Math.round(S.prog(h)*100)}% of the way, deadline ${S.by}.`}</p>`:''}<p class="note">Start: ${esc(WHATIF[st.whatIf||'today'].label)}. Pick a different scenario or a what-if start with New game.</p></div>
 <div class="sec"><h3>Achievements · ${Object.keys(st.ach).length} of ${ACH.length}</h3><div class="achs">${ACH.map(([id,n,d])=>`<div class="ach${st.ach[id]?' on':''}"><b>${esc(n)}</b><span>${esc(d)}${st.ach[id]?` · ${st.ach[id]}`:''}</span></div>`).join('')}</div></div>`;
}
function newGameModal(){
 $('#modal').innerHTML=`<div class="modal"><div class="card"><h2>New game</h2>
 <div class="row"><label for="ngLen">Length</label><select id="ngLen"><option value="2126">100 years (to 2126)</option><option value="2076">50 years (to 2076)</option></select></div>
 <div class="row"><label for="ngScn">Scenario</label><select id="ngScn">${Object.entries(SCN).map(([k,s])=>`<option value="${k}">${esc(s.label)}</option>`).join('')}</select><span class="h" id="ngScnD">${esc(SCN.free.desc)}</span></div>
 <div class="row"><label for="ngWi">Starting point</label><select id="ngWi">${Object.entries(WHATIF).map(([k,s])=>`<option value="${k}">${esc(s.label)}</option>`).join('')}</select><span class="h" id="ngWiD">${esc(WHATIF.today.desc)}</span></div>
 <div class="row"><label for="ngSeed">Seed (same seed = same weather, events and elections)</label><input id="ngSeed" type="number" min="1" max="99999" value="${Math.floor(Math.random()*9999)+1}" style="width:7em"></div>
 <div class="daybtns" style="margin-top:12px"><button class="btn go" id="ngGo" style="background:var(--red);color:#fff;border-color:var(--red)">Start</button><button class="btn" id="ngCancel">Cancel</button></div></div></div>`;
 $('#ngScn').onchange=e=>$('#ngScnD').textContent=SCN[e.target.value].desc;
 $('#ngWi').onchange=e=>$('#ngWiD').textContent=WHATIF[e.target.value].desc;
 $('#ngCancel').onclick=()=>$('#modal').innerHTML='';
 $('#ngGo').onclick=()=>{const o={scn:$('#ngScn').value,wi:$('#ngWi').value};newGame(+$('#ngSeed').value||1,+$('#ngLen').value,o);$('#modal').innerHTML='';tab='plan';render()};
}

/* ================= v3: city systems, regions, visuals ================= */
// --- data ---
const CAMPUS=[ // name, lon, lat, zone, students (thousands, 2026), u=university/c=college
 ['University of Toronto (St. George)',-79.3957,43.6629,'tey',64,'u'],['Toronto Metropolitan University',-79.3788,43.6577,'tey',46,'u'],['OCAD University',-79.3915,43.6530,'tey',5,'u'],['George Brown College',-79.3700,43.6510,'tey',28,'c'],
 ['York University (Keele)',-79.5019,43.7735,'ny',50,'u'],['Seneca Polytechnic (Newnham)',-79.3496,43.7955,'ny',26,'c'],['Humber Polytechnic (North & Lakeshore)',-79.6050,43.7290,'et',30,'c'],['Centennial College (Progress)',-79.2310,43.7850,'sc',22,'c'],['U of T Scarborough',-79.1868,43.7845,'sc',14,'u'],
 ['U of T Mississauga',-79.6625,43.5483,'mi',16,'u'],['Sheridan College (Davis, Brampton)',-79.7380,43.6560,'br',10,'c'],['Sheridan College (Trafalgar, Oakville)',-79.6990,43.4690,'ha',11,'c'],['York University (Markham)',-79.3110,43.8540,'mk',4,'u'],
 ['Ontario Tech & Durham College',-78.8960,43.9450,'du',24,'u'],['McMaster University',-79.9192,43.2609,'hm',37,'u'],['Mohawk College',-79.8870,43.2380,'hm',19,'c'],['Brock University',-79.2470,43.1180,'ni',19,'u'],['Niagara College (Welland)',-79.2240,43.0090,'ni',10,'c'],
 ['University of Waterloo',-80.5449,43.4723,'kw',42,'u'],['Wilfrid Laurier University',-80.5270,43.4740,'kw',19,'u'],['Conestoga College (Doon)',-80.4040,43.3900,'kw',22,'c'],['University of Guelph',-80.2270,43.5300,'gu',30,'u'],
 ['Trent University',-78.2880,44.3570,'pb',13,'u'],['Fleming College',-78.3460,44.3010,'pb',6,'c'],['Georgian College',-79.6640,44.4110,'ba',13,'c']];
const HOSP=[ // name, lon, lat, zone, beds, opens (null = open now)
 ['UHN, SickKids, Mount Sinai & St. Michael\'s',-79.3880,43.6580,'tey',2450,null],['Sunnybrook',-79.3757,43.7220,'ny',1200,null],['North York General',-79.3630,43.7690,'ny',420,null],['Humber River Health',-79.4900,43.7230,'ny',720,null],
 ['Scarborough Health Network',-79.2440,43.7560,'sc',600,null],['St. Joseph\'s & Etobicoke General',-79.5880,43.7300,'et',650,null],['Trillium Health Partners',-79.6070,43.5720,'mi',1150,null],['Brampton Civic',-79.7420,43.7480,'br',680,null],
 ['Cortellucci Vaughan',-79.5280,43.8550,'va',350,null],['Markham Stouffville',-79.2310,43.8830,'mk',300,null],['Mackenzie Richmond Hill & Southlake',-79.4300,43.8790,'rh',920,null],['Lakeridge Health Oshawa',-78.8590,43.9030,'du',650,null],
 ['Joseph Brant & Oakville Trafalgar',-79.7570,43.4570,'ha',790,null],['Hamilton Health Sciences & St. Joe\'s',-79.8650,43.2500,'hm',1500,null],['Royal Victoria Regional (Barrie)',-79.6640,44.4100,'ba',450,null],['Grand River & St. Mary\'s',-80.4740,43.4570,'kw',800,null],
 ['Guelph General',-80.2500,43.5560,'gu',190,null],['Peterborough Regional',-78.3530,44.3010,'pb',500,null],['Niagara Health (St. Catharines)',-79.2700,43.1300,'ni',400,null],
 ['South Niagara Hospital',-79.1050,43.0480,'ni',470,2028],['Peter Gilgan Mississauga Hospital',-79.6060,43.5740,'mi',600,2031],['Peel Memorial expansion',-79.7590,43.6890,'br',250,2030],['New Durham hospital',-78.9400,43.9200,'du',400,2034]];
const JOBSITE=[ // name, lon, lat, zone, thousand jobs, kind
 ['Downtown Financial District',-79.3810,43.6480,'tey',200,'office'],['Pearson Airport & Airport Corporate Centre',-79.6248,43.6777,'mi',70,'airport'],['Vaughan Metropolitan Centre',-79.5270,43.7940,'va',15,'office'],['Markham Hwy 404-7 tech cluster',-79.3370,43.8550,'mk',40,'office'],
 ['Meadowvale & Heartland business parks',-79.7100,43.6050,'mi',60,'office'],['Peel & Halton warehouse belt',-79.7600,43.6500,'br',90,'logistics'],['Stellantis Brampton Assembly',-79.7210,43.7110,'br',3,'auto'],['Honda Alliston',-79.8660,44.1260,'ba',4.2,'auto'],
 ['GM Oshawa',-78.8660,43.8740,'du',3,'auto'],['Toyota Cambridge',-80.3350,43.4100,'kw',8,'auto'],['ArcelorMittal Dofasco & Stelco',-79.7990,43.2600,'hm',8,'steel'],['Niagara Falls tourism district',-79.0750,43.0890,'ni',20,'tourism'],
 ['Port of Hamilton',-79.8270,43.2770,'hm',2,'port'],['Port of Toronto (Port Lands)',-79.3430,43.6420,'tey',1,'port'],['CN MacMillan Yard',-79.5100,43.8130,'va',2,'rail'],['CPKC Vaughan Intermodal',-79.6200,43.7900,'va',1,'rail'],['CN Brampton Intermodal',-79.6800,43.7700,'br',1,'rail']];
const PLANT=[ // id, name, lon, lat (null = off map), type, GW, online, retire
 ['darl','Darlington Nuclear',-78.7190,43.8730,'nuclear',3.5,2026,2085],['pick','Pickering Nuclear (units 5-8)',-79.0660,43.8115,'nuclear',2.06,2026,2065],['bruce','Bruce Nuclear (off map, Lake Huron)',null,null,'nuclear',6.4,2026,2064],
 ['smr','Darlington SMRs (4 × BWRX-300)',-78.7250,43.8770,'nuclear',1.2,2030,2095],['beck','Sir Adam Beck & Ontario hydro',-79.0510,43.1480,'hydro',6.5,2026,2200],['gas','Gas plants (Portlands, Goreway, Halton Hills, York & others)',-79.3330,43.6480,'gas',9,2026,2060],
 ['wind','Wind & solar (dependable share)',null,null,'renew',1.2,2026,2200],['stor','Battery storage',null,null,'storage',0,2026,2200],['imp','Imports (Québec, Manitoba, US)',null,null,'import',1,2026,2200]];
const LM=[ // landmarks: name, lon, lat, glyph
 ['CN Tower',-79.3871,43.6426,'tower'],['Rogers Centre',-79.3891,43.6414,'dome'],['Scotiabank Arena',-79.3791,43.6435,'arena'],['Union Station',-79.3806,43.6453,'station'],['Queen\'s Park',-79.3920,43.6625,'gov'],['Toronto City Hall',-79.3840,43.6534,'gov'],
 ['Casa Loma',-79.4094,43.6780,'castle'],['BMO Field & Exhibition Place',-79.4186,43.6332,'arena'],['Ontario Place',-79.4160,43.6280,'park'],['Billy Bishop Airport',-79.3962,43.6275,'plane'],['Pearson Airport',-79.6248,43.6777,'plane'],
 ['Canada\'s Wonderland',-79.5395,43.8430,'wheel'],['Square One',-79.6420,43.5930,'mall'],['Niagara Falls',-79.0742,43.0799,'falls'],['Peterborough Lift Lock',-78.3010,44.3080,'lock'],['Spirit Catcher, Barrie waterfront',-79.6880,44.3870,'art'],
 ['Hamilton waterfront & Bayfront',-79.8700,43.2730,'park'],['Royal Botanical Gardens',-79.8830,43.2900,'park'],['Toronto Zoo',-79.1856,43.8177,'park'],['Woodbine Racetrack & casino',-79.6080,43.7180,'arena']];
const REG=[
 {id:'peel',name:'Peel Region',zones:['mi','br'],budget:5.8,transit:false,svc:'water and sewer, paramedics, police, social housing, regional roads'},
 {id:'york',name:'York Region',zones:['va','mk','rh'],budget:4.5,transit:true,svc:'water and sewer, YRT/Viva transit, paramedics, police, regional roads'},
 {id:'durham',name:'Durham Region',zones:['du'],budget:2.6,transit:true,svc:'water and sewer, Durham Region Transit, paramedics, police, regional roads'},
 {id:'halton',name:'Halton Region',zones:['ha'],budget:1.6,transit:false,svc:'water and sewer, paramedics, police, regional roads'},
 {id:'niagara',name:'Niagara Region',zones:['ni'],budget:1.9,transit:true,svc:'water and sewer, Niagara Region Transit, paramedics, police'},
 {id:'waterloo',name:'Waterloo Region',zones:['kw'],budget:1.9,transit:true,svc:'water and sewer, GRT and ION, paramedics, police'},
 {id:'simcoe',name:'Simcoe County',zones:['ba'],budget:.9,transit:false,svc:'paramedics, LINX buses, social housing (Barrie and Orillia are separate single-tier cities)'}];
const WS0={tey:1.30,ny:1.30,sc:1.30,et:1.30,mi:1.14,br:1.14,va:1.04,mk:1.04,rh:1.03,du:1.10,ha:1.08,hm:1.18,pb:1.15,ba:1.05,gu:1.04,ni:1.12,kw:1.03};
const EMS0={tey:11,ny:11.5,sc:12,et:11.5,mi:11,br:11.5,va:12,mk:12,rh:12.5,du:13.5,ha:12.5,hm:12,pb:13,ba:14,gu:12,ni:14,kw:12.5};
const BB0={tey:99.5,ny:99.5,sc:99.5,et:99.5,mi:99,br:98.5,va:98,mk:98.5,rh:96,du:93,ha:96,hm:97,pb:85,ba:88,gu:90,ni:90,kw:95};
const PMIN0={toronto:1,mississauga:.6,brampton:.4,vaughan:.3,markham:.4,yorknorth:.3,durham:.3,halton:.35,hamilton:.5,peterborough:.3,barrie:.3,guelph:.4,niagara:.3,waterloo:.5};
const zix=id=>ZI[id];
// --- state ---
function v3Init(){
 const r=R(st.seed,'v3init'),y=st.year;
 const V={};st.v3=V;
 V.campus=CAMPUS.map(c=>({k:c[4]}));V.intl=.6;
 V.seats=st.z.map((z,i)=>{const kids=z.pop*.155;const grow=['br','mi','du','ba','mk','va'].includes(ZD[i].id);return kids*(grow?.94:1.02)});V.schPipe=[];
 V.beds=ZD.map((z,i)=>HOSP.filter(h=>h[3]===z.id&&!h[5]).reduce((a,h)=>a+h[4],0));V.hospOpen=HOSP.map(h=>h[5]?h[5]+Math.round(r()*2.2):0);V.beds0=V.beds.slice();V.pop0=st.z.map(z=>z.pop);
 V.ws=st.z.map((z,i)=>z.pop*WS0[ZD[i].id]);V.wsB=[];V.wsB.push({z:'va',add:.12,y:2031,zs:['va','mk','rh'],name:'Duffin Creek expansion for York Region'});
 V.bb=ZD.map(z=>BB0[z.id]);V.bb0=V.bb.slice();V.remoteOff=0;
 V.pmin=CITIES.map(c=>PMIN0[c.id]||.3);V.goPark='free';
 V.plants=PLANT.map(p=>({id:p[0],gw:p[5],on:p[6],off:p[7],st:p[6]<=y?'on':'plan'}));
 const pk=V.plants.find(p=>p.id==='pick');pk.refurb=[2027,2035+Math.round(r()*2.5)];
 const smr=V.plants.find(p=>p.id==='smr');smr.st='building';smr.on=2030+Math.round(r()*2);
 V.newGen=[];V.capex=0;V.bill=1;V.outages=0;V.outTot=0;V.margin=.18;
 V.fr={rail:.30,port:12,idx:1,ind0:st.secT?st.secT[1]:1};
 V.ems=ZD.map(z=>EMS0[z.id]);V.ems0=V.ems.slice();
 V.ferry={cap:30,lineDays:0,order:[{y:2027+Math.round(r()),add:4},{y:2028+Math.round(r()*1.5),add:4}],retire:[{y:2029,sub:3}]};
 V.bb2033=null;V.bbPax=2.9;V.bbLobby=null;
 V.jobs={stellantis:'idle',honda:'paused',dofasco:'eaf'};
 V.reg=REG.map((g,k)=>({form:'two',levy:0,flex:g.budget*.15,trS0:0,trStock:0,roads0:0,ems0:0,chairApp:true,last:'',busM:1,emsF:1}));
 V.pl={upass:0,frInc:0,emLanes:0};V.lastProp=0;V.log=[];
 V.edA0=null;v3EdA();V.edA0=V.edA.slice();V.stu0=V.stuZ.slice();V.jobs0=st.z.map(z=>z.jobs);
 regionBudgets(true);
}
function v3Ensure(){if(!st.v3)v3Init()}
function v3log(t){const V=st.v3;V.log.unshift({y:st.year,t});if(V.log.length>60)V.log.length=60}
// --- hooks used by the core model ---
function v3wsF(i){const V=st.v3;if(!V)return 1;const z=st.z[i];return clamp((V.ws[i]-z.pop)/(.02*z.pop),0,1)}
function v3busM(i){const V=st.v3;if(!V)return 1;const g=REG.findIndex(r=>r.zones.includes(ZD[i].id));return g<0?1:V.reg[g].busM}
function v3asc(i){const V=st.v3;if(!V||!V.edA0)return 0;let a=V.edA[i]-V.edA0[i];if(V.pl.upass)a+=.04*V.stuZ[i]/Math.max(.01,st.z[i].pop)*6;if(V.goPark==='garage'&&i>3)a+=.02;if(V.goPark==='paid'&&i>3)a-=.015;return a}
function v3truck(){const V=st.v3;return V?V.fr.idx:1}
function v3prod(i){const V=st.v3;if(!V||!V.stu0)return 1;const d=V.stuZ[i]/Math.max(.02,st.z[i].jobs)-V.stu0[i]/Math.max(.02,V.jobs0[i]);return clamp(1+.25*d,.97,1.04)*(V.outages>0?1-.003*Math.min(10,V.outages):1)}
function v3goRel(id){const V=st.v3;if(!V)return 1;const shared={go_mil:'p_mil',go_rh:null,go_kit:'p_kit',go_nia:null};if(!(id in shared))return 1;const fixed=shared[id]&&st.proj[shared[id]]&&st.proj[shared[id]].status==='open';return fixed?1:clamp(1-.12*Math.max(0,V.fr.idx-1),.8,1)}
function v3attr(i){const V=st.v3;if(!V)return 1;const kids=st.z[i].pop*kidShare();const cr=kids/V.seats[i];let a=cr>1.05?clamp(1-(cr-1.05)*1.5,.8,1):1;const bb=V.bb[i];if(i>8)a*=1+.15*Math.max(0,(bb-V.bb0[i])/15)*(1.05-st.tripRate);a*=v3wsF(i)<.3?.7:1;return a}
function kidShare(){return Math.max(.12,.155-.0004*(st.year-2026))}
// wrappers on core functions
{const _ic=intCap;intCap=function(i){const V=st.v3;let f=1;if(V){const ci=CITY_OF[i];f=1+.04*V.pmin[ci];if(V.goPark==='tod'&&i>3)f+=.02;const g=REG.findIndex(r=>r.zones.includes(ZD[i].id));if(g>=0&&V.reg[g].form==='single')f+=.01}return _ic(i)*f}}
{const _d=deaths;deaths=function(m){const V=st.v3;let f=1;if(V){const a=V.ems.reduce((s,v,i)=>s+v*st.z[i].pop,0)/totals().pop,a0=V.ems0.reduce((s,v,i)=>s+v*ZD[i].pop,0)/ZD.reduce((s,z)=>s+z.pop,0);f=1+.03*(a-a0)}return _d(m)*f}}
{const _sr=saveRun;saveRun=function(){_sr();try{const runs=store.get(RUNKEY)||[];if(runs[0]){const m=st.last.m;runs[0].zf={pop:st.z.map(z=>+z.pop.toFixed(3)),share:m.share.map(v=>+v.toFixed(3)),tti:st.tti.map(v=>+v.toFixed(3)),g:st.z.map((z,i)=>+(z.pop/ZD[i].pop-1).toFixed(3))};runs[0].open=PJ.filter(p=>st.proj[p.id].status==='open').map(p=>p.id);runs[0].seed=st.seed;store.set(RUNKEY,runs)}}catch(e){}}}
// --- yearly update ---
function v3Year(m){
 v3Ensure();const V=st.v3,y=st.year,r=R(st.seed,'v3',y),t=totals();
 // ---- education ----
 const fedI={LIB:.6,CPC:.5,NDP:.8}[st.fed.party]||.6;V.intl+=(fedI-V.intl)*.15;
 V.campus.forEach((c,k)=>{const C=CAMPUS[k],z=st.z[zix(C[3])];const base=C[4]*Math.pow(z.pop/V.pop0[zix(C[3])],.45)*Math.pow(kidShare()/.155,.6);const intlShare=C[5]==='c'?.45:.2;c.k=base*(1-intlShare*(1-V.intl/.6)*.8)});
 v3EdA();
 const provSch=({PC:1.4,LIB:1.9,NDP:2.1}[st.prov.party]||1.5)*clamp(st.z.reduce((a,z,i)=>a+Math.max(0,z.pop*kidShare()-V.seats[i]),0)/.03,0,1.3),seatsAdd=provSch*(1-(st.aust||0)*.5)/.055/1000;
 V.schPipe.push({y:y+3,n:seatsAdd});const ready=V.schPipe.filter(p=>p.y<=y);V.schPipe=V.schPipe.filter(p=>p.y>y);
 let nAdd=ready.reduce((a,p)=>a+p.n,0);const ex=st.z.map((z,i)=>Math.max(0,z.pop*kidShare()-V.seats[i]*.97));const exT=sum(ex);
 st.z.forEach((z,i)=>{if(exT>0)V.seats[i]+=Math.min(ex[i]*1.1,nAdd*ex[i]/exT);const c=z.pop*kidShare()/V.seats[i];if(c<.85)V.seats[i]*=.99});
 const worst=st.z.map((z,i)=>[z.pop*kidShare()/V.seats[i],i]).sort((a,b)=>b[0]-a[0])[0];
 if(worst[0]>1.12&&r()<.25)news(`Schools in ${zname(worst[1])} are ${Math.round((worst[0]-1)*100)}% over capacity. Portables fill the parking lots and some families look elsewhere.`);
 // ---- hospitals and emergency response ----
 HOSP.forEach((h,k)=>{if(h[5]&&V.hospOpen[k]===y){V.beds[zix(h[3])]+=h[4];news(`${h[0]} opens with ${h[4]} beds.`)}});
 if(y%6===0){const gap=st.z.map((z,i)=>z.pop/V.pop0[i]/(V.beds[i]/V.beds0[i]));const k=gap.indexOf(Math.max(...gap));if(gap[k]>1.25){const add=Math.round(300+r()*200);HOSP.push(['New '+zname(k)+' hospital',ZD[k].lo+.04,ZD[k].la+.02,ZD[k].id,add,y+8]);V.hospOpen.push(y+8+Math.round(r()*3));news(`Ontario approves a new ${add}-bed hospital in ${zname(k)}. Expected around ${y+8}.`)}}
 st.z.forEach((z,i)=>{const bedsI=(V.beds[i]/V.beds0[i])/(z.pop/V.pop0[i]);const off=Math.pow(clamp(bedsI,.5,1.5),-.5);const g=REG.findIndex(rg=>rg.zones.includes(ZD[i].id));const ef=g>=0?V.reg[g].emsF:(st.city[CITY_OF[i]].levy>8?.97:1);
  V.ems[i]=V.ems0[i]*Math.pow(st.tti[i]/ZD[i].tti,.6)*off*ef*(1+(st.aust||0)*.3)*(V.pl.emLanes?.95:1)});
 // ---- power grid (Ontario-wide) ----
 const ev=evShare(y),cars=(st.hh?st.hh.avg.cars:1.5)*t.pop/2.6;
 const evGW=ev*cars*2*.35/1000*1000/1000; // GTA fleet ×2 for rest of Ontario, 0.35 kW at peak each
 const elecT=.25+(st.proj.goex&&st.proj.goex.status==='open'?.15:0)+PJ.filter(p=>p.side==='t'&&p.line&&st.proj[p.id].status==='open'&&!st.proj[p.id].official).length*.01;
 const heat=Math.min(3.5,.08*(y-2026)*(1+(st.fed.carbon||0)/100)),indus=Math.min(3,.1*(y-2026))+(V.jobs.dofasco==='eaf'&&y>=2029?.2:0);
 const dem=24.5*Math.pow(t.pop/st.base.pop,.6)*Math.pow(t.jobs/st.base.jobs,.3)+evGW+elecT+heat+indus;
 const plantGW=(p,Y)=>{if(p.id==='gas'){const ext=st.prov.party==='PC'?8:0;return Y<=2045+ext?9:9*clamp((2065+ext-Y)/20,0,1)}if(p.id==='stor')return Math.min(2.5,.8*(Y-2025));if(p.st==='retired'||Y>p.off)return 0;if((p.st==='building'||p.st==='plan')&&Y<p.on)return 0;if(p.id==='pick'&&p.refurb&&Y>=p.refurb[0]&&Y<p.refurb[1])return 0;if(p.id==='bruce'&&Y<=2033)return 5.6;if(p.id==='beck')return p.gw*(1-.0015*Math.max(0,Y-2040));return p.gw};
 const capAt=Y=>V.plants.reduce((a,p)=>a+plantGW(p,Y),0)+V.newGen.reduce((a,n)=>a+(Y>=n.on&&Y<=n.off?n.gw:0),0);
 let cap=0;V.plants.forEach(p=>{const nm=(PLANT.find(q=>q[0]===p.id)||[])[1];if(p.st==='building'&&y>=p.on){p.st='on';news(`${nm} comes online (${p.gw.toFixed(1)} GW).`)}
  if(p.id==='pick'&&p.refurb){if(y===p.refurb[0])news('Pickering units 5-8 shut down for refurbishment.');if(y===p.refurb[1])news('Refurbished Pickering units return to service.')}
  if(p.st==='on'&&y===p.off+1){p.st='retired';news(`${nm} retires.`)}p.cur=plantGW(p,y);cap+=p.cur});
 V.newGen.forEach(n=>{if(n.st==='building'&&y>=n.on){n.st='on';news(`${n.name} comes online (${n.gw.toFixed(1)} GW).`)}if(n.st==='on'&&y>n.off){n.st='retired';news(`${n.name} retires.`)}if(n.st==='on')cap+=n.gw});
 const dg=V.dem?clamp(dem/V.dem-1,-.01,.03):.02;V.dem=dem;V.cap=cap;V.margin=cap/dem-1;
 const pc=st.prov.party==='PC';
 const build=(o)=>{const d=Math.round(o[2]*(.15+r()*.5)*(o[1]>4?1:.4));V.newGen.push({name:o[0],gw:o[1],on:y+o[2]+d,off:y+o[2]+d+o[4],st:'building',cost:o[3],gas:/gas/i.test(o[0])});V.capex+=o[3];news(`Ontario starts ${o[0]} (${o[1]} GW, about $${o[3]}B), due around ${y+o[2]}${d?`, though ${y+o[2]+d} looks more likely`:''}.`)};
 const need10=dem*Math.pow(1+dg,10)*1.15-capAt(y+10),need4=dem*Math.pow(1+dg,4)*1.08-capAt(y+4);
 if(need4>0){const g=Math.min(3,Math.ceil(need4));build(pc?['New gas plants',g,4,1.3*g,35]:['Battery storage and solar procurement',g,3,2.2*g,25])}
 else if(need10>0){const big=need10>3.5&&!V.newGen.some(n=>n.gw>4&&n.st==='building');const o=big?(pc||r()<.5?[V.newGen.some(n=>/Wesleyville/.test(n.name))?'Bruce C large nuclear':'Wesleyville large nuclear (Port Hope)',4.8,13,55,60]:['Bruce C large nuclear',4.8,14,58,60]):(pc?['SMR fleet expansion (4 × 300 MW)',1.2,8,9,60]:['Wind, solar and storage procurement',2,4,6,25]);build(o)}
 V.bill=1+V.capex/(dem*40)+Math.max(0,-V.margin)*.8;V.capex*=.97;
 V.gasGW=V.plants.find(p=>p.id==='gas').cur+V.newGen.filter(n=>n.gas&&n.st==='on').reduce((a,n)=>a+n.gw,0);
 V.outages=0;if(V.margin<.06){V.outages=poisson((.06-V.margin)*60*(st.life?Math.max(.5,climate(y).heat/20):1),r);if(V.outages>0){V.outTot+=V.outages;st.shareShock-=.08*Math.min(5,V.outages);st.buzz-=Math.min(6,V.outages);news(`Rolling blackouts on ${V.outages} hot day${V.outages>1?'s':''}: subways and electric GO trains stall, factories lose shifts.`)}}
 // ---- water and sewer ----
 st.z.forEach((z,i)=>{const id=ZD[i].id;const head=V.ws[i]/z.pop-1;if(head<.06&&!V.wsB.some(b=>b.zs.includes(id))){const big=(id==='kw'||id==='gu');const g=REG.findIndex(rg=>rg.zones.includes(id));const slow=g>=0&&V.reg[g].form==='dissolved'?2:0;const yrs=(big?10:6)-(st.pol.dc>=10?1:0)+slow;
   const zs=g>=0?REG[g].zones:[id];V.wsB.push({zs,add:big?.4:.15,y:y+yrs,name:big?`${id==='kw'?'Lake Erie pipeline for Waterloo Region':'Lake Erie pipeline for Guelph'}`:`water and wastewater expansion for ${g>=0?REG[g].name:zname(i)}`,cost:big?3:.8});news(`${big?'With groundwater maxed out, ':''}Work starts on a ${big?'$3B ':''}${big?V.wsB[V.wsB.length-1].name:V.wsB[V.wsB.length-1].name}. Ready around ${y+yrs}.`)}
  if(head<.01&&r()<.3)news(`${zname(i)} pauses new housing approvals: water and sewer plants are at capacity.`)});
 V.wsB.filter(b=>b.y===y).forEach(b=>{b.zs.forEach(id=>{const i=zix(id);V.ws[i]+=st.z[i].pop*b.add});news(`${b.name[0].toUpperCase()+b.name.slice(1)} is finished. New homes can connect again.`)});V.wsB=V.wsB.filter(b=>b.y>y);
 // ---- broadband and remote work ----
 const bbRate=(st.fed.cib?1.6:1)*(st.prov.party==='PC'?1:1.2);V.bb=V.bb.map(b=>Math.min(100,b+(100-b)*.12*bbRate));
 const covGain=V.bb.reduce((a,b,i)=>a+(b-V.bb0[i])*st.z[i].pop,0)/t.pop;const off=covGain*.004;st.remote=clamp(st.remote-(off-V.remoteOff),.8,1.05);V.remoteOff=off;
 // ---- parking ----
 V.pmin=V.pmin.map((p,ci)=>{const s=st.city[ci];return clamp(p+(s.lean>.55?.08:s.lean<.35?-.01:.03),.3,1)});
 // ---- freight and ports ----
 const ind=st.secT?st.secT[1]/V.fr.ind0:1;const railT=.30+(V.pl.frInc?.06:0)+(st.proj.p_mil&&st.proj.p_mil.status==='open'?.03:0)+st.pol.toll*.05+(V.pl.frInc?.02*Math.tanh((y-2026)/20):0);V.fr.rail+=(railT-V.fr.rail)*.1;
 V.fr.port=12*Math.pow(ind,.8)*(1+.3*(st.glob.us-1))*(1+(V.pl.frInc?.15:0));V.fr.idx=Math.pow(ind,.5)*(1-(V.fr.rail-.30)*1.4)*(1-(V.fr.port/12-1)*.05);
 // ---- parks of industry: big job sites ----
 const g=st.glob;
 if(V.jobs.stellantis==='idle'&&y>=2027&&r()<.12){if(g.tariff<.12&&g.us>.98){V.jobs.stellantis='open';st.z[zix('br')].jobs+=.003;news('Stellantis brings a new model to its Brampton plant. 3,000 jobs return.')}else if(y>2031){V.jobs.stellantis='closed';news('Stellantis sells its idle Brampton plant. It becomes warehouses.')}}
 if(V.jobs.honda==='paused'&&y>=2028&&r()<.1){if(g.tariff<.12&&(st.fed.evm||0)>0){V.jobs.honda='ev';st.z[zix('ba')].jobs+=.002;news('Honda restarts its Alliston EV and battery plant plan: about 1,000 new jobs near Barrie.')}else if(y>2034)V.jobs.honda='no'}
 if(V.jobs.dofasco==='eaf'&&y===2029)news('Dofasco switches to electric arc furnaces: much cleaner steel, but a big new load on the grid.');
 // ---- Island ferries and Billy Bishop ----
 V.ferry.order.filter(o=>o.y===y).forEach(o=>{V.ferry.cap+=o.add;news('A new electric Toronto Island ferry enters service.')});V.ferry.retire.filter(o=>o.y===y).forEach(o=>{V.ferry.cap-=o.sub;news('The 1910-built Trillium paddle-wheeler retires from regular service.')});
 const wfe=st.proj.c_wfe&&st.proj.c_wfe.status==='open'?1.12:1;const fd=30*Math.pow(t.pop/st.base.pop,.7)*wfe*(1+climate(y).heat/200);V.ferry.dem=fd;V.ferry.lineDays=Math.max(0,Math.round((fd-V.ferry.cap)/fd*60));
 if(V.ferry.lineDays>8){if(r()<.5)news(`Two-hour lineups for the Island ferries on ${V.ferry.lineDays} summer days.`);if(!V.ferry.order.some(o=>o.y>y)&&st.city[0].lean>.4&&r()<.5){V.ferry.order.push({y:y+4,add:4});news('Toronto orders another electric ferry.')}}
 V.bbPax=V.bb2033==='close'?0:Math.min(V.bb2033==='jets'?7:4,2.9*Math.pow(t.pop/st.base.pop,1.1));
 if(y===2033&&!V.bb2033){const w={renew:.55,jets:.2+(st.fed.party==='CPC'?.15:0)+(st.prov.party==='PC'?.1:0),close:.15+st.city[0].lean*.15};if(V.bbLobby)w[V.bbLobby]+=.35;const tot=w.renew+w.jets+w.close;let x=r()*tot;V.bb2033=x<w.renew?'renew':x<w.renew+w.jets?'jets':'close';
  news({renew:'The Billy Bishop agreement is renewed as is: turboprops only, no runway extension.',jets:'Ottawa, Toronto and PortsToronto agree to allow jets at Billy Bishop with a longer runway. Waterfront residents are furious.',close:'Billy Bishop airport will close in 2035. The island lands become a waterfront park; flights move to Pearson.'}[V.bb2033]);if(V.bb2033==='jets')st.buzz-=2;if(V.bb2033==='close')st.buzz+=1}
 // ---- regions ----
 regionYear(m,r);
 // ---- player items ----
 const cost=(V.pl.upass?.06:0)+(V.pl.frInc?.25:0)+(V.goPark==='garage'?.3:0);if(cost)st.debt+=cost;V.plCost=cost;
}
function v3EdA(){const V=st.v3;V.stuZ=new Array(N).fill(0);V.campus.forEach((c,k)=>V.stuZ[zix(CAMPUS[k][3])]+=c.k/1000);V.edA=st.z.map((z,i)=>1.2*V.stuZ[i]/Math.max(.05,z.pop))}
function v3Record(){const V=st.v3;if(!V)return;const h=st.hist[st.hist.length-1],m=st.last.m;
 h.zp=st.z.map(z=>+z.pop.toFixed(3));h.zs=m.share.map(v=>+v.toFixed(3));h.zt=st.tti.map(v=>+v.toFixed(3));
 h.margin=V.margin;h.outages=V.outages;h.bill=V.bill;h.ems=V.ems.reduce((s,v,i)=>s+v*st.z[i].pop,0)/totals().pop;h.school=st.z.reduce((a,z,i)=>a+z.pop*kidShare(),0)/sum(V.seats);h.students=V.campus.reduce((a,c)=>a+c.k,0);h.trucks=V.fr.idx;h.ferry=V.ferry.lineDays;
 const wsLow=st.z.filter((z,i)=>V.ws[i]/z.pop-1<.03).length;h.wsLow=wsLow;
 if(V.bb2033==='close'&&st.year>=2035)h.pearson*=1.06;if(V.bb2033==='jets')h.pearson*=.97}
// --- regions: upper-tier governments ---
function regLean(k){const g=REG[k];const cs=[...new Set(g.zones.map(id=>CITY_OF[zix(id)]))];const local=cs.reduce((a,ci)=>a+st.city[ci].lean,0)/cs.length;const V=st.v3;if(V.reg[k].chairApp&&V.reg[k].form!=='dissolved'){const pl={PC:.25,LIB:.6,NDP:.75}[st.prov.party]||.4;return local*.6+pl*.4}return local}
function regionBudgets(init){const V=st.v3;REG.forEach((g,k)=>{const R0=V.reg[k];const pop=g.zones.reduce((a,id)=>a+st.z[zix(id)].pop,0),pop0=g.zones.reduce((a,id)=>a+ZD[zix(id)].pop,0);const eI=st.eIdx||1;const formF=R0.form==='single'?1.03:R0.form==='dissolved'?.96:1;R0.flex=g.budget*.15*Math.pow(pop/pop0,.9)*eI*formF*(1-(st.fx&&st.fx.rec>0?.06:0));
 const L=regLean(k),head=Math.min(...g.zones.map(id=>{const i=zix(id);return V.ws[i]/st.z[i].pop-1}));
 let tr=g.transit?.15+.35*L:.05+.1*L,rd=.38-.22*L,wa=.22+(head<.06?.25:0),em=.18;const s=tr+rd+wa+em;R0.split={transit:tr/s,roads:rd/s,water:wa/s,ems:em/s};R0.lean=L;
 if(init){R0.trS0=R0.flex*R0.split.transit;R0.roads0=R0.flex*R0.split.roads;R0.ems0=R0.flex*R0.split.ems}})}
function regionYear(m,r){const V=st.v3,y=st.year;regionBudgets(false);
 REG.forEach((g,k)=>{const R0=V.reg[k],S=R0.split;const tr=R0.flex*S.transit,rd=R0.flex*S.roads,em=R0.flex*S.ems;
  const target=1+.3*(tr/Math.max(.01,R0.trS0)-1)+(R0.form==='single'&&g.transit?.05:0)-(R0.form==='dissolved'&&g.transit?.05:0);R0.busM=clamp(R0.busM+(target-R0.busM)*.3,.85,1.3);
  const extra=Math.max(0,rd-R0.roads0*1.02);if(extra>0)g.zones.forEach(id=>{st.z[zix(id)].artAdd+=extra/g.zones.length*.012});
  R0.emsF=clamp(1-.12*(em/Math.max(.01,R0.ems0)-1),.85,1.15);
  R0.last=`${Math.round(S.transit*100)}% transit, ${Math.round(S.roads*100)}% roads, ${Math.round(S.water*100)}% water & sewer, ${Math.round(S.ems*100)}% paramedics`});
 // the province may restructure regions (Ontario has merged, split and reshaped regions many times)
 const pc=st.prov.party==='PC';
 if(r()<(pc?.05:.015)&&y>2027){const cands=REG.map((g,k)=>k).filter(k=>V.reg[k].form==='two');if(cands.length){const k=cands[Math.floor(r()*cands.length)];const opt=REG[k].id==='peel'||r()<.3?'dissolved':'single';restructure(k,opt,'Ontario')}}
 if(V.prop&&V.prop.y===y){const p=V.prop;V.prop=null;const ok=r()<p.p;if(ok){if(p.k==='toronto')toDeamalg();else restructure(p.k,p.opt,'your proposal')}else{news(`Queen's Park turns down the proposal to ${p.label}.`);v3log(`Proposal rejected: ${p.label}`)}}
 if(y===2030&&r()<.4){st.z[zix('ba')].green+=12;news('Barrie annexes more land from neighbouring Innisfil for new neighbourhoods and jobs.');v3log('Barrie annexes land from Innisfil')}
}
function restructure(k,opt,by){const V=st.v3,g=REG[k],R0=V.reg[k];const was=R0.form;R0.form=opt;
 const txt=opt==='single'?`${g.name} becomes a single-tier city: the region and its local towns merge into one government`:opt==='dissolved'?`${g.name} is dissolved: its cities take over water, roads and paramedics themselves`:`${g.name} is restored as a two-tier region`;
 news(`${txt} (${by}).`);v3log(txt);st.toasts=(st.toasts||[]).concat({t:'Local government shake-up',d:txt});st.buzz-=opt==='two'?0:1.5;st.debt+=.15;
 if(opt==='single'){const cs=[...new Set(g.zones.map(id=>CITY_OF[zix(id)]))];const L=cs.reduce((a,ci)=>a+st.city[ci].lean,0)/cs.length;cs.forEach(ci=>st.city[ci].lean=st.city[ci].lean*.5+L*.5)}}
function toDeamalg(){const V=st.v3;V.toronto4=true;news('Toronto votes to de-amalgamate into the old cities (Toronto, North York, Scarborough, Etobicoke, York, East York). Councils get closer to residents, but citywide transit decisions get harder.');v3log('Toronto de-amalgamates');st.city[0].lean=Math.max(.3,st.city[0].lean-.08);st.debt+=.4}
function proposeChange(k,opt){const V=st.v3,y=st.year;if(y-V.lastProp<4){toast('<b>Too soon</b>Queen\'s Park only takes one restructuring proposal from you every 4 years.');return}
 V.lastProp=y;const pc=st.prov.party==='PC';let p,label;
 if(k==='toronto'){p=.12;label='de-amalgamate Toronto'}else{const g=REG[k];label=opt==='single'?`merge ${g.name} into one city`:opt==='dissolved'?`dissolve ${g.name}`:`restore ${g.name} as a two-tier region`;p=.3+(pc&&opt!=='two'?.2:0)+(opt==='single'&&regLean(k)>.5?.1:0)}
 V.prop={k,opt,y:y+1,p,label};news(`The authority asks Queen's Park to ${label}. A decision is due next year.`);render()}
// --- panes ---
const pct=v=>Math.round(v*100)+'%';
function systemsPane(){v3Ensure();const V=st.v3,y=st.year,t=totals();
 const kid=kidShare();
 const genRows=V.plants.map(p=>{const P=PLANT.find(q=>q[0]===p.id);return[P[1],p.cur||0,p.st==='building'?`building, due ${p.on}`:p.id==='pick'&&p.refurb&&y<p.refurb[1]&&y>=p.refurb[0]?`refurbishing until ${p.refurb[1]}`:y>p.off?'retired':`to ${p.off>2150?'—':p.off}`]}).concat(V.newGen.filter(n=>n.st!=='retired').map(n=>[n.name,n.st==='on'?n.gw:0,n.st==='on'?'online':`building, due ${n.on}`]));
 const camp=CAMPUS.map((c,k)=>[c[0],zname(zix(c[3])),V.campus[k].k]).sort((a,b)=>b[2]-a[2]);
 const sp=(id,lab)=>`<button class="btn${V.goPark===id?' on':''}" data-v3="gopark:${id}" aria-pressed="${V.goPark===id}">${lab}</button>`;
 const tg=(k,lab)=>`<label class="pill"><input type="checkbox" data-v3="pl:${k}"${V.pl[k]?' checked':''}> ${lab}</label>`;
 return`<div class="sec"><h3>Power grid</h3><p class="note">Ontario's grid has to keep up with growth, electric cars, electrified trains, heat pumps and new industry. Margin is spare capacity on the hottest day. Below about 6%, heat waves bring rolling blackouts.</p>
 <div class="bud"><div>Peak demand</div><div>${V.dem.toFixed(1)} GW</div><div>Dependable supply</div><div>${V.cap.toFixed(1)} GW</div><div>Reserve margin</div><div class="${V.margin<.06?'dn':V.margin>.15?'up':''}">${(V.margin*100).toFixed(0)}%</div><div>Power bills vs 2026</div><div>${((V.bill-1)*100>=0?'+':'')}${((V.bill-1)*100).toFixed(0)}%</div><div>Blackout days (this year / total)</div><div>${V.outages} / ${V.outTot}</div></div>
 <div class="scroll"><table><thead><tr><th>Source</th><th>GW now</th><th>Status</th></tr></thead><tbody>${genRows.map(r=>`<tr><td>${esc(r[0])}</td><td>${r[1].toFixed(1)}</td><td>${esc(r[2])}</td></tr>`).join('')}</tbody></table></div><p class="note">Bruce runs below full output until its refurbishments finish in 2033. Pickering's last units go offline for refurbishment from 2027. Ontario's government picks new supply: a PC government leans to gas and large nuclear, others to renewables, storage and SMRs.</p></div>
 <div class="sec"><h3>Water and sewer</h3><p class="note">New homes can only be built where water and wastewater plants have room. Regions pay for expansions, which take 6 to 10 years. Waterloo Region and Guelph rely on groundwater, so they eventually need a Lake Erie pipeline.</p><div class="scroll"><table><thead><tr><th>Area</th><th>Room for growth</th><th>Expansion</th></tr></thead><tbody>${ZD.map((z,i)=>{const h=V.ws[i]/st.z[i].pop-1;const b=V.wsB.find(b=>b.zs.includes(z.id));return`<tr><td>${esc(z.name)}</td><td class="${h<.03?'dn':h>.12?'up':''}">${h<0?'full':Math.round(h*st.z[i].pop*1000)+'k people'}</td><td>${b?'ready '+b.y:''}</td></tr>`}).join('')}</tbody></table></div></div>
 <div class="sec"><h3>Schools, colleges and universities</h3><p class="note">Ontario builds new schools each year, aimed at the most crowded areas. Crowded schools push families elsewhere. Students ride transit far more than average, so big campuses lift transit use, and universities raise local productivity. Federal caps on international students shrink college enrolment.</p>
 <div class="scroll"><table><thead><tr><th>Area</th><th>School seats used</th></tr></thead><tbody>${ZD.map((z,i)=>{const c=st.z[i].pop*kid/V.seats[i];return`<tr><td>${esc(z.name)}</td><td class="${c>1.05?'dn':''}">${Math.round(c*100)}%</td></tr>`}).join('')}</tbody></table></div>
 <div class="scroll"><table><thead><tr><th>Campus</th><th>Area</th><th>Students</th></tr></thead><tbody>${camp.map(c=>`<tr><td>${esc(c[0])}</td><td>${esc(c[1])}</td><td>${Math.round(c[2])}k</td></tr>`).join('')}</tbody></table></div>
 <div class="row">${tg('upass','Regional U-Pass for all students ($60M a year)')}</div></div>
 <div class="sec"><h3>Hospitals and emergency response</h3><p class="note">Paramedic response times (90th percentile) rise with traffic and with crowded hospitals, where ambulances wait to hand over patients. Slower response means more deaths from crashes and emergencies. Regions fund paramedics.</p>
 <div class="scroll"><table><thead><tr><th>Area</th><th>Response</th><th>Beds per 1,000</th></tr></thead><tbody>${ZD.map((z,i)=>`<tr><td>${esc(z.name)}</td><td class="${V.ems[i]>V.ems0[i]+1?'dn':V.ems[i]<V.ems0[i]-.3?'up':''}">${V.ems[i].toFixed(1)} min</td><td>${(V.beds[i]/st.z[i].pop/1000).toFixed(1)}</td></tr>`).join('')}</tbody></table></div>
 <p class="note">Coming: ${HOSP.map((h,k)=>h[5]&&V.hospOpen[k]>y?`${esc(h[0])} (${V.hospOpen[k]})`:'').filter(Boolean).join(', ')||'nothing announced'}.</p><div class="row">${tg('emLanes','Let ambulances and fire trucks use bus lanes and signal priority')}</div></div>
 <div class="sec"><h3>Freight, ports and shared tracks</h3><p class="note">Trucks follow industry. Moving freight to rail and ships takes trucks off the 401. CN and CPKC own the tracks under the Milton, Richmond Hill and parts of the Kitchener and Niagara GO lines, so growing freight squeezes GO service there until a freight bypass (part of the Milton and Kitchener all-day projects) is built.</p>
 <div class="bud"><div>Freight moved by rail</div><div>${pct(V.fr.rail)}</div><div>Port of Hamilton cargo</div><div>${V.fr.port.toFixed(1)} Mt/yr</div><div>Trucks on highways vs 2026</div><div>${pct(V.fr.idx)}</div></div><div class="row">${tg('frInc','Freight rail and port incentives ($250M a year)')}</div></div>
 <div class="sec"><h3>Parking</h3><p class="note">Ontario dropped parking minimums near major transit stations in 2024. Cities can go further. Fewer required spaces makes homes cheaper to build. Metrolinx's free GO lots fill by 8 AM.</p>
 <div class="scroll"><table><thead><tr><th>City</th><th>Parking minimums removed</th></tr></thead><tbody>${CITIES.map((c,ci)=>`<tr><td>${esc(c.name)}</td><td>${pct(V.pmin[ci])}</td></tr>`).join('')}</tbody></table></div>
 <div class="row"><span class="h">GO station parking:</span> ${sp('free','Free (today)')}${sp('paid','Charge for parking')}${sp('garage','Build garages ($300M a year)')}${sp('tod','Replace lots with homes')}</div></div>
 <div class="sec"><h3>Broadband and remote work</h3><p class="note">Fast internet lets more people work from home and makes towns like Peterborough, Barrie, Guelph and Niagara more attractive to remote workers.</p><div class="bud">${['pb','ba','gu','ni','du'].map(id=>`<div>${esc(ZD[zix(id)].name)}</div><div>${V.bb[zix(id)].toFixed(0)}% covered</div>`).join('')}</div></div>
 <div class="sec"><h3>Toronto Island and Billy Bishop</h3><p class="note">Island ferries carry 1.4M people a year. Two new electric ferries replace the old fleet over the next few years. The Billy Bishop airport agreement between Ottawa, Toronto and PortsToronto expires in 2033.</p>
 <div class="bud"><div>Peak summer ferry demand</div><div>${Math.round(V.ferry.dem||30)}k a day</div><div>Ferry capacity</div><div>${V.ferry.cap}k a day</div><div>Long-lineup days</div><div>${V.ferry.lineDays}</div><div>Billy Bishop passengers</div><div>${V.bbPax.toFixed(1)}M a year</div><div>2033 decision</div><div>${V.bb2033?{renew:'Renewed as is',jets:'Jets allowed',close:'Closing in 2035'}[V.bb2033]:'Pending'}</div></div>
 ${!V.bb2033?`<div class="row"><span class="h">Lobby for:</span> ${['renew','jets','close'].map(k=>`<button class="btn${V.bbLobby===k?' on':''}" data-v3="bb:${k}" aria-pressed="${V.bbLobby===k}">${{renew:'Keep as is',jets:'Allow jets',close:'Close it'}[k]}</button>`).join('')}</div>`:''}</div>
 <div class="sec"><h3>Major job sites</h3><div class="scroll"><table><thead><tr><th>Site</th><th>Area</th><th>Jobs</th><th>Transit share there</th></tr></thead><tbody>${JOBSITE.map(j=>{const i=zix(j[3]);let k=j[4];let note='';if(j[0].startsWith('Stellantis'))note=V.jobs.stellantis==='open'?'':V.jobs.stellantis==='idle'?' (idle)':' (closed)';if(j[0].startsWith('Honda')&&V.jobs.honda==='ev')k+=1;return`<tr><td>${esc(j[0])}${note}</td><td>${esc(zname(i))}</td><td>${note&&V.jobs.stellantis!=='open'?'—':k+'k'}</td><td>${pct(st.last.m.share[i])}</td></tr>`}).join('')}</tbody></table></div></div>`}
function regionsPane(){v3Ensure();const V=st.v3;
 return`<div class="sec"><h3>Regional governments</h3><p class="note">Most of the GTA has two layers of local government. Regions run water and sewer, paramedics, police, regional roads and in some places transit. Since 2026 Ontario appoints regional chairs with strong powers, so each region leans partly toward Queen's Park's priorities. Ontario can also merge or break up regions.</p>
 ${REG.map((g,k)=>{const R0=V.reg[k];return`<div class="agent"><h4><span>${esc(g.name)}</span><span class="s">${R0.form==='two'?'two-tier':R0.form==='single'?'single-tier city':'dissolved'}</span></h4><div class="s">${esc(g.svc)}</div><div class="s">Flexible budget ${B(R0.flex)}/yr · leans ${R0.lean>.55?'transit':R0.lean<.4?'roads':'balanced'} · ${esc(R0.last||'')}</div><div class="s">Bus service ${pct(R0.busM)} of 2026 · paramedic funding ${R0.emsF<.99?'up':R0.emsF>1.01?'down':'about the same'} vs 2026</div>
 <div class="daybtns">${R0.form!=='single'?`<button class="btn" data-v3="prop:${k}:single">Propose merging into one city</button>`:''}${R0.form!=='dissolved'?`<button class="btn" data-v3="prop:${k}:dissolved">Propose dissolving</button>`:''}${R0.form!=='two'?`<button class="btn" data-v3="prop:${k}:two">Propose restoring two tiers</button>`:''}</div></div>`}).join('')}
 <div class="agent"><h4><span>City of Toronto</span><span class="s">${V.toronto4?'de-amalgamated':'amalgamated since 1998'}</span></h4><div class="s">Toronto was forced to merge in 1998. Splitting it back up comes up every few years.</div>${V.toronto4?'':'<div class="daybtns"><button class="btn" data-v3="prop:toronto:x">Propose de-amalgamation</button></div>'}</div>
 ${V.prop?`<p class="note">Pending: ${esc(V.prop.label)} (decision in ${V.prop.y}).</p>`:''}</div>
 <div class="sec"><h3>Changes so far</h3><ul class="news">${V.log.slice(0,12).map(l=>`<li><b>${l.y}</b>${esc(l.t)}</li>`).join('')||'<li>No changes yet.</li>'}</ul></div>`}
// pane buttons
$('#pane').addEventListener('click',e=>{const b=e.target.closest('[data-v3]');if(!b||!st)return;const V=st.v3,[k,a,c]=b.dataset.v3.split(':');
 if(k==='gopark'){V.goPark=a;recalcPreview&&0;render()}else if(k==='bb'){V.bbLobby=V.bbLobby===a?null:a;render()}else if(k==='prop'){proposeChange(a==='toronto'?'toronto':+a,c)}else if(k==='follow'){followStart(+a)}else if(k==='pl'){/* handled by change */}});
$('#pane').addEventListener('change',e=>{const b=e.target.closest('[data-v3]');if(!b||!st)return;const [k,a]=b.dataset.v3.split(':');if(k==='pl'){st.v3.pl[a]=e.target.checked?1:0;render()}});

/* ---------------- map overlay: places, landmarks, follow, time-lapse ---------------- */
let TL=null,FOLLOW=null;
function tlMetric(i){const h=TL.h,lay=$('#selLayer').value;if(lay==='share'&&h.zs)return{t:1-h.zs[i]/.55,label:Math.round(h.zs[i]*100)+'%'};if(lay==='growth'&&h.zp){const g=h.zp[i]/ZD[i].pop-1;return{t:1-g/1.2,label:'+'+Math.round(g*100)+'%'}}const v=h.zt?h.zt[i]:1.3;return{t:(v-1.1)/.7,label:'+'+Math.round((v-1)*100)+'%'}}
function tlStat(o,def){if(!o.proj)return def||o.status||'open';const s=st.proj[o.proj];if(!s)return'proposed';const Y=TL.h.y;if(s.opened&&s.opened<=Y)return'open';if(s.status==='open'&&!s.opened)return'open';const start=s.start||(s.official?2026:9999);if(start<=Y&&(s.status!=='cancelled'))return'building';return'proposed'}
const GLY={tower:(x,y,u)=>`<path d="M${x},${y} L${x},${y-48*u}" stroke="#4a4f55" stroke-width="3"/><circle cx="${x}" cy="${y-34*u}" r="${4*u}" fill="#6b7178" stroke="#fff" stroke-width="1"/><path d="M${x},${y-48*u} L${x},${y-60*u}" stroke="#d63a2a" stroke-width="1.6"/>`,
 dome:(x,y,u)=>`<path d="M${x-10*u},${y} A${10*u},${7*u} 0 0 1 ${x+10*u},${y} Z" fill="#cfd5da" stroke="#4a4f55" stroke-width="1.2"/>`,arena:(x,y,u)=>`<ellipse cx="${x}" cy="${y}" rx="${8*u}" ry="${5*u}" fill="#e2e2e2" stroke="#4a4f55" stroke-width="${1.2*u}"/>`,
 station:(x,y,u)=>`<rect x="${x-8*u}" y="${y-4*u}" width="${16*u}" height="${8*u}" fill="#e9dcc0" stroke="#4a4f55" stroke-width="1.2"/>`,gov:(x,y,u)=>`<path d="M${x-7*u},${y} h${14*u} v${-7*u} l${-7*u},${-4*u} l${-7*u},${4*u}z" fill="#d9c9a3" stroke="#4a4f55" stroke-width="1.2"/>`,
 castle:(x,y,u)=>`<path d="M${x-7*u},${y} v${-8*u} h${3*u} v${3*u} h${2*u} v${-3*u} h${4*u} v${3*u} h${2*u} v${-3*u} h${3*u} v${8*u}z" fill="#c8b48a" stroke="#4a4f55" stroke-width="1.2"/>`,
 park:(x,y,u)=>`<circle cx="${x}" cy="${y-5*u}" r="${5*u}" fill="#3f9b5a" stroke="#fff" stroke-width="1"/>`,plane:(x,y,u)=>`<text x="${x}" y="${y+5*u}" font-size="${16*u}" text-anchor="middle" style="stroke-width:${3*u}px">✈</text>`,
 wheel:(x,y,u)=>`<circle cx="${x}" cy="${y-8*u}" r="${7*u}" fill="none" stroke="#c0392b" stroke-width="2"/><path d="M${x-5*u},${y} L${x},${y-8*u} L${x+5*u},${y}" stroke="#4a4f55" fill="none" stroke-width="1.4"/>`,mall:(x,y,u)=>`<rect x="${x-8*u}" y="${y-6*u}" width="${16*u}" height="${6*u}" fill="#ddd" stroke="#4a4f55" stroke-width="1.2"/>`,
 falls:(x,y,u)=>`<path d="M${x-9*u},${y-4*u} q${4.5*u},${6*u} ${9*u},0 q${4.5*u},${6*u} ${9*u},0" fill="none" stroke="#2a7fb8" stroke-width="2.4"/>`,lock:(x,y,u)=>`<rect x="${x-4*u}" y="${y-11*u}" width="${8*u}" height="${11*u}" fill="#9aa" stroke="#4a4f55" stroke-width="1.2"/>`,
 art:(x,y,u)=>`<path d="M${x},${y} l${-3*u},${-11*u} l${8*u},${-3*u}" fill="none" stroke="#555" stroke-width="2"/>`};
function v3Overlay(u,w){const o=[],lb=[];const V=st.v3;const on=!$('#chkPlaces')||$('#chkPlaces').checked;
 if(on&&!TL){const ts=px=>`font-size="${(px*u).toFixed(3)}" style="stroke-width:${(3*u).toFixed(3)}px"`;
  if(w<330)LM.forEach(l=>{const [x,y]=P(l[1],l[2]);o.push(`<g class="lm"><title>${esc(l[0])}</title>${GLY[l[3]](x,y,u)}</g>`);if(w<110)lb.push(`<text x="${x}" y="${y+10*u}" text-anchor="middle" ${ts(10.5)} fill="var(--ink)" font-style="italic">${esc(l[0])}</text>`)});
  if(w<520){const mk=(x,y,sym,col,t)=>`<g><title>${esc(t)}</title><circle cx="${x}" cy="${y}" r="${5.2*u}" fill="${col}" stroke="var(--land)" stroke-width="1.2"/><text x="${x}" y="${y+2.6*u}" text-anchor="middle" font-size="${7*u}" fill="#fff" style="stroke-width:0" font-weight="700">${sym}</text></g>`;
   HOSP.forEach((h,k)=>{if(h[5]&&V&&V.hospOpen[k]>st.year)return;const [x,y]=P(h[1],h[2]);o.push(mk(x,y,'H','#c0392b',h[0]+' · hospital, '+h[4]+' beds'));if(w<90)lb.push(`<text x="${x+7*u}" y="${y+3*u}" ${ts(10)} fill="#a5281b">${esc(h[0])}</text>`)});
   CAMPUS.forEach((c,k)=>{const [x,y]=P(c[1],c[2]);o.push(mk(x,y,c[5]==='u'?'U':'C','#5b3fa0',c[0]+(V?` · ${Math.round(V.campus[k].k)}k students`:'')));if(w<90)lb.push(`<text x="${x+7*u}" y="${y+3*u}" ${ts(10)} fill="#4a2f8a">${esc(c[0])}</text>`)});
   PLANT.forEach(p=>{if(p[2]==null)return;const [x,y]=P(p[2],p[3]);o.push(mk(x,y,p[4]==='nuclear'?'⚛':p[4]==='hydro'?'≈':'⚡','#d68910',p[1]))});
   JOBSITE.forEach(j=>{const [x,y]=P(j[1],j[2]);o.push(mk(x,y,j[5]==='port'?'⚓':j[5]==='rail'?'≡':'◆','#34495e',`${j[0]} · about ${j[4]}k jobs`))})}}
 if(FOLLOW&&!TL){const a=st.agents.find(a=>a.id===FOLLOW.id);if(a){const hp=agentXY(a,'h'),wp=a.w!=null?agentXY(a,'w'):null;const col={car:'#d63a2a',transit:'#1f6fb2',walk:'#8a6d3b',bike:'#2e9e5b',wfh:'#7f8c8d'}[a.mode]||'#333';
  o.push(`<circle cx="${hp[0]}" cy="${hp[1]}" r="${6*u}" fill="none" stroke="${col}" stroke-width="2.5"/>`);lb.push(`<text x="${hp[0]}" y="${hp[1]-9*u}" text-anchor="middle" font-size="${11*u}" style="stroke-width:${3*u}px" fill="var(--ink)" font-weight="700">${esc(a.n)}'s home</text>`);
  if(wp&&a.mode!=='wfh'){const mx=(hp[0]+wp[0])/2+(wp[1]-hp[1])*.15,my=(hp[1]+wp[1])/2-(wp[0]-hp[0])*.15;const d=`M${hp[0]},${hp[1]} Q${mx},${my} ${wp[0]},${wp[1]}`;const T=agentTimes(a)||{ct:30,tt:40,d:10};const min=a.mode==='car'?T.ct:a.mode==='transit'?T.tt:a.mode==='walk'?T.d/5*60:T.d/16*60;
   o.push(`<path d="${d}" fill="none" stroke="${col}" stroke-width="3" stroke-dasharray="7 5" opacity=".85"/><rect x="${wp[0]-5*u}" y="${wp[1]-5*u}" width="${10*u}" height="${10*u}" fill="var(--land)" stroke="${col}" stroke-width="2.5"/><circle r="${5*u}" fill="${col}" stroke="#fff" stroke-width="1.6"><animateMotion dur="${Math.max(2,min/5).toFixed(1)}s" repeatCount="indefinite" path="${d}" keyPoints="0;1;1;0;0" keyTimes="0;.4;.5;.9;1" calcMode="linear"/></circle>`);
   lb.push(`<text x="${wp[0]}" y="${wp[1]+16*u}" text-anchor="middle" font-size="${11*u}" style="stroke-width:${3*u}px" fill="var(--ink)" font-weight="700">Work · ${Math.round(min)} min by ${esc(MODEN[a.mode].toLowerCase())}</text>`)}}}
 return{o:o.join(''),lb:lb.join('')}}
function agentXY(a,k){const i=k==='h'?a.h:a.w;const r=R(st.seed,'axy',a.id,k);const z=ZD[i];const ang=r()*6.283,d=Math.sqrt(r())*.05;return P(z.lo+Math.cos(ang)*d*1.35,z.la+Math.sin(ang)*d).map(v=>+v.toFixed(2))}
function followStart(id){const a=st.agents.find(a=>a.id===id);if(!a)return;FOLLOW={id};const hp=agentXY(a,'h'),wp=a.w!=null?agentXY(a,'w'):hp;const cx=(hp[0]+wp[0])/2,cy=(hp[1]+wp[1])/2,span=Math.max(70,Math.abs(hp[0]-wp[0])*1.5,Math.abs(hp[1]-wp[1])*1.5*vb.w/vb.h);const asp=vb.h/vb.w;vb.w=span;vb.h=span*asp;vb.x=cx-vb.w/2;vb.y=cy-vb.h/2;
 followChip();window.scrollTo({top:0,behavior:'smooth'});scheduleStatic()}
function followChip(){let c=$('#followChip');const host=$('#map').parentElement;if(!FOLLOW){if(c)c.remove();return}const a=st.agents.find(a=>a.id===FOLLOW.id);if(!c){c=document.createElement('div');c.id='followChip';c.className='chip';host.appendChild(c)}c.innerHTML=`Following ${esc(a?a.n:'resident')} <button class="btn" id="followX" aria-label="Stop following">✕</button>`;$('#followX').onclick=()=>{FOLLOW=null;followChip();drawMap()}}
function timeLapse(){if(TL){clearInterval(TL.iv);TL=null;$('#tlYear')&&$('#tlYear').remove();drawMap();return}if(!st.hist.some(h=>h.zp)){toast('<b>Not enough history</b>Play a few years first (or start a new game), then run the time-lapse.');return}
 setSpeed(0);const hs=st.hist.filter(h=>h.zp);let k=0;TL={h:hs[0]};const host=$('#map').parentElement;const el=document.createElement('div');el.id='tlYear';el.className='tlyear';host.appendChild(el);
 const tick=()=>{if(!TL)return;TL.h=hs[k];el.innerHTML=`${TL.h.y}<small>${(TL.h.pop).toFixed(1)}M people · ${(TL.h.share*100).toFixed(0)}% transit</small>`;drawMap();k++;if(k>=hs.length){clearInterval(TL.iv);setTimeout(()=>{if(TL){TL=null;el.remove();drawMap()}},1800)}};TL.iv=setInterval(tick,Math.max(90,Math.min(400,12000/hs.length)));tick()}
/* ---------------- ambient sound ---------------- */
let AUD=null;
function soundToggle(){if(AUD){AUD.ctx.close();AUD=null;$('#bSound').textContent='🔈';$('#bSound').setAttribute('aria-pressed','false');return}
 const C=window.AudioContext||window.webkitAudioContext;if(!C)return;const ctx=new C();const mk=(type)=>{const len=ctx.sampleRate*2,b=ctx.createBuffer(1,len,ctx.sampleRate),d=b.getChannelData(0);let last=0;for(let i=0;i<len;i++){const w=Math.random()*2-1;if(type==='brown'){last=(last+.02*w)/1.02;d[i]=last*3.5}else d[i]=w}const s=ctx.createBufferSource();s.buffer=b;s.loop=true;return s};
 const tr=mk('brown'),lp=ctx.createBiquadFilter();lp.type='lowpass';lp.frequency.value=380;const tg=ctx.createGain();tg.gain.value=0;tr.connect(lp).connect(tg).connect(ctx.destination);tr.start();
 const rn=mk('white'),bp=ctx.createBiquadFilter();bp.type='highpass';bp.frequency.value=2500;const rg=ctx.createGain();rg.gain.value=0;rn.connect(bp).connect(rg).connect(ctx.destination);rn.start();
 AUD={ctx,tg,rg};$('#bSound').textContent='🔊';$('#bSound').setAttribute('aria-pressed','true');ambient()}
function ambient(){if(!AUD||!st)return;try{const n=nowFx(),wx=n.t.wx,near=vb.w<200?1.5:vb.w<600?1:.6;const tgt=speed>0?Math.min(.35,(.04+.22*n.f)*near):.03;AUD.tg.gain.setTargetAtTime(tgt,AUD.ctx.currentTime,.4);AUD.rg.gain.setTargetAtTime(wx==='rain'||wx==='flood'?.09:wx==='frz'?.05:0,AUD.ctx.currentTime,.6)}catch(e){}}
function chime(){if(!AUD)return;const c=AUD.ctx;[[659,0],[880,.18],[1175,.36]].forEach(([f,t])=>{const o=c.createOscillator(),g=c.createGain();o.type='sine';o.frequency.value=f;g.gain.setValueAtTime(0,c.currentTime+t);g.gain.linearRampToValueAtTime(.12,c.currentTime+t+.02);g.gain.exponentialRampToValueAtTime(.001,c.currentTime+t+.9);o.connect(g).connect(c.destination);o.start(c.currentTime+t);o.stop(c.currentTime+t+1)})}
{const _s=skyFx;skyFx=function(){_s();ambient()}}
{const _r=ribbon;ribbon=function(n){_r(n);chime()}}
/* ---------------- before / after slider ---------------- */
function compareModal(){const runs=(store.get(RUNKEY)||[]).filter(r=>r.zf);const cur={label:`This game (${st.year})`,zf:{pop:st.z.map(z=>z.pop),share:st.last.m.share,tti:st.tti,g:st.z.map((z,i)=>z.pop/ZD[i].pop-1)},open:PJ.filter(p=>st.proj[p.id].status==='open').map(p=>p.id)};
 const start={label:'2026 start',zf:{pop:ZD.map(z=>z.pop),share:ZD.map(z=>z.share),tti:ZD.map(z=>z.tti),g:ZD.map(()=>0)},open:PJ.filter(p=>p.status==='open').map(p=>p.id)};
 const all=[start,cur,...runs];const opt=sel=>all.map((r,k)=>`<option value="${k}"${k===sel?' selected':''}>${esc(r.label)}</option>`).join('');
 $('#modal').innerHTML=`<div class="modal"><div class="card wide"><h2>Before and after</h2><p class="note">Drag the slider to compare two maps. Finished runs are saved automatically${runs.length?'':' (none finished yet with this version, so compare the start with today)'}.</p>
 <div class="daybtns" style="align-items:center"><label for="cmpA">Left</label><select id="cmpA">${opt(0)}</select><label for="cmpB">Right</label><select id="cmpB">${opt(1)}</select><label for="cmpM">Colour</label><select id="cmpM"><option value="share">Transit share</option><option value="tti">Congestion</option><option value="g">Growth</option></select></div>
 <div class="cmpwrap"><svg id="cmpL" viewBox="${vb.x} ${vb.y} ${vb.w} ${vb.h}" preserveAspectRatio="xMidYMid meet"></svg><svg id="cmpR" viewBox="${vb.x} ${vb.y} ${vb.w} ${vb.h}" preserveAspectRatio="xMidYMid meet"></svg><div class="cmpbar" id="cmpBar"></div></div>
 <input type="range" id="cmpS" min="0" max="100" value="50" aria-label="Before and after slider" style="width:100%"><div class="split"><span id="cmpLl"></span><span id="cmpRl"></span></div>
 <div class="daybtns"><button class="btn" id="cmpX">Close</button></div></div></div>`;
 const base=$('#gBase').innerHTML+$('#gRoads').innerHTML;const u=unitsPerPx();
 const draw=(svg,r,lab)=>{const mt=$('#cmpM').value;const zc=ZD.map((z,i)=>{const [x,y]=P(z.lo,z.la),v=r.zf[mt][i],t=mt==='share'?1-v/.55:mt==='tti'?(v-1.1)/.7:1-v/1.2,c=colorScale(t);return`<circle cx="${x}" cy="${y}" r="${(Math.sqrt(r.zf.pop[i])*42).toFixed(1)}" fill="${c}" fill-opacity=".45" stroke="${c}" stroke-width="2"/><text x="${x}" y="${y}" text-anchor="middle" font-size="${12*u}" fill="var(--ink)" style="stroke-width:${3*u}px" font-weight="700">${mt==='share'?Math.round(v*100)+'%':mt==='tti'?'+'+Math.round((v-1)*100)+'%':'+'+Math.round(v*100)+'%'}</text>`}).join('');
  const ls=LINES.filter(l=>l.kind!=='bus'&&(l.proj?r.open.includes(l.proj):l.status==='open')).map(l=>`<path d="${pathOf(l.pts)}" fill="none" stroke="${l.color}" stroke-width="${({subway:4,lrt:3,go:2.6,up:2,brt:2.2,streetcar:1.5,hsr:3}[l.kind]||2)}" vector-effect="non-scaling-stroke" stroke-linecap="round"/>`).join('');
  svg.innerHTML=`<rect x="-5000" y="-5000" width="12000" height="12000" fill="var(--land)"/>${base}${zc}${ls}`;lab.textContent=r.label};
 const redraw=()=>{draw($('#cmpL'),all[+$('#cmpA').value],$('#cmpLl'));draw($('#cmpR'),all[+$('#cmpB').value],$('#cmpRl'));slide()};
 const slide=()=>{const v=$('#cmpS').value;$('#cmpR').style.clipPath=`inset(0 0 0 ${v}%)`;$('#cmpBar').style.left=v+'%'};
 ['cmpA','cmpB','cmpM'].forEach(id=>$('#'+id).onchange=redraw);$('#cmpS').oninput=slide;$('#cmpX').onclick=()=>$('#modal').innerHTML='';redraw()}

/* ================= v4: people & society, 407, disruption, upkeep, neighbourhoods, lab ================= */
function v4Init(){
 const V={};st.v4=V;
 V.old=.175;V.wt=4.08;V.wt0=4.08;V.access=.94;V.school=.12;V.ecom=.08;V.rh=.2;V.rh0=.2;V.carShare=.02;V.safe=62;V.safe0=62;
 V.night=1;V.backlog=3;V.slowKm=8;V.gent=new Array(N).fill(0);V.displaced=new Array(N).fill(0);V.dispTot=0;V.rtPrev=st.last?st.last.net.RT.slice():new Array(N).fill(0);
 V.pl={fos:0,schoolSt:0,hubs:0,rhFee:.3,ambass:0,night:1,fixit:0,incl:0,zone:0,toll407:'free'};
 V.changes=[];V.polPrev={...st.pol};V.r407=null;V.cdis=new Array(N).fill(0);V.health={pol:700,act:0};V.prod=new Array(N).fill(1);
}
function v4Ensure(){if(!st.v4)v4Init()}
// --- hooks ---
function v4load(i){const V=st.v4;if(!V)return 1;let f=1+(V.school-.12)*.8-.3*(V.old-.175)+(i<2?.04:.015)*(V.ecom-.08)/.17*(V.pl.hubs?.5:1)+(i<3?.03:.008)*(V.rh-.2)/.8;return f}
function v4asc(i){const V=st.v4;if(!V)return 0;return((V.safe-V.safe0)/30)*.25*(i<4?1:.5)+(i===0?.01*(V.pl.night-1):0)}
function v4bus(i){const V=st.v4;if(!V)return 1;return 1-V.cdis[i]*1.5}
{const _p=v3prod;v3prod=function(i){const V=st.v4;return _p(i)*(V?V.prod[i]:1)}}
{const _b=v3busM;v3busM=function(i){return _b(i)*v4bus(i)}}
{const _n=network;network=function(){const o=_n();const V=st.v4;if(!V)return o;
 for(const p of PJ){const s=st.proj[p.id];if(s.status!=='building'||!p.line)continue;const l=LINE_BY_PROJ[p.id];if(!l||!l.zs)continue;const surf=l.kind==='lrt'||l.kind==='streetcar'||l.kind==='brt';l.zs.forEach(zi=>{o.CAP[zi]*=1-(surf?.03:.01)})}
 const slow=Math.min(.25,V.slowKm/300);for(let i=0;i<4;i++)o.RT[i]*=1-slow;return o}}
{const _ic=intCap;intCap=function(i){const V=st.v4;let f=1;if(V){f=1+.035*V.pl.zone-.03*V.pl.incl/10}return _ic(i)*f}}
// holidays and seasonal traffic on the live map
function holidayOf(day,y){const d=new Date(y,0,1+day),m=d.getMonth(),dt=d.getDate(),wd=d.getDay();const mon=(mo,n)=>{const f=new Date(y,mo,1);const first=(8-f.getDay())%7+1;return first+7*(n-1)};
 if(m===0&&dt===1)return['New Year\'s Day',.5];if(m===11&&dt===25)return['Christmas Day',.35];if(m===11&&dt===26)return['Boxing Day sales',.9];if(m===6&&dt===1)return['Canada Day',.55];
 if(m===1&&dt===mon(1,3))return['Family Day',.6];if(m===7&&dt===mon(7,1))return['Civic Holiday',.6];if(m===8&&dt===mon(8,1))return['Labour Day',.6];if(m===9&&dt===mon(9,2))return['Thanksgiving',.6];
 if(m===4&&wd===1&&dt>=18&&dt<=24)return['Victoria Day',.6];if(m===11&&dt>=20&&dt<=31)return['Holiday break',.82];if(m===10&&dt>=25||m===11&&dt<20)return wd===6||wd===0?['Holiday shopping',1.08]:null;
 if((m>=5&&m<=7||m===4&&dt>20)&&(wd===5||wd===0))return['Cottage traffic',1];return null}
{const _d=dayFx;dayFx=function(t){const k=_d(t);try{if(!st||!st.clock)return k;const h=holidayOf(st.clock.day,st.year);if(h&&h[1]!==1){return{...k,dem:k.dem*h[1]}}}catch(e){}return k}}
{const _t=ttiNow;ttiNow=function(i){let v=_t(i);try{const h=holidayOf(st.clock.day,st.year);const hr=st.clock.hour;if(h&&h[0]==='Cottage traffic'&&['ba','rh','va'].includes(ZD[i].id)){const d=new Date(st.year,0,1+st.clock.day).getDay();if((d===5&&hr>=13&&hr<=21)||(d===0&&hr>=12&&hr<=20))v+=st.proj.r_400&&st.proj.r_400.status==='open'?.35:.6}}catch(e){}return v}}
{const _tk=tickerUI;tickerUI=function(){_tk();try{const h=holidayOf(st.clock.day,st.year);const el=$('#ticker');if(h&&el&&!el.innerHTML.includes(h[0]))el.insertAdjacentHTML('beforeend',`<br><b>${esc(h[0])}</b>${h[0]==='Cottage traffic'?': Highway 400 north is jammed':''}`)}catch(e){}}}
// --- yearly ---
function v4Year(m){v4Ensure();const V=st.v4,y=st.year,r=R(st.seed,'v4',y),t=totals(),P=V.pl;
 // ageing and accessible transit
 const imm=(st.fed&&st.fed.imm)||1;V.old=clamp(V.old+(y<2066?.0024:.0008)*(1.25-.5*imm)-(st.fx.imm>0&&st.fx.immSign>0?.001:0),.15,.32);
 V.access=Math.min(1,V.access+.012);const wt=V.wt0*Math.pow(t.pop/st.base.pop,1)*Math.pow(V.old/.175,1.3)*(1-(P.fos?.18*Math.min(1,(V.fosY=(V.fosY||0)+1)/5):0))*(1-.3*(V.access-.94));
 V.wt=wt;const wtCost=(wt-V.wt0)*.058;V.wtCost=wtCost;
 // school runs
 const crowd=st.v3?st.z.reduce((a,z)=>a+z.pop*kidShare(),0)/sum(st.v3.seats):1;let sr=.12+(crowd-1)*.1-(P.schoolSt?.03:0)-(popAvg(m.act)-.049)*.3;if(r()<.12){sr+=.015;news('School bus driver shortage: dozens of routes cancelled for weeks, so more parents drive.')}V.school=clamp(sr,.05,.2);
 // deliveries
 V.ecom=.08+.2/(1+Math.exp(-(y-2045)/9));
 // ride-hailing and car sharing
 const rhG=(st.av?.08:.02)*(1-P.rhFee*.08);V.rh=Math.min(st.av?1.6:.5,V.rh*(1+rhG)*(t.pop/(V.popP||t.pop)));V.popP=t.pop;V.carShare=Math.min(.12,V.carShare+(st.av?.004:.0012));
 const rhRev=V.rh*1e6*365*P.rhFee/1e9*.9;V.rhRev=rhRev;
 // perceived transit safety
 let ds=(P.ambass?1.2:0)+(V.safe0-V.safe)*.15-(st.crowd>1.05?(st.crowd-1)*10:0)-(st.aust||0)*8;if(r()<.15){ds-=5;news(['A violent incident on the subway rattles riders; ridership dips for weeks.','Viral video of a fight on a streetcar sparks calls for more transit safety staff.','A stabbing at a station leads to more police patrols and debate about mental health outreach.'][Math.floor(r()*3)])}
 V.safe=clamp(V.safe+ds,25,90);
 // health
 const h0=st.hist[0],act=popAvg(m.act);const co2=st.hist.length?st.hist[st.hist.length-1].co2:h0.co2;V.health.pol=700*Math.pow(Math.max(.05,co2)/h0.co2,.9)*Math.pow(t.pop/st.base.pop,.3);V.health.act=2600*(act-h0.act);
 // night service
 const nCost=(P.night-1)*.08;
 // construction disruption
 V.cdis=new Array(N).fill(0);V.prod=new Array(N).fill(1);for(const p of PJ){const s=st.proj[p.id];if(s.status!=='building'||!p.line)continue;const l=LINE_BY_PROJ[p.id];if(!l||!l.zs)continue;const surf=l.kind==='lrt'||l.kind==='streetcar'||l.kind==='brt';
  l.zs.forEach(zi=>{V.cdis[zi]=Math.min(.12,V.cdis[zi]+(surf?.04:.015));V.prod[zi]*=surf?.995:.998});if(s.start===y&&surf)news(`Construction starts on ${p.name}: years of lane closures and bus detours on the route, and nearby shops brace for a slow stretch.`)}
 // maintenance backlog and slow zones
 const aus=st.aust||0;V.backlog=Math.max(0,V.backlog*.94+.25+aus*1.5-(P.fixit?.6:0));V.slowKm=Math.min(60,V.backlog*2.7);
 if(V.backlog>8&&r()<.3)news(`Track and signal failures close part of ${['Line 1','Line 2','Line 4','the streetcar network'][Math.floor(r()*4)]} for a weekend. The repair backlog is now ${B(V.backlog)}.`);
 // neighbourhood change near new stations
 const RT=st.last.net.RT,hp=st.z.map((z,i)=>homePrice(i)),hpAvg=hp.reduce((a,v,i)=>a+v*st.z[i].pop,0)/t.pop;let disp=0;
 st.z.forEach((z,i)=>{const jump=Math.max(0,RT[i]-(V.rtPrev[i]||0));V.gent[i]=clamp(V.gent[i]*.9+jump*.04+Math.max(0,hp[i]/hpAvg-1.15)*.05,0,1);const d=z.pop*V.gent[i]*.004*(1-P.incl/40);V.displaced[i]+=d;disp+=d});V.rtPrev=RT.slice();V.dispTot+=disp;
 if(disp>.004&&r()<.35){const i=V.gent.indexOf(Math.max(...V.gent));news(`Rents jump near new stations in ${zname(i)}. Longtime tenants are being priced out to cheaper, car-dependent suburbs.`);const a=st.agents.find(a=>a.h===i&&a.w!=null&&a.t.thrift>.5);if(a){const to=st.z.map((z,j)=>[hp[j],j]).filter(x=>x[1]!==i).sort((a,b)=>a[0]-b[0])[0][1];a.h=to;a.log=a.log||[];a.log.unshift({y,txt:`Our rent went up 30% after the new line opened. We moved to ${zname(to)}.`})}}
 // 407 ETR lease (99 years from 1999)
 const p407=PI.r_407;if(p407&&st.proj.r_407.status==='proposed'){const yrs=Math.max(0,2098-y);p407.cost=+Math.max(1,48*Math.pow(yrs/72,.9)*(st.glob?st.glob.rate/.0225:1)**.3).toFixed(1);p407.costTxt='≈'+B(p407.cost)}
 if(y===2098&&st.proj.r_407.status!=='open'){const pc=st.prov.party==='PC';V.r407=P.toll407||'free';if(pc&&V.r407!=='market')V.r407='free';st.proj.r_407.status='open';st.proj.r_407.opened=y;if(V.r407==='free'){st.flags.u407=1;news('The 99-year 407 ETR lease ends. The highway returns to Ontario and tolls come off. Traffic floods off the 401.')}else{st.flags.u407=V.r407==='low'?.85:.7;news(`The 407 ETR lease ends and the highway returns to Ontario, which keeps ${V.r407==='low'?'low':'congestion-based'} tolls and puts the money into transit.`)}}
 if(V.r407&&V.r407!=='free')st.debt=Math.max(0,st.debt-(V.r407==='low'?.4:.9));
 // costs of your choices (borrowed by the authority) and new revenue
 const cost=(P.fos?.05:0)+(P.ambass?.12:0)+nCost+(P.fixit?.6:0)+(P.hubs?.04:0)+(P.schoolSt?.02:0)+Math.max(0,wtCost)*.5;V.cost=cost;st.debt=Math.max(0,st.debt+cost-rhRev);
 if(P.zone&&!V.zoneHit){st.buzz-=1.5*P.zone;V.zoneHit=1}
}
function v4Record(){const V=st.v4;if(!V)return;const h=st.hist[st.hist.length-1];h.polDeaths=V.health.pol;h.actLives=V.health.act;h.old=V.old;h.wt=V.wt;h.safe=V.safe;h.slowKm=V.slowKm;h.displaced=V.dispTot;h.rh=V.rh}
{const _sr=saveRun;saveRun=function(){_sr();try{const runs=store.get(RUNKEY)||[];if(runs[0]){runs[0].hist.forEach((o,k)=>{const h=st.hist[k];if(h){o.polDeaths=h.polDeaths;o.actLives=h.actLives;o.displaced=h.displaced}});store.set(RUNKEY,runs)}}catch(e){}}}
{const _or=outcomeRows;outcomeRows=function(h,h0){const rows=_or(h,h0);if(h.polDeaths==null)return rows;return rows.concat([['Health',null],['Early deaths from traffic air pollution',v=>Math.round(v.polDeaths||0)+'/yr','polDeaths',-1],['Lives saved by more walking and cycling',v=>Math.round(v.actLives||0)+'/yr','actLives',1],['People priced out near new stations',v=>Math.round((v.displaced||0)*1000)+'k','displaced',-1]])}}
// --- policy ripples ---
$('#pane').addEventListener('change',e=>{if(!st||!st.v4)return;const id=e.target.id;if(!(id in st.pol))return;const V=st.v4,h=st.hist[st.hist.length-1];const from=V.polPrev[id];if(from===st.pol[id])return;V.changes.unshift({y:st.year,k:id,from,to:st.pol[id],h:{share:h.share,tti:h.tti,hh:h.hhCost,appr:h.appr,debt:h.debt}});V.changes.length=Math.min(V.changes.length,8);V.polPrev[id]=st.pol[id]});
const POLN={split:'Roads ↔ transit split',fare:'Transit fare',fuel:'Regional fuel tax',toll:'Highway tolls',cordon:'Downtown congestion charge',park:'Parking levy',hst:'Regional sales tax',reg:'Vehicle registration fee',dc:'Development charges',lvc:'Land value capture',borrow:'Borrowing',bike:'Bike budget',ev:'EV incentives',go:'GO service level',integ:'Fare integration'};
function rippleCard(){const V=st.v4;if(!V)return'';const h=st.hist[st.hist.length-1];const rows=V.changes.slice(0,3).map(c=>{const yrs=st.year-c.y;const d=(a,b,f)=>{const x=a-b;return`<span class="${x===0?'':''}">${x>=0?'+':'−'}${f(Math.abs(x))}</span>`};return`<li><b>${c.y}</b>${esc(POLN[c.k]||c.k)}: ${c.from} → ${c.to}. ${yrs?`Since then: transit share ${d(h.share*100,c.h.share*100,v=>v.toFixed(1)+' pts')}, rush-hour delay ${d(h.tti*100,c.h.tti*100,v=>v.toFixed(0)+' pts')}, household costs ${d(h.hhCost,c.h.hh,v=>'$'+Math.round(v))}, approval ${d(h.appr,c.h.appr,v=>v.toFixed(0))}.`:'Effects show up from next year.'}</li>`}).join('');
 return`<div class="sec"><h3>Ripple effects of your changes</h3><p class="note">Change any lever at any time. Each change is tracked here so you can watch it ripple through ridership, traffic, costs and politics over the following years.</p><ul class="news">${rows||'<li>No changes yet. Move a slider below, then play a year.</li>'}</ul>
 <div class="row"><label for="v4zone">Zoning near stations and main streets</label><select id="v4zone" data-v4="zone"><option value="0"${V.pl.zone==0?' selected':''}>Leave it to cities</option><option value="1"${V.pl.zone==1?' selected':''}>As-of-right fourplexes everywhere</option><option value="2"${V.pl.zone==2?' selected':''}>Plus mid-rise on main streets and near stations</option></select><span class="h">More homes near transit; some neighbours push back.</span></div></div>`}
{const _pp=planPane;planPane=function(){return rippleCard()+_pp()}}
// --- Life & health pane ---
function lifePane(){v4Ensure();const V=st.v4,P=V.pl,y=st.year;
 const tg=(k,lab)=>`<label class="pill"><input type="checkbox" data-v4="${k}"${P[k]?' checked':''}> ${lab}</label>`;
 const yrs407=Math.max(0,2098-y);
 return`<div class="sec"><h3>An ageing region</h3><p class="note">The share of people over 65 keeps rising, which means fewer commutes but many more trips that need accessible transit. Wheel-Trans door-to-door trips cost far more than a regular ride.</p>
 <div class="bud"><div>Residents 65 and over</div><div>${pct(V.old)}</div><div>Wheel-Trans trips</div><div>${V.wt.toFixed(1)}M a year</div><div>Extra cost vs 2026</div><div>${B(Math.max(0,V.wtCost||0))}/yr</div><div>Accessible subway stations</div><div>${Math.round(V.access*70)} of 70</div></div>
 <div class="row">${tg('fos','"Family of services": accessible buses and stops for trips that can use them ($50M a year)')}</div></div>
 <div class="sec"><h3>School runs</h3><p class="note">Driving kids to school adds about ${Math.round(V.school*100)}% to morning car traffic. Crowded schools mean longer trips, and bus driver shortages push parents into cars.</p><div class="row">${tg('schoolSt','School streets and walking school buses ($20M a year)')}</div></div>
 <div class="sec"><h3>Deliveries</h3><p class="note">Online shopping is ${pct(V.ecom)} of retail. Fewer shopping trips, but many more vans double-parked downtown.</p><div class="row">${tg('hubs','Delivery micro-hubs, parcel lockers and cargo bikes ($40M a year)')}</div></div>
 <div class="sec"><h3>Ride-hailing and car sharing</h3><p class="note">${st.av?'Robotaxis are here. ':''}About ${Math.round(V.rh*1000)}k ride-hail trips a day, many with empty cars circling between fares. ${pct(V.carShare)} of households use car sharing instead of owning a second car.</p>
 <div class="row"><label for="v4fee">Fee per ride-hail trip: $${P.rhFee.toFixed(2)}</label><input type="range" id="v4fee" data-v4="rhFee" min="0" max="3" step=".1" value="${P.rhFee}"><span class="h">Raises ${B(V.rhRev||0)}/yr for transit</span></div></div>
 <div class="sec"><h3>How safe transit feels</h3><p class="note">When riders feel unsafe, some go back to driving. Crowding, service cuts and incidents hurt, and staff on trains and platforms help.</p><div class="prog" style="height:12px"><i style="width:${V.safe}%"></i></div><p class="note">Feeling safe: ${Math.round(V.safe)} out of 100 (2026: ${V.safe0}).</p><div class="row">${tg('ambass','Safety ambassadors and mental-health outreach on transit ($120M a year)')}</div></div>
 <div class="sec"><h3>Health</h3><div class="bud"><div>Early deaths from traffic air pollution</div><div>${Math.round(V.health.pol)}/yr</div><div>Lives saved by more walking and cycling (vs 2026)</div><div>${Math.round(V.health.act)}/yr</div></div><p class="note">Tailpipe pollution falls as cars go electric and people drive less. Active travel lowers heart disease and diabetes.</p></div>
 <div class="sec"><h3>Night shift and nightlife</h3><p class="note">Blue Night buses and streetcars run every 30 minutes or better overnight for shift workers, hospital staff and people heading home from a night out.</p><div class="row"><span class="h">Overnight service:</span> ${[[0,'Cut it'],[1,'Today'],[2,'24-hour subway on weekends']].map(([v,l])=>`<button class="btn${P.night===v?' on':''}" data-v4b="night:${v}" aria-pressed="${P.night===v}">${l}</button>`).join('')}</div></div>
 <div class="sec"><h3>Construction and upkeep</h3><p class="note">Building surface lines means years of lane closures and bus detours, like Eglinton. Underfunded repairs pile up as slow zones and breakdowns.</p><div class="bud"><div>Areas with construction detours</div><div>${V.cdis.filter(v=>v>0).length}</div><div>Repair backlog</div><div>${B(V.backlog)}</div><div>Subway slow zones</div><div>${V.slowKm.toFixed(0)} km</div></div><div class="row">${tg('fixit','Fix-it-first: extra $600M a year for repairs')}</div></div>
 <div class="sec"><h3>Neighbourhood change</h3><p class="note">New stations raise rents nearby. Without protections, longtime tenants are pushed out, often to places where they need a car.</p><div class="bud"><div>People priced out so far</div><div>${Math.round(V.dispTot*1000)}k</div>${st.z.map((z,i)=>[V.gent[i],i]).sort((a,b)=>b[0]-a[0]).slice(0,3).map(([g,i])=>`<div>${esc(zname(i))}</div><div>${g>.25?'fast change':g>.08?'changing':'stable'}</div>`).join('')}</div>
 <div class="row"><label for="v4incl">Affordable homes required near stations: ${P.incl}%</label><input type="range" id="v4incl" data-v4="incl" min="0" max="30" step="5" value="${P.incl}"><span class="h">Fewer people pushed out, but slightly fewer homes get built.</span></div></div>
 <div class="sec"><h3>Holidays and seasons</h3><p class="note">Summer Fridays and Sundays jam Highway 400 with cottage traffic past Barrie. Statutory holidays empty the commute. December weekends fill the malls.</p></div>
 <div class="sec"><h3>Highway 407 ETR lease</h3><p class="note">Ontario leased the 407 for 99 years in 1999. It comes back to the province in 2098, ${yrs407?`${yrs407} years from now`:'which has happened'}. Buying it back early costs less the closer the date gets.</p>
 <div class="bud"><div>Status</div><div>${st.proj.r_407.status==='open'?(V.r407?{free:'Public, toll-free',low:'Public, low tolls',market:'Public, congestion tolls'}[V.r407]:'Bought back, toll-free'):st.proj.r_407.status==='building'?'Buyback under way':'Private (407 ETR)'}</div>${st.proj.r_407.status==='proposed'?`<div>Early buyback price</div><div>${B(PI.r_407.cost)}</div>`:''}</div>
 ${st.proj.r_407.status==='proposed'?`<div class="row"><span class="h">After 2098:</span> ${['free','low','market'].map(k=>`<button class="btn${P.toll407===k?' on':''}" data-v4b="toll407:${k}" aria-pressed="${P.toll407===k}">${{free:'Remove tolls',low:'Low tolls for transit',market:'Congestion tolls'}[k]}</button>`).join('')}</div><div class="daybtns"><button class="btn" data-v4b="buy407:1">Buy it back now (${B(PI.r_407.cost)})</button></div>`:''}</div>`}
$('#pane').addEventListener('change',e=>{const el=e.target.closest('[data-v4]');if(!el||!st||!st.v4)return;const k=el.dataset.v4,P=st.v4.pl;if(el.type==='checkbox')P[k]=el.checked?1:0;else P[k]=+el.value;if(k==='zone'){st.v4.zoneHit=0;const h=st.hist[st.hist.length-1];st.v4.changes.unshift({y:st.year,k:'zoning',from:'',to:el.options[el.selectedIndex].text,h:{share:h.share,tti:h.tti,hh:h.hhCost,appr:h.appr,debt:h.debt}})}render()});
$('#pane').addEventListener('input',e=>{const el=e.target.closest('[data-v4]');if(!el||el.type!=='range'||!st||!st.v4)return;const lab=el.previousElementSibling;if(el.dataset.v4==='rhFee'&&lab)lab.textContent=`Fee per ride-hail trip: $${(+el.value).toFixed(2)}`;if(el.dataset.v4==='incl'&&lab)lab.textContent=`Affordable homes required near stations: ${el.value}%`});
$('#pane').addEventListener('click',e=>{const b=e.target.closest('[data-v4b]');if(!b||!st||!st.v4)return;const [k,v]=b.dataset.v4b.split(':');const P=st.v4.pl;if(k==='night')P.night=+v;else if(k==='toll407')P.toll407=v;else if(k==='buy407'){startProject('r_407','you')}render()});
POLN.zoning='Zoning near stations';
// --- Lab: model check + batch runs ---
const BENCH=[['Transit rides per year (all systems, linked trips)',h=>Math.round(h.rides)+'M','≈700M','TTC 800M boardings in 2025 (about 470M trips after transfers), GO 79M, 905 systems about 150M'],['Rush-hour delay on roads',h=>'+'+Math.round((h.tti-1)*100)+'%','+48% (City of Toronto)','TomTom Traffic Index 2025; the model averages the whole region, which is less congested'],['Hours lost in rush hour per driver',h=>Math.round((h.tti-1)*250*.55)+' h','100 h','TomTom 2025, Toronto'],['Wheel-Trans trips',()=>'4.1M','4.1M','TTC operating statistics 2025'],['Accessible subway stations',()=>'66 of 70','66 of 70','TTC accessibility program'],['Road deaths per year (whole map)',h=>Math.round(h.deaths),'about 230','Ontario road safety reports, GTHA plus outer ring (estimate)']];
function labPane(){const h0=st.hist[0];const B0=store.get('ror-batch');
 const tab=B0?`<p class="note">${esc(B0.label)}. Bars show the middle 80% of runs; the dot is the median.</p>${B0.metrics.map(([k,lab,fmt,good])=>{const all=Object.values(B0.res).flatMap(r=>r.map(x=>x[k]));const lo=Math.min(...all),hi=Math.max(...all),sc=v=>hi>lo?(v-lo)/(hi-lo)*100:50;
  return`<h4 style="margin:10px 0 4px">${esc(lab)}</h4>${Object.entries(B0.res).map(([p,rs])=>{const v=rs.map(x=>x[k]).sort((a,b)=>a-b),q=f=>v[Math.min(v.length-1,Math.floor(f*(v.length-1)+.5))];return`<div class="split" style="align-items:center;gap:8px"><span style="width:120px">${esc(PRESET_N[p]||p)}</span><span style="position:relative;flex:1;height:12px;background:var(--soft);border-radius:6px"><i style="position:absolute;left:${sc(q(.1))}%;width:${Math.max(1,sc(q(.9))-sc(q(.1)))}%;top:2px;height:8px;background:${good?'#2e9e5b':'#d63a2a'};opacity:.45;border-radius:4px"></i><i style="position:absolute;left:calc(${sc(q(.5))}% - 5px);top:1px;width:10px;height:10px;border-radius:5px;background:var(--ink)"></i></span><span style="width:150px;text-align:right">${fmt(q(.1))} – ${fmt(q(.9))}</span></div>`}).join('')}`}).join('')}`:'<p class="note">No batch run yet.</p>';
 return`<div class="sec"><h3>Model check: 2026 vs real data</h3><p class="note">The model starts from real 2026 conditions. Here is how its opening year compares with published figures.</p><div class="scroll"><table><thead><tr><th>Measure</th><th>Model</th><th>Real</th></tr></thead><tbody>${BENCH.map(b=>`<tr><td><b>${esc(b[0])}</b><div class="note" style="margin:2px 0 0">${esc(b[3])}</div></td><td>${b[1](h0)}</td><td>${esc(b[2])}</td></tr>`).join('')}</tbody></table></div><p class="note">Each area's transit share and congestion are fitted to its own 2026 figures when a game starts.</p></div>
 <div class="sec"><h3>Batch runs</h3><p class="note">One game is one possible future. Batch runs play each plan many times with different seeds (weather, elections, recessions, delays) and show the range of outcomes. AI players use their built-in personalities for speed. Your current game is saved and restored afterwards.</p>
 <div class="row"><label for="bN">Runs per plan</label><select id="bN"><option value="10">10</option><option value="20" selected>20</option><option value="40">40</option></select><label for="bY">Length</label><select id="bY"><option value="50">50 years</option><option value="100" selected>100 years</option></select></div>
 <div class="daybtns"><button class="btn go" id="bRun" style="background:var(--red);color:#fff;border-color:var(--red)">Run batch</button></div><div id="bProg" class="note"></div>${tab}</div>`}
const PRESET_N={status:'Status quo',roads:'All-in on roads',transit:'All-in on transit',pricing:'Pricing + transit'};
let batchBusy=false;
function pruneGen(all){const keep=id=>!all&&st&&st.proj&&st.proj[id];for(let i=PJ.length-1;i>=0;i--){const p=PJ[i];if(!p.gen||keep(p.id))continue;const id=p.id;delete PI[id];PJ.splice(i,1);const l=LINE_BY_PROJ[id];if(l){const j=LINES.indexOf(l);if(j>=0)LINES.splice(j,1);delete LINE_BY_PROJ[id]}const h=HW_BY_PROJ[id];if(h){const j=HW.indexOf(h);if(j>=0)HW.splice(j,1);delete HW_BY_PROJ[id]}}}
{const _ng=newGame;newGame=function(...a){pruneGen(true);return _ng(...a)}}
async function runBatch(n,years){if(batchBusy)return;batchBusy=true;const saved=JSON.stringify(st),savedSpeed=speed;setSpeed(0);const res={};const plans=['status','roads','transit','pricing'];const prog=()=>$('#bProg');const set0=store.set;store.set=(k,v)=>{if(k===RUNKEY||k===SAVEKEY)return;set0.call(store,k,v)};
 const metrics=[['share','Transit share of trips',v=>(v*100).toFixed(1)+'%',1],['avgT','Average commute',v=>v.toFixed(1)+' min',0],['hh','Household transport cost',v=>'$'+Math.round(v/100)/10+'k',0],['co2','Transport CO₂',v=>v.toFixed(1)+' Mt',0],['debt','Authority debt',v=>'$'+Math.round(v)+'B',0],['deaths','Road deaths per year',v=>Math.round(v)+'',0],['pop','Population',v=>v.toFixed(1)+'M',1]];
 try{let k=0;const tot=n*plans.length;for(const p of plans){res[p]=[];for(let s=1;s<=n;s++){newGame(1000+s,2026+years);st.live=false;applyPreset(p);for(let i=0;i<years;i++){await step()}const h=st.hist[st.hist.length-1];res[p].push({share:h.share,avgT:h.avgT,hh:h.hhCost,co2:h.co2,debt:h.debt,deaths:h.deaths,pop:h.pop});k++;if(prog())prog().textContent=`Running ${k} of ${tot}…`;await new Promise(r=>setTimeout(r,0))}}
  store.set=set0;set0.call(store,'ror-batch',{label:`${n} runs per plan, ${years} years, seeds 1001–${1000+n}`,metrics:metrics.map(m=>[m[0],m[1],null,m[3]]),res});}
 catch(e){console.warn(e)}finally{store.set=set0;st=JSON.parse(saved);pruneGen();save();batchBusy=false;setSpeed(savedSpeed);$('#modal').innerHTML='';render()}}
// restore formatter functions (not storable) when reading batch results
{const _g=store.get.bind(store);store.get=function(k){const v=_g(k);if(k==='ror-batch'&&v&&v.metrics){const F={share:v=>(v*100).toFixed(1)+'%',avgT:v=>v.toFixed(1)+' min',hh:v=>'$'+(Math.round(v/100)/10).toFixed(1)+'k',co2:v=>v.toFixed(1)+' Mt',debt:v=>'$'+Math.round(v)+'B',deaths:v=>Math.round(v)+'',pop:v=>v.toFixed(1)+'M'};v.metrics=v.metrics.map(m=>[m[0],m[1],F[m[0]],m[3]])}return v}}
$('#pane').addEventListener('click',e=>{if(e.target.id==='bRun')runBatch(+$('#bN').value,+$('#bY').value)});

/* ================= canvas map renderer (v4) ================= */
const CV={on:false,base:null,dyn:null,W:0,H:0,dpr:1,dirty:true,t0:performance.now(),buckets:null,hover:null,vel:null,lastFrame:0};
const PAL_L={land:'#ece7db',urban:'#e9e4d8',lake:'#a9d4ea',lakeEdge:'#86bcd9',lakeDeep:'#96c9e4',park:'#cfe4bd',parkEdge:'#b5d4a0',river:'#93c6e2',minor:'#ffffff',minorC:'#cfc5b1',art:'#ffd970',artC:'#b5964a',hwC:'#39414a',ink:'#22303b',ink2:'#5b6873',halo:'rgba(246,243,235,.92)',zoneInk:'#18242e',bldRoof:'#e7e1d4',bldWall:'#c9c0ae',bldTall:'#a9bfd2',bldTallW:'#7f99b1',gb:'rgba(63,143,63,.16)',shadow:'rgba(30,40,50,.12)'};
const PAL_D={land:'#1b232a',urban:'#1f2830',lake:'#10324a',lakeEdge:'#1d4b66',lakeDeep:'#0d2b40',park:'#1e3a29',parkEdge:'#24472f',river:'#1f5675',minor:'#33404b',minorC:'#141b21',art:'#5a5136',artC:'#0e1317',hwC:'#05080b',ink:'#e1e8ec',ink2:'#9aa9b3',halo:'rgba(20,27,33,.9)',zoneInk:'#eef3f6',bldRoof:'#3b4954',bldWall:'#26313a',bldTall:'#5d7a94',bldTallW:'#3d566c',gb:'rgba(90,170,90,.14)',shadow:'rgba(0,0,0,.25)'};
function cvDark(){const t=document.documentElement.dataset.theme;return t?t==='dark':matchMedia('(prefers-color-scheme: dark)').matches}
let PAL=PAL_L;
const ZL=()=>Math.log2(1400/vb.w);
function interp(stops){const z=ZL();if(z<=stops[0][0])return stops[0][1];for(let i=1;i<stops.length;i++)if(z<=stops[i][0]){const [a,b]=[stops[i-1],stops[i]];return a[1]+(b[1]-a[1])*(z-a[0])/(b[0]-a[0])}return stops[stops.length-1][1]}
const CELL=64;
function cvBuild(){ // bucket static geometry into grid cells of combined Path2D for fast culling
 const B={roads:[new Map(),new Map(),new Map(),new Map()],hw:new Map(),parks:[new Map(),new Map(),new Map()],bld:new Map(),bus:new Map(),trk:new Map(),riv:new Map()};
 const key=(x,y)=>Math.floor(x/CELL)+','+Math.floor(y/CELL);
 const mk=pts=>{const p=new Path2D();pts.forEach((q,i)=>i?p.lineTo(q[0],q[1]):p.moveTo(q[0],q[1]));return p};
 const add=(map,k,pts,close)=>{let p=map.get(k);if(!p){p=new Path2D();map.set(k,p)}const s=mk(pts);if(close)s.closePath();p.addPath(s)};
 const ctr=bb=>key((bb[0]+bb[2])/2,(bb[1]+bb[3])/2);
 const split=(pts,fn)=>{let run=[pts[0]],ck=null;for(let i=1;i<pts.length;i++){const a=pts[i-1],b=pts[i],k=key((a[0]+b[0])/2,(a[1]+b[1])/2);if(ck!==null&&k!==ck){fn(ck,run);run=[a]}ck=k;run.push(b)}if(run.length>1)fn(ck,run)};
 const sub=(outer,k,kk)=>{let m=outer.get(k);if(!m){m=new Map();outer.set(k,m)}let p=m.get(kk);if(!p){p=new Path2D();m.set(kk,p)}return p};
 OSM.roads.forEach(r=>{if(r.c<=1)split(r.pts,(k,run)=>sub(B.hw,k,r.z).addPath(mk(run)));else split(r.pts,(k,run)=>add(B.roads[r.c],k,run))});
 B.bigParks=[];OSM.parks.forEach(p=>{const a=(p.bb[2]-p.bb[0])*(p.bb[3]-p.bb[1]);if(a>=2){const q=mk(p.pts);q.closePath();B.bigParks.push({p:q,bb:p.bb})}else add(B.parks[a>=.25?1:2],ctr(p.bb),p.pts,true)});
 OSM.bld.forEach(b=>{const k=ctr(b.bb);let a=B.bld.get(k);if(!a){a=[];B.bld.set(k,a)}a.push(b)});
 OSM.bus.forEach(b=>split(b.pts,(k,run)=>sub(B.bus,k,b.a).addPath(mk(run))));
 OSM.trk.forEach(t=>split(t.pts,(k,run)=>sub(B.trk,k,t.c+'|'+t.t+'|'+t.f).addPath(mk(run))));
 OSM.rivers.forEach(r=>split(r.pts,(k,run)=>add(B.riv,k,run)));
 B.water=OSM.water.map(w=>{const p=mk(w.pts);p.closePath();return{w:w.w,p,bb:w.bb}});
 B.prot=OSM.prot.map(p=>({k:p.k,p:new Path2D(p.d),bb:p.bb}));B.esc=OSM.esc.map(e=>({p:new Path2D(e.d),bb:e.bb}));
 B.gb=GB.map(g=>{const p=new Path2D();g.forEach((q,i)=>{const [x,y]=P(q[0],q[1]);i?p.lineTo(x,y):p.moveTo(x,y)});p.closePath();return p});
 CV.buckets=B;
}
function cellsInView(pad){const x0=Math.floor((vb.x-pad)/CELL)-1,x1=Math.floor((vb.x+vb.w+pad)/CELL)+1,y0=Math.floor((vb.y-pad)/CELL)-1,y1=Math.floor((vb.y+vb.h+pad)/CELL)+1;const ks=[];for(let x=x0;x<=x1;x++)for(let y=y0;y<=y1;y++)ks.push(x+','+y);return ks}
function cvSize(){const box=$('#mapbox'),r=box.getBoundingClientRect();CV.dpr=Math.min(2,window.devicePixelRatio||1);const W=Math.max(1,r.width),H=Math.max(1,r.height);if(W===CV.W&&H===CV.H)return;CV.W=W;CV.H=H;[CV.base,CV.dyn].forEach(c=>{c.width=Math.round(W*CV.dpr);c.height=Math.round(H*CV.dpr);c.style.width=W+'px';c.style.height=H+'px'});cvFit();CV.dirty=true}
function cvFit(){const cx=vb.x+vb.w/2,cy=vb.y+vb.h/2;vb.h=vb.w*CV.H/CV.W;vb.x=cx-vb.w/2;vb.y=cy-vb.h/2}
const S=()=>CV.W/vb.w;
const toScr=(x,y)=>[(x-vb.x)*S(),(y-vb.y)*S()];
const toWorld=(sx,sy)=>[vb.x+sx/S(),vb.y+sy/S()];
function worldCtx(c){const s=S()*CV.dpr;c.setTransform(s,0,0,s,-vb.x*s,-vb.y*s)}
function scrCtx(c){c.setTransform(CV.dpr,0,0,CV.dpr,0,0)}
let hatch=null;function hatchPat(c){if(hatch)return hatch;const h=document.createElement('canvas');h.width=h.height=12;const g=h.getContext('2d');g.strokeStyle='rgba(63,143,63,.38)';g.lineWidth=1.2;g.beginPath();g.moveTo(0,12);g.lineTo(12,0);g.moveTo(-3,3);g.lineTo(3,-3);g.moveTo(9,15);g.lineTo(15,9);g.stroke();hatch=c.createPattern(h,'repeat');return hatch}
const EMO={hosp:'🏥',uni:'🎓',col:'🎓',nuclear:'⚛️',hydro:'💧',gas:'🔥',port:'⚓',rail:'🚂',office:'🏢',airport:'✈️',auto:'🚗',steel:'🏭',logistics:'📦',tourism:'🎡'};
const LMEMO={tower:'🗼',dome:'🏟️',arena:'🏟️',station:'🚉',gov:'🏛️',castle:'🏰',park:'🌳',plane:'✈️',wheel:'🎢',mall:'🛍️',falls:'🌊',lock:'⚓',art:'🗿'};
function lineStatus(l){return TL?tlStat(l):l.proj?st.proj[l.proj].status:l.status}
function liveTti(zi){const live=speed>0&&speed<=2;return live?ttiNow(zi):st.tti[zi]}
/* ---------- base layer ---------- */
function cvDrawBase(){
 const c=CV.base.getContext('2d'),z=ZL(),s=S(),B=CV.buckets;PAL=cvDark()?PAL_D:PAL_L;
 scrCtx(c);c.fillStyle=PAL.land;c.fillRect(0,0,CV.W,CV.H);
 worldCtx(c);const px=v=>v/s;const v=[vb.x-20,vb.y-20,vb.x+vb.w+20,vb.y+vb.h+20];const vis=bb=>bb[2]>=v[0]&&bb[0]<=v[2]&&bb[3]>=v[1]&&bb[1]<=v[3];
 // water
 if(B){c.lineJoin='round';for(const w of B.water){if(!vis(w.bb))continue;c.fillStyle=w.w?PAL.lake:PAL.land;c.fill(w.p);if(w.w){c.strokeStyle=PAL.lakeEdge;c.lineWidth=px(z>3?1.4:1);c.stroke(w.p)}}}
 else{c.fillStyle=PAL.lake;const p=new Path2D();SHORE.forEach((q,i)=>{const [x,y]=P(q[0],q[1]);i?p.lineTo(x,y):p.moveTo(x,y)});c.fill(p)}
 if(!B)return cvDrawOverlays(c,z,s,v);
 const cells=cellsInView(20);
 // parks
 c.fillStyle=PAL.park;for(const bp of B.bigParks)if(vis(bp.bb))c.fill(bp.p);for(let t=1;t<3;t++){if((t===1&&z<1)||(t===2&&z<2.5))continue;for(const k of cells){const p=B.parks[t].get(k);if(p)c.fill(p)}}
 if(z>4){c.strokeStyle=PAL.parkEdge;c.lineWidth=px(1);for(const bp of B.bigParks)if(vis(bp.bb))c.stroke(bp.p);for(let t=1;t<3;t++)for(const k of cells){const p=B.parks[t].get(k);if(p)c.stroke(p)}}
 // greenbelt and protected land
 if(!$('#chkGb')||$('#chkGb').checked){c.save();c.fillStyle=PAL.gb;for(const g of B.gb)c.fill(g);c.setTransform(CV.dpr,0,0,CV.dpr,0,0);const pat=hatchPat(c);c.restore();worldCtx(c);c.save();c.globalAlpha=z>3?.35:.6;for(const p of B.prot)if(vis(p.bb)){c.fillStyle=pat;c.save();c.setTransform(CV.dpr,0,0,CV.dpr,0,0);c.restore();c.fill(p.p)}c.restore();
  c.strokeStyle='rgba(138,109,59,.8)';c.lineWidth=px(z>3?2.5:1.6);c.setLineDash([px(1),px(4)]);c.lineCap='round';for(const e of B.esc)if(vis(e.bb))c.stroke(e.p);c.setLineDash([])}
 // rivers
 c.strokeStyle=PAL.river;c.lineWidth=px(interp([[1,.6],[4,1.6],[6,3]]));for(const k of cells){const p=B.riv.get(k);if(p)c.stroke(p)}
 // zone bubbles (fade out as you zoom in)
 const za=clamp(($('#selLayer').value==='tti'?1.6:2.8)-z*.55,0,1);if(za>.02){ZD.forEach((d,i)=>{const [x,y]=P(d.lo,d.la),r=Math.sqrt(TL?TL.h.zp[i]:st.z[i].pop)*42,mt=TL?tlMetric(i):zoneMetric(i),col=colorScale(mt.t);c.globalAlpha=($('#selLayer').value==='tti'?.13:.24)*za;c.fillStyle=col;c.beginPath();c.arc(x,y,r,0,7);c.fill();c.globalAlpha=.55*za;c.strokeStyle=col;c.lineWidth=px(i===selZone?3:1.6);if(i===selZone)c.setLineDash([px(6),px(4)]);c.stroke();c.setLineDash([])});c.globalAlpha=1}
 // roads: casings then fills, minor to major
 c.lineCap='round';c.lineJoin='round';
 const rw=[null,null,interp([[.6,.5],[2,1.3],[3.5,2.3],[5,4],[6,6],[7,10]]),interp([[2,.5],[3.5,1.1],[5,2.6],[6,4.2],[7,7]])];
 const show=[1,1,z>=.6,z>=2];
 for(const cl of [3,2]){if(!show[cl])continue;const w=rw[cl],fade=cl===3?clamp((z-2)/1,0,1):clamp((z-.6)/.8,0,1);c.globalAlpha=fade;
  c.strokeStyle=cl===3?PAL.minorC:PAL.artC;c.lineWidth=px(w+(z>3?2:1.4));for(const k of cells){const p=B.roads[cl].get(k);if(p)c.stroke(p)}
  c.strokeStyle=cl===3?PAL.minor:PAL.art;c.lineWidth=px(w);for(const k of cells){const p=B.roads[cl].get(k);if(p)c.stroke(p)}}
 c.globalAlpha=1;
 // highways coloured by congestion
 const hw=interp([[0,1.4],[1.5,2.2],[3,3.4],[4.5,5],[6,8],[7,12]]);
 c.strokeStyle=PAL.hwC;c.lineWidth=px(hw+2.2);for(const k of cells){const m=B.hw.get(k);if(m)for(const p of m.values())c.stroke(p)}
 const col=ZD.map((_,i)=>colorScale((liveTti(i)-1.1)/.7));
 c.lineWidth=px(hw);for(const k of cells){const m=B.hw.get(k);if(m)for(const [zi,p] of m){c.strokeStyle=col[zi];c.stroke(p)}}
 cvDrawOverlays(c,z,s,v);
}
function cvDrawOverlays(c,z,s,v){
 const px=x=>x/s,B=CV.buckets,cells=cellsInView(20),showProp=$('#chkProp').checked,showBus=$('#chkBus').checked;
 // project highways (not in OSM): dashed when planned/building
 for(const h of HW){const st_=TL?tlStat(h,'open'):h.proj?st.proj[h.proj].status:'open';if(st_==='cancelled'||(st_==='proposed'&&!showProp))continue;if(st_==='open'&&OSM.ready&&!h.gen&&!h.proj)continue;
  const p=new Path2D(pathOf(h.pts));const zi=h.seg.length?h.seg[Math.floor(h.seg.length/2)][0]:0;c.lineWidth=px(st_==='open'?interp([[0,1.4],[3,3.4],[6,8]]):2.4);c.strokeStyle=st_==='open'?colorScale((liveTti(zi)-1.1)/.7):'#8a8f94';if(st_!=='open')c.setLineDash([px(7),px(5)]);c.globalAlpha=st_==='open'?1:.8;c.stroke(p);c.setLineDash([]);c.globalAlpha=1}
 // local buses
 if(B&&showBus&&z>=3.3){c.globalAlpha=clamp((z-3.3)/.6,0,1)*.5;c.lineWidth=px(interp([[3.3,.7],[5,1.1],[6.5,1.6]]));c.setLineDash([px(3),px(4)]);for(const k of cells){const m=B.bus.get(k);if(m)for(const [a,p] of m){c.strokeStyle=OSM.agencies[a][1];c.stroke(p)}}c.setLineDash([]);c.globalAlpha=1}
 // rail: real tracks when zoomed in, clean schematic lines when zoomed out
 const real=B&&OSM.trk.length&&z>=2.6;
 if(real){const tw=interp([[2.6,1.6],[4,2.6],[6,4.4],[7,6]]);for(const pass of [0,1])for(const k of cells){const m=B.trk.get(k);if(!m)continue;for(const [kk,p] of m){const [ci,t,f]=kk.split('|').map(Number);const subway=ci>=3&&ci<=7;c.strokeStyle=pass?TRKC[ci]:'#fff';c.lineWidth=px((subway?tw*1.25:tw)+(pass?0:2));if(f&&pass)c.setLineDash([px(6),px(4)]);c.globalAlpha=f?.75:1;c.stroke(p);c.setLineDash([]);c.globalAlpha=1}}}
 const order=['bus','streetcar','go','up','hsr','brt','lrt','subway'];const zk=interp([[0,1],[2,1.15],[3,1.35]]);
 for(const l of LINES.slice().sort((a,b)=>order.indexOf(a.kind)-order.indexOf(b.kind))){const s_=lineStatus(l);if(s_==='cancelled'||(s_==='proposed'&&!showProp))continue;if(l.kind==='bus'&&(!showBus||OSM.ready&&z>3.3))continue;
  if(real&&s_!=='proposed'&&l.kind!=='hsr'&&l.kind!=='brt'&&l.kind!=='bus'&&!(l.proj&&l.proj.startsWith('g'))&&s_==='open')continue;
  const w=({subway:4.2,lrt:3.4,go:2.8,up:2.2,brt:2.4,streetcar:1.7,bus:1.1,hsr:3.2}[l.kind])*zk;const p=new Path2D(pathOf(l.pts));
  if(s_==='open'&&l.kind!=='bus'){c.strokeStyle=PAL.land;c.lineWidth=px(w+2.6);c.stroke(p)}
  c.strokeStyle=l.color;c.lineWidth=px(w);c.globalAlpha=s_==='open'?1:s_==='building'?.85:.55;if(s_!=='open')c.setLineDash(s_==='building'?[px(7),px(4)]:[px(2),px(4)]);if(l.kind==='hsr'&&s_==='open')c.setLineDash([px(10),px(3)]);c.stroke(p);c.setLineDash([]);c.globalAlpha=1;
  if((l.kind==='subway'||l.kind==='lrt')&&s_==='open'&&!real&&z>=1.2){const r=px(z>2?3:2.2);c.fillStyle=PAL.land;c.strokeStyle=l.color;c.lineWidth=px(1.6);for(const q of l.pts){const [x,y]=P(q[0],q[1]);c.beginPath();c.arc(x,y,r,0,7);c.fill();c.stroke()}}}
 // buildings (2.5D, sorted north to south so nearer ones overlap)
 if(B&&z>=3.5&&(!$('#chkBld')||$('#chkBld').checked)){const k3=interp([[3.5,.25],[5,.55],[7,1.1]])*1.6*KM_PER_UNIT*0+.0006*interp([[3.5,1],[7,1]]);const pd=vb.w*.04,bv=[vb.x-pd,vb.y-pd,vb.x+vb.w+pd,vb.y+vb.h+pd+4];let list=[];for(const k of cells){const a=B.bld.get(k);if(a)for(const b of a){if(z<4.5&&b.h<40)continue;if(b.bb[2]<bv[0]||b.bb[0]>bv[2]||b.bb[3]<bv[1]||b.bb[1]>bv[3])continue;list.push(b)}}
  if(list.length>5000){list.sort((a,b)=>b.h-a.h);list.length=5000}list.sort((a,b)=>a.bb[3]-b.bb[3]);
  const lift=h=>h/KM_PER_UNIT/1000*1.6; // height in map units, exaggerated
  for(const b of list){const L=lift(b.h),tall=b.h>=90,pts=b.pts;if(pts.length<3)continue;
   c.fillStyle=PAL.shadow;c.beginPath();pts.forEach((q,i)=>{const x=q[0]+L*.35,y=q[1]+L*.12;i?c.lineTo(x,y):c.moveTo(x,y)});c.fill();
   c.fillStyle=tall?PAL.bldTallW:PAL.bldWall;for(let i=0;i<pts.length;i++){const a=pts[i],d=pts[(i+1)%pts.length];if(d[0]-a[0]<0&&false)continue;c.beginPath();c.moveTo(a[0],a[1]);c.lineTo(d[0],d[1]);c.lineTo(d[0],d[1]-L);c.lineTo(a[0],a[1]-L);c.closePath();c.fill()}
   c.fillStyle=tall?PAL.bldTall:PAL.bldRoof;c.beginPath();pts.forEach((q,i)=>i?c.lineTo(q[0],q[1]-L):c.moveTo(q[0],q[1]-L));c.closePath();c.fill();if(z>5){c.strokeStyle='rgba(0,0,0,.12)';c.lineWidth=px(.6);c.stroke()}}
  // CN Tower as a proper landmark
  const [tx,ty]=P(-79.3871,43.6426);if(tx>v[0]&&tx<v[2]&&ty>v[1]-40&&ty<v[3]+40){const L=lift(553);c.strokeStyle='#5f6870';c.lineWidth=px(interp([[3.5,3],[7,10]]));c.lineCap='butt';c.beginPath();c.moveTo(tx,ty);c.lineTo(tx,ty-L);c.stroke();c.fillStyle='#7d8790';c.beginPath();c.ellipse(tx,ty-L*.63,px(interp([[3.5,5],[7,16]])),px(interp([[3.5,2.6],[7,8]])),0,0,7);c.fill();c.strokeStyle='#d63a2a';c.lineWidth=px(interp([[3.5,1.4],[7,4]]));c.beginPath();c.moveTo(tx,ty-L);c.lineTo(tx,ty-L*1.18);c.stroke();c.lineCap='round'}}
 // stations
 scrCtx(c);const lab=[];
 if(OSM.stn&&z>=2.4){const r=interp([[2.4,2.2],[4,3.4],[6,5]]);for(const sn of OSM.stn){const [x,y]=toScr(sn.x,sn.y);if(x<-10||y<-10||x>CV.W+10||y>CV.H+10)continue;if(sn.t>1&&z<3.6)continue;const col=['#98002e','#f8c300','#f37021','#da251d','#7a5aa8'][sn.t]||'#444';c.fillStyle=sn.f?'#eee':'#fff';c.strokeStyle=col;c.lineWidth=sn.t<=1?2.2:1.6;c.beginPath();c.arc(x,y,sn.t<=1?r:r*.8,0,7);c.fill();c.stroke();if((z>=3.4&&sn.t<=1)||(z>=4.6&&sn.t===2)||z>=5.8)lab.push({x:x+r+3,y:y+4,t:sn.n+(sn.f?' (future)':''),pri:sn.t<=1?60:40,sz:sn.t<=1?12:11,w:600,al:'left'})}}
 // places and landmarks
 const P3=st.v3;if(!TL&&(!$('#chkPlaces')||$('#chkPlaces').checked)){const badge=(x,y,e,sz)=>{c.fillStyle='rgba(255,255,255,.92)';c.strokeStyle='rgba(0,0,0,.18)';c.lineWidth=1;c.beginPath();c.arc(x,y,sz*.75,0,7);c.fill();c.stroke();c.font=`${sz}px system-ui,"Apple Color Emoji","Segoe UI Emoji"`;c.textAlign='center';c.textBaseline='middle';c.fillText(e,x,y+1)};
  const sz=interp([[2.2,11],[4,14],[6,17]]);
  if(z>=2.2){HOSP.forEach((h,k)=>{if(h[5]&&P3&&P3.hospOpen[k]>st.year)return;const [x,y]=toScr(...P(h[1],h[2]));if(x<0||y<0||x>CV.W||y>CV.H)return;badge(x,y,EMO.hosp,sz);if(z>=4.2)lab.push({x:x+sz,y:y+4,t:h[0],pri:30,sz:11,col:'#a5281b',al:'left'})});
   CAMPUS.forEach(cp=>{const [x,y]=toScr(...P(cp[1],cp[2]));if(x<0||y<0||x>CV.W||y>CV.H)return;badge(x,y,EMO.uni,sz);if(z>=4.2)lab.push({x:x+sz,y:y+4,t:cp[0],pri:30,sz:11,col:'#4a2f8a',al:'left'})});
   PLANT.forEach(p=>{if(p[2]==null)return;const [x,y]=toScr(...P(p[2],p[3]));badge(x,y,EMO[p[4]]||'⚡',sz);if(z>=3)lab.push({x:x+sz,y:y+4,t:p[1],pri:25,sz:11,al:'left'})});
   JOBSITE.forEach(j=>{const [x,y]=toScr(...P(j[1],j[2]));if(x<0||y<0||x>CV.W||y>CV.H)return;badge(x,y,EMO[j[5]]||'🏢',sz*.9);if(z>=4.4)lab.push({x:x+sz,y:y+4,t:j[0],pri:20,sz:10.5,al:'left'})})}
  if(z>=3.2)LM.forEach(l=>{const [x,y]=toScr(...P(l[1],l[2]));if(x<0||y<0||x>CV.W||y>CV.H)return;if(l[3]!=='tower'||z<3.5)badge(x,y,LMEMO[l[3]]||'📍',sz*1.1);lab.push({x,y:y+sz+6,t:l[0],pri:45,sz:11.5,it:1,al:'center'})})}
 // labels: cities, lakes, parks, roads
 if(!TL||true){const zl=z<3.2;ZD.forEach((d,i)=>{const [x,y]=toScr(...P(d.lo,d.la));const nm=i<4?d.name.split(' ')[0]:d.name.split(',')[0];if(z<4.2)lab.push({x,y:y-(zl?Math.sqrt(st.z[i].pop)*42*S()*clamp(1.6-z*.55,0,1):0)-6,t:nm,pri:100-i,sz:zl?14:16,w:700,al:'center',col:PAL.zoneInk,caps:z>=2})})}
 if(OSM.labels&&z>=2.2)OSM.labels.forEach(q=>{const [x,y]=toScr(q.x,q.y);lab.push({x,y,t:q.n,pri:35,sz:12,it:1,col:'#2e7bb0',al:'center'})});
 if(z>=4.4){const vv=[vb.x,vb.y,vb.x+vb.w,vb.y+vb.h];for(const p of OSM.parks){if(!p.n)continue;const cx=(p.bb[0]+p.bb[2])/2,cy=(p.bb[1]+p.bb[3])/2;if(cx<vv[0]||cx>vv[2]||cy<vv[1]||cy>vv[3])continue;if((p.bb[2]-p.bb[0])*S()<50&&!/Bear Creek|High Park/.test(p.n))continue;const [x,y]=toScr(cx,cy);lab.push({x,y,t:p.n,pri:28,sz:11,it:1,col:'#3d7a3a',al:'center'})}}
 const roadLab=[];if(z>=3.6){const vv=[vb.x,vb.y,vb.x+vb.w,vb.y+vb.h],seen=new Set();for(const rd of OSM.roads.filter(r=>r.n&&r.c>=(z>=4.8?0:0)&&(r.c<3||z>=5)&&r.len*S()>90&&r.bb[2]>=vv[0]&&r.bb[0]<=vv[2]&&r.bb[3]>=vv[1]&&r.bb[1]<=vv[3]).sort((a,b)=>a.c-b.c||b.len-a.len)){if(seen.has(rd.n)||roadLab.length>28)continue;let acc=0,k=1;for(;k<rd.pts.length;k++){acc+=Math.hypot(rd.pts[k][0]-rd.pts[k-1][0],rd.pts[k][1]-rd.pts[k-1][1]);if(acc>=rd.len/2)break}k=Math.min(k,rd.pts.length-1);const a=rd.pts[k-1],b=rd.pts[k];const [x,y]=toScr((a[0]+b[0])/2,(a[1]+b[1])/2);if(x<20||y<20||x>CV.W-20||y>CV.H-20)continue;let ang=Math.atan2(b[1]-a[1],b[0]-a[0]);if(ang>Math.PI/2)ang-=Math.PI;if(ang<-Math.PI/2)ang+=Math.PI;seen.add(rd.n);roadLab.push({x,y,t:rd.n,ang,pri:rd.c<=1?50:22,sz:rd.c<=1?11.5:10.5,col:PAL.ink2,al:'center',w:rd.c<=1?600:500})}}
 cvLabels(c,lab.concat(roadLab));
}
function uiBoxes(){const box=$('#mapbox');if(!box)return[];const r0=box.getBoundingClientRect();return['.layers','.maptools','.legend','.ticker','.scale','.banner:not([hidden])','.chip'].flatMap(s=>[...box.querySelectorAll(s)]).filter(e=>e.offsetParent).map(e=>{const r=e.getBoundingClientRect();return[r.left-r0.left-4,r.top-r0.top-4,r.right-r0.left+4,r.bottom-r0.top+4]})}
const LCD={'#a5281b':'#ff9c8f','#4a2f8a':'#c4b3ff','#2e7bb0':'#86c8ee','#3d7a3a':'#94d48f'};
function cvLabels(c,lab,free){const dk=PAL===PAL_D;lab.sort((a,b)=>b.pri-a.pri);const boxes=free?[]:uiBoxes();c.textBaseline='alphabetic';
 for(const L of lab){const f=`${L.it?'italic ':''}${L.w||500} ${L.sz}px Barlow,system-ui,sans-serif`;c.font=f;const t=L.caps?L.t.toUpperCase():L.t;const w=c.measureText(t).width+(L.caps?t.length*1.2:0),h=L.sz;let x0=L.al==='center'?L.x-w/2:L.x,y0=L.y-h;const pad=3;const bx=L.ang?[L.x-w/2*Math.abs(Math.cos(L.ang))-h,L.y-w/2*Math.abs(Math.sin(L.ang))-h,L.x+w/2*Math.abs(Math.cos(L.ang))+h,L.y+w/2*Math.abs(Math.sin(L.ang))+h]:[x0-pad,y0-pad,x0+w+pad,L.y+pad];
  if(boxes.some(b=>b[0]<bx[2]&&b[2]>bx[0]&&b[1]<bx[3]&&b[3]>bx[1]))continue;boxes.push(bx);
  c.save();c.translate(L.x,L.y);if(L.ang)c.rotate(L.ang);c.textAlign=L.al==='center'||L.ang?'center':'left';if(L.caps)c.letterSpacing='1.2px';c.lineJoin='round';c.strokeStyle=PAL.halo;c.lineWidth=3.5;c.strokeText(t,0,L.ang?4:0);c.fillStyle=(dk&&LCD[L.col])||L.col||PAL.ink;c.fillText(t,0,L.ang?4:0);c.restore()}}
/* ---------- dynamic layer: vehicles, follow, highlights ---------- */
function polyCum(pts){if(pts._cum)return pts._cum;const cum=[0];for(let i=1;i<pts.length;i++)cum.push(cum[i-1]+Math.hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1]));pts._cum=cum;return cum}
function along(pts,f){const cum=polyCum(pts),L=cum[cum.length-1]*f;let i=1;while(i<cum.length-1&&cum[i]<L)i++;const a=pts[i-1],b=pts[i],seg=cum[i]-cum[i-1]||1,t=(L-cum[i-1])/seg;return[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,Math.atan2(b[1]-a[1],b[0]-a[0])]}
const hsh=n=>{n=Math.imul(n^0x9e3779b9,0x85ebca6b);n^=n>>>13;n=Math.imul(n,0xc2b2ae35);return((n^n>>>16)>>>0)/4294967296};
const schemPts=new Map();function lpts(l){let p=schemPts.get(l.id);if(!p){p=l.pts.map(q=>P(q[0],q[1]));schemPts.set(l.id,p)}return p}
function cvDrawDyn(now){const c=CV.dyn.getContext('2d');scrCtx(c);c.clearRect(0,0,CV.W,CV.H);if(!st||!st.last)return;const z=ZL(),T=(now-CV.t0)/1000,s=S(),v=[vb.x-10,vb.y-10,vb.x+vb.w+10,vb.y+vb.h+10];
 const inV=(x,y)=>x>v[0]&&x<v[2]&&y>v[1]&&y<v[3];const n=nowFx();const flow=clamp(n.f,.08,1.3);const moving=speed>0&&!TL;
 worldCtx(c);const px=x=>x/s;
 if(moving&&OSM.ready){
  // cars on highways (and arterials when close)
  const cars=['#e74c3c','#3b5b92','#f1f1f1','#2c3e50','#95a5a6','#c0392b','#f5b041'];let nCar=0;const cw=px(interp([[1,2.2],[4,3.2],[6,5]]));
  for(const rd of OSM.roads){if(rd.c>1&&z<4)continue;if(rd.c===3)continue;if(rd.bb[2]<v[0]||rd.bb[0]>v[2]||rd.bb[3]<v[1]||rd.bb[1]>v[3])continue;const tti=liveTti(rd.z);const dens=(rd.c<=1?1:.35)*flow;const per=Math.max(1,Math.round(rd.len*s/(rd.c<=1?38:70)*dens));const spd=(rd.c<=1?22:10)/tti/Math.max(1,rd.len);
   for(let k=0;k<per&&nCar<900;k++){const h=hsh(rd.len*1000+k);let f=(h+T*spd*(.7+.6*hsh(k+7)))%1;const dir=hsh(k+3)<.5;if(dir)f=1-f;const [x,y,a]=along(rd.pts,f);if(!inV(x,y))continue;nCar++;c.fillStyle=cars[Math.floor(hsh(k+11)*cars.length)];if(z>=4){c.save();c.translate(x,y);c.rotate(a);c.fillRect(-cw,dir?px(1):-px(3),cw*2,px(2.2));c.restore()}else{c.beginPath();c.arc(x,y,cw*.5,0,7);c.fill()}}}
  // trains
  const tr=z>=2.6&&OSM.trk.length;const tsz=px(interp([[0,2.6],[3,3.6],[6,6]]));
  if(tr){OSM.trk.forEach((t,ti)=>{if(t.f||t.bb[2]<v[0]||t.bb[0]>v[2]||t.bb[3]<v[1]||t.bb[1]>v[3])return;const L=polyCum(t.pts);const len=L[L.length-1];const nT=Math.max(1,Math.round(len/35));const sp=(t.c===0?9:6)/len;for(let k=0;k<nT;k++){let f=(hsh(ti*31+k)+T*sp)%1;if(k%2)f=1-f;const [x,y,a]=along(t.pts,f);if(!inV(x,y))continue;c.save();c.translate(x,y);c.rotate(a);c.fillStyle='#fff';c.strokeStyle=TRKC[t.c]||'#333';c.lineWidth=px(1.6);const lw=tsz*(t.c===0?2.6:2);c.beginPath();c.roundRect(-lw,-tsz*.55,lw*2,tsz*1.1,tsz*.5);c.fill();c.stroke();c.restore()}})}
  else LINES.forEach((l,li)=>{if(!['subway','lrt','go','up','hsr'].includes(l.kind)||lineStatus(l)!=='open')return;const pts=lpts(l);const L=polyCum(pts),len=L[L.length-1];const nT=l.kind==='go'?2:3;const sp=(l.kind==='hsr'?30:l.kind==='go'?14:8)/len;for(let k=0;k<nT;k++){let f=(hsh(li*17+k)+T*sp)%2;f=f>1?2-f:f;const [x,y]=along(pts,f);if(!inV(x,y))continue;c.fillStyle='#fff';c.strokeStyle=l.color;c.lineWidth=px(2);c.beginPath();c.arc(x,y,tsz,0,7);c.fill();c.stroke()}});
  // buses on local routes
  if(z>=3.4&&$('#chkBus').checked)OSM.bus.forEach((b,bi)=>{if(b.bb[2]<v[0]||b.bb[0]>v[2]||b.bb[3]<v[1]||b.bb[1]>v[3])return;const L=polyCum(b.pts),len=L[L.length-1];if(len<3)return;const nB=Math.max(1,Math.round(len/25));for(let k=0;k<nB;k++){let f=(hsh(bi*13+k)+T*3/len)%1;const [x,y,a]=along(b.pts,f);if(!inV(x,y))continue;c.save();c.translate(x,y);c.rotate(a);c.fillStyle=OSM.agencies[b.a][1];c.fillRect(-px(4),-px(1.8),px(8),px(3.6));c.restore()}});
  // pedestrians and cyclists near stations when very close
  if(z>=5&&OSM.stn){const pr=px(1.6);OSM.stn.forEach((sn,si)=>{if(!inV(sn.x,sn.y)||sn.f)return;const crowd=Math.round(6+12*n.tp);for(let k=0;k<crowd;k++){const h=hsh(si*97+k),ang=h*6.283,R0=px(14+50*hsh(k+5));const ph=(T*.12+hsh(k+9))%1;const rr=R0*(k%2?ph:1-ph);c.fillStyle=k%5===0?'#2e9e5b':'#26323c';c.beginPath();c.arc(sn.x+Math.cos(ang)*rr,sn.y+Math.sin(ang)*rr,k%5===0?pr*1.2:pr,0,7);c.fill()}})}
 }
 // selected zone pulse
 if(selZone>=0&&z<3){const d=ZD[selZone],[x,y]=P(d.lo,d.la),r=Math.sqrt(st.z[selZone].pop)*42;c.strokeStyle='rgba(218,37,29,.8)';c.lineWidth=px(2.5);c.beginPath();c.arc(x,y,r*(1+.04*Math.sin(T*4)),0,7);c.stroke()}
 // follow a resident
 if(FOLLOW&&!TL){const a=st.agents.find(a=>a.id===FOLLOW.id);if(a){const hp=agentXY(a,'h'),wp=a.w!=null?agentXY(a,'w'):null;const col={car:'#d63a2a',transit:'#1f6fb2',walk:'#8a6d3b',bike:'#2e9e5b',wfh:'#7f8c8d'}[a.mode]||'#333';
  c.strokeStyle=col;c.lineWidth=px(3);c.beginPath();c.arc(hp[0],hp[1],px(8+2*Math.sin(T*3)),0,7);c.stroke();
  if(wp&&a.mode!=='wfh'){const mx=(hp[0]+wp[0])/2+(wp[1]-hp[1])*.15,my=(hp[1]+wp[1])/2-(wp[0]-hp[0])*.15;const q=(t)=>[(1-t)*(1-t)*hp[0]+2*(1-t)*t*mx+t*t*wp[0],(1-t)*(1-t)*hp[1]+2*(1-t)*t*my+t*t*wp[1]];
   c.setLineDash([px(7),px(5)]);c.beginPath();for(let k=0;k<=40;k++){const [x,y]=q(k/40);k?c.lineTo(x,y):c.moveTo(x,y)}c.stroke();c.setLineDash([]);const T2=agentTimes(a)||{ct:30,tt:40,d:10};const min=a.mode==='car'?T2.ct:a.mode==='transit'?T2.tt:a.mode==='walk'?T2.d/5*60:T2.d/16*60;const dur=Math.max(3,min/5);let ph=(T/dur)%2;ph=ph>1?2-ph:ph;const [x,y]=q(ph);c.fillStyle=col;c.strokeStyle='#fff';c.lineWidth=px(2);c.beginPath();c.arc(x,y,px(6),0,7);c.fill();c.stroke();
   c.fillStyle=PAL.land;c.strokeStyle=col;c.lineWidth=px(2.5);c.fillRect(wp[0]-px(6),wp[1]-px(6),px(12),px(12));c.strokeRect(wp[0]-px(6),wp[1]-px(6),px(12),px(12));
   scrCtx(c);const [sx,sy]=toScr(wp[0],wp[1]);cvLabels(c,[{x:sx,y:sy+24,t:`Work · ${Math.round(min)} min by ${({car:'car',transit:'transit',walk:'walking',bike:'bike'})[a.mode]||'car'}`,pri:99,sz:12,w:700,al:'center'}],1);worldCtx(c)}
  scrCtx(c);const [hx,hy]=toScr(hp[0],hp[1]);cvLabels(c,[{x:hx,y:hy-14,t:`${a.n}'s home`,pri:99,sz:12,w:700,al:'center'}],1)}}
 // weather particles
 scrCtx(c);try{const wx=today().wx;if(wx==='rain'||wx==='flood'||wx==='snow'||wx==='frz'){const sn=wx==='snow';c.strokeStyle=sn?'rgba(255,255,255,.85)':'rgba(120,150,190,.45)';c.fillStyle='rgba(255,255,255,.9)';c.lineWidth=1;c.beginPath();for(let k=0;k<160;k++){const x=(hsh(k)*CV.W+(sn?Math.sin(T+k)*10:T*60))%CV.W,y=(hsh(k+500)*CV.H+T*(sn?40:420))%CV.H;if(sn){c.moveTo(x+1.6,y);c.arc(x,y,1.6,0,7)}else{c.moveTo(x,y);c.lineTo(x-3,y+10)}}sn?c.fill():c.stroke()}}catch(e){}
}
/* ---------- loop, input ---------- */
let cvBaseKey='';
function cvFrame(now){requestAnimationFrame(cvFrame);if(!CV.on)return;cvSize();
 if(CV.vel&&!CV.drag){vb.x-=CV.vel[0]/S();vb.y-=CV.vel[1]/S();CV.vel[0]*=.9;CV.vel[1]*=.9;if(Math.abs(CV.vel[0])+Math.abs(CV.vel[1])<.3)CV.vel=null;CV.dirty=true}
 if(CV.zt){const k=.25;const f=Math.pow(CV.zt.f,k);const [cx,cy]=CV.zt.at;cvZoomAt(f,cx,cy);CV.zt.f/=f;if(Math.abs(Math.log(CV.zt.f))<.002)CV.zt=null}
 if(CV.dirty){CV.dirty=false;if(Math.abs(vb.h-vb.w*CV.H/CV.W)>1e-6)cvFit();cvDrawBase();scaleBar()}
 const busy=(speed>0&&!TL)||FOLLOW||selZone>=0||DRAW;if(busy||now-CV.lastFrame>500){if(now-CV.lastFrame>(ZL()>=3?33:45)){CV.lastFrame=now;cvDrawDyn(now)}}}
function cvZoomAt(f,wx,wy){const nw=clamp(vb.w*f,8,1600),nh=nw*CV.H/CV.W;vb.x=wx-(wx-vb.x)*nw/vb.w;vb.y=wy-(wy-vb.y)*nh/vb.h;vb.w=nw;vb.h=nh;CV.dirty=true}
function cvInit(){if(CV.on)return;const box=$('#mapbox');if(!box||!document.createElement('canvas').getContext)return;
 CV.base=document.createElement('canvas');CV.dyn=document.createElement('canvas');CV.base.className='cvmap';CV.dyn.className='cvmap cvdyn';CV.dyn.setAttribute('role','img');CV.dyn.setAttribute('aria-label','Map of the region: drag to pan, scroll or pinch to zoom');
 const svg=$('#map');box.insertBefore(CV.base,svg);box.insertBefore(CV.dyn,svg);svg.style.display='none';
 const tip=document.createElement('div');tip.className='cvtip';tip.hidden=true;box.appendChild(tip);CV.tip=tip;
 CV.on=true;cvSize();
 const el=CV.dyn,ptrs=new Map();let moved=0;
 const rel=e=>{const r=el.getBoundingClientRect();return[e.clientX-r.left,e.clientY-r.top]};
 el.addEventListener('wheel',e=>{e.preventDefault();const [sx,sy]=rel(e);const [wx,wy]=toWorld(sx,sy);const f=Math.exp(e.deltaY*(e.ctrlKey?.01:.0018));CV.zt={f:(CV.zt?CV.zt.f:1)*f,at:[wx,wy]};tip.hidden=true},{passive:false});
 el.addEventListener('dblclick',e=>{const [sx,sy]=rel(e);CV.zt={f:.5,at:toWorld(sx,sy)}});
 el.addEventListener('pointerdown',e=>{el.setPointerCapture(e.pointerId);ptrs.set(e.pointerId,rel(e));CV.vel=null;moved=0;if(ptrs.size===1)CV.drag={last:rel(e),t:performance.now(),v:[0,0]};else{CV.drag=null;const [a,b]=[...ptrs.values()];CV.pinch={d:Math.hypot(a[0]-b[0],a[1]-b[1]),m:toWorld((a[0]+b[0])/2,(a[1]+b[1])/2)}}tip.hidden=true});
 el.addEventListener('pointermove',e=>{const p=rel(e);if(ptrs.has(e.pointerId))ptrs.set(e.pointerId,p);
  if(CV.pinch&&ptrs.size>=2){const [a,b]=[...ptrs.values()];const d=Math.hypot(a[0]-b[0],a[1]-b[1]);if(d>0){const mid=[(a[0]+b[0])/2,(a[1]+b[1])/2];cvZoomAt(CV.pinch.d/d,CV.pinch.m[0],CV.pinch.m[1]);CV.pinch.d=d;const [wx,wy]=toWorld(mid[0],mid[1]);vb.x+=CV.pinch.m[0]-wx;vb.y+=CV.pinch.m[1]-wy}moved=9;return}
  if(CV.drag){const dx=p[0]-CV.drag.last[0],dy=p[1]-CV.drag.last[1];moved+=Math.abs(dx)+Math.abs(dy);vb.x-=dx/S();vb.y-=dy/S();const now=performance.now(),dt=Math.max(1,now-CV.drag.t);CV.drag.v=[dx*16/dt,dy*16/dt];CV.drag.last=p;CV.drag.t=now;CV.dirty=true;return}
  cvHover(p)});
 const up=e=>{ptrs.delete(e.pointerId);if(ptrs.size<2)CV.pinch=null;if(CV.drag&&ptrs.size===0){if(moved>6&&performance.now()-CV.drag.t<80)CV.vel=CV.drag.v;CV.drag=null;if(moved<=6)cvClick(rel(e))}};
 el.addEventListener('pointerup',up);el.addEventListener('pointercancel',up);el.addEventListener('pointerleave',()=>{tip.hidden=true});
 matchMedia('(prefers-color-scheme: dark)').addEventListener('change',()=>CV.dirty=true);
 requestAnimationFrame(cvFrame);
}
function cvHits(p){const out=[],z=ZL(),near=(x,y,r)=>{const [sx,sy]=toScr(x,y);return Math.hypot(sx-p[0],sy-p[1])<r};
 if(OSM.stn&&z>=2.4)for(const sn of OSM.stn)if(near(sn.x,sn.y,8))out.push({k:'stn',t:sn.n+(sn.f?' (future station)':''),d:['GO / UP station','Subway station','LRT station','Streetcar stop','Bus rapid transit'][sn.t]||'Station'});
 if((!$('#chkPlaces')||$('#chkPlaces').checked)&&z>=2.2){HOSP.forEach(h=>{const [x,y]=P(h[1],h[2]);if(near(x,y,11))out.push({k:'p',t:h[0],d:`Hospital · ${h[4]} beds`})});CAMPUS.forEach((cp,k)=>{const [x,y]=P(cp[1],cp[2]);if(near(x,y,11))out.push({k:'p',t:cp[0],d:`${cp[5]==='u'?'University':'College'} · ${st.v3?Math.round(st.v3.campus[k].k):cp[4]}k students`})});JOBSITE.forEach(j=>{const [x,y]=P(j[1],j[2]);if(near(x,y,10))out.push({k:'p',t:j[0],d:`About ${j[4]}k jobs`})});PLANT.forEach(pl=>{if(pl[2]==null)return;const [x,y]=P(pl[2],pl[3]);if(near(x,y,11))out.push({k:'p',t:pl[1],d:`${pl[5]} GW · ${pl[4]}`})});if(z>=3.2)LM.forEach(l=>{const [x,y]=P(l[1],l[2]);if(near(x,y,12))out.push({k:'p',t:l[0],d:'Landmark'})})}
 if(!out.length){const [wx,wy]=toWorld(p[0],p[1]);ZD.forEach((d,i)=>{const [x,y]=P(d.lo,d.la),r=Math.sqrt(st.z[i].pop)*42;if(Math.hypot(wx-x,wy-y)<r&&z<3.2){const mt=zoneMetric(i),m=st.last.m;out.push({k:'z',i,t:d.name,d:`${(st.z[i].pop).toFixed(2)}M people · ${Math.round(m.share[i]*100)}% transit · ${Math.round(m.avgT[i])} min commute · roads +${Math.round((st.tti[i]-1)*100)}%`})}})}
 return out}
function cvHover(p){const h=cvHits(p);const tip=CV.tip;if(!h.length){tip.hidden=true;CV.dyn.style.cursor='grab';return}const x=h[0];tip.innerHTML=`<b>${esc(x.t)}</b><span>${esc(x.d)}</span>`;tip.hidden=false;const W=CV.W;tip.style.left=Math.min(W-220,p[0]+14)+'px';tip.style.top=(p[1]+14)+'px';CV.dyn.style.cursor='pointer'}
function cvClick(p){const h=cvHits(p);const zh=h.find(x=>x.k==='z');if(zh){selZone=selZone===zh.i?-1:zh.i;CV.dirty=true;if(selZone>=0)toast(`<b>${esc(ZD[zh.i].name)}</b>${esc(zh.d)}`);return}if(h[0]){cvHover(p)}else if(selZone>=0){selZone=-1;CV.dirty=true}}
/* ---------- take over the old SVG drawing ---------- */
const _svgDrawStatic=drawStatic;
{const _ld=loadOSM;loadOSM=async function(){await _ld();if(OSM.ready){cvBuild();CV.dirty=true}}}
drawStatic=function(){CV.dirty=true};
drawLife=function(){};
scheduleDraw=function(){CV.dirty=true};scheduleStatic=function(){CV.dirty=true};
unitsPerPx=function(){return CV.W?vb.w/CV.W:1};
drawMap=function(){if(!st)return;CV.dirty=true;const lm={tti:'Congestion',share:'Transit share',growth:'Growth since 2026',commute:'Commute time',price:'Home prices',active:'Walking & cycling',cars:'Cars per household',lean:'Local politics',disp:'Displacement',flows:'Transit share'}[$('#selLayer').value]||'This map mode';const z=ZL();
 $('#legend').innerHTML=`<button class="legtog" aria-label="Show or hide legend">Legend</button><span><i style="background:#f8c300"></i>Subway</span><span><i style="background:#f37021"></i>LRT</span><span><i style="background:#98002e"></i>GO</span><span><i style="background:#111"></i>Alto</span><span><i style="background:linear-gradient(90deg,#2e9e5b,#d9941e,#d63a2a)"></i>Highways & ${esc(lm.toLowerCase())}: good → bad</span>${z>=3.3?'<span><i class="dash" style="background:#7a5aa8"></i>Local buses</span>':''}<span><i class="dash" style="background:#888"></i>Under construction</span>`;
 skyFx();followChip()};
{const _cm=compareModal;compareModal=function(){$('#map').style.display='';_svgDrawStatic(true);$('#map').style.display='none';_cm()}}
// zoom buttons animate
{const zb=(f)=>()=>{CV.zt={f,at:[vb.x+vb.w/2,vb.y+vb.h/2]}};setTimeout(()=>{const zi=$('#zIn'),zo=$('#zOut');if(zi)zi.onclick=zb(.6);if(zo)zo.onclick=zb(1.6);const za=$('#zAll');if(za)za.onclick=()=>{vb.w=1400;vb.x=0;vb.y=0;vb.h=1400*CV.H/CV.W;cvFit();CV.dirty=true}},0)}
document.addEventListener('click',e=>{if(e.target.closest('.legtog'))$('#legend').classList.toggle('min')});

/* ================= v4 interface polish ================= */
// KPI tiles with icons, sparklines and a pop when values change
const KPIDEF=[
 ['👥','Population',h=>h.pop,v=>v.toFixed(2)+'M',1,v=>v.toFixed(2)+'M'],
 ['⏱️','Avg commute',h=>h.avgT,v=>v.toFixed(1)+' min',0,v=>v.toFixed(1)+' min'],
 ['🚆','Transit share',h=>h.share*100,v=>v.toFixed(1)+'%',1,v=>v.toFixed(1)+' pts'],
 ['🚗','Rush-hour delay',h=>(h.tti-1)*100,v=>'+'+Math.round(v)+'%',0,v=>v.toFixed(0)+' pts'],
 ['🌫️','Transport CO₂',h=>h.co2,v=>v.toFixed(1)+' Mt',0,v=>v.toFixed(1)+' Mt'],
 ['🚲','Walk & bike',h=>h.act*100,v=>v.toFixed(1)+'%',1,v=>v.toFixed(1)+' pts'],
 ['💸','Household transport cost',h=>h.hhCost/1000,v=>'$'+v.toFixed(1)+'k/yr',0,v=>'$'+v.toFixed(1)+'k'],
 ['🏠','Avg home price',h=>h.homePrice,v=>'$'+v.toFixed(2)+'M',0,v=>'$'+v.toFixed(2)+'M'],
 ['🌾','Farmland paved',h=>h.farm,v=>Math.round(v)+' km²',0,v=>Math.round(v)+' km²'],
 ['🚑','Road deaths',h=>h.deaths,v=>Math.round(v)+'/yr',0,v=>v.toFixed(0)],
 ['🏦','Authority debt',h=>h.debt,v=>B(v),0,null],
 ['👍','Approval',h=>h.appr,v=>Math.round(v)+'%',1,v=>v.toFixed(0)+' pts']];
let kpiPrev=null;
function spark(vals,good){if(vals.length<2)return'';const lo=Math.min(...vals),hi=Math.max(...vals),r=hi-lo||1,n=vals.length;const pts=vals.map((v,i)=>`${(i/(n-1)*100).toFixed(1)},${(22-(v-lo)/r*20).toFixed(1)}`).join(' ');const up=vals[n-1]>=vals[0];const col=hi-lo<1e-9?'var(--mut)':(up===!!good?'var(--good)':'var(--bad)');return`<svg class="spark" viewBox="0 0 100 24" preserveAspectRatio="none" aria-hidden="true"><polyline points="${pts}" fill="none" stroke="${col}" stroke-width="1.8" vector-effect="non-scaling-stroke" stroke-linejoin="round"/></svg>`}
kpis=function(){
 const H=st.hist,h=H[H.length-1],h0=H[0];const step=Math.max(1,Math.ceil(H.length/40));
 const cur=KPIDEF.map(k=>k[2](h));
 $('#kpis').innerHTML=KPIDEF.map((k,j)=>{const v=cur[j],v0=k[2](h0),x=v-v0;let em='<em>&nbsp;</em>';if(k[5]&&Math.abs(x)>1e-9){const cls=(x>0)===!!k[4]?'up':'dn';em=`<em class="${cls}">${x>0?'▲':'▼'} ${k[5](Math.abs(x))} <small>since ${h0.y||2026}</small></em>`}
  const pop=kpiPrev&&Math.abs(kpiPrev[j]-v)>Math.abs(v)*.004+1e-6?' pop':'';const ser=H.filter((_,i)=>i%step===0||i===H.length-1).map(k[2]);
  return`<div class="kpi${pop}" title="${esc(k[1])}"><span><i class="ki">${k[0]}</i>${k[1]}</span><b class="num">${k[3](v)}</b>${em}${spark(ser,k[4])}</div>`}).join('');
 kpiPrev=cur};

// toasts get an icon from their text
{const _t=toast;toast=function(html,cls){const s=String(html).toLowerCase();const ic=/open|opens|ribbon|🎉/.test(s)?'🎉':/deficit|debt|austerity|bond/.test(s)?'💰':/strike|outage|blackout|flood|storm|crash|fire|derail/.test(s)?'⚠️':/election|premier|mayor|council|vote/.test(s)?'🗳️':/achievement|unlocked/.test(s)?'🏆':/hospital|paramedic/.test(s)?'🏥':'📰';_t(`<i class="ti">${ic}</i><div>${html}</div>`,cls)}}

// new-year flash on the map
let lastFlashYear=null;
function yearFlash(){if(!st||lastFlashYear===st.year)return;const first=lastFlashYear==null;lastFlashYear=st.year;if(first||TL)return;const box=$('#mapbox');if(!box)return;const el=document.createElement('div');el.className='yflash';const h=st.hist[st.hist.length-1],p=st.hist[st.hist.length-2];let sub='';if(h&&p){const d=(h.share-p.share)*100,dt=(h.tti-p.tti)*100;sub=`Transit ${d>=0?'▲':'▼'}${Math.abs(d).toFixed(1)} pts · Traffic ${dt<=0?'▼':'▲'}${Math.abs(dt).toFixed(0)} pts`}el.innerHTML=`${st.year}<small>${sub}</small>`;box.appendChild(el);setTimeout(()=>el.remove(),1700)}
{const _r=render;render=function(){_r();try{yearFlash()}catch(e){}}}

// button press feedback
document.addEventListener('pointerdown',e=>{const b=e.target.closest('.btn,.tabs button');if(!b)return;b.classList.remove('press');void b.offsetWidth;b.classList.add('press')});

// first-run guided tour
const TOUR=[
 [null,'Welcome to Rails or Roads','You run transport for the Greater Golden Horseshoe for the next 100 years. There is no win screen: at the end you see how an average household came out, compared with other strategies.'],
 ['#mapbox','The map is live','Drag to pan, scroll or pinch to zoom. Zoom all the way into downtown to see 3D buildings and moving trains, buses and cars. Highways turn red as they jam.'],
 ['.layers','Change what you see','Colour cities by congestion, transit share, home prices and more. Toggle buses, buildings, the Greenbelt and places like hospitals and campuses.'],
 ['#tabs','Make your plan','Set the roads-versus-transit budget split, fares, tolls and taxes in Your plan, then pick projects to build. Other tabs show cities, people, the economy, city systems and more.'],
 ['#speeds','Run the clock','Watch a day unfold hour by hour, or jump ahead a year or ten at a time. Rush hour, weather and holidays all change how the region moves.'],
 ['#kpis','Keep score','These tiles track how life is changing. Green means better than 2026, red means worse. Good luck!']];
function tour(k=0){document.querySelectorAll('.tourback,.tourcard').forEach(e=>e.remove());if(k>=TOUR.length){store.set('ror-tour-done',1);return}
 const [sel,t,b]=TOUR[k];const back=document.createElement('div');back.className='tourback';const card=document.createElement('div');card.className='tourcard';card.setAttribute('role','dialog');card.setAttribute('aria-label',t);
 card.innerHTML=`<div class="tstep">${k+1} of ${TOUR.length}</div><h3>${t}</h3><p>${b}</p><div class="tbtns"><button class="btn tskip">Skip tour</button><button class="btn go tnext">${k===TOUR.length-1?'Start playing':'Next'}</button></div>`;
 document.body.appendChild(back);document.body.appendChild(card);
 const el=sel&&document.querySelector(sel);if(el){el.scrollIntoView({block:'nearest'});const r=el.getBoundingClientRect();back.style.setProperty('--x',r.left-6+'px');back.style.setProperty('--y',r.top-6+'px');back.style.setProperty('--w',r.width+12+'px');back.style.setProperty('--h',r.height+12+'px');back.classList.add('spot');
  const cw=Math.min(340,innerWidth-32);let x=r.left+r.width/2-cw/2,y=r.bottom+14;if(y+200>innerHeight)y=Math.max(16,r.top-214);if(y<16||r.height>innerHeight*.6){y=Math.min(innerHeight-230,r.top+40)}card.style.left=clamp(x,16,innerWidth-cw-16)+'px';card.style.top=clamp(y,16,innerHeight-220)+'px'}
 else card.classList.add('center');
 card.querySelector('.tnext').onclick=()=>tour(k+1);card.querySelector('.tskip').onclick=()=>tour(TOUR.length);card.querySelector('.tnext').focus()}
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&document.querySelector('.tourcard'))tour(TOUR.length)});

/* ================= v5: grand-strategy layer (decisions, alerts, outliner, ledger, traits, ambitions, chronicle) ================= */
function v5Ensure(){if(!st.v5)st.v5={ev:null,seen:{},chron:[],amb:null,ambDone:[],evN:0}}
const rnd=(r,a)=>a[Math.floor(r()*a.length)];
const zn=i=>ZD[i].name.split(/[,&]/)[0].trim();
// ---- decision events: [id, icon, title, cond(y,r), text(ctx), options[[label, effect text, apply(ctx)]], default option]
const EVT=[
 ['strike','✊','Transit strike looming',y=>y>2027,c=>`The transit unions' contract runs out at midnight. They want raises that keep up with rents in the region. Riders are already stocking up on bike-share passes.`,[
  ['Settle generously','Costs $0.6B over the contract. Labour peace and a small approval bump.',c=>{st.debt+=.6;st.buzz+=1}],
  ['Offer a modest deal','Half the time they take it. Otherwise a two-week strike: ridership drops this year and people are angry.',c=>{if(c.r()<.5){st.shareShock-=.45;st.buzz-=2.5;news('The transit strike lasted two weeks before a deal was reached.')}else news('The unions narrowly accepted the modest offer.')}],
  ['Legislate them back to work','No strike, but trust drops: approval down and riders feel the system is on edge.',c=>{st.buzz-=3;if(st.v4)st.v4.safe-=3}]],0],
 ['bridge','🌉','Cracks found in a highway bridge',y=>true,c=>`Inspectors found serious cracking on a bridge carrying a highway through ${zn(c.i)}. It is safe for now, but not forever.`,[
  ['Close it and rebuild now','$0.35B and a summer of detours, but the backlog shrinks and the new bridge carries more traffic.',c=>{st.debt+=.35;st.buzz-=1.5;st.shareShock+=.12;st.k[c.i]*=1.01;if(st.v4)st.v4.backlog=Math.max(0,st.v4.backlog-.5)}],
  ['Patch it and keep it open','Cheap today. Adds to the repair backlog, which means slow zones later.',c=>{if(st.v4)st.v4.backlog+=1.5}]],0,r=>({i:Math.floor(r()*13)})],
 ['dev','🏗️','A developer offers to pay for a station',y=>LINES.some(l=>l.proj&&st.proj[l.proj]&&st.proj[l.proj].status==='building'),c=>`A developer will cover part of a new station on ${c.ln} if they can build three towers on top of it.`,[
  ['Accept, with affordable units','More homes and riders by the station. Some neighbours fight it, and rents nearby climb.',c=>{st.asc[c.i]+=.04;st.buzz-=.5;if(st.v4)st.v4.gent[c.i]=(st.v4.gent[c.i]||0)+.05}],
  ['Decline','Nothing changes. The neighbourhood stays as it is.',c=>{}]],0,r=>{const ls=LINES.filter(l=>l.proj&&st.proj[l.proj]&&st.proj[l.proj].status==='building');const l=rnd(r,ls);return{ln:l.name,i:l.zs?l.zs[Math.floor(l.zs.length/2)]:0}}],
 ['heat','🌡️','Heat wave buckles the rails',y=>y>2028,c=>`Day after day over 35°C. Rails are kinking, and trains are crawling through slow orders.`,[
  ['Fund a rail-cooling program','$0.2B for heat-proof track, rail paint and cooling systems. Fewer heat slowdowns from now on.',c=>{st.debt+=.2;if(st.v4)st.v4.backlog=Math.max(0,st.v4.backlog-.6)}],
  ['Ride it out','Slower trips this year and some riders switch to driving.',c=>{st.shareShock-=.2}]],0],
 ['olympics','🏅','A bid for the Olympics',y=>y>=2028&&y<=2034,c=>`City council wants to bid for the Summer Olympics. Supporters say it would fast-track transit. Critics point to Montreal's 30-year stadium debt.`,[
  ['Back the bid','$1.5B up front, a big approval boost, and transit gets a lasting boost downtown.',c=>{st.debt+=1.5;st.buzz+=3;st.asc[0]+=.05;st.asc[1]+=.03}],
  ['Stay out','No cost. Some say the region lacks ambition.',c=>{st.buzz-=.5}]],1],
 ['robotaxi','🤖','Robotaxis want the whole region',y=>y>2032,c=>`A robotaxi company wants permission to run driverless cars across the region. It offers cheap rides at first.`,[
  ['Allow them everywhere','Cheap rides pull people off transit and add empty cars circling the roads.',c=>{if(st.v4)st.v4.rh*=1.25;st.shareShock-=.15;st.buzz+=1}],
  ['Only as feeders to stations','Robotaxis connect suburbs to rapid transit. Ridership up a little.',c=>{for(let i=4;i<N;i++)st.asc[i]+=.012}],
  ['Ban them','Nothing changes. Tech supporters grumble.',c=>{st.buzz-=1}]],1],
 ['cyber','💻','Ransomware hits the fare system',y=>y>2027,c=>`Fare gates and Presto readers are down across the region. The hackers want payment in crypto.`,[
  ['Free rides while it is rebuilt','Costs fare revenue, but riders love it and some keep riding.',c=>{st.debt+=.08;st.shareShock+=.2;st.buzz+=1}],
  ['Pay the ransom','Quick and cheap, and very unpopular. Delivery reform takes a hit.',c=>{st.debt+=.03;st.buzz-=2.5;st.reform=Math.max(0,st.reform-.02)}]],0],
 ['widen','🛣️','A suburb demands a wider highway',y=>true,c=>`${zn(c.i)} council says gridlock is strangling local business and wants the highway widened.`,[
  ['Promise a widening','Roads get more capacity, which fills up again within a few years. $0.5B.',c=>{st.debt+=.5;st.k[c.i]*=1.03;st.buzz+=1.5}],
  ['Offer express buses instead','$0.1B. A smaller win for drivers but more people ride.',c=>{st.debt+=.1;st.asc[c.i]+=.03}],
  ['Say no','Free, but the mayor will remember it.',c=>{st.buzz-=1.5}]],1,r=>({i:6+Math.floor(r()*(N-6))})],
 ['storm','❄️','Snow budget blown in January',y=>true,c=>`Three big storms in a row. The winter maintenance budget is gone before February.`,[
  ['Borrow to keep plowing','$0.15B. Roads and bus routes stay clear.',c=>{st.debt+=.15}],
  ['Cut overnight service','Saves money. Night workers are stuck, and approval dips.',c=>{st.buzz-=1;if(st.v4)st.v4.safe-=1}]],0],
 ['shelter','🏚️','People sheltering in stations',y=>st.v4&&st.v4.safe<55,c=>`With shelters full, more people are sleeping in stations. Riders are uneasy and outreach groups say they need help.`,[
  ['Fund outreach workers','$0.3B over a few years. Riders feel safer and people get housed.',c=>{st.debt+=.3;if(st.v4)st.v4.safe+=6}],
  ['Send in police','Cheaper. Safety improves a little, but it is controversial.',c=>{if(st.v4)st.v4.safe+=3;st.buzz-=1}]],0],
 ['audit','🔍','Ottawa offers a delivery audit',y=>y>2027,c=>`The federal government will send its project experts to audit Metrolinx's delivery, if Ontario agrees.`,[
  ['Accept the audit','Some embarrassment now, but future projects slip less.',c=>{st.reform=Math.min(1,st.reform+.06);st.buzz-=1}],
  ['Decline','No change.',c=>{}]],0],
 ['bike','🚲','Bike lanes on a main street',y=>true,c=>`Cyclists want protected lanes on a main street in ${zn(c.i)}. Some businesses fear losing parking.`,[
  ['Build them','More people walk and cycle. A loud fight at council.',c=>{st.debt+=.04;st.asc[c.i]+=.01;if(st.z[c.i].bike!=null)st.z[c.i].bike+=.006;st.buzz-=.5}],
  ['Keep the parking','Drivers and shop owners are pleased.',c=>{st.buzz+=.5}]],0,r=>({i:Math.floor(r()*N)})]
];
function v5Year(){v5Ensure();const V=st.v5,y=st.year,r=R(st.seed,'v5ev',y);
 if(V.ev)resolveEv(V.ev.def,true);
 if(r()<.55){const ok=EVT.filter(e=>(V.seen[e[0]]||0)<y-6&&e[3](y,r));if(ok.length){const e=rnd(r,ok);const ctx=e[7]?e[7](r):{};V.seen[e[0]]=y;V.ev={id:e[0],y,ctx,def:e[6]};V.evN++;if(typeof batchBusy!=='undefined'&&batchBusy)resolveEv(e[6],true)}}
 ambitionYear()}
function resolveEv(k,auto){const V=st.v5,E=V.ev;if(!E)return;const e=EVT.find(x=>x[0]===E.id);V.ev=null;if(!e)return;const o=e[5][k]||e[5][0];const ctx={...E.ctx,r:R(st.seed,'v5o',E.y)};try{o[2](ctx)}catch(err){}
 V.chron.unshift({y:E.y,ic:e[1],t:e[2],c:o[0],auto:!!auto});if(V.chron.length>80)V.chron.length=80;if(!auto)news(`${e[2]}: you chose "${o[0]}".`)}
function evWindow(){v5Ensure();const E=st.v5.ev;let box=$('#evbox');if(!E){if(box)box.remove();return}if(st.over||TL)return;const e=EVT.find(x=>x[0]===E.id);if(!e)return;
 if(box&&box.dataset.k===E.id+E.y)return;if(!box){box=document.createElement('div');box.id='evbox';document.body.appendChild(box)}box.dataset.k=E.id+E.y;if(speed>0)setSpeed(0);
 box.innerHTML=`<div class="evcard" role="dialog" aria-label="${esc(e[2])}"><div class="evart"><span>${e[1]}</span><small>${E.y}</small></div><div class="evbody"><h3>${esc(e[2])}</h3><p>${esc(e[4](E.ctx))}</p>${e[5].map((o,k)=>`<button class="evopt" data-k="${k}"><b>${esc(o[0])}</b><span>${esc(o[1])}</span></button>`).join('')}<p class="evnote">Your advisors lean towards "${esc(e[5][E.def][0])}". The game is paused until you choose.</p></div></div>`;
 box.onclick=ev=>{const b=ev.target.closest('.evopt');if(!b)return;resolveEv(+b.dataset.k,false);box.remove();toast(`<b>${esc(e[2])}</b>${esc(e[5][+b.dataset.k][0])}`);render()}}
// ---- ambitions (long-term goals with a deadline)
const AMB=[
 ['commute','⏱️','Shorter commutes','Cut the average commute by 3 minutes',()=>st.hist[0].avgT-3,h=>h.avgT,0],
 ['share','🚆','A transit region','Reach a 25% transit share',()=>.25,h=>h.share,1],
 ['co2','🌿','Clean air','Cut transport CO₂ by a third',()=>st.hist[0].co2*.67,h=>h.co2,0],
 ['debt','🏦','Pay as you go','Keep authority debt under $15B',()=>15,h=>h.debt,0],
 ['delay','🚗','Unjam the roads','Bring rush-hour delay under +25%',()=>1.25,h=>h.tti,0],
 ['active','🚲','Walkable cities','Get walking and cycling to 9% of trips',()=>.09,h=>h.act,1]];
function ambitionYear(){const V=st.v5,a=V.amb,h=st.hist[st.hist.length-1];if(!a||!h)return;const d=AMB.find(x=>x[0]===a.id);const v=d[5](h),ok=d[6]?v>=a.goal:v<=a.goal;
 if(ok){V.ambDone.push({id:a.id,y:st.year,ok:true});V.amb=null;st.buzz+=4;V.chron.unshift({y:st.year,ic:'🏆',t:'Ambition achieved: '+d[2],c:d[3]});news(`Ambition achieved: ${d[2]}! ${d[3]}.`);toast(`<b>🏆 Ambition achieved</b>${esc(d[3])}`,'big')}
 else if(st.year>=a.by){V.ambDone.push({id:a.id,y:st.year,ok:false});V.amb=null;st.buzz-=2;V.chron.unshift({y:st.year,ic:'⌛',t:'Ambition missed: '+d[2],c:d[3]});news(`Ambition missed: ${d[2]}. Voters noticed.`)}}
function pickAmbition(id){v5Ensure();const d=AMB.find(x=>x[0]===id);st.v5.amb={id,goal:d[4](),by:st.year+20,from:st.year};render()}
function ambCard(){v5Ensure();const V=st.v5,a=V.amb,h=st.hist[st.hist.length-1];
 if(a){const d=AMB.find(x=>x[0]===a.id);const v0=d[5](st.hist.find(x=>x.y===a.from)||st.hist[0]),v=d[5](h);const p=clamp((v-v0)/((a.goal-v0)||1e-9),0,1);return`<div class="sec amb"><h3>${d[1]} Ambition: ${esc(d[2])}</h3><p class="note">${esc(d[3])} by ${a.by}. Hit it for a big approval boost; miss it and voters remember.</p><div class="prog"><i style="width:${Math.round(p*100)}%"></i></div><p class="note">${Math.round(p*100)}% of the way · ${a.by-st.year} years left</p></div>`}
 return`<div class="sec amb"><h3>Choose an ambition</h3><p class="note">Pick one long-term goal for the next 20 years. Achieving it gives a big approval boost.</p><div class="daybtns">${AMB.filter(x=>!V.ambDone.some(d=>d.id===x[0]&&d.ok)).map(x=>`<button class="btn" data-amb="${x[0]}" title="${esc(x[3])}">${x[1]} ${esc(x[2])}</button>`).join('')}</div></div>`}
{const _pp=planPane;planPane=function(){return ambCard()+_pp()}}
$('#pane').addEventListener('click',e=>{const b=e.target.closest('[data-amb]');if(b)pickAmbition(b.dataset.amb)});
// ---- leader traits (from each player's personality)
function traitsOf(kind,o){const t=[];
 if(kind==='city'){if(o.lean>.6)t.push(['🚆','Transit champion','Pushes local money towards buses and rail']);else if(o.lean<.4)t.push(['🚗','Car country','Prefers road widenings and parking']);else t.push(['⚖️','Pragmatist','Splits the difference between roads and transit']);
  if(o.nimby>.6)t.push(['🏡','Neighbourhood guardian','Resists towers and upzoning']);else if(o.nimby<.4)t.push(['🏗️','Builder','Welcomes density near stations']);
  if(o.tax<1.6)t.push(['✂️','Tax cutter','Keeps the levy low, even when service suffers']);else if(o.tax>2.4)t.push(['💰','Big spender','Raises the levy to fund service']);
  if(o.deficit>0)t.push(['📉','In the red','Running a deficit; cuts may follow'])}
 else if(kind==='prov'){t.push(o.party==='PC'?['🛣️','Highway builder','Favours highways and subways, opposes tolls and new taxes']:o.party==='NDP'?['🚌','Transit first','Funds operations and transit expansion']:o.party==='GRN'?['🌿','Green','Puts climate and farmland first']:['🏛️','Centrist','Balanced capital plans, open to pricing']);if((o.appr||50)<40)t.push(['😬','Embattled','Low approval; may avoid unpopular choices'])}
 else if(kind==='fed'){t.push(o.party==='CON'?['🛠️','Back to basics','Smaller federal transit fund, more roads']:['🏙️','Urbanist','Big federal transit fund tied to housing']);if((o.imm||1)>1.05)t.push(['🌍','Open door','High immigration targets'])}
 return t}
const chips=t=>t.map(x=>`<span class="trait" title="${esc(x[2])}">${x[0]} ${esc(x[1])}</span>`).join('');
{const _pl=playersPane;playersPane=function(){const html=_pl();const tr=[['Ontario',traitsOf('prov',st.prov)],['Canada',traitsOf('fed',st.fed)]].concat(CITIES.map((c,ci)=>[c.name,traitsOf('city',st.city[ci])]));
 return`<div class="sec"><h3>Leader traits</h3><p class="note">Each player's personality shapes what they do. Hover a trait to see how.</p>${tr.map(([n,t])=>`<div class="trow"><b>${esc(n)}</b><span>${chips(t)}</span></div>`).join('')}</div>`+html}}
// ---- alerts in the header
function alertsUI(){let el=$('#alerts');if(!el){el=document.createElement('div');el.id='alerts';el.className='alerts';const yr=$('#clock').parentElement;yr.after(el)}
 const A=[],h=st.hist[st.hist.length-1],y=st.year,V3=st.v3,V4=st.v4;
 if(st.v5&&st.v5.ev)A.push(['📜','Decision waiting','A decision needs your answer','ev']);
 if(h.debt>40)A.push(['💸','Debt is high',`Authority debt is ${B(h.debt)}. Interest eats into building money.`,'plan']);
 const ne=Math.min(st.prov.next||9999,st.fed.next||9999);if(ne-y<=1)A.push(['🗳️','Election soon',`An election is due by ${ne}. A new government can cancel projects.`,'players']);
 const late=Object.entries(st.proj).filter(([id,s])=>s.status==='building'&&s.official&&y>s.official);if(late.length)A.push(['🚧',`${late.length} project${late.length>1?'s':''} late`,late.slice(0,3).map(([id])=>PI[id]?PI[id].name:id).join(', '),'proj']);
 if(V3&&V3.margin!=null&&V3.margin<.12)A.push(['⚡','Power is tight','Electricity reserve margin is low; blackouts are possible.','systems']);
 if(st.crowd>1.08)A.push(['🥵','Trains packed',`Downtown transit is ${Math.round(st.crowd*100)}% of comfortable capacity.`,'proj']);
 if(V4&&V4.safe<45)A.push(['🛡️','Riders feel unsafe','Perceived safety is low; some riders are driving instead.','life']);
 if(V4&&V4.slowKm>20)A.push(['🔧','Slow zones',`${Math.round(V4.slowKm)} km of track under slow orders.`,'life']);
 if(st.approval<40)A.push(['📉','Approval low',`Approval is ${Math.round(st.approval)}%.`,'players']);
 if(st.v5&&!st.v5.amb&&y<st.horizon-20)A.push(['🎯','No ambition set','Pick a 20-year ambition in Your plan.','plan']);
 el.innerHTML=A.map(a=>`<button class="alert" data-go="${a[3]}" title="${esc(a[1]+': '+a[2])}" aria-label="${esc(a[1])}">${a[0]}</button>`).join('')}
document.addEventListener('click',e=>{const b=e.target.closest('.alert');if(!b)return;const g=b.dataset.go;if(g==='ev'){const x=$('#evbox');if(x)x.remove();evWindow();return}const t=document.querySelector(`#tabs button[data-t="${g}"]`);if(t)t.click()});
// ---- outliner on the map
let outOpen=null;
function outlinerUI(){const box=$('#mapbox');let el=$('#outliner');if(!el){el=document.createElement('div');el.id='outliner';el.className='outliner';box.appendChild(el);el.addEventListener('click',onOut)}
 if(outOpen===null)outOpen=innerWidth>1000&&box.clientWidth>700;
 const bl=Object.entries(st.proj).filter(([id,s])=>s.status==='building'&&PI[id]).map(([id,s])=>({id,p:PI[id],s,pr:projProgress(id)})).sort((a,b)=>b.pr-a.pr);
 const V=st.v5,a=V&&V.amb?AMB.find(x=>x[0]===V.amb.id):null;
 el.innerHTML=`<button class="otog" aria-expanded="${outOpen}">Outliner ${outOpen?'▾':'▸'}</button>${outOpen?`<div class="obody">${a?`<div class="oh">Ambition</div><div class="orow"><span>${a[1]} ${esc(a[2])}</span><em>by ${V.amb.by}</em></div>`:''}<div class="oh">Under construction (${bl.length})</div>${bl.slice(0,8).map(x=>`<button class="orow" data-fly="${x.id}"><span>${esc(x.p.name)}</span><em>${x.s.official?'due '+x.s.official:''}</em><i style="--p:${Math.round(x.pr*100)}%"></i></button>`).join('')||'<div class="orow"><span>Nothing yet</span></div>'}${bl.length>8?`<div class="orow"><span>+${bl.length-8} more in Projects</span></div>`:''}<div class="oh">Next elections</div><div class="orow"><span>🗳️ Ontario</span><em>by ${st.prov.next}</em></div><div class="orow"><span>🗳️ Canada</span><em>${st.fed.next}</em></div></div>`:''}`}
function onOut(e){if(e.target.closest('.otog')){outOpen=!outOpen;outlinerUI();return}const f=e.target.closest('[data-fly]');if(f)flyTo(f.dataset.fly)}
function flyTo(id){const l=LINE_BY_PROJ[id],h=HW_BY_PROJ[id];const pts=(l||h)?(l||h).pts.map(q=>P(q[0],q[1])):null;if(!pts||!pts.length)return;let x0=1e9,y0=1e9,x1=-1e9,y1=-1e9;pts.forEach(([x,y])=>{x0=Math.min(x0,x);y0=Math.min(y0,y);x1=Math.max(x1,x);y1=Math.max(y1,y)});
 const tw=clamp(Math.max((x1-x0)*1.4,(y1-y0)*1.4*CV.W/CV.H,40),40,1400);const cx=(x0+x1)/2,cy=(y0+y1)/2;const s0={x:vb.x+vb.w/2,y:vb.y+vb.h/2,w:vb.w},t0=performance.now();
 const anim=now=>{const k=clamp((now-t0)/700,0,1),e=k<.5?2*k*k:1-Math.pow(-2*k+2,2)/2;const w=Math.exp(Math.log(s0.w)+(Math.log(tw)-Math.log(s0.w))*e);vb.w=w;vb.h=w*CV.H/CV.W;vb.x=s0.x+(cx-s0.x)*e-w/2;vb.y=s0.y+(cy-s0.y)*e-vb.h/2;CV.dirty=true;if(k<1)requestAnimationFrame(anim)};requestAnimationFrame(anim);
 {const o=st.proj[id].official;toast(`<b>${esc(PI[id].name)}</b>${o&&st.year>o?`Running late: it was due in ${o}`:`${Math.round(projProgress(id)*100)}% of the way to its ${o?o+' ':''}opening`}`)}}
// ---- ledger (all areas, sortable) + chronicle
let ledSort=['pop',-1];
function ledger(){const m=st.last.m;const rows=ZD.map((d,i)=>({n:d.name,pop:st.z[i].pop,g:st.z[i].pop/ZD[i].pop-1,jobs:st.z[i].jobs,share:m.share[i],t:m.avgT[i],tti:st.tti[i]-1,price:homePrice(i),act:m.act[i]}));
 const cols=[['n','Area',v=>esc(v)],['pop','People',v=>v.toFixed(2)+'M'],['g','Growth',v=>(v>=0?'+':'')+Math.round(v*100)+'%'],['jobs','Jobs',v=>v.toFixed(2)+'M'],['share','Transit',v=>Math.round(v*100)+'%'],['act','Walk/bike',v=>Math.round(v*100)+'%'],['t','Commute',v=>Math.round(v)+' min'],['tti','Road delay',v=>'+'+Math.round(v*100)+'%'],['price','Home price',v=>'$'+v.toFixed(2)+'M']];
 const [k,dir]=ledSort;rows.sort((a,b)=>(typeof a[k]==='string'?a[k].localeCompare(b[k]):a[k]-b[k])*dir);
 const V=st.v5||{chron:[]};const H=st.hist.filter((h,i)=>i%10===0||i===st.hist.length-1);
 $('#modal').innerHTML=`<div class="modal" id="ledM"><div class="card wide ledger"><div class="ledhead"><h2>📒 The Ledger</h2><button class="btn" id="ledX">Close</button></div>
 <h3>Every area, ${st.year}</h3><p class="note">Click a column to sort.</p><div class="scroll"><table class="ltab"><thead><tr>${cols.map(c=>`<th data-s="${c[0]}" class="${c[0]===k?'on':''}">${c[1]}${c[0]===k?(dir<0?' ▼':' ▲'):''}</th>`).join('')}</tr></thead><tbody>${rows.map(r=>`<tr>${cols.map(c=>`<td>${c[2](r[c[0]])}</td>`).join('')}</tr>`).join('')}</tbody></table></div>
 <h3>The region over time</h3><div class="scroll"><table class="ltab"><thead><tr><th>Year</th><th>People</th><th>Transit</th><th>Commute</th><th>Road delay</th><th>CO₂</th><th>Debt</th><th>Approval</th></tr></thead><tbody>${H.map(h=>`<tr><td>${h.y}</td><td>${h.pop.toFixed(1)}M</td><td>${(h.share*100).toFixed(1)}%</td><td>${h.avgT.toFixed(1)} min</td><td>+${Math.round((h.tti-1)*100)}%</td><td>${h.co2.toFixed(1)} Mt</td><td>${B(h.debt)}</td><td>${Math.round(h.appr)}%</td></tr>`).join('')}</tbody></table></div>
 <h3>Chronicle</h3><p class="note">The big decisions and turning points of your time in charge.</p><ul class="chron">${V.chron.length?V.chron.slice(0,30).map(c=>`<li><b>${c.y}</b> ${c.ic} ${esc(c.t)} <span>· ${esc(c.c)}${c.auto?' (decided by advisors)':''}</span></li>`).join(''):'<li>Nothing yet. Play a few years.</li>'}</ul></div></div>`;
 $('#ledX').onclick=()=>$('#modal').innerHTML='';$('#ledM').onclick=e=>{const th=e.target.closest('th[data-s]');if(th){const s=th.dataset.s;ledSort=[s,ledSort[0]===s?-ledSort[1]:(s==='n'?1:-1)];ledger()}else if(e.target.id==='ledM')$('#modal').innerHTML=''}}
// ---- "why did this change?" tooltips on the score tiles
function whyLines(j){const H=st.hist,h=H[H.length-1],p=H[H.length-2]||h,L=[],op=(st.justOpened||[]).map(id=>PI[id]);const V4=st.v4,V3=st.v3;
 const opT=op.filter(x=>x&&x.side==='t'),opR=op.filter(x=>x&&x.side!=='t');
 const add=(c,t)=>{if(c)L.push(t)};
 switch(KPIDEF[j][1]){
  case 'Transit share':add(opT.length,'＋ New service opened: '+opT.map(x=>x.name).join(', '));add(st.shareShock<-.08,'－ Disruption this year (strike, outages or bad weather)');add(st.shareShock>.08,'＋ A one-off boost to riding this year');add(h.tti>p.tti+.005,'＋ Worse traffic pushes some drivers onto transit');add(st.pol.fare>3.5,'－ Fares are high');add(st.pol.toll>0||st.pol.cordon>0,'＋ Road pricing makes driving cost more');add(V4&&V4.safe<50,'－ Riders feel less safe');add(V4&&V4.slowKm>15,'－ Slow zones make trips longer');add((st.remote||1)>1.1,'－ More people work from home');add(V4&&V4.rh>.5,'－ Ride-hail and robotaxis take trips');break;
  case 'Rush-hour delay':add(opR.length,'－ New road capacity: '+opR.map(x=>x.name).join(', '));add(h.pop>p.pop,'＋ More people and jobs ('+((h.pop-p.pop)*1000).toFixed(0)+'k more people)');add(st.pol.toll>0||st.pol.cordon>0,'－ Road pricing keeps traffic moving');add(V4&&V4.cdis&&V4.cdis.some(x=>x>.01),'＋ Construction lane closures');add(h.share>p.share,'－ More trips on transit');add(V4&&V4.ecom>.12,'＋ Delivery vans');break;
  case 'Avg commute':add(h.tti>p.tti,'＋ Slower roads');add(h.tti<p.tti,'－ Faster roads');add(opT.length,'－ New transit: '+opT.map(x=>x.name).join(', '));add(h.pop>p.pop,'＋ Growth spreads homes further from jobs');break;
  case 'Authority debt':add(st.pol.borrow>0,'＋ You are borrowing for building');add(h.debt>p.debt,'＋ Spending ran ahead of revenue by '+B(h.debt-p.debt));add(h.debt<p.debt,'－ Paying debt down');add(st.aust,'Austerity is in force to control debt');break;
  case 'Approval':add((st.buzz||0)>.5,'＋ Recent good news and ribbon cuttings');add((st.buzz||0)<-.5,'－ Recent bad news and unpopular choices');add(h.tti>p.tti+.01,'－ Traffic is getting worse');add(h.avgT<p.avgT,'＋ Commutes got shorter');add(st.aust,'－ Service cuts from austerity');break;
  case 'Transport CO₂':add(h.share>p.share,'－ More transit trips');add((st.evShift||0)>0,'－ Electric cars are spreading');add(h.pop>p.pop,'＋ More people driving');break;
  case 'Avg home price':add(h.pop>p.pop,'＋ Population growth outpaces building');add(op.length,'＋ New lines raise nearby values');break;
  default:add(h.pop>p.pop,'Population grew by '+((h.pop-p.pop)*1000).toFixed(0)+'k')}
 return L}
let kTip=null;
document.addEventListener('pointerover',e=>{const k=e.target.closest('.kpi');if(!k){if(kTip)kTip.hidden=true;return}const j=[...k.parentElement.children].indexOf(k);if(j<0||!st.hist.length)return;
 if(!kTip){kTip=document.createElement('div');kTip.className='ktip';document.body.appendChild(kTip)}const H=st.hist,h=H[H.length-1],p=H[H.length-2]||h,d=KPIDEF[j];const L=whyLines(j);
 kTip.innerHTML=`<b>${d[0]} ${esc(d[1])}</b><div class="kv">${H.length>1?`${p.y}: ${d[3](d[2](p))} → ${h.y}: ${d[3](d[2](h))}`:d[3](d[2](h))}</div>${L.length?`<div class="kh">Why it changed</div>${L.slice(0,5).map(x=>`<div class="kl">${esc(x)}</div>`).join('')}`:'<div class="kl">No big changes this year.</div>'}`;
 kTip.hidden=false;const r=k.getBoundingClientRect();const w=280;kTip.style.left=clamp(r.left,8,innerWidth-w-8)+'px';kTip.style.top=(r.top>220?r.top-8:r.bottom+8)+'px';kTip.style.transform=r.top>220?'translateY(-100%)':'none'});
// ---- map modes: icon bar on the map, number keys 1 to 9, two new modes
{const sel=$('#selLayer');[['lean','Colour: local politics'],['disp','Colour: displacement']].forEach(([v,t])=>{const o=document.createElement('option');o.value=v;o.textContent=t;sel.appendChild(o)})}
{const _zm=zoneMetric;zoneMetric=function(i){const v=$('#selLayer').value;if(v==='lean'){const ci=CITY_OF?CITY_OF[i]:-1;const c=ci!=null&&ci>=0?st.city[ci]:null;const l=c?c.lean:.5;return{t:1-l,label:l>.55?'Transit-leaning council':l<.4?'Roads-leaning council':'Centrist council'}}if(v==='disp'){const d=st.v4?st.v4.displaced[i]||0:0;return{t:d/.05,label:Math.round(d*1000)+'k people displaced'}}return _zm(i)}}
const MM=[['tti','🚗','Congestion'],['share','🚆','Transit share'],['commute','⏱️','Commute'],['growth','📈','Growth'],['price','🏠','Home prices'],['active','🚲','Walk & bike'],['cars','🚙','Cars per household'],['lean','🏛️','Local politics'],['disp','🏚️','Displacement']];
function mapModesUI(){const lay=$('.layers');let el=$('#mmodes');if(!el){el=document.createElement('div');el.id='mmodes';el.className='mmodes';el.setAttribute('role','toolbar');el.setAttribute('aria-label','Map modes');lay.insertBefore(el,lay.firstChild);el.onclick=e=>{const b=e.target.closest('button');if(b)setMode(b.dataset.m)}}
 const cur=$('#selLayer').value;el.innerHTML=MM.map((m,k)=>`<button data-m="${m[0]}" aria-pressed="${m[0]===cur}" title="${m[2]} (key ${k+1})">${m[1]}</button>`).join('')+`<span>${MM.find(m=>m[0]===cur)?.[2]||''}</span>`}
function setMode(v){$('#selLayer').value=v;CV.modeT=performance.now();render()}
document.addEventListener('keydown',e=>{if(e.target.closest('input,select,textarea')||e.metaKey||e.ctrlKey||e.altKey)return;const k=+e.key;if(k>=1&&k<=MM.length){setMode(MM[k-1][0])}else if(e.key===' '&&!$('#evbox')){e.preventDefault();setSpeed(speed>0?0:1)}else if(e.key==='l'||e.key==='L')ledger()});
// ---- hooks
{const _r=render;render=function(){_r();try{v5Ensure();alertsUI();outlinerUI();mapModesUI();evWindow()}catch(err){console.warn(err)}}}
// ---- voter groups: who is happy with you and why
function voterGroups(){const H=st.hist,h=H[H.length-1],h0=H[0],V4=st.v4;const s=x=>Math.round(clamp(50+x,3,97));
 return[['🚗','Drivers',s(-(h.tti-h0.tti)*150-(h.hhCost-h0.hhCost)/150),'Care about road delay and the cost of driving'],
  ['🚆','Transit riders',s((h.share-h0.share)*300-((st.crowd||1)-1)*80+(V4?(V4.safe-V4.safe0)*.8:0)-(st.pol.fare-3.3)*8),'Care about service, crowding, safety and fares'],
  ['🚲','Walkers & cyclists',s((h.act-h0.act)*600),'Care about safe streets and bike lanes'],
  ['👵','Seniors',s(V4?(V4.access-.94)*200+(V4.safe-V4.safe0)*.6-(V4.wt-V4.wt0)*1.5:0),'Care about accessible transit and safety'],
  ['🏠','Young renters',s(-(h.homePrice-h0.homePrice)*40+(h.share-h0.share)*100),'Care about rents, home prices and cheap ways to get around'],
  ['💼','Business',s(-(h.tti-h0.tti)*100+(h.pop/h0.pop-1)*30),'Care about growth and goods moving on time'],
  ['🧾','Taxpayers',s(-h.debt*.4),'Care about debt and taxes']]}
{const _pl=playersPane;playersPane=function(){const g=voterGroups();return`<div class="sec"><h3>Voter groups</h3><p class="note">How each group feels about the region's direction since ${st.hist[0].y}. They add up to your approval.</p>${g.map(x=>`<div class="vg" title="${esc(x[3])}"><span>${x[0]} ${x[1]}</span><div class="vbar"><i style="width:${x[2]}%;background:${x[2]>=60?'var(--good)':x[2]<=40?'var(--bad)':'var(--warn)'}"></i></div><b>${x[2]}</b></div>`).join('')}</div>`+_pl()}}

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
{const _zm=zoneMetric;zoneMetric=function(i){if($('#selLayer').value==='flows'){const m=st.last.m;return{t:1-m.share[i]/.55,label:Math.round(m.share[i]*100)+'% by transit'}}return _zm(i)}}

/* ============ boot ============ */
const saved=store.get(SAVEKEY);
if(saved&&saved.v===3&&saved.hist&&saved.hist.length&&saved.z.length===N){st=saved;(st.gen||[]).forEach(registerGen)}else{newGame(2026,2126)}
window.ROR={get st(){return st},newGame,step,applyPreset,startProject,render,OSM,vb,drawStatic,drawMap,zoom,get TL(){return TL},timeLapse,followStart,compareModal,v3Year,v4Year,runBatch,tour,CV,cvZoomAt,cvDrawBase,v5Year,resolveEv,ledger,pickAmbition,flyTo,addCustomLine,forecastLine,customCost,paper,drawStart,get DRAW(){return DRAW},CHAL,v6Year};
initSvg();cvInit();render();loadOSM();
$('#bHelp').onclick=()=>tour(0);$('#bLedger').onclick=()=>ledger();
if(!store.get('ror-tour-done'))setTimeout(()=>tour(0),1200);
}
