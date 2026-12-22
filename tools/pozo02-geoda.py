"""Entrada nueva del Pozo 2 (Caverna Cristalina): mismo escenario, con los modelos del spawn y la paleta de la Geoda Encantada.

    blender -b --factory-startup -P tools/pozo02-geoda.py -- <carpeta de salida> [render] [tomas=a,b] [guardar] [export]

Usa las piezas de tools/pozo01-cantera.py (tablado, castillete, almacén, túnel, vía) y las mismas coordenadas: X a la
derecha, Y hacia el castillete, Z arriba, piso de la plataforma en z = 0. El agua de la cascada (GeoAgua*, GeoEspuma,
GeoLaguna) es la de la entrada anterior y se queda donde está: aquí solo se ve como referencia.
Paletas: Puestos, Jardin y Encantada, que ya están en Roblox. Ver "Diseño técnico - Entrada del Pozo 2 nueva".
"""
import bpy, json, math, os, random, re, sys, types
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

TOOLS = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.normpath(os.path.join(TOOLS, "..", "assets", "models"))
sys.dont_write_bytecode = True


def load(file, edit=None):
    path = os.path.join(TOOLS, file)
    with open(path, encoding="utf-8-sig") as f:
        src = f.read()
    mod = types.ModuleType(file[:-3].replace("-", "_"))
    mod.__file__ = path
    exec(compile(edit(src) if edit else src, path, "exec"), mod.__dict__)
    return mod


p1, en = load("pozo01-cantera.py"), load("blender-geoda-encantada.py")
pu, ja, es, va, fu = p1.pu, p1.ja, p1.es, p1.va, p1.fu
V, UP, polar, WS = p1.V, p1.UP, p1.polar, p1.WS
ROCK, RIM, PLATE, DEEP = en.ROCK, en.RIM, en.PLATE, en.DEEP
AME, AME_D, AME_L, TURQ, MOSS, TIP, TIP_T = en.AME, en.AME_D, en.AME_L, en.TURQ, en.MOSS, en.TIP, en.TIP_T


# ---------------------------------------------------------------- paredes: las de estratos, en pizarra y con amatistas
def cavern(src):
    k = 1 / WS
    corner = [(-46, -46, 14), (46, -46, 14), (46, 46, 14), (-13, 46, 5), (-18, 32, 4), (-41, 32, 5), (-46, 21, 5)]
    pts = lambda rows: "[" + ", ".join("(" + ", ".join(str(round(v * k, 2) if i < 2 else v) for i, v in enumerate(r)) + ")" for r in rows) + "]"
    corners = "[" + ", ".join("(%.2f, %.2f, %.2f)" % tuple(v * k for v in r) for r in corner) + "]"
    clefts = [(46, -24, 7, 2.2, 1.5), (46, 2, 9, 2.4, 1.2), (4, 46, 9, 2.2, 1.35), (-46, -4, 7, 2.3, 1.6), (-46, -28, 9, 2.0, 1.1),
              (-28, -46, 6, 2.2, 1.5), (-8, -46, 9, 2.2, 1.2), (12, -46, 7, 2.2, 1.7), (32, -46, 7, 2.2, 1.3)]
    veins = [(46, -10, 0.62, 0), (46, 14, 0.36, 1), (12, 46, 0.62, 1), (-7, 46, 0.36, 0), (-46, 10, 0.62, 1), (-46, -16, 0.36, 0),
             (-36, -46, 0.62, 1), (-18, -46, 0.36, 0), (2, -46, 0.62, 0), (22, -46, 0.36, 1), (46, -36, 0.36, 2)]
    vines = [(46, -16, 11, 4), (46, 8, 13, 4), (-5, 46, 11, 4), (-46, 3, 13, 4), (-46, -21, 11, 4), (-40, -43, 12, 4), (-15, -46, 13, 4), (24, -46, 12, 4),
             (39, -45, 10, 4), (-20, 32, 9, 4), (-39, 32, 10, 4)]
    for name, value in (("CORNERS", corners), ("CLEFTS", pts(clefts)), ("VEINS", pts(veins)), ("VINES", pts(vines))):
        src, n = re.subn(r"(?ms)^%s = \[.*?\](?=[ ]*(?:#[^\n]*)?\n(?!\s+\())" % name, lambda _: "%s = %s" % (name, value), src, count=1)
        assert n == 1, name
    src, n = re.subn(r"return abs\(p\.x\) < 9\.5 and p\.y < -45", "return -40 < p.x * %f < -19 and p.y * %f > 28" % (WS, WS), src)
    assert n == 1
    tones = """PLUM, MAUVE, TERRA, ORANGE, SAND, GRASS = %r, %r, %r, %r, %r, %r
CRACK, EDGE_P, EDGE_T, BACK, LEAVES = %r, %r, %r, %r, %r
ORES = %r
""" % (ROCK, RIM, RIM, en.TEMPLE_D, en.TEMPLE, MOSS, DEEP[1][2], en.TEMPLE[1], en.TEMPLE[1], DEEP[0][1], MOSS, (AME[1], TURQ[1], AME_L[1]))
    src, n = re.subn(r"(?m)^# de abajo arriba:", lambda _: tones + "# de abajo arriba:", src, count=1)
    assert n == 1
    return src


