// Celebración de rescate: toda la pantalla en función del tiempo. De aquí salen las láminas, el storyboard y el prototipo.
const H = require('../../propuestas-hud/fuente/lib.js'), U = require('../../propuestas-mejoras/fuente/menu.js');
const { I, G, CREAM, MUT, STD, SH, TURQ, lt, dk, pts, pg, ink, img, tx, slab, shard, growth, n1 } = H.kit, { btn } = U.kit;
const RIM = '#F5C45C', RIML = '#FFE3A0', RIMD = '#C98A35', PAPER = '#FFF5E3', PAPER2 = '#FBE3B4', INK2 = '#7A4A2C', MINT = '#43FFC1';
const SIZE = { pc: [1920, 1080], movil: [844, 390], tablet: [1180, 820] }, END = 3.5;

// ---------- tiempo ----------
const cl = (v) => Math.max(0, Math.min(1, v)), at = (t, a, b) => cl((t - a) / (b - a));
const quad = (p) => 1 - (1 - p) * (1 - p), back = (p) => (p <= 0 ? 0 : p >= 1 ? 1 : 1 + 2.7 * (p - 1) ** 3 + 1.7 * (p - 1) ** 2);
const mixn = (a, b, p) => a + (b - a) * p;
const keys = (t, ks) => { if (t <= ks[0][0]) return ks[0][1]; for (let i = 1; i < ks.length; i++) if (t < ks[i][0]) return mixn(ks[i - 1][1], ks[i][1], quad(at(t, ks[i - 1][0], ks[i][0]))); return ks[ks.length - 1][1]; };
// Todos los momentos en un solo sitio (segundos).
const T = { jaula: [0, .3], velo: [.15, .45], luz: [.2, .9], tarjeta: [.25, .65], titulo: [.6, 1.1], asoma: [.95, 1.3], salto: [1.5, 2], cae: 2, globo: [2.2, 2.5], saludo: [2.25, 3.4], premio: [2.6, 2.9], estado: [2.85, 3.05], boton: [3.1, 3.4] };

const g = (tr, body, x) => `<g transform="${tr}" ${x || ''}>${body}</g>`;
const zoom = (cx, cy, k, body, o, id) => (k <= .01 ? '' : `<g ${id ? `id="${id}"` : ''} transform="translate(${n1(cx)},${n1(cy)}) scale(${k.toFixed(3)}) translate(${n1(-cx)},${n1(-cy)})" ${o != null && o < 1 ? `opacity="${o.toFixed(2)}"` : ''}>${body}</g>`);
const rr = (x, y, w, h, r, f, e) => `<rect x="${n1(x)}" y="${n1(y)}" width="${n1(w)}" height="${n1(h)}" rx="${r}" fill="${f}" ${e || ''}/>`;
// Texto con contorno: copia de atrás con trazo (Figma no respeta paint-order).
const big = (s, x, cy, z, f, sw) => tx(s, x, cy + z * .05, z, I).replace('<text', `<text stroke="${I}" stroke-width="${sw}" stroke-linejoin="round"`) + tx(s, x, cy, z, f);
const star = (x, y, r, k, c) => (k <= .02 ? '' : g(`translate(${n1(x)},${n1(y)}) scale(${k.toFixed(2)})`, pg([0, 1, 2, 3, 4, 5, 6, 7].map((i) => { const q = i % 2 ? r * .36 : r, a = i * Math.PI / 4; return n1(q * Math.sin(a)) + ',' + n1(-q * Math.cos(a)); }), c, ink(r > 18 ? 4 : 2.5)) + pg(`0,${-r * .8} ${r * .2},${-r * .2} 0,0 ${-r * .2},${-r * .2}`, '#fff', 'opacity=".75"')));

