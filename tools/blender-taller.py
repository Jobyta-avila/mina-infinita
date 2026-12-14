"""Puesto del Taller del Museo, en un solo FBX: assets/models/Taller_Kit.fbx.

Correr con Blender en segundo plano (no guarda modelos.blend):
    blender.exe -b assets/models/modelos.blend --factory-startup -P tools/blender-taller.py -- [vista.png]

Mismas reglas que tools/blender-foso.py: 1 unidad = 1 stud, un objeto por material (el primero es el principal),
sombreado plano. El frente es -Y (en Studio, -Z: el LookVector). Ver "Diseño técnico - Puesto del Taller del Museo".

Orígenes (todos en el piso):
- Tal_Marca: cubo de 1 centrado, con una hija (Frente) 2 studs hacia -Y: tools/build-kit.luau la usa para ubicar las
  piezas y saber hacia dónde quedó el frente.
- Tal_Mesa y Tal_Cartel: en el centro de la huella de la mesa (7 x 3.6). El cartel va atrás (+Y); su objeto principal
  es la tabla del letrero (una caja de 6 x 0.3 x 1.6, cara del frente en y = 1.9, centro a z = 7.2).
- Tal_Plataforma: en su centro (7 x 4).
"""
import bpy, os, sys, math, random

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_src = open(os.path.join(_tools, "blender-canon.py"), encoding="utf-8").read().rsplit("\nrun()", 1)[0]
_ns = {"__name__": "canon"}
exec(compile(_src, "blender-canon.py", "exec"), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__") and k not in ("run", "KIT")})

from mathutils import Vector

rng = random.Random(31)
_ns["rng"] = rng
SPACING = 28.0

MATERIALS.update({
    "Tal_Wood": ((150, 100, 60), "Wood"),
    "Tal_WoodDark": ((108, 70, 42), "Wood"),
    "Tal_Marble": ((226, 212, 186), "SmoothPlastic"),  # el blanco del museo
    "Tal_Gold": ((212, 165, 74), "Metal"),  # el dorado del museo
    "Tal_Paper": ((236, 222, 184), "SmoothPlastic"),
    "Tal_Ink": ((58, 92, 156), "SmoothPlastic"),
    "Tal_Iron": ((80, 84, 94), "Metal"),
    "Tal_Crystal": ((150, 92, 220), "SmoothPlastic"),
    "Tal_Glow": ((255, 206, 110), "Neon"),
    "Tal_Frente": ((200, 60, 60), "SmoothPlastic"),
})

W, D, H = 7.0, 3.6, 3.6  # huella y alto de la mesa (cara de arriba de la cubierta)


def marca(part):
    box(part("Tal_Marble"), (0, 0, 0), (1, 1, 1), 0.0)
    box(part("Tal_Frente"), (0, -2, 0), (0.5, 0.5, 0.5), 0.0)


def mesa(part):
    marble, wood, dark, gold = part("Tal_Marble"), part("Tal_Wood"), part("Tal_WoodDark"), part("Tal_Gold")
    paper, ink, iron, gemmat = part("Tal_Paper"), part("Tal_Ink"), part("Tal_Iron"), part("Tal_Crystal")
    # cubierta de mármol con moldura dorada
    box(marble, (0, 0, H - 0.2), (W, D, 0.4), 0.05)
    for y in (-D / 2, D / 2):
        box(gold, (0, y, H - 0.42), (W + 0.12, 0.16, 0.14), 0.02)
    for x in (-W / 2, W / 2):
        box(gold, (x, 0, H - 0.42), (0.16, D + 0.12, 0.14), 0.02)
    # bastidor y patas de madera, con pies dorados
    box(wood, (0, 0, H - 0.75), (W - 0.5, D - 0.5, 0.6), 0.05)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(dark, (sx * (W / 2 - 0.45), sy * (D / 2 - 0.45), 0.15 + (H - 0.9) / 2), 0.3, H - 0.9, r2=0.24, sides=8)
            cyl(gold, (sx * (W / 2 - 0.45), sy * (D / 2 - 0.45), 0.09), 0.36, 0.18, sides=8)
    for y in (-(D / 2 - 0.45), D / 2 - 0.45):
        box(dark, (0, y, 0.7), (W - 1.0, 0.22, 0.22), 0.03)
    # panel dorado al frente del bastidor
    box(gold, (0, -(D / 2 - 0.22), H - 0.75), (2.2, 0.08, 0.36), 0.02)
    top = H
    # plano abierto con los extremos enrollados
    box(paper, (-1.9, 0.25, top + 0.03), (2.0, 1.3, 0.05), 0.0, rot=(0, 0, 0.12))
    for dx in (-1.0, 1.0):
        x = -1.9 + dx * math.cos(0.12)
        y = 0.25 + dx * math.sin(0.12)
        cyl(paper, (x, y, top + 0.12), 0.13, 1.3, sides=8, rot=(-math.pi / 2, 0, 0.12))
    for k in range(3):
        box(ink, (-2.2 + k * 0.35, 0.2 + k * 0.08, top + 0.065), (0.12, 0.8 - k * 0.15, 0.01), 0.0, rot=(0, 0, 0.12))
    box(ink, (-1.5, 0.45, top + 0.065), (0.7, 0.08, 0.01), 0.0, rot=(0, 0, 0.12))
    # martillo y cincel de escultor
    cyl(wood, (0.0, -1.05, top + 0.12), 0.08, 1.1, sides=6, rot=(0, math.pi / 2, 0.35))
    box(iron, (0.55 * math.cos(0.35), -1.05 + 0.55 * math.sin(0.35), top + 0.18), (0.26, 0.55, 0.26), 0.03, rot=(0, 0, 0.35))
    cyl(iron, (-0.6, -1.25, top + 0.07), 0.05, 0.6, sides=6, rot=(0, math.pi / 2, -0.25))
    cyl(wood, (-0.6 - 0.55 * math.cos(0.25), -1.25 + 0.55 * math.sin(0.25), top + 0.09), 0.09, 0.45, sides=6,
        rot=(0, math.pi / 2, -0.25))
    # estatua a medio tallar: abajo piedra en bruto, arriba la figura lisa
    rock(marble, (1.5, 0.55, top + 0.45), 0.6, (1.2, 1.1, 0.85), jitter=0.2, flat_bottom=top)
    cyl(marble, (1.5, 0.55, top + 1.2), 0.32, 0.8, r2=0.24, sides=8)
    rock(marble, (1.5, 0.55, top + 1.8), 0.27, (1, 1, 1.15), jitter=0.05, sub=2)
    box(marble, (1.5, 0.55, top + 1.55), (0.85, 0.3, 0.16), 0.05)
    for _ in range(5):
        a = rng.uniform(0, 2 * math.pi)
        rock(marble, (1.5 + math.cos(a) * 0.9, 0.55 + math.sin(a) * 0.7, top + 0.06), 0.12, (1, 1, 0.6), jitter=0.2)
    # lingotes y un mineral
    for k, (x, y, z) in enumerate(((2.75, -0.95, top + 0.12), (2.75, -0.55, top + 0.12), (2.75, -0.75, top + 0.34))):
        box(gold, (x, y, z), (0.75, 0.32, 0.22), 0.05, rot=(0, 0, 0.1 if k < 2 else -0.15))
    cl = (2.8, 0.95, top)
    rock(dark, (cl[0], cl[1], top + 0.12), 0.32, (1.2, 1, 0.5), jitter=0.2, flat_bottom=top)
    for k in range(4):
        a = k * 1.7
        crystal(gemmat, (cl[0] + 0.1 * math.cos(a), cl[1] + 0.1 * math.sin(a), top + 0.1), 0.12, 0.45 - k * 0.06, 0.15,
                rot=(0.35 * math.cos(a), 0.35 * math.sin(a), 0) if k else (0, 0, 0))


def cartel(part):
    board, marble, gold = part("Tal_Wood"), part("Tal_Marble"), part("Tal_Gold")
    by, bz = D / 2 + 0.25, 7.2  # la tabla: cara del frente en y = 1.9
    box(board, (0, by + 0.15, bz), (6.0, 0.3, 1.6), 0.0)
    # marco dorado
    for z in (bz - 0.85, bz + 0.85):
        box(gold, (0, by + 0.15, z), (6.3, 0.42, 0.14), 0.02)
    for x in (-3.08, 3.08):
        box(gold, (x, by + 0.15, bz), (0.16, 0.42, 1.84), 0.02)
    # postes de mármol con base y remate dorados
    for x in (-3.35, 3.35):
        cyl(marble, (x, by + 0.15, 4.2), 0.24, 8.4, r2=0.2, sides=8)
        cyl(gold, (x, by + 0.15, 0.15), 0.4, 0.3, sides=8)
        cyl(gold, (x, by + 0.15, 8.47), 0.3, 0.14, sides=8)
        gem(gold, (x, by + 0.15, 8.8), 0.26, 0.3, sides=6)
        for z in (bz - 0.5, bz + 0.5):
            box(gold, (x * 0.96, by + 0.15, z), (0.5, 0.2, 0.12), 0.02)


def plataforma(part):
    marble, glow, gold = part("Tal_Marble"), part("Tal_Glow"), part("Tal_Gold")
    pw, pd = 7.0, 4.0
    box(marble, (0, 0, 0.1), (pw, pd, 0.2), 0.04)
    for y in (-pd / 2, pd / 2):
        box(glow, (0, y, 0.15), (pw + 0.2, 0.18, 0.12), 0.0)
    for x in (-pw / 2, pw / 2):
        box(glow, (x, 0, 0.15), (0.18, pd + 0.2, 0.12), 0.0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            gem(gold, (sx * (pw / 2 - 0.5), sy * (pd / 2 - 0.5), 0.26), 0.2, 0.08, sides=4)


KIT = [
    ("Tal_Marca", marca),
    ("Tal_Mesa", mesa),
    ("Tal_Cartel", cartel),
    ("Tal_Plataforma", plataforma),
]


def render_kit(objects, path):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 24
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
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
    # el puesto armado como en el juego: mesa, cartel y plataforma juntos, más la vista de cada pieza
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 19
    sc.collection.objects.link(cam)
    sc.camera = cam
    mid = Vector((SPACING, -1.0, 4.6))
    cam.location = mid + Vector((-14, -30, 14))
    cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def run():
    col = bpy.data.collections.new("TallerKit")
    bpy.context.scene.collection.children.link(col)
    everything, report = [], []
    for i, (name, fn) in enumerate(KIT):
        handle, objects = build(col, name, fn, ((i % 5) * SPACING, -(i // 5) * SPACING, 0))
        report.append((name, sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons), len(objects)))
        everything += objects
    bpy.context.view_layer.update()
    path = os.path.join(os.path.dirname(bpy.data.filepath), "Taller_Kit.fbx")
    bpy.ops.object.select_all(action='DESELECT')
    for ob in everything:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = everything[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        # para la vista: cartel y plataforma en su lugar, junto a la mesa
        handles = {ob.name: ob for ob in everything if ob.parent is None}
        handles["Tal_Cartel"].location = handles["Tal_Mesa"].location
        handles["Tal_Plataforma"].location = handles["Tal_Mesa"].location + Vector((0, -D / 2 - 2.4, 0))
        render_kit([ob for ob in everything if not ob.name.startswith("Tal_Marca")], sys.argv[sys.argv.index("--") + 1])
    for r in report:
        print("PIEZA", *r)
    print("KIT total", sum(r[1] for r in report), path)


run()
