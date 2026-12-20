// HUD de Pozos Infinitos: dos propuestas dibujadas en SVG. Sirve igual en el navegador y en Node (exportación para Figma).
(function (root) {
  const I = '#241D30', G = '#F5C45C', GD = '#B5762A', CREAM = '#FFF5E3', MUT = '#D3CBDD';
  const L = '#B5764A', W = '#8A5638', D = '#6D412B', DK = '#3B2230';
  const ST = '#4A4363', STL = '#6C6285', STD = '#2A2539', SH = '#1C1728';
  const TURQ = '#51D4CB', WARN = '#F5C45C', FULL = '#F58D92', REDD = '#A83A48';
  const PITS = [
    ['Mina Superficial', '#C68A58', [['Roca', 'Stone'], ['Cobre', 'Copper'], ['Hierro', 'Iron']]],
    ['Caverna Cristalina', '#B08BFA', [['Cuarzo', 'Quartz'], ['Amatista', 'Amethyst'], ['Esmeralda', 'Emerald']]],
    ['Cámara Áurea', '#F5C45C', [['Plata', 'Silver'], ['Oro', 'Gold'], ['Platino', 'Platinum']]],
    ['Núcleo Volcánico', '#FF9A57', [['Basalto', 'Basalt'], ['Obsidiana', 'Obsidian'], ['Magma', 'Magma']]],
    ['Glaciar Abisal', '#74DEF4', [['Permafrost', 'Permafrost'], ['Zafiro', 'Sapphire'], ['Criocristal', 'Cryocrystal']]],
    ['Ruinas Preciosas', '#7CD3A4', [['Jade', 'Jade'], ['Malaquita', 'Malachite'], ['Reliquia Antigua', 'AncientRelic']]],
    ['Fosa Radiactiva', '#AFE85C', [['Titanio', 'Titanium'], ['Uranio', 'Uranium'], ['Plutonio', 'Plutonium']]],
    ['Abismo del Vacío', '#BB93FF', [['Sombrita', 'Shadowstone'], ['Amatista Oscura', 'DarkAmethyst'], ['Materia Oscura', 'DarkMatter']]],
    ['Fragua Solar', '#FFC767', [['Topacio', 'Topaz'], ['Rubí Solar', 'SolarRuby'], ['Núcleo Estelar', 'StellarCore']]],
    ['Dimensión Cósmica', '#83DCEB', [['Meteorito', 'Meteorite'], ['Cristal Astral', 'AstralCrystal'], ['Singularidad', 'Singularity']]],
  ];
  const SPAWN = '#F5C45C';
  const ACCESS = [['travel', 'ico_portal', 'Teletransportar', 'Viajar'], ['album', 'ico_album', 'Álbum', 'Álbum'], ['daily', 'ico_daily', 'Diario', 'Diario'], ['music', 'ico_music', 'Música', 'Música'], ['auto', 'ico_pick', 'Auto: no', 'Auto: no']];
  const state = (o) => Object.assign({ place: 'mina', money: 422, crystals: 2, used: 48, cap: 225, pit: 4, layer: 24, hp: 640, hpMax: 1000, cooldown: 0, notice: null, press: '', focus: '', badge: { daily: true }, auto: false }, o || {});

  // ---------- utilidades ----------
  const n1 = (v) => Math.round(v * 10) / 10;
  const mix = (a, b, t) => '#' + [1, 3, 5].map((i) => Math.round(parseInt(a.substr(i, 2), 16) * (1 - t) + parseInt(b.substr(i, 2), 16) * t).toString(16).padStart(2, '0')).join('');
  const lt = (c, t) => mix(c, '#ffffff', t), dk = (c, t) => mix(c, '#1C1728', t);
  const pts = (n, cx, cy, r, rot) => [...Array(n)].map((_, i) => { const a = (rot + i * 360 / n) * Math.PI / 180; return n1(cx + r * Math.cos(a)) + ',' + n1(cy + r * Math.sin(a)); });
  const pg = (p, fill, x) => `<polygon points="${Array.isArray(p) ? p.join(' ') : p}" fill="${fill}" ${x || ''}/>`;
  const ink = (w) => `stroke="${I}" stroke-width="${w}" stroke-linejoin="round"`;
  const img = (k, x, y, s, id, x2) => `<image ${id ? `id="${id}"` : ''} href="@@${k}@@" x="${n1(x)}" y="${n1(y)}" width="${n1(s)}" height="${n1(s)}" ${x2 || ''}/>`;
  const tx = (s, x, cy, size, fill, al, id) => `<text ${id ? `id="${id}"` : ''} x="${n1(x)}" y="${n1(cy + size * 0.35)}" font-family="Fredoka One" font-size="${size}" fill="${fill}" text-anchor="${al || 'middle'}">${s}</text>`;
  const fit = (s, size, w) => Math.min(size, n1(w / (String(s).length * 0.565)));
  // Avisos: el ancho sigue al texto; en móvil, los largos van en dos líneas.
  const noticeBox = (q, m) => { const n = q.text.length, size = m ? (n > 30 ? 13.5 : 16) : (n > 34 ? 22 : 25), two = m && n > 34; let ls = [q.text]; if (two) { const ws = q.text.split(' '); let a = ''; while (ws.length && (a + ws[0]).length <= n / 2 + 3) a += ws.shift() + ' '; ls = [a.trim(), ws.join(' ')]; } const L = Math.max(...ls.map((x) => x.length)) * size * 0.565; return { size, ls, w: Math.max(m ? 250 : 460, Math.round(L + (m ? 92 : 170))), h: (m ? 42 : 68) + (two ? 10 : 0) }; };
  const noticeText = (b, x, cy, f) => b.ls.map((l, i) => tx(l, x, cy + (i - (b.ls.length - 1) / 2) * b.size * 1.15, b.size, f, 0, 'mensaje')).join('');
  const commas = (v) => String(Math.floor(v)).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  const money = (v) => { for (const [u, s] of [[1e18, 'Qi'], [1e15, 'Qa'], [1e12, 'T'], [1e9, 'B'], [1e6, 'M']]) if (v >= u) { const h = Math.floor(v / (u / 100)); const r = h % 100; return '$' + commas(Math.floor(h / 100)) + (r ? ('.' + String(r).padStart(2, '0')).replace(/0$/, '') : '') + s; } return '$' + commas(v); };
  const bag = (s) => { const r = s.cap > 0 ? Math.min(1, Math.max(0, s.used / s.cap)) : 0; const full = s.cap > 0 && s.used >= s.cap; return { r, full, near: !full && r >= 0.85, col: full ? FULL : r >= 0.85 ? WARN : TURQ, txt: full ? '#FFB9BC' : r >= 0.85 ? '#FFDD93' : CREAM, label: Math.round(s.used) + ' / ' + s.cap }; };
  const acc = (s) => (s.place === 'spawn' ? SPAWN : PITS[s.pit - 1][1]);
  const ore = (s) => PITS[s.pit - 1][2][Math.min(2, Math.floor((s.layer - 1) / 10))];

  // ---------- A · Campamento Minero: madera, latón, pergamino ----------
  const nail = (x, y, r) => pg(pts(8, x, y, r, 22), GD, ink(1.5)) + pg(pts(8, x - 0.8, y - 1, r * 0.55, 22), '#FFE3A0');
  const rope = (x, y1, y2) => `<path d="M${x},${y1} V${y2}" stroke="${I}" stroke-width="9"/><path d="M${x},${y1} V${y2}" stroke="#D9B27A" stroke-width="5" stroke-dasharray="6 2"/>`;
  const plank = (w, h, sw) => `<path d="M5,9 L15,2 L${w * .4},4 L${w - 12},0 L${w - 2},10 L${w},${h - 13} L${w - 9},${h - 2} L${w * .55},${h - 4} L11,${h} L0,${h - 10} Z" fill="${W}" ${ink(sw)}/><path d="M5,9 L15,2 L${w * .4},4 L${w - 12},0 L${w - 2},10 L${w - 12},12 L${w * .5},14 L13,12 Z" fill="${L}"/><path d="M0,${h - 10} L11,${h - 13} L${w * .5},${h - 15} L${w - 10},${h - 14} L${w},${h - 13} L${w - 9},${h - 2} L${w * .55},${h - 4} L11,${h} Z" fill="${D}"/>`;
  const inset = (x, y, w, h, c, f) => `<path d="M${x + c},${y} H${x + w - c} L${x + w},${y + c} V${y + h - c} L${x + w - c},${y + h} H${x + c} L${x},${y + h - c} V${y + c} Z" fill="${f || DK}"/><path d="M${x + c},${y} H${x + w - c} L${x + w},${y + c} L${x + w - c},${y + 4} H${x + c} L${x},${y + c} Z" fill="${I}"/>`;
  const A = {
    money(s, m) { const w = m ? 124 : 236, h = m ? 40 : 68; return { w, h, svg: (m ? '' : rope(w * .3, -34, 6) + rope(w * .8, -34, 6)) + plank(w, h, m ? 3 : 5) + inset(m ? 20 : 40, m ? 8 : 13, w - (m ? 27 : 52), h - (m ? 18 : 30), m ? 5 : 8) + (m ? '' : nail(w * .3, 8, 5) + nail(w * .8, 8, 5)) + img('ico_money', m ? -9 : -16, m ? -4 : -10, m ? 46 : 84, 'icono') + tx(money(s.money), (m ? 37 : 68) + (w - (m ? 44 : 80)) / 2, h / 2 - (m ? 1.5 : 2), fit(money(s.money), m ? 19 : 31, m ? 80 : 150), G, 0, 'valor') }; },
    crystals(s, m) { const w = m ? 88 : 180, h = m ? 40 : 68; return { w, h, svg: (m ? '' : rope(w * .3, -34, 6) + rope(w * .8, -34, 6)) + plank(w, h, m ? 3 : 5) + inset(m ? 20 : 40, m ? 8 : 13, w - (m ? 27 : 52), h - (m ? 18 : 30), m ? 5 : 8) + (m ? '' : nail(w * .3, 8, 5) + nail(w * .8, 8, 5)) + img('ico_crystal', m ? -9 : -16, m ? -5 : -12, m ? 46 : 84, 'icono') + tx(commas(s.crystals), (m ? 37 : 68) + (w - (m ? 44 : 80)) / 2, h / 2 - (m ? 1.5 : 2), fit(commas(s.crystals), m ? 19 : 31, m ? 44 : 98), '#DCC4FF', 0, 'valor') }; },
    bag(s, m) {
      const b = bag(s), w = m ? 190 : 350, h = m ? 48 : 88, bx = m ? 42 : 88, bw = w - (m ? 54 : 110), by = m ? 27 : 47, bh = m ? 11 : 21, c = 5, cut = (x, y, ww, hh, k) => `M${x + k},${y} H${x + ww - k} L${x + ww},${y + hh / 2} L${x + ww - k},${y + hh} H${x + k} L${x},${y + hh / 2} Z`;
      const fw = bw * b.r;
      return { w, h, svg: (m ? '' : rope(w * .3, -34, 6) + rope(w * .86, -34, 6)) + plank(w, h, m ? 3 : 5) + inset(bx - (m ? 10 : 22), m ? 6 : 13, bw + (m ? 16 : 34), h - (m ? 13 : 28), m ? 5 : 8) + (m ? '' : nail(w * .3, 8, 5) + nail(w * .86, 8, 5))
        + `<path id="barra-fondo" d="${cut(bx, by, bw, bh, c)}" fill="${SH}" ${ink(m ? 2 : 3)}/>` + (s.used > 0 ? `<g id="barra-relleno"><path d="${cut(bx, by, Math.max(fw, 2 * c), bh, c)}" fill="${b.col}"/><path d="M${bx + c},${by + 2} H${bx + Math.max(fw, 2 * c) - c} l3,${bh * .3} H${bx + 2} Z" fill="#fff" opacity=".42"/></g>` : '')
        + [1, 2, 3].map((i) => `<path d="M${bx + bw * i / 4},${by} v${bh}" stroke="${I}" stroke-width="${m ? 1.5 : 2.5}" opacity=".55"/>`).join('')
        + img('ico_backpack', m ? -13 : -20, m ? -5 : -12, m ? 56 : 106, 'icono')
        + (m ? tx(b.full ? '¡Llena!  ' + b.label : b.label, bx + bw / 2, 16, fit((b.full ? '¡Llena!  ' : '') + b.label, 14, bw + 8), b.txt, 0, 'valor') : tx(b.full ? '¡Llena!' : 'Mochila', bx, 31, 18, b.full ? b.txt : MUT, 'start', 'etiqueta') + tx(b.label, bx + bw, 30, fit(b.label, 24, bw - 82), b.txt, 'end', 'valor')) };
    },
    place(s, m) {
      const sp = s.place === 'spawn', w = m ? (sp ? 132 : 214) : 440, h = m ? (sp ? 40 : 54) : (sp ? 82 : 136), k = m ? 7 : 13, o = ore(s), a = acc(s), p = PITS[s.pit - 1];
      let t = (m ? '' : rope(w * .13, -34, 6) + rope(w * .87, -34, 6)) + plank(w, h, m ? 3 : 5) + `<path d="M${k + 5},${k} L${w * .45},${k + 2} L${w - k - 4},${k - 1} L${w - k},${k + 8} L${w - k - 2},${h - k - 6} L${w - k - 8},${h - k - 1} L${w * .6},${h - k - 3} L${k + 6},${h - k} L${k},${h - k - 7} L${k + 2},${k + 6} Z" fill="#FFF1D6" ${ink(m ? 1.5 : 2.5)}/><path d="M${k + 1},${h - k - 7} L${w * .6},${h - k - 9} L${w - k - 2},${h - k - 8} L${w - k - 8},${h - k - 1} L${w * .6},${h - k - 3} L${k + 6},${h - k} Z" fill="#E9D3A6"/>` + (m ? '' : nail(w * .13, 8, 5) + nail(w * .87, 8, 5));
      if (sp) t += img('ico_lantern', m ? 12 : 104, m ? 2 : 6, m ? 35 : 70, 'icono') + tx('Spawn', w / 2 + (m ? 14 : 24), h / 2 - 1, m ? 19 : 32, I, 0, 'nombre');
      else if (m) t += img(o[1], 2, 2, 50, 'mineral') + tx(p[0], 56, 18, p[0].length > 17 ? 14 : 15.5, I, 'start', 'nombre') + tx(`Capa ${s.layer} · ${o[0]}`, 56, 35, fit(`Capa ${s.layer} · ${o[0]}`, 13, 148), '#5A3527', 'start', 'detalle');
      else {
        t += tx(p[0], w / 2, 31, 28, I, 0, 'nombre') + tx(`Pozo ${s.pit} · Capa ${s.layer} · ${o[0]}`, w / 2, 56, 18, '#5A3527', 0, 'detalle');
        const x0 = 46, sw = 112, gap = 8;
        for (let i = 0; i < 3; i++) { const f = Math.max(0, Math.min(1, (s.layer - i * 10) / 10)), x = x0 + i * (sw + gap); t += `<g id="estrato-${i * 10 + 1}-${i * 10 + 10}"><path d="M${x + 6},88 H${x + sw} L${x + sw - 6},102 H${x} Z" fill="#CDB58A" ${ink(2.5)}/>` + (f > 0 ? `<path d="M${x + 6},88 H${x + Math.max(6, sw * f)} L${x + Math.max(6, sw * f) - 6},102 H${x} Z" fill="${dk(a, .12)}"/><path d="M${x + 6},88 H${x + Math.max(6, sw * f)} l-2,4 H${x + 4} Z" fill="#fff" opacity=".45"/>` : '') + `</g>` + img(p[2][i][1], x - 17, 78, 34, 'mineral-' + (i + 1)); }
        const mx = x0 + Math.floor((s.layer - 1) / 10) * (sw + gap) + sw * (((s.layer - 1) % 10 + 1) / 10);
        t += `<g id="marcador" transform="translate(${n1(mx)},0)">${img('ico_pick', -30, 62, 44)}</g>`;
      }
      return { w, h, svg: t };
    },
    access(s, m, i) {
      const [key, ic, lab, short] = ACCESS[i], S = m ? 50 : (key === 'travel' ? 100 : 84), tw = m ? 62 : (key === 'travel' ? 148 : 96), w = tw, h = S + (m ? 18 : 26), cx = w / 2, cy = S / 2, R = S / 2 * 1.04, press = s.press === key, foc = s.focus === key, wait = key === 'travel' && s.cooldown > 0, txt = key === 'auto' ? (s.auto ? 'Auto: sí' : 'Auto: no') : (m ? short : lab), o = pts(8, cx, cy, R, 22.5);
      let t = foc ? pg(pts(8, cx, cy + 1, R + (m ? 6 : 10), 22.5), '#8FEFE6', ink(3)) : '';
      t += pg(pts(8, cx, cy + (press ? 1 : (m ? 3 : 5)), R, 22.5), '#4A2B24', ink(m ? 3 : 5)) + pg(o, press ? D : W) + pg(o.slice(3, 8).concat([cx + ',' + cy]), press ? W : L) + pg(pts(8, cx, cy, R * .83, 22.5), wait ? '#8F86A3' : key === 'auto' && s.auto ? TURQ : G, ink(2)) + pg(pts(8, cx, cy, R * .83, 22.5).slice(3, 8).concat([cx + ',' + cy]), wait ? '#B7AEC8' : '#FFE3A0') + pg(pts(8, cx, cy, R * .71, 22.5), foc ? '#5C3B52' : DK);
      const z = S * .82; t += img(ic, cx - z / 2, cy - z / 2 + (press ? 3 : 0), z, 'icono', wait ? 'opacity=".3"' : '');
      if (wait) { const f = Math.min(1, s.cooldown / 5), a = -Math.PI / 2 + f * 2 * Math.PI, r = R * .77; t += `<path id="espera-arco" d="M${cx},${cy - r} A${r},${r} 0 ${f > .5 ? 1 : 0} 1 ${n1(cx + r * Math.cos(a) - (f >= 1 ? .1 : 0))},${n1(cy + r * Math.sin(a))}" fill="none" stroke="${TURQ}" stroke-width="${m ? 4 : 7}"/>` + tx(Math.ceil(s.cooldown) + ' s', cx, cy, m ? 18 : 32, CREAM, 0, 'segundos'); }
      const y = S + (m ? 1 : 0), hh = m ? 17 : 26; t += `<path d="M4,${y + 2} L${w - 6},${y} L${w - 2},${y + hh - 5} L${w - 8},${y + hh} L7,${y + hh - 1} L1,${y + hh - 6} Z" fill="#FFF1D6" ${ink(m ? 2 : 3)}/>` + tx(txt, cx, y + hh / 2 + (m ? .6 : 0), m ? fit(txt, 12.5, 49) : 17, I, 0, 'etiqueta');
      if (s.badge[key]) t += `<g id="aviso">${badge(cx + S * .4, m ? 5 : 10, m ? 9 : 16)}</g>`;
      return { w, h, svg: t };
    },
    strap(s, m, len) { return { w: 44, h: len, svg: `<path d="M4,0 H40 V${len - 16} L22,${len} L4,${len - 16} Z" fill="#5A3527" ${ink(5)}/><path d="M4,0 H14 V${len - 10} L4,${len - 16} Z" fill="#7A4A34"/><path d="M11,10 V${len - 22} M33,10 V${len - 22}" stroke="#D9B27A" stroke-width="2.5" stroke-dasharray="9 7"/><path d="M-6,-12 H50 V16 H-6 Z M6,-2 V7 H38 V-2 Z" fill="${G}" fill-rule="evenodd" ${ink(4)}/>` }; },
    beam(s, m, w) { return { w, h: 34, svg: `<path d="M0,5 L${w * .3},2 L${w * .7},5 L${w},1 L${w},28 L${w * .6},32 L${w * .2},29 L0,33 Z" fill="${W}" ${ink(5)}/><path d="M0,5 L${w * .3},2 L${w * .7},5 L${w},1 L${w},9 L${w * .5},12 L0,12 Z" fill="${L}"/><path d="M0,26 L${w * .4},23 L${w},22 L${w},28 L${w * .6},32 L${w * .2},29 L0,33 Z" fill="${D}"/>` + [0, w - 30].map((x) => `<path d="M${x},-3 H${x + 30} V37 H${x} Z" fill="${G}" ${ink(4)}/><path d="M${x + 2},22 H${x + 28} V35 H${x + 2} Z" fill="${GD}"/>` + nail(x + 15, 12, 5)).join('') }; },
    notice(s, m) { const q = s.notice || { text: 'Mochila llena', type: 'alert' }, b = noticeBox(q, m), w = b.w, h = b.h, al = q.type === 'alert', k = m ? .62 : 1, f = (v) => v * k; return { w, h, svg: `<path d="M0,${f(12)} L${f(26)},${f(16)} V${h - f(12)} L0,${h - f(8)} L${f(12)},${h / 2} Z M${w},${f(12)} L${w - f(26)},${f(16)} V${h - f(12)} L${w},${h - f(8)} L${w - f(12)},${h / 2} Z" fill="${al ? '#7B2836' : '#C9A86B'}" ${ink(f(4))}/><path d="M${f(20)},${f(4)} L${w * .4},${f(7)} L${w - f(20)},${f(2)} L${w - f(16)},${h - f(6)} L${w * .5},${h - f(8)} L${f(16)},${h - f(3)} Z" fill="${al ? REDD : '#FFF1D6'}" ${ink(f(4))}/>` + img(q.icon || 'ico_backpack', f(30), f(2), f(62), 'icono') + noticeText(b, w / 2 + f(28), h / 2 - 1, al ? CREAM : I) }; },
    target(s, m) { const w = m ? 140 : 236, h = m ? 36 : 56, o = ore(s), r = Math.max(0, s.hp / s.hpMax); return { w, h, svg: plank(w, h, m ? 3 : 5) + inset(m ? 7 : 11, m ? 6 : 10, w - (m ? 14 : 22), h - (m ? 14 : 23), 5) + tx(o[0], m ? 13 : 20, m ? 14 : 21, fit(o[0], m ? 12.5 : 18, m ? 56 : 108), CREAM, 'start', 'mineral') + tx(`${Math.round(s.hp)}/${s.hpMax}`, w - (m ? 13 : 20), m ? 14 : 21, m ? 12.5 : 18, CREAM, 'end', 'vida') + `<path d="M${m ? 13 : 20},${m ? 22.5 : 34.5} H${w - (m ? 13 : 20)}" stroke="${SH}" stroke-width="${m ? 5 : 8}"/>` + (r > 0 ? `<path id="vida-relleno" d="M${m ? 13 : 20},${m ? 22.5 : 34.5} h${n1((w - (m ? 26 : 40)) * r)}" stroke="${acc(s)}" stroke-width="${m ? 5 : 8}"/>` : '') }; },
  };
  const badge = (x, y, r) => pg(pts(6, x, y, r, 0), REDD, ink(r > 10 ? 3 : 2)) + pg(`${x},${y - r * .75} ${x + r * .62},${y} ${x - r * .62},${y}`, '#D9596A') + tx('!', x, y, r * 1.35, '#fff');

  // ---------- B · Veta Viva: piedra facetada con vetas del bioma ----------
  const shard = (x, y, w, h, ang, c) => `<g transform="translate(${n1(x)},${n1(y)}) rotate(${ang})"><path d="M${-w / 2},0 L${-w * .62},${-h * .62} L0,${-h} L${w * .62},${-h * .62} L${w / 2},0 Z" fill="${c}" ${ink(3)}/><path d="M${-w / 2},0 L${-w * .62},${-h * .62} L0,${-h} L${-w * .08},${-h * .55} L${-w * .05},0 Z" fill="${lt(c, .45)}"/><path d="M${w / 2},0 L${w * .62},${-h * .62} L0,${-h} L${w * .2},${-h * .55} L${w * .2},0 Z" fill="${dk(c, .28)}"/></g>`;
  const slab = (w, h, a, m, o) => {
    const q = m ? .62 : 1, f = (v) => v * q; o = o || {};
    return `<path d="M${f(12)},0 L${w * .36},${f(3)} L${w - f(16)},0 L${w},${f(13)} L${w - f(3)},${h - f(17)} L${w - f(18)},${h} L${w * .58},${h - f(3)} L${f(10)},${h} L0,${h - f(13)} L${f(3)},${f(11)} Z" fill="${ST}" ${ink(m ? 3 : 5)}/>`
      + `<path d="M${f(12)},0 L${w * .36},${f(3)} L${w - f(16)},0 L${w},${f(13)} L${w - f(17)},${f(11)} L${w * .42},${f(13)} L${f(14)},${f(11)} L${f(3)},${f(11)} Z" fill="${STL}"/><path d="M${f(3)},${f(11)} L${f(14)},${f(11)} L${f(12)},${h - f(16)} L0,${h - f(13)} Z" fill="#5A5276"/><path d="M0,${h - f(13)} L${f(12)},${h - f(16)} L${w * .55},${h - f(14)} L${w - f(16)},${h - f(17)} L${w - f(3)},${h - f(17)} L${w - f(18)},${h} L${w * .58},${h - f(3)} L${f(10)},${h} Z" fill="${STD}"/>`
      + (o.plain ? '' : `<g id="veta"><path d="M${w * .5},${h - f(7)} L${w * .62},${h - f(11)} L${w * .74},${h - f(6)} L${w * .86},${h - f(12)} L${w - f(12)},${h - f(9)}" fill="none" stroke="${a}" stroke-width="${f(9)}" opacity=".28" stroke-linejoin="round" stroke-linecap="round"/><path d="M${w * .5},${h - f(7)} L${w * .62},${h - f(11)} L${w * .74},${h - f(6)} L${w * .86},${h - f(12)} L${w - f(12)},${h - f(9)}" fill="none" stroke="${a}" stroke-width="${f(4)}" stroke-linejoin="round" stroke-linecap="round"/></g>`);
  };
  const growth = (x, y, a, q) => `<g id="cristales-bioma">${shard(x - 11 * q, y, 11 * q, 24 * q, -26, a)}${shard(x + 10 * q, y, 12 * q, 27 * q, 24, a)}${shard(x, y + 2 * q, 15 * q, 38 * q, -3, a)}</g>`;
  const B = {
    money(s, m) { const w = m ? 118 : 226, h = m ? 40 : 70; return { w, h, svg: slab(w, h, acc(s), m) + inset(m ? 24 : 46, m ? 8 : 13, w - (m ? 31 : 60), h - (m ? 19 : 32), m ? 5 : 8, STD) + img('ico_money', m ? -8 : -14, m ? -4 : -9, m ? 46 : 84, 'icono') + tx(money(s.money), (m ? 36 : 70) + (w - (m ? 44 : 86)) / 2, h / 2 - (m ? 1.5 : 3), fit(money(s.money), m ? 19 : 31, m ? 74 : 142), G, 0, 'valor') }; },
    crystals(s, m) { const w = m ? 86 : 178, h = m ? 40 : 70; return { w, h, svg: slab(w, h, acc(s), m) + inset(m ? 24 : 46, m ? 8 : 13, w - (m ? 31 : 60), h - (m ? 19 : 32), m ? 5 : 8, STD) + img('ico_crystal', m ? -8 : -14, m ? -5 : -11, m ? 46 : 84, 'icono') + tx(commas(s.crystals), (m ? 36 : 70) + (w - (m ? 44 : 86)) / 2, h / 2 - (m ? 1.5 : 3), fit(commas(s.crystals), m ? 19 : 31, m ? 42 : 94), '#DCC4FF', 0, 'valor') }; },
    bag(s, m) {
      const b = bag(s), w = m ? 206 : 520, h = m ? 48 : 92, bx = m ? 46 : 100, bw = w - (m ? 58 : 124), by = m ? 25 : 42, n = m ? 12 : 16, gw = bw / n, gh = m ? 14 : 30, id = 'clipB' + (m ? 'm' : 'p') + Math.round(b.r * 1e4) + (B._k = (B._k || 0) + 1);
      const gem = (i, c, e) => { const x = bx + i * gw, g = gw - (m ? 1.5 : 3), k = g * .3; return `<path d="M${n1(x + k)},${by} H${n1(x + g - k)} L${n1(x + g)},${n1(by + gh * .3)} V${n1(by + gh * .7)} L${n1(x + g - k)},${by + gh} H${n1(x + k)} L${n1(x)},${n1(by + gh * .7)} V${n1(by + gh * .3)} Z" fill="${c}" ${e ? ink(m ? 1.2 : 2) : ''}/>` + (e ? '' : `<path d="M${n1(x + k)},${by} H${n1(x + g - k)} L${n1(x + g * .5)},${n1(by + gh * .38)} L${n1(x + g * .4)},${n1(by + gh * .72)} L${n1(x)},${n1(by + gh * .7)} V${n1(by + gh * .3)} Z" fill="${lt(c, .48)}"/>`); };
      let e = '', f = ''; for (let i = 0; i < n; i++) { e += gem(i, SH, 1); f += gem(i, b.col); }
      return { w, h, svg: slab(w, h, acc(s), m, { plain: m }) + inset(bx - (m ? 8 : 18), m ? 5 : 11, bw + (m ? 14 : 30), h - (m ? 10 : 24), m ? 5 : 8, STD) + `<g id="cristales-vacios">${e}</g>` + (s.used > 0 ? `<clipPath id="${id}"><rect x="${bx}" y="${by - 2}" width="${n1(Math.max(bw * b.r, gw * .5))}" height="${gh + 4}"/></clipPath><g id="cristales-llenos" clip-path="url(#${id})">${f}</g>` : '')
        + img('ico_backpack', m ? -8 : -10, m ? -4 : -11, m ? 56 : 108, 'icono') + (m ? tx(b.full ? '¡Llena!  ' + b.label : b.label, bx + bw / 2, 15, fit((b.full ? '¡Llena!  ' : '') + b.label, 14, bw + 8), b.txt, 0, 'valor') : tx(b.full ? '¡Llena!' : 'Mochila', bx, 27, 18, b.full ? b.txt : MUT, 'start', 'etiqueta') + tx(b.label, bx + bw - 3, 27, 25, b.txt, 'end', 'valor')) };
    },
    place(s, m) {
      const sp = s.place === 'spawn', a = acc(s), p = PITS[s.pit - 1], o = ore(s), w = m ? (sp ? 140 : 226) : (sp ? 270 : 470), h = m ? (sp ? 40 : 60) : (sp ? 66 : 82);
      let t = (m ? '' : growth(22, 10, a, .95) + growth(w - 22, 10, a, .95)) + slab(w, h, a, m, { plain: 1 });
      if (sp) t += img('ico_lantern', m ? 14 : 34, m ? 2 : 4, m ? 34 : 56, 'icono') + tx('Spawn', w / 2 + (m ? 14 : 22), h / 2 - 1, m ? 19 : 31, CREAM, 0, 'nombre');
      else if (!m) t += tx(p[0], w / 2, 29, 28, CREAM, 0, 'nombre') + tx(`Pozo ${s.pit} · Capa ${s.layer} · ${o[0]}`, w / 2, 56, 18, lt(a, .45), 0, 'detalle');
      else {
        t += img(o[1], 3, 2, 44, 'mineral') + tx(p[0], 50, 14, p[0].length > 17 ? 14 : 15, CREAM, 'start', 'nombre') + tx(`Capa ${s.layer} · ${o[0]}`, 50, 30, fit(`Capa ${s.layer} · ${o[0]}`, 13, 166), lt(a, .45), 'start', 'detalle');
        for (let i = 0; i < 3; i++) { const f = Math.max(0, Math.min(1, (s.layer - i * 10) / 10)), x = 50 + i * 55; t += `<path d="M${x},45.5 h51" stroke="${SH}" stroke-width="8"/>` + (f > 0 ? `<path d="M${x + 1.5},45.5 h${n1(48 * f)}" stroke="${a}" stroke-width="5"/>` : ''); }
      }
      return { w, h, svg: t };
    },
    shaft(s) {
      const a = acc(s), p = PITS[s.pit - 1], w = 128, h = 500, y0 = 26, H = 148, cur = Math.floor((s.layer - 1) / 10), y = y0 + (H * 3) * (s.layer / 30);
      let t = growth(26, 10, a, .9) + slab(w, h, a, 0, { plain: 1 });
      for (let i = 0; i < 3; i++) { const yy = y0 + i * H, on = i === cur, past = i < cur; t += `<g id="estrato-${i * 10 + 1}-${i * 10 + 10}"><path d="M14,${yy + 3} L86,${yy + 5} L88,${yy + H - 6} L16,${yy + H - 4} Z" fill="${on ? mix(STD, a, .3) : STD}" ${on ? `stroke="${a}" stroke-width="3" stroke-linejoin="round"` : ''}/>${img(p[2][i][1], 16, yy + 22, 70, 'mineral-' + (i + 1), past || on ? '' : 'opacity=".5"')}${tx(`${i * 10 + 1}–${i * 10 + 10}`, 51, yy + 112, 18, on ? CREAM : MUT, 0, 'capas')}</g>`; }
      t += `<path d="M106,${y0 + 4} V${y0 + H * 3 - 4}" stroke="${I}" stroke-width="20" stroke-linecap="round"/><path d="M106,${y0 + 4} V${y0 + H * 3 - 4}" stroke="${SH}" stroke-width="14" stroke-linecap="round"/><g id="veta-recorrida"><path d="M106,${y0 + 4} V${n1(Math.max(y0 + 5, y - 4))}" stroke="${a}" stroke-width="14" stroke-linecap="round"/><path d="M103,${y0 + 4} V${n1(Math.max(y0 + 5, y - 6))}" stroke="${lt(a, .55)}" stroke-width="4" stroke-linecap="round"/></g>`;
      for (let i = 1; i < 3; i++) t += `<path d="M97,${y0 + H * i} h18" stroke="${CREAM}" stroke-width="3"/>`;
      t += `<g id="marcador" transform="translate(0,${n1(y)})"><path d="M112,0 L134,-21 H222 L230,-12 V12 L222,21 H134 Z" fill="#FFF1D6" ${ink(4)}/><path d="M112,0 L134,21 H222 L230,12 V6 L136,9 Z" fill="#E9D3A6"/>${tx('Capa ' + s.layer, 178, -1, 21, I, 0, 'capa')}</g>`;
      return { w: 230, h, svg: t };
    },
    access(s, m, i) {
      const [key, ic, lab, short] = ACCESS[i], r = m ? 28 : (key === 'travel' ? 62 : 50), w = m ? 58 : (key === 'travel' ? 150 : 104), h = r * 2 + (m ? 8 : 12), cx = w / 2, cy = r, a = acc(s), press = s.press === key, foc = s.focus === key, wait = key === 'travel' && s.cooldown > 0, txt = key === 'auto' ? (s.auto ? 'Auto: sí' : 'Auto: no') : (m ? short : lab), o = pts(6, cx, cy, r, -90);
      let t = foc ? pg(pts(6, cx, cy + 1, r + (m ? 6 : 11), -90), '#8FEFE6', ink(3)) : '';
      t += pg(pts(6, cx, cy + (press ? 1 : (m ? 3 : 6)), r, -90), STD, ink(m ? 3 : 5)) + pg(o, press ? '#3A3450' : ST) + pg([o[4], o[5], o[0], cx + ',' + cy], press ? ST : STL) + pg([o[0], o[1], cx + ',' + cy], press ? ST : '#857AA3');
      t += pg(pts(6, cx, cy, r * .8, -90), STD, `stroke="${wait ? '#8F86A3' : key === 'auto' && s.auto ? TURQ : a}" stroke-width="${m ? 2.5 : 4.5}" stroke-linejoin="round"`);
      const z = r * 1.42; t += img(ic, cx - z / 2, cy - z / 2 - (m ? 2 : 4) + (press ? 3 : 0), z, 'icono', wait ? 'opacity=".3"' : '');
      if (wait) { const y = cy + r * .72 - r * 1.44 * (1 - s.cooldown / 5), id = 'cB' + (B._k = (B._k || 0) + 1); t += `<clipPath id="${id}"><rect x="0" y="${n1(y)}" width="${w}" height="${n1(2 * r - y)}"/></clipPath><g id="espera-nivel" clip-path="url(#${id})">${pg(pts(6, cx, cy, r * .76, -90), a, 'opacity=".45"')}</g>` + tx(Math.ceil(s.cooldown) + ' s', cx, cy - 2, m ? 18 : 34, CREAM, 0, 'segundos'); }
      const hh = m ? 17 : 27, y = h - hh, tw = Math.min(w, m ? 58 : 96) === w ? w : (key === 'travel' ? w : 96), x = cx - tw / 2; t += `<path d="M${x + 7},${y} L${x + tw - 8},${y + 1} L${x + tw},${y + hh * .5} L${x + tw - 8},${y + hh} L${x + 6},${y + hh - 1} L${x},${y + hh * .5} Z" fill="${STD}" ${ink(m ? 2 : 3)}/>` + tx(txt, cx, y + hh / 2, m ? fit(txt, 13, 47) : 17, CREAM, 0, 'etiqueta');
      if (s.badge[key]) t += `<g id="aviso">${badge(cx + r * .74, m ? 7 : 14, m ? 9 : 16)}</g>`;
      return { w, h, svg: t };
    },
    notice(s, m) { const q = s.notice || { text: 'Mochila llena', type: 'alert' }, b = noticeBox(q, m), w = b.w, h = b.h, al = q.type === 'alert', c = al ? FULL : acc(s); return { w, h, svg: slab(w, h, c, m, { plain: 1 }) + inset(m ? 8 : 14, m ? 7 : 12, w - (m ? 16 : 28), h - (m ? 15 : 27), m ? 5 : 9, al ? '#6E2638' : STD) + img(q.icon || 'ico_backpack', m ? 12 : 22, m ? 0 : 1, m ? 38 : 62, 'icono') + noticeText(b, w / 2 + (m ? 16 : 26), h / 2 - (m ? .5 : 2), CREAM) }; },
    target(s, m) { const w = m ? 140 : 236, h = m ? 36 : 56, o = ore(s), r = Math.max(0, s.hp / s.hpMax); return { w, h, svg: slab(w, h, acc(s), m, { plain: 1 }) + inset(m ? 7 : 11, m ? 5 : 9, w - (m ? 14 : 22), h - (m ? 12 : 21), 5, STD) + tx(o[0], m ? 13 : 20, m ? 13.5 : 21, fit(o[0], m ? 12.5 : 18, m ? 56 : 108), CREAM, 'start', 'mineral') + tx(`${Math.round(s.hp)}/${s.hpMax}`, w - (m ? 13 : 20), m ? 13.5 : 21, m ? 12.5 : 18, CREAM, 'end', 'vida') + `<path d="M${m ? 13 : 20},${m ? 24 : 37} H${w - (m ? 13 : 20)}" stroke="${I}" stroke-width="${m ? 5 : 8}"/>` + (r > 0 ? `<path id="vida-relleno" d="M${m ? 13 : 20},${m ? 24 : 37} h${n1((w - (m ? 26 : 40)) * r)}" stroke="${acc(s)}" stroke-width="${m ? 5 : 8}"/>` : '') }; },
  };

  // ---------- controles propios de Roblox (no son parte de la propuesta) ----------
  function core(dev) {
    const g = 'fill="#121215" fill-opacity=".62"', t = (s, x, y, z) => `<text x="${x}" y="${y}" font-family="Arial" font-size="${z}" fill="#fff" fill-opacity=".9" text-anchor="middle">${s}</text>`;
    if (dev === 'movil') return `<g id="roblox-nativo"><rect x="12" y="6" width="36" height="36" rx="18" ${g}/><rect x="56" y="6" width="76" height="36" rx="18" ${g}/><path d="M24,18 l12,3 -3,12 -12,-3 Z" fill="#fff"/><path d="M68,19 h14 M68,24 h14 M68,29 h14 M103,17 h16 v11 h-9 l-4,4 v-4 h-3 Z" stroke="#fff" stroke-width="2" fill="none"/><circle cx="104" cy="300" r="44" ${g}/><circle cx="104" cy="300" r="20" fill="#fff" fill-opacity=".35"/><circle cx="762" cy="318" r="34" ${g}/><path d="M748,326 l14,-16 14,16" stroke="#fff" stroke-width="4" fill="none"/>${[0, 1].map((i) => `<rect x="${372 + i * 52}" y="334" width="48" height="48" rx="6" ${g}/>` + t(i ? 'Lámpara' : 'Pico', 396 + i * 52, 362, 10)).join('')}</g>`;
    const hot = [0, 1].map((i) => `<rect x="${884 + i * 78}" y="992" width="74" height="74" rx="8" ${g}/>` + t(i + 1, 894 + i * 78, 1008, 13) + t(i ? 'Lámpara' : 'Pico', 921 + i * 78, 1035, 14)).join('');
    return `<g id="roblox-nativo"><rect x="14" y="8" width="44" height="44" rx="22" ${g}/><rect x="68" y="8" width="${dev === 'consola' ? 60 : 150}" height="44" rx="22" ${g}/><path d="M29,22 l16,4 -4,16 -16,-4 Z" fill="#fff"/><path d="M84,24 h18 M84,30 h18 M84,36 h18" stroke="#fff" stroke-width="2.5"/>${hot}</g>`;
  }
  // ---------- composición por pantalla ----------
  const SIZE = { pc: [1920, 1080], movil: [844, 390], consola: [1920, 1080] };
  function layout(P, dev, s) {
    const K = P === 'A' ? A : B, m = dev === 'movil', sp = s.place === 'spawn', q = dev === 'consola' ? 1.18 : 1, out = [];
    const add = (id, c, x, y, k) => out.push({ id, w: c.w, h: c.h, svg: c.svg, x, y, k: k || q });
    if (P === 'A') {
      if (m) {
        const pl = K.place(s, 1), ws = [124, 88, pl.w, 190], tot = ws.reduce((a, b) => a + b, 0) + 3 * 14; let x = (844 - tot) / 2 + 4; const y = 52;
        add('money', K.money(s, 1), x, y, 1); x += 138; add('crystals', K.crystals(s, 1), x, y, 1); x += 102 - 4; add('place', pl, x, y, 1); x += pl.w + 18; add('bag', K.bag(s, 1), x, y, 1);
        [0, 1, 2, 3, 4].forEach((i) => add('acc-' + ACCESS[i][0], K.access(s, 1, i), 630 + (i % 3) * 67, 112 + Math.floor(i / 3) * 76, 1));
      } else {
        const W0 = 1396, x0 = (1920 - W0 * q) / 2, y = dev === 'consola' ? 98 : 66, X = (v) => x0 + v * q; add('beam', K.beam(s, 0, W0), x0, y - 52 * q);
        add('money', K.money(s), X(24), y); add('crystals', K.crystals(s), X(282), y); add('place', K.place(s), X(478), y); add('bag', K.bag(s), X(1000), y);
        const sc = q, cx = dev === 'consola' ? 1728 : 1816, ys = [0, 148, 272, 396, 520], yy = dev === 'consola' ? 262 : 256; const st = K.strap(s, 0, 596); add('strap', st, cx - 22 * sc, yy + 20 * sc);
        ACCESS.forEach((_, i) => { const c = K.access(s, 0, i); add('acc-' + ACCESS[i][0], c, cx - c.w * sc / 2, yy + ys[i] * sc); });
      }
    } else if (m) {
      add('money', K.money(s, 1), 18, 52, 1); add('crystals', K.crystals(s, 1), 148, 52, 1); const pl = K.place(s, 1); add('place', pl, sp ? 352 : 320, 52, 1); add('bag', K.bag(s, 1), 626, 52, 1);
      const P5 = [[636, 112], [700, 112], [764, 112], [668, 182], [732, 182]]; ACCESS.forEach((a, i) => add('acc-' + a[0], K.access(s, 1, i), P5[i][0], P5[i][1], 1));
    } else {
      const c = dev === 'consola', ox = c ? 96 : 34, oy = c ? 84 : 78; add('money', K.money(s), ox, oy); add('crystals', K.crystals(s), ox, oy + 86 * q);
      if (!sp) add('shaft', K.shaft(s), ox - 6, oy + 198 * q);
      const pl = K.place(s); add('place', pl, 960 - pl.w * q / 2, c ? 84 : 74); add('bag', K.bag(s), 960 - 260 * q, c ? 864 : 882);
      const bx = c ? 1570 : 1648, by = c ? 300 : 330, pos = [[0, 0], [132, -66], [132, 66], [0, 152], [132, 198]]; ACCESS.forEach((a, i) => { const k = K.access(s, 0, i); add('acc-' + a[0], k, bx + pos[i][0] * q + (i ? 20 : -3) * q, by + pos[i][1] * q); });
    }
    if (!sp) add('target', K.target(s, m), m ? 438 : 1010, m ? 236 : 742, m ? 1 : q);
    if (s.notice) { const c = K.notice(s, m), k = m ? 1 : q; add('notice', c, (m ? 422 : 960) - c.w * k / 2, m ? 120 : P === 'A' ? (dev === 'consola' ? 290 : 232) : (dev === 'consola' ? 206 : 182), k); }
    return out;
  }
  function screen(P, dev, s) {
    const [w, h] = SIZE[dev], items = layout(P, dev, s);
    return { w, h, items, scene: s.place === 'spawn' ? 'esc_spawn' : 'esc_mina', core: core(dev) };
  }
  function screenSvg(P, dev, s) { const r = screen(P, dev, s); return `<svg xmlns="http://www.w3.org/2000/svg" width="${r.w}" height="${r.h}" viewBox="0 0 ${r.w} ${r.h}"><image id="escena-del-juego" href="@@${r.scene}@@" width="${r.w}" height="${r.h}" preserveAspectRatio="xMidYMid slice"/>${r.core}${r.items.map((i) => `<g id="${P}/${i.id}" transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('')}</svg>`; }
  const api = { kit: { I, G, CREAM, MUT, ST, STL, STD, SH, TURQ, FULL, mix, lt, dk, pts, pg, ink, img, tx, fit, inset, slab, growth, shard, n1 }, A, B, PITS, ACCESS, SIZE, state, money, commas, layout, screen, screenSvg, core, acc, ore, bag };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.HUD = api;
})(this);
