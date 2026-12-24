// node build.js [carpeta]: arma el menú del Álbum con fragmentos (parte del menú aprobado en propuestas-album),
// escribe los SVG para Figma en ../svg y, si se da una carpeta, saca las capturas (en paralelo).
const fs = require('fs'), p = require('path'), { execFile } = require('child_process'), dir = (d) => p.join(__dirname, d);
let src = fs.readFileSync(dir('../../propuestas-album/fuente/menu.js'), 'utf8');
const put = (a, b) => { if (src.split(a).length !== 2) throw Error('no encuentro: ' + a.slice(0, 70)); src = src.replace(a, () => b); };
src = src.replace(/require\('\.\.\/\.\.\//g, `require('${dir('../..').replace(/\\/g, '/')}/`);
put("fresh: '', scroll: 0", "fresh: '', scroll: 0, prest: 1, frag: { 2: 14, 3: 8 }");
// Costos y piezas nuevas: botón "Armar", barra de avance y contador del pozo.
put('  // ---------- piezas ----------', `  const COST = { Comun: 5, Rara: 12, Mitica: 20 };
  const arma = (s, p, i, x, y, w, h, m) => {
    const r = relic(p, i), need = COST[r.rarity], have = s.frag[p] || 0, id = 'armar-' + i, z = m ? 16 : 24, q = m ? 26 : 38;
    if (r.rarity === 'Mitica' && s.prest < 1) return btn(id, x, y, w, h, 'off', [['', 1]], s, m).replace('</g></g>', lock(m ? 18 : 24, h / 2, m ? .7 : 1) + tx('Pide 1 prestigio', w / 2 + (m ? 11 : 14), h / 2, m ? 13.5 : 18, MUT) + '</g></g>');
    if (have >= need) { const a = m ? 52 : 80, b = String(need).length * z * .57, t = a + q + b + 4, x0 = (w - t) / 2; return btn(id, x, y, w, h, 'gold', [['', 1]], s, m).replace('</g></g>', tx('Armar', x0 + a / 2, h / 2, z, I) + img('fragmento', x0 + a + 2, h / 2 - q / 2, q, 'fragmento') + tx(need, x0 + a + q + 4 + b / 2, h / 2, z, I) + '</g></g>'); }
    const bh = m ? 18 : 26, by = y + (h - bh) / 2 + (m ? 2 : 3), c = 5, f = Math.max(2 * c + 2, w * have / need);
    return '<g id="avance-' + i + '" transform="translate(' + x + ',' + n1(by) + ')"><path d="' + cut(0, 0, w, bh, c) + '" fill="' + SH + '" ' + ink(m ? 2.5 : 3) + '/>' + (have ? '<path d="' + cut(0, 0, f, bh, c) + '" fill="' + lt(accent(p), .05) + '"/><path d="M' + c + ',2 H' + n1(f - c) + '" stroke="' + lt(accent(p), .5) + '" stroke-width="' + (m ? 2.5 : 4) + '" opacity=".7"/>' : '') + '<path d="' + cut(0, 0, w, bh, c) + '" fill="none" ' + ink(m ? 2.5 : 3) + '/>' + img('fragmento', m ? -8 : -14, bh / 2 - (m ? 16 : 24), m ? 32 : 48, 'fragmento') + '<g style="paint-order:stroke" stroke="' + I + '" stroke-width="' + (m ? 3 : 4) + '">' + tx(have + ' / ' + need, w / 2 + (m ? 6 : 10), bh / 2, m ? 13 : 17, CREAM) + '</g></g>';
  };
  const count = (s, p, m) => { const n = s.frag[p] || 0, w = m ? 58 : 92, h = m ? 24 : 38; return '<path d="' + cut(0, 0, w, h, m ? 5 : 8) + '" fill="' + STD + '" ' + ink(m ? 2.5 : 3) + '/>' + img('fragmento', m ? -7 : -12, h / 2 - (m ? 17 : 27), m ? 34 : 54, 'fragmento') + tx(n, w / 2 + (m ? 11 : 17), h / 2, m ? 15 : 22, GOLD); };
  // ---------- piezas ----------`);
// Vitrina que falta: dice su rareza y lleva el botón o la barra.
put("got ? R[0] : '???', m ? 13 : 16, m, got ? R[1] : LOCK)", "R[0], m ? 13 : 16, m, got ? R[1] : dk(R[1], .18))");
put("const nm = got ? wrap(r.name, 17) : ['Sin descubrir'], ny = 252;", "const nm = got ? wrap(r.name, 17) : ['Sin descubrir'], ny = got ? 252 : 250;");
put("lines(['Sigue picando en el', pitName(p) + ' para encontrarla'], ax, 292, 14, '#8C84A0', 'middle', 1.25)", "arma(s, p, i, 20, 270, w - 40, 46, 0)");
put("t += lines(nm, ax, h - (nm.length > 1 ? 32 : 18), z, got ? CREAM : LOCK, 'middle', 1.1);", "t += got ? lines(nm, ax, h - (nm.length > 1 ? 32 : 18), z, CREAM, 'middle', 1.1) : arma(s, p, i, 12, h - (v ? 45 : 41), w - 24, v ? 34 : 31, 1);");
// Cabecera: fragmentos del pozo mientras falte alguna reliquia.
put("const prog = p === LEG ? `${n} / 40` : `${n} / 4 halladas`;", "const chipOn = p !== LEG && !done(s, p), prog = p === LEG ? `${n} / 40` : form === 'vertical' ? `${n} / 4` : `${n} / 4 halladas`, cx = w - (m ? (form === 'vertical' ? 112 : 192) : 262);");
put("done(s, p) ? AQUA : CREAM, 'end') };", "done(s, p) ? AQUA : CREAM, 'end') + (chipOn ? `<g id=\"fragmentos-del-pozo\" transform=\"translate(${cx},${h / 2 - (m ? 12 : 19)})\">${count(s, p, m)}</g>` : '') };");
put("[p === LEG ? 'Reúne las 40 del subsuelo' : 'Encuentra las 4 de este pozo'", "[p === LEG ? 'Reúne las 40 del subsuelo' : 'Encuéntralas o ármalas'");
put('const api = {', 'const api = { count, arma, H, kit: H.kit, U,');
const mod = { exports: {} }; new Function('module', 'require', src)(mod, require); const J = mod.exports, S = J.state;

// La mina: el "+1 fragmento" sobre el bloque y el aviso cuando ya alcanza.
const { tx, img, ink, n1, I, CREAM } = J.kit, H = J.H;
function mina(dev, fase) {
  const m = dev !== 'pc', [W, HH] = m ? [844, 390] : [1920, 1080], k = m ? .5 : 1;
  const st = H.state({ place: 'mina', pit: 3, layer: 14, money: 9400000, crystals: 12, used: 31, cap: 85, hp: 21000, hpMax: 38000, notice: fase === 2 ? { text: 'Ya puedes armar una reliquia', type: 'ok' } : null });
  if (fase === 2) st.badge = { daily: false, album: true };
  const flo = (t, x, y, z, c) => `<g style="paint-order:stroke" stroke="${I}" stroke-width="${z * .22}" stroke-linejoin="round">${tx(t, x, y, z, c, 'start')}</g>`;
  const X = m ? 470 : 1130, Y = m ? 214 : 560;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${HH}" viewBox="0 0 ${W} ${HH}"><image id="escena-del-juego" href="@@esc_mina@@" width="${W}" height="${HH}" preserveAspectRatio="xMidYMid slice"/><g id="HUD">${H.layout('B', dev, st).map((i) => `<g transform="translate(${n1(i.x)},${n1(i.y)}) scale(${i.k})">${i.id === 'notice' ? i.svg.replace(/@@ico_backpack@@/g, '@@fragmento@@') : i.svg}</g>`).join('')}</g><g id="Flotantes">${flo('+1 Oro', X, Y, 40 * k + (m ? 4 : 0), '#F5D77A')}${img('fragmento', X - 6 * k, Y - 92 * k, 54 * k, 'fragmento')}${flo('+1 fragmento', X + 52 * k, Y - 64 * k, 32 * k + (m ? 3 : 0), CREAM)}</g></svg>`;
}
const F2 = { tab: 2, owned: ['P01_1', 'P01_2', 'P01_3', 'P01_4', 'P02_1', 'P02_2', 'P03_1'], unseen: [] };
const shots = [
  ['1-PC-Se-puede-armar', J.screenSvg('pc', S(F2)), 1],
  ['2-PC-Recien-armada', J.screenSvg('pc', S({ ...F2, owned: [...F2.owned, 'P02_3'], frag: { 2: 2 }, fresh: 'P02_3' })), 1],
  ['3-PC-Pozo-1-sin-prestigio', J.screenSvg('pc', S({ tab: 1, owned: ['P01_1'], frag: { 1: 7 }, prest: 0, equipped: 0, unseen: [] })), 1],
  ['4-Consola-foco', J.screenSvg('consola', S({ ...F2, focus: 'armar-3' })), 1],
  ['5-Telefono-acostado', J.screenSvg('movil', S(F2)), 2],
  ['6-Telefono-de-pie', J.screenSvg('vertical', S(F2)), 1.6],
  ['7-Mina-PC', mina('pc', 2), 1],
  ['8-Mina-telefono', mina('movil', 1), 2],
];
const R = require('../../propuestas-album/fuente/res.js'), M = { ...R.M };
for (const k of Object.keys(R.M)) if (k.startsWith('min_')) M[k.slice(4)] = R.M[k];
for (const f of fs.readdirSync(dir('../iconos'))) M[f.replace(/\.\w+$/, '')] = `data:image/${/jpg$/.test(f) ? 'jpeg' : 'png'};base64,` + fs.readFileSync(dir('../iconos/' + f)).toString('base64');
const fill = (s) => s.replace(/@@(\w+)@@/g, (_, k) => { if (!M[k]) throw Error('falta ' + k); return M[k]; });
const E = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((f) => fs.existsSync(f)), out = process.argv[2];
const only = process.argv.slice(3);
for (const [n, svg, k] of shots) {
  const full = fill(svg); fs.writeFileSync(dir('../svg/' + n + '.svg'), full);
  if (!out || (only.length && !only.some((o) => n.startsWith(o)))) continue;
  const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/); fs.writeFileSync(`${out}/${n}.html`, `<meta charset="utf-8"><style>${R.font}body{margin:0;background:#231E31}</style>${full}`);
  execFile(E, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--user-data-dir=${out}/prof-${n}`, `--force-device-scale-factor=${k}`, `--window-size=${Math.max(+w, 600)},${h}`, `--screenshot=${out}/${n}.png`, `file:///${out}/${n}.html`], { timeout: 40000 }, (e) => console.log(n, e ? 'falló: ' + e.message.slice(0, 200) : 'ok'));
}
