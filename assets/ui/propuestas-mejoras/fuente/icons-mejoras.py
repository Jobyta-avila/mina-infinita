import bpy,math,os,numpy as np
from mathutils import Vector,Matrix,Euler
S=os.path.dirname(bpy.data.filepath); OUT=S+"/out/"
sc=bpy.context.scene
remap={}
for i in list(bpy.data.images):
    if i.source=='FILE':
        p=S+"/"+os.path.basename(i.filepath.replace("\\","/"))
        if os.path.isfile(p): remap[i]=bpy.data.images.load(p)
for mm in bpy.data.materials:
    if mm.node_tree:
        for x in mm.node_tree.nodes:
            if x.type=='TEX_IMAGE' and x.image in remap: x.image=remap[x.image]
for o in bpy.data.objects: o.hide_render=True
C=bpy.data.collections.new("ICO"); sc.collection.children.link(C)
def hexc(h):
    h=h.lstrip('#'); r=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(((c/12.92) if c<=.04045 else ((c+.055)/1.055)**2.4) for c in r)+(1,)
def mat(n,h,e=0,rough=.65,metal=0):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED')
    b.inputs["Base Color"].default_value=hexc(h); b.inputs["Roughness"].default_value=rough; b.inputs["Metallic"].default_value=metal
    if e: b.inputs["Emission Color"].default_value=hexc(h); b.inputs["Emission Strength"].default_value=e
    return m
M=dict(gold=mat('g','#F2B33D',.12,.4),goldD=mat('gd','#C9822B',.05),goldL=mat('gl','#FFD978',.2,.4),vio=mat('v','#8E4FE0',.25,.3),vioL=mat('vl','#C79BFF',.35,.3),cy=mat('c','#45D6CC',.3,.3),
 wood=mat('w','#9A5F3A'),woodD=mat('wd','#6B3F2B'),paper=mat('p','#FFE9C2',.1),red=mat('r','#B8433F'),redD=mat('rd','#7E2B33'),iron=mat('i','#4A4560'),rose=mat('ro','#E8637A',.1),stone=mat('s','#8F86A3'),teal=mat('t','#2F8F8A'))
def mesh(n,v,f,m):
    me=bpy.data.meshes.new(n); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new(n,me); C.objects.link(o); me.materials.append(M[m]); return o
def add(op,m,bev=0,**k):
    op(**k); o=bpy.context.object
    for c in list(o.users_collection): c.objects.unlink(o)
    C.objects.link(o); o.data.materials.clear(); o.data.materials.append(M[m])
    if bev:
        b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
P=bpy.ops.mesh
def box(m,loc,dim,bev=.06,rot=(0,0,0)):
    o=add(P.primitive_cube_add,m,0,size=1,location=loc,rotation=rot); o.scale=dim
    bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.select_set(False)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
def cyl(m,loc,r,d,n=10,rot=(0,0,0),bev=0): return add(P.primitive_cylinder_add,m,bev,vertices=n,radius=r,depth=d,location=loc,rotation=rot)
def shard(m,loc,r,h,rot=(0,0,0),n=6):
    v=[];f=[]
    for k in range(n): a=2*math.pi*k/n; v.append((r*.72*math.cos(a),r*.72*math.sin(a),0))
    for k in range(n): a=2*math.pi*k/n; v.append((r*math.cos(a),r*math.sin(a),h*.62))
    v.append((0,0,h)); 
    for k in range(n): j=(k+1)%n; f.append((k,j,n+j,n+k)); f.append((n+k,n+j,2*n))
    f.append(tuple(reversed(range(n))))
    o=mesh('sh',v,f,m); o.location=loc; o.rotation_euler=rot; return o
def model(names,rot=(0,0,0)):
    r=[];root=bpy.data.objects.new('root',None); C.objects.link(root)
    for n in names:
        s=bpy.data.objects[n]; o=bpy.data.objects.new('m',s.data); C.objects.link(o)
        o.matrix_world=Matrix.Diagonal(s.matrix_world.to_scale().to_4d()) if s.parent is None else s.parent.matrix_world.inverted()@s.matrix_world
        o.parent=root; r.append(o)
    root.rotation_euler=rot; return r+[root]
def fbx(n,tex,em,emc,mk='MascaraCaverna.png'):
    before=set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=S+"/src/"+n+".fbx"); r=[]
    m=bpy.data.materials.new(n); m.use_nodes=True; nt=m.node_tree; b=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED')
    t=nt.nodes.new("ShaderNodeTexImage"); t.image=bpy.data.images.load(S+"/"+tex); t.interpolation='Closest'
    nt.links.new(t.outputs[0],b.inputs["Base Color"]); b.inputs["Roughness"].default_value=.5
    if em:
        k=nt.nodes.new("ShaderNodeTexImage"); k.image=bpy.data.images.load(S+"/"+mk); nt.links.new(k.outputs[0],b.inputs["Emission Strength"]); b.inputs["Emission Color"].default_value=hexc(emc)
    for o in set(bpy.data.objects)-before:
        for c in list(o.users_collection): c.objects.unlink(o)
        C.objects.link(o); r.append(o)
        if o.type=='MESH': o.data.materials.clear(); o.data.materials.append(m)
    return r
