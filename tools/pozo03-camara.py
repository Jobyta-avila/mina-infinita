"""Entrada nueva del Pozo 3 (Cámara Áurea): mismo escenario, con los modelos del spawn y roca cálida con metales.

    blender -b --factory-startup -P tools/pozo03-camara.py -- <carpeta de salida> [render] [tomas=a,b] [guardar] [export] [sinrevisar]

Usa las piezas de tools/pozo01-cantera.py y la cueva de tools/pozo02-geoda.py con otra paleta (Camara, nueva) y las mismas
coordenadas: X a la derecha, Y hacia el castillete, Z arriba, piso de la plataforma en z = 0.
Ver "Diseño técnico - Entrada del Pozo 3 nueva".
"""
import bpy, math, os, random, sys, types
from mathutils import Matrix, Vector

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True

PALETTE = '''
en.CELLS.clear()
en.ROCK = en.tones((122, 88, 76), (98, 70, 64), (74, 53, 52))                # roca marrón
en.RIM = en.tones((162, 120, 94), (134, 97, 80), (104, 75, 66))
en.PLATE = en.tones((218, 178, 128), (188, 148, 106), (150, 115, 86))         # repisas de arenisca
en.DEEP = [en.deeper(en.ROCK, k, (24, 14, 14)) for k in (0.72, 0.46, 0.24)]
en.AME = en.tones((255, 208, 78), (243, 172, 42), (202, 126, 28), glow=60, rough=70)       # oro
en.AME_D = en.tones((236, 158, 52), (206, 122, 38), (160, 88, 30), glow=40, rough=80)
en.AME_L = en.tones((255, 240, 176), (255, 220, 112), (246, 184, 66), glow=110, rough=60)
en.TURQ = en.tones((244, 249, 255), (206, 219, 240), (158, 174, 204), glow=50, rough=50)   # platino
en.SILVER = en.tones((214, 222, 236), (172, 184, 206), (128, 140, 166), glow=20, rough=70)
en.TEMPLE = en.tones((240, 218, 180), (214, 188, 150), (176, 150, 120))         # piedra tallada
en.TEMPLE_D = en.tones((140, 104, 86), (114, 83, 73), (88, 63, 58))
en.MOSS = en.tones((228, 186, 124), (200, 156, 102), (164, 124, 86))            # arena clara encima de la roca
en.BRONZE = en.tones((206, 132, 78), (170, 98, 58), (122, 68, 44), rough=110)
en.CLOTH = en.tones((206, 62, 62), (172, 44, 54), (126, 30, 46), rough=235)
en.IRON = en.tones((92, 88, 104), (70, 66, 82), (48, 45, 60), rough=150)
en.TIP, en.TIP_T = en.AME_L[0], en.TURQ[0]
'''


def loader():
    with open(os.path.join(TOOLS, "pozo02-geoda.py"), encoding="utf-8-sig") as f:
        src = f.read()

    def swap(a, b, count=1):
        nonlocal src
        assert src.count(a) >= 1, a
        src = src.replace(a, b) if count == 0 else src.replace(a, b, count)
    swap('pu, ja, es, va, fu =', PALETTE + 'pu, ja, es, va, fu =')
    swap('"Encantada"', '"Camara"', 0)
    swap('P2_', 'P3_', 0)
    swap('[(-46, -46, 14), (46, -46, 14), (46, 46, 14), (-13, 46, 5), (-18, 32, 4), (-41, 32, 5), (-46, 21, 5)]', '[(-46, -46, 14), (46, -46, 14), (46, 46, 14), (-46, 46, 14)]')
    swap('"return -40 < p.x * %f < -19 and p.y * %f > 28" % (WS, WS)', '"return False"')
    swap('(0.9216, 0.8941, 0.9412)', '(0.92, 0.88, 0.86)')
    mod = types.ModuleType("camara_base")
    mod.__file__ = os.path.join(TOOLS, "pozo02-geoda.py")
    # vetas en las tres paredes que se ven y sin enredaderas
    a, b = src.index("    veins = ["), src.index("    for name, value in ((\"CORNERS\"")
    src = src[:a] + '''    veins = [(46, -14, 0.62, 0), (46, 6, 0.36, 1), (-46, 8, 0.62, 2), (-46, -16, 0.36, 0), (-34, -46, 0.62, 1), (-17, -46, 0.62, 0),
             (17, -46, 0.62, 2), (32, -46, 0.36, 0), (46, -34, 0.36, 2), (-46, -34, 0.62, 1), (6, 46, 0.7, 0), (-7, 46, 0.7, 1)]
    vines = []
''' + src[b:]
    exec(compile(src, mod.__file__, "exec"), mod.__dict__)
    return mod


