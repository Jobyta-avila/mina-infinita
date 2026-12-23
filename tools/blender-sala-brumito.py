"""Sala de hielo de Brumito: propuesta (blockout) para aprobar. No exporta nada al juego.

    blender.exe --background --factory-startup assets/models/Brumito_v2.blend --python tools/blender-sala-brumito.py -- [toma…]

Guarda assets/models/SalaBrumito_Blockout.blend (sin tomas pedidas) y las tomas en assets/capturas/brumito/sala-*.png.
Studs; frente del jefe -Y; origen en el centro del suelo. Las medidas son las de BossConfig y BossArena: no se tocan.
"""
import importlib.util, math, random, sys
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Euler, Matrix

spec = importlib.util.spec_from_file_location("v2", Path(__file__).resolve().parent / "blender-brumito-v2.py")
V = importlib.util.module_from_spec(spec)
spec.loader.exec_module(V)
B = V.B
R, WALL, SIDE, LEDGE = 40, 40, 24, 24
MID = R + SIDE / 2
rnd = random.Random(5)

COLORS = {
    "suelo": (96, 150, 200), "suelo2": (120, 174, 216), "grieta": (176, 216, 240), "nieve": (226, 240, 252),
    "pared": (52, 96, 160), "pared2": (70, 122, 186), "pared3": (38, 72, 132), "claro": (142, 194, 236),
    "techo": (30, 56, 108), "zafiro": (34, 92, 190), "turquesa": (40, 226, 214), "flota": (132, 206, 238),
    "movil": (120, 128, 236), "naranja": (255, 120, 20), "blanco": (255, 255, 255), "cobre": (232, 176, 72), "morado": (170, 90, 240),
}
GLOW = {"turquesa": 1.6, "naranja": 0.5, "morado": 1.2}
mats, tris = {}, {}


def mat(name):
    if name not in mats:
        m = bpy.data.materials.new("Sala_" + name)
        lin = [((c / 255 + 0.055) / 1.055) ** 2.4 for c in COLORS[name]]
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = (*lin, 1)
        p.inputs["Roughness"].default_value = 0.45
        if name in GLOW:
            p.inputs["Emission Color"].default_value = (*lin, 1)
            p.inputs["Emission Strength"].default_value = GLOW[name]
        mats[name] = m
    return mats[name]


