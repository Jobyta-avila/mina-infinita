import bpy,os
from pathlib import Path
D=Path(__file__).resolve().parent.parent/'assets'/'models'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Pozo01_Canon.blend'))
exec((D.parent.parent/'tools'/'blender-entorno.py').read_text(encoding='utf-8-sig').split('def main():')[0])

from math import sin,cos,pi,radians
from mathutils.bvhtree import BVHTree
R=random.Random(92);u=R.uniform
s=bpy.context.scene
mat=env_material(*[bpy.data.images.load(str(D/(x+'Entorno.png'))) for x in ['Paleta','Mascara']])
for node in mat.node_tree.nodes:
 if node.type=='MATH':node.inputs[1].default_value=.42
def group(n):
 global col
 col=bpy.data.collections.new(n);s.collection.children.link(col)
def obj(n,me,p=(0,0,0),scale=1,a=0):
 o=bpy.data.objects.new(n,me);col.objects.link(o);o.location=p;o.scale=(scale,)*3;o.rotation_euler.z=a
 if not me.materials:me.materials.append(mat)
 return o
def done(n):
 global k,B
 o=obj(n,k.finish(n));k=Kit();B=k.box
 return o
k=Kit();B=k.box
def rod(a,b,r,c,N=8):
 v=Vector(b)-Vector(a);m=Matrix.Translation((Vector(a)+Vector(b))/2)@v.to_track_quat('Z','Y').to_matrix().to_4x4()
 old=set(k.bm.faces);bmesh.ops.create_cone(k.bm,cap_ends=True,segments=N,radius1=r,radius2=r,depth=v.length,matrix=m);k._paint(old,c)
def beam(x,y,z,X,Y,Z,w,c='wood_d'):
 v=Vector((X-x,Y-y,Z-z));l=v.length
 B(((X+x)/2,(Y+y)/2,(Z+z)/2),(w,w,l),c,min(.09,w/6),tuple(math.degrees(d) for d in v.to_track_quat('Z','Y').to_euler()))
def face(v,c):
 f=k.bm.faces.new([k.bm.verts.new(p) for p in v]);k.color[f]=c
group('01 | Plataforma de referencia y descenso')
for j in range(4):
 def xy(x,y):return [(x,y),(-y,x),(-x,-y),(y,-x)][j]
 def box(x,y,z,w,d,h,c,b=.04):B((*xy(x,y),z),(w,d,h),c,b,(0,0,90*j))
 box(0,13.35,-11,27,.7,22,'rock_x')
 for z in [-2,-8,-14,-20]:
  box(0,12.85,z,26,.44,.58,'wood_d')
  hang_lantern(k,*xy(0,12.35),z-1.33)
 for x in [-11,11]:box(x,12.77,-11,.7,.7,22,'wood_d')
 for i in range(5):box(3.5,13.7+i*1.4,-.23,33,1.39,.46,['wood_l','wood_m'][i%2])
 box(0,13.16,.07,26,.32,.14,'metal_d')
 for x in range(-18,19,6):
  if j==2 and x==0:continue
  box(x,18.9,1.76,.52,.52,3.52,'wood_d')
  box(x,18.9,3.5,.59,.59,.22,'metal_d')
  if x==18 or (j==2 and -6<=x<6):continue
  for z in [.85,3.1]:box(x+3,18.9,z,6,.34,.34,'wood_d')
  for i in range(4):box(x+.75+i*1.5,18.9,2.46,1.5,.23,.95,['stone_d','gold'][i%2],0)
 done('Referencia_Plataforma_'+str(j))
group('02 | Suelo y senderos')
for t in (-1,1):
 B((0,t*46,-1.14),(144,52,2),'pine_l')
 B((t*46,0,-1.14),(52,40,2),'pine_l')
 B((0,t*22,-.18),(48,4,.33),'rock_l')
 B((t*23,0,-.18),(6,40,.33),'rock_l')
for idx,(x,y,r) in enumerate([(-29,9,13),(29,13,14),(1,-31,15),(26,-4,8),(-23,-10,7)]):
 k.cyl((x,y,-.14),r,.11+idx*.004,'rock_l',segs=12)
B((29,13,.012),(7.8,31,.068),'rock_l',.02)
done('Pradera')
group('03 | Barrera continua y risco oeste')
N=44
pts=[]
for i in range(N):
 a=2*pi*i/N;r=u(56,61);h=u(29,41)+(6 if cos(a)<-.6 else 0)
 pts.append((a,r,h))
