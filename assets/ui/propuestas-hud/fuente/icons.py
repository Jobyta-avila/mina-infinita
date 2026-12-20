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
# moneda
cyl('goldD',(0,0,0),1,.34,10,R90,.06); cyl('goldL',(0,-.19,0),.8,.06,10,R90); cyl('gold',(0,-.22,0),.66,.06,10,R90)
box('goldL',(0,-.3,-.05),(.13,.12,.85),.03,(0,.75,0)); box('goldL',(.2,-.32,.22),(.75,.12,.16),.05,(0,.75,0)); shoot('ico_money',-22,8)
# cristal de prestigio
shard('vio',(0,0,0),.46,1.75); shard('vioL',(.42,-.1,.02),.27,1.05,(0,.42,0)); shard('vioL',(-.4,-.12,.02),.25,.95,(0,-.45,0)); shard('cy',(.1,-.42,.02),.15,.5,(.35,.15,0)); shoot('ico_crystal',-18,14)
model(['Acc_Backpack_Explorer']+['Acc_Backpack_Explorer_'+x for x in('Cuerda','Cuero_Marron','Metal_Claro')]); shoot('ico_backpack_a',-28,14)
model(['Acc_Backpack_Explorer']+['Acc_Backpack_Explorer_'+x for x in('Cuerda','Cuero_Marron','Metal_Claro')]); shoot('ico_backpack_b',152,14)
model(['Portal']); shoot('ico_portal',-12,62)
model(['Prop_MinerLamp']); shoot('ico_lantern',-25,15)
for t in (1,2,3): model(['PicoTier%d'%t],(0,math.radians(38),0)); shoot('ico_pick%d'%t,-18,10)
for n in ('Basalt','Obsidian','Magma','Cryocrystal','Jade','Plutonium','DarkAmethyst','SolarRuby','Singularity'): model(['Block_'+n]); shoot('min_'+n.lower(),-35,28)
for n,e,c in (('Quartz',0,''),('Amethyst',1,'#8C3CFF'),('Emerald',1,'#28FF4B')): fbx('Block_%s_v2'%n,'PaletaCaverna.png',e,c); shoot('min_'+n.lower(),-35,28)
fbx('Block_Copper_v2','PaletaSuperficie.png',0,''); shoot('min_copper',-35,28)
fbx('Block_Gold_v2','PaletaAurea.png',0,''); shoot('min_gold',-35,28)
# diario: cajita con lazo y cristal
box('wood',(0,0,.5),(1.5,1.3,1),.09); box('gold',(0,0,1.1),(1.7,1.5,.34),.08); box('rose',(0,0,.62),(.34,1.56,1.34),.03); box('rose',(0,0,.62),(1.76,.34,1.34),.03)
shard('vio',(0,0,1.25),.24,.85); shard('vioL',(.26,0,1.22),.16,.5,(0,.6,0)); shard('vioL',(-.26,0,1.22),.16,.5,(0,-.6,0)); shoot('ico_daily',-30,20)
# album
box('redD',(0,.18,0),(1.5,.12,1.9),.05); box('paper',(.05,0,0),(1.4,.3,1.76),.02); box('red',(0,-.2,0),(1.5,.12,1.9),.05); box('redD',(-.68,0,0),(.2,.5,1.92),.06)
for x in(-.5,.66):
    for z in(-.86,.86): box('gold',(x+.02,-.24,z*.94),(.26,.1,.26),.05)
cyl('gold',(.08,-.28,0),.42,.08,6,R90); g=shard('vioL',(.08,-.3,-.28),.2,.56); g.scale=(1,.6,1); shoot('ico_album',-28,14)
# musica: corchea facetada
cyl('gold',(-.5,0,-.62),.34,.3,8,R90,.07); cyl('gold',(.5,0,-.42),.34,.3,8,R90,.07); box('goldL',(-.24,0,.1),(.15,.24,1.4),.03); box('goldL',(.76,0,.3),(.15,.24,1.4),.03); box('gold',(.26,0,.86),(1.18,.28,.32),.05,(0,-.2,0)); shoot('ico_music',-22,10)
# contact sheet
fs=sorted(f for f in os.listdir(OUT) if f.endswith('.png') and not f.startswith('_')); n=7; r=math.ceil(len(fs)/n); Z=np.zeros((r*256,n*256,4),np.float32); Z[...]=(.35,.5,.4,1)
for i,f in enumerate(fs):
    im=bpy.data.images.load(OUT+f); a=np.array(im.pixels[:],dtype=np.float32).reshape(256,256,4); y=(r-1-i//n)*256; x=i%n*256
    Z[y:y+256,x:x+256,:3]=a[...,:3]*a[...,3:]+Z[y:y+256,x:x+256,:3]*(1-a[...,3:])
q=bpy.data.images.new('s',n*256,r*256); q.pixels=Z.ravel().tolist(); q.filepath_raw=S+'/hoja.png'; q.file_format='PNG'; q.save(); print("OK",fs)
