"""Entrada nueva del Pozo 5 (Glaciar Abisal): mismo escenario, con los modelos del spawn, hielo y nieve.

    blender -b --factory-startup -P tools/pozo05-iglu.py -- <carpeta de salida> [render] [tomas=a,b] [guardar] [export] [sinrevisar]

Usa las piezas de tools/pozo01-cantera.py, la cueva de pozo02-geoda.py y el vagón de pozo03-camara.py con otra paleta (Abisal,
nueva) y las mismas coordenadas: X a la derecha, Y hacia el castillete, Z arriba, piso de la plataforma en z = 0.
Ver "Diseño técnico - Entrada del Pozo 5 nueva".
"""
import bpy, math, os, random, sys, types
from mathutils import Matrix, Vector

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True

PALETTE = """PALETTE = '''
en.CELLS.clear()
en.ROCK = en.tones((78, 116, 184), (58, 90, 156), (42, 66, 124), rough=150)                 # hielo hondo
en.RIM = en.tones((124, 170, 226), (96, 140, 204), (70, 106, 170), rough=140)
en.PLATE = en.tones((236, 246, 255), (204, 226, 248), (160, 190, 230))        # nieve apretada
en.DEEP = [en.deeper(en.ROCK, k, (10, 16, 40)) for k in (0.72, 0.46, 0.24)]
en.AME = en.tones((86, 140, 255), (44, 88, 236), (26, 52, 184), glow=60, rough=45)           # zafiro
en.AME_D = en.tones((62, 112, 244), (36, 72, 208), (22, 44, 156), glow=40, rough=55)
en.AME_L = en.tones((214, 250, 255), (140, 228, 255), (88, 188, 244), glow=95, rough=40)     # hielo claro
en.TURQ = en.tones((140, 255, 236), (48, 232, 214), (20, 172, 186), glow=120, rough=45)      # criocristal
en.SILVER = en.tones((164, 216, 252), (118, 182, 240), (82, 140, 214), glow=20, rough=60)    # hielo de la cascada
en.TEMPLE = en.tones((226, 242, 255), (184, 214, 246), (140, 178, 226), rough=150)           # bloques del iglú
en.TEMPLE_D = en.tones((70, 98, 156), (54, 78, 132), (40, 58, 106))
en.MOSS = en.tones((250, 253, 255), (222, 237, 252), (178, 206, 240))         # nieve
en.BRONZE = en.tones((206, 132, 78), (170, 98, 58), (122, 68, 44), rough=110)
en.CLOTH = en.tones((255, 150, 62), (236, 108, 42), (178, 68, 38), rough=230)                # lona naranja
en.IRON = en.tones((84, 92, 122), (62, 68, 96), (42, 46, 72), rough=140)
en.GOLD = en.tones((255, 216, 124), (244, 174, 62), (196, 124, 44), glow=30, rough=80)
en.WOOD = en.tones((186, 128, 78), (146, 94, 56), (100, 62, 42))
en.WARM = en.tones((255, 226, 140), (255, 178, 78), (226, 116, 44), glow=200, rough=90)      # luz cálida
en.TIP, en.TIP_T = en.AME_L[0], en.TURQ[0]
'''
"""


def loader():
    with open(os.path.join(TOOLS, "pozo03-camara.py"), encoding="utf-8-sig") as f:
        src = f.read()
    a, b = src.index("PALETTE = '''"), src.index("def loader():")
    src = src[:a] + PALETTE + "\n\n" + src[b:]
    for old, new in (('"Camara"\', 0)', '"Abisal"\', 0)'), ("'P3_', 0)", "'P5_', 0)"), ("(0.92, 0.88, 0.86)", "(0.88, 0.9, 0.92)"),
                     ("p1.ar = pu.ar = spire(p1.GOLD)\nva.ar = spire(va.GOLD)\n", ""),
                     ("p1.COPPER, p1.NUGGET = pu.NUGGET, pu.FLAME", "p1.COPPER, p1.NUGGET = pu.SLATE[1], pu.SLATE[0]"),
                     ("    exec(compile(src, mod.__file__, \"exec\"), mod.__dict__)\n",
                      "    swap('length, AME if r > 0.55 else AME_D, TIP, sides', 'length, AME if r > 0.55 else TURQ, TIP if r > 0.55 else TIP_T, sides')\n"
                      "    swap('rnd.uniform(4, 9.5), True, RIM)', 'min(rnd.uniform(4, 9.5), max(2.2, z - 22.5)), True, (RIM, en.SILVER, AME_L)[len(done) % 3])')\n"
                      "    swap('rnd.uniform(3.5, 7)) for _ in range(20)', 'rnd.uniform(5, 10)) for _ in range(30)')\n"
                      "    exec(compile(src, mod.__file__, \"exec\"), mod.__dict__)\n")):
        assert src.count(old) == 1, old
        src = src.replace(old, new)
    mod = types.ModuleType("glaciar_base")
    mod.__file__ = os.path.join(TOOLS, "pozo03-camara.py")
    exec(compile(src, mod.__file__, "exec"), mod.__dict__)
    return mod


c3 = loader()
g, p1, en, pu, ja, es, va, ca = c3.g, c3.p1, c3.en, c3.pu, c3.ja, c3.es, c3.va, c3.ca
V, UP, polar, box, bar, Sc = p1.V, p1.UP, p1.polar, pu.box, pu.bar, p1.Sc
ROCK, RIM, PLATE, DEEP, SAPH, SAPH_D, CLEAR = en.ROCK, en.RIM, en.PLATE, en.DEEP, en.AME, en.AME_D, en.AME_L
CRYO, ICE, BRICK, BRICK_D, SNOW, BRONZE, CLOTH, IRON, GOLD, WOOD, WARM = en.TURQ, en.SILVER, en.TEMPLE, en.TEMPLE_D, en.MOSS, en.BRONZE, en.CLOTH, en.IRON, en.GOLD, en.WOOD, en.WARM

# los cristales del letrero, el túnel y la baranda se apuntan aquí y salen en una malla aparte, con los colores del glaciar
SPIRES = {"p1": [], "va": []}


def note(key):
    def crystal(m, foot, d, r, length, sides=6, spin=0.0):
        assert type(m).__name__ == "Mesh", type(m)
        SPIRES[key].append((Vector(foot), Vector(d), r, length, sides, spin))
    return types.SimpleNamespace(crystal=crystal)


p1.ar, va.ar = note("p1"), note("va")
POSTS = [(-k * math.pi / 2, -2 * p1.PITCH + i * p1.PITCH) for k in range(4) for i in (1, 3)]


