"""Sala de hielo de Brumito, versión 2: caverna glaciar oscura (ajustes pedidos el 2026-12-22). La versión 1 queda intacta.

    blender.exe --background --factory-startup assets/models/Brumito_v2.blend --python tools/blender-sala-brumito-v2.py [-- toma…]

Sin tomas: arma el kit, guarda SalaBrumito_v2.blend y su paleta, exporta sala_brumito_v2/SalaBrumito_v2_Kit.fbx y lo revisa.
Con tomas (llegada ataque trepar premio arena): guarda assets/capturas/brumito/sala-v2-*.png.
No toca a Brumito ni el anillo de su base. Donde camina el jugador (menos de 7 studs de alto) nada entra a menos de 38 del
centro; el relieve del suelo va hacia abajo. Studs; repisa -Y, balcón +Y; origen de cada pieza: el centro del suelo.
"""
import math, random, sys
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix

here = Path(__file__).resolve().parent
F = {"__file__": str(here / "blender-sala-brumito-final.py"), "__name__": "v1"}
exec(compile((here / "blender-sala-brumito-final.py").read_text(encoding="utf8").rsplit("\nmain()", 1)[0], "v1", "exec"), F)
B, P, ARGV, prism, icicle, polar, box, slab = (F[k] for k in ("B", "P", "ARGV", "prism", "icicle", "polar", "box", "slab"))
R, WALL, SIDE, LEDGE = 40, 40, 24, 24
UP = Vector((0, 0, 1))

# color: abajo de la forma, arriba de la forma
B.PALETTE = [
    ("roca", (58, 88, 138), (18, 32, 66)), ("roca2", (42, 66, 112), (24, 42, 82)), ("hielo", (30, 56, 106), (86, 132, 188)), ("hielo2", (40, 72, 126), (112, 158, 208)),
    ("nieve", (186, 208, 230), (236, 245, 253)), ("zafiro", (18, 44, 110), (62, 112, 196)), ("claro", (100, 150, 200), (190, 222, 246)), ("turquesa", (0, 200, 190), (110, 250, 236)),
    ("placa", (16, 30, 62), (100, 142, 186)), ("placa2", (16, 30, 62), (84, 124, 170)), ("borde", (12, 22, 48), (48, 74, 118)), ("escarcha", (70, 104, 148), (204, 224, 242)),
    ("arco", (52, 86, 142), (138, 184, 226)), ("oscuro", (14, 22, 44), (34, 52, 90)), ("movil", (84, 78, 196), (150, 146, 246)), ("racimo", (64, 122, 194), (176, 224, 250)),
]
B.COL = {name: i for i, (name, _, _) in enumerate(B.PALETTE)}


def noise(*key):
    return random.Random(repr(key)).uniform(-1, 1)


def edge(a):
    """0 junto a los huecos de la repisa y del balcón, 1 a partir de 16 grados: ahí la pared puede cerrarse hacia adentro."""
    d = min(abs((a - g + 180) % 360 - 180) for g in (0, 180))
    return max(0.0, min(1.0, (d - 18) / 16))


# ------------------------------------------------------------------------------------------------ roca
def sheet(part, rows, colors, facing, seed):
    """Superficie de caras planas a partir de filas de puntos; reparte las caras entre dos tonos."""
    faces = []
    for i in range(len(rows) - 1):
        for j in range(len(rows[i]) - 1):
            q = rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]
            faces += [(q[0], q[1], q[2]), (q[0], q[2], q[3])] if noise(seed, i, j) > 0 else [(q[0], q[1], q[3]), (q[1], q[2], q[3])]
    for k, color in enumerate(colors):
        def build(b):
            seen = {}
            for n, f in enumerate(faces):
                if (noise(seed, "tono", n) > 0.15) == bool(k):
                    b.faces.new([seen.setdefault(tuple(p), None) or seen.__setitem__(tuple(p), b.verts.new(p)) or seen[tuple(p)] for p in f])
        # cada trozo suelto se orienta por su cuenta: se corrige cara por cara
        part.add(color, build, 0, None)
        bm = part.shapes[-1][0]
        for f in bm.faces:
            if f.normal.dot(facing(f.calc_center_median())) < 0:
                f.normal_flip()


LEVELS = (-0.6, 7, 14, 22, 31, 41)


