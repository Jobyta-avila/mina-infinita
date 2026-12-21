"""Bloques rediseñados del Pozo 9 (Fragua Solar): Block_Topaz_v2, Block_SolarRuby_v2 y Block_StellarCore_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-nucleo.py, blender-superficie.py y
blender-caverna.py):
    blender -b copia.blend -P tools/blender-solar.py -- <carpeta de salida> [export]
Escribe PaletaSolar.png, MascaraSolar.png, RugosidadSolar.png y MetalSolar.png; con "export", también los FBX.

- Topacio: tres cristales de topacio con dos puntas, acostados en la piedra blanca.
- Rubí Solar: un rubí tallado en forma de gota, engastado en un bisel de oro.
- Núcleo Estelar: una estrella de ocho puntas facetada que brilla, sobre un fondo de bronce.
Ver "Diseño técnico - Bloques del Pozo 9".
"""
import importlib.util, math, os, sys

_spec = importlib.util.spec_from_file_location("nucleo", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-nucleo.py"))
nc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(nc)
sp, cv = nc.sp, nc.cv
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
LIGHT, MID, DARK, EDGE_T, DEEP = range(5)
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad, metal); fila 0 piedra blanca, 1 topacio, 2 rubí solar, 3 núcleo estelar
    [((236, 226, 204), 0, 200, 0), ((214, 200, 172), 0, 210, 0), ((184, 166, 136), 0, 220, 0), ((246, 238, 220), 0, 190, 0),
     ((140, 120, 92), 0, 230, 0)],
    [((245, 158, 11), 60, 30, 0), ((252, 196, 70), 90, 25, 0), ((190, 100, 10), 20, 40, 0), ((255, 236, 170), 140, 20, 0),
     ((255, 190, 60), 200, 40, 0), ((214, 170, 70), 0, 60, 230), ((150, 100, 50), 0, 80, 220)],
    [((210, 30, 40), 60, 25, 0), ((240, 80, 80), 100, 20, 0), ((140, 10, 24), 20, 35, 0), ((255, 190, 180), 160, 15, 0),
     ((255, 90, 60), 230, 40, 0), ((220, 176, 72), 0, 55, 235), ((170, 124, 48), 0, 75, 220)],
    [((176, 112, 56), 0, 70, 230), ((214, 150, 80), 0, 60, 235), ((120, 74, 36), 0, 90, 220), ((255, 250, 220), 255, 40, 0),
     ((255, 214, 90), 255, 50, 0), ((255, 160, 40), 220, 70, 0), ((255, 120, 20), 160, 90, 0)],
]


def topaz(m, rnd, axes):
    n, u, v = axes
    low = S - 0.5
    nc.pit(m, axes, low, (0, DARK), (0, MID))
    swap = rnd.random() < 0.5
    P = (lambda x, y: (y, x)) if swap else (lambda x, y: (x, y))
    at = lambda x, y, h: (lambda q: u * q[0] + v * q[1] + n * h)(P(x, y))
    for i, y in enumerate((-0.8, 0.0, 0.8)):
        L, w, e = 1.42 - abs(i - 1) * 0.14 + rnd.uniform(-0.05, 0.05), 0.31, 0.42
        h1, h2 = S - 0.32 - rnd.uniform(0, 0.08), TOP - rnd.uniform(0, 0.06)
        o = [(-L, y), (-L + e, y - w), (L - e, y - w), (L, y), (L - e, y + w), (-L + e, y + w)]  # cristal con dos puntas
        b_ = [at(x, yy, low) for x, yy in o]
        s_ = [at(x, yy, h1) for x, yy in o]
        ra, rb = at(-L + e, y, h2), at(L - e, y, h2)
        mid = at(0, y, low)
        for k in range(6):
            j = (k + 1) % 6
            m.face([b_[k], b_[j], s_[j], s_[k]], (1, SHADE), (s_[k] + s_[j]) / 2 - mid)
        side = lambda p_, q_: (p_ + q_) / 2 - mid + n
        m.face([s_[1], s_[2], rb, ra], (1, nc.lit(axes, side(s_[1], s_[2]))), side(s_[1], s_[2]))
        m.face([s_[4], s_[5], ra, rb], (1, nc.lit(axes, side(s_[4], s_[5]))), side(s_[4], s_[5]))
        m.face([s_[0], s_[1], ra], (1, GLOW), side(s_[0], s_[1]))
        m.face([s_[5], s_[0], ra], (1, TIP), side(s_[5], s_[0]))
        m.face([s_[2], s_[3], rb], (1, TIP), side(s_[2], s_[3]))
        m.face([s_[3], s_[4], rb], (1, GLOW), side(s_[3], s_[4]))


