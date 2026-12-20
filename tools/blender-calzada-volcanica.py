"""Calzada Volcánica: la sala del parkour del Pozo 4, low poly "premium" (ver "Diseño técnico - Calzada Volcánica del Pozo 4").

Correr sobre una COPIA de modelos.blend (usa blender-boveda-aurea.py, que a su vez usa la Geoda Encantada y las estatuas):
    blender -b copia.blend -P tools/blender-calzada-volcanica.py -- <carpeta de salida> [export] [render]
Escribe PaletaCalzada.png, MascaraCalzada.png (brillo), RugosidadCalzada.png y MetalCalzada.png; con "export", también
Calzada_Kit.fbx y Calzada_Lugares.json; con "render", cuatro vistas Calzada_previa_*.png con las luces del kit.

Qué hay:
- Columnas de basalto facetadas que bajan hasta la lava, en tres tramos: basalto liso (1-5), obsidiana con vetas y gemas
  moradas incrustadas (7-10) y magma con juntas de lava entre tambores (12-14). La tapa cubre toda la caja del juego.
- Dos balsas (6 y 11): losas bajas con un borde de lava donde tocan el lago; en el juego van pegadas a su caja.
- Lago: placas de corteza oscura con lava brillante en las juntas (Cal_Lago, Cal_LagoB). La lava del juego queda debajo.
- Paredes de bloques grandes de basalto con lava en las juntas (no rayos sueltos), repisas con marcos de madera y
  braseros de hierro colgados, y grupos de columnas hexagonales al pie de las paredes.
- Balcón de basalto labrado con baranda, escalera y un arco de piedra con juntas de lava y lava adentro (Balcon_Lava,
  que el juego enciende al abrir el portal); dos cascadas de lava en la pared del fondo.
Sin cristales sueltos ni Neon: el brillo sale de la máscara. Lo que se pisa sigue siendo la caja del juego.
"""
import bpy, importlib.util, json, math, os, random, re, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("boveda", os.path.join(HERE, "blender-boveda-aurea.py"))
bov = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bov)
en, es = bov.en, bov.es
P, D, UP, V2, tri = en.P, en.D, en.UP, en.V2, en.tri
G, flat, loft, strip = bov.G, bov.flat, bov.loft, bov.strip
SEED = 94
LIFT = en.LIFT


# ---------------------------------------------------------------- recorrido del Pozo 4 (se lee del juego)
def course():
    text = open(os.path.join(HERE, "..", "src", "shared", "ParkourCourses.luau"), encoding="utf-8").read()
    text = text[text.index("[4] = {"):text.index("[5] = {")]
    num = r"(-?[\d.]+)"
    fin = re.search(r"finish = \{ x = %s, y = %s, z = %s" % (num, num, num), text)
    pts = re.findall(r'\{ x = %s, y = %s, z = %s, size = %s, kind = "(\w+)", ax = %s, az = %s' % (num, num, num, num, num, num), text)
    roof = re.search(r"roof = %s" % num, text)
    kill = re.search(r"killDepth = %s" % num, text)
    plat = [(float(x), float(y), float(z), float(s), k, float(ax), float(az)) for x, y, z, s, k, ax, az in pts]
    return plat, tuple(map(float, fin.groups())), float(roof.group(1)), float(kill.group(1))


PLAT7, FINISH, ROOF, KILL = course()
PLAT = [p[:4] for p in PLAT7]
assert len(PLAT) == 14, len(PLAT)
RAFTS = {i for i, p in enumerate(PLAT7, 1) if p[4] == "Moving"}
assert RAFTS == {6, 11}, RAFTS
START = (0.0, -16.0, 0.0)
LAVA_Y = -22.0                                 # Config.ParkourCalzada.LavaY
FLOOR = -16 - KILL - 4 - 6                    # suelo de ParkourService: línea de caída, 4 y ExtraDepth
MARGIN, LIMIT, WALL = 24, 61, 2               # Config.ParkourCalzada.Margin, HalfWidthX + 16, grosor de ParkourService
_xs = [(-12, 12), (FINISH[0] - 12, FINISH[0] + 12)] + [(p[0] - p[3] / 2 - abs(p[5]), p[0] + p[3] / 2 + abs(p[5])) for p in PLAT7]
_zs = [(-12, 12), (FINISH[2] - 12, FINISH[2] + 12)] + [(p[2] - p[3] / 2 - abs(p[6]), p[2] + p[3] / 2 + abs(p[6])) for p in PLAT7]
X0, X1 = max(min(a for a, _ in _xs) - MARGIN, -LIMIT) + WALL, min(max(b for _, b in _xs) + MARGIN, LIMIT) - WALL
Z0, Z1 = min(a for a, _ in _zs) - MARGIN + WALL, max(b for _, b in _zs) + MARGIN - WALL
ROUTE = [START] + [p[:3] for p in PLAT] + [FINISH]
HALVES = [12.0] + [p[3] / 2 for p in PLAT] + [12.0]
FX, FH, FZ = FINISH
CX, CZ = (X0 + X1) / 2, (Z0 + Z1) / 2
_course = dict(PLAT=PLAT, FINISH=FINISH, ROOF=ROOF, X0=X0, X1=X1, Z0=Z0, Z1=Z1, ROUTE=ROUTE, HALVES=HALVES, BRIDGE=[], FX=FX, FH=FH,
               FZ=FZ, PERIM=2 * ((X1 - X0) + (Z1 - Z0)), FLOOR=FLOOR, CX=CX, CZ=CZ, START=START)
for _k, _v in _course.items():
    setattr(en, _k, _v)
    setattr(bov, _k, _v)
en.WALL_ROWS = [FLOOR - 2, -26, -18, -10, -2, 7, 16, 25, 36]
PORTAL_Z, CHEST_X = en.PORTAL_Z, en.CHEST_X
route_gap = en.route_gap
S = en.S

