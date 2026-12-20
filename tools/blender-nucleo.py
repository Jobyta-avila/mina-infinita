"""Bloques rediseñados del Pozo 4 (Núcleo Volcánico): Block_Basalt_v2, Block_Obsidian_v2 y Block_Magma_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-caverna.py y blender-superficie.py):
    blender -b copia.blend -P tools/blender-nucleo.py -- <carpeta de salida> [export]
Escribe PaletaNucleo.png, MascaraNucleo.png y RugosidadNucleo.png; con "export", también los FBX.

- Basalto: tapas de columnas hexagonales a distintas alturas, juntas oscuras con un hilo de brillo al fondo.
- Obsidiana: cuñas gruesas de vidrio negro que rompen la roca, con filos morados.
- Magma: placas de corteza separadas por grietas anchas de lava y un núcleo abultado al centro.
Misma paleta que la Calzada Volcánica del parkour. Ver "Diseño técnico - Bloques del Pozo 4".
"""
import importlib.util, math, os, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("superficie", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-superficie.py"))
sp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sp)
cv = sp.cv
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad); fila 0 roca de basalto, 1 basalto, 2 obsidiana, 3 magma
    [((84, 86, 92), 0, 225), ((68, 70, 76), 0, 230), ((52, 54, 60), 0, 235), ((98, 100, 106), 0, 215),
     ((30, 30, 36), 0, 240)],
    [((80, 82, 88), 0, 215), ((102, 104, 110), 0, 205), ((54, 56, 62), 0, 225), ((122, 124, 130), 0, 200),
     ((214, 78, 22), 90, 200), ((40, 40, 46), 0, 235), ((30, 30, 36), 0, 240)],
    [((24, 20, 32), 0, 30), ((84, 70, 118), 15, 20), ((10, 8, 16), 0, 35), ((150, 116, 214), 70, 15),
     ((140, 70, 230), 160, 40), ((92, 70, 130), 20, 60), ((60, 46, 88), 0, 80)],
    [((58, 44, 40), 0, 220), ((82, 62, 54), 0, 210), ((38, 30, 28), 0, 230), ((255, 140, 30), 220, 120),
     ((255, 216, 92), 255, 110), ((255, 98, 22), 200, 150), ((222, 66, 14), 170, 160)],
]


def lit(axes, out):
    n, u, v = axes
    t = out.normalized().dot((n * 0.45 + u * 0.5 + v * 0.75).normalized())
    return TIP if t > 0.8 else SHINE if t > 0.35 else BASE if t > -0.05 else SHADE


def pit(m, axes, low, floor, wall):
    """Hueco de la cara: fondo y cuatro paredes que se angostan (no chocan con el hueco de la cara vecina)."""
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    sq = [(-EDGE, -EDGE), (EDGE, -EDGE), (EDGE, EDGE), (-EDGE, EDGE)]
    deep = [(x / EDGE * 1.54, y / EDGE * 1.54) for x, y in sq]
    m.face([at(p, low) for p in deep], floor, n)
    for i, p in enumerate(sq):
        q = sq[(i + 1) % 4]
        m.face([at(p, S), at(q, S), at(deep[(i + 1) % 4], low), at(deep[i], low)], wall, n - (at(p, 0) + at(q, 0)) * 0.2)


def cells(seeds, gap, margin=0.08):
    """Polígonos de Voronoi de las semillas dentro de la cara, separados por `gap` a cada lado."""
    k = EDGE - margin
    out = []
    for i, a in enumerate(seeds):
        poly = [(-k, -k), (k, -k), (k, k), (-k, k)]
        for j, b in enumerate(seeds):
            if i != j:
                d = (b[0] - a[0], b[1] - a[1])
                l = math.hypot(*d)
                d = (d[0] / l, d[1] / l)
                poly = sp.clip(poly, d, ((a[0] + b[0]) / 2) * d[0] + ((a[1] + b[1]) / 2) * d[1] - gap)
        out.append(poly)
    return out


