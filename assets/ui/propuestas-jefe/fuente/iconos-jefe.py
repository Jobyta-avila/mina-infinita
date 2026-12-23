# Dibujos del marcador de la pelea: retratos y puño de Brumito, témpano y corazones.
# Uso: blender -b copia-de-Brumito_v2.blend -P iconos-jefe.py  (deja out/ico_*.png junto al .blend; no guarda el .blend)
import math,bpy
from mathutils import Vector
UI=r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/"
# piezas del jefe, con la pose de reposo, antes de que los iconos escondan la escena
CARAS={"despierto":("Ojos_Abiertos","Boca_Sonrisa"),"cansado":("Ojos_Cerrados","Boca_Bostezo")}
for n in ("Ojos_Abiertos","Ojos_Cerrados","Boca_Sonrisa","Boca_Bostezo"):
    o=bpy.data.objects[n]; o.hide_viewport=False; o.hide_render=False; o.hide_set(False)
bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); HECHAS={}
for n in ("Cabeza","Mano_D","Ojos_Abiertos","Ojos_Cerrados","Boca_Sonrisa","Boca_Bostezo"):
    e=bpy.data.objects[n].evaluated_get(dg); me=bpy.data.meshes.new_from_object(e); me.transform(e.matrix_world); HECHAS[n]=me
exec(open(UI+"propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
def pieza(n): o=bpy.data.objects.new('b_'+n,HECHAS[n]); C.objects.link(o); return o
M['cor']=mat('cor','#F2495F',.12,.4); M['corL']=mat('corl','#FF9AA6',.2,.4); M['corD']=mat('cord','#B32A45',.05)
M['hue']=mat('hue','#3A3450',0); M['hueL']=mat('huel','#5A5276',0); M['hueD']=mat('hued','#2A2539',0)
M['nieve']=mat('ni','#F4FBFF',.15); M['hielo']=mat('hi','#22386B',.05); M['turq']=mat('tq','#2FD3CC',.35)
def corazon(a,b,c):
    p=[(0,-1.15),(-.62,-.62),(-1.12,-.02),(-1.2,.5),(-.88,.94),(-.42,.98),(0,.62),(.42,.98),(.88,.94),(1.2,.5),(1.12,-.02),(.62,-.62)]
    n=len(p); v=[(x,.32,z) for x,z in p]+[(x,-.05,z) for x,z in p]+[(x*.62,-.42,z*.62+.03) for x,z in p]
    mesh('lados',v,[(k,(k+1)%n,(k+1)%n+n,k+n) for k in range(n)],c)
    izq=[k for k in range(n) if 1<=k<=5]; mesh('claro',v,[(k+n,(k+1)%n+n,(k+1)%n+2*n,k+2*n) for k in izq],b)
    mesh('oscuro',v,[(k+n,(k+1)%n+n,(k+1)%n+2*n,k+2*n) for k in range(n) if k not in izq],c)
    mesh('frente',v,[tuple(range(2*n,3*n))],a)
corazon('cor','corL','corD'); shoot('ico_corazon',-14,8)
corazon('hue','hueL','hueD'); shoot('ico_corazon_vacio',-14,8)
cyl('hielo',(0,0,-.32),1.0,.5,12); cyl('turq',(0,0,-.02),1.2,.22,12); cyl('hielo',(0,0,.1),.98,.1,12); cyl('nieve',(0,0,.17),.8,.12,12)
for x,y,h in ((0,-.2,1.0),(-.5,.1,.65),(.5,.15,.75)): shard('hielo',(x,y,-.5),.24,h,(math.pi,0,0))
shoot('ico_tempano',-20,26)
pieza('Mano_D'); shoot('ico_puno',-20,6)
for n,ps in CARAS.items():
    pieza('Cabeza')
    for q in ps: pieza(q)
    shoot('ico_brumito' if n=="despierto" else 'ico_brumito_'+n,-16,4)
print("LISTO",[(i.name,i.filepath,i.has_data) for i in bpy.data.images if i.source=="FILE"][:4])
