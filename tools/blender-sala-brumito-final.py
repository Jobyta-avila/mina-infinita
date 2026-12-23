"""Sala de hielo de Brumito: kit final para Roblox (a partir de la propuesta aprobada, blender-sala-brumito.py).

    blender.exe --background --factory-startup assets/models/Brumito_v2.blend --python tools/blender-sala-brumito-final.py [-- toma…]

Sin tomas: arma el kit, guarda SalaBrumito.blend y la paleta, exporta sala_brumito/SalaBrumito_Kit.fbx y lo revisa.
Con tomas (llegada ataque trepar premio): arma la sala con el kit y guarda assets/capturas/brumito/sala-final-*.png.
Las partes que chocan son las de server/BossArena y no cambian: suelo, paredes y techo siguen ahí, opacos, de fondo.
Studs; repisa -Y, balcón +Y; origen de cada pieza: el centro del suelo, o su propia base si se repite.
"""
import importlib.util, math, random, sys
from pathlib import Path
import bpy
from mathutils import Vector, Matrix

ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
sys.argv = sys.argv[:sys.argv.index("--")] if "--" in sys.argv else sys.argv
here = Path(__file__).resolve().parent
src = (here / "blender-sala-brumito.py").read_text(encoding="utf8").rsplit("\nmain()", 1)[0]
P = {"__file__": str(here / "blender-sala-brumito.py"), "__name__": "propuesta"}
exec(compile(src, "blender-sala-brumito.py", "exec"), P)
B, prism, icicle, strip, polar, box = P["B"], P["prism"], P["icicle"], P["strip"], P["polar"], P["box"]
R, WALL, SIDE, LEDGE = 40, 40, 24, 24

BOSS_PALETTE = (list(B.PALETTE), dict(B.COL))
B.PALETTE = [
    ("pared", (34, 74, 140), (92, 150, 212)), ("pared2", (44, 92, 164), (118, 176, 228)), ("fondo", (30, 58, 112), (52, 96, 160)),
    ("nieve", (196, 220, 242), (240, 248, 255)), ("carambano", (176, 214, 244), (112, 168, 220)), ("zafiro", (20, 62, 158), (70, 134, 226)),
    ("claro", (112, 172, 226), (196, 228, 250)), ("turquesa", (0, 200, 190), (110, 250, 236)), ("mancha", (120, 174, 216), (120, 174, 216)),
    ("grieta", (182, 220, 242), (182, 220, 242)), ("flota", (92, 176, 224), (150, 216, 244)), ("movil", (96, 92, 214), (150, 146, 246)),
]
B.COL = {name: i for i, (name, _, _) in enumerate(B.PALETTE)}
B.JOINTS["Sala"] = ((0, 0, 0), None)
rnd = random.Random(8)
UP = Vector((0, 0, 1))


def slab(b, a, wide, z1, bulge=0.0, cap=False):
    """Columna pegada a la pared, con una cara plana hacia la sala. Abajo asoma 1 stud (por ahí camina el jugador); la
    parte alta sale "bulge" más. cap: solo la nieve de encima."""
    out = polar(a, 1).normalized()
    turn = math.atan2(out.y, out.x) + math.radians(30)
    foot = R - 1.0 + wide * 0.866
    if cap:
        levels = ((z1 - 1.0, bulge, 1.05), (z1 + 0.1, bulge, 1.05), (z1 + 0.9, bulge, 0.8))
    elif bulge:
        levels = ((-0.5, 0, 1), (7.5, 0, 1), (11, bulge, 1), (z1, bulge, 1))
    else:
        levels = ((-0.5, 0, 1), (z1, 0, 1))
    rows = []
    for z, sink, k in levels:
        c = out * (foot - sink)
        rows.append([])
        for i in range(6):
            t = turn + math.pi * i / 3
            tip = 0.8 * math.cos(t) if z > z1 - 1.2 else 0
            rows[-1].append(b.verts.new(c + Vector((math.cos(t) * wide * k, math.sin(t) * wide * k, z + tip))))
    b.faces.new(rows[0][::-1])
    b.faces.new(rows[-1])
    for lo, hi in zip(rows, rows[1:]):
        for i in range(6):
            b.faces.new((lo[i], lo[(i + 1) % 6], hi[(i + 1) % 6], hi[i]))


