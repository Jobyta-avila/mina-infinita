"""Paredes del cañón del spawn como una sola pared continua de estratos, cortada en tramos: Can_Tramo_01, 02...

Correr sobre una COPIA de modelos.blend (usa blender-fuente.py y blender-estatuas.py):
    blender -b copia.blend -P tools/blender-canon-v2.py -- <carpeta de salida> [export]
Escribe PaletaCanon.png, MascaraCanon.png y RugosidadCanon.png; con "export", también Canon_Kit.fbx y Canon_Tramos.json
(dónde va cada tramo en el lugar).

Todo se calcula en coordenadas del lugar: X, Z y la altura sobre el pasto (Y = 0.5). En Blender quedan como (-X, Z, altura).
El origen de cada tramo está a ras del pasto, sobre el trazado; se colocan sin girar.
La pared se mide con `u` (distancia por el trazado) y `o` (cuánto sale hacia la plaza; negativo = se mete).
Ver "Diseño técnico - Paredes del cañón".
"""
import bpy, importlib.util, json, math, os, random, sys
from mathutils import Vector


def _load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-%s.py" % name))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


fu, es = _load("fuente"), _load("estatuas")
cv, ar = fu.cv, fu.ar
UP = Vector((0, 0, 1))
SEED = 21
GROUND = 0.5

PALETTE = [  # (color, brillo, rugosidad)
    # morado bajo: claro, medio, sombra | morado alto: claro, medio, sombra | grieta | canto morado
    [((112, 98, 132), 0, 215), ((92, 80, 112), 0, 225), ((70, 60, 88), 0, 235), ((142, 118, 142), 0, 215), ((122, 98, 124), 0, 220),
     ((96, 76, 102), 0, 230), ((46, 36, 62), 0, 240), ((178, 156, 178), 0, 205)],
    # terracota: claro, medio, sombra | naranja: claro, medio, sombra | canto | espalda
    [((186, 104, 82), 0, 215), ((164, 86, 70), 0, 220), ((132, 66, 60), 0, 230), ((216, 138, 92), 0, 210), ((196, 116, 78), 0, 215),
     ((160, 88, 66), 0, 225), ((238, 180, 130), 0, 205), ((118, 64, 62), 0, 235)],
    # arena: clara, media, sombra | pasto: claro, medio, sombra | hoja: clara, oscura
    [((240, 212, 166), 0, 205), ((222, 186, 140), 0, 210), ((188, 146, 112), 0, 220), ((136, 198, 92), 0, 205), ((98, 168, 82), 0, 210),
     ((58, 122, 72), 0, 225), ((122, 196, 88), 0, 200), ((44, 112, 66), 0, 220)],
    # cristal (celdas de ar.crystal) | pepitas: cobre, oro, celeste | hoja media
    [((246, 208, 255), 200, 40), ((206, 136, 255), 110, 50), ((158, 84, 236), 60, 60), ((108, 50, 186), 25, 70),
     ((255, 132, 62), 110, 90), ((255, 196, 50), 120, 70), ((70, 220, 240), 130, 60), ((78, 156, 76), 0, 210)],
]
trio = lambda r, c: ((r, c), (r, c + 1), (r, c + 2))
PLUM, MAUVE, TERRA, ORANGE, SAND, GRASS = trio(0, 0), trio(0, 3), trio(1, 0), trio(1, 3), trio(2, 0), trio(2, 3)
CRACK, EDGE_P, EDGE_T, BACK, LEAVES = (0, 6), (0, 7), (1, 6), (1, 7), ((2, 6), (3, 7), (2, 7))
ORES = ((3, 4), (3, 5), (3, 6))

