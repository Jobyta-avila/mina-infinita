"""Geoda Encantada: la sala del parkour del Pozo 2 como gran cámara de amatista con un santuario perdido al final.

Correr sobre una COPIA de modelos.blend (usa blender-estatuas.py):
    blender -b copia.blend -P tools/blender-geoda-encantada.py -- <carpeta de salida> [export] [render]
Escribe PaletaEncantada.png, MascaraEncantada.png y RugosidadEncantada.png; con "export", también Encantada_Kit.fbx y
Encantada_Lugares.json; con "render", Encantada_previa.png (vista desde el inicio).

Piezas:
- Enc_*: la caverna (islas, puente de cristal, paredes, bóveda, chimenea del pozo, cristal gigante, columnas). Cada una va
  en su lugar respecto del origen del recorrido (ServerStorage.KitGeodaEncantada, ver ParkourEncantada.luau).
- Santuario_*: el santuario de la meta, respecto del centro de la meta (ServerStorage.Modelos.SalaSantuario).

Todo se calcula en las coordenadas de shared/ParkourCourses (Pozo 2): X, Z y altura H, con el origen en el centro del pozo, en
la cara de abajo de la capa 30. En Blender quedan como (-X, Z, H). Las piezas no se giran.
Lo que se pisa es la caja del juego: la cara de arriba de cada isla está apenas sobre ella y la contiene, sin pasarse más de
un stud. Solo chocan el muro detrás del inicio, el arco, las columnas y el altar del santuario.
Ver "Diseño técnico - Geoda Encantada del Pozo 2".
"""
import bpy, importlib.util, json, math, os, random, re, sys
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("estatuas", os.path.join(HERE, "blender-estatuas.py"))
es = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(es)
UP = Vector((0, 0, 1))
V2 = lambda x, y: Vector((x, y))
SEED = 52
LIFT = 0.05                        # la cara que se ve queda apenas sobre la caja


# ---------------------------------------------------------------- recorrido (se lee del juego)
def course():
    text = open(os.path.join(HERE, "..", "src", "shared", "ParkourCourses.luau"), encoding="utf-8").read()
    text = text[text.index("[2] = {"):text.index("[3] = {")]
    num = r"(-?[\d.]+)"
    fin = re.search(r"finish = \{ x = %s, y = %s, z = %s" % (num, num, num), text)
    pts = re.findall(r"\{ x = %s, y = %s, z = %s, size = %s" % (num, num, num, num), text)
    roof = re.search(r"roof = %s" % num, text)
    return [tuple(map(float, p)) for p in pts], tuple(map(float, fin.groups())), float(roof.group(1))


PLAT, FINISH, ROOF = course()
START = (0.0, -16.0, 0.0)
MARGIN, LIMIT, WALL = 24, 61, 2      # Config.ParkourEncantada.Margin, HalfWidthX + 16, grosor de ParkourService
_xs = [(-12, 12), (FINISH[0] - 12, FINISH[0] + 12)] + [(p[0] - p[3] / 2, p[0] + p[3] / 2) for p in PLAT]
_zs = [(-12, 12), (FINISH[2] - 12, FINISH[2] + 12)] + [(p[2] - p[3] / 2, p[2] + p[3] / 2) for p in PLAT]
X0, X1 = max(min(a for a, _ in _xs) - MARGIN, -LIMIT) + WALL, min(max(b for _, b in _xs) + MARGIN, LIMIT) - WALL
Z0, Z1 = min(a for a, _ in _zs) - MARGIN + WALL, max(b for _, b in _zs) + MARGIN - WALL
FLOOR = -16 - 30 - 4 - 60          # cara de arriba del suelo de caída (KillDepth, 4 y ExtraDepth)
ROUTE = [START] + [p[:3] for p in PLAT] + [FINISH]
HALVES = [12.0] + [p[3] / 2 for p in PLAT] + [12.0]
BRIDGE = [i for i, p in enumerate(PLAT, 1) if p[3] < 5]          # piedras de cristal del puente (8 a 10)
FX, FH, FZ = FINISH
PORTAL_Z = 12 - 1 - 4                                           # PitLayout.portalSpot: borde norte menos hueco y radio
CHEST_X = -12 + 0.5 + 1.2                                       # PitLayout.chestSpot


def P(x, z, h):
    return Vector((-x, z, h))


def D(x, z, h):
    return Vector((-x, z, h))


# ---------------------------------------------------------------- paleta: 16 columnas x 8 filas
CELLS = []


