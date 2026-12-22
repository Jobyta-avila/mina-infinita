"""Entrada nueva del Pozo 4 (Núcleo Volcánico): mismo escenario, con los modelos del spawn, basalto y lava.

    blender -b --factory-startup -P tools/pozo04-fragua.py -- <carpeta de salida> [render] [tomas=a,b] [guardar] [export] [sinrevisar]

Usa las piezas de tools/pozo01-cantera.py, la cueva de pozo02-geoda.py y el vagón de pozo03-camara.py con otra paleta (Basalto,
nueva) y las mismas coordenadas: X a la derecha, Y hacia el castillete, Z arriba, piso de la plataforma en z = 0.
Las mallas que terminan en "Flujo" las mece el juego (EfectosVolcan). Ver "Diseño técnico - Entrada del Pozo 4 nueva".
"""
import bmesh, bpy, math, os, random, sys, types
from mathutils import Matrix, Vector

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True

PALETTE = """PALETTE = '''
en.CELLS.clear()
en.ROCK = en.tones((104, 88, 122), (82, 69, 101), (60, 50, 80))               # basalto
en.RIM = en.tones((136, 116, 146), (110, 93, 122), (84, 70, 98))
en.PLATE = en.tones((188, 166, 180), (156, 135, 153), (120, 102, 124))        # ceniza clara
en.DEEP = [en.deeper(en.ROCK, k, (24, 12, 22)) for k in (0.72, 0.46, 0.24)]
en.AME = en.tones((255, 146, 44), (246, 98, 26), (214, 60, 20), glow=150, rough=70)          # lava
en.AME_D = en.tones((204, 62, 26), (170, 44, 22), (126, 30, 22), glow=90, rough=100)         # lava que se enfría
en.AME_L = en.tones((255, 232, 140), (255, 196, 76), (255, 150, 44), glow=215, rough=50)     # lo más caliente
en.TURQ = en.tones((222, 176, 255), (170, 106, 246), (118, 66, 200), glow=75, rough=45)      # filo de obsidiana
en.SILVER = en.tones((92, 68, 128), (64, 46, 96), (42, 30, 68), rough=40)                    # obsidiana
en.TEMPLE = en.tones((172, 156, 172), (140, 125, 144), (108, 95, 116))        # basalto tallado
en.TEMPLE_D = en.tones((92, 76, 104), (73, 60, 86), (54, 44, 68))
en.MOSS = en.tones((172, 104, 88), (138, 78, 74), (102, 56, 62))              # escoria rojiza encima de la roca
en.BRONZE = en.tones((206, 132, 78), (170, 98, 58), (122, 68, 44), rough=110)
en.CLOTH = en.tones((255, 214, 110), (243, 172, 52), (202, 126, 36), glow=30, rough=80)      # oro
en.IRON = en.tones((98, 94, 114), (74, 70, 90), (50, 47, 66), rough=140)
en.TIP, en.TIP_T = en.AME_L[0], en.TURQ[0]
'''
"""


def loader():
    with open(os.path.join(TOOLS, "pozo03-camara.py"), encoding="utf-8-sig") as f:
        src = f.read()
    a, b = src.index("PALETTE = '''"), src.index("def loader():")
    src = src[:a] + PALETTE + "\n\n" + src[b:]
    for old, new in (('"Camara"\', 0)', '"Basalto"\', 0)'), ("'P3_', 0)", "'P4_', 0)"), ("(0.92, 0.88, 0.86)", "(0.92, 0.88, 0.9)"),
                     ("p1.ar = pu.ar = spire(p1.GOLD)\nva.ar = spire(va.GOLD)\n", ""),          # los remates vuelven a ser cristales morados
                     ("p1.COPPER, p1.NUGGET = pu.NUGGET, pu.FLAME", "p1.COPPER, p1.NUGGET = pu.EMBER, pu.FLAME"),
                     ("    exec(compile(src, mod.__file__, \"exec\"), mod.__dict__)\n",
                      "    swap('length, AME if r > 0.55 else AME_D, TIP, sides', 'length, TURQ if r > 0.55 else en.SILVER, TIP_T, sides')\n"
                      "    swap('6, len(done) % 8 == 0, 0.6, 0)', '6, True, 0.6, 0)')\n"
                      "    exec(compile(src, mod.__file__, \"exec\"), mod.__dict__)\n")):
        assert src.count(old) == 1, old
        src = src.replace(old, new)
    mod = types.ModuleType("nucleo_base")
    mod.__file__ = os.path.join(TOOLS, "pozo03-camara.py")
    exec(compile(src, mod.__file__, "exec"), mod.__dict__)
    return mod


