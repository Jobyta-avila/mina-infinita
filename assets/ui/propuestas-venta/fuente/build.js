// node build.js [carpeta]: botón "Vender" del pase Venta Express junto a la mochila.
// Escribe los SVG para Figma en ../svg y, si se da una carpeta, sus capturas PNG (en paralelo).
const fs = require('fs'), p = require('path'), { execFile } = require('child_process'), dir = (d) => p.join(__dirname, d);
const H = require('../../propuestas-hud/fuente/lib.js'), U = require('../../propuestas-mejoras/fuente/menu.js'), R = require('../../propuestas-taller/fuente/res.js');
const { G, CREAM, MUT, tx, n1 } = H.kit, { btn, cut } = U.kit;
const SIZE = { pc: [1920, 1080], movil: [844, 390], vertical: [390, 844] };

// tipo: 'vender' | 'llena' | 'vacia' | 'precio' | 'foco' | 'presionado'. El teclado y el mando muestran su tecla.
function boton(tipo, m, tecla) {
  const precio = tipo === 'precio', w = precio ? (m ? 150 : 206) : (m ? 104 : 142), h = m ? 40 : 54, d = m ? 4 : 6;
  const kind = precio ? 'max' : tipo === 'vacia' ? 'off' : 'gold';
  const lines = precio ? [['Vender aquí', m ? 15 : 20], ['R$ 149', m ? 13 : 17, '#FFE3A0']] : [['Vender', m ? 18 : 25, 0, tipo === 'vacia' ? undefined : 'ico_money']];
  let t = '';
  if (tipo === 'llena') t += [[13, .16], [9, .28], [5, .6]].map(([e, o]) => `<path d="${cut(-e, -e, w + 2 * e, h + d + 2 * e, 12 + e / 2)}" fill="#FFE08A" opacity="${o}"/>`).join('');
  let b = btn('vender', 0, 0, w, h, kind, lines, { focus: tipo === 'foco' ? 'vender' : '' }, m);
  if (tipo === 'presionado') b = b.replace('class="cara"', `class="cara" transform="translate(0,${d})"`);
  t += b;
  if (tecla && !precio) t += `<g id="tecla" transform="translate(${w - 14},-12)"><rect width="26" height="26" rx="6" fill="${CREAM}" stroke="#241D30" stroke-width="3"/>${tecla === 'V' ? tx('V', 13, 13, 17, '#241D30') : '<path d="M10,5 h6 v5 h5 v6 h-5 v5 h-6 v-5 h-5 v-6 h5 Z" fill="#8F86A3"/><path d="M10,10 V5 h6 v5 Z" fill="#241D30"/>'}</g>`;
  return { w, h: h + d, svg: t };
}
const g = (id, c, x, y, k) => `<g id="${id}" transform="translate(${n1(x)},${n1(y)}) scale(${k || 1})">${c.svg}</g>`;
const quest = `<g id="Mision"><rect width="238" height="70" rx="9" fill="#312947" stroke="#19142B" stroke-width="2"/>${tx('MISIÓN RÁPIDA', 12, 15, 14, G, 'start')}${tx('+$25', 225, 15, 14, '#8FEFE6', 'end')}${tx('Vende minerales  0/1', 12, 38, 17, CREAM, 'start')}<rect x="12" y="55" width="214" height="6" rx="3" fill="#181327"/></g>`;
// Barra de objetos de Roblox: casillas de 60 px; con la lámpara comprada, a la derecha del pico.
const barra = (W, HH) => `<g id="roblox-nativo">${['Pico', 'Lámpara'].map((n, i) => `<rect x="${W / 2 - 30 + i * 65}" y="${HH - 65}" width="60" height="60" fill="#1F1F1F" opacity=".6"/><text x="${W / 2 + i * 65}" y="${HH - 30}" font-family="Arial" font-size="13" fill="#fff" text-anchor="middle">${n}</text>`).join('')}</g>`;
const mandos = (W, HH) => `<g id="roblox-tactil"><circle cx="${W - 62}" cy="${HH - 62}" r="36" fill="#121215" opacity=".55"/><path d="M${W - 76},${HH - 54} l14,-16 14,16" stroke="#fff" stroke-width="4" fill="none"/></g>`;
function screen(dev, tipo, used) {
  const [W, HH] = SIZE[dev], m = dev !== 'pc', v = dev === 'vertical', st = H.state({ place: 'mina', pit: 2, layer: 13, money: 48200, crystals: 6, used, cap: 60 });
  const k = Math.max(W / 1573, HH / 685), dx = v ? W / 2 - 790 * k : (W - 1573 * k) / 2;
  let t = `<image id="escena-del-juego" href="@@pozo_luz@@" x="${n1(dx)}" y="${n1((HH - 685 * k) / 2)}" width="${n1(1573 * k)}" height="${n1(685 * k)}" preserveAspectRatio="none"/>` + barra(W, HH) + (m ? mandos(W, HH) : '');
  const B = boton(tipo, m, m ? null : 'V');
  if (v) t += g('dinero', H.B.money(st, 1), 14, 58) + g('cristales', H.B.crystals(st, 1), 140, 58) + g('mochila', H.B.bag(st, 1), 170, 8) + g('ubicacion', H.B.place(st, 1), (W - 226) / 2, 106);
  else t += H.layout('B', dev, st).filter((i) => i.id !== 'target' && (m || i.id !== 'bag')).map((i) => `<g transform="translate(${n1(i.x)},${n1(i.id === 'shaft' ? i.y + 40 : m ? i.y - 42 : i.y)}) scale(${i.k * (i.id === 'shaft' ? .86 : 1)})">${i.svg}</g>`).join('');
  if (!v) t += `<g transform="translate(${m ? 18 : 28},${m ? 56 : 238}) scale(${m ? .69 : 1})">${quest}</g>`;
  if (!m) t += g('mochila', H.B.bag(st, 1), 960 - 134, 1080 - 72 - 62, 1.3) + g('Venta/boton', B, 960 + 134 + 14, 1080 - 72 - 61);
  else if (v) t += g('Venta/boton', B, (W - B.w) / 2, HH - 65 - 14 - B.h);
  else t += g('Venta/boton', B, W / 2 + 95 + 16, HH - 12 - B.h);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${HH}" viewBox="0 0 ${W} ${HH}">${t}</svg>`;
}
function parts() {
  const T = [['vender', 'Con el pase'], ['llena', 'Mochila llena'], ['presionado', 'Presionado'], ['foco', 'Con mando'], ['vacia', 'Mochila vacía'], ['precio', 'Sin el pase']];
  let t = '', x;
  for (const m of [0, 1]) { x = 50; const y = m ? 220 : 80; for (const [k, n] of T) { const b = boton(k, m, m ? null : k === 'foco' ? 'cruz' : 'V'); t += g(`Venta/${m ? 'Telefono' : 'PC'}-${k}`, b, x, y) + tx(n, x + b.w / 2, y + b.h + 34, 17, MUT); x += (m ? 150 : 206) + 18; } }
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1390" height="340" viewBox="0 0 1390 340"><rect width="1390" height="340" fill="#231E31"/>${t}</svg>`;
}
const shots = [['1-PC-Con-pase-llena', screen('pc', 'llena', 60), 1], ['2-PC-Sin-pase-llena', screen('pc', 'precio', 60), 1], ['3-Telefono-Con-pase', screen('movil', 'vender', 22), 2], ['4-Telefono-Sin-pase', screen('movil', 'precio', 60), 2], ['5-Telefono-de-pie', screen('vertical', 'llena', 60), 1.6], ['6-Componentes', parts(), 1]];
const M = { ...R.M }, b64 = (f) => `data:image/${/jpg$/.test(f) ? 'jpeg' : 'png'};base64,` + fs.readFileSync(f).toString('base64');
for (const k of Object.keys(R.M)) if (k.startsWith('min_')) M[k.slice(4)] = R.M[k];
const ev = dir('../../propuestas-eventos/iconos'); for (const f of fs.readdirSync(ev)) M[f.replace(/\.\w+$/, '')] = b64(p.join(ev, f));
const fill = (s) => s.replace(/@@(\w+)@@/g, (_, k) => { if (!M[k]) throw Error('falta ' + k); return M[k]; });
const E = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((f) => fs.existsSync(f)), out = process.argv[2];
for (const [n, svg, k] of shots) {
  const full = fill(svg); fs.writeFileSync(dir('../svg/' + n + '.svg'), full); if (!out) continue;
  const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/); fs.writeFileSync(`${out}/${n}.html`, `<meta charset="utf-8"><style>${R.font}body{margin:0;background:#231E31}</style>${full}`);
  execFile(E, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--user-data-dir=${out}/prof-${n}`, `--force-device-scale-factor=${k}`, `--window-size=${Math.max(+w, 600)},${h}`, `--screenshot=${out}/${n}.png`, `file:///${out}/${n}.html`], { timeout: 40000 }, (e) => console.log(n, e ? 'falló: ' + e.message.slice(0, 200) : 'ok'));
}