def add(col, name, color, build, alpha=1.0, shadow=True):
    bm = bmesh.new()
    build(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    m = mat(color)
    if alpha < 1:
        m = m.copy()
        m.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = alpha
        m.surface_render_method = "BLENDED"
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    o.visible_shadow = shadow
    col.objects.link(o)
    tris[name.split(".")[0]] = tris.get(name.split(".")[0], 0) + sum(len(p.vertices) - 2 for p in me.polygons)
    return o


def prism(b, at, r, z0, z1, sides=6, turn=0.0, top=0.86, tilt=0.0, bevel=1.2):
    """Columna de hielo: prisma con el borde de arriba biselado e inclinado."""
    rows = []
    for k, z in ((1, z0), (1, z1 - bevel), (top, z1)):
        rows.append([b.verts.new((at[0] + r * k * math.cos(turn + 2 * math.pi * i / sides), at[1] + r * k * math.sin(turn + 2 * math.pi * i / sides),
                                  z + (tilt * math.cos(2 * math.pi * i / sides) if z > z0 else 0))) for i in range(sides)])
    b.faces.new(rows[0][::-1])
    b.faces.new(rows[-1])
    for lo, hi in zip(rows, rows[1:]):
        for i in range(sides):
            b.faces.new((lo[i], lo[(i + 1) % sides], hi[(i + 1) % sides], hi[i]))


def icicle(b, at, r, length):
    top = [b.verts.new((at[0] + r * math.cos(math.pi * i / 2.5), at[1] + r * math.sin(math.pi * i / 2.5), at[2])) for i in range(5)]
    tip = b.verts.new((at[0], at[1], at[2] - length))
    b.faces.new(top)
    for i in range(5):
        b.faces.new((top[i], tip, top[(i + 1) % 5]))


def disc(b, at, r, h, sides=32):
    prism(b, at, r, at[2] - h, at[2], sides, 0, 1, 0, h * 0.02)


def box(b, lo, hi):
    vs = [b.verts.new((x, y, z)) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        b.faces.new([vs[i] for i in f])


def strip(b, points, w, z):
    """Grieta plana en el suelo, más fina en las puntas."""
    L, Q = [], []
    for i, p in enumerate(points):
        d = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        s = Vector((-d.y, d.x)) * w * (0.15 if i in (0, len(points) - 1) else 1)
        L.append(b.verts.new((*(p + s), z)))
        Q.append(b.verts.new((*(p - s), z)))
    for i in range(len(points) - 1):
        b.faces.new((L[i], Q[i], Q[i + 1], L[i + 1]))


def polar(a, r, z=0.0):
    return Vector((math.sin(math.radians(a)) * r, -math.cos(math.radians(a)) * r, z))  # 0° = hacia donde mira el jefe


def cluster(col, at, face, k=1.0, n=5):
    """Cristales grandes al pie de la pared: son las lámparas."""
    for i in range(n):
        off = (i - (n - 1) / 2)
        p = at + Vector((math.cos(face), math.sin(face), 0)) * off * 2.4 * k
        length = (13 - abs(off) * 3.6 + rnd.uniform(-1, 1)) * k
        rot = (rnd.uniform(-0.12, 0.12), off * 0.16, face)
        add(col, "Cristales.%d" % i, "turquesa" if i == n // 2 else ("zafiro" if i % 2 else "claro"),
            lambda b: B.crystal(b, p, (2.0 - abs(off) * 0.3) * k, length, rot))


def floe(col, at, r, kind):
    """Plataforma: témpano redondo. La cara de arriba mide lo mismo que la que se pisa hoy."""
    rim = {"fija": "flota", "movil": "movil", "final": "turquesa"}[kind]
    add(col, "Plataforma.nieve", "nieve", lambda b: disc(b, at, r * 0.86, 0.3, 14))
    add(col, "Plataforma.borde", rim, lambda b: disc(b, at - Vector((0, 0, 0.08)), r, 1.1, 14))

    def under(b):
        for i in range(5):
            a = i * 2 * math.pi / 5
            q = Vector((math.cos(a), math.sin(a), 0)) * r * 0.45
            icicle(b, at + q - Vector((0, 0, 1.1)), r * 0.42, 1.6 + (i % 3) * 0.7)
        icicle(b, at - Vector((0, 0, 1.1)), r * 0.5, 3.6)
    add(col, "Plataforma.abajo", "claro" if kind != "movil" else "zafiro", under)


def room(col):
    # suelo: tranquilo y azul, para que las marcas blancas y naranjas resalten
    add(col, "Suelo", "suelo", lambda b: disc(b, Vector((0, 0, 0)), R + 5, 4, 40))

    def patches(b):
        for i in range(9):
            a, r = i * 40 + rnd.uniform(-12, 12), rnd.uniform(16, 33)
            c = polar(a, r, 0.03)
            ring = [b.verts.new(c + Vector((math.cos(t * math.pi / 3.5) * rnd.uniform(3, 6), math.sin(t * math.pi / 3.5) * rnd.uniform(2.5, 5), 0))) for t in range(7)]
            b.faces.new(ring)
    add(col, "Suelo_Manchas", "suelo2", patches)

    def cracks(b):
        for i in range(10):
            a, r = i * 36 + rnd.uniform(-8, 8), 11.0
            pts = [polar(a, r).xy]
            while r < 34:
                r += rnd.uniform(4, 7)
                a += rnd.uniform(-7, 7)
                pts.append(polar(a, r).xy)
            strip(b, pts, 0.16, 0.05)
    add(col, "Suelo_Grietas", "grieta", cracks)

    def ring(b):
        for r0, r1 in ((9.6, 10.4), (11.0, 11.25)):
            lo = [b.verts.new(polar(i * 11.25, r0, 0.05)) for i in range(32)]
            hi = [b.verts.new(polar(i * 11.25, r1, 0.05)) for i in range(32)]
            for i in range(32):
                b.faces.new((lo[i], hi[i], hi[(i + 1) % 32], lo[(i + 1) % 32]))
    add(col, "Anillo", "turquesa", ring)

    # pared: columnas de hielo de tres alturas, con nieve en los escalones; la arena mide lo mismo
    open_ = lambda a: min(abs((a + 180) % 360 - 180), abs(a % 360 - 180)) < 19
    for i in range(36):
        a = i * 10 + 5
        if open_(a):
            continue
        for k, (r, color, tall, wide) in enumerate((("6.6", "pared3", 40, 5.4), ("4.0", "pared" if i % 2 else "pared2", (30, 13, 22, 8, 26, 17, 11)[i * 3 % 7], (4.8, 4.0, 4.5)[i % 3]))):
            p = polar(a + k * 4, R + float(r))
            turn = math.radians(rnd.uniform(0, 60))
            tilt = 0 if k == 0 else 0.9
            add(col, "Pared.%d" % k, color, lambda b: prism(b, p, wide, -1, tall, 6, turn, 0.86, tilt))
            if k:
                add(col, "Pared.nieve", "nieve", lambda b: prism(b, p, wide * 0.93, tall - 0.4, tall + 0.7, 6, turn, 0.7, tilt, 0.6))
        if i % 2:
            p = polar(a, R - 0.5)
            add(col, "Nieve_Borde", "nieve", lambda b: B.egg(b, (p.x, p.y, -0.6), (4.2, 2.6, 2.3), 1, (0, 0, math.radians(a)), 0.0))
    # techo oscuro con carámbanos en la orilla: el centro queda libre para la corona
    add(col, "Techo", "techo", lambda b: prism(b, (0, 0), R + 10, WALL, WALL + 2, 24), shadow=False)
    add(col, "Techo", "techo", lambda b: box(b, (-SIDE / 2 - 2, R, WALL), (SIDE / 2 + 2, R + SIDE + 2, WALL + 1)), shadow=False)

    def ice(b):
        for i in range(44):
            a, r = i * 360 / 44 + rnd.uniform(-3, 3), rnd.uniform(28, 38)
            icicle(b, polar(a, r, WALL), rnd.uniform(0.8, 1.7), rnd.uniform(3, 9))
    add(col, "Caramban", "claro", ice)
    for a in (52, 128, 232, 308):
        cluster(col, polar(a, R - 2.5, -0.5), math.radians(a), 1.0)

    # repisa de llegada (-Y en el juego es -Z) y balcón del premio
    for s, high in ((-1, LEDGE), (1, 0)):
        y0, y1 = sorted((s * (R + 1), s * (R + SIDE)))
        add(col, "Repisa" if high else "Balcon", "pared2" if high else "suelo2", lambda b: box(b, (-SIDE / 2, y0, -4), (SIDE / 2, y1, high - 0.6 if high else -0.02)))
        add(col, "Repisa_Nieve", "nieve", lambda b: box(b, (-SIDE / 2, y0, (high or 0) - 0.6), (SIDE / 2, y1, high or 0.0)))
        for x in (-1, 1):
            add(col, "Lado", "pared", lambda b: box(b, sorted_box(x * SIDE / 2, y0, x * (SIDE / 2 + 2), y1)[0], sorted_box(x * SIDE / 2, y0, x * (SIDE / 2 + 2), y1)[1]), shadow=False)
            # marco: dos cristales gigantes a cada lado del hueco
            for dx, r, length, c in ((2.4, 2.6, 33, "zafiro"), (5.6, 1.9, 22, "claro")):
                at = Vector((x * (SIDE / 2 + dx), s * (R - 0.5), -1))
                add(col, "Marco", c, lambda b: B.crystal(b, at, r, length, (0, -x * 0.05, 0)))
        add(col, "Fondo", "pared3", lambda b: box(b, (-SIDE / 2 - 2, min(s * (R + SIDE), s * (R + SIDE + 2)), -4), (SIDE / 2 + 2, max(s * (R + SIDE), s * (R + SIDE + 2)), WALL)), shadow=False)

    def hang(b):
        for i in range(9):
            icicle(b, Vector((-11 + i * 2.75, -R - 0.9, LEDGE - 0.4)), 1.1, 2.5 + (i * 5 % 4) * 1.3)
    add(col, "Caramban", "claro", hang)


def sorted_box(xa, y0, xb, y1):
    return (min(xa, xb), y0, -4), (max(xa, xb), y1, WALL)


def balcony(col):
    add(col, "Hielo", "claro", lambda b: box(b, (-SIDE / 2, R + 0.2, 0), (SIDE / 2, R + 1.4, WALL)), 0.35, False)
    add(col, "Ref_Portal", "morado", lambda b: disc(b, Vector((-5, MID, 0.4)), 4, 0.4, 20))
    add(col, "Ref_Cofre", "cobre", lambda b: box(b, (4, MID - 1.5, 0), (8, MID + 1.5, 3)))


def climb(col, platforms, size, moving):
    for i in range(1, platforms + 1):
        a = -(platforms - i) * 35
        floe(col, polar(a, 17, 13 * i / platforms), size / 2, "final" if i == platforms else ("movil" if i in moving else "fija"))


def marks(col):
    for a, r in ((20, 27), (75, 24), (-30, 30), (-70, 22)):
        c = polar(a, r)
        add(col, "Marca", "blanco", lambda b: disc(b, c + Vector((0, 0, 0.12)), 5, 0.1, 28))
        add(col, "Marca", "naranja", lambda b: disc(b, c + Vector((0, 0, 0.2)), 4.3, 0.1, 28))


def minero(col, at):
    """Persona de referencia: 5 studs de alto."""
    add(col, "Ref_Jugador", "cobre", lambda b: box(b, (at[0] - 1, at[1] - 0.5, at[2]), (at[0] + 1, at[1] + 0.5, at[2] + 4)))
    add(col, "Ref_Jugador", "nieve", lambda b: box(b, (at[0] - 0.6, at[1] - 0.6, at[2] + 4), (at[0] + 0.6, at[1] + 0.6, at[2] + 5.2)))


# toma: (animación, segundo, cara, cámara, mira, lente, qué más)
SHOTS = {
    "llegada": ("Dormido", 0, "dormido", (4, -56, 33), (0, 0, 15), 21, ""),
    "ataque": ("Lluvia", 1.2, "esfuerzo", (17, -32, 13), (-2, 2, 14), 17, "marcas"),
    "trepar": ("Cansado", 0, "cansado", (15, -31, 23), (-3, -4, 12), 18, "trepar"),
    "premio": ("Vencido", 1.2, "feliz", (30, -26, 22), (-3, 22, 12), 20, ""),
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    scene = bpy.context.scene
    rig = bpy.data.objects["Brumito_Rig"]
    _, obj, _, cam = B.aux_scene(scene)
    bpy.data.objects["Aux_Suelo"].hide_render = True
    B.lights(scene, obj, 12)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.55

    def new(name, build, *a):
        c = bpy.data.collections.new(name)
        scene.collection.children.link(c)
        build(c, *a)
        return c
    base = new("Sala", room)
    print("TRIANGULOS sala", sum(tris.values()), tris)
    extra = {"marcas": new("Marcas", marks), "trepar": new("Plataformas", climb, 7, 6, (3, 5)), "": None}
    prize = new("Balcon", balcony)
    ref = new("Referencia", minero, (0, 0, 0))
    for a in (52, 128, 232, 308):
        l = bpy.data.lights.new("Sala_Luz", "POINT")
        l.energy, l.color, l.shadow_soft_size = 9000, (0.55, 0.95, 1), 3
        obj("Sala_Luz", l).location = polar(a, R - 8, 9)
    core = bpy.data.objects["Nucleo"]
    glow = core.data.materials[0].copy()
    n = glow.node_tree.nodes
    glow.node_tree.links.new(next(x for x in n if x.type == "TEX_IMAGE").outputs[0], n["Principled BSDF"].inputs["Emission Color"])
    n["Principled BSDF"].inputs["Emission Strength"].default_value = 0.55
    core.data.materials[0] = glow
    if not args:
        bpy.ops.wm.save_as_mainfile(filepath=str(B.MODELS / "SalaBrumito_Blockout.blend"), copy=True)
        return
    spots = {"llegada": (-5, -44, 24), "ataque": (4, -22, 0), "trepar": (0, -17, 13), "premio": (14, -14, 0)}
    for name in args:
        clip, t, face, eye, at, lens, what = SHOTS[name]
        B.play(rig, clip)
        scene.frame_set(round(t * B.FPS))
        B.show_face(face)
        for k, c in extra.items():
            if c:
                c.hide_render = k != what
        for o in ref.objects:
            o.location = spots[name]
        for o in prize.objects:
            if o.name.startswith("Hielo"):
                o.hide_render = name == "premio"
        B.look(cam, eye, at, lens)
        cam.data.clip_end = 500
        scene.render.resolution_x, scene.render.resolution_y = 1120, 630
        scene.render.filepath = str(B.OUT / ("sala-%s.png" % name))
        bpy.ops.render.render(write_still=True)


main()