def cliff(part, a0, a1):
    rows = []
    for j, z in enumerate(LEVELS):
        row = []
        for a in range(a0, a1 + 1, 6):
            low = j < 2
            r = 39.5 + 0.35 * noise("r", a, j) if low else 39.4 - edge(a) * ((0, 0, 0.1, 1.0, 3.2, 6.0)[j] + (0, 0, 0.5, 0.9, 1.3, 1)[j] * noise("r", a, j))
            da = 1.5 * noise("a", a, j) * edge(a)
            row.append(polar(a + da, r, z + (0 if j in (0, 5) else 2.6 * noise("z", a, j))))
        rows.append(row)
    sheet(part, rows, ("roca", "roca2"), lambda c: Vector((-c.x, -c.y, 0)), ("pared", a0))


def dome(part, a0, a1):
    rows = []
    for j, (r, drop) in enumerate(((15, -0.5), (22, 0.9), (29, 2.4), (35, 4.6), (41, 7.5))):
        rows.append([polar(a + 2 * noise("da", a, j) * edge(a), r + (1.6 * noise("dr", a, j) if j else 0), WALL + 0.4 - edge(a) * (drop + (0.9 * noise("dz", a, j) if j else 0))) for a in range(a0, a1 + 1, 12)])
    sheet(part, rows, ("roca2", "roca"), lambda c: -UP, ("techo", a0))


def spike(b, at, r, length, seed, sides=6):
    """Estalactita facetada: anillo ancho, cintura y punta un poco corrida."""
    at = Vector(at)
    rings = []
    for k, z in ((1, 0.6), (0.72, -length * 0.28), (0.36, -length * 0.66)):
        rings.append([b.verts.new(at + Vector((math.cos(t) * r * k * (1 + 0.18 * noise(seed, i, k)), math.sin(t) * r * k * (1 + 0.18 * noise(seed, i, k, 1)), z)))
                      for i in range(sides) for t in (2 * math.pi * i / sides,)])
    tip = b.verts.new(at + Vector((0.25 * r * noise(seed, "x"), 0.25 * r * noise(seed, "y"), -length)))
    b.faces.new(rings[0])
    for lo, hi in zip(rings, rings[1:]):
        for i in range(sides):
            b.faces.new((lo[i], lo[(i + 1) % sides], hi[(i + 1) % sides], hi[i]))
    for i in range(sides):
        b.faces.new((rings[-1][i], rings[-1][(i + 1) % sides], tip))


# ------------------------------------------------------------------------------------------------ suelo
def plate(b, a0, a1, r0, r1, gap, k0, k1, seed, wave0=0.0, wave1=0.0, top=0.0):
    """Placa del suelo entre dos grietas radiales: cara de arriba en z = top y costado inclinado hasta el fondo del surco."""
    def crack(a, k, r):
        return a + (2.6 * math.sin(r * 0.42 + k * 2.1) + 1.5 * math.sin(r * 0.95 + k * 1.3)) * min(1, (r - 11) / 8)
    steps = max(2, round((a1 - a0) / 11))
    pts = []
    for i in range(steps + 1):
        pts.append((i / steps, r0 + (wave0 * noise(seed, "in", i) if 0 < i < steps else 0)))
    mids = [r0 + (r1 - r0) * t for t in ((0.33, 0.67) if r1 - r0 > 8 else (0.5,))]
    pts += [(1, r) for r in mids]
    for i in range(steps, -1, -1):
        pts.append((i / steps, r1 + wave1 * noise(seed, "out", i)))
    pts += [(0, r) for r in reversed(mids)]

    def ring(inset, z):
        out = []
        for t, r in pts:
            r = max(r0 + inset, min(r1 + abs(wave1) - inset, r + (inset if r <= r0 + abs(wave0) and r1 - r > r - r0 else -inset if r > (r0 + r1) / 2 and (t, r) not in [(0, m) for m in mids] + [(1, m) for m in mids] else 0)))
            lo, hi = crack(a0, k0, r) + math.degrees(inset / r), crack(a1, k1, r) - math.degrees(inset / r)
            out.append(b.verts.new(polar(lo + (hi - lo) * t, r, z)))
        return out
    upper, lower = ring(gap / 2 + 0.3, top), ring(gap / 2, -0.75)
    n = len(pts)
    cap = b.faces.new(upper)
    for i in range(n):
        b.faces.new((upper[i], upper[(i + 1) % n], lower[(i + 1) % n], lower[i]))
    bmesh.ops.triangulate(b, faces=[cap])


