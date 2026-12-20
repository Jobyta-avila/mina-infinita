# Reliquias de los Pozos 4-10 para el Álbum (mismo estilo que iconos-album.py).
# Uso: blender -b vacio.blend -P iconos-album-2.py  (deja out/rel_*.png junto al .blend)
import math,bpy,bmesh,random
src=open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-album/fuente/iconos-album.py",encoding='utf8').read()
exec(src.split('# ---- Pozo 1 ----')[0])
for k,v in dict(char=('#3A3036',0,.9),charL=('#5E4E52',0,.9),mug=('#E8E1D4',0,.5),yel=('#F2C230',.05,.5),yelD=('#B9861C',0,.6),lava=('#FF7A2E',1.2,.4),obs=('#2A2238',0,.15),obsL=('#5A4878',.05,.15),
  basalt=('#5B5560',0,.8),egg=('#C9B79C',0,.8),ice=('#BFEFFF',.35,.1),iceD=('#7CCBEA',.3,.1),scarf=('#D8414D',0,.9),scarfL=('#F4F1EA',0,.9),sapph=('#3D7BEA',.3,.15),sapphL=('#9CC3FF',.3,.15),beak=('#F5B23C',.1,.4),
  clay=('#C7713F',0,.9),clayD=('#8D4A2A',0,.9),flint=('#6E6A78',0,.5),flintL=('#A9A3B8',0,.5),wood2=('#8A5A36',0,.8),fiber=('#D9C08A',0,.9),jade=('#3FB37A',.1,.3),jadeL=('#8BE2B4',.1,.3),
  ti=('#B6BCC8',0,.35,.8),tiD=('#6C7280',0,.4,.8),scorch=('#2B2430',0,.9),hazard=('#F2D12E',.05,.5),lead=('#5C6170',0,.5,.6),glow=('#9CFF5A',1.6,.3),glowD=('#4DCC2A',.8,.3),
  voidG=('#6B4FA8',.15,.2),voidD=('#2E2244',0,.3),voidL=('#B99CFF',.4,.2),sand=('#151020',0,.9),topaz=('#FFB43A',.2,.3),topazD=('#C77A12',.05,.4),sun=('#FFD86B',.9,.2),fire=('#FF5A2A',.9,.3),fireL=('#FFC24A',1.1,.3),
  jar=('#D8F4FF',.15,.1),cork=('#B98652',0,.9),neb1=('#FF7FD0',1.4,.3),neb2=('#6FE8FF',1.4,.3),foil=('#E8B23A',.05,.3,.8),panel=('#2D5BD8',.1,.2),star=('#FFF2B0',1.5,.3),holo=('#7FE0FF',.6,.2),blackH=('#08060E',0,.05),ringO=('#FF9A3A',1.2,.3)).items():
    M[k]=mat(k,*v)
D=math.radians
for k in ('jar',):
    b=next(x for x in M[k].node_tree.nodes if x.type=='BSDF_PRINCIPLED'); b.inputs['Alpha'].default_value=.32
    try: M[k].surface_render_method='BLENDED'
    except Exception: M[k].blend_method='BLEND'
def ball(m,loc,r,sub=1,sc=(1,1,1),rot=(0,0,0)):
    o=add(P.primitive_ico_sphere_add,m,0,subdivisions=sub,radius=r,location=loc); o.scale=sc; o.rotation_euler=rot; return o
def cone(m,loc,r1,r2,d,n=8,rot=(0,0,0)): return add(P.primitive_cone_add,m,0,vertices=n,radius1=r1,radius2=r2,depth=d,location=loc,rotation=rot)
def torus(m,loc,R,r,rot=(0,0,0),n=12,mn=6): return add(P.primitive_torus_add,m,0,major_radius=R,minor_radius=r,major_segments=n,minor_segments=mn,location=loc,rotation=rot)
def hull(m,pts,loc=(0,0,0)):
    me=bpy.data.meshes.new('h'); bm=bmesh.new()
    for p in pts: bm.verts.new(p)
    bmesh.ops.convex_hull(bm,input=bm.verts); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new('h',me); C.objects.link(o); me.materials.append(M[m]); o.location=loc; return o