// ---------- la mina detrás (dibujo de ejemplo del Pozo 1) ----------
function mine(W, HH, t) {
  const cx = W / 2, k = Math.max(W / 1920, HH / 1080), hy = HH * .30, by = HH * 1.04, wt = 420 * k, wb = 900 * k, n = 6;
  const P = (u, v) => { const z = v / (v + (1 - v) * 1.9), y = hy + (by - hy) * z, w = mixn(wt, wb, z); return [cx + (u - .5) * 2 * w, y]; }, q = (...a) => a.map((p) => n1(p[0]) + ',' + n1(p[1]));
  let s = rr(0, 0, W, HH, 0, '#4A2E22') + pg([`0,0`, `${n1(cx - wt)},0`, ...q(P(0, 0), P(0, 1)), `0,${HH}`], '#6B4530') + pg([`${W},0`, `${n1(cx + wt)},0`, ...q(P(1, 0), P(1, 1)), `${W},${HH}`], '#573727') + pg([`${n1(cx - wt)},0`, `${n1(cx + wt)},0`, ...q(P(1, 0), P(0, 0))], '#7C5137');
  for (let i = 1; i < 4; i++) { const y = hy * i / 4; s += `<path d="M${n1(cx - wt)},${n1(y)} H${n1(cx + wt)}" stroke="#5F3D2A" stroke-width="${n1(7 * k)}"/>`; }
  for (let r = 0; r < n; r++) for (let c = 0; c < n; c++) {
    const e = .07 / n * 1.2, a = P(c / n + e, r / n + e), b = P((c + 1) / n - e, r / n + e), d = P((c + 1) / n - e, (r + 1) / n - e), f = P(c / n + e, (r + 1) / n - e), m = [(a[0] + d[0]) / 2, (a[1] + d[1]) / 2 - 8 * k], cu = (r * 7 + c * 5) % 6 === 0, A = cu ? '#C9743F' : '#94908F';
    const hole = r === 2 && c > 1 && c < 4; if (hole) { s += pg(q(a, b, d, f), '#2E1C17'); continue; }
    s += pg(q(a, b, m), lt(A, .22)) + pg(q(b, d, m), dk(A, .1)) + pg(q(d, f, m), dk(A, .28)) + pg(q(f, a, m), A);
  }
  return s;
}
function cage(cx, cy, k, t, pic) {
  const p = at(t, .04, T.jaula[1]), o = 1 - at(t, .14, .36); if (o <= 0) return '';
  let s = `<ellipse cx="0" cy="0" rx="${n1(150 + 90 * p)}" ry="${n1(130 + 80 * p)}" fill="${MINT}" opacity="${n1(.35 * o * 10) / 10}"/>` + rr(-92, 74, 184, 26, 5, '#623A2B', ink(5)) + pic('topo_reposo', -82, -72, 164);
  for (let i = 0; i < 6; i++) { const x = -80 + i * 32; s += g(`translate(${n1(x + (x * 1.5) * p)},${n1(-60 * p + 90 * p * p)}) rotate(${n1((x > 0 ? 1 : -1) * 65 * p)})`, rr(-5, -84, 10, 160, 3, '#968CA8', ink(3.5))); }
  s += g(`translate(0,${n1(-110 * p)}) rotate(${n1(-14 * p)})`, rr(-96, -104, 192, 24, 5, '#623A2B', ink(5)) + [-96, 72].map((x) => rr(x, -107, 24, 30, 3, '#FFB334', ink(4))).join(''));
  return `<g id="Mundo/jaula" transform="translate(${cx},${cy}) scale(${k})" opacity="${o.toFixed(2)}">${s}</g>`;
}

