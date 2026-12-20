// Imágenes y letra: las del Taller (HUD, Mejoras, minerales) y las de este menú (reliquias y siluetas hechas en Blender).
const fs=require('fs'),p=require('path'),R=require('../../propuestas-taller/fuente/res.js'),D=p.join(__dirname,'../iconos'),M={...R.M};
for(const f of fs.readdirSync(D))if(/\.png$/.test(f))M[f.slice(0,-4)]='data:image/png;base64,'+fs.readFileSync(p.join(D,f)).toString('base64');
module.exports={M,font:R.font,fill:s=>s.replace(/@@(\w+)@@/g,(_,k)=>{if(!M[k])throw Error('falta '+k);return M[k]})};