def spires(m, rnd):
    for foot, d, r, length, sides, spin in SPIRES["p1"]:
        t = SAPH if r > 0.33 else CRYO
        es.crystal(m, foot, d, r, length, t, CLEAR[0] if t is SAPH else CRYO[0], sides=sides, spin=spin)
    for a, x in POSTS:
        turn = Matrix.Rotation(a, 3, 'Z')
        for foot, d, r, length, sides, spin in SPIRES["va"]:
            t = SAPH if r > 0.2 else CRYO
            es.crystal(m, turn @ (V(x, p1.RAIL, 0.24) + foot), turn @ d, r, length, t, CLEAR[0] if t is SAPH else CRYO[0], sides=sides, spin=spin)


# ---------------------------------------------------------------- nieve
def pad(m, rnd, x0, x1, y0, y1, z, h=0.5, drip=0.5, step=1.1):
    """Capa de nieve sobre una superficie: borde de abajo con gotas y canto redondeado."""
    nx, ny = max(2, round((x1 - x0) / step)), max(1, round((y1 - y0) / step))
    edge = [(x0 + (x1 - x0) * k / nx, y0) for k in range(nx)] + [(x1, y0 + (y1 - y0) * k / ny) for k in range(ny)]
    edge += [(x1 - (x1 - x0) * k / nx, y1) for k in range(nx)] + [(x0, y1 - (y1 - y0) * k / ny) for k in range(ny)]
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    low = [z - (rnd.uniform(0.6, 1) if k % 2 else rnd.uniform(0, 0.3)) * drip for k in range(len(edge))]
    push = lambda e: [V(x + math.copysign(min(e, abs(x - cx)) if e < 0 else e, x - cx) * (abs(x - cx) > 1e-6), y + math.copysign(e, y - cy) * (abs(y - cy) > 1e-6), 0) for x, y in edge]
    a, b, c = push(0.16), push(0.2), push(-0.22)
    rings = [[V(p.x, p.y, w) for p, w in zip(a, low)], [V(p.x, p.y, z + h * 0.5) for p in b], [V(p.x, p.y, z + h) for p in c]]
    es.loft(m, rings, [(SNOW[1], SNOW[1], SNOW[2]), (SNOW[0], SNOW[0], SNOW[1])], cap=(False, False))
    m.face(rings[-1], SNOW[0], UP)


def icicle(m, rnd, x, y, z, length, r=0.2, trio=None):
    es.lathe(m, [(0.02, z - length), (r * 0.55, z - length * 0.5), (r, z)], [trio or CLEAR] * 2, 5, rnd.random(), V(x, y, 0))


def mound(m, rnd, x, y, r, h, z=-0.15):
    es.boulder(m, rnd, (x, y, z), (r, r * rnd.uniform(0.7, 0.95), h), SNOW, 14, 0.07)


def drifts(m, rnd):
    for x, y, r, h in ((-26.8, -15.5, 2.6, 0.9), (31, -8.5, 2.8, 1.0), (34.5, -17, 3.4, 1.3), (-34, -13, 3.2, 1.2), (12.5, -29.6, 2.6, 0.8), (-13, -30.2, 2.8, 0.9), (24.5, -31.5, 3.2, 1.2), (-25, -31, 3.0, 1.1),
                       (-9.5, 29.2, 2.8, 0.9), (6.5, 29.6, 3.0, 1.0), (36.5, 13.0, 2.8, 1.1), (36.8, 27.5, 3.0, 1.4), (20.6, 28.6, 2.2, 0.9), (-23.4, 13.6, 1.8, 0.7), (-40.0, 9.5, 3.0, 1.4), (-38.8, -8.8, 3.0, 1.3), (32.8, 0.2, 2.0, 0.8)):
        mound(m, rnd, x, y, r, h)
        mound(m, rnd, x + r * 0.9, y - r * 0.35, r * 0.55, h * 0.6)


def topping(m, rnd):
    """Nieve sobre el castillete y el túnel, con carámbanos."""
    for t in (-1, 1):
        x0, x1 = sorted((5.2 * t, 12.5 * t))
        pad(m, rnd, x0, x1, 20.65, 22.35, 18.7, 0.55, 0.45)
        for k, L in enumerate((1.5, 0.9, 1.9, 1.1)):
            icicle(m, rnd, t * (5.4 + 0.75 * k), 20.8, 17.15, L, 0.2)
        for y in (21.4, 26.6):
            for s in (-1, 1):
                mound(m, rnd, 16 * t + s * 1.5, y - 1.2, 1.1, 0.7, 0.1)
    pad(m, rnd, 29 - 6.8, 29 + 6.8, 25.2, 28.0, 12.12, 0.7, 0.6)
    for x, L in ((-6.2, 1.5), (-5.3, 0.9), (-4.3, 1.8), (-3.2, 1.0), (3.0, 1.2), (4.1, 1.9), (5.2, 1.0), (6.1, 1.6)):
        icicle(m, rnd, 29 + x, 25.35, 11.6, L, 0.24)


# ---------------------------------------------------------------- bloques de hielo (seracs)
def serac(m, rnd, x, y, r, h, lean=(0.0, 0.0), ice=None):
    n, spin = rnd.choice((5, 6, 6)), rnd.uniform(0, 6)
    pts = [(spin + k * math.tau / n + rnd.uniform(-0.16, 0.16), r * rnd.uniform(0.86, 1.12)) for k in range(n)]
    at = lambda k, z, j=0: [V(x + lean[0] * z, y + lean[1] * z, z) + polar(a, q * k) for a, q in pts]
    a, b = h * rnd.uniform(0.28, 0.42), h * rnd.uniform(0.6, 0.76)
    t = ice or rnd.choice((RIM, RIM, ROCK, ICE))
    low = {id(RIM): ROCK, id(ROCK): BRICK_D, id(ICE): RIM}.get(id(t), RIM)
    es.loft(m, [at(1.06, -0.6), at(1.0, a), at(1.03, a + 0.25), at(0.96, b), at(0.9, h)], [low, CLEAR if rnd.random() < 0.25 else t, t, t])
    c = V(x + lean[0] * h, y + lean[1] * h, 0)
    lip = [c + polar(p, q * 1.0, h - (rnd.uniform(0.7, 1.3) if k % 2 else rnd.uniform(0.1, 0.4))) for k, (p, q) in enumerate(pts)]
    ring = lambda k, z: [c + polar(p, q * k, z) for p, q in pts]
    es.loft(m, [ring(0.86, h - 0.05), lip, ring(1.04, h + 0.3), ring(0.84, h + 0.75), ring(0.45, h + 0.95)], [SNOW, (SNOW[1], SNOW[1], SNOW[2]), SNOW, SNOW], cap=(False, True))


