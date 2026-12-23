"""Brumito final (jefe del Pozo 5): modelo, esqueleto, animaciones, revisión y FBX. Ver "Propuesta - Arte de Brumito".

    blender.exe --background --factory-startup --python tools/blender-brumito-final.py            arma, revisa y exporta
    blender.exe --background --factory-startup assets/models/Brumito.blend --python tools/blender-brumito-final.py -- fotos|hoja
    … -- cuadros CARPETA parte partes     (se pueden correr varias a la vez)
    … -- video CARPETA                    une los cuadros en un MP4

1 unidad = 1 stud; el frente mira a -Y (en Roblox queda hacia +Z, como lo usa la pelea); origen: centro del suelo.
Una malla por parte del cuerpo, todas con la misma paleta de color. Los movimientos están en tools/brumito-anims.json.
"""
import bpy, bmesh, json, math, sys
from pathlib import Path
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parent.parent
MODELS, OUT = ROOT / "assets/models", ROOT / "assets/capturas/brumito"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["armar"]
MODE = ARGS[0]
NAME, TAG = "Brumito", "final"  # archivos y prefijo de las imágenes; la versión 2 los cambia
CLIPS = {k: v for k, v in json.loads((ROOT / "tools/brumito-anims.json").read_text(encoding="utf-8")).items() if k != "_"}
CORE = Vector((0, -9, 16))
FPS = 30
SIDES = ((-1, "D"), (1, "I"))  # derecha e izquierda de Brumito

# columna de la paleta: color de abajo → color de arriba
PALETTE = [
    ("hielo", (112, 168, 226), (172, 214, 245)), ("sombra", (84, 138, 206), (128, 180, 230)),
    ("claro", (158, 206, 242), (212, 236, 252)), ("nieve", (214, 232, 250), (250, 253, 255)),
    ("cristal", (44, 150, 220), (112, 220, 244)), ("cristal2", (98, 204, 232), (176, 240, 246)),
    ("aro", (44, 92, 168), (84, 146, 214)), ("escudo", (170, 226, 250), (218, 248, 255)),
    ("ojo", (18, 22, 40), (34, 42, 72)), ("brillo", (255, 255, 255), (255, 255, 255)),
    ("mejilla", (176, 158, 238), (196, 180, 246)), ("nucleo", (0, 226, 204), (90, 255, 236)),
]
COL = {name: i for i, (name, _, _) in enumerate(PALETTE)}

# hueso: (articulación, padre)
JOINTS = {
    "Raiz": ((0, 0, 0), None), "Torso": ((0, 0, 4), "Raiz"), "Cabeza": ((0, 0, 18), "Torso"), "Nucleo": (tuple(CORE), "Torso"),
}
for s, t in SIDES:
    JOINTS["Pierna_" + t] = ((s * 4.4, 0, 4.4), "Raiz")
    JOINTS["Brazo_" + t] = ((s * 8.0, 0, 15.0), "Torso")
    JOINTS["Mano_" + t] = ((s * 10.6, -0.7, 8.6), "Brazo_" + t)
AXES = {}
for q in range(4):
    a = math.pi / 4 + q * math.pi / 2
    JOINTS["Proteccion_%d" % (q + 1)] = (tuple(CORE + Vector((2.8 * math.cos(a), 0.2, 2.8 * math.sin(a)))), "Nucleo")
    AXES["Proteccion_%d" % (q + 1)] = Vector((-math.sin(a), 0, math.cos(a)))

# expresión → piezas de la cara que se ven
FACES = {
    "despierto": ("Ojos_Abiertos", "Boca_Sonrisa"), "medio": ("Ojos_Abiertos", "Parpados", "Boca_Sonrisa"),
    "dormido": ("Ojos_Cerrados", "Boca_Sonrisa"), "cansado": ("Ojos_Cerrados", "Boca_Bostezo"),
    "sorpresa": ("Ojos_Abiertos", "Boca_O"), "esfuerzo": ("Ojos_Abiertos", "Boca_O"),
    "golpe": ("Ojos_Golpe", "Boca_O"), "feliz": ("Ojos_Felices", "Boca_Feliz"),
}
FACE_PARTS = sorted({p for ps in FACES.values() for p in ps})


