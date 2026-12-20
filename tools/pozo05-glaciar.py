from pathlib import Path
tools=Path(__file__).parent
v4=(tools/'pozo04-volcan.py').read_text(encoding='utf-8-sig')
exec(v4[:v4.index('palette.update')].replace("Pozo04_Volcan","Pozo05_Glaciar").replace('exec(au.split','exec(au.split'))
# Shared geometry helpers
exec(v4[v4.index('def poly'):v4.index('def magma')])
exec(v4[v4.index('geo='):v4.index('rock(-29,18')])
for key,rgb,e in [('Bas',(.042,.16,.39),.18),('Bas2',(.19,.42,.74),.21),('Bas3',(.018,.05,.16),.12),('Hielo',(.006,.39,.8),.44),('Nieve',(.78,.92,1),.42),('Cian',(.001,.86,.59),1.08),('Claro',(.025,.79,1),.84),('Zafiro',(.009,.042,.62),.59),('Azul',(.035,.21,1),.42),('Tela',(.98,.245,.041),.35),('Forro',(.65,.085,.018),.16),('Tinta',(.021,.041,.105),.17),('Blanco',(1,.97,.94),1.82),('Farol',(1,.53,.05),5)]:
 palette[key]=material(key,rgb,0,e)
exec(au[au.index("group('02 | Plataforma exterior"):au.index('tower=')])
group('03 | Galeria polar')
with bpy.data.libraries.load(str(D/'Volcan04_Galeria.blend')) as (a,b):
 b.objects=['Boveda','Tunel']
for o in b.objects:
 col.objects.link(o)
 for slot in o.material_slots:
  key={'Basalto':'Bas','Sombra':'Bas3','Pizarra':'Bas2','Escoria':'Hielo','Hierro':'Tinta','Acero':'Ag','Bronce':'Au'}.get(slot.name.split('.')[0])
  if key:slot.material=palette[key]
def jewel(x,y,z,r,h,dx=0,blue=False):
 colors=['Zafiro','Azul','Zafiro','Bas3','Azul','Zafiro'] if blue else ['Cian','Claro','Hielo','Cian','Claro','Cian']
 rings=[[(x+r*cos(i*pi/3)+dx*t,y+r*sin(i*pi/3),z+h*t) for i in range(6)] for t in (0,.71)]
 for i,c in enumerate(colors):
  poly([rings[0][i-1],rings[0][i],rings[1][i],rings[1][i-1]],c)
  poly([rings[1][i-1],rings[1][i],(x+dx,y,z+h)],colors[i-1])
def gems(x,y,z,r):
 for j in [-1,0,1]:jewel(x+j*r,y-abs(j)*.42*r,z,r*(.71 if j else 1),r*(2.55 if j else 4.3),j*r*1.25,(x>0)==(j==0))
for x,y,h,r in [(20,29,12,3),(39,25,15,4),(39,9,7,4),(-40,15,14,6),(-19,30,8,5),(-13,36,5,6),(12,36,6,6),(-39,1,5,4),(39,-6,5,4)]:
 rock(x,y,-1,r,r,h+1,'Bas',8,.85,.03)
 rock(x,y,h-.2,r*.89,r*.89,.55,'Nieve',9,.92,.03)
 gems(x,y,h+.2,r*.31)
for i in range(18):
 x=(i-9)*5.4
 rock(x,41,-2,5,5,u(19,36),R.choice(['Bas','Bas3','Bas2']))
for x in [-18,18]:gems(x,24,0,1.44)
gems(35,17,0,1.05)
done('Permafrost')
group('04 | Cascada congelada')
for j in range(3):
 y=16+j*5.6;h=6.7+j*7.2;x=-29-j*.8;w=14-j*2
 B((x,y+5,h/2-.5),(w+3,9,h+1),'Bas',.57)
 B((x,y+4,h),(w+3.3,9.6,.66),'Nieve',.32)
 for i in range(13):
  xx=x+(i-6)*w/13;yy=y+u(-.44,.14);bot=j*7-.4
  B((xx,yy,(bot+h)/2),(w/13+.08,1.55,h-bot+.34),R.choice(['Hielo','Hielo','Bas2','Claro']),.2)
  B((xx,yy,h+.11),(w/13+.28,1.74,u(.4,.76)),'Nieve',.19)
  if i%3!=1:
   k.cyl((xx,yy-.92,h-1.27),.036,2.7,'Claro',r2=.28,segs=5)