def seracs(m, rnd):
    J = lambda s: rnd.uniform(-s, s)
    for y, h0, n, r in ((33.6, 3.2, 8, 2.7), (38.2, 7.4, 8, 3.1), (43.4, 12.6, 7, 3.7)):          # detrás del castillete, en gradas
        for k in range(n):
            x = -19.5 + 41 * k / (n - 1)
            if y < 34 and abs(abs(x) - 18.6) < 3:
                continue
            serac(m, rnd, x + J(0.5), y + J(0.7), r, h0 + abs(x) * 0.12 + J(1.6), (J(0.03), -0.02))
    for x, y, r, h in ((24.5, 37.5, 3.2, 14.6), (30.4, 38.6, 3.4, 16.4), (36.4, 37.6, 3.3, 14.2), (42.4, 37.0, 3.6, 17.0), (27.5, 43.5, 3.8, 20.5), (35.0, 43.8, 3.9, 19.0), (42.5, 43.4, 4.0, 21.5),
                       (41.6, 30.4, 3.2, 9.6), (42.6, 24.4, 3.2, 7.4), (41.4, 18.4, 3.0, 5.0), (45.4, 27.5, 3.0, 12.4), (45.2, 20.6, 3.2, 10.0), (44.8, 13.8, 3.2, 7.6),
                       (41.4, -1.5, 3.0, 4.6), (44.6, 3.4, 3.2, 8.2), (45.0, -4.2, 3.3, 9.8), (42.0, -9.4, 3.2, 6.4), (45.4, -12.8, 3.4, 11.4), (41.8, -17.8, 3.1, 5.2),
                       (41.5, -34.5, 3.8, 8.0), (36.5, -39.5, 3.8, 9.0), (43.0, -42.0, 4.2, 14.0), (29.5, -42.5, 3.6, 7.0), (23.0, -43.2, 3.4, 9.4), (16.5, -42.6, 3.5, 6.2),
                       (-41.5, -34.0, 3.8, 9.0), (-36.0, -39.6, 3.8, 8.0), (-43.0, -42.0, 4.2, 14.6), (-29.5, -42.6, 3.6, 9.0), (-23.0, -43.0, 3.4, 6.6), (-16.5, -42.4, 3.5, 8.6),
                       (-42.4, 3.6, 3.2, 8.4), (-45.4, -2.6, 3.4, 11.6), (-42.2, -6.8, 3.0, 5.6), (-45.0, -11.8, 3.4, 9.2), (-41.8, -17.4, 3.1, 4.8), (-45.2, 9.8, 3.4, 13.2),
                       (-9.0, -45.0, 3.4, 10.5), (-3.0, -46.0, 3.4, 12.5), (3.4, -46.0, 3.4, 11.6), (9.4, -45.0, 3.4, 9.6)):
        serac(m, rnd, x, y, r, h, (J(0.03), J(0.03)))


# ---------------------------------------------------------------- cristales
def cluster(m, rnd, c, s, n=6, main=None, lean=(0, 0)):
    c, main = V(*c), main or SAPH
    for k in range(n):
        a, open_ = k * 2.4 + rnd.uniform(-0.4, 0.4), 0 if k == 0 else rnd.uniform(0.35, 0.8)
        d = V(math.cos(a) * open_ + lean[0], math.sin(a) * open_ + lean[1], 1)
        L = s * (1 if k == 0 else rnd.uniform(0.4, 0.75))
        t = main if k % 3 != 1 else (CRYO if main is SAPH else SAPH)
        es.crystal(m, c + V(d.x, d.y, 0) * s * 0.12 - UP * 0.2, d, L * rnd.uniform(0.14, 0.18), L, t, CRYO[0] if t is CRYO else CLEAR[0], sides=6, spin=rnd.random())


def gems(m, rnd):
    for t in (-1, 1):                                                       # los dos racimos que enmarcan el castillete
        x, y = 18.8 * t, 33.0
        for lean, L, r, c in (((0.08 * t, -0.02), 21, 2.8, SAPH), ((0.44 * t, -0.1), 14, 2.0, CRYO), ((-0.34 * t, -0.12), 13, 1.8, CRYO), ((0.78 * t, -0.3), 8.5, 1.3, SAPH),
                              ((-0.72 * t, -0.45), 7.5, 1.2, SAPH), ((0.1, -0.72), 8, 1.3, CRYO)):
            d = V(lean[0], lean[1], 1)
            es.crystal(m, V(x, y, 0.2) + V(d.x, d.y, 0) * 2.2, d, r, L, c, CLEAR[0] if c is SAPH else CRYO[0], sides=6, spin=0.4 * t)
        for k in range(4):
            p = V(x, y, 0) + polar(-math.pi / 2 + (k - 1.5) * 0.75, 4.8)
            cluster(m, rnd, p, rnd.uniform(2.4, 3.4), 4, CRYO if k % 2 else SAPH, (0, -0.2))
            mound(m, rnd, p.x, p.y, 1.5, 0.6)
    for x, y, z, s, t in ((33.0, -13.4, 0, 4.4, 0), (-32.2, -16.6, 0, 4.2, 1), (32.0, -29.5, 0, 4.4, 1), (-31.5, -29.5, 0, 4.8, 0), (36.6, 6.2, 0, 3.8, 0), (13.2, -34.4, 0, 3.6, 0), (-13.6, -34.8, 0, 3.4, 1),
                          (37.0, 23.4, 0, 3.4, 1), (-0.6, 31.0, 0, 3.2, 1), (9.6, 32.0, 0, 3.0, 0), (-10.6, 32.2, 0, 3.4, 0), (-23.0, 22.4, 0, 3.2, 1), (-39.4, 12.8, 0, 3.8, 0), (-20.6, -31.5, 0, 2.6, 1), (22.0, -29.2, 0, 2.4, 0)):
        cluster(m, rnd, (x, y, z), s, 6, CRYO if t else SAPH, (0, -0.08 if y > 0 else 0.08))
        mound(m, rnd, x, y, s * 0.42, 0.55)


# ---------------------------------------------------------------- cascada congelada
FALLS = ((-39.6, -27.2, 21.4, 7.2, 0.0), (-39.0, -28.0, 26.6, 14.2, 7.0), (-38.2, -29.0, 31.8, 21.4, 14.0))    # x0, x1, y, alto, pie


def strand(m, rnd, x, y, w, top, low, trio, free=False):
    """Hilo de hielo: panzudo, pegado abajo o terminado en punta."""
    n, spin = 6, rnd.uniform(0, 1)
    H = top - low
    prof = [(0.8, 0), (1.0, 0.12), (0.82, 0.38), (1.02, 0.58), (0.86, 0.8), (1.25, 1.0)] if not free else [(0.85, 0), (1.0, 0.15), (0.72, 0.5), (0.4, 0.8), (0.03, 1.0)]
    es.loft(m, [[V(x, y, top - H * f) + V(math.cos(spin + k * math.tau / n) * w * q, math.sin(spin + k * math.tau / n) * w * q * 0.8, 0) for k in range(n)] for q, f in prof], [trio] * (len(prof) - 1))