# ================================================================ formas
class Part:
    """Junta formas de varios colores en una malla: quita las caras que quedan dentro de otra y suaviza la luz."""

    def __init__(self, name, bone):
        self.name, self.bone, self.shapes = name, bone, []

    def add(self, color, build, soft=0.55, solid=True, facing=None):
        """solid=None: ni tapa a otras ni se le quitan caras. facing: hacia dónde mira una forma abierta (Roblox no dibuja el reverso)."""
        bm = bmesh.new()
        build(bm)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if facing is not None and sum(f.normal.dot(facing) * f.calc_area() for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.normal_update()
        self.shapes.append((bm, color, soft, solid))
        return self

    def finish(self, col, mat):
        verts, faces, uvs, normals = [], [], [], []
        planes = [[(f.normal.copy(), f.calc_center_median()) for f in bm.faces] if solid else None for bm, _, _, solid in self.shapes]

        def buried(p, me):
            return any(ps and k != me and all(n.dot(p - c) < -0.06 for n, c in ps) for k, ps in enumerate(planes))
        for k, (bm, color, soft, solid) in enumerate(self.shapes):
            zs = [v.co.z for v in bm.verts]
            lo, span = min(zs), max(max(zs) - min(zs), 1e-3)
            u = (COL[color] + 0.5) / len(PALETTE)
            index = {}
            for f in bm.faces:
                if solid is not None and all(buried(v.co, k) for v in f.verts) and buried(f.calc_center_median(), k):
                    continue
                loop = []
                for v in f.verts:
                    if v not in index:
                        index[v] = len(verts)
                        verts.append(v.co - Vector(JOINTS[self.bone][0]))
                    loop.append(index[v])
                    uvs.append((u, 0.05 + 0.9 * (v.co.z - lo) / span))
                    normals.append(f.normal.lerp(v.normal, soft).normalized())
                faces.append(loop)
            bm.free()
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(verts, [], faces)
        layer = me.uv_layers.new(name="UVMap")
        for i, uv in enumerate(uvs):
            layer.data[i].uv = uv
        me.materials.append(mat)
        me.polygons.foreach_set("use_smooth", [True] * len(faces))
        me.normals_split_custom_set(normals)
        o = bpy.data.objects.new(self.name, me)
        o.location = JOINTS[self.bone][0]
        o["hueso"] = self.bone
        col.objects.link(o)
        return o


def egg(b, loc, r, sub=2, rot=(0, 0, 0), floor=None, power=0.86):
    m = Euler(rot).to_matrix()
    for v in bmesh.ops.create_icosphere(b, subdivisions=sub, radius=1)["verts"]:
        v.co = m @ Vector([math.copysign(abs(c) ** power, c) * k for c, k in zip(v.co, r)]) + Vector(loc)
        if floor is not None:
            v.co.z = max(v.co.z, floor)
    if floor is not None:
        bmesh.ops.dissolve_limit(b, angle_limit=0.001, verts=[v for v in b.verts if v.co.z <= floor + 1e-5], edges=[e for e in b.edges if all(v.co.z <= floor + 1e-5 for v in e.verts)])


def crystal(b, base, r, length, rot=(0, 0, 0), sides=6):
    m = Euler(rot).to_matrix()
    rings = [[b.verts.new(m @ Vector((r * k * math.cos(2 * math.pi * i / sides), r * k * math.sin(2 * math.pi * i / sides), z)) + Vector(base)) for i in range(sides)]
             for k, z in ((0.85, 0), (1, length * 0.6), (0.42, length))]
    b.faces.new(rings[0][::-1])
    b.faces.new(rings[-1])
    for lo, hi in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            b.faces.new((lo[i], lo[j], hi[j], hi[i]))


def tube(b, points, r, sides=6):
    rings = []
    for i, p in enumerate(points):
        d = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        u = d.cross(Vector((0, 1, 0))).normalized()
        w = d.cross(u)
        k = r * (0.7 if i in (0, len(points) - 1) else 1)
        rings.append([b.verts.new(p + (u * math.cos(2 * math.pi * s / sides) + w * math.sin(2 * math.pi * s / sides)) * k) for s in range(sides)])
    b.faces.new(rings[0][::-1])
    b.faces.new(rings[-1])
    for lo, hi in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            b.faces.new((lo[i], lo[j], hi[j], hi[i]))


HEAD, HEAD_R = Vector((0, -0.4, 26.0)), (9.7, 8.3, 7.9)
EYE_X, EYE_Z = 3.9, 25.2


def head_tree():
    b = bmesh.new()
    egg(b, HEAD, HEAD_R, 3)
    t = BVHTree.FromBMesh(b)
    b.free()
    return t


def face(part, h, tree):
    """Ojos, bocas y mejillas: iguales en todas las versiones."""
    def on(x, z, out=0.0):
        hit, n, _, _ = tree.ray_cast(Vector((x, -30, z)), Vector((0, 1, 0)))
        return hit + n * out

    def patch(b, x, z, r, out=0.0, sub=2, clamp=None):
        """Óvalo casi plano pegado a la curva de la cara; clamp=(min,max) lo corta a lo alto (−1..1)."""
        p = on(x, z, out)
        n = Vector((p.x / HEAD_R[0] ** 2, (p.y - HEAD.y) / HEAD_R[1] ** 2, (p.z - HEAD.z) / HEAD_R[2] ** 2)).normalized()
        rot = Vector((0, -1, 0)).rotation_difference(n).to_matrix()
        for v in bmesh.ops.create_icosphere(b, subdivisions=sub, radius=1)["verts"]:
            z1 = v.co.z if clamp is None else min(max(v.co.z, clamp[0]), clamp[1])
            v.co = rot @ Vector((v.co.x * r[0], v.co.y * r[1], z1 * r[2])) + p

    for s, _ in SIDES:
        h.add("mejilla", lambda b: patch(b, s * 6.1, 22.0, (1.45, 0.35, 0.9), -0.02), 0.9)
    # caras
    e = part("Ojos_Abiertos", "Cabeza")
    lids = part("Parpados", "Cabeza")
    shut, hurt, glad = part("Ojos_Cerrados", "Cabeza"), part("Ojos_Golpe", "Cabeza"), part("Ojos_Felices", "Cabeza")
    for s, _ in SIDES:
        x = s * EYE_X
        e.add("ojo", lambda b: patch(b, x, EYE_Z, (1.95, 0.6, 2.5), 0.05), 0.9)
        e.add("brillo", lambda b: patch(b, x - 0.6, EYE_Z + 1.0, (0.72, 0.25, 0.85), 0.62, 2), 0.9)
        e.add("brillo", lambda b: patch(b, x + 0.65, EYE_Z - 1.0, (0.36, 0.2, 0.4), 0.62, 1), 0.9)
        lids.add("hielo", lambda b: patch(b, x, EYE_Z, (2.25, 1.15, 2.75), 0.05, 2, clamp=(0.05, 1)), 0.6)
        shut.add("ojo", lambda b: tube(b, [on(x + 1.7 * t, EYE_Z - 0.7 - 0.95 * (1 - t * t), 0.12) for t in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 0.27), 0.8)
        hurt.add("ojo", lambda b: tube(b, [on(x + s * 1.3, EYE_Z + 1.25, 0.12), on(x, EYE_Z + 0.55, 0.14), on(x - s * 1.2, EYE_Z - 0.1, 0.16), on(x, EYE_Z - 0.75, 0.14), on(x + s * 1.3, EYE_Z - 1.45, 0.12)], 0.3), 0.8)
        glad.add("ojo", lambda b: tube(b, [on(x + 1.7 * t, EYE_Z - 0.6 + 1.25 * (1 - t * t), 0.12) for t in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 0.3), 0.8)
    part("Boca_Sonrisa", "Cabeza").add("ojo", lambda b: tube(b, [on(1.05 * t, 22.5 - 0.55 * (1 - t * t), 0.1) for t in (-1, -0.5, 0, 0.5, 1)], 0.21), 0.8)
    part("Boca_Bostezo", "Cabeza").add("ojo", lambda b: patch(b, 0, 21.9, (0.85, 0.35, 0.95), 0.02), 0.9)
    part("Boca_O", "Cabeza").add("ojo", lambda b: patch(b, 0, 22.2, (0.6, 0.35, 0.6), 0.02), 0.9)
    m = part("Boca_Feliz", "Cabeza")
    m.add("ojo", lambda b: patch(b, 0, 22.7, (1.35, 0.35, 1.35), 0.02, clamp=(-1, 0.05)), 0.9)
    m.add("mejilla", lambda b: patch(b, 0, 21.85, (0.65, 0.3, 0.38), 0.18, 1), 0.9)


def build(col, mat):
    tree = head_tree()

    parts = []

    def part(name, bone):
        parts.append(Part(name, bone))
        return parts[-1]

    # cuerpo
    t = part("Torso", "Torso")
    t.add("hielo", lambda b: egg(b, (0, 0.2, 10.6), (9.3, 7.7, 8.5), 3))
    t.add("claro", lambda b: egg(b, (0, -3.4, 7.9), (6.9, 5.7, 5.4), 3))
    t.add("hielo", lambda b: egg(b, (0, -3.2, 15.0), (7.0, 5.0, 4.6), 3))
    for base, r, length, rot in (((0, 6.0, 15.5), 1.8, 4.8, (-0.85, 0, 0)), ((0, 7.0, 10.5), 1.5, 3.6, (-1.15, 0, 0)),
                                 ((-3.6, 5.8, 13.0), 1.3, 3.2, (-0.95, -0.35, 0)), ((3.6, 5.8, 13.0), 1.3, 3.2, (-0.95, 0.35, 0))):
        t.add("cristal", lambda b: crystal(b, base, r, length, rot), 0)

    def bezel(b):
        n = 16
        rows = [[b.verts.new((r * math.cos(2 * math.pi * i / n), y, CORE.z + r * math.sin(2 * math.pi * i / n))) for i in range(n)]
                for r, y in ((3.45, -6.6), (3.45, -8.0), (3.15, -8.5), (2.7, -8.6), (2.45, -8.1), (2.4, -6.6))]
        for k in range(6):
            for i in range(n):
                b.faces.new((rows[k][i], rows[k][(i + 1) % n], rows[(k + 1) % 6][(i + 1) % n], rows[(k + 1) % 6][i]))
    t.add("aro", bezel, 0.5, solid=False)

    for s, tag in SIDES:
        leg = part("Pierna_" + tag, "Pierna_" + tag)
        leg.add("sombra", lambda b: egg(b, (s * 4.4, -0.2, 3.6), (3.5, 3.5, 3.2), 2))
        leg.add("claro", lambda b: egg(b, (s * 4.7, -1.8, 1.5), (3.7, 4.4, 2.0), 3, floor=0))
        for k in (-1, 0, 1):  # deditos
            leg.add("claro", lambda b: egg(b, (s * 4.7 + k * 2.1, -5.0 + abs(k) * 0.7, 1.25), (1.35, 1.35, 1.3), 2, floor=0, power=1))

        arm = part("Brazo_" + tag, "Brazo_" + tag)
        arm.add("hielo", lambda b: egg(b, (s * 9.6, -0.1, 12.0), (3.1, 3.2, 4.6), 3, rot=(0, -s * 0.24, 0)))
        arm.add("nieve", lambda b: egg(b, (s * 9.0, 0.2, 15.5), (3.1, 3.2, 1.8), 2, rot=(0, s * 0.35, 0)))
        arm.add("nieve", lambda b: egg(b, (s * 10.9, -1.6, 14.3), (1.2, 1.3, 1.5), 2, power=1))  # nieve que escurre
        arm.add("cristal", lambda b: crystal(b, (s * 9.0, 0.6, 16.0), 1.25, 3.4, (-0.15, s * 0.45, 0.3)), 0)
        arm.add("cristal2", lambda b: crystal(b, (s * 10.6, 0.2, 15.4), 0.9, 2.2, (0.1, s * 0.85, 0.1)), 0)

        hand = part("Mano_" + tag, "Mano_" + tag)
        hand.add("claro", lambda b: egg(b, (s * 10.8, -1.0, 6.0), (3.4, 3.4, 3.3), 3))
        for k in (-1, 0, 1):
            hand.add("claro", lambda b: egg(b, (s * 10.8 + k * 2.0, -2.5 + abs(k) * 0.4, 4.3), (1.45, 1.6, 1.7), 2, power=1))
        hand.add("claro", lambda b: egg(b, (s * 8.1, -2.7, 6.6), (1.5, 1.6, 1.8), 2, power=1))
        hand.add("nieve", lambda b: egg(b, (s * 10.6, -0.8, 8.4), (2.9, 3.0, 1.1), 2, rot=(0, -s * 0.2, 0)))  # puño de nieve

    # cabeza
    h = part("Cabeza", "Cabeza")
    h.add("claro", lambda b: egg(b, HEAD, HEAD_R, 3))
    h.add("nieve", lambda b: egg(b, (0, 0.1, 31.0), (7.6, 6.7, 3.6), 3))
    for loc, r in (((-2.9, -5.2, 30.6), (2.5, 1.8, 2.0)), ((1.2, -5.6, 30.9), (2.2, 1.6, 2.6)), ((4.6, -4.4, 30.9), (2.0, 1.8, 1.7)), ((-5.9, -2.6, 30.4), (1.9, 1.9, 1.5))):
        h.add("nieve", lambda b: egg(b, loc, r, 2))
    for s, _ in SIDES:
        h.add("cristal", lambda b: crystal(b, (s * 5.3, 0.3, 31.2), 1.9, 5.3, (0.05, s * 0.42, 0.2)), 0)
        h.add("cristal2", lambda b: crystal(b, (s * 7.0, 0.8, 30.0), 1.0, 2.7, (0.05, s * 0.8, 0)), 0)
    h.add("cristal2", lambda b: crystal(b, (0.3, 0.8, 33.6), 1.45, 3.0, (-0.1, 0.05, 0)), 0)

    face(part, h, tree)

    # núcleo y protección
    part("Nucleo", "Nucleo").add("nucleo", lambda b: egg(b, CORE, (2, 2, 2), 2, power=1), 0.35)
    for q in range(4):
        a0 = math.pi / 4 + q * math.pi / 2

        def petal(b):
            g = {}
            for side, r in enumerate((2.6, 3.0)):
                for i in range(5):
                    for j in range(4):
                        a = a0 + (math.pi / 2 - 0.12) * (i / 4 - 0.5)
                        t = math.radians(8 + 76 * j / 3)
                        g[side, i, j] = b.verts.new(CORE + Vector((r * math.cos(t) * math.cos(a), -0.86 * r * math.sin(t), r * math.cos(t) * math.sin(a))))
            for i in range(4):
                for j in range(3):
                    for side in (0, 1):
                        b.faces.new([g[side, x, y] for x, y in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])
            edge = [(i, 0) for i in range(5)] + [(4, j) for j in range(1, 4)] + [(i, 3) for i in range(3, -1, -1)] + [(0, j) for j in (2, 1)]
            for a, c in zip(edge, edge[1:] + edge[:1]):
                b.faces.new((g[(0, *a)], g[(0, *c)], g[(1, *c)], g[(1, *a)]))
        part("Proteccion_%d" % (q + 1), "Proteccion_%d" % (q + 1)).add("escudo", petal, 0.4, solid=False)
    return [p.finish(col, mat) for p in parts]


def palette_image():
    w, h = 32 * len(PALETTE), 128
    img = bpy.data.images.new("Paleta" + NAME, w, h)
    px = [0.0] * (w * h * 4)
    for y in range(h):
        f = y / (h - 1)
        row = []
        for _, lo, hi in PALETTE:
            row += [(lo[i] + (hi[i] - lo[i]) * f) / 255 for i in range(3)] + [1.0]
        for x in range(w):
            k = (y * w + x) * 4
            c = x // 32 * 4
            px[k:k + 4] = row[c:c + 4]
    img.pixels = px
    img.filepath_raw = str(MODELS / ("Paleta%s.png" % NAME))
    img.file_format = "PNG"
    img.save()
    return img


# ================================================================ esqueleto y animaciones
def joints(pose):
    """Pose del archivo → rotación (grados XYZ) y desplazamiento de cada hueso."""
    out = {}

    def put(bone, v, mirror=1):
        v = list(v) + [0] * (6 - len(v))
        out[bone] = (Euler((math.radians(v[0]), math.radians(v[1] * mirror), math.radians(v[2] * mirror))).to_quaternion(), Vector(v[3:]))
    for short, bone in (("R", "Raiz"), ("T", "Torso"), ("C", "Cabeza")):
        put(bone, pose.get(short, (0, 0, 0)))
    for short, bone in (("B", "Brazo_"), ("M", "Mano_")):
        for s, t in SIDES:
            put(bone + t, pose.get(short + t, pose.get(short, (0, 0, 0))), s)
    for bone, axis in AXES.items():
        out[bone] = (Matrix.Rotation(math.radians(pose.get("E", 0)), 3, axis).to_quaternion(), Vector())
    return out


def make_rig(col, objs):
    arm = bpy.data.armatures.new("Brumito_Rig")
    rig = bpy.data.objects.new("Brumito_Rig", arm)
    col.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (at, parent) in JOINTS.items():  # todos apuntan a +Y: sus ejes son los del mundo
        b = arm.edit_bones.new(name)
        b.head, b.tail, b.roll = at, Vector(at) + Vector((0, 1.5, 0)), 0
        if parent:
            b.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in objs:  # una pieza, un hueso: rígido, sin deformar
        g = o.vertex_groups.new(name=o["hueso"])
        g.add(range(len(o.data.vertices)), 1.0, "REPLACE")
        o.parent = rig
        o.modifiers.new("Esqueleto", "ARMATURE").object = rig
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    rig.animation_data_create()
    for name, clip in CLIPS.items():
        act = bpy.data.actions.new("Brumito_" + name)
        act.use_fake_user = True
        rig.animation_data.action = act
        for t, pose in clip["k"]:
            for bone, (q, loc) in joints(pose).items():
                pb = rig.pose.bones[bone]
                pb.rotation_quaternion, pb.location = q, loc
                pb.keyframe_insert("rotation_quaternion", frame=t * FPS)
                if bone in ("Raiz", "Torso"):
                    pb.keyframe_insert("location", frame=t * FPS)
        if "golpe" in clip:
            act.pose_markers.new("Impacto").frame = round(clip["golpe"] * FPS)
    return rig


def play(rig, name):
    act = bpy.data.actions["Brumito_" + name]
    rig.animation_data.action = act
    if rig.animation_data.action_slot is None:
        rig.animation_data.action_slot = act.slots[0]


def face_at(clip, t):
    face = clip["cara"][0][1]
    for at, f in clip["cara"]:
        if t >= at - 1e-6:
            face = f
    return face


def show_face(face):
    for n in FACE_PARTS:
        o = bpy.data.objects[n]
        o.hide_render = o.hide_viewport = n not in FACES[face]


# ================================================================ revisión
def check(rig, objs):
    scene = bpy.context.scene
    bad = []
    for o in objs:
        me = o.data
        used = {v for p in me.polygons for v in p.vertices}
        if len(used) != len(me.vertices) or any(p.area < 1e-7 for p in me.polygons):
            bad.append((o.name, len(me.vertices) - len(used), sum(p.area < 1e-7 for p in me.polygons)))
    print("REV triángulos:", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs})
    print("REV total:", sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons), "en", len(objs), "mallas; vértices sueltos o caras nulas:", bad or "ninguno")
    phases = ((5, 8, ()), (6, 7, ()), (7, 6, (3, 5)))
    body = [o for o in objs if o.name not in FACE_PARTS]
    pts = {o.name: [v.co + Vector(JOINTS[o["hueso"]][0]) for v in o.data.vertices] for o in body}
    for name, clip in CLIPS.items():
        play(rig, name)
        end = round(clip["k"][-1][0] * FPS)
        low, high, core, wide, touch, inside = 99, -99, 0, 0, set(), {}
        for f in range(0, end + 1, 2):
            scene.frame_set(f)
            hb = rig.pose.bones["Cabeza"]
            to_head = (hb.matrix @ hb.bone.matrix_local.inverted()).inverted()
            c = rig.pose.bones["Nucleo"].matrix.translation
            core = max(core, (c - CORE).length)
            for o in body:
                pb = rig.pose.bones[o["hueso"]]
                m = pb.matrix @ pb.bone.matrix_local.inverted()
                for p in pts[o.name]:
                    w = m @ p
                    low, high, wide = min(low, w.z), max(high, w.z), max(wide, w.xy.length)
                    if o.name[:4] in ("Mano", "Braz"):  # ¿la mano se mete en la cabeza? (0 = la roza, 1 = en el centro)
                        h = to_head @ w - HEAD
                        deep = 1 - math.sqrt(sum((h[i] / HEAD_R[i]) ** 2 for i in range(3)))
                        if deep > 0.05:
                            inside[o.name] = max(inside.get(o.name, 0), round(deep, 2))
                    if name in ("Cansado", "GolpeNucleo"):
                        for ph, (n, size, moving) in enumerate(phases, 1):
                            for i in range(1, n + 1):
                                a = -math.radians((n - i) * 35)
                                top, r = 13 * i / n, size / 2 + (2 if i in moving else 0)
                                if top - 1.2 <= w.z <= top + 5.5 and (w.x + math.sin(a) * 17) ** 2 + (w.y + math.cos(a) * 17) ** 2 < r * r:
                                    touch.add("%s f%d p%d" % (o.name, ph, i))
        print("REV %-12s %.2fs suelo %.2f techo %.1f radio %.1f núcleo se mueve %.2f %s" % (name, end / FPS, low, high, wide, core, touch or ""), "EN LA CABEZA %s" % inside if inside else "")


# ================================================================ exportar y volver a leer
def export(rig, objs):
    folder = MODELS / NAME.lower()
    folder.mkdir(exist_ok=True)
    common = dict(use_selection=True, apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y", path_mode="RELATIVE", mesh_smooth_type="FACE", add_leaf_bones=False)

    def select(items):
        bpy.ops.object.select_all(action="DESELECT")
        for o in items:
            o.hide_viewport = False
            o.select_set(True)
        bpy.context.view_layer.objects.active = items[0]
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion, pb.location = (1, 0, 0, 0), (0, 0, 0)
    bpy.context.view_layer.update()
    select([rig] + objs)
    bpy.ops.export_scene.fbx(filepath=str(folder / (NAME + "_Rig.fbx")), object_types={"ARMATURE", "MESH"}, use_armature_deform_only=False, bake_anim=True,
                             bake_anim_use_all_actions=True, bake_anim_use_nla_strips=False, bake_anim_simplify_factor=0.0, **common)
    # las mismas piezas sueltas, cada una con su origen en la articulación
    plain = []
    for o in objs:
        c = o.copy()
        c.data = o.data.copy()
        c.name = "Kit_" + o.name
        c.modifiers.clear()
        c.vertex_groups.clear()
        c.parent = None
        c.matrix_world = Matrix.Translation(JOINTS[o["hueso"]][0])
        bpy.context.scene.collection.objects.link(c)
        plain.append(c)
    select(plain)
    bpy.ops.export_scene.fbx(filepath=str(folder / (NAME + "_Kit.fbx")), object_types={"MESH"}, bake_anim=False, bake_space_transform=True, **common)
    for c in plain:
        bpy.data.meshes.remove(c.data)


def validate(expected):
    for name in (NAME + "_Rig", NAME + "_Kit"):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=str(MODELS / NAME.lower() / (name + ".fbx")))
        bpy.context.view_layer.update()
        ms = [o for o in bpy.data.objects if o.type == "MESH"]
        ps = [o.matrix_world @ v.co for o in ms for v in o.data.vertices]
        size = [round(max(p[i] for p in ps) - min(p[i] for p in ps), 2) for i in range(3)]
        tris = sum(len(p.vertices) - 2 for o in ms for p in o.data.polygons)
        core = next(o for o in ms if "Nucleo" in o.name)
        cc = sum((core.matrix_world @ v.co for v in core.data.vertices), Vector()) / len(core.data.vertices)
        others = [o.name for o in bpy.data.objects if o.type not in ("MESH", "ARMATURE")]
        print("FBX", name, "mallas", len(ms), "de", expected[0], "| triángulos", tris, "de", expected[1], "| tamaño", size, "| núcleo en", [round(c, 2) for c in cc], "| de más:", others or "nada")
        arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
        if arms:
            print("FBX huesos", len(arms[0].data.bones), "| clips", {a.name.split("|")[-1] if "|" in a.name else a.name: round((a.frame_range[1] - a.frame_range[0]) / bpy.context.scene.render.fps, 2) for a in bpy.data.actions})


# ================================================================ imágenes
def aux_scene(scene):
    aux = bpy.data.collections.new("Aux")
    scene.collection.children.link(aux)

    def obj(name, data):
        o = bpy.data.objects.new(name, data)
        aux.objects.link(o)
        return o

    def mat(name, rgb):
        m = bpy.data.materials.new(name)
        lin = [((c / 255 + 0.055) / 1.055) ** 2.4 for c in rgb]
        m.diffuse_color = (*lin, 1)
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lin, 1)
        return m
    me = bpy.data.meshes.new("Aux_Suelo")
    me.from_pydata([(-300, -300, 0), (300, -300, 0), (300, 300, 0), (-300, 300, 0)], [], [(0, 1, 2, 3)])
    me.materials.append(mat("Aux_Suelo", (206, 226, 242)))
    obj("Aux_Suelo", me)
    scene.world = bpy.data.worlds.new("Aux")
    scene.world.color = (0.3, 0.46, 0.68)
    cam = obj("Aux_Camara", bpy.data.cameras.new("Aux_Camara"))
    scene.camera = cam
    scene.view_settings.view_transform = "Standard"
    return aux, obj, mat, cam