c3 = loader()
g, p1, en, pu, ja, es, va, ca = c3.g, c3.p1, c3.en, c3.pu, c3.ja, c3.es, c3.va, c3.ca
V, UP, polar, box, bar, Sc = p1.V, p1.UP, p1.polar, pu.box, pu.bar, p1.Sc
ROCK, RIM, PLATE, DEEP, LAVA, COOL, HOT = en.ROCK, en.RIM, en.PLATE, en.DEEP, en.AME, en.AME_D, en.AME_L
OBS, VIOLET, STONE, STONE_D, SLAG, BRONZE, GOLD, IRON = en.SILVER, en.TURQ, en.TEMPLE, en.TEMPLE_D, en.MOSS, en.BRONZE, en.CLOTH, en.IRON


def cluster(m, rnd, foot, normal, size, count, trio=VIOLET, tip=None, spread=0.55, up=0.2):
    """Racimo colgante de obsidiana morada (el de la geoda mezclaba el color de la lava)."""
    normal = normal.normalized()
    side = normal.cross(UP if abs(normal.z) < 0.9 else V(1, 0, 0)).normalized()
    other = normal.cross(side).normalized()
    for k in range(count):
        d = normal + side * rnd.uniform(-spread, spread) + other * rnd.uniform(-spread, spread) + UP * up
        length = size * (1.0 if k == 0 else rnd.uniform(0.35, 0.75))
        es.crystal(m, foot + (side * rnd.uniform(-0.1, 0.1) + other * rnd.uniform(-0.1, 0.1)) * size, d, length * rnd.uniform(0.13, 0.17), length, VIOLET if k % 3 else OBS, VIOLET[0 if k % 3 else 1], sides=6, spin=rnd.random())


en.cluster = cluster


# ---------------------------------------------------------------- basalto en columnas
def field(m, rnd, x0, x1, y0, y1, height, r=1.95, base=-0.6, hot=0.17):
    """Columnas hexagonales pegadas; `height(x, y)` da el alto o None si ahí no hay."""
    dx, dy = 1.5 * r, math.sqrt(3) * r
    tops = {}
    for i in range(int((x1 - x0) / dx) + 1):
        for j in range(int((y1 - y0) / dy) + 1):
            x, y = x0 + i * dx, y0 + (j + 0.5 * (i % 2)) * dy
            h = height(x, y)
            if h is not None:
                tops[i, j] = (x, y, h + rnd.uniform(-1.1, 1.1))
    for (i, j), (x, y, top) in tops.items():
        tone = rnd.choice((ROCK, ROCK, RIM, STONE_D))
        ring = lambda z, k=1.0: [V(x, y, z) + polar(s * math.pi / 3, r * 0.975 * k) for s in range(6)]
        fire = rnd.random() < hot
        band = top - rnd.uniform(1.6, 2.6) if fire or rnd.random() < 0.1 else None
        side = ring(top - 0.24)
        lip = ring(top, 0.88)
        for s in range(6):
            a, b = side[s], side[(s + 1) % 6]
            out = polar((s + 0.5) * math.pi / 3, 1)
            o = i % 2
            n = [(i + 1, j + o), (i, j + 1), (i - 1, j + o), (i - 1, j - 1 + o), (i, j - 1), (i + 1, j - 1 + o)][s]
            near = tops[n][2] if n in tops else None
            m.face([a, b, lip[(s + 1) % 6], lip[s]], PLATE[1 if s % 2 else 0], out + UP)
            low = base if near is None else max(base, near - 1.0)
            if low >= top - 0.3:
                continue
            cuts = [top - 0.24]
            if band and low < band - 0.4:
                cuts += [band + 0.2, band - 0.2]
            elif top - low > 5:
                cuts.append(top - rnd.uniform(2.2, 4.0))
            cuts.append(low)
            for k, (p, q) in enumerate(zip(cuts, cuts[1:])):
                glow = band and len(cuts) == 4 and k == 1
                t = LAVA[1] if glow else es.shade(tone if k % 2 == 0 else (tone[1], tone[1], tone[2]), out)
                m.face([V(a.x, a.y, p), V(b.x, b.y, p), V(b.x, b.y, q), V(a.x, a.y, q)], t, out)
        if fire:
            pit = ring(top - 0.3, 0.66)
            for s in range(6):
                m.face([lip[s], lip[(s + 1) % 6], pit[(s + 1) % 6], pit[s]], DEEP[0][1], UP)
            m.face(pit, rnd.choice((LAVA[0], HOT[2], LAVA[1])), UP)
        else:
            m.face(lip, PLATE[1] if tone is RIM else rnd.choice((PLATE[1], PLATE[2], RIM[0])), UP)


def causeway(m, rnd):
    field(m, rnd, -20.5, 21.5, 31.6, 47, lambda x, y: 2.6 + (y - 31.6) * 0.74 + abs(x) * 0.13 if abs(x) < 13.5 or y > 36.5 else 1.5 + (y - 31.6) * 0.5)
    field(m, rnd, 22.6, 47, 35.6, 47, lambda x, y: 12.6 + (y - 35.6) * 0.62 + abs(x - 29) * 0.12)
    field(m, rnd, 39.4, 47, 10.5, 34.8, lambda x, y: 3.6 + (x - 39.4) * 0.95 + max(0, y - 20) * 0.42)
    field(m, rnd, -26.2, -21.4, 30.4, 47, lambda x, y: 9.0 + (y - 30.4) * 0.85)