# de abajo arriba: alto, cuánto sale, cuánto se mete al subir, tono, repisa, color del canto
LAYERS = (
    (3.6, 0.7, 0.7, PLUM, False, EDGE_P), (2.6, -0.8, 0.5, MAUVE, False, None), (0.9, 0.15, 0.1, MAUVE, True, EDGE_P),
    (4.0, -1.9, 0.5, TERRA, False, None), (2.7, -1.5, 0.5, ORANGE, False, None), (1.0, -0.5, 0.1, SAND, True, SAND[0]),
    (4.3, -3.3, 0.6, TERRA, False, None), (2.5, -2.9, 0.5, ORANGE, False, None), (2.9, -3.9, 0.4, SAND[1:] + (EDGE_T,), False, None),
    (1.5, -2.9, 0.2, SAND, True, SAND[0]),
)
STEP, PIECE = 3.7, 27.0            # entre nudos y largo de cada tramo
TOP_DEPTH = 7.0                    # ancho del pasto de arriba


# ---------------------------------------------------------------- trazado
CORNERS = [(-61, -62, 13), (-20, -62, 5), (-12.5, -50.3, 5), (12.5, -50.3, 5), (20, -62, 5), (62, -62, 13), (62, 122, 13), (-61, 122, 13)]


def outline():
    """Trazado cada medio stud, con las esquinas redondeadas."""
    n, pts = len(CORNERS), []
    for i, (x, z, r) in enumerate(CORNERS):
        p = Vector((x, z))
        a, b = (Vector(CORNERS[j % n][:2]) - p for j in (i - 1, i + 1))
        p0, p1 = p + a.normalized() * r, p + b.normalized() * r
        pts += [p0.lerp(p, t).lerp(p.lerp(p1, t), t) for t in [k / 12 for k in range(13)]]
    out, carry = [], 0.0
    for a, b in zip(pts, pts[1:] + pts[:1]):
        ln = (b - a).length
        s = carry
        while s < ln:
            out.append(a.lerp(b, s / ln))
            s += 0.5
        carry = s - ln
    return out


TRACK = outline()
LEN = len(TRACK) * 0.5


def _normals(reach):
    n, out = len(TRACK), []
    raw = []
    for i in range(n):
        t = (TRACK[(i + 1) % n] - TRACK[i - 1]).normalized()
        raw.append(Vector((-t.y, t.x)))                     # hacia la plaza
    for i in range(n):
        out.append(sum((raw[(i + k) % n] * (reach + 1 - abs(k)) for k in range(-reach, reach + 1)), Vector((0, 0))).normalized())
    return out


NEAR, FAR = _normals(5), _normals(34)


def track(u, table):
    f = (u % LEN) * 2
    i = int(f) % len(table)
    return table[i].lerp(table[(i + 1) % len(table)], f - int(f))


def at(u, o, h):
    """Punto de Blender a `u` del trazado, `o` hacia la plaza y altura `h`."""
    p = track(u, TRACK) + track(u, NEAR).normalized() * max(o, -3.0) + track(u, FAR).normalized() * min(o + 3.0, 0.0)
    return Vector((-p.x, p.y, h))


def inward(u):
    n = track(u, NEAR).normalized()
    return Vector((-n.x, n.y, 0))


def u_of(x, z):
    return min(range(len(TRACK)), key=lambda i: (TRACK[i] - Vector((x, z))).length) * 0.5


# ---------------------------------------------------------------- ruido y grietas
_rnd = random.Random(SEED)


def wave(size):
    n = max(3, round(LEN / size))
    v = [_rnd.uniform(-1, 1) for _ in range(n)]

    def f(u):
        x = (u % LEN) / LEN * n
        i, t = int(x) % n, x - int(x)
        t = t * t * (3 - 2 * t)
        return v[i] * (1 - t) + v[(i + 1) % n] * t
    return f


BULGE, BUMP, TALL, DIP = wave(24), wave(9), wave(23), wave(38)
OWN, WOBBLE, HOLD = [wave(7) for _ in LAYERS], [wave(13) for _ in LAYERS], [wave(17) for _ in LAYERS]

