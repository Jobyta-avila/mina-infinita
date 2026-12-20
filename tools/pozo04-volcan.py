from pathlib import Path
tools=Path(__file__).parent
au=(tools/'pozo03-aurea.py').read_text(encoding='utf-8-sig')
exec(au.split("group('02 | Plataforma exterior")[0].replace('Pozo03_Aurea','Pozo04_Volcan'))
palette.update({'Hierro':material('Hierro',(.135,.133,.177),.53),'Borde':material('Acero',(.34,.32,.38),.62),'Lava':material('Lava',(1,.104,.001),0,2.29),'Fuego':material('Incandescente',(1,.34,.002),0,3.78),'Rio':material('Magma',(.86,.022,.0),0,.57),'Piedra':material('Basalto',(.054,.044,.068)),'Negro':material('Escoria',(.021,.013,.023)),'Vidrio':material('Obsidiana',(.073,.018,.17),.74,.15),'Violeta':material('Arista',(.28,.04,.54),.59,.32)})
exec(au[au.index("group('02 | Plataforma exterior"):au.index('tower=')])
def poly(v,c):
 f=k.bm.faces.new([k.bm.verts.new(p) for p in v]);k.color[f]=c
def magma(x,y,z,r):
 # Hot core with detached irregular facets
 origin=Vector((x,y,z))
 tmp=bmesh.new()
 bmesh.ops.create_icosphere(tmp,subdivisions=1 if r<2 else 2,radius=r)
 for v in tmp.verts:v.co*=u(.87,1.11)
 for f in tmp.faces:
  pts=[v.co.copy() for v in f.verts];ctr=sum(pts,Vector())/3
  poly([origin+p*.89 for p in pts],'Lava' if R.random()<.73 else 'Fuego')
  top=[origin+ctr+(p-ctr)*.928 for p in pts]
  poly(top,R.choice(['Piedra','Bas3','Negro']))
  for i in range(3):
   a=top[i];d=top[i-1]
   poly([a,d,origin+(d-origin)*.92,origin+(a-origin)*.92],'Rio')
 tmp.free()
def chain(x,y,z,count):
 for j in range(count):
  old=set(k.bm.faces)
  pts=[]
  for i in range(12):
   a=i*pi/6
   pts.append(Vector((x+.205*cos(a)*(j%2),y+.205*cos(a)*(1-j%2),z-.54*j+.375*sin(a))))
  for i in range(12):rod(pts[i-1],pts[i],.077,'Borde',6)
group('03 | Malacate y sello')
tower=src[src.index("group('05"):src.index('for i in range(12):',src.index("group('05"))]
exec(tower.replace("'gold_d'","'Borde'").replace("'stone_d'","'Hierro'").replace("'wood_m'","'wood_d'"))
for r,y,c in [(3.84,20,'Hierro'),(3.32,19.68,'Bronce'),(3.15,19.53,'Negro')]:
 rod((0,20.62,18.05),(0,y,18.05),r,c,6)
for i in range(6):disk(3.56*cos(i*pi/3),19.95,18.05+3.56*sin(i*pi/3),.172,.18,'Borde')
magma(0,19.37,18.08,2.82)
done('Nucleo')
beam(10,21,17.85,10,12,17.85,.67,'Hierro')
beam(10,21,12,10,14,17.85,.49,'Hierro')
for r,d,c in [(1.42,.8,'Hierro'),(1.16,.9,'Negro'),(.44,1.21,'Borde')]:disk(10,12.4,17.85,r,d,c)
for i in range(4):
 a=i*pi/2
 beam(10,11.42,17.85,10+1.23*cos(a),11.42,17.85+1.23*sin(a),.21,'Hierro')
rod((2.9,20,19.21),(10,12,19.21),.126,'Borde')
done('Polea')
chain(10,11.16,17.61,22)
done('Cadena')
for z,r,h,c in [(2.74,1.21,2.2,'Hierro'),(2.87,1.35,.28,'Bronce'),(4.71,1.62,.29,'Borde')]:
 k.cyl((10,11.16,z),r,h,c,r2=r+.32 if h>1 else r,segs=12)
for t in [-1,1]:rod((10,11.16,6.3),(10+t*1.5,11.16,4.89),.104,'Borde')
for i in range(12):
 a=i*pi/6
 rod((10+1.55*cos(a),11.16+1.55*sin(a),4.84),(10+1.71*cos(a),11.16+1.71*sin(a),4.84),.088,'Au')
