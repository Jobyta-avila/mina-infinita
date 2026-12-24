# Icono del fragmento de reliquia: trozo de losa antigua con canto roto, orla de oro y un grabado.
# Uso: blender -b vacio.blend -P icono-fragmento.py  (deja out/fragmento.png junto al .blend)
import math,bpy
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
for n,h,e in (('hueso','#F3DDB8',.12),('huesoD','#B98F68',.05),('huesoL','#FFF3D9',.25),('brillo','#8FEFE6',.6)): M[n]=mat(n,h,e,.55)
def prisma(m,p,y,d,bev=.05):
    n=len(p); v=[(x,y-d/2,z) for x,z in p]+[(x,y+d/2,z) for x,z in p]
    o=mesh('pr',v,[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(k,k+n,(k+1)%n+n,(k+1)%n) for k in range(n)],m)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
esc=lambda p,k,dx=0,dz=0:[(x*k+dx,z*k+dz) for x,z in p]
# Arco de disco (borde sano, arriba a la izquierda) y rotura en zigzag (abajo a la derecha)
arco=[(1.75*math.cos(a)+.55,1.75*math.sin(a)-.55) for a in [math.radians(g) for g in (68,88,108,128,148,168,188)]]
roto=[(-.72,-1.02),(-.42,-.62),(-.02,-1.28),(.28,-.72),(.78,-.86),(.72,-.28),(1.3,.02),(.92,.42)]
P0=arco+roto
prisma('huesoD',P0,.14,.5,.06); prisma('hueso',esc(P0,.93,-.01,.01),-.16,.3,.06)
# Orla de oro que sigue el borde sano
r1=[(1.66*math.cos(a)+.55,1.66*math.sin(a)-.55) for a in [math.radians(g) for g in (70,88,108,128,148,168,186)]]
r2=[(1.36*math.cos(a)+.55,1.36*math.sin(a)-.55) for a in [math.radians(g) for g in (186,168,148,128,108,88,72)]]
prisma('gold',r1+r2,-.32,.16,.03)
# Grabado: rombo de gema partido y dos muescas
prisma('goldD',[(-.12,.62),(.36,.1),(-.12,-.42),(-.6,.1)],-.32,.12,.02)
prisma('brillo',[(-.12,.44),(.2,.1),(-.12,-.24),(-.44,.1)],-.42,.12,.02)
prisma('huesoL',[(-.12,.44),(-.12,.1),(-.44,.1)],-.5,.04,0)
shoot('fragmento',-16,10)
print('LISTO')