# (x, z, hasta qué capa, fondo): grietas verticales. Los racimos de cristal van en las que tienen tamaño
CLEFTS = [(62, -38, 7, 2.2, 1.0), (62, 14, 9, 2.4, 0), (62, 37, 6, 2.3, 1.25), (62, 70, 9, 2.0, 0), (62, 92, 6, 2.2, 0.95),
          (40, 122, 7, 2.2, 1.1), (-12, 122, 9, 2.2, 0.9), (-52, 122, 6, 2.2, 0),
          (-61, 97, 7, 2.3, 1.2), (-61, 66, 9, 2.0, 0), (-61, 47, 6, 2.3, 1.0), (-61, 22, 9, 2.4, 0), (-61, -2, 7, 2.3, 1.25),
          (-61, -46, 9, 2.0, 0), (-40, -62, 6, 2.3, 1.1), (46, -62, 7, 2.2, 0)]
CUTS = [(u_of(x, z), top, deep, size) for x, z, top, deep, size in CLEFTS]
VEINS = [(62, -20, 0.62, 1), (62, 58, 0.36, 0), (62, 82, 0.64, 2), (20, 122, 0.63, 1), (-28, 122, 0.63, 2), (-61, 82, 0.37, 1), (-61, 34, 0.63, 0),
         (-61, 10, 0.36, 2), (-61, -14, 0.62, 1), (-28, -62, 0.36, 0), (33, -62, 0.63, 2), (5, -50.3, 0.63, 1)]      # la altura, en parte del alto
VINES = [(62, -50, 13, 5), (62, -28, 9, 4), (62, 4, 12, 5), (62, 25, 16, 5), (62, 48, 11, 4), (62, 77, 15, 5), (62, 104, 12, 5),
         (50, 122, 11, 4), (29, 122, 15, 5), (3, 122, 12, 4), (-20, 122, 15, 5), (-45, 122, 12, 4), (-61, 108, 13, 5), (-61, 74, 11, 4),
         (-61, 56, 15, 5), (-61, 29, 12, 5), (-61, 14, 10, 4), (-61, -34, 13, 5), (-50, -62, 11, 4), (-30, -62, 14, 5), (-10, -50.3, 11, 4),
         (11, -50.3, 14, 4), (40, -62, 13, 5), (55, -62, 10, 4)]


def gap(a, b):
    d = abs(a - b) % LEN
    return min(d, LEN - d)


def notch(u, k):
    return sum(deep * max(0.0, 1 - (gap(u, c) / 2.1) ** 2) * (1 if k <= top else 0) for c, top, deep, _ in CUTS if gap(u, c) < 2.1)


def knots():
    n = round(LEN / STEP)
    us = [(i + _rnd.uniform(-0.28, 0.28)) * LEN / n for i in range(n)]
    marks = {}
    for k, (c, *_) in enumerate(CUTS):
        us = [u for u in us if gap(u, c) > 3.0] + [(c + d) % LEN for d in (-2.2, -0.9, 0.9, 2.2)]
        marks.update({(c + d) % LEN: (k, d) for d in (-2.2, -0.9, 0.9, 2.2)})
    us = sorted(u % LEN for u in us)
    return us, [marks.get(u) for u in us]