g = loader()
p1, en, pu, ja, es, va, ca = g.p1, g.en, g.pu, g.ja, g.es, g.va, g.ca
V, UP, polar, box, bar, Sc = p1.V, p1.UP, p1.polar, pu.box, pu.bar, p1.Sc
ROCK, RIM, PLATE, DEEP, GOLD, GOLD_D, GOLD_L, PLAT, SILVER = en.ROCK, en.RIM, en.PLATE, en.DEEP, en.AME, en.AME_D, en.AME_L, en.TURQ, en.SILVER
STONE, STONE_D, BRONZE, CLOTH, IRON = en.TEMPLE, en.TEMPLE_D, en.BRONZE, en.CLOTH, en.IRON
METALS = (SILVER, GOLD, PLAT)

# en las piezas del spawn, los cristales pasan a ser remates de oro y los minerales, oro y plata
spire = lambda gold: types.SimpleNamespace(crystal=lambda m, foot, d, r, length, sides=6, spin=0.0: es.crystal(m, Vector(foot), d, r, length, gold, gold[0], sides=sides, spin=spin))
p1.ar = pu.ar = spire(p1.GOLD)
va.ar = spire(va.GOLD)
p1.COPPER, p1.NUGGET = pu.NUGGET, pu.FLAME


# ---------------------------------------------------------------- metales
def ingot(m, c, a, s, trio):
    box(m, V(*c) + UP * 0.31 * s, (1.9 * s, 0.95 * s, 0.62 * s), trio, 0.05 * s, top=(0.2 * s, 0.17 * s), rot=(0, 0, a))


def stack(m, c, a, s, trio, rows=3, deep=1):
    """Pila de lingotes en pirámide; `a` es el giro de la pila."""
    e, f = polar(a, 1), polar(a + math.pi / 2, 1)
    for j in range(rows):
        for i in range(rows - j):
            for d in range(deep):
                ingot(m, V(*c) + e * (i - (rows - 1 - j) / 2) * 1.08 * s + f * (d - (deep - 1) / 2) * 2.05 * s + UP * j * 0.62 * s, a + math.pi / 2, s, trio)


def lode(m, rnd, c, s, trio, n=7, spread=(1.0, 1.0)):
    """Montón de pepitas facetadas."""
    for k in range(n):
        a, r = k * 2.4 + rnd.uniform(-0.3, 0.3), s * math.sqrt(k / n) * 1.9
        q = s * rnd.uniform(0.5, 0.95) * (1.25 if k == 0 else 1)
        es.boulder(m, rnd, V(*c) + V(math.cos(a) * r * spread[0], math.sin(a) * r * spread[1], q * 0.3), (q, q * 0.9, q * 0.8), trio, 9, 0.16)


def spikes(m, rnd, c, d, s, trio=None, n=5):
    trio = trio or GOLD
    en.cluster(m, rnd, V(*c), Vector(d), s, n, trio, GOLD_L[0] if trio is GOLD else PLAT[0], 0.5, 0.2)


# ---------------------------------------------------------------- terrazas y arquería
def terraces(m, rnd):
    L = g.ledge
    L(m, rnd, -14.5, 14.5, 36.5, 49, 9.0)
    L(m, rnd, -12.2, 12.2, 31.6, 38, 4.4)
    for t in (-1, 1):
        x0, x1 = sorted((21.4 * t, 47 * t))
        L(m, rnd, x0, x1, 34.6, 49, 12.2)
        x0, x1 = sorted((13.5 * t, 22.5 * t))
        L(m, rnd, x0, x1, 35.5, 49, 14.6)
        x0, x1 = sorted((39.2 * t, 48 * t))
        L(m, rnd, x0, x1, 21.5, 36, 7.0)
    L(m, rnd, -39.6, -22.0, 28.6, 36, 5.6)


