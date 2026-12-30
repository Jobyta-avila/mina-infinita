// Dibuja las láminas del HUD "Veta Viva" (assets/ui/veta/*.png) y escribe src/client/VetaSprites.luau con sus recortes.
// Uso: node tools/hud-veta-atlas.js [lámina…]   (sin nombres captura todas; necesita Edge o Chrome). Después se suben los PNG y se ponen los ids en VetaArt.luau.
// Las piezas "tinte" van en blanco: el juego les da el color del pozo con ImageColor3.
const fs = require('fs'), path = require('path'), os = require('os'), { execFileSync } = require('child_process');
const ROOT = path.join(__dirname, '..'), SRC = path.join(ROOT, 'assets/ui/propuestas-hud'), OUT = path.join(ROOT, 'assets/ui/veta');
const libFile = path.join(SRC, 'fuente/lib.js'), mod = { exports: {} };
// La biblioteca de dibujo de la propuesta, con sus piezas internas a la vista.
new Function('module', fs.readFileSync(libFile, 'utf8').replace('const api = {', 'const api = { slab, inset, shard, badge, pts, pg, ink, PITS, '))(mod);
const { slab, inset, shard, badge, pts, pg, ink, PITS } = mod.exports;
const I = '#241D30', STD = '#2A2539', ST = '#4A4363', STL = '#6C6285', SH = '#1C1728', W = '#FFFFFF', FULL = '#F58D92';
const sheets = { Piedra: [], Botones: [], Dibujos: [], Mejoras: [], Equipo: [], Prestigio: [], Taller: [], Viajar: [], Diario: [], Reliquias1: [], Reliquias2: [], Album: [], Opinion: [], Jefe: [], Skins: [], Ayudas: [], Rescate: [], RescateHielo: [], Venta: [] };
// add(lámina, nombre, escala, x, y, ancho, alto, svg): x,y,ancho,alto = zona de la pieza, en medidas de diseño.
const add = (s, n, k, x, y, w, h, svg, slice) => sheets[s].push({ n, k, x, y, w, h, svg, slice });
const P = 4;
const num = (v) => String(Math.round(v * 100) / 100);
const panel = (s, n, k, w, h, svg, slice) => add(s, n, k, -P, -P, w + 2 * P, h + 2 * P, svg, slice);

// Cristales de la mochila: vacíos (dentro del panel), tinte (blanco) y brillo.
const gems = (m, mode) => {
  const w = m ? 206 : 520, bx = m ? 46 : 100, bw = w - (m ? 58 : 124), by = m ? 25 : 42, n = m ? 12 : 16, gw = bw / n, gh = m ? 14 : 30; let t = '';
  for (let i = 0; i < n; i++) { const x = bx + i * gw, g = gw - (m ? 1.5 : 3), k = g * .3;
    if (mode !== 'brillo') t += `<path d="M${x + k},${by} H${x + g - k} L${x + g},${by + gh * .3} V${by + gh * .7} L${x + g - k},${by + gh} H${x + k} L${x},${by + gh * .7} V${by + gh * .3} Z" fill="${mode === 'vacio' ? SH : W}" ${mode === 'vacio' ? ink(m ? 1.2 : 2) : ''}/>`;
    else t += `<path d="M${x + k},${by} H${x + g - k} L${x + g * .5},${by + gh * .38} L${x + g * .4},${by + gh * .72} L${x},${by + gh * .7} V${by + gh * .3} Z" fill="#fff" opacity=".48"/>`; }
  return { t, bx, by, bw, gh };
};
const vein = (w, h, m) => { const all = slab(w, h, W, m, {}), v = all.slice(all.indexOf('<g id="veta">')); return v; };
const shardParts = (mode) => [[-11, 0, 11, 24, -26], [10, 0, 12, 27, 24], [0, 2, 15, 38, -3]].map(([x, y, w, h, a]) => {
  if (mode === 'tinte') return `<g transform="translate(${x},${y}) rotate(${a})"><path d="M${-w / 2},0 L${-w * .62},${-h * .62} L0,${-h} L${w * .62},${-h * .62} L${w / 2},0 Z" fill="#fff"/></g>`;
  return `<g transform="translate(${x},${y}) rotate(${a})"><path d="M${-w / 2},0 L${-w * .62},${-h * .62} L0,${-h} L${w * .62},${-h * .62} L${w / 2},0 Z" fill="none" ${ink(3)}/><path d="M${-w / 2},0 L${-w * .62},${-h * .62} L0,${-h} L${-w * .08},${-h * .55} L${-w * .05},0 Z" fill="#fff" opacity=".45"/><path d="M${w / 2},0 L${w * .62},${-h * .62} L0,${-h} L${w * .2},${-h * .55} L${w * .2},0 Z" fill="${SH}" opacity=".28"/></g>`;
}).join('');
// El tinte de atrás no debe verse a través del cristal de delante: cada cristal tapa al anterior.

