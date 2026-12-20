import bpy as b
from mathutils import Vector
def bounds(o):
 v=[o.matrix_world@Vector(p) for p in o.bound_box]
 return [f(a) for a in zip(*v) for f in (min,max)]
for o in b.context.scene.objects:
 if o.type!='MESH':continue
 a,x,c,y,d,z=bounds(o)
 if a<-23 and x>-36 and c<10 and y>-4 and d<8 and z>0:print(o.name,*(round(t,1) for t in bounds(o)),o.data.materials[0].name)

