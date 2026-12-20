"""Bóveda Áurea (v2): la sala del parkour del Pozo 3 como una mina de oro low poly "premium".

Correr sobre una COPIA de modelos.blend (usa blender-estatuas.py y blender-geoda-encantada.py):
    blender -b copia.blend -P tools/blender-boveda-aurea.py -- <carpeta de salida> [export] [render]
Escribe PaletaBoveda.png, MascaraBoveda.png (brillo), RugosidadBoveda.png y MetalBoveda.png; con "export", también
Boveda_Kit.fbx y Boveda_Lugares.json; con "render", cuatro vistas Boveda_previa_*.png con las luces del kit.

Lo que cambia respecto de la v1 (ver "Diseño técnico - Bóveda Áurea del Pozo 3"):
- Paredes hechas de bloques de roca biselados; algunas juntas van rellenas de plata u oro en relieve (no rayas
  pintadas), con lingotes incrustados y racimos que nacen de las vetas. El fondo de las juntas queda oscuro.
- Repisas de roca contra las paredes con postes gruesos de madera (zapata de piedra, bandas de latón, capitel, viga a
  la pared, tornapunta), faroles colgados de cadena y braseros de bronce. Vigas de techo de pared a pared.
- Islas talladas: cara de arriba facetada con grietas de metal en relieve que siguen por el canto, borde biselado,
  losa gruesa y base facetada; lingotes encima; cadenas que salen de argollas reales; columnas con zunchos de hierro.
- Balcón de piedra con losas, cornisa, pilastras, baranda torneada, escalera de llegada y un arco dorado grande con
  incrustaciones de platino y un velo dorado que brilla (Balcon_Velo).
- Materiales por celda de la paleta: color, metal, rugosidad y brillo. Oclusión ambiental horneada por cara (oscurece
  lo tapado, en la misma paleta) y variación de tono entre caras.
Lo que se pisa sigue siendo la caja del juego: la cara de arriba de cada isla queda apenas sobre ella.
"""
import bpy, importlib.util, json, math, os, random, re, sys
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("encantada", os.path.join(HERE, "blender-geoda-encantada.py"))
en = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(en)
es = en.es
P, D, UP, V2, tri = en.P, en.D, en.UP, en.V2, en.tri
SEED = 73
LIFT = en.LIFT


# ---------------------------------------------------------------- recorrido del Pozo 3 (se lee del juego)
def course():
    text = open(os.path.join(HERE, "..", "src", "shared", "ParkourCourses.luau"), encoding="utf-8").read()
    text = text[text.index("[3] = {"):text.index("[4] = {")]
    num = r"(-?[\d.]+)"
    fin = re.search(r"finish = \{ x = %s, y = %s, z = %s" % (num, num, num), text)
    pts = re.findall(r"\{ x = %s, y = %s, z = %s, size = %s" % (num, num, num, num), text)
    roof = re.search(r"roof = %s" % num, text)
    return [tuple(map(float, p)) for p in pts], tuple(map(float, fin.groups())), float(roof.group(1))


PLAT, FINISH, ROOF = course()
assert len(PLAT) == 12, len(PLAT)
START = (0.0, -16.0, 0.0)
MARGIN, LIMIT, WALL = 24, 61, 2      # Config.ParkourAurea.Margin, HalfWidthX + 16, grosor de ParkourService
_xs = [(-12, 12), (FINISH[0] - 12, FINISH[0] + 12)] + [(p[0] - p[3] / 2, p[0] + p[3] / 2) for p in PLAT]
_zs = [(-12, 12), (FINISH[2] - 12, FINISH[2] + 12)] + [(p[2] - p[3] / 2, p[2] + p[3] / 2) for p in PLAT]
X0, X1 = max(min(a for a, _ in _xs) - MARGIN, -LIMIT) + WALL, min(max(b for _, b in _xs) + MARGIN, LIMIT) - WALL
Z0, Z1 = min(a for a, _ in _zs) - MARGIN + WALL, max(b for _, b in _zs) + MARGIN - WALL
FLOOR = en.FLOOR
ROUTE = [START] + [p[:3] for p in PLAT] + [FINISH]
HALVES = [12.0] + [p[3] / 2 for p in PLAT] + [12.0]
FX, FH, FZ = FINISH
for _k, _v in dict(PLAT=PLAT, FINISH=FINISH, ROOF=ROOF, X0=X0, X1=X1, Z0=Z0, Z1=Z1, ROUTE=ROUTE, HALVES=HALVES, BRIDGE=[],
                   FX=FX, FH=FH, FZ=FZ, PERIM=2 * ((X1 - X0) + (Z1 - Z0))).items():
    setattr(en, _k, _v)
PORTAL_Z, CHEST_X = en.PORTAL_Z, en.CHEST_X
route_gap = en.route_gap
CX, CZ = (X0 + X1) / 2, (Z0 + Z1) / 2

# ---------------------------------------------------------------- paleta base: color, brillo, rugosidad y metal
en.CELLS.clear()
METAL = {}


def mat(*colors, glow=0, rough=215, metal=0):
    trio = en.tones(*colors, glow=glow, rough=rough)
    for r, c in trio:
        METAL[r * 16 + c] = metal
    return trio


# Roca gris tostada (no marrón plano): el calor lo ponen las luces, no la paleta.
PLATE = mat((178, 172, 164), (154, 148, 141), (128, 123, 118), rough=220)        # cara de arriba de islas y repisas
RIM = mat((150, 144, 138), (124, 119, 114), (98, 94, 92), rough=225)             # cantos
ROCK = mat((126, 120, 116), (100, 96, 94), (76, 73, 74), rough=230)                # roca principal
DEEP = [mat((82, 82, 90), (64, 64, 72), (46, 46, 54), rough=235), mat((58, 58, 66), (44, 44, 52), (32, 32, 40), rough=240),
        mat((38, 38, 46), (28, 28, 36), (20, 20, 26), rough=240)]
SEAM = mat((40, 38, 42), (30, 29, 33), (22, 21, 25), rough=245)                # fondo de las juntas
GOLD = mat((255, 214, 104), (232, 170, 48), (178, 118, 30), glow=18, rough=70, metal=200)
GOLD_L = mat((255, 240, 186), (255, 214, 120), (240, 178, 70), glow=150, rough=60, metal=120)
SILV = mat((226, 230, 238), (190, 196, 206), (146, 152, 166), glow=8, rough=55, metal=210)
PLATN = mat((244, 248, 255), (214, 224, 240), (172, 186, 208), glow=22, rough=40, metal=180)
CRYS = mat((255, 236, 160), (250, 196, 74), (206, 140, 40), glow=90, rough=45)       # cristal de oro (brilla, no es metal)
CRYS_W = mat((246, 250, 255), (214, 226, 244), (170, 186, 214), glow=110, rough=35)  # cristal de platino
WOOD = mat((158, 106, 64), (126, 82, 48), (96, 60, 36), rough=235)
WOOD_D = mat((112, 72, 44), (90, 56, 34), (66, 40, 26), rough=240)
BRASS = mat((236, 190, 96), (206, 152, 62), (150, 104, 40), rough=110, metal=190)
IRON = mat((96, 96, 104), (72, 72, 80), (50, 50, 58), rough=150, metal=150)
BRONZE = mat((206, 128, 72), (170, 96, 52), (122, 66, 36), rough=120, metal=180)
STONE = mat((196, 186, 168), (170, 160, 144), (140, 130, 116), rough=215)       # piedra tallada del balcón
STONE_D = mat((150, 140, 126), (124, 114, 102), (98, 90, 80), rough=225)
COAL = mat((64, 40, 30), (44, 28, 22), (28, 18, 14), glow=40, rough=240)
FIRE = mat((255, 246, 196), (255, 196, 84), (255, 128, 36), glow=255, rough=40)
GLASS = mat((255, 236, 176), (255, 208, 120), (240, 170, 80), glow=220, rough=30)
VEIL = mat((255, 236, 176), (252, 204, 104), (236, 160, 56), glow=170, rough=30)
for _k, _v in dict(PLATE=PLATE, RIM=RIM, ROCK=ROCK, DEEP=DEEP, AME=CRYS, AME_D=GOLD, AME_L=GOLD_L, TURQ=CRYS_W, TIP=CRYS[0],
                   TIP_T=CRYS_W[0], GOLD=GOLD, TEMPLE=STONE, TEMPLE_D=STONE_D).items():
    setattr(en, _k, _v)
GROUT = {id(SILV): mat((232, 236, 244), (196, 202, 212), (150, 156, 170), glow=70, rough=50, metal=200)[0],
         id(GOLD): mat((255, 218, 112), (236, 176, 56), (180, 120, 30), glow=80, rough=60, metal=200)[0],
         id(PLATN): mat((246, 250, 255), (216, 226, 242), (174, 188, 210), glow=90, rough=40, metal=180)[0]}
TIERS = [SILV] * 4 + [GOLD] * 4 + [PLATN] * 4                   # metal de las grietas de cada isla


# ---------------------------------------------------------------- piezas chicas
def G(x, y, z):
    """Punto del juego (x, y, z) en Blender."""
    return P(x, z, y)


def flat(v):
    v = Vector((v.x, v.y, 0))
    return v.normalized() if v.length > 1e-6 else Vector((1, 0, 0))