def riches(m, rnd):
    """Oro, plata y platino sobre las terrazas y alrededor de la plataforma."""
    for x, y, z, s, t, n in ((-8.6, 33.6, 4.4, 1.15, 1, 8), (-3.6, 33.8, 4.4, 0.9, 0, 7), (1.4, 33.6, 4.4, 1.1, 1, 8), (6.6, 33.8, 4.4, 1.0, 2, 7), (10.4, 33.8, 4.4, 0.8, 1, 5),
                             (-10, 38.6, 9.0, 1.2, 0, 8), (-4.5, 38.8, 9.0, 1.35, 1, 9), (2.5, 38.6, 9.0, 1.1, 2, 8), (8.8, 38.8, 9.0, 1.3, 1, 9),
                             (-37, 30.6, 5.6, 1.2, 1, 8), (-32.2, 30.4, 5.6, 1.0, 0, 7), (-27.4, 30.6, 5.6, 1.25, 1, 8), (-23.8, 30.2, 5.6, 0.8, 2, 5),
                             (-41.4, 24, 7.0, 1.1, 2, 6), (41.4, 24, 7.0, 1.2, 1, 7), (41.2, 30.5, 7.0, 1.0, 0, 6), (-42, 31, 7, 1.1, 1, 6),
                             (31.6, -13.5, 0, 1.1, 1, 7), (-31, -11.5, 0, 1.1, 1, 7), (30.5, -29, 0, 1.2, 0, 7), (-29.5, -29.5, 0, 1.2, 1, 8), (36, 6, 0, 0.9, 2, 6),
                             (-37.5, 13.2, 0, 1.0, 0, 6), (13, -33.5, 0, 0.9, 1, 6), (-13.5, -33.5, 0, 0.9, 2, 6), (-26.5, 19.5, 0, 0.95, 1, 6), (-32.5, 22.5, 0, 0.8, 2, 5)):
        lode(m, rnd, (x, y, z), s, METALS[t], n, (1.25, 0.75))
    for x, y, z, s, t in ((-12.6, 34.4, 4.2, 4.4, GOLD), (12.0, 35.2, 4.2, 3.6, PLAT), (-0.8, 39.8, 8.9, 5.0, GOLD), (-35, 32.4, 5.5, 4.4, GOLD), (-25.8, 33, 5.5, 3.4, PLAT),
                          (42.4, 27.4, 6.9, 3.8, GOLD), (-42.6, 27.6, 6.9, 4.0, PLAT), (32.4, -17, 0, 3.4, GOLD), (-31, -15.2, 0, 3.2, PLAT), (-27, -33, 0, 3.4, GOLD), (27.4, -31.8, 0, 3.4, PLAT)):
        spikes(m, rnd, (x, y, z), (rnd.uniform(-0.2, 0.2), -0.25 if y > 0 else 0.1, 1), s, t)


def arcade(m, rnd):
    """Galerías altas de los orfebres: arcos de piedra con filo dorado, nicho oscuro y tesoro adentro."""
    z0, f, back, R, spring, top = 12.2, 37.2, 41.6, 2.25, 15.7, 20.6
    n = 9
    for t in (-1, 1):
        xs = [t * (25.0 + 6.5 * k) for k in range(3)]
        lo, hi = min(xs) - 3.25, max(xs) + 3.25
        for cx in xs:
            A = lambda e, r, y: V(cx + e[0] * r, y, spring + e[1] * r)
            vs = [(math.cos(k * math.pi / n), math.sin(k * math.pi / n)) for k in range(n + 1)]
            for k, (p, q) in enumerate(zip(vs, vs[1:])):
                key = k == n // 2
                r1, h = R + (1.25 if key else 0.8), f - (0.55 if key else 0.3)
                tone, mid = (GOLD if key else STONE if k % 2 else STONE_D), V(p[0] + q[0], 0, p[1] + q[1])
                m.face([A(p, R, h), A(q, R, h), A(q, r1, h), A(p, r1, h)], tone[0], -V(0, 1, 0))
                m.face([A(p, r1, h), A(q, r1, h), A(q, r1, f + 0.4), A(p, r1, f + 0.4)], es.shade(tone, mid), mid)
                m.face([A(p, R, h), A(q, R, h), A(q, R, back), A(p, R, back)], DEEP[0][1] if not key else GOLD[2], -mid)
                if key:
                    for e, s in ((p, 1), (q, -1)):
                        m.face([A(e, R, h), A(e, r1, h), A(e, r1, f), A(e, R, f)], tone[1], V(s, 0, 0))
                # paño de pared por encima del arco
                a, b = A(p, R + 0.4, f), A(q, R + 0.4, f)
                m.face([a, b, V(b.x, f, top), V(a.x, f, top)], RIM[1], V(0, -1, 0))
            for s in (-1, 1):
                x = cx + s * (R + 0.5)
                m.face([V(cx + s * (R + 0.4), f, z0), V(cx + s * 3.25, f, z0), V(cx + s * 3.25, f, top), V(cx + s * (R + 0.4), f, top)], RIM[1], V(0, -1, 0))
                box(m, (x, f - 0.05, (z0 + spring) / 2), (0.95, 0.9, spring - z0), STONE, 0.0)
                box(m, (x, f - 0.1, spring - 0.12), (1.2, 1.15, 0.34), GOLD, 0.06, bottom=True)
                box(m, (x, f - 0.1, z0 + 0.3), (1.25, 1.2, 0.6), STONE_D, 0.1)
                m.face([V(cx + s * R, f, z0), V(cx + s * R, back, z0), V(cx + s * R, back, spring), V(cx + s * R, f, spring)], DEEP[0][1], V(-s, 0, 0))
            m.face([V(cx - R, back, z0), V(cx + R, back, z0), V(cx + R, back, spring), *[A(e, R, back) for e in vs[1:-1]], V(cx - R, back, spring)], DEEP[1][0], V(0, -1, 0))
            bar(m, (cx, f + 0.9, spring + R), (cx, f + 0.9, spring + 1.0), 0.07, IRON)
            pu.lathe(m, [(0.1, 1.1), (0.5, 0.75), (0.36, 0.7), (0.3, 0.05), (0.42, 0)], [IRON, IRON, (GOLD_L[0],) * 3, IRON], 6, 0, V(cx, f + 0.9, spring))
        # cornisa, faja y baranda de bronce
        box(m, ((lo + hi) / 2, f + 0.6, top + 0.35), (hi - lo + 0.8, 2.6, 0.8), STONE, 0.16, bottom=True)
        box(m, ((lo + hi) / 2, f + 0.5, top - 0.2), (hi - lo + 0.4, 1.9, 0.32), GOLD, bottom=True)
        for h in (13.0, 13.9):
            bar(m, (lo, 35.4, h), (hi, 35.4, h), 0.1 if h < 13.5 else 0.15, BRONZE)
        for k in range(10):
            x = lo + (hi - lo) * k / 9
            box(m, (x, 35.4, 13.05), (0.28, 0.28, 1.9), BRONZE)
            if k % 3 == 0:
                es.gem(m, (x, 35.4, 14.3), (0.24, 0.24, 0.32), GOLD, GOLD_L[0])
        for k, cx in enumerate(xs):
            trio = METALS[(k + (1 if t > 0 else 0)) % 3]
            stack(m, (cx - 0.3, f + 1.6, z0), 0.0, 0.85, trio, 3)
            if k != 1:
                lode(m, rnd, (cx + 1.0, f + 0.5, z0), 0.45, GOLD, 5)