def clear():
    for o in list(C.objects): bpy.data.objects.remove(o,do_unlink=True)
# luces y camara
def light(loc,e,col,sz=4):
    l=bpy.data.lights.new('L','AREA'); l.energy=e; l.color=col; l.size=sz; o=bpy.data.objects.new('L',l); sc.collection.objects.link(o); o.location=loc; o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
light((-5,-6,8),640,(1,.93,.8)); light((6,-5,2),170,(.62,.6,1)); light((2,6,6),260,(.7,.95,1))
w=bpy.data.worlds.new('W'); w.use_nodes=True; next(x for x in w.node_tree.nodes if x.type=='BACKGROUND').inputs[0].default_value=(.75,.72,.9,1); next(x for x in w.node_tree.nodes if x.type=='BACKGROUND').inputs[1].default_value=.55; sc.world=w
cd=bpy.data.cameras.new('K'); cd.type='ORTHO'; cam=bpy.data.objects.new('K',cd); sc.collection.objects.link(cam); sc.camera=cam
sc.render.resolution_x=sc.render.resolution_y=512; sc.render.resolution_percentage=100; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
try: sc.render.engine='BLENDER_EEVEE'
except: pass
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
def shoot(name,az=-25,el=18,ink=9,pad=1.16):
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
    pts=[]
    for o in C.objects:
        if o.type=='MESH':
            e=o.evaluated_get(dg); me=e.to_mesh(); pts+=[o.matrix_world@v.co for v in me.vertices]; e.to_mesh_clear()
    a,e=math.radians(az),math.radians(el); d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))
    q=(-d).to_track_quat('-Z','Y'); R=q.to_matrix(); X,Y=R.col[0],R.col[1]
    xs=[p.dot(X) for p in pts]; ys=[p.dot(Y) for p in pts]; cx,cy=(max(xs)+min(xs))/2,(max(ys)+min(ys))/2
    c=sum(pts,Vector())/len(pts); ctr=X*cx+Y*cy+d*c.dot(d); s=max(max(xs)-min(xs),max(ys)-min(ys))
    # escalar luces: normalizar el objeto a tamano 2
    k=2.4/s; root=bpy.data.objects.new('N',None); C.objects.link(root)
    for o in C.objects:
        if o is not root and o.parent is None: o.parent=root
    root.scale=(k,)*3; root.location=-ctr*k
    cam.location=d*20; cam.rotation_euler=q.to_euler(); cd.ortho_scale=2.4*pad
    sc.render.filepath=OUT+name+".png"; bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(OUT+name+".png"); W,H=im.size; A=np.array(im.pixels[:],dtype=np.float32).reshape(H,W,4)
    al=A[...,3]; D=al.copy()
    for dx in range(-ink,ink+1):
        for dy in range(-ink,ink+1):
            r2=dx*dx+dy*dy
            if r2<=ink*ink:
                D=np.maximum(D,np.roll(np.roll(al,dy,0),dx,1))
    inkc=np.array([0x24/255,0x1D/255,0x30/255]); out=np.zeros_like(A); out[...,:3]=A[...,:3]*al[...,None]+inkc*(1-al[...,None]); out[...,3]=D
    out=out.reshape(H//2,2,W//2,2,4).mean((1,3)) 
    n=bpy.data.images.new('o',W//2,H//2,alpha=True); n.pixels=out.ravel().tolist(); n.filepath_raw=OUT+name+".png"; n.file_format='PNG'; n.save(); clear(); print("OK",name)
R90=(math.pi/2,0,0)
# ---- iconos del menu de Mejoras ----
def prism(m,pts,d,loc=(0,0,0),bev=.05,rot=(0,0,0)):
    n=len(pts); v=[(x,-d/2,z) for x,z in pts]+[(x,d/2,z) for x,z in pts]
    f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n)]
    o=mesh('pr',v,f,m); o.location=loc; o.rotation_euler=rot
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=1
    return o
def coin(x,y,z,tilt=0):
    cyl('goldD',(x,y,z),.62,.2,10,(0,tilt,.3),.05); cyl('goldL',(x,y,z+.1),.48,.06,10,(0,tilt,.3))
