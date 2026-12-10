"""Genera enredaderas colgantes low-poly para los bordes de las montañas: Env_Vines_Long y Env_Vines_Short.

Correr con Blender en segundo plano (no guarda modelos.blend):
    blender.exe -b assets/models/modelos.blend --factory-startup -P tools/blender-enredaderas.py -- [render.png]

Usa el armado de tools/blender-accesorios.py (1 unidad = 1 stud, un objeto por material, sombreado plano).
- El origen es el centro del borde de arriba, donde la enredadera se agarra a la saliente. Desde ahí cae hacia -Z.
- La pared queda detrás, en +Y: las hojas están un poco aplanadas contra ella. En Studio el frente (-Y de Blender)
  queda como el LookVector, así que se gira el modelo para que mire hacia afuera de la pared.
- Dos tonos de verde en objetos separados, para que en Studio cada uno lleve su color.
"""
import bpy, os, sys, math, random

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_ns = {"ACCESORIOS_SOLO_FUNCIONES": True, "__name__": "accesorios"}
exec(open(os.path.join(_tools, "blender-accesorios.py"), encoding="utf-8").read(), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__")})

import bmesh
from mathutils import Vector

MATERIALS.update({
    "Mat_VineLeaf": ((86, 150, 62), "SmoothPlastic"),       # #56963E
    "Mat_VineLeafDark": ((47, 99, 52), "SmoothPlastic"),    # #2F6334
})


def leaf(bm, center, r, rng, squash=1.0):
    """Racimo de hojas: icosfera simple (20 caras), aplanada contra la pared y algo deformada."""
    vs = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)['verts']
    for v in vs:
        v.co.y *= 0.55
        v.co.z *= squash
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-0.5, 0.5), rng.uniform(-1, 1))) * r * 0.15
        v.co += Vector(center)


def vines(width, strands, length, seed):
    def build_fn(part):
        light, dark = part("Mat_VineLeaf"), part("Mat_VineLeafDark")
        rng = random.Random(seed)
        # mata de arriba: cubre el borde de la saliente
        n_top = max(3, int(width / 0.9))
        for i in range(n_top):
            x = -width / 2 + width * (i + 0.5) / n_top + rng.uniform(-0.2, 0.2)
            leaf(dark if i % 2 else light, (x, rng.uniform(-0.1, 0.15), rng.uniform(-0.1, 0.15)), rng.uniform(0.6, 0.8), rng, 0.7)
        # tiras colgando: racimos cada vez más chicos, con un leve vaivén
        for s in range(strands):
            x0 = -width / 2 + width * (s + 0.5) / strands + rng.uniform(-0.25, 0.25)
            ln = length * rng.uniform(0.55, 1.0)
            steps = max(3, int(ln / 0.7))
            phase, sway = rng.uniform(0, 6.28), rng.uniform(0.15, 0.35)
            for k in range(1, steps + 1):
                t = k / steps
                z = -ln * t
                side = 0.2 if k % 2 else -0.2                    # zigzag: racimos encimados, no en fila
                x = x0 + sway * math.sin(phase + t * 4.0) + side * rng.uniform(0.5, 1.0)
                r = 0.55 * (1 - 0.5 * t) + rng.uniform(-0.07, 0.07)
                leaf(light if (k + s) % 2 else dark, (x, -0.05 * t, z + rng.uniform(-0.12, 0.12)), r, rng, 1.25)
                if k % 3 == 1 and t < 0.8:                        # hojita suelta a un lado
                    leaf(dark if (k + s) % 2 else light, (x - side * 2.2, -0.08, z - 0.2), r * 0.55, rng)
    return build_fn


VARIANTS = [
    ("Env_Vines_Long", vines(width=4.0, strands=4, length=9.0, seed=3), -3.5),
    ("Env_Vines_Short", vines(width=3.0, strands=3, length=5.0, seed=11), 3.5),
]


def render(all_objects, path):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 32
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 900, 700
    for o in sc.objects:
        if o not in all_objects:
            o.hide_render = True
    lin = lambda c: (c / 255 / 12.92) if c <= 10 else ((c / 255 + 0.055) / 1.055) ** 2.4
    for ob in all_objects:
        m = ob.data.materials[0]
        rgb = MATERIALS[m.name][0]
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
    # una pared de roca detrás, solo para la vista previa
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0.45, -5), rotation=(math.pi / 2, 0, 0))
    wall = bpy.context.active_object
    wall.scale = (16, 13, 1)
    wm = bpy.data.materials.new("Pared")
    wm.use_nodes = True
    wm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (lin(150), lin(84), lin(72), 1)
    wall.data.materials.append(wm)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.76, 0.8, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.world = world
    sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", 'SUN'))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.9, 0.3, -0.5)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    target = Vector((0, 0, -4.3))
    cam.location = target + Vector((5, -17, 2))
    cam.rotation_euler = (target - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def run():
    col = bpy.data.collections.new("Enredaderas")
    bpy.context.scene.collection.children.link(col)
    everything, report = [], []
    for name, fn, x in VARIANTS:
        handle, objects = build(col, name, fn, (x, 0, 0))
        bpy.context.view_layer.update()
        coords = [ob.matrix_world @ v.co - handle.location for ob in objects for v in ob.data.vertices]
        report.append({"name": name,
                       "tris": sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons),
                       "dims": [round(max(c[k] for c in coords) - min(c[k] for c in coords), 2) for k in range(3)],
                       "zmax": round(max(c.z for c in coords), 2),
                       "fbx": export(handle, objects, os.path.dirname(bpy.data.filepath))})
        everything += objects
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        render(everything, sys.argv[sys.argv.index("--") + 1])
    print("ENREDADERAS", report)


run()
