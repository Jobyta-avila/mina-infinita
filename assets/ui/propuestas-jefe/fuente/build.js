// node build.js [carpeta]: escribe los SVG para Figma en ../svg y, si se da una carpeta, sus capturas PNG.
const fs = require('fs'), p = require('path'), { execFile } = require('child_process'), J = require('./menu.js'), R = require('../../propuestas-taller/fuente/res.js');
const M = { ...R.M }, b = (f, t) => `data:image/${t};base64,` + fs.readFileSync(f).toString('base64'), dir = (d) => p.join(__dirname, d);
M.ico_opinar = b(dir('../../propuestas-opinion/iconos/ico_opinar.png'), 'png');
for (const f of fs.readdirSync(dir('../iconos'))) M[f.replace(/\.\w+$/, '')] = b(dir('../iconos/' + f), /jpg$/.test(f) ? 'jpeg' : 'png');
const fill = (s) => s.replace(/@@(\w+)@@/g, (_, k) => { if (!M[k]) throw Error('falta ' + k); return M[k]; });
const E = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find((f) => fs.existsSync(f)), out = process.argv[2];
for (const [n, svg, k] of [['1-PC-Ataque', J.screenSvg('pc', J.S.ataque), 1], ['2-PC-Cansado', J.screenSvg('pc', J.S.trepar), 1], ['3-PC-Golpe', J.screenSvg('pc', J.S.golpe), 1], ['4-Telefono-acostado', J.screenSvg('movil', J.S.ataque), 2], ['5-Telefono-de-pie', J.screenSvg('vertical', J.S.calma), 1.5], ['6-Componentes', J.partsSvg(), 1]]) {
  const full = fill(svg); fs.writeFileSync(dir('../svg/' + n + '.svg'), full); console.log(n, Math.round(full.length / 1024) + ' KB');
  if (!out) continue;
  const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/); fs.writeFileSync(`${out}/${n}.html`, `<meta charset="utf-8"><style>${R.font}body{margin:0}</style>${full}`);
  execFile(E, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--user-data-dir=${out}/prof-${n}`, `--force-device-scale-factor=${k}`, `--window-size=${Math.max(+w, 600)},${h}`, `--screenshot=${out}/${n}.png`, `file:///${out}/${n}.html`], { timeout: 40000 }, (e) => console.log(n, e ? 'captura: ' + e.message.slice(0, 200) : 'captura ok'));
}
