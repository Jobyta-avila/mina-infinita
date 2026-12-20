"""Galería del museo del spawn, a juego con la fuente y los faroles: Mus_Piso, Mus_Columna, Mus_Viga, Mus_Arco,
Mus_Pedestal y Mus_Franja.

Correr sobre una COPIA de modelos.blend (usa blender-jardin.py, con su misma paleta, y blender-caminos.py):
    blender -b copia.blend -P tools/blender-museo.py -- <carpeta de salida> [export]
Escribe las imágenes de PaletaJardin en esa carpeta; con "export", también Museo_Kit.fbx.

1 unidad = 1 stud. El frente mira a -Y. Origen en el centro de la pieza, a ras del pasto (0.5 en el lugar), menos
Mus_Pedestal y Mus_Franja (base del pedestal). Mus_Franja va aparte porque cada pozo le pone su color.
Ver "Diseño técnico - Galería del museo".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Vector


def _load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-%s.py" % name))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


ja, ca = _load("jardin"), _load("caminos")
fu, cv, ar, polar, UP, lathe, shade = ja.fu, ja.cv, ja.ar, ja.polar, ja.UP, ja.lathe, ja.shade
STONE, GOLD, STEP, JOINT, IRON, GLASS, TOPS, Q = ja.STONE, ja.GOLD, ja.STEP, ja.JOINT, ja.IRON, ja.GLASS, ja.TOPS, ja.Q
V2 = ca.V2
GROUND = 0.5                       # las alturas de caminos son del lugar; aquí se mide desde el pasto
BED, SLAB, CURB = ca.BED - GROUND, ca.SLAB - GROUND, ca.CURB - GROUND

HALF_X, HALF_Z = 20.0, 24.0        # medio piso
AISLE = 4.0                        # medio camino central
MEDAL, MEDAL_R = V2(0, -8), 6.0    # medallón (en el piso, +y va hacia la entrada)
BAY = 11.0                         # entre centros de columna
BEAM0, BEAM1 = 10.2, 11.2          # viga
LEG, LEG_W, SPRING = 5.75, 1.25, 8.3   # arco: centro y media anchura de cada pilar, y altura donde arranca
PED_R, PED_H = 3.1, 1.8            # pedestal: del centro a la cara, y alto


def square(m, prof, tones, at=Vector()):
    lathe(m, [(r * Q, z) for r, z in prof], tones, 4, math.pi / 4, at)


def box(m, c, h, tones, skip=()):
    """Caja de centro c y medias medidas h. `skip`: ejes de las tapas que no se ven, como (0, 1)."""
    for axis in range(3):
        for s in (-1, 1):
            if (axis, s) in skip:
                continue
            n = Vector([s if k == axis else 0 for k in range(3)])
            a, b = [Vector([h[j] if k == j else 0 for k in range(3)]) for j in range(3) if j != axis]
            o = Vector(c) + n * h[axis]
            m.face([o - a - b, o + a - b, o + a + b, o - a + b], shade(tones, n), n)


# ---------------------------------------------------------------- piso
def floor(m, rnd):
    w, d, c = HALF_X, HALF_Z, ca.CURB_W
    rect = lambda x0, y0, x1, y1: [V2(x0, y0), V2(x1, y0), V2(x1, y1), V2(x0, y1)]
    ca.flat(m, rect(-w + 0.1, -d + 0.1, w - 0.1, d - 0.1), BED)

    def outside(poly, r):
        n = sum(poly, V2(0, 0)) / len(poly) - MEDAL
        return ca.clip(poly, n.normalized(), n.normalized().dot(MEDAL) + r) if n.length > 1e-6 else []

    def stone(poly, tones=None, top=SLAB, side=JOINT, gap=0.045):
        poly = outside(poly, MEDAL_R - 0.25)
        if poly:
            ca.slab(m, poly, BED, top + rnd.uniform(-0.012, 0.012), tones or ca.tone(rnd), side, gap)

    def line(a, b, count, across, low, top):
        """Bordillo de a hasta b en `count` piezas; `across`: hacia donde va su ancho."""
        for k in range(count):
            p, q = a.lerp(b, k / count), a.lerp(b, (k + 1) / count)
            ca.slab(m, [p, q, q + across, p + across], low, top, ca.DARK, ca.DARKER, gap=0.03, bevel=0.09)
    for s in (-1, 1):
        line(V2(s * w, -d), V2(s * w, d), 16, V2(-s * c, 0), BED - 0.1, CURB)
        line(V2(s * (w - c), d), V2(s * AISLE, d), 5, V2(0, -c), BED - 0.1, CURB)
        for k in range(8):                                                     # borde del camino central
            y0, y1 = (d - c) - k * 3.6, max((d - c) - (k + 1) * 3.6, MEDAL.y)
            stone(rect(s * AISLE, y0, s * (AISLE - c), y1), ca.DARK, SLAB + 0.02, ca.DARKER, 0.03)
    line(V2(-w + c, -d), V2(w - c, -d), 13, V2(0, c), BED - 0.1, CURB)

    inner, rows = AISLE - c, 15
    ys = [d + (MEDAL.y - d) * k / rows + (rnd.uniform(-0.25, 0.25) if 0 < k < rows else 0) for k in range(rows + 1)]
    last = None
    for y0, y1 in zip(ys, ys[1:]):
        n = last = rnd.choice([x for x in (2, 3, 3) if x != last or x == 3])
        xs = [-inner] + [-inner + 2 * inner * (j + rnd.uniform(-0.2, 0.2)) / n for j in range(1, n)] + [inner]
        for a, b in zip(xs, xs[1:]):
            stone(rect(a, y1, b, y0))
    # campo: losas grandes a soga
    edge, top = w - c, d - c
    ys = [top + (MEDAL.y - top) * k / 9 for k in range(10)] + [MEDAL.y + (-top - MEDAL.y) * k / 4 for k in range(1, 5)]
    for r, (y0, y1) in enumerate(zip(ys, ys[1:])):
        for x0, x1 in (((-edge, -AISLE), (AISLE, edge)) if y1 >= MEDAL.y - 1e-6 else ((-edge, edge),)):
            n = round((x1 - x0) / 3.7)
            cut = [x0] + [x0 + (x1 - x0) * (j + (0.25 if r % 2 else -0.25) + rnd.uniform(-0.12, 0.12)) / n for j in range(1, n)] + [x1]
            for a, b in zip(cut, cut[1:]):
                stone(rect(a, y1, b, y0))
    # medallón
    P = lambda r, a: ca.ring_point(MEDAL, r, a)

    def ring(r0, r1, count, top_, pick, side=JOINT, gap=0.045, spin=0.0):
        for k in range(count):
            a, b = (spin + x * math.tau / count for x in (k, k + 1))
            ca.slab(m, [P(r0, a), P(r1, a), P(r1, b), P(r0, b)], BED, top_, pick(k), side, gap)
    ring(MEDAL_R - 0.6, MEDAL_R, 24, SLAB + 0.03, lambda k: ca.DARK, ca.DARKER, 0.03)
    ring(3.3, MEDAL_R - 0.6, 14, SLAB + 0.01, lambda k: STONE[k % 2])
    ring(2.9, 3.3, 24, SLAB + 0.04, lambda k: ca.GOLD_L, ca.GOLD, 0.0)
    ca.flat(m, [P(2.95, k * math.tau / 24) for k in range(24)], SLAB, STONE[0])
    for k in (1, 3, 5, 7, 0, 2, 4, 6):                                         # estrella: puntas moradas y, encima, doradas
        a, h, big = k * math.tau / 8, math.tau / 16, k % 2 == 0
        top, r, waist = SLAB + (0.1 if big else 0.07), 2.8 if big else 2.1, 0.95
        rim = SLAB + 0.005
        c, tip = ca.at(MEDAL, top), ca.at(P(r, a), rim)
        for s, tone in ((-1, ca.GOLD_L if big else (1, 1)), (1, ca.GOLD if big else (1, 2))):
            m.face([c, tip, ca.at(P(waist, a + s * h), rim)], tone, UP)


# ---------------------------------------------------------------- columnas
def column(m):
    square(m, [(0.95, 0), (0.95, 0.24), (0.88, 0.32), (0.7, 0.32)], [STEP, TOPS(STEP), TOPS(STEP)])
    square(m, [(0.8, 0.32), (0.8, 1.0), (0.7, 1.12), (0.3, 1.12)], [STONE, TOPS(STONE), TOPS(STONE)])
    r = lambda prof, tones: lathe(m, prof, tones, 8, math.pi / 8)
    r([(0.72, 1.12), (0.72, 1.3), (0.56, 1.5)], [GOLD, GOLD])
    r([(0.58, 1.45), (0.55, 4.3), (0.5, 4.36), (0.5, 4.42), (0.55, 4.48), (0.5, 8.9)], [STONE] + [(JOINT,) * 3] * 3 + [STONE])
    r([(0.5, 8.6), (0.62, 8.7), (0.62, 8.84), (0.5, 8.94)], [GOLD] * 3)
    r([(0.5, 8.94), (0.8, 9.6)], [STONE])
    square(m, [(0.5, 9.56), (0.84, 9.56), (0.84, 9.84), (0.76, 9.92), (0.5, 9.92)], [STONE[2:] * 3, GOLD, TOPS(GOLD), TOPS(GOLD)])
    square(m, [(0.72, 9.9), (0.72, BEAM1 + 0.1), (0.86, BEAM1 + 0.2), (0.86, BEAM1 + 0.42), (0.7, BEAM1 + 0.52), (0.2, BEAM1 + 0.52)],
           [STONE, STONE[1:] + STONE[2:], STONE, TOPS(STONE), TOPS(STONE)])
    z = BEAM1 + 0.52
    square(m, [(0.4, z), (0.4, z + 0.14), (0.26, z + 0.3), (0.0, z + 0.3)], [GOLD, GOLD, TOPS(GOLD)])
    ar.crystal(m, Vector((0, 0, z + 0.22)), (0, 0, 1), 0.32, 1.45, sides=6, spin=0.3)
    for a, w, ln in ((0.9, 0.15, 0.7), (3.0, 0.16, 0.8), (5.0, 0.14, 0.62)):
        ar.crystal(m, polar(a, 0.12, z + 0.22), polar(a, 0.6, 1), w, ln, sides=5, spin=a)


def beam(m):
    """A lo largo de X, entre dos bloques de columna; los extremos quedan dentro."""
    e = BAY / 2 - 0.66
    ends = ((0, -1), (0, 1))
    box(m, (0, 0, (BEAM0 + BEAM1) / 2), (e, 0.5, (BEAM1 - BEAM0) / 2), STONE, ends)
    box(m, (0, 0, BEAM1 + 0.12), (e, 0.64, 0.12), STEP, ends)
    box(m, (0, 0, BEAM0 + 0.2), (e, 0.55, 0.09), GOLD, ends)
    for s in (-1, 1):                                                          # rombos dorados en las dos caras
        for x in (-2.6, 0, 2.6):
            c, h = Vector((x, s * 0.5, BEAM0 + 0.64)), 0.24 if x else 0.3
            ring = [c + Vector((h * 1.3, 0, 0)), c + UP * h, c - Vector((h * 1.3, 0, 0)), c - UP * h]
            tip = c + Vector((0, s * 0.12, 0))
            for k in range(4):
                a, b = ring[k], ring[(k + 1) % 4]
                n = (a + b) / 2 - c + Vector((0, s * 0.4, 0))
                m.face([a, b, tip], shade(GOLD, n), n)


# ---------------------------------------------------------------- arco
def lantern(m, at):
    """Linterna del farol, más chica, colgada de `at`."""
    h = lambda prof, tones: lathe(m, [(r, z - 1.5) for r, z in prof], tones, 6, 0.0, at)
    h([(0.05, 1.2), (0.05, 1.5)], [IRON])
    h([(0.0, 0), (0.26, 0.16), (0.36, 0.2), (0.36, 0.29), (0.25, 0.29)], [GOLD, GOLD, GOLD, TOPS(GOLD)])
    h([(0.25, 0.29), (0.36, 0.86)], [(GLASS,) * 3])
    for k in range(6):
        a = k * math.tau / 6
        for s in (-1, 1):
            p = [at + polar(a, r + 0.035, z - 1.5) for r, z in ((0.25, 0.29), (0.36, 0.86))]
            q = [at + polar(a, r - 0.015, z - 1.5) + polar(a + s * math.pi / 2, 0.05) for r, z in ((0.25, 0.29), (0.36, 0.86))]
            m.face([p[0], p[1], q[1], q[0]], shade(IRON, polar(a + s * 0.8, 1)), polar(a + s * 0.8, 1))
    h([(0.3, 0.84), (0.5, 0.84), (0.5, 0.92), (0.16, 1.22), (0.0, 1.22)], [(IRON[2],) * 3, GOLD, IRON, IRON])


def arch(m):
    for s in (-1, 1):
        at = Vector((s * LEG, 0, 0))
        w = LEG_W
        square(m, [(w + 0.3, 0), (w + 0.3, 0.3), (w + 0.2, 0.42), (w, 0.42)], [STEP, TOPS(STEP), TOPS(STEP)], at)
        square(m, [(w + 0.14, 0.42), (w, 0.9)], [STONE, ], at)
        z, joints = 0.9, (2.75, 4.6, 6.45)
        for j in joints + (SPRING - 0.75,):                                    # sillares con junta
            last = j == SPRING - 0.75
            square(m, [(w, z), (w, j)] + ([] if last else [(w - 0.07, j + 0.06), (w - 0.07, j + 0.12), (w, j + 0.18)]),
                   [STONE] + ([] if last else [(JOINT,) * 3] * 3), at)
            z = j + 0.18
        square(m, [(w, SPRING - 0.75), (w + 0.2, SPRING - 0.55), (w + 0.2, SPRING - 0.2), (w + 0.08, SPRING), (0.2, SPRING)],
               [GOLD, GOLD, TOPS(GOLD), TOPS(GOLD)], at)
        for z0 in (5.75,):                                                     # ménsula y linterna, al frente
            box(m, (s * LEG, -w - 0.42, z0 + 0.95), (0.07, 0.42, 0.07), IRON, ((1, 1),))
            box(m, (s * LEG, -w - 0.05, z0 + 0.7), (0.2, 0.06, 0.42), GOLD, ((1, 1),))
            lantern(m, Vector((s * LEG, -w - 0.68, z0 + 0.92)))
    inner, outer, depth, n = LEG - LEG_W + 0.15, LEG + LEG_W - 0.1, 1.0, 11
    P = lambda r, a, y: Vector((math.cos(a) * r, y, SPRING + math.sin(a) * r))
    core = [(inner + 0.07, -depth + 0.07), (outer - 0.07, -depth + 0.07), (outer - 0.07, depth - 0.07), (inner + 0.07, depth - 0.07)]
    for k in range(n):                                                         # dovelas; la del centro es la clave
        a, b, key = math.pi * k / n, math.pi * (k + 1) / n, k == n // 2
        g = 0.012
        for i in range(4):                                                     # el fondo de las juntas
            p, q = core[i], core[(i + 1) % 4]
            m.face([P(p[0], a, p[1]), P(p[0], b, p[1]), P(q[0], b, q[1]), P(q[0], a, q[1])], JOINT,
                   {0: Vector((0, -1, 0)), 1: P(1, (a + b) / 2, 0) - UP * SPRING, 2: Vector((0, 1, 0)), 3: UP * SPRING - P(1, (a + b) / 2, 0)}[i])
        r0, r1, d = (inner - 0.16, outer + 0.4, depth + 0.16) if key else (inner, outer, depth)
        tones = GOLD if key else STONE
        prof = [(r0, -d), (r1, -d), (r1, d), (r0, d)]
        mid = P(1, (a + b) / 2, 0) - UP * SPRING
        for i, out in enumerate((Vector((0, -1, 0)), mid, Vector((0, 1, 0)), -mid)):
            p, q = prof[i], prof[(i + 1) % 4]
            tone = shade(tones, out) if key or i % 2 else STONE[(0, 1, 0, 0, 1, 0)[k % 6]] if i == 0 else STONE[1]
            m.face([P(p[0], a + g, p[1]), P(p[0], b - g, p[1]), P(q[0], b - g, q[1]), P(q[0], a + g, q[1])], tone, out)
        for e, t in ((a + g, 1), (b - g, -1)):
            m.face([P(r, e, y) for r, y in prof], shade(tones, mid) if key else JOINT, P(1, e - t * math.pi / 2, 0) - UP * SPRING)
    # letrero: tablero morado con marco dorado, de pilar a pilar
    z, hw, hh = SPRING + 1.0, LEG - LEG_W + 0.25, 0.95
    box(m, (0, 0, z), (hw, 0.32, hh), STEP, ((0, -1), (0, 1)))
    for s in (-1, 1):
        box(m, (0, 0, z + s * hh), (hw, 0.44, 0.13), GOLD, ((0, -1), (0, 1)))
    # cristal sobre la clave
    z = SPRING + outer + 0.38
    square(m, [(0.95, z), (0.95, z + 0.2), (0.6, z + 0.45), (0.0, z + 0.45)], [GOLD, GOLD, TOPS(GOLD)])
    ar.crystal(m, Vector((0, 0, z + 0.35)), (0, 0, 1), 0.62, 2.5, sides=6, spin=0.3)
    for a, w, ln in ((0.2, 0.3, 1.35), (1.6, 0.24, 1.0), (2.9, 0.32, 1.5), (4.6, 0.26, 1.15)):
        ar.crystal(m, polar(a, 0.25, z + 0.35), polar(a, 0.6, 1), w, ln, sides=5, spin=a)


# ---------------------------------------------------------------- pedestal
PLATE_W, PLATE_H, TILT = 3.3, 1.15, math.radians(25)
PLATE_AT = Vector((0, -PED_R - 0.42, 0.86))      # centro de la cara de la placa


def octa(m, prof, tones):
    lathe(m, [(r / math.cos(math.pi / 8), z) for r, z in prof], tones, 8, math.pi / 8)


def pedestal(m, rnd):
    octa(m, [(PED_R + 0.22, 0), (PED_R + 0.22, 0.2), (PED_R + 0.14, 0.28), (PED_R - 0.1, 0.28)], [STEP, TOPS(STEP), TOPS(STEP)])
    z0, z1, half = 0.28, 1.12, PED_R * math.tan(math.pi / 8)
    for k in range(8):                                                         # dos sillares por cara, con junta en V
        n = polar(k * math.tau / 8 - math.pi / 2, 1)
        u = UP.cross(n)
        at = lambda x, z, d: n * (PED_R - d) + u * x + UP * z
        for x0, x1 in ((-half, half * 0.16 * (-1) ** k), (half * 0.16 * (-1) ** k, half)):
            g, d = 0.06, 0.08
            back = [at(x0, z0, d), at(x1, z0, d), at(x1, z1, d), at(x0, z1, d)]
            front = [at(x0 + g, z0 + g, 0), at(x1 - g, z0 + g, 0), at(x1 - g, z1 - g, 0), at(x0 + g, z1 - g, 0)]
            m.face(front, STONE[rnd.choice((0, 0, 1, 1, 2))], n)
            for a, side in enumerate((-UP, u, UP, -u)):
                b = (a + 1) % 4
                m.face([back[a], back[b], front[b], front[a]], JOINT, side + n)
    octa(m, [(PED_R - 0.08, z1), (PED_R - 0.08, 1.36), (PED_R + 0.16, 1.42), (PED_R + 0.16, 1.68), (PED_R + 0.04, PED_H), (PED_R - 0.42, PED_H)],
         [STONE[1:] + STONE[2:], STONE[2:] * 3, STONE, TOPS(STONE), TOPS(STONE)])
    octa(m, [(PED_R - 0.42, PED_H), (PED_R - 0.62, PED_H)], [TOPS(GOLD)])
    octa(m, [(PED_R - 0.62, PED_H), (0.0, PED_H)], [(STONE[1],) * 3])
    # atril de la placa: cuña de piedra morada con marco dorado
    up, n = Vector((0, math.sin(TILT), math.cos(TILT))), Vector((0, -math.cos(TILT), math.sin(TILT)))
    X, hw, hh = Vector((1, 0, 0)), PLATE_W / 2, PLATE_H / 2
    c = [PLATE_AT + X * (sx * hw) + up * (sz * hh) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.face(c, STEP[2], n)
    f, t = 0.13, 0.08
    o = [PLATE_AT + X * (sx * (hw + f)) + up * (sz * (hh + f)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    back = -PED_R + 0.3
    for k in range(4):
        j = (k + 1) % 4
        m.face([o[k] + n * t, o[j] + n * t, c[j] + n * t, c[k] + n * t], shade(GOLD, n), n)
        m.face([c[k], c[j], c[j] + n * t, c[k] + n * t], GOLD[2], PLATE_AT - (c[k] + c[j]) / 2)
        a, b = o[k] + n * t, o[j] + n * t
        out = (a + b) / 2 - PLATE_AT
        a1, b1 = a - n * 0.2, b - n * 0.2
        m.face([a, b, b1, a1], shade(GOLD, out), out)
        a2, b2 = Vector((a1.x, back, a1.z)), Vector((b1.x, back, b1.z))
        if k != 2 or a1.z < PED_H:
            m.face([a1, b1, b2, a2], shade(STEP, Vector((out.x, 0, out.z))), Vector((out.x, 0, out.z)))


def band(m):
    octa(m, [(PED_R - 0.1, 1.15), (PED_R - 0.01, 1.15), (PED_R - 0.01, 1.35), (PED_R - 0.1, 1.35)], [STONE] * 3)


PIECES = (("Mus_Piso", lambda m: floor(m, random.Random(7))), ("Mus_Columna", column), ("Mus_Viga", beam), ("Mus_Arco", arch),
          ("Mus_Pedestal", lambda m: pedestal(m, random.Random(4))), ("Mus_Franja", band))
COUNT = {"Mus_Columna": 10, "Mus_Viga": 8, "Mus_Pedestal": 10, "Mus_Franja": 10}


def build(folder):
    cv.ROWS = ja.PALETTE
    maps = (cv.image("PaletaJardin", lambda c: c[0], folder, False), cv.image("MascaraJardin", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadJardin", lambda c: (c[2],) * 3, folder, True))
    mat, obs, total = cv.material("Museo_Mat", *maps), {}, 0
    for name, make in PIECES:
        m = cv.Mesh()
        make(m)
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        total += tris * COUNT.get(name, 1)
        print("MUSEO", name, "tris", tris, "min", bb[0], "max", bb[1], "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs[name] = ob
    print("MUSEO total colocado", total)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", fu.export_kit(list(_obs.values()), _args[0], "Museo_Kit.fbx"))
