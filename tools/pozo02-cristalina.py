import bpy as b,math,random
from mathutils import Vector,Matrix
from math import sin,cos,pi
from pathlib import Path
s=b.context.scene
D=Path(b.data.filepath).parent
b.ops.import_scene.fbx(filepath=str(D/'Geoda_Kit.fbx'))
kit=list(b.context.selected_objects)

R=random.Random(317);u=R.uniform
b.context.preferences.filepaths.save_version=0
for o in list(s.objects):
 if o.name.startswith(('Pino','Abeto','Estratos','Pradera','Cordon','Bordes','Matorral','Flores','Sun','Barril')):b.data.objects.remove(o,do_unlink=True)
def group(n):
 global col
 col=b.data.collections.new(n);s.collection.children.link(col)
def obj(n,m):
 o=b.data.objects.new(n,m);col.objects.link(o);return o
def mat(name,rgb,e=0,shine=.55):
 m=b.data.materials.new(name);m.use_nodes=True
 p=next(x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED')
 m.diffuse_color=(*rgb,1);p.inputs[0].default_value=(*rgb,1);p.inputs['Roughness'].default_value=shine;p.inputs['Emission Color'].default_value=(*rgb,1);p.inputs['Emission Strength'].default_value=e
 return m
sl=[mat('Pizarra'+str(i),c,.16) for i,c in enumerate([(.036,.041,.09),(.062,.065,.14),(.092,.09,.18),(.048,.055,.127)])]
ink=mat('Fondo',(.009,.008,.026))
wood=mat('Pasarela',(.41,.175,.064),.12)
gold=mat('Laton',(.89,.41,.058),.32)
def jewel(n,c,d):
 m=mat(n,c,1,.22);nt=m.node_tree;p=next(x for x in nt.nodes if x.type=='BSDF_PRINCIPLED')
 def node(t):return nt.nodes.new('ShaderNode'+t)
 a=node('TexCoord');sep=node('SeparateXYZ');nt.links.new(a.outputs[0],sep.inputs[0])
 ramp=node('ValToRGB');r=ramp.color_ramp;r.elements[0].color=(*d,1);r.elements[1].color=(*c,1);r.elements.new(.57).color=(*[x*.28 for x in c],1);r.elements.new(.84).color=(*d,1)
 nt.links.new(sep.outputs[2],ramp.inputs[0]);nt.links.new(ramp.outputs[0],p.inputs['Emission Color'])
 return m
am=jewel('Amatista',(.37,.007,1),(1.45,.28,2.75));lav=jewel('Lila',(.61,.043,1.21),(1.64,.68,2.74))
mint=jewel('Aguamarina',(.015,.82,.66),(.27,2.4,1.95));ice=jewel('Cian',(.027,.55,.85),(.31,1.71,2.2))
kitdata={}
for o in kit:
 if o.type!='MESH':continue
 root=o
 while root.parent:root=root.parent
 m=o.data.copy();m.transform(Matrix.Translation(-root.matrix_world.translation)@o.matrix_world)
 kitdata.setdefault(root.name,[]).append((m,o.data.materials[0].name))
for o in kit:b.data.objects.remove(o,do_unlink=True)
cache={}
def gem(kind,x,y,z,size,blue=False,angle=0):
 for mesh,typ in kitdata['Geo_'+kind]:
  key=mesh,blue
  if key not in cache:
   m=mesh.copy();m.materials.clear();m.materials.append(((ice if blue else lav) if 'CrystalB' in typ else (mint if blue else am)) if 'Crystal' in typ else sl[0]);cache[key]=m
  o=obj(kind,cache[key]);o.location=(x,y,z);o.rotation_euler.z=angle;o.scale=(size,)*3
def light(p,power,color,r=2,area=False):
 d=b.data.lights.new('Reflejo','AREA' if area else 'POINT');d.color=color;d.energy=power
 if area:d.size=r
 else:d.shadow_soft_size=r
 o=obj('Luz',d);o.location=p;return o
def mesh(n,v,f,m):
 me=b.data.meshes.new(n);me.from_pydata(v,[],f);me.materials.append(m);me.update();return obj(n,me)
def rock(x,y,z,w,d,h,m,N=8,t=.78,noise=.12):
 v=[];f=[];a=u(0,1)
 for q in range(N):
  ang=2*pi*q/N+a;r=u(1-noise,1+noise)
  for j,k in enumerate((1,t)):
   v.append((x+w*k*r*cos(ang),y+d*k*r*sin(ang),z+j*h))
 for i in range(N):f.append((2*i,2*((i+1)%N),2*((i+1)%N)+1,2*i+1))
 f.extend([tuple(range(0,N*2,2))[::-1],tuple(range(1,N*2,2))])
 return mesh('Roca',v,f,m)
def box(n,x,y,z,w,d,h,m):
 v=[(x+i*w/2,y+j*d/2,z+k*h/2) for k in [-1,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 return mesh(n,v,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m)
group('10 | Boveda y terrazas')
for t in (-1,1):
 box('Suelo',0,t*41,-1.24,130,42,2,sl[2]);box('Suelo',t*41,0,-1.24,42,40,2,sl[2])
 box('Fondo',0,t*62,17,130,3,44,ink);box('Fondo',t*62,0,17,3,130,44,ink)
 for i in range(25):
  box('Tabla',t*23.7,-19.2+i*1.6,-.14,7.4,1.57,.25,wood)
  box('Tabla',0,t*(20.7+i*.31),-.14,40,.29,.25,wood)
box('Boveda',0,0,36,130,130,4,sl[0])
for i in range(38):
 a=i*2*pi/38
 for j,r in enumerate([55,46,39]):
  x=r*cos(a);y=r*sin(a)
  if y>2 and x<-18:continue
  if j and y>2 and x>18:continue
  if j and y<-23 and abs(x)<23:continue
  h=u(21,32) if j==0 else u(10,18) if j==1 else u(2,7)
  rock(x,y,-1,9,8,h+1,R.choice(sl))
  if i%2==0:gem('RacimoSueloB',x,y,h-.15,u(.63,1.03),i%3==0,a)
 rock(47*cos(a),41*sin(a),u(29,33),11,10,11,R.choice(sl),8,1.36)
for i in range(88):
 x=u(-46,46);y=u(-23,48);z=u(25,31)
 if y>8 and abs(x)>10:continue
 rock(x,y,z,5,6,10,R.choice(sl),7,1.55)
 rock(x,y,z+.2,1.7,1.52,-u(2,7),sl[1],6,.025)
 if i%4==0:gem('RacimoTecho',x,y,z+.3,u(.48,.98),i%8==0,i)
def prism(x,y,z,r,h,tilt):
 v=[];f=[]
 for i in range(6):
  a=i*pi/3+.27
  for k in [0,.75]:
   v.append((x+r*cos(a)+tilt*k,y+r*sin(a),z+h*k+.35*cos(a)))
 v.append((x+tilt,y+.36,z+h))
 for i in range(6):
  j=2*i;l=(j+2)%12
  f.extend([(j,l,l+1,j+1),(j+1,l+1,12)])
 o=mesh('Prisma',v,f,am)
 for m in [lav,mat('Faceta oscura',(.21,.012,.51),.65,.16),mat('Punta',(.91,.21,1.46),1.16,.2)]:o.data.materials.append(m)
 for i,p in enumerate(o.data.polygons):p.material_index=([0,2,1,0,2,0] if i%2==0 else [3,1,3,1,0,3])[i//2]
group('11 | Amatistas y cuarzos')
for t in (-1,1):
 x=t*19
 prism(x,29,6,3.34,19.6,t*1.78)
 prism(x+t*4,28,6,2.06,13.7,t*4.6)
 prism(x-t*3.6,28,6,1.77,12,-t*3.8)
 rock(x,31,-1,10,9,7,sl[1])
 gem('CristalGigante',x,31,5.2,.89,False,.25*t)
 gem('RacimoSueloA',x-t*3,27,5,2.03,False,t)
 gem('RacimoSueloB',x+t*4,28,5,1.64,False,t)
 for j in range(8):
  X=x+u(-7,7);Y=u(22,26);H=u(1,4)
  rock(X,Y,-.5,3.5,3.3,H,sl[j%3])
  if j%2:gem('RacimoSueloA',X,Y,H-.68,u(.46,.8),True,j)
 light((x,24,10),1550,(.5,.055,1),4)
 for j in range(6):
  Y=-17+j*6
  if t>0 and Y>0:continue
  rock(31*t,Y,-.4,3,3,1.61,sl[1])
  gem('RacimoSueloB',31*t,Y,1,.82,j%2==0,j)
for x,y in [(37,20),(35,5),(24,18),(-18,24),(-10,28),(11,28)]:
 gem('RacimoSueloA',x,y,0,.78,True,x)
for x in (23,35):
 rock(x,32,-1,6,6,15,sl[0])
rock(29,32,11,11,8,8,sl[1])
box('Interior tunel',29,28.6,4.5,9,1,9,ink)
group('12 | Cascada de dos saltos')
water=mat('Laguna',(.009,.32,.48),.5,.12);foam=mat('Espuma',(.38,1,1),1.84)
falls=[mat('Agua'+str(i),c,1.04,.2) for i,c in enumerate([(.011,.6,.73),(.02,.43,.59),(.033,.72,.73),(.014,.52,.66)])]
rock(-33,24,-.28,13,12,.38,water,32,1,.025)
for i in range(22):
 a=i*pi/11
 rock(-35+13*cos(a),25+12*sin(a),-.45,u(1,3),2,u(.8,2.3),sl[i%4])
for x,y,top,end,w in [(-34,34,21,11,7),(-31,27,11,.17,7)]:
 rock(x,y+4,-.75,10,7,top+.65,sl[1],9,.91)
 rock(x,y+2,top-.25,6,5,.34,water,15,1)
 for t in (-1,1):
  rock(x+5.6*t,y,0,3,3,top+.7,sl[0],6,.86)
  gem('RacimoSueloB',x+6*t,y,top+.52,.78,True,t)
 for i in range(22):
  X=x-w/2+i*w/22;W=w/22+.022
  offset=u(0,.24)
  def sheet(X,W,M,off,stop):
   vs=[]
   for Y,Z in [(0,top+.11),(-2,top+.12),(-3,top-.15),(-3.52,top-1),(-3.93,top-3),(-4.25,stop)]:
    vs.extend([(X,y+Y-off,Z),(X+W,y+Y-off,Z)])
   mesh('Velo',vs,[(j,j+2,j+3,j+1) for j in range(0,10,2)],M)
  sheet(X,W,falls[i%4],offset,end)
  if i%3==0:sheet(X,.065,foam,offset+.05,u(end+.2,top-4))
  rock(X,y-4.3+u(-.4,.4),end-.08,u(.28,.7),.57,u(.15,.82),foam,6,.36)
 light((x,y-6,end+3),1200,(.02,.85,1),3)
for i in range(59):
 rock(u(-40,-26),u(17,25),.1,u(.25,1.33),.06,.018,falls[i%4],6,1)

group('13 | Puesto de geodas')
for name,txt in [('MINA SUPERFICIAL','CAVERNA CRISTALINA'),('POZO 01','POZO 02')]:
 o=b.data.objects[name];w=o.dimensions.x;o.data.body=txt;b.context.view_layer.update();o.scale.x*=w/o.dimensions.x;o.name=txt
 o.data.materials.clear();o.data.materials.append(mat('Marfil',(1,.72,.39),1.7))
for o in list(s.objects):
 if o.name=='Toldo_y_sacos':o.scale=(.83,.78,.72);o.location=(-5,-2,0)
 if o.name.startswith('Caja') and o.location.x<0:o.location.x-=4
box('Mesa',-28,1.3,2.53,8,3,.4,wood)
for x in [-31,-25]:
 for y in [.3,2.3]:box('Pata',x,y,1.2,.42,.42,2.42,wood)
rock(-28,1.3,2.72,1.6,1,1.9,sl[2],8,.71)
gem('RacimoSueloB',-28,.6,2.78,.48,False,.33)
gem('RacimoSueloA',-25,1,2.78,.25,True,.7)
for n,r,y,m in [('Marco',2.64,19,sl[1]),('Bisel',2.23,18.88,gold),('Diamante',2,18.77,lav)]:
 v=[(r*sin(i*pi/2),y,18.15+r*cos(i*pi/2)) for i in range(4)]+[(0,y-(1 if n=='Diamante' else .06),18.15)]
 mesh(n,v,[(i,4,(i+1)%4) for i in range(4)],m)
for o in list(col.objects):
 if o.type=='MESH' and not o.name.startswith(('Pata','Mesa','Racimo','Roca')):continue
 if o.type=='MESH':
  if o.location.x<-22 or o.name.startswith(('Pata','Mesa')) or (o.name.startswith('Roca') and o.data.vertices[0].co.x<-22):o.location+=Vector((1,-2,0))
for X in (-49,-40,-30,-22):
 rock(X,47,-1,11,10,29,sl[0])
 gem("RacimoSueloA",X,41,27.8,.75,True)
for t in (-1,1):
 for j in range(6):
  x=t*(14+4*j)
  rock(x,12,25.6+u(-.7,1),7,7,11,sl[0])
  if j in (1,5):gem("RacimoTecho",x,12,26.5,.9,False)
group('14 | Luz')
for x in [-13,13]:
 light((x,18,9),550,(1,.44,.095))
for x,y in [(-29,-2),(29,23),(0,12),(19,0),(-19,-11),(13,-18),(-11,-18)]:
 light((x,y,5),530,(1,.43,.13),2)
for x,y in [(-30,35),(0,32),(32,32),(39,6),(-33,-8),(0,-30)]:
 light((x,y,17),5800,(.11,.22,1),13,True)
light((0,0,24),6700,(1,.68,.47),22,True)
light((0,2,16),4400,(1,.73,.57),12,True).rotation_euler.x=1.22
light((0,15,20),760,(.53,.1,1),3)
for x,y,z in [(-26,-4,5),(13,17,9),(-13,17,9),(29,24,7),(0,11,-2),(0,11,-9)]:
 light((x,y,z),880,(1,.41,.05),1.4)
for x in [-20,20]:
 light((x,21,11),2300,(.62,.023,1),4)
 for i in range(4):
  prism(x+u(-4,4),25+u(-2,2),4,1.02,u(5.2,9),u(-3.4,3.4))
for x in [-44,-39,-35,-27,-19,20,25,32,39,44]:
 rock(x,40,28,8,9,10,sl[0])
for x in [23,36]:
 for z in [0,5,10]:
  rock(x,26,z,3.6,3.9,5.54,sl[1])
gem('RacimoSueloB',33,23,0,.72,True)
for i in range(16):
 rock(-44,11+i*2,-1,6,7,u(12,26),sl[0])
light((-36,24,9),1500,(.01,.69,1),4)
s.world.color=(.02,.025,.06)
c=s.camera;c.location=(0,-43,16);c.data.lens=22;c.rotation_euler=(Vector((0,9,5.6))-c.location).to_track_quat('-Z','Y').to_euler()
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.view_settings.exposure=-.31
tree=b.data.node_groups.new('Resplandor cristalino','CompositorNodeTree');s.compositing_node_group=tree
tree.interface.new_socket(name='Image',in_out='OUTPUT',socket_type='NodeSocketColor')
src=tree.nodes.new('CompositorNodeRLayers');gl=tree.nodes.new('CompositorNodeGlare');out=tree.nodes.new('NodeGroupOutput')
for nm in ['Type','Glare Type']:
 if gl.inputs.get(nm):gl.inputs[nm].default_value='Fog Glow'
for n,v in [('Threshold',1.35),('Strength',.6),('Size',.47)]:
 if gl.inputs.get(n):gl.inputs[n].default_value=v
tree.links.new(src.outputs['Image'],gl.inputs['Image']);tree.links.new(gl.outputs['Image'],out.inputs[0])
s.render.resolution_x=1536;s.render.resolution_y=896;s.cycles.samples=6
s.render.filepath='//Pozo02_Cristalina.png'
b.ops.wm.save_as_mainfile(filepath=str(D/'Pozo02_Cristalina.blend'))
s.render.resolution_percentage=100
b.ops.render.render(write_still=True)