def quad(m, pts, trio, toward, rnd=None):
    """Cuadrilátero partido en dos triángulos, cada uno con su tono (más facetas que leer)."""
    a, b, c, d = pts
    if rnd and rnd.random() < 0.5:
        tri(m, [a, b, c], trio, toward), tri(m, [a, c, d], trio, toward)
    else:
        tri(m, [a, b, d], trio, toward), tri(m, [b, c, d], trio, toward)


def loft(m, rings, trios, rnd):
    """Une anillos del mismo largo con caras partidas; la normal mira afuera del eje."""
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        mid = (sum(a, Vector()) / len(a) + sum(b, Vector()) / len(b)) / 2
        n = len(a)
        for s in range(n):
            j = (s + 1) % n
            q = [a[s], a[j], b[j], b[s]]
            quad(m, q, trios[i], sum(q, Vector()) / 4 - mid, rnd)


def strip(m, a, b, w, trio, out, raise_=0.05):
    """Veta metálica en relieve: prisma bajo de a a b sobre una superficie que mira a `out`."""
    d = b - a
    if d.length < 1e-4:
        return
    t = d.normalized()
    a, b = a - t * w * 0.5, b + t * w * 0.5                      # se solapan en las uniones
    s = t.cross(out).normalized()
    top = [p + out * raise_ for p in (a + s * w * 0.5, b + s * w * 0.5, b - s * w * 0.5, a - s * w * 0.5)]
    low = [a + s * (w * 0.5 + 0.08), b + s * (w * 0.5 + 0.08), b - s * (w * 0.5 + 0.08), a - s * (w * 0.5 + 0.08)]
    m.face(top, trio[0], out)
    m.face([low[0], low[1], top[1], top[0]], trio[1], s + out)
    m.face([top[3], top[2], low[2], low[3]], trio[1], -s + out)


def ingot(m, c, along, up, s, trio):
    """Lingote trapezoidal: base en c, largo a lo largo de `along`, cara de arriba hacia `up`."""
    up = up.normalized()
    along = (along - up * along.dot(up)).normalized()
    side = up.cross(along)
    es.hull(m, [c + along * (x * 0.5 * s * k) + side * (y * 0.26 * s * k) + up * (h * s)
                for x in (-1, 1) for y in (-1, 1) for k, h in ((1, 0), (0.74, 0.3))], trio)


def ingot_pile(m, rnd, c, a, s, trio, count=5):
    """Pila de lingotes apoyada en c (Blender), girada `a`: una fila y otra cruzada encima."""
    u, w = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
    spots = [(-0.3, 0), (0.3, 0), (0, 1)] if count <= 3 else [(-0.56, 0), (0, 0), (0.56, 0), (-0.28, 1), (0.28, 1)]
    for o, lvl in spots[:count]:
        base = c + (w * o * s if lvl else u * o * s) + UP * (0.3 * s * lvl)
        ingot(m, base, u if lvl else w, UP, s * rnd.uniform(0.95, 1.05), trio)


def crystal(m, rnd, foot, d, r, length, trio, sides=6):
    es.crystal(m, foot, d, r, length, trio, trio[0], sides=sides, spin=rnd.uniform(0, 1))


def cluster(m, rnd, foot, normal, size, count, trio, spread=0.5):
    """Racimo que nace de `foot` (sobre una superficie real) hacia `normal`, con su base de roca."""
    normal = normal.normalized()
    side = normal.cross(UP if abs(normal.z) < 0.9 else Vector((1, 0, 0))).normalized()
    other = normal.cross(side).normalized()
    es.boulder(m, rnd, foot - normal * size * 0.05, (size * 0.22, size * 0.22, size * 0.16), RIM, 9, 0.2)
    for k in range(count):
        d = normal + side * rnd.uniform(-spread, spread) + other * rnd.uniform(-spread, spread)
        length = size * (1.0 if k == 0 else rnd.uniform(0.4, 0.72))
        f = foot + side * rnd.uniform(-0.18, 0.18) * size + other * rnd.uniform(-0.18, 0.18) * size
        crystal(m, rnd, f, d, length * rnd.uniform(0.15, 0.19), length, trio)


def link(m, c, along, normal, L=1.15, W=0.58, th=0.1):
    """Eslabón alargado de sección cuadrada: seis tramos."""
    along, normal = along.normalized(), normal.normalized()
    side = along.cross(normal).normalized()
    pts = [c + along * (L * 0.5), c + along * (L * 0.28) + side * W * 0.5, c - along * (L * 0.28) + side * W * 0.5,
           c - along * (L * 0.5), c - along * (L * 0.28) - side * W * 0.5, c + along * (L * 0.28) - side * W * 0.5]
    for i in range(6):
        es.rod(m, pts[i], pts[(i + 1) % 6], th, th, IRON, sides=4, spin=0.785)


def chain(m, a, b, sag, end_weight=False):
    """Cadena de a a b (Blender) con comba `sag`; cada eslabón cruzado con el anterior."""
    dist = (b - a).length
    n = max(2, int(dist / 0.9))
    pts = [a.lerp(b, k / n) - UP * sag * 4 * (k / n) * (1 - k / n) for k in range(n + 1)]
    for k in range(n):
        p, q = pts[k], pts[k + 1]
        d = q - p
        ref = UP if abs(d.normalized().z) < 0.9 else Vector((1, 0, 0))
        nrm = d.cross(ref).normalized()
        if k % 2:
            nrm = d.normalized().cross(nrm)
        link(m, (p + q) / 2, d, nrm)
    if end_weight:
        es.block(m, random.Random(3), b - UP * 0.75, (0.5, 0.5, 0.6), IRON, cut=0.25, jitter=0.0)


def anchor(m, p, out):
    """Argolla de hierro clavada en la roca: taco y aro."""
    out = flat(out)
    es.block(m, random.Random(0), p, (0.32, 0.32, 0.32), IRON, cut=0.3, jitter=0.0)
    es.hoop(m, p + out * 0.45, out.cross(UP).normalized(), 0.3, 0.07, 0.07, IRON, IRON, sides=6)