class Wall:
    """Alturas y salientes de cada capa en cada nudo."""
    def __init__(self):
        self.us, self.marks = knots()
        rnd = random.Random(SEED + 1)
        self.z, self.o = [], []                               # z[k][i]; o[k][i] = (abajo, medio, arriba)
        z = [-0.8 for _ in self.us]
        self.z.append(z)
        for k, (tall, out, lean, _, shelf, _) in enumerate(LAYERS):
            rise = [tall * (1.04 + (0.0 if k < 3 else 0.27) * TALL(u) + (0.2 if shelf else 0.24) * WOBBLE[k](u)) + {1: 0.9, 3: 0.9, 7: -1.2}.get(k, 0) * DIP(u)
                    for u in self.us]
            z = [a + b + (0.8 if k == 0 else 0) for a, b in zip(z, rise)]
            self.z.append(z)
            row = []
            for u in self.us:
                o = out + 2.1 * BULGE(u) + 0.7 * BUMP(u) + (0.35 if shelf else 0.8) * OWN[k](u) - notch(u, k)
                if shelf and k < 9:                           # a ratos la repisa se pierde en la pared
                    o -= 1.5 * max(0.0, HOLD[k](u) + 0.1)
                if self.calm(u):                              # frente a la entrada de la mina la pared va casi recta
                    o = out + 0.25 * OWN[k](u)
                j = [rnd.uniform(-0.22, 0.22) for _ in range(3)]
                row.append((o + j[0], o - lean * 0.45 + rnd.uniform(-0.1, 0.45) + j[1], o - lean + j[2]))
            self.o.append(row)

    def point(self, q, o, h):
        """Punto del nudo q. Los nudos de una grieta serpentean y se juntan hacia arriba."""
        u, mark = self.us[q], self.marks[q]
        if mark:
            k, d = mark
            c, top = CUTS[k][0], CUTS[k][1]
            s = min(max(h / (3.0 * (top + 1)), 0.0), 1.0)
            zig = 0.75 * math.sin(h * 0.55 + k * 2.1) + 0.35 * math.sin(h * 1.3 + k)
            u = c + d * ((1.25 - 1.05 * s) if abs(d) < 1 else 1.0) + zig * (1.0 if abs(d) < 1 else 0.6)
        return at(u, o, h)

    @staticmethod
    def calm(u):
        p = track(u, TRACK)
        return abs(p.x) < 9.5 and p.y < -45

    def find(self, u):
        u %= LEN
        n = len(self.us)
        for i in range(n):
            a, b = self.us[i], self.us[(i + 1) % n] + (LEN if i == n - 1 else 0)
            for v in (u, u + LEN):
                if a <= v < b:
                    return i, (i + 1) % n, (v - a) / (b - a)
        return 0, 1, 0.0

    def skin(self, u, h):
        """Cuánto sale la pared en ese punto."""
        i, j, t = self.find(u)
        mix = lambda row: row[i] * (1 - t) + row[j] * t
        for k in range(len(LAYERS)):
            z0, z1 = mix(self.z[k]), mix(self.z[k + 1])
            if h <= z1 or k == len(LAYERS) - 1:
                s = min(max((h - z0) / (z1 - z0), 0), 1)
                a, b, c = (self.o[k][i][q] * (1 - t) + self.o[k][j][q] * t for q in range(3))
                return a + (b - a) * s * 2 if s < 0.5 else b + (c - b) * (s - 0.5) * 2

    def band(self, u, k0, k1):
        """Alturas entre las que van las capas k0 a k1."""
        i, j, t = self.find(u)
        return [self.z[k][i] * (1 - t) + self.z[k][j] * t for k in (k0, k1)]

    def top(self, u):
        i, j, t = self.find(u)
        return self.z[-1][i] * (1 - t) + self.z[-1][j] * t


# ---------------------------------------------------------------- roca
def rock(m, rnd, pts, tones, n, side):
    """Cuadro de roca en dos triángulos, con tono según hacia dónde mira cada uno."""
    a, b, c, d = pts
    base = rnd.uniform(-0.3, 0.3)
    for tri in (((a, b, c), (a, c, d)) if rnd.random() < 0.5 else ((a, b, d), (b, c, d))):
        f = (tri[1] - tri[0]).cross(tri[2] - tri[0])
        if f.length < 1e-6:
            continue
        f.normalize()
        f = f if f.dot(n) > 0 else -f
        t = 0.9 * f.z + 1.1 * f.dot(side) + base
        m.face(list(tri), tones[0 if t > 0.2 else 1 if t > -0.28 else 2], f)