CRACKS = [0, 31, 68, 97, 137, 166, 201, 236, 262, 301, 331]
SPLIT = (23, 27.5, 20.5, 25, 29, 22, 26.5, 21, 28, 24, 30)


def arena(part):
    """Plataforma circular de hielo: disco central, aro de escarcha, placas con grietas radiales y borde quebrado más oscuro."""
    part.add("placa2", lambda b: prism(b, (0, 0), 11.95, -0.75, 0, 24, 0, 0.99, 0, 0.2), 0, None)
    n = len(CRACKS)
    for k in range(n):
        a0, a1 = CRACKS[k], CRACKS[(k + 1) % n] + (360 if k == n - 1 else 0)
        s = SPLIT[k]
        part.add("escarcha", lambda b: plate(b, a0, a1, 11.8, 14.6, 0.3, k, k + 1 if k < n - 1 else 0, ("e", k), 0, 0.9, 0.02), 0, None)
        part.add("placa" if k % 2 else "placa2", lambda b: plate(b, a0, a1, 15.6, s, 0.7, k, k + 1 if k < n - 1 else 0, ("m", k), 0.5, 0.8), 0, None)
        part.add("placa2" if k % 2 else "placa", lambda b: plate(b, a0, a1, s + 1.0, 34.6, 0.7, k, k + 1 if k < n - 1 else 0, ("n", k), 0.6, 1.1), 0, None)
        part.add("borde", lambda b: plate(b, a0 + 9, a1 + 9, 36.6, 41.5, 0.8, k + 20, k + 21 if k < n - 1 else 20, ("b", k), 0.9, 0), 0, None)
    for bm, *_ in part.shapes:
        for f in bm.faces:
            out = f.normal
            if out.z < 0:
                f.normal_flip()


# ------------------------------------------------------------------------------------------------ piezas
# por cuarto de sala: columnas de hielo (grado, ancho, alto, cuánto sale arriba, nieve), rocas al pie y racimos en la pared
ICE = {
    1: ((26, 2.6, 27, 1.4, 1), (31.5, 3.6, 13, 0, 1), (52, 2.4, 7, 0, 0), (57, 4.4, 31, 2.2, 1), (63.5, 2.8, 19, 1, 1), (84, 3.4, 10, 0, 1)),
    2: ((97, 4.2, 24, 1.8, 1), (102.5, 2.2, 34, 1.2, 0), (118, 3.0, 9, 0, 1), (125, 3.6, 20, 1.6, 1), (153, 2.8, 12, 0, 1)),
    3: ((207, 2.6, 8, 0, 1), (233, 3.4, 26, 1.8, 1), (238.5, 2.4, 10, 0, 1), (256, 3.2, 14, 0, 1), (262, 4.2, 29, 2.2, 1)),
    4: ((276, 2.4, 11, 0, 1), (293, 3.8, 34, 2, 1), (299.5, 3.0, 22, 1.2, 1), (305, 2.2, 9, 0, 0), (328, 4.0, 17, 1.4, 1), (333.5, 2.6, 30, 1.2, 1)),
}
SPIKES = {  # grado, distancia al centro, radio, largo
    1: ((40, 34, 2.4, 9), (41, 35, 1.6, 7), (62, 30, 3.2, 9), (76, 34, 2.4, 15)),
    2: ((104, 32, 3.4, 11), (112, 35, 1.8, 16), (131, 29, 2.6, 8)),
    3: ((226, 29, 3.0, 13), (238, 34, 1.7, 8), (259, 33, 3.4, 10)),
    4: ((281, 31, 2.4, 8), (289, 35, 2.0, 14), (311, 30, 3.3, 11), (320, 34, 2.0, 10)),
}
CLUSTERS = {1: ((42, 15), (72, 20)), 2: ((108, 15), (122, 23)), 3: ((240, 21), (249, 12)), 4: ((284, 18), (316, 13))}