def look(cam, eye, at, lens):
    cam.data.lens = lens
    cam.location = eye
    cam.rotation_euler = (Vector(at) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()


def workbench(scene, w, h):
    scene.render.engine = "BLENDER_WORKBENCH"
    sh = scene.display.shading
    sh.light, sh.studio_light, sh.show_specular_highlight = "STUDIO", "paint.sl", False
    sh.light, sh.color_type, sh.show_shadows, sh.shadow_intensity, sh.show_cavity = "STUDIO", "TEXTURE", True, 0.25, False
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.view_settings.exposure = 0.35


def sheet(rig, scene):
    """Cinco momentos de cada animación, para revisar las poses."""
    import numpy as np
    _, _, _, cam = aux_scene(scene)
    look(cam, (30, -72, 24), (0, -1, 16.5), 46)
    W, H, names = 260, 250, list(CLIPS)
    workbench(scene, W, H)
    tmp = Path(bpy.app.tempdir) / "f.png"
    for half in (0, 1):
        group = names[half * 6:half * 6 + 6]
        big = np.ones((H * len(group), W * 6, 4), dtype=np.float32)
        for r, name in enumerate(group):
            play(rig, name)
            ks = [k[0] for k in CLIPS[name]["k"]]
            ts = ks if len(ks) <= 6 else [ks[round(i * (len(ks) - 1) / 5)] for i in range(6)]
            if "golpe" in CLIPS[name] and CLIPS[name]["golpe"] not in ts:
                ts[-2] = CLIPS[name]["golpe"]
            for c, t in enumerate(ts):
                scene.frame_set(round(t * FPS))
                show_face(face_at(CLIPS[name], t))
                scene.render.filepath = str(tmp)
                bpy.ops.render.render(write_still=True)
                im = bpy.data.images.load(str(tmp), check_existing=False)
                a = np.empty(W * H * 4, dtype=np.float32)
                im.pixels.foreach_get(a)
                bpy.data.images.remove(im)
                y = H * (len(group) - 1 - r)
                big[y:y + H, c * W:(c + 1) * W] = a.reshape(H, W, 4)
        img = bpy.data.images.new("hoja", W * 6, H * len(group))
        img.pixels.foreach_set(big.ravel())
        img.filepath_raw = str(OUT / ("%s-hoja%d.png" % (TAG, half + 1)))
        img.file_format = "PNG"
        img.save()
        print("HOJA", half + 1, group)


def lights(scene, obj, samples):
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = samples
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.62, 0.76, 0.92, 1), 0.7
    for energy, rot in ((2.3, (48, 0, -32)), (0.6, (60, 0, 130))):
        l = bpy.data.lights.new("Aux_Luz", "SUN")
        l.energy, l.angle = energy, 0.35
        obj("Aux_Luz", l).rotation_euler = [math.radians(x) for x in rot]