def flanks(m, rnd):
    """Columnas de los costados y de atrás."""
    field(m, rnd, 38.5, 47, -21, 3.5, lambda x, y: 2.2 + (x - 38.5) * 1.15 + 1.8 * math.sin(y * 0.4))
    field(m, rnd, -47, -39.6, -22, 8.5, lambda x, y: 2.4 + (-39.6 - x) * 1.1 + 1.8 * math.sin(y * 0.45 + 1))
    field(m, rnd, 25, 47, -47, -31, lambda x, y: None if x - y < 63 else 2.0 + (x - y - 63) * 0.42)
    field(m, rnd, -47, -25, -47, -31, lambda x, y: None if -x - y < 63 else 2.2 + (-x - y - 63) * 0.42)
    field(m, rnd, -17.6, 18, -47, -41.2, lambda x, y: 9.6 - abs(x) * 0.34 + (-41.2 - y) * 0.9)


# ---------------------------------------------------------------- obsidiana
def shards(m, rnd, c, s, lean=(0, 0), n=5, bright=0.3):
    """Racimo de obsidiana: esquirlas oscuras de filo morado."""
    c = V(*c)
    for k in range(n):
        a = k * 2.4 + rnd.uniform(-0.4, 0.4)
        open_ = 0 if k == 0 else rnd.uniform(0.3, 0.75)
        d = V(math.cos(a) * open_ + lean[0], math.sin(a) * open_ + lean[1], 1)
        L = s * (1 if k == 0 else rnd.uniform(0.4, 0.75))
        lit = k and rnd.random() < bright
        es.crystal(m, c + V(d.x, d.y, 0) * s * 0.12 - UP * 0.2, d, L * rnd.uniform(0.14, 0.18), L, VIOLET if lit else OBS, VIOLET[0 if lit else 1], sides=5, spin=rnd.random())


def obsidian(m, rnd):
    for t in (-1, 1):                                                       # las dos grandes que enmarcan el castillete
        x, y = 18.6 * t, 32.6
        for lean, L, r in (((0.08 * t, -0.02), 21, 2.7), ((0.42 * t, -0.1), 14, 2.0), ((-0.34 * t, -0.12), 12.5, 1.8), ((0.75 * t, -0.3), 8.5, 1.3), ((-0.7 * t, -0.45), 7.5, 1.2), ((0.1, -0.7), 8, 1.3)):
            d = V(lean[0], lean[1], 1)
            es.crystal(m, V(x, y, 0.2) + V(d.x, d.y, 0) * 2.2, d, r, L, OBS if L != 12.5 and L != 7.5 else VIOLET, VIOLET[0 if L == 12.5 or L == 7.5 else 1], sides=6, spin=0.4 * t)
        for k in range(4):
            shards(m, rnd, V(x, y, 0) + polar(-math.pi / 2 + (k - 1.5) * 0.75, 4.6), rnd.uniform(2.4, 3.6), (0, -0.2), 4, 0.5)
    for x, y, z, s in ((33.0, -15.0, 0, 5.2), (-33.5, -14.5, 0, 4.6), (31.5, -30.5, 0, 4.4), (-30.5, -30, 0, 5.0), (36.5, 6.5, 0, 4.2), (-23.6, 27.0, 0, 3.4), (12.6, -34.0, 0, 3.4), (-12.6, -34.0, 0, 3.4),
                       (37.2, 27.8, 0, 3.6), (30.0, 37.5, 13.4, 5.0), (41.0, 38.5, 14.6, 5.4), (43.4, 23.5, 8.0, 4.8), (-42.6, -6, 5.6, 4.6), (42.4, -8, 6.0, 5.0), (0.8, 40.5, 9.4, 4.2), (-9.8, 38, 8.2, 3.6), (9.6, 38.6, 8.6, 3.8)):
        shards(m, rnd, (x, y, z), s, (0, -0.08 if y > 0 else 0.08), 6)


