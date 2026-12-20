const fs=require('fs'),H=require('./lib.js');const M={};
const b=(f,t)=>`data:image/${t};base64,`+fs.readFileSync(f).toString('base64');
for(const i of['album','backpack','crystal','daily','lantern','money','music','pick','portal'])M['ico_'+i]=b(`out/ico_${i}.png`,'png');
for(const p of H.PITS)for(const o of p[2])M[o[1]]=b(`min/${o[1]}.png`,'png');
M.esc_spawn=b('out/esc_spawn.jpg','jpeg');M.esc_mina=b('out/esc_mina.jpg','jpeg');
module.exports={M,fill:s=>s.replace(/@@(\w+)@@/g,(_,k)=>{if(!M[k])throw k;return M[k]}),font:`@font-face{font-family:"Fredoka One";src:url(data:font/ttf;base64,${fs.readFileSync('FredokaOne-Regular.ttf').toString('base64')})}`};
