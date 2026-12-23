"""Brumito, versión 2: gólem de hielo con núcleo facetado, placas y corona de cristal. No toca la versión 1.

Usa el esqueleto, las animaciones y las revisiones de blender-brumito-final.py; aquí solo cambia la forma. Mismos modos:
    blender.exe --background --factory-startup --python tools/blender-brumito-v2.py
    blender.exe --background --factory-startup assets/models/Brumito_v2.blend --python tools/blender-brumito-v2.py -- fotos|hoja|cuadros…|video…
"""
import importlib.util, math, random
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Euler

spec = importlib.util.spec_from_file_location("brumito", Path(__file__).resolve().parent / "blender-brumito-final.py")
B = importlib.util.module_from_spec(spec)
spec.loader.exec_module(B)
egg, crystal, tube, Part, CORE, SIDES = B.egg, B.crystal, B.tube, B.Part, B.CORE, B.SIDES
HEAD, HEAD_R = B.HEAD, B.HEAD_R

B.NAME, B.TAG = "Brumito_v2", "v2"
B.PALETTE = [
    ("hielo", (92, 152, 218), (166, 212, 246)), ("junta", (18, 50, 118), (40, 90, 172)),
    ("claro", (142, 194, 238), (208, 234, 252)), ("escarcha", (206, 230, 250), (240, 249, 255)),
    ("placa", (30, 80, 160), (76, 142, 214)), ("placa2", (58, 120, 200), (126, 186, 240)),
    ("cristal", (40, 104, 200), (128, 192, 246)), ("cristal2", (104, 170, 236), (196, 228, 253)),
    ("cavidad", (8, 20, 58), (14, 36, 90)), ("grieta", (44, 100, 178), (70, 130, 204)),
    ("ojo", (18, 22, 40), (34, 42, 72)), ("brillo", (255, 255, 255), (255, 255, 255)),
    ("mejilla", (176, 158, 238), (196, 180, 246)), ("nucleo", (0, 206, 196), (120, 255, 238)),
]
B.COL = {name: i for i, (name, _, _) in enumerate(B.PALETTE)}

# las placas protectoras giran un poco más afuera y adelante que en la versión 1: en el borde de la cavidad
HINGE_R, HINGE_Y = 3.1, -0.8
for q in range(4):
    a = math.pi / 4 + q * math.pi / 2
    B.JOINTS["Proteccion_%d" % (q + 1)] = (tuple(CORE + Vector((HINGE_R * math.cos(a), HINGE_Y, HINGE_R * math.sin(a)))), "Nucleo")

FIST = 1.2


def surface(loc, r, rot=(0, 0, 0), power=0.86):
    """Punto y dirección hacia afuera de un cuerpo hecho con egg()."""
    m, loc = Euler(rot).to_matrix(), Vector(loc)

    def at(u):
        u = Vector(u).normalized()
        p = Vector([math.copysign(abs(c) ** power, c) * k for c, k in zip(u, r)])
        n = Vector([math.copysign(abs(c / k) ** (2 / power - 1), c) / k for c, k in zip(p, r)]).normalized()
        return m @ p + loc, m @ n
    return at


def around(u, x, y):
    """Dirección cercana a u, movida x a un lado e y hacia arriba."""
    u = Vector(u).normalized()
    side = Vector((0, 0, 1)).cross(u)
    side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
    return (u + side * x + u.cross(side) * y).normalized()