for (const m of [0, 1]) {
  const s = m ? 'Botones' : 'Piedra', k = m ? 2.5 : 1.5, q = m ? 'M' : '', plain = { plain: 1 };
  const chip = (w) => { const h = m ? 40 : 70; return slab(w, h, W, m, plain) + inset(m ? 24 : 46, m ? 8 : 13, w - (m ? 31 : 60), h - (m ? 19 : 32), m ? 5 : 8, STD); };
  for (const [n, w] of m ? [['Dinero', 118], ['Cristales', 86]] : [['Dinero', 226], ['Cristales', 178]]) {
    const h = m ? 40 : 70; panel(s, n + q, k, w, h, chip(w));
    add(s, 'Veta' + n + q, k, w * .46, h - (m ? 12 : 20), w * .54, m ? 12 : 20, vein(w, h, m));
  }
  const bw = m ? 206 : 520, bh = m ? 48 : 92, g = gems(m, 'vacio');
  panel(s, 'Mochila' + q, k, bw, bh, slab(bw, bh, W, m, plain) + inset(g.bx - (m ? 8 : 18), m ? 5 : 11, g.bw + (m ? 14 : 30), bh - (m ? 10 : 24), m ? 5 : 8, STD) + g.t);
  add(s, 'Gemas' + q, k, g.bx, g.by - 1, g.bw, g.gh + 2, gems(m, 'tinte').t);
  add(s, 'GemasBrillo' + q, k, g.bx, g.by - 1, g.bw, g.gh + 2, gems(m, 'brillo').t);
  if (!m) add(s, 'VetaMochila', k, bw * .46, bh - 20, bw * .54, 20, vein(bw, bh, 0));
  const [pw, ph, sw, sh, tw, th, nw, nh] = m ? [226, 60, 140, 40, 140, 36, 150, 42] : [470, 82, 270, 66, 236, 56, 220, 68];
  panel(s, 'Lugar' + q, k, pw, ph, slab(pw, ph, W, m, plain));
  panel(s, 'Spawn' + q, k, sw, sh, slab(sw, sh, W, m, plain));
  if (!m) panel(s, 'Bloque', k, tw, th, slab(tw, th, W, 0, plain) + inset(11, 9, tw - 22, th - 21, 5, STD));
  const ins = (f) => inset(m ? 8 : 14, m ? 7 : 12, nw - (m ? 16 : 28), nh - (m ? 15 : 27), m ? 5 : 9, f);
  const sl = m ? [18, 15, nw - 18, nh - 16] : [30, 24, nw - 30, nh - 26];
  panel(s, 'Aviso' + q, k, nw, nh, slab(nw, nh, W, m, plain) + ins(STD), sl);
  panel(s, 'Alerta' + q, k, nw, nh, slab(nw, nh, W, m, plain) + ins('#6E2638'), sl);
}
// Cristales que brotan (zona alrededor de su base).
add('Piedra', 'Brote', 2, -34, -42, 68, 46, shardParts('tinte'));
add('Piedra', 'BroteTinta', 2, -34, -42, 68, 46, shardParts('tinta'));
// Medidor de pozo.
{ const w = 128, h = 500, y0 = 26, H = 148; let t = slab(w, h, W, 0, { plain: 1 });
  for (let i = 0; i < 3; i++) { const y = y0 + i * H; t += `<path d="M14,${y + 3} L86,${y + 5} L88,${y + H - 6} L16,${y + H - 4} Z" fill="${STD}"/>`; }
  t += `<path d="M106,${y0 + 4} V${y0 + H * 3 - 4}" stroke="${I}" stroke-width="20" stroke-linecap="round"/><path d="M106,${y0 + 4} V${y0 + H * 3 - 4}" stroke="${SH}" stroke-width="14" stroke-linecap="round"/>`;
  panel('Piedra', 'Medidor', 1.5, w, h, t);
  add('Piedra', 'Estrato', 1.5, 10, 0, 82, H, `<path d="M14,3 L86,5 L88,${H - 6} L16,${H - 4} Z" fill="#fff" fill-opacity=".3" stroke="#fff" stroke-width="3" stroke-linejoin="round"/>`);
  add('Piedra', 'Marcador', 2, 108, -25, 126, 50, `<path d="M112,0 L134,-21 H222 L230,-12 V12 L222,21 H134 Z" fill="#FFF1D6" ${ink(4)}/><path d="M112,0 L134,21 H222 L230,12 V6 L136,9 Z" fill="#E9D3A6"/>`); }
// Botones hexagonales, centrados en 0,0. Radio de diseño 62 (Teletransportar), 50 (los demás) y 28 (móvil).
for (const [q, r, k, sw] of [['G', 62, 1.6, 5], ['', 50, 1.8, 5], ['M', 28, 3, 3]]) {
  const m = q === 'M', o = pts(6, 0, 0, r, -90), B = r + (m ? 6 : 10), F = r + (m ? 9 : 15);
  add('Botones', 'Hex' + q, k, -B, -B, 2 * B, 2 * B + 2, pg(pts(6, 0, m ? 3 : 6, r, -90), STD, ink(sw)) + pg(o, ST) + pg([o[4], o[5], o[0], '0,0'], STL) + pg([o[0], o[1], '0,0'], '#857AA3') + pg(pts(6, 0, 0, r * .8, -90), STD));
  add('Botones', 'Aro' + q, k, -r, -r, 2 * r, 2 * r, pg(pts(6, 0, 0, r * .8, -90), 'none', `stroke="#fff" stroke-width="${m ? 2.5 : 4.5}" stroke-linejoin="round"`));
  if (q !== '') add('Botones', 'Foco' + q, m ? 2 : 1.5, -F, -F, 2 * F, 2 * F + 2, pg(pts(6, 0, 1, r + (m ? 6 : 11), -90), 'none', `stroke="${I}" stroke-width="${m ? 5 : 10}" stroke-linejoin="round"`) + pg(pts(6, 0, 1, r + (m ? 4.5 : 8), -90), 'none', `stroke="#8FEFE6" stroke-width="${m ? 3.5 : 7}" stroke-linejoin="round"`));
}
add('Botones', 'Nivel', 1.5, -50, -50, 100, 100, pg(pts(6, 0, 0, 47, -90), '#fff'));
for (const [n, w, h, k, sw] of [['PlacaG', 150, 27, 2, 3], ['Placa', 96, 27, 2, 3], ['PlacaM', 58, 17, 3, 2]])
  add('Botones', n, k, -3, -3, w + 6, h + 6, `<path d="M7,0 L${w - 8},1 L${w},${h * .5} L${w - 8},${h} L6,${h - 1} L0,${h * .5} Z" fill="${STD}" ${ink(sw)}/>`);
add('Botones', 'Aviso1', 3, -19, -19, 38, 38, badge(0, 0, 16));
// Iconos y minerales.
const png = (f) => `data:image/png;base64,${fs.readFileSync(f).toString('base64')}`;
const pic = (f, s) => `<image href="${png(f)}" x="0" y="0" width="${s}" height="${s}"/>`;
for (const i of ['money', 'crystal', 'backpack', 'lantern', 'portal', 'album', 'daily', 'music', 'pick']) add('Dibujos', 'ico_' + i, 1, 0, 0, 196, 196, pic(path.join(SRC, 'iconos', `ico_${i}.png`), 196));
for (const p of PITS) for (const o of p[2]) add('Dibujos', 'min_' + o[1], 1, 0, 0, 120, 120, pic(path.join(OUT, 'minerales', o[1] + '.png'), 120));