for i,(a,r,h) in enumerate(pts):
 b,q,g=pts[(i+1)%N]
 def edge(a,r,h):return [(v*cos(a),v*sin(a),z) for v,z in [(r,-3),(r+1,h*.51),(r+3,h-.75),(r+3,h),(r+9,h),(r+10,-3)]]
 L=edge(a,r,h);M=edge(b,q,g)
 for j in range(6):
  l=(j+1)%6
  face([L[j],L[l],M[l],M[j]],'pine_l' if j in (2,3) else R.choice(['rock_m','rock_d']))
wall=done('Cordon_cerrado_360')
group('04 | Terrazas de arenisca')
pine=pine_tree().finish('Pino')
for layer in range(2):
 for i in range(34):
  a=2*pi*(i+.43*layer)/34;r=49-layer*7+u(-2,2);x=r*cos(a);y=r*sin(a)
  if x>19 and 16<y<36:continue
  h=u(14,26) if not layer else u(4,12)
  w=u(10,16)
  for z,d,c in [(-1,h*.54,'rock_d'),(h*.54-1,h*.46+.6,R.choice(['rock_m','rock_l','rock_m'])),(h-.43,.57,'pine_l')]:
   B((x,y,z+d/2),(10,w,d),c,.24,(0,0,math.degrees(a)+u(-4,4)))
  for j in range(3):
   ang=a+(j-1)*.067
   rr=r-4.7-j*.45
   H=h*(.63+.18*sin(i*5+j*8))
   k.cyl((rr*cos(ang),rr*sin(ang),-.48),3.42,H,['rock_m','rock_d','rock_m'][j],r2=2.65,segs=6,spin=i*26)
   k.cyl((rr*cos(ang),rr*sin(ang),H-.5),2.7,.31,'pine_l',segs=6,spin=i*26)
  if R.random()<.68 and not (y<-26 and abs(x)<14):obj('Pino',pine,(x,y,h),u(.65,1.46),a)
 done('Estratos_'+str(layer))
group('05 | Castillete')
for t in [-1,1]:
 x=16*t
 beam(x,21,0,10*t,21,18,1.45)
 beam(x,26,0,10*t,21,18,1.21)
 beam(13*t,21,10,1*t,21,18,1.12)
 for z in [1,6,14,17]:
  X=t*(16-z/3)
  B((X,21,z),(1.83,1.81,.87),'stone_d',.08,(0,-t*18,0))
  rod((X,20,z),(X,19.8,z),.21,'gold_d')
 B((x,21,.59),(3,3,1.4),'stone_m',.14)
 hang_lantern(k,13*t,19.6,8.8)
B((0,21,17.85),(24,1.55,1.58),'wood_m',.14)
B((0,21,11.55),(31,1.6,1.65),'wood_d',.1)
for x in [-9,9]:
 B((x,20.08,17.86),(2.1,.34,1.75),'metal_d')
 for i in [-.61,.61]:rod((x+i,20,17.86),(x+i,19.74,17.86),.19,'gold_d')
for i in range(12):
 a=i*pi/6;b=a+pi/6
 beam(4*cos(a),21.98,18.2+4*sin(a),4*cos(b),21.98,18.2+4*sin(b),.69,'stone_d')
 if i%2==0:beam(0,21.98,18.2,4*cos(a),21.98,18.2+4*sin(a),.42,'metal_d')
rod((0,19.6,18.2),(0,22.6,18.2),.82,'stone_d',12)
rod((0,19.3,18.2),(0,19.7,18.2),.49,'gold_d')
beam(10,21,14,10,12,14,.68)
beam(10,20,10,10,14,14,.47)
rod((1.6,22,22),(10,11.75,15),.146,'sack')
rod((10,12,15),(10,12,6),.134,'sack')
rod((10,11.5,14.5),(10,12.5,14.5),.69,'gold_d')
done('Torre_Polea')
for z,r,w,c in [(2.74,1.21,2.2,'wood_m'),(2.87,1.35,.28,'stone_d'),(4.71,1.62,.29,'stone_d')]:
 k.cyl((10,12,z),r,w,c,r2=r+.32 if w>1 else r,segs=12)
for t in [-1,1]:rod((10,12,6),(10+t*1.5,12,4.89),.09,'metal_d')
for i in range(9):k.cyl((10+u(-.87,.87),12+u(-.7,.7),4.77),.48,u(.35,.8),'stone_m',r2=.23,segs=5)
done('Cubo')
for z,w,h in [(12,23,3.8),(9.33,9,1.97)]:
 B((0,19.6,z),(w,.72,h),'wood_d',.22)
 B((0,19.18,z),(w-.43,.24,h-.41),'wood_m',.11)
 for t in [-1,1]:rod((t*(w/2-.7),19.2,z),(t*(w/2-.7),18.89,z),.19,'gold')