// ---------- piezas ----------
function rays(cx, cy, r, t, c, o, id, n, key, fade) {
  const p = quad(at(t, ...T.luz)); if (p <= 0) return ''; n = n || 12; let s = '';
  for (let i = 0; i < n; i++) { const a = (i * 360 / n + t * 6) * Math.PI / 180, w = Math.PI / n * .5, q = r * p * (i % 2 ? .86 : 1); s += pg(`0,0 ${n1(q * Math.cos(a - w))},${n1(q * Math.sin(a - w))} ${n1(q * Math.cos(a + w))},${n1(q * Math.sin(a + w))}`, `url(#ray${key})`); }
  return `<radialGradient id="ray${key}" gradientUnits="userSpaceOnUse" cx="0" cy="0" r="${n1(r * p)}"><stop offset="${fade}" stop-color="${c}"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient><g id="${id}" transform="translate(${cx},${cy})" opacity="${(o * p).toFixed(2)}">${s}</g>`;
}
// Tarjeta de bordes redondeados: sombra, canto dorado con grosor y papel crema.
function cardBox(x, y, w, h, m) {
  const o = m ? 3.5 : 6, r = m ? 24 : 46, e = m ? 8 : 16, lip = m ? 6 : 14;
  return rr(x - o, y + lip + (m ? 6 : 14), w + 2 * o, h, r + o, SH, 'opacity=".45"') + rr(x, y + lip, w, h, r, RIMD, ink(2 * o)) + rr(x, y, w, h, r, RIM, ink(o)) + `<path d="M${x + r},${y + e * .38} H${x + w - r}" stroke="${RIML}" stroke-width="${e * .42}" stroke-linecap="round"/>` + rr(x + e, y + e, w - 2 * e, h - 2 * e, r - e * .7, PAPER, `stroke="${RIMD}" stroke-width="${m ? 2 : 3}"`);
}
function confetti(cx, cy, k, t, n) {
  const u = t - T.cae; if (u <= 0 || u > 2.4) return ''; const C = [G, '#FFF5E3', TURQ, '#B08BFA', '#FF9A57', '#F58D92']; let s = '';
  for (let i = 0; i < n; i++) {
    const R = (j) => { const v = Math.sin(i * 127.1 + j * 311.7) * 43758.5; return v - Math.floor(v); }, a = -Math.PI / 2 + (R(1) - .5) * 2.7, v = 1100 + R(2) * 1500, d = (1 - Math.exp(-3 * u)) / 3;
    const x = cx + Math.cos(a) * v * d * 1.15 * k, y = cy + (Math.sin(a) * v * d + (70 + 90 * R(3)) * u * 1.5) * k, z = (9 + R(4) * 9) * k, sq = Math.abs(Math.cos(u * (4 + 4 * R(5)) + i)) * .75 + .25, o = 1 - at(u, 1.5, 2.3);
    const f = C[i % 6], sh = i % 3 === 0 ? `0,${n1(-z)} ${n1(z * .7)},0 0,${n1(z)} ${n1(-z * .7)},0` : i % 3 === 1 ? `${n1(-z)},${n1(z * .7)} 0,${n1(-z)} ${n1(z)},${n1(z * .7)}` : `${n1(-z)},${n1(-z * .5)} ${n1(z)},${n1(-z * .5)} ${n1(z)},${n1(z * .5)} ${n1(-z)},${n1(z * .5)}`;
    s += g(`translate(${n1(x)},${n1(y)}) rotate(${n1(R(6) * 360 + u * 160 * (R(7) - .5))}) scale(1,${sq.toFixed(2)})`, pg(sh, f), o < 1 ? `opacity="${o.toFixed(2)}"` : '');
  }
  return `<g id="Celebracion/confeti">${s}</g>`;
}
// El topo: asoma por la madriguera, salta, cae y saluda. (x, y) = donde pisa; z = lado de la imagen.
function mole(x, y, z, t, pic, id, still) {
  if (t < T.asoma[0]) return { s: '', out: false };
  const out = t >= T.salto[0]; let pose = 'topo_reposo', dy = 0, sx = 1, sy = 1, rot = 0;
  if (!out) { dy = mixn(.72, .17, back(at(t, ...T.asoma))) * z; rot = Math.sin(at(t, 1.25, 1.5) * Math.PI * 2) * 4; }
  else if (t < T.cae) { const p = at(t, ...T.salto); dy = mixn(.17, 0, p) * z - Math.sin(p * Math.PI) * .23 * z; pose = p < .22 ? 'topo_medio' : 'topo_alegre'; const st = Math.sin(p * Math.PI) * .07; sx = 1 - st; sy = 1 + st; }
  else {
    sy = keys(t, [[2, .84], [2.12, 1.06], [2.24, 1]]); sx = 2 - sy; pose = t < 2.12 ? 'topo_alegre' : t < T.saludo[0] ? 'topo_medio' : 'topo_reposo';
    if (t >= T.saludo[0] && t < T.saludo[1]) { const w = Math.sin((t - T.saludo[0]) / (T.saludo[1] - T.saludo[0]) * Math.PI * 6); pose = w > .35 ? 'topo_saludo3' : w < -.35 ? 'topo_saludo1' : 'topo_saludo2'; rot = 3 * w * .6 - 2; }
    if (t >= T.saludo[1]) { const b = Math.sin((t - T.saludo[1]) * 2.4) * .012; sy = 1 + b; sx = 1 - b; }
    if (still) { pose = 'topo_saludo2'; sx = sy = 1; rot = -2; }
  }
  const foot = .815; // la planta de los pies dentro de la imagen
  const s = `<g transform="translate(${n1(x)},${n1(y + dy)}) rotate(${n1(rot)}) scale(${sx.toFixed(3)},${sy.toFixed(3)})">${pic(pose, -z / 2, -z * foot, z)}</g>`;
  return { s: out ? s : `<g clip-path="url(#${id})">${s}</g>`, out, up: out && t < T.cae ? Math.sin(at(t, ...T.salto) * Math.PI) : 0 };
}
// Escenario: cielo cálido, rayos, montículo de roca con madriguera, topo.
function stage(x, y, w, h, mx, z, t, m, pic, key, still) {
  const r = m ? 16 : 30, gy = y + h * (m ? .80 : .80), q = m ? .62 : 1, c1 = 'esc' + key, c2 = 'mad' + key, rock = '#A9704A', M = mole(mx, gy + 16 * q, z, t, pic, c2, still);
  const Y = (d) => n1(gy + d * q), X = (f) => n1(x + w * f), top = [[0, 18], [.16, 0], [.5, -10], [.84, 2], [1, 14]];
  const mound = `<path d="M${x - 6},${y + h + 6} L${x - 6},${Y(20)} ${top.map(([f, d]) => `L${X(f)},${Y(d)}`).join(' ')} L${x + w + 6},${Y(16)} V${y + h + 6} Z" fill="${rock}" ${ink(m ? 2.5 : 4)}/><path d="M${X(0)},${Y(20)} L${X(.16)},${Y(2)} L${X(.5)},${Y(-8)} L${X(.84)},${Y(4)} L${X(1)},${Y(16)} L${X(.8)},${Y(24)} L${X(.46)},${Y(16)} L${X(.14)},${Y(28)} Z" fill="${lt(rock, .24)}"/><path d="M${X(.8)},${Y(24)} L${X(1)},${Y(16)} V${y + h} H${X(.7)} Z" fill="${dk(rock, .18)}"/>`;
  const hk = 1 - at(t, 1.62, 1.94), hole = hk <= .02 ? '' : `<ellipse cx="${n1(mx)}" cy="${n1(gy + 6 * q)}" rx="${n1(z * .33 * hk)}" ry="${n1(z * .075 * hk)}" fill="#3B2230" ${ink(m ? 2.5 : 4)}/>`;
  const sh = M.out ? `<ellipse cx="${n1(mx)}" cy="${n1(gy + 14 * q)}" rx="${n1(z * .27 * (1 - .35 * M.up))}" ry="${n1(z * .05)}" fill="${I}" opacity="${n1((.34 - .18 * M.up) * 100) / 100}"/>` : '';
  const u = t - T.cae, dust = u > 0 && u < .45 ? [-1, 1].map((d) => [0, 1, 2].map((i) => `<circle cx="${n1(mx + d * z * (.2 + i * .06 + u * .35))}" cy="${n1(gy + (10 - i * 10) * q - u * 26 * q)}" r="${n1((15 - i * 3) * q * (1 - u * 1.4))}" fill="#E9CBA0" opacity="${n1((1 - u / .45) * 10) / 10}"/>`).join('')).join('') : '';
  return `<clipPath id="${c1}"><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}"/></clipPath><clipPath id="${c2}"><path d="M${n1(mx - z * .6)},${y - z} H${n1(mx + z * .6)} V${n1(gy + 6 * q)} H${n1(mx + z * .33)} A${n1(z * .33)},${n1(z * .075)} 0 0 1 ${n1(mx - z * .33)},${n1(gy + 6 * q)} H${n1(mx - z * .6)} Z"/></clipPath>`
    + `<g id="Escenario" clip-path="url(#${c1})">${rr(x, y, w, h, 0, '#FFD98A')}${rays(mx, gy - z * .3, w, t, '#FFEBB8', .95, 'Escenario/rayos', 14, 'e' + key, .8)}<circle cx="${n1(mx)}" cy="${n1(gy - z * .3)}" r="${n1(z * .52 * quad(at(t, ...T.luz)))}" fill="#FFF8E2" opacity=".8"/>`
    + `<g id="Escenario/cristales">${shard(x + w * .07, gy + 10 * q, 26 * q, 74 * q, -14, G)}${shard(x + w * .115, gy + 14 * q, 20 * q, 48 * q, 16, '#FF9A57')}${shard(x + w * .93, gy + 12 * q, 28 * q, 84 * q, 12, '#B08BFA')}${shard(x + w * .885, gy + 14 * q, 20 * q, 50 * q, -14, G)}</g>${mound}${hole}${M.out ? '' : M.s}</g>`
    + rr(x, y, w, h, r, 'none', `stroke="${I}" stroke-width="${m ? 3 : 5}"`) + `<g id="Topo/ViewportFrame">${sh}${dust}${M.out ? M.s : ''}</g>`;
}
function bubble(x, y, w, h, t, m, o) {
  const k = back(at(t, ...T.globo)), r = m ? 14 : 26, sw = m ? 3 : 5, z = m ? 19 : 31, ty = y + h * .62;
  const tail = `M${x + 3},${ty - (m ? 9 : 16)} L${x - (m ? 17 : 32)},${ty + (m ? 5 : 12)} L${x + 3},${ty + (m ? 9 : 16)}`;
  return zoom(x, ty, k, rr(x, y, w, h, r, '#fff', ink(sw)) + `<path d="${tail}" fill="#fff" ${ink(sw)}/><path d="M${x + sw / 2 + 3},${ty - (m ? 6 : 11)} V${ty + (m ? 6 : 11)}" stroke="#fff" stroke-width="${sw + 4}"/>` + o.msg.map((l, i) => tx(l, x + w / 2, y + h / 2 + (i - (o.msg.length - 1) / 2) * z * 1.16, z, I)).join(''), 1, 'Mensaje');
}
function reward(x, y, w, h, t, m, pic, o) {
  const p = quad(at(t, ...T.premio)); if (p <= 0) return ''; const c = y + h / 2, r = h * .38, px = x + (m ? 38 : 72), k = back(at(t, ...T.estado)), pw = m ? 0 : 218, sz = r * 2.7;
  let s = rr(x, y, w, h, m ? 14 : 26, PAPER2, `stroke="${RIMD}" stroke-width="${m ? 2 : 3}"`) + pg(pts(6, px, c, r * 1.12, -90), RIM, ink(m ? 2.5 : 4)) + pg(pts(6, px, c, r * .92, -90), '#FFF8E2') + pic('topo_reposo', px - sz / 2, c - sz * .53, sz);
  const X = x + (m ? 74 : 138);
  s += tx('Nueva mascota', X, c - (m ? 25 : 21), m ? 13.5 : 22, INK2, 'start') + tx(o.name, X, c + (m ? -4 : 17), m ? 21 : 36, I, 'start');
  const pill = m ? [X, c + 10, 146, 23] : [x + w - pw - 22, c - 27, pw, 54];
  s += zoom(pill[0] + pill[2] / 2, pill[1] + pill[3] / 2, k, rr(...pill, pill[3] / 2, o.worn ? '#2C6B6A' : '#5A3FA0', ink(m ? 2 : 3.5)) + tx(o.worn ? '¡Ya te sigue!' : 'En tu colección', pill[0] + pill[2] / 2, pill[1] + pill[3] / 2, m ? 14 : 24, o.worn ? '#D8FFFA' : '#F1E8FF'), 1, 'Recompensa/estado');
  return `<g id="Recompensa" transform="translate(0,${n1((1 - p) * (m ? 18 : 40))})" opacity="${p.toFixed(2)}">${s}</g>`;
}
// Un solo botón: "Saltar" mientras dura la secuencia, "¡Vamos!" al final.
function action(cx, y, w, h, t, m, o) {
  const s = { focus: o.focus ? 'a' : '', pending: '', press: '' }, a = at(t, .55, .75); if (a <= 0) return '';
  if (t < T.boton[0]) { const W = m ? 104 : 190, hh = m ? 34 : 52; return `<g id="Boton/Saltar" opacity="${a.toFixed(2)}">${btn('a', cx - W / 2, y + (h - hh) / 2, W, hh, 'sel', [['Saltar', m ? 16 : 25]], s, m ? 1 : 0)}</g>`; }
  const k = keys(t, [[T.boton[0], .8], [3.24, 1.08], [T.boton[1], 1]]);
  return zoom(cx, y + h / 2, k, btn('a', cx - w / 2, y, w, h, 'gold', [['¡Vamos!', m ? 22 : 36]], s, m ? 1 : 0), 1, 'Boton/Vamos');
}
function title(cx, cy, w, h, z, t, m, o) {
  const a = T.titulo[0], k = keys(t, [[a, 0], [a + .2, 1.16], [a + .32, .94], [a + .42, 1.03], [T.titulo[1], 1]]);
  return t <= a ? '' : zoom(cx, cy, k, g(`translate(${cx - w / 2},${cy - h / 2})`, growth(m ? 26 : 52, m ? 7 : 12, G, m ? .72 : 1.5) + growth(w - (m ? 26 : 52), m ? 7 : 12, G, m ? .72 : 1.5) + slab(w, h, G, m)) + big(o.title, cx, cy - (m ? 2 : 4), z, RIML, m ? 5 : 10), 1, 'Titulo');
}