// ---------- menú de Mejoras ----------
const cut = (x, y, w, h, c) => `M${x + c},${y} H${x + w - c} L${x + w},${y + c} V${y + h - c} L${x + w - c},${y + h} H${x + c} L${x},${y + h - c} V${y + c} Z`;
for (const m of [0, 1]) {
  const q = m ? 'M' : '', k = m ? 2.5 : 1.5, sw = m ? 3 : 4;
  // Ventana con el hueco oscuro de adentro, y tarjeta: se estiran por el centro.
  const [w, h] = m ? [130, 110] : [260, 230], [cw, ch] = m ? [90, 60] : [160, 100];
  panel('Mejoras', 'Ventana' + q, m ? 2 : 1.25, w, h, slab(w, h, W, m, { plain: 1 }) + (m ? inset(7, 46, w - 14, h - 54, 8, '#231E31') : inset(16, 88, w - 32, h - 116, 14, '#231E31')), m ? [22, 62, w - 22, h - 22] : [44, 112, w - 44, h - 50]);
  panel('Mejoras', 'Tarjeta' + q, k, cw, ch, slab(cw, ch, W, m, { plain: 1 }), m ? [16, 14, cw - 16, ch - 16] : [26, 20, cw - 26, ch - 24]);
  const [iw, ih, ic] = m ? [50, 30, 5] : [70, 44, 8];
  add('Mejoras', 'Hueco' + q, k, 0, 0, iw, ih, inset(0, 0, iw, ih, ic, STD), [ic + 5, ic + 3, iw - ic - 5, ih - ic - 2]);
  // Botones: base quieta y cara que se hunde. El dorado compra, el violeta es Max.
  const [bw, bh, c] = m ? [60, 36, 8] : [90, 44, 12], sl = [c + 7, c + 2, bw - c - 7, bh - c - 2];
  for (const [n, f, a, b, d] of [['Oro', '#F5C45C', '#FFE3A0', '#C98A35', '#7A4A1E'], ['Max', '#7650C9', '#A283EE', '#5A38A6', '#33205F'], ['Gris', '#3D3753', '#4D4668', '#332D47', SH], ['Hecho', '#2C6B6A', '#3F8F8B', '#225655', '#123434'], ['Piedra', '#5A5276', '#857AA3', ST, SH]]) {
    panel('Mejoras', 'Cara' + n + q, k, bw, bh, `<path d="${cut(0, 0, bw, bh, c)}" fill="${f}" ${ink(sw)}/><path d="M${c},0 H${bw - c} L${bw},${c} L${bw - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${a}"/><path d="M0,${bh - c} L${c + 4},${bh - c * .7} H${bw - c - 4} L${bw},${bh - c} L${bw - c},${bh} H${c} Z" fill="${b}"/>`, sl);
    panel('Mejoras', 'Base' + n + q, k, bw, bh, `<path d="${cut(0, 0, bw, bh, c)}" fill="${d}" ${ink(sw)}/>`, sl);
  }
  add('Mejoras', 'FocoBoton' + q, k, -9, -9, bw + 18, bh + 18, `<path d="${cut(-6, -6, bw + 12, bh + 12, c + 4)}" fill="#8FEFE6" ${ink(3)}/>`, sl);
  // Cerrar.
  const R = m ? 22 : 38, o = pts(6, 0, 0, R, -90), B = R + 5;
  add('Mejoras', 'CerrarBase' + q, m ? 3 : 2, -B, -B, 2 * B, 2 * B + (m ? 3 : 6), pg(pts(6, 0, m ? 3 : 6, R, -90), '#4A1A28', ink(m ? 3 : 5)));
  add('Mejoras', 'Cerrar' + q, m ? 3 : 2, -B, -B, 2 * B, 2 * B, pg(o, '#A83A48', ink(m ? 3 : 5)) + pg([o[4], o[5], o[0], '0,0'], '#CF5B67') + pg([o[0], o[1], '0,0'], '#E88089') + `<path d="M${-R * .34},${-R * .34} L${R * .34},${R * .34} M${R * .34},${-R * .34} L${-R * .34},${R * .34}" stroke="#FFF5E3" stroke-width="${m ? 5 : 8}" stroke-linecap="round"/>`);
}
add('Mejoras', 'VetaTarjeta', 1.5, 572 * .48, 180, 572 * .52, 20, vein(572, 200, 0));
const tri = `<path d="M0,0 h40 l-11.2,11.2 h-17.6 v17.6 l-11.2,11.2 Z" fill="#F5C45C" ${ink(3)}/><path d="M0,0 h40 l-5.6,5.6 h-28.8 Z" fill="#FFE3A0"/>`;
add('Mejoras', 'Esquina', 2, -3, -3, 46, 46, tri);
add('Mejoras', 'EsquinaD', 2, -43, -3, 46, 46, `<g transform="scale(-1,1)">${tri}</g>`);
add('Mejoras', 'Flecha', 2, -18, -15, 36, 30, `<path d="M-13,-4 H1 V-11 L14,0 L1,11 V4 H-13 Z" fill="#fff" ${ink(2.5)}/>`);
add('Mejoras', 'Cristalito', 3, -10, -26, 20, 30, shard(0, 0, 11, 22, 0, '#B08BFA'));
add('Mejoras', 'Linea', 3, 0, 0, 40, 8, `<path d="M6,1 H34 L39,4 L34,7 H6 L1,4 Z" fill="#F5C45C" ${ink(1.5)}/>`, [8, 3, 32, 5]);
add('Mejoras', 'Punta', 3, -4, -10, 18, 20, `<path d="M0,-7 l8,7 -8,7" fill="none" stroke="#FFF5E3" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>`);
add('Mejoras', 'Esquirla', 2, -10, -16, 20, 32, `<path d="M0,-13 L7,-4 L4,11 L-4,11 L-7,-4 Z" fill="#fff" ${ink(2.5)}/>`);
const MEJ = path.join(ROOT, 'assets/ui/propuestas-mejoras/iconos');
for (const i of ['power', 'speed', 'value', 'capacity', 'regen', 'forge']) add('Equipo', 'ico_' + i, 1, 0, 0, 196, 196, pic(path.join(MEJ, `ico_${i}.png`), 196));
for (let t = 1; t <= 10; t++) add('Equipo', 'pico_' + t, 1, 0, 0, 150, 150, pic(path.join(MEJ, `pico_${t}.png`), 150));

// ---------- menú de Prestigio ----------
for (const m of [0, 1]) {
  const q = m ? 'M' : '', k = m ? 2.5 : 1.5, sw = m ? 3 : 4, [bw, bh, c] = m ? [60, 36, 8] : [90, 44, 12], sl = [c + 7, c + 2, bw - c - 7, bh - c - 2];
  const face = (w, h, c, f, a, b) => `<path d="${cut(0, 0, w, h, c)}" fill="${f}" ${ink(sw)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${a}"/>` + (b ? `<path d="M0,${h - c} L${c + 4},${h - c * .7} H${w - c - 4} L${w},${h - c} L${w - c},${h} H${c} Z" fill="${b}"/>` : '');
  // Ritual: pide o gasta Cristales. Seguro: segundo toque de Prestigiar.
  for (const [n, f, a, b, d] of [['Ritual', '#8F5CEB', '#C3A1FF', '#6A3FC0', '#33205F'], ['Seguro', '#D84C63', '#FF98A4', '#A83348', '#551726']]) {
    panel('Prestigio', 'Cara' + n + q, k, bw, bh, face(bw, bh, c, f, a, b), sl);
    panel('Prestigio', 'Base' + n + q, k, bw, bh, `<path d="${cut(0, 0, bw, bh, c)}" fill="${d}" ${ink(sw)}/>`, sl);
  }
  const tc = m ? 7 : 11, ts = [tc + 6, tc + 2, bw - tc - 6, bh - tc - 2];
  panel('Prestigio', 'PestanaSi' + q, k, bw, bh, face(bw, bh, tc, '#5B4A86', '#8E78C2'), ts);
  panel('Prestigio', 'PestanaNo' + q, k, bw, bh, face(bw, bh, tc, '#322C43', '#423A57'), ts);
  const [iw, ih, ic] = m ? [50, 30, 5] : [70, 44, 8];
  add('Prestigio', 'HuecoAviso' + q, k, 0, 0, iw, ih, inset(0, 0, iw, ih, ic, '#5F2234'), [ic + 5, ic + 3, iw - ic - 5, ih - ic - 2]);
}
// Ventana de teléfono de pie: deja sitio a las pestañas encima del hueco.
panel('Prestigio', 'VentanaAltaM', 2, 130, 170, slab(130, 170, W, 1, { plain: 1 }) + inset(7, 94, 116, 68, 8, '#231E31'), [22, 110, 108, 148]);
// Hexágono de un pozo ya comprado (tinte), marco del elegido, candado y palomita.
{ const r = 50, o = pts(6, 0, 0, r, -90);
  add('Prestigio', 'HexLleno', 1.8, -60, -60, 120, 122, pg(pts(6, 0, 6, r, -90), '#3A3350', ink(5)) + pg(o, '#C4C4C4', ink(0)) + pg([o[4], o[5], o[0], '0,0'], '#E6E6E6') + pg([o[0], o[1], '0,0'], '#FFFFFF') + pg(pts(6, 0, 0, r * .8, -90), '#8A8A8A'));
  add('Prestigio', 'HexMarco', 1.5, -68, -68, 136, 136, pg(pts(6, 0, 1, 62, -90), '#fff', ink(4))); }
