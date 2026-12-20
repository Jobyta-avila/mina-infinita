import bpy as b
from pathlib import Path
D=Path(b.data.filepath).parent
for name in ['Boveda','Laderas','Tunel']:
 o=b.data.objects[name]
 seen=set()
 for p in o.data.polygons:
  mat=o.data.materials[p.material_index].name
  if mat not in ('Basalto','Pizarra','Sombra') or (name=='Tunel' and mat!='Basalto'):continue
  for i in p.vertices:
   if i in seen:continue
   seen.add(i)
   v=o.data.vertices[i];q=o.matrix_world@v.co
   x,y,z=q
   if 19<x<39 and 14<y<36 and z<14:
    if name=='Boveda' or (y>31 and 25<x<33):q.y=max(y,34.4)
    elif x>29:q.x=max(x,35.15+.11*(x-35))
    else:q.x=min(x,22.85+.11*(x-23))
    v.co=o.matrix_world.inverted()@q
 o.data.update()
b.ops.wm.save_as_mainfile(filepath=str(D/'Volcan04_Galeria.blend'))
src=Path(__file__).with_name('exportar-aurea03.py').read_text().replace('Aurea03','Galeria04').replace("('Referencia','Haz_de_luz','Polvo_dorado')","('Referencia','Chispas')").replace('  vs,fs,uvs=',"  if name not in ['AurBasalto','AurPizarra','AurSombra']:continue\n  vs,fs,uvs=")
exec(src)