magma(10,11.16,4.78,1.06)
done('Cubo')
sign=src[src.index('for z,w,h in [(12'):src.index("group('06")]
exec(sign.replace('MINA SUPERFICIAL','N\u00daCLEO VOLC\u00c1NICO').replace('POZO 01','POZO 04').replace("'wood_d'","'Bronce'").replace("'wood_m'","'Hierro'").replace("'gold'","'Borde'").replace('cu.materials.append(tx)',"cu.materials.append(palette['Luz'])").replace('19.6),(9.33','18.9),(9.33'))
group('04 | Vagon de magma')
exec(au[au.index("exec(src[src.index('path="):au.index('for j,c in enumerate')].replace('"\'Sol\'"','"\'Lava\'"').replace('"\'Au\'"','"\'Hierro\'"'))
for i in range(7):
 a=i*pi*2/7
 magma(.84*cos(a),1.28*sin(a),2.94,u(.59,.78))
magma(0,0,3.56,1.02)
cart=done('Vagon_magma');cart.location=(28.39,4,.5);cart.rotation_euler.z=.38
group('05 | Galeria de basalto')
for j in range(3):
 y=22+j*5
 for t in [-1,1]:
  B((29+t*4.7,y,3.57),(1.26,1.9,7.14),'Hierro',.14)
  B((29+t*4.7,y,.71),(1.7,2.23,1.42),'Bas3',.13)
  beam(29+t*4.7,y,6.64,29+t*2.5,y,9.24,1.37,'Hierro')
  B((29+t*4.7,y,6.62),(1.5,2.17,1.1),'Borde')
  for h,x in [(6.62,4.7),(9.2,2.51),(1.18,4.7)]:disk(29+t*x,y-.94,h,.194,.26,'Bronce')
 B((29,y,9.26),(6,2,1.39),'Hierro',.09)
 B((29,y,9.31),(1.03,2.32,1.65),'Borde')
 hang_lantern(k,29,y,7.42)
for t in [-1,1]:B((29+t*7,29,6),(4,11,12),'Piedra',.42)
B((29,35,5),(13,2,12),'Negro')
done('Tunel')
group('06 | Herreria')
# Forge open towards the player, separate flue and refractory hearth
X=-29;Y=4
B((X,Y,1.24),(6.4,5.4,2.48),'Piedra',.18)
for t in (-1,1):
 B((X+2.57*t,Y,3.68),(1.05,4.77,2.84),'Bas',.09)
 beam(X+2.58*t,Y,4.95,X+1.74*t,Y,6,1.1,'Hierro')
 B((X+2.62*t,Y-2.51,3.54),(.92,.33,2.59),'Hierro')
 for z in [1.14,2.11,4.53,5.5]:disk(X+t*2.64,Y-2.69,z,.119,.17,'Borde')
B((X,Y+1.82,4),(5.38,1,3.9),'Bas3')
B((X,Y,5.65),(6.37,5.28,1.53),'Hierro',.14)
for i in range(4):
 w=3.4-i*.22
 B((X,Y,6.78+i*.79),(w,w,.77),'Bas2',.06)
for z in [6.38,9.9]:B((X,Y,z),(3.98,3.76,.41),'Borde')
B((X,Y-1.12,2.55),(6.75,4.86,.38),'Hierro')
B((X,Y-1.85,2.81),(4.53,2.4,.18),'Lava')
for x in range(5):
 for i in range(3):chunk(X+x*.88-1.72,Y-2.75+i*.71,2.97,u(.34,.56),R.choice(['Negro','Rio','Bas']))
for i in range(13):
 k.cyl((X+u(-1.53,1.53),Y-1.82,2.9),u(.22,.54),u(.76,2.08),R.choice(['Lava','Fuego']),r2=.005,rot=(0,u(-18,18),0),segs=5)
done('Horno')
X=-25.5;Y=-2.52
for z,w,d,h,c in [(.88,3.47,2.79,1.76,'wood_d'),(.3,3.7,3,.4,'Hierro'),(1.74,3.68,2.93,.44,'Hierro'),(2.14,3.29,2.22,.41,'Borde'),(2.76,1.82,1.48,1.07,'Hierro'),(3.57,3.84,1.98,.79,'Borde')]:
 B((X,Y,z),(w,d,h),c,.103)