def wall_cluster(b, a, z, seed):
    """Cristales que salen de la pared hacia adentro y arriba."""
    out = polar(a, 1).normalized()
    side = Vector((-out.y, out.x, 0))
    base = out * (R - 0.4 - edge(a) * max(0, z - 10) * 0.12) + UP * z
    for i, (s, up, length, r) in enumerate(((0, 1.0, 10.5, 1.7), (0.42, 0.8, 7.5, 1.3), (-0.38, 1.25, 8.2, 1.25), (0.75, 0.55, 4.6, 0.95), (-0.75, 0.75, 5.2, 1.0))):
        d = (-out + side * s + UP * up).normalized()
        q = UP.rotation_difference(d).to_matrix()
        at = base + side * s * 3.2 + UP * (up - 1) * 1.5
        rings = [[b.verts.new(at + q @ Vector((r * k * math.cos(t), r * k * math.sin(t), length * h))) for t in (2 * math.pi * j / 6 for j in range(6))] for k, h in ((0.8, 0), (1, 0.62), (0.3, 1))]
        b.faces.new(rings[0][::-1])
        b.faces.new(rings[-1])
        for lo, hi in zip(rings, rings[1:]):
            for j in range(6):
                b.faces.new((lo[j], lo[(j + 1) % 6], hi[(j + 1) % 6], hi[j]))


# medio arco, pegado a la curva de la pared: grados desde el centro del balcón, altura, grosor
ARCH = ((41, -0.6, 6.4), (42.6, 7.5, 6.0), (42.2, 15.5, 5.8), (38.8, 22.6, 5.6), (32.6, 28.2, 5.4), (23.6, 32.4, 5.2), (13.4, 35.2, 5.0), (4.4, 36.4, 5.0))


def arch_block(b, p, q, x, seed, snow=False):
    """Un bloque del arco entre dos puntos de la curva: abajo asoma 1.5 studs de la pared, arriba hasta 5. snow: su nieve."""
    d = Vector((math.radians(q[0] - p[0]) * R, q[1] - p[1])).normalized()
    n = Vector((d.y, -d.x))
    vs = []
    for (a, z, t), end in ((p, 0.5 if snow else 0.05), (q, -0.5 if snow else -0.05)):
        front = 38.5 - max(0, min(1, (z - 8) / 14)) * 3.0 + (0.3 if snow else 0)
        for r, k in ((front, 0.72), (front + 1.3, 1.0), (R + 1.5, 1.0)):
            for s in (-1, 1):
                off = (t / 2 + (0.9 * k if s > 0 else -1.2)) if snow else s * t / 2 * k
                along = Vector((math.radians(a) * R, z)) + d * end - n * off * (1 if n.y < 0 or (n.y == 0 and n.x < 0) else -1)
                rr = r + (0.45 * noise(seed, a, r, s) if z > 8 and r < R else 0)
                up = along.y + (0.5 * noise(seed, a, k, s) if z > 0 else 0)
                g = along.x / R
                vs.append(b.verts.new((x * math.sin(g) * rr, math.cos(g) * rr, up)))
    bmesh.ops.convex_hull(b, input=vs)
    for v in [v for v in b.verts if not v.link_faces]:
        b.verts.remove(v)