def falls(m, rnd):
    for i, (x0, x1, y, h, low) in enumerate(FALLS):
        g.ledge(m, rnd, x0 - 1.6, x1 + 1.6, y + 0.9, 48, h, low - 0.6)
        n = 11 - i
        for k in range(n):
            x = x0 + (x1 - x0) * (k + 0.5) / n
            strand(m, rnd, x, y + rnd.uniform(-0.1, 0.35), (x1 - x0) / n * 0.66, h + 0.1, low - 0.1, (ICE, CLEAR, ICE, RIM)[(k * 3 + i) % 4])
        for k in range(n - 1):                                              # por delante, puntas que no llegan
            x = x0 + (x1 - x0) * (k + 1) / n + rnd.uniform(-0.2, 0.2)
            strand(m, rnd, x, y - 0.75, rnd.uniform(0.28, 0.45), h + 0.15, h - (h - low) * rnd.uniform(0.3, 0.75), CLEAR if k % 2 else ICE, True)
        pad(m, rnd, x0 - 1.9, x1 + 1.9, y - 1.0, y + 4.6, h + 0.05, 0.6, 0.7, 1.2)
        for k in range(n):                                                  # pie de cada salto
            x = x0 + (x1 - x0) * (k + 0.5) / n
            q = rnd.uniform(0.6, 1.0)
            es.boulder(m, rnd, (x, y - 0.9, low + (0.7 if i else 0.05)), (q, q * 0.8, q * 0.6), (CLEAR, ICE, SNOW)[k % 3], 10, 0.14)
    for x, y, r, h in ((-43.6, 25.0, 3.4, 17.5), (-43.8, 18.6, 3.2, 11.0), (-24.4, 31.6, 2.9, 15.0), (-25.0, 26.2, 2.4, 9.0), (-44.0, 32.0, 3.6, 24.0), (-25.0, 37.6, 3.2, 21.0)):
        serac(m, rnd, x, y, r, h, (0, 0))
    for x, y, z, s, t in ((-40.2, 23.2, 7.6, 3.0, 1), (-27.4, 28.4, 14.8, 3.0, 0), (-39.6, 34.0, 21.8, 3.6, 0), (-28.8, 34.2, 21.8, 3.2, 1)):
        cluster(m, rnd, (x, y, z), s, 5, CRYO if t else SAPH, (0, -0.25))


LAKE = (-32.6, 16.2, 7.0, 4.6)


def lake(m, rnd):
    """Laguna helada al pie de la cascada, con placas partidas y orilla de nieve."""
    cx, cy, rx, ry = LAKE
    n = 16
    ring = lambda k, o=0.0: [V(cx + math.cos((j + o) * math.tau / n) * rx * k, cy + math.sin((j + o) * math.tau / n) * ry * k, 0.06) for j in range(n)]
    rings = [ring(1.05), ring(0.72, 0.5), ring(0.4)]
    ice = lambda: rnd.choice((ICE[0], ICE[1], ICE[1], CLEAR[2], RIM[0]))
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        for j in range(n):
            k = (j + 1) % n
            for q in ((a[j], a[k], b[j]), (a[k], b[k], b[j])) if i == 0 else ((a[j], a[k], b[k]), (a[j], b[k], b[j])):
                m.face(list(q), ice(), UP)
    m.face(rings[-1], CLEAR[2], UP)
    for x, y, r in ((-36.0, 15.6, 1.2), (-33.4, 13.8, 0.9), (-29.4, 15.0, 1.3), (-31.8, 17.4, 1.1), (-35.2, 18.2, 0.8), (-28.2, 17.8, 0.8)):
        pts = [V(x, y, 0) + polar(k * math.tau / 5 + rnd.uniform(-0.25, 0.25), r * rnd.uniform(0.8, 1.15)) for k in range(5)]
        tilt = V(rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12), 0)
        es.loft(m, [[p + UP * 0.0 for p in pts], [p + UP * (0.34 + (p - V(x, y, 0)).dot(tilt)) for p in pts]], [(BRICK[0], CLEAR[2], ICE[2])], cap=(False, True))
    for k in range(20):
        a = k * math.tau / 20
        x, y = cx + (rx + 0.5) * math.cos(a), cy + (ry + 0.4) * math.sin(a)
        if y > 20:
            continue
        s = rnd.uniform(0.9, 1.4)
        es.boulder(m, rnd, (x, y, 0), (s * 1.2, s, s * 0.6), SNOW if k % 3 else RIM, 12, 0.1)


# ---------------------------------------------------------------- campamento
TENT = ((-33.4, 5.2, 0.06), 0.95)


def both(m, pts, t_out, t_in, out):
    m.face(list(pts), t_out, out)
    m.face([p - out.normalized() * 0.06 for p in pts], t_in, -out)