def column(m, axes, poly, low, top, row, crown_scale, crown_tone, wall_tone=None, bevel=0.14):
    """Prisma del polígono desde el fondo hasta `top`, con el canto biselado."""
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    c = (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
    foot = [tuple(max(-1.5, min(1.5, x)) for x in p) for p in poly]
    shoulder = [at(p, top - bevel) for p in poly]
    crown = [at((c[0] + (p[0] - c[0]) * crown_scale, c[1] + (p[1] - c[1]) * crown_scale), top) for p in poly]
    for t in range(len(poly)):
        w = (t + 1) % len(poly)
        out = ((shoulder[t] + shoulder[w]) / 2 - at(c, top - bevel)).normalized()
        m.face([at(foot[t], low), at(foot[w], low), shoulder[w], shoulder[t]], (row, wall_tone if wall_tone is not None else SHADE), out)
        m.face([shoulder[t], shoulder[w], crown[w], crown[t]], (row, lit(axes, out + n)), out + n)
    m.face(crown, (row, crown_tone), n)


def basalt(m, rnd, axes):
    low = S - 0.46
    pit(m, axes, low, (1, GLOW), (1, RIM_D))
    d, a = 1.42, rnd.uniform(0, math.pi / 3)
    lattice = [(0, 0)] + [(math.cos(a + k * math.pi / 3) * d, math.sin(a + k * math.pi / 3) * d) for k in range(6)]
    lattice += [(math.cos(a + math.pi / 6 + k * math.pi / 3) * d * 1.732, math.sin(a + math.pi / 6 + k * math.pi / 3) * d * 1.732) for k in range(6)]
    seeds = [(x + rnd.uniform(-0.06, 0.06), y + rnd.uniform(-0.06, 0.06)) for x, y in lattice]
    for i, poly in enumerate(cells(seeds, 0.06)):
        if len(poly) < 3 or abs(sum(poly[t][0] * poly[t - 1][1] - poly[t - 1][0] * poly[t][1] for t in range(len(poly)))) < 0.12:
            continue  # trozo demasiado chico en la esquina
        top = TOP - (0.0 if i == 0 else rnd.choice((0.0, 0.1, 0.18, 0.26)))
        column(m, axes, poly, low, top, 1, 0.8, rnd.choice((BASE, BASE, SHINE)), RIM)


def obsidian(m, rnd, axes):
    low = cv.geode(m, rnd, axes, 1.52, 0.06, 0.86, 0.8, [(0, cv.DARK), (0, cv.DEEP)], [(0, cv.DEEP), (2, SHADE)],
                   lip=[(2, RIM), (2, RIM_D)])
    a = rnd.uniform(0, math.tau)
    cv.crystal(m, axes, (math.cos(a) * 0.12, math.sin(a) * 0.12), low, 0.72, 0.1, a, 1.3, 2, sides=4, tip=1.0, taper=0.8)
    for k, (r, tilt) in enumerate(((0.46, 0.45), (0.4, 0.5), (0.36, 0.55))):
        g = a + math.pi + (k - 1) * 1.15 + rnd.uniform(-0.15, 0.15)
        cv.crystal(m, axes, (math.cos(g) * 0.82, math.sin(g) * 0.86), low, r, tilt, g, 1.0, 2, sides=3, tip=1.3, taper=0.8)


def magma(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    pit(m, axes, low, (3, GLOW), (3, SHADE))
    a = rnd.uniform(0, math.tau)
    ring = [(math.cos(a + k * math.tau / 5) * 1.3 * rnd.uniform(0.95, 1.08), math.sin(a + k * math.tau / 5) * 1.3 * rnd.uniform(0.95, 1.08))
            for k in range(5)]
    polys = cells([(0, 0)] + ring, 0.17)
    for poly in polys[1:]:  # corteza: placas oscuras, encendidas por debajo
        column(m, axes, poly, low, TOP - rnd.uniform(0.0, 0.16), 3, 0.78, rnd.choice((BASE, BASE, SHINE)), RIM, bevel=0.16)
    core = polys[0]  # núcleo: domo encendido
    c = (sum(p[0] for p in core) / len(core), sum(p[1] for p in core) / len(core))
    mid = [at((c[0] + (p[0] - c[0]) * 0.92, c[1] + (p[1] - c[1]) * 0.92), TOP - 0.3) for p in core]
    upper = [at((c[0] + (p[0] - c[0]) * 0.55, c[1] + (p[1] - c[1]) * 0.55), TOP - 0.06) for p in core]
    peak = at(c, TOP)
    for t in range(len(core)):
        w = (t + 1) % len(core)
        out = ((mid[t] + mid[w]) / 2 - at(c, TOP - 0.3)).normalized()
        m.face([at(core[t], low), at(core[w], low), mid[w], mid[t]], (3, RIM), out)
        m.face([mid[t], mid[w], upper[w], upper[t]], (3, TIP), out + n)
        m.face([upper[t], upper[w], peak], (3, GLOW), out * 0.4 + n)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Nucleo",
            (("Block_Basalt_v2", basalt, 41), ("Block_Obsidian_v2", obsidian, 42), ("Block_Magma_v2", magma, 43)))