def jewel(m, foot, d, r, length, sides=6, spin=0.0):
    es.crystal(m, Vector(foot), d, r, length, AME if r > 0.55 else AME_D, TIP, sides=sides, spin=spin)


ca = load("blender-canon-v2.py", cavern)
ca.cv = types.SimpleNamespace(**ca.cv.__dict__)
ca.cv.Mesh = en.Mesh                                                        # cuadrícula de 16 x 8 de la paleta Encantada
ca.ar = types.SimpleNamespace(crystal=jewel)
p1.ca = ca                                                                  # las peñas de p1 salen en pizarra
VIOLET, PALE = (3, 2), (3, 0)                                                # cristal de la paleta Puestos
CLOTH = ((3, 3), (3, 3), (3, 3))
p1.COPPER, p1.NUGGET, p1.GREEN = VIOLET, PALE, CLOTH
tri = en.tri


def cluster(m, rnd, foot, d, size, count, turq=False, spread=0.55, up=0.2):
    en.cluster(m, rnd, Vector(foot), Vector(d), size, count, TURQ if turq else AME, TIP_T if turq else TIP, spread, up)


# ---------------------------------------------------------------- techo
def roof(x, y):
    r = (abs(x) ** 4 + abs(y) ** 4) ** 0.25
    prof = [(0, 33), (20, 32), (36, 28), (47, 24.5), (52, 20), (56, 8)]
    for (a, h), (b, k) in zip(prof, prof[1:]):
        if r <= b:
            return h + (k - h) * (r - a) / (b - a)
    return 8


CEILING = {}


def under(x, y):
    """Alto real del techo ya facetado."""
    p = CEILING["tree"].ray_cast(V(x, y, 0), UP)[0]
    return p.z if p else roof(x, y)


def vault(m, rnd):
    n, R = 20, 56.0
    ax = [math.copysign(abs(t) ** 0.8, t) * R for t in (2 * i / n - 1 for i in range(n + 1))]
    g, tris = {}, []
    for i, x in enumerate(ax):
        for j, y in enumerate(ax):
            inner = 0 < i < n and 0 < j < n
            a, b = (x + rnd.uniform(-1.4, 1.4), y + rnd.uniform(-1.4, 1.4)) if inner else (x, y)
            g[i, j] = V(a, b, roof(a, b) + (rnd.uniform(-1.7, 1.7) if inner else 0))
    for i in range(n):
        for j in range(n):
            a, b, c, d = g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]
            tone = RIM if rnd.random() < 0.6 else ROCK if rnd.random() < 0.6 else en.TEMPLE_D
            for q in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
                tri(m, list(q), tone, -UP)
                tris.append(q)
    CEILING["tree"] = BVHTree.FromPolygons([v for q in tris for v in q], [(k, k + 1, k + 2) for k in range(0, 3 * len(tris), 3)])


def spike(m, rnd, x, y, z, r, length, down=True, tones=ROCK):
    """Estalactita o estalagmita de tres anillos."""
    s, n = (-1 if down else 1), 6
    lean = polar(rnd.uniform(0, math.tau), 0.08 * length)
    rings = []
    for f, q in ((-0.12, 1.25), (0.12, 0.8), (0.5, 0.48), (0.8, 0.22)):
        rings.append([V(x, y, z) + lean * f + UP * s * f * length + polar(k * math.tau / n + r, r * q * rnd.uniform(0.88, 1.12)) for k in range(n)])
    es.loft(m, rings, [RIM, tones, tones])
    tip = V(x, y, z) + lean + UP * s * length
    for k in range(n):
        a, b = rings[-1][k], rings[-1][(k + 1) % n]
        tri(m, [a, b, tip], tones, (a + b) / 2 - V(x, y, z + s * 0.8 * length) - lean * 0.8)


def hanging(m, rnd):
    """Estalactitas y racimos que cuelgan, sin tapar la vista del castillete."""
    done = []
    while len(done) < 46:
        x, y = rnd.uniform(-46, 46), rnd.uniform(-46, 46)
        if any((x - a) ** 2 + (y - b) ** 2 < 36 for a, b in done) or (abs(x) < 17 and 8 < y < 30) or (-42 < x < -23 and y > 22):
            continue
        done.append((x, y))
        z = under(x, y)
        if len(done) % 4 == 0:
            es.boulder(m, rnd, (x, y, z + 0.4), (2.2, 2.2, 1.5), RIM, 12, 0.12)
            cluster(m, rnd, (x, y, z - 0.3), (0, 0, -1), rnd.uniform(3.4, 5.6), 6, len(done) % 8 == 0, 0.6, 0)
        else:
            spike(m, rnd, x, y, z + 0.2, rnd.uniform(1.0, 2.1), rnd.uniform(4, 9.5), True, RIM)
            if rnd.random() < 0.5:
                spike(m, rnd, x + 2.2, y + 1.1, under(x + 2.2, y + 1.1) + 0.2, 0.8, rnd.uniform(2.5, 4.5))