def pieces():
    out = []

    def part(name):
        out.append(B.Part(name, "Sala"))
        return out[-1]

    for k, (a0, highs) in enumerate(((22, (31, 14, 23, 9, 27, 18, 35, 12)), (90, (20, 33, 11, 26, 16, 30, 10, 24)))):
        w = part("Pared_%d" % (k + 1))
        # fila del fondo: columnas altas que cubren la pared lisa
        for i in range(8):
            c, turn = polar(a0 + 1 + i * 9.6, R + 2.1), math.radians(rnd.uniform(0, 60))
            w.add("fondo", lambda b: prism(b, (c.x, c.y), 2.8, -0.5, WALL + 0.3, 6, turn, 1.0, 0), 0.15)
        for i, high in enumerate(highs):
            a, wide = a0 + i * 9.6, (4.0, 3.2, 3.6)[(i + k) % 3]
            bulge = (1.8, 1.0, 1.4)[i % 3] if high > 15 else 0
            w.add("pared2" if i % 2 else "pared", lambda b: slab(b, a, wide, high, bulge), 0.2)
            w.add("nieve", lambda b: slab(b, a, wide, high, bulge, cap=True), 0.35)
            if i % 2:
                p = polar(a + 4, R + 0.3)
                w.add("nieve", lambda b: B.egg(b, (p.x, p.y, -0.5), (4.0, 2.4, 2.1), 1, (0, 0, math.radians(a + 4)), 0.0), 0.5)

        def ice(b):
            for i in range(11):
                icicle(b, polar(a0 + i * 6.8, rnd.uniform(29, 38), WALL), rnd.uniform(0.8, 1.7), rnd.uniform(3, 9))
        w.add("carambano", ice, 0.1, None)

    floor = part("Suelo_Detalle")

    def patches(b):
        for i in range(9):
            c = polar(i * 40 + rnd.uniform(-12, 12), rnd.uniform(17, 32), 0.03)
            b.faces.new([b.verts.new(c + Vector((math.cos(t * math.pi / 3.5) * rnd.uniform(3, 6), math.sin(t * math.pi / 3.5) * rnd.uniform(2.5, 5), 0))) for t in range(7)])
    floor.add("mancha", patches, 0, None, UP)

    def cracks(b):
        for i in range(10):
            a, r = i * 36 + rnd.uniform(-8, 8), 11.6
            pts = [polar(a, r).xy]
            while r < 34:
                r += rnd.uniform(4, 7)
                a += rnd.uniform(-7, 7)
                pts.append(polar(a, r).xy)
            strip(b, pts, 0.16, 0.06)
    floor.add("grieta", cracks, 0, None, UP)

    def ring(b):
        for r0, r1 in ((9.6, 10.4), (11.0, 11.25)):
            lo, hi = ([b.verts.new(polar(i * 10, r, z)) for i in range(36)] for r, z in ((r0, 0.08), (r1, 0.04)))
            for i in range(36):
                b.faces.new((lo[i], hi[i], hi[(i + 1) % 36], lo[(i + 1) % 36]))
    part("Anillo").add("turquesa", ring, 0, None, UP)

    # cristales que alumbran: base en el origen, miran a -Y
    c = part("Cristales")
    for i, (x, length, r, name) in enumerate(((-4.6, 6.5, 1.3, "claro"), (-2.3, 9.5, 1.6, "zafiro"), (2.4, 10.4, 1.6, "zafiro"), (4.7, 5.6, 1.3, "claro"))):
        c.add(name, lambda b: B.crystal(b, (x, 0.3 * (i % 2), -0.6), r, length, (0.05, x * 0.055, i)), 0.1)
    c.add("nieve", lambda b: B.egg(b, (0.4, -0.4, -0.5), (6.2, 2.3, 1.5), 1, (0, 0, 0), 0.0), 0.5)
    part("Cristal_Luz").add("turquesa", lambda b: B.crystal(b, (0, -0.4, -0.4), 2.0, 13.5, (0.06, 0.03, 0.2)), 0)

    # dos pares de cristales gigantes a los lados del hueco de la repisa; el del balcón es el mismo girado
    m = part("Marco")
    for x in (-1, 1):
        for dx, dy, r, length, name in ((1.3, -3.6, 2.4, 34, "zafiro"), (4.2, -4.2, 1.4, 16, "claro"), (2.6, -5.4, 0.9, 6, "claro")):
            m.add(name, lambda b: B.crystal(b, (x * (SIDE / 2 + dx), -(R + dy), -1), r, length, (0, -x * 0.04, x * dx)), 0.1)

    # frente de la repisa: nieve encima que sobresale un poco, placas y carámbanos
    l = part("Repisa")
    l.add("nieve", lambda b: box(b, (-SIDE / 2, -(R + SIDE), LEDGE - 0.7), (SIDE / 2, -R + 0.5, LEDGE + 0.04)), 0)
    l.add("carambano", lambda b: [icicle(b, Vector((-11 + i * 2.75, -R - 0.1, LEDGE - 0.6)), 1.05, 2.6 + (i * 5 % 4) * 1.3) for i in range(9)], 0.1, None)
    for i in range(6):
        l.add("pared2" if i % 2 else "pared", lambda b: prism(b, (-10 + i * 4, -(R + 2.0)), 2.5, -0.5, (15, 9, 19, 12, 17, 8)[i], 6, 0.3 * i, 0.8, 0.5), 0.2)

    # columna de rincón (repisa y balcón): origen en el rincón, a la altura del suelo; crece hacia +X, +Y
    e = part("Esquina")
    for x, y, r, high, name in ((0.2, 0.2, 2.3, 40, "pared"), (2.9, -0.4, 1.7, 13, "pared2"), (-0.4, 2.8, 1.6, 8, "claro")):
        e.add(name, lambda b: prism(b, (x, y), r, -0.3, high, 6, x, 0.8, 0.3), 0.2)
        if high < 40:
            e.add("nieve", lambda b: prism(b, (x, y), r * 0.9, high - 0.3, high + 0.5, 6, x, 0.65, 0.3, 0.4), 0.3)

    # témpanos: radio 1 y origen en el centro de la cara de arriba; el juego los estira al tamaño de cada plataforma
    for name, rim, low in (("Fija", "flota", "claro"), ("Movil", "movil", "zafiro"), ("Final", "turquesa", "claro")):
        f = part("Plataforma_" + name)
        f.add("nieve", lambda b: prism(b, (0, 0), 0.86, -0.1, 0.006, 16, 0, 0.98, 0, 0.02), 0)
        f.add(rim, lambda b: prism(b, (0, 0), 1.0, -0.34, -0.02, 16, 0, 0.95, 0, 0.06), 0)

        def under(b):
            for i in range(5):
                a = i * 2 * math.pi / 5
                icicle(b, Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, -0.32)), 0.38, 0.45 + (i % 3) * 0.18)
            icicle(b, Vector((0, 0, -0.32)), 0.5, 1.0)
        f.add(low, under, 0.1, None)
    return out