add('Prestigio', 'Candado', 4, -12, -16, 24, 28, `<path d="M-5,-3 V-8 a5,5 0 0 1 10,0 V-3" fill="none" stroke="${I}" stroke-width="6"/><path d="M-5,-3 V-8 a5,5 0 0 1 10,0 V-3" fill="none" stroke="#C9C1D6" stroke-width="3"/><path d="M-9,-3 H9 V9 H-9 Z" fill="#F5C45C" ${ink(2.5)}/><path d="M0,1 v4" stroke="${I}" stroke-width="3" stroke-linecap="round"/>`);
add('Prestigio', 'Palomita', 4, -13, -13, 26, 26, `${pg(pts(6, 0, 0, 10, 0), '#2C6B6A', ink(2.5))}<path d="M-4,0 l3,3.5 5.5,-7" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>`);
for (const [n, f, d] of [['SignoPierde', '#8F4357', '<path d="M6,14 h16" stroke="#fff" stroke-width="5" stroke-linecap="round"/>'], ['SignoQueda', '#2C7F7C', '<path d="M7,14 l5,5.5 9.5,-11" fill="none" stroke="#fff" stroke-width="4.6" stroke-linecap="round" stroke-linejoin="round"/>']]) add('Prestigio', n, 3, -2, -2, 32, 32, `<path d="${cut(0, 0, 28, 28, 6)}" fill="${f}" ${ink(3)}/>` + d);
add('Prestigio', 'Halo', 1, -100, -100, 200, 200, pg(pts(8, 0, 0, 98, 22), '#fff', 'opacity=".5"') + pg(pts(8, 0, 0, 72, 22), '#fff'));
const PRE = path.join(ROOT, 'assets/ui/propuestas-prestigio/iconos');
for (const i of ['altar', 'fuerza', 'tasador', 'capital', 'auto', 'mochila', 'reliquias', 'corona']) add('Prestigio', 'ico_' + i, 1, 0, 0, 196, 196, pic(path.join(PRE, `ico_${i}.png`), 196));

// Taller del Museo: las 10 estatuas (Blender, assets/ui/propuestas-taller/fuente/iconos-taller.py) y dos marcas.
const TAL = path.join(ROOT, 'assets/ui/propuestas-taller/iconos');
for (let i = 1; i <= 10; i++) { const n = 'mon_' + String(i).padStart(2, '0'); add('Taller', n, 1, 0, 0, 236, 236, pic(path.join(TAL, n + '.png'), 236)); }
add('Taller', 'MarcaOro', 4, -13, -13, 26, 26, `${pg(pts(6, 0, 0, 11, 0), '#C98A35', ink(2.5))}<path d="M-4.5,0 l3.2,3.6 6,-7.4" fill="none" stroke="#fff" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>`);
// Casillas de la galería (normal, elegida y terminada), aro blanco que se tiñe (elegida o foco) y placa ancha.
for (const m of [0, 1]) {
  const q = m ? 'M' : '', k = m ? 2.5 : 1.5, sw = m ? 3 : 4, c = m ? 7 : 10, w = 60, h = 60, sl = [c + 6, c + 3, w - c - 6, h - c - 3];
  const face = (f, a) => `<path d="${cut(0, 0, w, h, c)}" fill="${f}" ${ink(sw)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${a}"/>`;
  panel('Taller', 'Casilla' + q, k, w, h, face('#3A3350', '#5A5276'), sl);
  panel('Taller', 'CasillaSel' + q, k, w, h, face('#4A4363', '#5A5276'), sl);
  panel('Taller', 'CasillaHecha' + q, k, w, h, face('#4F4060', '#7A6390'), sl);
  add('Taller', 'CasillaAro' + q, k, -6, -6, w + 12, h + 12, `<path d="${cut(-6, -6, w + 12, h + 12, c + 4)}" fill="#fff" ${ink(3)}/>`, [c + 4, c + 4, w - c - 4, h - c - 4]);
}
add('Taller', 'PlacaAncha', 2, -3, -3, 102, 33, `<path d="M7,0 L88,1 L96,13.5 L88,27 L6,26 L0,13.5 Z" fill="${STD}" ${ink(3)}/>`, [10, 4, 86, 23]);
add('Taller', 'MarcaTurquesa', 4, -13, -13, 26, 26, pg(pts(6, 0, 0, 12, 0), '#2C6B6A', ink(2.5)));

// Teletransportar: emblema del Spawn (la fuente de la plaza, Blender: assets/ui/propuestas-viajar/fuente/iconos-viajar.py)
// y los estratos al pie de cada tarjeta, en blanco para teñirlos con el color del pozo.
add('Viajar', 'esp_spawn', 1, 0, 0, 236, 236, pic(path.join(ROOT, 'assets/ui/propuestas-viajar/iconos/esp_spawn.png'), 236));
for (const m of [0, 1]) {
  const q = m ? .5 : 1, w = m ? 256 : 373, h = 42 * q, e = m ? 7 : 12, n = (v) => Math.round(v * 10) / 10;
  const band = (a, b, c2, d) => `M0,${n(h - a * q)} L${n(w * .27)},${n(h - b * q)} L${n(w * .58)},${n(h - c2 * q)} L${n(w * .82)},${n(h - d * q)} L${w},${n(h - a * q + 1)} V${h - e} L${w - e},${h} H${e} L0,${h - e} Z`;
  add('Viajar', 'Estratos' + (m ? 'M' : ''), m ? 2.5 : 1.5, 0, 0, w, h, `<path d="${band(34, 41, 31, 38)}" fill="#fff" opacity=".55"/><path d="${band(17, 22, 14, 20)}" fill="#fff"/>`);
}

