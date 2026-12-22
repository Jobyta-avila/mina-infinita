"""Cofre con gema (sala del fondo y cofres enterrados): mallas Base, Tapa y Gema.

Correr con Blender en segundo plano, desde la carpeta juego (no toca modelos.blend):
    blender.exe -b --factory-startup --python-exit-code 1 -P tools/blender-cofre.py -- [carpeta de imágenes]
Con carpeta, solo hace las imágenes de revisión; sin ella, escribe assets/models/Cofre.blend y Cofre_Gema.fbx.

Usa las piezas y la paleta de tools/blender-props.py. 1 unidad = 1 stud, el frente mira a -Y, el piso en Z = 0.
La bisagra es el borde trasero inferior de la caja de la Tapa (igual que la calcula el juego).
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Matrix, Vector

TOOLS = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(os.path.dirname(TOOLS), "assets", "models")
_src = open(os.path.join(TOOLS, "blender-props.py"), encoding="utf-8").read().replace("RESULT = main()", "")
_ns = {"__name__": "props"}
exec(_src, _ns)
Kit, material, chest_base, chest_lid = _ns["Kit"], _ns["material"], _ns["chest_base"], _ns["chest_lid"]

RIM = 1.5            # altura donde se juntan base y tapa
LID_R = (1.08, 0.92)  # radios de la tapa: fondo (y) y alto (z)
ARC = 6              # tablas de la tapa


def solid(k, points, faces, color):
    """Malla cerrada suelta dentro del kit."""
    before = set(k.bm.faces)
    vs = [k.bm.verts.new(p) for p in points]
    for f in faces:
        k.bm.faces.new([vs[i] for i in f])
    k._paint(before, color)


def arc_piece(k, x0, x1, a0, a1, outer, inner, color):
    """Tramo de arco (tabla o fleje) entre dos ángulos, a lo largo de X. Ángulo 0 = atrás, pi = adelante."""
    pts = []
    for x in (x0, x1):
        for (ry, rz), a in ((outer, a0), (outer, a1), (inner, a1), (inner, a0)):
            pts.append((x, ry * math.cos(a), RIM + rz * math.sin(a)))
    solid(k, pts, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)


def base():
    k = Kit()
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box((sx * 1.2, sy * 0.9, 0.2), (0.6, 0.6, 0.4), 'stone_l', bevel=0.09)       # patas
    k.box((0, 0, 0.36), (2.6, 2.0, 0.2), 'wood_d', bevel=0)                                 # piso
    for z, c in ((0.67, 'wood_m'), (1.1, 'wood_l')):                                        # dos hiladas de tablas
        for s in (-1, 1):
            k.box((0, s * 0.94, z), (2.6, 0.16, 0.42), c, bevel=0.05 if s < 0 else 0)
            k.box((s * 1.24, 0, z), (0.16, 1.9, 0.42), c, bevel=0)
    for s in (-1, 1):
        k.box((0, s * 1.0, 1.4), (2.9, 0.24, 0.2), 'gold', bevel=0.05 if s < 0 else 0)                      # borde dorado
        k.box((s * 1.3, 0, 1.4), (0.24, 1.8, 0.2), 'gold', bevel=0.05)
        for sy in (-1, 1):
            k.box((s * 1.27, sy * 0.97, 0.85), (0.34, 0.34, 0.95), 'gold_d', bevel=0.07)    # esquineros
        k.box((s * 0.75, -1.03, 0.82), (0.26, 0.1, 1.0), 'gold', bevel=0)                # flejes
        k.box((s * 0.75, 1.03, 0.82), (0.26, 0.1, 1.0), 'gold', bevel=0)
    k.cyl((0, -0.98, 1.02), 0.42, 0.13, 'gold', r2=0.36, segs=8, rot=(90, 0, 0), spin=22.5)  # engaste de la gema
    # tesoro: fondo claro, montón y monedas sueltas
    k.box((0, 0, 0.8), (2.3, 1.7, 0.5), 'glow', bevel=0)
    k.cyl((0, 0.05, 1.0), 0.95, 0.4, 'gold', r2=0.35, segs=8)
    rng = random.Random(7)
    for i in range(8):
        a = i / 8 * math.tau
        r = 0.62 + 0.2 * rng.random()
        k.cyl((1.25 * r * math.cos(a), 0.85 * r * math.sin(a), 1.13 + 0.1 * rng.random()), 0.21, 0.07,
              ('gold', 'glow', 'gold_d')[i % 3], segs=6, rot=(rng.uniform(-35, 35), rng.uniform(-35, 35), 0))
    return k


def lid():
    k = Kit()
    ry, rz = LID_R
    step = math.pi / ARC
    for i in range(ARC):
        arc_piece(k, -1.3, 1.3, i * step, (i + 1) * step, (ry, rz), (ry - 0.16, rz - 0.16),
                  'wood_l' if i % 2 else 'wood_m')
        for x, half, grow, c in ((-1.29, 0.16, 0.08, 'gold_d'), (1.29, 0.16, 0.08, 'gold_d'),
                                 (-0.75, 0.13, 0.06, 'gold'), (0.75, 0.13, 0.06, 'gold')):
            arc_piece(k, x - half, x + half, i * step, (i + 1) * step, (ry + grow, rz + grow), (ry - 0.02, rz - 0.02), c)
    for s in (-1, 1):                                                                       # costados
        ring = [(ry - 0.03, 0.0)] + [((ry - 0.03) * math.cos(i * step), (rz - 0.03) * math.sin(i * step))
                                     for i in range(1, ARC)] + [(-(ry - 0.03), 0.0)]
        n = len(ring)
        pts = [(s * x, y, RIM + z) for x in (1.12, 1.26) for y, z in ring]
        solid(k, pts, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
              + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], 'wood_d')
    k.box((0, -1.1, RIM + 0.16), (0.5, 0.12, 0.32), 'gold', bevel=0.04)                      # broche sobre la gema
    return k


def gem():
    """Gema hexagonal facetada que sale hacia -Y del engaste."""
    k = Kit()
    k.cyl((0, -1.08, 1.02), 0.31, 0.05, 'glow', segs=6, rot=(90, 0, 0))
    k.cyl((0, -1.13, 1.02), 0.31, 0.07, 'glow', r2=0.17, segs=6, rot=(90, 0, 0))
    return k


def make(name, fn, img, offset=(0, 0, 0)):
    ob = bpy.data.objects.new(name, fn().finish(name))
    ob.data.materials.append(material("Cofre_Mat", img))
    bpy.context.scene.collection.objects.link(ob)
    ob.location = offset
    return ob


def box_of(ob):
    return [(min(v.co[i] for v in ob.data.vertices), max(v.co[i] for v in ob.data.vertices)) for i in range(3)]


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def tint(ob, rgb):
    lin = tuple((c / 255) ** 2.2 for c in rgb) + (1,)
    m = bpy.data.materials.new("Gema")
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = lin
    b.inputs['Roughness'].default_value = 0.15
    b.inputs['Emission Color'].default_value = lin
    b.inputs['Emission Strength'].default_value = 0.55
    ob.data.materials.clear()
    ob.data.materials.append(m)


def open_lid(ob, degrees=95):
    b = box_of(ob)
    hinge = Matrix.Translation(ob.location + Vector((0, b[1][1], b[2][0])))
    # abrir hacia atrás: el frente (-Y) sube
    ob.matrix_world = hinge @ Matrix.Rotation(math.radians(-degrees), 4, 'X') @ hinge.inverted() @ Matrix.Translation(ob.location)


def pictures(img, folder):
    scene = bpy.context.scene
    old = [make("ViejoBase", chest_base, img, (-4.6, 0, 0)), make("ViejoTapa", chest_lid, img, (-4.6, 0, 0))]
    for x, color, opened in ((0, (90, 200, 255), False), (4.6, (255, 100, 30), True)):
        make(f"B{x}", base, img, (x, 0, 0))
        t = make(f"T{x}", lid, img, (x, 0, 0))
        tint(make(f"G{x}", gem, img, (x, 0, 0)), color)
        if opened:
            open_lid(t)
            lamp = bpy.data.objects.new("Brillo", bpy.data.lights.new("Brillo", 'POINT'))
            lamp.data.energy, lamp.data.color, lamp.data.shadow_soft_size = 60, (1, 0.75, 0.35), 0.3
            lamp.location = (x, -0.1, 2.1)
            scene.collection.objects.link(lamp)
    floor = bpy.data.meshes.new("Piso")
    floor.from_pydata([(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], [], [(0, 1, 2, 3)])
    fo = bpy.data.objects.new("Piso", floor)
    fm = bpy.data.materials.new("Piso")
    fm.use_nodes = True
    next(n for n in fm.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Base Color'].default_value = (0.1, 0.085, 0.13, 1)
    floor.materials.append(fm)
    scene.collection.objects.link(fo)
    world = bpy.data.worlds.new("W")
    scene.world = world
    world.use_nodes = True
    bg = next((n for n in world.node_tree.nodes if n.type == 'BACKGROUND'), None)
    if bg:
        bg.inputs[0].default_value, bg.inputs[1].default_value = (0.55, 0.55, 0.75, 1), 0.6
    for rot, e in (((50, 0, -35), 3.0), ((60, 0, 60), 0.8)):
        sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", 'SUN'))
        sun.data.energy = e
        sun.rotation_euler = [math.radians(a) for a in rot]
        scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.view_settings.view_transform = 'Standard'
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
    for name, pos, target, lens, res in (
        ("cofre-comparacion.png", (3.2, -15.5, 7.5), (0, 0, 1.2), 42, (1600, 720)),
        ("cofre-abierto.png", (6.9, -6.2, 5.0), (4.6, 0.1, 1.5), 45, (1100, 900)),
        ("cofre-cerrado.png", (2.6, -6.4, 3.4), (0, 0, 1.15), 45, (1100, 900))):
        cam.location = pos
        cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
        cam.data.lens = lens
        scene.render.resolution_x, scene.render.resolution_y = res
        scene.render.filepath = os.path.join(folder, name)
        bpy.ops.render.render(write_still=True)


def run():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    img = bpy.data.images.load(os.path.join(MODELS, "PaletaProps.png"))
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parts = [make("Base", base, img), make("Tapa", lid, img), make("Gema", gem, img)]
    boxes = [box_of(p) for p in parts]
    low = [min(b[i][0] for b in boxes) for i in range(3)]
    high = [max(b[i][1] for b in boxes) for i in range(3)]
    size = [round(high[i] - low[i], 3) for i in range(3)]
    count = {p.name: tris(p) for p in parts}
    print("MEDIDAS", size, "min", [round(v, 3) for v in low], "TRIANGULOS", count, sum(count.values()))
    assert size[0] <= 3.001 and size[1] <= 2.401 and size[2] <= 2.6, "se pasa de medida"
    assert sum(count.values()) < 1500, "demasiados triángulos"
    if args:
        for p in parts:
            bpy.data.objects.remove(p)
        pictures(img, os.path.abspath(args[0]))
        return
    for p in parts:  # origen en el centro de su caja, como los demás kits
        b = box_of(p)
        c = Vector([(lo + hi) / 2 for lo, hi in b])
        p.data.transform(Matrix.Translation(-c))
        p.location = c
        p.select_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(MODELS, "Cofre.blend"))
    bpy.ops.export_scene.fbx(filepath=os.path.join(MODELS, "Cofre_Gema.fbx"), use_selection=True,
                             object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL', path_mode='COPY', embed_textures=True)


run()
