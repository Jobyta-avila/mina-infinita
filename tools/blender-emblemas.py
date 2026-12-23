# Emblemas de Roblox (medallas de 512x512 con fondo transparente). Uso, uno o varios a la vez:
#   blender -b --factory-startup -P tools/blender-emblemas.py -- Inicio_Entrar Inicio_Mina ...
# Sale en assets/ui/emblemas/<id>.png. La medalla mira a -Y; radio 5. El color del aro es la rareza.
import sys
BASE="C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/"
exec(open(BASE+"assets/marketing/propuestas-2026-12-21/scripts/pi_lib.py",encoding="utf8").read())
OUT=BASE+"assets/ui/emblemas/"
R=5.0
RAREZA={ # aro claro, aro, canto oscuro, remache
 "Comun":("#ffc27a","#d98a45","#8a4a2a","#ffe3a8"),
 "PocoComun":("#a8f58a","#4fc05a","#1f7048","#f4ffb0"),
}
def lathe(name,prof,m,n=32,mats=None):
    """gira el perfil (radio, y) alrededor del eje Y"""
    bm=bmesh.new(); rings=[[bm.verts.new((r*math.cos(2*math.pi*k/n),y,r*math.sin(2*math.pi*k/n))) for k in range(n)] for r,y in prof]
    for i,(a,b) in enumerate(zip(rings,rings[1:])):
        for k in range(n):
            f=bm.faces.new((a[k],a[(k+1)%n],b[(k+1)%n],b[k])); f.material_index=(mats or [0]*99)[i]
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=obj(name,me,None)
    for x in (m if isinstance(m,list) else [m]): me.materials.append(x)
    return o