done('Letreros')
font=bpy.data.fonts.load('C:/Windows/Fonts/ARLRDBD.TTF')
for z,txt,w in [(12,'MINA SUPERFICIAL',19.6),(9.33,'POZO 01',6.37)]:
 cu=bpy.data.curves.new(txt,'FONT');cu.body=txt;cu.font=font;cu.align_x='CENTER';cu.align_y='CENTER';cu.extrude=.034;cu.bevel_depth=.009;cu.resolution_u=4
 o=bpy.data.objects.new(txt,cu);col.objects.link(o);o.rotation_euler.x=pi/2;o.location=(0,19,z)
 bpy.context.view_layer.update();o.scale=(w/o.dimensions.x,)*3
 tx=bpy.data.materials.new(txt);tx.diffuse_color=(1,.81,.4,1);cu.materials.append(tx)

group('06 | Galeria y via')
for t in [-1,1]:
 B((29+t*5,26,4.7),(1.24,2,9.4),'wood_d',.14)
 beam(29+5*t,25.7,6,29+2*t,25.7,9,1,'wood_m')
 B((29+t*5,26,1),(1.44,2.2,1.8),'metal_d')
 B((29+t*9,29,6),(7,8,13),'rock_m',.63)
B((29,26,9.6),(13,2.1,1.5),'wood_m',.15)
B((29,30,12.5),(17,8,5),'rock_d',.48)
B((29,30,15.1),(17,8,.55),'pine_l')
B((29,29.5,4.8),(12,1,10),'stone_d')
hang_lantern(k,29,25,7.5)
done('Bocamina')
path=[(29,29),(29,7)]+[(21+8*cos(i*pi/20),7-8*sin(i*pi/20)) for i in range(1,10)]
for (x,y),(X,Y) in zip(path,path[1:]):
 a=math.atan2(Y-y,X-x)+pi/2
 for t in [-1,1]:
  dx=t*cos(a);dy=t*sin(a)
  beam(x+dx,y+dy,.38,X+dx,Y+dy,.38,.25,'metal')
 n=round(math.hypot(X-x,Y-y)/1.25)
 for j in range(n):
  f=(j+.5)/n;B((x+(X-x)*f,y+(Y-y)*f,.12),(3.74,.59,.25),'wood_d',.05,(0,0,math.degrees(a)))
done('Carriles')
with bpy.data.libraries.load(str(D/'VagonGema.blend')) as (src,dst):dst.meshes=['VagonGema']
obj('VagonGema',dst.meshes[0],(29,7.35,.5))
group('07 | Almacen')
for x in [-36,-23]:
 for y in [2,14]:
  B((x,y,3.9),(.53,.53,8),'wood_d')
  hang_lantern(k,x,y-.35,6.1)
for y in [2,14]:
 beam(-36,y,7.4,-29.5,y,10,.45)
 beam(-23,y,7.4,-29.5,y,10,.45)
for i in range(12):
 x=-37+i*1.25
 def ht(x):return 10.33-abs(x+29.5)*.4-.44*sin(abs(x+29.5)*pi/7.5)
 beam(x,8,ht(x),x+1.25,8,ht(x+1.25),.2,'sack')
 B((x+.625,8,(ht(x)+ht(x+1.25))/2),(math.hypot(1.25,ht(x)-ht(x+1.25))+.07,14.8,.16),'sack',.03,(0,math.degrees(math.atan2(ht(x)-ht(x+1.25),1.25)),0))
for x,y in [(-25,1),(-28,1),(-34,-1)]:
 k.cyl((x,y,0),1,2.1,'sack',r2=.69)
 k.cyl((x,y,2),.72,.5,'sack',r2=.3)
 k.cyl((x,y,2.49),.29,.39,'sack',r2=.52)
 k.cyl((x,y,2.43),.38,.14,'wood_d')
beam(-26,2,.15,-24,3,3.6,.18,'wood_d')
beam(-25,3,3.97,-23,3,3.02,.3,'metal')
done('Toldo_y_sacos')
for me,locs in [(barrel().finish('Barril'),[(-34,2,0),(-35,5,0),(-23,7,0),(36,18,0)]),(supply_crate().finish('Caja'),[(-31,4,0),(-27.8,4,0),(-30,4,3),(-24,4,0),(23,18,0)])]:
 for p in locs:obj(me.name,me,p,1,u(-.13,.13))