def tones(*colors, glow=0, rough=215):
    first = len(CELLS)
    CELLS.extend((c, glow, rough) for c in colors)
    return tuple(((first + k) // 16, (first + k) % 16) for k in range(len(colors)))


def deeper(trio, k, to=(14, 10, 26)):
    """Los mismos colores más hondos: menos luz y más morado."""
    return tones(*[tuple(round(to[i] + (CELLS[r * 16 + c][0][i] - to[i]) * k) for i in range(3)) for r, c in trio], rough=235)


# La paleta pedida (#25263D, #383952, #494963...) un poco más clara: en Roblox la tiñe SurfaceAppearance.Color.
PLATE = tones((112, 112, 148), (92, 92, 124), (74, 74, 102))         # superficie de las plataformas
RIM = tones((98, 99, 134), (78, 79, 110), (58, 59, 86))               # roca secundaria
ROCK = tones((60, 61, 92), (47, 48, 74), (35, 36, 58))               # roca principal
DEEP = [deeper(ROCK, k) for k in (0.72, 0.46, 0.24)]
AME_D = tones((146, 74, 230), (120, 55, 201), (88, 36, 158), glow=55, rough=70)
AME = tones((200, 134, 255), (168, 85, 247), (130, 60, 212), glow=105, rough=55)
AME_L = tones((242, 218, 255), (216, 164, 255), (186, 132, 246), glow=175, rough=40)
TURQ = tones((176, 255, 250), (101, 245, 237), (48, 186, 194), glow=185, rough=45)
TEMPLE = tones((156, 148, 178), (128, 120, 152), (98, 92, 124))      # piedra tallada del santuario
TEMPLE_D = tones((112, 106, 138), (90, 84, 116), (68, 64, 92))
MOSS = tones((136, 206, 112), (92, 164, 88), (58, 118, 74))
GOLD = tones((255, 216, 124), (244, 174, 62), (196, 124, 44), glow=70, rough=80)
(RUNE,) = tones((85, 245, 255), glow=255, rough=40)
TIP, TIP_T = AME_L[0], TURQ[0]


class Mesh(es.cv.Mesh):
    def finish(self, name):
        es.bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-4)
        uv = self.bm.loops.layers.uv.new("UVMap")
        for f, (row, col) in self.tone.items():
            if f.is_valid:
                for l in f.loops:
                    l[uv].uv = ((col + 0.5) / 16, 1 - (row + 0.5) / 8)
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        return me


def tri(m, pts, trio, toward):
    """Cara con el tono que le toca por su inclinación."""
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
    if n.length < 1e-7:
        return
    n = n if n.dot(toward) >= 0 else -n
    m.face(pts, es.shade(trio, n), n)


def route_gap(x, z):
    """Distancia en planta a lo que se pisa."""
    return min(math.hypot(max(abs(x - cx) - h, 0), max(abs(z - cz) - h, 0)) for (cx, _, cz), h in zip(ROUTE, HALVES))


def crystal(m, foot, d, r, length, trio=AME, tip=TIP, sides=6, rnd=None):
    es.crystal(m, foot, d, r, length, trio, tip, sides=sides, spin=rnd.uniform(0, 1) if rnd else 0.0)


def cluster(m, rnd, foot, normal, size, count, trio=AME, tip=TIP, spread=0.55, up=0.2):
    """Racimo: cristales que salen de `foot` hacia `normal` (coordenadas de Blender), abiertos en abanico."""
    normal = normal.normalized()
    side = normal.cross(UP if abs(normal.z) < 0.9 else Vector((1, 0, 0))).normalized()
    other = normal.cross(side).normalized()
    for k in range(count):
        big = k == 0
        d = normal + side * rnd.uniform(-spread, spread) + other * rnd.uniform(-spread, spread) + UP * up
        length = size * (1.0 if big else rnd.uniform(0.35, 0.75))
        f = foot + side * rnd.uniform(-0.25, 0.25) * size * 0.4 + other * rnd.uniform(-0.25, 0.25) * size * 0.4
        crystal(m, f, d, length * rnd.uniform(0.13, 0.17), length, trio if (big or k % 3) else AME_D, tip, rnd=rnd)


# ---------------------------------------------------------------- islas
def outline(rnd, half):
    """Polígono que contiene el cuadrado de lado 2*half y no se pasa de él más de un stud: esquinas empujadas hacia
    afuera en diagonal y uno o dos puntos por lado."""
    pts = []
    for k in range(4):
        a0 = math.pi / 4 + k * math.pi / 2
        pts.append((a0, half * math.sqrt(2) + rnd.uniform(0.15, 0.7)))
        n = 1 if half < 3.5 else rnd.choice((1, 2, 2))
        for j in range(n):
            a = a0 + (j + 1) * (math.pi / 2) / (n + 1) + rnd.uniform(-0.1, 0.1)
            base = half / max(abs(math.cos(a)), abs(math.sin(a)))
            pts.append((a, base + rnd.uniform(0.3, 0.9)))
    return [V2(math.cos(a) * r, math.sin(a) * r) for a, r in pts]


def island(m, rnd, cx, cz, top, half, depth, crystals=5, pebbles=2, turq=0, gem=AME, base=ROCK):
    """Isla flotante: arriba plana, canto de roca y una base que se angosta hasta una punta con cristales."""
    poly = outline(rnd, half)
    n, t = len(poly), top + LIFT
    mid = P(cx, cz, t)
    ring0 = [P(cx + p.x, cz + p.y, t) for p in poly]
    for i in range(n):
        m.face([mid, ring0[i], ring0[(i + 1) % n]], PLATE[1] if i % 4 == 1 else PLATE[0], UP)
    rings, spin = [ring0], 0.0
    for drop, scale, jit in ((0.55, 1.0, 0.03), (depth * 0.16, 0.8, 0.12), (depth * 0.42, 0.52, 0.14), (depth * 0.7, 0.26, 0.16)):
        spin += rnd.uniform(-0.3, 0.3)
        rot = Matrix.Rotation(spin, 2)
        ring = []
        for p in poly:
            q = rot @ p * scale * rnd.uniform(1 - jit, 1 + jit)
            ring.append(P(cx + q.x, cz + q.y, t - drop * rnd.uniform(0.92, 1.08) if drop > 1 else t - drop))
        rings.append(ring)
    lvl = [RIM, RIM, base, DEEP[0]]
    es.loft(m, rings, lvl)
    apex = P(cx + rnd.uniform(-0.6, 0.6) * half * 0.3, cz + rnd.uniform(-0.6, 0.6) * half * 0.3, t - depth)
    last = rings[-1]
    for i in range(n):
        tri(m, [last[i], last[(i + 1) % n], apex], DEEP[0], (last[i] + last[(i + 1) % n]) / 2 - P(cx, cz, t - depth * 0.6))
    crystal(m, apex + UP * depth * 0.18, -UP + Vector((rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), 0)), half * 0.16 + 0.3, depth * 0.38, gem, rnd=rnd)
    center = P(cx, cz, 0)
    for k in range(max(1, crystals // 2)):                                  # racimos que cuelgan de la parte baja
        r = rings[3 if k % 3 else 2]
        a = rnd.randrange(n)
        foot = r[a].lerp(Vector((center.x, center.y, r[a].z)), 0.25)
        out = Vector((r[a].x - center.x, r[a].y - center.y, 0)).normalized()
        cluster(m, rnd, foot, out * rnd.uniform(0.3, 0.7) - UP, rnd.uniform(2.0, 3.6) * (0.6 + half / 7), 3, gem if k % 3 else AME_D, TIP, 0.45, up=0)
    for k in range(turq):
        a = rnd.randrange(n)
        foot = rings[1][a].lerp(rings[2][a], 0.3)
        out = Vector((foot.x - center.x, foot.y - center.y, 0)).normalized()
        cluster(m, rnd, foot, out + UP * 0.3, rnd.uniform(1.2, 2.0), 3, TURQ, TIP_T, 0.5)
    picks = rnd.sample(range(n), min(pebbles, n))
    for k in picks:
        p = poly[k] * 0.96
        g = rnd.uniform(0.32, 0.55)
        es.boulder(m, rnd, P(cx + p.x, cz + p.y, t + g * 0.35), (g, g, g * 0.65), RIM, 9, 0.18, floor=t - 0.1)
    return poly


def shard_stone(m, rnd, cx, cz, top, half):
    """Piedra del puente: un cristal grande cortado plano arriba (hexágono que contiene el cuadrado)."""
    R = half * 1.62
    t = top + LIFT
    hexa = [V2(math.cos(k * math.pi / 3), math.sin(k * math.pi / 3)) * R * rnd.uniform(1.0, 1.05) for k in range(6)]
    mid = P(cx, cz, t)
    ring0 = [P(cx + p.x, cz + p.y, t) for p in hexa]
    for i in range(6):
        m.face([mid, ring0[i], ring0[(i + 1) % 6]], AME_L[0] if i % 2 else AME_L[1], UP)
    tilt = V2(rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6))
    rings = [ring0]
    for drop, s in ((0.7, 1.03), (2.4, 0.92), (4.6, 0.62)):
        rings.append([P(cx + p.x * s + tilt.x * drop * 0.2, cz + p.y * s + tilt.y * drop * 0.2, t - drop) for p in hexa])
    es.loft(m, rings, [AME_L, AME, AME])
    tip = P(cx + tilt.x * 2.2, cz + tilt.y * 2.2, t - rnd.uniform(7.5, 9.5))
    for i in range(6):
        a, b = rings[-1][i], rings[-1][(i + 1) % 6]
        tri(m, [a, b, tip], AME_D, (a + b) / 2 - P(cx, cz, t - 5))
    for k in range(rnd.choice((2, 3))):
        a = rnd.randrange(6)
        foot = rings[2][a].lerp(P(cx, cz, rings[2][a].z), 0.25)
        out = Vector((foot.x - mid.x, foot.y - mid.y, 0)).normalized()
        crystal(m, foot, out * 0.7 - UP, rnd.uniform(0.35, 0.55), rnd.uniform(2.0, 3.6), AME_D, rnd=rnd)


def start_wall(m, rnd):
    """Muro de roca detrás del inicio, de la chimenea hacia el abismo. Choca (caja): no deja caer por detrás."""
    xs = [-15 + 30 * k / 6 for k in range(7)]
    hs = [-44, -34, -26, -19, -13, -7, 0.5]
    g = {}
    for i, x in enumerate(xs):
        for j, h in enumerate(hs):
            back = 0 if j in (3, 4) else rnd.uniform(0, 2.2) + (2.5 if j < 2 else 0)
            g[i, j] = P(x + (rnd.uniform(-1, 1) if 0 < i < 6 else 0), -12.6 - back, h + (rnd.uniform(-1.2, 1.2) if 0 < j < 6 else 0))
    for i in range(6):
        for j in range(6):
            a, b, c, d = g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]
            lvl = DEEP[0] if hs[j] < -28 else ROCK if (i + j) % 3 else RIM
            for q in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
                tri(m, list(q), lvl, Vector((0, 1, 0)))
    for x, h, s in ((-11, -9, 3.2), (9, -4, 2.6), (2, -24, 2.2)):
        cluster(m, rnd, P(x, -13.2, h), Vector((0, 1, 0.2)), s, 4, AME if s > 2.5 else TURQ, TIP if s > 2.5 else TIP_T)


