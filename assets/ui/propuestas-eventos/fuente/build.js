// node build.js [carpeta] [nombres...]: letrero de los eventos de la mina y cómo se ve cada uno en el pozo.
// Escribe los SVG para Figma en ../svg y, si se da una carpeta, sus capturas PNG (en paralelo).
const fs = require('fs'), p = require('path'), { execFile } = require('child_process'), dir = (d) => p.join(__dirname, d);
const H = require('../../propuestas-hud/fuente/lib.js'), U = require('../../propuestas-mejoras/fuente/menu.js'), R = require('../../propuestas-taller/fuente/res.js');
const { I, G, CREAM, MUT, STD, SH, lt, ink, img, tx, fit, slab, n1 } = H.kit, { hex, cut } = U.kit;
const SIZE = { pc: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
// id: [nombre, color, qué hacer, total de bloques, tamaño del dibujo]
const EV = { temblor: ['Temblor', '#FF9A57', 'Rompe lo agrietado', 12], apagon: ['Apagón', '#BBA8FF', 'Pica lo que brilla', 8], geodas: ['Lluvia de geodas', '#7FE9E0', 'Rompe las geodas', 2] };

// ---------- letrero: t = segundos que faltan; n = bloques rotos (null = aún no empieza) ----------
function sign(id, t, n, m, fuera) {
  const [name, a, todo, tot] = EV[id], w = m ? 226 : 390, h = m ? 46 : 84, on = n !== null, x = m ? 47 : 92, r = w - (m ? 9 : 18), soon = on && t <= 10;
  let s = slab(w, h, a, m, { plain: 1 }) + hex('ev_' + id, m ? 24 : 46, h / 2, m ? 21 : 40, a, m);
  const cw = m ? 40 : 66, lab = on ? `${n} / ${tot}` : `${t} s`;
  s += tx(name, x, m ? 13 : 25, fit(name, m ? 15.5 : 27, r - x - cw - 6), CREAM, 'start', 'nombre') + tx(lab, r, m ? 13 : 25, m ? 15 : 25, on ? lt(a, .45) : G, 'end', on ? 'cuenta' : 'segundos');
  s += tx(on ? todo : fuera ? '¡Vuelve a tu pozo!' : 'Ya casi empieza', x, m ? 27.5 : 48, m ? 11.5 : 18, MUT, 'start', 'texto');
  const y = m ? 36 : 63, bh = m ? 5 : 9, bw = r - x, f = Math.max(bh, bw * t / (on ? 60 : 15));
  return { w, h, svg: s + `<path id="tiempo-fondo" d="${cut(x, y, bw, bh, bh / 2)}" fill="${SH}"/><path id="tiempo" d="${cut(x, y, f, bh, bh / 2)}" fill="${!on ? G : soon ? '#F58D92' : a}"/>` };
}

// ---------- efectos sobre la foto del pozo (en medidas de la foto, 1573 × 685) ----------
const sub = (a, b) => a.map((v, i) => v - b[i]), dot = (a, b) => a.reduce((s, v, i) => s + v * b[i], 0), norm = (a) => a.map((v) => v / Math.hypot(...a)), cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const CAM = [-3, 18, -11], F = norm(sub([0, 0, 1], CAM)), RT = norm(cross(F, [0, 1, 0])), UP = cross(RT, F), K = 685 / 2 / Math.tan(35 * Math.PI / 180);
const pr = (q) => { const d = sub(q, CAM), z = dot(d, F); return [n1(1573 / 2 + dot(d, RT) / z * K), n1(685 / 2 - dot(d, UP) / z * K)]; };
const C = ([l, x, z]) => [(x - 3.5) * 4, -(l - 1) * 4, (z - 3.5) * 4], top = (b, u, v) => { const c = C(b); return pr([c[0] + u * 2, c[1] + 2, c[2] + v * 2]); };
const line = (b, q) => 'M' + q.map(([u, v]) => top(b, u, v).join(',')).join(' L');
// Cada rama es una cuña: ancha en el centro y en punta al llegar a la orilla.
const wedge = (b, q, w0, w1) => { const L = [], Q = []; q.forEach(([u, v], i) => { const [p0, p1] = [q[Math.max(0, i - 1)], q[Math.min(q.length - 1, i + 1)]], dx = p1[0] - p0[0], dy = p1[1] - p0[1], l = Math.hypot(dx, dy) || 1, w = w0 + (w1 - w0) * i / (q.length - 1), z = w * (i % 2 ? 1.25 : .8); L.push([u - dy / l * z, v + dx / l * z]); Q.unshift([u + dy / l * z, v - dx / l * z]); }); return line(b, L.concat(Q)) + ' Z'; };
const ARM = [[[0, 0], [-.3, -.1], [-.5, -.36], [-.78, -.4], [-1, -.62]], [[0, 0], [.24, -.2], [.5, -.12], [.74, -.36], [1, -.3]], [[0, 0], [.12, .3], [-.06, .55], [.1, .78], [.02, 1]], [[-.3, -.1], [-.55, .12], [-.72, .1], [-1, .36]], [[.5, -.12], [.62, .16], [.86, .26], [1, .5]], [[.24, -.2], [.2, -.55], [.36, -.74], [.3, -1]]];
const crack = (b, k) => { const c = Math.cos(k * Math.PI / 2), z = Math.sin(k * Math.PI / 2), T = ARM.map((q) => q.map(([u, v]) => [u * c - v * z, u * z + v * c])), d = (m) => T.map((q, i) => wedge(b, q, (i < 3 ? .13 : .085) * m, .018 * m)).join(' '), [x, y] = top(b, 0, 0), [x2] = top(b, 1, 0);
  return `<path d="${line(b, [[-1, -1], [1, -1], [1, 1], [-1, 1]])} Z" fill="${I}" opacity=".22"/><ellipse cx="${x}" cy="${y}" rx="${n1(Math.abs(x2 - x) * 1.1)}" ry="${n1(Math.abs(x2 - x) * .8)}" fill="url(#brasa)"/><path d="${d(1.35)}" fill="#1A1326" stroke="#1A1326" stroke-width="2" stroke-linejoin="round"/><path d="${d(.62)}" fill="#FF8A3D"/><path d="${d(.26)}" fill="#FFE9A0"/>`; };
const spark = (x, y, r, c) => `<path d="M${n1(x)},${n1(y - r)} L${n1(x + r * .22)},${n1(y - r * .22)} L${n1(x + r)},${n1(y)} L${n1(x + r * .22)},${n1(y + r * .22)} L${n1(x)},${n1(y + r)} L${n1(x - r * .22)},${n1(y + r * .22)} L${n1(x - r)},${n1(y)} L${n1(x - r * .22)},${n1(y - r * .22)} Z" fill="${c}"/>`;
const flo = (t, [x, y], z, c) => `<g style="paint-order:stroke" stroke="${I}" stroke-width="${z * .22}" stroke-linejoin="round">${tx(t, x, y, z, c, 'start')}</g>`;
const dust = (x, y, q) => [[-1, .1, 9], [-.72, .34, 6], [1, .1, 8], [.74, .36, 6], [-.3, .5, 5], [.36, .52, 5]].map(([a, b, r]) => `<circle cx="${n1(x + a * q)}" cy="${n1(y + b * q)}" r="${r}" fill="#CDBFE6" opacity=".55"/>`).join('');
const GLOW = [[1, 1, 2], [1, 2, 5], [1, 4, 6], [1, 6, 5], [1, 5, 3], [2, 4, 2], [1, 3, 1], [1, 6, 2]];
const FX = {
  aviso: () => '',
  temblor: () => `<defs><radialGradient id="brasa"><stop offset="0" stop-color="#FF9A4A" stop-opacity=".5"/><stop offset="1" stop-color="#FF7A35" stop-opacity="0"/></radialGradient></defs>` + [[1, 1, 2], [1, 2, 4], [1, 5, 2], [1, 3, 5]].map((b, k) => crack(b, k)).join('') + (() => { const [x, y] = top([2, 3, 2], 0, 0); return dust(x, y, 58); })() + flo('+1 Amatista', top([1, 2, 3], .9, .4), 26, '#E3C9FF'),
  apagon: () => `<defs><radialGradient id="halo"><stop offset="0" stop-color="#E7B8FF" stop-opacity=".62"/><stop offset=".5" stop-color="#B06CFF" stop-opacity=".28"/><stop offset="1" stop-color="#8E4FE0" stop-opacity="0"/></radialGradient></defs>` + GLOW.map((b, k) => { const [x, y] = top(b, 0, 0), [x2] = top(b, 1, 0), q = Math.abs(x2 - x); return `<ellipse cx="${x}" cy="${y}" rx="${n1(q * 2)}" ry="${n1(q * 1.6)}" fill="url(#halo)"/>` + spark(x + q * .7, y - q * .75, 9 + k % 3 * 2, '#FFF5E3') + spark(x - q * .6, y - q * .95, 6, '#F0D4FF'); }).join('') + flo('+3 Amatista', top([1, 2, 3], .9, .4), 28, '#F0D4FF'),
  geodas: (v) => { const put = (b, z, fall) => { const [x, y] = top(b, 0, 0); return (fall ? (v ? [] : [-.26, 0, .26]).map((k, i) => `<path d="M${n1(x + k * z)},${n1(y - z * .8 - fall)} v${i === 1 ? -40 : -24}" stroke="#FFE9A0" stroke-width="5" stroke-linecap="round" opacity=".75"/>`).join('') + `<ellipse cx="${x}" cy="${y}" rx="${n1(z * .4)}" ry="${n1(z * .24)}" fill="${I}" opacity=".5"/>` : dust(x, y + 6, z * .62)) + img('geoda', x - z / 2, y - z * .74 - (fall || 0), z, 'geoda') + (fall ? '' : spark(x + z * .5, y - z * .7, 11, '#B8FFF6') + spark(x - z * .52, y - z * .5, 8, '#FFF5E3')); }; const q = v ? [700, 420] : top([1, 2, 3], .9, .4); return put([1, 3, 5], 92, v ? 20 : 44) + put(v ? [1, 3, 1] : [1, 5, 2], 116, 0) + `<g>${img('fragmento', q[0] - 40, q[1] - 20, 38, 'fragmento')}${flo('+1 fragmento', q, 25, CREAM)}</g>`; },
};
function photo(W, HH, fx) {
  const k = Math.max(W / 1573, HH / 685), f = (n, o) => `<image href="@@${n}@@" width="1573" height="685" preserveAspectRatio="none" opacity="${o}"/>`;
  const dx = W < HH ? W / 2 - 790 * k : (W - 1573 * k) / 2; // de pie, centrado en el pozo
  return `<g id="escena-del-juego" transform="translate(${n1(dx)},${n1((HH - 685 * k) / 2)}) scale(${Math.round(k * 1e4) / 1e4})">${f('pozo_luz', 1)}${fx === 'apagon' ? f('pozo_apagon', .74) : ''}<g id="efectos">${FX[fx](W < HH)}</g></g>`;
}
const g = (id, c, x, y) => `<g id="${id}" transform="translate(${n1(x)},${n1(y)})">${c.svg}</g>`;
const quest = `<g id="Mision"><rect width="238" height="70" rx="9" fill="#312947" stroke="#19142B" stroke-width="2"/>${tx('MISIÓN RÁPIDA', 12, 15, 14, G, 'start')}${tx('+$25', 225, 15, 14, '#8FEFE6', 'end')}${tx('Rompe 15 bloques  8/15', 12, 38, 17, CREAM, 'start')}<rect x="12" y="55" width="214" height="6" rx="3" fill="#181327"/><rect x="12" y="55" width="114" height="6" rx="3" fill="${G}"/></g>`;
const combo = `<g id="Combo"><rect width="238" height="31" rx="8" fill="#28203F"/>${tx('COMBO x7', 119, 12, 16, G)}<rect x="5" y="24" width="190" height="4" rx="2" fill="${G}"/></g>`;
function screen(dev, id, t, n, o) {
  const [W, HH] = SIZE[dev], m = dev !== 'pc', v = dev === 'vertical', st = H.state({ place: 'mina', pit: 2, layer: 13, money: 48200, crystals: 6, used: 22, cap: 60, hp: 1400, hpMax: 2000, notice: o && o.notice ? { text: o.notice, type: 'ok' } : null }), S = sign(id, t, n, m, 0);
  let hud = v ? g('dinero', H.B.money(st, 1), 14, 58) + g('cristales', H.B.crystals(st, 1), 140, 58) + g('mochila', H.B.bag(st, 1), 170, 8) + g('ubicacion', H.B.place(st, 1), (W - 226) / 2, 106)
    : H.layout('B', dev, st).filter((i) => i.id !== 'target').map((i) => `<g transform="translate(${n1(i.x)},${n1(i.id === 'shaft' ? i.y + 60 : i.y)}) scale(${i.k * (i.id === 'shaft' ? .86 : 1)})">${i.id === 'notice' ? i.svg.replace(/@@ico_backpack@@/g, '@@fragmento@@') : i.svg}</g>`).join('');
  if (!v) { const k = m ? .69 : 1, x = m ? 18 : 28, y = m ? 98 : 238; hud += `<g transform="translate(${x},${y}) scale(${k})">${quest}</g><g transform="translate(${x},${n1(y + 76 * k)}) scale(${k})">${combo}</g>`; }
  const place = !v && H.layout('B', dev, st).find((i) => i.id === 'place');
  const X = v ? (W - S.w) / 2 : m ? place.x + (place.w * place.k - S.w) / 2 : 1214, Y = v ? 170 : m ? 117 : 73;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${HH}" viewBox="0 0 ${W} ${HH}">${photo(W, HH, n === null ? 'aviso' : id)}<g id="HUD">${hud}</g>${m && o && o.notice ? '' : g('Evento/' + id, S, X, Y)}</svg>`;
}
function parts() {
  let t = '', y = 40; const row = (cap, l, m, fu) => { t += tx(cap, 40, y + 12, 22, MUT, 'start'); y += 40; let x = 40; for (const [id, s, n] of l) { const c = sign(id, s, n, m, fu); t += g(`Letrero/${m ? 'Telefono' : 'PC'}-${id}-${n === null ? 'aviso' : s}`, c, x, y); x += c.w + 40; } y += (m ? 46 : 84) + 42; };
  const ids = Object.keys(EV); row('Aviso, 15 segundos antes, dentro del pozo', ids.map((i) => [i, 12, null]), 0); row('El mismo aviso si estás en la superficie', ids.map((i) => [i, 12, null]), 0, 1); row('Durante el evento', [['temblor', 34, 5], ['apagon', 41, 3], ['geodas', 48, 1]], 0); row('Últimos 10 segundos', [['temblor', 8, 11], ['apagon', 9, 6], ['geodas', 7, 1]], 0); row('En teléfono', [['temblor', 34, 5], ['apagon', 41, 3], ['geodas', 48, 1], ['temblor', 12, null]], 1);
  t += tx('Dibujos y geoda', 40, y + 12, 22, MUT, 'start'); y += 36; ids.forEach((i, k) => { t += img('ev_' + i, 40 + k * 230, y, 190, i); }); t += img('geoda', 760, y - 10, 220, 'geoda') + img('ev_temblor', 1040, y + 70, 48) + img('ev_apagon', 1110, y + 70, 48) + img('ev_geodas', 1180, y + 70, 48); y += 220;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1340" height="${y}" viewBox="0 0 1340 ${y}"><rect width="1340" height="${y}" fill="#231E31"/>${t}</svg>`;
}
const shots = [
  ['1-PC-Aviso', screen('pc', 'temblor', 12, null), 1], ['2-PC-Temblor', screen('pc', 'temblor', 34, 5), 1],
  ['3-PC-Apagon', screen('pc', 'apagon', 41, 3), 1], ['4-PC-Geodas', screen('pc', 'geodas', 48, 1), 1],
  ['5-Telefono-Temblor', screen('movil', 'temblor', 34, 5), 2], ['6-Telefono-Apagon-con-aviso', screen('movil', 'apagon', 41, 3, { notice: 'Ya puedes armar una reliquia' }), 2],
  ['7-Telefono-de-pie-Geodas', screen('vertical', 'geodas', 48, 1), 1.6], ['8-Componentes', parts(), 1],
];
const M = { ...R.M }, b = (f) => `data:image/${/jpg$/.test(f) ? 'jpeg' : 'png'};base64,` + fs.readFileSync(f).toString('base64');
for (const k of Object.keys(R.M)) if (k.startsWith('min_')) M[k.slice(4)] = R.M[k];
for (const f of fs.readdirSync(dir('../iconos'))) M[f.replace(/\.\w+$/, '')] = b(dir('../iconos/' + f));
M.fragmento = b(dir('../../propuestas-fragmentos/iconos/fragmento.png'));
const fill = (s) => s.replace(/@@(\w+)@@/g, (_, k) => { if (!M[k]) throw Error('falta ' + k); return M[k]; });
const E = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((f) => fs.existsSync(f)), out = process.argv[2], only = process.argv.slice(3);
for (const [n, svg, k] of shots) {
  const full = fill(svg); fs.writeFileSync(dir('../svg/' + n + '.svg'), full);
  if (!out || (only.length && !only.some((o) => n.startsWith(o)))) continue;
  const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/); fs.writeFileSync(`${out}/${n}.html`, `<meta charset="utf-8"><style>${R.font}body{margin:0;background:#231E31}</style>${full}`);
  execFile(E, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--user-data-dir=${out}/prof-${n}`, `--force-device-scale-factor=${k}`, `--window-size=${Math.max(+w, 600)},${h}`, `--screenshot=${out}/${n}.png`, `file:///${out}/${n}.html`], { timeout: 40000 }, (e) => console.log(n, e ? 'falló: ' + e.message.slice(0, 200) : 'ok'));
}