# ---------------------------------------------------------------- suelo
def ground(m, rnd):
    """Piso de roca facetada con manchas de musgo, alrededor de la plataforma."""
    st, lim = 4.0, 52
    cells = [(x, y) for x in range(-lim, lim, 4) for y in range(-lim, lim, 4) if not (-20 <= x < 20 and -20 <= y < 20)]
    pos = {}

    def at(x, y):
        if (x, y) not in pos:
            edge = max(abs(x), abs(y)) <= 24 or (x <= -20 and -8 <= y <= 14)
            j = 0 if edge else 1.1
            pos[x, y] = V(x + rnd.uniform(-j, j), y + rnd.uniform(-j, j), -0.14 if edge else -0.14 - rnd.uniform(0, 0.5))
        return pos[x, y]
    patch = [(rnd.uniform(-44, 44), rnd.uniform(-44, 44), rnd.uniform(3.5, 7)) for _ in range(20)]
    for x, y in cells:
        a, b, c, d = at(x, y), at(x + 4, y), at(x + 4, y + 4), at(x, y + 4)
        for q in ((a, b, c), (a, c, d)) if (x + y) % 8 else ((a, b, d), (b, c, d)):
            mid = (q[0] + q[1] + q[2]) / 3
            green = any((mid.x - u) ** 2 + (mid.y - w) ** 2 < r * r for u, w, r in patch)
            t = rnd.choice((MOSS[1], MOSS[2], MOSS[2])) if green else rnd.choice((RIM[1], RIM[1], RIM[2], RIM[0]))
            m.face(list(q), t, UP)


# ---------------------------------------------------------------- cascada: repisas de piedra detrás del agua que ya existe
def ledge(m, rnd, x0, x1, y0, y1, top, base=-0.6):
    """Bloque de estratos con la cara hacia -Y; por delante del agua no sale nada."""
    n = max(3, round((x1 - x0) / 2.6))
    zs, z = [base], base
    bands = []
    for f, tone, out in ((0.2, ROCK, 0.0), (0.1, PLATE, 0.45), (0.3, RIM, -0.35), (0.28, ROCK, -0.1), (0.12, PLATE, 0.4)):
        z += (top - base) * f
        zs.append(z)
        bands.append((tone, out))
    jit = [[rnd.uniform(-0.3, 0.3) for _ in range(n + 1)] for _ in range(12)]
    xs = [x0 + (x1 - x0) * k / n for k in range(n + 1)]
    for b, (tone, out) in enumerate(bands):
        lo, hi = zs[b], zs[b + 1]
        F = lambda k, h, e: V(xs[k] + (out if k == n else -out if k == 0 else 0), y0 - out + jit[b * 2 + e][k], h)
        for k in range(n):
            ca.rock(m, rnd, [F(k, lo, 0), F(k + 1, lo, 0), F(k + 1, hi, 1), F(k, hi, 1)], tone, V(0, -1, 0), V(1, 0, 0))
        for k, s in ((0, -1), (n, 1)):
            p, q = F(k, lo, 0), F(k, hi, 1)
            ca.rock(m, rnd, [p, V(p.x, y1, lo), V(q.x, y1, hi), q], tone, V(s, 0, 0), V(0, -1, 0))
        flat = [F(k, hi, 1) for k in range(n + 1)]
        nxt = bands[b + 1][1] if b < len(bands) - 1 else None
        m.face([flat[0], flat[-1], V(flat[-1].x, y1, hi), V(flat[0].x, y1, hi)] if n < 3 else flat + [V(flat[-1].x, y1, hi), V(flat[0].x, y1, hi)], PLATE[0] if tone is PLATE else tone[0], UP)
        if b:
            low = [F(k, lo, 0) for k in range(n + 1)]
            m.face(low + [V(low[-1].x, y1, lo), V(low[0].x, y1, lo)], DEEP[0][1], -UP)