# ---------------------------------------------------------------- lava
def curtain(m, rnd, x0, x1, top, low, y=0.0, back=2.4, step=0.78):
    """Cortina de lava facetada con la cara hacia -Y: hilos calientes, orillas que se enfrían."""
    n = max(3, round((x1 - x0) / step))
    rows = max(3, round((top - low) / 2.1))
    jx = [rnd.uniform(-0.2, 0.2) for _ in range(n + 1)]
    bump = [(-0.32 if k % 2 else 0.18) + rnd.uniform(-0.1, 0.1) for k in range(n + 1)]
    P = lambda k, r: V(x0 + (x1 - x0) * k / n + jx[k] * (0 < k < n), y + bump[k] - 0.55 * (r / rows) ** 3 + 0.16 * math.sin(k * 1.9 + r * 1.3), top + (low - top) * r / rows)
    # cada hilo lleva un solo color y se enfría a una altura distinta
    tone = [(COOL[0], COOL[1]) if k in (0, n - 1) else ((LAVA[1], LAVA[2]), (LAVA[0], LAVA[1]), (HOT[2], LAVA[0]), (HOT[1], HOT[2]), (LAVA[0], LAVA[1]))[(k + n) % 5] for k in range(n)]
    turn = [rnd.randint(rows // 3, rows) for _ in range(n)]
    for k in range(n):
        a, b = P(k, 0), P(k + 1, 0)
        m.face([a, b, V(b.x, y + back, top + 0.12), V(a.x, y + back, top + 0.12)], tone[k][0], UP)
        for r in range(rows):
            t = tone[k][r >= turn[k]]
            q = [P(k, r), P(k + 1, r), P(k + 1, r + 1), P(k, r + 1)]
            for f in ((q[0], q[1], q[2]), (q[0], q[2], q[3])) if (k + r) % 2 else ((q[0], q[1], q[3]), (q[1], q[2], q[3])):
                m.face(list(f), t, V(0, -1, 0))
    for k, s in ((0, -1), (n, 1)):
        for r in range(rows):
            a, b = P(k, r), P(k, r + 1)
            m.face([a, b, V(b.x, y + back, b.z), V(a.x, y + back, a.z)], COOL[1], V(s, 0, 0))


def pool(m, rnd, cx, cy, z, rx, ry, focus, n=18):
    """Charco de lava: más claro donde cae el chorro."""
    ring = lambda k, j: V(cx + math.cos(j * math.tau / n) * rx * k * (1 + (0.05 * math.sin(j * 2.3)) * (k == 1)), cy + math.sin(j * math.tau / n) * ry * k * (1 + (0.05 * math.cos(j * 3.1)) * (k == 1)), z)
    rings = [[ring(k, j + (0.5 if i % 2 else 0)) for j in range(n)] for i, k in enumerate((1.0, 0.74, 0.46, 0.2))]
    size = max(rx, ry)

    def cell(q):
        mid = sum(q, Vector()) / len(q)
        d = (mid - V(*focus, z)).length / size + rnd.uniform(-0.12, 0.12)
        m.face(q, HOT[1] if d < 0.3 else HOT[2] if d < 0.5 else LAVA[0] if d < 0.8 else LAVA[1] if d < 1.25 else COOL[0], UP)
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        for j in range(n):
            k = (j + 1) % n
            if i % 2 == 0:
                cell([a[j], a[k], b[j]])
                cell([a[k], b[k], b[j]])
            else:
                cell([a[j], a[k], b[k]])
                cell([a[j], b[k], b[j]])
    cell(rings[-1])


def crust(m, rnd, x, y, z, r):
    """Placa de roca que flota en la lava."""
    pts = [V(x, y, z) + polar(k * math.tau / 6 + rnd.uniform(-0.2, 0.2), r * rnd.uniform(0.75, 1.1)) for k in range(6)]
    es.loft(m, [[p - UP * 0.1 for p in pts], [V(x, y, z) + (p - V(x, y, z)) * 0.86 + UP * 0.26 for p in pts]], [ROCK], cap=(False, True))


LAKE = (-32.0, 17.5, 6.5, 6.2)
UPPER, LOWER = (-38.0, -31.0, 29.9), (-35.4, -28.6, 23.6)                    # x0, x1, y de cada salto


def ledges(m, rnd):
    g.ledge(m, rnd, -41.4, -27.8, 31.2, 50, 20.7)
    g.ledge(m, rnd, -39.6, -25.4, 24.9, 36, 10.7)
    for x0, x1, y, h in ((-47, -40.2, 27.5, 23.6), (-28.8, -25.4, 33.5, 22.4), (-47, -39.2, 14.5, 9.0)):
        g.ledge(m, rnd, x0, x1, y, 48, h)
    for s, (x0, x1, y), z in ((0, UPPER, 20.6), (1, LOWER, 10.6)):          # piedras a los lados de cada labio
        for x, q in ((x0 - 0.9, 1.5), (x1 + 0.9, 1.35)):
            es.boulder(m, rnd, (x, y + 1.7, z + 0.3), (q, q * 1.1, q), ROCK if s else RIM, 12, 0.12)
    cx, cy, rx, ry = LAKE
    for k in range(26):
        a = k * math.tau / 26
        x, y = cx + (rx + 0.5) * math.cos(a), cy + (ry + 0.5) * math.sin(a)
        if y > 23.6:
            continue
        s = rnd.uniform(0.8, 1.35)
        es.boulder(m, rnd, (x, y, 0.0), (s * 1.15, s, s * 0.72), (ROCK, RIM, STONE_D)[k % 3], 12, 0.12)
    for x, y in ((-38.6, 27.2), (-26.8, 27.0)):                             # orilla del charco de arriba
        es.boulder(m, rnd, (x, y, 10.8), (1.3, 2.0, 0.9), RIM, 12, 0.12)


def lava(m, rnd):
    cx, cy, rx, ry = LAKE
    pool(m, rnd, cx, cy, 0.24, rx, ry, (-32, 22.6))
    pool(m, rnd, -33.4, 27.6, 10.98, 5.6, 3.6, (-34.5, 29), 14)
    for x, y, r in ((-35.6, 15.2, 1.0), (-29.0, 14.4, 1.2), (-33.0, 13.2, 0.75), (-28.0, 18.4, 0.7), (-36.6, 19.2, 0.8), (-31.4, 16.4, 0.6)):
        crust(m, rnd, x, y, 0.24, r)
    for (x0, x1, y), z in ((LOWER, 0.24), (UPPER, 10.98)):                  # salpicadura al pie
        for k in range(7):
            q = rnd.uniform(0.5, 0.95)
            es.boulder(m, rnd, (x0 + (x1 - x0) * (k + 0.5) / 7, y - 0.75 + rnd.uniform(-0.25, 0.25), z), (q, q * 0.8, q * 0.65), HOT if k % 2 else LAVA, 9, 0.16)


def flow(m, rnd):
    curtain(m, rnd, UPPER[0], UPPER[1], 20.95, 10.9, UPPER[2])
    curtain(m, rnd, LOWER[0], LOWER[1], 11.05, 0.15, LOWER[2])
    for x, y, z, s in ((-36.0, 29.4, 17.2, 0.6), (-33.0, 29.4, 14.4, 0.5), (-33.4, 23.0, 7.4, 0.62), (-30.4, 23.0, 4.6, 0.52), (-31.8, 23.1, 9.0, 0.42)):
        es.boulder(m, rnd, (x, y, z), (s, s * 0.7, s * 0.9), ROCK, 10, 0.14)


def fissure(m, rnd, pts, w=0.34):
    """Grieta encendida en el piso, con labios de roca."""
    pts = [V(x, y, 0) for x, y in pts]
    rows = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s = V(-d.y, d.x, 0)
        k = 0.12 if i in (0, len(pts) - 1) else w * rnd.uniform(0.75, 1.3)
        rows.append([p + s * e + UP * z for e, z in ((k + 0.95, -0.75), (k + 0.4, 0.16), (k, 0.02), (-k, 0.02), (-k - 0.4, 0.16), (-k - 0.95, -0.75))])
    for a, b in zip(rows, rows[1:]):
        for i, t in ((0, ROCK[0]), (1, DEEP[0][1]), (2, None), (3, DEEP[0][1]), (4, ROCK[1])):
            m.face([a[i], a[i + 1], b[i + 1], b[i]], t or rnd.choice((HOT[2], LAVA[0], LAVA[1])), UP)
    for r, d in ((rows[0], pts[0] - pts[1]), (rows[-1], pts[-1] - pts[-2])):
        m.face(r, ROCK[1], d)


def fissures(m, rnd):
    for pts in ([(26.8, -11), (29.4, -9.6), (31.2, -10.8), (34, -8.6), (37.6, -9.4)], [(31.2, -10.8), (31.0, -13.2)], [(-26.8, -11.6), (-29.6, -9.6), (-32.4, -10.4), (-36.8, -8.2)],
                [(8.6, -28), (11.8, -29.4), (14.2, -28.2), (18.4, -30.6), (22.4, -29.6)], [(-8.6, -28.4), (-12.4, -27.6), (-15.4, -30.2), (-20.6, -29.0), (-24, -31.4)], [(-15.4, -30.2), (-16.2, -33.8)],
                [(-12.6, 28.2), (-8.4, 29.6), (-4.0, 28.0), (0.6, 29.6), (5.2, 28.2), (11.4, 29.4)], [(0.6, 29.6), (1.2, 31.4)], [(33.6, 13.2), (35.4, 15.8), (34.8, 19.2), (36.8, 22.4)],
                [(27.6, -20.6), (30.2, -21.8), (33, -20.4), (36.6, -22.4)], [(-27.4, -21), (-30.6, -20), (-33.6, -22), (-37, -20.8)]):
        fissure(m, rnd, pts)


def magma(m, rnd, c, r, div=2, gap=0.86):
    """Bola de magma: placas de roca separadas por grietas encendidas."""
    c, bm = V(*c), bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=div, radius=1)
    turn = Matrix.Rotation(rnd.uniform(0, 6), 3, 'Z') @ Matrix.Rotation(rnd.uniform(0, 6), 3, 'X')
    for f in bm.faces:
        p = [turn @ v.co for v in f.verts]
        mid = sum(p, Vector()) / 3
        m.face([c + q * r * 0.9 for q in p], rnd.choice((HOT[1], HOT[2], LAVA[0])), mid)
        plate = [c + (mid + (q - mid) * gap) * r for q in p]
        foot = [c + (mid + (q - mid) * gap) * r * 0.88 for q in p]
        m.face(plate, es.shade(rnd.choice((ROCK, STONE_D, OBS)), mid), mid)
        for i in range(3):
            k = (i + 1) % 3
            m.face([plate[i], plate[k], foot[k], foot[i]], COOL[1], (p[i] + p[k]) / 2 - mid)
    bm.free()


# ---------------------------------------------------------------- emblema, crisol y braseros
def emblem(m, rnd):
    """El núcleo: bola de magma en un marco hexagonal, delante de la rueda del castillete."""
    c, face = p1.WHEEL + V(0, -1.05, 0), (math.pi / 2, 0, 0)
    for r, h, y, trio in ((5.35, 0.7, 0.45, IRON), (4.75, 0.35, -0.2, GOLD), (4.3, 0.3, -0.45, IRON), (3.75, 0.12, -0.72, DEEP[1])):
        pu.disc(m, c + V(0, y, 0), r, h, trio, 6, face, math.pi / 6)
    for k in range(6):
        d = V(math.sin(k * math.pi / 3), 0, math.cos(k * math.pi / 3))
        es.gem(m, c + d * 5.0 + V(0, -0.4, 0), (0.42, 0.34, 0.42), GOLD, GOLD[0])
        e = V(math.sin((k + 0.5) * math.pi / 3), 0, math.cos((k + 0.5) * math.pi / 3))
        box(m, c + e * 3.5 + V(0, -0.85, 0), (0.85, 0.5, 1.5), BRONZE, 0.06, bottom=True, rot=(0, (k + 0.5) * math.pi / 3, 0))
    magma(m, rnd, c + V(0, -0.85, 0), 2.95)


def crucible(m, rnd):
    """Crisol al final del camino: la lava baja de la roca y lo llena."""
    c = V(0, -37.4, 0)
    es.lathe(m, [(3.3, 0), (3.3, 0.7), (2.7, 0.95), (2.3, 2.1), (2.7, 2.5)], [STONE_D, STONE, STONE, STONE], 8, math.pi / 8, c)
    es.lathe(m, [(1.5, 2.4), (3.0, 3.0), (3.7, 4.2), (3.85, 5.4), (4.15, 5.5), (4.15, 6.0), (3.55, 6.0), (3.4, 5.5)], [IRON, IRON, IRON, GOLD, GOLD, GOLD, DEEP[0]], 12, 0, c)
    es.lathe(m, [(3.74, 4.0), (3.96, 4.1), (3.98, 4.5), (3.8, 4.6)], [BRONZE] * 3, 12, 0, c)
    m.face([c + polar(k * math.tau / 12, 3.5, 5.62) for k in range(12)], LAVA[0], UP)
    m.face([c + V(0, -1.5, 0) + polar(k * math.tau / 9, 1.7, 5.66) for k in range(9)], HOT[1], UP)
    for k in range(4):                                                      # garras que lo sostienen
        a = math.pi / 4 + k * math.pi / 2
        t = Sc(m, tuple(c + polar(a, 3.3)), (0, 0, a - math.pi / 2), 1.0)
        box(t, (0, 0.25, 1.5), (1.1, 1.3, 3.0), STONE, 0.16)
        box(t, (0, 0.3, 3.1), (1.3, 1.5, 0.4), GOLD, 0.08, bottom=True)
        box(t, (0, 0.45, 4.2), (0.8, 0.6, 2.0), IRON, 0.08)
        es.gem(t, (0, 1.0, 1.7), (0.34, 0.2, 0.5), VIOLET, VIOLET[0])
    # caño de piedra por donde sale la lava
    box(m, (0, -42.6, 11.6), (4.6, 4.6, 1.2), STONE, 0.2, bottom=True)
    for s in (-1, 1):
        box(m, (s * 1.85, -42.4, 12.9), (1.0, 4.6, 1.7), STONE, 0.18)
        box(m, (s * 1.85, -40.0, 12.9), (1.16, 0.4, 1.86), GOLD, 0.06, bottom=True)
    box(m, (0, -43.6, 14.3), (5.4, 3.4, 1.2), STONE_D, 0.2, bottom=True)
    m.face([V(-1.4, -45, 12.0), V(1.4, -45, 12.0), V(1.4, -45, 13.8), V(-1.4, -45, 13.8)], DEEP[2][1], V(0, 1, 0))


def pour(m, rnd):
    curtain(pu.At(m, (0, -39.7, 0), (0, 0, math.pi)), rnd, -1.3, 1.3, 12.75, 5.6, 0.0, 5.0, 0.52)


def brazier(m, rnd):
    es.lathe(m, [(1.15, -0.1), (1.15, 0.5), (0.85, 0.7), (0.7, 2.3), (0.95, 2.6)], [STONE_D, STONE, STONE, STONE], 6, 0)
    es.lathe(m, [(0.7, 2.55), (1.35, 3.1), (1.6, 3.7), (1.75, 3.75), (1.75, 4.0), (1.45, 4.0), (1.35, 3.7)], [IRON, IRON, GOLD, GOLD, GOLD, DEEP[0]], 8, 0)
    m.face([polar(k * math.tau / 8, 1.4, 3.72) for k in range(8)], COOL[0], UP)
    for k in range(7):
        a = k * 2.4
        pu.nugget(m, polar(a, 0.18 + 0.13 * k, 3.7), 0.42, DEEP[0] if k % 2 else LAVA, rnd)
    for a, r, h, w, t in ((0, 0, 2.3, 0.55, LAVA), (0.6, 0.55, 1.5, 0.38, LAVA), (2.7, 0.6, 1.7, 0.4, LAVA), (4.6, 0.5, 1.3, 0.36, LAVA), (1.5, 0.35, 1.5, 0.3, HOT), (3.8, 0.4, 1.3, 0.28, HOT)):
        es.lathe(m, [(w * 0.6, 0), (w, h * 0.3), (0.0, h)], [t, t], 5, a * 7, polar(a, r, 3.75))


# ---------------------------------------------------------------- herrería y vagón
FORGE = ((-31.5, 4.2), 0.0, 1.55)


def forge(m, rnd):
    """La forja del puesto de Mejoras del spawn, sin toldo y más grande."""
    keep = {k: getattr(pu, k) for k in ("base", "frame_posts", "roof", "sign")}
    for k in keep:
        setattr(pu, k, lambda *a, **q: None)
    (x, y), yaw, s = FORGE
    t = Sc(m, (x, y, 0.05 - pu.FLOOR * s), (0, 0, yaw), s)
    pu.mejoras(t, rnd)
    pu.brasas(t, rnd)
    for k, f in keep.items():
        setattr(pu, k, f)
    for px in (0.2, 3.9):
        box(t, (px, 2.1, 2.75), (0.34, 0.34, 4.7), pu.WOOD)
        box(t, (px, 2.1, 5.15), (0.46, 0.46, 0.2), pu.GOLD, bottom=True)


def cargo(m, rnd):
    for x, y, z, r in ((-0.8, -1.35, 3.0, 0.82), (0.85, -1.0, 3.05, 0.76), (-0.75, 0.4, 3.1, 0.85), (0.8, 0.75, 3.0, 0.8), (-0.55, 1.7, 2.95, 0.68), (0.9, 1.85, 2.9, 0.6), (0.05, 0.1, 3.95, 0.95)):
        magma(m, rnd, (x, y, z), r, 1, 0.8)


# ---------------------------------------------------------------- armado
g.OUTCROPS = [(-35, -25.5, 4.6, 4.4), (35.5, -26, 4.8, 4.8)]
g.STONES = [(28, -7, 1.2), (-28.5, -15.5, 1.3), (9.5, -32, 1.1), (-9.5, -31.5, 1.1), (27.5, -17, 1.2), (-28, -24.5, 1.1), (23.5, -34.5, 1.3), (-22, -36, 1.3), (35.2, 2.0, 1.2), (-37.5, -17, 1.3), (14.5, 28.2, 1.0)]
g.SPIKES = [(36, -18, 1.6, 6.5), (20.5, -38, 1.6, 6.0), (-20, -39.5, 1.7, 6.5), (-38, -13.5, 1.5, 6.0)]
CART = c3.CART
LAMPS = [(-26.3, -9.5), (26.3, -26.3), (-26.3, -26.3), (4.6, -29.5), (-4.6, -29.5)]
BRAZIERS = [(22.4, 28.2), (-22.6, 23.4), (7.6, -35.8), (-7.6, -35.8), (26.6, -2.0)]
CRATES = [(-36.6, -2.6, 0.05, 0.08), (38.0, 19.0, -0.1, 0.3)]
BARRELS = [(-36.4, 0.4, 0.05), (-33.8, -3.2, 0.05), (36.4, 21.8, -0.1)]


def build(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert len(en.CELLS) <= 128, len(en.CELLS)
    for n, pick in (("Paleta", lambda c: c[0]), ("Mascara", lambda c: (c[1],) * 3), ("Rugosidad", lambda c: (c[2],) * 3)):
        en.image(n + "Basalto", pick, g.MODELS, n != "Paleta")
    sc = g.Scene(folder)
    walls, _, _ = ca.build(folder, sc.kit)
    for ob in walls:
        ob.name = ob.data.name = ob.name.replace("Can_Tramo", "P4_Pared")
        ob.data.materials.clear()
        ob.data.materials.append(sc.mats["Basalto"])
        ob.data.transform(Matrix.Scale(g.WS, 4))
        ob.location *= g.WS
        ob.location.z = -0.3
    for name, pal, make, seed in (("Tablado", "Puestos", p1.deck, 3), ("Brocal", "Puestos", p1.shaft, 4), ("Losas", "Puestos", g.paths, 5),
                                  ("Castillete", "Puestos", p1.tower, 6), ("Letrero", "Puestos", c3.sign, 7), ("Balde", "Puestos", p1.bucket, 8),
                                  ("Tunel", "Puestos", p1.tunnel, 10), ("Via", "Puestos", p1.rails, 11), ("Fragua", "Puestos", forge, 9),
                                  ("Techo", "Basalto", g.vault, 21), ("Estalactitas", "Basalto", g.hanging, 22), ("Suelo", "Basalto", g.ground, 23),
                                  ("Calzada", "Basalto", causeway, 24), ("Costados", "Basalto", flanks, 25), ("Obsidiana", "Basalto", obsidian, 26),
                                  ("Repisas", "Basalto", ledges, 27), ("Lava", "Basalto", lava, 28), ("ColadaFlujo", "Basalto", flow, 29),
                                  ("Grietas", "Basalto", fissures, 30), ("Rocas", "Basalto", g.boulders, 12), ("Nucleo", "Basalto", emblem, 31),
                                  ("Crisol", "Basalto", crucible, 32), ("ChorroFlujo", "Basalto", pour, 33)):
        sc.put(sc.mesh("P4_" + name, pal, make, seed))
    sc.put(sc.mesh("P4_Vagon", "Puestos", c3.cart, 1), CART)
    sc.put(sc.mesh("P4_Carga", "Basalto", cargo, 1), CART)
    va.LOW, va.HIGH = 0.75, 2.95
    posts = [sc.mesh("P4_Pilar_Linterna", "Jardin", lambda m, r: va.post_lantern(m)), sc.mesh("P4_Pilar_Cristal", "Jardin", lambda m, r: va.post_crystal(m))]
    seg = sc.mesh("P4_Baranda", "Jardin", lambda m, r: va.segment(m))
    for k in range(4):
        a = -k * math.pi / 2
        turn = Matrix.Rotation(a, 3, 'Z')
        for i in range(4):
            x = -2 * p1.PITCH + i * p1.PITCH
            sc.put(posts[i % 2], turn @ V(x, p1.RAIL, 0.24), a)
            sc.put(seg, turn @ V(x + p1.PITCH / 2, p1.RAIL, 0.24), a, (p1.PITCH / va.SPAN, 1, 1))
    for name, pal, make, places in (("P4_Caja", "Puestos", p1.crate, CRATES), ("P4_Barril", "Puestos", p1.barrel, [(*b, b[0] * 1.7) for b in BARRELS]),
                                    ("P4_Farol", "Jardin", lambda m, r: ja.lamp(m, r), [(*l, -0.05, 0) for l in LAMPS]),
                                    ("P4_Brasero", "Basalto", brazier, [(*b, -0.05, b[0]) for b in BRAZIERS])):
        me = sc.mesh(name, pal, make)
        for x, y, z, a in places:
            sc.put(me, (x, y, z), a)
    p1.reference(sc)
    for o in list(sc.ref.objects):
        if o.name.startswith(("REF_Cesped", "VagonGema")):
            bpy.data.objects.remove(o, do_unlink=True)
        elif o.name.startswith("REF_MINA"):
            o.data.body = "NÚCLEO VOLCÁNICO"
            bpy.context.view_layer.update()
            o.scale = tuple(s * 18.9 / o.dimensions.x for s in o.scale)
        elif o.name.startswith("REF_POZO"):
            o.data.body = "POZO 04"
    bpy.context.view_layer.update()
    return sc


FIRE = (1, 0.42, 0.13)
g.LIGHTS[:] = [(x, y, z, FIRE, e) for x, y, z, e in ((-33, 20, 14, 1300), (-32, 14, 3, 900), (-29, -0.5, 5, 450), (28, 4, 5, 350), (0, 15, 18, 450), (29, 22, 7, 600), (-15, 24, 8, 450), (16, 24, 8, 450), (0, -34, 9, 700))]
g.SHOTS.clear()
g.SHOTS.update({"frente": ((0, -32, 12), (0, 10, 7.5), 62), "atras": ((0, 18, 12), (0, -20, 6), 65), "lava": ((-8, 2, 9), (-32, 24, 8.5), 62), "fragua": ((-14, -12, 8), (-31, 5, 4), 52),
                "tunel": ((6, -4, 9), (29, 24, 8), 60), "nucleo": ((-4, -4, 9), (0, 30, 14), 62), "crisol": ((5, -17, 8), (-0.5, -40, 6.5), 58), "aerea": ((52, -66, 78), (0, 2, 0), 48)})

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    out = os.path.abspath(args[0])
    os.makedirs(out, exist_ok=True)
    scene = build(out)
    if "sinrevisar" not in args:
        g.check(scene)
    pick = [a.split("=")[1].split(",") for a in args if a.startswith("tomas=")]
    if "render" in args:
        names = pick[0] if pick else list(g.SHOTS)
        g.shoot(scene, names)
        for n in names:
            os.replace(os.path.join(out, "Entrada2_%s.png" % n), os.path.join(out, "Entrada4_%s.png" % n))
    if "guardar" in args:
        for img in bpy.data.images:
            if img.source == 'FILE' and not img.packed_file and os.path.exists(bpy.path.abspath(img.filepath)):
                img.pack()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "Pozo04_Fragua.blend"))
    if "export" in args:
        p1.export(scene, out, "P4_", "Entrada4")