def tent(m, rnd):
    t = pu.At(m, TENT[0], (0, 0, TENT[1]))
    W, D, E, H = 4.7, 4.3, 1.7, 6.6
    for s in (-1, 1):
        slope = V(s * (H - E), 0, W)
        for k in range(6):                                                  # techo a franjas
            y0, y1 = -D - 0.35 + (2 * D + 0.7) * k / 6, -D - 0.35 + (2 * D + 0.7) * (k + 1) / 6
            e = V(s * (W + 0.55), 0, E - 0.55 * (H - E) / W)
            both(t, [V(0, y0, H), V(0, y1, H), V(e.x, y1, e.z), V(e.x, y0, e.z)], CLOTH[0] if k % 2 else CLOTH[1], CLOTH[2], slope)
        both(t, [V(s * W, -D, 0), V(s * W, D, 0), V(s * W, D, E), V(s * W, -D, E)], CLOTH[1], CLOTH[2], V(s, 0, 0))
        # lona de adelante, abierta en el medio, con el borde enrollado
        both(t, [V(s * W, -D, 0), V(s * W, -D, E), V(0, -D, H), V(0, -D, H - 1.2), V(s * 2.5, -D, 0)], CLOTH[0], CLOTH[2], V(0, -1, 0))
        bar(t, (s * 2.5, -D - 0.1, 0.05), (0, -D - 0.1, H - 1.2), 0.24, (SNOW[1], CLOTH[0], CLOTH[1]), 5)
        bar(t, (s * (W + 0.62), -D - 0.42, E - 0.62), (-s * 0.55, -D - 0.42, H + 0.58), 0.15, WOOD, 5)      # palos cruzados
        bar(t, (s * (W + 0.62), D + 0.42, E - 0.62), (-s * 0.55, D + 0.42, H + 0.58), 0.15, WOOD, 5)
        for y in (-D - 0.3, 0, D + 0.3):                                    # vientos y estacas
            bar(t, (s * (W + 0.5), y, E - 0.5), (s * (W + 1.9), y, 0.15), 0.05, PLATE, 3)
            bar(t, (s * (W + 1.8), y, -0.1), (s * (W + 2.0), y, 0.55), 0.1, WOOD, 4)
        # nieve en la mitad de arriba
        n = 9
        N = V(s * (H - E), 0, W).normalized()
        P = lambda k, f, u: V(s * W * f, -D - 0.45 + (2 * D + 0.9) * k / n, H - (H - E) * f) + N * u
        f = [0.62 + (0.16 if k % 2 else -0.08) + rnd.uniform(-0.05, 0.05) for k in range(n + 1)]
        for k in range(n):
            a, b, c, d = P(k, 0, 0.36), P(k + 1, 0, 0.36), P(k + 1, f[k + 1], 0.24), P(k, f[k], 0.24)
            for p in (a, b):
                p.x = 0
                p.z = H + 0.44
            t.face([a, b, c, d], SNOW[0] if s < 0 or k % 3 else SNOW[1], N)
            t.face([d, c, P(k + 1, f[k + 1] + 0.02, -0.02), P(k, f[k] + 0.02, -0.02)], SNOW[2], V(s, 0, -0.4))
        for y, k, q in ((-D - 0.45, 0, -1), (D + 0.45, n, 1)):
            t.face([V(0, y, H + 0.44), P(k, f[k], 0.24), P(k, f[k], -0.05), V(0, y, H - 0.05)], SNOW[1], V(0, q, 0))
    both(t, [V(-W, D, 0), V(W, D, 0), V(W, D, E), V(0, D, H), V(-W, D, E)], CLOTH[1], CLOTH[2], V(0, 1, 0))
    t.face([V(-W, -D, 0.05), V(W, -D, 0.05), V(W, D, 0.05), V(-W, D, 0.05)], WOOD[1], UP)
    # adentro: saco de dormir, almohada y farol
    box(t, (1.7, 0.9, 0.4), (2.2, 5.2, 0.7), SAPH_D, 0.2)
    box(t, (1.7, 2.7, 0.9), (1.8, 1.1, 0.5), SNOW, 0.14)
    box(t, (1.7, -0.6, 0.86), (2.3, 1.4, 0.26), PLATE, 0.08)
    lamp(t, (0, -2.6, 5.3), 1.7)


def lamp(m, p, s):
    t = Sc(m, p, s=s)
    bar(t, (0, 0, 0.5), (0, 0, 0), 0.03, IRON, 3)
    es.lathe(t, [(0.1, -0.78), (0.24, -0.7), (0.22, -0.66)], [GOLD, GOLD], 6)
    es.lathe(t, [(0.18, -0.68), (0.24, -0.24)], [WARM], 6)
    es.lathe(t, [(0.32, -0.26), (0.3, -0.2), (0.05, 0.04)], [IRON, IRON], 6)


def camp(m, rnd):
    tent(m, rnd)
    # mesa de muestras
    t = pu.At(m, (-34.0, -2.9, 0.06), (0, 0, 0.12))
    box(t, (0, 0, 2.3), (6.2, 2.5, 0.3), WOOD, 0.07, bottom=True)
    for x in (-2.6, 2.6):
        for y in (-0.9, 0.9):
            box(t, (x, y, 1.1), (0.34, 0.34, 2.2), WOOD)
        box(t, (x, 0, 0.8), (0.24, 1.6, 0.24), WOOD, bottom=True)
    cluster(t, rnd, (-1.5, 0.1, 2.55), 1.9, 6, CRYO)
    cluster(t, rnd, (0.6, 0.35, 2.55), 1.3, 5, SAPH)
    box(t, (0.75, -0.75, 2.5), (1.5, 0.9, 0.08), SNOW, rot=(0, 0, 0.2))        # mapa
    lamp(t, (2.4, 0.2, 3.72), 1.5)
    # teodolito
    t = pu.At(m, (-27.6, -2.6, 0.06), (0, 0, -0.5))
    for k in range(3):
        bar(t, polar(k * math.tau / 3 + 0.5, 1.35), V(0, 0, 3.5), 0.12, WOOD, 4)
    es.lathe(t, [(0.5, 3.35), (0.55, 3.6), (0.3, 3.75), (0.22, 4.1)], [GOLD, GOLD, IRON], 8)
    a, b = V(0.35, 1.25, 4.05), V(-0.35, -1.25, 4.65)
    d = (b - a).normalized()
    for p, q, r, c in ((a, b, 0.34, GOLD), (b - d * 0.1, b + d * 0.45, 0.44, IRON), (a - d * 0.4, a, 0.22, IRON), (a + d * 0.9, a + d * 1.15, 0.41, BRONZE)):
        es.rod(m := t, p, q, r, r, [c][0], 8, cap=(True, True))
    es.lathe(pu.At(t, b + d * 0.46, (math.pi / 2 - 0.23, 0, math.atan2(d.y, d.x) + math.pi / 2)), [(0.34, 0), (0, 0.02)], [CLEAR], 8)


def bonfire(m, rnd):
    """Fogata delante de la tienda."""
    c = V(-27.4, 1.6, 0.06)
    for k in range(9):
        a = k * math.tau / 9
        es.boulder(m, rnd, c + polar(a, 1.35, 0.1), (0.42, 0.42, 0.34), IRON if k % 2 else BRICK_D, 9, 0.12)
    for k in range(5):
        a = k * math.tau / 5
        bar(m, c + polar(a, 1.05, 0.12), c + polar(a + 0.3, 0.12, 1.15), 0.17, WOOD, 5)
    for a, r, h, w, t in ((0, 0, 2.3, 0.5, CLOTH), (0.6, 0.45, 1.5, 0.34, CLOTH), (2.7, 0.5, 1.7, 0.36, CLOTH), (4.6, 0.42, 1.3, 0.32, CLOTH), (1.5, 0.4, 1.5, 0.28, WARM), (3.8, 0.42, 1.3, 0.26, WARM), (5.4, 0.3, 1.8, 0.28, WARM)):
        es.lathe(m, [(w * 0.6, 0), (w, h * 0.3), (0.0, h)], [(WARM if t is WARM else (WARM[1], WARM[2], WARM[2]))] * 2, 5, a * 7, c + polar(a, r, 0.25))


# ---------------------------------------------------------------- iglú, trineo y muñeco de nieve
IG, IR = V(0, -39.0, -0.1), 6.0


