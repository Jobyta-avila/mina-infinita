"""Templo Esmeralda: la sala del parkour del Pozo 6 (Ruinas Preciosas), según la imagen de referencia de la usuaria.

    blender -b --factory-startup -P tools/blender-templo-esmeralda.py -- <carpeta de salida> [export] [render] [tomas=a,b] [guardar]

El recorrido se lee de assets/models/Templo_Curso.json (tools/curso-templo.js). Usa las piezas de blender-boveda-aurea.py,
blender-geoda-encantada.py y blender-estatuas.py. Ver "Diseño técnico - Templo Esmeralda del Pozo 6".

Qué hay: pilares de piedra tostada sobre un pozo de luz esmeralda; dos losas de jade y oro que se desvanecen (6 y 11);
dos columpios colgados de un arco (8 y 9); un ídolo sonriente; cascadas, cristales, enredaderas y braseros; y al final un
balcón con el portal redondo. Las barras de jade son adorno. Lo que se pisa sigue siendo la caja del juego.
"""
import bpy, importlib.util, json, math, os, random, re, sys
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.join(HERE, "..", "assets", "models")
_spec = importlib.util.spec_from_file_location("boveda", os.path.join(HERE, "blender-boveda-aurea.py"))
bov = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bov)
en, es = bov.en, bov.es
P, D, UP, G, S, strip = en.P, en.D, en.UP, bov.G, en.S, bov.strip
SEED, LIFT = 611, en.LIFT

# ---------------------------------------------------------------- recorrido
BOXES = json.load(open(os.path.join(MODELS, "Templo_Curso.json"), encoding="utf-8"))
PLAT = [(b["x"], b["y"], b["z"], b["size"]) for b in BOXES[1:-1]]
KIND = {i: b["t"] for i, b in enumerate(BOXES)}
AX = {i: b["ax"] for i, b in enumerate(BOXES)}
START, FINISH, ROOF = (0.0, -16.0, 0.0), tuple(BOXES[-1][k] for k in "xyz"), 48
JADES = [i for i, t in KIND.items() if t == "jade"]
SWINGS = [i for i, t in KIND.items() if t == "columpio"]
POOL = -38.0                                       # superficie del agua esmeralda
BOT = POOL - 2
MARGIN, LIMIT, WALL = 24, 61, 2
_xs = [(b["x"] - b["size"] / 2 - b["ax"], b["x"] + b["size"] / 2 + b["ax"]) for b in BOXES]
_zs = [(b["z"] - b["size"] / 2 - b["az"], b["z"] + b["size"] / 2 + b["az"]) for b in BOXES]
X0, X1 = max(min(a for a, _ in _xs) - MARGIN, -LIMIT) + WALL, min(max(b for _, b in _xs) + MARGIN, LIMIT) - WALL
Z0, Z1 = min(a for a, _ in _zs) - MARGIN + WALL, max(b for _, b in _zs) + MARGIN - WALL
FX, FH, FZ = FINISH
CX, CZ = (X0 + X1) / 2, (Z0 + Z1) / 2
for _k, _v in dict(PLAT=PLAT, FINISH=FINISH, ROOF=ROOF, X0=X0, X1=X1, Z0=Z0, Z1=Z1, ROUTE=[START] + [p[:3] for p in PLAT] + [FINISH],
                   HALVES=[12.0] + [p[3] / 2 for p in PLAT] + [12.0], BRIDGE=[], FX=FX, FH=FH, FZ=FZ, PERIM=2 * ((X1 - X0) + (Z1 - Z0)),
                   FLOOR=BOT, CX=CX, CZ=CZ, START=START).items():
    setattr(en, _k, _v)
    setattr(bov, _k, _v)
en.WALL_ROWS = [BOT - 2, -30, -20, -10, 0, 10, 20, 30, 38]
PORTAL_Z, CHEST_X, route_gap = en.PORTAL_Z, en.CHEST_X, en.route_gap

# ---------------------------------------------------------------- paleta: piedra tostada, roca morada, oro, jade y esmeralda
# La piedra lleva un brillo propio leve: el ambiente bajo tierra del juego es un gris bajo y la apagaba (Play, 2026-12-22).
en.CELLS.clear()
bov.METAL.clear()
mat = bov.mat
TAN = mat((232, 200, 168), (202, 168, 140), (156, 126, 112), glow=48, rough=215)
TAN_D = mat((190, 158, 136), (158, 130, 118), (120, 98, 98), glow=40, rough=220)
SLATE = mat((142, 126, 142), (112, 98, 116), (82, 71, 90), glow=32, rough=225)
SLATE_D = mat((104, 94, 114), (80, 72, 92), (58, 52, 70), glow=28, rough=230)
TEAL = mat((58, 96, 96), (40, 74, 76), (26, 52, 58), rough=235)                 # roca honda, teñida por el agua
TEAL_D = mat((36, 116, 92), (24, 88, 72), (14, 58, 52), glow=18, rough=235)
NIGHT = mat((40, 48, 62), (30, 37, 50), (21, 27, 38), rough=240)                # fondo y bóveda
SEAM = mat((92, 74, 76), (72, 58, 64), (54, 44, 52), rough=240)
GOLD = mat((255, 222, 104), (246, 184, 58), (196, 128, 40), glow=48, rough=90, metal=60)
JADE = mat((122, 226, 142), (74, 188, 116), (40, 138, 92), glow=20, rough=80)
JADE_L = mat((196, 255, 200), (136, 240, 164), (88, 206, 134), glow=70, rough=60)
EMER = mat((92, 240, 170), (34, 204, 132), (12, 146, 98), glow=60, rough=40)
EMER_L = mat((168, 255, 212), (96, 244, 176), (48, 210, 142), glow=100, rough=40)
WATER = mat((122, 244, 208), (62, 218, 176), (32, 180, 146), glow=50, rough=45)
FOAM = mat((206, 255, 236), (164, 248, 216), (118, 228, 192), glow=50, rough=90)
GLOWP = mat((72, 236, 122), (52, 222, 110), (40, 202, 100), glow=100, rough=60)   # el agua del fondo, encendida
LEAF = mat((150, 214, 74), (92, 172, 60), (48, 122, 58), glow=36, rough=200)
LEAF_D = mat((92, 172, 68), (58, 132, 58), (32, 92, 54), glow=30, rough=205)
ROPE = mat((234, 186, 110), (200, 148, 82), (150, 106, 62), rough=235)
FIRE = mat((255, 240, 160), (255, 204, 92), (250, 158, 48), glow=130, rough=40)
CLOTH = mat((62, 158, 112), (40, 126, 92), (26, 92, 74), rough=235)
INK = mat((104, 74, 66), (84, 58, 56), (64, 44, 46), rough=240)                  # ojos y boca del ídolo
for _k, _v in dict(PLATE=TAN, RIM=TAN_D, ROCK=SLATE, SEAM=SEAM, BRASS=GOLD, BRONZE=GOLD, GOLD=GOLD, STONE=TAN, STONE_D=TAN_D, FIRE=FIRE).items():
    setattr(bov, _k, _v)
for _k, _v in dict(PLATE=TAN, RIM=NIGHT, ROCK=NIGHT, DEEP=[NIGHT, TEAL, TEAL], AME=EMER, AME_D=EMER, AME_L=EMER, TURQ=EMER, TIP=EMER_L[0], TIP_T=EMER_L[0],
                   GOLD=GOLD, TEMPLE=TAN, TEMPLE_D=TAN_D, MOSS=LEAF).items():
    setattr(en, _k, _v)


def light_at(p, color, rng, br):
    bov.light_at(p, color, rng, br, False)


class At:
    """Malla movida y girada: lo que se le dibuje sale en `c`, girado `a` radianes, a escala `s`. El frente es -Y."""
    def __init__(self, m, c, a=0.0, s=1.0):
        self.m, self.c, self.r, self.s = m, Vector(c), Matrix.Rotation(a, 3, 'Z'), s

    def face(self, pts, tone, out):
        self.m.face([self.c + self.r @ (Vector(p) * self.s) for p in pts], tone, self.r @ Vector(out))


V = lambda x, y, z: Vector((x, y, z))
facing = lambda d: math.atan2(d.y, d.x) + math.pi / 2          # giro para que el frente (-Y) mire hacia d


# ---------------------------------------------------------------- adornos chicos
def rhombus(m, c, right, out, s, gem=True):
    """Rombo de oro en relieve con otro más chico adentro (o una esmeralda)."""
    for k, w in ((1.0, 0.26), (0.5, 0.2)) if not gem else ((1.0, 0.3),):
        q = [c + right * s * 0.72 * k, c + UP * s * k, c - right * s * 0.72 * k, c - UP * s * k]
        for i in range(4):
            strip(m, q[i], q[(i + 1) % 4], w * s, GOLD, out, 0.12)
    if gem:
        n = out.normalized()
        r = s * 0.5
        tip = c + n * r * 0.55
        q = [c + right * r * 0.75, c + UP * r, c - right * r * 0.75, c - UP * r]
        for i in range(4):
            mid = (q[i] + q[(i + 1) % 4]) / 2 - c
            m.face([q[i] + n * 0.02, q[(i + 1) % 4] + n * 0.02, tip], (EMER_L[0], EMER[0], EMER[2], EMER[1])[i], n + mid.normalized())


def spiral(m, c, right, out, s):
    """Marco cuadrado con una greca adentro."""
    p = lambda x, y: c + right * x * s + UP * y * s
    path = [(-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1)]
    path2 = [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5), (-0.5, 0.0), (0.05, 0.0)]
    for pts, w in ((path, 0.24), (path2, 0.2)):
        for a, b in zip(pts, pts[1:]):
            strip(m, p(*a), p(*b), w * s, GOLD, out, 0.12)


