"""Kit de decoración para la sala del fondo de los pozos, en un solo FBX: assets/models/Sala_Kit.fbx.

Correr con Blender en segundo plano (no guarda modelos.blend):
    blender.exe -b assets/models/modelos.blend --factory-startup -P tools/blender-sala.py -- [render.png]

Usa el armado de tools/blender-accesorios.py (1 unidad = 1 stud, un objeto por material, sombreado plano).
Lo que va contra la pared: la pared queda en +Y y el frente mira a -Y.
Nombres de material que el juego recolorea por pozo (ver "Diseño técnico - Decoración sala del fondo"):
  *_Piedra / *_PiedraOscura → color de pared del pozo, oscurecido; *_Grieta / *_Cristal / *_Cristal2 → decorColors.
Orígenes:
- Sala_Pillar, Sala_Baseboard: abajo, en el centro de la cara que toca la pared.
- Sala_Beam: en el centro.
- Lo demás: abajo, al centro (apoya en el suelo).
"""
import bpy, os, sys, math, random

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_ns = {"ACCESORIOS_SOLO_FUNCIONES": True, "__name__": "accesorios"}
exec(open(os.path.join(_tools, "blender-accesorios.py"), encoding="utf-8").read(), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__")})

import bmesh
from mathutils import Vector

rng = random.Random(4)
SPACING = 10.0

MATERIALS.update({
    "Sala_Piedra": ((84, 74, 112), "Slate"),
    "Sala_PiedraOscura": ((50, 44, 70), "Slate"),
    "Sala_Metal": ((58, 60, 70), "Metal"),
    "Sala_Oro": ((226, 176, 58), "Metal"),
    "Sala_Grieta": ((52, 211, 153), "Neon"),
    "Sala_Cristal": ((52, 211, 153), "Neon"),
    "Sala_Cristal2": ((168, 85, 247), "Neon"),
    "Sala_Madera": ((150, 104, 62), "Wood"),
    "Sala_MaderaOscura": ((96, 64, 40), "Wood"),
    "Sala_Luz": ((255, 226, 160), "Neon"),
})


def rock(bm, center, r, scale=(1, 1, 1), jitter=0.16, flat_bottom=None):
    vs = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)['verts']
    for v in vs:
        v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * r * jitter
        v.co += Vector(center)
        if flat_bottom is not None and v.co.z < flat_bottom:
            v.co.z = flat_bottom


# ---------- piezas ----------

def pillar(part):
    """Columna de 15.6 de alto, medio metida en la pared (+Y)."""
    s, sd, m, g = part("Sala_Piedra"), part("Sala_PiedraOscura"), part("Sala_Metal"), part("Sala_Grieta")
    box(sd, (0, -0.2, 0.6), (2.4, 1.6, 1.2), bevel=0.12)          # base
    box(sd, (0, -0.2, 15.0), (2.4, 1.6, 1.2), bevel=0.12)         # capitel
    for i, (z0, z1) in enumerate(((1.2, 5.6), (5.6, 10.2), (10.2, 14.4))):
        w = 1.8 - 0.08 * (i % 2)
        box(s, (0, -0.1, (z0 + z1) / 2), (w, 1.3, z1 - z0 - 0.05), bevel=0.18)
    for z in (1.4, 5.6, 10.2, 14.3):
        box(m, (0, -0.15, z), (2.0, 1.45, 0.3), bevel=0.04)       # zunchos de metal
        for x in (-0.85, 0.85):
            box(m, (x, -0.88, z), (0.16, 0.06, 0.16), bevel=0)      # remaches
    # canal luminoso: en cada tramo del fuste, dos segmentos rectos de neón entre dos rieles de metal
    # (el frente del fuste está en y = -0.75; rieles hasta -0.84, neón en -0.80: queda hundido entre ellos)
    for z0, z1 in ((1.2, 5.6), (5.6, 10.2), (10.2, 14.4)):
        a, b = z0 + 0.45, z1 - 0.45
        box(m, (-0.17, -0.79, (a + b) / 2), (0.08, 0.1, b - a), bevel=0.01)
        box(m, (0.17, -0.79, (a + b) / 2), (0.08, 0.1, b - a), bevel=0.01)
        box(m, (0, -0.77, (a + b) / 2), (0.42, 0.04, b - a), bevel=0)      # fondo oscuro del canal
        mid = (a + b) / 2
        for c0, c1 in ((a + 0.15, mid - 0.15), (mid + 0.15, b - 0.15)):
            box(g, (0, -0.80, (c0 + c1) / 2), (0.16, 0.03, c1 - c0), bevel=0)
    # rombos de neón sobre los zunchos del medio (el frente del zuncho está en y = -0.875)
    for z in (5.6, 10.2):
        box(g, (0, -0.9, z), (0.26, 0.05, 0.26), bevel=0, rot=(0, math.radians(45), 0))


def beam(part):
    """Viga de 24 de largo sobre X, sección 0.9 x 0.9."""
    w, m = part("Sala_MaderaOscura"), part("Sala_Metal")
    box(w, (0, 0, 0), (24, 0.9, 0.9), bevel=0.08)
    for x in (-10.5, -6, -1.5, 3, 7.5, 11.5):
        box(m, (x, 0, 0), (0.35, 1.0, 1.0), bevel=0.03)


