# Reliquias de los Pozos 1-3 para la propuesta del Álbum (estilo low-poly, mismo render que Mejoras/Diario).
# Uso: blender -b vacio.blend -P iconos-album.py  (deja out/rel_*.png junto al .blend)
import math,bpy
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
for k,v in dict(alu=('#C9CDD8',0,.35,.6),can=('#D2484A',0,.45),canD=('#8E2B35',0),leather=('#8B5634',0,.8),leatherD=('#5C3424',0,.8),sole=('#3A2E3A',0,.9),
  bone=('#EFE2C4',.05,.7),boneD=('#C9B48C',0,.8),fur=('#A9805C',0,.95),furL=('#D7B48E',0,.95),dust=('#8C8496',0,1),eye=('#241D30',0,.3),
  quartz=('#E7DCFF',.25,.2),quartzB=('#B9A3F2',.25,.2),brass=('#D09A45',.05,.35,.7),glass=('#BFF3EE',.2,.15),silver=('#DDE3EE',.05,.25,.8),silverD=('#9AA3B5',0,.3,.8),
  rock=('#6E6488',0),rockD=('#4A4363',0),vioD=('#6A35B8',.2,.3),face=('#FFF1D6',.05,.6),ruby=('#E8455B',.3,.2),emer=('#3FD08F',.3,.2),sap=('#4F8CF0',.3,.2)).items():
    M[k]=mat(k,*v)
D=math.radians
def ball(m,loc,r,sub=1,sc=(1,1,1)):
    o=add(P.primitive_ico_sphere_add,m,0,subdivisions=sub,radius=r,location=loc); o.scale=sc; return o
# ---- Pozo 1 ----
# Lata de soda aplastada: lata de pie, hundida por el medio y algo torcida
c1=cyl('can',(0,0,-.5),.48,.55,12,(0,0,0),.03); c2=cyl('can',(.08,0,.5),.48,.55,12,(0,D(-14),0),.03); mid=cyl('canD',(.03,0,0),.48,.5,12); mid.scale=(1,.62,1)
cyl('alu',(0,0,-.82),.44,.1,12); cyl('alu',(.15,0,.82),.44,.1,12,(0,D(-14),0)); box('alu',(.22,-.15,.9),(.22,.12,.04),.01,(0,D(-14),0))
box('face',(.02,-.46,-.45),(.5,.02,.3),0)
shoot('rel_P01_1',-25,22)
# Bota de minero vieja
box('leather',(0,0,.75),(.62,.66,1.3),.08); box('leather',(.42,0,.12),(1.2,.7,.36),.1); box('sole',(.3,0,-.1),(1.5,.76,.14),.04)
box('leatherD',(0,0,1.38),(.7,.74,.16),.04); box('leatherD',(.75,0,.32),(.18,.6,.12),.03)
for z in (.55,.8,1.05): box('boneD',(.33,0,z),(.04,.4,.06),0)
shoot('rel_P01_2',-35,15)
# Fósil de hueso
cyl('bone',(0,0,0),.22,2.1,8,(0,D(90),D(18)),.04)
for s in (-1,1):
    x=s*1.0*math.cos(D(18)); y=s*1.0*math.sin(D(18))
    ball('bone',(x,y,.14),.3); ball('bone',(x,y,-.14),.3); ball('boneD',(x*1.06,y*1.06,0),.2)
box('dust',(0,0,-.32),(2.4,1,.12),.05)
shoot('rel_P01_3',-20,28)
# Peluche de osito polvoriento
ball('fur',(0,0,.55),.62,2,(1,.85,1.05)); ball('fur',(0,0,1.45),.48,2); ball('furL',(0,-.38,1.35),.2,1)
ball('eye',(0,-.56,1.4),.07,1); ball('eye',(-.18,-.4,1.58),.06,1); ball('eye',(.18,-.4,1.58),.06,1)
for s in (-1,1):
    ball('fur',(s*.38,0,1.85),.18,1); ball('furL',(s*.38,-.08,1.85),.1,1)
    ball('fur',(s*.62,-.05,.75),.2,1,(1,1,1.5)); ball('fur',(s*.34,-.25,.02),.24,1,(1,1.3,.8))
ball('furL',(0,-.5,.5),.3,1,(1,.5,1.1)); ball('dust',(.3,-.45,1.1),.09,1); ball('dust',(-.35,-.3,.3),.1,1)
shoot('rel_P01_4',-22,12)
# ---- Pozo 2 ----
# Geoda hueca: cuenco de roca con cristales dentro
cyl('rockD',(0,0,0),1.05,.7,8,(0,0,0),.06); cyl('vioD',(0,0,.3),.82,.12,8)
for i,(x,y) in enumerate([(0,0),(.35,.2),(-.35,.15),(.2,-.35),(-.25,-.3),(.5,-.1),(-.5,-.1)]):
    shard(['quartz','vioL','vio'][i%3],(x,y,.3),.14+.04*(i==0),.4+.35*(i==0),(D(-20*y),D(20*x),0))
