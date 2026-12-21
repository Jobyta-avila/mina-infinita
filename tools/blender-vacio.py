"""Bloques rediseñados del Pozo 8 (Abismo del Vacío): Block_Shadowstone_v2, Block_DarkAmethyst_v2 y Block_DarkMatter_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-nucleo.py, blender-superficie.py y
blender-caverna.py):
    blender -b copia.blend -P tools/blender-vacio.py -- <carpeta de salida> [export]
Escribe PaletaVacio.png, MascaraVacio.png y RugosidadVacio.png; con "export", también los FBX.

- Sombrita: losa negra partida por una grieta en zigzag que brilla en violeta, con esquirlas que flotan sobre la grieta.
- Amatista Oscura: una gema bipiramidal grande en un hueco redondo, con tres esquirlas que flotan a su alrededor.
- Materia Oscura: un núcleo que brilla, saliendo del fondo, abrazado por cuatro garras negras con la cara interior magenta.
Ver "Diseño técnico - Bloques del Pozo 8".
"""
import importlib.util, math, os, sys
from mathutils import Matrix, Vector

_spec = importlib.util.spec_from_file_location("nucleo", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-nucleo.py"))
nc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(nc)
sp, cv = nc.sp, nc.cv
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
LIGHT, MID, DARK, EDGE_T, DEEP = range(5)
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad); fila 0 roca abisal, 1 sombrita, 2 amatista oscura, 3 materia oscura
    [((60, 56, 74), 0, 225), ((46, 42, 58), 0, 230), ((32, 30, 42), 0, 238), ((76, 70, 92), 0, 215),
     ((16, 14, 22), 0, 245)],
    [((44, 42, 54), 0, 230), ((64, 60, 78), 0, 220), ((26, 24, 32), 0, 238), ((88, 82, 106), 0, 210),
     ((176, 92, 255), 255, 90), ((122, 58, 214), 160, 110), ((70, 30, 128), 70, 140)],
    [((92, 44, 160), 20, 40), ((130, 78, 206), 45, 30), ((52, 22, 104), 0, 50), ((198, 158, 246), 80, 20),
     ((156, 84, 255), 210, 60), ((42, 38, 54), 0, 220), ((26, 24, 34), 0, 235)],
    [((34, 30, 40), 0, 220), ((54, 50, 64), 0, 210), ((18, 16, 22), 0, 238), ((240, 76, 206), 210, 80),
     ((196, 116, 255), 255, 60), ((126, 62, 226), 180, 90), ((255, 210, 255), 255, 40)],
]


def bipyramid(m, axes, p, r, up, down, sides, rot, row, tilt=None):
    """Bipirámide (gema o esquirla) centrada en p = (u, v, h), con tonos según la luz."""
    n, u, v = axes
    c = u * p[0] + v * p[1] + n * p[2]
    base = Matrix((u, v, n)).transposed()
    if tilt is not None:
        base = base @ tilt
    ring = [c + base @ Vector((math.cos(rot + t * math.tau / sides) * r, math.sin(rot + t * math.tau / sides) * r, 0)) for t in range(sides)]
    top, bot = c + base @ Vector((0, 0, up)), c + base @ Vector((0, 0, -down))
    for t in range(sides):
        w = (t + 1) % sides
        out = (ring[t] + ring[w]) / 2 - c
        m.face([ring[t], ring[w], top], (row, nc.lit(axes, out + (top - c).normalized() * out.length)), out + (top - c) * 0.5)
        m.face([ring[t], ring[w], bot], (row, SHADE), out + (bot - c) * 0.5)