# ---- Pozo 4 · Núcleo Volcánico ----
cyl('mug',(0,0,0),.6,1.1,12,(0,0,0),.04); cyl('char',(0,0,.5),.52,.12,12); torus('mug',(.66,0,0),.3,.09,(D(90),0,0))
for x,z in [(-.3,-.2),(.2,.25),(-.1,.3)]: box('scorch',(x,-.58,z),(.3,.04,.22),0,(0,D(30),0))
box('char',(0,-.6,-.05),(.5,.03,.16),0); shoot('rel_P04_1',-28,18)
ball('yel',(0,0,0),.95,2,(1,1,.6)); box('yel',(0,-.75,-.05),(1.7,.7,.1),.04); 
for x,y in [(-.6,-.55),(-.2,-.8),(.3,-.7),(-.85,.1)]: cone('yelD',(x,y,-.35),.1,.03,.5,6,(D(180),0,0))
box('yelD',(0,-.15,.5),(.3,.6,.12),.03); shoot('rel_P04_2',-25,22)
ball('egg',(0,0,.2),.7,2,(1,1,1.35))
random.seed(4)
for i in range(16):
    a=random.uniform(0,6.28); z=random.uniform(-.5,.9); r=.72*math.sqrt(max(.05,1-((z-.2)/0.95)**2))
    shard('basalt',(r*math.cos(a),r*math.sin(a),z),.14,.22,(D(90),0,a+D(90)),4)
cyl('basalt',(0,0,-.75),.75,.2,8); shoot('rel_P04_3',-20,18)
ball('obs',(-.35,0,.3),.55,2); ball('obs',(.35,0,.3),.55,2); cone('obs',(0,0,-.35),.86,.05,1.2,10,(D(180),0,0))
for (x,z,r) in [(-.25,.3,.0),(.1,.0,.6),(.3,.45,-.4)]: box('lava',(x,-.53,z),(.07,.05,.45),0,(0,r,0))
ball('obsL',(-.45,-.35,.55),.12,1); shoot('rel_P04_4',-15,12)
# ---- Pozo 5 · Glaciar Abisal ----
box('ice',(0,0,0),(1.3,1.3,1.3),.12,(D(12),D(8),D(20))); box('iceD',(0,0,0),(.7,.7,.7),.06,(D(12),D(8),D(20))); shard('ice',(.75,-.55,-.6),.12,.4,(0,D(-30),0)); shoot('rel_P05_1',-25,25)
for i in range(7):
    a=D(-60+i*24); box('scarf' if i%2==0 else 'scarfL',(1.0*math.cos(a),1.0*math.sin(a)*.6,.0),(.42,.32,.28),.04,(0,0,a+D(90)))
for i in range(3): box('scarf' if i%2==0 else 'scarfL',(.42,-.6-i*.36,-.35-i*.12),(.36,.36,.22),.04,(D(20),0,D(10)))
for x,y in [(.0,.0),(.6,-.3),(-.5,.3)]: shard('ice',(x,y,.18),.08,.25,(0,0,0),4)
shoot('rel_P05_2',-20,35)
box('ice',(0,0,0),(1.9,.7,1.5),.1); 
for i in range(9):
    a=i*.7; r=.62*math.exp(-a*.22); ball('egg' if i%2 else 'basalt',(r*math.cos(a),-.36,r*math.sin(a)),.32*math.exp(-a*.18),1)