# ---------------------------------------------------------------- paleta: basalto neutro, lava, obsidiana, madera y hierro
en.CELLS.clear()
bov.METAL.clear()
mat = bov.mat
PLATE = mat((128, 126, 128), (108, 106, 109), (88, 87, 90), rough=225)          # cara de arriba de columnas y repisas
RIM = mat((104, 102, 105), (84, 83, 86), (66, 65, 69), rough=230)               # cantos
ROCK = mat((86, 84, 88), (68, 67, 71), (52, 51, 56), rough=235)                  # basalto
DEEP = [mat((58, 56, 60), (46, 44, 48), (34, 33, 37), rough=240), mat((42, 40, 44), (32, 31, 35), (24, 23, 27), rough=242),
        mat((30, 28, 32), (22, 21, 25), (16, 15, 18), rough=245)]
SEAM = mat((30, 26, 26), (22, 19, 19), (16, 13, 13), rough=245)                  # fondo de las juntas sin lava
CRUST = mat((70, 58, 54), (54, 44, 42), (40, 32, 31), rough=240)                 # corteza del lago
LAVA = mat((255, 112, 28), (232, 72, 16), (196, 46, 12), glow=140, rough=60)   # lava viva
LAVA_D = mat((190, 54, 16), (150, 36, 12), (108, 24, 10), glow=80, rough=80)   # lava que se enfría
OBS = mat((54, 44, 70), (36, 28, 50), (22, 16, 32), rough=45)                    # obsidiana: negra, lisa
OBS_V = mat((150, 90, 220), (112, 60, 178), (78, 40, 130), glow=90, rough=40)   # vetas moradas
GEM = mat((218, 170, 255), (172, 108, 246), (120, 64, 196), glow=170, rough=30)  # gemas incrustadas
RAFT = mat((150, 104, 88), (122, 82, 68), (94, 62, 52), rough=230)                # roca rojiza de las balsas
RAFT_D = mat((120, 80, 66), (96, 62, 50), (72, 46, 38), rough=232)
WOOD = mat((128, 88, 58), (102, 68, 44), (78, 50, 32), rough=235)
WOOD_D = mat((90, 60, 40), (70, 46, 30), (52, 34, 22), rough=240)
IRON = mat((90, 88, 92), (66, 64, 68), (46, 44, 48), rough=150, metal=160)
BRONZE = mat((176, 108, 64), (140, 82, 46), (100, 58, 32), rough=120, metal=170)
STONE = mat((122, 118, 118), (100, 96, 97), (80, 77, 79), rough=220)            # basalto labrado del balcón
STONE_D = mat((92, 88, 90), (74, 71, 73), (58, 55, 58), rough=228)
COAL = mat((64, 36, 26), (44, 24, 18), (28, 16, 12), glow=60, rough=240)
FIRE = mat((255, 210, 110), (255, 150, 50), (240, 90, 24), glow=230, rough=40)
for _k, _v in dict(PLATE=PLATE, RIM=RIM, ROCK=ROCK, DEEP=DEEP, SEAM=SEAM, WOOD=WOOD, WOOD_D=WOOD_D, BRASS=IRON, IRON=IRON, BRONZE=BRONZE,
                   STONE=STONE, STONE_D=STONE_D, COAL=COAL, FIRE=FIRE, GLASS=FIRE, VEIL=LAVA, GOLD=IRON, GOLD_L=LAVA).items():
    setattr(bov, _k, _v)
for _k, _v in dict(PLATE=PLATE, RIM=RIM, ROCK=ROCK, DEEP=DEEP, AME=ROCK, AME_D=RIM, AME_L=RIM, TURQ=RIM, TIP=ROCK[1], TIP_T=RIM[1],
                   GOLD=IRON, TEMPLE=STONE, TEMPLE_D=STONE_D).items():
    setattr(en, _k, _v)                      # la bóveda: estalactitas de basalto, nada de cristales


def light_at(p, color, rng, br):
    bov.light_at(p, color, rng, br, False)


# ---------------------------------------------------------------- columnas y balsas
STOPS = {}


def tier_of(i):
    return "balsa" if i in RAFTS else "basalto" if i <= 5 else "obsidiana" if i <= 10 else "magma"


def hex_prism(m, rnd, x, z, r, top, bottom, spin, tones, joints=False, cap=True):
    """Prisma hexagonal de basalto, partido en tambores. `joints`: lava entre tambores (magma)."""
    ring = lambda h, k: [P(x + math.cos(spin + s * math.tau / 6) * r * k, z + math.sin(spin + s * math.tau / 6) * r * k, h) for s in range(6)]
    rings, trios, h = [ring(top, 0.88), ring(top - 0.22, 1.0)], [RIM], top - 0.22
    while h > bottom + 0.4:
        low = max(h - rnd.uniform(2.4, 4.0), bottom)
        if joints and low > LAVA_Y + 1.0:
            rings += [ring(low + 0.16, 1.0), ring(low + 0.05, 0.86), ring(low - 0.05, 0.86), ring(low - 0.16, 1.0)]
            trios += [tones, LAVA, LAVA, LAVA]
        else:
            rings.append(ring(low, rnd.uniform(0.99, 1.04)))
            trios.append(tones if low > LAVA_Y + 3 else DEEP[0])
        h = low
    loft(m, rings, trios, rnd)
    if cap:
        c = P(x, z, top + 0.04)
        for s in range(6):
            tri(m, [c, rings[0][s], rings[0][(s + 1) % 6]], PLATE if s % 2 else RIM, UP)
    loft(m, [ring(LAVA_Y + 0.3, 1.04), ring(LAVA_Y - 0.1, 1.28)], [LAVA_D], rnd)
    return ring