def pieces():
    out = []

    def part(name):
        out.append(B.Part(name, "Sala"))
        return out[-1]

    arena(part("Arena"))
    # el anillo de la base de Brumito, igual al de la versión 1
    v1 = [p for p in F["pieces"]() if p.name == "Anillo"][0]
    ring = v1.shapes[0][0]
    out.append(v1)

    for q, a0 in ((1, 18), (2, 90), (3, 198), (4, 270)):
        w = part("Pared_%d" % q)
        cliff(w, a0, a0 + 72)
        for a, wide, high, bulge, snow in ICE[q]:
            w.add("hielo2" if noise(q, a) > 0 else "hielo", lambda b: slab(b, a, wide, high, bulge), 0.15)
            if snow:
                w.add("nieve", lambda b: slab(b, a, wide, high, bulge, cap=True), 0.3)
        for i in range(5):  # derrumbe al pie de la pared
            a = a0 + 8 + i * 14 + 4 * noise(q, "pie", i)
            c, big = polar(a, R + 0.3), 2.2 + 0.8 * noise(q, "roca", i)
            w.add("nieve" if i % 2 else "roca2", lambda b: B.egg(b, (c.x, c.y, -0.4), (big * 1.9, 1.9, big), 1, (0, 0, math.radians(a)), 0.0), 0.1 if i % 2 == 0 else 0.4)

        t = part("Techo_%d" % q)
        dome(t, a0, a0 + 72)
        for i, (a, r, wide, length) in enumerate(SPIKES[q]):
            t.add("roca2" if i % 2 else "roca", lambda b: spike(b, polar(a, r, WALL - 1.5 - edge(a) * 1.5), wide, length, (q, i)), 0, None)
            for s in (-1, 1):
                if noise(q, i, s) > -0.45:
                    t.add("claro", lambda b: spike(b, polar(a + s * (wide * 2.6), r + 1.5 * noise(q, i, s, 1), WALL - 1.5 - edge(a) * 1.2), 0.75, length * (0.55 + 0.2 * noise(q, i, s, 2)), (q, i, s), 5), 0, None)
        r = part("Racimos_%d" % q)  # translúcidos
        for i, (a, z) in enumerate(CLUSTERS[q]):
            r.add("racimo", lambda b: wall_cluster(b, a, z, (q, i)), 0, None)

    # arco glaciar detrás del jefe
    m = part("Arco")
    for x in (-1, 1):
        for i, (p, n) in enumerate(zip(ARCH, ARCH[1:])):
            m.add("arco" if i % 2 else "hielo2", lambda b: arch_block(b, p, n, x, i), 0)
        # cristales de zafiro en las esquinas del hueco y al pie del arco
        for px, py, r, high in ((13.3, 37.4, 2.0, 25), (16.6, 36.4, 1.4, 12), (30.2, 26.0, 1.7, 14)):
            m.add("zafiro", lambda b: B.crystal(b, (x * px, py, -0.6), r, high, (0, x * (0.05 if px > 14 else 0), px)), 0)
        m.add("claro", lambda b: B.crystal(b, (x * 28.3, 27.6, -0.6), 1.0, 7, (0, -x * 0.1, 1)), 0)
        for i in (3, 5):  # nieve sobre los hombros del arco
            m.add("nieve", lambda b: arch_block(b, ARCH[i], ARCH[i + 1], x, ("nieve", i), True), 0.2)
    m.add("borde", lambda b: box(b, (-12, 39.7, -0.75), (12, 40.4, -0.02)), 0)  # canto del balcón, visto desde el surco
    m.add("arco", lambda b: arch_block(b, (4.4, 36.4, 6.6), (-4.4, 36.4, 6.6), 1, "clave"), 0)
    for x, h, r in ((0, 6.2, 1.7), (-2.6, 4.4, 1.2), (2.5, 4.8, 1.2)):  # clave: cristales que cuelgan
        m.add("zafiro", lambda b: spike(b, (x, 37.0, 33.8), r, h, ("clave", x)), 0, None)

    # marco de la repisa
    f = part("Marco")
    for x in (-1, 1):
        for dx, dy, r, length, name in ((1.5, -3.4, 2.2, 32, "zafiro"), (4.4, -3.9, 1.5, 15, "hielo2"), (2.8, -5.0, 0.9, 6, "claro")):
            f.add(name, lambda b: B.crystal(b, (x * (SIDE / 2 + dx), -(R + dy), -1), r, length, (0, -x * 0.04, x * dx)), 0)

    l = part("Repisa")
    l.add("nieve", lambda b: box(b, (-SIDE / 2, -(R + SIDE), LEDGE - 0.7), (SIDE / 2, -R + 0.5, LEDGE + 0.04)), 0)
    for i in range(9):
        l.add("claro", lambda b: spike(b, (-11 + i * 2.75, -R - 0.1, LEDGE - 0.9), 0.95, 2.4 + (i * 5 % 4) * 1.4, ("repisa", i), 5), 0, None)
    for i, (x, r, high) in enumerate(((-10.2, 2.6, 17), (-6.2, 2.1, 9), (-2.4, 2.9, 20), (2.2, 2.2, 12), (6.0, 2.7, 18), (10.4, 2.3, 10))):
        l.add("hielo2" if i % 2 else "hielo", lambda b: prism(b, (x, -(R + 2.0)), r, -0.5, high, 6, 0.3 * i, 0.8, 0.6), 0.1)

    # roca de los costados y del fondo de la repisa y del balcón: origen en el centro del tramo, mira a +X
    for name, half in (("Lateral", 14), ("Fondo", 12)):
        s = part(name)
        rows = [[Vector(((0.15 + 0.35 * (1 + noise(name, y, j)) + (0.7 if j in (2, 4) else 0)) if abs(y) < half else 0.05, y + (0.9 * noise(name, y, j, 1) if abs(y) < half else 0), z + (0 if j in (0, 5) else 2 * noise(name, y, j, 2))))
                 for y in range(-half, half + 1, 4)] for j, z in enumerate((-0.5, 7, 15, 25, 31, 40.2))]
        sheet(s, rows, ("roca", "roca2"), lambda c: Vector((1, 0, 0)), name)

    # témpanos: nieve al centro, anillo de hielo oscuro y borde de color; cuerpo oscuro. Radio 1, cara de arriba en 0
    for name, rim in (("Fija", "claro"), ("Movil", "movil"), ("Final", "turquesa")):
        t = part("Plataforma_" + name)
        t.add("nieve", lambda b: prism(b, (0, 0), 0.66, -0.1, 0.0, 12, 0, 0.98, 0, 0.012), 0, None)
        t.add("oscuro", lambda b: prism(b, (0, 0), 0.8, -0.2, -0.014, 12, 0, 1.0, 0, 0.01), 0, None)
        t.add(rim, lambda b: prism(b, (0, 0), 1.0, -0.2, -0.028, 12, 0, 0.95, 0, 0.05), 0, None)
        t.add("oscuro", lambda b: prism(b, (0, 0), 0.95, -0.42, -0.19, 12, 0, 1.0, 0, 0.02), 0, None)
        t.add("oscuro", lambda b: [icicle(b, Vector((0.45 * math.cos(i * 2.1), 0.45 * math.sin(i * 2.1), -0.41)), 0.42, 0.45 + 0.2 * i) for i in range(3)], 0, None)
    return out


