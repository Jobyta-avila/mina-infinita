"""Imagenes de los pases de juego del stand de skins (512x512) en assets/ui/pases/.

Se corre con Blender en segundo plano y Cycles (Eevee se cae en esta PC):
    blender.exe --background assets/models/modelos.blend --python tools/blender-pases.py -- CYCLES
Un segundo argumento filtra por prefijo del id (p. ej. `-- CYCLES Pet_` hace solo los de mascotas). Si faltan las
mascotas en el .blend, las arma con tools/blender-mascotas.py (sin exportar).
No guarda modelos.blend.
"""
import bpy, os, sys
from mathutils import Vector

OUT = r"C:\Users\mirey\OneDrive\Documentos\Obsidian Vault\Juego de minería\juego\assets\ui\pases"
os.makedirs(OUT, exist_ok=True)
ITEMS = {
    "Acc_Hat_Explorer": ("Pase_SombreroExcavador", -1),
    "Acc_Backpack_CrystalBasket": ("Pase_CanastaCristales", 1),
    "Acc_Backpack_MagmaTank": ("Pase_TanqueMagma", 1),
    "Acc_Backpack_CosmicCore": ("Pase_MochilaCosmica", 1),
    "Pet_LavaGolem": ("Pase_GolemLava", -1),
    "Pet_IceFox": ("Pase_ZorroHielo", -1),
}
engine = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "BLENDER_EEVEE"
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
only = args[1] if len(args) > 1 else ""
if "Pet_LavaGolem" not in bpy.data.objects:
    _g = {"EXPORT_MASCOTAS": False}
    exec(open(os.path.join(os.path.dirname(OUT), "..", "..", "tools", "blender-mascotas.py"), encoding="utf-8").read(), _g)
    bpy.context.view_layer.update()  # sin esto matrix_world sigue en el origen y la cámara no las encuentra

sc = bpy.context.scene
sc.render.engine = engine
if engine == "CYCLES":
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 48
sc.render.resolution_x = sc.render.resolution_y = 512
sc.render.resolution_percentage = 100
sc.render.film_transparent = False
sc.view_settings.view_transform = 'Standard'

world = sc.world or bpy.data.worlds.new("World")
sc.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND')
bg.inputs[0].default_value = (0.05, 0.035, 0.13, 1.0)
bg.inputs[1].default_value = 1.0

# Solo luces nuestras.
for o in list(sc.objects):
    if o.type == 'LIGHT':
        o.hide_render = True
cam_data = bpy.data.cameras.new("PaseCam")
cam_data.type = 'ORTHO'
cam = bpy.data.objects.new("PaseCam", cam_data)
sc.collection.objects.link(cam)
sc.camera = cam
sun = bpy.data.objects.new("PaseSol", bpy.data.lights.new("PaseSol", 'SUN'))
sun.data.energy = 3.5
fill = bpy.data.objects.new("PaseRelleno", bpy.data.lights.new("PaseRelleno", 'SUN'))
fill.data.energy = 1.2
for o in (sun, fill):
    sc.collection.objects.link(o)

for oid, (fname, side) in ITEMS.items():
    if not oid.startswith(only):
        continue
    root = bpy.data.objects[oid]
    group = [root] + list(root.children_recursive)
    names = {x.name for x in group}
    for o in sc.objects:
        if o.type in {'MESH', 'CURVE', 'FONT', 'EMPTY'}:  # EMPTY: instancias de colección (Prop_Chest)
            o.hide_render = o.name not in names
    pts = [x.matrix_world @ Vector(c) for x in group if x.type == 'MESH' for c in x.bound_box]
    mn = Vector([min(p[k] for p in pts) for k in range(3)])
    mx = Vector([max(p[k] for p in pts) for k in range(3)])
    center = (mn + mx) / 2
    size = (mx - mn).length
    d = Vector((0.75 * -side, 1.4 * side, 0.75)).normalized()
    cam.location = center + d * 12
    cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam_data.ortho_scale = size * 1.05
    sun.rotation_euler = (-(d + Vector((0.4 * side, 0, 0.6)))).to_track_quat('-Z', 'Y').to_euler()
    fill.rotation_euler = (-Vector((-d.x, -d.y, 0.3))).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(OUT, fname + ".png")
    bpy.ops.render.render(write_still=True)
    print("RENDER OK", sc.render.filepath)