def material():
    name = B.NAME
    B.NAME = "SalaBrumito"
    m = bpy.data.materials.new("SalaBrumito")
    tex = m.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = B.palette_image()
    B.NAME = name
    bsdf = m.node_tree.nodes["Principled BSDF"]
    m.node_tree.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.5
    return m


def kit():
    col = bpy.data.collections.new("KitSala")
    bpy.context.scene.collection.children.link(col)
    m = material()
    objs = [p.finish(col, m) for p in pieces()]
    total = 0
    for o in objs:
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        total += n
        low = min((math.hypot(v.co.x, v.co.y) for v in o.data.vertices if v.co.z < 6.6), default=0)
        print("PIEZA", o.name, "triángulos", n, "tamaño", [round(x, 2) for x in o.dimensions], "radio libre abajo %.2f" % low if o.name.startswith(("Pared", "Marco")) else "")
        assert not any(p.area < 1e-6 for p in o.data.polygons), o.name
    print("KIT", len(objs), "piezas", total, "triángulos")
    return objs, total


# lugar de cada pieza en la sala (el mismo que usa server/BossRoom)
def places():
    out = [("Suelo_Detalle", 0, (0, 0, 0)), ("Anillo", 0, (0, 0, 0)), ("Repisa", 0, (0, 0, 0))]
    for turn in (0, 180):
        out += [(n, turn, (0, 0, 0)) for n in ("Pared_1", "Pared_2", "Marco")]
    for a in (52, 128, 232, 308):
        out += [(n, a + 180, tuple(polar(a, R - 1.6))) for n in ("Cristales", "Cristal_Luz")]
    for x, y, z, turn in ((-12, -64, LEDGE, 0), (12, -64, LEDGE, 90), (12, 64, 0, 180), (-12, 64, 0, 270)):
        out.append(("Esquina", turn, (x, y, z)))
    return out


def export(objs, total):
    folder = B.MODELS / "sala_brumito"
    folder.mkdir(exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.name = "Kit_" + o.name
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    path = folder / "SalaBrumito_Kit.fbx"
    bpy.ops.export_scene.fbx(filepath=str(path), use_selection=True, object_types={"MESH"}, bake_anim=False, bake_space_transform=True, apply_scale_options="FBX_SCALE_ALL",
                             axis_forward="-Z", axis_up="Y", path_mode="RELATIVE", mesh_smooth_type="FACE")
    n = len(objs)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(path))
    ms = [o for o in bpy.data.objects if o.type == "MESH"]
    print("FBX mallas", len(ms), "de", n, "| triángulos", sum(len(p.vertices) - 2 for o in ms for p in o.data.polygons), "de", total)