COLUMNS = [(-18.5, 31.6, 23.0), (18.5, 31.6, 23.0), (-40.0, 15.4, 20.5), (40.0, 15.4, 20.5), (-40.6, -7.0, 19.5), (40.6, -7.0, 19.5)]


def columns(m, rnd):
    """Pilares de piedra con zunchos de oro, abanico de barras y estandarte rojo. La cara mira a la plataforma."""
    for x, y, h in COLUMNS:
        yaw = 0 if y > 20 else (-math.pi / 2 if x < 0 else math.pi / 2)
        t = pu.At(m, (x, y, 0), (0, 0, -yaw if False else (math.pi / 2 if x < 0 else -math.pi / 2) if y < 20 else 0))
        box(t, (0, 0, 0.7), (5.4, 5.4, 1.8), STONE_D, 0.3)
        box(t, (0, 0, 1.85), (4.9, 4.9, 0.5), GOLD, 0.08)
        z, k = 2.1, 0
        while z < h - 3.0:                                                  # tambores
            d = min(3.1, h - 2.6 - z)
            box(t, (0, 0, z + d / 2), (3.9 - 0.04 * (k % 2), 3.9 - 0.04 * (k % 2), d - 0.08), (STONE[0], STONE[1], STONE[2]), 0.14)
            z, k = z + d, k + 1
        for q in (h * 0.36, h - 3.6):
            box(t, (0, 0, q), (4.3, 4.3, 0.55), GOLD, 0.08, bottom=True)
            for sx in (-1.45, 0, 1.45):
                es.gem(t, (sx, -2.2, q), (0.2, 0.16, 0.2), GOLD_L)
        for s, w, tone in ((h - 2.4, 4.6, BRONZE), (h - 1.6, 5.4, STONE), (h - 0.7, 6.0, GOLD), (h, 5.2, STONE_D)):
            box(t, (0, 0, s), (w, w, 0.95 if tone is not GOLD else 0.7), tone, 0.14, bottom=True)
        # estandarte
        zt, zb = h - 4.1, h * 0.36 + 1.4
        Y, w = -2.12, 1.25
        t.face([V(-w, Y, zt), V(w, Y, zt), V(w, Y, zb), V(0, Y - 0.05, zb - 1.0), V(-w, Y, zb)], CLOTH[0], V(0, -1, 0))
        for s in (-1, 1):
            t.face([V(s * w, Y - 0.03, zt), V(s * (w - 0.24), Y - 0.03, zt), V(s * (w - 0.24), Y - 0.03, zb - 0.18), V(s * w, Y - 0.03, zb)], GOLD[0], V(0, -1, 0))
        bar(t, (-w - 0.35, Y - 0.1, zt + 0.05), (w + 0.35, Y - 0.1, zt + 0.05), 0.15, GOLD, 6)
        mid = (zt + zb) / 2
        es.gem(t, (0, Y - 0.02, mid), (0.62, 0.16, 0.9), GOLD, GOLD_L[0])
        for s in (-1, 1):
            es.gem(t, (s * 0.0, Y - 0.02, mid + s * 1.45), (0.24, 0.1, 0.3), GOLD_L)


