// node shot.js <carpeta de salida>: dibuja las pantallas para revisarlas
const fs=require('fs'),{execFileSync}=require('child_process'),J=require('./menu.js'),R=require('./res.js'),out=process.argv[2];
const E=['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe','C:/Program Files/Google/Chrome/Application/chrome.exe'].find(f=>fs.existsSync(f));
const go=(n,svg,w,h,k=1)=>{const png=`${out}/${n}.png`;fs.rmSync(png,{force:true});fs.writeFileSync(`${out}/${n}.html`,`<meta charset="utf-8"><style>${R.font}body{margin:0}</style>`+R.fill(svg));execFileSync(E,['--headless=new','--disable-gpu','--hide-scrollbars',`--user-data-dir=${out}/prof-${n}`,`--force-device-scale-factor=${k}`,`--window-size=${w},${h}`,`--screenshot=${out}/${n}.png`,`file:///${out}/${n}.html`],{stdio:"ignore"});for(let t=Date.now();!fs.existsSync(png)&&Date.now()-t<20000;)Atomics.wait(new Int32Array(new SharedArrayBuffer(4)),0,0,200)};
module.exports=go;
if(require.main===module){const S=J.state;
go('pc',J.screenSvg('pc',S()),1920,1080);
go('pc2',J.screenSvg('consola',S({money:1.92e9,tier:10,lamp:true,pit:10,unlocked:10,focus:'max-Power',lv:{Power:142,Speed:40,Value:148,Capacity:131}})),1920,1080);
go('movil',J.screenSvg('movil',S()),844,390,2);go('movil2',J.screenSvg('movil',S({scroll:999,money:120})),844,390,2);
go('vert',J.screenSvg('vertical',S()),600,844,1.6);go('vert2',J.screenSvg('vertical',S({scroll:999,money:90})),600,844,1.6);}
