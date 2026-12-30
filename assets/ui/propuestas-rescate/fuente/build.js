// node build.js <carpeta temporal> [lámina]: escribe los SVG para Figma en ../svg y sus capturas en ../capturas.
const fs = require('fs'), p = require('path'), { execFile } = require('child_process'), J = require('./rescate.js'), R = require('../../propuestas-taller/fuente/res.js'), dir = (d) => p.join(__dirname, d), M = { ...R.M };
for (const f of fs.readdirSync(dir('../iconos'))) M[f.replace(/\.\w+$/, '')] = 'data:image/png;base64,' + fs.readFileSync(dir('../iconos/' + f)).toString('base64');
for (const k of Object.keys(R.M)) if (k.startsWith('min_')) M[k.slice(4)] = R.M[k];
const fill = (s) => s.replace(/@@(\w+)@@/g, (_, k) => { if (!M[k]) throw Error('falta ' + k); return M[k]; });
const E = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((f) => fs.existsSync(f)), out = process.argv[2], only = process.argv[3];
const L = [['1-PC', () => J.screenSvg('pc', 3.45, { still: 1 }), 1], ['2-Telefono-acostado', () => J.screenSvg('movil', 3.45, { still: 1 }), 2], ['3-Tableta', () => J.screenSvg('tablet', 3.45, { still: 1, worn: false }), 1]];
if (fs.existsSync(dir('laminas.js'))) L.push(...require('./laminas.js'));
for (const [n, make, k] of L) {
  if (only && !n.startsWith(only)) continue;
  const svg = make(), full = fill(svg); fs.writeFileSync(dir('../svg/' + n + '.svg'), full); console.log(n, Math.round(full.length / 1024) + ' KB');
  const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/); fs.writeFileSync(`${out}/${n}.html`, `<meta charset="utf-8"><style>${R.font}body{margin:0;background:#231E31}</style>${full}`);
  execFile(E, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--user-data-dir=${out}/prof-${n}`, `--force-device-scale-factor=${k}`, `--window-size=${Math.max(+w, 600)},${h}`, `--screenshot=${dir('../capturas/' + n + '.png')}`, `file:///${out}/${n}.html`], { timeout: 40000 }, (e) => console.log(n, e ? 'captura: ' + e.message.slice(0, 200) : 'captura ok'));
}