def emblem(m, rnd):
    """Sol dorado con picos cruzados delante de la rueda del castillete."""
    c = p1.WHEEL + V(0, -1.05, 0)
    face = (math.pi / 2, 0, 0)
    for r, h, y, trio in ((3.75, 0.5, 0.1, BRONZE), (3.35, 0.2, -0.4, GOLD), (2.75, 0.14, -0.58, CLOTH), (0.0, 0, 0, None)):
        if trio:
            pu.disc(m, c + V(0, y, 0), r, h, trio, 20, face)
    for k in range(16):
        a = k * math.tau / 16
        d = V(math.sin(a), 0, math.cos(a))
        box(m, p1.WHEEL + d * 4.95 + V(0, -0.1, 0), (0.95, 0.8, 0.75), GOLD, 0.0, top=(0.16, 0.08), bottom=True, rot=(0, a, 0))
        if math.cos(a) > 0.3:
            L = 1.7 if k % 2 == 0 else 1.1
            box(m, p1.WHEEL + d * (5.2 + L / 2) + V(0, -0.1, 0), (0.62, 0.42, L), GOLD_L, 0.0, top=(0.24, 0.14), bottom=True, rot=(0, a, 0))
        es.gem(m, c + d * 3.05 + V(0, -0.62, 0), (0.15, 0.1, 0.15), GOLD_L)
    for s in (-1, 1):
        t = Sc(m, tuple(c + V(0, -0.95 - 0.2 * s, 0.0)), (0, s * 0.8, 0), 1.0)
        bar(t, (0, 0, -2.3), (0, 0, 1.75), 0.2, BRONZE, 6)
        for z in (-2.2, -1.5):
            box(t, (0, 0, z), (0.5, 0.5, 0.28), GOLD, bottom=True)
        prof = [(0, 1.95, 0.42), (0.85, 1.72, 0.34), (1.55, 1.25, 0.24), (1.95, 0.72, 0.06)]
        for q in (-1, 1):
            for (x0, z0, h0), (x1, z1, h1) in zip(prof, prof[1:]):
                a, b = V(q * x0, 0, z0), V(q * x1, 0, z1)
                ring = lambda p, h: [p + V(0, -h * 0.7, 0), p + V(0, 0, h), p + V(0, h * 0.7, 0), p + V(0, 0, -h)]
                es.loft(t, [ring(a, h0), ring(b, h1)], [PLAT])
        box(t, (0, 0, 1.82), (0.72, 0.8, 0.95), GOLD, 0.08, bottom=True)


def sign(m, rnd):
    """El letrero del Pozo 1 sin sus picos: aquí van en el sol."""
    pick, pu.pick = pu.pick, lambda *a, **k: None
    p1.sign(m, rnd)
    pu.pick = pick


def vault_door(m, rnd):
    """Puerta redonda de la bóveda, al fondo del camino."""
    c, face = V(0, -40.4, 6.3), (-math.pi / 2, 0, 0)
    N = V(0, 1, 0)
    disc = lambda y, r, h, trio, s=20: pu.disc(m, c + V(0, y, 0), r, h, trio, s, face)
    for s in (-1, 1):                                                       # marco de sillares
        for k in range(5):
            box(m, (s * 6.6, -41.6, 0.95 + k * 2.5), (2.9 - 0.12 * (k % 2), 4.4, 2.42), STONE, 0.16)
        box(m, (s * 6.6, -41.5, 13.0), (3.5, 4.9, 0.7), GOLD, 0.1, bottom=True)
        es.gem(m, (s * 6.6, -41.2, 14.6), (0.85, 0.85, 1.35), GOLD, GOLD_L[0])
    box(m, (0, -41.9, 13.0), (10.4, 3.8, 1.5), STONE, 0.2, bottom=True)
    box(m, (0, -41.8, 14.0), (11.0, 4.1, 0.5), GOLD, 0.1, bottom=True)
    m.face([V(-5.4, -41.2, 0), V(5.4, -41.2, 0), V(5.4, -41.2, 12.4), V(-5.4, -41.2, 12.4)], DEEP[0][0], N)
    es.hoop(m, c + N * 0.1, N, 5.35, 0.75, 0.45, BRONZE, BRONZE, 24)
    disc(-0.5, 5.0, 0.9, IRON, 24)
    es.hoop(m, c + N * 0.5, N, 4.45, 0.28, 0.32, GOLD, GOLD, 24)
    disc(0.2, 3.5, 0.55, SILVER, 20)
    es.hoop(m, c + N * 0.8, N, 3.1, 0.12, 0.16, GOLD, GOLD, 20)
    for k in range(12):
        a = k * math.tau / 12
        d = V(math.cos(a), 0, math.sin(a))
        pu.disc(m, c + d * 5.35 + N * 0.8, 0.26, 0.2, GOLD_L, 6, face)
        if k % 3 == 0:                                                      # pasadores
            bar(m, c + d * 3.3 + N * 0.72, c + d * 4.9 + N * 0.72, 0.36, PLAT, 6)
            box(m, c + d * 3.6 + N * 0.8, (0.9, 0.7, 0.9), GOLD, 0.0, bottom=True, rot=(0, -a, 0))
    es.hoop(m, c + N * 1.75, N, 1.85, 0.16, 0.17, GOLD, GOLD, 16)              # volante
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        d = V(math.cos(a), 0, math.sin(a))
        bar(m, c + N * 1.75 + d * 0.3, c + N * 1.75 + d * 2.35, 0.15, GOLD, 5)
        es.gem(m, c + N * 1.75 + d * 2.45, (0.26, 0.26, 0.26), GOLD_L)
    disc(0.6, 0.62, 1.45, GOLD, 10)
    es.gem(m, c + N * 2.15, (0.46, 0.4, 0.6), PLAT, PLAT[0])
    for s in (-1, 1):
        stack(m, (s * 8.6, -37.6, 0), 0.25 * s, 1.15, METALS[1], 4, 2)
        stack(m, (s * 12.4, -38.6, 0), 0.5 * s, 1.0, METALS[0 if s < 0 else 2], 3, 2)