def baseboard(part):
    """Tramo de zócalo de 6 de largo: 0.9 de alto, 0.6 de fondo, con chaflán arriba."""
    s, sd = part("Sala_PiedraOscura"), part("Sala_Piedra")
    box(s, (0, -0.3, 0.35), (6, 0.6, 0.7), bevel=0.05)
    box(sd, (0, -0.2, 0.8), (6, 0.4, 0.2), bevel=0.06)
    for x in (-3, 0):
        box(sd, (x + 1.5, -0.62, 0.35), (0.08, 0.05, 0.55), bevel=0)  # juntas


def chest_pedestal(part):
    """Dos escalones: 5.6 x 4.2 x 0.4 y 4.4 x 3.2 x 0.4 (alto total 0.8), con filete dorado y gemas."""
    s, sd, o, c = part("Sala_Piedra"), part("Sala_PiedraOscura"), part("Sala_Oro"), part("Sala_Cristal")
    cyl(sd, (0, 0, 0.2), 3.0, 0.4, sides=8, bevel=0.06)
    # el octágono se estira a 5.6 x 4.2
    cyl(s, (0, 0, 0.6), 2.35, 0.4, sides=8, bevel=0.06)
    ring(o, (0, 0, 0.78), 2.42, 2.2, 0.06, sides=8)
    for ang in (math.radians(22.5 + 45 * k) for k in range(8)):
        gem(c, (2.75 * math.cos(ang), 2.75 * math.sin(ang), 0.42), 0.13, 0.12, sides=4)


def crystal_cluster(part):
    """Base de roca con 6 cristales en dos colores. Unos 2.4 de ancho y 2.6 de alto."""
    r, c1, c2 = part("Sala_PiedraOscura"), part("Sala_Cristal"), part("Sala_Cristal2")
    rock(r, (0, 0, 0.15), 1.1, scale=(1.2, 1.0, 0.45), flat_bottom=0)
    specs = [(0, 0, 2.3, 0.32, 0), (0.55, 0.2, 1.5, 0.24, 18), (-0.5, 0.3, 1.7, 0.26, -16),
             (0.2, -0.55, 1.2, 0.2, 14), (-0.3, -0.45, 1.0, 0.18, -22), (0.75, -0.3, 0.9, 0.16, 28)]
    for i, (x, y, h, rad, tilt) in enumerate(specs):
        bm = c1 if i % 2 == 0 else c2
        crystal(bm, (x, y, 0.2), rad, h, h * 0.28, rot=(math.radians(tilt * 0.6), math.radians(tilt), 0))


def stalagmite(part):
    """Tres conos de roca facetada; el mayor de 3.2 de alto."""
    r = part("Sala_Piedra")
    for x, y, h, rad in ((0, 0, 3.2, 0.7), (0.8, 0.3, 1.9, 0.45), (-0.6, -0.4, 1.4, 0.38)):
        cyl(r, (x, y, h / 2), rad, h, r2=0.06, sides=6, bevel=0)


def crate(part):
    """Caja reforzada de 1.6."""
    w, m = part("Sala_Madera"), part("Sala_Metal")
    box(w, (0, 0, 0.8), (1.6, 1.6, 1.6), bevel=0.05)
    for z in (0.25, 1.35):
        box(m, (0, 0, z), (1.66, 1.66, 0.14), bevel=0)
    for x in (-0.78, 0.78):
        for y in (-0.78, 0.78):
            box(m, (x, y, 0.8), (0.16, 0.16, 1.64), bevel=0)


def floor_lantern(part):
    """Linterna minera de piso, 1.4 de alto."""
    m, l = part("Sala_Metal"), part("Sala_Luz")
    cyl(m, (0, 0, 0.1), 0.42, 0.2, sides=8)
    cyl(l, (0, 0, 0.6), 0.3, 0.8, sides=8)
    for ang in range(4):
        a = math.radians(45 + 90 * ang)
        box(m, (0.33 * math.cos(a), 0.33 * math.sin(a), 0.6), (0.07, 0.07, 0.82), bevel=0)
    cyl(m, (0, 0, 1.08), 0.38, 0.16, r2=0.22, sides=8)
    ring(m, (0, 0, 1.3), 0.26, 0.19, 0.06, sides=8, rot=(math.radians(90), 0, 0))


def old_pickaxe(part):
    """Pico viejo de 3.4 de largo, acostado sobre el suelo a lo largo de Z (se recuesta en Studio)."""
    w, m = part("Sala_MaderaOscura"), part("Sala_Metal")
    box(w, (0, 0, 1.7), (0.22, 0.22, 3.4), bevel=0.04)
    box(m, (0, 0, 3.25), (0.35, 0.35, 0.4), bevel=0.03)
    for side in (-1, 1):
        cyl(m, (side * 0.75, 0, 3.15), 0.14, 1.2, r2=0.03, sides=4, rot=(0, math.radians(side * 100), 0), bevel=0)


