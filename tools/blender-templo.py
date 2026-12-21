"""Bloques rediseñados del Pozo 6 (Ruinas Preciosas): Block_Jade_v2, Block_Malachite_v2 y Block_AncientRelic_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-nucleo.py, blender-superficie.py y
blender-caverna.py):
    blender -b copia.blend -P tools/blender-templo.py -- <carpeta de salida> [export]
Escribe PaletaTemplo.png, MascaraTemplo.png y RugosidadTemplo.png; con "export", también los FBX.

- Jade: muro de sillares de piedra del templo y, encima, un disco de jade pulido con agujero al centro (un "bi").
- Malaquita: pirámide escalonada de anillos octogonales, con bandas claras y oscuras como la piedra de malaquita.
- Reliquia Antigua: placa de oro en rombo con un núcleo de esmeralda que brilla, tachones de oro y esquinas de piedra tallada.
Ver "Diseño técnico - Bloques del Pozo 6".
"""
import importlib.util, math, os, sys

_spec = importlib.util.spec_from_file_location("nucleo", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-nucleo.py"))
nc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(nc)
sp, cv = nc.sp, nc.cv
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
LIGHT, MID, DARK, EDGE_T, DEEP = range(5)
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad); fila 0 piedra del templo, 1 jade, 2 malaquita, 3 reliquia
    [((118, 124, 104), 0, 220), ((96, 102, 86), 0, 228), ((72, 78, 66), 0, 235), ((134, 140, 118), 0, 212),
     ((38, 44, 38), 0, 242)],
    [((86, 184, 116), 10, 45), ((140, 216, 156), 25, 35), ((44, 128, 80), 0, 55), ((198, 244, 208), 60, 25),
     ((96, 204, 128), 90, 40), ((74, 100, 62), 0, 230), ((54, 74, 48), 0, 238)],
    [((18, 156, 100), 15, 50), ((70, 206, 146), 30, 40), ((8, 86, 62), 0, 60), ((156, 242, 204), 70, 30),
     ((30, 226, 156), 140, 50), ((40, 66, 56), 0, 220), ((24, 42, 38), 0, 235)],
    [((214, 172, 58), 0, 60), ((246, 206, 92), 15, 45), ((140, 104, 30), 0, 80), ((255, 236, 150), 50, 30),
     ((60, 230, 160), 255, 60), ((112, 116, 98), 0, 222), ((70, 74, 62), 0, 236)],
]


def poly_ngon(c, r, sides, rot, wob=None):
    return [(c[0] + math.cos(rot + t * math.tau / sides) * r * (wob[t] if wob else 1),
             c[1] + math.sin(rot + t * math.tau / sides) * r * (wob[t] if wob else 1)) for t in range(sides)]


def bricks(m, rnd, axes, low, skip=None):
    """Sillares en tres hiladas trabadas, con juntas oscuras. `skip(poly)` descarta los que quedan tapados."""
    k = EDGE - 0.08
    gap = 0.06
    rows = [-k, -k / 3, k / 3, k]
    for r in range(3):
        cut = rnd.uniform(-0.35, 0.35) + (0.9 if r % 2 else -0.9) * 0.6
        xs = [-k, cut, k] if r != 1 else [-k, cut - 0.95, cut + 0.95, k]
        for i in range(len(xs) - 1):
            poly = [(xs[i] + gap, rows[r] + gap), (xs[i + 1] - gap, rows[r] + gap),
                    (xs[i + 1] - gap, rows[r + 1] - gap), (xs[i] + gap, rows[r + 1] - gap)]
            if skip and skip(poly):
                continue
            top = TOP - 0.22 - rnd.uniform(0, 0.08)
            nc.column(m, axes, poly, low, top, 0, 0.86, rnd.choice((LIGHT, LIGHT, MID, EDGE_T)), DARK, bevel=0.1)


