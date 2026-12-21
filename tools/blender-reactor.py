"""Bloques rediseñados del Pozo 7 (Fosa Radiactiva): Block_Titanium_v2, Block_Uranium_v2 y Block_Plutonium_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-nucleo.py, blender-superficie.py y
blender-caverna.py):
    blender -b copia.blend -P tools/blender-reactor.py -- <carpeta de salida> [export]
Escribe PaletaReactor.png, MascaraReactor.png, RugosidadReactor.png y MetalReactor.png; con "export", también los FBX.

- Titanio: placa blindada octogonal con tres costillas en relieve y cuatro pernos hexagonales en las esquinas.
- Uranio: siete barras de combustible redondas que brillan en verde, cada una con su collar de acero.
- Plutonio: el trébol de radiación en relieve que brilla en verde lima, con un núcleo al centro y esquinas de alerta ámbar.
Ver "Diseño técnico - Bloques del Pozo 7".
"""
import importlib.util, math, os, sys

_spec = importlib.util.spec_from_file_location("nucleo", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-nucleo.py"))
nc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(nc)
sp, cv = nc.sp, nc.cv
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
LIGHT, MID, DARK, EDGE_T, DEEP = range(5)
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad, metal); fila 0 acero del marco, 1 titanio, 2 uranio, 3 plutonio
    [((96, 102, 108), 0, 150, 160), ((76, 82, 88), 0, 160, 160), ((56, 60, 66), 0, 175, 150), ((118, 124, 130), 0, 140, 170),
     ((30, 32, 36), 0, 220, 60)],
    [((150, 160, 176), 0, 80, 235), ((192, 202, 216), 0, 65, 240), ((102, 112, 128), 0, 95, 230), ((232, 238, 246), 0, 50, 245),
     ((64, 70, 80), 0, 140, 200), ((124, 132, 144), 0, 90, 230), ((86, 92, 102), 0, 110, 220)],
    [((72, 204, 40), 120, 90, 0), ((132, 240, 72), 180, 80, 0), ((40, 124, 22), 60, 110, 0), ((214, 255, 140), 235, 60, 0),
     ((96, 255, 44), 255, 70, 0), ((80, 86, 94), 0, 120, 210), ((46, 50, 56), 0, 150, 190)],
    [((54, 56, 60), 0, 200, 60), ((78, 80, 86), 0, 190, 60), ((34, 36, 40), 0, 215, 50), ((255, 182, 40), 70, 110, 0),
     ((168, 255, 64), 255, 60, 0), ((112, 212, 42), 150, 80, 0), ((196, 118, 20), 25, 130, 0)],
]


def ngon(c, r, sides, rot=0.0):
    return [(c[0] + math.cos(rot + t * math.tau / sides) * r, c[1] + math.sin(rot + t * math.tau / sides) * r) for t in range(sides)]


