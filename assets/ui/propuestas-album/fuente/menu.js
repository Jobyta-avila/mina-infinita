// Menú "Álbum de Reliquias" Veta Viva, dibujado en SVG con las piezas del HUD y del menú de Mejoras.
// Sirve igual en el navegador (prototipo) y en Node (archivos para Figma).
(function (root) {
  const node = typeof module !== 'undefined' && module.exports;
  const H = node ? require('../../propuestas-hud/fuente/lib.js') : root.HUD, U = node ? require('../../propuestas-mejoras/fuente/menu.js') : root.MEJ;
  const { I, G, CREAM, MUT, STD, SH, lt, dk, pts, pg, ink, img, tx, fit, inset, slab, growth, shard, n1 } = H.kit;
  const { cut, btn, plate, closeB, tri } = U.kit;
  const GOLD = '#FFE3A0', AQUA = '#8FEFE6', LOCK = '#B9AFCB', TEAL = '#2C6B6A';
  // ---------- datos del juego (RelicConfig) ----------
  const RELICS = [
    ['Lata de Soda Aplastada', 'Comun', 'Envase de aluminio deformado de una marca extinta.'], ['Bota de Minero Vieja', 'Comun', 'Calzado de cuero endurecido sin suela utilizable.'], ['Fósil de Hueso', 'Rara', 'Fragmento fosilizado de fémur de origen indeterminado.'], ['Peluche de Osito Polvoriento', 'Mitica', 'Juguete antiguo cubierto de hollín sorprendentemente intacto.'],
    ['Geoda Hueca', 'Comun', 'Formación esférica de roca rellena de microcristales de cuarzo.'], ['Linterna Rota', 'Comun', 'Antigua carcasa de latón con el lente de cuarzo destrozado.'], ['Reloj de Bolsillo Detenido', 'Rara', 'Maquinaria de precisión detenida a las 04:17.'], ['Corona de Cristal', 'Mitica', 'Diadema tallada en una pieza sólida de cuarzo puro sin fracturas.'],
    ['Moneda Doblada', 'Comun', 'Disco de oro antiguo acuñado a golpe de martillo.'], ['Cuchara de Plata', 'Comun', 'Cubierto aristocrático grabado con un escudo nobiliario.'], ['Brújula Dorada', 'Rara', 'Instrumento de navegación cuya aguja apunta invariablemente hacia abajo.'], ['Corona del Rey Midas', 'Mitica', 'Aro ceremonial recubierto de una película aurífera molecularmente perfecta.'],
  ];
  const TITLES = ['Chatarrero', 'Cazagemas', 'Buscador de Oro', 'Ignífugo', 'Rompehielos', 'Arqueólogo', 'Radiactivo', 'Caminante del Vacío', 'Forjador Estelar', 'Maestro Cósmico', 'Leyenda del Subsuelo'];
  const tstyle = (p) => (p === 11 ? 'Leyenda' : p <= 4 ? 'Bronce' : p <= 8 ? 'Gelido' : 'Dorado');
  const TCOL = { Bronce: ['#C9B2A0', '#94A3B8'], Gelido: ['#38BDF8', '#34D399'], Dorado: ['#FDE68A', '#FBBF24'], Leyenda: ['#E9C6FF', '#C084FC'] };
  const RAR = { Comun: ['Común', '#B8C4D6', '#3A4256'], Rara: ['Rara', '#5CCBFF', '#1F4F73'], Mitica: ['Mítica', '#D59CFF', '#58307E'] };
  const LEG = 11, PITS = H.PITS;
  const rid = (p, i) => `P${String(p).padStart(2, '0')}_${i}`;
  const relic = (p, i) => { const r = RELICS[(p - 1) * 4 + i - 1]; return r ? { id: rid(p, i), name: r[0], rarity: r[1], lore: r[2], art: p <= 3 } : { id: rid(p, i), name: '', rarity: i === 4 ? 'Mitica' : i === 3 ? 'Rara' : 'Comun', lore: '', art: false }; };
  // ---------- estado de muestra ----------
  // owned: ids encontrados; tab: pestaña abierta; equipped: pozo del título puesto (0 = ninguno); unseen: pozos con "!".
  const state = (o) => Object.assign({ owned: ['P01_1', 'P01_2', 'P01_3', 'P01_4', 'P02_1', 'P02_2', 'P02_4', 'P03_1'], tab: 2, equipped: 1, unseen: [2], focus: '', pending: '', fresh: '', scroll: 0 }, o || {});
  const has = (s, p, i) => s.owned.includes(rid(p, i));
  const found = (s, p) => (p === LEG ? s.owned.length : [1, 2, 3, 4].filter((i) => has(s, p, i)).length);
  const done = (s, p) => (p === LEG ? s.owned.length >= 40 : found(s, p) === 4);
  const pitName = (p) => (p === LEG ? 'Leyenda' : `Pozo ${p}`);
  const accent = (p) => (p === LEG ? '#C084FC' : PITS[p - 1][1]);
  // Partir un texto en líneas de hasta n letras.
  const wrap = (t, n) => { const out = []; let l = ''; for (const w of t.split(' ')) { if ((l + ' ' + w).trim().length > n && l) { out.push(l); l = w; } else l = (l + ' ' + w).trim(); } if (l) out.push(l); return out; };
  const lines = (ls, x, y, z, c, al, lh) => ls.map((l, i) => tx(l, x, y + i * z * (lh || 1.18), z, c, al)).join('');
  const title = (p, x, y, z, al, dim) => { const [a, b] = TCOL[tstyle(p)], t = `[${TITLES[p - 1]}]`, id = 'g' + p + Math.round(x + y); return `<defs><linearGradient id="${id}" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient></defs><text x="${n1(x)}" y="${n1(y + z * .35)}" font-family="Fredoka One" font-size="${z}" fill="url(#${id})" stroke="${I}" stroke-width="${z * .16}" paint-order="stroke" text-anchor="${al || 'start'}" ${dim ? 'opacity=".45"' : ''}>${t}</text>`; };

  // ---------- piezas ----------
  const check = (cx, cy, r, m) => pg(pts(6, cx, cy + (m ? 2 : 3), r, -90), '#123434', ink(m ? 2 : 3)) + pg(pts(6, cx, cy, r, -90), TEAL, ink(m ? 2 : 3)) + `<path d="M${n1(cx - r * .42)},${n1(cy + r * .02)} L${n1(cx - r * .1)},${n1(cy + r * .34)} L${n1(cx + r * .46)},${n1(cy - r * .32)}" fill="none" stroke="#D8FFFA" stroke-width="${m ? 3 : 4.5}" stroke-linecap="round" stroke-linejoin="round"/>`;
  const bang = (cx, cy, r) => pg(pts(6, cx, cy, r, -90), '#E2505E', ink(3)) + tx('!', cx, cy, r * 1.3, CREAM);
  const lock = (cx, cy, k) => `<g transform="translate(${n1(cx)},${n1(cy)}) scale(${k})"><path d="M-7,-2 V-8 a7,7 0 0 1 14,0 V-2" fill="none" stroke="${I}" stroke-width="7"/><path d="M-7,-2 V-8 a7,7 0 0 1 14,0 V-2" fill="none" stroke="${LOCK}" stroke-width="3.5"/><path d="${cut(-11, -3, 22, 18, 4)}" fill="${LOCK}" ${ink(2.5)}/><circle cx="0" cy="5" r="2.6" fill="${I}"/></g>`;
  // Gema de pozo: hexágono con el color del bioma; dentro el número.
  const gem = (p, cx, cy, r, on, m) => { const a = accent(p), q = pts(6, cx, cy, r, -90); return pg(pts(6, cx, cy + (m ? 2 : 3), r, -90), dk(a, .55), ink(m ? 2 : 3)) + pg(q, on ? a : dk(a, .25), ink(m ? 2 : 3)) + pg([q[4], q[5], q[0], cx + ',' + cy], lt(a, .35), on ? '' : 'opacity=".6"') + (p === LEG ? shard(cx, cy + r * .55, r * .55, r * 1.1, 0, '#E9C6FF') : tx(p, cx, cy, r * (p > 9 ? .9 : 1.05), I)); };
  // Pestaña de un pozo (lista de la izquierda en PC; tira de arriba en móvil).
  function tab(s, p, form) {
    const m = form !== 'pc', w = form === 'pc' ? 252 : form === 'vertical' ? 82 : 86, h = form === 'pc' ? 44 : 48, on = s.tab === p, f = s.focus === 'tab-' + p, n = found(s, p), full = done(s, p), locked = p === LEG && !full, c = m ? 7 : 10;
    const face = on ? '#5A4C74' : locked ? '#2A2539' : '#3A3350', top = on ? '#7A6A98' : '#4A4363';
    let t = f ? `<path class="foco" d="${cut(-6, -6, w + 12, h + 12, c + 4)}" fill="${AQUA}" ${ink(3)}/>` : '';
    t += `<path d="${cut(0, 3, w, h, c)}" fill="${SH}" ${ink(m ? 2.5 : 3)}/><g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${face}" ${ink(m ? 2.5 : 3)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 3},${c * .7} H${c + 3} L0,${c} Z" fill="${top}"/>`;
    if (on) t += `<path d="M${form === 'pc' ? w - 6 : c},${form === 'pc' ? c : h - 5} ${form === 'pc' ? `V${h - c}` : `H${w - c}`}" stroke="${G}" stroke-width="${m ? 4 : 5}" stroke-linecap="round"/>`;
    const lab = `${pitName(p)}, ${p === LEG ? (full ? 'completa' : 'reúne las 40') : n + ' de 4'}${s.unseen.includes(p) ? ', hallazgo nuevo' : ''}`;
    if (form === 'pc') {
      t += gem(p, 26, h / 2, 15, !locked, 0) + tx(pitName(p), 52, h / 2, 19, locked ? LOCK : on ? GOLD : CREAM, 'start');
      if (locked) t += lock(w - 26, h / 2, .9) + tx(`${n}/40`, w - 46, h / 2, 15, LOCK, 'end');
      else if (full) t += check(w - 26, h / 2, 13);
      else t += [1, 2, 3, 4].map((i) => pg(pts(4, w - 88 + i * 15, h / 2, 6, 0), has(s, p, i) ? lt(accent(p), .2) : SH, ink(2))).join('');
    } else {
      t += gem(p, 22, h / 2, 13, !locked, 1) + tx(p === LEG ? 'Ley.' : 'P' + p, 52, 17, 15, locked ? LOCK : on ? GOLD : CREAM) + (locked ? lock(52, 35, .6) : full ? check(52, 36, 8, 1) : tx(`${n}/4`, 52, 36, 13, MUT));
    }
    t += '</g>' + (s.unseen.includes(p) ? bang(w - (m ? 4 : 6), m ? 4 : 6, m ? 9 : 11) : '');
    return { id: 'tab-' + p, w, h: h + 4, svg: `<g data-act="tab-${p}" data-label="${lab}">${t}</g>` };
  }
  // Vitrina de una reliquia: rareza arriba, la pieza sobre su peana, nombre e historia.
  function card(s, p, i, form) {
    const m = form !== 'pc', v = form === 'vertical', r = relic(p, i), got = has(s, p, i), R = RAR[r.rarity], c = m ? 8 : 12;
    const [w, h] = form === 'pc' ? [236, 336] : v ? [172, 170] : [184, 148];
    const face = got ? dk(R[2], .1) : '#272236', top = got ? lt(R[2], .18) : '#353047';
    let t = (s.fresh === r.id ? `<path class="brillo" d="${cut(-7, -7, w + 14, h + 14, c + 5)}" fill="${G}" ${ink(3)}/>` : '') + `<g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${face}" ${ink(m ? 3 : 4)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${top}"/>`;
    const ic = form === 'pc' ? 168 : v ? 92 : 80, iy = form === 'pc' ? 50 : 28, ax = w / 2;
    // Peana: un prisma bajo y facetado.
    const py = iy + ic * .86, pw = ic * .74;
    t += `<path d="M${n1(ax - pw / 2)},${n1(py)} L${n1(ax - pw / 2 + 10)},${n1(py - 10)} H${n1(ax + pw / 2 - 10)} L${n1(ax + pw / 2)},${n1(py)} L${n1(ax + pw / 2 - 6)},${n1(py + 12)} H${n1(ax - pw / 2 + 6)} Z" fill="${got ? '#4A4363' : '#2F2A40'}" ${ink(m ? 2 : 3)}/><path d="M${n1(ax - pw / 2 + 10)},${n1(py - 10)} H${n1(ax + pw / 2 - 10)} L${n1(ax + pw / 2)},${n1(py)} H${n1(ax - pw / 2)} Z" fill="${got ? '#6C6285' : '#3A3450'}"/>`;
    if (got && r.rarity !== 'Comun') t += `<g class="aura">${[0, 1, 2, 3, 4, 5].map((k) => { const a = k * Math.PI / 3 + .3, rr = ic * .5; return shard(ax + Math.cos(a) * rr, iy + ic * .5 + Math.sin(a) * rr * .7, 6, 12, k * 60, R[1]); }).join('')}</g>`;
    if (r.art) t += `<g class="pieza">${img((got ? 'rel_' : 'sil_') + r.id, ax - ic / 2, iy, ic, 'icono', got ? '' : 'opacity=".9"')}</g>`;
    else t += `<g class="pieza">${pg(pts(6, ax, iy + ic * .46, ic * .3, -90), '#3A3450', ink(m ? 3 : 4))}${tx('?', ax, iy + ic * .46, ic * .36, '#6C6285')}</g>`;
    t += plate(ax, m ? 6 : 10, w - (m ? 16 : 28), m ? 20 : 28, got ? R[0] : '???', m ? 13 : 16, m, got ? R[1] : LOCK);
    if (got) t += check(w - (m ? 14 : 22), m ? 40 : 60, m ? 10 : 14, m);
    if (form === 'pc') {
      const nm = got ? wrap(r.name, 17) : ['Sin descubrir'], ny = 252;
      t += lines(nm, ax, nm.length > 1 ? ny - 10 : ny, 20, got ? CREAM : LOCK, 'middle', 1.1);
      t += got ? lines(wrap(r.lore, 27), ax, 290, 13.5, MUT, 'middle', 1.25) : lines(['Sigue picando en el', pitName(p) + ' para encontrarla'], ax, 292, 14, '#8C84A0', 'middle', 1.25);
    } else {
      const nm = got ? wrap(r.name, v ? 17 : 18) : ['Sin descubrir'], z = 14;
      t += lines(nm, ax, h - (nm.length > 1 ? 32 : 18), z, got ? CREAM : LOCK, 'middle', 1.1);
    }
    t += '</g>';
    const lab = got ? `${r.name}, ${R[0]}` : 'Reliquia sin descubrir';
    return { id: 'reliquia-' + i, w, h, svg: `<g id="vitrina-${r.id}" class="${got ? 'hallada' : 'oculta'}" data-relic="${r.id}" data-card="${i}" data-label="${lab}">${t}</g>` };
  }
  // Cabecera del pozo abierto: nombre del bioma y cuántas lleva.
  function head(s, form) {
    const p = s.tab, m = form !== 'pc', n = found(s, p), a = accent(p), w = form === 'pc' ? 992 : form === 'vertical' ? 354 : 784, h = m ? 30 : 46;
    const name = p === LEG ? 'Las 40 reliquias del subsuelo' : `${pitName(p)} · ${PITS[p - 1][0]}`;
    const prog = p === LEG ? `${n} / 40` : `${n} / 4 halladas`;
    return { id: 'cabecera', w, h, svg: `<g transform="translate(${m ? 10 : 14},${h / 2 + (m ? 1 : 2)})">${shard(0, m ? 8 : 11, m ? 9 : 12, m ? 18 : 24, 0, a)}</g>` + tx(name, m ? 26 : 36, h / 2, fit(name, m ? 17 : 26, w * .62), GOLD, 'start') + tx(prog, w - 4, h / 2, m ? 15 : 21, done(s, p) ? AQUA : CREAM, 'end') };
  }
  // Pie: el título del pozo y su botón.
  function reward(s, form) {
    const p = s.tab, m = form !== 'pc', v = form === 'vertical', ok = done(s, p), eq = s.equipped === p, miss = p === LEG ? 40 - s.owned.length : 4 - found(s, p);
    const w = form === 'pc' ? 992 : v ? 354 : 784, h = form === 'pc' ? 108 : v ? 112 : 58;
    const bw = form === 'pc' ? 340 : v ? 330 : 250, bh = form === 'pc' ? 72 : v ? 48 : 44;
    let b;
    if (s.pending === 'equip') b = ['off', [[eq ? 'Quitando…' : 'Equipando…', m ? 18 : 26]]];
    else if (eq) b = ['done', [['Equipado', m ? 20 : 28], ['Pulsa para quitarlo', m ? 11.5 : 15, '#BFF5EE']]];
    else if (ok) b = ['gold', [['Equipar título', m ? 20 : 30]]];
    else b = ['off', [[p === LEG ? `Faltan ${miss} reliquias` : `Faltan ${miss} de 4`, m ? 17 : 24], [p === LEG ? 'Reúne las 40 del subsuelo' : 'Encuentra las 4 de este pozo', m ? 11.5 : 15, MUT]]];
    const bx = v ? (w - bw) / 2 : w - bw - (m ? 8 : 18), by = v ? h - bh - 10 : (h - bh) / 2 - 3;
    let t = `<path d="${cut(0, 0, w, h, m ? 8 : 12)}" fill="#231E31" ${ink(m ? 3 : 4)}/>`;
    const lx = m ? 14 : 24, ty = v ? 16 : m ? h / 2 - 9 : 24;
    t += tx(p === LEG ? 'Título legendario' : 'Título del pozo', lx, ty, m ? 12 : 16, MUT, 'start') + title(p, lx, ty + (m ? 20 : 30), m ? 20 : 32, 'start', !ok);
    if (!m) t += tx(ok ? 'Se ve sobre tu cabeza y en el chat' : p === LEG ? 'Se gana con las 40 reliquias' : 'Se gana al completar el pozo', lx, 86, 14, '#8C84A0', 'start');
    t += btn('equip', bx, by, bw, bh, b[0], b[1], s, m);
    return { id: 'titulo', w, h, svg: t };
  }
  const chip = (s, m) => { const n = s.owned.length, w = m ? 108 : 190, h = m ? 34 : 56; return { w, h, svg: `<path d="${cut(0, 0, w, h, m ? 7 : 11)}" fill="${STD}" ${ink(m ? 3 : 4)}/>` + img('ico_album', m ? -8 : -14, m ? -8 : -14, m ? 50 : 84, 'icono') + tx(`${n} / 40`, w / 2 + (m ? 18 : 30), h / 2, m ? 17 : 26, GOLD) }; };

  // ---------- ventana ----------
  const SIZE = { pc: [1920, 1080], consola: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
  const TABS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, LEG];
  function layout(dev, s) {
    const m = dev === 'movil' || dev === 'vertical', [W, HH] = SIZE[dev], v = dev === 'vertical', items = [], add = (c, X, Y) => { items.push({ ...c, x: X, y: Y }); return Y + c.h; };
    if (!m) {
      const w = 1320, h = 700, x = (W - w) / 2, y = 214;
      TABS.forEach((p, k) => add(tab(s, p, 'pc'), 24, 104 + k * 50));
      add(head(s, 'pc'), 304, 98);
      if (s.tab === LEG) add({ id: 'leyenda', w: 992, h: 336, svg: legend(s, 992, 336, 0) }, 304, 154);
      else for (let i = 1; i <= 4; i++) add(card(s, s.tab, i, 'pc'), 304 + (i - 1) * 252, 154);
      add(reward(s, 'pc'), 304, 508);
      const frame = growth(52, 14, G, 1.5) + growth(w - 120, 12, G, 1.2) + slab(w, h, G, 0, { plain: 1 }) + inset(16, 88, w - 32, h - 116, 14, '#231E31') + tri(6, 8, 40, 40) + `<g transform="translate(${w},0) scale(-1,1)">${tri(6, 8, 40, 40)}</g>` + img('ico_album', 30, -38, 128, 'icono') + tx('Álbum de Reliquias', 168, 46, 46, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, money: { ...chip(s), x: w - 330, y: 14 }, close: { svg: closeB(s, 38), x: w - 112, y: 5 } };
    }
    if (v) {
      const w = 378, h = 746, x = 6, y = 58, top0 = 54;
      // Pestañas en dos filas que se deslizan de lado.
      TABS.forEach((p, k) => add(tab(s, p, 'vertical'), 12 + (k % 4) * 88, top0 + 6 + Math.floor(k / 4) * 56));
      let Y = top0 + 176; Y = add(head(s, 'vertical'), 12, Y) + 6;
      if (s.tab === LEG) Y = add({ id: 'leyenda', w: 354, h: 352, svg: legend(s, 354, 352, 1) }, 12, Y) + 10;
      else { for (let i = 1; i <= 4; i++) add(card(s, s.tab, i, 'vertical'), 12 + ((i - 1) % 2) * 182, Y + Math.floor((i - 1) / 2) * 180); Y += 362; }
      add(reward(s, 'vertical'), 12, Y - 2);
      const frame = growth(26, 8, G, .7) + slab(w, h, G, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, h - top0 - 4, 8, '#231E31') + img('ico_album', 8, -16, 64, 'icono') + tx('Álbum', 74, 24, 25, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, clip: null, money: { ...chip(s, 1), x: w - 168, y: 7 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
    }
    const w = 808, h = 368, x = 18, y = 14, top0 = 50;
    TABS.forEach((p, k) => add(tab(s, p, 'movil'), 12 + k * 92 - s.scroll, top0 + 4));
    add(head(s, 'movil'), 12, top0 + 62);
    if (s.tab === LEG) add({ id: 'leyenda', w: 784, h: 148, svg: legend(s, 784, 148, 1) }, 12, top0 + 96);
    else for (let i = 1; i <= 4; i++) add(card(s, s.tab, i, 'movil'), 12 + (i - 1) * 200, top0 + 96);
    add(reward(s, 'movil'), 12, h - 66);
    const frame = growth(26, 8, G, .7) + slab(w, h, G, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, h - top0 - 8, 8, '#231E31') + img('ico_album', 8, -16, 64, 'icono') + tx('Álbum de Reliquias', 74, 24, 25, CREAM, 'start');
    return { W, H: HH, x, y, w, h, frame, items, clip: { x: 7, y: top0, w: w - 14, h: 60 }, money: { ...chip(s, 1), x: w - 168, y: 7 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
  }
  // Pestaña Leyenda: los 10 títulos de pozo en una vitrina larga, con el legendario en el centro.
  function legend(s, w, h, m) {
    const n = s.owned.length, ok = n >= 40;
    let t = `<path d="${cut(0, 0, w, h, m ? 8 : 12)}" fill="#2B2440" ${ink(m ? 3 : 4)}/>`;
    const cx = w / 2, cy = m ? 52 : 86;
    t += `<g class="rayos">${[...Array(12)].map((_, i) => { const a = i * Math.PI / 6, b = a + .14, r = m ? 70 : 120; return `<path d="M${cx},${cy} L${n1(cx + Math.cos(a - .14) * r)},${n1(cy + Math.sin(a - .14) * r)} L${n1(cx + Math.cos(b) * r)},${n1(cy + Math.sin(b) * r)} Z" fill="#C084FC" opacity="${i % 2 ? .12 : .24}"/>`; }).join('')}</g>`;
    t += shard(cx - (m ? 26 : 44), cy + (m ? 22 : 36), m ? 14 : 24, m ? 30 : 52, -22, '#B08BFA') + shard(cx + (m ? 26 : 44), cy + (m ? 22 : 36), m ? 14 : 24, m ? 30 : 52, 22, '#B08BFA') + shard(cx, cy + (m ? 26 : 44), m ? 20 : 34, m ? 52 : 88, 0, '#E9C6FF');
    t += tx(ok ? '¡Las 40 reliquias, completas!' : `${n} de 40 reliquias`, cx, cy + (m ? 44 : 76), m ? 16 : 26, ok ? GOLD : CREAM);
    // Barra de 10 pozos: un segmento por pozo completo.
    const bw = Math.min(w - 40, m ? 330 : 620), bx = cx - bw / 2, by = cy + (m ? 64 : 112), sw = bw / 10;
    for (let p = 1; p <= 10; p++) t += `<path d="${cut(bx + (p - 1) * sw + 2, by, sw - 4, m ? 14 : 22, m ? 3 : 5)}" fill="${done(s, p) ? PITS[p - 1][1] : SH}" ${ink(2)}/>`;
    if (!m || h > 300) t += tx('Cada segmento es un pozo completo', cx, by + (m ? 30 : 46), m ? 12 : 15, MUT);
    { const cols = m ? 2 : 5, cw = (w - 24) / cols, ly = by + (m ? 58 : 76); if (!m || h > 300) t += TITLES.slice(0, 10).map((x, k) => title(k + 1, 12 + cw * (k % cols) + cw / 2, ly + Math.floor(k / cols) * (m ? 28 : 34), m ? 14 : 15, 'middle').replace(/fill="url/, done(s, k + 1) ? 'fill="url' : 'opacity=".35" fill="url')).join(''); }
    return t;
  }
  function screenSvg(dev, s) {
    const L = layout(dev, s), hd = dev === 'vertical' ? null : H.layout('B', dev === 'consola' ? 'consola' : dev, H.state({ place: 'spawn', money: 148200, used: 96, cap: 280, crystals: 26 }));
    const tabsIn = L.items.filter((i) => /^tab-/.test(i.id)), rest = L.items.filter((i) => !/^tab-/.test(i.id));
    const g = (i) => `<g id="Album/${i.id}" transform="translate(${i.x},${i.y})">${i.svg}</g>`;
    const tabs = L.clip ? `<clipPath id="tira"><rect x="${L.clip.x}" y="${L.clip.y}" width="${L.clip.w}" height="${L.clip.h}"/></clipPath><g id="Album/pestanas" clip-path="url(#tira)">${tabsIn.map(g).join('')}</g>` : `<g id="Album/pestanas">${tabsIn.map(g).join('')}</g>`;
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${L.W}" height="${L.H}" viewBox="0 0 ${L.W} ${L.H}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${L.W}" height="${L.H}" preserveAspectRatio="xMidYMid slice"/><g id="HUD-actual">${hd ? hd.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('') : ''}</g><rect id="velo" width="${L.W}" height="${L.H}" fill="${SH}" opacity=".45"/><g id="Album/ventana" transform="translate(${L.x},${L.y})">${L.frame}${tabs}${rest.map(g).join('')}<g id="Album/contador" transform="translate(${L.money.x},${L.money.y})">${L.money.svg}</g><g id="Album/cerrar" transform="translate(${L.close.x},${L.close.y})">${L.close.svg}</g></g></svg>`;
  }
  const api = { RELICS, TITLES, LEG, TABS, state, has, found, done, relic, tab, card, head, reward, legend, chip, layout, screenSvg, SIZE };
  if (node) module.exports = api; else root.ALB = api;
})(this);