// Recompensa diaria: cristales de cada día (Blender: assets/ui/propuestas-diario/fuente/iconos-diario.py), casillas cobrada y
// de hoy, marca de cobrado y rayos blancos (se tiñen) detrás de la geoda del día 7.
for (const n of ['dia_poco', 'dia_medio', 'dia_mucho', 'dia_geoda']) add('Diario', n, 1, 0, 0, 236, 236, pic(path.join(ROOT, 'assets/ui/propuestas-diario/iconos', n + '.png'), 236));
for (const m of [0, 1]) {
  const q = m ? 'M' : '', k = m ? 2.5 : 1.5, sw = m ? 3 : 4, c = m ? 7 : 10, w = 60, h = 60, sl = [c + 6, c + 3, w - c - 6, h - c - 3];
  const face = (f, a) => `<path d="${cut(0, 0, w, h, c)}" fill="${f}" ${ink(sw)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${a}"/>`;
  panel('Diario', 'CasillaCobrada' + q, k, w, h, face('#24474A', '#33605F'), sl);
  panel('Diario', 'CasillaHoy' + q, k, w, h, face('#4A3E58', '#6A5A80'), sl);
  panel('Diario', 'CasillaFutura' + q, k, w, h, face('#2D2740', '#3D3753'), sl);
}
add('Diario', 'MarcaCobrado', 4, -18, -18, 36, 37, `${pg(pts(6, 0, 3, 16, -90), '#123434', ink(3))}${pg(pts(6, 0, 0, 16, -90), '#2C6B6A', ink(3))}<path d="M-6.7,0.3 L-1.6,5.4 L7.4,-5.1" fill="none" stroke="#D8FFFA" stroke-width="4.6" stroke-linecap="round" stroke-linejoin="round"/>`);
{ let t = ''; for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6, r = 100; t += `<path d="M0,0 L${(Math.cos(a - .13) * r).toFixed(1)},${(Math.sin(a - .13) * r).toFixed(1)} L${(Math.cos(a + .13) * r).toFixed(1)},${(Math.sin(a + .13) * r).toFixed(1)} Z" fill="#fff" opacity="${i % 2 ? .5 : 1}"/>`; } add('Diario', 'Rayos', 1.2, -100, -100, 200, 200, t); }

// Álbum de Reliquias: las 40 piezas (Blender: assets/ui/propuestas-album/fuente/iconos-album*.py; las no halladas se tiñen
// de oscuro en el juego), vitrinas por rareza, gema de pozo y rombo (blancos, se tiñen), peana y segmento de la Leyenda.
const ALB = path.join(ROOT, 'assets/ui/propuestas-album/iconos');
for (let p = 1; p <= 10; p++) for (let i = 1; i <= 4; i++) { const n = 'rel_P' + String(p).padStart(2, '0') + '_' + i; add(p <= 5 ? 'Reliquias1' : 'Reliquias2', n, 1, 0, 0, 196, 196, pic(path.join(ALB, n + '.png'), 196)); }
{ const hx = (h) => [1, 3, 5].map((i) => parseInt(h.substr(i, 2), 16)), to = (a) => '#' + a.map((v) => Math.round(v).toString(16).padStart(2, '0')).join(''), mx = (a, b, t) => to(hx(a).map((v, i) => v * (1 - t) + hx(b)[i] * t));
  for (const m of [0, 1]) {
    const q = m ? 'M' : '', k = m ? 2.5 : 1.5, sw = m ? 3 : 4, c = m ? 8 : 12, w = 60, h = 60, sl = [c + 6, c + 3, w - c - 6, h - c - 3];
    const face = (f, a) => `<path d="${cut(0, 0, w, h, c)}" fill="${f}" ${ink(sw)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${a}"/>`;
    for (const [n, b] of [['Comun', '#3A4256'], ['Rara', '#1F4F73'], ['Mitica', '#58307E']]) panel('Album', 'Vitrina' + n + q, k, w, h, face(mx(b, '#1C1728', .1), mx(b, '#FFFFFF', .18)), sl);
    panel('Album', 'VitrinaOculta' + q, k, w, h, face('#272236', '#353047'), sl);
  }
  add('Album', 'GemaPozo', 3, -18, -18, 36, 38, pg(pts(6, 0, 2.5, 15, -90), '#9A9A9A', ink(3)) + pg(pts(6, 0, 0, 15, -90), '#fff', ink(3)) + pg((() => { const o = pts(6, 0, 0, 15, -90); return [o[4], o[5], o[0], '0,0']; })(), '#fff', 'opacity="0"'));
  add('Album', 'Rombo', 4, -8, -8, 16, 16, pg(pts(4, 0, 0, 6, 0), '#fff', ink(2)));
  add('Album', 'Peana', 2, -64, -14, 128, 30, `<path d="M-62,0 L-52,-10 H52 L62,0 L56,12 H-56 Z" fill="#4A4363" ${ink(3)}/><path d="M-52,-10 H52 L62,0 H-62 Z" fill="#6C6285"/>`);
  add('Album', 'Segmento', 3, -2, -2, 40, 26, `<path d="${cut(0, 0, 36, 22, 5)}" fill="#fff" ${ink(2)}/>`, [6, 6, 34, 18]);
}

// Pedir opinión: el globo con la estrella (Blender: assets/ui/propuestas-opinion/fuente/icono-opinar.py).
add('Opinion', 'ico_opinar', 1, 0, 0, 236, 236, pic(path.join(ROOT, 'assets/ui/propuestas-opinion/iconos/ico_opinar.png'), 236));

