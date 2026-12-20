// Menú "Recompensa diaria" Veta Viva, dibujado en SVG con las piezas del HUD y del menú de Mejoras.
// Sirve igual en el navegador (prototipo) y en Node (archivos para Figma).
(function (root) {
  const node = typeof module !== 'undefined' && module.exports;
  const H = node ? require('../../propuestas-hud/fuente/lib.js') : root.HUD, U = node ? require('../../propuestas-mejoras/fuente/menu.js') : root.MEJ;
  const { I, G, CREAM, MUT, ST, STD, SH, lt, pts, pg, ink, img, tx, fit, inset, slab, growth, n1 } = H.kit;
  const { cut, KIND, btn, plate, label, closeB, tri } = U.kit;
  const GOLD = '#FFE3A0', AMB = '#FFDD93', AQUA = '#8FEFE6', LOCK = '#B9AFCB', VIO = '#B08BFA', CRY = '#DCC4FF', TEAL = '#2C6B6A';
  // ---------- datos del juego (DailyReward) ----------
  const REWARDS = [5, 5, 10, 10, 15, 15, 40]; // Cristales del día 1 al 7
  const ICON = ['dia_poco', 'dia_poco', 'dia_medio', 'dia_medio', 'dia_mucho', 'dia_mucho', 'dia_geoda'];
  // ---------- estado de muestra ----------
  // streak: último día reclamado de la racha; next: día que toca hoy (null = ya reclamaste hoy); lost: faltaste un día.
  const state = (o) => Object.assign({ streak: 3, next: 4, lost: false, crystals: 26, left: '6 h 12 min', focus: '', pending: '', fresh: 0 }, o || {});
  // Lo mismo que DailyPanel: hasta "claimed" ya se cobró; "next" brilla; el resto espera.
  const claimed = (s) => (s.next ? s.next - 1 : s.streak);
  const dayState = (s, d) => (d === s.next ? 'today' : d <= claimed(s) ? 'done' : 'future');
  const current = (s) => s.next || s.streak;
  const tomorrow = (s) => (s.next ? null : (s.streak % 7) + 1);

  // ---------- piezas ----------
  const check = (cx, cy, r, m) => pg(pts(6, cx, cy + (m ? 2 : 3), r, -90), '#123434', ink(m ? 2 : 3)) + pg(pts(6, cx, cy, r, -90), TEAL, ink(m ? 2 : 3)) + `<path d="M${n1(cx - r * .42)},${n1(cy + r * .02)} L${n1(cx - r * .1)},${n1(cy + r * .34)} L${n1(cx + r * .46)},${n1(cy - r * .32)}" fill="none" stroke="#D8FFFA" stroke-width="${m ? 3 : 5}" stroke-linecap="round" stroke-linejoin="round"/>`;
  const rays = (cx, cy, r, c) => { let t = ''; for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6, b = a + .13; t += `<path d="M${cx},${cy} L${n1(cx + Math.cos(a - .13) * r)},${n1(cy + Math.sin(a - .13) * r)} L${n1(cx + Math.cos(b) * r)},${n1(cy + Math.sin(b) * r)} Z" fill="${c}" opacity="${i % 2 ? .16 : .3}"/>`; } return `<g class="rayos">${t}</g>`; };
  // Medidas de cada casilla: [ancho, alto] para los días 1-6 y para el 7.
  const TILE = { pc: [[134, 214], [266, 214]], movil: [[94, 150], [170, 150]], vertical: [[112, 118], [354, 118]] };
  function tile(s, d, form) {
    const big = d === 7, [w, h] = TILE[form][big ? 1 : 0], m = form !== 'pc', st = dayState(s, d), on = st === 'today', done = st === 'done', c = m ? 8 : 12, v = form === 'vertical';
    const isToday = on || (!s.next && d === s.streak), isTomorrow = d === tomorrow(s) && !done;
    const face = done ? '#24474A' : on ? '#4A3E58' : '#2D2740', top = done ? '#33605F' : on ? '#6A5A80' : '#3D3753';
    let t = on ? `<path class="brillo" d="${cut(-7, -7, w + 14, h + 14, c + 5)}" fill="${G}" ${ink(m ? 2.5 : 3)}/>` : '';
    t += `<g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${face}" ${ink(m ? 3 : 4)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${top}"/>`;
    // Qué dice arriba: el día; si es hoy o mañana, también.
    const tag = isToday ? (big ? 'Día 7 · Hoy' : 'Hoy') : isTomorrow ? (big ? 'Día 7 · Mañana' : 'Mañana') : big ? 'Día 7 · Gran geoda' : `Día ${d}`;
    const tc = on ? GOLD : done ? '#D8FFFA' : isTomorrow ? CREAM : LOCK, amount = `+${REWARDS[d - 1]}`;
    const op = done ? 'opacity=".55"' : st === 'future' ? 'opacity=".5"' : '';
    if (v) {
      // De pie: icono a la izquierda en el día 7, arriba en los demás.
      if (big) {
        t += rays(71, 58, 52, on ? G : VIO) + `<g class="premio">${img(ICON[6], 18, 6, 106, 'icono', op)}</g>` + tx(tag, 140, 30, fit(tag, 17, 200), tc, 'start') + img('ico_crystal', 138, 52, 34) + tx(amount, 176, 70, 30, CRY, 'start');
        t += tx(done ? 'Reclamado' : on ? '¡La más grande!' : 'La recompensa más grande', 140, 100, 13, done ? AQUA : on ? AMB : MUT, 'start');
        if (done) t += check(w - 30, 30, 16, 1);
      } else {
        t += tx(tag, w / 2, 16, fit(tag, 14, w - 16), tc) + `<g class="premio">${img(ICON[d - 1], w / 2 - 34, 26, 64, 'icono', op)}</g>` + img('ico_crystal', w / 2 - 34, 90, 22) + tx(amount, w / 2 + 8, 102, 18, CRY);
        if (done) t += check(w - 18, 50, 12, 1);
      }
    } else {
      const ic = big ? (m ? 76 : 104) : m ? 72 : 108, iy = m ? 24 : 40, ax = w / 2, cz = m ? 18 : 26;
      if (big) t += rays(ax, iy + ic / 2, ic * .62, on ? G : VIO);
      t += plate(ax, m ? 7 : 12, w - (m ? 12 : 20), m ? 20 : 28, tag, m ? 12.5 : 16.5, m, tc);
      t += `<g class="premio">${img(ICON[d - 1], ax - ic / 2, iy, ic, 'icono', op)}</g>`;
      const tw = amount.length * cz * .6, q = cz * 1.25;
      t += img('ico_crystal', ax - (tw + q) / 2 - 2, iy + ic + (m ? 2 : 6) + cz * .5 - q / 2 + (m ? 4 : 4), q) + tx(amount, ax + q / 2, iy + ic + (m ? 6 : 10) + cz * .5, cz, CRY);
      const foot = done ? 'Reclamado' : on ? '¡Toca hoy!' : '';
      if (foot && !m) t += tx(foot, ax, h - 16, 15, done ? AQUA : AMB);
      if (done) t += check(w - (m ? 16 : 24), m ? 44 : 62, m ? 11 : 17, m);
    }
    t += '</g>';
    const lab = `Día ${d}, ${REWARDS[d - 1]} cristales, ${done ? 'reclamado' : on ? 'toca hoy' : isTomorrow ? 'mañana' : 'por llegar'}`;
    return { id: 'dia-' + d, w, h, svg: `<g id="casilla-${d}" class="${st}${s.fresh === d ? ' nuevo' : ''}" data-day="${d}" data-label="${lab}">${t}</g>` };
  }
  // Barra de la racha: un tramo por día con su punto.
  // Botón Reclamar o el estado de espera.
  function action(s, form) {
    const m = form !== 'pc', v = form === 'vertical', w = v ? 354 : m ? 320 : 460, h = v ? 58 : m ? 54 : 80;
    let b;
    if (s.pending) b = btn('claim', 0, 0, w, h, 'off', [['Reclamando…', m ? 20 : 30]], s, m);
    else if (s.next) b = btn('claim', 0, 0, w, h, 'gold', [[`Reclamar +${REWARDS[s.next - 1]}`, m ? 22 : 34, null, 'ico_crystal']], s, m);
    else b = btn('claim', 0, 0, w, h, 'off', [[`Vuelve en ${s.left}`, m ? 18 : 26], [`Mañana: Día ${tomorrow(s)} · +${REWARDS[tomorrow(s) - 1]}`, m ? 12.5 : 17, MUT]], s, m);
    return { id: 'reclamar', w, h: h + 8, svg: b };
  }
  // Qué dice el rótulo de arriba: en qué día de la racha vas.
  const streakText = (s, m) => (s.lost ? (m ? 'Racha nueva: día 1' : 'Faltaste un día: la racha empieza de nuevo') : s.next ? `Racha: día ${s.next} de 7` : s.streak === 7 ? '¡Racha de 7 completa!' : `Racha: día ${s.streak} de 7`);
  const rule = 'Si faltas un día, la racha vuelve al día 1';

  // ---------- ventana ----------
  const SIZE = { pc: [1920, 1080], consola: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
  const chipC = (s, m) => H.B.crystals(H.state({ place: 'spawn', crystals: s.crystals }), m);
  function layout(dev, s) {
    const m = dev === 'movil' || dev === 'vertical', [W, HH] = SIZE[dev], v = dev === 'vertical', items = [], add = (c, X, Y) => { items.push({ ...c, x: X, y: Y }); return Y + c.h; }, cc = chipC(s, m);
    if (!m) {
      const w = 1224, h = 540, x = (W - w) / 2, y = 262, px = 32;
      add({ id: 'rotulo-racha', ...label(streakText(s), 760) }, px, 100);
      add({ id: 'regla', w: 380, h: 32, svg: tx(rule, 380, 16, 17, MUT, 'end') }, px + 780, 100);
      for (let d = 1; d <= 7; d++) add(tile(s, d, 'pc'), px + 8 + (d - 1) * 148 + (d === 7 ? 6 : 0), 156);
      const a = action(s, 'pc'); add(a, (w - a.w) / 2, 410);
      const frame = growth(52, 14, VIO, 1.5) + growth(w - 120, 12, VIO, 1.2) + slab(w, h, VIO, 0, { plain: 1 }) + inset(16, 88, w - 32, h - 116, 14, '#231E31') + tri(6, 8, 40, 40) + `<g transform="translate(${w},0) scale(-1,1)">${tri(6, 8, 40, 40)}</g>` + img('ico_daily', 34, -34, 124, 'icono') + tx('Recompensa diaria', 168, 46, 46, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, money: { ...cc, x: w - 322, y: 9 }, close: { svg: closeB(s, 38), x: w - 112, y: 5 } };
    }
    if (v) {
      const w = 378, h = 588, x = 6, y = 128, top0 = 54;
      let Y = top0 + 4;
      add({ id: 'rotulo-racha', ...label(streakText(s, 1), 354, 1) }, 12, Y); Y += 32;
      for (let d = 1; d <= 6; d++) add(tile(s, d, 'vertical'), 12 + ((d - 1) % 3) * 121, Y + Math.floor((d - 1) / 3) * 127);
      Y += 2 * 127; Y = add(tile(s, 7, 'vertical'), 12, Y) + 16;
      Y = add(action(s, 'vertical'), 12, Y) + 6;
      add({ id: 'regla', w: 354, h: 20, svg: tx(rule, 177, 10, 13, MUT) }, 12, Y);
      const frame = growth(26, 8, VIO, .7) + slab(w, h, VIO, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, h - top0 - 4, 8, '#231E31') + img('ico_daily', 10, -14, 62, 'icono') + tx('Diario', 74, 24, 25, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, money: { ...cc, x: w - 148, y: 3 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
    }
    const w = 808, h = 344, x = 18, y = 42, top0 = 50;
    for (let d = 1; d <= 7; d++) add(tile(s, d, 'movil'), 12 + (d - 1) * 102 + (d === 7 ? 4 : 0), top0 + 10);
    const a = action(s, 'movil'); add(a, (w - a.w) / 2, top0 + 176);
    add({ id: 'regla', w: 784, h: 20, svg: tx(rule, 392, 10, 12.5, MUT) }, 12, h - 34);
    const frame = growth(26, 8, VIO, .7) + slab(w, h, VIO, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, h - top0 - 8, 8, '#231E31') + img('ico_daily', 10, -14, 62, 'icono') + tx('Recompensa diaria', 74, 24, 25, CREAM, 'start') + tx(streakText(s, 1), 330, 25, 15, GOLD, 'start');
    return { W, H: HH, x, y, w, h, frame, items, money: { ...cc, x: w - 148, y: 3 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
  }
  function screenSvg(dev, s) {
    const L = layout(dev, s), hd = dev === 'vertical' ? null : H.layout('B', dev === 'consola' ? 'consola' : dev, H.state({ place: 'spawn', money: 148200, used: 96, cap: 280, crystals: s.crystals })).filter((i) => i.id !== 'crystals');
    const body = L.items.map((i) => `<g id="Diario/${i.id}" transform="translate(${i.x},${i.y})">${i.svg}</g>`).join('');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${L.W}" height="${L.H}" viewBox="0 0 ${L.W} ${L.H}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${L.W}" height="${L.H}" preserveAspectRatio="xMidYMid slice"/><g id="HUD-actual">${hd ? hd.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('') : ''}</g><rect id="velo" width="${L.W}" height="${L.H}" fill="${SH}" opacity=".45"/><g id="Diario/ventana" transform="translate(${L.x},${L.y})">${L.frame}${body}<g id="Diario/cristales" transform="translate(${L.money.x},${L.money.y})">${L.money.svg}</g><g id="Diario/cerrar" transform="translate(${L.close.x},${L.close.y})">${L.close.svg}</g></g></svg>`;
  }
  const api = { REWARDS, ICON, state, claimed, dayState, current, tomorrow, tile, action, layout, screenSvg, chipC, SIZE };
  if (node) module.exports = api; else root.DIA = api;
})(this);
