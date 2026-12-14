"""Kit del foso del parkour del Pozo 1, en un solo FBX: assets/models/Foso_Kit.fbx.

Correr con Blender en segundo plano (no guarda modelos.blend):
    blender.exe -b assets/models/modelos.blend --factory-startup -P tools/blender-foso.py -- [vista.png]

Usa las primitivas de tools/blender-canon.py (que a su vez usa tools/blender-accesorios.py): 1 unidad = 1 stud, un
objeto por material (el primero es el principal y los demás son sus hijos), sombreado plano.
Ver "Diseño técnico - Foso del parkour del Pozo 1".

Orígenes (en Studio, el frente -Y de Blender queda en -Z, el LookVector):
- Plataformas (Foso_Tablon, Foso_BloqueMusgo, Foso_BloqueCobre, Foso_BloqueHierro, Foso_LosaMusgo): en el centro de la
  cara de arriba; todo queda por debajo (lo que sobresale arriba, como el musgo o los zunchos, no pasa de 0.15).
- Foso_Cadena: en el centro; mide 4 de alto y se repite en vertical.
- Foso_Raiz: arriba, en la cara que toca la pared (pared en +Y); cuelga hacia abajo.
- Foso_Escombros: abajo, al centro.
- Foso_ParedTierra, Foso_ParedPiedra: en el centro de la cara que toca la pared (pared en +Y); 24 de ancho, 16 de alto.
"""
import bpy, os, sys, math, random

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_src = open(os.path.join(_tools, "blender-canon.py"), encoding="utf-8").read().rsplit("\nrun()", 1)[0]
_ns = {"__name__": "canon"}
exec(compile(_src, "blender-canon.py", "exec"), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__") and k not in ("run", "KIT")})

import bmesh
from mathutils import Vector

rng = random.Random(21)
_ns["rng"] = rng  # rock() usa el rng del cañón: que use este
SPACING = 28.0

MATERIALS.update({
    "Fos_Stone": ((122, 122, 128), "Slate"),
    "Fos_StoneDark": ((86, 86, 94), "Slate"),
    "Fos_Moss": ((92, 132, 62), "Grass"),
    "Fos_Wood": ((150, 104, 62), "Wood"),
    "Fos_WoodDark": ((98, 66, 40), "Wood"),
    "Fos_Iron": ((64, 66, 76), "Metal"),
    "Fos_Copper": ((214, 116, 52), "Metal"),
    "Fos_Gold": ((232, 182, 64), "Metal"),
    "Fos_Shard": ((156, 166, 182), "Metal"),
    "Fos_Earth": ((112, 80, 54), "Ground"),
    "Fos_EarthDark": ((80, 56, 38), "Ground"),
    "Fos_Root": ((92, 64, 42), "Wood"),
})


# ---------- primitivas del foso ----------

def stone_block(bm, w, d, h, jitter=0.28):
    """Bloque de piedra low-poly: la cara de arriba en z = 0, plana; los costados irregulares y el fondo más angosto."""
    before = set(bm.verts)
    vs = bmesh.ops.create_cube(bm, size=1.0)['verts']
    bmesh.ops.scale(bm, vec=Vector((w, d, h)), verts=vs)
    bmesh.ops.translate(bm, vec=Vector((0, 0, -h / 2)), verts=vs)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.verts[0] in vs or e.verts[1] in vs],
                              cuts=1, use_grid_fill=True)
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if all(v not in before for v in e.verts)], offset=0.3, segments=1,
                    affect='EDGES', profile=0.5, clamp_overlap=True)
    for v in bm.verts:
        if v in before or v.co.z > -0.45:
            continue  # la cara de arriba y su bisel quedan planos
        depth = -v.co.z / h
        v.co.x *= 1 - 0.14 * depth
        v.co.y *= 1 - 0.14 * depth
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.6, 0.6))) * jitter


def moss(bm, w, d, n):
    """Parches de musgo sobre los bordes de arriba, que bajan un poco por los costados."""
    for i in range(n):
        side = i % 4
        t = rng.uniform(-0.38, 0.38)
        x, y = [(t * w, -d / 2), (w / 2, t * d), (t * w, d / 2), (-w / 2, t * d)][side]
        rock(bm, (x, y, -0.12), rng.uniform(0.7, 1.1), (1.5, 1.5, 0.22), jitter=0.12)
        rock(bm, (x * 1.02, y * 1.02, -0.7), rng.uniform(0.45, 0.65), (1.2, 1.2, 0.8), jitter=0.15)


# ---------- piezas ----------

