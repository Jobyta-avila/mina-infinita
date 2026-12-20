// Menú de Mejoras "Veta Viva", dibujado en SVG con las piezas del HUD (../../propuestas-hud/fuente/lib.js).
// Sirve igual en el navegador (prototipo) y en Node (archivos para Figma).
(function (root) {
  const H = typeof module !== 'undefined' && module.exports ? require('../../propuestas-hud/fuente/lib.js') : root.HUD;
  const { I, G, CREAM, MUT, ST, STL, STD, SH, TURQ, FULL, mix, lt, dk, pts, pg, ink, img, tx, fit, inset, slab, growth, shard, n1 } = H.kit, money = H.money;
  const VIO = '#B08BFA';
  // ---------- números del juego (Config y Formulas) ----------
  const UP = { Power: [2, 1], Speed: [2, .2, 10], Value: [1, .1], Capacity: [20, 5] };
  const STATS = [['Power', 'Poder', 'Daño por golpe', 'ico_power', '#FF9A57'], ['Speed', 'Velocidad', 'Golpes por segundo', 'ico_speed', '#F5C45C'], ['Value', 'Valor', 'Precio al vender', 'ico_value', VIO], ['Capacity', 'Capacidad', 'Espacio en la mochila', 'ico_capacity', TURQ]];
  const TIERS = [['Pico básico', 1], ['Pico de hierro', 2], ['Pico de acero', 7], ['Pico de diamante', 25], ['Pico criogénico', 400], ['Pico ancestral', 8e3], ['Pico de fisión', 16e4], ['Pico del vacío', 32e5], ['Pico solar', 64e6], ['Pico cósmico', 64e7]];
  const LAMP = 250, SPEED = 2.2;
  const cost = (l) => Math.floor(10 * Math.pow(1.15, l));
  const val = (k, l) => { const [b, p, m] = UP[k], v = b + p * l; return m ? Math.min(v, m) : v; };
  const top = (k, l) => val(k, l + 1) === val(k, l);
  const maxBuy = (k, l, m) => { let n = 0, t = 0; while (!top(k, l + n) && n < 999) { const c = cost(l + n); if (t + c > m) break; t += c; n++; } return [n, t]; };
  const short = (v) => { if (v >= 1e6) return money(v).slice(1); if (v >= 1e3) return String(Math.floor(v / 10) / 100) + 'K'; return String(Math.round(v * 100) / 100); };
  const show = (s, k, l) => { const v = val(k, l); return k === 'Speed' ? v.toFixed(1) + '/s' : k === 'Value' ? 'x' + short(v) : short(k === 'Power' ? v * TIERS[s.tier - 1][1] * SPEED : v); };
  const state = (o) => Object.assign({ money: 12480, lv: { Power: 38, Speed: 31, Value: 35, Capacity: 52 }, tier: 2, lamp: false, pit: 1, unlocked: 2, focus: '', pending: '', scroll: 0, regen: REGEN }, o || {});
  const REGEN = [94, 3570, 114500, 391e4, 139e6, 487e7, 167e9, 485e10, 156e12, 4992e12].map((x) => x * 36); // Formulas.regenCost por pozo

  // ---------- piezas ----------
  const cut = (x, y, w, h, c) => `M${x + c},${y} H${x + w - c} L${x + w},${y + c} V${y + h - c} L${x + w - c},${y + h} H${x + c} L${x},${y + h - c} V${y + c} Z`;
  const KIND = { gold: ['#F5C45C', '#FFE3A0', '#C98A35', '#7A4A1E', I], max: ['#7650C9', '#A283EE', '#5A38A6', '#33205F', '#FFFFFF'], off: ['#3D3753', '#4D4668', '#332D47', '#1C1728', MUT], done: ['#2C6B6A', '#3F8F8B', '#225655', '#123434', '#D8FFFA'], sel: ['#5A5276', '#857AA3', '#4A4363', '#1C1728', CREAM] };
  // Botón de piedra preciosa: la base queda quieta y la cara se hunde. lines = [[texto, tamaño, color, icono]]
  function btn(id, x, y, w, h, kind, lines, s, m) {
    const K = KIND[kind], c = m ? 8 : 12, d = m ? 4 : 6, f = s.focus === id, wait = s.pending === id, two = lines.length > 1, sum = lines.reduce((a, l) => a + l[1] * (two ? 1.2 : 1.12), 0); let cy = h / 2 - sum / 2 + (two ? 1.5 : 0);
    let t = f ? `<path class="foco" d="${cut(-7, -7, w + 14, h + d + 14, c + 5)}" fill="#8FEFE6" ${ink(3)}/>` : '';
    t += `<path d="${cut(0, d, w, h, c)}" fill="${K[3]}" ${ink(m ? 3 : 4)}/><g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${K[0]}" ${ink(m ? 3 : 4)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${K[1]}"/><path d="M0,${h - c} L${c + 4},${h - c * .7} H${w - c - 4} L${w},${h - c} L${w - c},${h} H${c} Z" fill="${K[2]}"/>`;
    for (const [s0, z0, col, ic] of lines) { const z = fit(s0, z0, w - 22 - (ic ? z0 * 1.5 : 0)), q = z * 1.5, tw = s0.length * z * .57, mid = cy + z0 * .56; if (ic) t += img(ic, w / 2 - (tw + q) / 2 - 1, mid - q / 2, q, 'moneda'); t += tx(s0, w / 2 + (ic ? q / 2 : 0), mid, z, col || K[4]); cy += z0 * (two ? 1.2 : 1.12); }
    return `<g id="boton-${id}" data-act="${id}" data-label="${lines.map((l) => l[0]).join(', ')}" transform="translate(${x},${y})" ${wait ? 'opacity=".6"' : ''}>${t}</g></g>`;
  }
  const hex = (ic, cx, cy, r, a, m, o) => { const p = pts(6, cx, cy, r, -90); return pg(pts(6, cx, cy + (m ? 3 : 5), r, -90), STD, ink(m ? 3 : 5)) + pg(p, ST) + pg([p[4], p[5], p[0], cx + ',' + cy], STL) + pg([p[0], p[1], cx + ',' + cy], '#857AA3') + `<g class="aro">${pg(pts(6, cx, cy, r * .82, -90), STD, `stroke="${a}" stroke-width="${m ? 2.5 : 4.5}" stroke-linejoin="round"`)}</g><g class="icono">${img(ic, cx - r * .78, cy - r * .8, r * 1.56, 'icono', o)}</g>`; };
  const plate = (cx, y, w, h, t, z, m, col) => { const x = cx - w / 2; return `<g class="placa"><path d="M${x + 7},${y} L${x + w - 8},${y + 1} L${x + w},${y + h * .5} L${x + w - 8},${y + h} L${x + 6},${y + h - 1} L${x},${y + h * .5} Z" fill="${STD}" ${ink(m ? 2 : 3)}/>${tx(t, cx, y + h / 2, fit(t, z, w - 16), col || CREAM)}</g>`; };
  const arrow = (x, y, k, a) => `<path d="M${x - 13 * k},${y - 4 * k} H${x + 1 * k} V${y - 11 * k} L${x + 14 * k},${y} L${x + 1 * k},${y + 11 * k} V${y + 4 * k} H${x - 13 * k} Z" fill="${a}" ${ink(2.5 * Math.max(k, .8))}/>`;
  // form: 'pc' tarjeta de la cuadrícula, 'fila' teléfono acostado, 'pila' teléfono de pie
  const DIM = { pc: [572, 200], fila: [776, 88], pila: [354, 142] };
  function buyLines(s, c, m) { const z = m ? 16 : 21; return s.money >= c ? ['gold', [['Comprar ' + money(c), z, 0, 'ico_money']]] : ['off', [['Comprar ' + money(c), m ? 14.5 : 18], ['Te faltan ' + money(c - s.money), m ? 13 : 15.5, '#FFB9BC']]]; }
  function stat(s, i, form) {
    const [k, name, desc, ic, a] = STATS[i], l = s.lv[k], m = form !== 'pc', [w, h] = DIM[form], full = top(k, l), c = cost(l), [n, total] = maxBuy(k, l, s.money), now = show(s, k, l), nx = show(s, k, l + 1);
    let t = slab(w, h, a, m, { plain: m }), P, B1, B2;
    if (!m) { t += hex(ic, 80, 79, 56, a) + plate(80, 140, 104, 30, 'Nv ' + l, 19) + tx(name, 156, 31, 28, CREAM, 'start') + tx(desc, w - 22, 33, 16, MUT, 'end'); P = [156, 54, w - 178, 48]; B1 = [156, 114, 250, 52]; B2 = [418, 114, 132, 52]; }
    else { t += hex(ic, 42, 36, 29, a, 1) + plate(42, 62, 62, 19, 'Nv ' + l, 13.5, 1) + tx(name, 84, 19, 18, CREAM, 'start') + (form === 'fila' ? tx(desc, 190, 20, 13, MUT, 'start') : ''); const f = form === 'fila'; if (!f) t += tx(desc, w - 14, 20, 13, MUT, 'end'); P = [84, 36, f ? 350 : 256, 36]; B1 = f ? [452, 17, 190, 48] : [12, 84, 204, 46]; B2 = f ? [654, 17, 108, 48] : [226, 84, 114, 46]; }
    t += inset(P[0], P[1], P[2], P[3], m ? 5 : 8, STD); const cy = P[1] + P[3] / 2 + 1, z = m ? 18 : 25, mid = P[0] + P[2] / 2;
    t += full ? `<g class="valor">${tx(now, mid, cy, z * 1.12, lt(a, .4))}</g>` : `<g class="valor">${tx(now, P[0] + P[2] * .25, cy, fit(now, z, P[2] * .4), CREAM)}</g>${arrow(mid, cy, m ? .72 : 1, a)}<g class="sigue">${tx(nx, P[0] + P[2] * .76, cy, fit(nx, z * 1.1, P[2] * .4), lt(a, .4))}</g>`;
    if (full) t += btn('max-' + k, B1[0], B1[1], B2[0] + B2[2] - B1[0], B1[3], 'done', [['¡Al máximo!', m ? 17 : 22]], s, m) + (m ? '' : growth(w - 40, 6, a, .7));
    else { const [kd, ls] = buyLines(s, c, m); t += btn('buy-' + k, ...B1, kd, ls, s, m) + btn('max-' + k, ...B2, n ? 'max' : 'off', n ? [['Max ×' + n, m ? 15.5 : 20], [money(total), m ? 13 : 15.5, '#EADFFF']] : [['Max', m ? 16 : 20]], s, m); }
    return { id: 'stat-' + k, w, h, svg: t, a };
  }
  function equip(s, form) {
    const m = form !== 'pc', [w, h] = m ? DIM[form] : [420, 200], T = TIERS[s.tier - 1], N = TIERS[s.tier], a = G;
    let t = slab(w, h, a, m, { plain: 1 });
    if (!m) t += hex('pico_' + s.tier, 70, 64, 50, a) + tx(T[0], 136, 42, 25, CREAM, 'start') + tx('Poder ×' + short(T[1]), 136, 74, 20, G, 'start') + inset(18, 122, w - 36, 54, 7, STD) + (N ? img('pico_' + (s.tier + 1), 22, 122, 52, 'siguiente', 'opacity=".9"') + tx(`Siguiente: ${N[0]} ×${short(N[1])}`, 82, 139, 16, CREAM, 'start') + tx(`Cofre del fondo del Pozo ${s.tier}`, 82, 160, 15.5, MUT, 'start') : tx('Tienes el mejor pico', w / 2, 149, 18, CREAM));
    else { const f = form === 'fila', x = f ? 396 : 12, y = f ? 17 : 84, W = f ? 366 : 328; t += hex('pico_' + s.tier, 42, 39, 30, a, 1) + tx(T[0], 84, 29, 18, CREAM, 'start') + tx('Poder ×' + short(T[1]), 84, 53, 15.5, G, 'start') + inset(x, y, W, 50, 6, STD) + (N ? img('pico_' + (s.tier + 1), x + 5, y + 2, 46, 'siguiente', 'opacity=".9"') + tx(`Siguiente: ${N[0]} ×${short(N[1])}`, x + 58, y + 17, 14.5, CREAM, 'start') + tx(`Cofre del fondo del Pozo ${s.tier}`, x + 58, y + 36, 13.5, MUT, 'start') : tx('Tienes el mejor pico', x + W / 2, y + 25, 16, CREAM)); }
    return { id: 'equipo', w, h, svg: t, a };
  }
  function lamp(s, form) {
    const m = form !== 'pc', [w, h] = m ? DIM[form] : [354, 200], a = s.lamp ? '#FFD98A' : VIO, f = form === 'fila';
    let t = slab(w, h, a, m, { plain: 1 }) + (m ? hex('ico_lantern', 42, 39, 30, a, 1) : hex('ico_lantern', 62, 62, 46, a));
    t += m ? tx('Lámpara de minero', 84, 29, 18, CREAM, 'start') + tx('Ilumina las profundidades', 84, 53, 13.5, MUT, 'start') : tx('Lámpara de minero', 120, 36, 21, CREAM, 'start') + tx('Ilumina las', 120, 65, 15.5, MUT, 'start') + tx('profundidades', 120, 84, 15.5, MUT, 'start');
    const [kd, ls] = s.lamp ? ['done', [['Comprada', m ? 17 : 21]]] : buyLines(s, LAMP, m), B = m ? (f ? [452, 17, 310, 48] : [12, 84, 328, 46]) : [18, 122, w - 36, 52];
    return { id: 'lampara', w, h, a, svg: t + btn('lamp', ...B, kd, ls, s, m) };
  }
  function regen(s, form) {
    const m = form !== 'pc', [w, h] = m ? (form === 'pila' ? [354, 164] : DIM[form]) : [354, 200], a = TURQ, f = form === 'fila', c = s.regen[s.pit - 1], ok = s.money >= c, z = m ? 16 : 20;
    let t = slab(w, h, a, m, { plain: 1 }) + (m ? hex('ico_regen', 42, 39, 30, a, 1) : hex('ico_regen', 62, 62, 46, a));
    t += m ? tx('Regenerar pozo', 84, f ? 29 : 20, f ? 18 : 17, CREAM, 'start') + tx('Vuelve a tener minerales', 84, f ? 53 : 40, 13.5, MUT, 'start') : tx('Regenerar pozo', 120, 27, 21, CREAM, 'start') + tx('Vuelve a tener minerales', 120, 50, 15.5, MUT, 'start');
    const S = m ? (f ? [290, 17, 150, 48] : [84, 54, 256, 42]) : [120, 66, w - 138, 38], B = m ? (f ? [452, 17, 310, 48] : [12, 106, 328, 46]) : [18, 122, w - 36, 52];
    t += btn('pit', ...S, 'sel', [['Pozo ' + s.pit, m ? 16 : 18]], s, m) + `<path pointer-events="none" d="M${S[0] + S[2] - 24},${S[1] + S[3] / 2 - 7} l8,7 -8,7" fill="none" stroke="${CREAM}" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>`;
    return { id: 'regenerar', w, h, a, svg: t + btn('regen', ...B, ok ? 'gold' : 'off', ok ? [['Regenerar ' + money(c), z, 0, 'ico_money']] : [['Regenerar ' + money(c), m ? 14.5 : 18], ['Te faltan ' + money(c - s.money), m ? 13 : 15.5, '#FFB9BC']], s, m) };
  }
  // Rótulo de sección: filo dorado con un cristal
  const label = (t, w, m) => { const z = m ? 16 : 21, x = t.length * z * (t === 'Equipo' ? .57 : .49) + (m ? 38 : 48), y = m ? 12 : 16; return { w, h: m ? 24 : 32, svg: `<g transform="translate(${m ? 12 : 16},${y + (m ? 8 : 10)})">${shard(0, 0, m ? 8 : 11, m ? 17 : 22, 0, VIO)}</g>` + tx(t, m ? 26 : 34, y, z, '#FFE3A0', 'start') + (w - x > 30 ? `<path d="M${x},${y} H${w - 14} l6,${m ? 2 : 3} -6,${m ? 2 : 3} H${x} l-5,${m ? -2 : -3} Z" fill="${G}" ${ink(m ? 1.5 : 2)}/>` : '') }; };
  const coinChip = (s, m) => { const c = H.B.money(H.state({ place: 'spawn', money: s.money }), m); return c; };
  const closeB = (s, r, m) => { const cut2 = pts(6, r, r, r, -90), f = s.focus === 'close'; return `<g id="boton-close" data-act="close" data-label="Cerrar">${f ? pg(pts(6, r, r + 2, r + 9, -90), '#8FEFE6', ink(3)) : ''}${pg(pts(6, r, r + (m ? 3 : 6), r, -90), '#4A1A28', ink(m ? 3 : 5))}<g class="cara">${pg(cut2, '#A83A48', ink(m ? 3 : 5)) + pg([cut2[4], cut2[5], cut2[0], r + ',' + r], '#CF5B67') + pg([cut2[0], cut2[1], r + ',' + r], '#E88089')}<path d="M${r * .66},${r * .66} L${r * 1.34},${r * 1.34} M${r * 1.34},${r * .66} L${r * .66},${r * 1.34}" stroke="${CREAM}" stroke-width="${m ? 5 : 8}" stroke-linecap="round"/></g></g>`; };
  const SIZE = { pc: [1920, 1080], consola: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
  const tri = (x, y, a, b) => `<path d="M${x},${y} h${a} l${-a * .28},${b * .28} h${-a * .44} v${b * .44} l${-a * .28},${b * .28} Z" fill="${G}" ${ink(3)}/><path d="M${x},${y} h${a} l${-a * .14},${b * .14} h${-a * .72} Z" fill="#FFE3A0"/>`;

  // Todo lo que hay en pantalla, con su sitio. body = lo que se desplaza en teléfono.
  function layout(dev, s) {
    const m = dev === 'movil' || dev === 'vertical', [W, HH] = SIZE[dev], v = dev === 'vertical';
    if (!m) {
      const w = 1224, h = 868, x = (W - w) / 2, y = 124, px = 32, a = VIO, items = [], add = (c, X, Y) => items.push({ ...c, x: X, y: Y });
      add({ id: 'rotulo-estadisticas', ...label('Estadísticas', w - 64) }, px, 100);
      STATS.forEach((_, i) => add(stat(s, i, 'pc'), px + (i % 2) * 588, 140 + Math.floor(i / 2) * 214));
      add({ id: 'rotulo-equipo', ...label('Equipo', 420) }, px, 570); add({ id: 'rotulo-utilidades', ...label('Utilidades', 724) }, px + 436, 570);
      add(equip(s, 'pc'), px, 610); add(lamp(s, 'pc'), px + 436, 610); add(regen(s, 'pc'), px + 806, 610);
      const mc = coinChip(s);
      const frame = growth(52, 14, a, 1.5) + growth(w - 120, 12, a, 1.2) + slab(w, h, a, 0, { plain: 1 }) + inset(16, 88, w - 32, h - 116, 14, '#231E31') + tri(6, 8, 40, 40) + `<g transform="translate(${w},0) scale(-1,1)">${tri(6, 8, 40, 40)}</g>` + img('ico_forge', 34, -26, 122, 'icono') + tx('Mejoras', 168, 46, 46, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, view: null, money: { ...mc, x: w - 372, y: 9 }, close: { svg: closeB(s, 38), x: w - 112, y: 5 } };
    }
    const w = v ? 378 : 808, h = v ? 776 : 334, x = v ? 6 : 18, y = v ? 60 : 50, cw = v ? 354 : 776, ch = v ? 142 : 88, g = 8, form = v ? 'pila' : 'fila', items = []; let Y = 2; const add = (c, hh) => { items.push({ ...c, x: 0, y: Y }); Y += hh + g; };
    add({ id: 'rotulo-estadisticas', ...label('Estadísticas', cw, 1) }, 22); STATS.forEach((_, i) => add(stat(s, i, form), ch)); add({ id: 'rotulo-equipo', ...label('Equipo', cw, 1) }, 22); add(equip(s, form), ch); add({ id: 'rotulo-utilidades', ...label('Utilidades', cw, 1) }, 22); add(lamp(s, form), ch); { const R = regen(s, form); add(R, R.h); }
    const top0 = 50, vh = h - top0 - 12, mc = coinChip(s, 1), max = Math.max(0, Y - vh);
    const frame = growth(26, 8, VIO, .7) + slab(w, h, VIO, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, vh + 8, 8, '#231E31') + img('ico_forge', 12, -8, 56, 'icono') + tx('Mejoras', 74, 24, 25, CREAM, 'start');
    return { W, H: HH, x, y, w, h, frame, items, view: { x: 12, y: top0, w: cw + 8, h: vh, max }, money: { ...mc, x: w - 180, y: 3 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
  }
  // Barra de desplazamiento (solo teléfono)
  const bar = (L, sc) => { if (!L.view || !L.view.max) return ''; const v = L.view, x = L.w - 13, H0 = v.h - 8, k = v.h / (v.h + v.max), bh = H0 * k; return `<g id="desplazamiento"><rect x="${x}" y="${v.y + 4}" width="5" height="${n1(H0)}" fill="${STD}"/><rect x="${x}" y="${n1(v.y + 4 + (H0 - bh) * sc / v.max)}" width="5" height="${n1(bh)}" fill="${G}"/></g>`; };
  function screenSvg(dev, s) {
    const L = layout(dev, s), sc = Math.min(s.scroll, L.view ? L.view.max : 0), hd = dev === 'vertical' ? null : H.layout('B', dev === 'consola' ? 'consola' : dev, H.state({ place: 'spawn', money: s.money, used: 0, cap: 280, crystals: 2 })).filter((i) => !/^(place|money)$/.test(i.id));
    const body = L.items.map((i) => `<g id="Mejoras/${i.id}" transform="translate(${i.x},${i.y})">${i.svg}</g>`).join('');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${L.W}" height="${L.H}" viewBox="0 0 ${L.W} ${L.H}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${L.W}" height="${L.H}" preserveAspectRatio="xMidYMid slice"/><g id="HUD-actual">${hd ? hd.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('') : ''}</g><rect id="velo" width="${L.W}" height="${L.H}" fill="${SH}" opacity=".45"/><g id="Mejoras/ventana" transform="translate(${L.x},${L.y})">${L.frame}${L.view ? `<clipPath id="ventana-scroll"><rect x="${L.view.x - 6}" y="${L.view.y}" width="${L.view.w + 4}" height="${L.view.h}"/></clipPath><g clip-path="url(#ventana-scroll)"><g transform="translate(${L.view.x},${L.view.y - sc})">${body}</g></g>` : body}${bar(L, sc)}<g id="Mejoras/dinero" transform="translate(${L.money.x},${L.money.y})">${L.money.svg}</g><g id="Mejoras/cerrar" transform="translate(${L.close.x},${L.close.y})">${L.close.svg}</g></g></svg>`;
  }
  const api = { kit: { cut, KIND, btn, hex, plate, arrow, label, closeB, tri, bar, short, VIO }, STATS, TIERS, LAMP, cost, val, top, maxBuy, state, stat, equip, lamp, regen, btn, layout, bar, screenSvg, SIZE, REGEN, show };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.MEJ = api;
})(this);
