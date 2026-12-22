// Tarjeta "¿Qué te parece la mina?" y acceso "Opinar", dibujados en SVG con las piezas del HUD y del menú de Mejoras.
const H = require('../../propuestas-hud/fuente/lib.js'), U = require('../../propuestas-mejoras/fuente/menu.js');
const { CREAM, MUT, STD, img, tx, inset, slab, growth, n1 } = H.kit, { btn } = U.kit, G = '#F5C45C';
const SIZE = { pc: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
const LINES = ['Tu opinión nos ayuda a mejorarla.', 'Si te gusta, deja tu 👍', 'en la página del juego.'];
function card(s, m) {
  const w = m ? 292 : 480, h = m ? 156 : 252;
  let t = growth(w - (m ? 26 : 50), m ? 8 : 12, G, m ? .6 : 1.1) + slab(w, h, G, m, { plain: 1 });
  t += inset(m ? 8 : 16, m ? 40 : 68, w - (m ? 16 : 32), m ? 58 : 92, m ? 5 : 9, STD);
  t += img('ico_opinar', m ? 4 : 8, m ? -20 : -32, m ? 62 : 106, 'icono') + tx('¿Qué te parece la mina?', m ? 70 : 122, m ? 22 : 38, m ? 16.5 : 27, CREAM, 'start');
  LINES.forEach((l, i) => { t += tx(l, w / 2, m ? 52 + i * 17 : 89 + i * 26, m ? 13 : 20, i ? CREAM : MUT); });
  const y = m ? 105 : 174, bh = m ? 38 : 54, a = m ? 152 : 254, x = m ? 10 : 18, g = m ? 10 : 16;
  t += btn('opinar', x, y, a, bh, 'gold', [['Opinar', m ? 19 : 28]], s, m) + btn('luego', x + a + g, y, w - 2 * x - a - g, bh, 'sel', [['Ahora no', m ? 15 : 22]], s, m);
  return { w, h, svg: t };
}
// El acceso nuevo es el sexto botón de la biblioteca del HUD.
function access(m, focus) { H.ACCESS.push(['opinar', 'ico_opinar', 'Opinar', 'Opinar']); const c = H.B.access(H.state({ place: 'spawn', focus: focus ? 'opinar' : '' }), m, 5); H.ACCESS.pop(); return c; }
const SPOTS = [[0, 66], [155, 0], [155, 132], [23, 218], [155, 264], [23, 350]]; // SideMenu.luau
function screenSvg(dev, s) {
  const [W, HH] = SIZE[dev], m = dev !== 'pc', v = dev === 'vertical', g = (id, c, x, y) => `<g id="${id}" transform="translate(${n1(x)},${n1(y)})">${c.svg}</g>`;
  const st = H.state({ place: 'spawn', money: 240, used: 0, cap: 20, crystals: 0 });
  let t = v ? g('dinero', H.B.money(st, 1), 14, 58) + g('cristales', H.B.crystals(st, 1), 140, 58) : H.layout('B', dev, st).filter((i) => !i.id.startsWith('acc-')).map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('');
  const ids = [0, 1, 2, 3, 4, 5], one = (i) => (i === 5 ? access(m) : H.B.access(st, m, i));
  for (const i of ids) { const [x, y] = m ? [(v ? 192 : 636) + i % 3 * 64, (v ? 150 : 112) + Math.floor(i / 3) * 70] : [1645 + SPOTS[i][0], 244 + SPOTS[i][1]]; t += g('Acceso/' + (i === 5 ? 'opinar' : H.ACCESS[i][0]), one(i), x, y); }
  const c = card(s, m), [x, y] = v ? [(W - c.w) / 2, 322] : m ? [18, 122] : [34, 300];
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${HH}" viewBox="0 0 ${W} ${HH}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${W}" height="${HH}" preserveAspectRatio="xMidYMid slice"/>${v ? '' : H.core(dev)}<g id="HUD">${t}</g>${g('Opinion/tarjeta', c, x, y)}</svg>`;
}
function partsSvg() {
  const c = [['Tarjeta/PC', card({}, 0)], ['Tarjeta/PC-foco', card({ focus: 'opinar' }, 0)], ['Tarjeta/Telefono', card({}, 1)], ['Acceso/PC', access(0)], ['Acceso/PC-foco', access(0, 1)], ['Acceso/Telefono', access(1)]];
  let x = 50, t = ''; for (const [n, k] of c) { t += `<g id="${n}" transform="translate(${x},70)">${k.svg}</g>`; x += k.w + 50; }
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${x}" height="370" viewBox="0 0 ${x} 370"><rect width="${x}" height="370" fill="#231E31"/>${t}</svg>`;
}
module.exports = { card, access, screenSvg, partsSvg, SIZE };
