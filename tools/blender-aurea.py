"""Bloques rediseñados del Pozo 3 (Cámara Áurea): Block_Silver_v2, Block_Gold_v2 y Block_Platinum_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-caverna.py y blender-superficie.py):
    blender -b copia.blend -P tools/blender-aurea.py -- <carpeta de salida> [export]
Escribe PaletaAurea.png, MascaraAurea.png y RugosidadAurea.png; con "export", también los FBX.

- Plata: roca partida en tres con una veta en Y que llena las grietas.
- Oro: nicho con tres lingotes apilados y pepitas.
- Platino: racimo de cubos encajados sobre un fondo encendido.
Ver "Diseño técnico - Bloques del Pozo 3".
"""
import importlib.util, math, os, sys
from mathutils import Matrix, Vector

_spec = importlib.util.spec_from_file_location("superficie", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-superficie.py"))
sp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sp)
cv = sp.cv
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad); fila 0 roca, 1 plata, 2 oro, 3 platino
    [((112, 86, 60), 0, 225), ((92, 70, 49), 0, 230), ((70, 53, 38), 0, 235), ((128, 100, 72), 0, 215),
     ((44, 33, 24), 0, 240)],
    [((176, 180, 188), 20, 70), ((212, 216, 222), 35, 55), ((122, 126, 136), 5, 90), ((240, 242, 246), 55, 40),
     ((158, 162, 170), 15, 70), ((120, 116, 112), 0, 190), ((92, 86, 82), 0, 200)],
    [((232, 168, 34), 25, 65), ((255, 206, 80), 40, 50), ((164, 104, 18), 5, 85), ((255, 234, 146), 70, 35),
     ((255, 206, 80), 40, 50), ((176, 126, 44), 5, 150), ((136, 96, 38), 0, 170)],
    [((178, 206, 238), 30, 50), ((216, 234, 252), 50, 40), ((112, 144, 188), 10, 70), ((248, 252, 255), 90, 30),
     ((120, 190, 255), 170, 90), ((146, 158, 180), 10, 150), ((108, 120, 146), 0, 170)],
]


def lit(axes, out, row):
    n, u, v = axes
    t = out.normalized().dot((n * 0.45 + u * 0.5 + v * 0.75).normalized())
    return row, TIP if t > 0.85 else SHINE if t > 0.4 else BASE if t > -0.05 else SHADE