def portal_frame(part):
    """Marco octagonal bajo alrededor del portal (de 8 de diámetro): aro de piedra de 0.25 de alto,
    filete de metal y 8 tachas que brillan. Hueco interior de radio 4.35."""
    s, m, g = part("Sala_PiedraOscura"), part("Sala_Metal"), part("Sala_Grieta")
    ring(s, (0, 0, 0.125), 5.2, 4.35, 0.25, sides=8)
    ring(m, (0, 0, 0.27), 4.75, 4.45, 0.05, sides=8)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        box(g, (4.92 * math.cos(a), 4.92 * math.sin(a), 0.27), (0.22, 0.22, 0.06), bevel=0, rot=(0, 0, a + math.radians(45)))


def barrel(part):
    """Barril de 1.9 de alto con tres aros de metal."""
    w, m = part("Sala_Madera"), part("Sala_Metal")
    cyl(w, (0, 0, 0.475), 0.62, 0.95, r2=0.72, sides=10, bevel=0.02)
    cyl(w, (0, 0, 1.425), 0.72, 0.95, r2=0.62, sides=10, bevel=0.02)
    for z, r in ((0.2, 0.66), (0.95, 0.75), (1.7, 0.66)):
        ring(m, (0, 0, z), r + 0.03, r - 0.05, 0.12, sides=10)
    cyl(m, (0, 0, 1.9), 0.6, 0.04, sides=10, bevel=0)


EXTRA = ["Sala_PortalFrame", "Sala_Barrel"]  # también van solas en Sala_Kit3.fbx

KIT = [
    ("Sala_Pillar", pillar),
    ("Sala_Beam", beam),
    ("Sala_Baseboard", baseboard),
    ("Sala_ChestPedestal", chest_pedestal),
    ("Sala_CrystalCluster", crystal_cluster),
    ("Sala_Stalagmite", stalagmite),
    ("Sala_Crate", crate),
    ("Sala_FloorLantern", floor_lantern),
    ("Sala_OldPickaxe", old_pickaxe),
    ("Sala_PortalFrame", portal_frame),
    ("Sala_Barrel", barrel),
]


def render(objects, path):
    scene = bpy.context.scene
    keep = set(objects)
    for ob in scene.objects:
        if ob.type == 'MESH' and ob not in keep:
            ob.hide_render = True
        elif ob.type in ('LIGHT', 'CAMERA'):
            ob.hide_render = True
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
    scene.view_settings.view_transform = 'Standard'
    scene.render.resolution_x, scene.render.resolution_y = 1600, 700
    world = bpy.data.worlds.new("W") if not scene.world else scene.world
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.08, 0.07, 0.1, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.2
    for mat in bpy.data.materials:
        if mat.name.startswith("Sala_") and mat.use_nodes:
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            if bsdf:
                col = MATERIALS[mat.name][0]
                lin = tuple(((c / 255) ** 2.2) for c in col) + (1,)
                bsdf.inputs["Base Color"].default_value = lin
                if MATERIALS[mat.name][1] == "Neon":
                    bsdf.inputs["Emission Color"].default_value = lin
                    bsdf.inputs["Emission Strength"].default_value = 2.0
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", 'SUN'))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-30))
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = len(KIT) * SPACING * 0.92
    cx = (len(KIT) - 1) * SPACING / 2
    cam.location = (cx, -60, 30)
    cam.rotation_euler = (math.radians(66), 0, 0)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def run():
    col = bpy.data.collections.new("SalaKit")
    bpy.context.scene.collection.children.link(col)
    everything, report = [], []
    for i, (name, fn) in enumerate(KIT):
        handle, objects = build(col, name, fn, (i * SPACING, 0, 0))
        report.append((name, sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons),
                       [round(d, 1) for d in handle.dimensions]))
        everything += objects
    bpy.context.view_layer.update()
    path = os.path.join(os.path.dirname(bpy.data.filepath), "Sala_Kit.fbx")
    bpy.ops.object.select_all(action='DESELECT')
    for ob in everything:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = everything[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        render(everything, sys.argv[sys.argv.index("--") + 1])
    # el pilar también solo, para reimportarlo sin el resto
    bpy.ops.object.select_all(action='DESELECT')
    for ob in everything:
        if ob.name.startswith('Sala_Pillar'):
            ob.select_set(True)
    pillar = bpy.data.objects['Sala_Pillar']
    saved = pillar.location.copy()
    pillar.location = (0, 0, 0)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.fbx(filepath=os.path.join(os.path.dirname(path), 'Sala_Pillar.fbx'), use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    pillar.location = saved
    # piezas nuevas para el Pozo 3, solas
    bpy.ops.object.select_all(action='DESELECT')
    moved = []
    for i, name in enumerate(EXTRA):
        h = bpy.data.objects[name]
        moved.append((h, h.location.copy()))
        h.location = (i * SPACING, 0, 0)
        for ob in everything:
            if ob.name == name or ob.name.startswith(name + "_"):
                ob.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.fbx(filepath=os.path.join(os.path.dirname(path), "Sala_Kit3.fbx"), use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    for h, loc in moved:
        h.location = loc
    print("KIT", report, "total", sum(r[1] for r in report), path)


run()