def plate(at, u, w, h, thick=0.55, sides=6, turn=0.0, seed=1):
    """Placa mineral pegada a la curva: borde biselado y un pico suave descentrado."""
    rnd = random.Random(seed)
    ring = [(2 * math.pi * i / sides + turn + rnd.uniform(-0.13, 0.13), rnd.uniform(0.88, 1.08)) for i in range(sides)]

    def build(b):
        rows = []
        for k, out in ((1.0, -0.35), (0.96, thick * 0.55), (0.68, thick)):
            row = []
            for a, j in ring:
                p, n = at(around(u, w * k * j * math.cos(a), h * k * j * math.sin(a)))
                row.append(b.verts.new(p + n * out))
            rows.append(row)
        p, n = at(around(u, w * 0.12, h * 0.1))
        top = b.verts.new(p + n * thick * 1.25)
        b.faces.new(rows[0][::-1])
        for lo, hi in zip(rows, rows[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                b.faces.new((lo[i], lo[j], hi[j], hi[i]))
        for i in range(sides):
            b.faces.new((rows[2][i], rows[2][(i + 1) % sides], top))
    return build


def crack(at, u, points, width=0.2):
    """Grieta: cinta delgada en zigzag sobre la superficie."""
    def build(b):
        ps = [at(around(u, x, y)) for x, y in points]
        rows = []
        for i, (p, n) in enumerate(ps):
            d = (ps[min(i + 1, len(ps) - 1)][0] - ps[max(i - 1, 0)][0]).normalized()
            s = n.cross(d).normalized() * (width * (0.25 if i in (0, len(ps) - 1) else 1))
            rows.append((b.verts.new(p + n * 0.1 - s), b.verts.new(p + n * 0.16), b.verts.new(p + n * 0.1 + s)))
        for lo, hi in zip(rows, rows[1:]):
            for i in (0, 1):
                b.faces.new((lo[i], lo[i + 1], hi[i + 1], hi[i]))
    return build


def ring_joint(center, r, h, rot, sides=8):
    """Articulación: anillo de hielo facetado, más ancho a la mitad."""
    m = Euler(rot).to_matrix()

    def build(b):
        rows = [[b.verts.new(m @ Vector((r * k * math.cos(2 * math.pi * (i + t) / sides), r * k * math.sin(2 * math.pi * (i + t) / sides), z * h)) + Vector(center)) for i in range(sides)]
                for k, z, t in ((0.82, -1, 0), (1.0, -0.35, 0.5), (1.0, 0.35, 0), (0.82, 1, 0.5))]
        b.faces.new(rows[0][::-1])
        b.faces.new(rows[-1])
        for q, (lo, hi) in enumerate(zip(rows, rows[1:])):
            for i in range(sides):
                j = (i + 1) % sides
                if q % 2 == 0:
                    b.faces.new((lo[i], lo[j], hi[i]))
                    b.faces.new((lo[j], hi[j], hi[i]))
                else:
                    b.faces.new((lo[i], lo[j], hi[j]))
                    b.faces.new((lo[i], hi[j], hi[i]))
    return build


def cluster(part, items):
    """Grupo de cristales: (base, radio, largo, giro, color)."""
    for base, r, length, rot, color in items:
        part.add(color, lambda b: crystal(b, base, r, length, rot, 5 if r < 1 else 6), 0)


def build(col, mat):
    tree = B.head_tree()
    parts = []

    def part(name, bone):
        parts.append(Part(name, bone))
        return parts[-1]

    # ------------------------------------------------------------ torso
    t = part("Torso", "Torso")
    body = ((0, 0.2, 10.6), (9.3, 7.7, 8.5))
    belly = ((0, -3.4, 7.9), (6.9, 5.7, 5.4))
    on_body, on_belly = surface(*body), surface(*belly)
    t.add("hielo", lambda b: egg(b, *body, 3), 0.4)
    t.add("claro", lambda b: egg(b, *belly, 3), 0.4)

    chest_at = ((0, -4.1, 14.9), (7.7, 5.8, 5.0))  # llega hasta el borde del núcleo: queda incrustado
    on_chest = surface(*chest_at)

    def chest(b):
        egg(b, *chest_at, 3)
        # hueco para el núcleo: se quita el centro y el borde queda escondido bajo el marco
        r = lambda v: math.hypot(v.co.x, v.co.z - CORE.z)
        bmesh.ops.delete(b, geom=[v for v in b.verts if v.co.y < -5 and r(v) < 3.0], context="VERTS")
        for v in b.verts:
            if v.is_boundary:
                k = 3.65 / r(v)
                v.co.x, v.co.z = v.co.x * k, CORE.z + (v.co.z - CORE.z) * k
    t.add("hielo", chest, 0.4)

    def cavity(b):
        """Borde tallado de la cavidad."""
        n, rnd = 10, random.Random(4)
        jit = [rnd.uniform(0.95, 1.06) for _ in range(n)]
        rows = [[b.verts.new((k * math.cos(a), y, CORE.z + k * math.sin(a))) for a, k in ((2 * math.pi * (i + 0.5) / n, r * (jit[i] if outer else 1)) for i in range(n))]
                for r, y, outer in ((2.9, -9.1, 0), (3.15, -9.95, 0), (3.65, -9.7, 1), (3.9, -7.6, 1))]
        for lo, hi in zip(rows, rows[1:]):
            for i in range(n):
                b.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]))
    t.add("junta", cavity, 0, solid=None, facing=Vector((0, -1, 0)))
    for x, z, w, k, color, seed in ((-0.86, 0.28, 0.27, 0.4, "placa", 1), (0.84, 0.34, 0.25, 0.36, "placa2", 2), (-0.7, -0.5, 0.33, 0.27, "placa2", 3), (0.68, -0.52, 0.35, 0.28, "placa", 4)):
        t.add(color, plate(on_chest, (x, -0.8, z), w, k, 0.6, 6, seed * 0.9, seed), 0.05)  # placas sueltas alrededor

    def hollow(b):
        n = 10
        rows = [[b.verts.new((r * math.cos(2 * math.pi * (i + 0.5) / n), y, CORE.z + r * math.sin(2 * math.pi * (i + 0.5) / n))) for i in range(n)] for r, y in ((2.9, -9.1), (2.35, -7.35))]
        for i in range(n):
            b.faces.new((rows[0][i], rows[1][i], rows[1][(i + 1) % n], rows[0][(i + 1) % n]))
        b.faces.new(rows[1])
    t.add("cavidad", hollow, 0, solid=None, facing=Vector((0, -1, 0)))

    for s, _ in SIDES:
        t.add("placa", plate(on_body, (s * 0.95, -0.42, 0.12), 0.34, 0.27, 0.6, 6, 0.2, 11 + s), 0.05)
        t.add("placa2", plate(on_body, (s * 0.92, -0.45, -0.36), 0.28, 0.2, 0.5, 5, 0.5, 21 + s), 0.05)
        t.add("placa2", plate(on_body, (s * 0.8, 0.62, 0.1), 0.3, 0.26, 0.5, 6, 0.1, 31 + s), 0.05)
    t.add("placa", plate(on_body, (0, 1, 0.42), 0.42, 0.3, 0.65, 7, 0.3, 41), 0.05)
    t.add("placa2", plate(on_body, (0.12, 1, -0.3), 0.34, 0.24, 0.5, 6, 0.0, 43), 0.05)
    cluster(t, (((-0.6, 6.0, 16.0), 1.7, 4.2, (-0.8, -0.1, 0), "cristal"), ((1.7, 6.2, 15.2), 1.15, 3.0, (-0.95, 0.35, 0), "cristal2"), ((-2.7, 5.9, 14.9), 0.95, 2.5, (-0.95, -0.4, 0), "cristal2"),
                ((4.0, 6.0, 11.6), 1.2, 2.9, (-1.1, 0.4, 0), "cristal"), ((5.2, 5.3, 10.6), 0.8, 2.0, (-1.1, 0.7, 0), "cristal2"),
                ((-3.5, 6.6, 9.2), 1.25, 2.8, (-1.25, -0.3, 0), "cristal"), ((-4.8, 5.8, 8.3), 0.8, 1.9, (-1.25, -0.6, 0), "cristal2")))
    t.add("grieta", crack(on_belly, (0.5, -1, 0.0), ((-0.05, 0.32), (0.06, 0.16), (-0.04, 0.05), (0.08, -0.12), (0.03, -0.26))), 0, solid=False, facing=on_belly((0.5, -1, 0.0))[1])
    t.add("grieta", crack(on_belly, (0.5, -1, 0.0), ((0.06, 0.16), (0.2, 0.12), (0.27, 0.02)), 0.15), 0, solid=False, facing=on_belly((0.5, -1, 0.0))[1])
    t.add("grieta", crack(on_belly, (-0.62, -1, -0.3), ((-0.1, 0.1), (0.0, 0.03), (0.06, -0.1)), 0.15), 0, solid=False, facing=on_belly((-0.62, -1, -0.3))[1])

    for s, tag in SIDES:
        # -------------------------------------------------------- piernas
        leg = part("Pierna_" + tag, "Pierna_" + tag)
        foot = ((s * 4.7, -1.8, 1.5), (3.7, 4.4, 2.0))
        leg.add("junta", lambda b: egg(b, (s * 4.4, -0.2, 3.6), (3.4, 3.4, 3.2), 2), 0.15)
        leg.add("claro", lambda b: egg(b, *foot, 3, floor=0), 0.4)
        for k in (-1, 0, 1):
            leg.add("claro", lambda b: egg(b, (s * 4.7 + k * 2.1, -5.0 + abs(k) * 0.7, 1.25), (1.35, 1.35, 1.3), 2, floor=0, power=1), 0.4)
        leg.add("placa2", plate(surface(*foot), (s * 0.12, -0.45, 1), 0.42, 0.36, 0.4, 5, 0.4, 51 + s), 0.05)

        # -------------------------------------------------------- brazos
        arm = part("Brazo_" + tag, "Brazo_" + tag)
        limb = ((s * 9.6, -0.1, 12.0), (3.1, 3.2, 4.6), (0, -s * 0.24, 0))
        on_arm = surface(*limb)
        arm.add("hielo", lambda b: egg(b, limb[0], limb[1], 3, rot=limb[2]), 0.4)
        arm.add("placa", lambda b: egg(b, (s * 9.0, 0.1, 15.3), (3.35, 3.5, 2.0), 2, rot=(0, s * 0.38, 0)), 0)  # hombrera
        arm.add("placa", plate(on_arm, (s * 0.35, -1, -0.35), 0.46, 0.42, 0.5, 6, 0.3, 61 + s), 0.05)
        arm.add("placa2", plate(on_arm, (s * 1, 0.45, -0.45), 0.4, 0.34, 0.5, 5, 0.1, 71 + s), 0.05)
        arm.add("grieta", crack(on_arm, (s * 0.35, -1, 0.28), ((-0.1, 0.16), (0.02, 0.06), (-0.05, -0.04), (0.05, -0.14)), 0.15), 0, solid=False, facing=on_arm((s * 0.35, -1, 0.28))[1])
        if s < 0:  # los hombros no son iguales
            cluster(arm, (((-9.2, 0.4, 16.2), 1.35, 3.5, (-0.1, -0.4, 0.3), "cristal"), ((-10.9, 0.0, 15.7), 0.9, 2.2, (0.1, -0.8, 0), "cristal2"), ((-9.3, -1.6, 16.1), 0.75, 1.7, (0.35, -0.45, 0), "cristal2")))
        else:
            cluster(arm, (((9.6, 0.5, 16.1), 1.1, 2.5, (-0.15, 0.55, 0.3), "cristal"), ((8.4, 1.4, 16.4), 0.75, 1.8, (-0.45, 0.2, 0), "cristal2")))
        arm.add("junta", ring_joint((s * 10.7, -0.5, 8.6), 2.75, 0.95, (0.08, -s * 0.2, 0)), 0)  # muñeca

        # -------------------------------------------------------- puños, 20 % más grandes desde la muñeca
        hand = part("Mano_" + tag, "Mano_" + tag)
        wrist = Vector((s * 10.8, -0.7, 8.4))

        def big(p):
            return tuple(wrist + (Vector(p) - wrist) * FIST)
        fist = (big((s * 10.8, -1.0, 6.0)), tuple(k * FIST for k in (3.4, 3.4, 3.3)))
        hand.add("claro", lambda b: egg(b, *fist, 3), 0.4)
        for k in (-1, 0, 1):
            hand.add("claro", lambda b: egg(b, big((s * 10.8 + k * 2.0, -2.5 + abs(k) * 0.4, 4.3)), tuple(x * FIST for x in (1.45, 1.6, 1.7)), 2, power=1), 0.4)
        hand.add("claro", lambda b: egg(b, big((s * 8.1, -2.7, 6.6)), tuple(x * FIST for x in (1.5, 1.6, 1.8)), 2, power=1), 0.4)
        hand.add("placa2", plate(surface(*fist), (s * 0.45, -1, 0.5), 0.52, 0.34, 0.45, 6, 0.2, 81 + s), 0.05)

    # ------------------------------------------------------------ cabeza
    h = part("Cabeza", "Cabeza")
    on_head = surface(HEAD, HEAD_R)
    h.add("junta", lambda b: egg(b, (0, -0.2, 18.6), (5.4, 4.8, 1.6), 2), 0)  # cuello
    h.add("claro", lambda b: egg(b, HEAD, HEAD_R, 3), 0.45)
    for u, w, k, color, seed in (((-0.42, -0.5, 1), 0.34, 0.3, "placa2", 91), ((0.2, -0.56, 1), 0.36, 0.27, "placa", 92), ((0.72, -0.25, 1), 0.3, 0.32, "placa2", 93),
                                 ((-0.85, 0.25, 1), 0.34, 0.32, "placa", 94), ((0.3, 0.65, 1), 0.44, 0.36, "placa2", 95), ((-0.4, 0.75, 0.75), 0.34, 0.3, "placa", 96)):
        h.add(color, plate(on_head, u, w, k, 0.5, 6, seed * 0.7, seed), 0.05)
    # corona natural: sube hacia un lado, puntas romas
    cluster(h, (((-1.9, -0.6, 32.4), 1.95, 5.5, (0.04, -0.16, 0.2), "cristal"), ((1.1, -0.9, 32.4), 1.6, 4.9, (0.08, 0.2, 0.5), "cristal2"), ((-4.5, -0.5, 31.2), 1.5, 4.6, (0.05, -0.42, 0.1), "cristal2"),
                ((3.8, -0.6, 31.6), 1.4, 4.1, (0.05, 0.42, 0.3), "cristal"), ((5.8, 0.0, 30.4), 1.05, 2.8, (0.0, 0.7, 0), "cristal2"), ((-0.5, -2.7, 32.6), 0.95, 2.0, (0.42, 0.0, 0), "cristal2"),
                ((-6.4, 0.2, 29.9), 1.0, 2.5, (0.0, -0.8, 0), "cristal"), ((-1.0, 2.6, 32.6), 1.15, 2.7, (-0.45, -0.1, 0), "cristal")))
    h.add("escarcha", lambda b: egg(b, (-0.5, -0.4, 33.0), (4.6, 2.6, 1.0), 2), 0.1)
    h.add("grieta", crack(on_head, (0.95, -0.62, 0.42), ((-0.12, 0.2), (-0.02, 0.1), (-0.07, 0.0), (0.04, -0.1)), 0.17), 0, solid=False, facing=on_head((0.95, -0.62, 0.42))[1])
    h.add("grieta", crack(on_head, (0.95, -0.62, 0.42), ((-0.02, 0.1), (0.1, 0.07), (0.15, 0.0)), 0.13), 0, solid=False, facing=on_head((0.95, -0.62, 0.42))[1])
    B.face(part, h, tree)

    # ------------------------------------------------------------ núcleo: cristal tallado, dentro del pecho
    def gem(b):
        rows = [[b.verts.new(Vector((r * math.cos(math.pi * (i + 0.5) / 3), 0.85 * r * math.sin(math.pi * (i + 0.5) / 3), z)) + CORE + Vector((0, 0.45, 0))) for i in range(6)]
                for r, z in ((0.65, -2.45), (1.85, -1.0), (1.85, 1.0), (0.65, 2.45))]
        b.faces.new(rows[0][::-1])
        b.faces.new(rows[-1])
        for lo, hi in zip(rows, rows[1:]):
            for i in range(6):
                b.faces.new((lo[i], lo[(i + 1) % 6], hi[(i + 1) % 6], hi[i]))
    part("Nucleo", "Nucleo").add("nucleo", gem, 0)

    for q in range(4):
        a0 = math.pi / 4 + q * math.pi / 2

        def shard(b):
            """Placa de hielo gruesa con un filo al centro; cerradas dejan ver un destello del núcleo."""
            g = {}
            for side, (r, d) in enumerate(((HINGE_R - 0.4, 1.2), (HINGE_R, 1.6))):
                for i in range(3):
                    for j in range(3):
                        ang = a0 + (math.pi / 2 - 0.05) * (i / 2 - 0.5) * (1 - 0.06 * j)
                        lift = 0.3 if side and i == 1 and j else 0
                        th = math.radians(4 + 26 * j)
                        k = (r + lift * 0.5) * math.cos(th)
                        g[side, i, j] = b.verts.new(CORE + Vector((k * math.cos(ang), HINGE_Y - d * math.sin(th) - lift, k * math.sin(ang))))
            for i in range(2):
                for j in range(2):
                    for side in (0, 1):
                        b.faces.new([g[side, x, y] for x, y in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])
            edge = [(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (1, 2), (0, 2), (0, 1)]
            for a, c in zip(edge, edge[1:] + edge[:1]):
                b.faces.new((g[(0, *a)], g[(0, *c)], g[(1, *c)], g[(1, *a)]))
        part("Proteccion_%d" % (q + 1), "Proteccion_%d" % (q + 1)).add("placa2", shard, 0, solid=False)
    return [p.finish(col, mat) for p in parts]


B.build = build
for _, pose in B.CLIPS["Vencido"]["k"]:  # puño más grande: saluda un poco más lejos de la mejilla
    if pose.get("BD", (0,))[0] == -150:
        pose["BD"] = [-150, pose["BD"][1] + 7, 0]
FRONT, AT = (0, -76, 19), (0, 0, 18.5)
B.SHOTS = [
    ("frente", "Reposo", 0, "despierto", FRONT, AT, 50), ("lado", "Reposo", 0, "despierto", (-76, 0, 19), AT, 50),
    ("atras", "Reposo", 0, "despierto", (0, 76, 19), AT, 50), ("tres-cuartos", "Reposo", 0, "despierto", (-42, -62, 23), AT, 50),
    ("cansado", "Cansado", 0, "cansado", (22, -66, 22), AT, 50), ("nucleo", "Cansado", 0, "cansado", (7, -40, 20), (0, -8, 16.5), 70),
]

if __name__ == "__main__":
    B.main()
