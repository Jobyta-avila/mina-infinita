import bpy as b,json,re
from pathlib import Path
from mathutils import Vector
D=Path(b.data.filepath).parent
s=b.context.scene
b.ops.object.select_all(action='DESELECT')
parts={};info={}
for o in list(s.objects):
 if o.type not in ['MESH','FONT'] or o.name.startswith(('Referencia','Haz_de_luz','Polvo_dorado')):continue
 if o.type=='FONT':o.data.bevel_resolution=0;b.context.view_layer.update()
 me=b.data.meshes.new_from_object(o.evaluated_get(b.context.evaluated_depsgraph_get())) if o.type=='FONT' else o.data
 coords=[tuple(o.matrix_world@v.co) for v in me.vertices]
 uv=me.uv_layers.active
 for p in me.polygons:
  mat=me.materials[p.material_index].name.split('.')[0]
  name='Aur'+re.sub('[^a-zA-Z0-9]','',mat)
  if name.startswith('AurEntorno') or o.type=='FONT':name+=re.sub('[^a-zA-Z0-9]','',o.name)[:12]
  vs,fs,uvs=parts.setdefault(name,([],[],[]))
  fs.append(tuple(range(len(vs),len(vs)+len(p.vertices))))
  vs.extend(coords[i] for i in p.vertices)
  if uv and name.startswith("AurEntorno"):uvs.extend(tuple(uv.data[l].uv) for l in p.loop_indices)
for i,(name,(vs,fs,uvs)) in enumerate(parts.items()):
 m=b.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update()
 if uvs:
  layer=m.uv_layers.new()
  for l,v in zip(layer.data,uvs):l.uv=v
 mn=Vector(map(min,zip(*vs)));mx=Vector(map(max,zip(*vs)));c=(mn+mx)/2
 for v in m.vertices:v.co-=c
 assert len(m.loop_triangles)<19999,(name,len(m.loop_triangles))
 obj=b.data.objects.new(name,m);s.collection.objects.link(obj);obj.select_set(True);obj.location=(i%8*12,i//8*12,0)
 info[name]=[round(n,5) for n in (c.x,c.z,-c.y,*list(mx-mn),len(m.loop_triangles))]
print('CHECK',len(info),max(x[-1] for x in info.values()))
(D/'Aurea03.json').write_text(json.dumps(info))
b.ops.export_scene.fbx(filepath=str(D/'Aurea03.fbx'),use_selection=True,object_types={'MESH'},apply_scale_options='FBX_SCALE_ALL',bake_space_transform=True,axis_forward='-Z',axis_up='Y',mesh_smooth_type='FACE')