for i in range(18):rock(u(-37,-21),u(12.7,15),-.34,1.7,1.36,u(.54,1.44),'Hielo',6,.57)
gems(-23,13,0,1.09)
done('Cascada')
for i in range(32):
 x=u(-39,39);y=u(4,27);h=u(4,13)
 if abs(x)<12:h=min(h,6)
 k.cyl((x,y,33-h/2),.02,h,R.choice(['Hielo','Bas2','Claro']),r2=u(.85,2.3),segs=6)
done('Carambanos')
group('05 | Portico nevado')
for t in [-1,1]:
 x=13*t
 B((x,21,6),(2.2,2,12),'wood_d',.14)
 beam(x,21,7,t*8,21,12,.93)
 for z,h in [(1,2),(9.2,1.1),(11.8,1.4)]:
  B((x,21,z),(2.64,2.4,h),'Tinta' if z==1 else 'Ag',.14)
  disk(x,19.84,z,.26,.25,'Au')
 B((x,21,12.73),(2.83,2.6,.55),'Nieve',.21)
B((0,21,12),(31,2,1.88),'wood_d',.17)
B((0,21,13),(31.2,2.26,.53),'Nieve',.25)
for x in [-8,0,8]:
 z=6.15 if x==0 else 7.31
 rod((x,20,z+1),(x,20,11.44),.075,'Bronce')
 B((x,20,z), (1.17,1.17,1.51),'Farol',.1)
 for dz in [-.8,.8]:B((x,20,z+dz),(1.51,1.51,.28),'Tinta',.08)
 for t in [-1,1]:beam(x+t*.64,19.4,z-.84,x+t*.64,19.4,z+.84,.13,'Tinta')
 k.cyl((x,20,z+1.1),1.15,.54,'Bronce',r2=.3,segs=4,spin=45)
for y,w,h,c in [(19.6,23,6.6,'Ag'),(19.15,22.45,6.1,'Tinta')]:B((0,y,14.83),(w,.84,h),c,.41)
for t in [-1,1]:
 B((t*6.9,19.36,18.05),(9,1.26,.59),'Nieve',.29)
 B((t*5,18.68,13.3),(2.54,.18,.13),'Ag')
for i in range(6):
 a=i*pi/3
 def pt(r,d):return (r*sin(a)+d*cos(a),18.35,19.96+r*cos(a)-d*sin(a))
 beam(*pt(0,0),*pt(3.16,0),.45,'Cian')
 for t in [-1,1]:beam(*pt(1.43,0),*pt(2.43,t*.94),.39,'Cian')
done('Copo_y_portico')
exec(src[src.index('font=bpy'):src.index("group('06")].replace('MINA SUPERFICIAL','GLACIAR ABISAL').replace('POZO 01','POZO 05').replace('(12,','(15.62,').replace('(9.33,','(13.31,').replace('(0,19,z)','(0,18.63,z)').replace('append(tx)',"append(palette['Blanco'])"))
group('06 | Vagon de minerales')
exec(au[au.index("exec(src[src.index('path="):au.index('for j,c in enumerate')])
for j in range(3):gems(0,j-1,2.76,.53)
cart=done('Vagon_Zafiros');cart.location=(28.39,4,.5);cart.rotation_euler.z=.38
group('07 | Expedicion')
for t in [-1,1]:
 x=t*5
 for y in [-4,5]:
  beam(x,y,0,x,y,4,.25)
  beam(x,y,4,0,y,7.8,.29)
 B((x,.5,2),(.16,9,4),'Forro')
 for h,c in [(0,'Tela'),(.25,'Nieve')]:
  B((x/2,.5,5.99+h),(6.86,10.25,.32),c,.14,(0,t*37,0))
 poly([(x,-4.05,0),(x*.64,-4.1,.2),(0,-4.1,7.72),(x,-4.05,4)],'Tela')
 B((x*.63,-4.2,1.28),(1.19,.37,2.5),'Tela',.17,(0,-t*18,0))
 beam(x,-4,4,x*1.28,-5.6,0,.07,'Bronce')