# ---------------------------------------------------------------- caverna
def noise(u, v, ph):
    return (math.sin(u * 0.11 + ph[0]) * math.cos(v * 0.07 + ph[1]) + 0.6 * math.sin(u * 0.29 + v * 0.13 + ph[2])
            + 0.35 * math.sin(u * 0.61 - v * 0.31 + ph[3])) / 1.95


def roof_at(x, z, ph):
    """Alto de la bóveda: baja junto a las paredes y sube hacia el medio."""
    e = min(x - X0, X1 - x, z - Z0, Z1 - z)
    return 29 + min(max(e, 0), 32) / 32 * 15 + 2.4 * noise(x, z, ph)


PERIM = 2 * ((X1 - X0) + (Z1 - Z0))


def edge(u):
    """Punto sobre la pared interior (en el juego) y hacia dónde mira, a lo largo del borde."""
    u %= PERIM
    sides = [((X0, Z0), (X1, Z0), V2(0, 1)), ((X1, Z0), (X1, Z1), V2(-1, 0)), ((X1, Z1), (X0, Z1), V2(0, -1)), ((X0, Z1), (X0, Z0), V2(1, 0))]
    for (ax, az), (bx, bz), n in sides:
        L = abs(bx - ax) + abs(bz - az)
        if u <= L:
            f = u / L
            x, z = ax + (bx - ax) * f, az + (bz - az) * f
            corner = min(u, L - u)
            if corner < 6:                       # en las esquinas se redondea
                nxt = sides[(sides.index(((ax, az), (bx, bz), n)) + (1 if u > L / 2 else -1)) % 4][2]
                n = (n + nxt * (1 - corner / 6)).normalized()
            return x, z, n
        u -= L
    return X0, Z0, V2(1, 0)


WALL_ROWS = [FLOOR - 2, -94, -80, -68, -57, -47, -38, -29, -20, -11, -2, 7, 16, 25, 36]


def wall_depth(u, h, ph, bulges):
    d = 2.2 + 2.4 * (noise(u, h, ph) + 1)
    for bu, amp, w in bulges:
        du = min(abs(u - bu), PERIM - abs(u - bu))
        d += amp * max(0.0, 1 - du / w) ** 1.5 * (0.7 + 0.3 * math.sin(h * 0.05 + bu))
    return min(d, 13.5)


