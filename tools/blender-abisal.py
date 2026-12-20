"""Bloques rediseñados del Pozo 5 (Glaciar Abisal): Block_Permafrost_v2, Block_Sapphire_v2 y Block_Cryocrystal_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-nucleo.py, blender-superficie.py y
blender-caverna.py):
    blender -b copia.blend -P tools/blender-abisal.py -- <carpeta de salida> [export]
Escribe PaletaAbisal.png, MascaraAbisal.png y RugosidadAbisal.png; con "export", también los FBX.

- Permafrost: escalones de capas: tierra congelada con piedritas abajo y placas de hielo arriba, con borde de escarcha.
- Zafiro: una gema tallada grande (mesa hexagonal y facetas) incrustada en un hueco del hielo.
- Criocristal: núcleo facetado que brilla en cian, con seis puntas de hielo alrededor como un copo de nieve.
Ver "Diseño técnico - Bloques del Pozo 5".
"""
import importlib.util, math, os, sys
from mathutils import Matrix, Vector

_spec = importlib.util.spec_from_file_location("nucleo", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-nucleo.py"))
nc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(nc)
sp, cv = nc.sp, nc.cv
S, EDGE, TOP = cv.S, cv.EDGE, cv.TOP
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)

cv.ROWS = [  # (color, brillo, rugosidad); fila 0 roca glaciar, 1 permafrost, 2 zafiro, 3 criocristal
    [((96, 110, 130), 0, 220), ((78, 90, 110), 0, 225), ((58, 68, 88), 0, 235), ((116, 130, 150), 0, 210),
     ((36, 42, 58), 0, 240)],
    [((118, 166, 206), 0, 110), ((162, 202, 234), 0, 95), ((80, 118, 160), 0, 130), ((236, 246, 255), 25, 80),
     ((168, 174, 184), 0, 220), ((128, 104, 88), 0, 235), ((92, 76, 66), 0, 240)],
    [((36, 82, 206), 25, 40), ((78, 134, 244), 45, 25), ((18, 42, 132), 5, 50), ((176, 206, 255), 90, 15),
     ((60, 120, 255), 150, 60), ((214, 232, 246), 0, 120), ((164, 190, 214), 0, 150)],
    [((198, 236, 248), 20, 60), ((232, 250, 255), 40, 45), ((128, 182, 212), 0, 80), ((255, 255, 255), 70, 30),
     ((80, 232, 255), 230, 80), ((150, 222, 242), 80, 120), ((90, 172, 212), 40, 150)],
]


def inside(cell, poly):
    """Recorta la celda convexa con el polígono convexo."""
    c = (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]
        nrm = (q[1] - p[1], p[0] - q[0])
        if nrm[0] * (c[0] - p[0]) + nrm[1] * (c[1] - p[1]) > 0:
            nrm = (-nrm[0], -nrm[1])
        cell = sp.clip(cell, nrm, nrm[0] * p[0] + nrm[1] * p[1])
        if len(cell) < 3:
            return cell
    return cell


def area(poly):
    return abs(sum(poly[t][0] * poly[t - 1][1] - poly[t - 1][0] * poly[t][1] for t in range(len(poly)))) / 2


def permafrost(m, rnd, axes):
    low = S - 0.5
    nc.pit(m, axes, low, (0, cv.DEEP), (0, cv.DEEP))
    k = EDGE - 0.08
    sq = [(-k, -k), (k, -k), (k, k), (-k, k)]
    cuts = [-k - 1, rnd.uniform(-0.8, -0.5), rnd.uniform(0.3, 0.6), k + 1]  # tres franjas a lo largo de v
    slope = [0, rnd.uniform(-0.35, 0.35), rnd.uniform(-0.35, 0.35), 0]
    gap = 0.07
    for band in range(3):
        poly = sp.clip(list(sq), (slope[band], -1), -(cuts[band] + gap))  # v >= corte de abajo
        poly = sp.clip(poly, (-slope[band + 1], 1), cuts[band + 1] - gap)  # v <= corte de arriba
        if len(poly) < 3:
            continue
        lo_v, hi_v = min(p[1] for p in poly), max(p[1] for p in poly)
        count = 3 if band == 0 else rnd.choice((2, 3))
        seeds = [(-k + (i + rnd.uniform(0.25, 0.75)) * 2 * k / count, rnd.uniform(lo_v, hi_v)) for i in range(count)]
        for cell in nc.cells(seeds, gap):
            piece = inside(cell, poly)
            if len(piece) < 3 or area(piece) < 0.08:
                continue
            if band == 0:  # tierra congelada
                nc.column(m, axes, piece, low, TOP - 0.16 - rnd.uniform(0, 0.06), 1, 0.8, RIM, RIM_D, bevel=0.12)
            else:  # placas de hielo con borde de escarcha
                top = TOP - (0.14 if band == 1 else 0.0) - rnd.uniform(0, 0.06)
                nc.column(m, axes, piece, low, top, 1, 0.78, rnd.choice((BASE, BASE, SHINE)), SHADE, bevel=0.16)
        if band == 0:  # piedritas atrapadas en la tierra
            for _ in range(2):
                x, y = rnd.uniform(-1.2, 1.2), rnd.uniform(lo_v + 0.25, max(lo_v + 0.3, hi_v - 0.25))
                r = rnd.uniform(0.2, 0.26)
                rock = [(x + math.cos(t * math.tau / 6 + 0.3) * r * rnd.uniform(0.85, 1.1), y + math.sin(t * math.tau / 6 + 0.3) * r * rnd.uniform(0.85, 1.1)) for t in range(6)]
                nc.column(m, axes, rock, low, TOP - 0.1, 1, 0.55, GLOW, GLOW, bevel=0.08)