def leaf(m, foot, d, length, w, trio):
    """Hoja ancha, doblada por el medio, con las dos caras."""
    d = d.normalized()
    side = d.cross(UP)
    side = side.normalized() if side.length > 0.1 else Vector((1, 0, 0))
    up = side.cross(d).normalized()
    a, b, tip = foot + d * length * 0.32, foot + d * length * 0.66 - UP * length * 0.06, foot + d * length - UP * length * 0.24
    for s in (-1, 1):
        e1, e2 = a + side * s * w * 0.9 + up * w * 0.3, b + side * s * w + up * w * 0.24
        for q, t in (([foot, e1, a], 1), ([a, e1, e2, b], 0 if s > 0 else 1), ([b, e2, tip], 0)):
            m.face(q, trio[t], up + side * s * -0.3)
        m.face([p - up * 0.05 for p in (foot, e1, e2, tip)], trio[2], -up)


def bush(m, rnd, c, s, out=None, n=7):
    for k in range(n):
        a = k * 2.39996 + rnd.uniform(-0.2, 0.2)
        lift = 1.5 if k < 3 else rnd.uniform(0.25, 0.8)
        d = V(math.cos(a), math.sin(a), lift)
        if out is not None:
            d += out * 0.8
        leaf(m, c, d, s * rnd.uniform(0.8, 1.15), s * 0.24, LEAF if k % 3 else LEAF_D)


def vine(m, rnd, top, length, out, s=1.0):
    p, n = Vector(top), max(2, round(length / (1.5 * s)))
    side = out.cross(UP).normalized()
    for k in range(n):
        q = p - UP * length / n + side * rnd.uniform(-0.22, 0.22)
        es.rod(m, p, q, 0.1 * s, 0.1 * s, LEAF_D, sides=3)
        t = 1 if k % 2 else -1
        leaf(m, q + UP * 0.2, side * t + out * 0.5 - UP * 0.5, 1.5 * s * rnd.uniform(0.8, 1.1), 0.42 * s, LEAF if rnd.random() < 0.65 else LEAF_D)
        if k % 3 == 1:
            leaf(m, q, out - UP * 0.8, 1.3 * s, 0.4 * s, LEAF)
        p = q
    leaf(m, p, out * 0.2 - UP, 1.5 * s, 0.42 * s, LEAF)


def gems(m, rnd, c, s, n=5, up=UP):
    """Racimo de esmeraldas gruesas, como las de la imagen."""
    c = Vector(c)
    for k in range(n):
        a, o = k * 2.39996 + rnd.uniform(-0.3, 0.3), 0 if k == 0 else rnd.uniform(0.3, 0.6)
        d = up + V(math.cos(a) * o, math.sin(a) * o, 0)
        L = s * (1 if k == 0 else rnd.uniform(0.4, 0.72))
        foot = c + V(math.cos(a), math.sin(a), 0) * (0 if k == 0 else s * 0.3) - up * 0.15
        es.crystal(m, foot, d, L * 0.27, L, EMER, EMER_L[0], sides=6, spin=rnd.random())


def brazier(m, rnd, c, s=1.0, tall=2.0):
    """Pedestal de piedra, plato cuadrado de oro y una llama de cristal. Devuelve dónde va la luz."""
    es.block(m, rnd, c + UP * 0.22 * s, (1.25 * s, 1.25 * s, 0.24 * s), TAN_D, cut=0.2, jitter=0)
    es.block(m, rnd, c + UP * (0.4 + tall / 2) * s, (0.95 * s, 0.95 * s, tall / 2 * s), TAN, cut=0.12, jitter=0, taper=0.92)
    for a in range(4):
        d = Matrix.Rotation(a * math.pi / 2, 3, 'Z') @ V(0, -1, 0)
        r = d.cross(UP)
        q = [c + d * 0.94 * s + r * x * s + UP * (0.4 + tall / 2 + y) * s for x, y in ((-0.45, -0.5), (0.45, -0.5), (0.45, 0.5), (-0.45, 0.5))]
        for i in range(4):
            strip(m, q[i], q[(i + 1) % 4], 0.12 * s, TAN_D, d, 0.05)
    h = c + UP * (0.4 + tall) * s
    es.block(m, rnd, h + UP * 0.22 * s, (0.72 * s, 0.72 * s, 0.24 * s), SLATE_D, cut=0.1, jitter=0)
    es.block(m, rnd, h + UP * 0.72 * s, (1.3 * s, 1.3 * s, 0.3 * s), GOLD, cut=0.16, jitter=0, taper=1.08)
    f = h + UP * 0.95 * s
    es.crystal(m, f, V(0.02, 0, 1), 0.72 * s, 2.5 * s, FIRE, FIRE[0], sides=6, spin=0.3)
    for k in range(4):
        a = k * math.pi / 2 + 0.6
        es.crystal(m, f + V(math.cos(a), math.sin(a), 0) * 0.5 * s, V(math.cos(a) * 0.35, math.sin(a) * 0.35, 1), 0.36 * s, (1.5 if k % 2 else 1.15) * s, FIRE, FIRE[0], sides=5, spin=k)
    return f + UP * 2.6 * s


# ---------------------------------------------------------------- pilares del recorrido
def chamf(cx, cz, H, c, h):
    pts = [(H, -H + c), (H, H - c), (H - c, H), (-H + c, H), (-H, H - c), (-H, -H + c), (-H + c, -H), (H - c, -H)]
    return [P(cx + x, cz + z, h) for x, z in pts]


def deep_tone(h):
    return TAN_D if h > -18.5 else SLATE if h > -25 else TEAL if h > -31.5 else TEAL_D


def shaft(m, rnd, cx, cz, half, top, bands=(), bottom=BOT):
    """Fuste cuadrado de sillares con juntas hundidas; abajo se tiñe del color del agua."""
    c, h, k = half * 0.24, top, 0
    while h > bottom + 0.3:
        low = max(h - rnd.uniform(3.6, 5.4), bottom)
        q = half * (1 + 0.012 * k)
        es.loft(m, [chamf(cx, cz, q * 0.94, c, h), chamf(cx, cz, q, c, h - 0.14), chamf(cx, cz, q * rnd.uniform(1.0, 1.03), c, low + 0.14), chamf(cx, cz, q * 0.94, c, low)],
                [deep_tone(h)] * 3)
        h, k = low, k + 1
    for b in bands:
        es.loft(m, [chamf(cx, cz, half * k2, c, top - b + dh) for k2, dh in ((1.0, 0.42), (1.14, 0.3), (1.14, -0.3), (1.0, -0.42))], [GOLD] * 3)


def cap(m, rnd, cx, cz, top, half, thick=1.5, gold=False):
    """Remate ancho de piedra: la cara de arriba cubre toda la caja del juego y lleva losetas partidas."""
    H, c, t = half + 0.5, 0.95, top + LIFT
    rim = GOLD if gold else TAN
    a, b = chamf(cx, cz, H - 0.24, c, t), chamf(cx, cz, H, c, t - 0.24)
    es.loft(m, [b, a], [TAN])
    ang = rnd.uniform(0, 1)
    inner = [P(cx + math.cos(ang + k * math.tau / 6) * half * rnd.uniform(0.42, 0.56), cz + math.sin(ang + k * math.tau / 6) * half * rnd.uniform(0.42, 0.56), t) for k in range(6)]
    m.face(inner, TAN[0], UP)
    out = sorted(a, key=lambda p: (math.atan2(p.y - cz, -p.x - cx) - ang) % math.tau)      # corona de losetas alrededor
    ring = sorted(inner, key=lambda p: (math.atan2(p.y - cz, -p.x - cx) - ang + 1e-4) % math.tau)
    i = j = 0
    A = lambda p: (math.atan2(p.y - cz, -p.x - cx) - ang + 1e-4) % math.tau
    while i < len(ring) or j < len(out):
        r0, o0 = ring[i % 6], out[j % 8]
        nr = A(ring[i]) if i < 6 else 9
        no = A(out[j]) if j < 8 else 9
        if i < 6 and (j >= 8 or nr <= no):
            tr, i = [r0, ring[(i + 1) % 6], out[(j - 1) % 8] if j < 8 or True else o0], i + 1
        else:
            tr, j = [out[(j - 1) % 8], o0, ring[i % 6]], j + 1
        if (tr[1] - tr[0]).cross(tr[2] - tr[0]).length > 1e-5:
            m.face(tr, TAN[0], UP)
    for k in range(6):                                              # grietas de las losetas
        p, q = inner[k], inner[(k + 1) % 6]
        strip(m, p + UP * 0.012, q + UP * 0.012, 0.1, TAN_D, UP, 0.02)
        d = p - P(cx, cz, t)
        reach = (H - 0.3) / max(abs(d.x), abs(d.y)) * 0.96
        strip(m, p + UP * 0.012, P(cx, cz, t) + d * min(reach, 1.9) + UP * 0.012, 0.09, TAN_D, UP, 0.02)
    low = chamf(cx, cz, H, c, t - thick * 0.62)
    es.loft(m, [low, b], [rim if gold else TAN])
    es.loft(m, [chamf(cx, cz, half * 0.78, c * 0.8, t - thick - 0.5), chamf(cx, cz, half * 0.86, c * 0.9, t - thick), low], [TAN_D, TAN_D])