def igloo(m, rnd):
    rows, half = 6, 0.5
    S = lambda a, f, r: IG + V(math.cos(a) * math.cos(f), math.sin(a) * math.cos(f), math.sin(f)) * r
    front, span = math.pi / 2, 0.42
    for i in range(rows):
        f0, f1 = i * math.pi / 2 / (rows + 0.35), (i + 1) * math.pi / 2 / (rows + 0.35)
        n = max(5, round(18 * math.cos((f0 + f1) / 2)))
        for k in range(n):
            a0, a1 = ((k + 0.5 * (i % 2)) * math.tau / n, (k + 1 + 0.5 * (i % 2)) * math.tau / n)
            q = [S(a0, f0, IR), S(a1, f0, IR), S(a1, f1, IR), S(a0, f1, IR)]
            c = sum(q, Vector()) / 4
            N = (c - IG).normalized()
            top = [c + (p - c) * 0.93 + N * rnd.uniform(0.02, 0.1) for p in q]
            top = [p + (c - p) * 0.05 for p in top]
            tone = BRICK if rnd.random() < 0.75 else (ICE[0], ICE[1], ICE[2])
            m.face(top, es.shade(tone, N), N)
            for e in range(4):
                j = (e + 1) % 4
                foot = [c + (p - c) * 0.99 - N * 0.3 for p in (q[e], q[j])]
                o = (q[e] + q[j]) / 2 - c
                m.face([top[e], top[j], foot[1], foot[0]], RIM[1] if o.z > 0 else ROCK[0], o + N * 0.4)
    n = 12                                                                  # gorro de nieve
    caps = [[S(k * math.tau / n, 1.02 - (rnd.uniform(0.1, 0.2) if k % 2 else 0), IR + 0.02) for k in range(n)]] + [[S(k * math.tau / n, f, IR + e) for k in range(n)] for f, e in ((1.06, 0.3), (1.3, 0.42))]
    es.loft(m, caps, [(SNOW[1], SNOW[1], SNOW[2]), SNOW], cap=(False, True))
    # túnel de entrada, de dovelas
    R, y0, y1, n, sp = 2.35, IG.y + IR - 1.3, IG.y + IR + 2.5, 9, 0.9
    yg = IG.y + IR + 0.12                                                   # la luz tapa los bloques que quedan dentro del arco
    A = lambda a, r, y: V(math.cos(a) * r, y, sp + math.sin(a) * r)
    for r in range(2):
        ya, yb = y0 + (y1 - y0) * r / 2, y0 + (y1 - y0) * (r + 1) / 2
        o = 0.12 * r
        for k in range(n):
            a, b = k * math.pi / n + 0.015, (k + 1) * math.pi / n - 0.015
            d = polar((a + b) / 2, 1)
            d = V(d.x, 0, d.y)
            t = BRICK if (k + r) % 2 else (BRICK[1], BRICK[1], BRICK[2])
            m.face([A(a, R + 0.75 + o, ya), A(b, R + 0.75 + o, ya), A(b, R + 0.75 + o, yb - 0.05), A(a, R + 0.75 + o, yb - 0.05)], es.shade(t, d), d)
            m.face([A(a, R, yb), A(b, R, yb), A(b, R + 0.75 + o, yb - 0.05), A(a, R + 0.75 + o, yb - 0.05)], BRICK[0] if (k + r) % 2 else BRICK[1], V(0, 1, 0))
            m.face([A(a, R, yg), A(b, R, yg), A(b, R, y1), A(a, R, y1)], ICE[2] if r == 0 else ROCK[0], -d) if r == 0 else None
        for s in (-1, 1):
            box(m, (s * (R + 0.375 + o / 2), (ya + yb) / 2, sp / 2 - 0.05), (0.75 + o, yb - ya, sp + 0.1), BRICK)
    for k in range(n):                                                      # junta oscura detrás de las dovelas
        a, b = k * math.pi / n, (k + 1) * math.pi / n
        d = V(math.cos((a + b) / 2), 0, math.sin((a + b) / 2))
        m.face([A(a, R + 0.04, y1 - 0.14), A(b, R + 0.04, y1 - 0.14), A(b, R + 0.8, y1 - 0.14), A(a, R + 0.8, y1 - 0.14)], RIM[1], V(0, 1, 0))
        m.face([A(a, R + 0.04, yg), A(b, R + 0.04, yg), A(b, R + 0.04, y1 - 0.14), A(a, R + 0.04, y1 - 0.14)], RIM[2], -d)
    # adentro, luz cálida
    pts = [A(k * math.pi / 8, R + 0.1, yg) for k in range(9)] + [V(-R - 0.1, yg, 0), V(R + 0.1, yg, 0)]
    mid = V(0, yg, 1.0)
    for p, q in zip(pts, pts[1:] + pts[:1]):
        m.face([p, q, mid + (q - mid) * 0.55], WARM[2], V(0, 1, 0))
        m.face([p, mid + (q - mid) * 0.55, mid + (p - mid) * 0.55], WARM[2], V(0, 1, 0))
    m.face([mid + (p - mid) * 0.55 for p in pts], WARM[1], V(0, 1, 0))
    box(m, (0, (yg + y1) / 2 + 0.5, 0.2), (3.4, y1 - yg + 1.4, 0.3), CLOTH, 0.05)                      # alfombra
    box(m, (0, y1 + 1.0, 0.24), (3.5, 0.3, 0.3), GOLD)
    n = 6                                                                   # nieve sobre el arco
    arc = lambda y, e, w: [A(math.pi / 2 + (k / n - 0.5) * w, R + 0.8 + e, y) for k in range(n + 1)]
    lip = [A(math.pi / 2 + (k / n - 0.5) * 1.9, R + (0.45 if k % 2 else 0.75), y1 + 0.12) for k in range(n + 1)]
    back, fore, low = arc(y0 + 0.2, 0.5, 1.5), arc(y1 - 0.15, 0.55, 1.6), arc(y1 + 0.12, 0.22, 1.9)
    for k in range(n):
        d = (fore[k] + fore[k + 1]) / 2 - V(0, y1, sp)
        m.face([back[k], back[k + 1], fore[k + 1], fore[k]], SNOW[0], d)
        m.face([fore[k], fore[k + 1], low[k + 1], low[k]], SNOW[0], d + V(0, 2, 0))
        m.face([low[k], low[k + 1], lip[k + 1], lip[k]], SNOW[1], V(0, 1, 0))
    for k in (0, n):
        side = A(math.pi / 2 + (k / n - 0.5) * 1.9, R + 0.6, y0 + 0.2)
        m.face([back[k], fore[k], low[k], lip[k], side], SNOW[2], fore[k] - fore[n // 2])
    for k in range(13):                                                     # nieve al pie
        a = front + span + 0.25 + k * (math.tau - 2 * span - 0.5) / 12
        p = IG + polar(a, IR + 0.1)
        mound(m, rnd, p.x, p.y, rnd.uniform(1.0, 1.6), rnd.uniform(0.6, 1.0))
    bar(m, (0, IG.y - 0.2, IR), (0, IG.y - 0.2, IR + 3.6), 0.1, WOOD, 5)         # banderín
    for s in (-1, 1):
        m.face([V(0.08, IG.y - 0.2 + s * 0.02, IR + 3.5), V(2.3, IG.y - 0.2 + s * 0.02, IR + 2.85), V(0.08, IG.y - 0.2 + s * 0.02, IR + 2.1)], CLOTH[0], V(0, s, 0))
    es.gem(m, (0, IG.y - 0.2, IR + 3.75), (0.22, 0.22, 0.3), GOLD, GOLD[0])


def snowman(m, rnd):
    t = Sc(m, (8.4, -34.4, -0.1), (0, 0, math.pi + 0.35), 1.15)                # la cara mira a la plataforma
    for z, r in ((1.0, 1.35), (2.75, 1.0), (4.15, 0.75)):
        es.lathe(t, [(r * 0.55, z - r * 0.8), (r * 0.95, z - r * 0.4), (r, z), (r * 0.82, z + r * 0.55), (r * 0.35, z + r * 0.92), (0, z + r * 0.95)], [SNOW] * 5, 9)
    es.lathe(t, [(0.7, 3.32), (0.92, 3.42), (0.92, 3.66), (0.66, 3.74)], [CLOTH] * 3, 9)
    box(t, (0.42, -0.95, 2.85), (0.42, 0.2, 1.1), CLOTH, 0.05, bottom=True, rot=(-0.12, 0.15, 0))
    es.rod(t, V(0, -0.68, 4.2), V(0, -1.6, 4.1), 0.17, 0.02, CLOTH, 6)
    for s in (-1, 1):
        es.gem(t, (s * 0.27, -0.72, 4.42), (0.1, 0.08, 0.12), (IRON[2],) * 3)
        bar(t, (s * 0.85, 0, 2.9), (s * 2.0, -0.35, 3.7), 0.08, WOOD, 4)
        for q in (-0.3, 0.3):
            bar(t, (s * 1.7, -0.25, 3.48), (s * 2.05, -0.3 + q, 3.95 - abs(q) * 0.3), 0.05, WOOD, 3)
    for z in (2.45, 2.95):
        es.gem(t, (0, -1.0, z), (0.12, 0.09, 0.12), (IRON[2],) * 3)
    es.lathe(t, [(0.95, 4.72), (0.98, 4.84), (0.6, 4.86)], [IRON, IRON], 9)
    es.lathe(t, [(0.6, 4.84), (0.6, 5.06), (0.6, 5.7), (0, 5.72)], [CLOTH, IRON, IRON], 9)


def sled(m, rnd):
    t = pu.At(m, (-8.8, -33.6, -0.05), (0, 0, 0.55))
    for s in (-1, 1):
        pts = [V(s * 0.95, y, z) for y, z in ((2.6, 0.18), (-2.0, 0.18), (-2.8, 0.45), (-3.1, 1.0), (-2.8, 1.45))]
        for a, b in zip(pts, pts[1:]):
            bar(t, a, b, 0.14, GOLD, 5)
        for y in (-1.5, 0.3, 2.0):
            bar(t, (s * 0.95, y, 0.2), (s * 0.85, y, 0.95), 0.11, WOOD, 4)
    for x in (-0.8, 0, 0.8):
        box(t, (x, 0.1, 1.02), (0.7, 4.8, 0.18), WOOD, 0.04, bottom=True)
    box(t, (0, -2.8, 1.45), (2.2, 0.24, 0.24), WOOD, bottom=True)
    box(t, (0, 1.2, 1.75), (1.9, 1.7, 1.3), WOOD, 0.08)
    for y in (0.55, 1.85):
        box(t, (0, y, 1.77), (2.0, 0.24, 1.4), GOLD, 0.05)
    es.rod(t, V(-0.95, -0.55, 1.6), V(0.95, -0.55, 1.6), 0.5, 0.5, CLOTH, 8, cap=(True, True))
    for x in (-0.5, 0.5):
        es.hoop(t, (x, -0.55, 1.6), (1, 0, 0), 0.52, 0.1, 0.05, IRON, IRON, 8)
    cluster(t, rnd, (0, -1.7, 1.1), 1.5, 5, CRYO)


def retreat(m, rnd):
    igloo(m, rnd)
    snowman(m, rnd)
    sled(m, rnd)


# ---------------------------------------------------------------- copo y carga
def emblem(m, rnd):
    """Copo de criocristal en un marco hexagonal, delante de la rueda del castillete."""
    c, face = p1.WHEEL + V(0, -1.05, 0), (math.pi / 2, 0, 0)
    for r, h, y, trio in ((5.35, 0.7, 0.45, IRON), (4.85, 0.35, -0.2, GOLD), (4.45, 0.3, -0.45, SAPH_D), (4.0, 0.12, -0.72, DEEP[1])):
        pu.disc(m, c + V(0, y, 0), r, h, trio, 6, face, math.pi / 6)
    for k in range(6):
        a = k * math.pi / 3
        d, e = V(math.sin(a), 0, math.cos(a)), V(math.cos(a), 0, -math.sin(a))
        es.gem(m, c + d * 5.0 + V(0, -0.4, 0), (0.42, 0.34, 0.42), CLEAR, CLEAR[0])
        P = lambda r, s, y=-1.0: c + d * r + e * s + V(0, y, 0)
        box(m, P(1.75, 0), (0.56, 0.5, 2.5), CRYO, 0.0, bottom=True, rot=(0, a, 0))
        es.gem(m, P(3.2, 0), (0.42, 0.34, 0.42) if k % 3 else (0.34, 0.34, 0.6), CLEAR, CLEAR[0])
        for r, L in ((1.55, 1.15), (2.4, 0.85)):
            for s in (-1, 1):
                q = a + s * math.pi / 3
                w = V(math.sin(q), 0, math.cos(q))
                box(m, P(r, 0) + w * L * 0.5, (0.38, 0.42, L), CRYO, 0.0, bottom=True, rot=(0, q, 0))
    es.gem(m, c + V(0, -1.25, 0), (0.85, 0.5, 0.85), CLEAR, CLEAR[0])
    es.gem(m, (0, 18.5, 14.75), (0.68, 0.5, 0.84), CLEAR, CLEAR[0])          # tapa la gema del letrero


def cargo(m, rnd):
    for x, y, s, t in ((-0.7, -1.5, 1.9, CRYO), (0.75, -1.1, 1.7, SAPH), (-0.5, 0.2, 2.3, SAPH), (0.8, 0.8, 2.0, CRYO), (-0.6, 1.7, 1.7, CRYO), (0.6, 2.0, 1.4, SAPH)):
        cluster(m, rnd, (x, y, 2.75), s, 5, t)
    for k in range(9):
        es.boulder(m, rnd, (rnd.uniform(-1.3, 1.3), rnd.uniform(-2, 2), 2.7), (0.5, 0.45, 0.35), SNOW if k % 2 else ICE, 9, 0.12)


# ---------------------------------------------------------------- armado
g.OUTCROPS = [(-36, -24.0, 4.2, 4.2), (36.5, -25, 4.4, 4.6)]
g.STONES = [(27.8, -5.5, 1.1), (-28.5, -19.5, 1.2), (28.0, -18.5, 1.2), (-28, -24.5, 1.0), (27.5, -35.5, 1.3), (-26, -36, 1.3), (14.5, 28.4, 1.0)]
g.SPIKES = [(37.6, -20.5, 1.3, 5.0), (-37.4, -19.0, 1.3, 5.0)]
CART = c3.CART
LAMPS = [(-26.3, -9.5), (26.3, -26.3), (-26.3, -26.3), (4.6, -29.5), (-4.6, -29.5)]
CRATES = [(-37.2, 9.6, 0.05, 0.08), (38.0, 19.0, -0.1, 0.3)]
BARRELS = [(-36.8, 1.0 - 1.2, 0.05), (-26.4, 8.6, 0.05), (36.4, 21.0, -0.1)]


def build(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert len(en.CELLS) <= 128, len(en.CELLS)
    for n, pick in (("Paleta", lambda c: c[0]), ("Mascara", lambda c: (c[1],) * 3), ("Rugosidad", lambda c: (c[2],) * 3)):
        en.image(n + "Abisal", pick, g.MODELS, n != "Paleta")
    sc = g.Scene(folder)
    walls, _, _ = ca.build(folder, sc.kit)
    for ob in walls:
        ob.name = ob.data.name = ob.name.replace("Can_Tramo", "P5_Pared")
        ob.data.materials.clear()
        ob.data.materials.append(sc.mats["Abisal"])
        ob.data.transform(Matrix.Scale(g.WS, 4))
        ob.location *= g.WS
        ob.location.z = -0.3
    for name, pal, make, seed in (("Tablado", "Puestos", p1.deck, 3), ("Brocal", "Puestos", p1.shaft, 4), ("Losas", "Puestos", g.paths, 5),
                                  ("Castillete", "Puestos", p1.tower, 6), ("Letrero", "Puestos", c3.sign, 7), ("Balde", "Puestos", p1.bucket, 8),
                                  ("Tunel", "Puestos", p1.tunnel, 10), ("Via", "Puestos", p1.rails, 11),
                                  ("Techo", "Abisal", g.vault, 21), ("Estalactitas", "Abisal", g.hanging, 22), ("Suelo", "Abisal", g.ground, 23),
                                  ("Seracs", "Abisal", seracs, 24), ("Cristales", "Abisal", gems, 25), ("Cascada", "Abisal", falls, 26), ("Laguna", "Abisal", lake, 27),
                                  ("Campamento", "Abisal", camp, 28), ("Fogata", "Abisal", bonfire, 29), ("Iglu", "Abisal", retreat, 30), ("Copo", "Abisal", emblem, 31),
                                  ("Nieve", "Abisal", topping, 32), ("Ventisqueros", "Abisal", drifts, 33), ("Rocas", "Abisal", g.boulders, 12)):
        sc.put(sc.mesh("P5_" + name, pal, make, seed))
    sc.put(sc.mesh("P5_Vagon", "Puestos", c3.cart, 1), CART)
    sc.put(sc.mesh("P5_Carga", "Abisal", cargo, 1), CART)
    va.LOW, va.HIGH = 0.75, 2.95
    posts = [sc.mesh("P5_Pilar_Linterna", "Jardin", lambda m, r: va.post_lantern(m)), sc.mesh("P5_Pilar_Cristal", "Jardin", lambda m, r: va.post_crystal(m))]
    sc.put(sc.mesh("P5_Remates", "Abisal", spires, 34))
    seg = sc.mesh("P5_Baranda", "Jardin", lambda m, r: va.segment(m))
    for k in range(4):
        a = -k * math.pi / 2
        turn = Matrix.Rotation(a, 3, 'Z')
        for i in range(4):
            x = -2 * p1.PITCH + i * p1.PITCH
            sc.put(posts[i % 2], turn @ V(x, p1.RAIL, 0.24), a)
            sc.put(seg, turn @ V(x + p1.PITCH / 2, p1.RAIL, 0.24), a, (p1.PITCH / va.SPAN, 1, 1))
    for name, pal, make, places in (("P5_Caja", "Puestos", p1.crate, CRATES), ("P5_Barril", "Puestos", p1.barrel, [(*b, b[0] * 1.7) for b in BARRELS]),
                                    ("P5_Farol", "Jardin", lambda m, r: ja.lamp(m, r), [(*l, -0.05, 0) for l in LAMPS])):
        me = sc.mesh(name, pal, make)
        for x, y, z, a in places:
            sc.put(me, (x, y, z), a)
    p1.reference(sc)
    for o in list(sc.ref.objects):
        if o.name.startswith(("REF_Cesped", "VagonGema")):
            bpy.data.objects.remove(o, do_unlink=True)
        elif o.name.startswith("REF_MINA"):
            o.data.body = "GLACIAR ABISAL"
            bpy.context.view_layer.update()
            o.scale = tuple(s * 18.4 / o.dimensions.x for s in o.scale)
        elif o.name.startswith("REF_POZO"):
            o.data.body = "POZO 05"
    bpy.context.view_layer.update()
    return sc


COLD, FIRE = (0.243, 0.816, 1), (1, 0.6, 0.24)
g.LIGHTS[:] = [(-32, 15, 5, COLD, 600), (-33, 21, 16, COLD, 700), (29, 30, 6, COLD, 400), (0, 17, 19, COLD, 500), (-27.4, 1.6, 3.2, FIRE, 350), (0, 18, 6, FIRE, 350), (28, 3, 5, FIRE, 350), (0, -31, 4, FIRE, 500)]
g.SHOTS.clear()
g.SHOTS.update({"frente": ((0, -32, 12), (0, 10, 7.5), 62), "atras": ((0, 18, 12), (0, -20, 6), 65), "cascada": ((-8, 2, 9), (-32, 24, 8.5), 62), "campamento": ((-14, -12, 8), (-31.5, 3, 3.4), 52),
                "tunel": ((6, -4, 9), (29, 24, 8), 60), "copo": ((-4, -4, 9), (0, 30, 14), 62), "iglu": ((5, -17, 8), (-0.5, -40, 4), 58), "aerea": ((52, -66, 78), (0, 2, 0), 48)})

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
            os.replace(os.path.join(out, "Entrada2_%s.png" % n), os.path.join(out, "Entrada5_%s.png" % n))
    if "guardar" in args:
        for img in bpy.data.images:
            if img.source == 'FILE' and not img.packed_file and os.path.exists(bpy.path.abspath(img.filepath)):
                img.pack()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "Pozo05_Iglu.blend"))
    if "export" in args:
        p1.export(scene, out, "P5_", "Entrada5")
