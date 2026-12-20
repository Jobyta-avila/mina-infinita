import bpy as b
from pathlib import Path
root=Path(__file__).resolve().parent.parent
b.ops.wm.read_factory_settings(use_empty=True)
palette={"Marco":"623A2B","Hierro":"413959","Oro":"FFB334","Acero":"968CA8"}
for name,code in palette.items():
 m=b.data.materials.new(name)
 m.diffuse_color=tuple((int(code[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
def box(c,x,y,z,w,d,h):
 b.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
 o=b.context.object;o.name=c;o.dimensions=(w,d,h);o.data.materials.append(b.data.materials[c])
box("Marco",0,0,.1,2.6,2.25,.2)
for z in [.24,2.05]:
 for t in (-1,1):
  box("Marco",0,t*1.04,z,2.56,.16,.21)
  box("Marco",t*1.2,0,z,.16,2.06,.21)
  for r in (-1,1): box("Oro",t*1.2,r*1.04,z,.24,.23,.27)
for t in (-1,1):
 for r in (-1,1):box("Hierro",1.2*t,1.04*r,1.15,.16,.16,1.8)
 for i in [-.7,0,.7]:box("Acero",1.2*t,i,1.15,.07,.07,1.8)
 for i in [-.8,.8]:box("Hierro",i,t*1.04,1.15,.08,.08,1.8)
for i in [-.78,0,.78]: box("Hierro",i,0,2.05,.09,2.08,.09)
box("Oro",0,-1.16,.46,.43,.13,.46)
box("Hierro",0,-1.24,.46,.09,.05,.18)
b.context.view_layer.update()
rows=[]
for o in b.context.scene.objects:
 x,y,z=o.location;w,d,h=o.dimensions
 rows.append('    {"%s",%s},'%(palette[o.data.materials[0].name],','.join(str(round(v,3)) for v in (x,z,-y,w,h,d))))
(root/'src/client/MoleCage.luau').write_text('--!strict\n-- Exportado desde JaulaTopo.blend por tools/jaula-topo.py\nreturn {\n'+'\n'.join(rows)+'\n}\n')
b.ops.wm.save_as_mainfile(filepath=str(root/'assets/models/JaulaTopo.blend'))
