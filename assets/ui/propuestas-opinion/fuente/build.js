// node build.js [carpeta]: escribe los SVG para Figma en ../svg y, si se da una carpeta, sus capturas PNG.
const fs = require('fs'), p = require('path'), { execFile } = require('child_process'), J = require('./menu.js'), R = require('../../propuestas-taller/fuente/res.js');
const png = (f) => 'data:image/png;base64,' + fs.readFileSync(f).toString('base64');
const M = { ...R.M, ico_opinar: png(p.join(__dirname, '../iconos/ico_opinar.png')) }, fill = (s) => s.replace(/@@(\w+)@@/g, (_, k) => { if (!M[k]) throw Error('falta ' + k); return M[k]; });
const E = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((f) => fs.existsSync(f)), out = process.argv[2];
for (const [n, svg, k] of [['1-PC', J.screenSvg('pc', {}), 1], ['2-Telefono-acostado', J.screenSvg('movil', {}), 2], ['3-Telefono-de-pie', J.screenSvg('vertical', {}), 1.5], ['4-Componentes', J.partsSvg(), 1]]) {
  const full = fill(svg); fs.writeFileSync(p.join(__dirname, '../svg', n + '.svg'), full); console.log(n, Math.round(full.length / 1024) + ' KB');
  if (!out) continue;
  const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/); fs.writeFileSync(`${out}/${n}.html`, `<meta charset="utf-8"><style>${R.font}body{margin:0}</style>${full}`);
  execFile(E, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--user-data-dir=${out}/prof-${n}`, `--force-device-scale-factor=${k}`, `--window-size=${Math.max(+w, 600)},${h}`, `--screenshot=${out}/${n}.png`, `file:///${out}/${n}.html`], { timeout: 40000 }, (e) => console.log(n, e ? 'captura: ' + e.message.slice(0, 200) : 'captura ok'));
}