def falls(m, rnd):
    ledge(m, rnd, -40.6, -27.6, 32.6, 50, 20.7)                             # salto de arriba: el agua cae en x -37.5..-30.5
    ledge(m, rnd, -37.0, -25.2, 25.6, 36, 10.7)                             # salto de abajo: x -34.5..-27.5
    for x0, x1, y, h in ((-46, -39.0, 30.5, 23.5), (-29.2, -22.6, 34.0, 22.6), (-42.5, -36.0, 27.0, 13.2), (-26.6, -20.8, 27.2, 12.6)):
        ledge(m, rnd, x0, x1, y, 48, h)
    for x, y, z, s, t in ((-42, 32, 23.3, 3.4, 1), (-26, 36, 22.4, 3.6, 0), (-39.8, 28.6, 13.0, 3.0, 0), (-23.6, 29, 12.4, 3.2, 1), (-28.2, 27.0, 10.6, 1.9, 0)):
        cluster(m, rnd, (x, y, z), (0, -0.35, 1), s, 5, t)
    # orilla de la laguna
    for k in range(24):
        a = k * math.tau / 24
        x, y = -33 + 12.7 * math.cos(a), 24 + 11.5 * math.sin(a)
        if y > 26.5 or (y < 14.6 and -38 < x < -22 and False):
            continue
        s = rnd.uniform(0.9, 1.7)
        es.boulder(m, rnd, (x, y, 0.05), (s * 1.25, s, s * 0.75), RIM if k % 3 else PLATE, 12, 0.12)
        if k % 4 == 1:
            es.boulder(m, rnd, (x + 0.4, y - 0.2, s * 0.62), (s * 0.95, s * 0.8, 0.3), MOSS, 11, 0.12)


# ---------------------------------------------------------------- amatistas
def giants(m, rnd):
    """Los dos racimos grandes que enmarcan el castillete."""
    for t in (-1, 1):
        x, y = 18.5 * t, 34.5
        for lean, L, r in (((0.10 * t, -0.03, 1), 23, 3.1), ((0.42 * t, -0.1, 1), 15.5, 2.2), ((-0.36 * t, -0.12, 1), 14.5, 2.0), ((0.75 * t, -0.25, 1), 10, 1.5),
                           ((-0.75 * t, -0.35, 1), 8.5, 1.3), ((0.1 * t, -0.65, 1), 9.5, 1.5)):
            d = Vector(lean)
            en.crystal(m, V(x, y, 1.0) + V(d.x, d.y, 0) * 2.6, d, r, L, AME if L > 10 else AME_D, AME_L[1], rnd=rnd)
        for k in range(5):
            a = -math.pi / 2 + (k - 2) * 0.62
            cluster(m, rnd, V(x, y, 0.6) + polar(a, 5.2), polar(a, 0.7, 1), rnd.uniform(2.6, 4.2), 4, k % 2 == 1)


def gems(m, rnd):
    for x, y, s, t in GEMS:
        es.boulder(m, rnd, (x, y, 0), (s * 0.55, s * 0.55, s * 0.32), RIM, 12, 0.12)
        cluster(m, rnd, (x, y, 0.05), (rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), 1), s, 6, t)


def geode(m, rnd):
    """Geoda partida sobre el pedestal del fondo, abierta hacia la plataforma."""
    c, n, R = V(0, -37.6, 3.6), 12, 3.9
    face = V(0, 0.82, 0.57).normalized()
    e1 = face.cross(UP).normalized()
    e2 = face.cross(e1).normalized()
    j = [rnd.uniform(0.93, 1.09) for _ in range(n)]
    ring = lambda r, f, w=0.0: [c + (e1 * math.cos(k * math.tau / n) + e2 * math.sin(k * math.tau / n)) * r * j[k] + face * (f + w * math.sin(k * 2.7)) for k in range(n)]
    shell = [ring(R, 0.55, 0.16), ring(R * 1.04, -0.4), ring(R * 0.86, -2.0), ring(R * 0.42, -3.2)]
    es.loft(m, shell, [RIM, ROCK, ROCK], cap=(False, True))
    lip, cave = ring(R * 0.8, 0.6, 0.16), [ring(R * 0.8, 0.6, 0.16), ring(R * 0.62, -0.9), ring(R * 0.25, -1.8)]
    for a, b, tone in ((shell[0], lip, PLATE), (cave[0], cave[1], AME_L), (cave[1], cave[2], AME)):
        for k in range(n):
            i = (k + 1) % n
            mid = (a[k] + a[i]) / 2
            m.face([a[k], a[i], b[i], b[k]], tone[k % 2], face if tone is PLATE else c + face * 0.8 - mid)
    m.face(cave[2], AME_D[1], face)
    cluster(m, rnd, c - face * 1.7, face, 4.3, 8, False, 0.62, 0.05)
    for k in range(9):
        a = k * math.tau / 9
        s = e1 * math.cos(a) + e2 * math.sin(a)
        en.crystal(m, c + s * R * 0.62 - face * 0.5, face - s * 0.45, 0.32, rnd.uniform(1.2, 1.9), AME if k % 3 else TURQ, TIP if k % 3 else TIP_T, sides=5, rnd=rnd)
    for k in range(7):                                                      # calce de piedra
        a = k * math.tau / 7
        es.boulder(m, rnd, V(0, -37.4, 0.3) + polar(a, 2.7), (1.1, 1.0, 0.8), ROCK if k % 2 else RIM, 12, 0.12)