def strata(w, m, i, rnd):
    us = w.us
    j = (i + 1) % len(us)
    u0, u1 = us[i], us[j]
    um = (u0 + (u1 if u1 > u0 else u1 + LEN)) / 2
    n = inward(um)
    side = UP.cross(n)
    P = w.point
    crack = any(gap(um, c) < 1.0 for c, *_ in CUTS)
    last = None
    for k, (_, _, _, tones, shelf, edge) in enumerate(LAYERS):
        inner = crack and any(gap(um, c) < 1.0 and k <= top for c, top, *_ in CUTS)
        tn = ((PLUM[2], CRACK, CRACK) if k < 3 else (TERRA[2], BACK, PLUM[2])) if inner else tones
        z0, z1, o = w.z[k], w.z[k + 1], w.o[k]
        if last:                                              # techo o piso entre capas
            pts = [P(i, last[0], z0[i]), P(j, last[1], z0[j]), P(j, o[j][0], z0[j]), P(i, o[i][0], z0[i])]
            up = o[i][0] + o[j][0] < last[0] + last[1]
            m.face(pts[:3], (last[2] if up else tn[2]), UP if up else -UP)
            m.face([pts[0], pts[2], pts[3]], (last[2] if up else tn[2]), UP if up else -UP)
        cut = 0.3 if edge and not inner else 0.0
        hi = [z1[q] - cut for q in (i, j)]
        if shelf:
            rock(m, rnd, [P(i, o[i][0], z0[i]), P(j, o[j][0], z0[j]), P(j, o[j][2], hi[1]), P(i, o[i][2], hi[0])], tn, n, side)
        else:
            mid = [z0[q] + (z1[q] - z0[q]) * (0.5 + 0.13 * math.sin(q * 2.3 + k * 1.7)) for q in (i, j)]
            rock(m, rnd, [P(i, o[i][0], z0[i]), P(j, o[j][0], z0[j]), P(j, o[j][1], mid[1]), P(i, o[i][1], mid[0])], tn, n, side)
            rock(m, rnd, [P(i, o[i][1], mid[0]), P(j, o[j][1], mid[1]), P(j, o[j][2], hi[1]), P(i, o[i][2], hi[0])], tn, n, side)
        tip = [o[q][2] - cut for q in (i, j)]
        if cut:
            m.face([P(i, o[i][2], hi[0]), P(j, o[j][2], hi[1]), P(j, tip[1], z1[j]), P(i, tip[0], z1[i])], edge, n + UP)
        last = (tip[0], tip[1], edge if edge and not inner else tn[0])
    # pasto: borde, flecos y espalda
    z, o, g = w.z[-1], w.o[-1], 0.5
    f = [o[q][2] + 0.22 for q in (i, j)]
    b = [f[0] - TOP_DEPTH, f[1] - TOP_DEPTH]
    hump = [z[q] + g + 0.35 + 0.35 * math.sin(q * 1.9) for q in (i, j)]
    m.face([P(i, f[0], z[i]), P(j, f[1], z[j]), P(j, f[1] - 0.15, z[j] + g), P(i, f[0] - 0.15, z[i] + g)], GRASS[1], n)
    rock(m, rnd, [P(i, f[0] - 0.15, z[i] + g), P(j, f[1] - 0.15, z[j] + g), P(j, f[1] - 3.2, hump[1]), P(i, f[0] - 3.2, hump[0])],
         (GRASS[0], GRASS[0], GRASS[1]), UP, side)
    rock(m, rnd, [P(i, f[0] - 3.2, hump[0]), P(j, f[1] - 3.2, hump[1]), P(j, b[1], z[j]), P(i, b[0], z[i])], (GRASS[0], GRASS[1], GRASS[1]), UP, side)
    rock(m, rnd, [P(i, b[0], z[i]), P(j, b[1], z[j]), P(j, -12.5, -0.8), P(i, -12.5, -0.8)], (BACK, BACK, TERRA[2]), -n, side)
    span = (u1 - u0) % LEN
    a, lush = 0.0, 0.5 + 0.5 * OWN[0](um)                      # flecos de ancho y largo desiguales, por matas
    while a < 0.999:
        c = min(1.0, a + rnd.uniform(0.7, 2.1) / span)
        pa, pc = (Vector(P(i, f[0] + 0.03, z[i] + 0.06)).lerp(P(j, f[1] + 0.03, z[j] + 0.06), t) for t in (a, c))
        drop = rnd.uniform(0.25, 0.7) + lush * rnd.uniform(0.2, 1.7)
        pb, pd = pa.lerp(pc, rnd.uniform(0.15, 0.4)) - UP * drop, pa.lerp(pc, rnd.uniform(0.55, 0.9)) - UP * drop * rnd.uniform(0.45, 0.95)
        m.face([pa, pc, pd + n * 0.1, pb + n * 0.14], GRASS[rnd.choice((0, 1, 1, 1, 2))], n)
        a = c