def tablon(part):
    """Plataforma de tablones de mina, 8 x 8, con zunchos de hierro, travesaños abajo y argollas para las cadenas."""
    wood, dark, iron = part("Fos_Wood"), part("Fos_WoodDark"), part("Fos_Iron")
    for i in range(5):
        y = -3.2 + i * 1.6
        box(wood if i % 2 == 0 else dark, (rng.uniform(-0.08, 0.08), y, -0.4), (8.0, 1.5, 0.8), 0.06)
    for x in (-2.6, 2.6):
        box(dark, (x, 0, -1.15), (0.9, 7.6, 0.7), 0.05)
    for x in (-3.35, 3.35):
        box(iron, (x, 0, -0.4), (0.4, 8.12, 0.9), 0.02)
        for i in range(5):
            cyl(iron, (x, -3.2 + i * 1.6, 0.04), 0.1, 0.08, sides=6, bevel=0.0)
    for x, y in ((-3.6, -3.6), (3.6, 3.6)):
        ring(iron, (x, y, 0.2), 0.28, 0.16, 0.08, sides=6, rot=(math.pi / 2, 0, math.pi / 4))


def bloque_musgo(part):
    stone, mossy = part("Fos_Stone"), part("Fos_Moss")
    stone_block(stone, 8, 8, 4)
    moss(mossy, 8, 8, 7)


def losa_musgo(part):
    stone, mossy, dark = part("Fos_Stone"), part("Fos_Moss"), part("Fos_StoneDark")
    stone_block(stone, 24, 24, 4, jitter=0.45)
    moss(mossy, 24, 24, 16)
    for x, y in ((-9, -10.5), (10.5, 6), (-11, 8)):
        rock(dark, (x, y, -2.6), 1.4, (1.2, 1, 0.9))


def bloque_cobre(part):
    stone, copper, gold = part("Fos_Stone"), part("Fos_Copper"), part("Fos_Gold")
    stone_block(stone, 8, 8, 4)
    for side in range(4):
        for k in range(4):
            t = -2.6 + k * 1.75 + rng.uniform(-0.4, 0.4)
            z = rng.uniform(-3.0, -1.0)
            r = rng.uniform(0.55, 0.85)
            x, y, rot = [(t, -3.75, (math.pi / 2, 0, 0)), (3.75, t, (0, math.pi / 2, 0)),
                         (t, 3.75, (-math.pi / 2, 0, 0)), (-3.75, t, (0, -math.pi / 2, 0))][side]
            gem(copper if (side + k) % 3 else gold, (x, y, z), r, r * 1.1, sides=5,
                rot=(rot[0] + rng.uniform(-0.3, 0.3), rot[1] + rng.uniform(-0.3, 0.3), rng.uniform(0, 1)))


def bloque_hierro(part):
    stone, shard, dark = part("Fos_Stone"), part("Fos_Shard"), part("Fos_StoneDark")
    stone_block(stone, 8, 8, 4)
    for side in range(4):
        out = [(0, -1), (1, 0), (0, 1), (-1, 0)][side]
        for k in range(5):
            t = -3.0 + k * 1.5 + rng.uniform(-0.3, 0.3)
            low = k % 2 == 0
            z = rng.uniform(-3.6, -3.0) if low else rng.uniform(-2.4, -1.4)
            px = t if out[0] == 0 else out[0] * 3.4
            py = t if out[1] == 0 else out[1] * 3.4
            # apunta hacia afuera y, las de abajo, también hacia abajo
            tilt = math.radians(rng.uniform(55, 80) if low else rng.uniform(80, 100))
            yaw = math.atan2(out[1], out[0])
            crystal(shard, (px, py, z), rng.uniform(0.28, 0.42), rng.uniform(1.0, 1.8), rng.uniform(0.5, 0.9),
                    rot=(0, tilt + (0.6 if low else 0), yaw))
    for x, y in ((-2.5, -2.5), (2.4, 2.6)):
        rock(dark, (x, y, -3.7), 0.8, (1.3, 1.3, 0.6))


def cadena(part):
    """Siete eslabones en vertical, alternando el giro; mide 4 y se repite sin saltos."""
    iron = part("Fos_Iron")
    for i in range(7):
        z = -2 + (i + 0.5) * 4 / 7
        ring(iron, (0, 0, z), 0.36, 0.2, 0.12, sides=6, rot=(math.pi / 2, 0, (i % 2) * math.pi / 2), bevel=0.0)


def raiz(part):
    """Raíces de madera que salen de la tierra y cuelgan unos 8 studs, separándose un poco de la pared."""
    root, earth = part("Fos_Root"), part("Fos_EarthDark")
    rock(earth, (0, -0.2, -0.3), 1.1, (2.0, 0.55, 0.7))
    for x0, ln, sw in ((-1.5, 6.5, 0.5), (-0.5, 8.5, -0.4), (0.4, 7.4, 0.6), (1.4, 5.2, -0.5), (0.0, 4.0, 0.3)):
        pts = [(x0, -0.3, 0), (x0 + sw * 0.6, -1.0, -ln * 0.3), (x0 - sw * 0.4, -0.9, -ln * 0.65),
               (x0 + sw, -0.6, -ln)]
        tube(root, pts, 0.34, 0.07, sides=5, steps=2)