def boulders(m, rnd):
    p1.OUTCROPS, p1.STONES, p1.BUSHES = OUTCROPS, STONES, []
    p1.rocks(m, rnd)
    for x, y, r, L in SPIKES:
        spike(m, rnd, x, y, -0.2, r, L, False, ROCK)
        spike(m, rnd, x + r * 1.4, y - r * 0.6, -0.2, r * 0.55, L * 0.45, False, RIM)


# ---------------------------------------------------------------- hongos que alumbran y plantas
def shroom(m, rnd, p, h, r, tones):
    lean = polar(rnd.uniform(0, 6), h * 0.12)
    es.rod(m, p, p + lean + UP * h, r * 0.3, r * 0.22, PLATE, 6)
    top = p + lean + UP * h
    ring = lambda q, z: [top + polar(k * math.tau / 8, r * q, z) for k in range(8)]
    es.loft(m, [ring(0.95, -0.06 * r), ring(1.0, 0.12 * r), ring(0.7, 0.55 * r), ring(0.25, 0.78 * r)], [tones, tones, tones], cap=(False, True))
    m.face(ring(0.95, -0.06 * r), PLATE[0], -UP)
    for k in range(3):
        d = polar(k * 2.1 + 0.4, 1, 0)
        es.gem(m, top + d * r * 0.68 + UP * r * 0.52, (0.13 * r, 0.13 * r, 0.1 * r), (AME_L[0],) * 3)


def shrooms(turq):
    def make(m, rnd):
        t = TURQ if turq else AME
        for x, y, h, r in ((0, 0, 1.5, 0.95), (0.95, 0.3, 0.85, 0.6), (-0.7, 0.65, 0.65, 0.5), (0.15, -0.9, 0.5, 0.42)):
            shroom(m, rnd, V(x, y, -0.1), h, r, (t[1], t[1], t[2]))
        es.boulder(m, rnd, (0, 0, -0.05), (1.3, 1.1, 0.2), MOSS, 11, 0.12)
    return make


OUTCROPS = [(38.5, -6, 4.4, 4.6), (34.5, -26, 6.0, 5.6), (-34.5, -25, 5.8, 5.4), (-39.5, -12, 5.0, 7.0), (6.5, 39.5, 4.6, 4.4), (17.5, -38.5, 5.4, 5.0), (-18.5, -38.5, 5.4, 6.0),
            (38.5, 8.5, 4.2, 5.6)]
STONES = [(28, -9, 1.3), (-28.5, -13, 1.4), (12, 31, 1.5), (9.5, -31, 1.2), (-9.5, -30.5, 1.4), (27.5, -19, 1.2), (-29, -18, 1.1), (34.5, 2.5, 1.2), (24.5, -33, 1.4),
          (-26, -33, 1.3), (-9.5, 30.5, 1.3), (-19, 28.5, 1.2)]
SPIKES = [(40.5, -17, 1.9, 8.5), (30, -35.5, 1.7, 7.0), (-29.5, -36.5, 1.8, 7.5), (-41, -2.5, 1.6, 7.0), (0.5, 41, 1.7, 7.5), (-10.5, 40, 2.0, 9.0), (40.5, 19, 1.5, 6.0), (7, -42, 1.7, 7.0)]
GEMS = [(31.5, -14.5, 3.0, 0), (29.5, -28.5, 2.6, 1), (-30.5, -8.5, 2.5, 1), (-28.8, -27.5, 3.1, 0), (24.2, 29.6, 2.3, 0), (-2.5, 33.5, 2.6, 1), (4.5, 33.0, 2.2, 0), (-12.5, -36.5, 3.0, 1),
        (12, -36.5, 2.8, 0), (37.6, 3.2, 2.3, 1), (-21.5, -30, 2.0, 0), (24, -23.8 - 5, 1.9, 0), (-40.5, 9.5, 3.2, 0), (35.5, 13.6, 2.4, 0)]
LAMPS = [(-26.3, -9.5), (26.3, -26.3), (-26.3, -26.3), (4.6, -29.5), (-4.6, -29.5), (-26.3, 10.6)]
DROP = -5.0                                                                 # el almacén baja para dejar libre la laguna
CRATES = [(-31.0, 4.0 + DROP, 0.05, 0.08), (-27.9, 7.0 + DROP, 0.05, -0.1), (-31.0, 4.2 + DROP, 3.05, -0.12), (-34.0, 4.1 + DROP, 0.05, -0.06), (38.4, 24.6, -0.1, 0.3)]
BARRELS = [(-34.2, 7.4 + DROP, 0.05), (-34.4, 10.3 + DROP, 0.05), (-31.8, 11.8 + DROP, 0.05), (38.8, 21.4, -0.1), (-23.8, -6.6, 0.05)]


