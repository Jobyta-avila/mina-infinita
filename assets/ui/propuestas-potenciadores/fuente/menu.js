// Tarjetas "Elige una ayuda" (potenciadores), dibujadas en SVG con las piezas del HUD y del menú de Mejoras.
const H = require('../../propuestas-hud/fuente/lib.js'), U = require('../../propuestas-mejoras/fuente/menu.js');
const { I, G, CREAM, MUT, STD, SH, lt, pts, pg, ink, img, tx, fit, inset, slab, growth, n1 } = H.kit, { btn, hex, plate, cut } = U.kit;
const SIZE = { pc: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
// [id, nombre, color, [efecto y dos líneas de nivel I], [lo mismo de nivel II]]
const LIST = [
  ['pico', 'Pico afilado', '#A9C4FF', ['+10 % de daño', 'Cada golpe', 'pega más fuerte'], ['+20 % de daño', 'Cada golpe', 'pega mucho más fuerte']],
  ['ojo', 'Buen ojo', '#F5C45C', ['Más vetas doradas', 'Rómpelas a tiempo y', 'debilitan a sus vecinos'], ['Aún más vetas', 'Salen en más', 'de la mitad de las capas']],
  ['racha', 'Racha fiera', '#FF9A57', ['Combo más veloz', '+10 % de velocidad extra', 'y frenesí de 10 s'], ['Combo aún más veloz', '+20 % de velocidad extra', 'y frenesí de 12 s']],
];
const DIM = { pc: [340, 430], movil: [240, 236], vertical: [354, 158] };
function card(i, s, form) {
  const [id, name, a, one, two] = LIST[i], m = form !== 'pc', v = form === 'vertical', [w, h] = DIM[form], up = s.has === id, [big, l1, l2] = up ? two : one, lv = up ? 'Nivel II' : 'Nivel I', gold = up ? '#FFE3A0' : CREAM;
  let t = (up ? `<path d="${cut(-6, -6, w + 12, h + 12, m ? 10 : 16)}" fill="${G}" ${ink(m ? 2.5 : 4)}/>` : '') + growth(w - (m ? 24 : 46), up ? (m ? 3 : 7) : m ? 8 : 12, a, m ? .6 : 1.1) + slab(w, h, a, m, { plain: 1 });
  if (v) {
    t += hex('pot_' + id, 50, 50, 38, a, 1) + plate(50, 86, 74, 20, lv, 13.5, 1, gold) + tx(name, 104, 23, 20, CREAM, 'start') + inset(100, 38, w - 112, 66, 6, STD);
    t += tx(big, 100 + (w - 112) / 2, 52, fit(big, 17, w - 128), lt(a, .4)) + tx(l1, 100 + (w - 112) / 2, 72, 13, MUT) + tx(l2, 100 + (w - 112) / 2, 89, 13, MUT);
    return { w, h, svg: t + btn(id, 12, 112, w - 24, 36, 'gold', [['Elegir', 18]], s, 1) };
  }
  const cy = m ? 48 : 98, r = m ? 40 : 82;
  t += m ? hex('pot_' + id, 48, cy, r, a, 1) + tx(name, 96, 34, 18.5, CREAM, 'start') + plate(132, 50, 74, 21, lv, 13.5, 1, gold) : hex('pot_' + id, w / 2, cy, r, a) + plate(w / 2, 172, 128, 32, lv, 20, 0, gold) + tx(name, w / 2, 230, 31, CREAM);
  const y = m ? 96 : 256, ih = m ? 78 : 96;
  t += inset(m ? 10 : 18, y, w - (m ? 20 : 36), ih, m ? 6 : 9, STD) + tx(big, w / 2, y + (m ? 19 : 24), fit(big, m ? 18.5 : 25, w - (m ? 30 : 56)), lt(a, .4)) + tx(l1, w / 2, y + (m ? 42 : 53), m ? 13.5 : 18, MUT) + tx(l2, w / 2, y + (m ? 60 : 76), m ? 13.5 : 18, MUT);
  return { w, h, svg: t + btn(id, m ? 10 : 18, m ? 183 : 364, w - (m ? 20 : 36), m ? 40 : 50, 'gold', [['Elegir', m ? 20 : 27]], s, m ? 1 : 0) };
}
function title(s, m) {
  const w = m ? 330 : 700, h = m ? 44 : 84, a = '#B08BFA'; // Pozo 2
  return { w, h, svg: slab(w, h, a, m, { plain: 1 }) + img(s.has ? 'Emerald' : 'Amethyst', m ? 6 : 20, m ? 2 : 6, m ? 38 : 70, 'mineral') + tx(s.has ? '¡Otro mineral nuevo!' : '¡Mineral nuevo!', w / 2 + (m ? 18 : 36), m ? 13 : 27, m ? 17 : 30, CREAM) + tx('Elige una ayuda para este pozo', w / 2 + (m ? 18 : 36), m ? 30 : 59, m ? 13 : 20, lt(a, .45)) };
}
const later = (s, m) => ({ w: m ? 130 : 210, h: m ? 36 : 54, svg: btn('luego', 0, 0, m ? 130 : 210, m ? 32 : 48, 'sel', [['Después', m ? 16 : 23]], s, m) });
// Botón que queda tras "Después" y ayudas elegidas, en la columna izquierda bajo la barra de combo.
const pending = (s, m) => { const w = m ? 164 : 238, h = m ? 38 : 54; return { w, h: h + 6, svg: btn('abrir', 0, 0, w, h, 'gold', [['Elige tu ayuda', m ? 15.5 : 22]], s, m) }; };
function chips(ids, m) { const q = m ? 34 : 54; return { w: ids.length * (q + 6), h: q, svg: ids.map(([id, lv], k) => { const a = LIST.find((l) => l[0] === id)[2], c = q / 2, x = k * (q + (m ? 6 : 10)); return `<g id="ayuda-${id}" transform="translate(${x},0)">${pg(pts(6, c, c + 2, c, -90), SH, ink(m ? 2.5 : 4))}${pg(pts(6, c, c, c * .96, -90), '#4A4363', `stroke="${a}" stroke-width="${m ? 2 : 3}" stroke-linejoin="round"`)}${img('pot_' + id, c - q * .36, c - q * .38, q * .72, 'icono')}${lv > 1 ? pg(pts(6, q - 5, q - 5, m ? 8 : 12, -90), G, ink(m ? 1.5 : 2.5)) + tx('II', q - 5, q - 5, m ? 9 : 14, I) : ''}</g>`; }).join('') }; }
const g = (id, c, x, y) => `<g id="${id}" transform="translate(${n1(x)},${n1(y)})">${c.svg}</g>`;
// Misión rápida y barra de combo, como están hoy en el juego.
const quest = `<g id="Mision"><rect width="238" height="70" rx="9" fill="#312947" stroke="#19142B" stroke-width="2"/>${tx('Misión', 12, 15, 14, G, 'start')}${tx('$25', 225, 15, 14, '#8FEFE6', 'end')}${tx('Rompe 15 bloques', 12, 38, 17, CREAM, 'start')}<rect x="12" y="55" width="214" height="6" rx="3" fill="#181327"/><rect x="12" y="55" width="120" height="6" rx="3" fill="${G}"/></g>`;
const combo = (t) => `<g id="Combo"><rect width="238" height="31" rx="8" fill="#28203F"/>${tx(t, 119, 12, 16, G)}<rect x="5" y="24" width="190" height="4" rx="2" fill="${G}"/></g>`;
function screenSvg(dev, s) {
  const [W, HH] = SIZE[dev], m = dev !== 'pc', v = dev === 'vertical', st = H.state({ place: 'mina', pit: 2, layer: s.has || s.closed ? 21 : 11, money: 48200, crystals: 6, used: 22, cap: 60, hp: 1400, hpMax: 2000 });
  const off = v ? [] : H.layout('B', dev, st).filter((i) => (s.closed && !m) || (i.id !== 'target' && (s.closed || !m || i.id !== 'place')));
  let t = v ? g('dinero', H.B.money(st, 1), 14, 58) + g('cristales', H.B.crystals(st, 1), 140, 58) + g('mochila', H.B.bag(st, 1), 170, 8) : off.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.id === 'shaft' ? i.y + (s.closed ? 116 : 60) : i.y)}) scale(${i.k * (i.id === 'shaft' ? .86 : 1)})">${i.svg}</g>`).join('');
  const top = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${HH}" viewBox="0 0 ${W} ${HH}"><image id="escena-del-juego" href="@@esc_mina@@" width="${W}" height="${HH}" preserveAspectRatio="xMidYMid slice"/>`;
  if (s.closed) { // tras "Después": botón y ayudas ya elegidas
    const k = m ? .69 : 1, x = m ? 18 : 34, y = m ? 98 : 262, at = (dy) => `translate(${x},${n1(y + dy * k)}) scale(${k})`;
    t += `<g transform="${at(0)}">${quest}</g><g transform="${at(78)}">${combo('COMBO x7  ·  EN PAUSA')}</g>` + g('Ayudas/pendiente', pending(s, m), m ? x : 290, m ? y + 118 * k : y) + g('Ayudas/elegidas', chips(s.closed, m), m ? x + 172 : 290, m ? y + 83 : y + 66);
    return `${top}<g id="HUD">${t}</g></svg>`;
  }
  const c = LIST.map((_, i) => card(i, s, dev)), T = title(s, m), L = later(s, m), gap = v ? 14 : m ? 14 : 44, tw = v ? c[0].w : c[0].w * 3 + gap * 2, x0 = (W - tw) / 2, y0 = v ? 172 : m ? 98 : 340;
  return `${top}<g id="HUD">${t}</g><rect id="velo" width="${W}" height="${HH}" fill="${SH}" opacity=".6"/>${g('Ayudas/titulo', T, (W - T.w) / 2, v ? 108 : m ? 42 : 214)}${c.map((k, i) => g('Ayudas/' + LIST[i][0], k, v ? x0 : x0 + i * (k.w + gap), v ? y0 + i * (k.h + gap) : y0)).join('')}${g('Ayudas/despues', L, (W - L.w) / 2, v ? y0 + 3 * (c[0].h + gap) + 6 : m ? 345 : 812)}</svg>`;
}
function partsSvg() {
  const S = { has: '' }, c = [['Tarjeta/PC-nivel-I', card(0, S, 'pc')], ['Tarjeta/PC-foco', card(1, { focus: 'ojo' }, 'pc')], ['Tarjeta/PC-nivel-II', card(2, { has: 'racha' }, 'pc')], ['Tarjeta/Telefono', card(1, S, 'movil')], ['Boton/pendiente', pending(S, 0)], ['Iconos/elegidas', chips([['pico', 2], ['ojo', 1], ['racha', 1]], 0)]];
  let x = 50, t = ''; for (const [n, k] of c) { t += g(n, k, x, 60); x += k.w + 50; }
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${x}" height="540" viewBox="0 0 ${x} 540"><rect width="${x}" height="540" fill="#231E31"/>${t}</svg>`;
}
module.exports = { card, screenSvg, partsSvg, SIZE, LIST };