def places():
    """(pieza, giro, lugar): el mismo que usará server/BossRoom."""
    out = [(n, 0, (0, 0, 0)) for n in ("Arena", "Anillo", "Arco", "Marco", "Repisa")]
    for q in (1, 2, 3, 4):
        out += [("%s_%d" % (n, q), 0, (0, 0, 0)) for n in ("Pared", "Techo", "Racimos")]
    for s in (-1, 1):
        out += [("Lateral", 0, (-12, s * 50, 0)), ("Lateral", 180, (12, s * 50, 0)), ("Fondo", -90 * s, (0, s * 64, 0))]
    return out


# ------------------------------------------------------------------------------------------------ salida
def kit():
    col = bpy.data.collections.new("KitSala_v2")
    bpy.context.scene.collection.children.link(col)
    old = B.palette_image
    B.NAME, name = "SalaBrumito_v2", B.NAME
    mat = bpy.data.materials.new("SalaBrumito_v2")
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = old()
    B.NAME = name
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    mat.node_tree.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.65
    mat.use_backface_culling = True  # Roblox no dibuja el reverso: así las vistas muestran lo mismo que el juego
    objs = [p.finish(col, mat) for p in pieces()]
    total = 0
    for o in objs:
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        total += n
        small = sum(p.area < 1e-5 for p in o.data.polygons)
        low = min((math.hypot(v.co.x, v.co.y) for v in o.data.vertices if 0.2 < v.co.z < 7.5), default=99)
        extra = " | radio libre abajo %.2f" % low if o.name.startswith(("Pared", "Marco", "Arco", "Racimos")) else ""
        if o.name.startswith("Techo"):
            extra = " | punto más bajo %.1f" % min(v.co.z for v in o.data.vertices)
        print("PIEZA", o.name, n, "tri", [round(x, 2) for x in o.dimensions], extra, "| caras nulas %d" % small if small else "")
    print("KIT", len(objs), "piezas", total, "triángulos |", "en la sala", sum(sum(len(p.vertices) - 2 for p in bpy.data.objects[n].data.polygons) for n, _, _ in places()))
    return objs, total


