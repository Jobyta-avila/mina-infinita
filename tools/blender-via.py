"""Vía de tren rota: la caverna del parkour del Pozo 1 como mina abandonada. Via_P1..P8, Via_Inicio, Via_Meta, Via_Pared_NN...

Correr sobre una COPIA de modelos.blend (usa blender-estatuas.py):
    blender -b copia.blend -P tools/blender-via.py -- <carpeta de salida> [export]
Escribe PaletaVia.png, MascaraVia.png y RugosidadVia.png; con "export", también Via_Kit.fbx y Via_Lugares.json (dónde va el
centro de cada pieza respecto del origen del recorrido, y los faroles que dan luz).

Todo se calcula en las coordenadas de shared/ParkourCourses: X, Z y altura H, con el origen en el centro del pozo, en la cara de
abajo de la capa 30. En Blender quedan como (-X, Z, H). Las piezas se colocan sin girar.
Lo que se pisa es la caja del juego: la cara de arriba de cada pieza tiene que coincidir con ella. Nada de esto choca.
Ver "Diseño técnico - Vía rota del parkour del Pozo 1".
"""
import bpy, importlib.util, json, math, os, random, re, sys
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("estatuas", os.path.join(HERE, "blender-estatuas.py"))
es = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(es)
UP, V2 = es.UP, lambda x, y: Vector((x, y))
SEED = 31
LIFT = 0.05                        # la cara que se ve queda apenas sobre la caja


# ---------------------------------------------------------------- recorrido (se lee del juego)
def course():
    text = open(os.path.join(HERE, "..", "src", "shared", "ParkourCourses.luau"), encoding="utf-8").read()
    text = text[text.index("[1] = {"):text.index("[2] = {")]
    num = r"(-?[\d.]+)"
    fin = re.search(r"finish = \{ x = %s, y = %s, z = %s" % (num, num, num), text)
    pts = re.findall(r"\{ x = %s, y = %s, z = %s, size = %s" % (num, num, num, num), text)
    return [tuple(map(float, p)) for p in pts], tuple(map(float, fin.groups()))


PLAT, FINISH = course()
START = (0.0, -16.0, 0.0)
# caras interiores de la caja de la caverna, como en ParkourService.buildCavern
_xs = [(-12, 12), (FINISH[0] - 12, FINISH[0] + 12)] + [(p[0] - p[3] / 2, p[0] + p[3] / 2) for p in PLAT]
_zs = [(-12, 12), (FINISH[2] - 12, FINISH[2] + 12)] + [(p[2] - p[3] / 2, p[2] + p[3] / 2) for p in PLAT]
X0, X1 = max(min(a for a, _ in _xs) - 16, -61) + 2, min(max(b for _, b in _xs) + 16, 61) - 2
Z0, Z1 = min(a for a, _ in _zs) - 14, max(b for _, b in _zs) + 14
BOTTOM = -84.0
ROUTE = [START] + [p[:3] for p in PLAT] + [FINISH]


def P(x, z, h):
    return Vector((-x, z, h))


# ---------------------------------------------------------------- paleta: 16 columnas x 8 filas
CELLS = []


