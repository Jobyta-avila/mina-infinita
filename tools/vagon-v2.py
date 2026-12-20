import bpy,os
from pathlib import Path
D=Path(__file__).resolve().parent.parent/'assets'/'models'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(D/'VagonGema.blend'))
exec((D.parent.parent/'tools'/'blender-entorno.py').read_text(encoding='utf-8-sig').split('def main():')[0])
k=Kit()
B=k.box
for y in [-1.14,1.14]:
 B((0,y,.51),(2,.21,.21),'stone_d',.03)
 for s in [-1,1]:
  for x,r,w,c in [(.82,.525,.36,'stone_d'),(1.17,.425,.07,'metal_d'),(1.235,.32,.04,'stone_d'),(1.27,.225,.1,'gold_d'),(1.36,.15,.065,'gold')]:
   k.cyl((x*s,y,.51),r,w,c,segs=12 if r>.25 else 6,rot=(0,90*s,0),spin=15)
B((0,0,.94),(2.42,3.85,.29),'stone_d',.07)
for i in range(3):
 B((0,0,1.31+.43*i),(2.49+.08*i,3.64+.09*i,.426),['wood_d','wood_m','wood_l'][i],.045)
for z,c,w,h in [(1.12,'metal_d',2.73,.17),(2.39,'stone_d',2.84,.19),(2.52,'gold_d',2.9,.095),(2.61,'gold',2.87,.11)]:
 B((0,0,z),(w,w+1.18,h),c,.035)
for s in [-1,1]:
 for t in [-1,1]:
  B((s*1.24,t*1.82,1.77),(.265,.285,1.59),'metal_d',.045)
  for z in [1.29,1.78,2.25]:
   k.cyl((s*1.36,t*1.82,z),.077,.06,'gold',segs=6,rot=(0,s*90,0))
   k.cyl((s*1.24,t*1.95,z),.077,.06,'gold',segs=6,rot=(-90*t,0,0))
 for x,r,c in [(1.28,.69,'stone_d'),(1.35,.58,'gold'),(1.4,.46,'purple_d')]:
  k.cyl((s*x,0,1.78),r,.085,c,segs=4,rot=(0,90*s,0))
 k.cyl((s*1.48,0,1.78),.35,.14,'purple',r2=.01,segs=4,rot=(0,90*s,0))
 for y in [-1.04,1.04]:
  B((1.32*s,y,1.75),(.095,.19,1.23),'wood_d',.023)
  for z in [1.34,2.16]:B((1.373*s,y,z),(.05,.18,.13),'gold_d',.017)
B((0,0,2.65),(2.55,3.76,.22),'stone_d',.1)
rng=random.Random(47)
for i in range(38):
 x,y=rng.uniform(-1,1),rng.uniform(-1.55,1.55)
 k.cyl((x,y,2.64),rng.uniform(.22,.41),rng.uniform(.18,.47),rng.choice(['stone_m','stone_d','metal_d']),r2=.15,segs=6,rot=(rng.uniform(-20,20),rng.uniform(-20,20),0))
for x,y,r,h,c,a,b in [(0,0,.54,2.24,'purple',-8,6),(-.48,-.37,.36,1.6,'green',15,-18),(.48,.57,.4,1.69,'green',-20,17),(.48,-.69,.34,1.37,'purple',19,23),(-.46,.87,.36,1.52,'purple',-24,-15),(.02,-1.2,.29,1.05,'green',21,-7),(-.79,.32,.23,1,'glow',-5,-25),(.83,.04,.2,1.05,'glow',8,23),(.01,1.29,.28,.92,'glow',-25,0)]:
 crystal(k,(x,y,2.69),r,h,c,(a,b,0),6,15)
for i in range(19):
 a=i*6.28/19
 crystal(k,(.91*math.cos(a),1.46*math.sin(a),2.7),.16,rng.uniform(.45,.82),rng.choice(['green','purple','purple_d']),(-23*math.sin(a),23*math.cos(a),0))
name='VagonGema'
k.bm.normal_update()
for f,col in k.color.items():
 if col in ('green','purple') and f.calc_center_median().z>2.78 and abs(f.normal.z)<.58 and f.normal.y>.25:
  k.color[f]=col+'_d'
me=k.finish(name)
ob=bpy.data.objects.new(name,me)
s=bpy.context.scene;s.collection.objects.link(ob)
bpy.context.view_layer.update()
print('CHECK',ob.dimensions,len(me.loop_triangles))
export(ob)
me.materials.append(env_material(*[bpy.data.images.load(str(D/(x+'Entorno.png'))) for x in ['Paleta','Mascara']]))
for node in me.materials[0].node_tree.nodes:
 if node.type=='MATH':node.inputs[1].default_value=.85
s.view_settings.view_transform='Khronos PBR Neutral'
s.world=bpy.data.worlds.new('Cielo');s.world.color=(.33,.33,.44)
for p,e in [((4,-5,8),750),((-3,4,6),720)]:
 bpy.ops.object.light_add(type='AREA',location=p)
 l=bpy.context.object;l.data.energy=e;l.data.size=5;l.rotation_euler=(Vector((0,0,2))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(9,-5,6.8))
c=bpy.context.object;s.camera=c;c.data.type='ORTHO';c.data.ortho_scale=6.6;c.rotation_euler=(Vector((0,0,2.34))-c.location).to_track_quat('-Z','Y').to_euler()
s.render.engine='CYCLES';s.cycles.samples=5;s.render.resolution_x=560;s.render.resolution_y=520;s.render.filepath='//VagonGema.png'
bpy.ops.wm.save_as_mainfile(filepath=str(D/'VagonGema.blend'))
bpy.ops.render.render(write_still=True)