# ---------------------------------------------------------------- mesa de tasación y tren de lingotes
TX, TY = -29.0, 2.4


def assay(m, rnd):
    W, G, S = p1.WOOD, p1.GOLD, p1.STONE
    for s in (-1, 1):
        box(m, (TX + s * 4.6, TY, 1.3), (1.9, 2.5, 2.5), S, 0.0)
        box(m, (TX + s * 4.6, TY, 0.28), (2.3, 2.9, 0.5), p1.STEP, 0.1)
        box(m, (TX + s * 4.6, TY, 2.5), (2.1, 2.7, 0.2), G, bottom=True)
    box(m, (TX, TY + 0.4, 1.5), (7.4, 0.35, 1.9), W)
    box(m, (TX, TY + 0.2, 1.5), (2.3, 0.2, 1.5), G)
    pu.coin(m, (TX, TY + 0.06, 1.5), 0.6, 0.14, (math.pi / 2, 0, 0))
    box(m, (TX, TY, 2.78), (12.4, 3.4, 0.4), W, 0.09, bottom=True)
    for s in (-1, 1):
        box(m, (TX + s * 6.1, TY, 2.78), (0.34, 3.56, 0.5), G, 0.06, bottom=True)
    # pie de la balanza
    pu.lathe(m, [(1.15, 0), (1.15, 0.25), (0.8, 0.5), (0.34, 0.8), (0.24, 3.0), (0.36, 3.15), (0.2, 3.4), (0.17, 5.9)], [S, G, G, G, G, G, G], 10, 0, V(TX, TY + 0.4, 2.98))
    # estante de atrás con farol
    y = TY + 4.6
    for x in (TX - 5.6, TX, TX + 5.6):
        p1.pier(m, x, y, 0.02, 1.1, 1.3)
        p1.timber(m, (x, y, 1.3), (x, y, 8.6), 0.55)
        p1.band(m, (x, y, 1.3), (x, y, 8.6), 0.93, 0.78, 0.4)
    for z in (2.9, 5.6):
        box(m, (TX, y, z), (11.6, 1.7, 0.28), W, 0.06, bottom=True)
        box(m, (TX, y - 0.88, z), (11.7, 0.12, 0.3), G, bottom=True)
    box(m, (TX, y + 0.75, 4.9), (11.2, 0.2, 5.6), (W[1], W[1], W[2]))
    box(m, (TX, y - 0.1, 8.75), (12.6, 2.3, 0.34), W, 0.08, bottom=True)
    box(m, (TX, y - 0.1, 9.0), (12.9, 2.6, 0.24), G, 0.08, bottom=True)
    for s in (-1, 1):
        bar(m, (TX + s * 5.6, y, 7.6), (TX + s * 5.6, y - 1.7, 7.6), 0.11, p1.IRON)
        pu.lantern(Sc(m, (TX + s * 5.6, y - 1.6, 7.6), s=1.6), 0, 0, 0)
    for x, yy, s in ((TX + 7.6, TY + 1.0, 1.9), (TX + 7.9, TY + 2.9, 1.5)):
        pu.sack(m, x, yy, 0.05, s)


def bars(m, rnd):
    """Lingotes de la mesa y del estante."""
    for x, t in ((-4.6, 0), (4.6, 2)):
        stack(m, (TX + x, TY - 0.3, 2.98), 0, 0.82, METALS[t], 3)
    for x in (-1.9, 1.9):
        stack(m, (TX + x, TY - 0.5, 2.98), 0, 0.7, GOLD, 2)
    y = TY + 4.5
    for z, row in ((3.04, (1, 0, 1, 2)), (5.74, (2, 1, 1, 0))):
        for k, t in enumerate(row):
            stack(m, (TX - 4.2 + 2.8 * k, y, z), 0, 0.78, METALS[t], 2 + (k + int(z)) % 2)