shoot('rel_P05_3',-15,10)
ball('sapph',(0,0,.55),.62,1,(1,.85,1.25)); ball('sapphL',(0,-.3,.45),.4,1,(1,.6,1.2)); ball('sapph',(0,0,1.45),.4,1)
cone('beak',(0,-.42,1.42),.1,0,.32,4,(D(90),0,0)); ball('eye',(-.14,-.33,1.56),.06,1); ball('eye',(.14,-.33,1.56),.06,1)
for s in (-1,1): ball('sapph',(s*.6,0,.6),.14,1,(1,1.4,3.2),(0,D(s*-15),0)); ball('beak',(s*.22,-.2,-.25),.16,1,(1,1.6,.5))
shoot('rel_P05_4',-22,14)
# ---- Pozo 6 · Ruinas Preciosas ----
ball('clay',(0,0,0),.7,2,(1.4,.9,.9)); ball('clay',(-.85,0,.45),.38,1); cone('clayD',(-1.25,0,.45),.12,0,.3,6,(0,D(-90),0))
cone('clay',(.95,0,.2),.25,.05,.8,6,(0,D(70),0)); cyl('clayD',(1.35,0,.33),.08,.1,6,(0,D(70),0))
for x in (-.2,.2,.5): cyl('clayD',(x,-.6,.15),.07,.06,6,(D(90),0,0))
ball('eye',(-.95,-.3,.55),.06,1); box('clayD',(0,-.62,-.2),(.9,.03,.06),0); shoot('rel_P06_1',-15,16)
hull('flint',[(0,0,1.6),(.42,0,.4),(-.42,0,.4),(0,.12,.6),(0,-.12,.6),(.22,0,0),(-.22,0,0)]); hull('flintL',[(0,-.13,1.5),(.3,-.1,.5),(-.15,-.13,.55),(0,-.1,.9)])
cyl('wood2',(0,0,-.6),.16,1.3,8); 
for z in (-.05,.1,.25): torus('fiber',(0,0,z),.19,.05)
shoot('rel_P06_2',-25,10)
ball('jade',(0,0,0),.95,2,(1,.35,1.25)); 
for x,z in [(-.35,.25),(.35,.25)]: box('eye',(x,-.33,z),(.3,.1,.14),.02)
box('jadeL',(0,-.36,-.1),(.14,.1,.45),.02); box('eye',(0,-.33,-.55),(.4,.1,.08),.02)
for i in range(14):
    a=random.uniform(0,6.28); r=random.uniform(.3,.85); box('jadeL',(r*math.cos(a)*.95,-.3,r*math.sin(a)*1.1),(.14,.05,.14),.01,(0,a,0))
box('voidD',(.55,-.34,-.75),(.3,.12,.03),0,(0,D(40),0)); shoot('rel_P06_3',-10,8)
for i in range(4): box('gold' if i%2==0 else 'goldD',(i*.04,0,i*.13),(1.3,1.6,.1),.02,(0,0,D(i*4-6)))
for j in range(4):
    for k2 in range(3): box('goldD',(-.4+k2*.4,-.55+j*.36,.47),(.22,.12,.03),0)
