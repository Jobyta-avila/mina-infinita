import os,sys,importlib.util,random,bpy
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
sp=importlib.util.spec_from_file_location("est",r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/tools/blender-estatuas.py"); est=importlib.util.module_from_spec(sp); sp.loader.exec_module(est)
obs=est.build(OUT)
for o in obs.values(): o.hide_render=True
for pit,o in obs.items():
    o.hide_render=False
    for c in list(o.users_collection): c.objects.unlink(o)
    C.objects.link(o); shoot('mon_%02d'%pit,-22,12,pad=1.08)
print('LISTO')
