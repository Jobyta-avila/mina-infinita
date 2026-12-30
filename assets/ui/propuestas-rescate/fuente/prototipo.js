// node prototipo.js: junta el dibujo en ../prototipo.html, una sola página que se abre sin instalar nada.
const fs = require('fs'), p = require('path'), dir = (d) => p.join(__dirname, d), R = require('../../propuestas-taller/fuente/res.js'), J = require('./rescate.js'), M = { ...R.M };
for (const k of Object.keys(R.M)) if (k.startsWith('min_')) M[k.slice(4)] = R.M[k];
const poses = fs.readdirSync(dir('../iconos')).map((f) => f.replace(/\.\w+$/, ''));
const fill = (s) => s.replace(/@@(\w+)@@/g, (_, k) => M[k]), src = (f) => fs.readFileSync(dir(f), 'utf8');
const defs = poses.map((n) => `<image id="p_${n}" width="1" height="1" href="data:image/png;base64,${fs.readFileSync(dir('../iconos/' + n + '.png')).toString('base64')}"/>`).join('');
const html = `<!DOCTYPE html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Rescate del topo · prototipo</title><style>${R.font}
body{margin:0;background:#231E31;color:#FFF5E3;font-family:"Fredoka One",sans-serif;min-height:100vh;display:flex;flex-direction:column;align-items:center}
#marco{flex:1;display:flex;align-items:center;justify-content:center;width:100%;padding:12px;box-sizing:border-box}
#marco svg{display:block;overflow:hidden;width:auto;height:auto;border-radius:14px;max-width:100%;max-height:calc(100vh - 130px)}
#mandos{display:flex;flex-wrap:wrap;gap:8px 12px;align-items:center;justify-content:center;padding:6px 14px 16px}
button{font:16px "Fredoka One";color:#FFF5E3;background:#4A4363;border:2px solid #19142B;border-radius:10px;padding:9px 14px;cursor:pointer}
button.si{background:#F5C45C;color:#241D30}button:focus-visible,input:focus-visible{outline:3px solid #8FEFE6;outline-offset:2px}
input[type=range]{width:min(420px,70vw);accent-color:#F5C45C}label{display:flex;gap:6px;align-items:center;font-size:15px}#seg{min-width:54px;font-size:16px}
[id="Boton/Saltar"],[id="Boton/Vamos"]{cursor:pointer}</style>
<svg width="0" height="0" style="position:absolute"><defs>${defs}</defs></svg><div id="marco"></div>
<div id="mandos"><button id="otra" class="si">Repetir</button><input id="t" type="range" min="0" max="3.5" step="0.01" value="0" aria-label="Momento de la secuencia"><span id="seg">0,0 s</span>
<button data-d="pc">PC</button><button data-d="tablet">Tableta</button><button data-d="movil">Teléfono</button><button id="lento">Lento</button><label><input id="red" type="checkbox">Movimiento reducido</label><label><input id="son" type="checkbox">Sonido de muestra</label></div>
<script>
const mods={},def=(n,f)=>{const m={exports:{}};f(m,m.exports,(q)=>mods[q.split('/').slice(-3).join('/').replace('../','')]||mods[Object.keys(mods).find(k=>q.endsWith(k))]);mods[n]=m.exports};
def('propuestas-hud/fuente/lib.js',function(module,exports,require){${src('../../propuestas-hud/fuente/lib.js')}
});def('propuestas-mejoras/fuente/menu.js',function(module,exports,require){${src('../../propuestas-mejoras/fuente/menu.js')}
});def('rescate.js',function(module,exports,require){${src('rescate.js')}
});
const J=mods['rescate.js'],$=(i)=>document.getElementById(i),fondos=${JSON.stringify(Object.fromEntries(Object.keys(J.SIZE).map((d) => [d, fill(J.under(d))]))).replace(/<\//g, '<\\/')};
const pic=(n,x,y,s)=>'<use href="#p_'+n+'" transform="translate('+x+','+y+') scale('+s+')"/>';
let dev=innerWidth<700?'movil':'pc',t=0,vel=1,corre=true,cerrada=null,viva,antes=0,ctx,tocado={};
function monta(){const[w,h]=J.SIZE[dev];$('marco').innerHTML='<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'"><g>'+fondos[dev]+'</g><g id="viva"></g></svg>';viva=$('viva');document.querySelectorAll('[data-d]').forEach(b=>b.className=b.dataset.d===dev?'si':'');pinta()}
function pinta(){const r=$('red').checked;viva.innerHTML=J.live(dev,r?3.45:t,pic,{key:'v',still:r?1:0});if(r){const c=viva.querySelector('[id="Celebracion/confeti"]');if(c)c.remove()}viva.setAttribute('opacity',cerrada!=null?Math.max(0,1-cerrada/.2):r?Math.min(1,t/.25):1);$('t').value=Math.min(3.5,t);$('seg').textContent=Math.min(3.5,t).toFixed(1).replace('.',',')+' s'}
// Muestra hecha con tonos simples: en el juego van los sonidos de la biblioteca de Roblox.
function nota(f,en,d,v){const o=ctx.createOscillator(),g=ctx.createGain(),a=ctx.currentTime+en;o.type='triangle';o.frequency.value=f;g.gain.setValueAtTime(0,a);g.gain.linearRampToValueAtTime(v,a+.015);g.gain.exponentialRampToValueAtTime(.001,a+d);o.connect(g).connect(ctx.destination);o.start(a);o.stop(a+d)}
function suena(){if(!$('son').checked||!ctx)return;const pasa=(k,en,f)=>{if(!tocado[k]&&t>=en&&t<en+.3){tocado[k]=1;f()}};if(!$('red').checked)pasa('d',.25,()=>[1047,1319,1568].forEach((f,i)=>nota(f,i*.09,.5,.07)));pasa('m',$('red').checked?.1:2,()=>[[523,0],[659,.13],[784,.26],[1047,.42],[784,.62],[1047,.76]].forEach(([f,e],i)=>nota(f,e,i===5?1:.35,.12)))}
function rep(){t=0;cerrada=null;corre=true;tocado={}}
requestAnimationFrame(function paso(n){const dt=Math.min(.05,(n-antes)/1000)*vel;antes=n;if(corre){if(cerrada!=null)cerrada+=dt;else{t+=dt;suena()}pinta()}requestAnimationFrame(paso)});
$('otra').onclick=rep;$('t').oninput=(e)=>{corre=false;cerrada=null;t=+e.target.value;pinta()};$('lento').onclick=()=>{vel=vel===1?.35:1;$('lento').className=vel===1?'':'si'};$('red').onchange=rep;$('son').onchange=()=>{ctx=ctx||new AudioContext();rep()};
document.querySelectorAll('[data-d]').forEach(b=>b.onclick=()=>{dev=b.dataset.d;monta();rep()});
$('marco').addEventListener('pointerdown',(e)=>{if(e.target.closest('[id="Boton/Saltar"]')){t=3.4;corre=true}else if(e.target.closest('[id="Boton/Vamos"]')&&cerrada==null){cerrada=0;corre=true}});
monta();
</script></html>`;
fs.writeFileSync(dir('../prototipo.html'), html); console.log('prototipo', Math.round(html.length / 1024) + ' KB');
