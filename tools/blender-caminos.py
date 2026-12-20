"""Plaza y caminos de losas del spawn, con el estilo y la paleta de la fuente (tools/blender-fuente.py).

Correr sobre una COPIA de modelos.blend:
    blender -b copia.blend -P tools/blender-caminos.py -- <carpeta de salida> [export]
Crea Cam_Plaza, Cam_Mina, Cam_Museo, Cam_Este y Cam_Oeste; con "export", también Caminos_Kit.fbx (sin texturas: en
Roblox usan las imágenes de la fuente).

Los puntos son (x, z) del lugar; en Blender y = -z. El origen de todas las mallas es el origen del mundo en Roblox,
con las alturas reales (el pasto está en 0.5). Los recorridos salen de los discos "Union" de Spawn.Caminos.
Ver "Diseño técnico - Caminos de losas del spawn".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("fuente", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-fuente.py"))
fu = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(fu)
cv, UP = fu.cv, fu.UP
STONE, JOINT, DARK, DARKER = [(0, 0), (0, 1), (0, 2)], (0, 3), (0, 4), (0, 5)
GOLD, GOLD_L = (0, 7), (1, 3)
V2 = lambda x, y: Vector((x, y))

CENTER = V2(0, 4)
PLAZA, EDGE = 16.0, 17.5          # radio de las losas y del borde
BED, SLAB, CURB = 0.55, 0.64, 0.76           # alturas de los caminos: fondo de la junta, losa, bordillo
P_BED, P_SLAB, P_EDGE = 0.63, 0.74, 0.78     # y de la plaza

# nombre: (malla, ancho, puntos, (centro, radio) del final redondo o None)
PATHS = {
    "mina": ("Cam_Mina", 8, [(0, -12), (0, -43)], None),
    "museo": ("Cam_Museo", 8, [(0, 20), (0, 62.4)], None),
    "altar": ("Cam_Museo", 6, [(2.5, 36), (4, 36), (7.1, 36.1), (10.1, 36.3), (12.9, 36.7), (15.6, 37.3), (18.1, 38), (20.5, 38.9), (22.7, 39.9),
                               (24.8, 41.1), (26.7, 42.5), (28.5, 44)], 3),
    "este_museo": ("Cam_Este", 6, [(15, 3.9), (16.5, 4), (18.6, 4.2), (20.6, 4.9), (22.6, 6), (24.5, 7.5), (26.3, 9.5), (28.1, 11.9), (29.8, 14.8),
                                   (30.96, 15.42)], 3.8),
    "este_mina": ("Cam_Este", 6, [(14.8, 1), (16.1, 0.6), (18.2, -0.1), (20.1, -1.2), (21.9, -2.8), (23.6, -4.8), (25.2, -7.2), (26.6, -10.1),
                                  (28, -13.5)], 3),
    "oeste_museo": ("Cam_Oeste", 6, [(-15, 4.1), (-16.5, 4.2), (-18.6, 4.4), (-20.5, 5), (-22.2, 6.1), (-23.8, 7.5), (-25.2, 9.4), (-26.5, 11.7),
                                     (-28.6, 16.6)], 4.8),
    "oeste_mina": ("Cam_Oeste", 6, [(-14.8, 1), (-16.1, 0.6), (-18.2, -0.1), (-20.1, -1.2), (-21.9, -2.8), (-23.5, -4.7), (-25.1, -7.2), (-26.5, -10),
                                    (-28.46, -16.35)], 3),
}
CURB_W = 0.5


def area(p):
    return sum(p[i - 1].x * p[i].y - p[i].x * p[i - 1].y for i in range(len(p))) / 2


def clip(poly, n, d):
    """Parte del polígono con n·p >= d."""
    out = []
    for i, b in enumerate(poly):
        a = poly[i - 1]
        da, db = n.dot(a) - d, n.dot(b) - d
        if (da >= 0) != (db >= 0):
            out.append(a + (b - a) * (da / (da - db)))
        if db >= 0:
            out.append(b)
    return out


def clean(poly, dist=0.15):
    out = []
    for p in poly:
        if not out or (p - out[-1]).length > dist:
            out.append(p)
    if len(out) > 1 and (out[0] - out[-1]).length <= dist:
        out.pop()
    return out if len(out) < 3 or area(out) > 0 else out[::-1]


def inset(poly, d):
    """Encoge un polígono convexo antihorario. None si no cabe."""
    out = []
    for i in range(len(poly)):
        a, b, c = poly[i - 1], poly[i], poly[(i + 1) % len(poly)]
        u, v = (b - a).normalized(), (c - b).normalized()
        n1, n2 = V2(-u.y, u.x), V2(-v.y, v.x)
        k = 1 + n1.dot(n2)
        if k < 0.25:
            return None
        out.append(b + (n1 + n2) * (d / k))
    for i in range(len(poly)):
        if (out[i] - out[i - 1]).dot(poly[i] - poly[i - 1]) <= 0:
            return None
    return out


def at(p, h):
    return Vector((p.x, -p.y, h))


def slab(m, poly, low, top, tone, side=JOINT, gap=0.045, bevel=0.1):
    poly = clean(poly)
    if len(poly) < 3 or area(poly) < 0.3:
        return
    foot = inset(poly, gap)
    head = foot and inset(foot, bevel)
    if not head:
        return
    mid = sum(foot, V2(0, 0)) / len(foot)
    m.face([at(p, top) for p in head], tone, UP)
    for i in range(len(foot)):
        out = (foot[i - 1] + foot[i]) / 2 - mid
        m.face([at(foot[i - 1], low), at(foot[i], low), at(head[i], top), at(head[i - 1], top)], side, at(out, 0) + UP * 0.5)


def flat(m, poly, h, tone=DARKER):
    if len(poly) >= 3 and abs(area(poly)) > 1e-3:
        m.face([at(p, h) for p in poly], tone, UP)


def ring_point(c, r, a):
    return c + V2(math.cos(a), math.sin(a)) * r


def tone(rnd):
    return STONE[rnd.choice((0, 0, 0, 1, 1, 1, 2))]


class Track:
    """Recorrido: punto y normal a cada distancia."""

    def __init__(self, pts):
        self.p = [V2(*q) for q in pts]
        self.s = [0.0]
        for a, b in zip(self.p, self.p[1:]):
            self.s.append(self.s[-1] + (b - a).length)
        d = [(b - a).normalized() for a, b in zip(self.p, self.p[1:])]
        self.t = [d[0]] + [(a + b).normalized() for a, b in zip(d, d[1:])] + [d[-1]]

    def at(self, s, side):
        i = min(max(sum(x <= s for x in self.s) - 1, 0), len(self.p) - 2)
        f = (s - self.s[i]) / (self.s[i + 1] - self.s[i])
        t = self.t[i].lerp(self.t[i + 1], min(max(f, 0), 1)).normalized()
        return self.p[i].lerp(self.p[i + 1], f) + V2(-t.y, t.x) * side

    def inside(self, q, half):
        """¿Está `q` sobre el camino? (sin contar el final redondo)"""
        for a, b in zip(self.p, self.p[1:]):
            f = (q - a).dot(b - a) / (b - a).length_squared
            if 0 <= f <= 1 and (q - a.lerp(b, f)).length < half:
                return True
        return False


def cuts(name):
    """Recortes: función polígono -> polígono, según con qué se junta el camino."""
    _, width, pts, pad = PATHS[name]
    end = V2(*pts[-1])

    def run(poly, curb=False):
        def outside(poly, c, r):
            if not poly:
                return poly
            n = (sum(poly, V2(0, 0)) / len(poly) - c)
            return clip(poly, n.normalized(), n.normalized().dot(c) + r) if n.length > 1e-6 else []
        if name != "altar":
            poly = outside(poly, CENTER, EDGE - 0.3)             # el borde de la plaza, más alto, tapa la punta
        else:
            poly = clip(poly, V2(1, 0), 4.0 if curb else 3.5)
        if pad and poly:
            poly = outside(poly, end, pad - (0.1 if curb else 0.35))  # y aquí el aro del final redondo
        if name.startswith(("este", "oeste")) and poly:                  # los dos caminos de cada lado se juntan al salir de la plaza
            sx = 1 if name.startswith("este") else -1
            n = V2(0.167 * sx, 1) * (1 if name.endswith("museo") else -1)
            poly = clip(poly, n, n.dot(V2(16 * sx, 2.35)))
        return poly
    return run


def path(m, rnd, name):
    _, width, pts, pad = PATHS[name]
    tr, cut, half = Track(pts), cuts(name), width / 2
    total, inner = tr.s[-1], half - CURB_W
    n = round(total / 2.15)
    rows = [total * k / n + (rnd.uniform(-0.28, 0.28) if 0 < k < n else 0) for k in range(n + 1)]
    skew = [rnd.uniform(-0.22, 0.22) if 0 < k < n else 0 for k in range(n + 1)]
    point = lambda k, x: tr.at(min(max(rows[k] + skew[k] * x / inner, 0), total), x)
    last = None
    for k in range(n):
        flat(m, [tr.at(rows[k], -half + 0.1), tr.at(rows[k + 1], -half + 0.1), tr.at(rows[k + 1], half - 0.1), tr.at(rows[k], half - 0.1)], BED)
        pieces = rnd.choice([c for c in ((2, 3, 3) if width > 6 else (2, 2, 3)) if c != last] or [2])
        last = pieces if rnd.random() < 0.7 else None
        xs = [-inner] + [-inner + 2 * inner * (j + rnd.uniform(-0.2, 0.2)) / pieces for j in range(1, pieces)] + [inner]
        for a, b in zip(xs, xs[1:]):
            slab(m, cut([point(k, a), point(k + 1, a), point(k + 1, b), point(k, b)]), BED, SLAB + rnd.uniform(-0.015, 0.015), tone(rnd))
    count = round(total / 3.0)
    for side in (-1, 1):
        for k in range(count):
            a, b = total * k / count, total * (k + 1) / count
            mid = tr.at((a + b) / 2, side * (half - 0.2))
            if name == "museo" and side * tr.at(1, 1).x > 0 and abs(mid.y - 36) < 3.3:
                a, b = (a, min(b, 13.45)) if mid.y < 36 else (max(a, 18.55), b)      # entrada del ramal del altar
                if b - a < 0.4:
                    continue
            slab(m, cut([tr.at(a, side * inner), tr.at(b, side * inner), tr.at(b, side * half), tr.at(a, side * half)], True), BED - 0.1,
                 CURB, DARK, DARKER, gap=0.03, bevel=0.09)
    if pad:
        c, r = V2(*pts[-1]), pad - CURB_W
        flat(m, [ring_point(c, pad - 0.1, k * math.tau / 16) for k in range(16)], BED - 0.005)
        k6, spin = 6, rnd.uniform(0, 1)
        core = r * 0.45
        slab(m, [ring_point(c, core, spin + k * math.tau / k6) for k in range(k6)], BED, SLAB, STONE[0])
        wedges = round(math.tau * r / 2.4)
        for k in range(wedges):
            a, b = spin + k * math.tau / wedges, spin + (k + 1) * math.tau / wedges
            slab(m, [ring_point(c, core * 0.98, a), ring_point(c, r, a), ring_point(c, r, b), ring_point(c, core * 0.98, b)], BED, SLAB, tone(rnd))
        count = round(math.tau * pad / 1.6)
        for k in range(count):
            a, b = k * math.tau / count, (k + 1) * math.tau / count
            joins = tr.inside(ring_point(c, pad - 0.2, (a + b) / 2), half - 0.1)      # al ras donde entra el camino
            slab(m, [ring_point(c, r, a), ring_point(c, pad, a), ring_point(c, pad, b), ring_point(c, r, b)], BED - 0.1, 0.69 if joins else CURB, DARK, DARKER, gap=0.03, bevel=0.09)


def plaza(m, rnd):
    flat(m, [ring_point(CENTER, EDGE - 0.1, k * math.tau / 48) for k in range(48)], P_BED)

    def ring(r0, r1, count, top, pick, side=JOINT, jitter=0.16, gap=0.045, split=0.0):
        step, spin = math.tau / count, rnd.uniform(0, 1)
        angles = [spin + (k + rnd.uniform(-jitter, jitter)) * step for k in range(count)]
        for k in range(count):
            a, b = angles[k], angles[(k + 1) % count] + (math.tau if k == count - 1 else 0)
            mid = r0 + (r1 - r0) * rnd.uniform(0.42, 0.58)
            for q0, q1 in (((r0, mid), (mid, r1)) if rnd.random() < split else ((r0, r1),)):
                slab(m, [ring_point(CENTER, q0, a), ring_point(CENTER, q1, a), ring_point(CENTER, q1, b), ring_point(CENTER, q0, b)],
                     P_BED, top + rnd.uniform(-0.012, 0.012), pick(), side, gap)
    ring(5.0, 6.95, 14, 0.765, lambda: DARK, DARKER, 0.0)
    for r0, r1, count in ((7.25, 9.4, 18), (9.4, 11.6, 23), (11.6, 13.8, 29), (13.8, PLAZA, 34)):
        ring(r0, r1, count, P_SLAB, lambda: tone(rnd), split=0.07)
    ring(PLAZA, EDGE, 40, P_EDGE, lambda: DARK, DARKER, 0.0)
    for k in range(32):                                                      # anillo dorado
        a, b = k * math.tau / 32, (k + 1) * math.tau / 32
        q = [[ring_point(CENTER, r, g) for r in (6.93, 7.0, 7.2, 7.27)] for g in (a, b)]
        for j, (h0, h1, t) in enumerate(((P_BED, 0.79, GOLD), (0.79, 0.79, GOLD_L), (0.79, P_BED, GOLD))):
            m.face([at(q[0][j], h0), at(q[1][j], h0), at(q[1][j + 1], h1), at(q[0][j + 1], h1)], t, UP)
    for name in PATHS:                                                       # rombo dorado donde empieza cada camino
        if name == "altar":
            continue
        tr = Track(PATHS[name][2])
        s = next(x / 20 for x in range(200) if (tr.at(x / 20, 0) - CENTER).length > 16.75)
        d = (tr.at(s, 0) - CENTER).normalized()
        c, u = CENTER + d * 16.75, V2(-d.y, d.x)
        slab(m, [c + d * 0.68, c + u * 0.95, c - d * 0.68, c - u * 0.95], P_EDGE - 0.03, P_EDGE + 0.07, GOLD_L, GOLD, gap=0.0, bevel=0.14)


def build(material):
    rnd, meshes = random.Random(15), {}
    plaza(meshes.setdefault("Cam_Plaza", cv.Mesh()), rnd)
    for name in PATHS:
        path(meshes.setdefault(PATHS[name][0], cv.Mesh()), rnd, name)
    obs, total = [], 0
    for name, m in meshes.items():
        me = m.finish(name)
        me.materials.append(material)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        total += tris
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        print("CAMINOS", name, "tris", tris, "min", bb[0], "max", bb[1], "area0", sum(p.area < 1e-5 for p in me.polygons),
              "boca abajo", sum(p.normal.z < -0.01 for p in me.polygons))
        obs.append(ob)
    print("CAMINOS total", total)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(bpy.data.materials.new("Caminos_Mat"))
    if "export" in _args:
        print("FBX", fu.export_kit(_obs, _args[0], "Caminos_Kit.fbx"))
