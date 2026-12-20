import bpy as b,json
from pathlib import Path
from mathutils import Vector
D=Path(b.data.filepath).parent
s=b.context.scene
b.ops.object.select_all(action='DESELECT')
data={};seen={};parts=[]
for o in list(s.objects):
 if o.type not in ['MESH','FONT'] or o.name.startswith('Referencia'):continue
 typ='Text' if o.type=='FONT' else 'Rock' if o.name.startswith('Mon_') else 'Tree' if o.name.startswith(('Pino','Roble','Env_')) else 'Camp'
 if typ=='Text':o.data.bevel_resolution=0;b.context.view_layer.update()
 me=b.data.meshes.new_from_object(o.evaluated_get(b.context.evaluated_depsgraph_get())) if typ=='Text' else o.data
 if me not in seen:
  label=typ+str(len(seen)+100)
  seen[me]=label
  m=me.copy();m.materials.clear();m.name=label
  v=b.data.objects.new(label,m);s.collection.objects.link(v)
  parts.append(v)
  assert len(m.loop_triangles)<19500,(label,len(m.loop_triangles))
  data[label]=[]
 mn=Vector([min(v.co[i] for v in me.vertices) for i in range(3)])
 mx=Vector([max(v.co[i] for v in me.vertices) for i in range(3)])
 p=o.matrix_world@((mn+mx)/2)
 rot=o.matrix_world.to_3x3().normalized()
 from mathutils import Matrix
 T=Matrix(((1,0,0),(0,0,1),(0,-1,0)))
 A=T@rot@T.transposed()
 size=mx-mn
 data[seen[me]].append([round(f,5) for f in [size.x*o.scale.x,size.z*o.scale.z,size.y*o.scale.y,*list(T@p),*sum([list(r) for r in A],[])]])
for i,v in enumerate(parts):
 v.select_set(True)
 v.location=(i%6*7,i//6*6,0)
print('CHECK',[(o.name,len(o.data.loop_triangles)) for o in parts],flush=True)
(D/'SierraEntrada.json').write_text(json.dumps(data,separators=(',',':')))
b.ops.export_scene.fbx(filepath=str(D/'SierraEntrada.fbx'),use_selection=True,object_types={'MESH'},apply_scale_options='FBX_SCALE_ALL',bake_space_transform=True,axis_forward='-Z',axis_up='Y',mesh_smooth_type='FACE')