def sapphire(m, rnd, axes):
    n, u, v = axes
    low = cv.geode(m, rnd, axes, 1.52, 0.05, 0.9, 0.82, [(0, cv.MID), (0, cv.DARK)], [(0, cv.DEEP), (0, cv.DARK)],
                   lip=[(2, RIM), (2, RIM_D)])
    a = rnd.uniform(0, math.tau)
    tilt = Matrix.Rotation(rnd.uniform(0.03, 0.06), 3, Vector((math.cos(a), math.sin(a), 0)))
    base = Matrix((u, v, n)).transposed()
    girdle_h, R, r = TOP - 0.42, 1.02, 0.6
    at = lambda x, y, h: base @ (tilt @ Vector((x, y, h - girdle_h))) + n * girdle_h
    spin = rnd.uniform(0, math.tau)
    G = [at(math.cos(spin + t * math.tau / 6) * R, math.sin(spin + t * math.tau / 6) * R, girdle_h) for t in range(6)]
    G2 = [at(math.cos(spin + t * math.tau / 6) * R, math.sin(spin + t * math.tau / 6) * R, girdle_h - 0.1) for t in range(6)]
    T = [at(math.cos(spin + (t + 0.5) * math.tau / 6) * r, math.sin(spin + (t + 0.5) * math.tau / 6) * r, TOP - 0.1) for t in range(6)]
    point = at(0, 0, low + 0.05)
    light = (n * 0.45 + u * 0.5 + v * 0.75).normalized()
    tone = lambda out: TIP if out.normalized().dot(light) > 0.75 else SHINE if out.normalized().dot(light) > 0.3 else BASE if out.normalized().dot(light) > -0.2 else SHADE
    for t in range(6):
        j = (t + 1) % 6
        o1 = (G[t] + G[j] + T[t]) / 3 - n * girdle_h
        m.face([G[t], G[j], T[t]], (2, tone(o1 + n * 0.6)), o1 + n * 0.6)  # facetas de la corona
        o2 = (T[t] + T[(t - 1) % 6] + G[t]) / 3 - n * girdle_h
        m.face([T[(t - 1) % 6], T[t], G[t]], (2, tone(o2 + n)), o2 + n)
        out = (G[t] + G[j]) / 2 - n * girdle_h
        m.face([G[t], G[j], G2[j], G2[t]], (2, SHADE), out)  # filo
        m.face([G2[t], G2[j], point], (2, GLOW if t % 2 else SHADE), out - n * 0.5)  # pabellón
    m.face(T, (2, SHINE), n)  # mesa
    for k in range(3):  # astillas de hielo en el borde
        g = spin + 0.5 + k * math.tau / 3 + rnd.uniform(-0.2, 0.2)
        cv.crystal(m, axes, (math.cos(g) * 1.2, math.sin(g) * 1.2), low, 0.14, 0.5, g + math.pi, 0.45, 3, sides=4, tip=1.4)


def cryocrystal(m, rnd, axes):
    n, u, v = axes
    low = cv.geode(m, rnd, axes, 1.55, 0.04, 0.78, 0.86, [(0, cv.DARK), (0, cv.DEEP)], [(3, GLOW), (3, RIM), (3, GLOW)],
                   lip=[(3, BASE), (3, SHADE)])
    a = rnd.uniform(0, math.tau)
    for k in range(6):  # puntas del copo
        g = a + k * math.tau / 6
        cv.crystal(m, axes, (math.cos(g) * 0.42, math.sin(g) * 0.42), low + 0.1, 0.17, 1.12, g, 1.05, 3, sides=4, tip=2.2, taper=0.9)
    # núcleo: bola facetada (dos anillos y dos tapas)
    c = n * (low + 0.45)
    rr = 0.56
    rot = rnd.uniform(0, math.tau)
    ring = lambda h, r, off: [c + n * h + (u * math.cos(rot + off + t * math.tau / 6) + v * math.sin(rot + off + t * math.tau / 6)) * r for t in range(6)]
    up, dn = ring(0.2, rr, 0), ring(-0.2, rr, math.pi / 6)
    top, bot = c + n * min(rr * 1.05, TOP - (low + 0.45)), c - n * rr
    for t in range(6):
        j = (t + 1) % 6
        m.face([up[t], up[j], top], (3, GLOW), (up[t] + up[j]) / 2 - c + n)
        m.face([dn[t], dn[j], bot], (3, GLOW), (dn[t] + dn[j]) / 2 - c - n)
        m.face([up[t], up[j], dn[j]], (3, TIP if t % 2 else GLOW), (up[t] + up[j] + dn[j]) / 3 - c)
        m.face([dn[t], dn[j], up[t]], (3, GLOW), (dn[t] + dn[j] + up[t]) / 3 - c)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Abisal",
            (("Block_Permafrost_v2", permafrost, 51), ("Block_Sapphire_v2", sapphire, 52), ("Block_Cryocrystal_v2", cryocrystal, 53)))