def main():
    scene = bpy.context.scene
    objs, total = kit()
    if not ARGV:
        keep = set(objs)
        for o in list(bpy.data.objects):
            if o not in keep:
                bpy.data.objects.remove(o)
        for c in list(bpy.data.collections):
            if c.name != "KitSala_v2":
                bpy.data.collections.remove(c)
        bpy.ops.outliner.orphans_purge(do_recursive=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(B.MODELS / "SalaBrumito_v2.blend"), copy=True)
        folder = B.MODELS / "sala_brumito_v2"
        folder.mkdir(exist_ok=True)
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.name = "Kit_" + o.name
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        path, n = folder / "SalaBrumito_v2_Kit.fbx", len(objs)
        bpy.ops.export_scene.fbx(filepath=str(path), use_selection=True, object_types={"MESH"}, bake_anim=False, bake_space_transform=True, apply_scale_options="FBX_SCALE_ALL",
                                 axis_forward="-Z", axis_up="Y", path_mode="RELATIVE", mesh_smooth_type="FACE")
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=str(path))
        ms = [o for o in bpy.data.objects if o.type == "MESH"]
        print("FBX mallas", len(ms), "de", n, "| triángulos", sum(len(p.vertices) - 2 for o in ms for p in o.data.polygons), "de", total)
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
        if name.startswith("Racimos"):
            c.data.materials[0] = glass
        return c
    glass = objs[0].data.materials[0].copy()
    glass.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.7
    glass.surface_render_method = "BLENDED"
    for name, turn, at in places():
        put(name, turn, at)
    P["COLORS"].update(suelo=(12, 24, 54), pared3=(30, 50, 92), techo=(18, 30, 62), sombra=(8, 14, 28))
    add = P["add"]
    base = bpy.data.collections.new("Base")
    scene.collection.children.link(base)
    add(base, "Suelo", "suelo", lambda b: P["disc"](b, Vector((0, 0, -0.6)), R + 5, 3, 40))
    add(base, "Techo", "techo", lambda b: box(b, (-46, -R, WALL), (46, R + SIDE + 2, WALL + 2)), shadow=False)
    for s, top in ((-1, LEDGE - 0.1), (1, 0)):
        ys = sorted((s * R, s * (R + SIDE)))
        add(base, "Bloque", "pared3" if s < 0 else "nieve", lambda b: box(b, (-12, ys[0], -4), (12, ys[1], top)))
        for x in (-13, 13):
            add(base, "Lado", "pared3", lambda b: box(b, (x - 1, ys[0] - (4 if s > 0 else 0), 0), (x + 1, ys[1] + (4 if s < 0 else 0), WALL)), shadow=False)
    steps = []
    for i in range(1, 8):
        at = polar(-(7 - i) * 35, 17, 13 * i / 7)
        steps.append(put("Plataforma_" + ("Final" if i == 7 else "Movil" if i in (3, 5) else "Fija"), i * 25, tuple(at), 3))
        steps.append(add(base, "Sombra", "sombra", lambda b: P["disc"](b, Vector((at.x, at.y, 0.06)), 3, 0.04, 24), alpha=0.6))
    marks = bpy.data.collections.new("Marcas")
    scene.collection.children.link(marks)
    P["marks"](marks)
    ref = bpy.data.collections.new("Referencia")
    scene.collection.children.link(ref)
    P["minero"](ref, (0, 0, 0))
    _, obj, _, cam = B.aux_scene(scene)
    bpy.data.objects["Aux_Suelo"].hide_render = True
    B.lights(scene, obj, 10)
    for o in bpy.data.objects:
        if o.type == "LIGHT":
            o.data.energy *= 0.8
            o.data.color = (0.8, 0.9, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.35

    def lamp(at, energy, color, size):
        l = bpy.data.lights.new("Sala_Luz", "POINT")
        l.energy, l.color, l.shadow_soft_size = energy, color, size
        obj("Sala_Luz", l).location = at
    lamp((0, -22, 20), 5000, (0.75, 0.95, 1), 4)   # acento sobre el jefe y su núcleo
    lamp((0, 24, 22), 4500, (0.6, 0.8, 1), 4)      # contraluz del arco
    lamp((0, 52, 14), 3500, (0.6, 0.85, 1), 3)     # balcón
    lamp((0, -52, 34), 2500, (0.75, 0.88, 1), 3)   # repisa
    spots = {"llegada": (-5, -44, 24), "ataque": (4, -22, 0), "trepar": (0, -17, 13), "premio": (14, -14, 0), "arena": (18, -22, 0)}
    shots = dict(P["SHOTS"], premio=("Vencido", 1.2, "feliz", (24, -22, 19), (-3, 20, 14), 18, ""), arena=("Dormido", 0, "dormido", (6, -39, 36), (0, 2, 5), 17, ""))
    rig = bpy.data.objects["Brumito_Rig"]
    for name in ARGV:
        clip, t, face, eye, at, lens, what = shots[name]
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
        scene.render.filepath = str(B.OUT / ("sala-v2-%s.png" % name))
        bpy.ops.render.render(write_still=True)


main()