shoot('rel_P02_1',-20,40)
# Linterna rota
cyl('brass',(0,0,0),.55,.18,8,(0,0,0),.03); cyl('brass',(0,0,1.25),.55,.18,8,(0,0,0),.03); cyl('brass',(0,0,1.5),.3,.35,8)
cyl('glass',(0,0,.62),.45,1.05,8); 
for a in range(4): box('brass',(.48*math.cos(D(a*90+22)),.48*math.sin(D(a*90+22)),.62),(.08,.08,1.1),0)
box('eye',(-.2,-.42,.8),(.3,.04,.06),0,(0,D(30),0)); box('eye',(-.05,-.43,.6),(.04,.04,.35),0,(0,D(-20),0))
cyl('brass',(0,0,1.9),.22,.06,10,(D(90),0,0))
shoot('rel_P02_2',-25,15)
# Reloj de bolsillo detenido (04:17)
cyl('gold',(0,0,0),.9,.22,16,(D(90),0,0),.04); cyl('face',(0,-.12,0),.76,.04,16,(D(90),0,0)); cyl('goldL',(0,0,1.02),.16,.2,8,(D(90),0,0)); cyl('gold',(0,0,1.2),.2,.06,12,(0,0,0))
for i in range(12): a=D(i*30); box('eye',(.62*math.sin(a),-.15,.62*math.cos(a)),(.04,.02,.1),0,(0,a,0))
ah=D(4*30+17*.5); am=D(17*6)
box('eye',(.2*math.sin(ah),-.16,.2*math.cos(ah)),(.06,.02,.42),0,(0,ah,0)); box('eye',(.3*math.sin(am),-.16,.3*math.cos(am)),(.04,.02,.6),0,(0,am,0))
shoot('rel_P02_3',-10,8)
# Corona de cristal
cyl('quartzB',(0,0,0),.95,.32,10,(0,0,0),.03); cyl('quartz',(0,0,.0),.8,.36,10)
for i in range(10):
    a=D(i*36); h=.9 if i%2==0 else .55
    shard('quartz' if i%2 else 'vioL',(.9*math.cos(a),.9*math.sin(a),.12),.17,h,(D(-10*math.sin(a)),D(10*math.cos(a)),0))
shoot('rel_P02_4',-20,22)
# ---- Pozo 3 ----
# Moneda doblada: dos mitades de disco con un pliegue en el centro
def half(m,r,t,ang,dy=0):
    n=8; v=[]
    for k in range(n+1):
        a=math.pi/2-math.pi*k/n; v+= [(r*math.cos(a),-t/2+dy,r*math.sin(a)),(r*math.cos(a),t/2+dy,r*math.sin(a))]
    f=[(2*k,2*k+2,2*k+3,2*k+1) for k in range(n)]+[tuple(range(0,2*n+2,2))[::-1],tuple(range(1,2*n+2,2)),(0,1,2*n+1,2*n)]
    o=mesh('half',v,f,m); o.rotation_euler=(0,0,ang); return o
half('gold',.9,.14,0); half('goldD',.6,.02,0,-.08); h=half('gold',.9,.14,math.pi); h.rotation_euler=(0,D(0),math.pi-D(40)); h2=half('goldD',.6,.02,0,.08); h2.rotation_euler=(0,0,math.pi-D(40))
box('goldL',(.25,-.1,0),(.2,.02,.2),0,(0,D(45),0))
shoot('rel_P03_1',-28,14)
# Cuchara de plata
ball('silver',(0,0,1.1),.45,2,(.85,.35,1.25)); box('silver',(0,0,0),(.16,.1,1.6),.03); box('silver',(0,0,-.85),(.3,.12,.42),.05); cyl('red',(0,-.08,-.85),.1,.04,6,(D(90),0,0))
shoot('rel_P03_2',-30,10)
# Brújula dorada (aguja hacia abajo)
cyl('gold',(0,0,0),.95,.3,12,(D(90),0,0),.05); cyl('face',(0,-.14,0),.78,.04,12,(D(90),0,0)); cyl('glass',(0,-.18,0),.78,.02,12,(D(90),0,0))
mesh('ag',[(0,-.2,-.62),(.12,-.2,0),(0,-.2,.0),(-.12,-.2,0)],[(0,1,2),(0,2,3)],'red'); mesh('ag2',[(0,-.2,.62),(.12,-.2,0),(0,-.2,0),(-.12,-.2,0)],[(0,1,2),(0,2,3)],'iron')
cyl('goldL',(0,0,1.05),.14,.2,8,(D(90),0,0)); cyl('gold',(0,-.22,0),.06,.04,6,(D(90),0,0))
shoot('rel_P03_3',-12,10)
# Corona del Rey Midas
cyl('gold',(0,0,0),.95,.42,10,(0,0,0),.03); cyl('redD',(0,0,.08),.84,.5,10); ball('red',(0,0,.3),.72,2,(1,1,.45))
for i in range(5):
    a=D(i*72+18); shard('goldL',(.9*math.cos(a),.9*math.sin(a),.2),.2,.85,(D(-8*math.sin(a)),D(8*math.cos(a)),0),4)
    ball(['ruby','emer','sap','ruby','emer'][i],(.97*math.cos(a+D(36)),.97*math.sin(a+D(36)),0),.12,1)
shoot('rel_P03_4',-20,24)
print('LISTO')