def pillar(m, rnd, i):
    x, y, z, s = PLAT[i - 1]
    half = s / 2
    cap(m, rnd, x, z, y, half, 1.5 if KIND[i] == "pilar" else 1.9)
    r = half * (0.74 if KIND[i] == "pilar" else 0.86)
    shaft(m, rnd, x, z, r, y - 1.9, bands=(1.6,) if i in (7, 10, 12, 13, 14) else ())
    if i == 5:
        rhombus(m, P(x, z - r - 0.03, y - 5.6), D(-1, 0, 0), D(0, -1, 0), 1.25, gem=False)
    if i in (3, 10):
        side = 1 if i == 3 else -1
        bush(m, rnd, P(x + side * r, z - r * 0.6, y - 7.5), 1.7, D(side, -0.6, 0), 7)
        vine(m, rnd, P(x + side * (r + 0.5), z, y - 1.6), 5.5, D(side, 0, 0), 0.8)


def jade_slab(m, rnd, i):
    """Losa de jade con marco de oro: es la que se desvanece, y no se parece a ninguna otra."""
    x, y, z, s = PLAT[i - 1]
    H, t, c = s / 2 + 0.42, y + LIFT, 0.5
    es.loft(m, [chamf(x, z, H * 0.9, c, t - 1.95), chamf(x, z, H, c, t - 1.75), chamf(x, z, H, c, t - 1.25), chamf(x, z, H - 0.22, c, t - 1.1)], [GOLD] * 3, cap=(True, False))
    es.loft(m, [chamf(x, z, H - 0.22, c, t - 1.1), chamf(x, z, H - 0.22, c, t - 0.75)], [JADE])
    es.loft(m, [chamf(x, z, H - 0.22, c, t - 0.75), chamf(x, z, H, c, t - 0.6), chamf(x, z, H, c, t - 0.16), chamf(x, z, H - 0.18, c, t)], [GOLD] * 3)
    a, b = chamf(x, z, H - 0.18, c, t), chamf(x, z, H - 0.85, c * 0.6, t)
    for k in range(8):
        m.face([a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k]], GOLD[0], UP)
    d = [P(x + math.cos(k * math.tau / 8 + math.pi / 8) * s * 0.25, z + math.sin(k * math.tau / 8 + math.pi / 8) * s * 0.25, t) for k in range(8)]
    ctr = P(x, z, t)
    key = lambda p: math.atan2(p.y - z, -p.x - x)
    d, b2 = sorted(d, key=key), sorted(b, key=key)
    for k in range(8):
        m.face([d[k], d[(k + 1) % 8], b2[(k + 1) % 8], b2[k]], JADE[0] if k % 2 else JADE[1], UP)
        m.face([ctr, d[k], d[(k + 1) % 8]], JADE_L[0] if k % 2 else JADE_L[1], UP)
        strip(m, d[k] + UP * 0.012, d[(k + 1) % 8] + UP * 0.012, 0.14, JADE_L, UP, 0.03)
    for sx in (-1, 1):                                             # cantoneras de oro
        for sz in (-1, 1):
            es.block(m, rnd, P(x + sx * (H - 0.62), z + sz * (H - 0.62), t - 0.93), (0.72, 0.72, 1.0), GOLD, cut=0.14, jitter=0)


def jade_base(m, rnd, i):
    """El pilar de la losa queda más abajo: entre los dos, una esmeralda que la sostiene en el aire."""
    x, y, z, s = PLAT[i - 1]
    top = y - 4.0
    r = s / 2 * 0.86
    es.loft(m, [chamf(x, z, r + 0.35, 0.8, top - 1.1), chamf(x, z, r + 0.35, 0.8, top - 0.2), chamf(x, z, r + 0.1, 0.7, top)], [TAN, TAN], cap=(True, True))
    shaft(m, rnd, x, z, r, top - 1.1, bands=(0.7,))
    es.lathe(m, [(1.5, 0.0), (1.35, 0.25), (0.9, 0.3)], [GOLD, GOLD], 8, at=P(x, z, top))
    es.gem(m, P(x, z, top + 1.05), (0.95, 0.95, 0.95), EMER, EMER_L[0])
    for k in range(4):
        a = k * math.pi / 2 + 0.78
        es.crystal(m, P(x + math.cos(a) * r * 0.72, z + math.sin(a) * r * 0.72, top - 0.05), V(0, 0, 1), 0.32, 1.1, EMER, EMER_L[0], sides=5)
    rhombus(m, P(x, z - r - 0.03, top - 4.4), D(-1, 0, 0), D(0, -1, 0), 1.45, gem=False)


# ---------------------------------------------------------------- barras de jade (adorno)
BARS = ((6, (1, -0.35), 8.0, -5.6), (11, (-1, -0.5), 7.0, -5.6), (13, (-1, 0.1), 6.5, -4.4))      # plataforma, hacia dónde sale, largo, altura


def roller(m, rnd, a, d, L):
    """Rodillo de jade con aros de oro, acostado."""
    es.rod(m, a, a + d * L, 0.42, 0.42, JADE, sides=8)
    for f, r, w in ((0.0, 0.62, 0.35), (0.16, 0.56, 0.22), (0.5, 0.56, 0.22), (0.84, 0.56, 0.22), (1.0, 0.7, 0.4)):
        c = a + d * L * f
        es.rod(m, c - d * w, c + d * w, r, r, GOLD, sides=8, cap=(True, True))


def make_bar(k):
    i, (dx, dz), L, h = BARS[k]
    x, y, z, s = PLAT[i - 1]

    def make(m, rnd):
        d = D(dx, dz, 0).normalized()
        foot = P(x, z, y + h) + d * s * 0.42
        es.rod(m, foot - d * 0.6, foot + d * 1.4, 0.5, 0.5, GOLD, sides=6, cap=(True, True))
        roller(m, rnd, foot + d * 1.2, d, L)
    return make


# ---------------------------------------------------------------- columpios
AZ = sum(PLAT[i - 1][2] for i in SWINGS) / 2
AXX = sum(PLAT[i - 1][0] for i in SWINGS) / 2
SPAN, BEAM = 9.6, 10.5                                         # media luz del arco y altura de la viga de oro


def swing(m, rnd, i):
    x, y, z, s = PLAT[i - 1]
    H, t, c = s / 2 + 0.4, y + LIFT, 0.4
    es.loft(m, [chamf(x, z, H - 0.3, c, t - 1.0), chamf(x, z, H, c, t - 0.85), chamf(x, z, H, c, t - 0.2), chamf(x, z, H - 0.18, c, t)], [TAN_D, GOLD, GOLD], cap=(True, False))
    a, b = chamf(x, z, H - 0.18, c, t), chamf(x, z, H - 0.6, c * 0.6, t)
    for k in range(8):
        m.face([a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k]], GOLD[0], UP)
    n = 4
    q = H - 0.6
    for k in range(n):                                              # tablas de piedra
        z0, z1 = z - q + 2 * q * k / n, z - q + 2 * q * (k + 1) / n
        m.face([P(x - q, z0, t), P(x + q, z0, t), P(x + q, z1, t), P(x - q, z1, t)], TAN[0] if k % 2 else TAN[1], UP)
    es.gem(m, P(x, z - H, t - 0.52), (0.45, 0.25, 0.45), EMER, EMER_L[0])
    es.gem(m, P(x, z + H, t - 0.52), (0.45, 0.25, 0.45), EMER, EMER_L[0])
    for sx in (-1, 1):
        for sz in (-1, 1):
            es.block(m, rnd, P(x + sx * (H - 0.35), z + sz * (H - 0.35), t - 0.42), (0.42, 0.42, 0.62), GOLD, cut=0.18, jitter=0)


def ropes(m, rnd):
    """Cuerdas en reposo. En el juego siguen el vaivén (Beam del columpio a la viga)."""
    for i in SWINGS:
        x, y, z, s = PLAT[i - 1]
        H = s / 2 + 0.05
        for sx in (-1, 1):
            top = P(AXX + sx * 2.1, z, BEAM)
            knot = P(x + sx * H * 0.96, z, y + 9.0)
            es.rod(m, top, knot, 0.13, 0.13, ROPE, sides=5)
            es.gem(m, knot, (0.34, 0.34, 0.4), GOLD)
            for sz in (-1, 1):
                es.rod(m, knot, P(x + sx * H, z + sz * H, y + 0.1), 0.11, 0.11, ROPE, sides=5)


def swing_arch(m, rnd):
    """Arco de piedra entre dos torres, con la viga de oro de donde cuelgan los dos columpios."""
    top = 5.5
    for s in (-1, 1):
        x = AXX + s * SPAN
        shaft(m, rnd, x, AZ, 1.75, top - 0.4, bands=(8.0,))
        es.block(m, rnd, P(x, AZ, top - 1.2), (2.5, 2.3, 0.75), GOLD, cut=0.14, jitter=0)
        es.block(m, rnd, P(x, AZ, top), (2.15, 2.0, 0.5), TAN, cut=0.2, jitter=0)
        rhombus(m, P(x, AZ - 1.86, top - 4.8), D(-1, 0, 0), D(0, -1, 0), 1.0, gem=False)
        vine(m, rnd, P(x + s * 1.9, AZ - 0.8, top + 1.5), 8.5, D(s, -0.6, 0), 1.0)
        bush(m, rnd, P(x + s * 1.2, AZ - 1.0, top + 0.6), 1.7, None, 7)
    n, rin, rout, dep = 9, 7.9, 10.6, 1.5
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.02, math.pi * (k + 1) / n - 0.02
        key = k == n // 2
        e = 0.55 if key else 0
        pts = [P(AXX + math.cos(a) * r, AZ + zz, top + 0.4 + math.sin(a) * r * 0.86) for a in (a0, a1) for r in (rin - e, rout + e * 1.6) for zz in (-dep - e, dep + e)]
        es.hull(m, pts, GOLD if key else TAN if k % 2 else TAN_D)
    rhombus(m, P(AXX, AZ - dep - 0.6, top + 0.4 + 9.4 * 0.86), D(-1, 0, 0), D(0, -1, 0), 1.25)
    z0, z1 = PLAT[SWINGS[0] - 1][2] - 1.4, PLAT[SWINGS[1] - 1][2] + 1.4
    for sx in (-1, 1):                                              # dos vigas de oro, de adelante atrás
        a, b = P(AXX + sx * 2.1, z0, BEAM + 0.1), P(AXX + sx * 2.1, z1, BEAM + 0.1)
        es.rod(m, a, b, 0.42, 0.42, GOLD, sides=8, cap=(True, True))
        es.rod(m, P(AXX + sx * 2.1, AZ, BEAM), P(AXX + sx * 2.1, AZ, top + 7.6), 0.34, 0.34, GOLD, sides=6)