def prism(m, axes, poly, low, top, wall, rim, crown, bevel=0.06, scale=0.85):
    """Prisma convexo con tonos fijos (pared, canto y tapa)."""
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    c = (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
    shoulder = [at(p, top - bevel) for p in poly]
    cap = [at((c[0] + (p[0] - c[0]) * scale, c[1] + (p[1] - c[1]) * scale), top) for p in poly]
    for t in range(len(poly)):
        w = (t + 1) % len(poly)
        out = ((shoulder[t] + shoulder[w]) / 2 - at(c, top - bevel)).normalized()
        m.face([at(poly[t], low), at(poly[w], low), shoulder[w], shoulder[t]], wall, out)
        m.face([shoulder[t], shoulder[w], cap[w], cap[t]], rim, out + n)
    m.face(cap, crown, n)


def titanium(m, rnd, axes):
    low = S - 0.5
    nc.pit(m, axes, low, (0, DEEP), (0, DARK))
    h, cut = 1.42, 0.72
    plate = [(-h + cut, -h), (h - cut, -h), (h, -h + cut), (h, h - cut), (h - cut, h), (-h + cut, h), (-h, h - cut), (-h, -h + cut)]
    nc.column(m, axes, plate, low, S - 0.32, 1, 0.9, BASE, SHADE, bevel=0.12)
    swap = rnd.random() < 0.5
    for y in (-0.62, 0.0, 0.62):  # costillas
        w, l = 0.15, 0.98
        rib = [(-l, y - w), (l, y - w), (l, y + w), (-l, y + w)]
        if swap:
            rib = [(b, a) for a, b in rib]
        nc.column(m, axes, rib, S - 0.36, TOP - 0.04, 1, 0.7, SHINE, SHADE, bevel=0.07)
    for sx in (1, -1):  # pernos
        for sy in (1, -1):
            bolt = ngon((sx * 1.3, sy * 1.3), 0.2, 6, rnd.uniform(0, 1))
            prism(m, axes, bolt, low, S - 0.18, (0, MID), (0, LIGHT), (0, EDGE_T), bevel=0.06, scale=0.7)


def uranium(m, rnd, axes):
    low = cv.geode(m, rnd, axes, 1.5, 0.04, 0.86, 0.8, [(2, RIM), (2, RIM_D)], [(2, RIM_D)], lip=[(0, LIGHT), (0, MID)])
    a = math.pi / 4 + rnd.uniform(-0.15, 0.15)
    tops = [TOP - 0.1, TOP - 0.22, TOP - 0.04, TOP - 0.3]
    rnd.shuffle(tops)
    rods = [((0.0, 0.0), 0.34, TOP)] + [((math.cos(a + k * math.tau / 4) * 0.8, math.sin(a + k * math.tau / 4) * 0.8), 0.26, tops[k])
                                        for k in range(4)]
    for c, r, top in rods:
        prism(m, axes, ngon(c, r + 0.08, 6, a), low - 0.05, low + 0.25, (2, RIM), (2, RIM), (2, RIM_D), bevel=0.06, scale=0.8)
        nc.column(m, axes, ngon(c, r, 6, a + 0.5), low + 0.15, top, 2, 0.62, TIP, BASE, bevel=0.1)


def plutonium(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (3, SHADE), (3, BASE))
    a = rnd.uniform(0, math.tau)
    r1, r2, top, steps = 0.6, 1.42, TOP - 0.1, 4
    for k in range(3):  # aspas del trébol
        g0 = a + k * math.tau / 3
        ang = [g0 + i * (math.pi / 3) / steps for i in range(steps + 1)]
        inner = [(math.cos(g) * r1, math.sin(g) * r1) for g in ang]
        outer = [(math.cos(g) * r2, math.sin(g) * r2) for g in ang]
        mid = ((math.cos(g0 + math.pi / 6), math.sin(g0 + math.pi / 6)))
        for i in range(steps):
            m.face([at(inner[i], top), at(inner[i + 1], top), at(outer[i + 1], top), at(outer[i], top)], (3, GLOW), n)
            m.face([at(outer[i], low), at(outer[i + 1], low), at(outer[i + 1], top), at(outer[i], top)], (3, RIM),
                   at(outer[i], 0) + at(outer[i + 1], 0))
            m.face([at(inner[i], low), at(inner[i + 1], low), at(inner[i + 1], top), at(inner[i], top)], (3, RIM),
                   -(at(inner[i], 0) + at(inner[i + 1], 0)))
        for e, sgn in ((0, -1), (steps, 1)):
            side = at((-math.sin(ang[e]) * sgn, math.cos(ang[e]) * sgn), 0)
            m.face([at(inner[e], low), at(outer[e], low), at(outer[e], top), at(inner[e], top)], (3, RIM), side)
    core = ngon((0, 0), 0.4, 8, a)  # núcleo
    mid = [at((p[0] * 0.75, p[1] * 0.75), TOP - 0.12) for p in core]
    peak = at((0, 0), TOP)
    for t in range(8):
        w = (t + 1) % 8
        out = at(core[t], 0) + at(core[w], 0)
        m.face([at(core[t], low), at(core[w], low), mid[w], mid[t]], (3, RIM), out)
        m.face([mid[t], mid[w], peak], (3, GLOW), out * 0.4 + n)
    k = EDGE - 0.1
    for sx in (1, -1):  # esquinas de alerta
        for sy in (1, -1):
            tri = [(sx * k, sy * k), (sx * k, sy * (k - 0.7)), (sx * (k - 0.7), sy * k)]
            prism(m, axes, tri, low, S - 0.16, (3, RIM_D), (3, TIP), (3, TIP), bevel=0.05, scale=0.75)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Reactor",
            (("Block_Titanium_v2", titanium, 71), ("Block_Uranium_v2", uranium, 72), ("Block_Plutonium_v2", plutonium, 73)))
    cv.image("MetalReactor", lambda c: (c[3],) * 3, _args[0], True)