def silver(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low, foot = S - 0.34, 1.62
    sq = [(-EDGE, -EDGE), (EDGE, -EDGE), (EDGE, EDGE), (-EDGE, EDGE)]
    shrink = lambda p: tuple(max(-foot, min(foot, x)) for x in p)
    m.face([at(shrink(p), low) for p in sq], (0, cv.DEEP), n)
    for i, p in enumerate(sq):
        q = sq[(i + 1) % 4]
        m.face([at(p, S), at(q, S), at(shrink(q), low), at(shrink(p), low)], (0, cv.DEEP), n - (at(p, 0) + at(q, 0)) * 0.2)
    # tres trozos alrededor de un centro: sus bordes forman la Y
    c = (rnd.uniform(-0.25, 0.25), rnd.uniform(-0.25, 0.25))
    a0 = rnd.uniform(0, math.tau)
    arms = [a0 + k * math.tau / 3 + rnd.uniform(-0.2, 0.2) for k in range(3)]
    gap = 0.31
    for k in range(3):
        poly = list(sq)
        for a, sign in ((arms[k], 1), (arms[(k + 1) % 3], -1)):  # queda entre el brazo k y el siguiente
            d = (math.sin(a) * sign, -math.cos(a) * sign)
            poly = sp.clip(poly, d, c[0] * d[0] + c[1] * d[1] - gap)
        mid = (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
        hub = at(mid, S - rnd.uniform(0.07, 0.13))
        for t, p in enumerate(poly):
            q = poly[(t + 1) % len(poly)]
            m.face([at(p, S), at(q, S), hub], (0, rnd.choice((cv.LIGHT, cv.MID, cv.MID, cv.DARK))), n)
            border = any(abs(abs(p[i]) - EDGE) < 1e-4 and abs(p[i] - q[i]) < 1e-4 for i in (0, 1))
            if not border:
                m.face([at(p, S), at(q, S), at(shrink(q), low), at(shrink(p), low)], (1, RIM if t % 2 else RIM_D),
                       at(p, 0) + at(q, 0) - at(mid, 0) * 2)
    for a in arms:  # veta: lomo facetado con nudos
        d, s = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
        end = min((1.66 * (1 if d[i] > 0 else -1) - c[i]) / d[i] for i in (0, 1) if abs(d[i]) > 1e-6)
        prev = None
        for t in range(5):
            f = t / 4
            w = 0.42 if t == 0 else (0.24 if t % 2 else 0.4) * rnd.uniform(0.9, 1.1)
            h = TOP if t == 0 else (S - 0.12 if t % 2 else TOP)
            p = (c[0] + d[0] * end * f, c[1] + d[1] * end * f)
            cur = (at((p[0] + s[0] * w, p[1] + s[1] * w), low - 0.02), at(p, h), at((p[0] - s[0] * w, p[1] - s[1] * w), low - 0.02))
            if prev:
                side = u * s[0] + v * s[1]
                m.face([prev[0], cur[0], cur[1], prev[1]][:4], lit(axes, n + side, 1), n + side)
                m.face([prev[2], cur[2], cur[1], prev[1]], lit(axes, n - side, 1), n - side)
            prev = cur


def box(m, axes, center, rot, half, row, taper=1.0):
    """Caja girada; `taper` achica la cara de arriba (lingote). No dibuja las caras que miran hacia adentro."""
    n, u, v = axes
    base = Matrix((u, v, n)).transposed()
    pt = lambda x, y, z: center + base @ (rot @ Vector((x * half[0] * (taper if z > 0 else 1), y * half[1] * (taper if z > 0 else 1), z * half[2])))
    for k in range(3):
        for s in (1, -1):
            i, j = (k + 1) % 3, (k + 2) % 3
            pts = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = [0, 0, 0]
                p[k], p[i], p[j] = s, a, b
                pts.append(pt(*p))
            out = sum(pts, Vector()) / 4 - center
            if out.normalized().dot(n) > -0.4:
                m.face(pts, lit(axes, out, row), out)


def gold(m, rnd, axes):
    n, u, v = axes
    low = cv.geode(m, rnd, axes, 1.55, 0.05, 0.84, 0.74, [(0, cv.DARK), (0, cv.DEEP)], [(0, cv.DEEP), (0, cv.DARK)],
                   lip=[(2, RIM), (2, RIM_D)])
    a = rnd.choice((0.35, -0.35)) + rnd.uniform(-0.15, 0.15) + rnd.choice((0, math.pi / 2))
    d, s = u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a)
    for side in (-1, 1):  # dos abajo
        box(m, axes, s * side * 0.42 + d * rnd.uniform(-0.08, 0.08) + n * (low + 0.17), Matrix.Rotation(a + rnd.uniform(-0.06, 0.06), 3, 'Z'),
            (0.86, 0.33, 0.2), 2, 0.76)
    box(m, axes, n * (low + 0.57), Matrix.Rotation(a + math.pi / 2 + rnd.uniform(-0.35, 0.35), 3, 'Z'), (0.8, 0.31, 0.2), 2, 0.76)
    for k in (1, -1):  # y pepitas sueltas
        g = a + k * 0.9 + (0 if k > 0 else math.pi)
        sp.nugget(m, rnd, axes, (math.cos(g) * 0.98, math.sin(g) * 0.98), low, 0.2, 0.26)


def platinum(m, rnd, axes):
    n, u, v = axes
    low = cv.geode(m, rnd, axes, 1.5, 0.07, 0.8, 0.76, [(0, cv.DARK), (0, cv.DEEP)], [(3, GLOW), (3, GLOW), (3, SHADE)],
                   lip=[(3, RIM), (3, RIM_D)])
    corner = Vector((1, 1, 1)).rotation_difference(Vector((0, 0, 1))).to_matrix()  # esquina hacia afuera
    a = rnd.uniform(0, math.tau)
    for k, (dist, half, top) in enumerate(((0.0, 0.5, TOP), (0.86, 0.29, TOP - 0.2), (0.88, 0.24, TOP - 0.3), (0.84, 0.31, TOP - 0.16))):
        g = a + k * math.tau / 3 + rnd.uniform(-0.15, 0.15)
        lean = Matrix.Rotation(rnd.uniform(0.0, 0.12) if k == 0 else rnd.uniform(0.15, 0.3), 3, Vector((-math.sin(g), math.cos(g), 0)))  # se abre hacia afuera
        rot = lean @ Matrix.Rotation(rnd.uniform(0, math.tau), 3, 'Z') @ corner
        reach = max((rot @ Vector((x, y, z)) * half).z for x in (1, -1) for y in (1, -1) for z in (1, -1))
        center = u * math.cos(g) * dist + v * math.sin(g) * dist + n * (top - reach)
        box(m, axes, center, rot, (half, half, half), 3)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Aurea",
            (("Block_Silver_v2", silver, 31), ("Block_Gold_v2", gold, 32), ("Block_Platinum_v2", platinum, 33)))
