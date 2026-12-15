"""Bloques rediseñados del Pozo 1 (Mina Superficial): Block_Stone_v2, Block_Copper_v2 y Block_Iron_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-caverna.py):
    blender -b copia.blend -P tools/blender-superficie.py -- <carpeta de salida> [export]
Escribe PaletaSuperficie.png, MascaraSuperficie.png y RugosidadSuperficie.png; con "export", también los FBX.

- Roca: empedrado de cinco piedras por cara, con grietas hondas.
- Cobre: pepitas gordas y facetadas en un hueco de la piedra; una lleva pátina.
- Hierro: grieta diagonal con astillas largas.
Ver "Diseño técnico - Bloques del Pozo 1".
"""
import importlib.util, math, os, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("caverna", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-caverna.py"))
cv = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cv)
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
BASE, SHINE, SHADE, TIP, ACCENT, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad); la fila 0 es la piedra del marco, la 1 la roca, la 2 el cobre y la 3 el hierro
    [((104, 104, 112), 0, 225), ((88, 88, 96), 0, 230), ((66, 66, 74), 0, 235), ((118, 118, 126), 0, 215),
     ((42, 42, 50), 0, 240)],
    [((116, 116, 122), 0, 215), ((134, 134, 140), 0, 205), ((90, 90, 97), 0, 225), ((148, 147, 150), 0, 200),
     ((132, 120, 106), 0, 215), ((48, 46, 50), 0, 240), ((38, 37, 42), 0, 240)],
    [((214, 112, 54), 20, 90), ((242, 150, 88), 35, 75), ((150, 70, 34), 5, 110), ((255, 196, 140), 60, 60),
     ((86, 164, 142), 15, 150), ((120, 84, 66), 0, 200), ((92, 66, 56), 0, 210)],
    [((158, 170, 186), 15, 75), ((198, 210, 224), 30, 60), ((98, 108, 124), 0, 95), ((236, 243, 250), 55, 45),
     ((160, 88, 54), 0, 190), ((112, 92, 84), 0, 200), ((86, 74, 72), 0, 210)],
]