# Poder: pico sobre un estallido
r=model(['PicoTier2'],(0,math.radians(38),0)); bpy.context.view_layer.update()
ms=[o.matrix_world@Vector(c) for o in r if o.type=='MESH' for c in o.bound_box]; lo=Vector([min(p[i] for p in ms) for i in range(3)]); hi=Vector([max(p[i] for p in ms) for i in range(3)]); c=(lo+hi)/2; L=max(hi-lo)
st=[]
for k in range(16): a=math.pi*2*k/16+.1; q=(L*.54 if k%4==0 else L*.46) if k%2==0 else L*.29; st.append((q*math.cos(a),q*math.sin(a)))
prism('gold',st,L*.06,(c.x,hi.y+L*.12,c.z),0); prism('goldL',[(x*.68,z*.68) for x,z in st],L*.06,(c.x,hi.y+L*.07,c.z),0); shoot('ico_power',-10,8)
# Velocidad: rayo con esquirlas
bolt=[(.2,1.15),(-.62,-.02),(-.1,-.02),(-.34,-1.1),(.66,.26),(.12,.26),(.62,1.15)]
prism('goldL',bolt,.34); prism('cy',[(-1.25,.5),(-.72,.62),(-.8,.44)],.16,bev=0); prism('cy',[(-1.5,.02),(-.86,.12),(-.92,-.08)],.16,bev=0); prism('cy',[(-1.25,-.5),(-.62,-.38),(-.7,-.58)],.16,bev=0); shoot('ico_speed',-18,8)
# Valor: pila de monedas con gema
for x,y,n in((-.55,0,3),(.6,.1,2)):
    for i in range(n): coin(x+.04*(i%2),y,i*.24)
shard('vio',(.0,-.62,-.1),.36,1.0,(0,.1,0)); shard('vioL',(.42,-.7,-.1),.2,.55,(0,.45,0)); shoot('ico_value',-12,24)
# Capacidad: mochila rebosante
r=model(['Acc_Backpack_Explorer']+['Acc_Backpack_Explorer_'+x for x in('Cuerda','Cuero_Marron','Metal_Claro')]); bpy.context.view_layer.update()
ms=[o.matrix_world@Vector(c) for o in r if o.type=='MESH' for c in o.bound_box]; lo=Vector([min(p[i] for p in ms) for i in range(3)]); hi=Vector([max(p[i] for p in ms) for i in range(3)]); c=(lo+hi)/2; L=max(hi-lo)
for x,h,m,t in((-.2,.36,'cy',-.35),(.0,.46,'vioL',0),(.21,.34,'goldL',.4)): shard(m,(c.x+x*L,c.y,hi.z-L*.1),L*.1,L*h,(0,t,0))
shoot('ico_capacity',-28,14)
# Regenerar: bloque dentro de una flecha que da la vuelta
fbx('Block_Quartz_v2','PaletaCaverna.png',0,''); bpy.context.view_layer.update()
ms=[o.matrix_world@v.co for o in C.objects if o.type=='MESH' for v in o.data.vertices]; lo=Vector([min(p[i] for p in ms) for i in range(3)]); hi=Vector([max(p[i] for p in ms) for i in range(3)]); c=(lo+hi)/2; L=max(hi-lo)
def arc(a0,a1,ri,ro,n=9):
    A=[a0+(a1-a0)*i/n for i in range(n+1)]; return [(ro*math.cos(a),ro*math.sin(a)) for a in A]+[(ri*math.cos(a),ri*math.sin(a)) for a in reversed(A)]
rz=math.radians(-35); d=Vector((math.sin(rz),-math.cos(rz),0))
for s in (0,math.pi):
    prism('cy',arc(s+.35,s+2.45,L*.86,L*1.06),L*.16,c,0,(0,0,rz)); a=s+2.45; e=a+.42
    prism('cy',[(L*.72*math.cos(a),L*.72*math.sin(a)),(L*1.2*math.cos(a),L*1.2*math.sin(a)),(L*.96*math.cos(e),L*.96*math.sin(e))],L*.16,c,0,(0,0,rz))
shoot('ico_regen',-35,20)
# Titulo: yunque
box('stone',(0,0,-.75),(1.3,.9,.3),.08); box('iron',(0,0,-.35),(.7,.6,.6),.08); prism('stone',[(-1.35,.42),(-.7,-.12),(.75,-.12),(1.0,.05),(1.0,.46),(-.6,.46)],.8); box('goldL',(.1,0,.5),(1.2,.6,.08),.02); shard('vioL',(.15,-.1,.52),.22,.7,(0,.15,0)); shoot('ico_forge',-25,16)
for t in range(1,11):
    n='PicoTier%d'%t
    if n in bpy.data.objects: model([n],(0,math.radians(38),0)); shoot('pico_%d'%t,-18,10)
    else: print('FALTA',n)
fs=['ico_power','ico_speed','ico_value','ico_capacity','ico_regen','ico_forge']+['pico_%d'%t for t in range(1,11)]; fs=[f+'.png' for f in fs if os.path.exists(OUT+f+'.png')]; n=8; r=math.ceil(len(fs)/n); Z=np.zeros((r*256,n*256,4),np.float32); Z[...]=(.16,.15,.22,1)
for i,f in enumerate(fs):
    im=bpy.data.images.load(OUT+f); a=np.array(im.pixels[:],dtype=np.float32).reshape(256,256,4); y=(r-1-i//n)*256; x=i%n*256
    Z[y:y+256,x:x+256,:3]=a[...,:3]*a[...,3:]+Z[y:y+256,x:x+256,:3]*(1-a[...,3:])
q=bpy.data.images.new('s',n*256,r*256); q.pixels=Z.ravel().tolist(); q.filepath_raw=S+'/hoja2.png'; q.file_format='PNG'; q.save(); print("OK",fs)