group('08 | Prado')
for t in [-1,1]:
 for i in range(18):
  x=t*(22+i*.84);y=-18-3*sin(i*.66)
  k.cyl((x,y,-.24),1.83,.36,'pine_l',segs=7)
  if i%3==0:k.cyl((x,y,.06),1.5,1.3,'stone_m',r2=.74,segs=6)
  for j in range(5):
   k.cyl((x+.3*cos(j*1.257),y+.3*sin(j*1.257),.58),.21,.14,'sack',segs=5)
  k.cyl((x,y,.6),.22,.22,'gold',segs=6)
  for j in range(4):k.cyl((x+j*.38,y-.6,.04),.24,.88,'pine',r2=.01,segs=4,rot=(0,20*j-30,0))
done('Bordes_floreados')
for i in range(82):
 a=u(0,2*pi);r=u(32,41);x=r*cos(a);y=r*sin(a)
 if 21<x<36 and y>12:continue
 if abs(x)<22 and abs(y)<22 or x>20 and -3<y<32 or x<-20 and -3<y<17:continue
 if i%4==0 and not (y<-24 and abs(x)<16):obj('Abeto',pine,(x,y,-.24),u(.64,1.28),a)
 else:k.cyl((x,y,-.38),u(1,3),u(.7,2.65),R.choice(['stone_m','pine','pine_d']),r2=.88,segs=7)
done('Matorral')
for i in range(90):
 x=u(-37,37);y=u(-36,34)
 if abs(x)<26 and abs(y)<24 or x>20 and -4<y<27 or x<-20 and -3<y<20 or abs(x)<14 and y<0:continue
 for j in range(5):
  k.cyl((x+u(-.6,.6),y+u(-.6,.6),-.14),.17,u(.55,1.14),'pine_l' if j%2 else 'pine',r2=.002,segs=4,rot=(u(-23,23),u(-25,25),0))
 if i%2:
  for j in range(5):k.cyl((x+.23*cos(j*1.257),y+.23*sin(j*1.257),.49),.17,.12,'glow' if i%3 else 'sack',segs=5)
  k.cyl((x,y,.57),.16,.14,'gold',segs=6)
done('Flores')
bpy.context.view_layer.update()
tree=BVHTree.FromPolygons([v.co for v in wall.data.vertices],[p.vertices[:] for p in wall.data.polygons])
count=0
for x in range(-30,31,5):
 for y in range(-30,31,5):
  for z in (2,9,17,23):
   for dx in (-2315,-1714):
    for dy in (-287,505):
     for dz in (-13,22):
      ray=Vector((dx-x,dy-y,dz-z))
      assert tree.ray_cast(Vector((x,y,z)),ray.normalized(),ray.length)[0] is not None,(x,y,z)
      count+=1
print('RAYS',count,flush=True)
s.world=bpy.data.worlds.new('Dia');s.world.use_nodes=True
nt=s.world.node_tree;bg=nt.nodes.get('Background')
mix=nt.nodes.new('ShaderNodeMixRGB');mix.inputs[1].default_value=(.64,.72,.91,1);mix.inputs[2].default_value=(.15,.58,1.4,1)
nt.links.new(nt.nodes.new('ShaderNodeLightPath').outputs[0],mix.inputs[0]);nt.links.new(mix.outputs[0],bg.inputs[0])
bpy.ops.object.light_add(type='SUN',location=(0,0,45))
sun=bpy.context.object;sun.rotation_euler=(.54,-.46,-.1);sun.data.energy=3.5;sun.data.angle=.13;sun.data.color=(1,.86,.68)
for x,y,z in [(0,11,-4),(0,11,-10),(-23,1,6),(29,24,7)]:
 bpy.ops.object.light_add(type='POINT',location=(x,y,z));l=bpy.context.object;l.data.energy=340;l.data.color=(1,.48,.09);l.data.shadow_soft_size=1
bpy.ops.object.camera_add(location=(0,-41,17))
c=bpy.context.object;s.camera=c;c.data.lens=23;c.rotation_euler=(Vector((0,7,5.6))-c.location).to_track_quat('-Z','Y').to_euler()
s.render.engine='CYCLES';s.cycles.samples=4;s.cycles.use_denoising=True;s.render.resolution_x=1440;s.render.resolution_y=864;s.render.filepath='//Pozo01_Canon.png'
s.view_settings.view_transform='Khronos PBR Neutral'
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.overlay.show_overlays=False
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Pozo01_Canon.blend'))
bpy.ops.render.render(write_still=True)