def main():
    scene = bpy.context.scene
    objs, total = kit()
    if not ARGV:
        keep = set(objs)
        for o in list(bpy.data.objects):
            if o not in keep:
                bpy.data.objects.remove(o)
        for c in list(bpy.data.collections):
            if c.name != "KitSala":
                bpy.data.collections.remove(c)
        bpy.ops.outliner.orphans_purge(do_recursive=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(B.MODELS / "SalaBrumito.blend"), copy=True)
        export(objs, total)
        return
    by = {o.name: o for o in objs}
    for o in objs:
        o.hide_render = True
    col = bpy.data.collections.new("Sala")
    scene.collection.children.link(col)

    def put(name, turn, at, k=1.0):
        c = bpy.data.objects.new(name, by[name].data)
        c.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(k, 4)
        col.objects.link(c)
        return c
    for name, turn, at in places():
        put(name, turn, at)
    steps = [put("Plataforma_" + ("Final" if i == 7 else "Movil" if i in (3, 5) else "Fija"), i * 25, tuple(polar(-(7 - i) * 35, 17, 13 * i / 7)), 3) for i in range(1, 8)]
    # lo que ya existe en el juego, con su color nuevo
    P["COLORS"].update(suelo=(96, 150, 200), pared3=(34, 66, 124), techo=(30, 56, 108))
    add = P["add"]
    base = bpy.data.collections.new("Base")
    scene.collection.children.link(base)
    add(base, "Suelo", "suelo", lambda b: P["disc"](b, Vector((0, 0, 0)), R + 5, 4, 40))
    for d in range(20, 341, 10):
        if abs(d - 180) >= 20:
            m = Matrix.Translation(polar(d, R + 1, 20)) @ Matrix.Rotation(math.radians(d), 4, "Z")
            add(base, "Pared", "pared3", lambda b: box(b, (-3.8, -1, -20), (3.8, 1, 20))).matrix_world = m
    add(base, "Techo", "techo", lambda b: box(b, (-46, -R, WALL), (46, R + SIDE + 2, WALL + 2)), shadow=False)
    for s, top in ((-1, LEDGE - 0.1), (1, 0)):
        ys = sorted((s * R, s * (R + SIDE)))
        add(base, "Bloque", "pared" if s < 0 else "nieve", lambda b: box(b, (-12, ys[0], -4), (12, ys[1], top)))
        for x in (-13, 13):
            add(base, "Lado", "pared3", lambda b: box(b, (x - 1, ys[0] - (4 if s > 0 else 0), 0), (x + 1, ys[1] + (4 if s < 0 else 0), WALL)), shadow=False)
        yb = sorted((s * (R + SIDE), s * (R + SIDE + 2)))
        add(base, "Fondo", "pared3", lambda b: box(b, (-14, yb[0], 0), (14, yb[1], WALL)), shadow=False)
    marks = bpy.data.collections.new("Marcas")
    scene.collection.children.link(marks)
    P["marks"](marks)
    ref = bpy.data.collections.new("Referencia")
    scene.collection.children.link(ref)
    P["minero"](ref, (0, 0, 0))
    _, obj, _, cam = B.aux_scene(scene)
    bpy.data.objects["Aux_Suelo"].hide_render = True
    B.lights(scene, obj, 10)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    for a in (52, 128, 232, 308):
        l = bpy.data.lights.new("Sala_Luz", "POINT")
        l.energy, l.color, l.shadow_soft_size = 8000, (0.55, 0.95, 1), 3
        obj("Sala_Luz", l).location = polar(a, R - 8, 9)
    spots = {"llegada": (-5, -44, 24), "ataque": (4, -22, 0), "trepar": (0, -17, 13), "premio": (14, -14, 0)}
    rig = bpy.data.objects["Brumito_Rig"]
    for name in ARGV:
        clip, t, face, eye, at, lens, what = P["SHOTS"][name]
        B.play(rig, clip)
        scene.frame_set(round(t * B.FPS))
        B.show_face(face)
        for o in steps:
            o.hide_render = what != "trepar"
        marks.hide_render = what != "marcas"
        for o in ref.objects:
            o.location = spots[name]
        B.look(cam, eye, at, lens)
        cam.data.clip_end = 500
        scene.render.resolution_x, scene.render.resolution_y = 960, 540
        scene.render.filepath = str(B.OUT / ("sala-final-%s.png" % name))
        bpy.ops.render.render(write_still=True)


main()