k.cyl((X-1.86,Y,3.56),.56,1.88,'Borde',r2=.092,segs=8,rot=(0,-90,0))
beam(X+2.72,Y-1.83,.21,X+1.16,Y-1.83,3.12,.23,'wood_m')
B((X+1.34,Y-1.83,2.8),(1.54,.73,.68),'Hierro',.09,(0,-24,0))
for t in [-1,1]:
 B((X+1.34+t*.67,Y-1.83,2.8+t*.3),(.31,.81,.79),'Borde',.05,(0,-24,0))
 disk(X+t*1.24,Y-1.44,1.76,.117,.15,'Bronce')
done('Yunque_y_martillo')
obj('Caja',supply_crate().finish('Caja_herreria'),(-31,-1,0),.76)

group('07 | Coladas')
geo=(tools/'pozo02-cristalina.py').read_text(encoding='utf-8-sig')
def mesh(n,v,f,m):
 for inds in f:poly([v[l] for l in inds],m)
def rock(x,y,z,w,d,h,m,N=8,t=.78,noise=.12):
 a=u(0,1);rows=[]
 for j in range(N):
  g=2*pi*j/N+a;r=u(1-noise,1+noise)
  rows.append([k.bm.verts.new((x+w*f*r*cos(g),y+d*f*r*sin(g),z+l*h)) for l,f in enumerate((1,t))])
 for j in range(N):k.color[k.bm.faces.new(rows[j-1]+rows[j][::-1])]=m
 for j in [0,1]:k.color[k.bm.faces.new([row[j] for row in rows])]=m
rock(-29,18,-.37,9,8,.63,'Rio',26,1,.048)
for i in range(50):
 x=u(-36,-22);y=u(12,24)
 if ((x+29)/9)**2+((y-18)/8)**2<.96:
  rock(x,y,.24,u(.39,1.9),u(.12,.48),.064,R.choice(['Lava','Fuego','Negro']),6,1)
defsheet=geo[geo.index('  def sheet('):geo.index('  sheet(X,W,falls')]
import textwrap
exec(textwrap.dedent(defsheet))
for x,y,top,end,w in [(-32,28,21,11,6.9),(-27,20,11,.29,6.5)]:
 rock(x,y+5,-1,10,7,top+.91,'Piedra',10,.95)
 rock(x,y+2,top-.28,6.2,5,.35,'Rio',14,1)
 for t in (-1,1):rock(x+t*6.87,y+1,-1,3.4,4,top+1.34,'Bas3')
 for i in range(24):
  X=x-w/2+i*w/24;off=u(.05,.24)
  sheet(X,w/24+.04,R.choice(['Rio','Rio','Lava','Fuego']),off,end)
  if i%3==0:sheet(X,.125,'Fuego',off+.061,u(end+.31,top-4))
  if i%6==1:chunk(X,y-4.13,top-u(3,8),.44,'Negro')
  rock(X,y-4.45+u(-.51,.4),end-.13,u(.26,.68),.51,u(.3,.78),R.choice(['Lava','Fuego']),6,.35)
done('Cascada_de_lava')
group('08 | Basalto y obsidiana')
def shard(x,y,z,r,h,dx):
 rings=[]
 for j in range(5):
  a=2*pi*j/5
  rings.append([(x+r*cos(a)+dx*f,y+r*sin(a),z+f*h) for f in (0,.7)])
 for i in range(5):
  poly(rings[i]+rings[i-1][::-1],['Negro','Vidrio','Negro','Vidrio','Bas3'][i])
  poly([rings[i][1],rings[i-1][1],(x+dx,y,z+h)],'Violeta' if i%2 else 'Vidrio')
def cluster(x,y,z,H):
 shard(x,y,z,1.32,H,1.18)
 shard(x-1,y,z,1,H*.73,-2.24)
 shard(x+1.34,y-.1,z,.93,H*.63,2)
for i in range(44):
 a=i*2*pi/44
 rock(55*cos(a),55*sin(a),-2,9,9,39,R.choice(['Bas','Piedra','Bas3']),7,1.22)
 rock(41*cos(a),41*sin(a),u(25,31),10,9,13,'Piedra',6,1.44)
B((0,0,37),(128,128,6),'Bas3')
done('Boveda')
for j in range(2):
 for i in range(17):
  x=(i-8)*5.7;y=34+j*7
  if x<-21 or (x>20 and j==0):continue
  h=u(3,7)+j*6+abs(x)*.17
  rock(x,y,-1,6,6,h+1,R.choice(['Bas','Piedra','Bas3']))
  if i%4==0:cluster(x,y,h-.2,u(3,6))
