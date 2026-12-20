import bpy as b,bmesh
from pathlib import Path
D=Path(b.data.filepath).parent
b.context.preferences.filepaths.save_version=0
s=b.context.scene
for o in list(s.objects):
 if o.name.startswith("Arcadas") or (o.type=="LIGHT" and abs(o.location.z-18)<.01 and o.data.energy==490):
  b.data.objects.remove(o,do_unlink=True)
 elif o.name.startswith("Columnas"):
  bm=bmesh.new();bm.from_mesh(o.data)
  vs=[v for v in bm.verts if v.co.y<8]
  assert vs and len(vs)<len(bm.verts)
  bmesh.ops.delete(bm,geom=vs,context='VERTS');bm.to_mesh(o.data);bm.free();o.data.update()
s.render.filepath='//AureaDespejada.png'
b.ops.wm.save_as_mainfile(filepath=str(D/'AureaDespejada.blend'))
src=(D.parent.parent/'tools'/'exportar-aurea03.py').read_text().replace('Aurea03.','AureaDespejada.').replace('  vs,fs,uvs=','  if name not in {"AurBronce","AurOropulido","AurDoradoluz","AurCantera","AurPizarra","AurRoca"}:continue\n  vs,fs,uvs=')
exec(src)