def paths(m, rnd):
    a, b = 20.15, 25.2
    p1.pave(m, rnd, -b, b, a, b, curb="n")
    p1.pave(m, rnd, -b, b, -b, -a, curb="s")
    p1.pave(m, rnd, -b, -a, -a, a, "y", curb="w")
    p1.pave(m, rnd, a, b, -a, a, "y", curb="e")
    p1.pave(m, rnd, -38, -b, 0.4 + DROP, 15.6 + DROP, "y", curb="nsw")
    p1.pave(m, rnd, -3.4, 3.4, -33.2, -b, "y", curb="we")
    p1.round_pad(m, rnd, 0, -37, 5.2)


# ---------------------------------------------------------------- armado
class Scene(p1.Scene):
    def __init__(self, folder):
        super().__init__(folder)
        p1.TINT["Encantada"] = (0.9216, 0.8941, 0.9412)
        self.mats["Encantada"] = p1.material("Encantada", folder)

    def mesh(self, name, pal, make, seed=1):
        if pal != "Encantada":
            return super().mesh(name, pal, make, seed)
        m = en.Mesh()
        make(m, random.Random(seed))
        me = m.finish(name)
        me.materials.append(self.mats[pal])
        return me


def build(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = Scene(folder)
    walls, _, wall = ca.build(folder, sc.kit)
    for ob in walls:
        ob.name = ob.data.name = ob.name.replace("Can_Tramo", "P2_Pared")
        ob.data.materials.clear()
        ob.data.materials.append(sc.mats["Encantada"])
        ob.data.transform(Matrix.Scale(WS, 4))
        ob.location *= WS
        ob.location.z = -0.3
    for name, pal, make, seed in (("P2_Tablado", "Puestos", p1.deck, 3), ("P2_Brocal", "Puestos", p1.shaft, 4), ("P2_Losas", "Puestos", paths, 5),
                                  ("P2_Castillete", "Puestos", p1.tower, 6), ("P2_Letrero", "Puestos", p1.sign, 7), ("P2_Balde", "Puestos", p1.bucket, 8),
                                  ("P2_Tunel", "Puestos", p1.tunnel, 10), ("P2_Via", "Puestos", p1.rails, 11),
                                  ("P2_Techo", "Encantada", vault, 21), ("P2_Estalactitas", "Encantada", hanging, 22), ("P2_Suelo", "Encantada", ground, 23),
                                  ("P2_Cascada", "Encantada", falls, 24), ("P2_Gigantes", "Encantada", giants, 25), ("P2_Racimos", "Encantada", gems, 26),
                                  ("P2_Geoda", "Encantada", geode, 27), ("P2_Rocas", "Encantada", boulders, 12)):
        sc.put(sc.mesh(name, pal, make, seed))
    sc.put(sc.mesh("P2_Almacen", "Puestos", p1.storage, 9), (0, DROP, 0))
    va.LOW, va.HIGH = 0.75, 2.95
    posts = [sc.mesh("P2_Pilar_Linterna", "Jardin", lambda m, r: va.post_lantern(m)), sc.mesh("P2_Pilar_Cristal", "Jardin", lambda m, r: va.post_crystal(m))]
    seg = sc.mesh("P2_Baranda", "Jardin", lambda m, r: va.segment(m))
    for k in range(4):
        a = -k * math.pi / 2
        turn = Matrix.Rotation(a, 3, 'Z')
        for i in range(4):
            x = -2 * p1.PITCH + i * p1.PITCH
            sc.put(posts[i % 2], turn @ V(x, p1.RAIL, 0.24), a)
            sc.put(seg, turn @ V(x + p1.PITCH / 2, p1.RAIL, 0.24), a, (p1.PITCH / va.SPAN, 1, 1))
    me = sc.mesh("P2_Caja", "Puestos", p1.crate)
    for x, y, z, a in CRATES:
        sc.put(me, (x, y, z), a)
    me = sc.mesh("P2_Barril", "Puestos", p1.barrel)
    for x, y, z in BARRELS:
        sc.put(me, (x, y, z), x * 1.7)
    me = sc.mesh("P2_Farol", "Jardin", lambda m, r: ja.lamp(m, r))
    for x, y in LAMPS:
        sc.put(me, (x, y, -0.05))
    tufts = [sc.mesh("P2_Hongos_T", "Encantada", shrooms(True), 40), sc.mesh("P2_Hongos_V", "Encantada", shrooms(False), 41),
             sc.mesh("P2_Mata_g", "Jardin", p1.clump("g"), 30), sc.mesh("P2_Mata_b", "Jardin", p1.clump("b"), 33)]
    rnd, spots = random.Random(47), []
    busy = [(x, y, r * 1.15) for x, y, r, _ in OUTCROPS] + [(x, y, 1.7) for x, y, _ in STONES] + [(x, y, r * 1.9) for x, y, r, _ in SPIKES] + [(x, y, s * 0.8) for x, y, s, _ in GEMS]
    busy += [(0, -37, 6.4), (18.5, 34.5, 7), (-18.5, 34.5, 7), (-33, 24, 14.5)] + [(x, y, 1.4) for x, y in LAMPS]
    while len(spots) < 58:
        x, y = rnd.uniform(-42, 42), rnd.uniform(-42, 42)
        if max(abs(x), abs(y)) < 26.4 or (x < -20 and -6 < y < 12) or (abs(x) < 4.6 and y < 0) or (x > 24 and -3 < y) and abs(x - 29) < 4 or (x > 17 and y > 24):
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < c * c for a, b, c in busy) or any((x - a) ** 2 + (y - b) ** 2 < 9 for a, b in spots):
            continue
        spots.append((x, y))
        sc.put(tufts[rnd.choice((0, 0, 1, 2, 2, 3))], (x, y, -0.2), rnd.uniform(0, 6), rnd.uniform(1.0, 1.6))
    reference(sc)
    bpy.context.view_layer.update()
    return sc


