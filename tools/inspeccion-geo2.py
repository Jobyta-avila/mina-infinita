import bpy as b,math,random
from mathutils import Vector,Matrix
from math import sin,cos,pi
from pathlib import Path
s=b.context.scene
D=Path(b.data.filepath).parent
b.ops.import_scene.fbx(filepath=str(D/'Geoda_Kit.fbx'))
kit=list(b.context.selected_objects)
for o in kit:
 if o.type=='MESH' and any(x in o.name for x in ['RacimoSuelo','Gigante','RacimoTecho']):print('CHECK',o.name,[m.name for m in o.data.materials],tuple(round(v,1) for v in o.dimensions),tuple(round(v,1) for v in o.location))
print('CHECK',[o.name for o in s.objects if not o in kit and not o.name.startswith(('Pino','Abeto'))])
