"""Bloques rediseñados del Pozo 10 (Dimensión Cósmica): Block_Meteorite_v2, Block_AstralCrystal_v2 y Block_Singularity_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-nucleo.py, blender-superficie.py y
blender-caverna.py):
    blender -b copia.blend -P tools/blender-astral.py -- <carpeta de salida> [export]
Escribe PaletaAstral.png, MascaraAstral.png, RugosidadAstral.png y MetalAstral.png; con "export", también los FBX.

- Meteorito: una roca espacial abultada y facetada, con caras de polvo de estrellas que brillan en cian y pepitas de oro.
- Cristal Astral: una luna creciente de cristal cian facetado, con tres estrellitas de oro.
- Singularidad: una esfera negra brillante con un disco de luz cian, magenta y violeta alrededor, y remaches de acero.
Ver "Diseño técnico - Bloques del Pozo 10".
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

cv.ROWS = [  # (color, brillo, rugosidad, metal); fila 0 roca azul marino, 1 meteorito, 2 cristal astral, 3 singularidad
    [((52, 64, 104), 0, 215, 0), ((38, 48, 82), 0, 222, 0), ((26, 32, 58), 0, 230, 0), ((66, 80, 124), 0, 205, 0),
     ((12, 14, 30), 0, 240, 0)],
    [((74, 78, 98), 0, 215, 0), ((100, 104, 126), 0, 205, 0), ((46, 48, 66), 0, 228, 0), ((126, 130, 152), 0, 195, 0),
     ((80, 240, 255), 255, 60, 0), ((232, 186, 80), 0, 60, 240), ((150, 160, 176), 0, 80, 230)],
    [((6, 182, 212), 80, 20, 0), ((80, 224, 240), 120, 15, 0), ((4, 110, 150), 40, 30, 0), ((210, 250, 255), 200, 10, 0),
     ((120, 255, 255), 255, 30, 0), ((240, 196, 80), 30, 50, 240), ((180, 140, 50), 0, 70, 230)],
    [((14, 12, 20), 0, 15, 0), ((44, 40, 60), 0, 12, 0), ((6, 6, 10), 0, 20, 0), ((255, 90, 220), 230, 60, 0),
     ((0, 245, 212), 255, 50, 0), ((150, 90, 255), 230, 60, 0), ((124, 134, 154), 0, 70, 235)],
]


def tri(m, a, b, c, tone, toward):
    if (a - b).length > 1e-4 and (b - c).length > 1e-4 and (a - c).length > 1e-4:
        m.face([a, b, c], tone, toward)


def prism(m, axes, poly, low, top, wall, rim, crown, bevel=0.05, scale=0.7):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    c = (sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly))
    sh = [at(p, top - bevel) for p in poly]
    cap = [at((c[0] + (p[0] - c[0]) * scale, c[1] + (p[1] - c[1]) * scale), top) for p in poly]
    for t in range(len(poly)):
        w = (t + 1) % len(poly)
        out = (sh[t] + sh[w]) / 2 - at(c, top - bevel)
        m.face([at(poly[t], low), at(poly[w], low), sh[w], sh[t]], wall, out)
        m.face([sh[t], sh[w], cap[w], cap[t]], rim, out + n)
    m.face(cap, crown, n)


def meteorite(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (0, DEEP), (0, DARK))
    k, rot = 9, rnd.uniform(0, math.tau)
    rings = [(1.45, low), (1.28, S - 0.28), (0.82, S - 0.1)]
    pts = []
    for r, h in rings:
        row = []
        for t in range(k):
            a = rot + (t + 0.5 * (len(pts) % 2)) * math.tau / k
            rr = r * rnd.uniform(0.9, 1.05) if h > low else r
            row.append(at((math.cos(a) * rr, math.sin(a) * rr), h + (rnd.uniform(-0.04, 0.04) if h > low else 0)))
        pts.append(row)
    peak = at((rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1)), TOP)
    centre = at((0, 0), low)
    tone = lambda p: (1, GLOW) if rnd.random() < 0.1 else (1, nc.lit(axes, p - centre))
    for i in range(len(pts) - 1):
        A, B = pts[i], pts[i + 1]
        for t in range(k):
            w = (t + 1) % k
            q = (A[t] + A[w] + B[t]) / 3
            tri(m, A[t], A[w], B[t], tone(q), q - centre)
            q = (A[w] + B[w] + B[t]) / 3
            tri(m, A[w], B[w], B[t], tone(q), q - centre)
    for t in range(k):
        w = (t + 1) % k
        q = (pts[-1][t] + pts[-1][w] + peak) / 3
        tri(m, pts[-1][t], pts[-1][w], peak, tone(q), q - centre)
    for j in range(3):  # pepitas de oro
        a = rot + 0.7 + j * math.tau / 3
        c = (math.cos(a) * 1.05, math.sin(a) * 1.05)
        nug = [(c[0] + math.cos(a + t * math.tau / 5) * 0.17, c[1] + math.sin(a + t * math.tau / 5) * 0.17) for t in range(5)]
        prism(m, axes, nug, S - 0.45, S - 0.12, (1, RIM_D), (1, RIM), (1, RIM), bevel=0.06)


def astral_crystal(m, rnd, axes):
    n, u, v = axes
    rot = rnd.choice((0, 1, 2, 3)) * math.pi / 2 + rnd.uniform(-0.2, 0.2)
    cs, sn = math.cos(rot), math.sin(rot)
    at = lambda p, h: u * (p[0] * cs - p[1] * sn) + v * (p[0] * sn + p[1] * cs) + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (0, DEEP), (0, DARK))
    R, r, d = 1.4, 1.08, 0.62
    x = (R * R - r * r + d * d) / (2 * d)
    y = math.sqrt(R * R - x * x)
    t1, f1 = math.atan2(y, x), math.atan2(y, x - d)
    N, hs = 10, S - 0.3
    O, I, M, H = [], [], [], []
    for i in range(N + 1):
        f = i / N
        a = t1 + (math.tau - 2 * t1) * f
        b = f1 + (math.tau - 2 * f1) * f
        o = (math.cos(a) * R, math.sin(a) * R)
        ii = (d + math.cos(b) * r, math.sin(b) * r)
        O.append(o)
        I.append(ii)
        M.append(((o[0] + ii[0]) / 2, (o[1] + ii[1]) / 2))
        H.append(hs + (TOP - hs) * math.sin(math.pi * f) ** 0.6)
    ctr = at((-0.2, 0), low)
    for i in range(N):
        j = i + 1
        o0, o1, i0, i1 = at(O[i], hs), at(O[j], hs), at(I[i], hs), at(I[j], hs)
        m0, m1 = at(M[i], H[i]), at(M[j], H[j])
        mid = at(M[i], 0) + at(M[j], 0)
        out_o = at(O[i], 0) + at(O[j], 0) - mid
        out_i = at(I[i], 0) + at(I[j], 0) - mid
        for a_, b_, c_, tone, tw in ((o0, o1, m1, nc.lit(axes, out_o + n), out_o + n), (o0, m1, m0, nc.lit(axes, out_o + n), out_o + n),
                                     (i1, i0, m0, TIP if i % 2 else SHINE, out_i + n), (i1, m0, m1, TIP if i % 2 else SHINE, out_i + n)):
            tri(m, a_, b_, c_, (2, tone), tw)
        for a_, b_, tw in ((O[i], O[j], out_o), (I[i], I[j], out_i)):  # paredes
            p0, p1 = at(a_, low), at(b_, low)
            if (p0 - p1).length > 1e-4:
                m.face([p0, p1, at(b_, hs), at(a_, hs)], (2, SHADE), tw)
    for j, (sx, sy, sz) in enumerate(((0.95, 0.0, 0.24), (0.55, 0.55, 0.17), (0.6, -0.5, 0.15))):  # estrellitas de oro
        c = at((sx, sy), S - 0.22)
        e1, e2 = at((1, 0), 0), at((0, 1), 0)
        g = 0.4 * j
        rim = [c + (e1 * math.cos(g + t * math.tau / 8) + e2 * math.sin(g + t * math.tau / 8)) * (sz if t % 2 == 0 else sz * 0.4) for t in range(8)]
        top, bot = c + n * 0.08, c - n * 0.08
        for t in range(8):
            w = (t + 1) % 8
            m.face([rim[t], rim[w], top], (2, RIM if t % 2 else RIM_D), (rim[t] + rim[w]) / 2 - c + n * 0.3)
            m.face([rim[t], rim[w], bot], (2, RIM_D), (rim[t] + rim[w]) / 2 - c - n * 0.3)


def singularity(m, rnd, axes):
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    low = S - 0.5
    nc.pit(m, axes, low, (0, DEEP), (0, DARK))
    rr = 0.64
    c = n * (TOP - rr)
    rot = rnd.uniform(0, math.tau)
    ring = lambda h, r, off: [c + n * h + (u * math.cos(rot + off + t * math.tau / 8) + v * math.sin(rot + off + t * math.tau / 8)) * r for t in range(8)]
    up, eq = ring(rr * 0.7, rr * 0.71, math.pi / 8), ring(0, rr, 0)
    top = c + n * rr
    light = (n * 0.6 + u * 0.4 + v * 0.7).normalized()
    for t in range(8):  # esfera negra
        j = (t + 1) % 8
        q = (up[t] + up[j] + top) / 3 - c
        m.face([up[t], up[j], top], (3, SHINE if q.normalized().dot(light) > 0.6 else BASE), q)
        q = (eq[t] + eq[j] + up[j]) / 3 - c
        m.face([eq[t], eq[j], up[j]], (3, SHINE if q.normalized().dot(light) > 0.7 else BASE), q)
        q = (up[t] + up[j] + eq[t]) / 3 - c
        m.face([up[t], up[j], eq[t]], (3, BASE), q)
    a = rnd.uniform(0, math.tau)
    tilt = Matrix.Rotation(rnd.uniform(0.08, 0.12), 3, u * math.cos(a) + v * math.sin(a))
    h0, segs, r1, r2, th = S - 0.42, 16, 0.8, 1.34, 0.06
    P = lambda r, g, dh: at((0, 0), h0) + tilt @ ((u * math.cos(g) + v * math.sin(g)) * r + n * dh)
    tones = (GLOW, RIM, TIP, RIM)
    for t in range(segs):  # disco de luz
        g0, g1 = rot + t * math.tau / segs, rot + (t + 1) * math.tau / segs
        a0, a1, b0, b1 = P(r1, g0, th), P(r1, g1, th), P(r2, g0, th), P(r2, g1, th)
        tone = (3, tones[t % 4])
        m.face([a0, a1, b1, b0], tone, tilt @ n)
        m.face([P(r1, g0, -th), P(r1, g1, -th), P(r2, g1, -th), P(r2, g0, -th)], (3, SHADE), -(tilt @ n))
        m.face([b0, b1, P(r2, g1, -th), P(r2, g0, -th)], tone, b0 + b1 - at((0, 0), h0) * 2)
        m.face([a0, a1, P(r1, g1, -th), P(r1, g0, -th)], tone, at((0, 0), h0) * 2 - a0 - a1)
    k = EDGE - 0.32
    for sx in (1, -1):  # remaches de acero
        for sy in (1, -1):
            stud = [(sx * k + math.cos(t * math.tau / 6) * 0.15, sy * k + math.sin(t * math.tau / 6) * 0.15) for t in range(6)]
            prism(m, axes, stud, low, S - 0.24, (3, RIM_D), (3, RIM_D), (3, RIM_D), bevel=0.05)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    cv.main(_args[0], "export" in _args, "Astral",
            (("Block_Meteorite_v2", meteorite, 101), ("Block_AstralCrystal_v2", astral_crystal, 102), ("Block_Singularity_v2", singularity, 103)))
    cv.image("MetalAstral", lambda c: (c[3],) * 3, _args[0], True)