def reference(sc):
    old = p1.reference
    old(sc)
    for o in list(sc.ref.objects):
        if o.name.startswith("REF_Cesped"):
            bpy.data.objects.remove(o, do_unlink=True)
        elif o.name.startswith("REF_MINA"):
            o.data.body = "CAVERNA CRISTALINA"
            bpy.context.view_layer.update()
            o.scale = tuple(s * 19.0 / o.dimensions.x for s in o.scale)
        elif o.name.startswith("REF_POZO"):
            o.data.body = "POZO 02"
    # el agua que ya está en el juego
    with open(os.path.join(MODELS, "Cristalina02.json")) as f:
        where = json.load(f)
    bpy.ops.import_scene.fbx(filepath=os.path.join(MODELS, "Cristalina02.fbx"))
    tones = {"GeoAgua0": (0.01, 0.2, 0.32), "GeoAgua1": (0.02, 0.08, 0.2), "GeoAgua2": (0.02, 0.36, 0.34), "GeoAgua3": (0.01, 0.15, 0.24), "GeoEspuma": (0.3, 0.75, 0.9), "GeoLaguna": (0.01, 0.17, 0.24)}
    for o in list(bpy.context.selected_objects):
        key = o.name.split(".")[0]
        if key in tones and o.type == 'MESH':
            me = o.data.copy()
            me.transform(o.matrix_world.to_3x3().to_4x4())
            lo, hi = (Vector([f(v.co[i] for v in me.vertices) for i in range(3)]) for f in (min, max))
            me.transform(Matrix.Translation(-(lo + hi) / 2))
            x, h, z = where[key][:3]
            mat = bpy.data.materials.new(key)
            mat.use_nodes = True
            b = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
            b.inputs["Base Color"].default_value = b.inputs["Emission Color"].default_value = (*tones[key], 1)
            b.inputs["Emission Strength"].default_value = 0.9
            me.materials.clear()
            me.materials.append(mat)
            w = sc.put(me, (x, -z, h), ref=True)
            w.name = "REF_" + key
            print("AGUA", key, [round(v, 1) for v in hi - lo], where[key][3:6])
    for o in list(bpy.context.selected_objects):
        bpy.data.objects.remove(o, do_unlink=True)