def column(m, rnd, cx, cz, top, half, tier, bottom=LAVA_Y - 2.5):
    """Columna de basalto: tapa biselada que cubre toda la caja (con un hexágono tallado) y, debajo, un haz de prismas
    hexagonales hasta la lava: uno al centro y cuatro alrededor, ninguno fuera de la huella de la tapa."""
    poly = en.outline(rnd, half)
    n, t = len(poly), top + LIFT
    c = P(cx, cz, t)
    ring = lambda h, k: [P(cx + p.x * k, cz + p.y * k, h) for p in poly]
    topr = ring(t, 0.95)
    for i in range(n):
        tri(m, [c, topr[i], topr[(i + 1) % n]], PLATE if i % 2 else RIM, UP)
    line = OBS_V if tier == "obsidiana" else LAVA if tier == "magma" else SEAM
    hexr, rot = half * 0.42, rnd.uniform(0, 1)
    for k in range(6):
        a0, a1 = rot + k * math.tau / 6, rot + (k + 1) * math.tau / 6
        p0 = P(cx + math.cos(a0) * hexr, cz + math.sin(a0) * hexr, t + 0.012)
        p1 = P(cx + math.cos(a1) * hexr, cz + math.sin(a1) * hexr, t + 0.012)
        strip(m, p0, p1, 0.14, line, UP, 0.02)
        out = flat(p0 - c)
        tip = c + out * half * 0.88
        tip.z = t + 0.012
        strip(m, p0, tip, 0.12, line, UP, 0.02)
    edge = ring(t - 0.32, 1.0)
    low = ring(t - 1.05, 0.97)
    loft(m, [topr, edge, low], [RIM, ROCK], rnd)
    for i in range(n):
        tri(m, [low[i], low[(i + 1) % n], P(cx, cz, t - 1.6)], DEEP[0], -UP)
    tones = OBS if tier == "obsidiana" else ROCK
    spin = rnd.uniform(0, 1)
    under = t - 0.9
    prisms = [(cx, cz, half * 0.6, under)]
    for k in range(4):
        a = spin + k * math.tau / 4 + math.pi / 4
        prisms.append((cx + math.cos(a) * half * 0.48, cz + math.sin(a) * half * 0.48, half * 0.46, under - rnd.uniform(0.0, 0.5)))
    rings = [(x, z, r, hex_prism(m, rnd, x, z, r, tk, bottom, rnd.uniform(0, 1), tones, tier == "magma", cap=False)) for x, z, r, tk in prisms]
    if tier == "obsidiana":
        for k in range(rnd.choice((3, 4))):                         # gemas moradas incrustadas en los prismas de afuera
            x, z, r, rg = rings[1 + k % 4]
            s = rnd.randrange(6)
            hh = rnd.uniform(LAVA_Y + 2.5, t - 2.2)
            a, b = rg(hh, 1.0)[s], rg(hh, 1.0)[(s + 1) % 6]
            mid = (a + b) / 2
            out = flat(mid - P(x, z, hh))
            es.gem(m, mid + out * 0.08, (0.42, 0.42, 0.65), GEM, GEM[0])
            strip(m, mid + out * 0.03 - UP * 1.6, mid + out * 0.03 + UP * rnd.uniform(1.0, 1.8), 0.2, OBS_V, out, 0.05)
    if tier == "magma":
        for k in rnd.sample(range(1, 5), 2):                         # lava que baja por una arista hasta el lago
            x, z, r, rg = rings[k]
            a = rg(t - 1.2, 1.0)[rnd.randrange(6)]
            out = flat(a - P(x, z, a.z))
            strip(m, a + out * 0.04, Vector((a.x, a.y, LAVA_Y + 0.3)) + out * 0.04, 0.3, LAVA, out, 0.05)
    return {"c": c, "edge": edge, "n": n}


def raft(m, rnd, cx, cz, top, half):
    """Balsa: losa de roca rojiza (no basalto) ceñida por un zuncho de hierro con remaches, sobre un borde ancho de
    lava. Se distingue de las columnas a primera vista: las que se mueven son estas."""
    poly = en.outline(rnd, half)
    n, t = len(poly), top + LIFT
    c = P(cx, cz, t)
    ring = lambda h, k: [P(cx + p.x * k, cz + p.y * k, h) for p in poly]
    topr = ring(t, 0.94)
    for i in range(n):
        tri(m, [c, topr[i], topr[(i + 1) % n]], RAFT if i % 2 else RAFT_D, UP)
    for k in range(2):                                            # dos tablones de hierro cruzando la losa
        a = rnd.uniform(0, 1) + k * math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        strip(m, P(cx, cz, t + 0.015) - d * half * 0.86, P(cx, cz, t + 0.015) + d * half * 0.86, 0.32, IRON, UP, 0.03)
    loft(m, [topr, ring(t - 0.25, 1.0), ring(t - 0.35, 1.05), ring(t - 0.95, 1.05), ring(t - 1.05, 1.0), ring(LAVA_Y + 0.2, 0.98),
             ring(LAVA_Y - 0.35, 0.86)], [RAFT_D, IRON, IRON, IRON, ROCK, DEEP[0]], rnd)
    for i in range(n):                                            # remaches del zuncho
        p = ring(t - 0.65, 1.07)[i]
        es.gem(m, p, (0.14, 0.14, 0.14), IRON)
    loft(m, [ring(LAVA_Y + 0.3, 1.02), ring(LAVA_Y + 0.05, 1.3), ring(LAVA_Y - 0.05, 1.55)], [LAVA, LAVA_D], rnd)
    bottom = ring(LAVA_Y - 0.35, 0.86)
    for i in range(n):
        tri(m, [bottom[i], bottom[(i + 1) % n], P(cx, cz, LAVA_Y - 0.6)], DEEP[1], -UP)


def make_stop(i):
    x, y, z, s = PLAT[i - 1]

    def make(m, rnd):
        if i in RAFTS:
            raft(m, rnd, x, z, y, s / 2)
        else:
            STOPS[i] = column(m, rnd, x, z, y, s / 2, tier_of(i))
    return make


# ---------------------------------------------------------------- inicio: repisa, muro y marco de madera
def start_ledge(m, rnd):
    STOPS[0] = column(m, rnd, 0, 0, START[1], 12, "basalto")


def start_wall(m, rnd):
    """Muro de basalto detrás del inicio (la caja de la barrera del juego va delante)."""
    xs = [-15 + 30 * k / 6 for k in range(7)]
    hs = [LAVA_Y - 3, -19, -13, -7, 0.5]
    g = {}
    for i, x in enumerate(xs):
        for j, h in enumerate(hs):
            back = 0 if j in (1, 2) else rnd.uniform(0, 2.0)
            g[i, j] = P(x + (rnd.uniform(-1, 1) if 0 < i < 6 else 0), -12.6 - back, h + (rnd.uniform(-1, 1) if 0 < j < len(hs) - 1 else 0))
    for i in range(6):
        for j in range(len(hs) - 1):
            a, b, c, d = g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]
            lvl = ROCK if (i + j) % 3 else RIM
            for q in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
                tri(m, list(q), lvl, Vector((0, 1, 0)))


