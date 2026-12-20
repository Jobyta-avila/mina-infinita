# Emblema del destino "Spawn": la fuente de cristal de la plaza, hecha con tools/blender-fuente.py.
# Uso: blender -b copia-de-modelos.blend -P iconos-viajar.py  (deja out/esp_spawn.png junto al .blend)
import os,sys,importlib.util,bpy
exec(open(r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/ui/propuestas-mejoras/fuente/icons-mejoras.py",encoding='utf8').read().split('# ---- iconos del menu de Mejoras ----')[0])
if "Entorno" not in bpy.data.collections: bpy.context.scene.collection.children.link(bpy.data.collections.new("Entorno"))
sp=importlib.util.spec_from_file_location("fuente",r"C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/tools/blender-fuente.py"); fu=importlib.util.module_from_spec(sp); sp.loader.exec_module(fu)
for o in fu.build(OUT):
    for c in list(o.users_collection): c.objects.unlink(o)
    C.objects.link(o); o.hide_render=False
shoot('esp_spawn',-24,24,pad=1.06)
print('LISTO')
