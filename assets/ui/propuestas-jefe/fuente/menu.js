// Marcador de la pelea contra un jefe, dibujado en SVG con las piezas del HUD "Veta Viva".
const H = require('../../propuestas-hud/fuente/lib.js'), O = require('../../propuestas-opinion/fuente/menu.js');
const { I, CREAM, STD, SH, FULL, lt, img, tx, inset, slab, growth, n1, ink } = H.kit;
const ICE = '#74DEF4', LIFE = '#35E0CF', HITS = [8, 10, 12], SIZE = { pc: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
const NOTICE = { esquiva: ['¡Esquiva!', 'ico_puno', 1], trepa: ['¡Está cansado, trepa!', 'ico_tempano'], nucleo: ['¡Golpea el núcleo!', 'ico_pick'], pico: ['Saca tu pico', 'ico_pick'], fase: ['Fase 2', 'ico_brumito'], otra: ['¡Otra vez! Repites la fase 2', 'ico_corazon', 1] };
// Vida: un cristal por golpe, en tres tramos. Se vacía de derecha a izquierda, así que la fase 1 es el tramo de la derecha.
function life(s, x, y, w, h, gap, m) {
  const total = HITS.reduce((a, b) => a + b), cw = (w - gap * 2) / total; let t = '', cx = x;
  for (let p = 3; p >= 1; p--) {
    const n = HITS[p - 1], left = p < s.phase ? 0 : p > s.phase ? n : n - s.hits; t += `<g id="fase-${p}">`;
    for (let i = 0; i < n; i++) {
      const g = cw - (m ? 1.2 : 2.5), k = g * .3, X = cx + i * cw, on = i < left, d = `M${n1(X + k)},${y} H${n1(X + g - k)} L${n1(X + g)},${n1(y + h * .3)} V${n1(y + h * .7)} L${n1(X + g - k)},${y + h} H${n1(X + k)} L${n1(X)},${n1(y + h * .7)} V${n1(y + h * .3)} Z`;
      t += `<path d="${d}" fill="${on ? LIFE : SH}" ${ink(m ? 1 : 2)}/>` + (on ? `<path d="M${n1(X + k)},${y + 1.5} H${n1(X + g - k)} L${n1(X + g * .75)},${n1(y + h * .36)} H${n1(X + g * .2)} Z" fill="${lt(LIFE, .55)}"/>` : '');
    }
    t += '</g>'; cx += n * cw + gap;
  }
  return t;
}
function boss(s, m) {
  const w = m ? 344 : 660, h = m ? 58 : 100, x = m ? 60 : 118, r = m ? 10 : 22;
  return { w, h, svg: (m ? '' : growth(w - 26, 10, ICE, 1)) + slab(w, h, ICE, m, { plain: 1 }) + inset(x - (m ? 6 : 12), m ? 26 : 47, w - x - (m ? 2 : 6), m ? 23 : 37, m ? 5 : 9, STD)
    + life(s, x, m ? 29.5 : 53, w - x - r, m ? 16 : 25, m ? 6 : 12, m) + img(s.tired ? 'ico_brumito_cansado' : 'ico_brumito', m ? -8 : -18, m ? -8 : -22, m ? 68 : 134, 'retrato')
    + tx('Brumito', x, m ? 14 : 26, m ? 17 : 29, CREAM, 'start', 'nombre') + tx(`Fase ${s.phase} de 3`, m ? 176 : 330, m ? 14.5 : 27, m ? 12.5 : 19, lt(ICE, .45), 'start', 'fase') + tx(s.clock, w - (m ? 14 : 48), m ? 14.5 : 27, m ? 14.5 : 23, CREAM, 'end', 'reloj') };
}
function hearts(s, m) {
  const w = m ? 122 : 226, h = m ? 44 : 76, z = m ? 34 : 60, g = m ? 36 : 66, x0 = (w - g * 2 - z) / 2; let t = slab(w, h, FULL, m, { plain: 1 }) + inset(m ? 6 : 11, m ? 6 : 10, w - (m ? 12 : 22), h - (m ? 13 : 23), m ? 5 : 9, STD);
  for (let i = 0; i < 3; i++) { const lost = i === s.lost, k = lost ? 1.12 : 1; t += img(i < s.hearts ? 'ico_corazon' : 'ico_corazon_vacio', x0 + i * g - z * (k - 1) / 2, (m ? 5 : 8) - z * (k - 1) / 2, z * k, 'corazon-' + (i + 1)); }
  return { w, h, svg: t };
}
function notice(key, m) {
  const [text, icon, bad] = NOTICE[key], size = m ? 17 : 29, w = Math.round(text.length * size * .56 + (m ? 78 : 146)), h = m ? 42 : 70, c = bad ? FULL : ICE;
  return { w, h, svg: slab(w, h, c, m, { plain: 1 }) + inset(m ? 8 : 14, m ? 7 : 12, w - (m ? 16 : 28), h - (m ? 15 : 27), m ? 5 : 9, bad ? '#6E2638' : '#14506B') + img(icon, m ? 8 : 14, m ? -2 : -3, m ? 44 : 74, 'icono') + tx(text, m ? 56 : 100, h / 2 - (m ? .5 : 2), size, CREAM, 'start', 'mensaje') };
}
// Al recibir un golpe: el borde se pone rojo un momento; el centro queda libre para seguir viendo.
const hurt = (W, HH) => { const a = Math.min(W, HH) * .17, d = [['izq', 0, 0, a, HH, 0, 0, 1, 0], ['der', W - a, 0, a, HH, 1, 0, 0, 0], ['arr', 0, 0, W, a, 0, 0, 0, 1], ['aba', 0, HH - a, W, a, 0, 1, 0, 0]]; return `<g id="Jefe/borde-golpe">${d.map(([n, x, y, w, h, x1, y1, x2, y2]) => `<linearGradient id="g-${n}" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}"><stop offset="0" stop-color="#E23B55" stop-opacity=".75"/><stop offset="1" stop-color="#E23B55" stop-opacity="0"/></linearGradient><rect x="${n1(x)}" y="${n1(y)}" width="${n1(w)}" height="${n1(h)}" fill="url(#g-${n})"/>`).join('')}</g>`; };
// En teléfono los accesos se pliegan solos durante la pelea; la flecha los abre.
const tab = () => ({ svg: slab(40, 52, ICE, 1, { plain: 1 }) + `<path d="M20,16 L12,26 L20,36" fill="none" stroke="${CREAM}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>` });
const SPOTS = [[0, 66], [155, 0], [155, 132], [23, 218], [155, 264], [23, 350]];
function screenSvg(dev, s) {
  const [W, HH] = SIZE[dev], m = dev !== 'pc', v = dev === 'vertical', g = (id, c, x, y) => `<g id="${id}" transform="translate(${n1(x)},${n1(y)})">${c.svg}</g>`, st = H.state({ pit: 5, layer: 30, badge: {} });
  let t = m ? g('Accesos/plegados', tab(), W - 30, v ? 186 : 122) : ''; for (let i = 0; i < 6 && !m; i++) { const [x, y] = [1645 + SPOTS[i][0], 244 + SPOTS[i][1]]; t += g('Acceso/' + i, i === 5 ? O.access(m) : H.B.access(st, m, i), x, y); }
  const b = boss(s, m), h = hearts(s, m), n = notice(s.notice, m), c = (o) => (W - o.w) / 2;
  t += g('Jefe/barra', b, v ? c(b) + 6 : m ? c(b) : c(b), v ? 60 : m ? 52 : 74) + g('Jefe/corazones', h, v ? 20 : m ? 18 : c(h), v ? 132 : m ? 56 : 896) + g('Jefe/aviso', n, v ? c(n) : m ? c(n) : c(n), v ? 192 : m ? 118 : 196);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${HH}" viewBox="0 0 ${W} ${HH}"><image id="escena-del-juego" href="@@${s.scene}@@" width="${W}" height="${HH}" preserveAspectRatio="xMidYMid slice"/>${s.hurt ? hurt(W, HH) : ''}${v ? '' : H.core(dev)}<g id="HUD">${t}</g></svg>`;
}
const S = { calma: { phase: 2, hits: 0, hearts: 2, clock: '0:31.5', notice: 'esquiva', scene: 'esc_ataque' }, ataque: { phase: 1, hits: 0, hearts: 3, clock: '0:08.4', notice: 'esquiva', scene: 'esc_ataque' }, trepar: { phase: 2, hits: 4, hearts: 2, clock: '0:46.2', notice: 'nucleo', scene: 'esc_trepar', tired: 1 }, golpe: { phase: 3, hits: 5, hearts: 1, lost: 1, hurt: 1, clock: '1:12.7', notice: 'esquiva', scene: 'esc_ataque' } };
function partsSvg() {
  let t = '', y = 60; const row = (list) => { let x = 60, mh = 0; for (const [n, c] of list) { t += `<g id="${n}" transform="translate(${x},${y})">${c.svg}</g>`; x += c.w + 56; mh = Math.max(mh, c.h); } y += mh + 50; };
  row([['Barra/PC-inicio', boss(S.ataque)], ['Barra/PC-fase2-cansado', boss(S.trepar)]]); row([['Corazones/3', hearts({ hearts: 3 })], ['Corazones/2', hearts({ hearts: 2 })], ['Corazones/1', hearts({ hearts: 1 })], ['Corazones/0', hearts({ hearts: 0 })]]);
  row(['esquiva', 'trepa', 'nucleo'].map((k) => ['Aviso/' + k, notice(k)])); row(['pico', 'fase', 'otra'].map((k) => ['Aviso/' + k, notice(k)]));
  row([['Barra/Telefono', boss(S.golpe, 1)], ['Corazones/Telefono', hearts(S.trepar, 1)], ['Aviso/Telefono-esquiva', notice('esquiva', 1)], ['Aviso/Telefono-trepa', notice('trepa', 1)]]);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1500" height="${y}" viewBox="0 0 1500 ${y}"><rect width="1500" height="${y}" fill="#231E31"/>${t}</svg>`;
}
module.exports = { boss, hearts, notice, screenSvg, partsSvg, S };