CART = (29.0, 6.6, 0.55)


def cart(m, rnd):
    W, G, I = p1.WOOD, p1.GOLD, p1.IRON
    ring = lambda w, d, z: [V(-w, -d, z), V(w, -d, z), V(w, d, z), V(-w, d, z)]
    es.loft(m, [ring(1.45, 2.1, 1.0), ring(1.85, 2.6, 2.9)], [W])
    m.face(ring(1.45, 2.1, 1.0), W[2], -UP)
    m.face(ring(1.7, 2.4, 2.6), W[2], UP)
    for s in (-1, 1):
        box(m, (s * 1.82, 0, 2.95), (0.34, 5.5, 0.36), G, 0.06, bottom=True)
        box(m, (0, s * 2.58, 2.95), (3.9, 0.34, 0.36), G, 0.06, bottom=True)
        for q in (-1, 1):
            bar(m, (s * 1.47, q * 2.12, 1.0), (s * 1.87, q * 2.62, 2.95), 0.2, G)
            pu.disc(m, (s * 1.62, q * 1.35, 0.62), 0.66, 0.3, I, 12, (0, s * math.pi / 2, 0))
            pu.disc(m, (s * 1.9, q * 1.35, 0.62), 0.3, 0.12, G, 8, (0, s * math.pi / 2, 0))
        es.gem(m, (s * 1.74, 0, 2.0), (0.2, 0.62, 0.62), G, pu.FLAME)
        es.gem(m, (0, s * 2.42, 2.0), (0.62, 0.2, 0.62), G, pu.FLAME)
        box(m, (s * 0.95, 0, 0.9), (0.4, 5.2, 0.36), I, bottom=True)


def cargo(m, rnd):
    for j, t in enumerate((0, 1, 2)):
        for z, xs in ((2.6, (-0.95, 0, 0.95)), (3.2, (-0.5, 0.5)), (3.8, (0,))):
            for x in xs:
                ingot(m, (x, (j - 1) * 1.55, z), math.pi / 2, 0.82, METALS[t])


# ---------------------------------------------------------------- armado
g.OUTCROPS = [(34.5, -26, 6.0, 5.6), (-34.5, -25, 5.8, 5.4), (19.5, -39.5, 4.6, 5.0), (-20.5, -39.5, 4.8, 6.0), (38.5, 3.0, 3.6, 4.2), (-38.6, 4.5, 3.6, 5.4)]
g.STONES = [(28, -9, 1.3), (-28.5, -13.5, 1.4), (9.5, -31, 1.0), (-9.5, -30.5, 1.1), (27.5, -19, 1.2), (-29, -20, 1.1), (24.5, -34, 1.3), (-24, -35, 1.3), (-24, 25.6, 1.3), (-36, 17.5, 1.3)]
g.SPIKES = [(40.5, -17, 1.9, 8.5), (30, -36.5, 1.7, 7.0), (-30.5, -36.5, 1.8, 7.5), (-41, -15, 1.7, 7.5), (41.5, 9.5, 1.4, 6.0), (-41.6, 9.0, 1.4, 6.0)]
LAMPS = [(-26.3, -9.5), (26.3, -26.3), (-26.3, -26.3), (4.6, -29.5), (-4.6, -29.5), (-26.3, 14.6)]
CRATES = [(-37.0, 0.6, 0.05, 0.08), (-37.2, 0.4, 3.05, -0.12), (38.0, 19.0, -0.1, 0.3)]
BARRELS = [(-37.2, 4.6, 0.05), (-23.4, 8.4, 0.05), (-20.9 - 3.2, 5.9, 0.05), (36.4, 21.8, -0.1)]