def build_walls(parts, rnd):
    ph = [rnd.uniform(0, 6) for _ in range(4)]
    bulges = [(rnd.uniform(0, PERIM), rnd.uniform(4, 9), rnd.uniform(8, 16)) for _ in range(14)]
    cols = max(8, int(PERIM / 7.5))
    us = [PERIM * k / cols for k in range(cols)]
    band = {j: rnd.random() < 0.45 for j in range(len(WALL_ROWS))}
    grid = {}
    for i, u in enumerate(us):
        x, z, n = edge(u)
        for j, h in enumerate(WALL_ROWS):
            d = wall_depth(u, h, ph, bulges)
            jh = rnd.uniform(-1.4, 1.4) if 0 < j < len(WALL_ROWS) - 1 else 0
            grid[i, j] = P(x + n.x * d, z + n.y * d, h + jh)
    seg = lambda u: min(int(u / PERIM * len(parts)), len(parts) - 1)
    for i in range(cols):
        k = (i + 1) % cols
        x, z, n = edge(us[i])
        inward = D(n.x, n.y, 0)
        for j in range(len(WALL_ROWS) - 1):
            h = WALL_ROWS[j]
            lvl = (DEEP[2] if h < -80 else DEEP[1] if h < -60 else DEEP[0] if h < -40
                   else (RIM if band[j] != (i % 7 == 0) else ROCK))
            a, b, c, d = grid[i, j], grid[k, j], grid[k, j + 1], grid[i, j + 1]
            for q in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
                tri(parts[seg(us[i])], list(q), lvl, inward)
    return lambda u, h: (lambda x, z, n: (P(x + n.x * wall_depth(u, h, ph, bulges), z + n.y * wall_depth(u, h, ph, bulges), h), D(n.x, n.y, 0)))(*edge(u)), seg


def wall_gems(parts, at, seg, rnd):
    """Racimos de amatista grandes y pequeños cristales turquesa en las paredes, lejos de donde se pisa."""
    spots, tries = [], 0
    while len(spots) < 30 and tries < 400:
        tries += 1
        u, h = rnd.uniform(0, PERIM), rnd.uniform(-60, 28)
        if any(min(abs(u - a), PERIM - abs(u - a)) < 9 and abs(h - b) < 14 for a, b, _ in spots):
            continue
        big = len(spots) < 16
        spots.append((u, h, big))
    for u, h, big in spots:
        foot, inward = at(u, h)
        x, z = -foot.x, foot.y
        size = rnd.uniform(6, 14) if big else rnd.uniform(1.6, 3.2)
        tip = foot + inward * size
        if route_gap(-tip.x, tip.y) < 6:
            continue
        es.boulder(parts[seg(u)], rnd, foot - inward * 0.4, (size * 0.32,) * 3, RIM, 9, 0.2)
        cluster(parts[seg(u)], rnd, foot + inward * size * 0.1, inward + UP * rnd.uniform(0.4, 1.0), size, rnd.choice((4, 5, 6)) if big else 3,
                AME if big else TURQ, TIP if big else TIP_T, 0.6)


def dome(parts, rnd):
    ph = [rnd.uniform(0, 6) for _ in range(4)]
    nx, nz = 12, 24
    xa, xb = max(X0 - 4, -LIMIT + 0.1), min(X1 + 4, LIMIT - 0.1)                     # sin pasarse del espacio del pozo
    xs = [xa + (xb - xa) * k / nx for k in range(nx + 1)]
    zs = [Z0 - 4 + (Z1 - Z0 + 8) * k / nz for k in range(nz + 1)]
    g = {}
    for i, x in enumerate(xs):
        for j, z in enumerate(zs):
            jx = rnd.uniform(-1.8, 1.8) if 0 < i < nx else 0
            jz = rnd.uniform(-1.8, 1.8) if 0 < j < nz else 0
            g[i, j] = P(x + jx, z + jz, roof_at(x, z, ph))
    seg = lambda z: min(int((z - Z0) / (Z1 - Z0) * len(parts)), len(parts) - 1)
    for i in range(nx):
        for j in range(nz):
            cx, cz = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
            if abs(cx) < 17 and abs(cz) < 17:
                continue                                                         # la chimenea del pozo
            a, b, c, d = g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]
            for q in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
                tri(parts[seg(cz)], list(q), ROCK if (i * 3 + j) % 5 else RIM, -UP)
    placed = []
    for k in range(60):
        x, z = rnd.uniform(X0 + 6, X1 - 6), rnd.uniform(Z0 + 6, Z1 - 6)
        if (abs(x) < 26 and abs(z) < 26) or route_gap(x, z) < 12 or any(math.hypot(x - a, z - b) < 13 for a, b in placed):
            continue
        if len(placed) >= 22:
            break
        placed.append((x, z))
        m, h = parts[seg(z)], roof_at(x, z, ph)
        if len(placed) % 3 == 0:
            cluster(m, rnd, P(x, z, h + 0.6), -UP, rnd.uniform(4, 8), 5, AME, TIP, 0.5, up=0)
        elif len(placed) % 5 == 1:
            cluster(m, rnd, P(x, z, h + 0.4), -UP, rnd.uniform(1.6, 2.6), 3, TURQ, TIP_T, 0.5, up=0)
        else:
            r, L = rnd.uniform(1.4, 2.6), rnd.uniform(4, 9)
            es.rod(m, P(x, z, h + 1), P(x + rnd.uniform(-0.6, 0.6), z + rnd.uniform(-0.6, 0.6), h - L * 0.6), r, r * 0.55, ROCK, sides=6, spin=rnd.uniform(0, 1))
            tipv = P(x, z, h - L)
            ring = [P(x, z, h - L * 0.6) + Vector((math.cos(s * math.tau / 6), math.sin(s * math.tau / 6), 0)) * r * 0.55 for s in range(6)]
            for s in range(6):
                tri(m, [ring[s], ring[(s + 1) % 6], tipv], ROCK, (ring[s] + ring[(s + 1) % 6]) / 2 - P(x, z, h - L * 0.7))