// Marcador de la pelea contra un jefe (assets/ui/propuestas-jefe): barra, corazones, avisos y un cristal por golpe.
{ const ICE = '#74DEF4', LIFE = '#35E0CF', JEF = path.join(ROOT, 'assets/ui/propuestas-jefe/iconos'), plain = { plain: 1 };
  for (const m of [0, 1]) {
    const q = m ? 'M' : '', k = m ? 2 : 1.5, r = m ? 5 : 9;
    const [bw, bh, bx] = m ? [344, 58, 60] : [660, 100, 118], [hw, hh] = m ? [122, 44] : [226, 76], [nw, nh] = m ? [150, 42] : [220, 70];
    panel('Jefe', 'JefeBarra' + q, m ? 2 : 1.5, bw, bh, slab(bw, bh, ICE, m, plain) + inset(bx - (m ? 6 : 12), m ? 26 : 47, bw - bx - (m ? 2 : 6), m ? 23 : 37, r, STD));
    panel('Jefe', 'JefeCorazones' + q, k, hw, hh, slab(hw, hh, FULL, m, plain) + inset(m ? 6 : 11, m ? 6 : 10, hw - (m ? 12 : 22), hh - (m ? 13 : 23), r, STD));
    const sl = m ? [18, 15, nw - 18, nh - 16] : [30, 24, nw - 30, nh - 26];
    for (const [n, c, d] of [['JefeAviso', ICE, '#14506B'], ['JefeAlerta', FULL, '#6E2638']])
      panel('Jefe', n + q, k, nw, nh, slab(nw, nh, c, m, plain) + inset(m ? 8 : 14, m ? 7 : 12, nw - (m ? 16 : 28), nh - (m ? 15 : 27), r, d), sl);
    const g = m ? 7.5 : 14, h = m ? 16 : 25, e = g * .3, o = m ? 1 : 2, d = `M${e},0 H${g - e} L${g},${h * .3} V${h * .7} L${g - e},${h} H${e} L0,${h * .7} V${h * .3} Z`;
    add('Jefe', 'JefeVida' + q, 4, -o, -o, g + 2 * o, h + 2 * o, `<path d="${d}" fill="${LIFE}" ${ink(o)}/><path d="M${e},1.5 H${g - e} L${g * .75},${h * .36} H${g * .2} Z" fill="#A8F2EA"/>`);
    add('Jefe', 'JefeVidaNo' + q, 4, -o, -o, g + 2 * o, h + 2 * o, `<path d="${d}" fill="${SH}" ${ink(o)}/>`);
  }
  for (const i of ['brumito', 'brumito_cansado', 'corazon', 'corazon_vacio', 'puno', 'tempano']) add('Jefe', 'ico_' + i, 1, 0, 0, 176, 176, pic(path.join(JEF, `ico_${i}.png`), 176)); }

// Stand de skins: las 13 piezas (fotos de los modelos del juego: assets/ui/propuestas-skins/fuente/recortar.py), vitrinas
// y franjas por estado, y el probador: cabina, haz de luz y tarima. "HexFondo" va en blanco para teñirlo.
{ const SKI = path.join(ROOT, 'assets/ui/propuestas-skins/iconos');
  for (const f of fs.readdirSync(SKI).filter((f) => /^pz_/.test(f)).sort()) { const z = /^pz_Hat/.test(f) ? 236 : 196; add('Skins', f.slice(0, -4), 1, 0, 0, z, z, pic(path.join(SKI, f), z)); }
  for (const m of [0, 1]) {
    const q = m ? 'M' : '', k = m ? 2.5 : 1.5, sw = m ? 3 : 4, c = m ? 8 : 12, w = 60, h = 60, sl = [c + 6, c + 3, w - c - 6, h - c - 3];
    const face = (f, a) => `<path d="${cut(0, 0, w, h, c)}" fill="${f}" ${ink(sw)}/><path d="M${c},0 H${w - c} L${w},${c} L${w - c - 4},${c * .8} H${c + 4} L0,${c} Z" fill="${a}"/>`;
    for (const [n, f, a] of [['Puesta', '#2B4A55', '#3F7079'], ['Tuya', '#4B3D72', '#6A58A0'], ['Venta', '#403359', '#5C4A7E'], ['Falta', '#2D2740', '#3A3350']]) panel('Skins', 'Skin' + n + q, k, w, h, face(f, a), sl);
    panel('Skins', 'Cabina' + q, k, w, h, `<path d="${cut(0, 0, w, h, c)}" fill="#2B2440" ${ink(sw)}/>`, sl);
    const fc = m ? 5 : 8, fw = 40, fh = m ? 24 : 30;
    for (const [n, f] of [['Puesta', '#2C6B6A'], ['Tuya', '#4A4363'], ['Venta', '#6B4A1E'], ['Falta', '#1F1A2C']]) add('Skins', 'Franja' + n + q, m ? 3 : 2, -2, -2, fw + 4, fh + 4, `<path d="${cut(0, 0, fw, fh, fc)}" fill="${f}" ${ink(m ? 2 : 3)}/>`, [fc + 2, fc + 2, fw - fc - 2, fh - fc - 2]);
  }
  add('Skins', 'HexFondo', 1, 0, 0, 104, 92, pg(pts(6, 52, 46, 52, 0), '#fff'));
  add('Skins', 'HazLuz', 1, 0, 0, 100, 160, '<path d="M36,0 H64 L92,160 H8 Z" fill="#B08BFA" opacity=".16"/><path d="M43,0 H57 L74,160 H26 Z" fill="#E9C6FF" opacity=".14"/>');
  add('Skins', 'Tarima', 1.5, -3, -30, 126, 54, `<path d="M0,0 L29,-26 H91 L120,0 L102,18 H18 Z" fill="#4A4363" ${ink(4)}/><path d="M0,0 L29,-26 H91 L120,0 Z" fill="#857AA3"/><path d="M18,9 H102" stroke="#F5C45C" stroke-width="4"/>`, [34, -10 / 3, 86, -8 / 3]);
}

// Potenciadores: los tres dibujos de las ayudas (las tarjetas usan piezas de las otras láminas).
for (const n of ['pico', 'ojo', 'racha']) add('Ayudas', 'pot_' + n, 1, 0, 0, 236, 236, pic(path.join(ROOT, `assets/ui/propuestas-potenciadores/iconos/pot_${n}.png`), 236));
// Fragmentos de reliquias (assets/ui/propuestas-fragmentos): va en esta lámina porque queda sitio.
add('Ayudas', 'ico_fragmento', 1, 0, 0, 236, 236, pic(path.join(ROOT, 'assets/ui/propuestas-fragmentos/iconos/fragmento.png'), 236));
// Eventos en la mina (assets/ui/propuestas-eventos): los tres dibujos del letrero.
for (const n of ['temblor', 'apagon', 'geodas']) add('Ayudas', 'ev_' + n, 1, 0, 0, 196, 196, pic(path.join(ROOT, `assets/ui/propuestas-eventos/iconos/ev_${n}.png`), 196));
// Grieta del temblor: ramas en cuña, negras con brasa por dentro. Va en cada cara del bloque.
{
  const ARM = [[[0, 0], [-.3, -.1], [-.5, -.36], [-.78, -.4], [-1, -.62]], [[0, 0], [.24, -.2], [.5, -.12], [.74, -.36], [1, -.3]], [[0, 0], [.12, .3], [-.06, .55], [.1, .78], [.02, 1]], [[-.3, -.1], [-.55, .12], [-.72, .1], [-1, .36]], [[.5, -.12], [.62, .16], [.86, .26], [1, .5]], [[.24, -.2], [.2, -.55], [.36, -.74], [.3, -1]]];
  const at = (u, v) => num((u + 1) * 128) + ',' + num((v + 1) * 128);
  const wedge = (q, w0, w1) => { const L = [], Q = []; q.forEach(([u, v], i) => { const p0 = q[Math.max(0, i - 1)], p1 = q[Math.min(q.length - 1, i + 1)], dx = p1[0] - p0[0], dy = p1[1] - p0[1], l = Math.hypot(dx, dy) || 1, z = (w0 + (w1 - w0) * i / (q.length - 1)) * (i % 2 ? 1.25 : .8); L.push(at(u - dy / l * z, v + dx / l * z)); Q.unshift(at(u + dy / l * z, v - dx / l * z)); }); return 'M' + L.concat(Q).join(' L') + ' Z'; };
  const arms = (m) => ARM.map((q, i) => wedge(q, (i < 3 ? .13 : .085) * m, .018 * m)).join(' ');
  add('Ayudas', 'ev_grieta', 1, 0, 0, 256, 256, `<defs><radialGradient id="brasa"><stop offset="0" stop-color="#FF9A4A" stop-opacity=".5"/><stop offset="1" stop-color="#FF7A35" stop-opacity="0"/></radialGradient></defs><circle cx="128" cy="128" r="126" fill="url(#brasa)"/><path d="${arms(1.35)}" fill="#1A1326" stroke="#1A1326" stroke-width="3" stroke-linejoin="round"/><path d="${arms(.62)}" fill="#FF8A3D"/><path d="${arms(.26)}" fill="#FFE9A0"/>`);
}

