import bpy as b, math,random
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
D=Path(b.data.filepath).parent
s=b.context.scene
assets={}
for file in ['Montanas_Kit','Env_OakTree_v2','Env_PineTree_v2']:
 b.ops.import_scene.fbx(filepath=str(D/(file+'.fbx')))
 for o in list(b.context.selected_objects):
  if o.type=='MESH':
   assets[o.name]=o

b.context.preferences.filepaths.save_version=0
def palette(name):
 m=b.data.materials.new(name);m.use_nodes=True
 nt=m.node_tree
 tex=nt.nodes.new('ShaderNodeTexImage');tex.image=b.data.images.load(str(D/(name+'.png')));tex.interpolation='Closest'
 nt.links.new(tex.outputs[0],next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED').inputs[0])
 return m
rock=palette('PaletaMontanas');leaf=palette('PaletaArboles')
for name,o in assets.items():
 o.data.transform(o.matrix_world.to_3x3().to_4x4());o.data.materials.clear();o.data.materials.append(rock if name.startswith('Mon') else leaf)
assets={name:o.data for name,o in assets.items()}
for name in assets:b.data.objects.remove(b.data.objects[name],do_unlink=True)
col=b.data.collections.new('09 | Montanas del spawn');s.collection.children.link(col)
rng=random.Random(13)
def place(name,p,scale,a):
 o=b.data.objects.new(name,assets[name]);col.objects.link(o);o.scale=(scale,)*3;o.location=p;o.rotation_euler.z=a;return o
wall=b.data.objects['Cordon_cerrado_360']
for v in wall.data.vertices:
 if v.co.z>0:v.co.z=min(26,v.co.z*.94) if v.co.x<-26 else v.co.z*.36
for o in list(s.objects):
 if o.name.startswith('Estratos'):o.scale.z=.54
 if o.type=='MESH' and o.data.name=='Pino':
  x,y,z=o.location
  if z>0:o.location.z=z*.54-.16
  if abs(x)<9 and y>0 or (x>19 and y>12 and x<39):
   b.data.objects.remove(o,do_unlink=True);continue
  oak=(z<8 and rng.random()<.58)
  o.data=assets['Env_OakTree_v2' if oak else 'Env_PineTree_v2'];o.name='Roble' if oak else 'Pino V2'
for x,y in [(-38,4),(-22,23),(39,9),(17,29),(-33,-14),(34,-17)]:
 place('Env_OakTree_v2',(x,y,-.18),1.15,rng.random()*6)
place('Mon_Meseta_B',(-48,38,-1),.328,.82)
place('Env_PineTree_v2',(36,24,0),1.47,.61)
place('Env_PineTree_v2',(21,31,0),1.54,.11)
for i in range(16):
 a=i*math.pi/8
 name=['Mon_Meseta_A','Mon_Alta_B','Mon_Doble','Mon_Meseta_B','Mon_Alta_A','Mon_Doble','Mon_Alta_B','Mon_Alta_A'][i%8]
 h=rng.uniform(.24,.32) if i!=4 else .188
 r=66 if i!=4 else 63
 place(name,(r*math.cos(a),r*math.sin(a),-1.4),h,a+math.pi/2)
for i in [0,1,3,5,6,7,9,11,15]:
 a=(i+.37)*math.pi/8
 place('Mon_Torre_A' if i%2 else 'Mon_Torre_B',(51*math.cos(a),51*math.sin(a),-1),rng.uniform(.18,.29),a)
b.context.view_layer.update()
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

s.render.filepath='//Pozo01_Sierra.png'
for m in (rock,leaf):next(n for n in m.node_tree.nodes if n.type=='TEX_IMAGE').image.pack()
b.ops.wm.save_as_mainfile(filepath=str(D/'Pozo01_Sierra.blend'))
s.render.resolution_percentage=100
s.cycles.samples=5
b.ops.render.render(write_still=True)