def chimney(m, rnd):
    """Roca alrededor del tubo del pozo, del borde de la bóveda hasta 2,5 bajo su boca. Nada entra en el hueco."""
    n = 8
    angs = [k * math.tau / n for k in range(n)]
    inner = [V2(math.cos(a), math.sin(a)) * (12.05 / max(abs(math.cos(a)), abs(math.sin(a)))) for a in angs]
    rings = [[P(p.x, p.y, 0.0) for p in inner]]
    for h, r in ((-1.2, 16.5), (2, 19.5), (12, 18.5), (22, 20.5), (32, 23.5), (42, 28.5), (54, 31)):
        rings.append([P(math.cos(a) * r * rnd.uniform(0.94, 1.06), math.sin(a) * r * rnd.uniform(0.94, 1.06), h + rnd.uniform(-1, 1)) for a in angs])
    es.loft(m, rings, [RIM, RIM, ROCK, ROCK, RIM, ROCK, ROCK])
    for k in range(9):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(16.5, 18.5)
        foot = P(math.cos(a) * r, math.sin(a) * r, -0.6)
        out = D(math.cos(a), math.sin(a), 0)
        if k % 3 == 2:
            cluster(m, rnd, foot, out - UP * 1.4, rnd.uniform(1.4, 2.2), 3, TURQ, TIP_T, 0.4, up=0)
        else:
            crystal(m, foot, out * 0.5 - UP, rnd.uniform(0.5, 0.9), rnd.uniform(3, 6), AME, rnd=rnd)


def pillar(m, rnd, x, z, top, r, cap=None, floor=FLOOR - 4):
    """Columna natural de roca que sale del abismo, facetada y algo torcida, con la cima rota."""
    n = 7
    rings, h, k = [], floor, 0
    step = max(10.0, (top - floor) / 7)
    lean = V2(rnd.uniform(-0.04, 0.04), rnd.uniform(-0.04, 0.04))
    while h < top - 0.1:
        rr = r * (1.25 - 0.3 * (h - floor) / (top - floor)) * rnd.uniform(0.92, 1.08)
        off = lean * (h - floor)
        rings.append([P(x + off.x + math.cos(s * math.tau / n + k * 0.2) * rr, z + off.y + math.sin(s * math.tau / n + k * 0.2) * rr, h) for s in range(n)])
        h, k = min(h + step * rnd.uniform(0.8, 1.2), top), k + 1
    off = lean * (top - floor)
    last = [P(x + off.x + math.cos(s * math.tau / n + k * 0.2) * r * 0.9, z + off.y + math.sin(s * math.tau / n + k * 0.2) * r * 0.9, top - rnd.uniform(0, 1.6)) for s in range(n)]
    rings.append(last)
    lv = lambda hh: DEEP[2] if hh < -80 else DEEP[1] if hh < -62 else DEEP[0] if hh < -42 else ROCK
    es.loft(m, rings, [lv(rg[0].z) for rg in rings[:-1]])
    mid = P(x + off.x, z + off.y, top + rnd.uniform(0.2, 0.9))
    for s in range(n):
        tri(m, [last[s], last[(s + 1) % n], mid], RIM if top > -42 else DEEP[0], UP)
    if cap == "ame":
        cluster(m, rnd, mid - UP * 0.4, UP, r * rnd.uniform(1.3, 2.0), 5, AME, TIP, 0.55)
    elif cap == "turq":
        cluster(m, rnd, mid - UP * 0.3, UP, r * 0.7, 4, TURQ, TIP_T, 0.55)


GIANT = (27.0, 62.0)


def giant(m, rnd):
    """La formación protagonista: una columna del abismo rematada por amatistas enormes, junto a la curva 4-5."""
    x, z = GIANT
    pillar(m, rnd, x, z, -26, 7.5)
    base = P(x, z, -26.5)
    main = [(D(0.1, -0.05, 1), 50, 5.8, AME), (D(0.55, 0.25, 1), 34, 4.2, AME_D), (D(0.35, -0.55, 1), 30, 3.8, AME),
            (D(-0.2, 0.6, 1), 27, 3.6, AME_D), (D(0.9, -0.1, 0.7), 22, 3.0, AME), (D(-0.25, -0.35, 1), 19, 2.8, AME),
            (D(0.4, 0.9, 0.5), 16, 2.4, AME), (D(0.95, 0.5, 0.3), 14, 2.0, AME_D)]
    for d, L, r, tn in main:
        foot = base + Vector((d.x, d.y, 0)).normalized() * 1.5
        crystal(m, foot, d, r, L, tn, TIP, rnd=rnd)
    for k in range(5):                                                         # chicos al pie
        a = rnd.uniform(0, math.tau)
        if math.cos(a) < -0.2:
            a += math.pi                                                       # del lado del abismo, no del recorrido
        foot = base + D(math.cos(a), math.sin(a), 0) * 6
        cluster(m, rnd, foot, D(math.cos(a), math.sin(a), 0) + UP, rnd.uniform(3, 6), 3, AME if k % 2 else TURQ, TIP if k % 2 else TIP_T, 0.4)
    for h in (-46, -64, -82):                                                  # vetas en la columna
        a = rnd.uniform(-0.8, 0.8)
        cluster(m, rnd, P(x + math.cos(a) * 7.5, z + math.sin(a) * 7.5, h), D(math.cos(a), math.sin(a), 0.3), rnd.uniform(5, 8), 4, AME_D, TIP, 0.5)


def side_crystals(m, rnd):
    """Racimos grandes al costado del inicio, que enmarcan la primera vista."""
    for x, z, h, s, d in ((30, 10, -32, 11, D(0.3, 0.1, 1)), (-26, 16, -34, 10, D(-0.3, 0.2, 1)), (40, 20, -50, 10, D(-0.4, 0.2, 1))):
        pillar(m, rnd, x, z, h, 4.5)
        cluster(m, rnd, P(x, z, h - 0.5), d, s, 6, AME, TIP, 0.5)


PILLARS = [(-36, 24, -24, 4.5, "ame"), (30, 34, -32, 5, None), (-47, 70, -20, 5, "ame"), (32, 106, -27, 4.5, "turq"),
           (-50, 142, -28, 5, "ame"), (8, 142, -36, 4, "ame"), (22, 150, -22, 4.5, None), (-50, 104, -38, 4, "turq")]