# ---------------------------------------------------------------- lo que sale de la pared
def cluster(w, m, rnd, u, size):
    """Racimo de cristales que sale de una grieta."""
    h = rnd.uniform(3.6, 6.5) + size
    n = inward(u)
    side = UP.cross(n)
    foot = at(u, max(w.skin(u - 2.4, h), w.skin(u + 2.4, h)) - 1.0, h)
    es.boulder(m, rnd, foot - n * 0.3, (2.1 * size, 2.1 * size, 2.3 * size), PLUM, 16, 0.14)
    ar.crystal(m, foot, n + UP * 0.8, 1.0 * size, 6.2 * size, spin=rnd.random())
    for k in range(6):
        a = k * math.tau / 6 + rnd.uniform(-0.25, 0.25)
        d = side * math.cos(a) + UP * math.sin(a)
        s = size * rnd.uniform(0.75, 1.1)
        ar.crystal(m, foot + d * 0.6 * size + n * 0.5 * size, n + UP * 0.35 + d * rnd.uniform(0.7, 0.95), 0.62 * s, 4.1 * s, sides=5, spin=rnd.random())


def vein(w, m, rnd, u, h, ore):
    """Pepitas hundidas en la roca, en diagonal, sobre una grieta oscura."""
    slope, count, low = rnd.choice((-1, 1)) * rnd.uniform(0.35, 0.7), 7, h < w.top(u) / 2
    for k in range(count):
        a = u + (k - (count - 1) / 2) * 1.25
        z = h + (a - u) * slope + rnd.uniform(-0.3, 0.3)
        lo, hi = w.band(a, 3, 5) if low else w.band(a, 6, 8)        # sin cruzar la repisa
        z = min(max(z, lo + 1.1), hi - 1.0)
        s = 0.65 + 0.55 * math.sin(math.pi * (k + 0.6) / (count + 0.2))
        o = min(w.skin(a + d, z + e) for d in (-0.8, 0.8) for e in (-0.9, 0, 0.9))    # lo más hundido, para que no cuelgue de una repisa
        es.boulder(m, rnd, at(a, o - 0.55 * s, z), (s * 1.5, s * 1.5, s * 1.2), PLUM if z < 7 else (TERRA[2], BACK, PLUM[2]), 11, 0.12)
        for q in range(2 if s > 0.85 else 1):
            g = s * rnd.uniform(0.5, 0.8) * (0.7 if q else 1)
            b, y = a + (rnd.uniform(-0.25, 0.25) if not q else 0.8 * s), z + (rnd.uniform(-0.25, 0.25) if not q else rnd.choice((-0.7, 0.6)) * s)
            es.boulder(m, rnd, at(b, o + s * (0.62 if not q else 0.4), y), (g, g, g), (ORES[ore],) * 3, 9, 0.18)


def leaf(m, rnd, p, n, side, s):
    """Hoja doblada por el medio."""
    lean = rnd.uniform(-0.5, 0.5)
    down = (-UP + side * lean + n * 0.25).normalized()
    across = down.cross(n).normalized()
    a, b = p + n * 0.2, p + down * s * 1.45 + n * 0.12
    c = p + down * s * 0.55
    t = rnd.choice((0, 0, 1, 1, 2))
    m.face([a, c + across * s * 0.6, b], LEAVES[t], n + across * 0.2)
    m.face([a, c - across * s * 0.6, b], LEAVES[min(t + 1, 2)], n - across * 0.2)


