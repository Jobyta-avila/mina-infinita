import bpy as b
from pathlib import Path
D=Path(b.data.filepath).parent
s=b.context.scene
for i,dx,dy in [(45,-13,0),(49,-12,0),(226,0,-1.9),(227,-10,0),(228,-10,0)]:
 objs=[s.objects['Roca.%03d'%i]]
 if i>=226:objs.extend(s.objects['RacimoSueloB.%03d'%j] for j in range(108+3*(i-226),111+3*(i-226)))
 for o in objs:o.location.x+=dx;o.location.y+=dy
b.ops.mesh.primitive_cube_add(size=1,location=(-32.5,3,-.102))
pl=b.context.object;pl.name='BasePuesto';pl.dimensions=(10.2,14,.18);pl.data.materials.append(s.objects['Mesa'].data.materials[0])
b.context.view_layer.update()
b.ops.wm.save_as_mainfile(filepath=str(D/'Pozo02_Cristalina_Puesto.blend'))
import bpy as b,json,re
from pathlib import Path
from mathutils import Vector
D=Path(b.data.filepath).parent
s=b.context.scene
b.ops.object.select_all(action='DESELECT')
parts={};info={}
for o in list(s.objects):
 if o.type not in ['MESH','FONT'] or o.name.startswith('Referencia'):continue
 if o.type=='FONT':o.data.bevel_resolution=0;b.context.view_layer.update()
 me=b.data.meshes.new_from_object(o.evaluated_get(b.context.evaluated_depsgraph_get())) if o.type=='FONT' else o.data
 coords=[tuple(o.matrix_world@v.co) for v in me.vertices]
 uv=me.uv_layers.active
 for p in me.polygons:
  mat=me.materials[p.material_index].name.split('.')[0]
  name='Geo'+re.sub('[^a-zA-Z0-9]','',mat)
  if name.startswith('GeoEntorno') or o.type=='FONT':name+=re.sub('[^a-zA-Z0-9]','',o.name)[:12]
  if name not in ['GeoPizarra0','GeoPizarra1','GeoCian','GeoLila','GeoAmatista','GeoAguamarina','GeoPasarela']:continue
  vs,fs,uvs=parts.setdefault(name,([],[],[]))
  fs.append(tuple(range(len(vs),len(vs)+len(p.vertices))))
  vs.extend(coords[i] for i in p.vertices)
  if uv:uvs.extend(tuple(uv.data[l].uv) for l in p.loop_indices)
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
(D/'Puesto02.json').write_text(json.dumps(info))
b.ops.export_scene.fbx(filepath=str(D/'Puesto02.fbx'),use_selection=True,object_types={'MESH'},apply_scale_options='FBX_SCALE_ALL',bake_space_transform=True,axis_forward='-Z',axis_up='Y',mesh_smooth_type='FACE')
