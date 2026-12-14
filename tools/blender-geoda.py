"""Kit de la geoda del Pozo 2 (sala del fondo y parkour), en un solo FBX: assets/models/Geoda_Kit.fbx.

Correr con Blender en segundo plano (no guarda modelos.blend):
    blender.exe -b assets/models/modelos.blend --factory-startup -P tools/blender-geoda.py -- [vista.png]

Mismas reglas que tools/blender-foso.py: 1 unidad = 1 stud, un objeto por material (el primero es el principal),
sombreado plano. En Studio el frente -Y de Blender queda en -Z (el LookVector). Ver "Diseño técnico - Geoda del Pozo 2".

Orígenes:
- Geo_Marca: cubo de 1 centrado en el origen; solo sirve para que tools/build-kit.luau ubique el resto.
- Plataformas (Geo_RocaCuarzo, Geo_RocaAmatista, Geo_RocaEsmeralda, Geo_LosaPizarra): centro de la cara de arriba;
  nada pasa de z = 0.15.
- Geo_RacimoPared, Geo_ParedPizarra: centro de la cara que toca la pared (pared en +Y); salen hacia -Y.
- Geo_RacimoTecho: centro de la cara que toca el techo (techo en +Z); cuelga hacia abajo.
- Geo_RacimoSueloA, Geo_RacimoSueloB, Geo_CristalGigante, Geo_Arco: apoyados en z = 0, al centro.
Los racimos y el cristal gigante usan Geo_CrystalA y Geo_CrystalB: el juego los pinta al colocarlos.
"""
import bpy, os, sys, math, random

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_src = open(os.path.join(_tools, "blender-canon.py"), encoding="utf-8").read().rsplit("\nrun()", 1)[0]
_ns = {"__name__": "canon"}
exec(compile(_src, "blender-canon.py", "exec"), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__") and k not in ("run", "KIT")})

import bmesh
from mathutils import Vector

rng = random.Random(22)
_ns["rng"] = rng
SPACING = 28.0

MATERIALS.update({
    "Geo_Slate": ((62, 70, 88), "Slate"),
    "Geo_SlateDark": ((42, 48, 62), "Slate"),
    "Geo_SlateLight": ((88, 98, 118), "Slate"),
    "Geo_Quartz": ((214, 234, 246), "SmoothPlastic"),
    "Geo_Amethyst": ((156, 92, 220), "SmoothPlastic"),
    "Geo_Emerald": ((40, 196, 120), "SmoothPlastic"),
    "Geo_CrystalA": ((214, 234, 246), "SmoothPlastic"),
    "Geo_CrystalB": ((156, 92, 220), "SmoothPlastic"),
})


# ---------- primitivas de la geoda ----------

def floating_rock(bm, w, depth, jitter=0.3):
    """Roca de pizarra que flota: cara de arriba plana en z = 0 (octógono w x w) y cuerpo que se angosta hasta una
    punta abajo, como una estalagmita al revés."""
    sides = 8
    rings = [(0.0, 1.0), (-0.9, 1.0), (-depth * 0.35, 0.82), (-depth * 0.7, 0.45)]
    loops = []
    for k, (z, s) in enumerate(rings):
        loop = []
        for i in range(sides):
            a = 2 * math.pi * (i + 0.5) / sides
            r = w / 2 / math.cos(math.pi / sides) * s
            x, y = r * math.cos(a), r * math.sin(a)
            x = max(-w / 2, min(w / 2, x)) if k < 2 else x
            y = max(-w / 2, min(w / 2, y)) if k < 2 else y
            if k >= 2:
                x += rng.uniform(-1, 1) * jitter * w / 8
                y += rng.uniform(-1, 1) * jitter * w / 8
            loop.append(bm.verts.new((x, y, z + (rng.uniform(-0.3, 0.3) if k >= 2 else 0))))
        loops.append(loop)
    tip = bm.verts.new((rng.uniform(-0.4, 0.4) * w / 8, rng.uniform(-0.4, 0.4) * w / 8, -depth))
    bm.faces.new(loops[0])
    for a, b in zip(loops, loops[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[j], a[i], b[i], b[j]))
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((loops[-1][j], loops[-1][i], tip))


def edge_crystals(bm, w, per_side, size):
    """Cristales en los bordes de arriba, apuntando hacia afuera y algo hacia arriba, sin pasar de la cara plana."""
    for side in range(4):
        out = [(0, -1), (1, 0), (0, 1), (-1, 0)][side]
        for k in range(per_side):
            t = (-0.5 + (k + 0.5) / per_side) * w * 0.8 + rng.uniform(-0.3, 0.3) * w / 8
            px = t if out[0] == 0 else out[0] * (w / 2 - 0.3)
            py = t if out[1] == 0 else out[1] * (w / 2 - 0.3)
            length = rng.uniform(0.8, 1.4) * size
            tilt = math.radians(rng.uniform(62, 78))  # desde la vertical: casi de costado
            yaw = math.atan2(out[1], out[0])
            r = rng.uniform(0.28, 0.4) * size
            reach = (length + r) * math.cos(tilt) + r * math.sin(tilt)
            crystal(bm, (px, py, -0.15 - reach), r, length, r, rot=(0, tilt, yaw))


def body_crystals(bm, w, n, size, z0):
    """Cristales grandes en los costados del cuerpo, apuntando hacia afuera y un poco hacia abajo."""
    for i in range(n):
        a = 2 * math.pi * (i + rng.uniform(-0.2, 0.2)) / n
        rad = w / 2 * 0.72
        tilt = math.radians(rng.uniform(95, 120))
        crystal(bm, (math.cos(a) * rad, math.sin(a) * rad, z0 + rng.uniform(-0.5, 0.5)), rng.uniform(0.45, 0.6) * size,
                rng.uniform(1.6, 2.4) * size, 0.6 * size, rot=(0, tilt, a))


def cluster(bm_a, bm_b, n, base_r, length, spread, direction=(0, 0, 1), seed_rot=0.0):
    """Racimo: cristales hexagonales que salen de un mismo punto, abiertos en abanico alrededor de `direction`.
    Alterna entre las dos mallas (A y B) para que el juego pueda pintar dos colores."""
    d = Vector(direction).normalized()
    base_q = Vector((0, 0, 1)).rotation_difference(d)
    for i in range(n):
        a = seed_rot + 2 * math.pi * i / n + rng.uniform(-0.3, 0.3)
        lean = 0.0 if i == 0 else rng.uniform(0.35, spread)
        local = Vector((math.sin(lean) * math.cos(a), math.sin(lean) * math.sin(a), math.cos(lean)))
        axis = base_q @ local
        q = Vector((0, 0, 1)).rotation_difference(axis)
        ln = length * (1.0 if i == 0 else rng.uniform(0.5, 0.85))
        r = base_r * (1.0 if i == 0 else rng.uniform(0.5, 0.8))
        target = bm_a if i % 2 == 0 else bm_b
        start = axis * -r * 0.6
        crystal(target, tuple(start), r, ln, r * 1.3, rot=tuple(q.to_euler()))


# ---------- piezas ----------

def _shift(bm, start, offset):
    """Mueve los vértices agregados desde `start` (cluster() crece desde el origen)."""
    for v in list(bm.verts)[start:]:
        v.co += Vector(offset)


def marca(part):
    box(part("Geo_SlateDark"), (0, 0, 0), (1, 1, 1), 0.0)


def roca(mineral):
    def fn(part):
        slate, gem_mat, dark = part("Geo_Slate"), part(mineral), part("Geo_SlateDark")
        floating_rock(slate, 8, 6.5)
        edge_crystals(gem_mat, 8, 3, 1.5)
        body_crystals(gem_mat, 8, 5, 1.0, -2.0)
        # un racimo chico colgando de la punta, para que se lea "cristal flotante"
        n0 = len(gem_mat.verts)
        cluster(gem_mat, gem_mat, 3, 0.35, 1.4, 0.6, direction=(0, 0, -1))
        _shift(gem_mat, n0, (0, 0, -5.9))
        for _ in range(4):
            a = rng.uniform(0, 2 * math.pi)
            rock(dark, (math.cos(a) * 2.6, math.sin(a) * 2.6, -2.6), 0.7, (1.2, 1.2, 0.8), jitter=0.2)
    return fn


def losa(part):
    slate, quartz, dark = part("Geo_Slate"), part("Geo_Quartz"), part("Geo_SlateDark")
    floating_rock(slate, 24, 9, jitter=0.35)
    edge_crystals(quartz, 24, 5, 2.0)
    body_crystals(quartz, 24, 9, 2.2, -3.0)
    for x, y in ((-7, -6), (6, 7), (7, -5)):
        rock(dark, (x, y, -3.5), 1.8, (1.2, 1.1, 0.8))


def racimo_pared(part):
    a, b, slate = part("Geo_CrystalA"), part("Geo_CrystalB"), part("Geo_SlateDark")
    rock(slate, (0, -0.4, 0), 1.6, (1.5, 0.6, 1.2), jitter=0.2)
    cluster(a, b, 7, 0.55, 4.2, 0.9, direction=(0, -1, 0.35))


def racimo_techo(part):
    a, b, slate = part("Geo_CrystalA"), part("Geo_CrystalB"), part("Geo_SlateDark")
    rock(slate, (0, 0, -0.4), 1.8, (1.4, 1.4, 0.6), jitter=0.2)
    cluster(a, b, 8, 0.6, 5.0, 0.75, direction=(0, 0, -1))


def racimo_suelo(variant):
    def fn(part):
        a, b, slate = part("Geo_CrystalA"), part("Geo_CrystalB"), part("Geo_SlateDark")
        if variant == "A":
            rock(slate, (0, 0, 0.3), 1.7, (1.4, 1.2, 0.5), jitter=0.2, flat_bottom=0.0)
            cluster(a, b, 7, 0.6, 4.6, 0.8, seed_rot=0.4)
        else:
            rock(slate, (0, 0, 0.3), 2.0, (1.6, 1.1, 0.5), jitter=0.2, flat_bottom=0.0)
            cluster(a, b, 5, 0.75, 3.6, 0.95, seed_rot=1.3)
            for x, y in ((1.8, 0.9), (-1.6, -1.1)):
                crystal(b if x > 0 else a, (x, y, 0.0), 0.35, 1.6, 0.45, rot=(rng.uniform(-0.4, 0.4), 0.35 * (1 if x > 0 else -1), 0))
    return fn


def cristal_gigante(part):
    a, b, slate = part("Geo_CrystalA"), part("Geo_CrystalB"), part("Geo_SlateDark")
    rock(slate, (0, 0, 0.6), 3.2, (1.4, 1.3, 0.45), jitter=0.2, flat_bottom=0.0)
    crystal(a, (0, 0, 0.2), 1.9, 13.0, 2.6, rot=(0.08, -0.06, 0.2))
    crystal(b, (2.4, 0.9, 0.2), 1.2, 8.5, 1.7, rot=(0.15, 0.32, 0.6))
    crystal(a, (-2.1, -1.2, 0.2), 1.0, 6.5, 1.4, rot=(-0.2, -0.36, 0.1))
    crystal(b, (-0.6, 2.2, 0.2), 0.8, 4.5, 1.1, rot=(-0.38, 0.1, 0.9))


def pared_pizarra(part):
    base, light, dark = part("Geo_SlateDark"), part("Geo_Slate"), part("Geo_SlateLight")
    box(base, (0, -0.25, 0), (24, 0.5, 16), 0.0)
    for row in range(3):
        for col in range(4):
            x = -9.0 + col * 6.0 + rng.uniform(-0.8, 0.8)
            z = -5.3 + row * 5.3 + rng.uniform(-0.6, 0.6)
            rock(light if (row * 4 + col) % 4 else dark, (x, -0.55, z), rng.uniform(2.4, 3.0), (1.1, 0.4, 0.9),
                 jitter=0.16)


def arco_fn(part):
    """Envuelve `arco` moviendo cada racimo a su lugar (cluster() crece desde el origen)."""
    slate, emerald, quartz, dark = part("Geo_Slate"), part("Geo_Emerald"), part("Geo_Quartz"), part("Geo_SlateDark")
    for side in (-1, 1):
        z = 0.0
        while z < 10.5:
            h = rng.uniform(1.8, 2.4)
            rock(slate if int(z) % 2 else dark, (side * 6.2 + rng.uniform(-0.2, 0.2), 0, z + h / 2), 1.6,
                 (1.0, 0.9, h / 2.4), jitter=0.12)
            z += h * 0.85
        rock(dark, (side * 6.2, 0, 0.6), 1.7, (1.2, 1.1, 0.5), jitter=0.15, flat_bottom=0.0)
    for k in range(9):
        a = math.pi * k / 8
        rock(slate if k % 2 else dark, (math.cos(a) * 6.4, 0, 10.5 + math.sin(a) * 3.4), 1.7, (1.0, 0.9, 0.9),
             jitter=0.12)
    spots = [((-7.6, -0.6, 0.0), (-0.55, -0.3, 1), emerald, quartz),
             ((7.6, -0.6, 0.0), (0.55, -0.3, 1), emerald, quartz),
             ((0.0, -0.4, 14.2), (0, -0.3, 1), emerald, quartz),
             ((-5.0, -0.9, 12.8), (-0.6, -0.5, 0.6), quartz, emerald),
             ((5.0, -0.9, 12.8), (0.6, -0.5, 0.6), quartz, emerald)]
    for pos, d, ma, mb in spots:
        na, nb = len(ma.verts), len(mb.verts)
        cluster(ma, mb, 6, 0.6, 3.8, 0.8, direction=d, seed_rot=pos[0])
        _shift(ma, na, pos)
        _shift(mb, nb, pos)


KIT = [
    ("Geo_Marca", marca),
    ("Geo_RocaCuarzo", roca("Geo_Quartz")),
    ("Geo_RocaAmatista", roca("Geo_Amethyst")),
    ("Geo_RocaEsmeralda", roca("Geo_Emerald")),
    ("Geo_LosaPizarra", losa),
    ("Geo_RacimoPared", racimo_pared),
    ("Geo_RacimoTecho", racimo_techo),
    ("Geo_RacimoSueloA", racimo_suelo("A")),
    ("Geo_RacimoSueloB", racimo_suelo("B")),
    ("Geo_CristalGigante", cristal_gigante),
    ("Geo_ParedPizarra", pared_pizarra),
    ("Geo_Arco", arco_fn),
]


def render_kit(objects, path):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 24
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1800, 1100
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
    cam.data.ortho_scale = SPACING * 5.0
    sc.collection.objects.link(cam)
    sc.camera = cam
    mid = Vector((SPACING * 2.0, -SPACING, 0))
    cam.location = mid + Vector((-20, -90, 50))
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def run():
    col = bpy.data.collections.new("GeodaKit")
    bpy.context.scene.collection.children.link(col)
    everything, report = [], []
    for i, (name, fn) in enumerate(KIT):
        handle, objects = build(col, name, fn, ((i % 5) * SPACING, -(i // 5) * SPACING, 0))
        bpy.context.view_layer.update()
        top = max((ob.matrix_world @ Vector(c)).z for ob in objects for c in ob.bound_box) - handle.location.z
        report.append((name, sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons),
                       [round(d, 1) for d in handle.dimensions], len(objects), round(top, 2)))
        everything += objects
    bpy.context.view_layer.update()
    path = os.path.join(os.path.dirname(bpy.data.filepath), "Geoda_Kit.fbx")
    bpy.ops.object.select_all(action='DESELECT')
    for ob in everything:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = everything[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        render_kit(everything, sys.argv[sys.argv.index("--") + 1])
    for r in report:
        print("PIEZA", *r)
    print("KIT total", sum(r[1] for r in report), path)


run()