// ---------- pantalla ----------
const TEXT = { title: '¡TOPO RESCATADO!', msg: ['¡Gracias por', 'encontrarme!'], name: 'Topo minero', worn: true };
let N = 0;
function live(dev, t, pic, opt) {
  const o = { ...TEXT, ...opt }, [W, HH] = SIZE[dev], m = dev === 'movil', key = o.key || 'k' + ++N, veil = .6 * at(t, ...T.velo);
  const k = m ? 1 : dev === 'tablet' ? .84 : 1, cx = m ? 422 : 960, cardK = mixn(.7, 1, back(at(t, ...T.tarjeta))), cardO = at(t, .25, .4);
  let card, over;
  if (m) {
    card = cardBox(112, 80, 620, 288, 1) + stage(128, 108, 286, 244, 271, 282, t, 1, pic, key, o.still) + (cardO ? bubble(446, 122, 262, 56, t, 1, o) + reward(430, 190, 284, 88, t, 1, pic, o) + action(572, 292, 210, 48, t, 1, o) : '');
    over = title(422, 74, 404, 52, 38, t, 1, o);
  } else {
    card = cardBox(540, 226, 840, 720, 0) + stage(580, 300, 760, 354, 800, 440, t, 0, pic, key, o.still) + bubble(1026, 366, 282, 108, t, 0, o) + reward(580, 676, 760, 122, t, 0, pic, o) + action(960, 822, 360, 76, t, 0, o);
    over = title(960, 214, 900, 124, 84, t, 0, o);
  }
  const S = m ? [[84, 120, 15], [764, 112, 18], [92, 306, 18], [756, 300, 13], [60, 210, 11], [786, 214, 11]] : [[452, 300, 34], [1478, 284, 42], [424, 640, 26], [1500, 600, 28], [470, 880, 40], [1452, 900, 32], [380, 460, 18], [1556, 440, 20]];
  const stars = S.map((s, i) => star(s[0], s[1], s[2], back(at(t, T.cae + i * .05, T.cae + .3 + i * .05)) * (o.still ? 1 : .88 + .12 * Math.sin(t * 3 + i * 1.7)), i % 3 === 2 ? '#FFF5E3' : G)).join('');
  const my = m ? 240 : 500, body = rays(cx, my, m ? 430 : 960, t, '#FFD978', .36, 'Celebracion/rayos', 14, 'c' + key, .3) + confetti(cx, m ? 190 : 480, m ? .5 : 1.1, t, m ? 22 : 44) + zoom(cx, m ? 224 : 586, cardK, card, cardO, 'Tarjeta') + over + `<g id="Celebracion/estrellas">${stars}</g>`;
  const kk = m ? .42 : dev === 'tablet' ? .72 : 1;
  return cage(W / 2, HH * .53, kk, t, pic) + `<rect id="velo" width="${W}" height="${HH}" fill="${SH}" opacity="${veil.toFixed(2)}"/>` + (dev === 'tablet' ? g(`translate(${n1(W / 2 - 960 * k)},${n1(HH / 2 + 26 - 586 * k)}) scale(${k})`, body) : body);
}
function under(dev) {
  const [W, HH] = SIZE[dev], st = H.state({ place: 'mina', pit: 1, layer: 1, money: 64, crystals: 0, used: 14, cap: 20, hp: 3, hpMax: 10 }), lay = dev === 'tablet' ? 'pc' : dev, q = dev === 'tablet' ? 1180 / 1920 : 1;
  const hud = H.layout('B', lay, st).filter((i) => i.id !== 'target').map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('');
  return `<g id="Mina-de-ejemplo">${mine(W, HH)}</g><g id="HUD-actual">${q === 1 ? hud : g(`scale(${q.toFixed(4)})`, hud)}</g>`;
}
const pic = (n, x, y, s) => img(n, x, y, s, n);
const open = (w, h, b) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${b}</svg>`;
const screenSvg = (dev, t, o) => open(...SIZE[dev], under(dev) + live(dev, t, pic, o));

module.exports = { SIZE, END, T, live, under, pic, open, screenSvg, reward, action, bubble, title, cardBox, star, rr, g, colors: { RIM, RIML, RIMD, PAPER, PAPER2, INK2, MINT } };
