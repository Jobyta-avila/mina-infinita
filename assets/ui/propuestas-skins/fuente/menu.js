// Menú "Stand de skins" Veta Viva, dibujado en SVG con las piezas del HUD y del menú de Mejoras.
// Sirve igual en el navegador (prototipo) y en Node (archivos para Figma).
(function (root) {
  const node = typeof module !== 'undefined' && module.exports;
  const H = node ? require('../../propuestas-hud/fuente/lib.js') : root.HUD, U = node ? require('../../propuestas-mejoras/fuente/menu.js') : root.MEJ;
  const { I, G, CREAM, MUT, STD, SH, lt, dk, pts, pg, ink, img, tx, fit, inset, slab, growth, shard, n1 } = H.kit;
  const { cut, btn, plate, closeB, tri } = U.kit;
  const GOLD = '#FFE3A0', AQUA = '#8FEFE6', LOCK = '#B9AFCB', TEAL = '#2C6B6A', VIO = '#B08BFA';
  // ---------- datos del juego (CosmeticConfig y Cosmetics.lockText) ----------
  const SLOTS = [['Hat', 'Cascos', 'pz_Hat_ClassicMiner'], ['Back', 'Mochilas', 'pz_Backpack_Explorer'], ['Pet', 'Mascotas', 'pz_Pet_Mole']];
  const ITEMS = [
    ['Hat_ClassicMiner', 'Casco clásico de minero', 'Hat', 'Free'], ['Hat_Explorer', 'Sombrero de excavador', 'Hat', 'Pass', 99], ['Hat_CrystalCrown', 'Corona de cristal', 'Hat', 'Pit10'],
    ['Backpack_Explorer', 'Mochila de explorador', 'Back', 'Prestige'], ['Backpack_CrystalBasket', 'Canasta de cristales', 'Back', 'Pass', 99], ['Backpack_MagmaTank', 'Tanque de magma', 'Back', 'Pass', 149], ['Backpack_CosmicCore', 'Mochila cósmica', 'Back', 'Pass', 199],
    ['Pet_Mole', 'Topo minero', 'Pet', 'Mole'], ['Pet_QuartzBat', 'Murciélago de cuarzo', 'Pet', 'Prestige'], ['Pet_LavaGolem', 'Golem de lava', 'Pet', 'Pass', 99], ['Pet_IceFox', 'Zorro de hielo', 'Pet', 'Pass', 249], ['Pet_CosmicSpirit', 'Espíritu cósmico', 'Pet', 'Pit10'], ['Pet_MiniBrumito', 'Mini Brumito', 'Pet', 'Boss5'],
  ].map(([id, name, slot, unlock, price]) => ({ id, name, slot, unlock, price }));
  const REQ = { Mole: 'Rescátalo en la mina', Prestige: 'Haz tu primer prestigio', Pit10: 'Llega al Pozo 10', Boss5: 'Vence a Brumito en el Pozo 5' };
  const FEM = ['Hat_CrystalCrown', 'Backpack_Explorer', 'Backpack_CrystalBasket', 'Backpack_CosmicCore'], oa = (it) => (FEM.includes(it.id) ? 'a' : 'o'), lo = (it) => (FEM.includes(it.id) ? 'la' : 'lo');
  const item = (id) => ITEMS.find((i) => i.id === id), of = (slot) => ITEMS.filter((i) => i.slot === slot);
  // ---------- estado de muestra ----------
  // owned: piezas propias; eq: lo puesto por hueco; sel: la que se prueba; soon: pases todavía sin publicar.
  const state = (o) => { const s = Object.assign({ owned: ['Hat_ClassicMiner', 'Backpack_Explorer', 'Pet_Mole', 'Pet_QuartzBat'], eq: { Hat: 'Hat_ClassicMiner', Back: '', Pet: 'Pet_Mole' }, tab: 'Pet', sel: '', soon: [], focus: '', pending: '' }, o || {}); s.eq = { ...s.eq }; if (!s.sel) s.sel = s.eq[s.tab] || of(s.tab)[0].id; return s; };
  const status = (s, it) => (s.eq[it.slot] === it.id ? 'on' : s.owned.includes(it.id) ? 'own' : it.unlock === 'Pass' ? (s.soon.includes(it.id) ? 'soon' : 'pass') : 'lock');
  const count = (s, slot) => of(slot).filter((i) => s.owned.includes(i.id)).length;
  const wrap = (t, n) => { const out = []; let l = ''; for (const w of t.split(' ')) { if ((l + ' ' + w).trim().length > n && l) { out.push(l); l = w; } else l = (l + ' ' + w).trim(); } if (l) out.push(l); return out; };
  const lines = (ls, x, y, z, c, al, lh) => ls.map((l, i) => tx(l, x, y + (i - (ls.length - 1) / 2) * z * (lh || 1.12), z, c, al)).join('');

  // ---------- piezas ----------
  const check = (cx, cy, r, m) => pg(pts(6, cx, cy + (m ? 2 : 3), r, -90), '#123434', ink(m ? 2 : 3)) + pg(pts(6, cx, cy, r, -90), TEAL, ink(m ? 2 : 3)) + `<path d="M${n1(cx - r * .42)},${n1(cy + r * .02)} L${n1(cx - r * .1)},${n1(cy + r * .34)} L${n1(cx + r * .46)},${n1(cy - r * .32)}" fill="none" stroke="#D8FFFA" stroke-width="${m ? 3 : 4.5}" stroke-linecap="round" stroke-linejoin="round"/>`;
  const lock = (cx, cy, k) => `<g transform="translate(${n1(cx)},${n1(cy)}) scale(${k})"><path d="M-7,-2 V-8 a7,7 0 0 1 14,0 V-2" fill="none" stroke="${I}" stroke-width="7"/><path d="M-7,-2 V-8 a7,7 0 0 1 14,0 V-2" fill="none" stroke="${LOCK}" stroke-width="3.5"/><path d="${cut(-11, -3, 22, 18, 4)}" fill="${LOCK}" ${ink(2.5)}/><circle cx="0" cy="5" r="2.6" fill="${I}"/></g>`;
  const top = (w, c, f) => `<path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${f}"/>`;
  // Franja de estado al pie de cada vitrina.
  const TAG = { on: [TEAL, '#D8FFFA'], own: ['#4A4363', CREAM], pass: ['#6B4A1E', G], soon: ['#2A2539', MUT], lock: ['#1F1A2C', LOCK] };
  const tagText = (st, it) => (st === 'on' ? 'Puest' + oa(it) : st === 'own' ? 'Tuy' + oa(it) : st === 'pass' ? `R$ ${it.price}` : st === 'soon' ? 'Próximamente' : REQ[it.unlock]);
  function tag(st, it, x, y, w, h, z, m) {
    const [f, c] = TAG[st], t = st === 'lock' && it.unlock === 'Boss5' ? 'Vence a Brumito' : tagText(st, it), lk = st === 'lock', q = lk ? h * .5 : 0, zz = fit(t, z, w - 18 - q * 1.6);
    const half = t.length * zz * .27;
    return `<g class="placa"><path d="${cut(x, y, w, h, m ? 5 : 8)}" fill="${f}" ${ink(m ? 2 : 3)}/>${lk ? lock(x + w / 2 - half - 3, y + h / 2 - h * .02, h / 42) : ''}${tx(t, x + w / 2 + q * .8, y + h / 2, zz, c)}</g>`;
  }
  function tab(s, slot, form, w, h) {
    const m = form !== 'pc', [, name, ic] = SLOTS.find((x) => x[0] === slot), on = s.tab === slot, f = s.focus === 'tab-' + slot, c = m ? 7 : 11, n = count(s, slot), N = of(slot).length;
    let t = f ? `<path class="foco" d="${cut(-6, -6, w + 12, h + 14, c + 4)}" fill="${AQUA}" ${ink(3)}/>` : '';
    t += `<path d="${cut(0, m ? 3 : 5, w, h, c)}" fill="${SH}" ${ink(m ? 2.5 : 4)}/><g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${on ? '#5A4C74' : '#3A3350'}" ${ink(m ? 2.5 : 4)}/>${top(w, c, on ? '#7A6A98' : '#4A4363')}`;
    if (on) t += `<path d="M${c + 2},${h - (m ? 4 : 5)} H${w - c - 2}" stroke="${G}" stroke-width="${m ? 4 : 6}" stroke-linecap="round"/>`;
    const v = form === 'vertical', q = m ? (v ? 30 : 36) : 50, x0 = q + (m ? (v ? 7 : 12) : 24);
    t += img(ic, m ? (v ? 5 : 8) : 14, h / 2 - q / 2 - 1, q, 'icono');
    if (m) t += tx(name, x0, h / 2 - 9, v ? 14 : 16, on ? GOLD : CREAM, 'start') + tx(`${n} de ${N}`, x0, h / 2 + 9, 12.5, MUT, 'start');
    else t += tx(name, x0, h / 2 - 1, 24, on ? GOLD : CREAM, 'start') + tx(`${n}/${N}`, w - 18, h / 2 - 1, 19, MUT, 'end');
    return { id: 'tab-' + slot, w, h: h + 4, svg: `<g data-act="tab-${slot}" data-label="${name}, tienes ${n} de ${N}">${t}</g></g>` };
  }
  // Vitrina: la pieza, su nombre y cómo está. La elegida lleva borde dorado.
  function card(s, id, form, w, h) {
    const it = item(id), st = status(s, it), m = form !== 'pc', sel = s.sel === id, f = s.focus === id, c = m ? 8 : 12, mine = st === 'on' || st === 'own', dim = st === 'lock' || st === 'soon';
    const face = st === 'on' ? '#2B4A55' : mine ? '#4B3D72' : dim ? '#2D2740' : '#403359', hi = st === 'on' ? '#3F7079' : mine ? '#6A58A0' : dim ? '#3A3350' : '#5C4A7E';
    let t = f ? `<path class="foco" d="${cut(m ? -9 : -15, m ? -9 : -15, w + (m ? 18 : 30), h + (m ? 18 : 30), c + (m ? 6 : 10))}" fill="${AQUA}" ${ink(3)}/>` : '';
    if (sel) t += `<path class="elegida" d="${cut(m ? -5 : -8, m ? -5 : -8, w + (m ? 10 : 16), h + (m ? 10 : 16), c + (m ? 3 : 5))}" fill="${G}" ${ink(m ? 2.5 : 3)}/>`;
    t += `<g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${face}" ${ink(m ? 3 : 4)}/>${top(w, c, hi)}`;
    const th = m ? 24 : 36, pad = m ? 7 : 12, ty = h - th - pad, side = m && h < 150, art = (x, y, q) => `<g class="pieza" ${dim ? 'opacity=".78"' : ''}>${pg(pts(6, x + q / 2, y + q / 2, q * .52, 0), dk(face, .35))}${img('pz_' + id, x, y, q, 'icono')}</g>`;
    if (side) { const wide = w > 250, q = wide ? 78 : 72; t += art(8, 6, q) + lines(wrap(it.name, w > 300 ? 26 : wide ? 14 : 10), q + 14, 6 + q / 2, wide ? 18 : 14, dim ? LOCK : CREAM, 'start'); }
    else { const nh = m ? 40 : h > 300 ? 74 : 34, q = Math.min(w - 40, ty - nh - (m ? 8 : 14)), nm = m || h > 300 ? wrap(it.name, m ? 18 : 16) : [it.name]; t += art((w - q) / 2, m ? 6 : 10 + (h > 300 ? (ty - nh - 14 - q) / 2 : 0), q) + lines(nm, w / 2, ty - nh / 2 - (m ? 0 : 1), m ? 15 : h > 300 ? 24 : fit(it.name, 20, w - 24), dim ? LOCK : CREAM); }
    t += tag(st, it, pad, ty, w - pad * 2, th, m ? 13.5 : 18, m) + '</g>';
    if (st === 'on') t += check(w - (m ? 14 : 24), m ? 14 : 24, m ? 10 : 16, m);
    return { id: 'skin-' + id, w, h, svg: `<g data-act="${id}" data-skin="${id}" data-label="${it.name}, ${tagText(st, it)}${sel ? ', probándola' : ''}">${t}</g>` };
  }
  // Botón único del probador.
  function action(s, m) {
    const it = item(s.sel), st = status(s, it), a = m ? 19 : 28, b = m ? 11.5 : 15;
    if (s.pending) return ['off', [[s.pending === 'buy' ? 'Abriendo compra…' : st === 'on' ? 'Quitando…' : 'Equipando…', m ? 17 : 25]]];
    if (st === 'on') return ['done', [['Equipad' + oa(it), a], ['Pulsa para quitar' + lo(it), b, '#BFF5EE']]];
    if (st === 'own') return ['gold', [['Equipar', m ? 21 : 32]]];
    if (st === 'pass') return ['gold', [[`Comprar por R$ ${it.price}`, m ? 18 : 27], ['Roblox te pide confirmar', b, '#6B4A1E']]];
    if (st === 'soon') return ['off', [['Próximamente', a]]];
    return ['off', [['Bloqueado', m ? 18 : 25], [REQ[it.unlock], b, MUT]]];
  }
  const source = (it) => (it.unlock === 'Pass' ? 'Pase de Roblox' : it.unlock === 'Free' ? 'Gratis' : it.unlock === 'Mole' ? 'Se gana rescatándolo en la mina' : { Prestige: 'Se gana con tu primer prestigio', Pit10: 'Se gana al llegar al Pozo 10', Boss5: 'Se gana al vencer a Brumito' }[it.unlock]);
  // Probador: tu personaje con la pieza elegida. El avatar mira de espaldas con las mochilas.
  function booth(s, form, w, h) {
    const it = item(s.sel), st = status(s, it), m = form !== 'pc', v = form === 'vertical', c = m ? 8 : 12, [k, ls] = action(s, m);
    const av = it.slot === 'Pet' ? 'av_' + (s.eq.Hat || 'Base') : 'av_' + it.id, pet = it.slot === 'Pet' ? it.id : s.eq.Pet;
    const sw = v ? 176 : w, sh = v ? h : h - (m ? 112 : 176), cx = sw / 2 - (pet ? sw * .1 : 0), q = Math.min(sh - (m ? 34 : 56), sw * 1.05), base = sh - (m ? 12 : 22), ay = base - q * .965;
    let t = `<path d="${cut(0, 0, w, h, c)}" fill="#2B2440" ${ink(m ? 3 : 4)}/>`;
    // Haz de luz y tarima facetada.
    t += `<g id="luz"><path d="M${sw * .36},${m ? 3 : 4} H${sw * .64} L${sw * .92},${base} H${sw * .08} Z" fill="${VIO}" opacity=".16"/><path d="M${sw * .43},${m ? 3 : 4} H${sw * .57} L${sw * .74},${base} H${sw * .26} Z" fill="#E9C6FF" opacity=".14"/></g>`;
    const pw = sw * .84, px = (sw - pw) / 2, ph = m ? 14 : 26, d = m ? 9 : 18;
    t += `<g id="tarima"><path d="M${px},${base} L${px + d * 1.6},${base - ph} H${px + pw - d * 1.6} L${px + pw},${base} L${px + pw - d},${base + d} H${px + d} Z" fill="#4A4363" ${ink(m ? 2.5 : 4)}/><path d="M${px},${base} L${px + d * 1.6},${base - ph} H${px + pw - d * 1.6} L${px + pw},${base} Z" fill="#857AA3"/><path d="M${px + d},${base + d * .5} H${px + pw - d}" stroke="${G}" stroke-width="${m ? 2 : 4}"/></g>`;
    t += `<g class="maniqui">${img(av, cx - q / 2, ay - (m ? 3 : 6), q, 'avatar')}</g>`;
    if (pet) { const p = q * (it.slot === 'Pet' ? .42 : .3); t += `<g class="mascota">${img('pz_' + pet, sw - p - (m ? 6 : 14), base - p - (it.slot === 'Pet' ? q * .1 : 0), p, 'mascota')}</g>`; }
    t += plate(sw / 2, m ? 6 : 12, m ? 96 : 170, m ? 20 : 32, st === 'on' ? (FEM.includes(it.id) ? 'La llevas puesta' : 'Lo llevas puesto') : 'Probando', m ? 12 : 18, m, st === 'on' ? AQUA : GOLD);
    const tx0 = v ? 176 : 0, tw = v ? w - 184 : w, mid = tx0 + tw / 2;
    const hatNote = it.slot === 'Hat' ? `Tapa tu pelo mientras ${lo(it)} llevas` : '';
    if (v) { t += lines(wrap(it.name, 14), mid, 62, 20, GOLD) + lines(wrap(st === 'on' || st === 'own' ? 'Ya es tuy' + oa(it) : source(it), 20), mid, 112, 13.5, MUT) + (hatNote ? lines(wrap(hatNote, 20), mid, 146, 12.5, '#9D94B2') : ''); t += btn('main', tx0, h - 62, tw, 48, k, ls, s, 1); }
    else if (m) t += tx(it.name, mid, sh + 14, fit(it.name, 18, w - 20), GOLD) + tx(hatNote || (st === 'on' || st === 'own' ? 'Ya es tuy' + oa(it) : source(it)), mid, sh + 33, 12, MUT) + btn('main', 10, h - 58, w - 20, 46, k, ls, s, 1);
    else t += tx(it.name, mid, sh + 22, fit(it.name, 29, w - 32), GOLD) + tx(hatNote || (st === 'on' || st === 'own' ? 'Ya es tuy' + oa(it) : source(it)), mid, sh + 54, 17, MUT) + btn('main', 22, h - 96, w - 44, 74, k, ls, s, 0);
    return { id: 'probador', w, h, svg: t };
  }
  const chip = (s, m) => { const n = s.owned.length, w = m ? 104 : 190, h = m ? 34 : 56; return { w, h, svg: `<path d="${cut(0, 0, w, h, m ? 7 : 11)}" fill="${STD}" ${ink(m ? 3 : 4)}/>` + check(m ? 18 : 32, h / 2, m ? 10 : 16, m) + tx(`${n} / ${ITEMS.length}`, w / 2 + (m ? 14 : 24), h / 2, m ? 17 : 26, GOLD) }; };

  // ---------- ventana ----------
  const SIZE = { pc: [1920, 1080], consola: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
  // Las vitrinas llenan siempre el mismo hueco: 3 altas, 4 en cuadro o 6 en dos filas.
  function cells(n, form, x, y, w, h, g) { const v = form === 'vertical', cols = v ? (n === 3 ? 1 : 2) : n === 4 ? 2 : 3, rows = Math.ceil(n / cols), cw = (w - g * (cols - 1)) / cols, ch = (h - g * (rows - 1)) / rows; return [...Array(n)].map((_, i) => [x + (i % cols) * (cw + g), y + Math.floor(i / cols) * (ch + g), cw, ch]); }
  function layout(dev, s) {
    const m = dev === 'movil' || dev === 'vertical', [W, HH] = SIZE[dev], v = dev === 'vertical', form = m ? dev : 'pc', items = [], add = (c, X, Y) => items.push({ ...c, x: X, y: Y }), L = of(s.tab);
    const put = (x, y, w, h, g) => cells(L.length, form, x, y, w, h, g).forEach(([a, b, cw, ch], i) => add(card(s, L[i].id, form, cw, ch), a, b));
    if (!m) {
      const w = 1320, h = 700, x = (W - w) / 2, y = 214;
      add(booth(s, 'pc', 400, 558), 32, 102);
      SLOTS.forEach(([k], i) => add(tab(s, k, 'pc', 270, 56), 454 + i * 283, 102));
      put(454, 182, 836, 478, 14);
      const frame = growth(52, 14, VIO, 1.5) + growth(w - 120, 12, VIO, 1.2) + slab(w, h, VIO, 0, { plain: 1 }) + inset(16, 88, w - 32, h - 104, 14, '#231E31') + tri(6, 8, 40, 40) + `<g transform="translate(${w},0) scale(-1,1)">${tri(6, 8, 40, 40)}</g>` + img('pz_Hat_ClassicMiner', 32, -36, 124, 'icono') + tx('Stand de skins', 168, 46, 46, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, chip: { ...chip(s), x: w - 330, y: 14 }, close: { svg: closeB(s, 38), x: w - 112, y: 5 } };
    }
    if (v) {
      const w = 378, h = 746, x = 6, y = 58;
      add(booth(s, 'vertical', 354, 246), 12, 58);
      SLOTS.forEach(([k], i) => add(tab(s, k, 'vertical', 114, 46), 12 + i * 120, 314));
      put(14, 376, 350, 354, 10);
      const frame = growth(26, 8, VIO, .7) + slab(w, h, VIO, 1, { plain: 1 }) + inset(7, 50, w - 14, h - 60, 8, '#231E31') + img('pz_Hat_ClassicMiner', 10, -14, 58, 'icono') + tx('Skins', 76, 24, 25, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, chip: { ...chip(s, 1), x: w - 164, y: 7 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
    }
    const w = 808, h = 368, x = 18, y = 14;
    add(booth(s, 'movil', 232, 300), 14, 54);
    SLOTS.forEach(([k], i) => add(tab(s, k, 'movil', 174, 44), 258 + i * 181, 54));
    put(260, 114, 532, 238, 10);
    const frame = growth(26, 8, VIO, .7) + slab(w, h, VIO, 1, { plain: 1 }) + inset(7, 46, w - 14, h - 54, 8, '#231E31') + img('pz_Hat_ClassicMiner', 10, -14, 58, 'icono') + tx('Stand de skins', 76, 24, 25, CREAM, 'start');
    return { W, H: HH, x, y, w, h, frame, items, chip: { ...chip(s, 1), x: w - 164, y: 7 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
  }
  function screenSvg(dev, s) {
    const L = layout(dev, s), hd = dev === 'vertical' ? null : H.layout('B', dev === 'consola' ? 'consola' : dev, H.state({ place: 'spawn', money: 148200, used: 96, cap: 280, crystals: 26 }));
    const g = (i) => `<g id="Skins/${i.id}" transform="translate(${n1(i.x)},${n1(i.y)})">${i.svg}</g>`;
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${L.W}" height="${L.H}" viewBox="0 0 ${L.W} ${L.H}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${L.W}" height="${L.H}" preserveAspectRatio="xMidYMid slice"/><g id="HUD-actual">${hd ? hd.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('') : ''}</g><rect id="velo" width="${L.W}" height="${L.H}" fill="${SH}" opacity=".45"/><g id="Skins/ventana" transform="translate(${L.x},${L.y})">${L.frame}${L.items.map(g).join('')}<g id="Skins/contador" transform="translate(${L.chip.x},${L.chip.y})">${L.chip.svg}</g><g id="Skins/cerrar" transform="translate(${L.close.x},${L.close.y})">${L.close.svg}</g></g></svg>`;
  }
  const api = { SLOTS, ITEMS, REQ, item, of, state, status, count, tab, card, booth, chip, layout, screenSvg, SIZE };
  if (node) module.exports = api; else root.SKN = api;
})(this);