cyl('gold',(-.66,-.6,.2),.06,.6,6); cyl('gold',(-.66,.6,.2),.06,.6,6); shoot('rel_P06_4',-25,40)
# ---- Pozo 7 · Fosa Radiactiva ----
box('ti',(0,0,0),(1.5,.12,1.0),.18); cyl('tiD',(-.55,-.07,.32),.1,.14,10,(D(90),0,0))
for i in range(5): torus('tiD',(-.55-.2*i,0,.55+.22*i),.09,.03,(0,D(90*(i%2)),0))
for x,z in [(.2,.1),(.45,-.2),(-.1,-.3)]: ball('scorch',(x,-.07,z),.2,1,(1,.2,.7))
for i in range(4): box('scorch',(-.1+i*.18,-.07,.2),(.1,.02,.08),0)
shoot('rel_P07_1',-15,10)
box('hazard',(0,0,0),(1.1,.6,1.5),.1); box('voidD',(0,-.31,.25),(.8,.04,.65),.03); box('face',(0,-.33,.25),(.66,.02,.5),.01)
box('fire',(.2,-.35,.22),(.04,.02,.5),0,(0,D(-60),0)); cyl('tiD',(-.3,-.32,-.45),.12,.05,8,(D(90),0,0)); cyl('tiD',(.3,-.32,-.45),.12,.05,8,(D(90),0,0))
cyl('tiD',(.35,0,.95),.07,.6,6); ball('tiD',(.35,0,1.25),.1,1); shoot('rel_P07_2',-22,14)
cyl('lead',(0,0,0),.48,1.6,8,(0,0,0),.05); cyl('lead',(0,0,.9),.36,.25,8); cyl('lead',(0,0,-.9),.52,.2,8)
box('glow',(0,-.4,0),(.32,.2,.95),.03)
for z in (-.3,0,.3): box('lead',(0,-.47,z),(.36,.06,.06),0)
ball('glow',(0,0,1.1),.12,1); shoot('rel_P07_3',-22,14)
cyl('lead',(0,0,0),.5,1.7,12,(0,0,0),.04); 
for z in (-.5,0,.5): torus('glow',(0,0,z),.52,.07,(0,0,0),16,6)
cyl('tiD',(0,0,.98),.42,.26,12); cyl('tiD',(0,0,-.98),.42,.26,12); cyl('glowD',(0,0,1.15),.15,.1,8); cyl('tiD',(.25,0,1.2),.06,.2,6)
shoot('rel_P07_4',-22,16)
# ---- Pozo 8 · Abismo del Vacío ----
hull('voidG',[(-1,0,-.6),(.9,0,-.7),(1.1,0,.2),(.2,0,1.1),(-.8,0,.7),(-.9,.12,0),(.3,.15,.1),(.1,-.15,.3)]); hull('voidL',[(-.5,-.16,.5),(.1,-.16,.9),(-.2,-.17,.2)]); hull('voidD',[(.4,-.15,-.4),(.9,-.14,-.5),(.7,-.15,0)])
shoot('rel_P08_1',-20,16)
cyl('voidD',(0,0,0),.85,.3,16,(D(90),0,0),.03); cyl('voidG',(0,-.16,0),.3,.1,8,(D(90),0,0))
for i in range(12): a=D(i*30); box('voidD',(1.0*math.sin(a),0,1.0*math.cos(a)),(.28,.3,.3),.03,(0,a,0))
for i in range(6): a=D(i*60+15); box('voidL',(.55*math.sin(a),-.17,.55*math.cos(a)),(.08,.04,.3),0,(0,a,0))
shoot('rel_P08_2',-15,12)
cone('jar',(0,0,.45),.55,.06,.8,8); cone('jar',(0,0,-.45),.06,.55,.8,8); cone('sand',(0,0,.62),.38,.05,.45,8)
cyl('voidD',(0,0,.92),.7,.12,8); cyl('voidD',(0,0,-.92),.7,.12,8)
for a in (45,135,225,315): cyl('voidG',(.55*math.cos(D(a)),.55*math.sin(D(a)),0),.06,1.8,6)
for z in (.15,.3,.5): ball('sand',(0,0,z),.04,0)
shoot('rel_P08_3',-20,16)
ph=(1+5**.5)/2; pts=[]
for x in (-1,1):
    for y in (-1,1):
        for z in (-1,1): pts.append((x,y,z))
for a in (-1,1):
    for b in (-1,1): pts+= [(0,a/ph,b*ph),(a/ph,b*ph,0),(a*ph,0,b/ph)]