def lantern(m, c, s=1.0):
    """Farol: base y techo de latón, cuatro parantes, vidrio que brilla y argolla. `c`: centro."""
    es.block(m, random.Random(1), c - UP * 0.62 * s, (0.46 * s, 0.46 * s, 0.1 * s), BRASS, cut=0.3, jitter=0)
    es.brick(m, c, (0.34 * s, 0.34 * s, 0.5 * s), GLASS)
    for x in (-1, 1):
        for y in (-1, 1):
            o = Vector((x, y, 0)) * 0.37 * s
            es.rod(m, c + o - UP * 0.55 * s, c + o + UP * 0.55 * s, 0.06 * s, 0.06 * s, BRASS, sides=4)
    roof = [c + Vector((x * 0.5 * s, y * 0.5 * s, 0.58 * s)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    tip = c + UP * 1.05 * s
    for i in range(4):
        tri(m, [roof[i], roof[(i + 1) % 4], tip], BRASS, (roof[i] + roof[(i + 1) % 4]) / 2 - c)
    m.face(roof[::-1], BRASS[2], -UP)
    es.hoop(m, tip + UP * 0.2 * s, Vector((1, 0, 0)), 0.18 * s, 0.05 * s, 0.05 * s, IRON, IRON, sides=6)


def brazier(m, rnd, c, s=1.0, pedestal=0.0):
    """Brasero de bronce: tres patas, cuenco con labio, brasas y llamas en capas. `c`: suelo. Devuelve el fuego."""
    if pedestal:
        es.block(m, rnd, c + UP * pedestal * 0.5, (0.9 * s, 0.9 * s, pedestal * 0.5), STONE_D, cut=0.18, jitter=0.02)
        c = c + UP * pedestal
    ring = lambda h, r: [c + Vector((math.cos(k * math.tau / 8) * r, math.sin(k * math.tau / 8) * r, h)) for k in range(8)]
    es.loft(m, [ring(0.75 * s, 0.35 * s), ring(0.95 * s, 0.85 * s), ring(1.3 * s, 1.12 * s), ring(1.42 * s, 1.24 * s), ring(1.36 * s, 1.0 * s)],
            [BRONZE, BRONZE, BRASS, BRASS], cap=(True, True))
    for k in range(3):
        a = k * math.tau / 3 + 0.3
        o = Vector((math.cos(a), math.sin(a), 0))
        knee = c + o * 0.95 * s + UP * 0.45 * s
        es.rod(m, c + o * 0.3 * s + UP * 0.85 * s, knee, 0.09 * s, 0.08 * s, IRON, sides=4)
        es.rod(m, knee, c + o * 0.7 * s, 0.08 * s, 0.1 * s, IRON, sides=4)
    es.boulder(m, rnd, c + UP * 1.4 * s, (0.95 * s, 0.95 * s, 0.22 * s), COAL, 11, 0.2)
    for k in range(7):
        a = k * math.tau / 7 + rnd.uniform(-0.3, 0.3)
        r = 0.0 if k == 0 else rnd.uniform(0.25, 0.6) * s
        h = (1.9 if k == 0 else rnd.uniform(0.8, 1.3)) * s
        foot = c + Vector((math.cos(a) * r, math.sin(a) * r, 1.45 * s))
        es.crystal(m, foot, Vector((math.cos(a) * 0.25, math.sin(a) * 0.25, 1)), (0.36 if k == 0 else 0.22) * s, h, FIRE, FIRE[0],
                   sides=5, spin=rnd.uniform(0, 1))
    return c + UP * 3.9 * s                     # la luz va sobre las llamas, no adentro


# ---------------------------------------------------------------- paredes: bloques con vetas
WALLS = {"cells": [], "seams": []}


def wall_blocks(parts, at, seg, rnd):
    """Bloques de roca biselados sobre la pared; vetas de metal en relieve por algunas juntas."""
    per = en.PERIM
    du, rows = 6.4, [-44, -38, -32.5, -27, -21.5, -16, -10.5, -5, 0.5, 6, 11.5, 17, 22.5, 28]
    cols = int(per / du)
    us = [per * i / cols for i in range(cols)]
    grid = {}
    for i in range(cols):
        for j, h in enumerate(rows):
            inner = 0 < j < len(rows) - 1
            grid[i, j] = (us[i] + rnd.uniform(-2.2, 2.2), h + (rnd.uniform(-1.6, 1.6) if inner else 0))
    for j in range(len(rows)):
        grid[cols, j] = (grid[0, j][0] + per, grid[0, j][1])
    owner, cells = {}, []
    for j in range(len(rows) - 1):
        i = 0
        while i < cols:
            span = 2 if rnd.random() < 0.3 and i < cols - 1 else 1
            for k in range(span):
                owner[i + k, j] = len(cells)
            cells.append([grid[i + k, j] for k in range(span + 1)] + [grid[i + k, j + 1] for k in range(span, -1, -1)])
            i += span

    def point(u, h):
        return at(u % per, h)

    for poly in cells:
        cu = sum(u for u, _ in poly) / len(poly)
        ch = sum(h for _, h in poly) / len(poly)
        rounder = []
        for k, (u, h) in enumerate(poly):                         # contorno más redondo e irregular (canto roto)
            u2, h2 = poly[(k + 1) % len(poly)]
            mu, mh = (u + u2) / 2, (h + h2) / 2
            pull = rnd.uniform(0.0, 0.16)
            rounder += [(u, h), (mu + (cu - mu) * pull, mh + (ch - mh) * pull)]
        poly = rounder
        bulge = rnd.uniform(0.9, 2.0) * (1.25 if ch < -20 else 1.0)
        m = parts[seg(cu % per)]

        def lay(k_in, depth):
            ring = []
            for u, h in poly:
                p, n = point(cu + (u - cu) * k_in, ch + (h - ch) * k_in)
                ring.append(p + n * depth)
            return ring

        r0, r1, r2 = lay(0.9, -0.9), lay(0.9, bulge * 0.5), lay(0.68, bulge * 0.92)
        ap, an = point(cu + rnd.uniform(-0.6, 0.6), ch + rnd.uniform(-0.5, 0.5))
        apex = ap + an * (bulge * 1.18 + rnd.uniform(0, 0.25))
        tone = (ROCK if rnd.random() < 0.7 else RIM) if ch > -30 else DEEP[0]
        loft(m, [r0, r1, r2], [tone, tone], rnd)
        mid = sum(r2, Vector()) / len(r2)
        for s in range(len(r2)):
            a, b = r2[s], r2[(s + 1) % len(r2)]
            tri(m, [a, b, apex], tone, an + ((a + b) / 2 - mid) * 0.3)
        WALLS["cells"].append((cu % per, ch, apex, an))

    def vertical_gap(i, row):
        left, right = owner.get(((i - 1) % cols, row)), owner.get((i % cols, row))
        return left is not None and right is not None and left != right

    del vertical_gap  # las vetas ya no son tiras: el fondo de las juntas es de metal (vein_tone)

def vein_tone(c):
    """Metal que rellena las juntas: bandas sinuosas de oro y plata sobre el fondo de la pared (Blender c)."""
    if c.z < -42 or c.z > 24:                          # sólo donde hay bloques delante: si no, sería pared plana pintada
        return SEAM
    v = math.sin(c.x * 0.09 + c.z * 0.15 + c.y * 0.05) + 0.7 * math.sin(c.y * 0.075 - c.z * 0.12 + 1.3)
    w = math.sin(c.y * 0.05 - c.x * 0.06 + c.z * 0.09 + 2.1) + 0.6 * math.sin(c.x * 0.11 + c.y * 0.04 - 0.7)
    if abs(v) < 0.3:
        return GOLD if math.sin(c.y * 0.031 + c.x * 0.02) > -0.2 else SILV
    if abs(w) < 0.1:
        return SILV
    return SEAM


def wall_extras(parts, seg, rnd):
    """Lingotes clavados en algunos bloques y racimos que nacen de las vetas."""
    cells = [c for c in WALLS["cells"] if -26 < c[1] < 18]
    for cu, ch, apex, n in rnd.sample(cells, 18):
        along = n.cross(UP).normalized()
        for k in range(rnd.choice((1, 2, 2, 3))):
            ingot(parts[seg(cu)], apex - n * 0.55 + along * (k - 1) * 0.8 + UP * rnd.uniform(-0.2, 0.2),
                  along + UP * rnd.uniform(-0.2, 0.2), n, 1.3, GOLD if rnd.random() < 0.6 else SILV)


# ---------------------------------------------------------------- repisas, postes, faroles y braseros
LIGHTS = []    # (x, alto, z del juego, color, alcance, brillo, sombra)


def light_at(p, color, rng, br, shadow=False):
    LIGHTS.append((round(-p.x, 3), round(p.z, 3), round(p.y, 3), color, rng, br, shadow))


def wall_hit(tree, x, y, z, side):
    """Punto de la pared real hacia `side` (+1: x creciente, -1: x decreciente) desde (x, y, z) del juego."""
    d = D(side, 0, 0)
    hit = tree.ray_cast(G(x, y, z), d, 200)
    assert hit[0] is not None, (x, y, z, side)
    return hit[0], flat(-d)


def ledge(m, rnd, w, n, h_top, width, depth):
    """Repisa de roca pegada a la pared: cara de arriba plana, borde biselado y panza que vuelve a la pared."""
    t = n.cross(UP).normalized()
    N = 11
    top = []
    for k in range(N):
        th = math.pi * k / (N - 1)
        r = 1 + rnd.uniform(-0.06, 0.08)
        p = w - n * 1.8 + t * (math.cos(th) * width * 0.5 * r) + n * (math.sin(th) * depth * r + 1.8 * math.sin(th) ** 0.3)
        p.z = h_top
        top.append(p)
    c = sum(top, Vector()) / N
    for k in range(N):
        tri(m, [c, top[k], top[(k + 1) % N]], PLATE, UP)
    bevel = [c + (p - c) * 1.05 - UP * 0.35 for p in top]
    side = [c + (p - c) * 1.08 - UP * (1.4 + rnd.uniform(-0.25, 0.25)) for p in top]
    low = [w - n * 1.2 + (p - w) * 0.55 - UP * rnd.uniform(3.0, 4.2) + UP * (h_top - w.z) * 0.45 for p in top]
    tip = w - n * 0.8 + UP * (h_top - w.z - rnd.uniform(6.5, 8.5))
    loft(m, [top, bevel, side, low], [RIM, RIM, ROCK], rnd)
    for k in range(N):
        tri(m, [low[k], low[(k + 1) % N], tip], DEEP[0], (low[k] + low[(k + 1) % N]) / 2 - tip + n)
    return c, t


def post(m, rnd, foot, n, height, lantern_at=0.64):
    """Poste grueso de madera: zapata de piedra, bandas de latón con remaches, capitel, viga que entra en la pared,
    tornapunta y un brazo de hierro con un farol colgado de cadena. Devuelve el centro del farol."""
    t = n.cross(UP).normalized()
    turn = (0, 0, math.atan2(n.y, n.x))
    es.block(m, rnd, foot + UP * 0.55, (1.25, 1.25, 0.55), STONE_D, rot=turn, cut=0.2, jitter=0.03)
    base = foot + UP * 1.1
    top = base + UP * height
    es.block(m, rnd, (base + top) / 2, (0.85, 0.85, height / 2), WOOD, rot=turn, cut=0.1, jitter=0.02)
    for f in (0.08, 0.5, 0.9):
        c = base + UP * height * f
        es.block(m, rnd, c, (0.93, 0.93, 0.2), BRASS, rot=turn, cut=0.25, jitter=0)
        if f == 0.5:
            for d in (n, -n, t, -t):
                es.gem(m, c + d * 0.95, (0.09, 0.09, 0.09), IRON, IRON[0])
    es.block(m, rnd, top + UP * 0.4, (1.15, 1.15, 0.4), WOOD_D, rot=turn, cut=0.18, jitter=0.02)
    es.rod(m, top + UP * 1.3 + n * 1.2, top + UP * 1.3 - n * 5.0, 0.8, 0.8, WOOD_D, sides=4, spin=0.785, cap=(True, False))
    es.rod(m, base + UP * height * 0.62 - n * 0.6, top + UP * 0.8 - n * 3.8, 0.42, 0.42, WOOD, sides=4, spin=0.785)
    arm0 = base + UP * height * lantern_at + n * 0.8
    arm1 = arm0 + n * 2.6
    es.rod(m, arm0, arm1, 0.12, 0.1, IRON, sides=4, spin=0.785)
    es.rod(m, arm0 + UP * 0.9, arm1 - n * 0.4, 0.07, 0.07, IRON, sides=4, spin=0.785)
    hang = arm1 - UP * 1.2
    chain(m, arm1 - UP * 0.05, hang, 0.0)
    c = hang - UP * 1.05
    lantern(m, c, 1.15)
    return c


def build_supports(rep, vig, bra, tree, rnd):
    """Repisas a los dos lados, cada una con poste y farol, y brasero o tesoro."""
    ledges = [(-1, 10, -9), (-1, 50, -5), (-1, 92, -1), (-1, 136, 4), (1, 22, -11), (1, 62, -5), (1, 104, -2), (1, 150, 5)]
    for k, (side, z, h) in enumerate(ledges):
        w, n = wall_hit(tree, CX, h, z, side)
        c, t = ledge(rep, rnd, w, n, h, rnd.uniform(8.5, 10.5), rnd.uniform(5.5, 6.8))
        foot = w + n * 1.3
        foot.z = h
        lamp = post(vig, rnd, foot + t * 2.4, n, rnd.uniform(18, 23))
        light_at(lamp + n * 0.9, (255, 184, 104), 22, 1.25)     # afuera del vidrio, hacia la sala
        spot = w + n * 4.2 - t * 2.2
        spot.z = h
        if k % 2 == 0:
            light_at(brazier(bra, rnd, spot, 1.15, pedestal=0.6), (255, 146, 56), 18, 1.6, k == 2)
        else:
            ingot_pile(rep, rnd, spot, rnd.uniform(0, 3), 1.3, GOLD if k % 4 == 1 else SILV)
            foot2 = w + n * 2.6 - t * 3.6
            foot2.z = h
            cluster(rep, rnd, foot2, n * 0.4 + UP, rnd.uniform(2.6, 3.6), 5, CRYS if k % 3 else CRYS_W)


def ceiling_beams(m, tree, rnd):
    """Vigas de pared a pared bajo la bóveda, con ménsulas de piedra, tornapuntas y bandas de latón."""
    for z, h in ((4, 25), (70, 27), (132, 26)):
        wl, nl = wall_hit(tree, CX, h, z, -1)
        wr, nr = wall_hit(tree, CX, h, z, 1)
        a, b = wl - nl * 2.0, wr - nr * 2.0
        a.z = b.z = h
        es.rod(m, a, b, 1.25, 1.25, WOOD_D, sides=4, spin=0.785)
        along = (b - a).normalized()
        for f in [k / 8 for k in range(1, 8)]:
            es.rod(m, a.lerp(b, f) - along * 0.25, a.lerp(b, f) + along * 0.25, 1.36, 1.36, BRASS, sides=4, spin=0.785)
        for w, n in ((wl, nl), (wr, nr)):
            corbel = w + n * 1.0
            corbel.z = h - 2.4
            es.block(m, rnd, corbel, (1.5, 1.5, 1.2), STONE_D, rot=(0, 0, math.atan2(n.y, n.x)), cut=0.2, jitter=0.03)
            end = w + n * 5.5
            end.z = h - 0.9
            es.rod(m, corbel + n * 0.6 - UP * 0.6, end, 0.5, 0.5, WOOD, sides=4, spin=0.785)


# ---------------------------------------------------------------- islas
ISLES = {}


def isle(m, rnd, cx, cz, top, half, depth, vein):
    """Isla tallada: cara de arriba facetada con grietas de metal en relieve, borde biselado, losa gruesa y base."""
    poly = []
    base = en.outline(rnd, half)
    for i, p in enumerate(base):                        # entre cada par de puntos, uno apenas empujado hacia afuera
        q = base[(i + 1) % len(base)]
        poly += [p, (p + q) / 2 * (1 + rnd.uniform(0.0, 0.05))]
    n, t = len(poly), top + LIFT
    base = t - 0.12                                     # rejuntado de metal, apenas bajo las losas
    c = P(cx, cz, t)
    outer = [P(cx + p.x, cz + p.y, base) for p in poly]
    inner = [P(cx + p.x * 0.5 + rnd.uniform(-0.25, 0.25), cz + p.y * 0.5 + rnd.uniform(-0.25, 0.25), t) for p in poly]
    cb = P(cx, cz, base)
    for i in range(n):
        m.face([cb, outer[i], outer[(i + 1) % n]], GROUT[id(vein)], UP)

    def tile(pts):
        """Losa: cara de arriba a la altura t, achicada hacia su centro, con canto que baja al rejuntado."""
        cc = sum(pts, Vector()) / len(pts)
        gap = 0.26 + 0.025 * half
        topf = [Vector((p.x, p.y, t)) - flat(p - cc) * gap for p in pts]
        low = [Vector((p.x, p.y, base)) - flat(p - cc) * gap * 0.35 for p in pts]
        pick = PLATE if rnd.random() < 0.75 else RIM
        m.face(topf, pick[rnd.choice((0, 0, 1))], UP)
        for k in range(len(pts)):
            q = (k + 1) % len(pts)
            m.face([low[k], low[q], topf[q], topf[k]], pick[1], (low[k] + low[q]) / 2 - cc + UP * 0.3)

    rim_at = [Vector((p.x, p.y, t)) for p in outer]
    for i in range(0, n, 2):                            # anillo de losas grandes, cada una de dos tramos
        tile([rim_at[i], rim_at[(i + 1) % n], rim_at[(i + 2) % n], inner[(i + 2) % n], inner[(i + 1) % n], inner[i]])
    parts = 3 if half > 4 else 2
    for k in range(parts):                              # el centro, partido en sectores
        a0, a1 = k * n // parts, (k + 1) * n // parts
        tile([c] + [inner[j % n] for j in range(a0, a1 + 1)])

    def ring(drop, k, jit, tw):
        out = []
        for p in poly:
            x, z = math.cos(tw) * p.x - math.sin(tw) * p.y, math.sin(tw) * p.x + math.cos(tw) * p.y
            g = k * rnd.uniform(1 - jit, 1 + jit)
            out.append(P(cx + x * g, cz + z * g, t - drop * rnd.uniform(0.94, 1.06)))
        return out

    bev = [p + flat(p - c) * 0.3 - UP * 0.26 for p in outer]
    slab = ring(1.35 + half * 0.08, 1.04, 0.03, 0.0)
    r1, r2, r3 = ring(depth * 0.3, 0.84, 0.08, 0.08), ring(depth * 0.58, 0.56, 0.1, 0.16), ring(depth * 0.8, 0.3, 0.12, 0.24)
    loft(m, [outer, bev, slab, r1, r2, r3], [RIM, RIM, ROCK, ROCK, DEEP[0]], rnd)
    apex = P(cx + rnd.uniform(-0.3, 0.3) * half, cz + rnd.uniform(-0.3, 0.3) * half, t - depth)
    for i in range(n):
        tri(m, [r3[i], r3[(i + 1) % n], apex], DEEP[0], (r3[i] + r3[(i + 1) % n]) / 2 - P(cx, cz, t - depth * 0.7))
    return {"c": c, "outer": outer, "slab": slab, "r1": r1, "r2": r2, "r3": r3, "apex": apex, "n": n}


def make_island(i):
    x, y, z, s = PLAT[i - 1]

    def make(m, rnd):
        info = isle(m, rnd, x, z, y, s / 2, s * 1.3 + 4.5, TIERS[i - 1])
        ISLES[i] = info
        if s >= 6:                                                      # lingotes en un costado, sin tapar el centro
            a = rnd.uniform(0, math.tau)
            ingot_pile(m, rnd, P(x + math.cos(a) * s * 0.3, z + math.sin(a) * s * 0.3, y + LIFT), a + 1.2, 0.95, GOLD if i > 4 else SILV, count=3)
    return make


def start_island(m, rnd):
    ISLES[0] = isle(m, rnd, 0, 0, START[1], 12, 30, SILV)
    ingot_pile(m, rnd, G(-9.2, START[1] + LIFT, -8.4), 0.4, 1.1, SILV)
    ingot_pile(m, rnd, G(-7.2, START[1] + LIFT, -9.6), 1.6, 1.1, GOLD, count=3)


# ---------------------------------------------------------------- balcón: obra de piedra sobre roca (pieza del kit)
def finish_mass(m, rnd):
    """Bajo el balcón: roca maciza que sostiene la obra de piedra, con racimos de oro."""
    t = FH - 4.4
    angs = [k * math.tau / 20 for k in range(20)]
    poly = [V2(math.cos(a), math.sin(a)) * (12.6 / max(abs(math.cos(a)), abs(math.sin(a)))) for a in angs]
    rings = []
    for drop, k, jit in ((0, 1.0, 0.0), (5, 0.95, 0.05), (13, 0.74, 0.08), (23, 0.46, 0.1), (31, 0.22, 0.12)):
        rings.append([P(FX + p.x * k * rnd.uniform(1 - jit, 1 + jit), FZ + p.y * k * rnd.uniform(1 - jit, 1 + jit), t - drop) for p in poly])
    loft(m, rings, [RIM, ROCK, ROCK, DEEP[0]], rnd)
    apex = P(FX, FZ, t - 38)
    for i in range(20):
        tri(m, [rings[-1][i], rings[-1][(i + 1) % 20], apex], DEEP[0], (rings[-1][i] + rings[-1][(i + 1) % 20]) / 2 - P(FX, FZ, t - 30))
    for k in range(7):
        i = rnd.randrange(20)
        foot = rings[1][i].lerp(rings[2][i], rnd.uniform(0.2, 0.6))
        cluster(m, rnd, foot, flat(foot - P(FX, FZ, 0)) - UP * 0.5, rnd.uniform(2.4, 4.0), 4, CRYS if k % 3 else CRYS_W, 0.45)
    balcony_stone(m, rnd)


def balcony_stone(m, rnd):
    """Losas, cornisa, paramento con pilastras y zócalo del balcón (24 x 24)."""
    S = lambda x, z, h: P(FX + x, FZ + z, FH + h)
    top = LIFT
    m.face([S(-12, -12, top - 0.14), S(12, -12, top - 0.14), S(12, 12, top - 0.14), S(-12, 12, top - 0.14)], SEAM[0], UP)
    for i in range(8):
        for j in range(8):
            x0, z0 = -12 + i * 3, -12 + j * 3
            tone = STONE if (i * 5 + j * 3) % 7 else STONE_D
            g, hh = 0.09, top + rnd.uniform(-0.015, 0.015)
            low = [S(x0 + g, z0 + g, hh - 0.12), S(x0 + 3 - g, z0 + g, hh - 0.12), S(x0 + 3 - g, z0 + 3 - g, hh - 0.12), S(x0 + g, z0 + 3 - g, hh - 0.12)]
            high = [S(x0 + 0.26, z0 + 0.26, hh), S(x0 + 2.74, z0 + 0.26, hh), S(x0 + 2.74, z0 + 2.74, hh), S(x0 + 0.26, z0 + 2.74, hh)]
            m.face(high, tone[rnd.choice((0, 0, 1))], UP)
            for s in range(4):
                p, q = low[s], low[(s + 1) % 4]
                m.face([p, q, high[(s + 1) % 4], high[s]], tone[1], (p + q) / 2 - S(x0 + 1.5, z0 + 1.5, hh) + UP)
    sq = lambda r, h: [S(-r, -r, h), S(r, -r, h), S(r, r, h), S(-r, r, h)]
    prof = [(12.0, top - 0.14), (12.45, top - 0.14), (12.45, -0.55), (12.2, -0.75), (12.2, -0.95), (11.95, -1.15), (11.95, -4.0),
            (12.35, -4.2), (12.35, -4.6), (12.0, -4.7)]
    es.loft(m, [sq(r, h) for r, h in prof], [STONE, STONE, STONE_D, STONE, STONE_D, STONE_D, STONE, STONE, STONE_D])
    for side in range(4):                                             # pilastras (la del medio del frente no: escalera)
        for k in range(-2, 3):
            if side == 0 and k == 0:
                continue
            o = k * 4.8
            px, pz = {0: (o, -12.15), 1: (12.15, o), 2: (o, 12.15), 3: (-12.15, o)}[side]
            nrm = {0: D(0, -1, 0), 1: D(1, 0, 0), 2: D(0, 1, 0), 3: D(-1, 0, 0)}[side]
            c = S(px, pz, -2.55) + nrm * 0.15
            rot = (0, 0, 0) if side in (0, 2) else (0, 0, math.pi / 2)
            es.block(m, rnd, c, (0.6, 0.3, 1.4), STONE, rot=rot, cut=0.2, jitter=0)
            es.block(m, rnd, c + UP * 1.5, (0.75, 0.42, 0.14), BRASS, rot=rot, cut=0.3, jitter=0)


def chimney(m, rnd):
    """Roca alrededor del tubo del pozo (la de la Geoda Encantada, sin los cristales sueltos)."""
    n = 8
    angs = [k * math.tau / n for k in range(n)]
    inner = [V2(math.cos(a), math.sin(a)) * (12.05 / max(abs(math.cos(a)), abs(math.sin(a)))) for a in angs]
    rings = [[P(p.x, p.y, 0.0) for p in inner]]
    for h, r in ((-1.2, 16.5), (2, 19.5), (12, 18.5), (22, 20.5), (32, 23.5), (42, 28.5), (54, 31)):
        rings.append([P(math.cos(a) * r * rnd.uniform(0.94, 1.06), math.sin(a) * r * rnd.uniform(0.94, 1.06), h + rnd.uniform(-1, 1)) for a in angs])
    loft(m, rings, [RIM, RIM, ROCK, ROCK, RIM, ROCK, ROCK], rnd)


# ---------------------------------------------------------------- columnas, cadenas, fondo
COLUMNS = (3, 6, 9, 12)


def columns(m, rnd):
    """Columnas de roca que sostienen algunas islas desde la niebla, con zunchos de hierro."""
    for i in COLUMNS:
        x, y, z, s = PLAT[i - 1]
        top = ISLES[i]["r2"][0].z
        r = max(2.0, s * 0.42)
        en.pillar(m, rnd, x, z, top + 1, r, None)
        for h in (top - 6, top - 16):
            es.hoop(m, P(x, z, h), UP, r * 1.22, 0.35, 0.14, IRON, IRON, sides=8)


def chains(m, rnd):
    """Cadenas entre islas vecinas, de argolla a argolla, y otras que cuelgan con contrapeso."""
    def spot(info, toward):
        best = max(range(info["n"]), key=lambda k: flat(info["slab"][k] - info["c"]).dot(flat(toward - info["c"])))
        p = info["slab"][best].lerp(info["outer"][best], 0.35)
        out = flat(p - info["c"])
        return p + out * 0.15, out

    for a, b in [(0, 1), (2, 3), (4, 5), (5, 6), (7, 8), (9, 10), (11, 12)]:
        pa, na = spot(ISLES[a], ISLES[b]["c"])
        pb, nb = spot(ISLES[b], ISLES[a]["c"])
        anchor(m, pa, na)
        anchor(m, pb, nb)
        chain(m, pa + na * 0.75, pb + nb * 0.75, rnd.uniform(2.2, 3.4))
    for i in (2, 5, 8, 11):
        info = ISLES[i]
        k = rnd.randrange(info["n"])
        p = info["r1"][k].lerp(info["r2"][k], 0.4)
        anchor(m, p, p - info["c"])
        chain(m, p - UP * 0.4, p - UP * rnd.uniform(9, 13) + Vector((0.001, 0, 0)), 0.0, end_weight=True)


def far_pillars(m, rnd):
    placed = []
    for _ in range(160):
        if len(placed) >= 6:
            break
        x, z = rnd.uniform(X0 + 6, X1 - 6), rnd.uniform(Z0 + 10, Z1 - 10)
        if route_gap(x, z) < 12 or any(math.hypot(x - a, z - b) < 16 for a, b in placed) or (abs(x) < 18 and abs(z) < 18):
            continue
        placed.append((x, z))
        top = rnd.uniform(-46, -26)
        en.pillar(m, rnd, x, z, top, rnd.uniform(3.5, 5))


def treasure(m, rnd):
    """Fondo del abismo: agujas de roca, montones de lingotes y racimos que asoman de la niebla."""
    f = FLOOR
    for k in range(14):
        x, z = rnd.uniform(X0 + 3, X1 - 3), rnd.uniform(Z0 + 3, Z1 - 3)
        r, L = rnd.uniform(1.6, 3.2), rnd.uniform(7, 18)
        tipx, tipz = x + rnd.uniform(-1, 1), z + rnd.uniform(-1, 1)
        es.rod(m, P(x, z, f - 1), P(tipx, tipz, f + L * 0.7), r, r * 0.45, ROCK, sides=6, spin=rnd.uniform(0, 1))
        es.crystal(m, P(tipx, tipz, f + L * 0.68), UP, r * 0.45, L * 0.32, ROCK, ROCK[0], sides=6)
    for k in range(9):
        ingot_pile(m, rnd, P(rnd.uniform(X0 + 6, X1 - 6), rnd.uniform(Z0 + 6, Z1 - 6), f), rnd.uniform(0, 3), 1.8, (GOLD, SILV, PLATN)[k % 3])
    for k in range(8):
        cluster(m, rnd, P(rnd.uniform(X0 + 5, X1 - 5), rnd.uniform(Z0 + 5, Z1 - 5), f), UP, rnd.uniform(4, 7), 5, CRYS if k % 3 else CRYS_W, 0.5)


# ---------------------------------------------------------------- inicio: boca de mina y vagoneta
def start_gate(m, rnd):
    for side in (-1, 1):
        foot = G(side * 13.4, START[1] + LIFT, -10.4)
        es.block(m, rnd, foot + UP * 0.6, (1.4, 1.4, 0.6), STONE_D, cut=0.2, jitter=0.02)
        es.block(m, rnd, foot + UP * 7.0, (0.95, 0.95, 5.8), WOOD, cut=0.1, jitter=0.02)
        for f in (2.2, 7.0, 11.6):
            es.block(m, rnd, foot + UP * f, (1.03, 1.03, 0.22), BRASS, cut=0.25, jitter=0)
        es.rod(m, foot + UP * 9.0 + D(-side * 0.6, 0, 0), foot + UP * 12.6 + D(-side * 4.2, 0, 0), 0.45, 0.45, WOOD, sides=4, spin=0.785)
    es.block(m, rnd, G(0, START[1] + 13.6, -10.4), (15.0, 1.1, 1.0), WOOD_D, cut=0.12, jitter=0.02)
    for x in (-10, -5, 0, 5, 10):
        es.block(m, rnd, G(x, START[1] + 13.6, -10.4), (0.25, 1.2, 1.1), BRASS, cut=0.3, jitter=0)
    for x in (-7, 7):
        chain(m, G(x, START[1] + 12.6, -10.0), G(x, START[1] + 11.4, -10.0), 0.0)
        lamp = G(x, START[1] + 10.3, -10.0)
        lantern(m, lamp, 1.1)
        light_at(lamp + D(0, 1, 0), (255, 184, 104), 20, 1.2, x < 0)
    for x, z in ((15.6, 5), (-15.8, 8)):                                     # braseros sobre rocas al costado
        es.boulder(m, rnd, G(x, START[1] - 1.2, z), (2.4, 2.4, 1.6), RIM, 11, 0.15)
        light_at(brazier(m, rnd, G(x, START[1] + 0.4, z), 1.1), (255, 146, 56), 18, 1.5)


def cart(m, rnd):
    """Vagoneta de mina con lingotes, sobre un tramo de riel, en la esquina del inicio."""
    c = G(8.0, START[1] + LIFT, -6.2)
    a = 0.35
    u, w = Vector((math.cos(a), math.sin(a), 0)), Vector((-math.sin(a), math.cos(a), 0))
    for o in (-0.75, 0.75):
        es.rod(m, c + w * o - u * 3.2 + UP * 0.12, c + w * o + u * 3.2 + UP * 0.12, 0.09, 0.09, IRON, sides=4, spin=0.785)
    for k in range(-3, 4):
        es.block(m, rnd, c + u * k * 0.95 + UP * 0.03, (0.18, 1.2, 0.03), WOOD_D, rot=(0, 0, a), cut=0.2, jitter=0)
    body = c + UP * 1.35
    bot = [body + u * x * 1.0 + w * y * 0.62 - UP * 0.55 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    rim = [body + u * x * 1.35 + w * y * 0.85 + UP * 0.6 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    es.loft(m, [bot, rim], [WOOD], cap=(True, False))
    for k in range(4):
        es.rod(m, rim[k], rim[(k + 1) % 4], 0.08, 0.08, IRON, sides=4, spin=0.785)
    for x in (-0.7, 0.7):
        for y in (-0.72, 0.72):
            es.hoop(m, c + u * x + w * y + UP * 0.42, w, 0.32, 0.08, 0.1, IRON, IRON, sides=8)
    for k in range(4):
        ingot(m, body + UP * (0.45 + (k // 2) * 0.25) + u * rnd.uniform(-0.6, 0.6) + w * rnd.uniform(-0.3, 0.3), u if k % 2 else w, UP, 1.0, GOLD)


# ---------------------------------------------------------------- sala del balcón (respecto del centro de la meta)
S = en.S


def baranda(m, rnd):
    """Baranda de piedra con balaustres torneados, pilares con remate de latón, zócalo y pasamanos."""
    runs = [((11.4, -7.5), (11.4, 11.4)), ((11.4, 11.4), (-11.4, 11.4)), ((-11.4, 11.4), (-11.4, 4.2))]
    prof = [(0.3, 0.0), (0.3, 0.22), (0.18, 0.38), (0.3, 0.85), (0.32, 1.05), (0.15, 1.5), (0.24, 1.82), (0.26, 1.95)]
    for (ax, az), (bx, bz) in runs:
        n = int(math.hypot(bx - ax, bz - az) / 1.15)
        for k in range(n + 1):
            x, z = ax + (bx - ax) * k / n, az + (bz - az) * k / n
            if k % 5 == 0 or k == n:
                es.block(m, rnd, S(x, z, 1.25), (0.5, 0.5, 1.25), STONE_D, cut=0.18, jitter=0)
                es.block(m, rnd, S(x, z, 2.62), (0.62, 0.62, 0.14), STONE, cut=0.3, jitter=0)
                es.gem(m, S(x, z, 3.0), (0.26, 0.26, 0.3), BRASS, BRASS[0])
            else:
                es.lathe(m, prof, [STONE] * (len(prof) - 1), sides=6, at=S(x, z, 0.3))
        a, b = S(ax, az, 0), S(bx, bz, 0)
        es.rod(m, a + UP * 2.38, b + UP * 2.38, 0.36, 0.36, STONE, sides=4, spin=0.785)
        es.rod(m, a + UP * 0.18, b + UP * 0.18, 0.42, 0.42, STONE_D, sides=4, spin=0.785)


def escalera(m, rnd):
    """Escalera de llegada en el frente: tres escalones con canto de latón y zancas con pilares."""
    x0, x1, zf, rise, run = -3.5, 3.5, -12.0, 0.8, 1.2
    for k in range(3):
        top = -rise * (k + 1) + LIFT
        za, zb = zf - run * (k + 1), zf - run * k
        es.block(m, rnd, S(0, (za + zb) / 2 + 0.02, top - 1.1), ((x1 - x0) / 2, (zb - za) / 2 + 0.04, 1.1), STONE if k % 2 else STONE_D, cut=0.06, jitter=0)
        es.block(m, rnd, S(0, za + 0.12, top - 0.06), ((x1 - x0) / 2 + 0.05, 0.16, 0.07), BRASS, cut=0.3, jitter=0)
    for x in (x0 - 0.55, x1 + 0.55):
        es.hull(m, [S(x + dx, z, h) for dx in (-0.5, 0.5) for z, h in ((zf, 0.9), (zf - 3.6, -2.0), (zf - 3.6, -3.4), (zf, -3.4))], STONE_D)
        es.block(m, rnd, S(x, zf - 3.6, -1.4), (0.62, 0.62, 1.4), STONE, cut=0.18, jitter=0)
        es.gem(m, S(x, zf - 3.6, 0.3), (0.3, 0.3, 0.36), BRASS, BRASS[0])


def arco(m, rnd):
    """Arco dorado grande: zócalos escalonados, pilares de sillares con bandas de oro y rombos de platino,
    dovelas de oro alternadas con piedra con cristales, clave saliente con corona de cristales."""
    pz = PORTAL_Z
    h = 0.94
    for side in (-1, 1):
        px = side * 7.1
        es.block(m, rnd, S(px, pz, 0.25), (1.9, 1.8, 0.25), STONE_D, cut=0.15, jitter=0)
        es.block(m, rnd, S(px, pz, 0.72), (1.6, 1.55, 0.22), STONE, cut=0.2, jitter=0)
        h = 0.94
        for k, hh in enumerate((3.2, 3.0, 3.0)):
            es.block(m, rnd, S(px, pz, h + hh / 2), (1.2, 1.25, hh / 2 - 0.04), STONE if k % 2 else STONE_D, cut=0.12, jitter=0.01)
            h += hh
            es.block(m, rnd, S(px, pz, h), (1.3, 1.35, 0.16), GOLD, cut=0.3, jitter=0)
        for hh in (2.5, 5.5, 8.5):
            for o in (-1, 1):
                es.block(m, rnd, S(px, pz + o * 1.28, hh), (0.7, 0.05, 0.95), GOLD, cut=0.35, jitter=0)
                es.gem(m, S(px, pz + o * 1.3, hh), (0.5, 0.16, 0.72), CRYS_W, CRYS_W[0])
        es.block(m, rnd, S(px, pz, h + 0.45), (1.6, 1.55, 0.32), GOLD, cut=0.25, jitter=0)
    cy, rin, rout, dep, n = h + 0.75, 5.9, 8.3, 1.35, 13
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.012, math.pi * (k + 1) / n - 0.012
        key = k == n // 2
        pts = [S(math.cos(a) * r, pz + zz, cy + math.sin(a) * r) for a in (a0, a1) for r in (rin, rout + (0.6 if key else 0))
               for zz in (-dep - (0.2 if key else 0), dep + (0.2 if key else 0))]
        es.hull(m, pts, GOLD if (k % 2 == 0 or key) else STONE)
        if k % 2 == 1:
            am, rm = (a0 + a1) / 2, (rin + rout) / 2
            for o in (-1, 1):
                es.gem(m, S(math.cos(am) * rm, pz + o * (dep + 0.05), cy + math.sin(am) * rm), (0.5, 0.18, 0.5), CRYS_W, CRYS_W[0])
    es.hoop(m, S(0, pz, cy), D(0, 1, 0), rin - 0.15, dep * 0.7, 0.15, GOLD_L, GOLD_L, sides=16, arc=(0.0, math.pi), start=D(1, 0, 0))
    es.hoop(m, S(0, pz, cy), D(0, 1, 0), rout + 0.22, dep + 0.1, 0.18, BRASS, BRASS, sides=16, arc=(0.0, math.pi), start=D(1, 0, 0))
    crown = S(0, pz, cy + rout + 0.9)
    crystal(m, rnd, crown - UP * 0.4, UP, 0.7, 4.2, CRYS_W)
    for s, d, L in ((1, D(0.5, 0, 1), 3.0), (-1, D(-0.5, 0, 1), 3.0), (1, D(1.0, 0, 0.55), 2.2), (-1, D(-1.0, 0, 0.55), 2.2)):
        crystal(m, random.Random(7), crown + D(0.55 * s, 0, 0) - UP * 0.3, d, 0.46, L, CRYS_W)
    return cy, rin


def velo(m, rnd, cy, rin):
    """El velo dorado que llena el arco: abanico más claro en el centro, por las dos caras."""
    pz, ch, r = PORTAL_Z, cy * 0.62, rin - 0.05
    outline = [(r, 0.8 + (cy - 0.8) * k / 10) for k in range(10)]
    outline += [(math.cos(math.pi * k / 16) * r, cy + math.sin(math.pi * k / 16) * r) for k in range(17)]
    outline += [(-r, cy - (cy - 0.8) * k / 10) for k in range(10)] + [(0, 0.8), (r, 0.8)]
    rings = [(0.0, VEIL[0]), (0.45, VEIL[0]), (0.78, VEIL[1]), (1.0, VEIL[2])]
    for zz, toward in ((-0.06, D(0, -1, 0)), (0.06, D(0, 1, 0))):
        for i in range(len(outline) - 1):
            (ax, ah), (bx, bh) = outline[i], outline[i + 1]
            for (f0, t0), (f1, t1) in zip(rings, rings[1:]):
                p = [S(ax * f0, pz + zz, ch + (ah - ch) * f0), S(bx * f0, pz + zz, ch + (bh - ch) * f0),
                     S(bx * f1, pz + zz, ch + (bh - ch) * f1), S(ax * f1, pz + zz, ch + (ah - ch) * f1)]
                if f0 == 0:
                    m.face([p[0], p[2], p[3]], t1 if i % 3 else VEIL[1], toward)
                else:
                    m.face(p, t1 if (i + int(f0 * 10)) % 4 else t0, toward)


def pedestal(m, rnd):
    """Pedestal del cofre: dos escalones con borde de oro. Arriba queda a 0,8 (ChestPedestalHeight)."""
    cx = CHEST_X + 0.35
    es.block(m, rnd, S(cx + 0.35, 0, 0.22), (2.45, 2.65, 0.22), STONE_D, cut=0.2, jitter=0)
    es.block(m, rnd, S(cx, 0, 0.6), (1.85, 2.0, 0.2), STONE, cut=0.2, jitter=0)
    for z in (-2.0, 2.0):
        es.brick(m, S(cx, z, 0.78), (1.85, 0.07, 0.03), GOLD)
    for x in (cx - 1.85, cx + 1.85):
        es.brick(m, S(x, 0, 0.78), (0.07, 2.0, 0.03), GOLD)


def adornos(m, rnd):
    """Braseros en pedestales al fondo, faroles de pie en el frente, lingotes y racimos al pie del arco."""
    for x, z in ((9.4, 9.2), (-9.4, 9.2)):
        light_at(brazier(m, rnd, S(x, z, LIFT), 1.05, pedestal=1.2), (255, 150, 60), 18, 1.5)
    for x, z in ((10.6, -10.6), (-10.8, -6.5)):
        foot = S(x, z, LIFT)
        arm = D(-0.9 if x > 0 else 0.9, 0, 0)
        es.block(m, rnd, foot + UP * 0.3, (0.6, 0.6, 0.3), STONE_D, cut=0.2, jitter=0)
        es.rod(m, foot + UP * 0.6, foot + UP * 4.6, 0.14, 0.12, IRON, sides=6)
        es.rod(m, foot + UP * 4.6, foot + UP * 4.6 + arm, 0.09, 0.09, IRON, sides=4, spin=0.785)
        lamp = foot + UP * 3.4 + arm
        chain(m, foot + UP * 4.55 + arm, lamp + UP * 1.1, 0.0)
        lantern(m, lamp, 0.95)
        light_at(lamp + flat(S(0, 0, 0) - lamp) * 0.9, (255, 190, 110), 16, 1.0)
    ingot_pile(m, rnd, S(-8.0, -4.6, LIFT), 0.6, 1.3, GOLD)
    ingot_pile(m, rnd, S(-7.3, 4.4, LIFT), 2.1, 1.2, SILV, count=3)
    for side in (-1, 1):
        cluster(m, rnd, S(side * 9.9, 5.0, LIFT), D(side * 0.5, 0.2, 1), rnd.uniform(3.0, 3.8), 5, CRYS, 0.45)


# ---------------------------------------------------------------- armado, oclusión y paleta
def jobs_list():
    jobs = [("Aur_Inicio", start_island), ("Aur_InicioMuro", en.start_wall)]
    jobs += [("Aur_P%d" % i, make_island(i)) for i in range(1, len(PLAT) + 1)]
    jobs += [("Aur_Meta", finish_mass), ("Aur_Cadenas", chains), ("Aur_Columnas", columns), ("Aur_Chimenea", chimney),
             ("Aur_PilaresLejanos", far_pillars), ("Aur_FondoTesoro", treasure), ("Aur_Entrada", start_gate), ("Aur_Carreta", cart)]
    sala = [("Balcon_Baranda", baranda), ("Balcon_Escalera", escalera), ("Balcon_Pedestal", pedestal), ("Balcon_Adornos", adornos)]
    return jobs, sala


PAL_N = 32                      # paleta final: 32 x 32 celdas de 8 px (256 x 256)
AO_LEVELS = (1.0, 0.8, 0.62, 0.46)


def bake(objs):
    """Oclusión ambiental por cara y variación de tono: reescribe las UV a la paleta final."""
    verts, polys, base = [], [], 0
    for ob in objs:
        me = ob.data
        verts += [v.co.copy() for v in me.vertices]
        polys += [[base + i for i in p.vertices] for p in me.polygons]
        base += len(me.vertices)
    tree = BVHTree.FromPolygons(verts, polys)
    rnd = random.Random(5)
    dirs = []
    for k in range(12):                                         # hemisferio repartido en espiral, pesado al coseno
        z = math.sqrt(1 - (k + 0.5) / 12)
        r = math.sqrt(1 - z * z)
        dirs.append(Vector((math.cos(k * 2.39996) * r, math.sin(k * 2.39996) * r, z)))
    cells, out = {}, []
    for ob in objs:
        me = ob.data
        uv = me.uv_layers[0].data
        for p in me.polygons:
            u0, v0 = uv[p.loop_start].uv
            idx = int((1 - v0) * 8) * 16 + int(u0 * 16)
            color, glow, rough = en.CELLS[idx]
            level, var = 0, 0
            if glow < 100:
                nrm = p.normal
                t = nrm.cross(Vector((0, 0, 1)) if abs(nrm.z) < 0.9 else Vector((1, 0, 0))).normalized()
                b = nrm.cross(t)
                o = p.center + nrm * 0.06
                hits = sum(1 for d in dirs if tree.ray_cast(o, t * d.x + b * d.y + nrm * d.z, 7.0)[0] is not None)
                level = min(3, int(hits / len(dirs) * 4.2))
                var = rnd.randrange(2)
            key = (idx, level, var)
            if key not in cells:
                cells[key] = len(cells)
                k = AO_LEVELS[level] * (1.0, 0.93)[var]
                out.append((tuple(min(255, round(c * k)) for c in color), glow, rough, METAL.get(idx, 0)))
            ci = cells[key]
            assert ci < PAL_N * PAL_N, ci
            for li in p.loop_indices:
                uv[li].uv = ((ci % PAL_N + 0.5) / PAL_N, 1 - (ci // PAL_N + 0.5) / PAL_N)
    return out


def image(name, cells, pick, folder, data):
    size = PAL_N * 8
    img = bpy.data.images.new(name, size, size, alpha=True)
    if data:
        img.colorspace_settings.name = 'Non-Color'
    px = []
    for y in range(size):
        for x in range(size):
            i = (PAL_N - 1 - y // 8) * PAL_N + x // 8
            c = pick(cells[i]) if i < len(cells) else (0, 0, 0)
            px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw, img.file_format = os.path.join(folder, name + ".png"), 'PNG'
    img.save()
    return img


def material(color, mask, rough, metal):
    mt = bpy.data.materials.new("Boveda_Mat")
    mt.use_nodes = True
    nt = mt.node_tree
    nt.nodes.clear()
    bsdf, out = nt.nodes.new('ShaderNodeBsdfPrincipled'), nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tex = {}
    for key, img in (("c", color), ("e", mask), ("r", rough), ("m", metal)):
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image, t.interpolation = img, 'Closest'
        tex[key] = t
    nt.links.new(tex["c"].outputs['Color'], bsdf.inputs['Base Color'])
    nt.links.new(tex["c"].outputs['Color'], bsdf.inputs['Emission Color'])
    mul = nt.nodes.new('ShaderNodeMath')
    mul.operation = 'MULTIPLY'
    mul.inputs[1].default_value = 3.0
    nt.links.new(tex["e"].outputs['Color'], mul.inputs[0])
    nt.links.new(mul.outputs[0], bsdf.inputs['Emission Strength'])
    nt.links.new(tex["r"].outputs['Color'], bsdf.inputs['Roughness'])
    nt.links.new(tex["m"].outputs['Color'], bsdf.inputs['Metallic'])
    return mt


def build(folder):
    made = []
    rnd = random.Random(SEED + 200)
    walls = [en.Mesh() for _ in range(10)]
    at, seg = en.build_walls(walls, rnd)
    verts, polys = [], []
    for wm in walls:
        wm.bm.normal_update()
        wm.bm.verts.index_update()
        off = len(verts)
        verts += [v.co.copy() for v in wm.bm.verts]
        polys += [[off + v.index for v in f.verts] for f in wm.bm.faces]
        for f in wm.bm.faces:                                  # el fondo de la pared queda oscuro: se ve en las juntas
            if f in wm.tone:
                wm.tone[f] = es.shade(vein_tone(f.calc_center_median()), f.normal)
    wall_tree = BVHTree.FromPolygons(verts, polys)
    wall_blocks(walls, at, seg, rnd)
    wall_extras(walls, seg, rnd)
    jobs, sala = jobs_list()
    for k, (name, fn) in enumerate(jobs + sala):
        m = en.Mesh()
        fn(m, random.Random(SEED + k))
        made.append((name, m))
    m_arco, m_velo = en.Mesh(), en.Mesh()
    cy, rin = arco(m_arco, random.Random(SEED + 500))
    velo(m_velo, random.Random(SEED + 501), cy, rin)
    made += [("Balcon_Arco", m_arco), ("Balcon_Velo", m_velo)]
    rep, vig, bra, techo = en.Mesh(), en.Mesh(), en.Mesh(), en.Mesh()
    build_supports(rep, vig, bra, wall_tree, random.Random(SEED + 400))
    ceiling_beams(techo, wall_tree, random.Random(SEED + 401))
    made += [("Aur_Repisas", rep), ("Aur_Vigas", vig), ("Aur_Braseros", bra), ("Aur_Techo", techo)]
    made += [("Aur_Pared_%02d" % (k + 1), m) for k, m in enumerate(walls)]
    vault = [en.Mesh() for _ in range(3)]
    en.ROCK, en.RIM = DEEP[0], DEEP[1]                 # la bóveda va oscura y fría: el portal no la quema de blanco
    en.dome(vault, random.Random(SEED + 300))
    en.ROCK, en.RIM = ROCK, RIM
    made += [("Aur_Boveda_%d" % (k + 1), m) for k, m in enumerate(vault)]
    # el portal (dorado, con sombra) y dos de relleno neutras y bajas, para que lo oscuro no quede negro
    LIGHTS.append((FX, FH + 7, FZ + PORTAL_Z - 2.5, (255, 204, 96), 26, 2.2, True))
    LIGHTS.append((-6, -4, 45, (200, 208, 224), 44, 0.5, False))
    LIGHTS.append((-6, 0, 110, (200, 208, 224), 44, 0.5, False))
    assert len(en.CELLS) <= 128, len(en.CELLS)
    objs = []
    for name, m in made:
        ob = bpy.data.objects.new(name, m.finish(name))
        bpy.context.scene.collection.objects.link(ob)
        objs.append(ob)
    cells = bake(objs)
    maps = (image("PaletaBoveda", cells, lambda c: c[0], folder, False), image("MascaraBoveda", cells, lambda c: (c[1],) * 3, folder, True),
            image("RugosidadBoveda", cells, lambda c: (c[2],) * 3, folder, True), image("MetalBoveda", cells, lambda c: (c[3],) * 3, folder, True))
    mt = material(*maps)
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
        size = bb[1] - bb[0]
        rel = mid - finish if name.startswith("Balcon") else mid
        spots[name] = {"centro": [round(-rel.x, 4), round(rel.z, 4), round(rel.y, 4)], "medida": [round(size.x, 3), round(size.z, 3), round(size.y, 3)]}
        if not name.startswith("Balcon"):
            reach = abs(spots[name]["centro"][0]) + spots[name]["medida"][0] / 2
            assert reach <= LIMIT + 0.01, (name, reach)
        print("BOV", name, "tris", tris, "medida", [round(v, 1) for v in spots[name]["medida"]], "centro", [round(v, 1) for v in spots[name]["centro"]])
    print("BOV total", total, "piezas", len(objs), "celdas", len(cells), "luces", len(LIGHTS))
    return objs, spots


def render(folder, obs):
    sc = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in engines else 'BLENDER_EEVEE_NEXT'
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    for attr, val in (("use_raytracing", True), ("use_shadows", True), ("shadow_ray_count", 2), ("shadow_step_count", 8),
                      ("volumetric_tile_size", '4'), ("volumetric_start", 1.0), ("volumetric_end", 260.0), ("use_volumetric_shadows", True),
                      ("taa_render_samples", 64), ("shadow_pool_size", "512"), ("fast_gi_method", 'GLOBAL_ILLUMINATION'), ("horizon_quality", 0.6)):
        try:
            setattr(sc.eevee, attr, val)
        except Exception as e:
            print("EEVEE sin", attr, e)
    try:
        sc.view_settings.view_transform = 'AgX'
        for look in ('AgX - Medium High Contrast', 'Medium High Contrast'):
            try:
                sc.view_settings.look = look
                break
            except Exception:
                pass
    except Exception as e:
        print("sin AgX", e)
    world = bpy.data.worlds.new("Mina")
    world.use_nodes = True
    nodes = world.node_tree.nodes
    bg = next((n for n in nodes if n.type == "BACKGROUND"), None)
    if bg is None:
        bg = nodes.new("ShaderNodeBackground")
        out = next((n for n in nodes if n.type == "OUTPUT_WORLD"), None) or nodes.new("ShaderNodeOutputWorld")
        world.node_tree.links.new(bg.outputs[0], out.inputs[0])
    bg.inputs[0].default_value = (0.55, 0.57, 0.62, 1)          # ambiente neutro y bajo: no tiñe de marrón
    bg.inputs[1].default_value = 0.3
    sc.world = world

    def volume(name, lo, hi, color, density):
        bpy.ops.mesh.primitive_cube_add(size=1)
        ob = bpy.context.active_object
        ob.name = name
        ob.scale = (X1 - X0 + 8, Z1 - Z0 + 8, hi - lo)
        ob.location = P(CX, CZ, (lo + hi) / 2)
        vm = bpy.data.materials.new(name)
        vm.use_nodes = True
        vn = vm.node_tree.nodes
        for n in list(vn):
            if n.type != "OUTPUT_MATERIAL":
                vn.remove(n)
        vol = vn.new("ShaderNodeVolumePrincipled")
        vol.inputs["Color"].default_value = color
        vol.inputs["Density"].default_value = density
        vm.node_tree.links.new(vol.outputs[0], next(n for n in vn if n.type == "OUTPUT_MATERIAL").inputs["Volume"])
        ob.data.materials.append(vm)

    volume("NieblaHonda", FLOOR, -46, (0.95, 0.78, 0.48, 1), 0.06)            # polvo dorado abajo, como la niebla del juego
    volume("NieblaMedia", -46, -28, (0.95, 0.82, 0.58, 1), 0.02)
    volume("Aire", -28, 40, (0.8, 0.8, 0.82, 1), 0.0012)                     # aire apenas neutro: separa el fondo
    for x, h, z, col, rng, br, shadow in LIGHTS:
        ld = bpy.data.lights.new("L", 'POINT')
        ld.color = [c / 255 for c in col]
        ld.energy = br * rng * rng * 7
        ld.use_custom_distance = True
        ld.cutoff_distance = rng * 1.4
        ld.shadow_soft_size = 0.35
        ld.use_shadow = True
        lo = bpy.data.objects.new("L", ld)
        lo.location = P(x, z, h)
        sc.collection.objects.link(lo)
    cam = bpy.data.cameras.new("Cam")
    cam.lens = 22
    co = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    views = {"inicio": (G(5, -6, -10), G(-12, -14, 62)),
             "medio": (G(-6, -1, 46), G(-2, -6, 108)),
             "balcon": (G(-17, 9, 110), G(FX, FH + 8, FZ + 4)),
             "general": (G(-8, 14, 24), G(-6, -6, 120))}
    only = os.environ.get("BOV_VISTAS")
    for name, (eye, target) in views.items():
        if only and name not in only.split(","):
            continue
        co.location = eye
        co.rotation_euler = (target - eye).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(folder, "Boveda_previa_%s.png" % name)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    for _ob in list(bpy.data.objects):
        bpy.data.objects.remove(_ob)
    _obs, _spots = build(_args[0])
    if "export" in _args:
        with open(os.path.join(_args[0], "Boveda_Lugares.json"), "w") as f:
            stops = [("Aur_Inicio", START, 24.0)] + [("Aur_P%d" % (i + 1), p[:3], p[3]) for i, p in enumerate(PLAT)] + [("Aur_Meta", FINISH, 24.0)]
            json.dump({"piezas": _spots, "cajas": {n: [*p, s] for n, p, s in stops},
                       "luces": [[x, h, z, list(c), r, b, s] for x, h, z, c, r, b, s in LIGHTS]}, f, indent=1)
    if "render" in _args:
        render(_args[0], _obs)
    if "export" in _args:
        for ob in _obs:
            ob.location = (0, 0, 0)
        bpy.ops.object.select_all(action='DESELECT')
        for ob in _obs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = _obs[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(_args[0], "Boveda_Kit.fbx"), use_selection=True, object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL',
                                 bake_space_transform=True, axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE', mesh_smooth_type='FACE',
                                 add_leaf_bones=False)
        print("FBX", len(_obs))
