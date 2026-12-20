from pathlib import Path
import bpy,math
tools=Path(__file__).parent
src=(tools/'pozo01-final.py').read_text(encoding='utf-8-sig')
exec(src.split("group('02")[0].replace("bpy.ops.wm.save_as_mainfile(filepath=str(D/'Pozo01_Canon.blend'))","bpy.ops.wm.save_as_mainfile(filepath=str(D/'Pozo03_Aurea.blend'))"))
def material(name,rgb,metal=0,emit=.04):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=(*rgb,1)
 p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
 p.inputs[0].default_value=(*rgb,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=.29 if metal else .78
 p.inputs['Emission Color'].default_value=(*rgb,1);p.inputs['Emission Strength'].default_value=emit
 return m
palette={'Au':material('Oro pulido',(1,.41,.019),.72,.21),'Ag':material('Plata',(.57,.67,.86),.62,.29),'Pt':material('Platino',(.88,.94,1),.68,.47),'Bronce':material('Bronce',(.62,.21,.046),.6,.13),'Sol':material('Dorado luz',(1,.56,.092),.48,.65),'Veta':material('Pepita',(1,.42,.01),.6,.58),'Bas':material('Pizarra',(.074,.058,.068)),'Bas2':material('Roca',(.145,.102,.091)),'Bas3':material('Sombra',(.031,.024,.037)),'Pilar':material('Cantera',(.31,.197,.14)),'Luz':material('Marfil',(1,.73,.37),0,1.16)}
old_uv=uv_of
def uv_of(c):return (2+list(palette).index(c),.5) if c in palette else old_uv(c)
def done(n):
 global k,B
 n=n+"_"+str(len(s.objects)) if bpy.data.meshes.get(n) else n
 me=k.finish(n);o=obj(n,me)
 for m in palette.values():me.materials.append(m)
 for f in me.polygons:
  idx=me.uv_layers.active.data[f.loop_start].uv.x
  if idx>=2:f.material_index=round(idx)-1
 k=Kit();B=k.box
 return o
def ingot(x,y,z,w,c,a=0):
 # Tapered bullion with chamfered corners
 rings=[]
 for h,ratio in [(0,.97),(.036,1),(.38,.79),(.41,.73)]:
  r=[]
  for i,j in [(-.46,-.33),(.46,-.33),(.5,-.28),(.5,.28),(.46,.33),(-.46,.33),(-.5,.28),(-.5,-.28)]:
   r.append(k.bm.verts.new((x+w*ratio*(i*cos(a)-j*sin(a)),y+w*ratio*(i*sin(a)+j*cos(a)),z+h*w)))
  rings.append(r)
 def F(v):k.color[k.bm.faces.new(v)]=c
 F(rings[0][::-1]);F(rings[-1])
 for l,h in zip(rings,rings[1:]):
  for i in range(8):F([l[i-1],l[i],h[i],h[i-1]])
def chunk(x,y,z,r,c):
 before=set(k.bm.faces)
 bmesh.ops.create_icosphere(k.bm,subdivisions=1,radius=r,matrix=Matrix.Translation((x,y,z))@Matrix.Rotation(u(0,6),4,'Y')@Matrix.Diagonal((1,u(.6,1.1),u(.67,1.18),1)))
 k._paint(before,c)
def disk(x,y,z,r,d,c):rod((x,y,z),(x,y-d,z),r,c,32)
group('02 | Plataforma exterior')
for t in (-1,1):
 B((0,t*43,-1.2),(130,46,2),'Bas2')
 B((t*43,0,-1.2),(46,40,2),'Bas2')
 for i in range(27):
  B((t*27.5,-20+i*1.54,-.21),(15,1.535,.4),['wood_m','wood_l','wood_m'][i%3],.035)
  B((0,t*(20.75+i*1.5),-.22),(40,1.495,.4),'wood_m',.034)
done('Tablones')
tower=src[src.index("group('05"):src.index("group('06")]
tower=tower.replace('MINA SUPERFICIAL','C\u00c1MARA \u00c1UREA').replace('POZO 01','POZO 03').replace("'metal_d'","'Bronce'").replace("'gold_d'","'Au'").replace("'gold'","'Sol'").replace('cu.materials.append(tx)',"cu.materials.append(palette['Luz'])").replace('19.6),(9.33','17.7),(9.33').replace("1.97)]","2.31)]")
exec(tower)
group('03 | Insignia solar')
for r,d,y,c in [(4,.66,19.44,'Bronce'),(3.88,.36,18.8,'Au'),(3.53,.21,18.45,'Sol'),(3.22,.2,18.24,'Bronce'),(3.05,.17,18.07,'Au')]:disk(0,y,18.63,r,d,c)
for i in range(16):
 a=2*pi*i/16
 B((4.12*sin(a),19.14,18.63+4.12*cos(a)),(.88,.68,1.03),'Au',.11,(0,math.degrees(a),0))
 if cos(a)>.1:B((5.76*sin(a),19.1,18.63+5.76*cos(a)),(.44,.44,1.67 if i%2==0 else 1.18),'Sol',.06,(0,math.degrees(a),0))
def pick(x,y,z,t,scale):
 def at(i,j):return (x+scale*(i*cos(t)+j*sin(t)),y,z+scale*(-i*sin(t)+j*cos(t)))
 def stick(i,j,I,J,w,c):beam(*at(i,j),*at(I,J),w*scale,c)
 stick(0,-2.36,0,1.96,.34,'wood_d')
 stick(0,-2.31,0,-1.97,.46,'Au')
 for sign in [-1,1]:
  stick(0,1.55,sign*.75,1.45,.36,'Pt')
  stick(sign*.7,1.45,sign*1.34,1.12,.25,'Ag')
 stick(0,1.28,0,1.8,.54,'Au')
pick(0,17.58,18.54,.74,1);pick(0,17.24,18.54,-.74,1)
done('Sello_picos_cruzados')
group('04 | Mesa de ensayo')
for i in range(4):B((-26,2+i*.91,3.08),(12,.9,.48),'wood_m',.065)
for x in [-31,-21]:
 for y in [2.4,4.3]:
  B((x,y,1.45),(.64,.64,3),'wood_d')
  B((x,y,.25),(.75,.75,.46),'Bronce')
  beam(x,y,1.2,x+(1.58 if x<-25 else -1.58),y,2.84,.4)
B((-26,2.38,2.62),(11,.39,.58),'wood_d')
B((-31.41,5,4.28),(.42,.46,8.56),'wood_d')
B((-30.38,5,8.34),(2.77,.44,.43),'wood_m')
hang_lantern(k,-29.4,5,7)
pick(-29.2,1,1.93,-.28,.94)
done('Mesa_de_tasacion')
for x,c in [(-30,'Ag'),(-26,'Au'),(-22,'Pt')]:
 for j in range(3):
  for i in range(3-j):ingot(x+(i-1+j/2)*1.14,2.36,3.32+j*.45,1.11,c)
done('Lingotes_de_muestra')
X=-26;Y=4.13
for z,r,h,end,c in [(3.32,1.06,.22,1.06,'Bronce'),(3.54,.92,.39,.61,'Au'),(3.93,.58,.21,.58,'Sol'),(4.14,.37,1.14,.19,'Au'),(5.28,.39,.34,.28,'Bronce'),(5.62,.22,2.38,.15,'Au'),(8,.33,.22,.33,'Sol'),(8.22,.27,.57,.025,'Au')]:
 k.cyl((X,Y,z),r,h,c,r2=end,segs=16)
for t in [-1,1]:
 beam(X,Y,7.48,X+1.7*t,Y,7.74,.25,'Au')
 beam(X+1.7*t,Y,7.74,X+3.3*t,Y,7.53,.2,'Au')
 x=X+3.3*t
 disk(x,Y+.16,7.53,.19,.32,'Sol')
 for j in range(3):
  a=2*pi*j/3
  rod((x,Y,7.5),(x+cos(a)*1.15,Y+sin(a)*1.15,5.73),.043,'Sol')
 k.cyl((x,Y,5.26),.37,.46,'Au',r2=1.22,segs=18)
 k.cyl((x,Y,5.72),1.25,.092,'Sol',segs=18)
 k.cyl((x,Y,5.815),1.12,.022,'Bronce',segs=18)
disk(X,Y+.25,7.52,.41,.61,'Bronce');disk(X,Y-.35,7.52,.28,.15,'Sol')
done('Balanza_de_dos_platos')
barr=barrel().finish('Barril')
for x,y,r in [(-30,-1,.94),(-32,-.25,.76),(-32,2,.83)]:obj('Barril',barr,(x,y,0),r)
group('05 | Tren de lingotes')
exec(src[src.index('path=['):src.index('with bpy.data.libraries')])
wagon=(tools/'vagon-v2.py').read_text(encoding='utf-8-sig')
exec(wagon[wagon.index('for y in [-1.14'):wagon.index('rng=random')].replace("'purple_d'","'Bronce'").replace("'purple'","'Sol'").replace("'gold'","'Au'"))
s=bpy.context.scene
for j,c in enumerate(['Ag','Au','Pt']):
 for h in range(2):
  for i in range(2-h):ingot((i-.5+h*.5)*1.26,(j-1)*1.13,2.76+h*.514,1.25,c,.07)
for j in range(10):chunk(u(-.9,.9),u(-.92,.92),3.76,u(.35,.59),'Veta')
cart=done('Vagon_metales_preciosos');cart.location=(28.39,4,.5);cart.rotation_euler.z=.38

def arch(x,y,r,h,d,c,trim):
 for t in [-1,1]:
  X=x+t*(r+.64)
  B((X,y,h/2),(1.35,d,h),c,.085)
  for z,sz,H,C in [(.65,1.97,1.3,'Bas'),(1.46,1.8,.28,'Au'),(h,1.82,.46,'Au')]:
   B((X,y,z),(sz,d+.32,H),C,.07)
 for i in range(15):
  a=pi*(i+.5)/15
  for R0,D0,w,C in [(r+.63,d,1.3,c),(r+1.2,d+.12,.22,trim)]:
   B((x+cos(a)*R0,y,h+sin(a)*R0),(w,D0,2*R0*math.tan(pi/30)+.026),C,.036,(0,-math.degrees(a),0))
 B((x,y-d*.5,h+r+.67),(1.27,.5,1.9),'Bronce',.12)
 B((x,y-d*.5-.3,h+r+.67),(.67,.18,1.42),'Au',.05)
group('06 | Galeria de carga')
for j in range(3):
 arch(29,22+j*5,4.6,6,2,'Pilar' if not j else 'Bas2','Au' if not j else 'Bronce')
 hang_lantern(k,29,23+j*5,8.82)
for t in [-1,1]:B((29+7*t,28,6),(4,10,12),'Bas2',.35)
B((29,34,6),(14,2,14),'Bas3')
for i in range(6):
 k.cyl((22+i*2.8,30,11.9),4.1,u(2.4,5.3),'Bas2' if i%2 else 'Bas',r2=3.3,segs=7)
 chunk(22+i*2.8,27.65,13.16,.72,'Veta')
done('Tunel_de_boveda')
group('07 | Camara de los orfebres')
for t in [-1,1]:
 for x,y,h in [(21*t,29,24),(38*t,17,22),(41*t,2,20)]:
  B((x,y,h*.5),(4.54,5,h),'Pilar',.29)
  for z,w,d,c in [(1,5.8,2,'Bas2'),(2.2,5.4,.43,'Au'),(h-8,5.06,1,'Bronce'),(h-2,4.98,.62,'Bronce'),(h,5.75,.85,'Au'),(h+.82,4.82,.82,'Bronce'),(h+1.39,4.21,.35,'Sol')]:
   B((x,y,z),(w,w+.7,d),c,.11)
  for j in [-1,0,1]:
   B((x+j*.76,y-2.58,h-6.15),(.45,.24,3.33 if j==0 else 2.68),'Au',.08,(0,j*16,0))
  for j in [-1,0,1]:disk(x+j*1.62,y-2.86,h-8,.18,.13,'Au')
 done('Columnas')
 for j in range(6):
  x=t*(15+6.75*j);y=34-j*2.28
  arch(x,y,2.69,5,1.9,'Bas2','Bronce')
  hang_lantern(k,x,y-.3,5.2)
  B((x,y,0),(8.7,6,.63),'Pilar')
  for d in (-3.4,0,3.4):B((x+d,y-2.3,1.22),(.23,.22,2),'Bronce')
  B((x,y-2.3,2.16),(8,.28,.27),'Au')
 balcony=done('Arcadas');balcony.location.z=12.8
group('08 | Vetas de metales')
for i in range(36):
 a=2*pi*i/36
 k.cyl((54*cos(a),54*sin(a),-1),10,u(31,38),R.choice(['Bas','Bas2','Bas3']),r2=10,segs=7,spin=i*13)
 k.cyl((39*cos(a),39*sin(a),u(26,31)),12,12,'Bas3',r2=16,segs=6,spin=i*13)
done('Boveda')
B((0,0,38),(130,130,4),'Bas3')
done('Techo')
for t in [-1,1]:
 for j in range(3):
  for i in range(15):
   x=t*(2.4+i*3.44);y=31- .012*i**3+j*5.6
   if t>0 and 18<x<39 and y<36:continue
   if abs(x)>37:y-=7
   if abs(x)>36:x=t*(37+3*j);y-=max(i-11,0)*3
   h=1.3+j*4.35+i*.58+u(-.78,.78)
   if j==2:h=min(h,12.7)
   k.cyl((x,y,-1.5),5.3,h+1.5,R.choice(['Bas','Bas2','Bas3']),r2=4.36,segs=7,spin=u(0,55))
   for q in range(8):
    chunk(x+u(-2.5,2.5),y-2.7+u(-.53,.53),h+.09,u(.48,1.17),['Ag','Veta','Pt'][j] if t<0 else ['Veta','Ag','Veta'][j])
  done('Filon')
 for i in range(7):
  x=t*(36+u(0,3));y=14-5*i
  h=u(5,10)
  k.cyl((x,y,-1),4,h+1,'Bas',r2=3.2,segs=6)
  for j in range(6):chunk(x-t*2,y+u(-2,2),h+.12,u(.4,.93),['Veta','Ag'][i%2])
 done('Laterales')
group('09 | Luz en suspension')
for t in [-1,1]:
 for j in range(48):
  z=u(8,28)
  chunk(t*(12+(z-18)*.39)+u(-4,4),u(12,24),z,u(.023,.069),'Luz')
done('Polvo_dorado')
for i,(x,y) in enumerate([(-10,17),(15,20),(-29,7)]):
 bpy.ops.mesh.primitive_cone_add(vertices=24,radius1=3.85,radius2=1.7,depth=25,location=(x,y,21))
 o=bpy.context.object;o.name='Haz_de_luz_'+str(i);o.rotation_euler.y=.39 if x<0 else -.35
 m=bpy.data.materials.new('Niebla dorada');m.use_nodes=True;nt=m.node_tree;nt.nodes.clear()
 out=nt.nodes.new('ShaderNodeOutputMaterial');vol=nt.nodes.new('ShaderNodeVolumePrincipled')
 vol.inputs['Density'].default_value=.006;vol.inputs['Emission Color'].default_value=(1,.42,.042,1);vol.inputs['Emission Strength'].default_value=.034
 nt.links.new(vol.outputs[0],out.inputs['Volume']);o.data.materials.append(m)
group('10 | Iluminacion')
s.world=bpy.data.worlds.new('Ambar');s.world.color=(.19,.16,.21)
def light(p,power,color,r,target=None):
 d=bpy.data.lights.new('Luz','AREA' if target else 'POINT');d.energy=power;d.color=color
 o=bpy.data.objects.new('Luz',d);col.objects.link(o);o.location=p
 if target:d.size=r;o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
 else:d.shadow_soft_size=r
warm=(1,.52,.14)
for t in [-1,1]:
 light((t*30,18,17),1280,(1,.47,.12),4,(t*30,26,18))
 light((t*21,8,23),4700,(1,.72,.46),12,(t*27,7,1))
 light((t*16,22,23),4500,(1,.63,.32),9,(t*24,34,7))
 light((t*31,-8,13),2700,(.66,.76,1),6,(t*27,6,3))
 for j in range(6):light((t*(15+6.75*j),32-j*2.28,18),490,warm,1.4)
light((0,-12,21),3100,(1,.75,.49),18,(0,17,11))
light((-9,7,23),1350,(1,.83,.62),8,(0,20,15))
light((4,31,12),2300,(1,.44,.09),4)
for x,y,z in [(-29,4,7),(29,22,8),(29,27,8),(0,11,-3),(0,11,-9),(-12,0,-3),(12,0,-3)]:
 light((x,y,z),580,warm,1.6)
exec(src[src.index('bpy.ops.object.camera_add'):src.index('bpy.ops.file.pack_all')].replace('Pozo01_Canon','Pozo03_Aurea').replace('0,-41,17','0,-43,16').replace('lens=23','lens=22'))
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast';s.view_settings.exposure=.12
s.cycles.samples=8;s.render.resolution_x=1536;s.render.resolution_y=896
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Pozo03_Aurea.blend'))
s.cycles.samples=7;s.render.resolution_percentage=100
bpy.ops.render.render(write_still=True)