def flat(name,pts,m,y,thick=0):
    """polígono en el plano XZ, mirando a la cámara; thick lo extruye hacia atrás"""
    bm=bmesh.new(); f=bm.faces.new([bm.verts.new((x,y,z)) for x,z in pts])
    if thick:
        e=bmesh.ops.extrude_face_region(bm,geom=[f]); bmesh.ops.translate(bm,vec=(0,thick,0),verts=[v for v in e["geom"] if isinstance(v,bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if not thick and bm.faces[:][0].normal.y>0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=obj(name,me,m)
    if thick: b=o.modifiers.new("b","BEVEL"); b.width=.09; b.segments=2
    return o
def spark(x,z,r,c="#fff3bf",y=-1.7,k=1.6):
    flat("Brillo",[(x+(r if i%2==0 else r*.26)*math.sin(i*math.pi/4),z+(r if i%2==0 else r*.26)*math.cos(i*math.pi/4)) for i in range(8)],mat(c,k),y)
def medal(rar,c1,c2,rays=12,glowc=None,cz=0):
    a,b,c,d=RAREZA[rar]
    lathe("Aro",[(4.0,.55),(4.0,-.25),(4.22,-.62),(4.62,-.62),(4.96,-.2),(4.96,.6)],[mat(b,.05,.35,.25),mat(a,.12,.3,.2),mat(c,.02,.5,.2)],32,[2,1,0,1,2])
    lathe("Filo",[(3.78,.5),(3.78,-.02),(4.02,-.1),(4.02,.5)],mat(c,.02,.5,.2),32)
    for i in range(4):
        t=math.radians(45+90*i); x,z=4.42*math.cos(t),4.42*math.sin(t)
        bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=.3); me=bpy.data.meshes.new("Remache"); bm.to_mesh(me); bm.free()
        o=obj("Remache",me,mat(d,.35,.25)); o.location=(x,-.62,z)
    lathe("Fondo",[(0.001,.45),(4.0,.45)],mat(c1,.35,.9),48)
    for i in range(rays):
        t0=2*math.pi*(i+.25)/rays; t1=t0+math.pi/rays
        flat("Rayo",[(0,cz)]+[(3.98*math.cos(t),3.98*math.sin(t)) for t in (t0,(t0+t1)/2,t1)],mat(c2,.45,.9),.42)
    if glowc:
        for r,k,y in ((2.5,.5,.38),(1.75,.8,.34)): flat("Halo",[(r*math.cos(i*math.pi/8),cz+r*math.sin(i*math.pi/8)) for i in range(16)],mat(glowc[0 if r>2 else 1],k,.9),y)
def ground(c,z=-2.2,c2=None):
    pts=[(math.sqrt(3.98**2-z*z)*s,z) for s in (-1,1)]; t0=math.asin(z/3.98)
    arc=[(3.98*math.cos(t),3.98*math.sin(t)) for t in [t0-(math.pi+2*t0)*i/14 for i in range(15)]]
    flat("Suelo",arc,mat(c,.12,.9),.3)
    if c2:
        rnd=random.Random(3)
        for i in range(9):
            x=-3.1+i*.78; w=rnd.uniform(.35,.6); h=rnd.uniform(.12,.4)
            o=box("Piedra",(w*2,.7,h*2),mat(c2,.08,.9),(x,.1,z-.02),(0,rnd.uniform(-9,9),0),None,.12,1,smooth=False)
def fit(f,size,loc,rot,emit=None,sub=""):
    """modelo del juego centrado, con su lado mayor = size; rot: inclinación (X), giro en pantalla (Y) y vuelta sobre sí (Z)"""
    e=model(sub+f,(0,0,0),(0,0,0),1,emit)
    p=[v.co for o in _c[sub+f] for v in o.data.vertices]; lo=V([min(q[i] for q in p) for i in range(3)]); hi=V([max(q[i] for q in p) for i in range(3)])
    s=size/max(hi-lo); e.matrix_world=Matrix.Translation(loc)@Matrix.Rotation(math.radians(rot[1]),4,"Y")@Matrix.Rotation(math.radians(rot[0]),4,"X")@Matrix.Rotation(math.radians(rot[2]),4,"Z")@Matrix.Scale(s,4)@Matrix.Translation(-(lo+hi)/2); return e
def lift(e,k):
    """aclara un modelo con textura: su propio color, como luz"""
    for o in e.children:
        for s in o.material_slots:
            nt=s.material.node_tree; b=next(n for n in nt.nodes if n.type=="BSDF_PRINCIPLED"); l=b.inputs["Base Color"].links
            if l: nt.links.new(l[0].from_socket,b.inputs["Emission Color"])
            else: b.inputs["Emission Color"].default_value=b.inputs["Base Color"].default_value
            for q in list(b.inputs["Emission Strength"].links): nt.links.remove(q)
            b.inputs["Emission Strength"].default_value=k
def tint(e,table):
    """pone un material de color plano a las piezas de un kit sin textura, por el nombre de la pieza"""
    for k in e.children:
        for key,m in table.items():
            if key.lower() in k.name.lower():
                k.data=k.data.copy(); k.data.materials.clear(); k.data.materials.append(m); break
        else: print("@@ sin color",k.name,[s.material.name for s in k.material_slots if s.material])
def coin(loc,r,rot,face=True):
    e=empty("Moneda",loc,rot); g,gl,gd=mat("#f2ad35",.12,.35,.3),mat("#ffdc7a",.25,.3,.2),mat("#c47a24",.05,.5,.3)
    o=lathe("Canto",[(r*.8,.02),(r*.8,-.14*r),(r*.9,-.2*r),(r*.99,-.13*r),(r*.99,.13*r),(r*.9,.2*r),(0.001,.2*r)],[gl,g,gd],12,[1,0,0,2,0,1]); o.parent=e
    o=lathe("Cara",[(0.001,-.06*r),(r*.81,-.06*r)],g,12); o.parent=e
    if face:
        for n,s,l,ro in (("Mango",(.15*r,.16*r,1.05*r),(-.08*r,-.12*r,-.1*r),(0,42,0)),("Cabeza",(.78*r,.18*r,.2*r),(.24*r,-.13*r,.27*r),(0,42,0))):
            box(n,s,gl,l,ro,e,.03*r,1)
    return e

def Inicio_Entrar():
    medal("Comun","#2f8fd0","#58b7ea",12,("#ff9a6b","#ffc59a"),-.3)
    ground("#5fae52",-2.35,"#7f8aa0")
    e=fit("Acc_Hat_ClassicMiner",5.7,(0,-1.8,-.45),(14,-4,28),None,"accesorios/")
    tint(e,COL)
    for x,z,r in ((-2.75,2.05,.5),(2.7,2.3,.62),(3.0,-.6,.34),(-3.05,.1,.34)): spark(x,z,r)
def Inicio_Mina():
    medal("Comun","#4a3a86","#6350ac",12)
    rock,rock2=mat("#77708f",.06,.9),mat("#958db0",.08,.9)
    rnd=random.Random(5)
    for i in range(13): # montaña de rocas alrededor del túnel
        t=math.radians(-12+204*i/12); rr=2.75+.25*(i%2); s=rnd.uniform(1.05,1.45)
        box("Roca",(s,1.2,s),rock2 if i%2 else rock,(rr*math.cos(t)*.95,.0,rr*math.sin(t)*.92-.7),(0,rnd.uniform(-35,35),0),None,.2,1,smooth=False)
    flat("Tunel",[(-1.95,-2.7),(1.95,-2.7),(1.95,1.0),(1.2,1.6),(-1.2,1.6),(-1.95,1.0)],mat("#1c1430",.1,1),-.3)
    flat("Luz1",[(-1.45,-2.7),(1.45,-2.7),(1.45,.5),(.9,1.05),(-.9,1.05),(-1.45,.5)],mat("#7a3d1c",.5,1),-.32)
    flat("Luz2",[(-.95,-2.4),(.95,-2.4),(.95,0),(.55,.45),(-.55,.45),(-.95,0)],mat("#f08a2c",.9,1),-.34)
    flat("Luz3",[(-.5,-2.05),(.5,-2.05),(.5,-.6),(.28,-.3),(-.28,-.3),(-.5,-.6)],mat("#ffe08a",1.3,1),-.36)
    ground("#54405f",-2.45)
    w,wd=mat("#b06f3f",.06,.8),mat("#7a4728",.04,.8)
    for s in (-1,1):
        box("Poste",(.62,.7,3.95),w,(s*2.0,-1.0,-.72),(0,s*-4,0),None,.1,1)
        box("Zapata",(.95,.9,.42),wd,(s*2.12,-1.0,-2.55),None,None,.1,1)
        box("Puntal",(.34,.5,1.3),wd,(s*1.45,-1.0,.92),(0,s*42,0),None,.07,1)
    box("Dintel",(5.1,.85,.72),w,(0,-1.1,1.52),(0,-2,0),None,.12,1)
    for s in (-1,1): box("Fleje",(.3,.98,.84),mat("#4d4766",.05,.4,.5),(s*1.75,-1.1,1.52+s*.06),(0,-2,0),None,.05,1)
    # vía que entra al túnel
    for i,(z,wd2) in enumerate(((-3.3,2.5),(-2.92,2.1),(-2.62,1.75),(-2.38,1.45))): box("Durmiente",(wd2,.3,.2-.03*i),wd,(0,-1.25+.2*i,z),None,None,.04,1)
    for s in (-1,1): flat("Riel",[(s*.92,-3.6),(s*.72,-3.6),(s*.36,-2.1),(s*.45,-2.1)][::s],mat("#c9cfe0",.12,.3,.4),-1.5)
    # farol
    box("Gancho",(.08,.1,.4),mat("#3a3450"),(0,-1.65,1.05),None,None,.02,1)
    box("Vidrio",(.52,.5,.62),mat("#ffd45e",1.7,.3),(0,-1.65,.52),None,None,.08,1)
    for z,s in ((.9,.7),(.17,.66)): box("Tapa",(s,.62,.16),mat("#3a3450",.03,.5,.3),(0,-1.65,z),None,None,.04,1)
    for x,z,r in ((-2.5,2.55,.42),(2.7,2.35,.5)): spark(x,z,r,"#e9dcff")
def Inicio_Mineral():
    medal("Comun","#2b5fa8","#3f80cc",12)
    lift(fit("Block_Copper_v2",3.95,(-.35,-1.6,-.9),(28,0,40)),.55)
    lift(fit("PicoTier1",4.7,(1.35,-5.2,1.45),(0,-38,0)),.35)
    cam=bpy.context.scene.camera
    s=[]
    for r,c,k,y in ((1.15,"#ffb52e",1.0,-4.6),(.7,"#fff7cf",2.0,-4.7)):
        n=9; rnd=random.Random(4)
        flat("Golpe",[(-.35+(r*rnd.uniform(.85,1.2) if i%2==0 else r*.45)*math.sin(i*math.pi/n), .75+(r*rnd.uniform(.85,1.2) if i%2==0 else r*.45)*math.cos(i*math.pi/n)) for i in range(2*n)],mat(c,k),y)
    rnd=random.Random(8)
    for x,z,q in ((-2.3,1.6,.36),(-1.5,2.6,.3),(.2,2.45,.24),(-2.95,.55,.24),(2.55,-1.2,.34),(2.2,-2.3,.26)):
        bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=q)
        for v in bm.verts: v.co*=rnd.uniform(.75,1.2)
        me=bpy.data.meshes.new("Pepita"); bm.to_mesh(me); bm.free(); obj("Pepita",me,mat("#f08a4a",.2,.4)).location=(x,-2.6,z)
def Inicio_Venta():
    medal("Comun","#6a35b8","#8450d6",12,("#a878f0","#c9a6ff"),.2)
    ground("#43246f",-2.5)
    for x,n in ((-1.9,3),(1.95,4),(0,2)):
        for i in range(n): coin((x+(.09 if i%2 else -.06),-1.2-(.5 if x==0 else 0),-2.6+i*.44-(.2 if x==0 else 0)),1.05,(-68,0,20*i),False)
    coin((0,-2.6,.55),2.25,(6,0,-14))
    for x,z,r in ((-2.5,1.9,.55),(2.65,1.95,.42),(1.5,2.75,.4),(-2.9,.1,.3)): spark(x,z,r,y=-4)
def Inicio_Mejora():
    medal("PocoComun","#157a86","#1f9ba0",12,("#54d6c0","#a6f5dc"),0)
    a,b=mat("#ffd24a",.35,.35,.1),mat("#c9812a",.1,.5)
    pts=[(0,1.75),(1.45,.2),(.7,.2),(.7,-1.6),(-.7,-1.6),(-.7,.2),(-1.45,.2)]
    lift(fit("PicoTier2",6.1,(-.35,-1.4,.3),(0,40,0)),.4)
    q=lambda k:[(1.5+x*k,-1.0+z*k) for x,z in pts]
    flat("FlechaB",[(1.5+x*1.0+(.2 if x>0 else -.2 if x<0 else 0),-1.0+z+(.24 if z>1 else -.2)) for x,z in pts],b,-3.6,.5); flat("Flecha",q(1),a,-4.3,.5)
    for x,z,r in ((-2.6,1.75,.6),(-1.5,2.9,.34),(3.15,1.0,.36),(-2.95,-.4,.36)): spark(x,z,r,"#f4ffd0",y=-3.4)
COL={"Metal_Oscuro":mat("#4d4766",.05,.4,.5),"Neon":mat("#fffbe0",3.0),"ClassicMiner":mat("#ffc01f",.28,.4)}
ALL=[Inicio_Entrar,Inicio_Mina,Inicio_Mineral,Inicio_Venta,Inicio_Mejora]
def go(f,px=512,n=32): # con "borrador" en los argumentos: 256 px y 8 muestras
    clear(); _c.clear(); sc=bpy.context.scene
    d=bpy.data.cameras.new("K"); d.type="ORTHO"; d.ortho_scale=10.02; d.clip_end=80; k=bpy.data.objects.new("K",d); k.location=(0,-30,0); k.rotation_euler=(math.pi/2,0,0); sc.collection.objects.link(k); sc.camera=k
    area((-7,-13,11),(0,0,0),1500,(1,.95,.86),5); area((9,-10,1),(0,0,0),380,(.72,.74,1),6); area((0,-5,-10),(0,0,0),200,(1,.8,.7),6); world("#c9c4ea",.55)
    f(); bpy.context.view_layer.update()
    sc.render.engine="BLENDER_EEVEE"; e=sc.eevee
    for a,v in (("taa_render_samples",n),("use_raytracing",False),("use_shadows",True)):
        try: setattr(e,a,v)
        except Exception as x: print("@@",a,x)
    sc.view_settings.view_transform="Standard"; sc.render.film_transparent=True
    sc.render.resolution_x=sc.render.resolution_y=px*2; sc.render.resolution_percentage=100
    sc.render.image_settings.file_format="PNG"; sc.render.image_settings.color_mode="RGBA"
    p=(OUT if px==512 else os.environ["TEMP"].replace("\\","/")+"/")+f.__name__+".png"; sc.render.filepath=p; bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(p,check_existing=False); q=np.empty(4*(px*2)**2,np.float32); im.pixels.foreach_get(q); q=q.reshape(px*2,px*2,4); bpy.data.images.remove(im)
    q[...,:3]*=q[...,3:]; q=q.reshape(px,2,px,2,4).mean((1,3)); al=q[...,3:]; q[...,:3]=np.where(al>0,q[...,:3]/np.maximum(al,1e-4),0)
    l=q[...,:3].mean(2,keepdims=True); q[...,:3]=np.clip(l+(q[...,:3]-l)*1.1,0,1)
    n=bpy.data.images.new("o",px,px,alpha=True); n.pixels.foreach_set(q.ravel()); n.filepath_raw=p; n.file_format="PNG"; n.save(); bpy.data.images.remove(n); print("@@ ok",f.__name__)
if __name__=="__main__":
    want=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    draft="borrador" in want; want=[w for w in want if w!="borrador"]
    for f in ALL:
        if not want or f.__name__ in want: go(f,*((256,8) if draft else ()))
