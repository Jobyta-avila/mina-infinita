# Iconos del menu de Prestigio. Uso (sobre una copia de modelos.blend junto a src/, out/ y las paletas):
#   blender -b copia.blend -P icons-prestigio.py
# Reutiliza luces, camara y piezas de icons-mejoras.py.
import os
_f=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../propuestas-mejoras/fuente/icons-mejoras.py')
exec(open(_f,encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
def prism(m,pts,d,loc=(0,0,0),bev=.05,rot=(0,0,0)):
    n=len(pts); v=[(x,-d/2,z) for x,z in pts]+[(x,d/2,z) for x,z in pts]
    f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n)]
    o=mesh('pr',v,f,m); o.location=loc; o.rotation_euler=rot
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
def arc(a0,a1,ri,ro,n=9):
    A=[a0+(a1-a0)*i/n for i in range(n+1)]; return [(ro*math.cos(a),ro*math.sin(a)) for a in A]+[(ri*math.cos(a),ri*math.sin(a)) for a in reversed(A)]
def lathe(m,prof,n=10,loc=(0,0,0)):
    v=[(r*math.cos(2*math.pi*k/n),r*math.sin(2*math.pi*k/n),z) for r,z in prof for k in range(n)]
    f=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(prof)-1) for k in range(n)]+[tuple(reversed(range(n))),tuple(range((len(prof)-1)*n,len(prof)*n))]
    o=mesh('la',v,f,m); o.location=loc; return o
def face(m,x,y,z,r=.5,d=.16):
    cyl('goldD',(x,y,z),r,d,10,R90,.04); cyl('goldL',(x,y-d*.4,z),r*.76,d*.5,10,R90)
def bounds():
    bpy.context.view_layer.update(); ms=[o.matrix_world@v.co for o in C.objects if o.type=='MESH' for v in o.data.vertices]
    lo=Vector([min(p[i] for p in ms) for i in range(3)]); hi=Vector([max(p[i] for p in ms) for i in range(3)]); return lo,hi,(lo+hi)/2,max(hi-lo)
# Altar: el modelo del juego
fbx('Altar_Kit','PaletaPrestigio.png',1,'#B77BFF','MascaraPrestigio.png')
for o in C.objects:
    if 'Corona' in o.name: o.location.z+=5.75
shoot('ico_altar',-20,14)
# Fuerza: mazo con cabeza de cristal
t=(0,math.radians(35),0); e=Euler(t).to_matrix()
def at(*p): return tuple(e@Vector(p))
box('wood',at(0,0,-.35),(.26,.26,2.1),.05,t); box('goldD',at(0,0,-1.35),(.36,.36,.2),.04,t); box('vio',at(0,0,.75),(1.5,.8,.8),.22,t); box('goldL',at(-.5,0,.75),(.16,.88,.88),.04,t); box('goldL',at(.5,0,.75),(.16,.88,.88),.04,t)
shoot('ico_fuerza',-18,14)
# Tasador: lupa sobre una gema
prism('gold',arc(0,2*math.pi,.78,1.0,18),.28,bev=0); cyl('teal',(0,.1,0),.8,.05,18,R90); prism('vioL',[(-.46,.18),(-.26,.42),(.26,.42),(.46,.18),(0,-.48)],.3,(0,-.1,0),.1); t=(0,math.radians(-45),0); box('wood',(.98,0,-.98),(.3,.3,.9),.06,t); box('goldD',(.72,0,-.72),(.36,.36,.16),.04,t)
shoot('ico_tasador',-12,8)
# Capital: saco con moneda
lathe('paper',[(.62,-.9),(1.0,-.55),(1.02,-.1),(.78,.4),(.36,.72),(.34,.8),(.58,1.15)]); cyl('red',(0,0,.74),.42,.16,10); face('gold',0,-.98,-.22,.5); shoot('ico_capital',-14,14)
# Auto: pico con flecha que da la vuelta
model(['PicoTier2'],(0,math.radians(38),0)); lo,hi,c,L=bounds()
for s in (0,math.pi):
    prism('gold',arc(s+.35,s+2.45,L*.66,L*.8),L*.1,c,0); a=s+2.45; g=a+.42; prism('gold',[(L*.55*math.cos(a),L*.55*math.sin(a)),(L*.91*math.cos(a),L*.91*math.sin(a)),(L*.73*math.cos(g),L*.73*math.sin(g))],L*.1,c,0)
shoot('ico_auto',-10,8)
# Mochila de cristal: la del explorador, en violeta y con cristales a los lados
r=model(['Acc_Backpack_Explorer']+['Acc_Backpack_Explorer_'+x for x in('Cuerda','Cuero_Marron','Metal_Claro')]); lo,hi,c,L=bounds()
for o,m in zip(r,('vio','goldL','vioL','gold')):
    o.data=o.data.copy(); o.data.materials.clear(); o.data.materials.append(M[m])
for x,z,h,a in((-.3,-.1,.42,-.55),(.3,-.1,.42,.55),(-.36,-.32,.3,-.9),(.36,-.32,.3,.9)): shard('cy',(c.x+x*L,c.y,c.z+z*L),L*.09,L*h,(0,a,0))
shoot('ico_mochila',-24,12)
# Reliquias: anfora antigua
lathe('teal',[(.3,-1.05),(.42,-.98),(.34,-.85),(.8,-.2),(.82,.15),(.5,.55),(.3,.7),(.3,.92),(.46,1.08)]); lathe('goldL',[(.82,-.1),(.87,-.08),(.87,.12),(.84,.14)])
for s in(-1,1): prism('gold',[(s*x,z) for x,z in((.28,.9),(.95,.82),(1.02,.25),(.78,.12),(.78,.3),(.84,.36),(.8,.66),(.28,.72))],.2,bev=0)
shard('vioL',(0,-.8,-.2),.17,.42); shoot('ico_reliquias',-14,10)
# Prestigios hechos: corona
lathe('gold',[(.92,-.5),(1.0,-.5),(1.05,-.1),(.95,-.1)],12)
for k in range(6):
    a=2*math.pi*k/6+.26; x,y=math.cos(a)*.98,math.sin(a)*.98; prism('gold',[(-.48,0),(.48,0),(0,.95)],.14,(x,y,-.14),0,(0,0,a+math.pi/2)); shard('vioL',(x*1.02,y*1.02,.66),.13,.36)
for a in(-1.9,-1.1): shard('red',(math.cos(a)*1.04,math.sin(a)*1.04,-.46),.12,.32)
shoot('ico_corona',-10,22)
print('LISTO')