def plan_video():
    line = [(n, r) for n, r in (("Dormido", 1), ("Despertar", 1), ("Reposo", 1), ("Golpe", 1), ("Lluvia", 1), ("Ola", 1), ("Cansarse", 1), ("Cansado", 1),
                                ("GolpeNucleo", 3), ("Recuperar", 1), ("Cansarse", 1), ("GolpeNucleo", 2), ("Sacudida", 1), ("Vencido", 1), ("Dormido", 1))]
    return [(n, i / 15) for n, rep in line for _ in range(rep) for i in range(int(CLIPS[n]["k"][-1][0] * 15))]


def frames(rig, scene):
    folder, part, parts = Path(ARGS[1]), int(ARGS[2]), int(ARGS[3])
    folder.mkdir(parents=True, exist_ok=True)
    _, obj, mat, cam = aux_scene(scene)
    look(cam, (26, -74, 23), (0, -1, 17.5), 44)
    workbench(scene, 640, 600)

    f = bpy.data.curves.new("Aux_Texto", "FONT")
    f.size, f.align_x = 0.05, "CENTER"
    f.materials.append(mat("Aux_Texto", (30, 50, 90)))
    text = obj("Aux_Texto", f)
    text.parent, text.location = cam, (0, -0.27, -1)
    titles = {"Dormido": "Dormido", "Despertar": "Despierta", "Reposo": "En guardia", "Golpe": "Ataque: puñetazo", "Lluvia": "Ataque: lluvia de hielo", "Ola": "Ataque: ola",
              "Cansarse": "Se cansa", "Cansado": "Cansado: ¡a trepar!", "GolpeNucleo": "Golpe al núcleo", "Recuperar": "Se recupera", "Sacudida": "Cambio de fase", "Vencido": "¡Vencido!"}
    plan = plan_video()
    for i, (n, t) in enumerate(plan):
        if i * parts // len(plan) != part or (folder / ("%04d.png" % i)).exists():
            continue
        play(rig, n)
        scene.frame_set(int(t * FPS), subframe=t * FPS % 1)
        show_face(face_at(CLIPS[n], t))
        f.body = titles[n]
        scene.render.filepath = str(folder / ("%04d.png" % i))
        bpy.ops.render.render(write_still=True)
    print("CUADROS", part, len(plan))