for x,y,h in [(-46,25,16),(-42,18,9),(-39,9,11),(-37,-2,15),(-36,-10,5),(-21,34,16),(38,22,16),(37,11,9),(38,2,15),(37,-6,5),(35,-11,3)]:
 rock(x,y,-1,5.8,7,h+1,'Piedra',7,.87)
 cluster(x,y,h-.09,u(3.8,7.3))
for t in [-1,1]:
 for i in range(7):
  x=t*(37+u(3,8));y=-20+i*8
  rock(x,y,-2,7,6,u(15,26),R.choice(['Bas3','Bas','Piedra']))
for i in range(6):rock(22+i*2.9,30,11.42,4.65,5,u(2.4,6.57),'Bas',7,.85)
for X,Y,H in [(-16,30,10),(19,29,10),(37,25,15),(31,-3,4),(-33,-3,4)]:
 rock(X,Y,-.6,3.5,3.8,H+.5,'Piedra',7,.8)
 cluster(X,Y,H-.22,4.7)
done('Laderas')
for x,y,h in [(-16,29,10),(18,28,10),(38,14,12),(-37,12,9),(31,29,5)]:
 z=0 if x!=31 else 11
 B((x,y,z+h/2),(7,6,h),'Piedra',.45)
 def vein(points):
  for a,d in zip(points,points[1:]):beam(x+a[0],y-3,z+a[1]*h,x+d[0],y-3,z+d[1]*h,.119,'Lava')
 vein([(-1,.97),(.32,.78),(-.3,.6),(1,.33),(.74,.1)])
 vein([(-.3,.6),(-1.8,.55),(-3.12,.69)])
for t in [-1,1]:
 for i in range(23):
  x=t*13.49;y=-12.1+i*1.1
  if i==0:B((x,0,.198),(.69,26,.1),'Hierro',.036)
  k.cyl((x,y,.25),.126,.08,'Borde',segs=8)
 for y in (-13.54,13.54):
  if t==1:B((0,y,.199),(27,.67,.1),'Hierro',.036)
  for j in range(12):k.cyl((t*(j*1.11+.5),y,.26),.116,.083,'Borde',segs=8)
done('Fisuras')
group('09 | Brasas')
for x,y in [(-25,6),(-31,21),(29,3),(0,18)]:
 for j in range(26):chunk(x+u(-5,5),y+u(-4,4),u(3.8,19),u(.017,.069),'Fuego')
done('Chispas')
group('10 | Luces')
exec(au[au.index('def light('):au.index('warm=')])
s.world=bpy.data.worlds.new('Noche');s.world.color=(.095,.075,.14)
for p,e in [((-27,16,7),1130),((-32,23,16),1180),((-29,1,3.63),420),((28,3,5),495),((0,15,18),320),((10,10,6),288),((30,26,7),622)]:
 light(p,e,(1,.136,.018),1.8)
for t in [-1,1]:
 light((22*t,9,22),3650,(.6,.46,1),12,(32*t,21,7))
 light((18*t,16,4),1280,(1,.23,.035),4)
for z in [-3,-9,-15]:light((0,11,z),500,(1,.35,.05),1)
light((0,-14,22),5900,(.97,.69,.55),19,(0,19,11))
light((0,6,24),2860,(.68,.68,1),11,(0,20,15))
light((-20,-6,10),780,(1,.49,.27),5,(-26,2,3))
light((29,15,8),1280,(1,.45,.14),6,(29,24,4))
light((25,-7,11),1360,(1,.56,.22),6,(29,7,2))
exec(au[au.index("exec(src[src.index('bpy.ops.object.camera_add"):au.index('bpy.ops.file.pack_all()')].replace('Pozo03_Aurea','Pozo04_Volcan'))
b=bpy
exec(geo[geo.index('tree=b.data.node_groups.new'):geo.index('s.render.resolution_x=1536')].replace("Resplandor cristalino","Calor"))
s.view_settings.view_transform='Khronos PBR Neutral'
s.view_settings.look='None'
s.view_settings.exposure=-.38
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Pozo04_Volcan.blend'))
s.cycles.samples=7;s.render.resolution_percentage=100
bpy.ops.render.render(write_still=True)