DEEP_PILLARS = [(-20, 62, -62, 4), (18, 122, -58, 4.5), (40, 52, -70, 5), (-54, 30, -66, 4), (-30, 118, -74, 5), (12, 28, -76, 3.5),
                (-8, 96, -64, 3.5), (34, 82, -60, 4), (-38, 156, -68, 4.5), (0, 160, -56, 4)]


def high_pillars(m, rnd):
    for x, z, top, r, cap in PILLARS:
        pillar(m, rnd, x, z, top, r, cap)


def deep_pillars(m, rnd):
    for x, z, top, r in DEEP_PILLARS:
        pillar(m, rnd, x, z, top, r, "ame" if rnd.random() < 0.3 else None)


def bridge_bits(m, rnd):
    """Restos del puente de cristal: trozos sueltos, más abajo de donde se pisa (no parecen piso)."""
    stops = [ROUTE[i] for i in [BRIDGE[0] - 1] + BRIDGE] + [FINISH]
    for a, b in zip(stops, stops[1:]):
        for k in range(2):
            f = rnd.uniform(0.35, 0.65)
            x, z = a[0] + (b[0] - a[0]) * f + rnd.uniform(-2.5, 2.5), a[2] + (b[2] - a[2]) * f + rnd.uniform(-1.5, 1.5)
            if route_gap(x, z) < 1.2:
                continue
            h = min(a[1], b[1]) - rnd.uniform(3.5, 6)
            d = D(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), -1)
            crystal(m, P(x, z, h), d, rnd.uniform(0.5, 0.9), rnd.uniform(2.5, 4.5), AME if k else AME_L, rnd=rnd)


# ---------------------------------------------------------------- santuario (respecto del centro de la meta)
def S(x, z, h):
    return P(FX + x, FZ + z, FH + h)


def glyph(m, c, right, up, out, s):
    """Runa: trazos turquesa apenas por delante de la piedra."""
    def stroke(a, b, w=0.13):
        d = (b - a).normalized()
        n = d.cross(out).normalized() * w
        m.face([a + n + out * 0.03, b + n + out * 0.03, b - n + out * 0.03, a - n + out * 0.03], RUNE, out)
    p = lambda u, v: c + right * u * s + up * v * s
    stroke(p(0, -1), p(0, 1))
    stroke(p(0, 0.6), p(0.6, 1.0))
    stroke(p(0, -0.1), p(-0.6, 0.4))
    stroke(p(0, -0.6), p(0.55, -0.95))


def arch(m, rnd):
    pz = PORTAL_Z
    front = D(0, -1, 0)
    for side in (-1, 1):
        px = side * 6.7
        es.block(m, rnd, S(px, pz, 0.25), (1.95, 1.8, 0.25), TEMPLE_D, cut=0.25, jitter=0.02)
        es.block(m, rnd, S(px, pz, 0.75), (1.6, 1.5, 0.25), TEMPLE, cut=0.25, jitter=0.02)
        for k, (h0, h1) in enumerate(((1.0, 3.9), (3.9, 6.7), (6.7, 9.5))):
            es.block(m, rnd, S(px + rnd.uniform(-0.06, 0.06), pz, (h0 + h1) / 2), (1.05, 1.15, (h1 - h0) / 2 - 0.04), TEMPLE if k != 1 else TEMPLE_D,
                     rot=(0, 0, rnd.uniform(-0.04, 0.04)), cut=0.16, jitter=0.03)
        es.block(m, rnd, S(px, pz, 9.85), (1.4, 1.45, 0.35), TEMPLE_D, cut=0.2, jitter=0.02)
        for h in (2.4, 5.3, 8.0):
            for o in (-1, 1):
                glyph(m, S(px, pz + o * 1.16, h), D(1, 0, 0), UP, D(0, o, 0), 0.55)
    # medio punto de dovelas
    cy, rin, rout, depth, n = 10.2, 5.25, 7.1, 1.1, 9
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.012, math.pi * (k + 1) / n - 0.012
        big = k == n // 2
        ro = rout + (0.5 if big else rnd.uniform(-0.15, 0.15))
        pts = []
        for a in (a0, a1):
            for r in (rin - (0.2 if big else 0), ro):
                for zz in (-depth - (0.15 if big else 0), depth + (0.15 if big else 0)):
                    pts.append(S(math.cos(a) * r, pz + zz, cy + math.sin(a) * r))
        es.hull(m, pts, TEMPLE if k % 2 else TEMPLE_D)
    for o in (-1, 1):                                                          # rombo en la clave
        c = S(0, pz + o * 1.27, cy + 6.55)
        out = D(0, o, 0)
        dd = [c + UP * 0.6, c + D(0.45, 0, 0), c - UP * 0.6, c - D(0.45, 0, 0)]
        m.face([q + out * 0.03 for q in dd], RUNE, out)
    for x0, L in ((-4.2, 5.5), (-6.6, 7.5), (3.9, 4.2), (6.9, 6.0), (1.2, 2.6)):                    # enredaderas
        vine(m, rnd, S(x0, pz - 1.15, cy + math.sqrt(max(0.0, 6.2 ** 2 - x0 ** 2)) - 0.2), L, front)


def vine(m, rnd, top, length, out):
    """Enredadera que cuelga: tallo fino con hojas en rombo."""
    p = top
    n = max(2, int(length / 0.9))
    for k in range(n):
        q = p - UP * 0.9 + Vector((rnd.uniform(-0.15, 0.15), rnd.uniform(-0.15, 0.15), 0))
        es.rod(m, p, q, 0.07, 0.07, MOSS, sides=4)
        if k % 2 == 0 or rnd.random() < 0.4:
            s = rnd.uniform(0.25, 0.4)
            side = out.cross(UP).normalized() * (1 if k % 2 else -1)
            c = q + side * s + out * 0.08
            m.face([c + UP * s, c + side * s * 0.9, c - UP * s * 0.8, c - side * s * 0.6], MOSS[0] if k % 3 else MOSS[1], out)
        p = q


