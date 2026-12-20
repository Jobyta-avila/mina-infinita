// Menú "Teletransportar" Veta Viva, dibujado en SVG con las piezas del HUD y del menú de Mejoras.
// Sirve igual en el navegador (prototipo) y en Node (archivos para Figma).
(function (root) {
  const node = typeof module !== 'undefined' && module.exports;
  const H = node ? require('../../propuestas-hud/fuente/lib.js') : root.HUD, U = node ? require('../../propuestas-mejoras/fuente/menu.js') : root.MEJ;
  const { I, G, CREAM, MUT, ST, STD, SH, lt, dk, pts, pg, ink, img, tx, fit, inset, slab, growth, n1 } = H.kit;
  const { cut, KIND, hex, plate, label, closeB, tri, bar } = U.kit;
  const GOLD = '#FFE3A0', AMB = '#FFDD93', AQUA = '#8FEFE6', LOCK = '#B9AFCB';
  // ---------- datos del juego (Config.Pits) ----------
  // nombre, color, mineral insignia (el más raro del pozo), minTier, minPrestiges, portalPrice
  const PITS = [['Mina Superficial', '#C68A58', 'Iron', 1, 0, 0], ['Caverna Cristalina', '#B08BFA', 'Emerald', 2, 0, 2500], ['Cámara Áurea', '#F5C45C', 'Platinum', 3, 0, 1e7], ['Núcleo Volcánico', '#FF9A57', 'Magma', 4, 5, 1e9], ['Glaciar Abisal', '#74DEF4', 'Cryocrystal', 5, 8, 75e9], ['Ruinas Preciosas', '#7CD3A4', 'AncientRelic', 6, 11, 4e11], ['Fosa Radiactiva', '#AFE85C', 'Plutonium', 7, 14, 15e12], ['Abismo del Vacío', '#BB93FF', 'DarkMatter', 8, 17, 5e14], ['Fragua Solar', '#FFC767', 'StellarCore', 9, 20, 1e17], ['Dimensión Cósmica', '#83DCEB', 'Singularity', 10, 23, 8e18]];
  const LAYERS = 30, COOLDOWN = 5;
  // Destinos en el orden del menú actual: Spawn, Pozo 1…10 y el Pozo 11 que aún no existe.
  const DEST = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

  // ---------- estado de muestra ----------
  const state = (o) => Object.assign({ unlocked: 4, here: 0, deepest: { 1: 30, 2: 30, 3: 30, 4: 17 }, prestiges: 6, tier: 4, wait: 0, focus: '', pending: '', scroll: 0 }, o || {});
  const name = (k) => (k === 0 ? 'Spawn' : k === 11 ? '???' : PITS[k - 1][0]);
  const color = (k) => (k === 0 ? G : k === 11 ? '#857AA3' : PITS[k - 1][1]);
  const deep = (s, k) => Math.max(1, s.deepest[k] || 1);
  // Lo mismo que rowState de TravelMenu: el spawn siempre se puede; un pozo sin minerales es "Próximamente";
  // uno más hondo que UnlockedPit está bloqueado. "here" solo decora (Pit del jugador).
  const status = (s, k) => (k === 0 ? 'go' : k === 11 ? 'soon' : k > s.unlocked ? (k === s.unlocked + 1 ? 'next' : 'locked') : 'go');
  const here = (s, k) => s.here === k;
  const tierLow = (s, k) => k >= 1 && k <= 10 && s.tier < PITS[k - 1][3];
  const opened = (s) => Math.min(10, s.unlocked);

  // ---------- piezas ----------
  // Botoncito de la tarjeta (la tarjeta entera es el botón; esto solo dice qué pasa al pulsarla).
  function pill(x, y, w, h, kind, t, z, m, ic) {
    const K = KIND[kind], c = m ? 6 : 9, d = m ? 3 : 4, q = z * 1.35, tw = t.length * z * .57;
    return `<g class="pastilla" transform="translate(${x},${y})"><path d="${cut(0, d, w, h, c)}" fill="${K[3]}" ${ink(m ? 2.5 : 3)}/><path d="${cut(0, 0, w, h, c)}" fill="${K[0]}" ${ink(m ? 2.5 : 3)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 3},${c * .8} H${c + 3} L0,${c} Z" fill="${K[1]}"/>${ic ? img(ic, w / 2 - (tw + q) / 2, h / 2 - q / 2, q) : ''}${tx(t, w / 2 + (ic ? q / 2 : 0), h / 2, z, K[4])}</g>`;
  }
  const lockMark = (x, y, k) => `<g transform="translate(${x},${y}) scale(${k})">${pg(pts(6, 0, 0, 12, 0), '#3D3753', ink(2.5))}<path d="M-5,-1 V-4 a5,5 0 0 1 10,0 V-1" fill="none" stroke="${LOCK}" stroke-width="2.6"/><rect x="-7" y="-1" width="14" height="10" rx="2" fill="${LOCK}"/></g>`;
  const hereFlag = (x, y, m) => { const w = m ? 74 : 118, h = m ? 18 : 28; return `<g class="aqui" transform="translate(${x - w},${y})"><path d="M8,0 H${w} V${h} H8 L0,${h / 2} Z" fill="#2C6B6A" ${ink(m ? 2 : 3)}/>${tx('Estás aquí', w / 2 + 4, h / 2, m ? 11.5 : 16, '#D8FFFA')}</g>`; };
  const meter = (x, y, w, h, r, c, m) => inset(x, y, w, h, m ? 3 : 4, STD) + (r > 0 ? `<g class="lleno"><path d="M${x + 2},${y + 2} H${n1(x + 2 + (w - 4) * r)} V${y + h - 2} H${x + 2} Z" fill="${c}"/><path d="M${x + 2},${y + 2} H${n1(x + 2 + (w - 4) * r)} V${n1(y + h * .45)} H${x + 2} Z" fill="${lt(c, .4)}"/></g>` : '');
  // Estratos de roca del color del pozo al pie de la tarjeta.
  const strata = (w, h, c, a, m) => { const q = m ? .5 : 1, e = m ? 7 : 12; return `<g class="estratos"><path d="M0,${n1(h - 34 * q)} L${n1(w * .27)},${n1(h - 41 * q)} L${n1(w * .58)},${n1(h - 31 * q)} L${n1(w * .82)},${n1(h - 38 * q)} L${w},${n1(h - 33 * q)} V${h - e} L${w - e},${h} H${e} L0,${h - e} Z" fill="${c}" opacity="${a * .55}"/><path d="M0,${n1(h - 17 * q)} L${n1(w * .32)},${n1(h - 22 * q)} L${n1(w * .63)},${n1(h - 14 * q)} L${w},${n1(h - 20 * q)} V${h - e} L${w - e},${h} H${e} L0,${h - e} Z" fill="${c}" opacity="${a}"/></g>`; };
  const emblem = (k, cx, cy, r, m, dim) => (k === 11 ? pg(pts(6, cx, cy + (m ? 3 : 5), r, -90), STD, ink(m ? 3 : 5)) + pg(pts(6, cx, cy, r, -90), '#3D3753') + tx('?', cx, cy, r * 1.1, LOCK) : hex(k === 0 ? 'esp_spawn' : 'min_' + PITS[k - 1][2], cx, cy, r, color(k), m, dim ? 'opacity=".3"' : ''));

  // Tarjeta de un destino. form: 'pc' | 'movil' | 'vertical'
  const CARD = { pc: [373, 156], movil: [256, 64], vertical: [354, 48] };
  function card(s, k, form) {
    const [w, h] = CARD[form], m = form !== 'pc', st = status(s, k), go = st === 'go', on = here(s, k), id = 'go-' + (k === 0 ? 'spawn' : k), f = s.focus === id, c = m ? 7 : 12, col = color(k), wait = go && s.wait > 0, need = k >= 1 && k <= 10 ? PITS[k - 1][4] : 0, short = need > s.prestiges, dp = deep(s, k);
    let t = f ? `<path class="foco" d="${cut(-6, -6, w + 12, h + 12, c + 4)}" fill="${AQUA}" ${ink(3)}/>` : '';
    t += `<g class="cara"><path d="${cut(0, 0, w, h, c)}" fill="${go ? (on ? '#3F4660' : '#3A3350') : '#2D2740'}" ${ink(m ? 3 : 4)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${go ? '#5A5276' : '#3D3753'}"/>` + strata(w, h, go ? col : '#5A5276', go ? .38 : .5, m);
    const nm = name(k), nc = go ? CREAM : LOCK;
    // Qué dice la tarjeta debajo del nombre (y si falta algo, por qué).
    let l1 = '', c1 = MUT, l2 = '', c2 = MUT;
    if (k === 0) l1 = m ? 'La superficie' : 'Tiendas, museo y altar';
    else if (st === 'soon') l1 = 'Próximamente';
    else if (st === 'next') { if (short) { l1 = m ? `Pide ${need} prestigios` : `Pide ${need} prestigios · tienes ${s.prestiges}`; c1 = AMB; l2 = m ? `Portal del Pozo ${k - 1}` : `Y el portal del Pozo ${k - 1}: ${H.money(PITS[k - 1][5])}`; } else { l1 = m ? `Portal del Pozo ${k - 1}` : `Abre el portal al fondo del Pozo ${k - 1}`; c1 = CREAM; l2 = m ? H.money(PITS[k - 1][5]) : `Cuesta ${H.money(PITS[k - 1][5])}`; c2 = GOLD; } }
    else if (st === 'locked') { l1 = `Primero abre el Pozo ${s.unlocked + 1}`; l2 = need ? `Pide ${need} prestigios` : ''; }
    else l1 = m ? (form === 'movil' ? `P${k} · capa ${dp}/${LAYERS}` : `Pozo ${k} · capa ${dp} de ${LAYERS}`) : `Capa más honda: ${dp} de ${LAYERS}`;
    const tl = tierLow(s, k) && go ? `Tu pico aún no extrae aquí (Tier ${PITS[k - 1][3]})` : '';
    if (form === 'pc') {
      t += `<g class="emblema">${emblem(k, 66, 62, 46, 0, !go)}</g>` + plate(66, 114, 108, 28, k === 0 ? 'Superficie' : 'Pozo ' + k, 16.5, 0, go ? CREAM : LOCK);
      t += tx(nm, 132, 34, fit(nm, 26, w - 146 - (go || st === 'soon' ? 0 : 40)), nc, 'start') + tx(l1, 132, 66, fit(l1, 17, w - 146), c1, 'start');
      if (go && k > 0) t += meter(132, 82, w - 148, 14, dp / LAYERS, col);
      if (l2) t += tx(l2, 132, 92, fit(l2, 16, w - 146), c2, 'start');
      if (tl) t += tx(tl, 132, 108, fit(tl, 14.5, w - 146), AMB, 'start');
      t += go ? pill(w - 130, h - 46, 116, 34, wait ? 'off' : 'gold', wait ? `${s.wait} s` : 'Viajar', 18, 0, wait ? '' : 'ico_portal') : st === 'soon' ? '' : lockMark(w - 28, 30, 1.25);
      if (on) t += hereFlag(238, h - 44, 0);
    } else if (form === 'movil') {
      t += `<g class="emblema">${emblem(k, 30, 31, 23, 1, !go)}</g>` + tx(nm, 60, 16, fit(nm, 15, w - 60 - (go ? 68 : 30)), nc, 'start') + tx(on ? 'Estás aquí' : l1, 60, 35, fit(on ? 'Estás aquí' : l1, 12, w - 60 - (go ? 68 : 30)), on ? AQUA : c1, 'start');
      if (go && k > 0) t += meter(60, 47, w - 132, 7, dp / LAYERS, col, 1); else if (l2) t += tx(l2, 60, 51, fit(l2, 11.5, w - 92), c2, 'start');
      t += go ? pill(w - 64, 17, 56, 28, wait ? 'off' : 'gold', wait ? `${s.wait} s` : 'Viajar', 13, 1) : st === 'soon' ? '' : lockMark(w - 18, 32, .9);
    } else {
      t += `<g class="emblema">${emblem(k, 25, 24, 19, 1, !go)}</g>` + tx(nm, 52, 15, fit(nm, 15, w - 52 - (go ? 80 : 30)), nc, 'start') + tx(on ? 'Estás aquí' : l1, 52, 34, fit(on ? 'Estás aquí' : l1, 12, w - 52 - (go ? 80 : 30)), on ? AQUA : c1, 'start');
      if (l2 && !go) t += tx(l2, w - 34, 34, fit(l2, 11.5, 120), c2, 'end');
      t += go ? pill(w - 72, 9, 62, 28, wait ? 'off' : 'gold', wait ? `${s.wait} s` : 'Viajar', 13.5, 1) : st === 'soon' ? '' : lockMark(w - 18, 18, .85);
    }
    t += '</g>';
    const lab = `${nm}${k > 0 && k < 11 ? ', Pozo ' + k : ''}${on ? ', estás aquí' : ''}${go ? '' : ', ' + (st === 'soon' ? 'próximamente' : 'bloqueado')}`;
    return { id: 'destino-' + k, w, h, svg: `<g id="${id}" data-act="${id}" data-label="${lab}">${t}</g>` };
  }
  // Estado de la espera entre viajes (Config.TeleportCooldown = 5 s).
  function ready(s, m) {
    const z = m ? 13 : 19, r = m ? 9 : 14;
    if (!s.wait) return `<g id="espera">${pg(pts(6, r, 0, r, -90), '#2C6B6A', ink(m ? 2 : 3))}${img('ico_portal', r * .2, -r * .8, r * 1.6)}${tx('Listo para viajar', r * 2 + 8, 0, z, AQUA, 'start')}</g>`;
    const a = (s.wait / COOLDOWN) * Math.PI * 2, x = r + Math.sin(a) * (r - 2), y = -Math.cos(a) * (r - 2);
    return `<g id="espera">${pg(pts(6, r, 0, r, -90), '#3D3753', ink(m ? 2 : 3))}<path d="M${r},0 L${r},${-(r - 2)} A${r - 2},${r - 2} 0 ${a > Math.PI ? 1 : 0} 1 ${n1(x)},${n1(y)} Z" fill="${AMB}" opacity=".8"/>${tx(`Puedes viajar en ${s.wait} s`, r * 2 + 8, 0, z, AMB, 'start')}</g>`;
  }

  // ---------- ventana ----------
  const SIZE = { pc: [1920, 1080], consola: [1920, 1080], movil: [844, 390], vertical: [390, 844] };
  function layout(dev, s) {
    const m = dev === 'movil' || dev === 'vertical', [W, HH] = SIZE[dev], v = dev === 'vertical', items = [], add = (c, X, Y) => { items.push({ ...c, x: X, y: Y }); return Y + c.h; }, A = AQUA, n = opened(s);
    if (!m) {
      const w = 1224, h = 860, x = (W - w) / 2, y = 128, px = 32;
      add({ id: 'rotulo-destinos', ...label(`Destinos · ${n} de 10 pozos abiertos`, 820) }, px, 100);
      add({ id: 'espera', w: 300, h: 32, svg: `<g transform="translate(0,16)">${ready(s)}</g>` }, px + 860, 100);
      DEST.forEach((k, i) => add(card(s, k, 'pc'), px + (i % 3) * 393, 146 + Math.floor(i / 3) * 170));
      const frame = growth(52, 14, '#B08BFA', 1.5) + growth(w - 120, 12, '#B08BFA', 1.2) + slab(w, h, A, 0, { plain: 1 }) + inset(16, 88, w - 32, h - 116, 14, '#231E31') + tri(6, 8, 40, 40) + `<g transform="translate(${w},0) scale(-1,1)">${tri(6, 8, 40, 40)}</g>` + img('ico_portal', 40, -26, 112, 'icono') + tx('Teletransportar', 168, 46, 46, CREAM, 'start');
      return { W, H: HH, x, y, w, h, frame, items, view: null, close: { svg: closeB(s, 38), x: w - 112, y: 5 } };
    }
    const w = v ? 378 : 808, h = v ? 742 : 344, x = v ? 6 : 18, y = v ? 64 : 42, top0 = v ? 54 : 50, vh = h - top0 - 12; let Y = 2;
    if (v) { add({ id: 'rotulo-destinos', ...label(`${n} de 10 abiertos`, 166, 1) }, 0, Y); add({ id: 'espera', w: 180, h: 24, svg: `<g transform="translate(0,12)">${ready(s, 1)}</g>` }, 176, Y); Y += 32; DEST.forEach((k) => { Y = add(card(s, k, 'vertical'), 0, Y) + 5; }); }
    else { DEST.forEach((k, i) => add(card(s, k, 'movil'), 4 + (i % 3) * 264, 4 + Math.floor(i / 3) * 70)); Y = 282; }
    const max = Math.max(0, Y - vh);
    const frame = growth(26, 8, '#B08BFA', .7) + slab(w, h, A, 1, { plain: 1 }) + inset(7, top0 - 4, w - 14, vh + 8, 8, '#231E31') + img('ico_portal', 14, -12, 56, 'icono') + tx('Teletransportar', 74, 24, 25, CREAM, 'start') + (v ? '' : tx(`${n} de 10 pozos abiertos`, 300, 25, 15, GOLD, 'start') + `<g transform="translate(${w - 290},25)">${ready(s, 1)}</g>`);
    return { W, H: HH, x, y, w, h, frame, items, view: { x: 12, y: top0, w: (v ? 354 : 784) + 8, h: vh, max }, close: { svg: closeB(s, 22, 1), x: w - 52, y: -1 } };
  }
  function screenSvg(dev, s) {
    const L = layout(dev, s), sc = Math.min(s.scroll, L.view ? L.view.max : 0), hd = dev === 'vertical' ? null : H.layout('B', dev === 'consola' ? 'consola' : dev, H.state({ place: 'spawn', money: 148200, used: 96, cap: 280, crystals: s.prestiges * 4 + 2 }));
    const body = L.items.map((i) => `<g id="Viajar/${i.id}" transform="translate(${i.x},${i.y})">${i.svg}</g>`).join('');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${L.W}" height="${L.H}" viewBox="0 0 ${L.W} ${L.H}"><image id="escena-del-juego" href="@@esc_spawn@@" width="${L.W}" height="${L.H}" preserveAspectRatio="xMidYMid slice"/><g id="HUD-actual">${hd ? hd.map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.svg}</g>`).join('') : ''}</g><rect id="velo" width="${L.W}" height="${L.H}" fill="${SH}" opacity=".45"/><g id="Viajar/ventana" transform="translate(${L.x},${L.y})">${L.frame}${L.view ? `<clipPath id="ventana-scroll"><rect x="${L.view.x - 6}" y="${L.view.y}" width="${L.view.w + 4}" height="${L.view.h}"/></clipPath><g clip-path="url(#ventana-scroll)"><g transform="translate(${L.view.x},${L.view.y - sc})">${body}</g></g>` : body}${bar(L, sc)}<g id="Viajar/cerrar" transform="translate(${L.close.x},${L.close.y})">${L.close.svg}</g></g></svg>`;
  }
  const api = { PITS, DEST, LAYERS, COOLDOWN, state, name, color, status, here, tierLow, opened, card, ready, layout, screenSvg, SIZE };
  if (node) module.exports = api; else root.VIA = api;
})(this);
