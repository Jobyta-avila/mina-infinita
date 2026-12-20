// Imágenes y letra: las del HUD, las de Mejoras, las de Prestigio y las de este menú (monumentos y minerales).
const fs=require('fs'),p=require('path'),R=require('../../propuestas-mejoras/fuente/res.js'),D=p.join(__dirname,'../iconos'),M={...R.M};
for(const f of fs.readdirSync(D))if(/\.png$/.test(f))M[f.slice(0,-4)]='data:image/png;base64,'+fs.readFileSync(p.join(D,f)).toString('base64');
module.exports={M,font:R.font,fill:s=>s.replace(/@@(\w+)@@/g,(_,k)=>{if(!M[k])throw Error('falta '+k);return M[k]})};
