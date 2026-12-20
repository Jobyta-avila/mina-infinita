// Menú de Prestigio "Veta Viva", dibujado en SVG con las piezas del HUD y del menú de Mejoras.
// Sirve igual en el navegador (prototipo) y en Node (archivos para Figma).
(function (root) {
  const node = typeof module !== 'undefined' && module.exports;
  const H = node ? require('../../propuestas-hud/fuente/lib.js') : root.HUD, U = node ? require('../../propuestas-mejoras/fuente/menu.js') : root.MEJ;
  const { I, G, CREAM, MUT, ST, STD, SH, TURQ, lt, dk, pts, pg, ink, img, tx, fit, inset, slab, growth, shard, n1 } = H.kit, money = H.money;
  const { cut, KIND, btn, hex, plate, arrow, closeB, tri, bar, short, VIO } = U.kit, TIERS = U.TIERS;
  const ROSE = '#F2848C', LILA = '#DCC4FF', PINK = '#FFB9BC';
  KIND.ritual = ['#8F5CEB', '#C3A1FF', '#6A3FC0', '#33205F', '#FFFFFF']; KIND.seguro = ['#D84C63', '#FF98A4', '#A83348', '#551726', '#FFFFFF'];
  // ---------- números del juego (Config.Pits y Config.Prestige) ----------
  const PITS = [['Mina Superficial', '#C68A58', 0, 0], ['Caverna Cristalina', '#B08BFA', 10, 15], ['Cámara Áurea', '#F5C45C', 20, 30], ['Núcleo Volcánico', '#FF9A57', 35, 50], ['Glaciar Abisal', '#74DEF4', 55, 80], ['Ruinas Preciosas', '#7CD3A4', 80, 120], ['Fosa Radiactiva', '#AFE85C', 110, 165], ['Abismo del Vacío', '#BB93FF', 150, 225], ['Fragua Solar', '#FFC767', 200, 300], ['Dimensión Cósmica', '#83DCEB', 260, 390]];
  const PERKS = [['Fuerza', 'Fuerza de cristal', 'Poder', 'ico_fuerza', '#FF9A57', 3, .4, 10], ['Tasador', 'Ojo de tasador', 'Precio al vender', 'ico_tasador', VIO, 3, .2, 10], ['Capital', 'Capital inicial', 'Dinero al empezar', 'ico_capital', G, 2, 500, 10], ['Auto', 'Minado automático', 'Pica solo', 'ico_auto', TURQ, 150, 1, 1], ['Mochila', 'Mochila de cristal', 'Espacio', 'ico_mochila', '#8FB4FF', 25, .2, 10], ['Reliquias', 'Buscador de reliquias', 'Suerte', 'ico_reliquias', '#7CD3A4', 60, .15, 5]];
  const perkCost = (i, l) => PERKS[i][5] * (l + 1);
  const effect = (i, l) => { const k = PERKS[i][0], p = PERKS[i][6]; return k === 'Capital' ? money(p * l) : k === 'Auto' ? (l ? 'Sí' : 'No') : '×' + short(1 + p * l); };
  const state = (o) => Object.assign({ tab: 'prestigio', crystals: 26, done: 3, money: 148200, unlocked: 3, start: 1, best: 4, deepest: 12, bag: 0, lamp: true, perks: { Fuerza: 4, Tasador: 2, Capital: 10, Auto: 0, Mochila: 0, Reliquias: 0 }, pick: 0, confirm: false, focus: '', pending: '', scroll: 0 }, o || {});
  const can = (s) => s.unlocked >= 2 && (s.unlocked > s.start || s.deepest >= 30);
  const gain = (s) => PITS[s.unlocked - 1][2];
  const why = (s) => s.unlocked < 2 ? ['Llega a la', 'Caverna Cristalina'] : [`Llega al fondo del Pozo ${s.unlocked}`, 'o abre uno nuevo'];
  const gem = (x, y, z, o) => img('ico_crystal', x - z / 2, y - z / 2, z, 'cristal', o);
  const chipC = (s, m) => H.B.crystals(H.state({ place: 'spawn', crystals: s.crystals }), m);

  const label = (t, w, m) => { const z = m ? 16 : 21, x = t.length * z * .585 + (m ? 34 : 44), y = m ? 12 : 16; return { w, h: m ? 24 : 32, svg: `<g transform="translate(${m ? 12 : 16},${y + (m ? 8 : 10)})">${shard(0, 0, m ? 8 : 11, m ? 17 : 22, 0, VIO)}</g>` + tx(t, m ? 26 : 34, y, z, '#FFE3A0', 'start') + `<path d="M${x},${y} H${w - 14} l6,${m ? 2 : 3} -6,${m ? 2 : 3} H${x} l-5,${m ? -2 : -3} Z" fill="${G}" ${ink(m ? 1.5 : 2)}/>` }; };

  // ---------- pestañas ----------
  function tab(id, text, x, y, w, h, s, m) {
    const on = s.tab === id, c = m ? 7 : 11, f = s.focus === 'tab-' + id, a = on ? ['#5B4A86', '#8E78C2', CREAM] : ['#322C43', '#423A57', MUT];
    return `<g id="pestaña-${id}" data-act="tab-${id}" data-label="${text}" transform="translate(${x},${y})">${f ? `<path d="${cut(-6, -6, w + 12, h + 12, c + 4)}" fill="#8FEFE6" ${ink(3)}/>` : ''}<g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${a[0]}" ${ink(m ? 3 : 4)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${a[1]}"/>${on ? `<path d="M${w * .2},${h - (m ? 5 : 7)} H${w * .8} l5,${m ? 1.5 : 2.5} -5,${m ? 1.5 : 2.5} H${w * .2} l-5,${m ? -1.5 : -2.5} Z" fill="${G}"/>` : ''}${tx(text, w / 2, h / 2 - (on ? 2 : 0), fit(text, m ? 16.5 : 23, w - 20), a[2])}</g></g>`;
  }

  // ---------- pestaña Prestigio ----------
  // Recompensa. form: 'pc' | 'col' (teléfono acostado) | 'fila' (teléfono de pie)
  function reward(s, form) {
    const [w, h] = { pc: [1160, 220], col: [236, 210], fila: [354, 140] }[form], m = form !== 'pc', ok = can(s), a = ok ? VIO : '#8F86A3', p = PITS[s.unlocked - 1], N = gain(s), nx = PITS[s.unlocked], first = !N;
    const glow = (x, y, r) => `<g class="aro">${pg(pts(8, x, y, r, 22), a, 'opacity=".16"')}${pg(pts(8, x, y, r * .74, 22), a, 'opacity=".2"')}</g>`, alt = (x, y, z) => `<g class="icono">${img('ico_altar', x - z / 2, y - z / 2, z, 'altar', ok ? '' : 'opacity=".55"')}</g>`;
    let t = (m ? '' : growth(w - 90, 10, a, 1)) + slab(w, h, a, m, { plain: m });
    const num = (x, y, z, al) => { const W = String(N).length * z * .58, g = z * 1.06, x0 = al === 'start' ? x : x - (W + g) / 2; return `<g class="valor">${gem(x0 + g / 2, y, g * 1.12)}${tx('+' + N, x0 + g + 4, y, z, ok ? LILA : MUT, 'start')}</g>`; };
    if (!m) {
      t += glow(140, 108, 94) + alt(140, 102, 196) + tx(ok ? 'Al prestigiar recibes' : 'Al prestigiar recibirás', 270, 52, 23, CREAM, 'start') + num(264, 109, 68, 'start') + tx(first ? 'El Pozo 2 da los primeros cristales' : `por llegar al Pozo ${s.unlocked} · ${p[0]}`, 270, 169, 19, MUT, 'start');
      if (nx) t += inset(800, 38, 328, 134, 9, STD) + tx('Si abres el siguiente pozo', 964, 64, 17, MUT) + hexNum(s.unlocked + 1, 858, 118, 33, nx[1], 0) + tx(nx[0], 906, 104, fit(nx[0], 19, 205), CREAM, 'start') + gem(921, 136, 32) + tx('+' + nx[2], 942, 136, 23, LILA, 'start');
      else t += inset(800, 38, 328, 134, 9, STD) + tx('¡Es el premio más alto!', 964, 105, 22, '#FFE3A0');
    } else if (form === 'col') t += glow(w / 2, 66, 58) + alt(w / 2, 62, 112) + num(w / 2, 142, 38) + tx(first ? 'El Pozo 2 da los' : `por llegar al Pozo ${s.unlocked}`, w / 2, 174, 14.5, CREAM) + tx(first ? 'primeros cristales' : p[0], w / 2, 190, 13, MUT);
    else t += glow(70, 68, 58) + alt(70, 64, 120) + tx('Al prestigiar recibes', 140, 28, 15.5, CREAM, 'start') + num(138, 64, 42, 'start') + tx(first ? 'El Pozo 2 da los' : `por llegar al Pozo ${s.unlocked}`, 140, 97, 14, MUT, 'start') + tx(first ? 'primeros cristales' : p[0], 140, 114, 13, MUT, 'start');
    return { id: 'recompensa', w, h, svg: t };
  }
  function hexNum(n, cx, cy, r, a, m, o) { const p = pts(6, cx, cy, r, -90); o = o || {}; return pg(pts(6, cx, cy + (m ? 2.5 : 4), r, -90), STD, ink(m ? 2.5 : 4)) + pg(p, o.full ? dk(a, .25) : ST) + pg([p[4], p[5], p[0], cx + ',' + cy], o.full ? lt(a, .3) : '#6C6285') + pg([p[0], p[1], cx + ',' + cy], o.full ? lt(a, .5) : '#857AA3') + `<g class="aro">${pg(pts(6, cx, cy, r * .78, -90), o.full ? dk(a, .45) : STD, `stroke="${a}" stroke-width="${m ? 2 : 3.5}" stroke-linejoin="round"`)}</g>` + tx(n, cx, cy, r * (n > 9 ? .74 : .86), o.mute ? MUT : CREAM); }
  // Las dos listas. Los valores de la derecha salen de los datos vivos del jugador.
  function lista(s, kind, form) {
    const lose = kind === 'pierde', a = lose ? ROSE : TURQ, m = form !== 'pc', [w, h] = { pc: [572, 284], col: [258, 210], fila: [354, lose ? 200 : 168] }[form], st = PITS[s.start - 1];
    const start = effect(2, s.perks.Capital);
    const rows = lose ? [['ico_money', 'Dinero', start === '$0' ? 'vuelve a $0' : `vuelve a ${start}`], ['ico_power', 'Mejoras y pico', m && form !== 'fila' ? 'nivel 0' : `nivel 0 y ${TIERS[s.start - 1][0].toLowerCase()}`], ['ico_portal', 'Pozos', `desde el Pozo ${s.start}`], ['ico_lantern', 'Lámpara', s.lamp ? 'se vuelve a comprar' : 'no la tienes']]
      : [['ico_crystal', 'Cristales', gain(s) ? `${s.crystals} y suman ${gain(s)}` : String(s.crystals)], ['ico_fuerza', 'Mejoras permanentes', form === 'col' ? '' : 'todas'], ['ico_corona', 'Prestigios hechos', form === 'col' ? '+1' : `${s.done} y suma 1`]];
    const hd = m ? 34 : 54, x0 = m ? 10 : 18, gap = m ? 3 : 6, rh = (h - hd - (m ? 13 : 22)) / rows.length, ic = Math.min(rh + (m ? 4 : 2), m ? 38 : 50), z = m ? 14 : 19;
    let t = slab(w, h, a, m, { plain: 1 }) + `<path d="${cut(m ? 10 : 18, m ? 9 : 14, m ? 18 : 28, m ? 18 : 28, m ? 4 : 6)}" fill="${dk(a, .45)}" ${ink(m ? 2 : 3)}/>` + (lose ? `<path d="M${m ? 14 : 24},${m ? 18 : 28} h${m ? 10 : 16}" stroke="#fff" stroke-width="${m ? 3.5 : 5}" stroke-linecap="round"/>` : `<path d="M${m ? 14.5 : 25},${m ? 18 : 28} l${m ? 3 : 5},${m ? 3.5 : 5.5} ${m ? 6 : 9.5},${m ? -7 : -11}" fill="none" stroke="#fff" stroke-width="${m ? 3.2 : 4.6}" stroke-linecap="round" stroke-linejoin="round"/>`) + tx(lose ? 'Se reinicia' : 'Se conserva', m ? 35 : 58, m ? 18 : 28, m ? 17 : 25, lt(a, .4), 'start');
    rows.forEach(([i, n, v], k) => { const y = hd + k * rh; t += inset(x0, y, w - 2 * x0, rh - gap, m ? 4 : 7, STD) + img(i, x0 + 5, y + (rh - gap) / 2 - ic / 2, ic, 'icono'); const cy = y + (rh - gap) / 2 + .5; t += tx(n, x0 + ic + 13, cy, z, CREAM, 'start') + (v ? tx(v, w - x0 - 10, cy, fit(v, m ? 12.5 : 16.5, w - 2 * x0 - ic - 32 - n.length * z * .56), MUT, 'end') : ''); });
    return { id: lose ? 'se-reinicia' : 'se-conserva', w, h, svg: t };
  }
  // Pie: aviso de la mochila y botón. Mientras pide confirmar, una barra marca el tiempo que queda (3 s).
  function action(s, form) {
    const m = form !== 'pc', [w, h] = { pc: [1160, 74], col: [772, 54], fila: [354, s.bag ? 92 : 54] }[form], fila = form === 'fila', bw = fila ? w : (m ? 380 : 560), bx = w - bw, by = fila ? h - 50 : 0, bh = m ? 46 : 66, ok = can(s);
    let t = '';
    const warn = (x, y, W, hh) => inset(x, y, W, hh, m ? 6 : 10, '#5F2234') + img('ico_backpack', x + (m ? 5 : 10), y + hh / 2 - (m ? 17 : 27), m ? 34 : 54, 'icono') + (fila ? tx('Vende antes: la mochila se pierde', x + 44, y + hh / 2, 14.5, '#FFD3D5', 'start') : tx('Lo que lleves en la mochila se pierde', x + (m ? 45 : 74), y + hh / 2 - (m ? 8 : 11), m ? 14.5 : 20, '#FFD3D5', 'start') + tx('Véndelo antes de prestigiar', x + (m ? 45 : 74), y + hh / 2 + (m ? 9 : 14), m ? 13 : 17, PINK, 'start'));
    if (s.bag > 0) t += fila ? warn(0, 0, w, 36) : warn(0, 0, w - bw - (m ? 12 : 20), bh + (m ? 2 : 4));
    else if (!fila) t += tx(ok ? 'Empiezas otra ronda más fuerte' : 'Sigue bajando', (w - bw) / 2 - 8, bh / 2 - (m ? 8 : 12), m ? 15.5 : 22, CREAM) + tx('Los cristales compran mejoras que no se pierden', (w - bw) / 2 - 8, bh / 2 + (m ? 10 : 15), m ? 13 : 17, MUT);
    const y = why(s), ls = !ok ? [['Aún no puedes prestigiar', m ? 15.5 : 22], [y.join(' '), m ? 13 : 17, '#FFDD93']] : s.confirm ? [['¿Seguro? Pulsa otra vez', m ? 19 : 28]] : [['Prestigiar', m ? 21 : 32, 0, 'ico_crystal']];
    t += btn('prestige', bx, by, bw, bh, !ok ? 'off' : s.confirm ? 'seguro' : 'ritual', ls, s, m);
    if (ok && s.confirm) t += `<g id="tiempo" transform="translate(${bx + 20},${by + bh - (m ? 9 : 13)})" pointer-events="none"><rect width="${bw - 40}" height="${m ? 3 : 5}" fill="#551726"/><rect class="tiempo" width="${bw - 40}" height="${m ? 3 : 5}" fill="#FFE3A0"/></g>`;
    return { id: 'accion', w, h, svg: t };
  }

  // ---------- pestaña Mejoras permanentes ----------
  const buy = (s, c, m, verb) => { const z = m ? 16 : 20; return s.crystals >= c ? ['ritual', [[`${verb || 'Comprar'} ${c}`, z, 0, 'ico_crystal']]] : ['off', [[`${verb || 'Comprar'} ${c}`, m ? 14 : 17.5, 0, 'ico_crystal'], [c - s.crystals === 1 ? 'Te falta 1' : 'Te faltan ' + (c - s.crystals), m ? 13 : 15, PINK]]]; };
  function perk(s, i, form) {
    const [k, name, desc, ic, a, , , max] = PERKS[i], l = s.perks[k], full = l >= max, m = form !== 'pc', [w, h] = { pc: [376, 196], col: [384, 114], fila: [354, 114] }[form], now = effect(i, l), nx = effect(i, l + 1);
    let t = slab(w, h, a, m, { plain: 1 }) + (m ? hex(ic, 42, 37, 30, a, 1) + plate(42, 66, 62, 20, `Nv ${l}/${max}`, 12.5, 1) : hex(ic, 66, 62, 47, a) + plate(66, 108, 94, 26, `Nv ${l}/${max}`, 16.5));
    t += m ? tx(name, 84, 19, fit(name, 17, w - 98), CREAM, 'start') : tx(name, 128, 29, fit(name, 21, w - 144), CREAM, 'start') + tx(desc, 128, 52, 15.5, MUT, 'start');
    const P = m ? [84, 33, w - 96, 26] : [128, 66, w - 146, 42], cy = P[1] + P[3] / 2 + .5, z = m ? 15 : 21, lx = m ? P[0] + 10 + desc.length * 12.5 * .55 + 6 : P[0], lw = P[0] + P[2] - lx, mid = lx + lw / 2;
    t += inset(...P, m ? 4 : 7, STD) + (m ? tx(desc, P[0] + 9, cy, 12.5, MUT, 'start') : '');
    const auto = k === 'Auto';
    t += full ? `<g class="valor">${tx(auto ? 'Botón Auto activo' : now, mid, cy, auto ? (m ? 13.5 : 18) : z * 1.1, lt(a, .45))}</g>` : auto ? `<g class="valor">${tx('Con el botón Auto', mid, cy, m ? 13.5 : 18, lt(a, .45))}</g>` : `<g class="valor">${tx(now, lx + lw * .24, cy, fit(now, z, lw * .4), CREAM)}</g>${arrow(mid, cy, m ? .55 : .85, a)}<g class="sigue">${tx(nx, lx + lw * .77, cy, fit(nx, z * 1.1, lw * .4), lt(a, .45))}</g>`;
    const B = m ? [84, 63, w - 96, 40] : [18, 134, w - 36, 46], [kd, ls] = full ? ['done', [['¡Al máximo!', m ? 15.5 : 20]]] : buy(s, perkCost(i, l), m);
    return { id: 'perk-' + k, w, h, a, svg: t + btn('perk-' + k, ...B, kd, ls, s, m) };
  }
  const lock = (x, y, k) => `<g transform="translate(${x},${y}) scale(${k})"><path d="M-5,-3 V-8 a5,5 0 0 1 10,0 V-3" fill="none" stroke="${I}" stroke-width="6"/><path d="M-5,-3 V-8 a5,5 0 0 1 10,0 V-3" fill="none" stroke="#C9C1D6" stroke-width="3"/><path d="M-9,-3 H9 V9 H-9 Z" fill="${G}" ${ink(2.5)}/><path d="M0,1 v4" stroke="${I}" stroke-width="3" stroke-linecap="round"/></g>`;
  const tick = (x, y, k) => `<g transform="translate(${x},${y}) scale(${k})">${pg(pts(6, 0, 0, 10, 0), '#2C6B6A', ink(2.5))}<path d="M-4,0 l3,3.5 5.5,-7" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></g>`;
  // Ruta de pozos: cada hexágono se toca para ver su detalle; solo el siguiente se puede comprar.
  function path(s, form) {
    const m = form !== 'pc', fila = form === 'fila', [w, h] = { pc: [1160, 190], col: [776, 130], fila: [354, 242] }[form], next = Math.min(10, s.start + 1), sel = s.pick || next, p = PITS[sel - 1];
    const pos = (n) => { const i = n - 2; if (!m) return [66 + i * 83, 80, 35]; if (!fila) return [38 + i * 52.5, 54, 23]; return i < 5 ? [40 + i * 68, 36, 26] : [74 + (i - 5) * 68, 92, 26]; };
    let t = slab(w, h, p[1], m, { plain: 1 }), L = ''; for (let n = 2; n < 10; n++) { const A = pos(n), B = pos(n + 1); if (A[1] !== B[1]) continue; L += `<path d="M${A[0]},${A[1]} H${B[0]}" stroke="${I}" stroke-width="${m ? 9 : 14}"/><path d="M${A[0]},${A[1]} H${B[0]}" stroke="${n < s.start ? TURQ : SH}" stroke-width="${m ? 4 : 7}"/>`; }
    t += L;
    for (let n = 2; n <= 10; n++) { const [x, y, r] = pos(n), q = PITS[n - 1], own = n <= s.start, nx = n === s.start + 1, f = s.focus === 'pit-' + n; t += `<g id="pozo-${n}" data-act="pit-${n}" data-label="Empezar en el Pozo ${n}, ${q[0]}"><rect x="${x - (m ? r + 2 : 41)}" y="${y - r - 8}" width="${m ? 2 * r + 4 : 82}" height="${2 * r + (m ? 20 : 48)}" fill="transparent"/>${f || sel === n ? pg(pts(6, x, y + 1, r + (m ? 5 : 8), -90), f ? '#8FEFE6' : CREAM, ink(m ? 2 : 3)) : ''}<g class="cara">${hexNum(n, x, y, r, own || nx ? q[1] : '#6C6285', m, { full: own, mute: !own && !nx })}</g>${own ? tick(x + r * .72, y + r * .72, m ? .75 : 1.1) : !nx || s.best < n ? lock(x + r * .74, y + r * .74, m ? .6 : .9) : ''}${m ? '' : own ? tx('Listo', x, y + 60, 15.5, '#A7F0E9') : gem(x - 17, y + 60, 22) + tx(q[3], x - 4, y + 60, 16.5, nx ? LILA : MUT, 'start')}</g>`; }
    const D = m ? (fila ? [12, 128, 330] : [506, 12, 258]) : [800, 18, 342], own = sel <= s.start, isNext = sel === s.start + 1;
    t += m ? tx(`Empieza en el Pozo ${sel}`, D[0], D[1] + 9, 16, CREAM, 'start') + tx(p[0], D[0], D[1] + 28, 13.5, lt(p[1], .4), 'start') + tx(`Trae el ${TIERS[sel - 1][0].toLowerCase()}`, D[0], D[1] + 45, 13, MUT, 'start') + img('pico_' + sel, D[0] + D[2] - 46, D[1] - 2, 48, 'pico')
      : tx(`Empieza en el Pozo ${sel}`, D[0], 34, 22, CREAM, 'start') + tx(p[0], D[0], 61, 18, lt(p[1], .4), 'start') + tx(`Trae el ${TIERS[sel - 1][0].toLowerCase()}`, D[0], 86, 16.5, MUT, 'start') + img('pico_' + sel, D[0] + D[2] - 76, 18, 78, 'pico');
    const Z = m ? 16 : 20, [kd, ls] = own ? ['done', [['Ya lo tienes', Z]]] : !isNext ? ['off', [[`Primero el Pozo ${sel - 1}`, Z - 1]]] : s.best < sel ? ['off', [[`Llega al Pozo ${sel}`, Z - 1]]] : buy(s, p[3], m);
    const B = m ? (fila ? [12, 186, 330, 42] : [506, 70, 258, 44]) : [800, 110, 342, 54];
    return { id: 'ruta', w, h, a: p[1], svg: t + btn('start', ...B, kd, ls, s, m) };
  }

  // ---------- ventana ----------
  const SIZE = { pc: [1920, 1080], consola: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
  function layout(dev, s) {
    const m = dev === 'movil' || dev === 'vertical', [W, HH] = SIZE[dev], v = dev === 'vertical', A = s.tab === 'prestigio', items = [], add = (c, X, Y) => { items.push({ ...c, x: X, y: Y }); return Y + c.h; }, cc = chipC(s, m);
    if (!m) {
      const w = 1224, h = 868, x = (W - w) / 2, y = 124, px = 32;
      if (A) { let Y = add(reward(s, 'pc'), px, 188 - 4); add(lista(s, 'pierde', 'pc'), px, Y + 22); Y = add(lista(s, 'queda', 'pc'), px + 588, Y + 22); add(action(s, 'pc'), px, Y + 22); }
      else { PERKS.forEach((_, i) => add(perk(s, i, 'pc'), px + (i % 3) * 392, 176 + Math.floor(i / 3) * 208)); add({ id: 'rotulo-ruta', ...label('Empieza más hondo', 1160) }, px, 594); add(path(s, 'pc'), px, 634); }
      const frame = growth(52, 14, VIO, 1.5) + growth(w - 120, 12, VIO, 1.2) + slab(w, h, VIO, 0, { plain: 1 }) + inset(16, 88, w - 32, h - 116, 14, '#231E31') + tri(6, 8, 40, 40) + `<g transform="translate(${w},0) scale(-1,1)">${tri(6, 8, 40, 40)}</g>` + img('ico_altar', 30, -38, 132, 'icono') + tx('Prestigio', 168, 46, 46, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, tabs: tab('prestigio', 'Prestigio', px, 102, 572, 54, s) + tab('mejoras', 'Mejoras permanentes', px + 588, 102, 572, 54, s), view: null, money: { ...cc, x: w - 322, y: 9 }, close: { svg: closeB(s, 38), x: w - 112, y: 5 } };
    }
    const w = v ? 378 : 808, h = v ? 776 : 344, x = v ? 6 : 18, y = v ? 60 : 42, f = v ? 'fila' : 'col', top0 = v ? 98 : 50, g = 8, vh = h - top0 - 12; let Y = 2;
    if (A) { if (v) { Y = add(reward(s, f), 0, Y) + g; Y = add(lista(s, 'pierde', f), 0, Y) + g; Y = add(lista(s, 'queda', f), 0, Y) + g; } else { add(reward(s, f), 0, Y); add(lista(s, 'pierde', f), 244, Y); Y = add(lista(s, 'queda', f), 510, Y) + g; } const ac = action(s, f); Y = add(ac, 0, v ? Math.max(Y, vh - ac.h - 2) : Y); }
    else { PERKS.forEach((_, i) => { if (v) Y = add(perk(s, i, f), 0, Y) + g; else { add(perk(s, i, f), (i % 2) * 392, Y); if (i % 2) Y += 114 + g; } }); Y = add({ id: 'rotulo-ruta', ...label('Empieza más hondo', v ? 354 : 776, 1) }, 0, Y) + g; Y = add(path(s, f), 0, Y) + g; }
    const max = Math.max(0, A ? 0 : Y - vh);
    const frame = growth(26, 8, VIO, .7) + slab(w, h, VIO, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, vh + 8, 8, '#231E31') + img('ico_altar', 10, -14, 62, 'icono') + tx('Prestigio', 74, 24, 25, CREAM, 'start');
    const tabs = v ? tab('prestigio', 'Prestigio', 10, 48, 150, 40, s, 1) + tab('mejoras', 'Mejoras permanentes', 168, 48, 200, 40, s, 1) : tab('prestigio', 'Prestigio', 214, 4, 160, 37, s, 1) + tab('mejoras', 'Mejoras permanentes', 382, 4, 220, 37, s, 1);
    return { W, H: HH, x, y, w, h, frame, items, tabs, view: { x: 12, y: top0, w: (v ? 354 : 776) + 8, h: vh, max }, money: { ...cc, x: w - 148, y: 3 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
  }
  function screenSvg(dev, s) {
    const L = layout(dev, s), sc = Math.min(s.scroll, L.view ? L.view.max : 0), hd = dev === 'vertical' ? null : H.layout('B', dev === 'consola' ? 'consola' : dev, H.state({ place: 'spawn', money: s.money, used: s.bag, cap: 280, crystals: s.crystals })).filter((i) => !/^(place|crystals)$/.test(i.id));
    const body = L.items.map((i) => `<g id="Prestigio/${i.id}" transform="translate(${i.x},${i.y})">${i.svg}</g>`).join('');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${L.W}" height="${L.H}" viewBox="0 0 ${L.W} ${L.H}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${L.W}" height="${L.H}" preserveAspectRatio="xMidYMid slice"/><g id="HUD-actual">${hd ? hd.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('') : ''}</g><rect id="velo" width="${L.W}" height="${L.H}" fill="${SH}" opacity=".45"/><g id="Prestigio/ventana" transform="translate(${L.x},${L.y})">${L.frame}<g id="Prestigio/pestañas">${L.tabs}</g>${L.view ? `<clipPath id="ventana-scroll"><rect x="${L.view.x - 6}" y="${L.view.y}" width="${L.view.w + 4}" height="${L.view.h}"/></clipPath><g clip-path="url(#ventana-scroll)"><g transform="translate(${L.view.x},${L.view.y - sc})">${body}</g></g>` : body}${bar(L, sc)}<g id="Prestigio/cristales" transform="translate(${L.money.x},${L.money.y})">${L.money.svg}</g><g id="Prestigio/cerrar" transform="translate(${L.close.x},${L.close.y})">${L.close.svg}</g></g></svg>`;
  }
  const api = { PITS, PERKS, perkCost, effect, state, can, gain, reward, lista, action, perk, path, layout, bar, screenSvg, SIZE };
  if (node) module.exports = api; else root.PRE = api;
})(this);