o=hull('voidG',[(x*.6,y*.6,z*.6) for x,y,z in pts]); o.rotation_euler=(D(20),D(10),D(30))
for i in range(6): a=D(i*60); shard('voidL',(1.3*math.cos(a),1.3*math.sin(a)*.4,.0),.06,.18,(D(90),0,a-D(90)),4)
shoot('rel_P08_4',-20,18)
# ---- Pozo 9 · Fragua Solar ----
ball('sun',(0,0,0),.9,2,(1,.32,1)); torus('brass',(0,0,0),.9,.09,(D(90),0,0),16,6); cyl('brass',(0,0,-1.1),.08,.4,6); cyl('brass',(0,0,-1.3),.2,.08,8)
ball('fire',(0,-.3,0),.12,1); shoot('rel_P09_1',-10,10)
box('topaz',(0,0,.55),(1.6,.62,.36),.06); hull('topaz',[(.8,-.31,.73),(.8,.31,.73),(.8,-.31,.4),(.8,.31,.4),(1.35,0,.7),(1.3,0,.62)])
box('topazD',(0,0,.1),(.62,.42,.6),.04); box('topazD',(0,0,-.3),(1.15,.7,.24),.05); box('sun',(-.2,-.32,.55),(.6,.02,.08),0)
shoot('rel_P09_2',-28,18)
mesh('pr',[(-.7,-.4,-.9),(.7,-.4,-.9),(0,.6,-.9),(-.7,-.4,.9),(.7,-.4,.9),(0,.6,.9)],[(0,1,2),(3,5,4),(0,3,4,1),(1,4,5,2),(2,5,3,0)],'topaz').rotation_euler=(D(90),0,0)
for i in range(5): a=D(-40+i*20); box('sun',(1.0+.5*math.cos(a),-.2,.5*math.sin(a)+.1),(.6,.03,.07),0,(0,-a,0))
cyl('topazD',(0,0,-1.0),.85,.15,8); shoot('rel_P09_3',-20,14)
for i in range(9):
    t=i/8; z=-1+t*2.1; w=.18+.5*math.sin(math.pi*t*.95); 
    for s in (-1,1): box('fire' if i<5 else 'fireL',(s*w*.5,0,z),(w,.06,.22),.02,(0,D(s*-35),0))
cyl('fireL',(0,0,0),.05,2.3,6); ball('sun',(0,0,1.15),.1,1); shoot('rel_P09_4',-15,12)
# ---- Pozo 10 · Dimensión Cósmica ----
cyl('jar',(0,0,0),.6,1.4,10,(0,0,0),.03); cyl('cork',(0,0,.85),.42,.35,8); cyl('jar',(0,0,.68),.5,.08,10)
random.seed(10)
for i in range(14): ball(['neb1','neb2','star'][i%3],(random.uniform(-.38,.38),random.uniform(-.38,.38),random.uniform(-.5,.5)),random.uniform(.05,.12),1)
shoot('rel_P10_1',-20,18)
box('foil',(-.45,0,0),(1.0,.08,1.2),.04,(0,D(8),0)); box('tiD',(.25,0,0),(.4,.1,.12),0)
box('panel',(.95,0,0),(1.0,.05,.8),.01)
for i in range(3): box('ti',(.62+i*.33,-.04,0),(.02,.02,.8),0)
box('ti',(.95,-.04,0),(1.0,.02,.02),0); 
for x,z in [(-.6,.3),(-.3,-.35),(-.7,-.2)]: cyl('char',(x,-.06,z),.07,.04,6,(D(90),0,0))
shoot('rel_P10_2',-20,14)
cyl('tiD',(0,0,-.7),1.0,.22,12,(0,0,0),.03); cyl('holo',(0,0,-.57),.85,.04,24)
for r,a,z in [(0,0,.2),(.5,.4,.45),(.65,2.1,.05),(.4,3.5,.65),(.7,4.6,.3),(.3,5.5,-.1),(.55,1.3,.75)]:
    x,y=r*math.cos(a),r*math.sin(a); ball('star',(x,y,z),.11 if r else .2,1); cyl('holo',(x,y,(z-.57)/2-.28),.015,z+.57,4)
torus('holo',(0,0,.25),.75,.02,(D(70),0,D(20)),24,4); shoot('rel_P10_3',-20,22)
ball('jar',(0,0,0),.95,2); ball('blackH',(0,0,0),.32,2); torus('ringO',(0,0,0),.55,.06,(D(75),0,D(15)),24,6); cyl('cork',(0,0,1.0),.3,.25,8); cyl('jar',(0,0,-.98),.6,.1,10)
shoot('rel_P10_4',-15,12)
print('LISTO')
