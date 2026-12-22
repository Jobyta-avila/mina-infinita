"""Entrada nueva del Pozo 1 (Mina Superficial): mismo escenario, con los modelos y las paletas del spawn.

    blender -b --factory-startup -P tools/pozo01-cantera.py -- <carpeta de salida> [render] [export]

Coordenadas de Blender: X a la derecha, Y hacia el castillete, Z arriba; el piso de la plataforma está en z = 0 y el
centro del pozo en el origen. En Roblox quedan como (x, z, -y) respecto del pivote de EntradaSierra01.
Reutiliza las paletas que ya están en Roblox: Puestos, Jardin, Canon, Montanas y Arboles.
Las colecciones REF no se exportan. Ver "Diseño técnico - Entrada del Pozo 1 nueva".
"""
import bpy, importlib.util, json, math, os, random, re, sys, types
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

TOOLS = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.normpath(os.path.join(TOOLS, "..", "assets", "models"))
sys.dont_write_bytecode = True


def load(name, edit=None):
    path = os.path.join(TOOLS, "blender-%s.py" % name)
    with open(path, encoding="utf-8-sig") as f:
        src = f.read()
    mod = types.ModuleType(name)
    mod.__file__ = path
    exec(compile(edit(src) if edit else src, path, "exec"), mod.__dict__)
    return mod


# ---------------------------------------------------------------- paredes: el generador del cañón con otro trazado
WS = 0.72                                   # la pared del spawn, a esta escala


def quarry(src):
    k = 1 / WS
    corner = [(-46, -46, 14), (46, -46, 14), (46, 46, 14), (-13, 46, 5), (-18, 32, 4), (-41, 32, 5), (-46, 21, 5)]
    pts = lambda rows: "[" + ", ".join("(" + ", ".join(str(round(v * k, 2) if i < 2 else v) for i, v in enumerate(r)) + ")" for r in rows) + "]"
    corners = "[" + ", ".join("(%.2f, %.2f, %.2f)" % tuple(v * k for v in r) for r in corner) + "]"
    clefts = [(46, -20, 7, 2.2, 1.0), (46, 26, 9, 2.4, 1.15), (18, 46, 7, 2.2, 1.2), (2, 46, 9, 2.2, 0), (-46, -8, 7, 2.3, 1.2),
              (-46, -30, 9, 2.0, 0), (-24, -46, 6, 2.2, 1.1), (6, -46, 9, 2.2, 0), (28, -46, 7, 2.2, 1.0)]
    veins = [(46, 4, 0.62, 0), (32, 46, 0.36, 0), (9, 46, 0.63, 0), (-6, 46, 0.36, 1), (-46, 8, 0.62, 0), (-46, -19, 0.36, 0),
             (-34, -46, 0.62, 1), (-8, -46, 0.63, 0), (18, -46, 0.36, 0), (46, -32, 0.36, 1)]
    vines = [(46, -10, 13, 5), (46, 14, 15, 5), (42, 42, 12, 4), (26, 46, 14, 5), (-5, 46, 12, 5), (-46, 1, 14, 5), (-46, -24, 12, 4),
             (-42, -42, 13, 5), (-15, -46, 15, 5), (0, -46, 11, 4), (22, -46, 14, 5), (38, -46, 12, 4), (-20, 32, 9, 4), (-39, 32, 10, 4)]
    for name, value in (("CORNERS", corners), ("CLEFTS", pts(clefts)), ("VEINS", pts(veins)), ("VINES", pts(vines))):
        src, n = re.subn(r"(?ms)^%s = \[.*?\](?=[ ]*(?:#[^\n]*)?\n(?!\s+\())" % name, lambda _: "%s = %s" % (name, value), src, count=1)
        assert n == 1, name
    src, n = re.subn(r"return abs\(p\.x\) < 9\.5 and p\.y < -45", "return -40 < p.x * %f < -19 and p.y * %f > 28" % (WS, WS), src)
    assert n == 1
    return src


pu, va, cam, es, ar = load("puestos"), load("vallas"), load("caminos"), load("estatuas"), load("arboles")
ca = load("canon-v2", quarry)
ja, fu = va.ja, pu.fu
box, bar, lathe, polar, UP = pu.box, pu.bar, pu.lathe, pu.polar, pu.UP
STONE, ROCK, GOLD, STEP, IRON, JOINT, WOOD = pu.STONE, pu.ROCK, pu.GOLD, pu.STEP, pu.IRON, pu.JOINT, pu.WOOD
GREEN, CREAM, SLATE, STEEL, GLASS, COPPER, NUGGET, TOPS, Q = (pu.GREEN, pu.CREAM, pu.SLATE, pu.STEEL, pu.GLASS, pu.COPPER, pu.NUGGET,
                                                             pu.TOPS, pu.Q)
DARK = (ROCK[2],) * 3
V = lambda x, y, z: Vector((x, y, z))
FRONT = V(0, -1, 0)
GRASS_Z = -0.12
TINT = {"Puestos": (0.8, 0.75, 0.74), "Jardin": (0.9, 0.85, 0.82), "Canon": (1, 1, 1), "Montanas": (1, 1, 1), "Arboles": (0.9, 0.92, 0.78)}


class Sc(pu.At):
    """Como pu.At, pero también escala."""
    def __init__(self, m, pos=(0, 0, 0), rot=(0, 0, 0), s=1.0):
        super().__init__(m, pos, rot)
        self.mat = self.mat @ Matrix.Scale(s, 4)


def timber(m, a, b, w, tones=WOOD):
    bar(m, a, b, w * 0.7071, tones)