def column(rnd, x, z, height, moss=False, runes=False):
    def make(m, _):
        es.block(m, rnd, S(x, z, 0.3), (1.35, 1.35, 0.3), TEMPLE_D, cut=0.25, jitter=0.02)
        n, h, k = 8, 0.6, 0
        while h < height - 0.2:
            h1 = min(h + rnd.uniform(1.8, 2.4), height)
            r = 0.98 + rnd.uniform(-0.04, 0.04)
            spin = rnd.uniform(0, 0.4)
            ring = lambda hh, j=0: [S(x + math.cos(spin + s * math.tau / n) * r, z + math.sin(spin + s * math.tau / n) * r,
                                      hh + (rnd.uniform(-0.7, 0.25) if j else 0)) for s in range(n)]
            last = h1 >= height - 0.2
            a, b = ring(h + 0.03), ring(h1 - 0.03, 1 if last else 0)
            es.loft(m, [a, b], [TEMPLE if k % 2 else TEMPLE_D], cap=(True, True))
            if runes and k == 1:
                glyph(m, S(x, z - r - 0.02, (h + h1) / 2), D(1, 0, 0), UP, D(0, -1, 0), 0.45)
            h, k = h1, k + 1
        if moss:
            for a in (0.4, 2.6):
                vine(m, rnd, S(x + math.cos(a) * 1.02, z + math.sin(a) * 1.02, height - 0.3), min(height - 1, rnd.uniform(1.8, 3.2)), D(math.cos(a), math.sin(a), 0))
    return make


def altar(m, rnd):
    """Pedestal del cofre: dos escalones de piedra con borde dorado y una runa. Arriba queda a 0,8 (ChestPedestalHeight)."""
    cx = CHEST_X + 0.35
    es.brick(m, S(cx + 0.35, 0, 0.2), (2.4, 2.6, 0.2), TEMPLE_D)
    es.brick(m, S(cx, 0, 0.6), (1.8, 1.95, 0.2), TEMPLE)
    for z in (-1.98, 1.98):
        es.brick(m, S(cx, z, 0.8), (1.8, 0.07, 0.05), GOLD)
    for x in (cx - 1.83, cx + 1.83):
        es.brick(m, S(x, 0, 0.8), (0.07, 1.98, 0.05), GOLD)
    glyph(m, S(cx + 2.77, 0, 0.2), D(0, 1, 0), UP, D(1, 0, 0), 0.16)
    for z in (-1.4, 1.4):
        es.brick(m, S(cx + 2.4, z, 0.45), (0.25, 0.25, 0.05), GOLD)


def adornos(m, rnd):
    """Cristales alrededor de la isla del santuario, enredaderas que cuelgan del borde, escombros y runas en el borde."""
    for k in range(14):
        a = k / 14 * math.tau + rnd.uniform(-0.15, 0.15)
        side = 12.6 / max(abs(math.cos(a)), abs(math.sin(a)))
        foot = S(math.cos(a) * (side + 0.6), math.sin(a) * (side + 0.6), -rnd.uniform(1.5, 3.5))
        out = D(math.cos(a), math.sin(a), 0)
        if k % 4 == 3:
            cluster(m, rnd, foot, out + UP * 0.8, rnd.uniform(1.6, 2.6), 3, TURQ, TIP_T, 0.5)
        else:
            cluster(m, rnd, foot, out * 0.8 + UP, rnd.uniform(2.8, 5.0), 4, AME, TIP, 0.5)
    for k in range(10):
        a = rnd.uniform(0, math.tau)
        side = 12.4 / max(abs(math.cos(a)), abs(math.sin(a)))
        vine(m, rnd, S(math.cos(a) * side, math.sin(a) * side, -0.1), rnd.uniform(2.5, 5.5), D(math.cos(a), math.sin(a), 0))
    for x, z in ((8.6, 11.0), (-8.6, 11.2)):                                    # racimos detrás del arco
        cluster(m, rnd, S(x, z, 0), D(0, 0.4, 1), rnd.uniform(3, 4.2), 4, AME, TIP, 0.45)
    for x, z in ((9.2, 8.8), (8.7, -9.3), (-9.0, -8.8), (11.0, -6.4), (-7.4, 10.0)):                 # escombros
        for k in range(2):
            g = rnd.uniform(0.28, 0.48)
            es.block(m, rnd, S(x + rnd.uniform(-0.6, 0.6), z + rnd.uniform(-0.6, 0.6), g * 0.6), (g, g * 0.9, g * 0.6), TEMPLE_D,
                     rot=(0, 0, rnd.uniform(0, 3)), cut=0.2, jitter=0.04)
    for x in (-11.4, -3.8, 3.8, 11.4):                                         # losas con runas en el borde de llegada
        glyph(m, S(x, -11.4, 0.08), D(1, 0, 0), D(0, 1, 0), UP, 0.35)


