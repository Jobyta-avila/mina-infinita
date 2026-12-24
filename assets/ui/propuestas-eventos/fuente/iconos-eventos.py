# Dibujos de los tres eventos de la mina y la geoda que cae.
# Uso: blender -b vacio.blend -P iconos-eventos.py  (deja out/ev_*.png y out/geoda.png junto al .blend)
import math,bpy,random
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
for n,h,e in (('roca','#8F7FA8',.05),('rocaL','#B9A9CF',.1),('rocaD','#5D5078',.02),('fuego','#FF8A3D',.7),('luz','#FFE9A0',.7),('noche','#2B2450',.15),('nocheL','#4A3F86',.2),('aro','#7C6BD0',.25),('cian','#51D4CB',.4),('cianL','#B8FFF6',.6),('casco','#7A5A48',.05),('cascoL','#A07A60',.08),('crema','#FFF5E3',.3)): M[n]=mat(n,h,e,.5)
def prisma(m,p,y,d,bev=.05):
    n=len(p); v=[(x,y-d/2,z) for x,z in p]+[(x,y+d/2,z) for x,z in p]
    o=mesh('pr',v,[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(k,k+n,(k+1)%n+n,(k+1)%n) for k in range(n)],m)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
def reg(n,r,cx=0,cz=0,a0=0): return [(cx+r*math.cos(a0+2*math.pi*k/n),cz+r*math.sin(a0+2*math.pi*k/n)) for k in range(n)]
# Temblor: roca partida en trozos con luz en las grietas y marcas de sacudida a los lados
prisma('fuego',[(-1.02,-1.02),(1.02,-1.02),(1.02,1.02),(-1.02,1.02)],.1,.5,.02)
T=[[(-1.15,1.15),(-.1,1.15),(.05,.55),(-.3,.12),(-.72,.22),(-1.15,.0)],
   [(.12,1.15),(1.15,1.15),(1.15,.3),(.7,.18),(.28,.5)],
   [(1.15,.08),(1.15,-1.15),(.35,-1.15),(.45,-.55),(.1,-.1),(.3,.3),(.72,-.02)],
   [(.14,-1.15),(-1.15,-1.15),(-1.15,-.22),(-.7,.0),(-.2,-.1),(.22,-.58)]]
for m,p in zip(('rocaL','roca','rocaD','roca'),T): prisma(m,p,-.12,.62,.09)
for s in (-1,1):
    for x,h in ((1.48,.72),(1.82,.42)):
        q=[(x,-h),(x+.16,-h*.4),(x,0),(x+.16,h*.4),(x,h),(x+.17,h),(x+.33,h*.4),(x+.17,0),(x+.33,-h*.4),(x+.17,-h)]; prisma('luz',[(s*a,b) for a,b in q][::s],0,.24,.02)
shoot('ev_temblor',-10,8)
# Apagon: disco de noche con luna fina y un mineral que brilla
prisma('aro',reg(10,1.42,0,0,math.pi/10),.32,.3,.05); prisma('noche',reg(10,1.22,0,0,math.pi/10),.12,.3,.04)
for k in range(8):
    a=math.pi*k/4+math.pi/8; L=.98 if k%2 else .84
    prisma('luz',[(.56*math.cos(a-.12),-.06+.56*math.sin(a-.12)),(.56*math.cos(a+.12),-.06+.56*math.sin(a+.12)),(L*math.cos(a),-.06+L*math.sin(a))],-.12,.12,.01)
g=[(-.34,.3),(.34,.3),(.58,-.02),(0,-.66),(-.58,-.02)]
prisma('luz',g,-.28,.26,.05); prisma('crema',[(-.27,.24),(.02,.24),(-.1,-.02),(-.46,-.02)],-.44,.06,.01); prisma('goldD',[(.1,-.06),(.48,-.06),(.03,-.56)],-.44,.05,.01)
shoot('ev_apagon',-8,6)
# Geoda: cascara de roca abierta con cristales; geoda() se usa en el icono y en el modelo de muestra
def geoda(cx,cz,r,sem,ab=1):
    random.seed(sem); n=11; a0=.2
    out=[(cx+r*random.uniform(.94,1.08)*math.cos(a0+2*math.pi*k/n),cz+r*random.uniform(.94,1.08)*math.sin(a0+2*math.pi*k/n)) for k in range(n)]
    prisma('casco',out,.16*r,.9*r,.12*r); prisma('cascoL',[(cx+(x-cx)*.9,cz+(z-cz)*.9) for x,z in out],-.34*r,.16*r,.05*r)
    prisma('crema',reg(9,r*.72,cx,cz,.3),-.4*r,.12*r,.02*r); prisma('teal',reg(9,r*.63,cx,cz,.3),-.45*r,.1*r,.02*r)
    for k in range(7):
        a=2*math.pi*k/7+.3; q=.3*r; shard('cian' if k%2 else 'cianL',(cx+.5*r*math.cos(a),-.45*r,cz+.5*r*math.sin(a)),.13*r,.46*r,(math.pi/2+.5*math.sin(a),.0,-.5*math.cos(a)))
    shard('cianL',(cx,-.42*r,cz),.19*r,.62*r,(math.pi/2,0,0))
geoda(.25,-.35,1.0,3)
for x,z,h in ((-.62,1.0,.75),(.0,1.15,1.0),(.62,1.0,.7)): prisma('luz',[(x-.09,z),(x+.09,z),(x+.02,z+h),(x-.02,z+h)],0,.16,.02)
geoda(-1.12,.42,.42,5)
shoot('ev_geodas',-14,8)
geoda(0,0,1.0,3); shoot('geoda',-20,34)
print('LISTO')