def jade(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (0, DEEP), (0, DEEP))
    c = (rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08))
    R, r, sides = 1.14, 0.38, 12
    bricks(m, rnd, axes, low, skip=lambda poly: all(math.hypot(x - c[0], y - c[1]) < R - 0.05 for x, y in poly))
    rot = rnd.uniform(0, math.tau)
    top, bev = TOP, 0.14
    hole = S - 0.42  # fondo del agujero
    o0 = poly_ngon(c, R, sides, rot)
    o1 = poly_ngon(c, R - bev, sides, rot)
    i1 = poly_ngon(c, r + bev, sides, rot)
    i0 = poly_ngon(c, r, sides, rot)
    for t in range(sides):
        w = (t + 1) % sides
        out = (at(o0[t], 0) + at(o0[w], 0) - at(c, 0) * 2).normalized()
        m.face([at(o0[t], low), at(o0[w], low), at(o0[w], top - bev), at(o0[t], top - bev)], (1, SHADE), out)
        m.face([at(o0[t], top - bev), at(o0[w], top - bev), at(o1[w], top), at(o1[t], top)], (1, nc.lit(axes, out + n)), out + n)
        m.face([at(o1[t], top), at(o1[w], top), at(i1[w], top), at(i1[t], top)], (1, BASE if t % 2 else SHINE), n)
        m.face([at(i1[t], top), at(i1[w], top), at(i0[w], top - bev), at(i0[t], top - bev)], (1, nc.lit(axes, n - out)), n - out)
        m.face([at(i0[t], top - bev), at(i0[w], top - bev), at(i0[w], hole), at(i0[t], hole)], (1, SHADE), -out)
    m.face([at(p, hole) for p in i0], (0, DARK), n)


def malachite(m, rnd, axes):
    low = S - 0.56
    nc.pit(m, axes, low, (2, RIM_D), (2, RIM_D))
    rot = rnd.uniform(0, math.tau)
    c = (rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12))
    foot = low
    tiers = ((1.46, S - 0.36, SHADE), (1.08, S - 0.24, SHINE), (0.72, S - 0.12, SHADE), (0.36, TOP, TIP))
    for k, (r, top, tone) in enumerate(tiers):
        wob = [rnd.uniform(0.94, 1.03) for _ in range(8)]
        poly = poly_ngon((c[0] * k / 3, c[1] * k / 3), r, 8, rot + k * 0.12, wob)
        nc.column(m, axes, poly, foot, top, 2, 0.84, tone, BASE if tone == SHADE else SHADE, bevel=0.07)
        foot = top - 0.05


def relic(m, rnd, axes):
    low = S - 0.5
    nc.pit(m, axes, low, (3, RIM_D), (3, RIM_D))
    k = EDGE - 0.08
    rot = rnd.uniform(-0.05, 0.05)  # rombo: puntas hacia los lados de la cara
    d = 1.46
    plaque = poly_ngon((0, 0), d, 4, rot)
    for sx in (1, -1):  # esquinas de piedra tallada
        for sy in (1, -1):
            corner = [(sx * k, sy * k), (sx * k, sy * 0.12), (sx * 0.12, sy * k)]
            nc.column(m, axes, corner, low, TOP - 0.2, 0, 0.8, LIGHT, DARK, bevel=0.1)
            stud = poly_ngon((sx * (k - 0.42), sy * (k - 0.42)), 0.17, 6, rnd.uniform(0, 1))
            nc.column(m, axes, stud, TOP - 0.25, TOP - 0.06, 3, 0.55, TIP, SHADE, bevel=0.06)
    nc.column(m, axes, plaque, low, S - 0.24, 3, 0.86, BASE, SHADE, bevel=0.14)
    inner = poly_ngon((0, 0), 0.92, 4, rot)
    nc.column(m, axes, inner, S - 0.29, S - 0.16, 3, 0.85, SHINE, SHADE, bevel=0.06)
    core = poly_ngon((0, 0), 0.48, 8, rot + math.pi / 8)
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    mid = [at((p[0] * 0.9, p[1] * 0.9), S - 0.08) for p in core]
    peak = at((0, 0), TOP)
    for t in range(8):
        w = (t + 1) % 8
        out = ((mid[t] + mid[w]) / 2 - at((0, 0), S - 0.08)).normalized()
        m.face([at(core[t], S - 0.2), at(core[w], S - 0.2), mid[w], mid[t]], (3, SHADE), out)
        m.face([mid[t], mid[w], peak], (3, GLOW), out * 0.5 + n)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Templo",
            (("Block_Jade_v2", jade, 61), ("Block_Malachite_v2", malachite, 62), ("Block_AncientRelic_v2", relic, 63)))