def drop(scale, rot, dy=-0.18):
    pts = [(0.0, 1.28)]
    for t in range(9):
        a = math.radians(20 - t * 220 / 8)
        pts.append((math.cos(a) * 0.92, dy + math.sin(a) * 0.92))
    c, s = math.cos(rot), math.sin(rot)
    return [((x * c - y * s) * scale, (x * s + y * c) * scale) for x, y in pts]


def solar_ruby(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (0, DARK), (0, MID))
    rot = rnd.choice((0, 1, 2, 3)) * math.pi / 2
    nc.column(m, axes, drop(1.14, rot), low, S - 0.3, 2, 0.92, RIM, RIM_D, bevel=0.08)  # bisel de oro
    base, table = drop(0.98, rot), drop(0.58, rot)
    hb, ht = S - 0.3, TOP - 0.02
    c = (sum(p[0] for p in base) / len(base), sum(p[1] for p in base) / len(base))
    for t in range(len(base)):
        w = (t + 1) % len(base)
        out = at(((base[t][0] + base[w][0]) / 2 - c[0], (base[t][1] + base[w][1]) / 2 - c[1]), 0)
        m.face([at(base[t], hb), at(base[w], hb), at(table[w], ht), at(table[t], ht)], (2, nc.lit(axes, out + n * 0.8)), out + n * 0.8)
    m.face([at(p, ht) for p in table], (2, SHINE), n)
    for k in range(4):  # rayitos de oro alrededor
        g = rot + math.pi / 4 + k * math.pi / 2
        ray = [(math.cos(g) * 1.62, math.sin(g) * 1.62), (math.cos(g + 0.16) * 1.2, math.sin(g + 0.16) * 1.2),
               (math.cos(g - 0.16) * 1.2, math.sin(g - 0.16) * 1.2)]
        nc.column(m, axes, ray, low, S - 0.24, 2, 0.6, RIM, RIM_D, bevel=0.05)


def stellar_core(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (3, SHADE), (3, BASE))
    rot = rnd.uniform(-0.1, 0.1)
    pts, hs = [], []
    for t in range(16):
        a = rot + t * math.tau / 16
        r = (1.52 if t % 4 == 0 else 1.18) if t % 2 == 0 else 0.62
        pts.append((math.cos(a) * r, math.sin(a) * r))
        hs.append(S - 0.32 if t % 2 == 0 else S - 0.2)
    peak = at((0, 0), TOP)
    for t in range(16):
        w = (t + 1) % 16
        out = at(((pts[t][0] + pts[w][0]) / 2, (pts[t][1] + pts[w][1]) / 2), 0)
        m.face([at(pts[t], hs[t]), at(pts[w], hs[w]), peak], (3, TIP if t % 2 else GLOW), out * 0.3 + n)
        m.face([at(pts[t], low), at(pts[w], low), at(pts[w], hs[w]), at(pts[t], hs[t])], (3, RIM), out)
    for sx in (1, -1):  # remaches de bronce
        for sy in (1, -1):
            stud = [(sx * 1.32 + math.cos(t * math.tau / 6) * 0.16, sy * 1.32 + math.sin(t * math.tau / 6) * 0.16) for t in range(6)]
            nc.column(m, axes, stud, low, S - 0.22, 3, 0.6, SHINE, SHADE, bevel=0.06)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Solar",
            (("Block_Topaz_v2", topaz, 91), ("Block_SolarRuby_v2", solar_ruby, 92), ("Block_StellarCore_v2", stellar_core, 93)))
    cv.image("MetalSolar", lambda c: (c[3],) * 3, _args[0], True)
