// Recorrido a mano del Pozo 6 (Templo Esmeralda): mismas reglas que ParkourGen.validate
//   node tools/curso-templo.js   (desde la carpeta juego) escribe assets/models/Templo_Curso.json
const P={WalkSpeed:16,JumpHeight:7.2,Gravity:196.2,SafeRatio:0.85,StartDrop:16,Headroom:13,EndSize:24,HalfWidthX:45};
const reach=r=>{if(r>P.JumpHeight)return 0;const g=P.Gravity,v=Math.sqrt(2*g*P.JumpHeight);return P.WalkSpeed*(v+Math.sqrt(v*v-2*g*r))/g};
const edge=(ax,az,ah,bx,bz,bh)=>{const dx=Math.max(0,Math.abs(ax-bx)-(ah+bh)),dz=Math.max(0,Math.abs(az-bz)-(ah+bh));return Math.hypot(dx,dz)};
const gap=(a,b,worst)=>{let best=worst?-1e9:1e9;for(let i=0;i<=8;i++){const fa=-1+2*i/8;for(let j=0;j<=8;j++){const fb=-1+2*j/8;const g=edge(a.x+a.ax*fa,a.z+a.az*fa,a.size/2,b.x+b.ax*fb,b.z+b.az*fb,b.size/2);best=worst?Math.max(best,g):Math.min(best,g)}}return best};
const r2=n=>Math.round(n*100)/100;
// [tamaño, subida, fracción del alcance seguro, dirección x, dirección z, ax, az, periodo, tramo]
const plan=[
 [6,.5,.62,-.25,1,0,0,0,"bloque"],
 [5.5,1,.66,.85,1,0,0,0,"bloque"],
 [5.5,1.5,.68,.9,.75,0,0,0,"pilar"],
 [5,1.5,.7,-.35,1,0,0,0,"pilar"],
 [5,-1.5,.72,-1,.45,0,0,0,"pilar"],
 [6.5,1.5,.7,-.5,1,0,0,0,"jade"],
 [5,1.5,.74,-1,.55,0,0,0,"pilar"],
 [4.75,-1,.74,.15,1,2,0,4.4,"columpio"],
 [4.75,1.5,.74,.1,1,2,0,3.8,"columpio"],
 [5,1,.72,-.9,1,0,0,0,"pilar"],
 [6,1,.74,-.2,1,0,0,0,"jade"],
 [4.75,1.5,.76,1,.7,0,0,0,"pilar"],
 [4.5,-1.5,.76,.7,1,0,0,0,"pilar"],
 [4.5,2,.76,-.5,1,0,0,0,"pilar"],
];
const FIN={rise:2,frac:.72,dx:-.6,dz:1};
const boxes=[{x:0,y:-16,z:0,size:24,ax:0,az:0,t:'inicio'}];
function place(a,b,dx,dz,target){const n=Math.hypot(dx,dz);dx/=n;dz/=n;let lo=0,hi=200;for(let k=0;k<50;k++){const m=(lo+hi)/2;b.x=a.x+dx*m;b.z=a.z+dz*m;if(gap(a,b,true)<target)lo=m;else hi=m}b.x=a.x+dx*lo;b.z=a.z+dz*lo}
let fr=[];
for(const [size,rise,frac,dx,dz,ax,az,per,t] of plan){const a=boxes[boxes.length-1];const y=a.y+rise;const b={size,y,ax,az,per,t};const tgt=frac*P.SafeRatio*reach(y-a.y);place(a,b,dx,dz,tgt);b.x=r2(b.x);b.z=r2(b.z);b.y=r2(b.y);fr.push([frac]);boxes.push(b)}
{const a=boxes[boxes.length-1];const b={size:24,y:a.y+FIN.rise,ax:0,az:0,t:'meta'};place(a,b,FIN.dx,FIN.dz,FIN.frac*P.SafeRatio*reach(FIN.rise));b.x=r2(b.x);b.z=r2(b.z);boxes.push(b)}
const errs=[];
for(let i=0;i<boxes.length-1;i++){const a=boxes[i],b=boxes[i+1],rise=b.y-a.y;
 if(rise>P.SafeRatio*P.JumpHeight||gap(a,b,true)>P.SafeRatio*reach(rise)+1e-6)errs.push(`salto ${i}->${i+1} largo`);
 if(gap(a,b,false)<1.5-1e-6)errs.push(`${i} y ${i+1} se tocan`)}
for(let i=0;i<boxes.length;i++){for(let j=i+2;j<boxes.length;j++){if(!(gap(boxes[i],boxes[j],false)>reach(boxes[j].y-boxes[i].y)+0.5))errs.push(`${i} salta a ${j}`)}
 const b=boxes[i];if(Math.abs(b.x)+Math.abs(b.ax)+b.size/2>P.HalfWidthX+1e-6)errs.push(`${i} se sale en X`);
 if(b.y>-13+48)errs.push(`${i} techo`)}
let path=0;for(let i=0;i<boxes.length-1;i++)path+=gap(boxes[i],boxes[i+1],false);
boxes.forEach((b,i)=>{const a=boxes[i-1];const pct=a?Math.round(100*gap(a,b,true)/reach(b.y-a.y)):'';console.log([i,b.t,b.x,b.y,b.z,b.size,b.ax,b.az,b.per||0,pct].join('\t'))});
console.log('minTime',r2(Math.max(0.9*path/P.WalkSpeed,0.5)),'errores',errs.length?errs:'ninguno');
require('fs').writeFileSync("assets/models/Templo_Curso.json",JSON.stringify(boxes));