// Celebración de un rescate (assets/ui/propuestas-rescate): rótulo, suelo del escenario con sus cristales, madriguera,
// rayos, estrellas y la cola del globo. Rayos, triángulo y óvalo van en blanco para teñirlos.
// El escenario sale en dos versiones: tierra (topo) y hielo (Mini Brumito, en su propia lámina).
{ const hx = (h) => [1, 3, 5].map((i) => parseInt(h.substr(i, 2), 16)), mx = (a, b, t) => '#' + hx(a).map((v, i) => Math.round(v * (1 - t) + hx(b)[i] * t).toString(16).padStart(2, '0')).join('');
  const G = '#F5C45C';
  panel('Rescate', 'Rotulo', 1, 900, 124, slab(900, 124, G, 0));
  panel('Rescate', 'RotuloM', 2, 404, 52, slab(404, 52, G, 1));
  for (const [sheet, name, rock, heap, hole, gems] of [['Rescate', '', '#A9704A', '#A9704A', '#3B2230', [G, '#FF9A57', '#B08BFA', G]], ['RescateHielo', 'Hielo', '#7CC4E0', '#D3ECF7', '#1F3F63', ['#51D4CB', '#E4F7FF', '#B08BFA', '#51D4CB']]]) {
  const lite = mx(rock, '#FFFFFF', name ? .5 : .24), dark = mx(rock, '#1C1728', .18), hl = mx(heap, '#FFFFFF', name ? .75 : .24), hh = mx(heap, '#FFFFFF', name ? .35 : .12), hd = mx(heap, name ? '#4E8FC0' : '#1C1728', name ? .35 : .18);
  for (const m of [0, 1]) {
    const w = m ? 286 : 760, h = m ? 244 : 354, r = m ? 14 : 27, q = m ? .62 : 1, gy = h * .8, top = m ? 130 : 194, id = 'suelo' + name + m, X = (f) => num(w * f), Y = (d) => num(gy + d * q);
    add(sheet, 'Escena' + name + (m ? 'M' : ''), m ? 2 : 1.1, 0, top, w, h - top, `<clipPath id="${id}"><path d="M0,0 H${w} V${h - r} A${r},${r} 0 0 1 ${w - r},${h} H${r} A${r},${r} 0 0 1 0,${h - r} Z"/></clipPath><g clip-path="url(#${id})">`
      + shard(w * .07, gy + 10 * q, 26 * q, 74 * q, -14, gems[0]) + shard(w * .115, gy + 14 * q, 20 * q, 48 * q, 16, gems[1]) + shard(w * .93, gy + 12 * q, 28 * q, 84 * q, 12, gems[2]) + shard(w * .885, gy + 14 * q, 20 * q, 50 * q, -14, gems[3])
      + `<path d="M-9,${h + 9} V${Y(20)} L0,${Y(18)} L${X(.16)},${Y(0)} L${X(.5)},${Y(-10)} L${X(.84)},${Y(2)} L${w},${Y(14)} L${w + 9},${Y(16)} V${h + 9} Z" fill="${rock}" ${ink(m ? 2.5 : 4)}/><path d="M0,${Y(20)} L${X(.16)},${Y(2)} L${X(.5)},${Y(-8)} L${X(.84)},${Y(4)} L${w},${Y(16)} L${X(.8)},${Y(24)} L${X(.46)},${Y(16)} L${X(.14)},${Y(28)} Z" fill="${lite}"/><path d="M${X(.8)},${Y(24)} L${w},${Y(16)} V${h} H${X(.7)} Z" fill="${dark}"/></g>`);
  }
  add(sheet, 'Madriguera' + name, 1.2, -150, -38, 300, 76, `<ellipse rx="145" ry="33" fill="${hole}" ${ink(4)}/>`);
  add(sheet, 'Monton' + name, 1.2, -160, -24, 320, 80, `<path d="M-154,6 L-120,-14 L-84,6 L-30,15 L32,15 L86,5 L122,-13 L154,7 L132,36 L62,48 L-52,50 L-130,38 Z" fill="${heap}" ${ink(4)}/>` + pg('-152,7 -120,-12 -84,8 -104,24', hl) + pg('-84,8 -30,17 -46,30 -104,24', hh) + pg('32,17 86,7 98,24 40,30', hl) + pg('86,7 122,-11 152,8 98,24', hh) + pg('98,24 152,8 131,35 62,46', hd));
  }
  { let t = ''; for (let i = 0; i < 14; i++) { const a = i * Math.PI / 7, b = Math.PI / 28, r = 100; t += pg(`0,0 ${num(r * Math.cos(a - b))},${num(r * Math.sin(a - b))} ${num(r * Math.cos(a + b))},${num(r * Math.sin(a + b))}`, 'url(#luzRescate)'); }
    add('Rescate', 'Destellos', 1.7, -100, -100, 200, 200, `<radialGradient id="luzRescate" gradientUnits="userSpaceOnUse" cx="0" cy="0" r="100"><stop offset=".3" stop-color="#fff"/><stop offset=".94" stop-color="#fff" stop-opacity="0"/></radialGradient><filter id="suave" x="-10%" y="-10%" width="120%" height="120%"><feGaussianBlur stdDeviation=".9"/></filter><g filter="url(#suave)">${t}</g>`); }
  for (const [n, c] of [['Estrella', G], ['EstrellaClara', '#FFF5E3']]) {
    const r = 42, p = [0, 1, 2, 3, 4, 5, 6, 7].map((i) => { const z = i % 2 ? r * .36 : r, a = i * Math.PI / 4; return num(z * Math.sin(a)) + ',' + num(-z * Math.cos(a)); });
    add('Rescate', n, 1.6, -50, -50, 100, 100, pg(p, c, ink(4)) + pg(`0,${-r * .8} ${num(r * .2)},${num(-r * .2)} 0,0 ${num(-r * .2)},${num(-r * .2)}`, '#fff', 'opacity=".75"'));
  }
  add('Rescate', 'Triangulo', 2, -12, -12, 24, 24, pg('-11,9 0,-11 11,9', '#fff'));
  add('Rescate', 'Ovalo', 1.6, -50, -50, 100, 100, '<circle r="49" fill="#fff"/>');
  add('Rescate', 'Cola', 2.4, -36, -22, 48, 44, `<path d="M10,-16 H3 L-31,12 L3,16 H10 Z" fill="#fff"/><path d="M3,-16 L-31,12 L3,16" fill="none" ${ink(5)}/>`);
}

