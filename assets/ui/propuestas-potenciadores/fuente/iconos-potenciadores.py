# Dibujos de las tres ayudas: pico con destello, ojo de oro y llama.
# Uso: blender -b vacio.blend -P iconos-potenciadores.py  (deja out/pot_*.png junto al .blend)
import math,bpy
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
for n,h,e in (('acero','#8C93B8',.1),('aceroL','#DCE4FF',.25),('fuego','#FF7A35',.3),('fuegoD','#C8402E',.12),('luz','#FFE9A0',.5),('crema','#FFF5E3',.12),('noche','#241D30',0),('parpado','#8E4FE0',.12)): M[n]=mat(n,h,e,.5)
def prisma(m,p,y,d,bev=.05):
    n=len(p); v=[(x,y-d/2,z) for x,z in p]+[(x,y+d/2,z) for x,z in p]
    o=mesh('pr',v,[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(k,k+n,(k+1)%n+n,(k+1)%n) for k in range(n)],m)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
def gira(p,a,dx=0,dz=0): c,s=math.cos(a),math.sin(a); return [(x*c+z*s+dx,-x*s+z*c+dz) for x,z in p]
def estrella(cx,cz,r,q=.26,n=4,a0=math.pi/2): return [(cx+(r if k%2==0 else r*q)*math.cos(a0+k*math.pi/n),cz+(r if k%2==0 else r*q)*math.sin(a0+k*math.pi/n)) for k in range(2*n)]
# Pico afilado: cabeza de acero con filo claro y destello en la punta
A=math.radians(38)
prisma('wood',gira([(-.13,-1.5),(.13,-1.5),(.13,1.05),(-.13,1.05)],A),0,.26)
for z in (-1.1,-.3): prisma('goldD',gira([(-.18,z-.08),(.18,z-.08),(.18,z+.08),(-.18,z+.08)],A),0,.34,.02)
prisma('acero',gira([(-1.5,.42),(-1.0,.92),(-.35,1.2),(.35,1.2),(1.0,.92),(1.5,.42),(.9,.68),(.3,.82),(-.3,.82),(-.9,.68)],A),0,.36,.05)
prisma('aceroL',gira([(-1.5,.42),(-1.0,.92),(-.35,1.2),(.35,1.2),(1.0,.92),(1.5,.42),(.95,.8),(.32,1.02),(-.32,1.02),(-.95,.8)],A),-.2,.1,.02)
prisma('gold',gira([(-.24,.74),(.24,.74),(.24,1.27),(-.24,1.27)],A),0,.46,.04)
prisma('luz',estrella(1.38,-.32,.62),-.45,.12,.02)
shoot('pot_pico',-14,8)
# Buen ojo: ojo con iris de oro facetado y rayos
def lente(w,h,n=7): return [(w*math.cos(math.pi*k/n),h*math.sin(math.pi*k/n)) for k in range(n+1)]+[(w*math.cos(math.pi+math.pi*k/n),h*math.sin(math.pi+math.pi*k/n)) for k in range(1,n)]
def almendra(w,h,n=6):
    a=[(-w+2*w*k/n,h*math.sin(math.pi*k/n)) for k in range(n+1)]; return a+[(x,-z) for x,z in reversed(a[1:-1])]
for k,r in ((-2,.95),(-1,1.2),(0,1.32),(1,1.2),(2,.95)):
    a=math.pi/2-k*.42; q=[(-.12,0),(.12,0),(0,.46)]; prisma('goldL',gira(q,math.pi/2-a,1.12*math.cos(a)*1.05,1.0*math.sin(a)),.05,.2,.03)
prisma('parpado',almendra(1.62,1.0),.12,.34,.06); prisma('crema',almendra(1.36,.76),-.12,.24,.05)
prisma('goldD',[(.66*math.cos(math.pi/6+k*math.pi/3),.66*math.sin(math.pi/6+k*math.pi/3)) for k in range(6)],-.28,.2,.03)
prisma('goldL',[(.54*math.cos(math.pi/6+k*math.pi/3),.54*math.sin(math.pi/6+k*math.pi/3)) for k in range(6)],-.38,.2,.05)
prisma('noche',[(.26*math.cos(math.pi/6+k*math.pi/3),.26*math.sin(math.pi/6+k*math.pi/3)) for k in range(6)],-.5,.14,.02)
prisma('crema',estrella(.24,.26,.24,.4),-.62,.06,.01)
shoot('pot_ojo',-10,6)
# Racha fiera: llama en tres capas
F=[(-.55,-1.3),(-1.05,-.75),(-1.1,-.05),(-.72,.55),(-.62,.05),(-.35,.5),(-.28,1.05),(.12,1.65),(.22,1.0),(.62,.55),(.72,.95),(1.08,.25),(1.12,-.5),(.8,-1.05),(.45,-1.3)]
prisma('fuegoD',F,.14,.34,.05); prisma('fuego',[(x*.84,-.12+z*.84) for x,z in F],-.1,.3,.06)
prisma('goldL',[(-.4,-1.16),(-.7,-.7),(-.55,-.2),(-.25,-.42),(-.08,.35),(.28,-.1),(.42,.12),(.68,-.45),(.55,-.95),(.32,-1.16)],-.3,.22,.05)
prisma('luz',[(-.2,-1.08),(-.36,-.78),(0,-.3),(.34,-.78),(.2,-1.08)],-.45,.16,.04)
shoot('pot_racha',-12,6)
print('LISTO')
