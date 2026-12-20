# Cristales de la Recompensa diaria: montón pequeño (días 1-2), mediano (3-4), grande (5-6) y la geoda del día 7.
# Uso: blender -b vacio.blend -P iconos-diario.py  (deja out/dia_*.png junto al .blend)
import math,random,bpy
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
M['rock']=mat('rk','#6E6488'); M['rockD']=mat('rkd','#4A4363'); M['vioD']=mat('vd','#6A35B8',.2,.3)
def pile(spec):
    for m,x,y,r,h,tx,ty in spec: shard(m,(x,y,0),r,h,(math.radians(tx),math.radians(ty),0))
def base(r,h):
    o=cyl('rock',(0,0,-h/2),r,h,7,(0,0,.2),.06); return o
# Días 1-2: dos cristales
base(.75,.3); pile([('vio',-.1,0,.32,1.5,0,-8),('vioL',.42,-.05,.22,.85,0,24)]); shoot('dia_poco',-20,16)
# Días 3-4: tres cristales y uno turquesa
base(.95,.32); pile([('vio',0,0,.36,1.8,0,-3),('vioL',-.5,.05,.25,1.05,0,-28),('vioL',.48,.08,.26,1.15,0,26),('cy',.25,-.38,.14,.5,0,12)]); shoot('dia_medio',-20,16)
# Días 5-6: racimo grande
base(1.15,.36); pile([('vio',0,.05,.4,2.1,0,-2),('vioL',-.55,0,.28,1.3,0,-26),('vioL',.58,.05,.3,1.4,0,24),('vioD',-.25,.35,.24,1.2,-10,-12),('vioD',.3,.4,.24,1.1,-12,14),('cy',-.2,-.45,.15,.6,8,-16),('cy',.35,-.42,.13,.5,8,20)]); shoot('dia_mucho',-20,16)
# Día 7: geoda abierta con borde dorado, llena de cristales que suben
cyl('rockD',(0,0,-.3),1.35,.75,8,(0,0,.2),.08); cyl('goldL',(0,0,.1),1.38,.1,8,(0,0,.2),.03); cyl('vioD',(0,0,.13),1.16,.1,8,(0,0,.2))
random.seed(7)
for i in range(9):
    a=i/9*math.pi*2+.3; rr=.78; x=rr*math.cos(a); y=rr*math.sin(a)
    shard(['vioL','vio','cy'][i%3],(x,y,.12),.17,.55+.25*random.random(),(math.radians(-22*y/rr),math.radians(22*x/rr),0))
pile([('vio',0,.05,.42,2.2,0,-2),('vioL',-.45,.05,.28,1.4,0,-24),('vioL',.48,.1,.3,1.5,0,22),('vioD',-.15,.42,.25,1.2,-14,-8),('vioD',.25,.42,.24,1.1,-14,12),('cy',0,-.4,.17,.75,14,4)])
for o in list(C.objects):
    if o.location.z==0 and o.type=='MESH' and o.name.startswith('sh'): o.location.z=.12
shoot('dia_geoda',-18,26,pad=1.06)
print('LISTO')