// Botón "Vender" del pozo (assets/ui/propuestas-venta): brillo de mochila llena y la tecla que lo activa. El botón usa las caras de Mejoras.
for (const m of [0, 1]) {
  const [w, h, c] = m ? [60, 40, 8] : [90, 50, 12], o = 16, e = (n) => 12 + n / 2;
  add('Venta', 'Brillo' + (m ? 'M' : ''), 2, -o, -o, w + 2 * o, h + 2 * o, [[13, .16], [9, .28], [5, .6]].map(([n, a]) => `<path d="${cut(-n, -n, w + 2 * n, h + 2 * n, e(n))}" fill="#FFE08A" opacity="${a}"/>`).join(''), [c + 6, c + 5, w - c - 6, h - c - 5]);
}
const tecla = (t) => `<rect width="26" height="26" rx="6" fill="#FFF5E3" ${ink(3)}/>${t}`;
add('Venta', 'TeclaV', 3, -2, -2, 30, 30, tecla(`<text x="13" y="19" font-family="Fredoka One" font-size="17" fill="${I}" text-anchor="middle">V</text>`));
add('Venta', 'TeclaCruz', 3, -2, -2, 30, 30, tecla(`<path d="M10,5 h6 v5 h5 v6 h-5 v5 h-6 v-5 h-5 v-6 h5 Z" fill="#8F86A3"/><path d="M10,10 V5 h6 v5 Z" fill="${I}"/>`));

// ---------- acomodo por filas y captura ----------
const browser = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((f) => fs.existsSync(f));
const font = path.join(SRC, 'fuente/FredokaOne-Regular.ttf'), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'veta-'));
let lua = '--!strict\n-- Generado por tools/hud-veta-atlas.js: no editar a mano.\n-- rect: recorte en la lámina (px). box: zona que ocupa en medidas de diseño (x, y, ancho, alto). slice: centro estirable.\n\nexport type Sprite = { sheet: string, rect: Rect, box: Rect, slice: Rect?, scale: number }\n\nreturn {\n';
for (const [name, list] of Object.entries(sheets)) {
  const G = 4, MAX = 1024; let svg = '';
  for (const s of list) { s.W = Math.ceil(s.w * s.k); s.H = Math.ceil(s.h * s.k); }
  // Huecos libres (MaxRects): cada pieza va al hueco donde menos sobra.
  let free = [[G, G, MAX - G, MAX - G]], top = 0;
  for (const s of [...list].sort((a, b) => Math.max(b.H, b.W) - Math.max(a.H, a.W))) {
    const w = s.W + G, h = s.H + G, fit = free.filter((r) => r[2] - r[0] >= w && r[3] - r[1] >= h).sort((p, q) => Math.min(p[2] - p[0] - w, p[3] - p[1] - h) - Math.min(q[2] - q[0] - w, q[3] - q[1] - h))[0];
    if (!fit) throw new Error(`No cabe ${s.n} en ${name}`);
    const [X, Y] = fit, X2 = X + w, Y2 = Y + h; s.X = X; s.Y = Y; top = Math.max(top, Y2);
    const next = [];
    for (const r of free) {
      if (X >= r[2] || X2 <= r[0] || Y >= r[3] || Y2 <= r[1]) { next.push(r); continue; }
      if (X > r[0]) next.push([r[0], r[1], X, r[3]]);
      if (X2 < r[2]) next.push([X2, r[1], r[2], r[3]]);
      if (Y > r[1]) next.push([r[0], r[1], r[2], Y]);
      if (Y2 < r[3]) next.push([r[0], Y2, r[2], r[3]]);
    }
    free = next.filter((r, i) => !next.some((q, j) => i !== j && q[0] <= r[0] && q[1] <= r[1] && q[2] >= r[2] && q[3] >= r[3] && (j < i || q.join() !== r.join())));
  }
  for (const s of list) svg += `<svg x="${s.X}" y="${s.Y}" width="${s.W}" height="${s.H}" viewBox="${s.x} ${s.y} ${s.W / s.k} ${s.H / s.k}" overflow="hidden">${s.svg}</svg>`;
  const only = process.argv.slice(2), skip = only.length > 0 && !only.includes(name);
  const html = path.join(tmp, name + '.html'), shot = path.join(OUT, `Veta_${name}.png`);
  if (!skip) fs.rmSync(shot, { force: true });
  fs.writeFileSync(html, `<meta charset="utf-8"><style>@font-face{font-family:"Fredoka One";src:url(${fs.existsSync(font) ? 'data:font/ttf;base64,' + fs.readFileSync(font).toString('base64') : ''})}html,body{margin:0;background:transparent}</style><svg xmlns="http://www.w3.org/2000/svg" width="${MAX}" height="${MAX}" style="display:block">${svg}</svg>`);
  if (!skip) execFileSync(browser, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--default-background-color=00000000', `--user-data-dir=${tmp}/perfil-${name}`, '--force-device-scale-factor=1', `--window-size=${MAX},${MAX}`, `--screenshot=${shot}`, 'file:///' + html.replace(/\\/g, '/')], { stdio: 'ignore' });
  for (let t = Date.now(); !fs.existsSync(shot) && Date.now() - t < 20000;) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 200);
  for (const s of list) lua += `\t${s.n} = { sheet = "${name}", rect = Rect.new(${s.X}, ${s.Y}, ${s.X + s.W}, ${s.Y + s.H}), box = Rect.new(${num(s.x)}, ${num(s.y)}, ${num(s.x + s.W / s.k)}, ${num(s.y + s.H / s.k)}), slice = ${s.slice ? `Rect.new(${s.slice.map((v, i) => num((v - (i % 2 ? s.y : s.x)) * s.k)).join(', ')})` : 'nil'}, scale = ${s.k} },\n`;
  console.log(name, list.length, 'piezas, alto usado', top);
}
fs.writeFileSync(path.join(ROOT, 'src/client/VetaSprites.luau'), lua + '} :: { [string]: Sprite }\n');