def tones(*colors, glow=0, rough=215):
    first = len(CELLS)
    CELLS.extend((c, glow, rough) for c in colors)
    return tuple(((first + k) // 16, (first + k) % 16) for k in range(len(colors)))


def deeper(trio, k):
    """Los mismos colores más hondos: menos luz y más morado."""
    to = (13, 11, 22)
    return tones(*[tuple(round(to[i] + (CELLS[r * 16 + c][0][i] - to[i]) * k) for i in range(3)) for r, c in trio], rough=230)


EARTH = tones((152, 104, 84), (124, 82, 70), (92, 60, 58))
SAND = tones((224, 184, 142), (196, 150, 116), (156, 112, 94))
TERRA = tones((178, 108, 88), (150, 86, 76), (116, 66, 66))
MAUVE = tones((158, 136, 162), (132, 112, 140), (102, 86, 114))
PLUM = tones((130, 116, 154), (106, 94, 130), (80, 70, 104))
DEEP = [deeper(PLUM, k) for k in (0.66, 0.4, 0.2, 0.05)]
WOOD = tones((204, 148, 96), (166, 112, 70), (120, 78, 52))
OLD = tones((178, 136, 104), (146, 104, 78), (106, 74, 60))
WOODS = [WOOD] + [deeper(WOOD, k) for k in (0.66, 0.4, 0.2, 0.06)]
IRON = tones((104, 106, 128), (74, 76, 96), (48, 50, 68), rough=130)
RAIL = tones((192, 196, 212), (146, 148, 168), (102, 102, 124), rough=90)
RUST = tones((196, 112, 72), (156, 84, 58), (112, 60, 48))
COPPER = tones((255, 176, 104), (240, 128, 58), (182, 84, 42), glow=45, rough=90)
ORE = tones((232, 242, 252), (180, 196, 220), (120, 134, 164), glow=20, rough=70)
SLAB = tones((164, 152, 182), (146, 133, 164), (126, 113, 144))
GOLD = tones((255, 204, 98), (240, 160, 52), (186, 108, 40), rough=90)
JOINT, BLACK = tones((62, 54, 80), (11, 9, 18))
GLASS = tones((255, 236, 170), (255, 206, 112), glow=230, rough=90)
MOSS = tones((132, 182, 92), (98, 150, 78), (66, 110, 66))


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


class Turned:
    """Malla que gira y mueve lo que recibe (para la vagoneta)."""
    def __init__(self, m, matrix):
        self.m, self.M, self.R = m, matrix, matrix.to_3x3()

    def face(self, points, tone, toward):
        return self.m.face([self.M @ p for p in points], tone, self.R @ toward)


def level(h):
    """Qué tan hondo está, para oscurecer: 0 arriba, 4 en lo más negro."""
    return 0 if h > -29 else 1 if h > -41 else 2 if h > -53 else 3 if h > -66 else 4


wood = lambda h, old=False: OLD if old and h > -29 else WOODS[level(h)]
stone = lambda h: PLUM if h > -29 else DEEP[level(h) - 1]


# ---------------------------------------------------------------- piezas sueltas
def bar(m, a, b, w, t, tn, cap=True, up=UP):
    """Viga de sección w (a lo ancho) por t (a lo alto)."""
    d = (b - a).normalized()
    s = d.cross(up) if abs(d.dot(up)) < 0.97 else d.cross(Vector((0, 1, 0)))
    s = s.normalized()
    u = s.cross(d).normalized()
    ring = lambda c: [c + s * x * w / 2 + u * y * t / 2 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    r0, r1 = ring(a), ring(b)
    for k, n in enumerate((-u, s, u, -s)):
        j = (k + 1) % 4
        m.face([r0[k], r0[j], r1[j], r1[k]], es.shade(tn, n), n)
    if cap:
        m.face(r0, tn[0], -d)
        m.face(r1, tn[0], d)


def timber(m, a, b, w, cap=True, old=False):
    """Viga larga, cortada en tramos para que se oscurezca al bajar."""
    n = max(1, math.ceil(abs(b.z - a.z) / 9))
    for k in range(n):
        p, q = a.lerp(b, k / n), a.lerp(b, (k + 1) / n)
        bar(m, p, q, w, w, wood((p.z + q.z) / 2, old), cap and (k == 0 or k == n - 1))


def clip(poly, n, d):
    out = []
    for i, b in enumerate(poly):
        a = poly[i - 1]
        da, db = n.dot(a) - d, n.dot(b) - d
        if (da >= 0) != (db >= 0):
            out.append(a + (b - a) * (da / (da - db)))
        if db >= 0:
            out.append(b)
    return out


def square(c, half, cut=0.0):
    h, k = half, half - cut
    pts = [(-k, -h), (k, -h), (h, -k), (h, k), (k, h), (-k, h), (-h, k), (-h, -k)] if cut else [(-h, -h), (h, -h), (h, h), (-h, h)]
    return [c + V2(x, y) for x, y in pts]


def prism(m, poly, top, thick, tn, side=None, bottom=False):
    """Tabla o losa: polígono (x, z) con la cara de arriba en `top`."""
    if len(poly) < 3:
        return
    mid = sum(poly, V2(0, 0)) / len(poly)
    up, dn = [P(p.x, p.y, top) for p in poly], [P(p.x, p.y, top - thick) for p in poly]
    m.face(up, tn, UP)
    for i in range(len(poly)):
        j = (i + 1) % len(poly)
        out = (up[i] + up[j]) / 2 - P(mid.x, mid.y, top)
        m.face([up[i], up[j], dn[j], dn[i]], side or tn, out)
    if bottom:
        m.face(dn, side or tn, -UP)


def shrink(poly, gap):
    mid = sum(poly, V2(0, 0)) / len(poly)
    return [p + (mid - p).normalized() * min(gap * 1.4, (mid - p).length * 0.4) for p in poly]


def rails(m, box, c, d, top, ends=(0.5, 0.5), gauge=3.4, sleepers=True):
    """Dos rieles que cruzan el cuadro `box` en la dirección d; las puntas salen un poco y se doblan."""
    s = V2(-d.y, d.x)
    for side in (-1, 1):
        o = c + s * gauge / 2 * side
        ts = []
        for p, q in zip(box, box[1:] + box[:1]):                                   # dónde corta al borde del cuadro
            e = q - p
            den = d.x * e.y - d.y * e.x
            if abs(den) > 1e-6:
                w = p - o
                t, k = (w.x * e.y - w.y * e.x) / den, (w.x * d.y - w.y * d.x) / den
                if -1e-6 <= k <= 1 + 1e-6:
                    ts.append(t)
        if len(ts) < 2:
            continue
        a, b = min(ts), max(ts)
        at = lambda t, h: P(o.x + d.x * t, o.y + d.y * t, h)
        z = top + 0.13
        bar(m, at(a, z), at(b, z), 0.3, 0.26, RAIL if side > 0 else RAIL)
        for t, sign, ln in ((a, -1, ends[0]), (b, 1, ends[1])):
            if ln:
                ln *= 1.0 if side > 0 else 0.55
                k1, k2 = at(t + sign * ln, z - 0.1 * ln), at(t + sign * ln * 1.8, z - 0.75 * ln)
                bar(m, at(t, z), k1, 0.3, 0.26, RAIL, False)
                bar(m, k1, k2, 0.3, 0.26, RUST)


def deck(m, rnd, c, half, d, top, width=1.28):
    """Piso de tablas cruzadas a la vía, cortadas justo en el borde del cuadro."""
    box, s = square(c, half), V2(-d.y, d.x)
    t = -half * 1.5
    k = 0
    while t < half * 1.5:
        w = width * rnd.uniform(0.85, 1.15)
        poly = clip(clip(box, d, d.dot(c) + t + 0.04), -d, -(d.dot(c) + t + w - 0.04))
        area = len(poly) > 2 and sum(poly[i - 1].x * poly[i].y - poly[i].x * poly[i - 1].y for i in range(len(poly))) / 2
        if area and abs(area) > 0.25:
            tn = (WOOD, OLD, WOOD, OLD, WOOD)[k % 5] if rnd.random() < 0.8 else OLD
            prism(m, poly, top - rnd.uniform(0, 0.04), 0.42, tn[rnd.choice((0, 0, 1))], tn[2])
            k += 1
        t += w


def edge_beams(m, c, half, top, w=0.7):
    h = half - w / 2
    for a, b in (((-h, -h), (h, -h)), ((-h, h), (h, h)), ((-h, -h), (-h, h)), ((h, -h), (h, h)), ((0, -h), (0, h))):
        bar(m, P(c.x + a[0], c.y + a[1], top - 0.42 - w / 2), P(c.x + b[0], c.y + b[1], top - 0.42 - w / 2), w, w, WOOD)


def corner_irons(m, c, half, top):
    for x in (-1, 1):
        for z in (-1, 1):
            q = c + V2(x, z) * half
            bar(m, P(q.x - x * 1.1, q.y + z * 0.04, top - 0.62), P(q.x + x * 0.06, q.y + z * 0.04, top - 0.62), 0.12, 0.62, IRON)
            bar(m, P(q.x + x * 0.04, q.y - z * 1.1, top - 0.62), P(q.x + x * 0.04, q.y + z * 0.06, top - 0.62), 0.12, 0.62, IRON)


def tower(m, rnd, c, top, half=3.2, spread=0.055, step=9.5, skip=0.16, w=0.85, bottom=BOTTOM):
    """Torre de caballete que se abre al bajar y se pierde en lo oscuro."""
    at = lambda x, z, h: P(c.x + x * (half + (top - h) * spread), c.y + z * (half + (top - h) * spread), h)
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for x, z in corners:
        timber(m, at(x, z, top), at(x, z, bottom), w, cap=False, old=(x * z > 0))
    h, k = top - 1.0, 0
    while h - step > bottom:
        low = h - step
        deep = level(h) >= 3
        for i in range(4):
            a, b = corners[i], corners[(i + 1) % 4]
            if not (k and rnd.random() < skip * 0.5):
                timber(m, at(*a, h), at(*b, h), w * 0.72, cap=False)
            if deep:
                continue
            if rnd.random() > skip:                                                # una cruz por cara; algunas se cayeron
                timber(m, at(*a, h - 0.3), at(*b, low + 0.3), w * 0.45, cap=False, old=True)
            if rnd.random() > skip:
                timber(m, at(*b, h - 0.3), at(*a, low + 0.3), w * 0.45, cap=False)
            elif k < 2:                                                            # media tabla que quedó colgando
                p = at(*b, h - 0.3)
                timber(m, p, p.lerp(at(*a, low + 0.3), 0.4) - UP * 1.8, w * 0.45, old=True)
        h, k = low, k + 1


def pinnacle(m, rnd, c, half, top, prof, count=12, rough=0.1):
    """Columna de roca: arriba calza con el cuadro de la caja y baja irregular. `prof`: [(cuánto baja, radio)]."""
    a = [math.pi / 4 + k * math.tau / count for k in range(count)]
    reach = [half / max(abs(math.cos(t)), abs(math.sin(t))) for t in a]
    rows = [[P(c.x + math.cos(t) * r, c.y + math.sin(t) * r, top) for t, r in zip(a, reach)]]
    rows.append([P(c.x + math.cos(t) * r * 0.985, c.y + math.sin(t) * r * 0.985, top - 0.9) for t, r in zip(a, reach)])
    for i, (down, r) in enumerate(prof):
        mix = max(0.0, 0.75 - i * 0.4)
        ring = []
        for t, q in zip(a, reach):
            g = (q * mix * r / half + r * (1 - mix)) * rnd.uniform(1 - rough, 1 + rough)
            ring.append(P(c.x + math.cos(t) * g, c.y + math.sin(t) * g, top - down + rnd.uniform(-0.12, 0.12) * min(down, 7)))
        rows.append(ring)
    for i, (r0, r1) in enumerate(zip(rows, rows[1:])):
        mid = sum(r0 + r1, Vector()) / (2 * count)
        tn = MAUVE if i < 1 else stone(mid.z)
        for k in range(count):
            j = (k + 1) % count
            q = [r0[k], r0[j], r1[j], r1[k]]
            out = sum(q, Vector()) / 4 - mid
            out.z = 0
            for tri in (((0, 1, 2), (0, 2, 3)) if (k + i) % 2 else ((0, 1, 3), (1, 2, 3))):
                pts = [q[v] for v in tri]
                n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
                if n.length < 1e-6:
                    continue
                n = n if n.dot(out) > 0 else -n
                m.face(pts, es.shade(tn, n) if i else tn[(k + (0 if i else 1)) % 2], out)
    return rows


def spot(rows, rnd, c, down0, down1, top):
    """Un punto cualquiera sobre la columna, entre dos alturas, y hacia dónde mira."""
    h, t = top - rnd.uniform(down0, down1), rnd.uniform(0, math.tau)
    return side_point(rows, c, h, t)


def side_point(rows, c, h, t):
    n = len(rows[0])
    k = int(((t - math.pi / 4) % math.tau) / math.tau * n) % n
    best = None
    for r0, r1 in zip(rows, rows[1:]):
        a, b = (r0[k] + r0[(k + 1) % n]) / 2, (r1[k] + r1[(k + 1) % n]) / 2
        if a.z >= h >= b.z:
            best = a.lerp(b, (a.z - h) / max(a.z - b.z, 1e-3))
    best = best or (rows[1][k] + rows[1][(k + 1) % n]) / 2
    out = best - P(c.x, c.y, best.z)
    return best, out.normalized()


def copper(m, rnd, rows, c, top, count):
    """Pepitas de cobre en diagonal alrededor de la columna."""
    start = rnd.uniform(0, math.tau)
    for k in range(count):
        t = start + k * math.tau / count * 1.5 + rnd.uniform(-0.15, 0.15)
        p, out = side_point(rows, c, top - 1.7 - (k * 2.3) % 8.5, t)
        s = rnd.uniform(0.45, 0.85)
        es.boulder(m, rnd, p - out * s * 0.25, (s, s, s * 0.9), COPPER, 9, 0.16)
        if k % 2 == 0:
            q = p + UP.cross(out) * s * 1.2 - UP * 0.4
            es.boulder(m, rnd, q - out * s * 0.2, (s * 0.55,) * 3, COPPER, 8, 0.16)


def iron_shards(m, rnd, rows, c, top, count):
    """Racimos de astillas de hierro en los costados, por debajo de donde se pisa."""
    start = rnd.uniform(0, math.tau)
    for k in range(count):
        t = start + k * math.tau / count + rnd.uniform(-0.2, 0.2)
        p, out = side_point(rows, c, top - 2.0 - (k * 2.9) % 7.5, t)
        side = UP.cross(out)
        for q in range(3):
            d = out + side * (q - 1) * 0.65 - UP * rnd.uniform(0.1, 0.5) * (1 if q != 1 else -0.2)
            ln = rnd.uniform(1.3, 2.0) * (1.25 if q == 1 else 0.8)
            es.crystal(m, p - out * 0.3, d, 0.3 if q == 1 else 0.22, ln, ORE, ORE[0], sides=5, spin=rnd.random())


def paved(m, rnd, box, c, cell, top, spin, keep=(), base=True):
    """Losas irregulares dentro del cuadro. `keep`: semiplanos que dejan libre la vía."""
    if base:
        prism(m, box, top - 0.14, 0.5, JOINT, MAUVE[1])
    n = int(16 / cell) + 2
    R = Matrix.Rotation(spin, 2)
    grid = {(i, j): c + R @ V2((i + rnd.uniform(-0.17, 0.17)) * cell + (j % 2) * cell * 0.4, (j + rnd.uniform(-0.12, 0.12)) * cell)
            for i in range(-n, n + 2) for j in range(-n, n + 2)}
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            q = [grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]]
            for half in keep or (None,):
                poly = clip(q, *half) if half else q
                for a, b in zip(box, box[1:] + box[:1]):
                    e = (b - a).normalized()
                    nrm = V2(-e.y, e.x)
                    nrm = nrm if nrm.dot(c - a) > 0 else -nrm
                    if len(poly) > 2:
                        poly = clip(poly, nrm, nrm.dot(a))
                if len(poly) > 2:
                    area = abs(sum(poly[k - 1].x * poly[k].y - poly[k].x * poly[k - 1].y for k in range(len(poly)))) / 2
                    if area > 0.4:
                        prism(m, shrink(poly, 0.07), top - rnd.uniform(0, 0.03), 0.16, SLAB[rnd.choice((0, 1, 1, 2))], MAUVE[2])


def tied_track(m, rnd, box, c, d, top, ends, gauge=3.4):
    """Durmientes sobre piedra y la vía encima."""
    s = V2(-d.y, d.x)
    reach = max((p - c).length for p in box)
    prism_band = clip(clip(box, s, s.dot(c) - gauge / 2 - 1.25), -s, -s.dot(c) - gauge / 2 - 1.25)
    prism(m, prism_band, top - 0.1, 0.3, EARTH[1], EARTH[2])
    t = -reach
    while t < reach:
        w = 0.8 * rnd.uniform(0.9, 1.15)
        ln = gauge / 2 + rnd.uniform(0.75, 1.1)
        poly = clip(clip(clip(clip(box, d, d.dot(c) + t), -d, -(d.dot(c) + t + w)), s, s.dot(c) - ln), -s, -s.dot(c) - ln)
        if len(poly) > 2 and max((p - q).length for p in poly for q in poly) > 2.5:
            tn = rnd.choice((WOOD, OLD))
            prism(m, poly, top, 0.14, tn[rnd.choice((0, 1))], tn[2])
        t += 1.75
    rails(m, box, c, d, top, ends, gauge)


def chain(m, a, b):
    """Cadena de eslabones."""
    d = (b - a).normalized()
    s = d.cross(Vector((0.3, 1, 0))).normalized()
    u = d.cross(s)
    n = max(1, round((b - a).length / 0.8))
    ln = (b - a).length / n
    for k in range(n):
        o, v = a + d * ln * (k + 0.5), s if k % 2 else u
        e = [o - d * ln * 0.62, o + v * 0.17, o + d * ln * 0.62, o - v * 0.17]
        for p, q in zip(e, e[1:] + e[:1]):
            bar(m, p, q, 0.1, 0.1, IRON, False, up=d.cross(v))


def lantern(m, at, hang):
    """Farol de mina como los del spawn: techo oscuro, aro dorado y vidrio encendido. `at` es el centro del vidrio."""
    es.rod(m, at + UP * 1.4, at + UP * hang, 0.09, 0.09, IRON, 4)
    es.lathe(m, [(0.95, 0.62), (1.0, 0.75), (0.5, 1.15), (0.14, 1.5)], [GOLD, IRON, IRON], 6, at=at)
    es.lathe(m, [(0.5, -0.62), (0.68, 0.62)], [(GLASS[0], GLASS[1], GLASS[1])], 6, at=at)
    es.lathe(m, [(0.2, -0.95), (0.62, -0.78), (0.6, -0.6)], [IRON, GOLD], 6, at=at)
    for k in range(6):
        a = math.pi / 6 + k * math.tau / 6
        bar(m, at + es.polar(a, 0.54, -0.62), at + es.polar(a, 0.72, 0.62), 0.1, 0.1, IRON, False)


def cart(m, rnd, M, ore=COPPER, load=9):
    """Vagoneta: caja de madera con cantos de hierro, cuatro ruedas y carga. Origen entre las ruedas, a lo largo de Y."""
    t = Turned(m, M)
    lo, hi = 1.0, 3.3
    ring = lambda a, b, z: [Vector((x * a, y * b, z)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    out0, out1, in1, in0 = ring(1.25, 1.9, lo), ring(1.75, 2.55, hi), ring(1.55, 2.35, hi), ring(1.2, 1.8, lo + 0.5)
    sides = (Vector((0, -1, 0)), Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((-1, 0, 0)))
    for k, n in enumerate(sides):
        j = (k + 1) % 4
        for q, tn in ((0, WOOD), (1, OLD), (2, WOOD)):                             # tres tablas por lado
            a, b = q / 3 + 0.012, (q + 1) / 3 - 0.012
            t.face([out0[k].lerp(out1[k], a), out0[j].lerp(out1[j], a), out0[j].lerp(out1[j], b), out0[k].lerp(out1[k], b)], tn[1 if k % 2 else 0], n)
        t.face([p - n * 0.04 for p in (out0[k], out0[j], out1[j], out1[k])], IRON[2], n)                   # lo que se ve entre tabla y tabla
        t.face([in0[k], in0[j], in1[j], in1[k]], WOOD[2], -n)
        bar(t, out1[k] + UP * 0.05, out1[j] + UP * 0.05, 0.3, 0.3, IRON)           # canto de arriba
        bar(t, out0[k], out1[k] + UP * 0.1, 0.3, 0.3, IRON)                        # esquinas
    t.face(out0, IRON[2], -UP)
    t.face(in0, WOOD[2], UP)
    for y in (-1.25, 1.25):
        es.rod(t, Vector((-1.7, y, 0.62)), Vector((1.7, y, 0.62)), 0.14, 0.14, IRON, 5)
        for x in (-1, 1):
            es.rod(t, Vector((x * 1.5, y, 0.62)), Vector((x * 1.78, y, 0.62)), 0.66, 0.66, RUST, 9, cap=(True, True))
            es.rod(t, Vector((x * 1.78, y, 0.62)), Vector((x * 1.9, y, 0.62)), 0.26, 0.2, IRON, 6, cap=(False, True))
    for k in range(load):
        a, q = k * 2.4, 0.35 * math.sqrt(k)
        s = rnd.uniform(0.55, 0.85)
        es.boulder(t, rnd, (math.cos(a) * q, math.sin(a) * q * 1.6, hi - 0.15 + 0.5 * (1 - q)), (s, s, s * 0.85), ore if k % 3 else PLUM, 9, 0.14)


# ---------------------------------------------------------------- plataformas, inicio y meta
def heading(i):
    """Hacia dónde va la vía en la parada i (0 = inicio): entre de dónde se llega y a dónde se sale."""
    a, b = ROUTE[max(i - 1, 0)], ROUTE[min(i + 1, len(ROUTE) - 1)]
    return V2(b[0] - a[0], b[2] - a[2]).normalized()


def platform(i):
    x, h, z, size = PLAT[i - 1]
    c, half, d, top = V2(x, z), size / 2, heading(i), h + LIFT
    box = square(c, half)

    def make(m, rnd):
        if i <= 3:                                                                 # madera
            prism(m, square(c, half - 0.06), top - 0.3, 0.12, WOODS[1][2], bottom=True)      # fondo oscuro: no se ve el abismo entre tablas
            deck(m, rnd, c, half, d, top)
            rails(m, box, c, d, top, (0.6, 0.7))
            edge_beams(m, c, half, top)
            corner_irons(m, c, half, top)
            if i == 3:                                                             # su torre se partió: cuelga del techo
                tower(m, rnd, c, top - 12.5, half=3.6, skip=0.5)
                s = V2(-d.y, d.x)
                for q in (s, -s):
                    e = c + q * (half - 0.25) / max(abs(q.x), abs(q.y))
                    chain(m, P(e.x, e.y, top - 0.2), P(e.x, e.y, -1.4))
                for k in (-1, 1):                                                  # patas rotas bajo el piso
                    p = P(x + k * 3.1, z - k * 3.1, top - 0.9)
                    timber(m, p, p - UP * rnd.uniform(4.5, 6.5) + Vector((k * 0.5, 0.4, 0)), 0.85)
            else:
                tower(m, rnd, c, top - 1.1)
            return
        rows = pinnacle(m, rnd, c, half, top - 0.1, [(3.4, 3.7), (8, 3.0), (15, 2.7), (24, 3.5), (34, 4.2), (46, 5.2), (60, 6.2), (top - BOTTOM, 7.5)])
        s, g = V2(-d.y, d.x), 3.4 / 2 + 1.25
        paved(m, rnd, box, c, 2.3, top, math.atan2(d.y, d.x), ((s, s.dot(c) + g), (-s, -s.dot(c) + g)))
        tied_track(m, rnd, box, c, d, top, (0.6, 0.7))
        if i <= 6:
            copper(m, rnd, rows, c, top, 9)
        else:
            iron_shards(m, rnd, rows, c, top, 7)
        for k in range(2):                                                         # puntales de madera contra la roca
            t = math.atan2(d.y, d.x) + math.pi / 2 + k * math.pi
            a, out = side_point(rows, c, top - 11, t)
            e = c + V2(math.cos(t), math.sin(t)) * (half - 0.5) / max(abs(math.cos(t)), abs(math.sin(t)))
            timber(m, a - out * 0.3, P(e.x, e.y, top - 1.0), 0.6, old=k == 0)
    return make


def big_stop(spot_, d, ore_fn, until=None):
    """Inicio y meta: terraza de losas de 24 con la vía cruzándola, sobre una columna ancha de roca.
    `until`: Z donde termina la vía (en la meta, antes del portal); de ahí en adelante sigue el enlosado."""
    x, h, z = spot_
    c, half, top = V2(x, z), 12.0, h + LIFT

    def make(m, rnd):
        box, s = square(c, half), V2(-d.y, d.x)
        rows = pinnacle(m, rnd, c, half, top - 0.1, [(4, 11.4), (10, 9.4), (19, 8.2), (30, 9.0), (43, 10.2), (58, 11.5), (top - BOTTOM, 13)], 16, 0.09)
        g = 3.4 / 2 + 1.25
        paved(m, rnd, box, c, 3.2, top, math.atan2(d.y, d.x), ((s, s.dot(c) + g), (-s, -s.dot(c) + g)))
        if until is None:
            tied_track(m, rnd, box, c, d, top, (0.9, 0.9))
        else:
            tied_track(m, rnd, clip(box, V2(0, -1), -until), c, d, top, (0.9, 0))
            rest = clip(clip(clip(box, V2(0, 1), until), s, s.dot(c) - g), -s, -s.dot(c) - g)
            paved(m, rnd, rest, sum(rest, V2(0, 0)) / len(rest), 3.2, top, 0, base=False)
        ore_fn(m, rnd, rows, c, top)
        for k in range(8):                                                         # musgo en el borde, sin subir a lo que se pisa
            p, out = side_point(rows, c, top - 0.75, rnd.uniform(0, math.tau))
            es.boulder(m, rnd, p - out * 0.3, (rnd.uniform(0.8, 1.5), rnd.uniform(0.8, 1.5), 0.38), MOSS, 9, 0.12)
    return make


# ---------------------------------------------------------------- paredes
# de arriba abajo: hasta dónde baja, cuánto sale arriba y abajo, tono, si es repisa
LAYERS = (
    (-4.6, 2.9, 2.0, EARTH, False), (-6.0, 3.1, 3.3, SAND, True), (-13.2, 1.4, 2.1, TERRA, False), (-14.8, 3.1, 3.3, MAUVE, True),
    (-24.5, 1.6, 2.7, PLUM, False), (-26.3, 4.1, 4.4, MAUVE, True), (-38.0, 2.2, 3.5, DEEP[0], False), (-40.0, 5.0, 5.2, DEEP[0], True),
    (-53.0, 3.0, 4.6, DEEP[1], False), (-66.0, 4.8, 6.2, DEEP[2], False), (BOTTOM, 6.2, 7.0, DEEP[3], False),
)
R = 9.0
STEP, SEGMENTS = 5.2, 12


def outline():
    pts = []
    for (x, z), (a, b) in (((X0, Z0), ((0, 1), (1, 0))), ((X1, Z0), ((-1, 0), (0, 1))), ((X1, Z1), ((0, -1), (-1, 0))), ((X0, Z1), ((1, 0), (0, -1)))):
        p, p0, p1 = V2(x, z), V2(x + a[0] * R, z + a[1] * R), V2(x + b[0] * R, z + b[1] * R)
        pts += [p0.lerp(p, t).lerp(p.lerp(p1, t), t) for t in [k / 8 for k in range(9)]]
    out, carry = [], 0.0
    for a, b in zip(pts, pts[1:] + pts[:1]):
        ln, s = (b - a).length, carry
        while s < ln:
            out.append(a.lerp(b, s / ln))
            s += 0.5
        carry = s - ln
    return out


TRACK = outline()
LEN = len(TRACK) * 0.5


def along(u):
    f = (u % LEN) * 2
    i = int(f) % len(TRACK)
    return TRACK[i].lerp(TRACK[(i + 1) % len(TRACK)], f - int(f))


def inward(u):
    t = (along(u + 1.5) - along(u - 1.5)).normalized()
    n = V2(-t.y, t.x)
    c = V2((X0 + X1) / 2, (Z0 + Z1) / 2)
    return n if n.dot(c - along(u)) > 0 else -n


def at(u, o, h):
    p = along(u) + inward(u) * o
    return P(p.x, p.y, h)


def facing(u):
    n = inward(u)
    return P(n.x, n.y, 0)


u_of = lambda x, z: min(range(len(TRACK)), key=lambda i: (TRACK[i] - V2(x, z)).length) * 0.5


def wave(rnd, size):
    n = max(3, round(LEN / size))
    v = [rnd.uniform(-1, 1) for _ in range(n)]

    def f(u):
        x = (u % LEN) / LEN * n
        i, t = int(x) % n, x - int(x)
        t = t * t * (3 - 2 * t)
        return v[i] * (1 - t) + v[(i + 1) % n] * t
    return f


TUNNELS = [(2.0, Z0, True), (FINISH[0], Z1, True), (X0, 34.0, False), (X1, 96.0, False)]     # (x, z, si lleva la vía)


def walls(parts, where, rnd):
    bulge, bump, dip = wave(rnd, 23), wave(rnd, 8), wave(rnd, 31)
    own, wob = [wave(rnd, 9) for _ in LAYERS], [wave(rnd, 14) for _ in LAYERS]
    n = round(LEN / STEP)
    us = [(i + rnd.uniform(-0.25, 0.25)) * LEN / n for i in range(n)]
    mouths = [u_of(x, z) for x, z, _ in TUNNELS]

    def calm(u, k):                                                                # alrededor de un túnel la pared va pareja
        return min(1.0, min(min(abs(u - c), LEN - abs(u - c)) for c in mouths) / 9.0) if k < 6 else 1.0
    zs, os_ = [[0.8] * n], []
    for k, (low, o0, o1, _, shelf) in enumerate(LAYERS):
        zs.append([low + (0.9 * dip(u) + (0.5 if shelf else 0.9) * wob[k](u)) * (1 if k < len(LAYERS) - 1 else 0) for u in us])
        row = []
        for u in us:
            w = (1.5 * bulge(u) + 0.6 * bump(u) + (0.4 if shelf else 0.9) * own[k](u)) * calm(u, k)
            j = [rnd.uniform(-0.6, 0.6) * (0.4 if shelf else 1) * (0.3 + 0.7 * calm(u, k)) for _ in range(3)]
            row.append([max(0.5, v) for v in (o0 + w + j[0], (o0 + o1) / 2 + w - 0.4 + j[1], o1 + w + j[2])])
        os_.append(row)

    def skin(u, h):
        """Cuánto sale la pared en ese punto."""
        u %= LEN
        j = next((k for k, v in enumerate(us) if v > u), 0)
        i = j - 1
        t = ((u - us[i]) % LEN) / ((us[j] - us[i]) % LEN)
        mix = lambda row: row[i] * (1 - t) + row[j] * t
        for k in range(len(LAYERS)):
            hi, lo = mix(zs[k]), mix(zs[k + 1])
            if h >= lo:
                s = min(max((hi - h) / (hi - lo), 0), 1) * 2
                a, b, c = (os_[k][i][q] * (1 - t) + os_[k][j][q] * t for q in range(3))
                return a + (b - a) * s if s < 1 else b + (c - b) * (s - 1)

    def tri(m, pts, tn, nrm, side):
        a, b, c, d = pts
        base = rnd.uniform(-0.3, 0.3)
        for t in (((a, b, c), (a, c, d)) if rnd.random() < 0.5 else ((a, b, d), (b, c, d))):
            f = (t[1] - t[0]).cross(t[2] - t[0])
            if f.length < 1e-6:
                continue
            f.normalize()
            f = f if f.dot(nrm) > 0 else -f
            g = 0.9 * f.z + 1.1 * f.dot(side) + base
            m.face(list(t), tn[0 if g > 0.2 else 1 if g > -0.28 else 2], f)
    for i in range(n):
        j = (i + 1) % n
        um = (us[i] + (us[j] if j else us[j] + LEN)) / 2
        m, nrm = parts[where(um)], facing(um)
        side = UP.cross(nrm)
        for k, (_, _, _, tn, shelf) in enumerate(LAYERS):
            o, hi, lo = os_[k], zs[k], zs[k + 1]
            if k:                                                                  # piso o techo entre capas
                q = os_[k - 1]
                up = o[i][0] + o[j][0] > q[i][2] + q[j][2]
                pts = [at(us[i], q[i][2], hi[i]), at(us[j], q[j][2], hi[j]), at(us[j], o[j][0], hi[j]), at(us[i], o[i][0], hi[i])]
                t = tn[0] if up else LAYERS[k - 1][3][2]
                m.face(pts[:3], t, UP if up else -UP)
                m.face([pts[0], pts[2], pts[3]], t, UP if up else -UP)
            if shelf:
                tri(m, [at(us[i], o[i][0], hi[i]), at(us[j], o[j][0], hi[j]), at(us[j], o[j][2], lo[j]), at(us[i], o[i][2], lo[i])], tn, nrm, side)
            else:
                mid = [hi[q] + (lo[q] - hi[q]) * (0.5 + 0.2 * math.sin(q * 2.3 + k * 1.7)) for q in (i, j)]
                tri(m, [at(us[i], o[i][0], hi[i]), at(us[j], o[j][0], hi[j]), at(us[j], o[j][1], mid[1]), at(us[i], o[i][1], mid[0])], tn, nrm, side)
                tri(m, [at(us[i], o[i][1], mid[0]), at(us[j], o[j][1], mid[1]), at(us[j], o[j][2], lo[j]), at(us[i], o[i][2], lo[i])], tn, nrm, side)
    return skin


def tunnel(m, rnd, x, z, tracked):
    """Boca de túnel tapiada: marco de vigas, hueco negro y tablas cruzadas; a la de la vía le cuelgan los rieles."""
    u = u_of(x, z)
    foot, n = -16.4, facing(u)
    s = UP.cross(n)
    o = along(u)
    q = lambda a, out, h: P(o.x, o.y, foot + h) + s * a + n * out
    arch = [(-4.2, 0), (-4.2, 7.0), (-2.9, 8.8), (2.9, 8.8), (4.2, 7.0), (4.2, 0)]
    front, back = [q(a, 4.6, h) for a, h in arch], [q(a, 3.6, h) for a, h in arch]
    m.face(back, BLACK, n)
    mid = q(0, 4, 4)
    for k in range(6):
        j = (k + 1) % 6
        c = (front[k] + front[j]) / 2
        m.face([front[k], front[j], back[j], back[k]], PLUM[2], mid - c)
    ring = [(-6.6, -1.2), (-6.9, 4.0), (-6.2, 8.6), (-3.2, 11.0), (3.3, 10.8), (6.3, 8.8), (6.8, 3.6), (6.5, -1.2)]                # roca alrededor del hueco
    for k in range(len(ring) - 1):
        a, b = ring[k], ring[k + 1]
        p, r = (arch[min(max(int(round(v * 5 / 7)), 0), 5)] for v in (k, k + 1))
        pts = [q(*((a[0], 2.2, a[1]))), q(b[0], 2.2, b[1]), q(r[0], 4.7, r[1]), q(p[0], 4.7, p[1])]
        tn = TERRA if a[1] > 4 else PLUM
        m.face([pts[0], pts[1], pts[2]], tn[k % 2], n + (pts[0] - mid) * 0.1)
        m.face([pts[0], pts[2], pts[3]], tn[(k + 1) % 2], n + (pts[0] - mid) * 0.1)
    for a in (-4.5, 4.5):
        timber(m, q(a, 5.0, -0.6), q(a * 0.94, 5.0, 8.2), 1.1, old=a < 0)
        timber(m, q(a * 0.9, 5.0, 5.4), q(a * 0.42, 5.0, 7.9), 0.6)
    bar(m, q(-6.0, 5.0, 8.7), q(6.0, 5.15, 8.5), 1.2, 1.2, WOOD)
    for a, h in ((-4.5, 0.4), (4.5, 0.4), (-4.2, 8.0), (4.2, 7.9)):
        bar(m, q(a - 0.7, 5.0, h), q(a + 0.7, 5.0, h), 1.28, 0.34, IRON)
    for h, t, tn in ((1.4, 0.5, OLD), (3.6, -0.9, WOOD), (5.6, 0.7, OLD)):           # tablas clavadas
        bar(m, q(-4.9, 5.75, h - t), q(4.9, 5.75, h + t), 0.22, 0.95, tn)
    for k in range(5):                                                             # derrumbe al pie
        g = rnd.uniform(0.8, 1.5)
        es.boulder(m, rnd, q(rnd.choice((-1, 1)) * rnd.uniform(2.6, 6.4), 4.4, -0.5), (g, g * 0.9, g * 0.8), PLUM, 11, 0.12)
    bar(m, q(-5.4, 4.6, -1.0), q(5.4, 4.6, -1.0), 2.6, 1.3, MAUVE)
    if tracked:
        for a, ln in ((-1.7, 7.5), (1.7, 4.8)):
            p0, p1, p2, p3 = q(a, 4.0, 0.1), q(a, 6.4, 0.1), q(a * 1.05, 7.3, -0.9), q(a * 1.2, 7.5, -ln)
            bar(m, p0, p1, 0.32, 0.28, RAIL, False)
            bar(m, p1, p2, 0.32, 0.28, RAIL, False)
            bar(m, p2, p3, 0.32, 0.28, RUST)
        timber(m, q(-2.6, 7.3, -2.4), q(2.3, 7.5, -3.3), 0.5, old=True)            # durmiente que quedó colgado


def vein(m, rnd, skin, u, h, tn):
    """Pepitas sueltas hundidas en la pared: una grande, dos medianas y varias chicas alrededor."""
    for da, dz, s in ((0, 0, 1.15), (-2.1, 0.9, 0.75), (1.9, -1.0, 0.85), (3.9, 0.5, 0.5), (-3.7, -0.6, 0.45), (0.9, 1.7, 0.45), (-1.2, -1.7, 0.5)):
        a, z = u + da + rnd.uniform(-0.4, 0.4), h + dz + rnd.uniform(-0.3, 0.3)
        o = min(skin(a + q * 0.6 * s, z + w * 0.6 * s) for q in (-1, 1) for w in (-1, 1))
        es.boulder(m, rnd, at(a, o + s * 0.12, z), (s,) * 3, tn, 10, 0.2)


# ---------------------------------------------------------------- techo, marcos y ruinas
FRAMES = [-19.0, 16.5, 34.0, 52.0, 70.0, 88.0, 106.0, 125.0]
LAMPS = [(21.0, 16.5, -8.0), (-5.0, 34.0, -8.5), (13.5, 52.0, -8.0), (-11.0, 70.0, -8.5), (-43.5, 88.0, -8.0), (-13.5, 106.0, -8.5)]


def route_gap(x, z):
    """Distancia en planta a lo que se pisa."""
    out = []
    for (cx, _, cz), half in zip(ROUTE, [12] + [p[3] / 2 for p in PLAT] + [12]):
        out.append(math.hypot(max(abs(x - cx) - half, 0), max(abs(z - cz) - half, 0)))
    return min(out)


def ceiling(m, rnd):
    xs = sorted([X0 - 0.5, X1 + 0.5, -12, 12] + [X0 + 8, X0 + 17, X0 + 26, X0 + 35, 0, 20])
    zs = [Z0 - 0.5, Z0 + 7, -12, -4, 4, 12] + [12 + (Z1 - 12) * k / 14 for k in range(1, 14)] + [Z1 + 0.5]

    def low(x, z):
        if abs(x) <= 12 and abs(z) <= 12:
            return -0.25
        edge = min(x - X0, X1 - x, z - Z0, Z1 - z)
        return -0.5 - rnd.uniform(0, 1.3) - max(0, 1 - edge / 11) * 2.6
    g = {(i, j): P(x + (rnd.uniform(-1.6, 1.6) if x not in (xs[0], xs[-1], -12, 12) else 0), z + (rnd.uniform(-1.6, 1.6) if z not in (zs[0], zs[-1], -12, 12) else 0), low(x, z))
         for i, x in enumerate(xs) for j, z in enumerate(zs)}
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            if abs((xs[i] + xs[i + 1]) / 2) < 12 and abs((zs[j] + zs[j + 1]) / 2) < 12:
                continue                                                           # el hueco del pozo
            a, b, c, d = g[i, j], g[i + 1, j], g[i + 1, j + 1], g[i, j + 1]
            for t in ((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d)):
                f = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
                f = -f if f.z > 0 else f
                q = 1.6 * f.x + 1.2 * f.y + rnd.uniform(-0.3, 0.3)
                m.face(list(t), EARTH[0 if q > 0.35 else 1 if q > -0.25 else 2], f)
    for k in range(40):                                                            # rocas que asoman, lejos del recorrido
        x, z = rnd.uniform(X0 + 5, X1 - 5), rnd.uniform(Z0 + 5, Z1 - 5)
        if route_gap(x, z) < 7 or (abs(x) < 15 and abs(z) < 15) or min(abs(z - f) for f in FRAMES) < 2.6:
            continue
        r = rnd.uniform(0.9, 2.0)
        es.boulder(m, rnd, P(x, z, -1.2), (r, r, r * rnd.uniform(0.9, 1.9)), rnd.choice((EARTH, EARTH, TERRA)), 11, 0.14)
    for x in (-12.6, 12.6):                                                        # brocal de madera en la boca del pozo
        bar(m, P(x, -13.6, -0.75), P(x, 13.6, -0.75), 1.3, 1.5, WOOD)
        bar(m, P(-13.6, x, -0.85), P(13.6, x, -0.85), 1.3, 1.3, OLD)
        for z in (-12.6, 12.6):
            bar(m, P(x - 0.85, z, -0.8), P(x + 0.85, z, -0.8), 1.6, 1.7, IRON)


def frame(z):
    """Marco de mina: viga de pared a pared, postes y tornapuntas."""
    def make(m, rnd):
        a, b = X0 + 5.6, X1 - 5.6
        sag = [P(a - 2.5, z, -1.5), P((2 * a + b) / 3, z + rnd.uniform(-0.3, 0.3), -1.75), P((a + 2 * b) / 3, z + rnd.uniform(-0.3, 0.3), -1.75), P(b + 2.5, z, -1.5)]
        for k, (p, q) in enumerate(zip(sag, sag[1:])):
            bar(m, p, q + (q - p).normalized() * 0.25, 1.35, 1.35, WOOD if k % 2 else OLD)
        for x, sign in ((a, 1), (b, -1)):
            lean = rnd.uniform(-0.5, 0.5)
            foot = P(x - sign * 0.7, z + lean, -26.5)
            timber(m, foot, P(x, z, -2.0), 1.25, old=sign > 0)
            timber(m, P(x, z, -8.6), P(x + sign * 6.4, z, -2.1), 0.8)
            bar(m, foot + UP * 0.1 + Vector((-0.9, 0, 0)), foot + UP * 0.1 + Vector((0.9, 0, 0)), 1.9, 1.2, PLUM)
            for h in (-9.2, -2.9):
                bar(m, P(x - 0.72, z, h), P(x + 0.72, z, h), 1.44, 0.4, IRON)
    return make


def lamps(m, rnd):
    for x, z, h in LAMPS:
        lantern(m, P(x, z, h), -h - 2.2)


def ruins(m, rnd):
    """Torres que ya no sostienen nada, muy por debajo de donde se pisa, y tramos de vía caídos."""
    for x, z, top, half, d in ((-37, 12, -29, 3.6, V2(0.35, 1)), (-40, 42, -33, 3.4, V2(0.2, 1)), (12, 80, -30, 3.6, V2(-0.5, 1)), (6, 112, -27, 3.4, V2(-0.2, 1))):
        c, d = V2(x, z), d.normalized()
        tower(m, rnd, c, top, half=half, skip=0.4)
        s = V2(-d.y, d.x)
        for k in range(5):                                                         # piso inclinado con tablas que faltan
            if rnd.random() < 0.25:
                continue
            p = c + d * (k - 2) * 1.5
            w = 4.2 + rnd.uniform(-0.6, 0.5)
            lvl = wood(top, k % 2 == 0)
            bar(m, P(p.x - s.x * w, p.y - s.y * w, top + 0.5), P(p.x + s.x * w, p.y + s.y * w, top + 0.5 + rnd.uniform(-0.3, 0.3)), 1.25, 0.4, lvl)
        for side in (-1.7, 1.7):
            p = c + s * side
            pts = [P(p.x - d.x * 5, p.y - d.y * 5, top + 0.85), P(p.x + d.x * 4.5, p.y + d.y * 4.5, top + 0.85), P(p.x + d.x * 8, p.y + d.y * 8, top - 1.6),
                   P(p.x + d.x * 9.6, p.y + d.y * 9.6, top - 6.5)]
            for a, b in zip(pts, pts[1:]):
                bar(m, a, b, 0.32, 0.28, RAIL if a.z > -30 else RUST)


def hanging_cart(m, rnd):
    """Vagoneta que quedó colgada de una cadena, volcando cobre."""
    x, z, h = -19.0, 34.0, -15.5
    M = Matrix.Translation(P(x, z, h)) @ Matrix.Rotation(0.5, 4, 'Z') @ Matrix.Rotation(0.95, 4, 'X')
    cart(m, rnd, M, load=8)
    hook = M @ Vector((0, 2.5, 3.4))
    for a in (-1.5, 1.5):
        chain(m, M @ Vector((a, 2.5, 3.4)), hook + UP * 2.6)
    chain(m, hook + UP * 2.6, Vector((hook.x, hook.y, -1.9)))
    for k in range(6):
        g = rnd.uniform(0.25, 0.5)
        es.boulder(m, rnd, P(x + rnd.uniform(-1.4, 1.4), z - 3.4 + rnd.uniform(-1, 1), h - 2.5 - k * 2.6), (g, g, g), COPPER, 8, 0.15)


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


def build(folder):
    assert len(CELLS) <= 128, len(CELLS)
    maps = (image("PaletaVia", lambda c: c[0], folder, False), image("MascaraVia", lambda c: (c[1],) * 3, folder, True), image("RugosidadVia", lambda c: (c[2],) * 3, folder, True))
    mat, jobs = es.cv.material("Via_Mat", *maps), []
    start_d = (V2(PLAT[0][0], PLAT[0][2]) - V2(2, -12)).normalized()
    jobs.append(("Via_Inicio", big_stop(START, start_d, lambda m, r, rows, c, top: copper(m, r, rows, c, top, 6))))
    jobs += [("Via_P%d" % i, platform(i)) for i in range(1, len(PLAT) + 1)]
    jobs.append(("Via_Meta", big_stop(FINISH, V2(0, 1), lambda m, r, rows, c, top: iron_shards(m, r, rows, c, top, 9), FINISH[2] + 0.6)))
    jobs += [("Via_Techo", ceiling), ("Via_Faroles", lamps), ("Via_Ruinas", ruins), ("Via_Vagoneta", hanging_cart)]
    jobs += [("Via_Marco_%d" % (k + 1), frame(z)) for k, z in enumerate(FRAMES)]
    made = []
    for k, (name, fn) in enumerate(jobs):
        m = Mesh()
        fn(m, random.Random(SEED + k))
        made.append((name, m))
    parts, rnd = [Mesh() for _ in range(SEGMENTS)], random.Random(SEED + 100)
    where = lambda u: min(int((u % LEN) / LEN * SEGMENTS), SEGMENTS - 1)
    skin = walls(parts, where, rnd)
    for x, z, tracked in TUNNELS:
        tunnel(parts[where(u_of(x, z))], rnd, x, z, tracked)
    for x, z, h, tn in ((X1, 25, -9.8, COPPER), (X0, 9, -19.5, COPPER), (X1, 60, -19.5, COPPER), (X0, 62, -9.8, COPPER), (X1, 78, -9.8, ORE), (X0, 97, -10, ORE), (X1, 117, -19.5, ORE), (-8, Z1, -9.8, ORE)):
        vein(parts[where(u_of(x, z))], rnd, skin, u_of(x, z), h, tn)
    made += [("Via_Pared_%02d" % (k + 1), m) for k, m in enumerate(parts)]
    obs, spots, total = [], {}, 0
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
        spots[name] = {"centro": [round(-mid.x, 4), round(mid.z, 4), round(mid.y, 4)], "medida": [round(size.x, 3), round(size.z, 3), round(size.y, 3)]}
        print("VIA", name, "tris", tris, "medida", [round(v, 1) for v in spots[name]["medida"]], "centro", [round(v, 1) for v in spots[name]["centro"]],
              "area0", sum(p.area < 1e-6 for p in me.polygons))
        obs.append(ob)
    print("VIA total", total, "piezas", len(obs), "caja", [round(v, 2) for v in (X0, X1, Z0, Z1)], "colores", len(CELLS))
    return obs, spots


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs, _spots = build(_args[0])
    if "export" in _args:
        with open(os.path.join(_args[0], "Via_Lugares.json"), "w") as f:
            stops = [("Via_Inicio", START, 24.0)] + [("Via_P%d" % (i + 1), p[:3], p[3]) for i, p in enumerate(PLAT)] + [("Via_Meta", FINISH, 24.0)]
            json.dump({"piezas": _spots, "cajas": {n: [*p, s] for n, p, s in stops}, "faroles": [[x, h, z] for x, z, h in LAMPS]}, f, indent=1)
        for ob in _obs:
            ob.location = (0, 0, 0)
        bpy.ops.object.select_all(action='DESELECT')
        for ob in _obs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = _obs[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(_args[0], "Via_Kit.fbx"), use_selection=True, object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL',
                                 bake_space_transform=True, axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE', mesh_smooth_type='FACE',
                                 add_leaf_bones=False)
        print("FBX", len(_obs))