def band(m, a, b, t, w, h, tones=GOLD):
    """Abrazadera cuadrada alrededor de una viga, a la fracción t."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    c = a.lerp(b, t)
    bar(m, c - d * h / 2, c + d * h / 2, w * 0.7071, tones)
    u = (d.cross(UP) if abs(d.z) < 0.9 else d.cross(V(1, 0, 0))).normalized()
    v = d.cross(u)
    for s in (-1, 1):
        m.face([c + d * s * h / 2 + u * x * w / 2 + v * y * w / 2 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], tones[1], d * s)


def pier(m, x, y, z, w, h, gold=True):
    """Pilar de piedra, como los de la fuente y las vallas."""
    at = V(x, y, z)
    sq = lambda prof, tones: lathe(m, [(r * Q, q) for r, q in prof], tones, 4, math.pi / 4, at)
    e = w / 2
    sq([(e + 0.32, 0), (e + 0.32, 0.4), (e + 0.22, 0.52), (e, 0.52)], [STEP, TOPS(STEP), TOPS(STEP)])
    j = 0.52 + (h - 0.9) * 0.5
    sq([(e + 0.12, 0.52), (e, 0.9), (e, j), (e - 0.08, j + 0.07), (e - 0.08, j + 0.15), (e, j + 0.22), (e, h - 0.45), (e + 0.16, h - 0.3), (e + 0.16, h),
        (0, h)], [STONE, STONE, (JOINT,) * 3, (JOINT,) * 3, (JOINT,) * 3, STONE, STONE[1:] + STONE[2:], STONE, TOPS(STONE)])
    if gold:
        sq([(e - 0.1, h), (e - 0.1, h + 0.2), (e - 0.3, h + 0.2)], [GOLD, TOPS(GOLD)])


# ---------------------------------------------------------------- plataforma y baranda
RAIL, PITCH = 19.05, 9.525
HOLE, SHAFT = 12.0, 13.3


def side_box(m, k, x, y, z, w, d, h, tones, bevel=0.0, **kw):
    """Caja en el lado k (0 = +Y) de un cuadrado; x corre a lo largo del lado."""
    a = -k * math.pi / 2
    c = Matrix.Rotation(a, 3, 'Z') @ V(x, y, z)
    box(m, c, (w, d, h), tones, bevel, rot=(0, 0, a), **kw)


def deck(m, rnd):
    boards, y0, y1 = 4, HOLE + 0.35, 18.1
    w = (y1 - y0) / boards
    for k in range(4):
        long = k % 2 == 0
        for i in range(boards):
            y = y0 + (i + 0.5) * w
            end = 18.1 if long else y0
            cuts, x = [-end], -end + rnd.uniform(5, 9)
            while x < end - 4:
                cuts.append(x)
                x += rnd.uniform(6.5, 10)
            cuts.append(end)
            for a, b in zip(cuts, cuts[1:]):
                t = rnd.choice((0, 0, 1))
                side_box(m, k, (a + b) / 2, y, -0.16, b - a - 0.08, w - 0.08, 0.32, (WOOD[t], WOOD[1], WOOD[2]), 0.05)
                for e in (a + 0.45, b - 0.45):                               # clavos dorados
                    side_box(m, k, e, y, 0.012, 0.16, 0.16, 0.05, GOLD)
        side_box(m, k, 0, HOLE + 0.17, -0.22, 2 * HOLE + 0.68, 0.34, 0.6, IRON, 0.05, bottom=True)      # filo de hierro
        for x in range(-9, 10, 6):
            side_box(m, k, x, HOLE + 0.17, -0.2, 0.7, 0.44, 0.66, GOLD, 0.05, bottom=True)
        for x in (-1, 1):
            side_box(m, k, x * (HOLE - 0.35), HOLE - 0.35, 0.0, 0.0001, 0.0001, 0.0001, GOLD) if False else None
        # bordillo de piedra bajo la baranda
        n = 13
        for i in range(n):
            a, b = -20.1 + 40.2 * i / n, -20.1 + 40.2 * (i + 1) / n
            if i == n - 1:
                b -= 2.0                                                    # la esquina es del lado siguiente
            side_box(m, k, (a + b) / 2, 19.1, -0.05, b - a - 0.06, 2.0, 0.62, STEP if i % 3 else (STEP[0], STEP[0], STEP[2]), 0.08)
        m.face([Matrix.Rotation(-k * math.pi / 2, 3, 'Z') @ V(x, y, -0.33) for x, y in ((-20, 20), (20, 20), (13, 13), (-13, 13))], WOOD[2], UP)


def shaft(m, rnd):
    """Pozo de sillares entre la plataforma y la primera capa."""
    top, low, rows = -0.5, -11.9, 5
    for k in range(4):
        turn = Matrix.Rotation(-k * math.pi / 2, 3, 'Z')
        P = lambda x, z, d: turn @ V(x, SHAFT + d, z)
        n = turn @ FRONT
        for r in range(rows):
            z0, z1 = low + (top - low) * r / rows, low + (top - low) * (r + 1) / rows
            cuts = [-SHAFT] + [-SHAFT + 2 * SHAFT * (i + (0.5 if r % 2 else 0) + rnd.uniform(-0.12, 0.12)) / 6 for i in range(0 if r % 2 else 1, 6)] + [SHAFT]
            for a, b in zip(cuts, cuts[1:]):
                g, d = 0.07, 0.2
                back = [P(a, z0, d), P(b, z0, d), P(b, z1, d), P(a, z1, d)]
                front = [P(a + g, z0 + g, 0), P(b - g, z0 + g, 0), P(b - g, z1 - g, 0), P(a + g, z1 - g, 0)]
                tone = ROCK[rnd.choice((0, 0, 1, 1, 2))] if r < 2 else STEP[rnd.choice((0, 2))] if r < 3 else STONE[rnd.choice((1, 2, 2))]
                m.face(front, tone, n)
                for i, s in enumerate((-UP, turn @ V(1, 0, 0), UP, turn @ V(-1, 0, 0))):
                    j = (i + 1) % 4
                    m.face([back[i], back[j], front[j], front[i]], ROCK[2], s + n)
        for z in (-1.2, -6.4):
            side_box(m, k, 0, SHAFT - 0.3, z, 2 * SHAFT, 0.6, 0.7, WOOD, bottom=True)
        for x in (-7, 0, 7):
            side_box(m, k, x, SHAFT - 0.32, -6.2, 0.75, 0.66, 11.2, WOOD)
            for z in (-1.2, -6.4):
                side_box(m, k, x, SHAFT - 0.34, z, 0.95, 0.8, 0.5, GOLD, 0.05, bottom=True)
        side_box(m, k, SHAFT - 0.45, SHAFT - 0.45, -6.2, 0.9, 0.9, 11.4, WOOD)
        p = turn @ V(3.5, SHAFT - 0.85, -1.55)
        pu.lantern(Sc(m, p, s=1.5), 0, 0, 0)
        for x in (-3.6,):                                                   # pepitas de cobre y hierro en la pared
            for i in range(4):
                pu.nugget(Sc(m, turn @ V(x + i * 0.75, SHAFT + 0.05, -4.3 + 0.45 * math.sin(i * 2.1)), (math.pi / 2, 0, -k * math.pi / 2), 1), (0, 0, 0),
                          0.42 - 0.05 * (i % 2), COPPER if (i + k) % 3 else STONE[0], rnd)


# ---------------------------------------------------------------- losas
R2 = lambda x, y: Vector((x, -y))           # punto de la escena -> punto de caminos.py


def rect(a, b, c, d):
    return [R2(a, c), R2(b, c), R2(b, d), R2(a, d)]


def pave(m, rnd, x0, x1, y0, y1, along="x", row=2.35, piece=3.0, curb=()):
    """Losas en hileras, con bordillo en los lados pedidos (n, s, e, w)."""
    c = 0.5
    lo, hi, le, ri = y0 + (c if "s" in curb else 0), y1 - (c if "n" in curb else 0), x0 + (c if "w" in curb else 0), x1 - (c if "e" in curb else 0)
    cam.flat(m, rect(x0 + 0.05, x1 - 0.05, y0 + 0.05, y1 - 0.05), -0.05)
    A, B, C, D = (le, ri, lo, hi) if along == "x" else (lo, hi, le, ri)       # A..B a lo largo, C..D filas
    put = lambda a, b, c_, d: rect(a, b, c_, d) if along == "x" else rect(c_, d, a, b)
    rows = max(1, round((D - C) / row))
    for r in range(rows):
        c0, c1 = C + (D - C) * r / rows, C + (D - C) * (r + 1) / rows
        n = max(1, round((B - A) / piece))
        shift = 0.5 if r % 2 and n > 1 else 0
        cuts = [A] + [A + (B - A) * (i + shift + rnd.uniform(-0.18, 0.18)) / n for i in range(0 if shift else 1, n)] + [B]
        for a, b in zip(cuts, cuts[1:]):
            cam.slab(m, put(a, b, c0, c1), -0.05, 0.05 + rnd.uniform(-0.015, 0.015), cam.tone(rnd))
    for s in curb:
        a, b = (x0, x1) if s in "ns" else (y0, y1)
        n = max(1, round((b - a) / 3))
        for i in range(n):
            p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
            r = {"n": (p, q, y1 - c, y1), "s": (p, q, y0, y0 + c), "e": (x1 - c, x1, p, q), "w": (x0, x0 + c, p, q)}[s]
            cam.slab(m, rect(*r), -0.15, 0.17, cam.DARK, cam.DARKER, gap=0.03, bevel=0.09)


def round_pad(m, rnd, x, y, r):
    c = R2(x, y)
    cam.flat(m, [cam.ring_point(c, r - 0.1, k * math.tau / 20) for k in range(20)], -0.045)
    r1 = r - 0.5
    for a, b, n in ((0, r1 * 0.36, 1), (r1 * 0.36, r1 * 0.7, 9), (r1 * 0.7, r1, 14)):
        if n == 1:
            cam.slab(m, [cam.ring_point(c, b, k * math.tau / 7) for k in range(7)], -0.05, 0.05, STONE[0])
            continue
        for k in range(n):
            g, h = (k + n * 0.13) * math.tau / n, (k + 1 + n * 0.13) * math.tau / n
            cam.slab(m, [cam.ring_point(c, a, g), cam.ring_point(c, b, g), cam.ring_point(c, b, h), cam.ring_point(c, a, h)], -0.05, 0.05, cam.tone(rnd))
    n = round(math.tau * r / 2.2)
    for k in range(n):
        g, h = k * math.tau / n, (k + 1) * math.tau / n
        cam.slab(m, [cam.ring_point(c, r1, g), cam.ring_point(c, r, g), cam.ring_point(c, r, h), cam.ring_point(c, r1, h)], -0.15, 0.17, cam.DARK,
                 cam.DARKER, gap=0.03, bevel=0.09)


def paths(m, rnd):
    a, b = 20.15, 25.2
    pave(m, rnd, -b, b, a, b, curb="n")
    pave(m, rnd, -b, b, -b, -a, curb="s")
    pave(m, rnd, -b, -a, -a, a, "y", curb="w")
    pave(m, rnd, a, b, -a, a, "y", curb="e")
    pave(m, rnd, -38, -b, 0.4, 15.6, "y", curb="nsw")
    pave(m, rnd, -3.4, 3.4, -33.2, -b, "y", curb="we")
    round_pad(m, rnd, 0, -37, 5.2)


# ---------------------------------------------------------------- castillete
WHEEL, SHEAVE = V(0, 21.6, 19.0), V(10, 12, 15.2)


def tower(m, rnd):
    for t in (-1, 1):
        a, b = V(16 * t, 21.4, 2.4), V(10 * t, 21.4, 17.6)
        c, d = V(16 * t, 26.6, 2.4), V(10 * t, 22.2, 17.4)
        for p in (a, c):
            pier(m, p.x, p.y, -0.1, 2.9, 2.9)
        timber(m, a, b, 1.35)
        timber(m, c, d, 1.15)
        for f in (0.06, 0.36, 0.95):
            band(m, a, b, f, 1.62, 0.55)
        band(m, a, b, 0.7, 1.55, 0.4, IRON)
        band(m, c, d, 0.1, 1.4, 0.5)
        band(m, c, d, 0.6, 1.36, 0.4, IRON)
        timber(m, a.lerp(b, 0.3), c.lerp(d, 0.3), 0.7)                       # travesaños del costado
        timber(m, a.lerp(b, 0.34), c.lerp(d, 0.68), 0.55)
        timber(m, V(11.6 * t, 21.4, 13.9), V(4.4 * t, 21.4, 17.2), 0.85)      # tornapuntas
        band(m, V(11.6 * t, 21.4, 13.9), V(4.4 * t, 21.4, 17.2), 0.5, 1.05, 0.4)
        # escuadras de hierro de la viga de arriba
        for x in (9.9,):
            box(m, (t * x, 20.52, 17.9), (2.5, 0.2, 2.0), IRON, bottom=True)
            for i in (-0.8, 0.8):
                for z in (17.3, 18.5):
                    pu.disc(m, (t * x + i, 20.43, z), 0.19, 0.14, GOLD, 6, (math.pi / 2, 0, 0))
        # farol grande a cada lado del letrero
        bar(m, (13.0 * t, 21.0, 9.7), (13.0 * t, 19.0, 9.7), 0.14, IRON)
        pu.lantern(Sc(m, (13.0 * t, 19.2, 9.7), s=1.9), 0, 0, 0)
    box(m, (0, 21.5, 17.9), (24.5, 1.7, 1.6), WOOD, 0.12, bottom=True)
    for t in (-1, 1):
        box(m, (12.35 * t, 21.5, 17.9), (0.5, 1.95, 1.85), GOLD, 0.08, bottom=True)
    box(m, (0, 21.5, 14.55), (22.6, 1.1, 0.95), WOOD, 0.08, bottom=True)
    # techito de pizarra detrás de la rueda no: la rueda se ve libre. Rueda de hierro con filo dorado
    es.hoop(m, WHEEL, (0, 1, 0), 4.2, 0.42, 0.34, IRON, IRON, 20)
    es.hoop(m, WHEEL, (0, 1, 0), 4.62, 0.2, 0.1, GOLD, GOLD, 20)
    es.hoop(m, WHEEL, (0, 1, 0), 3.72, 0.26, 0.12, GOLD, GOLD, 20)
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        bar(m, WHEEL + V(math.cos(a), 0, math.sin(a)) * 0.7, WHEEL + V(math.cos(a), 0, math.sin(a)) * 3.75, 0.2, STEEL)
    pu.disc(m, WHEEL + V(0, 0.95, 0), 1.0, 1.9, IRON, 10, (math.pi / 2, 0, 0))
    pu.disc(m, WHEEL + V(0, -0.9, 0), 0.72, 0.3, GOLD, 8, (math.pi / 2, 0, 0))
    es.gem(m, WHEEL + V(0, -1.25, 0), (0.42, 0.3, 0.55), ((3, 1), (3, 2), (3, 3)), (3, 0))
    for s in (-1, 1):                                                       # soportes del eje
        for t in (-1, 1):
            timber(m, V(2.3 * t, 21.6 + s * 1.05, 18.5), V(0.1 * t, 21.6 + s * 1.05, 19.3), 0.5)
    # pescante y polea sobre la boca
    arm = V(SHEAVE.x, 11.1, 15.95)
    timber(m, (SHEAVE.x, 21.4, 15.95), arm, 0.8)
    band(m, (SHEAVE.x, 21.4, 15.95), arm, 0.95, 1.05, 0.5)
    band(m, (SHEAVE.x, 21.4, 15.95), arm, 0.5, 1.0, 0.35, IRON)
    timber(m, (10.8, 20.8, 11.4), (SHEAVE.x, 14.8, 15.7), 0.55)
    es.hoop(m, SHEAVE - UP * 0.35, (1, 0, 0), 0.72, 0.22, 0.2, GOLD, IRON, 12)
    pu.disc(m, SHEAVE - UP * 0.35 - V(0.3, 0, 0), 0.34, 0.6, IRON, 8, (0, math.pi / 2, 0))
    rope = CREAM
    bar(m, WHEEL + V(1.6, 0, 4.2), SHEAVE + V(0, 0.4, 0.3), 0.13, rope, 5)
    bar(m, SHEAVE + V(0, 0, -0.9), V(10, 12, 6.0), 0.12, rope, 5)


def sign(m, rnd):
    y = 19.3
    def board(z, w, h, face, frame):
        box(m, (0, y + 0.1, z), (w, 0.4, h), face)
        for s in (-1, 1):
            box(m, (0, y, z + s * (h / 2 + 0.14)), (w + 0.6, 0.72, 0.3), frame, 0.06, bottom=True)
            box(m, (s * (w / 2 + 0.14), y, z), (0.3, 0.72, h), frame)
            for q in (-1, 1):
                box(m, (s * (w / 2 + 0.14), y - 0.05, z + q * (h / 2 + 0.14)), (0.62, 0.86, 0.62), STONE, 0.08, bottom=True)
    slate = (SLATE[1],) * 3
    board(12.05, 21.2, 2.75, slate, GOLD)
    board(9.05, 8.4, 1.55, slate, GOLD)
    for s in (-1, 1):
        bar(m, (s * 8.2, 20.0, 13.4), (s * 8.2, 21.2, 14.3), 0.2, IRON)
        bar(m, (s * 3.2, y + 0.1, 9.9), (s * 3.2, y + 0.1, 10.7), 0.13, IRON)
        ar.crystal(m, V(s * 10.75, y + 0.05, 13.75), (s * 0.25, 0, 1), 0.36, 1.7, spin=0.3)
        ar.crystal(m, V(s * 10.45, y + 0.05, 13.75), (-s * 0.5, 0, 1), 0.24, 1.0, sides=5)
    for s in (-1, 1):                                                       # picos cruzados
        t = Sc(m, (0, y - 0.28 - 0.12 * s, 14.55), (0, s * 0.85, 0), 1.35)
        pu.pick(t, 0, 0, 0.75, GOLD if s > 0 else STEEL)
    es.gem(m, (0, y - 0.72, 14.75), (0.5, 0.35, 0.62), (COPPER,) * 3, NUGGET)


def bucket(m, rnd):
    at = V(10, 12, 2.6)
    lathe(m, [(1.05, 0), (1.5, 2.2), (1.28, 2.2), (1.2, 1.7)], [WOOD, TOPS(WOOD), (WOOD[2],) * 3], 10, 0, at)
    for z, r in ((0.15, 1.12), (1.15, 1.32), (1.95, 1.49)):
        lathe(m, [(r - 0.05, z - 0.02), (r + 0.04, z), (r + 0.08, z + 0.26), (r - 0.02, z + 0.28)], [IRON if z > 1 and z < 1.5 else GOLD] * 3, 10, 0, at)
    m.face([at + polar(k * math.tau / 10, 1.22, 1.75) for k in range(10)], ROCK[2], UP)
    for t in (-1, 1):
        bar(m, at + V(t * 1.4, 0, 2.0), at + V(0, 0, 3.5), 0.09, IRON)
    for x, y, s, tone in ((0, 0, 0.75, COPPER), (0.65, 0.2, 0.5, STONE), (-0.6, 0.3, 0.55, NUGGET), (0.1, -0.65, 0.5, STONE), (-0.4, -0.5, 0.42, COPPER),
                          (0.3, 0.7, 0.45, ROCK)):
        pu.nugget(m, at + V(x, y, 1.75), s, tone, rnd)


# ---------------------------------------------------------------- almacén
def storage(m, rnd):
    x0, x1, y0, y1 = -36.0, -23.0, 2.0, 14.0
    ridge, eave, over = 10.9, 7.4, 1.35
    xm = (x0 + x1) / 2
    slope = (ridge - eave) / (x1 + over - xm)
    zr = lambda x: ridge - abs(x - xm) * slope
    for x in (x0, x1):
        for y in (y0, y1):
            pier(m, x, y, 0.02, 1.2, 1.9)
            timber(m, (x, y, 1.9), (x, y, zr(x) - 0.6), 0.62)
            band(m, (x, y, 1.9), (x, y, zr(x) - 0.6), 0.82, 0.82, 0.4)
            t = 1 if x == x0 else -1
            timber(m, (x, y, 5.2), (x + t * 2.0, y, zr(x + t * 2.0) - 0.7), 0.36)
        timber(m, (x, y0 - 1, zr(x) - 0.62), (x, y1 + 1, zr(x) - 0.62), 0.5)
        for y in (y0 - 1, y1 + 1):
            box(m, (x, y, zr(x) - 0.62), (0.62, 0.2, 0.62), GOLD, bottom=True)
    for y in (y0, y1):
        timber(m, (x0, y, 6.4), (x1, y, 6.4), 0.5)
        timber(m, (xm, y, 6.4), (xm, y, ridge - 0.42), 0.42)
        band(m, (x0, y, 6.4), (x1, y, 6.4), 0.5, 0.72, 0.6)
    timber(m, (xm, y0 - 1.3, ridge - 0.42), (xm, y1 + 1.3, ridge - 0.42), 0.5)
    for y in (y0 - 1.3, y1 + 1.3):
        s = -1 if y < y0 else 1
        lathe(pu.At(m, (xm, y, ridge - 0.42), (s * -math.pi / 2, 0, 0)), [(0.36, 0), (0.42, 0.2), (0.0, 0.75)], [GOLD, GOLD], 6)
    # toldo a rayas, con ondas hacia la plataforma
    n, a0, a1 = 11, y0 - 1.2, y1 + 1.2
    for s in (-1, 1):
        ex = xm + s * (x1 + over - xm)
        up = V(s * slope, 0, 1)
        for k in range(n):
            a, b = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
            c = GREEN if k % 2 == 0 else CREAM
            mx, sag = (xm + ex) / 2, 0.22
            for (p, zp), (q, zq) in (((xm, ridge), (mx, zr(mx) - sag)), ((mx, zr(mx) - sag), (ex, zr(ex)))):
                m.face([V(p, a, zp), V(p, b, zp), V(q, b, zq), V(q, a, zq)], c[0], up)
                m.face([V(p, a, zp - 0.1), V(p, b, zp - 0.1), V(q, b, zq - 0.1), V(q, a, zq - 0.1)], c[2], -up)
            z = zr(ex)
            w = (b - a) * 0.17
            for off, tone, d in ((0.03, c[0], s), (0, c[2], -s)):
                m.face([V(ex + s * off, a, z), V(ex + s * off, b, z), V(ex + s * off, b, z - 0.7), V(ex + s * off, b - w, z - 1.05), V(ex + s * off, a + w, z - 1.05),
                        V(ex + s * off, a, z - 0.7)], tone, V(d, 0, 0))
        for y, d in ((a0, -1), (a1, 1)):                                     # filo dorado de los frentes
            mx = (xm + ex) / 2
            for (p, zp), (q, zq) in (((xm, ridge), (mx, zr(mx) - 0.22)), ((mx, zr(mx) - 0.22), (ex, zr(ex)))):
                bar(m, (p, y, zp - 0.05), (q, y, zq - 0.05), 0.17, GOLD)
    for x, y in ((x1, y0), (x1, y1), (x0, y0)):
        bar(m, (x, y, 5.9), (x + 1.0, y, 5.9), 0.1, IRON)
        pu.lantern(Sc(m, (x + 0.9, y, 5.9), s=1.5), 0, 0, 0)
    # banco con minerales y balanza de mostrador, hacia la plataforma
    bx, by = -25.6, 10.2
    box(m, (bx, by, 1.35), (2.4, 5.2, 2.5), STONE)
    box(m, (bx, by, 0.25), (2.7, 5.5, 0.45), STEP, 0.08)
    box(m, (bx + 1.23, by, 1.5), (0.1, 3.9, 1.3), GREEN)
    for s in (-1, 1):
        box(m, (bx + 1.26, by, 1.5 + s * 0.71), (0.16, 4.2, 0.14), GOLD, bottom=True)
        box(m, (bx + 1.26, by + s * 2.03, 1.5), (0.16, 0.14, 1.3), GOLD)
    pu.coin(m, (bx + 1.28, by, 1.5), 0.48, 0.12, (0, math.pi / 2, 0))
    box(m, (bx, by, 2.66), (2.6, 5.4, 0.14), GOLD)
    box(m, (bx, by, 2.85), (2.9, 5.7, 0.28), WOOD, 0.07, bottom=True)
    for dy, tone in ((-1.75, COPPER), (0.0, STEEL), (1.75, NUGGET)):
        box(m, (bx, by + dy, 3.2), (1.7, 1.4, 0.45), (WOOD[0], WOOD[0], WOOD[1]))
        for i, (dx, e) in enumerate(((-0.4, -0.3), (0.35, -0.25), (0.0, 0.32), (0.0, 0.0))):
            pu.nugget(m, (bx + dx, by + dy + e, 3.38 + (0.25 if i == 3 else 0)), 0.36, tone, rnd)
    # tablero de herramientas al fondo
    box(m, (x0 + 0.5, 8.0, 3.4), (0.24, 9.4, 4.2), WOOD)
    for k in range(1, 8):
        box(m, (x0 + 0.64, 3.3 + k * 1.175, 3.4), (0.04, 0.08, 4.1), (WOOD[2],) * 3)
    box(m, (x0 + 0.5, 8.0, 5.55), (0.4, 9.7, 0.2), GOLD, bottom=True)
    for y, head in ((5.2, GOLD), (8.0, pu.BRIGHT), (10.8, STEEL)):
        pu.pick(Sc(m, (x0 + 0.95, y, 4.9), (0, 0, math.pi / 2), 1.45), 0, 0, 0, head)
    for x, y, s in ((-24.6, 3.6, 2.1), (-26.6, 2.6, 1.8), (-25.9, 4.6, 1.6), (-34.4, 13.0, 1.9)):
        pu.sack(m, x, y, 0.05, s)
    pu.hammer(m, (-26.6, 12.4, 3.15), (math.pi / 2, 0, 0.8), 1.2)


def crate(m, rnd):
    h = 1.5
    box(m, (0, 0, h), (2.76, 2.76, 2.76), WOOD)
    for a in range(4):
        turn = a * math.pi / 2
        t = pu.At(m, (0, 0, h), (0, 0, turn))
        for z in (-1.3, 1.3):
            box(t, (0, -1.42, z), (3.0, 0.2, 0.42), (WOOD[0], WOOD[0], WOOD[1]), bottom=True)
        box(t, (0, -1.4, 0), (0.36, 0.12, 3.2), (WOOD[1],) * 3, rot=(0, 0.76, 0))
        box(t, (-1.4, -1.4, 0), (0.42, 0.42, 3.0), (WOOD[0], WOOD[0], WOOD[1]))
        for z in (-1.28, 1.28):
            box(t, (-1.4, -1.4, z), (0.56, 0.56, 0.48), GOLD, 0.05, bottom=True)
    for x in (-0.85, 0, 0.85):
        box(m, (x, 0, 2 * h - 0.06), (0.78, 2.6, 0.14), (WOOD[1],) * 3, 0.04)


def barrel(m, rnd):
    lathe(m, [(0.92, 0), (1.18, 0.8), (1.24, 1.5), (1.18, 2.2), (0.92, 3.0), (0.78, 3.0), (0.78, 2.84), (0, 2.84)],
          [WOOD, (WOOD[0], WOOD[0], WOOD[1]), (WOOD[0], WOOD[0], WOOD[1]), WOOD, TOPS(GOLD), (WOOD[2],) * 3, TOPS(WOOD)], 12)
    for z, r0, r1, t in ((0.2, 1.02, 1.08, IRON), (0.95, 1.24, 1.27, GOLD), (1.82, 1.27, 1.24, GOLD), (2.58, 1.08, 1.02, IRON)):
        lathe(m, [(r0 - 0.05, z - 0.01), (r0 + 0.02, z), (r1 + 0.02, z + 0.24), (r1 - 0.05, z + 0.25)], [t] * 3, 12)


# ---------------------------------------------------------------- túnel y vía
def tunnel(m, rnd):
    cx, f, back = 29.0, 25.6, 33.5
    R, spring, top, half = 3.9, 4.6, 11.2, 7.3
    P = lambda x, z, y=f: V(cx + x, y, z)
    # cara de sillares alrededor del hueco
    rows = 6
    for r in range(rows):
        z0, z1 = r * top / rows, (r + 1) * top / rows
        zc = (z0 + z1) / 2
        hollow = R + 0.35 if zc < spring else math.sqrt(max((R + 0.55) ** 2 - (zc - spring) ** 2, 0)) if zc < spring + R + 0.55 else 0
        spans = [(-half, -hollow), (hollow, half)] if hollow > 0.6 else [(-half, half)]
        for a, b in spans:
            n = max(1, round((b - a) / 2.3))
            for i in range(n):
                p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
                d = rnd.choice((0, 0.0, 0.14))
                box(m, P((p + q) / 2, zc, f + 0.8 - d), (q - p - 0.05, 1.6, z1 - z0 - 0.05), (STONE[0], STONE[rnd.choice((0, 1, 1, 2))], STONE[2]), 0.08)
    m.face([P(-half + 0.1, 0, f + 0.35), P(-R - 0.3, 0, f + 0.35), P(-R - 0.3, top, f + 0.35), P(-half + 0.1, top, f + 0.35)], JOINT, FRONT)
    m.face([P(half - 0.1, 0, f + 0.35), P(R + 0.3, 0, f + 0.35), P(R + 0.3, top, f + 0.35), P(half - 0.1, top, f + 0.35)], JOINT, FRONT)
    # dovelas y jambas
    n = 11
    vs = [(math.cos(k * math.pi / n), math.sin(k * math.pi / n)) for k in range(n + 1)]
    for k, (p, q) in enumerate(zip(vs, vs[1:])):
        key = k == n // 2
        r0, r1, h = R - 0.05, R + (1.75 if key else 1.15), 0.7 if key else 0.42
        tone = GOLD if key else (STONE if k % 2 else STEP)
        A = lambda e, r, d: P(e[0] * r, spring + e[1] * r, f - d)
        mid = V(p[0] + q[0], 0, p[1] + q[1])
        m.face([A(p, r0, h), A(q, r0, h), A(q, r1, h), A(p, r1, h)], tone[0 if key or k % 2 else 0], FRONT)
        m.face([A(p, r1, h), A(q, r1, h), A(q, r1, -0.6), A(p, r1, -0.6)], pu.shade(tone, mid), mid)
        m.face([A(p, r0, h), A(q, r0, h), A(q, r0, -2.0), A(p, r0, -2.0)], JOINT, -mid)
        if key:
            for e, s in ((p, 1), (q, -1)):
                m.face([A(e, r0, h), A(e, r1, h), A(e, r1, 0), A(e, r0, 0)], tone[1], V(s, 0, 0))
    es.gem(m, P(0, spring + R + 0.85, f - 0.75), (0.5, 0.34, 0.66), (COPPER,) * 3, NUGGET)
    for s in (-1, 1):
        for i in range(3):
            box(m, P(s * (R + 0.5), 0.8 + i * 1.5 + 0.02, f + 0.2), (1.15, 1.3, 1.45), STEP if i % 2 else STONE, 0.08)
        pier(m, cx + s * (half + 0.3), f + 0.2, -0.05, 2.1, 8.6)                # pilares con farol
        lamp = Sc(m, P(s * (half + 0.3), 8.72, f + 0.2), s=0.0001)
        bar(m, P(s * (half + 0.3), 6.7, f - 0.8), P(s * (half + 0.3), 6.7, f - 1.9), 0.13, IRON)
        pu.lantern(Sc(m, P(s * (half + 0.3), 6.7, f - 1.75), s=1.7), 0, 0, 0)
        ar.crystal(m, P(s * (half + 0.3), 8.6, f + 0.2), (0, 0, 1), 0.6, 2.6, spin=0.3)
        ar.crystal(m, P(s * (half + 0.3) + 0.35, 8.6, f + 0.1), (0.5, -0.1, 1), 0.34, 1.4, sides=5)
        ar.crystal(m, P(s * (half + 0.3) - 0.35, 8.6, f), (-0.5, -0.3, 1), 0.3, 1.2, sides=5)
    # cornisa con filo dorado
    box(m, P(0, top + 0.12, f + 1.0), (2 * half - 1.2, 2.6, 0.26), GOLD, bottom=True)
    box(m, P(0, top + 0.6, f + 1.0), (2 * half - 0.8, 3.0, 0.75), STEP, 0.14, bottom=True)
    # interior oscuro con marcos de madera
    prof = [P(R, 0)] + [P(math.cos(k * math.pi / 8) * R, spring + math.sin(k * math.pi / 8) * R) for k in range(9)] + [P(-R, 0)]
    heart = P(0, spring)
    for p, q in zip(prof, prof[1:]):
        m.face([p, q, V(q.x, back, q.z), V(p.x, back, p.z)], ROCK[2], heart - (p + q) / 2)
    m.face([V(p.x, back, p.z) for p in prof], ROCK[2], FRONT)
    for y in (27.6, 30.6):
        for s in (-1, 1):
            timber(m, (cx + s * 3.3, y, 0), (cx + s * 2.9, y, 6.3), 0.7)
            timber(m, (cx + s * 3.0, y, 5.0), (cx + s * 1.5, y, 6.4), 0.4)
        timber(m, (cx - 3.6, y, 6.6), (cx + 3.6, y, 6.6), 0.75)
        band(m, (cx - 3.6, y, 6.6), (cx + 3.6, y, 6.6), 0.5, 0.95, 0.5)
    pu.lantern(Sc(m, (cx, 27.4, 6.3), s=1.4), 0, 0, 0)


def rail_path():
    return [(29, 33), (29, 24), (29, 15.5), (29, 7)] + [(21 + 8 * math.cos(i * math.pi / 14), 7 - 8 * math.sin(i * math.pi / 14)) for i in range(1, 7)]


def rails(m, rnd):
    pts = [V(x, y, 0) for x, y in rail_path()]
    L = [0.0]
    for a, b in zip(pts, pts[1:]):
        L.append(L[-1] + (b - a).length)
    def at(s):
        i = min(max(sum(x <= s for x in L) - 1, 0), len(pts) - 2)
        t = (pts[i + 1] - pts[i]).normalized()
        return pts[i] + t * (s - L[i]), t
    # balasto: franja de piedra molida con bordes irregulares
    n = round(L[-1] / 2.4)
    side = lambda t: V(-t.y, t.x, 0)
    rows = []
    for k in range(n + 1):
        p, t = at(L[-1] * k / n)
        rows.append([p + side(t) * w + UP * z for w, z in ((-2.7 + rnd.uniform(-0.25, 0.25), -0.12), (-2.0, 0.2), (2.0, 0.2), (2.7 + rnd.uniform(-0.25, 0.25), -0.12))])
    for a, b in zip(rows, rows[1:]):
        for i, tone in ((0, ROCK[1]), (1, STEP[2]), (2, ROCK[1])):
            m.face([a[i], a[i + 1], b[i + 1], b[i]], tone, UP)
    k, s = 0, 0.6
    while s < L[-1] - 0.3:
        p, t = at(s)
        yaw = math.atan2(t.y, t.x) + math.pi / 2 + rnd.uniform(-0.05, 0.05)
        box(m, p + UP * 0.28, (3.9, 0.72, 0.28), WOOD if k % 3 else (WOOD[1], WOOD[1], WOOD[2]), 0.06, rot=(0, 0, yaw))
        for e in (-1, 1):
            box(m, p + side(t) * e * 1.05 + UP * 0.43, (0.62, 0.36, 0.1), IRON, rot=(0, 0, yaw))
        s += 1.7
        k += 1
    for e in (-1, 1):
        line = []
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            line.append(p + side(d) * e * 1.05)
        for a, b in zip(line, line[1:]):
            bar(m, a + UP * 0.6, b + UP * 0.6, 0.17, STEEL)
    p, t = at(L[-1] - 0.3)                                                   # tope de la vía
    yaw = math.atan2(t.y, t.x) + math.pi / 2
    turn = pu.At(m, p, (0, 0, yaw))
    for e in (-1, 1):
        box(turn, (e * 1.05, 0, 0.95), (0.55, 0.55, 1.7), WOOD)
    box(turn, (0, 0, 1.45), (3.3, 0.5, 0.75), WOOD, 0.06, bottom=True)
    for e in (-1, 1):
        box(turn, (e * 1.5, 0, 1.45), (0.3, 0.62, 0.88), GOLD, 0.04, bottom=True)


# ---------------------------------------------------------------- roca suelta y plantas (paleta del cañón)
def outcrop(m, rnd, x, y, r, h, sides=9):
    """Peña de estratos con pasto encima, como las paredes."""
    at, spin = V(x, y, GRASS_Z - 0.4), rnd.uniform(0, 1)
    j = [rnd.uniform(0.74, 1.2) for _ in range(sides)]
    turn, wide = rnd.uniform(0, math.pi), rnd.uniform(1.12, 1.4)              # alargada, y cada capa un poco corrida
    lean = polar(rnd.uniform(0, math.tau), r * 0.12)
    tilt = polar(rnd.uniform(0, math.tau), h * 0.09)
    prof = [(1.0, 0), (0.93, 0.26, ca.PLUM), (0.84, 0.28, ca.PLUM), (0.8, 0.58, ca.TERRA), (0.86, 0.6, ca.ORANGE), (0.84, 0.72, ca.SAND), (0.74, 0.74, ca.SAND),
            (0.68, 0.93, ca.ORANGE), (0.74, 0.92, ca.GRASS), (0.7, 1.0, ca.GRASS), (0.34, 1.07, ca.GRASS), (0.0, 1.09, ca.GRASS)]
    grow = Matrix.Rotation(turn, 3, 'Z') @ Matrix.Diagonal((wide, 1 / wide, 1)) @ Matrix.Rotation(-turn, 3, 'Z')

    def ring(q, z):
        out = []
        for s in range(sides):
            d = polar(spin + s * math.tau / sides, q * j[s] * (1 + 0.09 * math.sin(s * 5 + round(z * 3.4) * 2.3)))
            up = h * z + (d.dot(tilt) + 0.2 * math.sin(s * 3 + z * 4) if 0 < z else 0)
            out.append(at + grow @ (d * r) + lean * z + UP * up)
        return out
    last = ring(*prof[0])
    for (q, z, tones), (q0, z0) in zip(prof[1:], [p[:2] for p in prof]):
        cur = ring(q, z)
        for s in range(sides):
            i = (s + 1) % sides
            out = polar(spin + (s + 0.5) * math.tau / sides, (z - z0) * h) - UP * (q - q0) * r
            pts = [last[s], last[i], cur[i], cur[s]] if q > 0 else [last[s], last[i], cur[s]]
            if q > 0 and abs(z - z0) > 0.1:
                ca.rock(m, rnd, pts, tones, out.normalized(), UP.cross(out).normalized())
            else:
                m.face(pts, tones[0] if out.z > 0 else tones[2], out)
        last = cur


def rocks(m, rnd):
    for x, y, r, h in OUTCROPS:
        outcrop(m, rnd, x, y, r, h)
        away = math.atan2(y, x)                                              # escalón más bajo a un lado, sin salir hacia la plataforma
        g = away + rnd.choice((-1, 1)) * rnd.uniform(1.1, 1.6)
        outcrop(m, rnd, *(V(x, y, 0) + polar(g, r * 0.85)).xy, r * 0.62, h * rnd.uniform(0.45, 0.6), 7)
        for k in range(3):
            a = rnd.uniform(0, math.tau)
            s = rnd.uniform(0.6, 1.2)
            es.boulder(m, rnd, V(x, y, 0) + polar(a, r * 1.05, s * 0.2), (s * 1.1, s, s * 0.75), ca.PLUM if k % 2 else ca.TERRA, 11, 0.12)
    for x, y, s in STONES:
        es.boulder(m, rnd, (x, y, s * 0.2), (s * 1.15, s, s * 0.8), ca.PLUM if rnd.random() < 0.7 else ca.MAUVE, 13, 0.12)
    for x, y, s in BUSHES:
        for k in range(3):
            q = s * rnd.uniform(0.75, 1.1)
            es.boulder(m, rnd, V(x, y, 0) + polar(k * 2.1 + x, s * 0.75, q * 0.5), (q * 1.1, q * 1.1, q * 0.9), ca.LEAVES, 12, 0.1)


def ground_crystals(m, rnd):
    for x, y, s in CRYSTALS:
        ar.fan(m, rnd, V(x, y, -0.2), (rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), 1), 0.75 * s, 4.2 * s, around=5, spread=0.6)


def clump(kind):
    def make(m, rnd):
        for k in range(9):
            a = rnd.uniform(0, math.tau)
            ja.blade(m, polar(rnd.uniform(0, math.tau), rnd.uniform(0, 0.8)), a, rnd.uniform(0.4, 0.75), rnd.uniform(0.6, 1.15), 0.15)
        for k in range(4 if kind != "g" else 0):
            p = polar(k * 1.7 + 0.4, rnd.uniform(0.35, 0.95))
            top = p + polar(k, 0.12, rnd.uniform(0.95, 1.4))
            if kind == "d":
                ja.daisy(m, rnd, p, top, polar(k, 0.2))
            elif kind == "t":
                ja.tulip(m, rnd, p, top, (ja.YELLOW, (1, 3)) if k % 2 else (ja.PINK, ja.PINK_D))
            else:
                ja.bells(m, rnd, p, top)
    return make


OUTCROPS = [(37, -4, 4.6, 4.4), (33.5, -26, 6.2, 5.6), (39.5, -14, 5.0, 7.5), (-33.5, -24, 6.0, 5.2), (-39.5, -12, 5.2, 7.6), (-39, 24, 6.0, 6.6), (-27, 33, 6.2, 5.0),
            (6.5, 38, 5.6, 4.6), (-14, 39.5, 5.0, 6.6), (17, -38.5, 5.6, 5.0), (-18, -39, 5.4, 6.0), (38, 8.5, 4.2, 6.0)]
STONES = [(28, -9, 1.3), (-28.5, -7, 1.4), (-27.5, 21, 1.2), (12, 31, 1.5), (-20.5, 29.5, 1.3), (8.5, -31, 1.2), (-9.5, -30, 1.4), (27.5, -19, 1.2), (-29, -16, 1.1),
          (34.5, 2.5, 1.2), (19.5, 29, 1.0), (24.5, -33, 1.4), (-26, -33, 1.3), (24.6, 11.5, 0.8)]
BUSHES = [(29.5, -15.5, 1.7), (33, 11.5, 1.5), (-31, -10, 1.6), (-30, 22.5, 1.7), (-9, 33, 1.6), (13.5, 35, 1.5), (-11, -34.5, 1.6), (11, -34, 1.7), (27, -36, 1.6),
          (-27, -28, 1.5), (39.5, 21.5, 1.6), (-41, 5, 1.6), (0, 41.5, 1.8), (-41.5, 14, 1.5), (41, -24, 1.6)]
CRYSTALS = [(-22.5, 27.8, 0.8), (30.5, -3.5, 0.75), (-28.2, -20.5, 0.85), (23.5, -28.5, 0.8), (8, -41, 0.9), (20.5, 38.5, 1.0)]
# (x, y, z, escala, tipo): repartidos para que ninguno tape la escena desde la plataforma
TREES = [(33.5, -26, 5.3, 0.95, "p"), (-33.5, -24, 5.0, 0.9, "o"), (-39, 24, 6.7, 0.9, "p"), (-27, 33, 4.8, 0.85, "o"), (6.5, 38, 4.4, 0.95, "p"), (-14, 39.5, 6.6, 0.8, "p"),
         (17, -38.5, 4.9, 0.85, "o"), (-18, -39, 6.1, 0.85, "p"), (38, 8.5, 6.1, 0.7, "p"),
         (36, -34, 0, 1.25, "p"), (-37, -35, 0, 1.3, "p"), (-32, -31.5, 0, 0.9, "p"), (28.5, -39.5, 0, 1.05, "p"), (40, 1.5, 0, 0.95, "o"), (-35, -3.8, 0, 0.95, "o"),
         (15.5, 41, 0, 1.15, "p"), (-3.5, 38.5, 0, 1.0, "o"), (-33.5, 39, 0, 1.25, "p"), (-41, 34, 0, 1.0, "p"), (-7.5, -40, 0, 1.0, "o"), (40.5, 14.5, 0, 0.8, "o"),
         (30, -31, 0, 0.8, "o"), (-41.5, -20, 0, 1.0, "p"), (41, -8.5, 0, 0.9, "p")]
LAMPS = [(-26.3, 19.0), (-26.3, -2.2), (26.3, -26.3), (-26.3, -26.3), (4.6, -29.5), (-4.6, -29.5)]
CRATES = [(-31.0, 4.0, 0.05, 0.08), (-27.9, 7.0, 0.05, -0.1), (-31.0, 4.2, 3.05, -0.12), (-34.0, 4.1, 0.05, -0.06), (38.4, 24.6, -0.1, 0.3)]
BARRELS = [(-34.2, 7.4, 0.05), (-34.4, 10.3, 0.05), (-31.8, 11.8, 0.05), (38.8, 21.4, -0.1), (-23.8, -1.6, 0.05)]


# ---------------------------------------------------------------- armado
def material(name, folder, rows=None, module=None):
    """Material de una paleta; con `rows`, primero escribe sus imágenes."""
    paths = ["Paleta", "Mascara", "Rugosidad"]
    if rows:
        module.ROWS = rows
        imgs = [module.image(p + name, pick, folder, i > 0) for i, (p, pick) in enumerate(zip(paths, (lambda c: c[0], lambda c: (c[1],) * 3, lambda c: (c[2],) * 3)))]
    else:
        imgs = []
        for i, p in enumerate(paths):
            f = os.path.join(MODELS, p + name + ".png")
            img = bpy.data.images.load(f) if os.path.exists(f) else None
            if img and i:
                img.colorspace_settings.name = 'Non-Color'
            imgs.append(img)
        dark = bpy.data.images.new("Negro", 4, 4)
        imgs = [i or dark for i in imgs]
    mat = pu.cv.material(name + "_Mat", *imgs)
    nt = mat.node_tree
    tex = next(l.from_node for l in nt.links if l.to_socket.name == "Base Color")
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = 'RGBA', 'MULTIPLY'
    mix.inputs[0].default_value = 1
    a, b = [s for s in mix.inputs if s.type == 'RGBA']
    b.default_value = (*TINT[name], 1)
    nt.links.new(tex.outputs[0], a)
    out = next(s for s in mix.outputs if s.type == 'RGBA')
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    nt.links.new(out, bsdf.inputs["Base Color"])
    return mat


class Scene:
    def __init__(self, folder):
        self.folder, self.places = folder, {}
        self.kit, self.ref = (bpy.data.collections.new(n) for n in ("KIT", "REF"))
        for c in (self.kit, self.ref):
            bpy.context.scene.collection.children.link(c)
        self.mats = {"Puestos": material("Puestos", folder, pu.PALETTE, pu.cv), "Jardin": material("Jardin", folder, ja.PALETTE, ja.cv),
                     "Canon": material("Canon", folder, ca.PALETTE, ca.cv), "Montanas": material("Montanas", folder), "Arboles": material("Arboles", folder)}

    def mesh(self, name, pal, make, seed=1):
        m = pu.cv.Mesh()
        make(m, random.Random(seed))
        me = m.finish(name)
        me.materials.append(self.mats[pal])
        return me

    def put(self, me, pos=(0, 0, 0), yaw=0.0, scale=1.0, ref=False):
        ob = bpy.data.objects.new(me.name, me)
        (self.ref if ref else self.kit).objects.link(ob)
        ob.location, ob.rotation_euler.z = pos, yaw
        ob.scale = scale if isinstance(scale, tuple) else (scale,) * 3
        return ob


def bring(path):
    bpy.ops.import_scene.fbx(filepath=os.path.join(MODELS, path))
    out = {}
    for o in list(bpy.context.selected_objects):
        if o.type == 'MESH':
            o.data.transform(o.matrix_world.to_3x3().to_4x4())
            out[o.name] = o.data
    for o in list(bpy.context.selected_objects):
        bpy.data.objects.remove(o, do_unlink=True)
    return out


def build(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = Scene(folder)
    # paredes
    walls, _, wall = ca.build(folder, sc.kit)
    for ob in walls:
        ob.name = ob.data.name = ob.name.replace("Can_Tramo", "P1_Pared")
        ob.data.materials.clear()
        ob.data.materials.append(sc.mats["Canon"])
        ob.data.transform(Matrix.Scale(WS, 4))
        ob.location *= WS
        ob.location.z = -0.3
    # piezas únicas
    for name, pal, make, seed in (("P1_Tablado", "Puestos", deck, 3), ("P1_Brocal", "Puestos", shaft, 4), ("P1_Losas", "Puestos", paths, 5),
                                  ("P1_Castillete", "Puestos", tower, 6), ("P1_Letrero", "Puestos", sign, 7), ("P1_Balde", "Puestos", bucket, 8),
                                  ("P1_Almacen", "Puestos", storage, 9), ("P1_Tunel", "Puestos", tunnel, 10), ("P1_Via", "Puestos", rails, 11),
                                  ("P1_Rocas", "Canon", rocks, 12), ("P1_Cristales", "Jardin", ground_crystals, 13)):
        sc.put(sc.mesh(name, pal, make, seed))
    # baranda: pilares y tramos
    va.LOW, va.HIGH = 0.75, 2.95
    posts = [sc.mesh("P1_Pilar_Linterna", "Jardin", lambda m, r: va.post_lantern(m)), sc.mesh("P1_Pilar_Cristal", "Jardin", lambda m, r: va.post_crystal(m))]
    seg = sc.mesh("P1_Baranda", "Jardin", lambda m, r: va.segment(m))
    for k in range(4):
        a = -k * math.pi / 2
        turn = Matrix.Rotation(a, 3, 'Z')
        for i in range(4):
            x = -2 * PITCH + i * PITCH
            sc.put(posts[(i + k * 0) % 2], turn @ V(x, RAIL, 0.24), a)
            sc.put(seg, turn @ V(x + PITCH / 2, RAIL, 0.24), a, (PITCH / va.SPAN, 1, 1))
    # repetidas
    me = sc.mesh("P1_Caja", "Puestos", crate)
    for x, y, z, a in CRATES:
        sc.put(me, (x, y, z), a)
    me = sc.mesh("P1_Barril", "Puestos", barrel)
    for x, y, z in BARRELS:
        sc.put(me, (x, y, z), x * 1.7)
    me = sc.mesh("P1_Farol", "Jardin", lambda m, r: ja.lamp(m, r))
    for x, y in LAMPS:
        sc.put(me, (x, y, -0.05))
    me = sc.mesh("P1_Jardinera", "Jardin", lambda m, r: ja.planter(m, r, "tbdtdtbtdtbdt", (ja.PINK, ja.PINK_D)), 8)
    sc.put(me, (0, -37, 0.03), 0, 1.25)
    tufts = [sc.mesh("P1_Mata_" + k, "Jardin", clump(k), i + 30) for i, k in enumerate("gdtb")]
    rnd, spots = random.Random(44), []
    busy = [(x, y, r * 1.05) for x, y, r, _ in OUTCROPS] + [(x, y, 1.6) for x, y, _ in STONES + BUSHES + CRYSTALS] + [(0, -37, 6.4)] + [(x, y, 1.4) for x, y in LAMPS]
    while len(spots) < 64:
        x, y = rnd.uniform(-42, 42), rnd.uniform(-42, 42)
        if max(abs(x), abs(y)) < 26.2 or (x < -20 and -1 < y < 17) or (abs(x) < 4.6 and y < 0) or (x > 24 and -3 < y) and abs(x - 29) < 4 or (x > 17 and y > 24):
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < c * c for a, b, c in busy) or any((x - a) ** 2 + (y - b) ** 2 < 9 for a, b in spots):
            continue
        spots.append((x, y))
        sc.put(tufts[rnd.choice((0, 0, 1, 1, 2, 3))], (x, y, GRASS_Z), rnd.uniform(0, 6), rnd.uniform(1.1, 1.6))
    # árboles
    trees = {}
    for key, f in (("p", "Env_PineTree_v2"), ("o", "Env_OakTree_v2")):
        me = next(iter(bring(f + ".fbx").values()))
        me.materials.clear()
        me.materials.append(sc.mats["Arboles"])
        me.name = "Pino" if key == "p" else "Roble"
        trees[key] = me
    for x, y, z, s, key in TREES:
        sc.put(trees[key], (x, y, z - 0.25), rnd.uniform(0, 6), s)
    n = 22                                                                   # y sobre las paredes
    for k in range(n):
        u = (k + rnd.uniform(0.15, 0.85)) * ca.LEN / n
        p = ca.at(u, wall.skin(u, wall.top(u)) - rnd.uniform(3.2, 5.0), wall.top(u)) * WS
        sc.put(trees["p"], (p.x, p.y, p.z - 0.1), rnd.uniform(0, 6), rnd.uniform(0.5, 0.95))
    # montañas
    mons = bring("Montanas_Kit.fbx")
    for me in mons.values():
        me.materials.clear()
        me.materials.append(sc.mats["Montanas"])
    cycle = ["Mon_Alta_A", "Mon_Doble", "Mon_Meseta_A", "Mon_Alta_B", "Mon_Torre_A", "Mon_Meseta_B", "Mon_Doble", "Mon_Alta_B", "Mon_Torre_B", "Mon_Alta_A", "Mon_Meseta_A",
             "Mon_Doble", "Mon_Torre_A", "Mon_Alta_B"]
    for k, name in enumerate(cycle):
        a = k * math.tau / len(cycle) + 0.22
        r, tower_ = 76, "Torre" in name
        s = rnd.uniform(0.4, 0.46) if tower_ else rnd.uniform(0.3, 0.37)
        q = max(abs(math.cos(a)), abs(math.sin(a)))
        r = min(64 / q, 78) + (0 if tower_ else 5)
        sc.put(mons[name], (r * math.cos(a), r * math.sin(a), -1.5), a + math.pi / 2, s)
    for deg, name in ((0, "Mon_Meseta_A"), (-25, "Mon_Meseta_B"), (180, "Mon_Meseta_B"), (198, "Mon_Meseta_B"), (216, "Mon_Meseta_A")):      # tapan los huecos hacia el spawn y los vecinos
        g = math.radians(deg)
        sc.put(mons[name], (72 * math.cos(g), 72 * math.sin(g), -1.5), g + math.pi / 2, (0.3, 0.3, 0.34))
    # referencias
    reference(sc)
    bpy.context.view_layer.update()
    return sc


def reference(sc):
    m = bpy.data.materials.new("Cesped")
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs["Base Color"].default_value = (0.062, 0.23, 0.05, 1)
    b.inputs["Roughness"].default_value = 1
    for x0, x1, y0, y1 in ((-60, 60, 20, 60), (-60, 60, -60, -20), (-60, -20, -20, 20), (20, 60, -20, 20)):
        me = bpy.data.meshes.new("REF_Cesped")
        me.from_pydata([(x0, y0, GRASS_Z), (x1, y0, GRASS_Z), (x1, y1, GRASS_Z), (x0, y1, GRASS_Z)], [], [(0, 1, 2, 3)])
        me.materials.append(m)
        sc.put(me, ref=True)
    d = bpy.data.materials.new("Fondo")
    d.diffuse_color = (0.05, 0.05, 0.06, 1)
    me = bpy.data.meshes.new("REF_Fondo")
    me.from_pydata([(-14, -14, -11.9), (14, -14, -11.9), (14, 14, -11.9), (-14, 14, -11.9)], [], [(0, 1, 2, 3)])
    me.materials.append(d)
    sc.put(me, ref=True)
    with bpy.data.libraries.load(os.path.join(MODELS, "VagonGema.blend")) as (src, dst):
        dst.meshes = ["VagonGema"]
    sc.put(dst.meshes[0], (29, 7.35, 0.72), ref=True)
    font = bpy.data.fonts.load("C:/Windows/Fonts/ARLRDBD.TTF")
    tx = bpy.data.materials.new("Texto")
    tx.use_nodes = True
    b = next(n for n in tx.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs["Base Color"].default_value = b.inputs["Emission Color"].default_value = (1, 0.75, 0.36, 1)
    b.inputs["Emission Strength"].default_value = 0.6
    for z, txt, w in ((12.05, "MINA SUPERFICIAL", 18.6), (9.05, "POZO 01", 6.2)):
        cu = bpy.data.curves.new(txt, 'FONT')
        cu.body, cu.font, cu.align_x, cu.align_y, cu.extrude = txt, font, 'CENTER', 'CENTER', 0.034
        cu.materials.append(tx)
        o = bpy.data.objects.new("REF_" + txt, cu)
        sc.ref.objects.link(o)
        o.rotation_euler.x, o.location = math.pi / 2, (0, 19.12, z)
        bpy.context.view_layer.update()
        o.scale = (w / o.dimensions.x,) * 3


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
    # desde cualquier cámara posible, el spawn y los pozos vecinos quedan tapados
    verts, faces = [], []
    for o in sc.kit.objects:
        if o.data.name.startswith(("P1_Pared", "Mon_", "P1_Tablado", "P1_Brocal", "P1_Losas")):
            base = len(verts)
            verts += [o.matrix_world @ v.co for v in o.data.vertices]
            faces += [[base + i for i in p.vertices] for p in o.data.polygons]
    for o in sc.ref.objects:
        if o.name.startswith(("REF_Cesped", "REF_Fondo")):
            base = len(verts)
            verts += [o.matrix_world @ v.co for v in o.data.vertices]
            faces += [[base + i for i in p.vertices] for p in o.data.polygons]
    tree, bad, count = BVHTree.FromPolygons(verts, faces), [], 0
    cast = lambda eye, d, far: tree.ray_cast(eye, d, far)[0] is not None
    for off in ((0, 0, 0), (22, 0, 8), (-22, 0, 8), (0, 22, 8), (0, -22, 8)):   # los mismos rayos que PlatformRoom.spec
        eye = V(0, -16, 3.5) + V(*off)
        for yaw in range(0, 360, 10):
            for pitch in range(-80, 1, 10):
                d = polar(math.radians(yaw), math.cos(math.radians(pitch)), math.sin(math.radians(pitch)))
                count += 1
                if not cast(eye, d, 400):
                    bad.append(("prueba", off, yaw, pitch))
    # y cada cámara posible (a 22 de una cabeza dentro de la baranda) contra el spawn y los pozos vecinos
    for x in range(-40, 41, 8):
        for y in range(-40, 41, 8):
            flat_ = math.hypot(max(abs(x) - 18, 0), max(abs(y) - 18, 0))
            for z in (3, 9, 15, 21):
                if math.hypot(flat_, max(z - 9, 0)) > 22:
                    continue
                for tx, ty in ((-2315, 287), (-1714, -505), (-2000, 0), (-200, 0), (200, 0), (-200, 30), (200, -30), (400, 0)):
                    for tz in (-13, 4, 22):
                        d = V(tx - x, ty - y, tz - z)
                        count += 1
                        if not cast(V(x, y, z), d.normalized(), d.length):
                            bad.append(("lejos", (x, y, z), (tx, ty, tz)))
    print("MIRADAS", count, "abiertas", len(bad), "de la prueba", [b for b in bad if b[0] == "prueba"][:8], "lejos", [b for b in bad if b[0] == "lejos"][::9][:8])
    ext = [max(abs((o.matrix_world @ Vector(c))[i]) for o in sc.kit.objects for c in o.bound_box) for i in (0, 1)]
    print("EXTENSION", [round(e, 1) for e in ext], "(el pozo vecino está a 200)")


def shoot(sc, names, night=False, size=(1600, 900), samples=40, fast=False):
    s = bpy.context.scene
    s.world = bpy.data.worlds.new("Cielo")
    s.world.use_nodes = True
    nt = s.world.node_tree
    bg = next(n for n in nt.nodes if n.type == 'BACKGROUND')
    mix = nt.nodes.new('ShaderNodeMixRGB')
    amb, sky = (((0.10, 0.13, 0.3, 1), (0.015, 0.03, 0.12, 1)) if night else ((0.62, 0.7, 0.88, 1), (0.13, 0.42, 1.0, 1)))
    mix.inputs[1].default_value, mix.inputs[2].default_value = amb, sky
    nt.links.new(nt.nodes.new('ShaderNodeLightPath').outputs[0], mix.inputs[0])
    nt.links.new(mix.outputs[0], bg.inputs[0])
    for o in [o for o in s.objects if o.type == 'LIGHT']:
        bpy.data.objects.remove(o, do_unlink=True)
    sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", 'SUN'))
    s.collection.objects.link(sun)
    sun.rotation_euler = (0.62, 0.42, 0)
    sun.data.energy, sun.data.angle, sun.data.color = (0.35, 0.1, (0.55, 0.65, 1)) if night else (3.4, 0.03, (1, 0.92, 0.8))
    if night:
        for p, e in [((x, y, 5.6), 500) for x, y in LAMPS] + [((t * 13, 18.4, 8.4), 700) for t in (-1, 1)] + [((29, 23, 6), 900), ((-24, 8, 5), 900), ((0, 10, -4), 500),
                                                                                                             ((0, -10, -4), 500)]:
            l = bpy.data.objects.new("Luz", bpy.data.lights.new("Luz", 'POINT'))
            s.collection.objects.link(l)
            l.location, l.data.energy, l.data.color, l.data.shadow_soft_size = p, e, (1, 0.66, 0.32), 0.6
    cam_ = bpy.data.objects.get("Camara") or bpy.data.objects.new("Camara", bpy.data.cameras.new("Camara"))
    if cam_.name not in s.collection.objects:
        s.collection.objects.link(cam_)
    s.camera = cam_
    cam_.data.sensor_fit, cam_.data.angle_y = 'VERTICAL', math.radians(70)
    s.render.engine = 'CYCLES'
    s.cycles.samples, s.cycles.use_denoising = samples, True
    if fast:
        s.render.engine = 'BLENDER_EEVEE'
        s.eevee.taa_render_samples = 24
        s.eevee.use_raytracing = True
    s.render.resolution_x, s.render.resolution_y = size
    s.view_settings.view_transform = 'Standard'
    for name in names:
        pos, look, fov = SHOTS[name]
        cam_.location = pos
        cam_.data.angle_y = math.radians(fov)
        cam_.rotation_euler = (Vector(look) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
        s.render.filepath = os.path.join(sc.folder, "Entrada1_" + name + ("_noche" if night else "") + ".png")
        bpy.ops.render.render(write_still=True)
        print("IMAGEN", s.render.filepath)


SHOTS = {
    "frente": ((0, -32, 12), (0, 10, 6), 60), "atras": ((0, 18, 12), (0, -20, 4), 65), "almacen": ((-6, -6, 8), (-30, 9, 4), 55),
    "tunel": ((8, -2, 9), (29, 22, 5), 55), "aerea": ((52, -66, 78), (0, 2, 0), 48), "baranda": ((-11, -13.5, 5.2), (6, 16, 3), 60),
    "pozo": ((-9, -15, 9), (3, 6, -8), 65),
}

def export(sc, folder, prefix="P1_", base="Entrada1"):
    """Entrada1_Kit.fbx: cada malla una vez, centrada en su caja. Entrada1_Lugares.json: paleta y copias de cada una
    (medida, centro y giro en Roblox, respecto del piso de la plataforma)."""
    T = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
    data, parts = {}, []
    for o in sc.kit.objects:
        me = o.data
        name = me.name if me.name.startswith(prefix) else prefix + me.name
        lo, hi = (Vector([f(v.co[i] for v in me.vertices) for i in range(3)]) for f in (min, max))
        mid, size = (lo + hi) / 2, hi - lo
        if name not in data:
            m = me.copy()
            m.transform(Matrix.Translation(-mid))
            m.materials.clear()
            m.name = name
            ob = bpy.data.objects.new(name, m)
            bpy.context.scene.collection.objects.link(ob)
            parts.append(ob)
            data[name] = {"paleta": me.materials[0].name.replace("_Mat", ""), "copias": []}
        rot = T @ o.matrix_world.to_3x3().normalized() @ T.transposed()
        c = T @ (o.matrix_world @ mid)
        data[name]["copias"].append([round(v, 4) for v in (size.x * o.scale.x, size.z * o.scale.z, size.y * o.scale.y, *c, *(x for r in rot for x in r))])
    with open(os.path.join(folder, base + "_Lugares.json"), "w") as f:
        json.dump(data, f, separators=(",", ":"))
    print("FBX", fu.export_kit(parts, folder, base + "_Kit.fbx"), len(parts), "mallas")


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    out = os.path.abspath(args[0])
    os.makedirs(out, exist_ok=True)
    scene = build(out)
    check(scene)
    pick = [a.split("=")[1].split(",") for a in args if a.startswith("tomas=")]
    if "render" in args:
        fast = "rapido" in args
        shoot(scene, pick[0] if pick else list(SHOTS), size=(960, 540) if fast else (1600, 900), samples=12 if fast else 48, fast=fast or "eevee" in args)
    if "noche" in args:
        shoot(scene, pick[0] if pick else ["frente"], night=True, size=(960, 540) if "rapido" in args else (1600, 900), samples=24 if "rapido" in args else 64, fast="rapido" in args or "eevee" in args)
    if "guardar" in args:
        for img in bpy.data.images:                                          # el vagón arrastra una imagen que ya no existe
            if img.source == 'FILE' and not img.packed_file and os.path.exists(bpy.path.abspath(img.filepath)):
                img.pack()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "Pozo01_Cantera.blend"))
    if "export" in args:
        export(scene, out)