# ---------------------------------------------------------------- armado
def image(name, pick, folder, data):
    img = bpy.data.images.new(name, 128, 64, alpha=True)
    if data:
        img.colorspace_settings.name = 'Non-Color'
    px = []
    for y in range(64):
        for x in range(128):
            i = (7 - y // 8) * 16 + x // 8
            c = pick(CELLS[i]) if i < len(CELLS) else (0, 0, 0)
            px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw, img.file_format = os.path.join(folder, name + ".png"), 'PNG'
    img.save()
    return img


def jobs_list():
    jobs = [("Enc_Inicio", lambda m, r: island(m, r, 0, 0, START[1], 12, 30, crystals=9, pebbles=4, turq=2)),
            ("Enc_InicioMuro", start_wall)]
    for i, p in enumerate(PLAT, 1):
        x, y, z, s = p
        if i in BRIDGE:
            jobs.append(("Enc_P%d" % i, (lambda x, y, z, s: lambda m, r: shard_stone(m, r, x, z, y, s / 2))(x, y, z, s)))
        else:
            depth = s * 1.25 + 4
            jobs.append(("Enc_P%d" % i, (lambda x, y, z, s, d, k: lambda m, r: island(m, r, x, z, y, s / 2, d, crystals=int(4 + s // 3),
                                                                                      pebbles=2 if s > 7 else 1, turq=1 if k % 3 == 0 else 0))(x, y, z, s, depth, i)))
    jobs.append(("Enc_Meta", lambda m, r: island(m, r, FX, FZ, FH, 12, 36, crystals=12, pebbles=0, turq=3)))
    jobs += [("Enc_PuenteRestos", bridge_bits), ("Enc_Chimenea", chimney), ("Enc_CristalGigante", giant), ("Enc_CristalesInicio", side_crystals),
             ("Enc_Pilares", high_pillars), ("Enc_PilaresHondos", deep_pillars)]
    shrine = [("Santuario_Arco", arch), ("Santuario_Altar", altar), ("Santuario_Adornos", adornos)]
    rs = random.Random(SEED + 900)
    for k, (x, z, h, moss, runes) in enumerate(((10.6, 10.6, 9.6, True, True), (-10.6, 10.6, 6.2, False, False),
                                               (10.6, -10.6, 3.4, True, False), (-10.6, -10.6, 1.9, False, False))):
        shrine.append(("Santuario_Columna_%d" % (k + 1), column(rs, x, z, h, moss, runes)))
    return jobs, shrine


def build(folder):
    jobs, shrine = jobs_list()
    made = []
    for k, (name, fn) in enumerate(jobs + shrine):
        m = Mesh()
        fn(m, random.Random(SEED + k))
        made.append((name, m))
    rnd = random.Random(SEED + 200)
    walls = [Mesh() for _ in range(10)]
    at, seg = build_walls(walls, rnd)
    wall_gems(walls, at, seg, rnd)
    made += [("Enc_Pared_%02d" % (k + 1), m) for k, m in enumerate(walls)]
    vault = [Mesh() for _ in range(3)]
    dome(vault, random.Random(SEED + 300))
    made += [("Enc_Boveda_%d" % (k + 1), m) for k, m in enumerate(vault)]
    assert len(CELLS) <= 128, len(CELLS)
    maps = (image("PaletaEncantada", lambda c: c[0], folder, False), image("MascaraEncantada", lambda c: (c[1],) * 3, folder, True),
            image("RugosidadEncantada", lambda c: (c[2],) * 3, folder, True))
    mat = es.cv.material("Encantada_Mat", *maps)
    obs, spots, total = [], {}, 0
    finish = P(FX, FZ, FH)
    for name, m in made:
        me = m.finish(name)
        bb = [Vector([f(v.co[k] for v in me.vertices) for k in range(3)]) for f in (min, max)]
        mid = (bb[0] + bb[1]) / 2
        for v in me.vertices:
            v.co -= mid
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.location = mid
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        total += tris
        size = bb[1] - bb[0]
        rel = mid - finish if name.startswith("Santuario") else mid
        spots[name] = {"centro": [round(-rel.x, 4), round(rel.z, 4), round(rel.y, 4)], "medida": [round(size.x, 3), round(size.z, 3), round(size.y, 3)]}
        print("ENC", name, "tris", tris, "medida", [round(v, 1) for v in spots[name]["medida"]], "centro", [round(v, 1) for v in spots[name]["centro"]])
        obs.append(ob)
    print("ENC total", total, "piezas", len(obs), "caja", [round(v, 2) for v in (X0, X1, Z0, Z1)], "colores", len(CELLS))
    return obs, spots


LIGHTS = [  # x, h, z, color, alcance, brillo: pocas luces suaves (el brillo lo dan los cristales)
    (GIANT[0] - 2, 2, GIANT[1], (190, 120, 255), 34, 0.9),
    (GIANT[0], -30, GIANT[1] - 4, (168, 85, 247), 26, 0.7),
    (0, -6, 0, (210, 170, 255), 30, 0.5),
    (PLAT[1][0], PLAT[1][1] - 3, PLAT[1][2], (101, 245, 237), 16, 0.6),
    (PLAT[4][0], PLAT[4][1] - 3, PLAT[4][2], (190, 120, 255), 18, 0.6),
    (PLAT[BRIDGE[1] - 1][0], PLAT[BRIDGE[1] - 1][1] - 2, PLAT[BRIDGE[1] - 1][2], (216, 164, 255), 18, 0.7),
]


def render(folder, obs):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
    sc.render.resolution_x, sc.render.resolution_y = 1600, 540
    world = bpy.data.worlds.new("Cueva")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.03, 0.09, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 3.0
    sc.world = world
    for x, h, z, col, rng, br in LIGHTS + [(FX, FH + 3, FZ, (255, 190, 90), 20, 1.5), (FX, FH + 14, FZ + 7, (85, 245, 255), 20, 1.0)]:
        ld = bpy.data.lights.new("L", 'POINT')
        ld.color, ld.energy = [c / 255 for c in col], br * rng * rng * 12
        lo = bpy.data.objects.new("L", ld)
        lo.location = P(x, z, h)
        sc.collection.objects.link(lo)
    cam = bpy.data.cameras.new("Cam")
    cam.lens = 18
    co = bpy.data.objects.new("Cam", cam)
    co.location = P(1, -9, -6)
    target = P(-10, 80, -9)
    co.rotation_euler = (target - co.location).to_track_quat('-Z', 'Y').to_euler()
    sc.collection.objects.link(co)
    sc.camera = co
    sc.render.filepath = os.path.join(folder, "Encantada_previa.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    for _ob in list(bpy.data.objects):
        bpy.data.objects.remove(_ob)
    _obs, _spots = build(_args[0])
    if "render" in _args:
        render(_args[0], _obs)
    if "export" in _args:
        with open(os.path.join(_args[0], "Encantada_Lugares.json"), "w") as f:
            stops = [("Enc_Inicio", START, 24.0)] + [("Enc_P%d" % (i + 1), p[:3], p[3]) for i, p in enumerate(PLAT)] + [("Enc_Meta", FINISH, 24.0)]
            json.dump({"piezas": _spots, "cajas": {n: [*p, s] for n, p, s in stops},
                       "luces": [[x, h, z, list(c), r, b] for x, h, z, c, r, b in LIGHTS]}, f, indent=1)
        for ob in _obs:
            ob.location = (0, 0, 0)
        bpy.ops.object.select_all(action='DESELECT')
        for ob in _obs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = _obs[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(_args[0], "Encantada_Kit.fbx"), use_selection=True, object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL',
                                 bake_space_transform=True, axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE', mesh_smooth_type='FACE',
                                 add_leaf_bones=False)
        print("FBX", len(_obs))