B((0,5,2),(10,.3,4),'Forro')
poly([(-5,5,4),(5,5,4),(0,5,7.8)],'Tela')
B((0,.5,.06),(10,9,.12),'Tela')
hang_lantern(k,0,-3.7,5.7)
rod((0,-3.7,7),(0,-3.7,7.8),.06,'Tinta')
tent=done('Tienda');tent.location=(-30,6.6,0);tent.rotation_euler.z=.77
for i in [-1,1]:
 for j in [-1,1]:B((-25+i*2.6,-2+j,1.21),(.32,.32,2.42),'wood_d')
B((-25,-2,2.5),(6.28,2.74,.26),'wood_l',.1)
gems(-25,-2,2.64,.46)
hang_lantern(k,-23,-2,2.63)
for i in range(3):
 a=i*pi*2/3
 beam(-27.8+1.52*cos(a),-5+1.52*sin(a),0,-27.8,-5,3.98,.17,'Bronce')
k.cyl((-27.8,-5,4),.75,.27,'Au')
rod((-28.7,-4.45,4.61),(-26.9,-5.55,4.61),.48,'Au')
rod((-26.9,-5.55,4.61),(-26.7,-5.67,4.61),.39,'Tinta')
for x,y in [(-23,8),(-25,9)]:
 B((x,y,1),(2,2,2),'wood_m',.1)
 for t in [-1,1]:beam(x-.94,y-1,.99+t*.93,x+.94,y-1,.99-t*.93,.14)
done('Mesa_y_teodolito')
group('08 | Nieve de referencia')
for i in range(210):
 k.cyl((u(-40,40),u(0,30),u(.5,29)),u(.019,.084),.08,'Blanco',r2=.012,segs=5)
done('Referencia_Nieve')
group('09 | Luces')
exec(au[au.index('def light('):au.index('warm=')])
s.world=bpy.data.worlds.new('Polar');s.world.color=(.13,.25,.56)
for x in [-8,0,8]:light((x,18.7,6.3),470,(1,.45,.078),1.3)
for p in [(-29,4,3),(-23,-3,4),(29,21,7),(29,27,6),(27,1,6)]:light(p,810,(1,.39,.055),1.55)
for p in [(-27,12,5),(-29,18,13),(-32,22,21),(29,31,4),(19,26,15),(0,17,20),(37,5,10)]:light(p,680,(.01,.89,1),2)
for t in [-1,1]:
 light((21*t,6,23),4100,(.18,.62,1),14,(27*t,23,7))
 light((19*t,12,4),1260,(1,.51,.2),4)
for z in [-3,-9,-15]:light((0,10,z),660,(.05,.39,1),1)
light((0,-13,23),7300,(1,.81,.63),19,(0,15,8))
light((0,6,24),3220,(.48,.68,1),11,(0,20,15))
exec(au[au.index("exec(src[src.index('bpy.ops.object.camera_add"):au.index('bpy.ops.file.pack_all()')].replace('Pozo03_Aurea','Pozo05_Glaciar'))
b=bpy
exec(geo[geo.index('tree=b.data.node_groups.new'):geo.index('s.render.resolution_x=1536')].replace("Resplandor cristalino","Aurora"))
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
s.view_settings.look='None';s.view_settings.view_transform='Khronos PBR Neutral';s.view_settings.exposure=-.76
s.camera.location=(0,-40,12.4)
s.camera.rotation_euler=(Vector((0,16,8.1))-s.camera.location).to_track_quat('-Z','Y').to_euler()
s.camera.data.lens=20.8
s.cycles.samples=8;s.render.resolution_percentage=100
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Pozo05_Glaciar.blend'))
s.render.resolution_percentage=100
bpy.ops.render.render(write_still=True)