def check(sc):
    total, seen = 0, {}
    for o in sc.kit.objects:
        t = sum(len(p.vertices) - 2 for p in o.data.polygons)
        total += t
        c = seen.setdefault(o.data.name, [t, 0, sum(p.area < 1e-5 for p in o.data.polygons)])
        c[1] += 1
    for k, (t, n, bad) in sorted(seen.items()):
        print("PIEZA %-20s tris %6d x%d area0 %d" % (k, t, n, bad))
    print("TOTAL tris", total, "piezas", len(sc.kit.objects), "mallas", len(seen))
    verts, faces, owner = [], [], []
    for o in list(sc.kit.objects) + [o for o in sc.ref.objects if o.name.startswith("REF_Fondo")]:
        if o.name.startswith("REF") or o.data.name.startswith(("P2_Pared", "P2_Techo", "P2_Suelo", "P2_Tablado", "P2_Brocal", "P2_Losas", "P2_Cascada", "P2_Tunel")):
            base = len(verts)
            verts += [o.matrix_world @ v.co for v in o.data.vertices]
            owner += [o.name] * len(o.data.polygons)
            faces += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree, bad, count = BVHTree.FromPolygons(verts, faces), [], 0

    def seen_from(eye, d):
        """¿Se ve algo? Las caras de espaldas no se dibujan en Roblox, así que el rayo las atraviesa."""
        d = d.normalized()
        trail = []
        for _ in range(12):
            p, n, _i, _d = tree.ray_cast(eye, d, 400)
            if p is None:
                if len(bad) < 7:
                    print("ABIERTA", [round(v, 2) for v in d], trail)
                return False
            if n.dot(d) < 0:
                return True
            trail.append((owner[_i], [round(v, 1) for v in p], [round(v, 2) for v in n]))
            eye = p + d * 0.02
        return False
    # desde cada cámara posible (a 22 de una cabeza dentro de la baranda y por debajo del techo) no se ve afuera
    for x in range(-40, 41, 10):
        for y in range(-40, 41, 10):
            flat = math.hypot(max(abs(x) - 18, 0), max(abs(y) - 18, 0))
            for z in (3.5, 11.5, 20):
                if math.hypot(flat, max(z - 9, 0)) > 22 or z > roof(x, y) - 3:
                    continue
                for yaw in range(0, 360, 15):
                    for pitch in range(-75, 90, 15):
                        d = polar(math.radians(yaw), math.cos(math.radians(pitch)), math.sin(math.radians(pitch)))
                        count += 1
                        if not seen_from(V(x + 0.137, y + 0.211, z), d):
                            bad.append((x, y, z, yaw, pitch))
    print("MIRADAS", count, "abiertas", len(bad), bad[::max(1, len(bad) // 10)][:12])
    ext = [max(abs((o.matrix_world @ Vector(c))[i]) for o in sc.kit.objects for c in o.bound_box) for i in (0, 1)]
    print("EXTENSION", [round(e, 1) for e in ext], "(el pozo vecino está a 200)")


# luces de la entrada anterior, que se quedan en la plantilla: x, y, z, color, fuerza
LIGHTS = [(-34, 29.3, 11.3, (0.2, 0.88, 1), 900), (-31, 22.3, 0.9, (0.2, 0.88, 1), 900), (-19, 24, 9, (0.69, 0.34, 1), 2200), (19, 24, 9, (0.69, 0.34, 1), 2200),
          (-13, 18, 9.1, (1, 0.62, 0.24), 500), (13, 18, 9.1, (1, 0.62, 0.24), 500), (29, 24, 7, (1, 0.61, 0.22), 700), (-27, -1, 5, (1, 0.65, 0.3), 500)]


def shoot(sc, names):
    s = bpy.context.scene
    s.world = bpy.data.worlds.new("Cueva")
    s.world.use_nodes = True
    bg = next(n for n in s.world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.42, 0.42, 0.55, 1), 0.75
    sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", 'SUN'))
    s.collection.objects.link(sun)
    sun.rotation_euler, sun.data.energy, sun.data.use_shadow = (0.62, 0.42, 0), 2.6, False
    for x, y, z, c, e in LIGHTS:
        l = bpy.data.objects.new("Luz", bpy.data.lights.new("Luz", 'POINT'))
        s.collection.objects.link(l)
        l.location, l.data.color, l.data.energy, l.data.shadow_soft_size, l.data.use_shadow = (x, y, z), c, e, 0.6, False
    cam = bpy.data.objects.new("Camara", bpy.data.cameras.new("Camara"))
    s.collection.objects.link(cam)
    s.camera = cam
    cam.data.sensor_fit = 'VERTICAL'
    s.render.engine = 'BLENDER_EEVEE'
    s.eevee.taa_render_samples = 24
    s.render.resolution_x, s.render.resolution_y = 1600, 900
    s.view_settings.view_transform = 'Standard'
    top = [o for o in sc.kit.objects if o.data.name in ("P2_Techo", "P2_Estalactitas")]
    for name in names:
        pos, look, fov = SHOTS[name]
        for o in top:
            o.hide_render = name == "aerea"
        cam.location, cam.data.angle_y = pos, math.radians(fov)
        cam.rotation_euler = (Vector(look) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
        s.render.filepath = os.path.join(sc.folder, "Entrada2_" + name + ".png")
        bpy.ops.render.render(write_still=True)
        print("IMAGEN", name)


SHOTS = {
    "frente": ((0, -32, 12), (0, 10, 6.5), 62), "atras": ((0, 18, 12), (0, -20, 5), 65), "cascada": ((-6, 2, 8), (-32, 26, 8), 62), "almacen": ((-6, -14, 8), (-30, 3, 4), 55),
    "tunel": ((8, -2, 9), (29, 22, 5), 55), "aerea": ((52, -66, 78), (0, 2, 0), 48), "geoda": ((5, -17, 7), (-1, -40, 3), 55),
}

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    out = os.path.abspath(args[0])
    os.makedirs(out, exist_ok=True)
    scene = build(out)
    if "sinrevisar" not in args:
        check(scene)
    pick = [a.split("=")[1].split(",") for a in args if a.startswith("tomas=")]
    if "render" in args:
        shoot(scene, pick[0] if pick else list(SHOTS))
    if "guardar" in args:
        for img in bpy.data.images:
            if img.source == 'FILE' and not img.packed_file and os.path.exists(bpy.path.abspath(img.filepath)):
                img.pack()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "Pozo02_Geoda.blend"))
    if "export" in args:
        p1.export(scene, out, "P2_", "Entrada2")