def wall_brazier(m, rnd, mount, out, s=1.0):
    """Brasero de hierro colgado de un brazo: aro, canasta de barras, brasas y llamas. Devuelve dónde va la luz."""
    out = flat(out)
    side = out.cross(UP).normalized()
    es.block(m, rnd, mount, (0.3, 0.3, 0.45), IRON, rot=(0, 0, math.atan2(out.y, out.x)), cut=0.3, jitter=0)
    tip = mount + out * 1.6 * s
    es.rod(m, mount, tip, 0.1 * s, 0.09 * s, IRON, sides=4, spin=0.785)
    es.rod(m, mount - UP * 1.0 * s, tip - UP * 0.15, 0.07 * s, 0.07 * s, IRON, sides=4, spin=0.785)
    c = tip + out * 0.55 * s - UP * 0.3 * s
    bowl = lambda h, r: [c + Vector((math.cos(k * math.tau / 8) * r, math.sin(k * math.tau / 8) * r, h)) for k in range(8)]
    es.loft(m, [bowl(-0.55 * s, 0.25 * s), bowl(-0.2 * s, 0.55 * s), bowl(0.1 * s, 0.7 * s), bowl(0.18 * s, 0.62 * s)], [IRON, IRON, IRON], cap=(True, False))
    es.boulder(m, rnd, c + UP * 0.12 * s, (0.55 * s, 0.55 * s, 0.16 * s), COAL, 11, 0.2)
    for k in range(6):
        a = k * math.tau / 6 + rnd.uniform(-0.3, 0.3)
        r = 0.0 if k == 0 else rnd.uniform(0.15, 0.38) * s
        foot = c + Vector((math.cos(a) * r, math.sin(a) * r, 0.18 * s))
        es.crystal(m, foot, Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 1)), (0.26 if k == 0 else 0.16) * s, (1.4 if k == 0 else rnd.uniform(0.6, 1.0)) * s,
                   FIRE, FIRE[0], sides=5, spin=rnd.uniform(0, 1))
    return c + UP * 2.4 * s


def wood_frame(m, rnd, foot, n, width, height, brazier_side=0):
    """Marco de madera contra la pared: dos postes gruesos con zapata de piedra, dintel, tornapuntas y herrajes.
    Devuelve los braseros colgados (lugar de la luz)."""
    t = n.cross(UP).normalized()
    turn = (0, 0, math.atan2(n.y, n.x))
    tops = []
    for s in (-1, 1):
        b = foot + t * s * width / 2
        es.block(m, rnd, b + UP * 0.5, (1.05, 1.05, 0.5), STONE_D, rot=turn, cut=0.2, jitter=0.03)
        es.block(m, rnd, b + UP * (1.0 + height / 2), (0.62, 0.62, height / 2), WOOD, rot=turn, cut=0.12, jitter=0.02)
        for f in (0.2, 0.75):
            es.block(m, rnd, b + UP * (1.0 + height * f), (0.68, 0.68, 0.16), IRON, rot=turn, cut=0.3, jitter=0)
        tops.append(b + UP * (1.0 + height))
    a, b = tops[0] - t * 1.4 + UP * 0.55, tops[1] + t * 1.4 + UP * 0.55
    es.rod(m, a, b, 0.72, 0.72, WOOD_D, sides=4, spin=0.785)
    for f in (0.12, 0.88):
        es.rod(m, a.lerp(b, f) - (b - a).normalized() * 0.2, a.lerp(b, f) + (b - a).normalized() * 0.2, 0.8, 0.8, IRON, sides=4, spin=0.785)
    for s, top in zip((-1, 1), tops):
        es.rod(m, top - UP * 2.6, top + UP * 0.1 - t * s * 2.4, 0.36, 0.36, WOOD, sides=4, spin=0.785)     # tornapunta
    fires = []
    for s, top in zip((-1, 1), tops):
        if brazier_side in (0, s):
            fires.append(wall_brazier(m, rnd, top - UP * height * 0.32 + n * 0.62, n, 1.05))
    return fires


def start_gate(m, rnd):
    foot = G(0, START[1] + LIFT, -10.6)
    for f in wood_frame(m, rnd, foot, D(0, 1, 0), 24.0, 11.5):
        light_at(f + D(0, 0.6, 0), (255, 170, 110), 16, 1.0)


# ---------------------------------------------------------------- paredes: bloques de basalto con lava en las juntas
WALLS = {"cells": []}


def wall_blocks(parts, at, seg, rnd):
    per = en.PERIM
    du, rows = 6.8, [LAVA_Y - 4, -18.5, -13, -7.5, -2, 3.5, 9, 14.5, 20, 25.5, 31]
    cols = int(per / du)
    us = [per * i / cols for i in range(cols)]
    grid = {}
    for i in range(cols):
        for j, h in enumerate(rows):
            inner = 0 < j < len(rows) - 1
            grid[i, j] = (us[i] + rnd.uniform(-2.2, 2.2), h + (rnd.uniform(-1.4, 1.4) if inner else 0))
    for j in range(len(rows)):
        grid[cols, j] = (grid[0, j][0] + per, grid[0, j][1])
    cells = []
    for j in range(len(rows) - 1):
        i = 0
        while i < cols:
            span = 2 if rnd.random() < 0.35 and i < cols - 1 else 1
            cells.append([grid[i + k, j] for k in range(span + 1)] + [grid[i + k, j + 1] for k in range(span, -1, -1)])
            i += span
    for poly in cells:
        cu = sum(u for u, _ in poly) / len(poly)
        ch = sum(h for _, h in poly) / len(poly)
        rounder = []
        for k, (u, h) in enumerate(poly):
            u2, h2 = poly[(k + 1) % len(poly)]
            mu, mh = (u + u2) / 2, (h + h2) / 2
            pull = rnd.uniform(0.0, 0.14)
            rounder += [(u, h), (mu + (cu - mu) * pull, mh + (ch - mh) * pull)]
        poly = rounder
        bulge = rnd.uniform(1.0, 2.2)
        m = parts[seg(cu % per)]

        def lay(k_in, depth):
            out = []
            for u, h in poly:
                p, nn = at((cu + (u - cu) * k_in) % per, ch + (h - ch) * k_in)
                out.append(p + nn * depth)
            return out

        r0, r1, r2 = lay(0.9, -0.9), lay(0.9, bulge * 0.5), lay(0.7, bulge * 0.92)
        ap, an = at((cu + rnd.uniform(-0.6, 0.6)) % per, ch + rnd.uniform(-0.5, 0.5))
        apex = ap + an * (bulge * 1.15 + rnd.uniform(0, 0.25))
        tone = ROCK if rnd.random() < 0.72 else RIM
        loft(m, [r0, r1, r2], [tone, tone], rnd)
        mid = sum(r2, Vector()) / len(r2)
        for s in range(len(r2)):
            a, b = r2[s], r2[(s + 1) % len(r2)]
            tri(m, [a, b, apex], tone, an + ((a + b) / 2 - mid) * 0.3)
        WALLS["cells"].append((cu % per, ch, apex, an))


