// Menú del Taller del Museo "Veta Viva", dibujado en SVG con las piezas del HUD y del menú de Mejoras.
// Sirve igual en el navegador (prototipo) y en Node (archivos para Figma).
(function (root) {
  const node = typeof module !== 'undefined' && module.exports;
  const H = node ? require('../../propuestas-hud/fuente/lib.js') : root.HUD, U = node ? require('../../propuestas-mejoras/fuente/menu.js') : root.MEJ;
  const { I, G, CREAM, MUT, ST, STD, SH, TURQ, lt, dk, pts, pg, ink, img, tx, fit, inset, slab, growth, n1 } = H.kit;
  const { cut, btn, hex, plate, label, closeB, tri, bar } = U.kit;
  const GOLD = '#FFE3A0', PINK = '#FFB9BC', AMB = '#FFDD93';
  // ---------- datos del juego (Config.Pits y MuseumConfig) ----------
  const PITS = [['Mina Superficial', '#C68A58'], ['Caverna Cristalina', '#B08BFA'], ['Cámara Áurea', '#F5C45C'], ['Núcleo Volcánico', '#FF9A57'], ['Glaciar Abisal', '#74DEF4'], ['Ruinas Preciosas', '#7CD3A4'], ['Fosa Radiactiva', '#AFE85C'], ['Abismo del Vacío', '#BB93FF'], ['Fragua Solar', '#FFC767'], ['Dimensión Cósmica', '#83DCEB']];
  // id del mineral: nombre, color de Config, dibujo
  const ORES = { Roca: ['Roca', '#787878', 'Stone'], Cobre: ['Cobre', '#B87333', 'Copper'], Hierro: ['Hierro', '#A59C94', 'Iron'], Cuarzo: ['Cuarzo', '#F0D7E1', 'Quartz'], Amatista: ['Amatista', '#9650C8', 'Amethyst'], Esmeralda: ['Esmeralda', '#28BE6E', 'Emerald'], Plata: ['Plata', '#C8CDD7', 'Silver'], Oro: ['Oro', '#E6B93C', 'Gold'], Platino: ['Platino', '#E1E6F0', 'Platinum'], Basalto: ['Basalto', '#3C3A3E', 'Basalt'], Obsidiana: ['Obsidiana', '#281E3C', 'Obsidian'], Magma: ['Magma', '#FF5A14', 'Magma'], Permafrost: ['Permafrost', '#5B8FB9', 'Permafrost'], Zafiro: ['Zafiro', '#0F52BA', 'Sapphire'], Criocristal: ['Criocristal', '#00F5D4', 'Cryocrystal'], Jade: ['Jade', '#4CAF50', 'Jade'], Malaquita: ['Malaquita', '#00796B', 'Malachite'], Reliquia: ['Reliquia Antigua', '#D4AF37', 'AncientRelic'], Titanio: ['Titanio', '#718096', 'Titanium'], Uranio: ['Uranio', '#39FF14', 'Uranium'], Plutonio: ['Plutonio', '#84E230', 'Plutonium'], Sombrita: ['Sombrita', '#121216', 'Shadowstone'], AmatistaOscura: ['Amatista Oscura', '#4C1D95', 'DarkAmethyst'], MateriaOscura: ['Materia Oscura', '#A855F7', 'DarkMatter'], Topacio: ['Topacio', '#F59E0B', 'Topaz'], RubiSolar: ['Rubí Solar', '#DC2626', 'SolarRuby'], NucleoEstelar: ['Núcleo Estelar', '#FBBF24', 'StellarCore'], Meteorito: ['Meteorito', '#1E293B', 'Meteorite'], CristalAstral: ['Cristal Astral', '#06B6D4', 'AstralCrystal'], Singularidad: ['Singularidad', '#00F5D4', 'Singularity'] };
  const RAW = [['El Primer Pico', 'Roca', 350, 'Cobre', 180, 'Hierro', 50], ['Obelisco Prismático', 'Cuarzo', 300, 'Amatista', 150, 'Esmeralda', 45], ['Balanza del Minero', 'Plata', 300, 'Oro', 150, 'Platino', 45], ['Coloso de Magma', 'Basalto', 280, 'Obsidiana', 140, 'Magma', 40], ['Corazón Glacial', 'Permafrost', 280, 'Zafiro', 140, 'Criocristal', 40], ['Ídolo Ancestral', 'Jade', 260, 'Malaquita', 130, 'Reliquia', 35], ['Núcleo de Fisión', 'Titanio', 260, 'Uranio', 130, 'Plutonio', 35], ['Esfera del Horizonte', 'Sombrita', 250, 'AmatistaOscura', 125, 'MateriaOscura', 30], ['Fénix Estelar', 'Topacio', 250, 'RubiSolar', 125, 'NucleoEstelar', 30], ['Corona del Cosmos', 'Meteorito', 240, 'CristalAstral', 120, 'Singularidad', 25]];
  const MON = RAW.map((r, i) => ({ pit: i + 1, name: r[0], recipe: [[r[1], r[2]], [r[3], r[4]], [r[5], r[6]]] }));
  // Los minerales muy oscuros (Sombrita, Meteorito…) se aclaran para que su barra se vea sobre la piedra.
  const lum = (c) => [1, 3, 5].map((i) => parseInt(c.substr(i, 2), 16) / 255).reduce((a, v, k) => a + v * [.3, .59, .11][k], 0);
  const oreCol = (id) => { const c = ORES[id][1]; return lum(c) < .32 ? lt(c, .42) : c; };

  // ---------- estado de muestra ----------
  const FULL1 = { Roca: 350, Cobre: 180, Hierro: 50 };
  const state = (o) => Object.assign({ prog: { 1: FULL1, 2: { Cuarzo: 180, Amatista: 40 }, 3: { Plata: 120 } }, carry: { Cuarzo: 64, Amatista: 30, Roca: 12, Plata: 8 }, cap: 280, sel: 0, focus: '', pending: '', scroll: 0 }, o || {});
  const used = (s) => Object.values(s.carry).reduce((a, b) => a + b, 0);
  const got = (s, i, ore) => ((s.prog[i] || {})[ore] || 0);
  const done = (s, i) => MON[i - 1].recipe.every(([o, n]) => got(s, i, o) >= n);
  const pct = (s, i) => { let a = 0, t = 0; for (const [o, n] of MON[i - 1].recipe) { a += Math.min(got(s, i, o), n); t += n; } return a / t; };
  // Lo que movería "Depositar": lo mismo que Museum.deposit, mínimo entre lo que llevas y lo que falta.
  const moves = (s, i) => MON[i - 1].recipe.map(([o, n]) => Math.max(0, Math.min(s.carry[o] || 0, n - got(s, i, o))));
  const moveN = (s, i) => moves(s, i).reduce((a, b) => a + b, 0);
  const shown = (s) => s.sel || (MON.find((m) => moveN(s, m.pit) > 0) || MON.find((m) => !done(s, m.pit)) || MON[0]).pit;
  const total = (s) => MON.filter((m) => done(s, m.pit)).length;

  // ---------- piezas ----------
  const tick = (x, y, k, c) => `<g transform="translate(${x},${y}) scale(${k})">${pg(pts(6, 0, 0, 11, 0), c || '#C98A35', ink(2.5))}<path d="M-4.5,0 l3.2,3.6 6,-7.4" fill="none" stroke="#fff" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/></g>`;
  const bagMark = (x, y, k) => `<g transform="translate(${x},${y}) scale(${k})">${pg(pts(6, 0, 0, 12, 0), '#2C6B6A', ink(2.5))}${img('ico_backpack', -11, -12, 22)}</g>`;
  const meter = (x, y, w, h, r, c, m) => inset(x, y, w, h, m ? 3 : 4, STD) + (r > 0 ? `<path d="M${x + 2},${y + 2} H${n1(x + 2 + (w - 4) * r)} V${y + h - 2} H${x + 2} Z" fill="${c}"/><path d="M${x + 2},${y + 2} H${n1(x + 2 + (w - 4) * r)} V${y + h * .45} H${x + 2} Z" fill="${lt(c, .4)}"/>` : '');

  // Casilla de la galería. form: 'pc' | 'movil' | 'vertical'
  const TILE = { pc: [108, 150, 96], movil: [62, 132, 58], vertical: [66, 92, 52] };
  function tile(s, i, form) {
    const [w, h, z] = TILE[form], m = form !== 'pc', p = PITS[i - 1], ok = done(s, i), n = moveN(s, i), sel = shown(s) === i, f = s.focus === 'mon-' + i, r = pct(s, i), fresh = !r && !n, c = m ? 7 : 10;
    let t = f ? `<path d="${cut(-6, -6, w + 12, h + 12, c + 4)}" fill="#8FEFE6" ${ink(3)}/>` : sel ? `<path d="${cut(-5, -5, w + 10, h + 10, c + 3)}" fill="${CREAM}" ${ink(3)}/>` : '';
    t += `<g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${ok ? '#4F4060' : sel ? '#4A4363' : '#3A3350'}" ${ink(m ? 3 : 4)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${ok ? '#7A6390' : '#5A5276'}"/>`;
    if (ok) t += `<g class="aro">${pg(pts(10, w / 2, z * .52 + 2, z * .5, 0), G, 'opacity=".22"')}</g>`;
    t += `<g class="icono">${img('mon_' + String(i).padStart(2, '0'), (w - z) / 2, m ? 1 : 2, z, 'estatua', fresh ? 'opacity=".42"' : '')}</g>`;
    const py = h - (m ? (form === 'movil' ? 44 : 36) : 50), bh = m ? 8 : 12;
    t += plate(w / 2, py, w - (m ? 8 : 14), m ? 18 : 26, (m ? 'P' : 'Pozo ') + i, m ? 12.5 : 16.5, m, ok ? GOLD : CREAM);
    t += meter(m ? 6 : 10, h - (m ? 14 : 20), w - (m ? 12 : 20), bh, r, ok ? G : p[1], m);
    if (form === 'movil') t += tx(ok ? '¡Listo!' : Math.floor(r * 100) + ' %', w / 2, py - 11, 12, ok ? GOLD : MUT);
    t += '</g>' + (ok ? tick(w - (m ? 8 : 12), m ? 8 : 12, m ? .8 : 1.15) : n ? `<g class="aviso">${bagMark(w - (m ? 8 : 12), m ? 8 : 12, m ? .8 : 1.15)}</g>` : '');
    return { id: 'casilla-' + i, w, h, svg: `<g id="monumento-${i}" data-act="mon-${i}" data-label="${MON[i - 1].name}, Pozo ${i}${ok ? ', exhibido' : n ? ', puedes depositar' : ''}">${t}</g>` };
  }
  // Fila de un mineral: depositado / pedido, y en turquesa lo que entraría desde la mochila.
  function oreRow(s, i, k, x, y, w, form) {
    const m = form !== 'pc', [o, need] = MON[i - 1].recipe[k], [name] = ORES[o], c = oreCol(o), have = got(s, i, o), add = moves(s, i)[k], carry = s.carry[o] || 0, full = have >= need;
    const r = m ? (form === 'movil' ? 17 : 20) : 36, bx = m ? 2 * r + 12 : 96, bw = w - bx - (m ? 4 : 12), by = m ? (form === 'movil' ? 22 : 26) : 44, bh = m ? 12 : 24, rr = have / need, ra = Math.min(1, (have + add) / need);
    let t = `<g transform="translate(0,${m ? 2 : 4})">${hex('min_' + ORES[o][2], r + 2, r, r, full ? G : c, m)}</g>` + tx(name, bx, m ? 9 : 18, m ? 14.5 : 22, CREAM, 'start') + `<g class="valor">${tx(`${have} / ${need}`, bx + bw, m ? 9 : 18, m ? 14 : 21, full ? GOLD : CREAM, 'end')}</g>`;
    t += inset(bx, by, bw, bh, m ? 3 : 5, STD) + `<g class="lleno"><path d="M${bx + 2},${by + 2} H${n1(bx + 2 + (bw - 4) * rr)} V${by + bh - 2} H${bx + 2} Z" fill="${full ? G : c}"/><path d="M${bx + 2},${by + 2} H${n1(bx + 2 + (bw - 4) * rr)} V${n1(by + bh * .45)} H${bx + 2} Z" fill="${lt(full ? G : c, .45)}"/></g>`;
    if (add) t += `<g class="entra"><path d="M${n1(bx + 2 + (bw - 4) * rr)},${by + 2} H${n1(bx + 2 + (bw - 4) * ra)} V${by + bh - 2} H${n1(bx + 2 + (bw - 4) * rr)} Z" fill="${TURQ}" opacity=".45"/><path d="M${n1(bx + 2 + (bw - 4) * ra)},${by + 1} V${by + bh - 1}" stroke="${TURQ}" stroke-width="${m ? 2 : 3}"/></g>`;
    const note = full ? ['¡Completo!', GOLD] : add ? [`+${add} desde tu mochila`, '#A7F0E9'] : carry ? ['', MUT] : [`Sale del Pozo ${i}`, MUT];
    if (note[0] && form === 'vertical') t += tx(note[0], bx, by + bh + 10, 12.5, note[1], 'start');
    if (note[0] && !m) t += tx(note[0], bx + bw - `${have} / ${need}`.length * 21 * .57 - 22, 18, 17, note[1], 'end');
    if (form === 'movil' && !full && add) t += tx('+' + add, bx + bw - `${have} / ${need}`.length * 14 * .57 - 8, 9, 14, '#A7F0E9', 'end');
    return `<g id="mineral-${o}" transform="translate(${x},${y})">${t}</g>`;
  }
  // Ficha del monumento elegido, con su botón.
  function detail(s, form) {
    const i = shown(s), M = MON[i - 1], p = PITS[i - 1], m = form !== 'pc', ok = done(s, i), n = moveN(s, i), [w, h] = { pc: [1160, 510], movil: [448, 282], vertical: [354, 410] }[form];
    let t = slab(w, h, p[1], m, { plain: m });
    const z = m ? 16 : 21, B = { pc: [438, 424, 704, 64], movil: [10, 230, w - 20, 44], vertical: [10, 348, w - 20, 48] }[form];
    const [kd, ls] = ok ? ['done', [['¡Exhibido en el museo!', m ? 17 : 24]]] : n ? ['gold', [[`Depositar ${n} minerales`, m ? 17 : 24, 0, 'ico_backpack']]] : ['off', [['Nada que depositar', m ? 15.5 : 21], [`Busca sus minerales en el Pozo ${i}`, m ? 13 : 16, AMB]]];
    const show = (x, y, W, H, Z) => { const cx = x + W / 2, cy = y + H / 2; return inset(x, y, W, H, m ? 6 : 12, '#231E31') + `<g class="aro">${pg(pts(8, cx, cy + H * .06, Z * .52, 22), ok ? G : p[1], 'opacity=".14"')}${pg(pts(8, cx, cy + H * .06, Z * .38, 22), ok ? G : p[1], 'opacity=".18"')}</g><g class="icono">${img('mon_' + String(i).padStart(2, '0'), cx - Z / 2, cy - Z / 2 - (m ? 0 : 6), Z, 'estatua', !pct(s, i) && !n ? 'opacity=".5"' : '')}</g>`; };
    if (!m) {
      t += show(18, 18, 396, 474, 380) + (ok ? `<g transform="translate(216,446)"><g id="sello">${plate(0, -20, 300, 44, "¡Exhibido!", 26, 0, GOLD)}</g></g>` : `<g transform="translate(216,446)">${plate(0, -20, 300, 44, Math.floor(pct(s, i) * 100) + ' % terminado', 20)}</g>`);
      t += tx(M.name, 438, 46, fit(M.name, 34, 520), CREAM, 'start') + tx(`Pozo ${i} · ${p[0]}`, 438, 84, 19, lt(p[1], .4), 'start');
      M.recipe.forEach((_, k) => { t += oreRow(s, i, k, 438, 122 + k * 88, 704, 'pc'); });
      t += btn('deposit', ...B, kd, ls, s, m) + tx(ok ? 'Ya gira en su pedestal del museo' : n ? 'Solo se usan los de esta receta: el resto se queda en tu mochila' : 'Cuando los lleves en la mochila, se depositan aquí', 790, 400, 17, MUT);
    } else if (form === 'movil') {
      t += show(10, 10, 84, 84, 90) + tx(M.name, 104, 26, fit(M.name, 18, w - 116), CREAM, 'start') + tx(`Pozo ${i} · ${p[0]}`, 104, 48, 13.5, lt(p[1], .4), 'start') + (ok ? tx('¡Exhibido en el museo!', 104, 72, 13.5, GOLD, 'start') : tx(Math.floor(pct(s, i) * 100) + ' % terminado', 104, 72, 13.5, MUT, 'start'));
      M.recipe.forEach((_, k) => { t += oreRow(s, i, k, 10, 104 + k * 42, w - 20, 'movil'); });
      t += btn('deposit', ...B, kd, ls, s, m);
    } else {
      t += show(10, 10, 100, 100, 108) + tx(M.name, 122, 30, fit(M.name, 19, w - 134), CREAM, 'start') + tx(`Pozo ${i} · ${p[0]}`, 122, 54, 14, lt(p[1], .4), 'start') + (ok ? tx('¡Exhibido en el museo!', 122, 80, 14.5, GOLD, 'start') : tx(Math.floor(pct(s, i) * 100) + ' % terminado', 122, 80, 14.5, MUT, 'start'));
      M.recipe.forEach((_, k) => { t += oreRow(s, i, k, 10, 122 + k * 64, w - 20, 'vertical'); });
      t += tx(ok ? 'Ya gira en su pedestal del museo' : n ? 'El resto se queda en tu mochila' : 'Llévalos en la mochila y vuelve', w / 2, 330, 13.5, MUT) + btn('deposit', ...B, kd, ls, s, m);
    }
    return { id: 'ficha', w, h, a: p[1], svg: t };
  }

  // ---------- ventana ----------
  const SIZE = { pc: [1920, 1080], consola: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
  const bagChip = (s, m) => H.B.bag(H.state({ place: 'spawn', used: used(s), cap: s.cap }), m);
  function layout(dev, s) {
    const m = dev === 'movil' || dev === 'vertical', [W, HH] = SIZE[dev], v = dev === 'vertical', items = [], add = (c, X, Y) => { items.push({ ...c, x: X, y: Y }); return Y + c.h; }, A = G, T = total(s), cap = `Monumentos · ${T} de 10 exhibidos`;
    if (!m) {
      const w = 1224, h = 868, x = (W - w) / 2, y = 124, px = 32;
      add({ id: 'rotulo-monumentos', ...label(cap, 1160) }, px, 100);
      MON.forEach((M) => add(tile(s, M.pit, 'pc'), px + (M.pit - 1) * 116, 144));
      add(detail(s, 'pc'), px, 316);
      const frame = growth(52, 14, A, 1.5) + growth(w - 120, 12, A, 1.2) + slab(w, h, A, 0, { plain: 1 }) + inset(16, 88, w - 32, h - 116, 14, '#231E31') + tri(6, 8, 40, 40) + `<g transform="translate(${w},0) scale(-1,1)">${tri(6, 8, 40, 40)}</g>` + img('mon_02', 36, -34, 124, 'icono') + tx('Taller del Museo', 168, 46, 46, CREAM, 'start');
      const bc = bagChip(s, 1);
      return { W, H: HH, x, y, w, h, frame, items, view: null, chip: { svg: `<g transform="scale(1.32)">${bc.svg}</g>`, w: bc.w * 1.32, h: bc.h * 1.32, x: w - 420, y: 12 }, close: { svg: closeB(s, 38), x: w - 112, y: 5 } };
    }
    const w = v ? 378 : 808, h = v ? 776 : 344, x = v ? 6 : 18, y = v ? 60 : 42, top0 = v ? 104 : 50, vh = h - top0 - 12; let Y = 2;
    if (v) { Y = add({ id: 'rotulo-monumentos', ...label(`${T} de 10 exhibidos`, 354, 1) }, 0, Y) + 6; MON.forEach((M) => add(tile(s, M.pit, 'vertical'), 3 + (M.pit - 1) % 5 * 70, Y + 4 + Math.floor((M.pit - 1) / 5) * 98)); Y += 200; Y = add(detail(s, 'vertical'), 0, Y) + 4; }
    else { MON.forEach((M) => add(tile(s, M.pit, 'movil'), 4 + (M.pit - 1) % 5 * 66, 6 + Math.floor((M.pit - 1) / 5) * 140)); add(detail(s, 'movil'), 336, 0); Y = 282; }
    const max = Math.max(0, Y - vh), bc = bagChip(s, 1);
    const frame = growth(26, 8, A, .7) + slab(w, h, A, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, vh + 8, 8, '#231E31') + img('mon_02', 12, -16, 62, 'icono') + tx(v ? 'Taller del Museo' : 'Taller del Museo', 74, 24, 25, CREAM, 'start') + (v ? '' : tx(`${T} de 10 exhibidos`, 300, 25, 15, GOLD, 'start'));
    return { W, H: HH, x, y, w, h, frame, items, view: { x: 12, y: top0, w: (v ? 354 : 784) + 8, h: vh, max }, chip: { ...bc, x: v ? 12 : w - 280, y: v ? 46 : 0 }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
  }
  function screenSvg(dev, s) {
    const L = layout(dev, s), sc = Math.min(s.scroll, L.view ? L.view.max : 0), hd = dev === 'vertical' ? null : H.layout('B', dev === 'consola' ? 'consola' : dev, H.state({ place: 'spawn', money: 148200, used: used(s), cap: s.cap, crystals: 26 })).filter((i) => !/^(place|bag)$/.test(i.id));
    const body = L.items.map((i) => `<g id="Taller/${i.id}" transform="translate(${i.x},${i.y})">${i.svg}</g>`).join('');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${L.W}" height="${L.H}" viewBox="0 0 ${L.W} ${L.H}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${L.W}" height="${L.H}" preserveAspectRatio="xMidYMid slice"/><g id="HUD-actual">${hd ? hd.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('') : ''}</g><rect id="velo" width="${L.W}" height="${L.H}" fill="${SH}" opacity=".45"/><g id="Taller/ventana" transform="translate(${L.x},${L.y})">${L.frame}${L.view ? `<clipPath id="ventana-scroll"><rect x="${L.view.x - 6}" y="${L.view.y}" width="${L.view.w + 4}" height="${L.view.h}"/></clipPath><g clip-path="url(#ventana-scroll)"><g transform="translate(${L.view.x},${L.view.y - sc})">${body}</g></g>` : body}${bar(L, sc)}<g id="Taller/mochila" transform="translate(${L.chip.x},${L.chip.y})">${L.chip.svg}</g><g id="Taller/cerrar" transform="translate(${L.close.x},${L.close.y})">${L.close.svg}</g></g></svg>`;
  }
  const api = { PITS, ORES, MON, oreCol, state, used, got, done, pct, moves, moveN, shown, total, tile, oreRow, detail, layout, screenSvg, SIZE };
  if (node) module.exports = api; else root.TAL = api;
})(this);