def video(*_):
    """Une los cuadros en un MP4 con el editor de video de Blender."""
    folder, plan = Path(ARGS[1]), plan_video()
    out = bpy.data.scenes.new("Montaje")
    out.render.resolution_x, out.render.resolution_y, out.render.fps = 640, 600, 15
    out.view_settings.view_transform = "Standard"
    seq = out.sequence_editor_create()
    strips = seq.strips if hasattr(seq, "strips") else seq.sequences
    s = strips.new_image("v", str(folder / "0000.png"), channel=1, frame_start=1)
    for i in range(1, len(plan)):
        s.elements.append("%04d.png" % i)
    s.frame_final_duration = len(plan)
    out.frame_start, out.frame_end = 1, len(plan)
    if hasattr(out.render.image_settings, "media_type"):
        out.render.image_settings.media_type = "VIDEO"
    out.render.image_settings.file_format = "FFMPEG"
    out.render.ffmpeg.format, out.render.ffmpeg.codec, out.render.ffmpeg.constant_rate_factor = "MPEG4", "H264", "HIGH"
    out.render.filepath = str(OUT / (NAME.lower() + "-animaciones.mp4"))
    out.render.use_file_extension = False
    bpy.ops.render.render(animation=True, scene="Montaje")
    print("VIDEO", len(plan) / 15, "s")