def escombros(part):
    stone, dark, wood = part("Fos_Stone"), part("Fos_StoneDark"), part("Fos_WoodDark")
    rock(stone, (0, 0, 1.8), 2.8, (1.2, 1, 0.7), flat_bottom=0.0)
    rock(dark, (1.8, 1.2, 1.2), 1.8, (1.1, 1, 0.8), flat_bottom=0.0)
    for _ in range(9):
        a = rng.uniform(0, 2 * math.pi)
        d = rng.uniform(3.0, 5.5)
        rock(dark if rng.random() < 0.5 else stone, (math.cos(a) * d, math.sin(a) * d, 0.5),
             rng.uniform(0.8, 1.6), (1.2, 1, 0.8), flat_bottom=0.0)
    box(wood, (1.2, -1.8, 0.9), (4.5, 0.7, 0.35), 0.04, rot=(0.3, 0.25, 0.7))
    box(wood, (-1.8, 1.4, 0.7), (3.5, 0.6, 0.3), 0.04, rot=(-0.2, -0.35, -0.5))


def pared(part, earthy):
    """Panel de pared 24 x 16 pegado a la pared (+Y), con relieve hacia -Y."""
    if earthy:
        base, band, pebble = part("Fos_EarthDark"), part("Fos_Earth"), part("Fos_Stone")
    else:
        base, band, pebble = part("Fos_StoneDark"), part("Fos_Stone"), part("Fos_StoneDark")
    box(base, (0, -0.25, 0), (24, 0.5, 16), 0.0)
    if earthy:
        for z in (-5.5, 0.0, 5.0):
            x = -10.5
            while x < 11.0:
                r = rng.uniform(1.6, 2.4)
                rock(band, (x, -0.45, z + rng.uniform(-0.7, 0.7)), r, (1.5, 0.35, 0.75), jitter=0.2)
                x += r * 2.1
        for _ in range(7):
            rock(pebble, (rng.uniform(-10.5, 10.5), -0.6, rng.uniform(-7, 7)), rng.uniform(0.4, 0.8), (1.2, 0.7, 1))
    else:
        for row in range(3):
            for col in range(4):
                x = -9.0 + col * 6.0 + rng.uniform(-0.8, 0.8)
                z = -5.3 + row * 5.3 + rng.uniform(-0.6, 0.6)
                rock(band if (row + col) % 3 else pebble, (x, -0.55, z), rng.uniform(2.4, 3.0), (1.1, 0.4, 0.9),
                     jitter=0.14)


KIT = [
    ("Foso_Tablon", tablon),
    ("Foso_BloqueMusgo", bloque_musgo),
    ("Foso_BloqueCobre", bloque_cobre),
    ("Foso_BloqueHierro", bloque_hierro),
    ("Foso_LosaMusgo", losa_musgo),
    ("Foso_Cadena", cadena),
    ("Foso_Raiz", raiz),
    ("Foso_Escombros", escombros),
    ("Foso_ParedTierra", lambda part: pared(part, True)),
    ("Foso_ParedPiedra", lambda part: pared(part, False)),
]


def render_kit(objects, path):
    """Vista de todas las piezas en dos filas, con la cámara en diagonal."""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 24
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1800, 1000
    for o in sc.objects:
        if o not in objects:
            o.hide_render = True
    lin = lambda c: (c / 255 / 12.92) if c <= 10 else ((c / 255 + 0.055) / 1.055) ** 2.4
    for ob in objects:
        m = ob.data.materials[0]
        rgb = MATERIALS[m.name][0]
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.76, 0.8, 1)
    sc.world = world
    sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", 'SUN'))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.9, 0.2, -0.4)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = SPACING * 4.9
    sc.collection.objects.link(cam)
    sc.camera = cam
    mid = Vector((SPACING * 2.15, -SPACING / 2, 0))
    cam.location = mid + Vector((-20, -90, 45))
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def run():
    col = bpy.data.collections.new("FosoKit")
    bpy.context.scene.collection.children.link(col)
    everything, report = [], []
    for i, (name, fn) in enumerate(KIT):
        handle, objects = build(col, name, fn, ((i % 5) * SPACING, -(i // 5) * SPACING, 0))
        report.append((name, sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons),
                       [round(d, 1) for d in handle.dimensions], len(objects)))
        everything += objects
    bpy.context.view_layer.update()
    path = os.path.join(os.path.dirname(bpy.data.filepath), "Foso_Kit.fbx")
    bpy.ops.object.select_all(action='DESELECT')
    for ob in everything:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = everything[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        render_kit(everything, sys.argv[sys.argv.index("--") + 1])
    print("KIT", report, "total", sum(r[1] for r in report), path)


run()