def build(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    assert len(en.CELLS) <= 128, len(en.CELLS)
    for n, pick in (("Paleta", lambda c: c[0]), ("Mascara", lambda c: (c[1],) * 3), ("Rugosidad", lambda c: (c[2],) * 3)):
        en.image(n + "Camara", pick, g.MODELS, n != "Paleta")
    sc = g.Scene(folder)
    walls, _, _ = ca.build(folder, sc.kit)
    for ob in walls:
        ob.name = ob.data.name = ob.name.replace("Can_Tramo", "P3_Pared")
        ob.data.materials.clear()
        ob.data.materials.append(sc.mats["Camara"])
        ob.data.transform(Matrix.Scale(g.WS, 4))
        ob.location *= g.WS
        ob.location.z = -0.3
    for name, pal, make, seed in (("Tablado", "Puestos", p1.deck, 3), ("Brocal", "Puestos", p1.shaft, 4), ("Losas", "Puestos", g.paths, 5),
                                  ("Castillete", "Puestos", p1.tower, 6), ("Letrero", "Puestos", sign, 7), ("Balde", "Puestos", p1.bucket, 8),
                                  ("Tunel", "Puestos", p1.tunnel, 10), ("Via", "Puestos", p1.rails, 11), ("Mesa", "Puestos", assay, 9),
                                  ("Techo", "Camara", g.vault, 21), ("Estalactitas", "Camara", g.hanging, 22), ("Suelo", "Camara", g.ground, 23),
                                  ("Terrazas", "Camara", terraces, 24), ("Arqueria", "Camara", arcade, 25), ("Tesoros", "Camara", riches, 26),
                                  ("Columnas", "Camara", columns, 27), ("Boveda", "Camara", vault_door, 28), ("Rocas", "Camara", g.boulders, 12),
                                  ("Sol", "Camara", emblem, 29), ("Lingotes", "Camara", bars, 30)):
        sc.put(sc.mesh("P3_" + name, pal, make, seed))
    sc.put(sc.mesh("P3_Balanza", "Puestos", pu.balanza, 6), (TX, TY + 0.4, 9.0), 0, 2.3)
    sc.put(sc.mesh("P3_Vagon", "Puestos", cart, 1), CART)
    sc.put(sc.mesh("P3_Carga", "Camara", cargo, 1), CART)
    va.LOW, va.HIGH = 0.75, 2.95
    posts = [sc.mesh("P3_Pilar_Linterna", "Jardin", lambda m, r: va.post_lantern(m)), sc.mesh("P3_Pilar_Oro", "Jardin", lambda m, r: va.post_crystal(m))]
    seg = sc.mesh("P3_Baranda", "Jardin", lambda m, r: va.segment(m))
    for k in range(4):
        a = -k * math.pi / 2
        turn = Matrix.Rotation(a, 3, 'Z')
        for i in range(4):
            x = -2 * p1.PITCH + i * p1.PITCH
            sc.put(posts[i % 2], turn @ V(x, p1.RAIL, 0.24), a)
            sc.put(seg, turn @ V(x + p1.PITCH / 2, p1.RAIL, 0.24), a, (p1.PITCH / va.SPAN, 1, 1))
    for name, pal, make, places in (("P3_Caja", "Puestos", p1.crate, CRATES), ("P3_Barril", "Puestos", p1.barrel, [(*b, b[0] * 1.7) for b in BARRELS]),
                                    ("P3_Farol", "Jardin", lambda m, r: ja.lamp(m, r), [(*l, -0.05, 0) for l in LAMPS])):
        me = sc.mesh(name, pal, make)
        for x, y, z, a in places:
            sc.put(me, (x, y, z), a)
    p1.reference(sc)
    for o in list(sc.ref.objects):
        if o.name.startswith(("REF_Cesped", "VagonGema")):
            bpy.data.objects.remove(o, do_unlink=True)
        elif o.name.startswith("REF_MINA"):
            o.data.body = "CÁMARA ÁUREA"
            bpy.context.view_layer.update()
            o.scale = tuple(s * 17.2 / o.dimensions.x for s in o.scale)
        elif o.name.startswith("REF_POZO"):
            o.data.body = "POZO 03"
    bpy.context.view_layer.update()
    return sc


g.LIGHTS[:] = [(x, y, z, (1, 0.667, 0.278), e) for x, y, z, e in ((-21, 24, 15, 700), (21, 24, 15, 700), (-13, 18, 9, 350), (13, 18, 9, 350), (-32, 26, 17, 800), (32, 26, 17, 800),
                                                             (-28, 0, 7, 450), (29, 22, 7, 600), (0, 14, 20, 350), (29, 4, 6, 300))]
g.SHOTS.clear()
g.SHOTS.update({"frente": ((0, -32, 12), (0, 10, 7.5), 62), "atras": ((0, 18, 12), (0, -20, 6), 65), "mesa": ((-10, -14, 8), (-30, 6, 5), 55), "tunel": ((6, -4, 9), (29, 24, 8), 60),
                "sol": ((-4, -4, 9), (-14, 30, 13), 62), "boveda": ((5, -17, 8), (-0.5, -40, 5.5), 58), "aerea": ((52, -66, 78), (0, 2, 0), 48)})

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    out = os.path.abspath(args[0])
    os.makedirs(out, exist_ok=True)
    scene = build(out)
    if "sinrevisar" not in args:
        g.check(scene)
    pick = [a.split("=")[1].split(",") for a in args if a.startswith("tomas=")]
    if "render" in args:
        g.shoot(scene, pick[0] if pick else list(g.SHOTS))
        for n in pick[0] if pick else list(g.SHOTS):
            os.replace(os.path.join(out, "Entrada2_%s.png" % n), os.path.join(out, "Entrada3_%s.png" % n))
    if "guardar" in args:
        for img in bpy.data.images:
            if img.source == 'FILE' and not img.packed_file and os.path.exists(bpy.path.abspath(img.filepath)):
                img.pack()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "Pozo03_Camara.blend"))
    if "export" in args:
        p1.export(scene, out, "P3_", "Entrada3")