# ---------------------------------------------------------------- inicio
def start_ledge(m, rnd):
    x, y, z = START
    t = y + LIFT
    H = 12.6
    a, b = chamf(0, 0, H - 0.3, 1.1, t), chamf(0, 0, H, 1.1, t - 0.3)
    es.loft(m, [chamf(0, 0, H - 1.0, 1.1, t - 3.2), chamf(0, 0, H - 0.6, 1.1, t - 2.0), chamf(0, 0, H, 1.1, t - 1.7), b, a], [SLATE_D, SLATE, SLATE, SLATE])
    n, R = 24, (4.9, 6.0, 7.0)
    circ = lambda r, k: P(math.cos(k * math.tau / n) * r, math.sin(k * math.tau / n) * r, t)
    sq = lambda k: (lambda c, s: P(c * f(c, s), s * f(c, s), t))(math.cos(k * math.tau / n), math.sin(k * math.tau / n))

    def f(c, s):
        q = (H - 0.3) / max(abs(c), abs(s))
        return min(q, (2 * (H - 0.3) - 1.1) / (abs(c) + abs(s)))
    for k in range(n):
        m.face([P(0, 0, t), circ(R[0], k), circ(R[0], k + 1)], TAN[0] if (k // 4) % 2 else TAN[1], UP)
        m.face([circ(R[0], k), circ(R[1], k), circ(R[1], k + 1), circ(R[0], k + 1)], TAN_D[0], UP)
        m.face([circ(R[1], k), circ(R[2], k), circ(R[2], k + 1), circ(R[1], k + 1)], TAN_D[1], UP)
        m.face([circ(R[2], k), sq(k), sq(k + 1), circ(R[2], k + 1)], SLATE[0] if (k // 2) % 2 else SLATE[1], UP)
        if k % 6 != 0:                                              # aro de oro, partido en cuatro
            es.hull(m, [P(math.cos(q * math.tau / n) * r, math.sin(q * math.tau / n) * r, t + h) for q in (k, k + 1) for r, h in ((R[1], 0), (R[2], 0), (R[1] + 0.12, 0.1), (R[2] - 0.12, 0.1))], GOLD)
        if k % 2 == 0:
            strip(m, circ(R[2], k) + UP * 0.012, sq(k) + UP * 0.012, 0.12, SLATE_D, UP, 0.02)
    for k in range(9):                                              # roca de abajo, en bloques escalonados
        bx, bz = -9 + 9 * (k % 3), -9 + 9 * (k // 3)
        h = t - 2.8
        while h > BOT:
            hh = rnd.uniform(4, 7)
            o = rnd.uniform(-0.9, 0.5)
            es.block(m, rnd, P(bx * (1 + o * 0.05), bz * (1 + o * 0.05), h - hh / 2), (4.6 + o * 0.5, 4.6 + o * 0.5, hh / 2 + 0.2), SLATE if h > -24 else TEAL if h > -31 else TEAL_D, cut=0.08, jitter=0.1)
            h -= hh
            if k == 4:
                break


def start_props(m, rnd):
    y = START[1] + LIFT
    for x, z in ((9.6, 9.6), (-9.6, 9.6), (9.6, -8.6), (-9.6, -8.6)):
        light_at(brazier(m, rnd, P(x, z, y), 1.0, 2.0), (255, 200, 120), 16, 1.0)
    for x, z, s in ((11.2, 4.2, 2.2), (-11.4, 3.4, 2.2), (11.2, -3.6, 1.9), (-11.4, -4.2, 2.1)):
        bush(m, rnd, P(x, z, y - 0.2), s, D(1 if x > 0 else -1, 0, 0))
    gems(m, rnd, P(-12.6, 10.8, y - 1.6), 4.2, 6)
    gems(m, rnd, P(12.8, -0.4, y - 1.8), 3.2, 5)


def start_wall(m, rnd):
    """Fachada del templo detrás del inicio: sillares, dos pilares con greca y un rombo."""
    for j, h in enumerate((-14.0, -9.2, -4.4)):
        for k in range(5):
            x = -11.6 + 5.8 * k + (0 if j % 2 else 0.0)
            es.block(m, rnd, P(x, -14.4 - rnd.uniform(0, 0.4), h + 0.4), (2.82, 1.5, 2.36), TAN_D if (j + k) % 2 else SLATE, cut=0.08, jitter=0.04)
    es.block(m, rnd, P(0, -14.2, -1.0), (15.0, 1.9, 0.9), TAN, cut=0.14, jitter=0.03)
    es.block(m, rnd, P(0, -13.0, -1.9), (15.2, 0.7, 0.28), GOLD, cut=0.2, jitter=0)
    for s in (-1, 1):
        es.block(m, rnd, P(s * 11.8, -13.0, -9.2), (2.1, 1.0, 6.8), TAN, cut=0.12, jitter=0.03)
        spiral(m, P(s * 11.8, -11.98, -8.2), D(1, 0, 0), D(0, 1, 0), 1.4)
        es.block(m, rnd, P(s * 11.8, -12.8, -2.8), (2.4, 1.2, 0.5), GOLD, cut=0.2, jitter=0)
        vine(m, rnd, P(s * 8.0, -12.4, -0.6), 8.0, D(0, 1, 0), 1.1)
    rhombus(m, P(0, -12.88, -7.6), D(1, 0, 0), D(0, 1, 0), 2.6)


# ---------------------------------------------------------------- ídolo
IDOL = (29.6, -15.0, 38.0)                                      # x, alto, z del juego


def idol(m, rnd):
    c = G(*IDOL)
    to = G(0, 0, 27) - c
    t = At(m, c, facing(Vector((to.x, to.y, 0))), 1.12)
    B = lambda c_, h, trio=TAN, **k: es.block(t, rnd, c_, h, trio, **{"cut": 0.16, "jitter": 0.05, **k})
    B((0, -0.6, 0.45), (8.2, 6.0, 0.5), SLATE)
    B((0, -5.6, 1.1), (6.6, 0.55, 0.6), GOLD, cut=0.2)
    B((0, 0, 1.6), (7.0, 5.0, 0.9), TAN_D)
    for s in (-1, 1):
        B((s * 3.7, -2.9, 3.7), (2.9, 2.6, 1.6), rot=(0, 0, -s * 0.24), cut=0.26)      # piernas cruzadas
        B((s * 1.9, -4.6, 3.1), (1.7, 1.3, 1.1), TAN_D, rot=(0, 0, s * 0.3), cut=0.28)
        B((s * 4.9, -0.2, 8.0), (1.35, 1.7, 3.0), rot=(0, s * 0.16, 0), cut=0.28)        # brazos
        B((s * 4.4, -2.4, 5.8), (1.25, 1.9, 1.15), TAN_D, rot=(0, 0, s * 0.35), cut=0.3)
        B((s * 5.0, 0.2, 14.4), (1.35, 1.9, 2.9), cut=0.24, taper=0.86)                   # orejas y tocado
        B((s * 5.1, -0.1, 11.9), (1.5, 2.0, 0.9), TAN_D, cut=0.3)
        es.gem(t, V(s * 5.1, -2.2, 12.0), (0.45, 0.35, 0.45), EMER, EMER_L[0])
    B((0, 0.3, 7.2), (4.1, 2.9, 3.2), cut=0.14, taper=0.92)                             # cuerpo
    B((0, 0.4, 14.3), (4.5, 3.3, 3.6), cut=0.16, taper=0.95)                             # cabeza
    B((0, -2.72, 13.4), (3.5, 0.55, 2.4), TAN, cut=0.3, jitter=0.02)                    # cara
    B((0, 0.4, 18.5), (3.9, 2.9, 0.9), TAN_D, cut=0.24)
    B((0, 0.2, 16.9), (4.85, 3.65, 0.55), GOLD, cut=0.18, jitter=0)                       # corona
    B((0, -3.6, 17.5), (1.5, 0.45, 1.5), GOLD, rot=(0, math.pi / 4, 0), cut=0.16, jitter=0)
    f = V(0, -1, 0)
    r = V(1, 0, 0)
    q = V(0, -4.08, 17.5)
    for k in range(4):
        a = [q + v for v in (r * 0.95, UP * 1.3, -r * 0.95, -UP * 1.3)]
        t.face([a[k], a[(k + 1) % 4], q + f * 0.7], (EMER_L[0], EMER[0], EMER[2], EMER[1])[k], f + ((a[k] + a[(k + 1) % 4]) / 2 - q).normalized())
    B((0, -2.85, 7.6), (1.75, 0.35, 1.75), GOLD, rot=(0, math.pi / 4, 0), cut=0.16, jitter=0)     # medallón
    q = V(0, -3.22, 7.6)
    for k in range(4):
        a = [q + v for v in (r * 1.25, UP * 1.75, -r * 1.25, -UP * 1.75)]
        t.face([a[k], a[(k + 1) % 4], q + f * 0.8], (EMER_L[0], EMER[0], EMER[2], EMER[1])[k], f + ((a[k] + a[(k + 1) % 4]) / 2 - q).normalized())
    for s in (-1, 1):                                              # ojos cerrados, contentos
        es.hoop(t, V(s * 1.65, -3.32, 13.5), f, 0.78, 0.12, 0.17, INK, INK, sides=7, arc=(0.12, math.pi - 0.12), start=r)
        es.block(t, rnd, V(s * 2.5, -3.27, 12.6), (0.44, 0.08, 0.24), mat_blush, cut=0.3, jitter=0)
    es.hoop(t, V(0, -3.3, 13.0), f, 0.85, 0.12, 0.14, INK, INK, sides=8, arc=(math.pi + 0.35, math.tau - 0.35), start=r)
    light_at(c + t.r @ V(0, -11, 14), (255, 214, 160), 26, 0.55)


mat_blush = mat((244, 170, 140), (228, 148, 122), (196, 120, 104), rough=220)


def idol_ledge(m, rnd):
    x, y, z = IDOL
    for bx, bz, w, d, h in ((x + 1.5, z, 6.4, 7.4, y), (x - 6.6, z - 3.5, 3.0, 4.2, y - 0.6), (x - 5.8, z + 5.0, 3.4, 4.2, y - 1.6), (x + 1.0, z - 10.5, 5.6, 4.0, y - 0.4), (x + 0.5, z + 11.2, 5.0, 4.2, y - 2.0),
                            (x - 5.4, z - 11.0, 3.0, 3.2, y - 4.4), (x - 7.6, z + 10.6, 2.8, 3.0, y - 5.4)):
        top = h
        while h > BOT:
            hh = rnd.uniform(5, 8)
            es.block(m, rnd, P(bx + rnd.uniform(-0.2, 0.4), bz, h - hh / 2), (w, d, hh / 2 + 0.1), SLATE if h > -24 else TEAL if h > -31 else TEAL_D, cut=0.07, jitter=0.12)
            h -= hh
        es.block(m, rnd, P(bx, bz, top - 0.1), (w + 0.25, d + 0.25, 0.35), TAN_D, cut=0.25, jitter=0.06)
    for dx, dz, dy, s in ((-6.4, -9.6, -0.1, 1.25), (-5.2, 9.6, -1.7, 1.25)):
        light_at(brazier(m, rnd, P(x + dx + 4, z + dz, y + dy), s, 2.2), (255, 200, 120), 17, 1.0)
    gems(m, rnd, P(x - 5.4, z - 11.0, y - 4.2), 5.2, 6)
    for bx, bz, h, s in ((x - 9.0, z - 1.0, -0.4, 2.6), (x - 8.6, z + 7.6, -1.6, 2.6), (x - 4.6, z + 14.6, -2.0, 2.4), (x - 4.6, z - 7.4, -0.4, 2.2)):
        bush(m, rnd, P(bx, bz, y + h), s, D(-1, 0, 0))
        vine(m, rnd, P(bx - 0.6, bz + 0.8, y + h - 0.2), rnd.uniform(4, 6.5), D(-1, 0, 0), 1.0)


# ---------------------------------------------------------------- cascadas
def fall(m, rnd, x, z, dx, dz, top, w, source=True):
    """Cascada de agua esmeralda: nace en un canal de piedra, dobla el borde y baja en cortinas."""
    d = D(dx, dz, 0).normalized()
    side = d.cross(UP).normalized()
    c = P(x, z, 0)
    rot = (0, 0, math.atan2(side.y, side.x))
    if source:
        h = top - 0.9
        while h > BOT:
            hh = rnd.uniform(6, 9)
            es.block(m, rnd, c - d * 2.6 + UP * (h - hh / 2), (w / 2 + 1.4, 2.5, hh / 2 + 0.1), SLATE if h > -20 else TEAL if h > -30 else TEAL_D, rot=rot, cut=0.08, jitter=0.12)
            h -= hh
        for s in (-1, 1):
            es.block(m, rnd, c - d * 2.2 + side * s * (w / 2 + 0.75) + UP * (top - 0.1), (0.75, 2.7, 0.95), TAN_D, rot=rot, cut=0.2, jitter=0.04)
    prof = [(-3.6, top - 0.1), (-0.6, top), (0.25, top - 0.35), (0.7, top - 1.3), (0.95, top - 3.2)]
    prof += [(1.0 + 0.12 * math.sin(k * 1.7), top - 3.2 - (top - 3.2 - POOL) * k / 5) for k in range(1, 6)]
    n = max(3, round(w / 0.9))
    offs = [rnd.uniform(-0.16, 0.16) for _ in range(n + 1)]
    for k in range(n):
        a, b = -w / 2 + w * k / n, -w / 2 + w * (k + 1) / n
        for (o0, h0), (o1, h1) in zip(prof, prof[1:]):
            wv0, wv1 = (offs[k] if k % 2 else 0.0), (offs[k + 1] if (k + 1) % 2 else 0.0)
            q = [c + side * a + d * (o0 + wv0) + UP * h0, c + side * b + d * (o0 + wv1) + UP * h0, c + side * b + d * (o1 + wv1) + UP * h1, c + side * a + d * (o1 + wv0) + UP * h1]
            m.face(q, FOAM[1] if k == n // 2 else WATER[(0, 1, 2, 1, 0)[k % 5]], d + UP * (0.8 if h0 > top - 1.5 else 0))
    for s in (-1, 1):                                              # cantos
        q = [c + side * s * w / 2 + d * o + UP * h for o, h in prof[1:]]
        for a, b in zip(q, q[1:]):
            m.face([a, b, b - d * 1.2, a - d * 1.2], WATER[2], side * s)
    for k in range(7):
        u = -w / 2 + w * k / 6
        r = rnd.uniform(0.7, 1.2)
        es.boulder(m, rnd, c + side * u + d * rnd.uniform(1.2, 2.2) + UP * (POOL + 0.1), (r, r, r * 0.6), FOAM, 9, 0.12)


FALLS = [(26.0, 66.0, -1, -0.45, -9.0, 5.4), (-24.5, 33.0, 0.75, -1, -22.5, 5.0), (36.6, 82.0, -1, -0.25, 8.0, 5.0), (-46.5, 72.0, 1, -0.45, -3.0, 5.6),
         (33.0, 122.0, -1, -0.4, 6.0, 5.0), (FX + 21.5, 167.0, 0, -1, 12.0, 5.0), (FX - 21.0, 160.0, 0.5, -1, 1.0, 5.4)]


def water_pool(parts, rnd):
    """Agua encendida del fondo, en facetas."""
    st = 7.5
    nx, nz = int((X1 - X0 + 8) / st) + 1, int((Z1 - Z0 + 8) / st) + 1
    g = {(i, j): P(min(X0 - 4 + i * st, LIMIT - 0.2) + (rnd.uniform(-2, 2) if 0 < i < nx else 0), Z0 - 4 + j * st + (rnd.uniform(-2, 2) if 0 < j < nz else 0), POOL + rnd.uniform(-0.25, 0.25))
         for i in range(nx + 1) for j in range(nz + 1)}
    for i in range(nx):
        for j in range(nz):
            a, b, c, d = g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]
            m = parts[0 if j < nz / 2 else 1]
            for q in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
                m.face(list(q), GLOWP[rnd.choice((0, 1, 1, 2))], UP)


# ---------------------------------------------------------------- paredes del templo
def slab(m, rnd, c, h, tones, ang, b=0.45, jit=0.12):
    """Bloque de pared: caja con el canto del frente biselado y sin cara de atrás. El frente mira a +X girado `ang`."""
    turn = Matrix.Rotation(ang, 3, 'Z')
    j = lambda: rnd.uniform(-jit, jit)
    sq = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    back = [V(-h[0], y * h[1], z * h[2]) for y, z in sq]
    edge = [V(h[0] - b, y * h[1] + j(), z * h[2] + j()) for y, z in sq]
    front = [V(h[0], y * (h[1] - b) + j(), z * (h[2] - b) + j()) for y, z in sq]
    es.loft(m, [[c + turn @ p for p in q] for q in (back, edge, front)], [tones, tones], cap=(False, True))


def stacks(parts, at, rnd, green):
    """Torres de bloques escalonados contra la pared; cada tanto, un pilar del templo con greca de oro."""
    per = en.PERIM
    n = int(per / 6.6)
    k = 0
    for i in range(n):
        u = per * i / n
        p, nn = at(u, -8)
        if (abs(p.x) < 16 and p.y < 0) or min(math.hypot(-p.x - f[0], p.y - f[1]) for f in FALLS) < 7.0:
            continue
        m = parts[min(int(u / per * len(parts)), len(parts) - 1)]
        vines = green[0 if -p.x > CX else 1]
        ang = math.atan2(nn.y, nn.x)
        niche = -p.x > 20 and abs(p.y - IDOL[2]) < 17                # hueco despejado para el ídolo
        temple = i % 6 == 2 and not niche
        dep, h = rnd.uniform(4.5, 8.0) if not niche else 1.6, BOT
        top = rnd.uniform(14, 34)
        steps = []
        while h < top:
            hh = rnd.uniform(6.5, 12.5)
            steps.append((h, hh, dep))
            h += hh
            dep = max(dep - rnd.uniform(0.2, 2.4), 1.2) if not niche else rnd.uniform(1.2, 1.9)
        for j, (h0, hh, dp) in enumerate(steps):
            q, _ = at(u, h0 + hh / 2)
            w = 3.5 + rnd.uniform(-0.3, 0.5)
            c = Vector((q.x, q.y, h0 + hh / 2)) + nn * (dp / 2 - 1.0)
            mid = h0 + hh / 2
            tone = TEAL_D if mid < -31 else TEAL if mid < -20 else (SLATE if (i + j) % 3 else SLATE_D) if mid < 12 else SLATE_D if mid < 22 else NIGHT
            c.x = max(-LIMIT + 1, min(LIMIT - 1, c.x))
            slab(m, rnd, c, (dp / 2 + 1.0, w, hh / 2), tone, ang)
            front = c + nn * (dp / 2 + 1.0)
            if j + 1 < len(steps) and dp - steps[j + 1][2] > 1.0 and -24 < h0 + hh < 16:
                spot = front - nn * 0.7 + UP * hh / 2
                pick = rnd.random()
                if pick < 0.36:
                    bush(vines, rnd, spot, rnd.uniform(1.8, 2.8), nn)
                elif pick < 0.6:
                    gems(vines, rnd, spot, rnd.uniform(2.2, 4.2), 5)
                if pick < 0.5:
                    vine(vines, rnd, spot + nn * 0.8 + nn.cross(UP) * rnd.uniform(-2, 2), rnd.uniform(4, 9), nn, 1.1)
        if temple:
            k += 1
            d0 = max(dp for h0, hh, dp in steps if h0 + hh > -16 and h0 < 18)
            c = Vector((p.x, p.y, 0)) + nn * (d0 + 0.2)
            base = -16
            es.block(m, rnd, c + UP * (base - 4), (1.7, 2.9, 4.2), SLATE, rot=(0, 0, ang), cut=0.1, jitter=0.05)
            es.block(m, rnd, c + UP * (base + 0.6), (1.8, 3.0, 0.7), TAN_D, rot=(0, 0, ang), cut=0.2, jitter=0.03)
            for q in range(3):
                es.block(m, rnd, c + UP * (base + 1.3 + 4.2 + q * 8.4), (1.3, 2.4, 4.12), TAN if q % 2 == 0 else TAN_D, rot=(0, 0, ang), cut=0.12, jitter=0.03)
            es.block(m, rnd, c + UP * (base + 9.7), (1.5, 2.6, 0.4), GOLD, rot=(0, 0, ang), cut=0.2, jitter=0)
            es.block(m, rnd, c + UP * (base + 27.2), (1.9, 3.1, 0.9), TAN, rot=(0, 0, ang), cut=0.2, jitter=0.03)
            es.block(m, rnd, c + UP * (base + 26.0), (1.7, 2.8, 0.35), GOLD, rot=(0, 0, ang), cut=0.2, jitter=0)
            spiral(m, c + nn * 1.33 + UP * (base + 14.2), nn.cross(UP).normalized(), nn, 1.45)
            vine(vines, rnd, c + nn * 1.6 + nn.cross(UP) * 1.6 + UP * (base + 27), rnd.uniform(6, 11), nn, 1.2)
            if k % 2:
                f = c + nn * 3.0 + UP * base
                es.block(m, rnd, f - UP * 1.6, (2.2, 2.4, 1.7), SLATE, rot=(0, 0, ang), cut=0.14, jitter=0.05)
                light_at(brazier(m, rnd, f + UP * 0.1, 1.15, 1.6), (255, 200, 120), 16, 1.0)


def ceiling_vines(m, rnd, tree):
    done = 0
    for _ in range(200):
        x, z = rnd.uniform(X0 + 8, X1 - 8), rnd.uniform(14, Z1 - 10)
        if route_gap(x, z) < 6 or (abs(x) < 20 and z < 24):
            continue
        hit = tree.ray_cast(P(x, z, 0), UP, 90)
        if hit[0] is None:
            continue
        vine(m, rnd, hit[0] + UP * 0.3, rnd.uniform(9, 20), V(0, -1, 0), 1.6)
        done += 1
        if done >= 16:
            return


def far_pillars(m, rnd):
    """Pilares altos y quietos lejos del recorrido, con cristales o plantas arriba."""
    for x, z, top, r in ((20, 92, -22, 2.4), (-36, 92, -20, 2.6), (10, 104, -25, 2.2), (-40, 116, -14, 2.8), (12, 132, -17, 2.6), (-34, 54, -23, 2.6), (24, 146, -10, 3.0), (-46, 138, -8, 3.0),
                         (6, 66, -28, 2.0), (-30, 16, -27, 2.4), (24, 14, -25, 2.6), (1, 152, -20, 2.4), (-44, 40, -14, 3.0)):
        if route_gap(x, z) < r + 5:
            print("TEM pilar cerca", x, z)
            continue
        es.loft(m, [chamf(x, z, r + 0.3, 0.6, top - 1.2), chamf(x, z, r + 0.3, 0.6, top - 0.2), chamf(x, z, r, 0.6, top)], [SLATE, SLATE], cap=(True, True))
        shaft(m, rnd, x, z, r * 0.86, top - 1.2)
        (gems if rnd.random() < 0.7 else bush)(m, rnd, P(x, z, top), rnd.uniform(2.4, 3.6))


# ---------------------------------------------------------------- meta
def finish_mass(m, rnd):
    bov.balcony_stone(m, rnd)
    for k in range(4):
        for j in range(4):
            if 0 < k < 3 and 0 < j < 3:
                continue
            h = FH - 4.5
            while h > BOT:
                hh = rnd.uniform(5, 8)
                es.block(m, rnd, P(FX - 9 + 6 * k, FZ - 9 + 6 * j, h - hh / 2), (3.15 + rnd.uniform(0, 0.4), 3.15 + rnd.uniform(0, 0.4), hh / 2 + 0.1),
                         SLATE if h > -22 else TEAL if h > -31 else TEAL_D, cut=0.08, jitter=0.12)
                h -= hh


def parapet(m, rnd):
    """Murete de piedra con tapas de oro: cierra los lados y el fondo del balcón."""
    for (ax, az), (bx, bz) in (((11.2, -7.5), (11.2, 11.2)), ((11.2, 11.2), (-11.2, 11.2)), ((-11.2, 11.2), (-11.2, 4.6))):
        n = max(2, round(math.hypot(bx - ax, bz - az) / 3.1))
        rot = 0 if az == bz else math.pi / 2
        for k in range(n):
            f = (k + 0.5) / n
            L = math.hypot(bx - ax, bz - az) / n / 2
            es.block(m, rnd, S(ax + (bx - ax) * f, az + (bz - az) * f, 1.0), (L - 0.05, 0.5, 1.0), TAN_D if k % 2 else TAN, rot=(0, 0, rot), cut=0.14, jitter=0)
        es.block(m, rnd, S((ax + bx) / 2, (az + bz) / 2, 2.12), (math.hypot(bx - ax, bz - az) / 2 + 0.3, 0.62, 0.2), TAN, rot=(0, 0, rot), cut=0.3, jitter=0)
        for x, z in ((ax, az), (bx, bz)):
            es.block(m, rnd, S(x, z, 1.35), (0.85, 0.85, 1.35), TAN, cut=0.16, jitter=0)
            es.block(m, rnd, S(x, z, 2.85), (1.0, 1.0, 0.22), GOLD, cut=0.25, jitter=0)
            es.gem(m, S(x, z, 3.5), (0.42, 0.42, 0.6), EMER, EMER_L[0])


def arch(m, rnd):
    """Portal redondo de dovelas de piedra y oro, con la esmeralda en la clave."""
    pz, cy, rin, rout, dep = PORTAL_Z, 6.6, 5.8, 8.6, 1.4
    for s in (-1, 1):
        es.block(m, rnd, S(s * 7.4, pz, 0.45), (2.5, 2.2, 0.45), TAN_D, cut=0.2, jitter=0)
        for k, h in enumerate((2.2, 4.75)):
            es.block(m, rnd, S(s * 7.35, pz, h), (1.75, 1.6, 1.2), TAN if k else TAN_D, cut=0.14, jitter=0.02)
        es.block(m, rnd, S(s * 7.4, pz, 3.5), (2.0, 1.8, 0.22), GOLD, cut=0.25, jitter=0)
        es.block(m, rnd, S(s * 7.6, pz, 6.2), (2.3, 1.9, 0.35), GOLD, cut=0.25, jitter=0)
    n = 9
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.022, math.pi * (k + 1) / n - 0.022
        key, gold = k == n // 2, k % 2 == 1
        e = 0.7 if key else 0.0 if gold else -0.15
        es.hull(m, [S(math.cos(a) * r, pz + zz, cy + math.sin(a) * r) for a in (a0, a1) for r in (rin, rout + e) for zz in (-dep - e * 0.5, dep + e * 0.5)], GOLD if key or gold else TAN)
        if not key:
            a = (a0 + a1) / 2
            c = S(math.cos(a) * (rin + rout) / 2, pz - dep - (0.0 if gold else -0.075) - 0.02, cy + math.sin(a) * (rin + rout) / 2)
            u, r = Vector((-math.cos(a), 0, math.sin(a))), Vector((math.sin(a), 0, math.cos(a)))
            q = [c + r * x + u * y for x, y in ((-0.55, -0.7), (0.55, -0.7), (0.55, 0.7), (-0.55, 0.7))]
            for i in range(4):
                strip(m, q[i], q[(i + 1) % 4], 0.2, TAN if gold else GOLD, D(0, -1, 0), 0.1)
    rhombus(m, S(0, pz - dep - 0.42, cy + 7.7), D(1, 0, 0), D(0, -1, 0), 1.75)
    es.hoop(m, S(0, pz, cy), D(0, 1, 0), rin + 0.05, dep * 0.5, 0.16, EMER_L, EMER_L, sides=22, arc=(0.0, math.pi), start=D(1, 0, 0))
    return cy, rin


def swirl(m, rnd, cy, rin):
    """El remolino verde del portal (Balcon_Velo): espiral de tonos, por las dos caras."""
    n, rs = 40, tuple((rin - 0.05) * k / 9 for k in range(10))
    tone = (EMER_L[0], EMER_L[1], GLOWP[0], GLOWP[2])
    pick = lambda a, r: tone[0] if r < 0.8 else tone[1 + min(2, int((math.sin(2 * a - 1.5 * r) * 0.5 + 0.5) * 3))]
    low = 0.9

    def at(a, r, zz):
        h = cy + math.sin(a) * r
        x = math.cos(a) * r
        return S(x, PORTAL_Z + zz, max(h, low))
    for zz, out in ((-0.07, D(0, -1, 0)), (0.07, D(0, 1, 0))):
        for k in range(n):
            a0, a1 = k * math.tau / n, (k + 1) * math.tau / n
            for r0, r1 in zip(rs, rs[1:]):
                q = [at(a0, r0, zz), at(a1, r0, zz), at(a1, r1, zz), at(a0, r1, zz)]
                if r0 == 0:
                    q = q[1:]
                if (q[1] - q[0]).cross(q[2] - q[0]).length > 1e-3:
                    m.face(q, pick((a0 + a1) / 2, (r0 + r1) / 2), out)
    for s in (-1, 1):                                             # rincones de abajo, detrás de los pilares
        for zz, out in ((-0.07, D(0, -1, 0)), (0.07, D(0, 1, 0))):
            m.face([S(s * 3.4, PORTAL_Z + zz * 0.8, low), S(s * rin, PORTAL_Z + zz * 0.8, low), S(s * rin, PORTAL_Z + zz * 0.8, cy)], GLOWP[2], out)


def props(m, rnd):
    for x, z in ((9.4, 0.6), (-9.4, 9.0), (9.4, 9.0)):
        light_at(brazier(m, rnd, S(x, z, LIFT), 0.95, 1.6), (255, 200, 120), 16, 1.0)
    for s in (-1, 1):                                             # estandartes
        x, z = s * 10.9, 11.9
        for q in (-1, 1):
            es.rod(m, S(x + q * 1.9, z, 0), S(x + q * 1.9, z, 13.6), 0.2, 0.2, GOLD, sides=6)
        es.rod(m, S(x - 2.5, z, 13.2), S(x + 2.5, z, 13.2), 0.26, 0.26, GOLD, sides=6, cap=(True, True))
        zz = z - 0.3
        pts = [(-1.6, 13.0), (1.6, 13.0), (1.6, 6.2), (0.8, 5.2), (0, 6.4), (-0.8, 5.2), (-1.6, 6.2)]
        for (o, out, t) in ((0, D(0, -1, 0), CLOTH[0]), (0.12, D(0, 1, 0), CLOTH[2])):
            m.face([S(x + a, zz + o, h) for a, h in ((-1.6, 13.0), (0, 13.0), (0, 6.4), (-0.8, 5.2), (-1.6, 6.2))], t, out)
            m.face([S(x + a, zz + o, h) for a, h in ((0, 13.0), (1.6, 13.0), (1.6, 6.2), (0.8, 5.2), (0, 6.4))], CLOTH[1] if t is CLOTH[0] else t, out)
        for a, b in zip(pts, pts[1:] + pts[:1]):
            strip(m, S(x + a[0], zz - 0.01, a[1]), S(x + b[0], zz - 0.01, b[1]), 0.26, GOLD, D(0, -1, 0), 0.06)
        rhombus(m, S(x, zz - 0.02, 10.0), D(1, 0, 0), D(0, -1, 0), 1.25, gem=False)
    gems(m, rnd, S(-9.6, -10.2, LIFT), 2.6, 5)
    gems(m, rnd, S(10.0, -10.0, LIFT), 2.2, 5)
    bush(m, rnd, S(11.6, 5.0, -0.2), 2.2, D(1, 0, 0))
    bush(m, rnd, S(-11.8, -9.0, -0.4), 2.2, D(-1, 0, 0))


# ---------------------------------------------------------------- armado
def build(folder):
    made = []
    walls = [en.Mesh() for _ in range(8)]
    at, _ = en.build_walls(walls, random.Random(SEED + 1))
    vines = [en.Mesh() for _ in range(3)]
    stacks(walls, at, random.Random(SEED + 2), vines)
    n = len(PLAT)

    def add(name, fn, *a):
        m = en.Mesh()
        out = fn(m, random.Random(SEED + 10 + len(made)), *a)
        made.append((name, m))
        return out
    add("Tem_Inicio", start_ledge)
    add("Tem_InicioMuro", start_wall)
    add("Tem_InicioAdornos", start_props)
    for i in range(1, n + 1):
        if KIND[i] == "jade":
            add("Tem_P%d" % i, jade_slab, i)
            add("Tem_Base%d" % i, jade_base, i)
        else:
            add("Tem_P%d" % i, swing if KIND[i] == "columpio" else pillar, i)
    for k in range(len(BARS)):
        add("Tem_Barra%d" % (k + 1), make_bar(k))
    add("Tem_Arco", swing_arch)
    add("Tem_Cuerdas", ropes)
    add("Tem_Idolo", idol)
    add("Tem_IdoloRepisa", idol_ledge)
    add("Tem_Meta", finish_mass)
    add("Tem_Pilares", far_pillars)
    add("Tem_Chimenea", bov.chimney)
    for k, group in enumerate((FALLS[:4], FALLS[4:])):
        add("Tem_Cascadas%d" % (k + 1), lambda m, rnd: [fall(m, rnd, *f) for f in group])
    pools = [en.Mesh(), en.Mesh()]
    water_pool(pools, random.Random(SEED + 3))
    made.extend([("Tem_Agua1", pools[0]), ("Tem_Agua2", pools[1])])
    add("Balcon_Baranda", parapet)
    add("Balcon_Escalera", bov.escalera)
    add("Balcon_Pedestal", bov.pedestal)
    add("Balcon_Adornos", props)
    cy, rin = add("Balcon_Arco", arch)
    add("Balcon_Velo", swirl, cy, rin)
    vault = [en.Mesh() for _ in range(2)]
    en.dome(vault, random.Random(SEED + 4))
    verts, polys = [], []
    for vm in vault:
        vm.bm.verts.index_update()
        off = len(verts)
        verts += [v.co.copy() for v in vm.bm.verts]
        polys += [[off + v.index for v in f.verts] for f in vm.bm.faces]
    ceiling_vines(vines[2], random.Random(SEED + 5), BVHTree.FromPolygons(verts, polys))
    made.extend([("Tem_Boveda%d" % (k + 1), m) for k, m in enumerate(vault)])
    made.extend([("Tem_Plantas%d" % (k + 1), m) for k, m in enumerate(vines)])
    made.extend([("Tem_Pared_%02d" % (k + 1), m) for k, m in enumerate(walls)])
    light_at(S(0, PORTAL_Z - 6, 6), (110, 255, 160), 18, 0.8)
    assert len(en.CELLS) <= 128, len(en.CELLS)
    objs = []
    for name, m in made:
        ob = bpy.data.objects.new(name, m.finish(name))
        bpy.context.scene.collection.objects.link(ob)
        objs.append(ob)
    cells = bov.bake(objs)
    mt = bov.material(*(bov.image(nm + "TemploE", cells, pick, folder, dat) for nm, pick, dat in (("Paleta", lambda c: c[0], False), ("Mascara", lambda c: (c[1],) * 3, True),
                                                                                                ("Rugosidad", lambda c: (c[2],) * 3, True), ("Metal", lambda c: (c[3],) * 3, True))))
    spots, total = {}, 0
    finish = P(FX, FZ, FH)
    for ob in objs:
        me, name = ob.data, ob.name
        bb = [Vector([f(v.co[k] for v in me.vertices) for k in range(3)]) for f in (min, max)]
        mid = (bb[0] + bb[1]) / 2
        for v in me.vertices:
            v.co -= mid
        me.materials.append(mt)
        ob.location = mid
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        total += tris
        assert tris < 20000, (name, tris)
        size, rel = bb[1] - bb[0], mid - finish if name.startswith("Balcon") else mid
        spots[name] = {"centro": [round(-rel.x, 4), round(rel.z, 4), round(rel.y, 4)], "medida": [round(size.x, 3), round(size.z, 3), round(size.y, 3)]}
        flat0 = sum(1 for p in me.polygons if p.area < 1e-5)
        wide = "" if name.startswith("Balcon") or abs(mid.x) + size.x / 2 <= LIMIT + 0.01 else " SE SALE EN X"
        print("TEM", name, "tris", tris, "medida", [round(v, 1) for v in spots[name]["medida"]], "caras nulas", flat0, wide)
    bad = 0                                                          # lo que se ve cubre toda la caja que se pisa
    for i, (x, y, z, s) in enumerate(PLAT, 1):
        ob = bpy.data.objects["Tem_P%d" % i]
        tree = BVHTree.FromPolygons([ob.location + v.co for v in ob.data.vertices], [list(p.vertices) for p in ob.data.polygons])
        for a in range(-4, 5):
            for b in range(-4, 5):
                hit = tree.ray_cast(P(x + a / 4 * (s / 2 - 0.02), z + b / 4 * (s / 2 - 0.02), y + 3), -UP, 10)
                if hit[0] is None or abs(hit[0].z - y - LIFT) > 0.35:
                    bad += 1
    review(objs)
    print("TEM total", total, "piezas", len(objs), "celdas", len(cells), "luces", len(bov.LIGHTS), "puntos sin tapa", bad)
    return objs, spots


def review(objs):
    """Que nada estorbe el salto (de caja a caja, por el centro) y que desde ninguna plataforma se vea un hueco."""
    def tree_of(skip):
        vs, ps = [], []
        for ob in objs:
            if not re.match(skip, ob.name):
                n = len(vs)
                vs += [ob.location + v.co for v in ob.data.vertices]
                ps += [[n + i for i in p.vertices] for p in ob.data.polygons]
        return BVHTree.FromPolygons(vs, ps)
    free, whole = tree_of("Tem_Cuerdas|Balcon_Velo"), tree_of("Balcon_Velo")
    stops = [START + (24.0,)] + PLAT + [FINISH + (24.0,)]
    hits, open_ = set(), 0
    for i, (a, b) in enumerate(zip(stops, stops[1:])):
        dx, dz = b[0] - a[0], b[2] - a[2]
        q = max(abs(dx), abs(dz))
        ea, eb = a[3] / 2 / q, 1 - b[3] / 2 / q                      # sale del borde de una y llega al borde de la otra
        for k in range(1, 12):
            f = k / 12
            x, z = a[0] + dx * (ea + (eb - ea) * f), a[2] + dz * (ea + (eb - ea) * f)
            foot = a[1] + (b[1] - a[1]) * f + 4 * 5.5 * f * (1 - f)
            for h in (2.0, 4.0):
                near = free.find_nearest(P(x, z, foot + h), 1.1)
                if near[0] is not None:
                    hits.add((i, i + 1))
    for x, y, z, s in stops:
        eye = P(x, z, y + 5)
        for k in range(1500):
            u = 1 - 2 * (k + 0.5) / 1500
            w, a = math.sqrt(1 - u * u), k * 2.39996
            d = Vector((math.cos(a) * w, math.sin(a) * w, u))
            if whole.ray_cast(eye, d, 400)[0] is None and not (u > 0.3 and abs(x) < 14 and abs(z) < 14):
                open_ += 1
    print("TEM saltos estorbados", sorted(hits), "miradas a un hueco", open_, "de", 1500 * len(stops))


SHOTS = {"referencia": (G(3.5, -4.6, -11.2), G(0, -13.2, 45), 16), "inicio": (G(0, -8.5, -8), G(1, -12.5, 40), 20), "losa": (G(-1.2, -6.5, 47), G(-10, -10.5, 75), 20),
         "columpios": (G(-17.4, -3.5, 64), G(-17, -6, 96), 18), "final": (G(-6.7, -1, 120), G(FX + 1, FH + 3, FZ + 3), 20), "idolo": (G(3, -8, 20), G(IDOL[0], -5.5, IDOL[2]), 23),
         "arriba": (G(24, 26, 40), G(-14, -14, 112), 20)}


def render(folder, only):
    sc = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in engines else 'BLENDER_EEVEE_NEXT'
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    for attr, val in (("use_shadows", True), ("shadow_ray_count", 1), ("shadow_step_count", 6), ("taa_render_samples", 24), ("shadow_pool_size", "512"), ("volumetric_tile_size", '8'),
                      ("volumetric_end", 260.0)):
        try:
            setattr(sc.eevee, attr, val)
        except Exception as e:
            print("EEVEE sin", attr, e)
    sc.view_settings.view_transform = 'Standard'
    for n in bpy.data.objects["Tem_Meta"].data.materials[0].node_tree.nodes:
        if n.type == 'MATH':
            n.inputs[1].default_value = 1.3
    world = bpy.data.worlds.new("Templo")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.74, 0.72, 0.74, 1), 0.62
    sc.world = world

    def lamp(kind, loc, color, power, **k):
        ld = bpy.data.lights.new("L", kind)
        ld.color, ld.energy = [c / 255 for c in color], power
        for a, v in k.items():
            setattr(ld, a, v)
        lo = bpy.data.objects.new("L", ld)
        lo.location = loc
        sc.collection.objects.link(lo)
        return lo
    for x, h, z, col, rng, br, _ in bov.LIGHTS:
        lamp('POINT', P(x, z, h), col, br * rng * rng * 6, use_custom_distance=True, cutoff_distance=rng * 1.5, shadow_soft_size=0.6)
    sun = lamp('SUN', (0, 0, 60), (255, 226, 188), 2.1, use_shadow=False)
    sun.rotation_euler = (math.radians(38), math.radians(20), 0)
    for z in range(10, 170, 32):                                    # el resplandor verde que sube del agua
        lamp('AREA', P(CX, z, POOL + 1.5), (80, 255, 150), 2600, size=34, use_shadow=False).rotation_euler = (math.pi, 0, 0)
    mk = bpy.data.materials.new("Haz")
    mk.use_nodes = True
    nt = mk.node_tree
    nt.nodes.clear()
    o, mix, tr, em = (nt.nodes.new(t) for t in ('ShaderNodeOutputMaterial', 'ShaderNodeMixShader', 'ShaderNodeBsdfTransparent', 'ShaderNodeEmission'))
    em.inputs[0].default_value = (1, 0.86, 0.55, 1)
    mix.inputs[0].default_value = 0.055
    nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], o.inputs[0])
    mk.surface_render_method = 'BLENDED'
    for x, z in ((16, 60), (-6, 92), (-34, 120)):                    # haces de luz (en el juego: Beam)
        for r in (2.2, 3.4):
            bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=r * 1.7, radius2=r * 0.6, depth=74, end_fill_type='NOTHING', location=P(x, z, 0), rotation=(0.12, -0.22, 0))
            bpy.context.active_object.data.materials.append(mk)
            bpy.context.active_object.visible_shadow = False
    mv = mk.copy()                                                  # bruma verde sobre el agua (en el juego: capas de niebla)
    for n in mv.node_tree.nodes:
        if n.type == 'EMISSION':
            n.inputs[0].default_value = (0.05, 0.6, 0.24, 1)
        if n.type == 'MIX_SHADER':
            n.inputs[0].default_value = 0.095
    for k in range(14):
        bpy.ops.mesh.primitive_plane_add(size=1, location=P(CX, CZ, POOL + 1.0 + k * 1.05))
        bpy.context.active_object.scale = (X1 - X0 + 6, Z1 - Z0 + 6, 1)
        bpy.context.active_object.data.materials.append(mv)
        bpy.context.active_object.visible_shadow = False
    chest = en.Mesh()                                               # cofre de muestra: en el juego va el de verdad
    r = random.Random(3)
    c = S(CHEST_X + 0.35, 0, 0.8)
    es.block(chest, r, c + UP * 0.8, (1.0, 1.5, 0.8), ROPE, cut=0.12, jitter=0)
    es.block(chest, r, c + UP * 1.9, (1.05, 1.55, 0.42), ROPE, cut=0.5, jitter=0)
    for y in (-1.1, 0, 1.1):
        es.block(chest, r, c + V(0, y, 1.2), (1.12, 0.16, 1.18), GOLD, cut=0.2, jitter=0)
    ob = bpy.data.objects.new("Muestra_Cofre", chest.finish("Muestra_Cofre"))
    sc.collection.objects.link(ob)
    ob["muestra"] = 1
    uv = ob.data.uv_layers[0].data
    flat_mat = {}
    for p in ob.data.polygons:
        u, v = uv[p.loop_start].uv
        col = en.CELLS[int((1 - v) * 8) * 16 + int(u * 16)][0]
        if col not in flat_mat:
            fm = bpy.data.materials.new("Cofre")
            fm.use_nodes = True
            fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = [(q / 255) ** 2.2 for q in col] + [1]
            ob.data.materials.append(fm)
            flat_mat[col] = len(ob.data.materials) - 1
        p.material_index = flat_mat[col]
    cam = bpy.data.cameras.new("Cam")
    co = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    for name, (eye, target, lens) in SHOTS.items():
        if only and name not in only:
            continue
        cam.lens = lens
        co.location = eye
        co.rotation_euler = (target - eye).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(folder, "Templo_previa_%s.png" % name)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    for _ob in list(bpy.data.objects):
        bpy.data.objects.remove(_ob)
    bov.LIGHTS.clear()
    _obs, _spots = build(_args[0])
    if "render" in _args:
        render(_args[0], [s for a in _args if a.startswith("tomas=") for s in a[6:].split(",")])
    if "guardar" in _args:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(_args[0], "Pozo06_Templo.blend"), compress=True)
    if "export" in _args:
        with open(os.path.join(_args[0], "Templo_Lugares.json"), "w") as f:
            stops = [("Tem_Inicio", START, 24.0)] + [("Tem_P%d" % (i + 1), p[:3], p[3]) for i, p in enumerate(PLAT)] + [("Tem_Meta", FINISH, 24.0)]
            json.dump({"piezas": _spots, "cajas": {n: [*p, s] for n, p, s in stops},
                       "luces": [[x, h, z, list(c), r, b] for x, h, z, c, r, b, _ in bov.LIGHTS]}, f, indent=1)
        for ob in _obs:
            ob.location = (0, 0, 0)
        bpy.ops.object.select_all(action='DESELECT')
        out = [ob for ob in _obs if ob.name != "Tem_Cuerdas"]            # en el juego las cuerdas son Beams
        for ob in out:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = out[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(_args[0], "Templo_Kit.fbx"), use_selection=True, object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL',
                                 bake_space_transform=True, axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE', mesh_smooth_type='FACE',
                                 add_leaf_bones=False)
        print("FBX", len(out))
