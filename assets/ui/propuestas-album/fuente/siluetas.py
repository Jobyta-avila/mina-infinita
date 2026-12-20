# Siluetas de las reliquias sin descubrir: misma forma, relleno oscuro y borde de tinta. Uso: blender -b -P siluetas.py -- <carpeta con rel_*.png>
import bpy,sys,os,numpy as np
d=sys.argv[sys.argv.index('--')+1]
for f in sorted(os.listdir(d)):
    if not f.startswith('rel_'): continue
    im=bpy.data.images.load(os.path.join(d,f)); W,H=im.size; A=np.array(im.pixels[:],dtype=np.float32).reshape(H,W,4)
    lum=A[...,:3].mean(-1); body=lum>.17
    out=A.copy(); out[...,:3]=np.where(body[...,None],np.array([.34,.30,.46])+0*A[...,:3],A[...,:3])
    n=bpy.data.images.new('s',W,H,alpha=True); n.pixels=out.ravel().tolist(); n.filepath_raw=os.path.join(d,'sil'+f[3:]); n.file_format='PNG'; n.save()
print('LISTO')