def vine(w, m, rnd, u, length, strands):
    n = inward(u)
    side = UP.cross(n)
    for q in range(strands):
        a = u + (q - (strands - 1) / 2) * 1.5 + rnd.uniform(-0.3, 0.3)
        ln = length * (1 - 0.5 * abs(q - (strands - 1) / 2) / strands * 2) * rnd.uniform(0.75, 1.05)
        z, o = w.top(a) + 0.45, -99
        steps = int(ln / 0.85)
        for k in range(steps):
            o = max(o - 0.12, w.skin(a, z - 0.5) + 0.18) if k else w.skin(a, w.top(a) - 0.2) + 0.45
            s = 0.98 * (1 - 0.45 * k / steps) * rnd.uniform(0.85, 1.15)
            for d in ((-0.42, 0.4) if k % 3 != 2 else (0.0,)):
                leaf(m, rnd, at(a + d * s + 0.25 * math.sin(k * 0.7 + q), o, z + rnd.uniform(-0.2, 0.2)), n, side, s)
            z -= 0.85


def bush(w, m, rnd, u):
    h = w.top(u)
    for k in range(rnd.choice((2, 3))):
        s = rnd.uniform(0.9, 1.5)
        es.boulder(m, rnd, at(u + (k - 1) * 1.5, w.skin(u, h) - 1.5 - rnd.uniform(0, 1.2), h + 0.5 + s * 0.45), (s * 1.15, s * 1.15, s * 0.95),
                   (LEAVES[0], LEAVES[1], LEAVES[2]), 11, 0.1)


def build(folder, collection=None):
    cv.ROWS = PALETTE
    maps = (cv.image("PaletaCanon", lambda c: c[0], folder, False), cv.image("MascaraCanon", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadCanon", lambda c: (c[2],) * 3, folder, True))
    mat, w, rnd = cv.material("Canon_Mat", *maps), Wall(), random.Random(SEED + 2)
    count = round(LEN / PIECE)
    parts = [cv.Mesh() for _ in range(count)]
    where = lambda u: parts[min(int((u % LEN) / LEN * count), count - 1)]
    home = [(i + 0.5) * LEN / count for i in range(count)]
    for i, u in enumerate(w.us):
        strata(w, where(u), i, rnd)
    for c, _, _, size in CUTS:
        if size:
            cluster(w, where(c), rnd, c, size)
    for x, z, h, ore in VEINS:
        vein(w, where(u_of(x, z)), rnd, u_of(x, z), h * w.top(u_of(x, z)), ore)
    for x, z, ln, strands in VINES:
        vine(w, where(u_of(x, z)), rnd, u_of(x, z), ln, strands)
    for k in range(20):
        u = (k + rnd.uniform(0.2, 0.8)) * LEN / 20
        bush(w, where(u), rnd, u)
    obs, spots, total = [], {}, 0
    for i, m in enumerate(parts):
        name = "Can_Tramo_%02d" % (i + 1)
        me = m.finish(name)
        c = track(home[i], TRACK)
        org = Vector((-round(c.x, 2), round(c.y, 2), 0))
        for v in me.vertices:
            v.co -= org
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        (collection or bpy.context.scene.collection).objects.link(ob)
        ob.location = org
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        total += tris
        bb = [[f(v.co[k] for v in me.vertices) for k in range(3)] for f in (min, max)]
        spots[name] = {"x": -org.x, "z": org.y, "centro": [-(bb[0][0] + bb[1][0]) / 2 - org.x, (bb[0][2] + bb[1][2]) / 2 + GROUND, (bb[0][1] + bb[1][1]) / 2 + org.y],
                       "medida": [bb[1][0] - bb[0][0], bb[1][2] - bb[0][2], bb[1][1] - bb[0][1]]}
        print("CANON", name, "tris", tris, "medida", [round(x, 1) for x in spots[name]["medida"]], "area0", sum(p.area < 1e-6 for p in me.polygons))
        obs.append(ob)
    print("CANON total", total, "tramos", count, "largo", LEN, "alto", round(min(w.z[-1]), 1), round(max(w.z[-1]), 1))
    return obs, spots, w


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs, _spots, _ = build(_args[0])
    if "export" in _args:
        with open(os.path.join(_args[0], "Canon_Tramos.json"), "w") as f:
            json.dump(_spots, f, indent=1)
        for ob in _obs:
            ob.location = (0, 0, 0)
        print("FBX", fu.export_kit(_obs, _args[0], "Canon_Kit.fbx"))
