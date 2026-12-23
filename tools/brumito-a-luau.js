// Pasa tools/brumito-anims.json (los movimientos hechos en Blender) a src/shared/BrumitoClips.luau.
//   node tools/brumito-a-luau.js
const fs = require("fs"), path = require("path");
const root = path.join(__dirname, "..");
const clips = JSON.parse(fs.readFileSync(path.join(root, "tools/brumito-anims.json"), "utf8"));
delete clips._;
// mismo ajuste que blender-brumito-v2.py: con el puño más grande saluda un poco más lejos de la mejilla
for (const [, pose] of clips.Vencido.k) if (pose.BD && pose.BD[0] === -150) pose.BD = [-150, pose.BD[1] + 7, 0];
const six = (v) => [0, 1, 2, 3, 4, 5].map((i) => (v || [])[i] || 0);
const three = (v) => six(v).slice(0, 3);
// canales: R(6) T(6) C(3) BD(3) BI(3) MD(3) MI(3) E(1) = 28
const flat = (p) => [...six(p.R), ...six(p.T), ...three(p.C), ...three(p.BD || p.B), ...three(p.BI || p.B), ...three(p.MD || p.M), ...three(p.MI || p.M), p.E || 0];
let out = "--!strict\n-- GENERADO por tools/brumito-a-luau.js a partir de tools/brumito-anims.json: no editar a mano.\n"
  + "-- Cada clave: segundo y 28 canales (grados y studs, ejes de Blender); los lee BrumitoRig.\n\n"
  + "export type Key = { t: number, pose: { number } }\nexport type Clip = { loop: boolean, hit: number?, faces: { { t: number, face: string } }, keys: { Key } }\n\n"
  + "local BrumitoClips: { [string]: Clip } = {\n";
for (const [name, c] of Object.entries(clips)) {
  out += `\t${name} = {\n\t\tloop = ${!!c.loop},\n` + (c.golpe ? `\t\thit = ${c.golpe},\n` : "");
  out += `\t\tfaces = { ${c.cara.map(([t, f]) => `{ t = ${t}, face = "${f}" }`).join(", ")} },\n\t\tkeys = {\n`;
  for (const [t, p] of c.k) out += `\t\t\t{ t = ${t}, pose = { ${flat(p).join(", ")} } },\n`;
  out += "\t\t},\n\t},\n";
}
out += "}\n\nreturn BrumitoClips\n";
fs.writeFileSync(path.join(root, "src/shared/BrumitoClips.luau"), out);