def shadowstone(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (1, GLOW), (0, DARK))
    k, g = 1.5, 0.15
    steps = 5
    ys = [-k + i * 2 * k / steps for i in range(steps + 1)]
    xs = [rnd.uniform(-0.15, 0.15) + (0.32 if i % 2 else -0.32) for i in range(steps + 1)]
    xs[0], xs[-1] = rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2)
    swap = rnd.random() < 0.5
    P = (lambda x, y: (y, x)) if swap else (lambda x, y: (x, y))
    for side, tops, tone in ((-1, (S - 0.3, S - 0.22), BASE), (1, (S - 0.26, S - 0.34), SHINE)):
        edge = [(xs[i] + side * g, ys[i]) for i in range(steps + 1)]
        h = lambda x: tops[0] + (tops[1] - tops[0]) * ((x * side + k) / (2 * k))  # la losa se inclina un poco
        for i in range(steps):  # tapa en tiras convexas
            a, b = edge[i], edge[i + 1]
            quad = [P(side * k, a[1]), P(*a), P(*b), P(side * k, b[1])]
            hs = [h(side * k), h(a[0]), h(b[0]), h(side * k)]
            m.face([at(q, z) for q, z in zip(quad, hs)], (1, tone), n)
            m.face([at(P(*a), low), at(P(*b), low), at(P(*b), h(b[0])), at(P(*a), h(a[0]))], (1, RIM), at(P(-side, 0), 0))
        m.face([at(P(side * k, -k), low), at(P(side * k, k), low), at(P(side * k, k), h(side * k)), at(P(side * k, -k), h(side * k))],
               (1, SHADE), at(P(side, 0), 0))
        for y, e in ((-k, edge[0]), (k, edge[-1])):
            m.face([at(P(side * k, y), low), at(P(e[0], y), low), at(P(e[0], y), h(e[0])), at(P(side * k, y), h(side * k))],
                   (1, SHADE), at(P(0, y), 0))
    for i in (1, 3):  # esquirlas que flotan sobre la grieta
        x, y = (xs[i] + xs[i + 1]) / 2, (ys[i] + ys[i + 1]) / 2
        bipyramid(m, axes, (*P(x, y), S - 0.2), 0.2, 0.17, 0.17, 4, rnd.uniform(0, 1), 1)


def dark_amethyst(m, rnd, axes):
    low = cv.geode(m, rnd, axes, 1.45, 0.06, 0.84, 0.82, [(2, RIM), (2, RIM_D)], [(2, GLOW), (2, RIM)], lip=[(0, LIGHT), (0, MID)])
    a = rnd.uniform(0, math.tau)
    tilt = Matrix.Rotation(rnd.uniform(0.08, 0.15), 3, Vector((math.cos(a), math.sin(a), 0)))
    up, down = 0.6, 0.24
    bipyramid(m, axes, (0, 0, TOP - up - 0.02), 0.74, up, down, 6, a, 2, tilt)
    for k in range(3):
        g = a + 0.5 + k * math.tau / 3
        bipyramid(m, axes, (math.cos(g) * 1.02, math.sin(g) * 1.02, low + 0.42 + 0.08 * k), 0.15, 0.22, 0.22, 4, g, 2)


def dark_matter(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (3, RIM), (3, SHADE))
    rr = 0.56
    c = n * (TOP - rr)
    rot = rnd.uniform(0, math.tau)
    ring = lambda h, r, off: [c + n * h + (u * math.cos(rot + off + t * math.tau / 6) + v * math.sin(rot + off + t * math.tau / 6)) * r for t in range(6)]
    upr, dnr = ring(0.2, rr, 0), ring(-0.2, rr, math.pi / 6)
    top, bot = c + n * rr, c - n * rr
    for t in range(6):  # núcleo
        j = (t + 1) % 6
        m.face([upr[t], upr[j], top], (3, RIM_D if t % 2 else GLOW), (upr[t] + upr[j]) / 2 - c + n)
        m.face([upr[t], upr[j], dnr[j]], (3, GLOW), (upr[t] + upr[j] + dnr[j]) / 3 - c)
        m.face([dnr[t], dnr[j], upr[t]], (3, GLOW), (dnr[t] + dnr[j] + upr[t]) / 3 - c)
        m.face([dnr[t], dnr[j], bot], (3, GLOW), (dnr[t] + dnr[j]) / 2 - c - n)
    a = math.pi / 4 + rnd.uniform(-0.12, 0.12)
    for k in range(4):  # garras
        g = a + k * math.tau / 4
        p1 = at((math.cos(g - 0.5) * 0.74, math.sin(g - 0.5) * 0.74), low)
        p2 = at((math.cos(g + 0.5) * 0.74, math.sin(g + 0.5) * 0.74), low)
        q2 = at((math.cos(g + 0.2) * 1.58, math.sin(g + 0.2) * 1.58), low)
        q1 = at((math.cos(g - 0.2) * 1.58, math.sin(g - 0.2) * 1.58), low)
        tip = at((math.cos(g) * 1.0, math.sin(g) * 1.0), TOP - 0.04)
        mid = at((math.cos(g) * 1.15, math.sin(g) * 1.15), 0)
        m.face([p1, p2, tip], (3, TIP), -mid)
        for a_, b_ in ((p2, q2), (q2, q1), (q1, p1)):
            out = (a_ + b_) / 2 - mid
            m.face([a_, b_, tip], (3, nc.lit(axes, out + n * 0.6)), out)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Vacio",
            (("Block_Shadowstone_v2", shadowstone, 81), ("Block_DarkAmethyst_v2", dark_amethyst, 82), ("Block_DarkMatter_v2", dark_matter, 83)))