SHOTS = [
    ("frente", "Reposo", 0, "despierto", (24, -72, 21), (0, -1, 17.5), 50), ("atras", "Reposo", 0, "despierto", (-34, 66, 25), (0, 0, 17.5), 50),
    ("cansado", "Cansado", 0, "cansado", (22, -60, 22), (0, -2, 17), 50), ("golpe", "Golpe", 1.2, "esfuerzo", (24, -72, 21), (0, -1, 17.5), 46),
]


def photos(rig, scene):
    _, obj, mat, cam = aux_scene(scene)
    lights(scene, obj, 24)
    core = bpy.data.objects["Nucleo"]
    glow = core.data.materials[0].copy()
    n = glow.node_tree.nodes
    glow.node_tree.links.new(next(x for x in n if x.type == "TEX_IMAGE").outputs[0], n["Principled BSDF"].inputs["Emission Color"])
    n["Principled BSDF"].inputs["Emission Strength"].default_value = 0.55
    core.data.materials[0] = glow
    for name, clip, t, face, eye, at, lens in SHOTS:
        play(rig, clip)
        scene.frame_set(round(t * FPS))
        show_face(face)
        look(cam, eye, at, lens)
        scene.render.resolution_x, scene.render.resolution_y = 900, 900
        scene.render.filepath = str(OUT / ("%s-%s.png" % (TAG, name)))
        bpy.ops.render.render(write_still=True)


# ================================================================ principal
def main():
    if MODE == "armar":
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = bpy.context.scene
        scene.render.fps = FPS
        col = bpy.data.collections.new("Brumito")
        scene.collection.children.link(col)
        mat = bpy.data.materials.new("Brumito")
        nodes = mat.node_tree
        tex = nodes.nodes.new("ShaderNodeTexImage")
        tex.image = palette_image()
        bsdf = nodes.nodes["Principled BSDF"]
        nodes.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.6
        nodes.nodes.active = tex
        objs = build(col, mat)
        rig = make_rig(col, objs)
        check(rig, objs)
        play(rig, "Reposo")
        scene.frame_set(0)
        show_face("despierto")
        bpy.ops.wm.save_as_mainfile(filepath=str(MODELS / (NAME + ".blend")))
        expected = (len(objs), sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons))
        export(rig, objs)
        validate(expected)
    else:
        {"hoja": sheet, "cuadros": frames, "video": video, "fotos": photos}[MODE](bpy.data.objects["Brumito_Rig"], bpy.context.scene)


if __name__ == "__main__":
    main()