def seam_tone(c):
    """Fondo de la pared detrás de los bloques: lava en bandas que siguen las juntas, más abajo más viva."""
    if c.z < LAVA_Y - 3 or c.z > -16:
        return SEAM
    v = math.sin(c.x * 0.08 + c.z * 0.13 + c.y * 0.05) + 0.7 * math.sin(c.y * 0.07 - c.z * 0.11 + 1.3)
    if abs(v) < 0.26 - 0.008 * max(c.z - LAVA_Y, 0):
        return LAVA if c.z < -19 else LAVA_D
    return SEAM


# ---------------------------------------------------------------- repisas con marcos y braseros
def wall_hit(tree, x, y, z, side):
    d = D(side, 0, 0)
    hit = tree.ray_cast(G(x, y, z), d, 200)
    assert hit[0] is not None, (x, y, z, side)
    return hit[0], flat(-d)


def ledge(m, rnd, w, n, h_top, width, depth):
    """Repisa de basalto pegada a la pared, con panza que baja hacia la lava."""
    t = n.cross(UP).normalized()
    N = 11
    top = []
    for k in range(N):
        th = math.pi * k / (N - 1)
        r = 1 + rnd.uniform(-0.05, 0.07)
        p = w - n * 1.8 + t * (math.cos(th) * width * 0.5 * r) + n * (math.sin(th) * depth * r + 1.8 * math.sin(th) ** 0.3)
        p.z = h_top
        top.append(p)
    c = sum(top, Vector()) / N
    for k in range(N):
        tri(m, [c, top[k], top[(k + 1) % N]], PLATE, UP)
    bevel = [c + (p - c) * 1.05 - UP * 0.35 for p in top]
    side = [c + (p - c) * 1.08 - UP * (1.6 + rnd.uniform(-0.25, 0.25)) for p in top]
    low = [w - n * 1.2 + (p - w) * 0.6 + UP * (LAVA_Y - 1.5 - w.z) for p in top]
    loft(m, [top, bevel, side, low], [RIM, RIM, ROCK], rnd)
    return c, t


LEDGES = [(-1, 14, -9), (-1, 58, -6), (-1, 100, -4), (-1, 140, -2), (1, 34, -8), (1, 76, -5), (1, 118, -3), (1, 158, -1)]


def build_ledges(rep, fra, tree, rnd):
    for k, (side, z, h) in enumerate(LEDGES):
        w, n = wall_hit(tree, CX, h, z, side)
        c, t = ledge(rep, rnd, w, n, h, rnd.uniform(10, 12), rnd.uniform(5.5, 6.5))
        foot = w + n * 1.6
        foot.z = h
        fires = wood_frame(fra, rnd, foot, n, rnd.uniform(7.5, 8.5), rnd.uniform(9, 10.5), brazier_side=1 if k % 2 else -1)
        light_at(fires[0] + n * 0.4, (255, 170, 110), 16, 1.0)
        spot = w + n * 4.0 - t * 2.6
        spot.z = h
        es.boulder(rep, rnd, spot + UP * 0.6, (1.3, 1.1, 0.9), OBS, 11, 0.18)          # trozo de obsidiana con gemas
        for g in range(2):
            es.gem(rep, spot + UP * (0.9 + g * 0.35) + t * (g - 0.5) * 0.9 + n * 0.5, (0.35, 0.35, 0.55), GEM, GEM[0])


# ---------------------------------------------------------------- columnas hexagonales al pie de las paredes
def hex_column(m, rnd, x, z, top, r):
    spin = rnd.uniform(0, 1)
    ring = lambda h, k: [P(x + math.cos(spin + s * math.tau / 6) * r * k, z + math.sin(spin + s * math.tau / 6) * r * k, h) for s in range(6)]
    rings, trios, h = [ring(top, 0.9), ring(top - 0.3, 1.0)], [RIM], top - 0.3
    while h > LAVA_Y - 1.5:
        h = max(h - rnd.uniform(3, 5), LAVA_Y - 1.5)
        rings.append(ring(h, rnd.uniform(1.0, 1.05)))
        trios.append(ROCK if h > LAVA_Y + 4 else DEEP[0])
    loft(m, rings, trios, rnd)
    c = P(x, z, top + 0.05)
    for s in range(6):
        tri(m, [c, rings[0][s], rings[0][(s + 1) % 6]], PLATE if s % 2 else RIM, UP)
    loft(m, [ring(LAVA_Y + 0.3, 1.04), ring(LAVA_Y - 0.1, 1.3)], [LAVA_D], rnd)


