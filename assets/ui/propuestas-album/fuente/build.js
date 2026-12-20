// node build.js: genera ../prototipo.html y los SVG editables de ../svg
const fs=require('fs'),p=require('path'),J=require('./menu.js'),R=require('./res.js'),rd=f=>fs.readFileSync(p.join(__dirname,f),'utf8'),S=J.state;
const M=Object.fromEntries(Object.entries(R.M).filter(([k])=>/^(rel_|sil_|min_|ico_(money|crystal|lantern|portal|album|daily|music|pick|backpack)$|esc_spawn$)/.test(k)));
fs.writeFileSync(p.join(__dirname,'../prototipo.html'),rd('pagina.html').replace('@@FONT@@',()=>R.font).replace('@@HUD@@',()=>rd('../../propuestas-hud/fuente/lib.js')).replace('@@MEJ@@',()=>rd('../../propuestas-mejoras/fuente/menu.js')).replace('@@MENU@@',()=>rd('menu.js')).replace('@@IMG@@',()=>JSON.stringify(M)));
const w=(n,s)=>fs.writeFileSync(p.join(__dirname,'../svg',n+'.svg'),R.fill(s));
w('1-PC-Pozo-en-curso',J.screenSvg('pc',S()));w('2-PC-Pozo-completo-equipado',J.screenSvg('pc',S({tab:1})));w('3-PC-Pozo-completo-sin-equipar',J.screenSvg('pc',S({tab:1,equipped:0})));w('4-PC-Leyenda',J.screenSvg('pc',S({tab:11})));w('5-Consola',J.screenSvg('consola',S({tab:7,focus:'tab-7'})));
w('6-Movil-acostado',J.screenSvg('movil',S()));w('7-Movil-acostado-Completo',J.screenSvg('movil',S({tab:1,equipped:0})));w('8-Movil-de-pie',J.screenSvg('vertical',S()));w('9-Movil-de-pie-Equipado',J.screenSvg('vertical',S({tab:1})));
const P=S(),c=[['Vitrina/Comun',J.card(P,2,1,'pc')],['Vitrina/Rara',J.card(S({tab:1}),1,3,'pc')],['Vitrina/Mitica',J.card(P,2,4,'pc')],['Vitrina/Sin-descubrir',J.card(P,2,3,'pc')],['Vitrina/Pozo-sin-arte',J.card(P,7,1,'pc')],
['Pestana/Activa',J.tab(P,2,'pc')],['Pestana/Completa',J.tab(P,1,'pc')],['Pestana/En-curso',J.tab(P,3,'pc')],['Pestana/Leyenda-bloqueada',J.tab(P,11,'pc')],['Pestana/Foco',J.tab(S({focus:'tab-4'}),4,'pc')],
['Pie/Faltan',J.reward(P,'pc')],['Pie/Equipar',J.reward(S({tab:1,equipped:0}),'pc')],['Pie/Equipando',J.reward(S({tab:1,equipped:0,pending:'equip'}),'pc')],['Pie/Equipado',J.reward(S({tab:1}),'pc')],
['Vitrina-movil/Hallada',J.card(P,2,4,'movil')],['Vitrina-movil/Oculta',J.card(P,2,3,'movil')],['Pestana-movil/Activa',J.tab(P,2,'movil')],['Pestana-movil/Leyenda',J.tab(P,11,'movil')]];
let x=40,y=60,rh=0,b='';for(const[n,k]of c){if(x+k.w>1860){x=40;y+=rh+50;rh=0}b+=`<g id="${n}" transform="translate(${x},${y})">${k.svg}</g>`;x+=k.w+40;rh=Math.max(rh,k.h)}
w('10-Componentes',`<svg xmlns="http://www.w3.org/2000/svg" width="1900" height="${y+rh+60}" viewBox="0 0 1900 ${y+rh+60}"><rect width="1900" height="${y+rh+60}" fill="#231E31"/>${b}</svg>`);
console.log(fs.statSync(p.join(__dirname,'../prototipo.html')).size/1e6,fs.readdirSync(p.join(__dirname,'../svg')).map(f=>f+' '+Math.round(fs.statSync(p.join(__dirname,'../svg',f)).size/1024)).join('\n'));
