# Icono "Opinar": globo de diálogo con una estrella dorada.
# Uso: blender -b vacio.blend -P icono-opinar.py  (deja out/ico_opinar.png junto al .blend)
import math,bpy
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
M['globo']=mat('gb','#FFF1D6',.1); M['globoD']=mat('gbd','#D9B98A',.05)
def prisma(m,p,y,d,bev):
    n=len(p); v=[(x,y-d/2,z) for x,z in p]+[(x,y+d/2,z) for x,z in p]
    f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(k,k+n,(k+1)%n+n,(k+1)%n) for k in range(n)]
    o=mesh('pr',v,f,m)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
g=[(-1.05,-.5),(-.62,-.5),(-.72,-1.12),(-.02,-.5),(1.05,-.5),(1.3,-.25),(1.3,.72),(1.05,.97),(-1.05,.97),(-1.3,.72),(-1.3,-.25)]
prisma('globoD',g,.16,.3,.05); prisma('globo',g,-.08,.28,.07)
e=[]
for k in range(10):
    a=math.pi/2+k*math.pi/5; r=.62 if k%2==0 else .3; e.append((r*math.cos(a),.24+r*math.sin(a)))
prisma('gold',e,-.3,.22,.04)
shoot('ico_opinar',-20,10)
print('LISTO')