def far_columns(m, rnd, tree):
    """Grupos de columnas de distintas alturas: junto a las paredes y a los lados del balcón. Ninguna cerca de lo que
    se pisa (no parecen plataformas)."""
    groups = []
    for k in range(18):
        side = -1 if k % 2 == 0 else 1
        z = Z0 + 8 + (Z1 - Z0 - 16) * (k // 2) / 8 + rnd.uniform(-4, 4)
        w, n = wall_hit(tree, CX, -12, z, side)
        groups.append((-w.x + (-n.x) * 3.5, w.y + n.y * 3.5, 5 if abs(z - FZ) < 20 else 4))
    placed = 0
    for gx, gz, count in groups:
        for _ in range(count):
            r = rnd.uniform(1.6, 3.0)
            x, z = gx + rnd.uniform(-5, 5), gz + rnd.uniform(-6, 6)
            if not (X0 + r < x < X1 - r) or route_gap(x, z) < r + 7:
                continue
            top = rnd.uniform(-19, -4) if route_gap(x, z) < 14 else rnd.uniform(-16, 8)
            hex_column(m, rnd, x, z, top, r)
            placed += 1
    return placed


# ---------------------------------------------------------------- lago de lava en placas
def lake(parts, rnd):
    """Placas hexagonales de corteza con lava en las juntas; ninguna bajo una columna, la meta o el vaivén de una balsa."""
    R, gap = 3.1, 0.34
    keep = [(0, 0, 13.5), (FX, FZ, 13.5)]
    for i, (x, y, z, s) in enumerate(PLAT, 1):
        ax = abs(PLAT7[i - 1][5])
        keep.append((x, z, s * 0.75 + 1.2 + ax))
    grout_h, top_h = LAVA_Y + 0.12, LAVA_Y + 0.42
    zs = [Z0 - 2 + k * 6.0 for k in range(int((Z1 - Z0 + 4) / 6.0) + 1)]
    xs = [X0 - 2 + k * 6.0 for k in range(int((X1 - X0 + 4) / 6.0) + 1)]
    for j in range(len(zs) - 1):                                   # junta de lava: el piso del lago
        m = parts[0 if zs[j] < CZ else 1]
        for i in range(len(xs) - 1):
            m.face([P(xs[i], zs[j], grout_h), P(xs[i + 1], zs[j], grout_h), P(xs[i + 1], zs[j + 1], grout_h), P(xs[i], zs[j + 1], grout_h)],
                   LAVA[1], UP)
    dz, dx = R * 1.5, R * math.sqrt(3)
    row = 0
    z = Z0 - 1
    count = 0
    while z < Z1 + 1:
        x = X0 - 1 + (dx / 2 if row % 2 else 0)
        while x < X1 + 1:
            jx, jz = x + rnd.uniform(-0.4, 0.4), z + rnd.uniform(-0.4, 0.4)
            if all(math.hypot(jx - a, jz - b) > r + R * 0.8 for a, b, r in keep):
                m = parts[0 if z < CZ else 1]
                h = top_h + rnd.uniform(-0.08, 0.1)
                rr = R - gap
                ang = math.pi / 6
                topr = [P(jx + math.cos(ang + s * math.tau / 6) * rr * rnd.uniform(0.9, 1.04), jz + math.sin(ang + s * math.tau / 6) * rr * rnd.uniform(0.9, 1.04), h)
                        for s in range(6)]
                low = [Vector((p.x, p.y, grout_h - 0.05)) + flat(p - P(jx, jz, h)) * 0.18 for p in topr]
                cool = rnd.random() < 0.08
                tone = LAVA_D if cool else CRUST
                c = P(jx, jz, h + 0.06)
                for s in range(6):
                    tri(m, [c, topr[s], topr[(s + 1) % 6]], tone, UP)
                loft(m, [topr, low], [CRUST if not cool else LAVA_D], rnd)
                count += 1
            x += dx
        z += dz
        row += 1
    return count


# ---------------------------------------------------------------- meta: macizo de columnas bajo el balcón
def finish_mass(m, rnd):
    t = FH - 4.4
    angs = [k * math.tau / 20 for k in range(20)]
    poly = [V2(math.cos(a), math.sin(a)) * (12.6 / max(abs(math.cos(a)), abs(math.sin(a)))) for a in angs]
    rings = []
    for drop, k, jit in ((0, 1.0, 0.0), (4, 0.98, 0.03), (9, 1.02, 0.05), (t - LAVA_Y + 1.5, 1.06, 0.06)):
        rings.append([P(FX + p.x * k * rnd.uniform(1 - jit, 1 + jit), FZ + p.y * k * rnd.uniform(1 - jit, 1 + jit), t - drop) for p in poly])
    loft(m, rings, [RIM, ROCK, ROCK], rnd)
    loft(m, [[Vector((p.x, p.y, LAVA_Y + 0.35)) for p in rings[-1]], [Vector((p.x, p.y, LAVA_Y - 0.1)) + flat(p - P(FX, FZ, 0)) * 1.2 for p in rings[-1]]],
         [LAVA_D], rnd)
    bov.balcony_stone(m, rnd)


def meta_columns(m, rnd):
    """Columnas altas a los lados y detrás del balcón (van con Cal_Columnas: la meta no sube de su piso)."""
    for k in range(12):                                            # columnas altas a los lados y detrás del balcón
        a = k * math.tau / 12 + rnd.uniform(-0.12, 0.12)
        r = rnd.uniform(1.8, 2.8)
        x, z = FX + math.cos(a) * 16.5, FZ + math.sin(a) * 16.5
        if z < FZ - 6 or route_gap(x, z) < r + 2:
            continue                                               # nada delante: no tapa la llegada ni parece un escalón
        hex_column(m, rnd, x, z, FH + rnd.uniform(1, 7), r)


def chimney(m, rnd):
    bov.chimney(m, rnd)


def cascades(m, rnd, tree):
    """Dos cascadas de lava en canales tallados de la pared del fondo, lejos del arco: boca de roca arriba, jambas de
    bloques a los dos lados y un charco al pie."""
    for side in (-1, 1):
        x = FX + side * 19.0
        hit = tree.ray_cast(G(x, FH + 6, FZ + 10), D(0, 1, 0), 200)
        assert hit[0] is not None
        w = hit[0]
        out = D(0, -1, 0)
        top = FH + 22
        half = 1.5
        base = Vector((w.x, w.y, 0)) + out * 2.6
        seg = (top - LAVA_Y) / 3
        for k in range(3):                                        # jambas: tres sillares altos y sin huecos por lado
            h = LAVA_Y + seg * (k + 0.5)
            for s in (-1, 1):
                es.block(m, rnd, base + D(s * (half + 1.0), 0, 0) + UP * h + out * 0.3, (1.05, 1.1, seg / 2 + 0.35),
                         ROCK if k % 2 else RIM, cut=0.12, jitter=0.03)
        es.block(m, rnd, base + UP * (top + 1.0) + out * 0.6, (half + 2.0, 1.6, 1.1), RIM, cut=0.25, jitter=0.05)   # boca
        prev = None
        for k in range(9):
            h = top - (top - LAVA_Y) * k / 8
            o = out * (0.4 + 0.25 * math.sin(k * 0.9))
            rowp = [base + UP * h + o + D(s * half, 0, 0) for s in (-1, 1)]
            if prev:
                m.face([prev[0], prev[1], rowp[1], rowp[0]], LAVA[k % 3] if k % 3 else LAVA[0], out)
            prev = rowp
        pool = base + UP * (LAVA_Y + 0.25) + out * 2.4
        for s in range(8):
            a0, a1 = s * math.tau / 8, (s + 1) * math.tau / 8
            tri(m, [pool, pool + Vector((math.cos(a0) * 3.4, math.sin(a0) * 2.2, 0.05)), pool + Vector((math.cos(a1) * 3.4, math.sin(a1) * 2.2, 0.05))], LAVA, UP)


# ---------------------------------------------------------------- sala del balcón (respecto del centro de la meta)
def arco(m, rnd):
    """Arco de basalto labrado: pilares de sillares con juntas de lava, dovelas, clave grande y cornisa."""
    pz = PORTAL_Z
    h = 0.94
    for side in (-1, 1):
        px = side * 7.1
        es.block(m, rnd, S(px, pz, 0.25), (2.0, 1.9, 0.25), STONE_D, cut=0.15, jitter=0)
        es.block(m, rnd, S(px, pz, 0.72), (1.7, 1.6, 0.22), STONE, cut=0.2, jitter=0)
        h = 0.94
        for k, hh in enumerate((2.3, 2.2, 2.3, 2.2)):
            es.block(m, rnd, S(px, pz, h + hh / 2), (1.25, 1.3, hh / 2 - 0.09), STONE if k % 2 else STONE_D, cut=0.14, jitter=0.02)
            h += hh
            es.brick(m, S(px, pz, h), (1.05, 1.1, 0.08), LAVA)                   # junta de lava entre sillares
        es.block(m, rnd, S(px, pz, h + 0.4), (1.7, 1.6, 0.32), STONE, cut=0.25, jitter=0)
    cy, rin, rout, dep, n = h + 0.75, 5.9, 8.4, 1.45, 11
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.03, math.pi * (k + 1) / n - 0.03
        key = k == n // 2
        pts = [S(math.cos(a) * r, pz + zz, cy + math.sin(a) * r) for a in (a0, a1) for r in (rin, rout + (0.9 if key else 0))
               for zz in (-dep - (0.25 if key else 0), dep + (0.25 if key else 0))]
        es.hull(m, pts, STONE if (k % 2 or key) else STONE_D)
    es.hoop(m, S(0, pz, cy), D(0, 1, 0), (rin + rout) / 2, dep * 0.6, (rout - rin) / 2 - 0.15, LAVA, LAVA, sides=22, arc=(0.0, math.pi), start=D(1, 0, 0))
    es.hoop(m, S(0, pz, cy), D(0, 1, 0), rout + 0.25, dep + 0.12, 0.2, STONE_D, STONE_D, sides=16, arc=(0.0, math.pi), start=D(1, 0, 0))
    for side in (-1, 1):                                          # obsidiana con gemas al pie de cada pilar
        es.boulder(m, rnd, S(side * 9.4, pz - 0.8, 0.9), (1.2, 1.0, 0.9), OBS, 11, 0.18)
        es.gem(m, S(side * 9.4, pz - 1.6, 1.3), (0.4, 0.4, 0.6), GEM, GEM[0])
    return cy, rin


def adornos(m, rnd):
    """Braseros de hierro en pedestales al fondo y obsidiana con gemas junto a la baranda."""
    for x, z in ((9.4, 9.2), (-9.4, 9.2)):
        light_at(bov.brazier(m, rnd, S(x, z, LIFT), 1.05, pedestal=1.2), (255, 160, 90), 16, 1.2)
    for x, z in ((9.6, -4.0), (-8.6, 3.5)):
        es.boulder(m, rnd, S(x, z, 0.7), (1.1, 0.9, 0.8), OBS, 11, 0.18)
        es.gem(m, S(x, z - 0.6, 1.2), (0.35, 0.35, 0.55), GEM, GEM[0])


def pedestal(m, rnd):
    bov.pedestal(m, rnd)


# ---------------------------------------------------------------- armado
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
        for f in wm.bm.faces:
            if f in wm.tone:
                wm.tone[f] = es.shade(seam_tone(f.calc_center_median()), f.normal)
    wall_tree = BVHTree.FromPolygons(verts, polys)
    wall_blocks(walls, at, seg, rnd)
    jobs = [("Cal_Inicio", start_ledge), ("Cal_InicioMuro", start_wall), ("Cal_Entrada", start_gate)]
    jobs += [("Cal_P%d" % i, make_stop(i)) for i in range(1, len(PLAT) + 1)]
    jobs += [("Cal_Meta", finish_mass), ("Cal_Chimenea", chimney)]
    sala = [("Balcon_Baranda", bov.baranda), ("Balcon_Escalera", bov.escalera), ("Balcon_Pedestal", pedestal), ("Balcon_Adornos", adornos)]
    for k, (name, fn) in enumerate(jobs + sala):
        m = en.Mesh()
        fn(m, random.Random(SEED + k))
        made.append((name, m))
    m_arco, m_lava = en.Mesh(), en.Mesh()
    cy, rin = arco(m_arco, random.Random(SEED + 500))
    bov.velo(m_lava, random.Random(SEED + 501), cy, rin)
    made += [("Balcon_Arco", m_arco), ("Balcon_Lava", m_lava)]
    rep, fra, cols, casc = en.Mesh(), en.Mesh(), en.Mesh(), en.Mesh()
    build_ledges(rep, fra, wall_tree, random.Random(SEED + 400))
    ncols = far_columns(cols, random.Random(SEED + 401), wall_tree)
    meta_columns(cols, random.Random(SEED + 404))
    cascades(casc, random.Random(SEED + 402), wall_tree)
    made += [("Cal_Repisas", rep), ("Cal_Marcos", fra), ("Cal_Columnas", cols), ("Cal_Cascadas", casc)]
    lakes = [en.Mesh(), en.Mesh()]
    plates = lake(lakes, random.Random(SEED + 403))
    made += [("Cal_Lago", lakes[0]), ("Cal_LagoB", lakes[1])]
    made += [("Cal_Pared_%02d" % (k + 1), m) for k, m in enumerate(walls)]
    vault = [en.Mesh() for _ in range(3)]
    en.ROCK, en.RIM = DEEP[0], DEEP[1]                   # bóveda oscura: el portal y la lava no la queman de blanco
    en.dome(vault, random.Random(SEED + 300))
    en.ROCK, en.RIM = ROCK, RIM
    made += [("Cal_Boveda_%d" % (k + 1), m) for k, m in enumerate(vault)]
    bov.LIGHTS.append((FX, FH + 7, FZ + PORTAL_Z - 2.5, (255, 150, 70), 18, 1.3, False))    # el portal de lava
    assert len(en.CELLS) <= 128, len(en.CELLS)
    print("CAL columnas", ncols, "placas", plates)
    objs = []
    for name, m in made:
        ob = bpy.data.objects.new(name, m.finish(name))
        bpy.context.scene.collection.objects.link(ob)
        objs.append(ob)
    cells = bov.bake(objs)
    maps = (bov.image("PaletaCalzada", cells, lambda c: c[0], folder, False), bov.image("MascaraCalzada", cells, lambda c: (c[1],) * 3, folder, True),
            bov.image("RugosidadCalzada", cells, lambda c: (c[2],) * 3, folder, True), bov.image("MetalCalzada", cells, lambda c: (c[3],) * 3, folder, True))
    mt = bov.material(*maps)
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
        print("CAL", name, "tris", tris, "medida", [round(v, 1) for v in spots[name]["medida"]], "centro", [round(v, 1) for v in spots[name]["centro"]])
    # la tapa de cada columna cubre las cuatro esquinas de su caja (por arriba de t - 0,35)
    for ob in objs:
        mt_ = re.match(r"Cal_P(\d+)$", ob.name)
        if not mt_:
            continue
        i = int(mt_.group(1))
        x, y, z, s = PLAT[i - 1]
        me = ob.data
        tops = [(ob.location + v.co) for v in me.vertices if (ob.location + v.co).z > y + LIFT - 0.35]
        hull2 = [Vector((-p.x, p.y)) for p in tops]
        for cx_, cz_ in ((x - s / 2, z - s / 2), (x + s / 2, z - s / 2), (x + s / 2, z + s / 2), (x - s / 2, z + s / 2)):
            ang = math.atan2(cz_ - z, cx_ - x)
            far = max(((q - Vector((x, z))).dot(Vector((math.cos(ang), math.sin(ang))))) for q in hull2)
            assert far >= math.hypot(s / 2, s / 2) - 0.05, ("tapa corta", ob.name, far)
    print("CAL total", total, "piezas", len(objs), "celdas", len(cells), "luces", len(bov.LIGHTS))
    assert total <= 90000, total
    return objs, spots


def render(folder):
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
    world = bpy.data.worlds.new("Volcan")
    world.use_nodes = True
    nodes = world.node_tree.nodes
    bg = next((n for n in nodes if n.type == "BACKGROUND"), None)
    if bg is None:
        bg = nodes.new("ShaderNodeBackground")
        out = next((n for n in nodes if n.type == "OUTPUT_WORLD"), None) or nodes.new("ShaderNodeOutputWorld")
        world.node_tree.links.new(bg.outputs[0], out.inputs[0])
    bg.inputs[0].default_value = (0.55, 0.57, 0.62, 1)            # ambiente neutro y bajo, como el del juego
    bg.inputs[1].default_value = 0.3
    sc.world = world
    bpy.ops.mesh.primitive_cube_add(size=1)                         # aire con un poco de calor sobre la lava
    ob = bpy.context.active_object
    ob.scale = (X1 - X0 + 8, Z1 - Z0 + 8, 30)
    ob.location = P(CX, CZ, LAVA_Y + 15)
    vm = bpy.data.materials.new("Calor")
    vm.use_nodes = True
    vn = vm.node_tree.nodes
    for n in list(vn):
        if n.type != "OUTPUT_MATERIAL":
            vn.remove(n)
    vol = vn.new("ShaderNodeVolumePrincipled")
    vol.inputs["Color"].default_value = (0.9, 0.7, 0.6, 1)
    vol.inputs["Density"].default_value = 0.0006
    vm.node_tree.links.new(vol.outputs[0], next(n for n in vn if n.type == "OUTPUT_MATERIAL").inputs["Volume"])
    ob.data.materials.append(vm)
    for x, h, z, col, rng, br, shadow in bov.LIGHTS:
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
    views = {"inicio": (G(3, -8, -9), G(-4, -17, 60)),
             "medio": (G(2, -8, 58), G(-10, -14, 112)),
             "balcon": (G(10, -4, 118), G(FX, FH + 5, FZ + 4)),
             "general": (G(2, 0, 28), G(-6, -16, 150))}
    only = os.environ.get("CAL_VISTAS")
    for name, (eye, target) in views.items():
        if only and name not in only.split(","):
            continue
        co.location = eye
        co.rotation_euler = (target - eye).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(folder, "Calzada_previa_%s.png" % name)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    for _ob in list(bpy.data.objects):
        bpy.data.objects.remove(_ob)
    bov.LIGHTS.clear()
    _obs, _spots = build(_args[0])
    if "export" in _args:
        with open(os.path.join(_args[0], "Calzada_Lugares.json"), "w") as f:
            stops = [("Cal_Inicio", START, 24.0)] + [("Cal_P%d" % (i + 1), p[:3], p[3]) for i, p in enumerate(PLAT)] + [("Cal_Meta", FINISH, 24.0)]
            json.dump({"piezas": _spots, "cajas": {n: [*p, s] for n, p, s in stops}, "balsas": sorted(RAFTS),
                       "luces": [[x, h, z, list(c), r, b, s] for x, h, z, c, r, b, s in bov.LIGHTS]}, f, indent=1)
    if "render" in _args:
        render(_args[0])
    if "export" in _args:
        for ob in _obs:
            ob.location = (0, 0, 0)
        bpy.ops.object.select_all(action='DESELECT')
        for ob in _obs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = _obs[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(_args[0], "Calzada_Kit.fbx"), use_selection=True, object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL',
                                 bake_space_transform=True, axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE', mesh_smooth_type='FACE',
                                 add_leaf_bones=False)
        print("FBX", len(_obs))