def clip(poly, n, d):
    """Recorta un polígono convexo: deja los puntos con p·n <= d."""
    out = []
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]
        a, b = p[0] * n[0] + p[1] * n[1] - d, q[0] * n[0] + q[1] * n[1] - d
        if a <= 0:
            out.append(p)
        if a * b < 0:
            t = a / (a - b)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def stone(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.42
    sq = [(-EDGE, -EDGE), (EDGE, -EDGE), (EDGE, EDGE), (-EDGE, EDGE)]
    deep = [(x / EDGE * 1.54, y / EDGE * 1.54) for x, y in sq]  # el hueco se angosta: no choca con el de la cara vecina
    m.face([at(p, low) for p in deep], (1, RIM), n)
    for i, p in enumerate(sq):
        q = sq[(i + 1) % 4]
        m.face([at(p, S), at(q, S), at(deep[(i + 1) % 4], low), at(deep[i], low)], (1, RIM_D), n - (at(p, 0) + at(q, 0)) * 0.2)
    spin, flip = rnd.randrange(4), rnd.choice((1, -1))
    seeds = []
    for x, y in ((-0.95, -0.85), (0.75, -1.1), (1.05, 0.55), (-0.2, 1.1), (-1.25, 0.65)):  # cinco piedras
        x, y = x * flip + rnd.uniform(-0.2, 0.2), y + rnd.uniform(-0.2, 0.2)
        for _ in range(spin):
            x, y = -y, x
        seeds.append((x, y))
    warm = rnd.randrange(5)
    for i, a in enumerate(seeds):
        k = EDGE - 0.08
        poly = [(-k, -k), (k, -k), (k, k), (-k, k)]
        for j, b in enumerate(seeds):
            if i != j:
                d = (b[0] - a[0], b[1] - a[1])
                l = math.hypot(*d)
                d = (d[0] / l, d[1] / l)
                poly = clip(poly, d, ((a[0] + b[0]) / 2) * d[0] + ((a[1] + b[1]) / 2) * d[1] - 0.075)
        # puntas cortadas: piedra redondeada
        soft = []
        for t, p in enumerate(poly):
            o1, o2 = poly[t - 1], poly[(t + 1) % len(poly)]
            cos = ((o1[0] - p[0]) * (o2[0] - p[0]) + (o1[1] - p[1]) * (o2[1] - p[1])) / max(math.dist(p, o1) * math.dist(p, o2), 1e-6)
            if cos < -0.17:  # esquina ya abierta
                soft.append(p)
                continue
            for o in (o1, o2):
                f = min(0.3 / max(math.dist(p, o), 1e-6), 0.35)
                soft.append((p[0] + (o[0] - p[0]) * f, p[1] + (o[1] - p[1]) * f))
        poly = soft
        foot = [tuple(max(-1.5, min(1.5, x)) for x in p) for p in poly]
        c = (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
        top = TOP - rnd.uniform(0.0, 0.1)
        shoulder = [at(p, top - 0.16) for p in poly]
        crown = [at((c[0] + (p[0] - c[0]) * 0.74, c[1] + (p[1] - c[1]) * 0.74), top) for p in poly]
        light = (n * 0.4 + u * 0.5 + v * 0.75).normalized()
        base = ACCENT if i == warm else rnd.choice((BASE, BASE, SHINE))
        for t in range(len(poly)):
            w = (t + 1) % len(poly)
            out = ((shoulder[t] + shoulder[w]) / 2 - at(c, top - 0.16)).normalized()
            m.face([at(foot[t], low), at(foot[w], low), shoulder[w], shoulder[t]], (1, SHADE), out)
            m.face([shoulder[t], shoulder[w], crown[w], crown[t]],
                   (1, TIP if out.dot(light) > 0.45 else SHINE if out.dot(light) > 0 else SHADE), out + n)
        m.face(crown, (1, base), n)


def nugget(m, rnd, axes, p, low, r, h, patina=False):
    """Pepita redondeada: tres anillos y una tapa."""
    n, u, v = axes
    sides, rot = 6, rnd.uniform(0, math.tau)
    wob = [rnd.uniform(0.88, 1.12) for _ in range(sides)]
    h = min(h, TOP - low)
    off = (rnd.uniform(-0.1, 0.1) * r, rnd.uniform(-0.1, 0.1) * r)
    ring = lambda k, up, s=0: [u * (p[0] + off[0] * s + math.cos(rot + i * math.tau / sides) * r * k * wob[i]) +
                               v * (p[1] + off[1] * s + math.sin(rot + i * math.tau / sides) * r * k * wob[i]) +
                               n * (low + up) for i in range(sides)]
    rings = [ring(0.82, -0.06), ring(1, h * 0.45), ring(0.62, h, 1)]
    light = (n * 0.4 + u * 0.5 + v * 0.75).normalized()
    mid = u * p[0] + v * p[1]
    for lo, hi, lift in ((rings[0], rings[1], 0), (rings[1], rings[2], 1)):
        for i in range(sides):
            j = (i + 1) % sides
            e = (lo[i] + lo[j]) / 2 - mid
            out = (e - n * e.dot(n)).normalized() + n * lift * 0.7
            t = out.normalized().dot(light)
            col = (TIP if t > 0.8 else SHINE if t > 0.35 else BASE if t > -0.3 else SHADE)
            if patina and lift and t < 0.6:
                col = ACCENT
            m.face([lo[i], lo[j], hi[j], hi[i]], (2, col), out)
    m.face(rings[2], (2, ACCENT if patina else SHINE), n)


def copper(m, rnd, axes):
    low = cv.geode(m, rnd, axes, 1.5, 0.08, 0.6, 0.9, [(0, cv.DARK), (0, cv.DEEP)], [(0, cv.DEEP), (0, cv.DARK)],
                   lip=[(2, RIM), (2, RIM_D)])
    a = rnd.uniform(0, math.tau)
    nugget(m, rnd, axes, (math.cos(a) * 0.22, math.sin(a) * 0.22), low, 0.66, 0.56)
    sizes = [0.46, 0.34, 0.42, 0.3]
    for k, r in enumerate(sizes):
        g = a + math.pi / 4 + k * math.tau / 4 + rnd.uniform(-0.15, 0.15)
        d = 0.82 if math.cos(g - a) > 0 else 0.72
        nugget(m, rnd, axes, (math.cos(g) * d, math.sin(g) * d), low, r, 0.3 + r * 0.35, patina=k == 1)


def iron(m, rnd, axes):
    diag = math.pi / 4 * rnd.choice((1, 3)) + rnd.uniform(-0.12, 0.12)

    def slit(a):  # elipse larga en diagonal, dentro de la cara
        c, s = math.cos(a - diag), math.sin(a - diag)
        r = 1 / math.sqrt((c / 2.15) ** 2 + (s / 0.98) ** 2)
        return min(r, 0.82 * EDGE / max(abs(math.cos(a)), abs(math.sin(a))))

    low = cv.geode(m, rnd, axes, slit, 0.05, 0.78, 0.7, [(0, cv.DARK), (0, cv.DEEP)], [(0, cv.DEEP), (0, cv.DARK)],
                   lip=[(3, ACCENT), (3, RIM)])
    ux, uy = math.cos(diag), math.sin(diag)
    for along, side, r, tilt, turn, h in ((-0.85, 0.12, 0.3, 1.08, 0.1, 1.9), (0.85, -0.12, 0.28, 1.08, math.pi + 0.1, 1.8),
                                         (0.1, 0.36, 0.3, 0.85, -0.2, 1.5), (-0.1, -0.36, 0.28, 0.85, math.pi - 0.2, 1.5),
                                         (-0.5, -0.15, 0.2, 0.5, 2.6, 1.0), (0.5, 0.15, 0.2, 0.5, -0.5, 1.0)):
        p = (ux * along - uy * side, uy * along + ux * side)
        cv.crystal(m, axes, p, low, r, tilt + rnd.uniform(-0.08, 0.08), diag + turn + rnd.uniform(-0.12, 0.12), h, 3,
                   sides=4, taper=0.85, tip=2.4)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Superficie",
            (("Block_Stone_v2", stone, 11), ("Block_Copper_v2", copper, 12), ("Block_Iron_v2", iron, 13)))
