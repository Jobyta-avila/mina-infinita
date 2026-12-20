"""Las 10 estatuas del museo como trofeos de mineral, Monument_P01 a Monument_P10, cada una con sus 3 minerales.

Correr sobre una COPIA de modelos.blend (usa la malla de blender-caverna.py):
    blender -b copia.blend -P tools/blender-estatuas.py -- <carpeta de salida> [export]
Escribe PaletaMonumentos.png; con "export", también Estatuas_Kit.fbx. Los objetos nuevos se llaman Monument_PXX_v2.

1 unidad = 1 stud. Frente a -Y, origen al centro de la base. Como las estatuas giran en el juego, el tono de cada cara
sale de su inclinación y no de un sol fijo.
Ver "Diseño técnico - Estatuas del museo".
"""
import bpy, bmesh, importlib.util, math, os, random, sys
from mathutils import Matrix, Vector

_spec = importlib.util.spec_from_file_location("caverna", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-caverna.py"))
cv = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cv)

GRID = 16                       # celdas por lado de la paleta; fila 0 común y una fila por pozo
COLORS = {
    # piedra: clara, media, sombra | junta | escalón: claro, oscuro | dorado: claro, medio, oscuro | madera x3 | cuero x2
    0: [(236, 226, 208), (214, 202, 184), (178, 166, 156), (138, 126, 126), (126, 118, 134), (92, 86, 102),
        (255, 196, 84), (242, 152, 40), (190, 104, 34), (186, 126, 78), (150, 94, 56), (108, 66, 42), (122, 60, 48), (84, 42, 38)],
    # por pozo, tres minerales de cuatro tonos: claro, medio, sombra, punta
    1: [(152, 150, 158), (122, 120, 130), (90, 88, 100), (176, 174, 180), (244, 156, 94), (214, 112, 54), (156, 74, 38), (255, 204, 150),
        (208, 218, 230), (162, 175, 192), (106, 116, 136), (242, 247, 252)],
    2: [(222, 244, 255), (186, 222, 250), (128, 176, 228), (252, 255, 255), (190, 128, 248), (150, 78, 224), (104, 48, 172), (230, 194, 255),
        (78, 224, 142), (34, 176, 98), (18, 118, 70), (184, 255, 216)],
    3: [(196, 204, 222), (156, 166, 190), (108, 118, 146), (232, 238, 248), (255, 214, 84), (236, 176, 36), (180, 116, 22), (255, 242, 166),
        (244, 244, 250), (214, 218, 232), (164, 170, 194), (255, 255, 255)],
    4: [(104, 100, 116), (76, 73, 88), (52, 49, 62), (128, 122, 140), (112, 80, 160), (70, 48, 110), (42, 29, 70), (184, 148, 234),
        (255, 206, 76), (255, 134, 32), (232, 70, 16), (255, 240, 160)],
    5: [(186, 220, 242), (132, 180, 218), (88, 134, 182), (228, 245, 255), (70, 140, 240), (26, 92, 206), (14, 54, 142), (150, 198, 255),
        (112, 255, 234), (0, 232, 208), (0, 168, 176), (218, 255, 250)],
    6: [(138, 216, 130), (86, 180, 94), (50, 128, 72), (190, 242, 172), (30, 166, 146), (0, 121, 107), (0, 80, 78), (96, 216, 192),
        (250, 214, 96), (216, 168, 46), (152, 108, 28), (255, 244, 176)],
    7: [(168, 182, 204), (122, 136, 160), (78, 88, 110), (206, 216, 234), (140, 255, 84), (66, 226, 38), (30, 152, 32), (210, 255, 164),
        (220, 255, 112), (166, 234, 58), (102, 170, 32), (246, 255, 196)],
    8: [(78, 74, 96), (50, 47, 64), (30, 28, 41), (104, 98, 128), (136, 76, 218), (90, 40, 168), (54, 22, 110), (182, 132, 248),
        (216, 154, 255), (168, 85, 247), (112, 42, 192), (244, 218, 255)],
    9: [(255, 208, 88), (245, 158, 11), (198, 110, 12), (255, 236, 156), (248, 92, 68), (220, 38, 38), (150, 20, 36), (255, 156, 112),
        (255, 248, 206), (254, 230, 116), (251, 191, 36), (255, 255, 242)],
    10: [(92, 110, 158), (60, 74, 118), (36, 44, 80), (128, 148, 196), (136, 240, 255), (34, 204, 232), (8, 138, 172), (222, 253, 255),
         (190, 156, 255), (126, 94, 248), (78, 52, 192), (238, 226, 255)],
}
trio = lambda row, first: ((row, first), (row, first + 1), (row, first + 2))
STONE, GOLD, WOOD = trio(0, 0), trio(0, 6), trio(0, 9)
STEP, LEATHER = ((0, 4), (0, 4), (0, 5)), ((0, 12), (0, 12), (0, 13))
ore = lambda pit, k: trio(pit, k * 4)          # k: 0, 1 o 2, en el orden de la receta
tip = lambda pit, k: (pit, k * 4 + 3)
TOP = lambda t: (t[0],) * 3
UP = Vector((0, 0, 1))
V = lambda x, y, z: Vector((x, y, z))
BASE_H = 1.12


class Mesh(cv.Mesh):
    def finish(self, name):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-4)
        uv = self.bm.loops.layers.uv.new("UVMap")
        for f, (row, col) in self.tone.items():
            if f.is_valid:
                for l in f.loops:
                    l[uv].uv = ((col + 0.5) / GRID, 1 - (row + 0.5) / GRID)
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        return me


def polar(a, r, z=0.0):
    return Vector((math.cos(a) * r, math.sin(a) * r, z))


def shade(tones, n):
    """Arriba claro, abajo oscuro; las caras de los lados alternan para que se lean las facetas."""
    n = n.normalized()
    t = n.z + 0.5 * math.cos(3 * math.atan2(n.y, n.x) + 0.6) * math.hypot(n.x, n.y)
    return tones[0 if t > 0.33 else 1 if t > -0.32 else 2]


def loft(m, rings, tones, cap=(False, False)):
    """Une anillos de puntos. `tones`: un trío por tramo."""
    mids = [sum(r, Vector()) / len(r) for r in rings]
    for i in range(len(rings) - 1):
        a, b, n = rings[i], rings[i + 1], len(rings[i])
        for s in range(n):
            j = (s + 1) % n
            q = [a[s], a[j], b[j], b[s]]
            out = (q[2] - q[0]).cross(q[3] - q[1])
            if out.dot(sum(q, Vector()) / 4 - (mids[i] + mids[i + 1]) / 2) < 0:
                out = -out
            m.face(q, shade(tones[i], out), out)
    axis = mids[-1] - mids[0]
    for use, ring, t, d in ((cap[0], rings[0], tones[0], -axis), (cap[1], rings[-1], tones[-1], axis)):
        if use:
            m.face(ring, shade(t, d), d)


def lathe(m, prof, tones, sides=8, spin=None, at=Vector()):
    """Perfil [(radio, z)] de abajo arriba; hacia dentro o hacia fuera."""
    spin = math.pi / sides if spin is None else spin
    for i, ((r0, z0), (r1, z1)) in enumerate(zip(prof, prof[1:])):
        for s in range(sides):
            a, b = (spin + k * math.tau / sides for k in (s, s + 1))
            out = polar((a + b) / 2, z1 - z0) - UP * (r1 - r0)
            m.face([at + polar(a, r0, z0), at + polar(b, r0, z0), at + polar(b, r1, z1), at + polar(a, r1, z1)], shade(tones[i], out), out)


def frame(d):
    d = d.normalized()
    e1 = (d.cross(UP) if abs(d.z) < 0.95 else d.cross(Vector((0, 1, 0)))).normalized()
    return d, e1, d.cross(e1)


def rod(m, a, b, r0, r1, tones, sides=6, spin=0.0, cap=(False, False)):
    d, e1, e2 = frame(b - a)
    ring = lambda c, r: [c + (e1 * math.cos(spin + s * math.tau / sides) + e2 * math.sin(spin + s * math.tau / sides)) * r for s in range(sides)]
    loft(m, [ring(a, r0), ring(b, r1)], [tones], cap)


def hull(m, points, tones):
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    res = bmesh.ops.convex_hull(bm, input=bm.verts)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=0.06, verts=bm.verts, edges=bm.edges)
    c = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    for f in bm.faces:
        n = f.normal.copy()
        if n.dot(f.calc_center_median() - c) < 0:
            n = -n
        m.face([v.co.copy() for v in f.verts], shade(tones, n), n)
    bm.free()


def boulder(m, rnd, c, r, tones, count=13, rough=0.1, floor=None):
    """Piedra facetada: puntos repartidos en un elipsoide. `floor`: nada baja de esa altura."""
    pts, spin = [], rnd.uniform(0, 6)
    for k in range(count):
        z = 1 - 2 * (k + 0.5) / count
        a, w = spin + k * 2.39996, math.sqrt(1 - z * z)
        g = rnd.uniform(1 - rough, 1 + rough)
        p = Vector(c) + Vector((math.cos(a) * w * r[0], math.sin(a) * w * r[1], z * r[2])) * g
        if floor is not None:
            p.z = max(p.z, floor)
        pts.append(p)
    hull(m, pts, tones)


def block(m, rnd, c, h, tones, rot=(0, 0, 0), cut=0.22, jitter=0.05, taper=1.0):
    """Bloque con los cantos cortados. `taper`: cuánto se angosta arriba."""
    turn = Matrix.Rotation(rot[2], 3, 'Z') @ Matrix.Rotation(rot[1], 3, 'Y') @ Matrix.Rotation(rot[0], 3, 'X')
    k, pts = min(h) * cut * 2, []
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                s = taper if z > 0 else 1
                j = Vector([rnd.uniform(-jitter, jitter) for _ in range(3)])
                p = Vector((x * h[0] * s, y * h[1] * s, z * h[2])) + j
                for i in range(3):
                    q = p.copy()
                    for o in range(3):
                        if o != i:
                            q[o] -= (x, y, z)[o] * k * 0.5
                    pts.append(Vector(c) + turn @ q)
    hull(m, pts, tones)


def brick(m, c, h, tones, rot=(0, 0, 0), taper=1.0):
    """Caja simple, para piezas chicas."""
    turn = Matrix.Rotation(rot[2], 3, 'Z') @ Matrix.Rotation(rot[1], 3, 'Y') @ Matrix.Rotation(rot[0], 3, 'X')
    hull(m, [Vector(c) + turn @ Vector((x * h[0] * (taper if z > 0 else 1), y * h[1] * (taper if z > 0 else 1), z * h[2]))
             for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], tones)


def crystal(m, foot, d, r, length, tones, point, sides=6, spin=0.0):
    """Cristal que nace angosto, se ensancha y termina en punta (tono `point`)."""
    d, e1, e2 = frame(Vector(d))
    ring = lambda h, k: [foot + d * h + (e1 * math.cos(spin + s * math.tau / sides) + e2 * math.sin(spin + s * math.tau / sides)) * k for s in range(sides)]
    a, b, end = ring(0, r * 0.72), ring(length * 0.62, r), foot + d * length
    loft(m, [a, b], [tones])
    for s in range(sides):
        out = (b[s] + b[(s + 1) % sides]) / 2 - (foot + d * length * 0.62) + d * r * 0.5
        m.face([b[s], b[(s + 1) % sides], end], point if shade(tones, out) != tones[2] else tones[0], out)


def gem(m, c, r, tones, point=None):
    """Octaedro de medias medidas r; las caras de arriba llevan el tono `point`."""
    c = Vector(c)
    ax = [V(r[0], 0, 0), V(0, r[1], 0), V(0, 0, r[2])]
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                n = V(x / r[0], y / r[1], z / r[2])
                m.face([c + ax[0] * x, c + ax[1] * y, c + ax[2] * z], point if point and z > 0 and x * y > 0 else shade(tones, n), n)


def feather(m, root, d, flat, length, w, tones, end, thick=0.09, split=0.6):
    """Pluma: hoja en rombo, ancha a `split` de su largo; desde ahí lleva los tonos `end`. `flat`: hacia donde mira su cara."""
    d = Vector(d).normalized()
    side = d.cross(Vector(flat)).normalized()
    face = side.cross(d)
    ring = lambda h, k, t: [root + d * h + side * k, root + d * h + face * t, root + d * h - side * k, root + d * h - face * t]
    rings = [ring(0, w * 0.35, thick), ring(length * split, w, thick), ring(length, 0.012, 0.006)]
    loft(m, rings[:2], [tones])
    loft(m, rings[1:], [end])


def base(m, pit):
    """Base común: escalón morado, piedra clara, borde dorado y una gema del pozo por lado."""
    r8 = lambda prof: [(r / math.cos(math.pi / 8), z) for r, z in prof]
    lathe(m, r8([(2.15, 0), (2.15, 0.2), (2.05, 0.3), (1.85, 0.3)]), [STEP, TOP(STEP), TOP(STEP)])
    lathe(m, r8([(1.9, 0.3), (1.9, 0.78)]), [STONE])
    lathe(m, r8([(1.9, 0.78), (2.1, 0.86), (2.1, 1.0), (1.98, BASE_H), (1.66, BASE_H)]), [GOLD[2:] * 3, GOLD, TOP(GOLD), TOP(GOLD)])
    lathe(m, r8([(1.66, BASE_H), (0.0, BASE_H)]), [(STONE[1],) * 3])
    m.face([polar(math.pi / 8 + k * math.tau / 8, 2.1) for k in range(8)], STEP[2], -UP)
    for k in range(4):
        n, u = polar(k * math.tau / 4 - math.pi / 2, 1), polar(k * math.tau / 4, 1)
        c = n * 1.9 + UP * 0.54
        for half, h, out, tones in ((0.5, 0.21, 0.05, GOLD), (0.36, 0.15, 0.16, ore(pit, 2))):
            ring = [c + u * half, c + UP * h, c - u * half, c - UP * h]
            for i in range(4):
                a, b = ring[i], ring[(i + 1) % 4]
                o = (a + b) / 2 - c + n * 0.3
                m.face([a, b, c + n * out], shade(tones, o), o)


# ---------------------------------------------------------------- Pozo 1: El Primer Pico
def pick(m, rnd):
    rock, copper, iron = (ore(1, k) for k in range(3))
    base(m, 1)
    z = BASE_H
    big = (V(0, 0.05, z + 0.75), (1.5, 1.35, 1.25))
    boulder(m, rnd, *big, rock, 17, 0.06, z)
    for c, r in ((V(-1.05, -0.65, z + 0.35), (0.72, 0.68, 0.62)), (V(1.0, -0.7, z + 0.3), (0.62, 0.6, 0.5)), (V(0.75, 0.85, z + 0.42), (0.8, 0.7, 0.7)),
                 (V(-0.85, 0.9, z + 0.3), (0.62, 0.6, 0.5))):
        boulder(m, rnd, c, r, rock, 11, 0.08, z)
    for a, e, r in ((-1.75, 0.22, 0.46), (-1.35, 0.52, 0.36), (-0.95, 0.78, 0.27), (-0.1, 0.42, 0.42), (0.35, 0.72, 0.3), (1.3, 0.45, 0.46),
                    (1.8, 0.75, 0.32), (2.9, 0.4, 0.44), (3.4, 0.7, 0.3)):     # vetas de pepitas de cobre, medio hundidas
        p = big[0] + Vector((math.cos(a) * math.cos(e) * 1.28, math.sin(a) * math.cos(e) * 1.14, math.sin(e) * 1.06))
        boulder(m, rnd, p, (r, r, r * 0.9), (tip(1, 1), copper[0], copper[1]), 12, 0.03)
    for a, r, h in ((-2.2, 1.45, 1.0), (-0.95, 1.5, 0.8), (0.3, 1.5, 0.95), (2.1, 1.45, 1.05)):  # astillas de hierro al pie
        crystal(m, polar(a, r, z - 0.05), polar(a, 0.45, 1), 0.22, h, iron, tip(1, 2), 5, a)
    # el pico: mango clavado en la roca, ladeado
    d = V(0.2, 0, 1).normalized()
    x = V(d.z, 0, -d.x)
    foot = V(-0.28, 0, z + 1.5)
    at = lambda h: foot + d * h
    rod(m, at(0), at(3.9), 0.33, 0.28, WOOD, 6, 0.3)
    for h0, h1 in ((0.75, 0.98), (1.06, 1.29), (1.37, 1.6)):                   # vueltas de cuero
        rod(m, at(h0), at(h1), 0.38, 0.38, LEATHER, 6, 0.3, (True, True))
    rod(m, at(2.95), at(3.15), 0.4, 0.4, GOLD, 6, 0.3, (True, True))
    rings, steps = [], 8
    for k in range(steps + 1):
        t = -1 + 2 * k / steps
        c = at(3.72) + x * (2.75 * t) - d * (1.15 * t * t)
        along = (x * 2.75 - d * (2.3 * t)).normalized()
        up = V(-along.z, 0, along.x)
        thick = 1 - abs(t) ** 1.4
        h, w = 0.06 + 0.48 * thick, 0.05 + 0.34 * thick
        rings.append([c + up * h, c + up * h * 0.25 - V(0, w, 0), c - up * h, c + up * h * 0.25 + V(0, w, 0)])
    loft(m, rings, [(tip(1, 2), iron[0], iron[1])] + [iron] * (steps - 2) + [(tip(1, 2), iron[0], iron[1])], (True, True))
    turn = math.atan2(d.x, d.z)
    block(m, rnd, at(3.72), (0.46, 0.46, 0.6), (iron[1], iron[2], iron[2]), (0, turn, 0), 0.2, 0)
    for s in (-1, 1):                                                          # abrazaderas doradas y remache de cobre
        block(m, rnd, at(3.72) + x * (0.5 * s), (0.12, 0.5, 0.64), GOLD, (0, turn, 0), 0.2, 0)
        gem(m, at(3.72) + V(0, 0.46 * s, 0), (0.26, 0.16, 0.26), copper, tip(1, 1))
    rod(m, at(4.25), at(4.52), 0.33, 0.2, WOOD, 6, 0.3, (False, True))


# ---------------------------------------------------------------- Pozo 4: Coloso de Magma
def golem(m, rnd):
    rock, glass, lava = (ore(4, k) for k in range(3))
    base(m, 4)
    z = BASE_H
    glow = (tip(4, 2), lava[0], lava[1])
    for s in (-1, 1):                                                          # piernas
        block(m, rnd, V(0.82 * s, -0.05, z + 0.42), (0.68, 0.85, 0.42), rock, (0, 0, 0.12 * s))
        rod(m, V(0.78 * s, 0, z + 0.7), V(0.7 * s, 0, z + 1.4), 0.46, 0.46, lava)
        block(m, rnd, V(0.8 * s, 0, z + 1.14), (0.56, 0.62, 0.22), rock, (0, 0, 0.1 * s))
    # torso: alma de lava y, encima, placas de basalto separadas; las grietas son los huecos
    hull(m, [V(sx * (1.2 if h < 3 else 1.5), sy * 0.78, z + h) for sx in (-1, 1) for sy in (-1, 1) for h in (1.3, 4.0)], lava)
    for s in (-1, 1):
        block(m, rnd, V(0.8 * s, -0.8, z + 3.25), (0.71, 0.32, 0.68), rock, (0.1, 0, 0), 0.3)
        block(m, rnd, V(0.8 * s, 0.82, z + 3.2), (0.72, 0.34, 0.72), rock, (-0.1, 0, 0), 0.3)
        block(m, rnd, V(1.34 * s, 0, z + 2.0), (0.26, 0.66, 0.55), rock)
        block(m, rnd, V(0.52 * s, -0.78, z + 1.95), (0.44, 0.26, 0.5), rock)
        block(m, rnd, V(0.52 * s, 0.78, z + 1.95), (0.45, 0.28, 0.5), rock)
    block(m, rnd, V(0, 0, z + 4.02), (1.3, 0.85, 0.2), rock)
    gem(m, V(0, -1.12, z + 2.72), (0.5, 0.36, 0.62), glow, tip(4, 2))       # corazón de magma
    for s in (-1, 1):
        # hombro de obsidiana con esquirlas
        c = V(2.12 * s, 0.05, z + 3.72)
        boulder(m, rnd, c, (0.98, 0.95, 0.82), glass, 13, 0.06)
        for dx, dy, r, h in ((0.15, -0.1, 0.36, 1.5), (0.75, 0.15, 0.28, 1.15), (-0.3, 0.45, 0.26, 1.1), (0.35, 0.65, 0.22, 0.9)):
            crystal(m, c + V(dx * 0.6 * s, dy * 0.6, 0.25), V(dx * 0.75 * s, dy * 0.6, 1), r, h, glass, tip(4, 1), 5, dx)
        # brazo y puño
        rod(m, V(2.25 * s, 0, z + 3.3), V(2.5 * s, -0.4, z + 1.0), 0.42, 0.42, lava)
        block(m, rnd, V(2.38 * s, -0.16, z + 2.3), (0.6, 0.62, 0.56), rock, (0.16, 0, 0))
        block(m, rnd, V(2.5 * s, -0.45, z + 1.12), (0.72, 0.76, 0.46), rock, (0.1, 0, 0), 0.28, 0.02)
        for k in (-1, 0, 1):                                                   # nudillos
            brick(m, V(2.5 * s + k * 0.43, -1.16, z + 1.1), (0.18, 0.2, 0.28), glass, (0.1, 0, 0), 0.8)
    # cabeza: cráneo y mandíbula, con lava en medio
    hz = z + 4.75
    brick(m, V(0, -0.32, hz), (0.72, 0.62, 0.5), lava)
    block(m, rnd, V(0, -0.3, hz + 0.45), (0.95, 0.85, 0.34), rock, cut=0.35, taper=0.86)
    block(m, rnd, V(0, -0.4, hz - 0.4), (0.82, 0.78, 0.2), rock, cut=0.3)
    for s in (-1, 1):
        brick(m, V(0.82 * s, -0.2, hz), (0.16, 0.6, 0.36), rock)
        brick(m, V(0.42 * s, -0.98, hz + 0.02), (0.23, 0.1, 0.23), (tip(4, 2),) * 3)           # ojos
        brick(m, V(0.44 * s, -1.08, hz + 0.33), (0.4, 0.17, 0.11), glass, (0, -0.24 * s, 0))   # cejas, hacia adentro
    brick(m, V(0, -0.94, hz - 0.1), (0.12, 0.14, 0.24), rock, taper=0.7)      # nariz
    for x, y, r, h in ((0, -0.1, 0.3, 1.15), (-0.42, 0.1, 0.22, 0.85), (0.42, 0.1, 0.22, 0.85)):
        crystal(m, V(x, y, hz + 0.62), V(x * 0.7, 0.25, 1), r, h, glass, tip(4, 1), 5, x)
    for a, r, h in ((-1.57, 1.62, 0.5), (1.2, 1.5, 0.75), (2.0, 1.55, 0.55)):  # lava que salpica la base
        crystal(m, polar(a, r, z - 0.05), polar(a, 0.4, 1), 0.2, h, lava, tip(4, 2), 5, a)


# ---------------------------------------------------------------- Pozo 9: Fénix Estelar
def phoenix(m, rnd):
    topaz, ruby, star = (ore(9, k) for k in range(3))
    base(m, 9)
    z = BASE_H
    # percha: columna dorada entre llamas de topacio y rubí
    lathe(m, [(0.95, z), (0.8, z + 0.25), (0.42, z + 0.5), (0.36, z + 1.15), (0.62, z + 1.4), (0.62, z + 1.55), (0.0, z + 1.6)], [GOLD] * 6, 8)
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        crystal(m, polar(a, 1.22, z - 0.05), polar(a, 0.42, 1), 0.3 if k % 2 else 0.24, 1.35 if k % 2 else 0.85, topaz if k % 2 else ruby, tip(9, k % 2 ^ 1), 5, a)
    # cuerpo
    prof = [(0.16, 1.95, 0.3), (0.5, 2.2, 0.18), (0.72, 2.75, 0.02), (0.74, 3.4, -0.08), (0.42, 4.1, -0.12), (0.3, 4.62, -0.2)]
    rings = [[V(0, y, z + h) + polar(math.pi / 8 + s * math.tau / 8, r) for s in range(8)] for r, h, y in prof]
    loft(m, rings, [ruby] * 5)
    for h, r, y, n, ln in ((2.35, 0.74, 0.0, 4, 0.75), (3.75, 0.6, -0.1, 5, 0.7)):   # plumas del pecho
        for k in range(n):
            a = -math.pi / 2 + (k - (n - 1) / 2) * 0.62
            p = V(0, y, z + h + 0.35) + polar(a, r - 0.05)
            feather(m, p, polar(a, 0.12, -1), polar(a, 1), ln, 0.24, topaz, (tip(9, 0), topaz[0], topaz[1]), 0.07, 0.5)
    for s in (-1, 1):                                                          # patas
        rod(m, V(0.28 * s, 0.02, z + 2.35), V(0.3 * s, -0.05, z + 1.6), 0.15, 0.1, GOLD, 5)
        for a in (-2.1, -1.57, -1.04):
            p = V(0.3 * s, -0.05, z + 1.64)
            rod(m, p, p + polar(a, 0.42, -0.08), 0.1, 0.03, GOLD, 4)
    # núcleo estelar, en aro dorado
    c = V(0, -0.82, z + 3.05)
    for k in range(8):
        a, b = k * math.tau / 8, (k + 1) * math.tau / 8
        P = lambda g, r, y: c + V(math.cos(g) * r, y, math.sin(g) * r)
        for q, o in (([P(a, 0.4, -0.16), P(b, 0.4, -0.16), P(b, 0.56, -0.1), P(a, 0.56, -0.1)], V(0, -1, 0)),
                     ([P(a, 0.56, -0.1), P(b, 0.56, -0.1), P(b, 0.56, 0.3), P(a, 0.56, 0.3)], P((a + b) / 2, 1, 0) - c)):
            m.face(q, shade(GOLD, o + V(0, 0, 0.2)), o)
    gem(m, c, (0.42, 0.46, 0.42), (tip(9, 2), star[0], star[1]), tip(9, 2))
    # cabeza, pico y cresta
    h = V(0, -0.34, z + 4.9)
    boulder(m, rnd, h, (0.47, 0.54, 0.46), ruby, 15, 0.02)
    loft(m, [[h + V(x * 0.22, -0.4, zz * 0.2) for x, zz in ((1, 0), (0, 1), (-1, 0), (0, -1))], [h + V(0, -0.82, -0.04) + V(x, 0, zz) * 0.09 for x, zz in ((1, 0), (0, 1), (-1, 0), (0, -1))],
             [h + V(0, -1.0, -0.24) + V(x, 0, zz) * 0.012 for x, zz in ((1, 0), (0, 1), (-1, 0), (0, -1))]], [GOLD, GOLD])
    for s in (-1, 1):
        gem(m, h + V(0.32 * s, -0.34, 0.1), (0.12, 0.1, 0.13), (star[0], star[0], star[1]), tip(9, 2))
    for k, (x, ln) in enumerate(((0, 1.35), (-0.4, 1.0), (0.4, 1.0))):
        feather(m, h + V(x * 0.3, 0.12, 0.28), V(x, 0.62, 1), V(0.2, 1, -0.6), ln, 0.17, ruby, topaz, 0.07, 0.55)
    # alas: plumas largas detrás, medianas y cortas delante
    for s in (-1, 1):
        root = V(0.62 * s, 0.12, z + 3.45)
        for n, a0, a1, l0, l1, w, y, near, far in ((7, 66, -24, 3.35, 2.0, 0.34, 0.22, topaz, (tip(9, 0), topaz[0], topaz[1])),
                                                   (6, 60, -16, 2.45, 1.45, 0.33, 0.06, ruby, topaz),
                                                   (5, 52, -6, 1.55, 0.95, 0.3, -0.1, (tip(9, 1), ruby[0], ruby[1]), ruby),
                                                   (5, 58, -12, 2.0, 1.2, 0.33, 0.36, ruby, ruby)):      # la última, por detrás
            for k in range(n):
                f = k / (n - 1)
                a = math.radians(a0 + (a1 - a0) * f)
                ln = (l0 + (l1 - l0) * f ** 1.4)
                d = V(math.cos(a) * s, 0.2 - 0.12 * f, math.sin(a))
                feather(m, root + V(0.12 * s * f, y, 0.25 - 0.5 * f), d, V(0.25 * s, -1, 0.1), ln, w, near, far, 0.08, 0.62)
        boulder(m, rnd, root + V(0.04 * s, -0.12, 0.02), (0.44, 0.4, 0.56), ruby, 11, 0.04)
    # cola
    for k, (x, ln) in enumerate(((0, 3.1), (-0.4, 2.9), (0.4, 2.9), (-0.85, 2.5), (0.85, 2.5), (-1.35, 2.0), (1.35, 2.0))):
        p = V(x * 0.25, 0.4, z + 2.5)
        feather(m, p, V(x * 0.7, 1.0, 0.28 - 0.42 * abs(x)), V(0, -0.3, 1), ln, 0.3, ruby, topaz, 0.08, 0.66)


def hoop(m, c, normal, r, w, t, outer, inner, sides=16, arc=(0.0, math.tau), start=None, edge=None):
    """Aro o arco de sección rectangular: medio ancho `w` (a lo largo de `normal`) y medio grueso `t`."""
    n = Vector(normal).normalized()
    e1 = (Vector(start) - n * n.dot(Vector(start))).normalized() if start is not None else frame(n)[1]
    e2 = n.cross(e1)
    full = abs(arc[1] - arc[0] - math.tau) < 1e-6
    for s in range(sides):
        a, b = (arc[0] + (arc[1] - arc[0]) * k / sides for k in (s, s + 1))
        da, db = (e1 * math.cos(g) + e2 * math.sin(g) for g in (a, b))
        mid = (da + db).normalized()
        P = lambda d, k, h: Vector(c) + d * (r + t * k) + n * (w * h)
        m.face([P(da, 1, -1), P(db, 1, -1), P(db, 1, 1), P(da, 1, 1)], shade(outer, mid), mid)
        m.face([P(da, -1, -1), P(db, -1, -1), P(db, -1, 1), P(da, -1, 1)], shade(inner, -mid), -mid)
        for h in (-1, 1):
            m.face([P(da, -1, h), P(db, -1, h), P(db, 1, h), P(da, 1, h)], shade(edge or outer, n * h + mid * 0.3), n * h)


def star(m, c, n, r, tones, points=5, thick=0.35, inner=0.48):
    """Estrella con las dos caras abombadas; una punta hacia arriba."""
    n = Vector(n).normalized()
    side = UP.cross(n).normalized()
    up = n.cross(side)
    c = Vector(c)
    P = [c + (up * math.cos(k * math.pi / points) + side * math.sin(k * math.pi / points)) * (r if k % 2 == 0 else r * inner) for k in range(points * 2)]
    for s in (-1, 1):
        for k in range(points * 2):
            a, b = P[k], P[(k + 1) % (points * 2)]
            out = n * s + ((a + b) / 2 - c).normalized() * 0.6
            m.face([a, b, c + n * (s * r * thick)], tones[k % 2], out)


# ---------------------------------------------------------------- Pozo 2: Obelisco Prismático
def obelisk(m, rnd):
    quartz, ame, eme = (ore(2, k) for k in range(3))
    base(m, 2)
    z = BASE_H
    lathe(m, [(1.5, z), (1.5, z + 0.3), (1.32, z + 0.42), (1.0, z + 0.42)], [STONE, TOP(STONE), TOP(STONE)], 6, 0)
    lathe(m, [(1.22, z + 0.42), (1.22, z + 0.62), (1.1, z + 0.72)], [GOLD, TOP(GOLD)], 6, 0)
    # monolito: prisma de seis caras, con punta ladeada de cristal
    ring = lambda h, r, dx=0: [V(dx, 0, z + h) + polar(k * math.tau / 6, r) for k in range(6)]
    loft(m, [ring(0.7, 1.08), ring(2.75, 0.98)], [quartz])
    lathe(m, [(0.98, z + 2.7), (1.12, z + 2.75), (1.12, z + 2.98), (0.94, z + 3.05)], [GOLD] * 3, 6, 0)
    loft(m, [ring(3.0, 0.94), ring(5.0, 0.84)], [quartz])
    end, top = V(0.22, 0, z + 6.55), ring(5.0, 0.84)
    for k in range(6):
        a, b = top[k], top[(k + 1) % 6]
        out = (a + b) / 2 - V(0, 0, z + 5.0) + UP * 0.4
        m.face([a, b, end], tip(2, 0) if k % 2 else quartz[0], out)
    for k in range(6):                                                         # esmeraldas talladas en las caras
        n = polar((k + 0.5) * math.tau / 6, 1)
        if k % 2 == 0:
            gem(m, n * 0.81 + V(0, 0, z + 4.0), (0.24, 0.24, 0.46), eme, tip(2, 2))
        else:
            gem(m, n * 0.89 + V(0, 0, z + 1.75), (0.22, 0.22, 0.4), eme, tip(2, 2))
    # racimos de amatista que nacen del monolito
    for a, h, big, tilt in ((-1.9, 0.75, 1.0, 0.8), (-0.55, 1.15, 0.85, 0.9), (0.95, 0.7, 1.05, 0.8), (2.5, 1.05, 0.9, 0.85),
                            (-1.1, 3.05, 0.62, 1.0), (1.75, 3.1, 0.66, 1.0), (3.6, 3.05, 0.6, 1.0)):
        c = polar(a, 0.8 if h < 2 else 0.72, z + h)
        crystal(m, c, polar(a, tilt, 1), 0.36 * big, 1.75 * big, ame, tip(2, 1), 6, a)
        for da, ln, up in ((-0.5, 1.1, 0.75), (0.55, 1.25, 0.6)):
            crystal(m, c + polar(a + da, 0.12), polar(a + da * 1.3, tilt * 1.25, up), 0.23 * big, ln * big, ame, tip(2, 1), 5, a + da)
    for a, h in ((-1.2, 0.7), (0.2, 0.85), (1.65, 0.65), (3.1, 0.8), (4.2, 0.6)):                # y esmeraldas chicas al pie
        crystal(m, polar(a, 1.48, z - 0.04), polar(a, 0.35, 1), 0.19, h, eme, tip(2, 2), 5, a)


# ---------------------------------------------------------------- Pozo 3: Balanza del Minero
def ingot(m, c, a, tones, s=1.0):
    u, w = polar(a, 1), polar(a + math.pi / 2, 1)
    c = Vector(c)
    hull(m, [c + u * (x * 0.46 * s * k) + w * (y * 0.24 * s * k) + UP * (h * s) for x in (-1, 1) for y in (-1, 1) for k, h in ((1, 0), (0.72, 0.3))], tones)


def scales(m, rnd):
    silver, gold, plat = (ore(3, k) for k in range(3))
    base(m, 3)
    z = BASE_H
    lathe(m, [(1.1, z), (1.1, z + 0.25), (0.98, z + 0.38), (0.8, z + 0.38)], [silver, TOP(silver), TOP(silver)])
    lathe(m, [(0.85, z + 0.38), (0.85, z + 0.55), (0.55, z + 0.85)], [gold, gold])
    lathe(m, [(0.46, z + 0.8), (0.34, z + 4.7)], [plat])                       # columna
    for h in (2.4,):
        lathe(m, [(0.4, z + h - 0.2), (0.6, z + h - 0.08), (0.6, z + h + 0.12), (0.38, z + h + 0.24)], [gold] * 3)
    lathe(m, [(0.34, z + 4.5), (0.62, z + 4.8), (0.62, z + 4.98), (0.36, z + 5.1)], [gold] * 3)
    top = V(0, 0, z + 5.35)
    block(m, rnd, top, (0.44, 0.4, 0.4), plat, cut=0.3, jitter=0)
    for s in (-1, 1):
        star(m, top + V(0, 0.42 * s, 0), V(0, s, 0), 0.34, (tip(3, 1), gold[1]))
    crystal(m, top + UP * 0.34, (0, 0, 1), 0.3, 1.05, plat, tip(3, 2), 6)
    # brazo: dos curvas que bajan a las puntas, un poco ladeado hacia el oro
    lean = 0.1
    for s in (-1, 1):
        pts = [top + V(s * x, 0, h - s * x * lean) for x, h in ((0.3, 0.0), (0.95, 0.24), (1.7, 0.24), (2.35, 0.02), (2.62, -0.18))]
        size = (0.26, 0.23, 0.19, 0.15, 0.1)
        rings = [[p + V(0, -k * 0.8, 0), p + UP * k, p + V(0, k * 0.8, 0), p - UP * k] for p, k in zip(pts, size)]
        loft(m, rings, [plat, plat, plat, gold], (True, True))
        gem(m, pts[-1] + V(s * 0.1, 0, 0), (0.2, 0.2, 0.24), gold, tip(3, 1))
        hook = pts[-1] - UP * 0.1
        ore_, dish = (gold, silver) if s > 0 else (silver, gold)
        plate = hook - UP * 2.35
        for k in range(3):                                                     # cadenas
            a = k * math.tau / 3 + (math.pi / 2)
            rod(m, hook, plate + polar(a, 0.92, 0.1), 0.045, 0.045, gold, 3)
        lathe(m, [(0.0, -0.32), (0.5, -0.26), (0.95, 0.0), (1.02, 0.12), (0.88, 0.12), (0.8, 0.0), (0.0, -0.02)], [dish] * 6, 8, at=plate)
        for x, y, h, a in ((-0.24, -0.02, 0, 1.57), (0.28, -0.02, 0, 1.5), (0.02, 0, 0.29, 0.1)):
            ingot(m, plate + V(x, y, h), a, (tip(3, 1 if s > 0 else 0), ore_[0], ore_[1]), 1.0)
    # lingotes al pie
    for a, r, t, g in ((-1.2, 1.46, silver, 0.4), (2.0, 1.46, gold, 3.6), (0.4, 1.46, gold, 2.0), (3.6, 1.46, silver, 2.0)):
        ingot(m, polar(a, r, z), g, t, 0.8)


# ---------------------------------------------------------------- Pozo 5: Corazón Glacial
def heart_gem(m, c, w, depth, tones, point):
    """Corazón facetado, mirando a -Y y a +Y."""
    line = [(0, 0.5), (0.28, 0.86), (0.66, 0.92), (0.96, 0.62), (0.98, 0.2), (0.72, -0.26), (0.36, -0.66), (0, -1.0)]
    line += [(-x, y) for x, y in line[-2:0:-1]]
    mid, n = V(0, 0, -0.02 * w), len(line)
    out = [V(x * w, 0, y * w) for x, y in line]
    for s in (-1, 1):
        inn = [mid + (p - mid) * 0.6 + V(0, s * depth * 0.8, 0) for p in out]
        hub = mid + V(0, s * depth, 0)
        for k in range(n):
            j = (k + 1) % n
            d = ((out[k] + out[j]) / 2 - mid).normalized()
            m.face([c + out[k], c + out[j], c + inn[j], c + inn[k]], shade(tones, d + V(0, 0.15 * s, 0)), d + V(0, s, 0))
            lit = d.z * 0.8 - d.x * 0.5 * -s
            m.face([c + inn[k], c + inn[j], c + hub], point if lit > 0.45 else tones[0] if lit > -0.35 else tones[1], V(0, s, 0))


def glacier(m, rnd):
    ice, sap, cryo = (ore(5, k) for k in range(3))
    base(m, 5)
    z = BASE_H
    for k in range(6):                                                         # montones de hielo
        a = k * math.tau / 6 + 0.3
        boulder(m, rnd, polar(a, 1.05, z + 0.22), (0.66, 0.6, 0.5 + 0.12 * (k % 2)), ice, 10, 0.08, z)
    boulder(m, rnd, V(0, 0, z + 0.55), (0.85, 0.8, 0.75), ice, 12, 0.06, z)
    # jaula: puntas altas a los lados, bajas al frente y atrás para que se vea el corazón
    for a, r, rr, h, lean in ((0, 1.28, 0.42, 4.9, 0.2), (math.pi, 1.28, 0.42, 4.6, 0.2), (0.62, 1.25, 0.36, 3.7, 0.3), (math.pi - 0.62, 1.25, 0.36, 4.0, 0.3),
                              (-0.62, 1.25, 0.36, 3.3, 0.32), (math.pi + 0.62, 1.25, 0.36, 3.0, 0.32)):
        crystal(m, polar(a, r, z + 0.1), polar(a, lean, 1), rr, h, ice, tip(5, 0), 6, a)
    for a, r, rr, h, lean in ((0.32, 1.5, 0.3, 2.7, 0.42), (math.pi - 0.3, 1.5, 0.3, 2.4, 0.42), (-0.32, 1.5, 0.28, 2.2, 0.48), (math.pi + 0.34, 1.5, 0.28, 2.5, 0.45),
                              (1.2, 1.3, 0.28, 1.6, 0.4), (1.95, 1.3, 0.3, 1.9, 0.35), (-1.2, 1.35, 0.28, 1.35, 0.45), (-1.95, 1.35, 0.26, 1.15, 0.45), (-1.57, 1.4, 0.2, 0.8, 0.3)):
        crystal(m, polar(a, r, z + 0.05), polar(a, lean, 1), rr, h, sap, tip(5, 1), 5, a)
    heart_gem(m, V(0, 0, z + 4.05), 1.5, 0.72, cryo, tip(5, 2))
    for x, y, h, r in ((-0.55, -0.2, 2.1, 0.13), (0.5, 0.2, 1.95, 0.16), (0.1, -0.3, 1.75, 0.1), (1.1, 0, 6.2, 0.14), (-1.0, 0.1, 6.35, 0.11)):   # chispas
        gem(m, V(x, y, z + h), (r, r, r * 1.6), cryo, tip(5, 2))


# ---------------------------------------------------------------- Pozo 6: Ídolo Ancestral
def idol(m, rnd):
    jade, mala, relic = (ore(6, k) for k in range(3))
    base(m, 6)
    z = BASE_H
    block(m, rnd, V(0, 0, z + 0.34), (1.62, 1.4, 0.34), jade, cut=0.3, jitter=0.02)
    block(m, rnd, V(0, 0, z + 0.8), (1.36, 1.16, 0.16), mala, cut=0.3, jitter=0)
    block(m, rnd, V(0, 0, z + 1.5), (1.15, 0.95, 0.62), jade, cut=0.3, jitter=0.02)
    for s in (-1, 1):                                                          # brazos y manos sobre la barriga
        block(m, rnd, V(1.28 * s, -0.1, z + 1.52), (0.3, 0.62, 0.5), jade, (0, -0.1 * s, 0), 0.3, 0.02)
        brick(m, V(0.82 * s, -1.0, z + 1.32), (0.4, 0.22, 0.2), jade, (0, 0, 0.25 * s))
    lathe_y = [V(math.cos(k * math.tau / 8), 0, math.sin(k * math.tau / 8)) for k in range(8)]
    for s in (-1, 1):                                                          # disco solar, al frente y en la espalda
        c = V(0, s * 0.94, z + 1.56)
        for k in range(8):
            a, b = lathe_y[k], lathe_y[(k + 1) % 8]
            o = (a + b) / 2
            m.face([c + a * 0.5, c + b * 0.5, c + b * 0.4 + V(0, s * 0.16, 0), c + a * 0.4 + V(0, s * 0.16, 0)], shade(relic, o), o + V(0, s * 0.5, 0))
            m.face([c + a * 0.4 + V(0, s * 0.16, 0), c + b * 0.4 + V(0, s * 0.16, 0), c + V(0, s * 0.16, 0)], relic[1], V(0, s, 0))
        gem(m, c + V(0, s * 0.16, 0), (0.22, 0.2, 0.22), mala, tip(6, 1))
    # cabeza
    h = z + 3.22
    block(m, rnd, V(0, 0, h), (1.42, 1.12, 1.08), jade, cut=0.22, jitter=0.02)
    brick(m, V(0, -1.16, h + 0.62), (1.22, 0.2, 0.2), mala)                     # ceja corrida
    for s in (-1, 1):
        brick(m, V(0.62 * s, -1.08, h + 0.12), (0.42, 0.12, 0.3), mala)
        brick(m, V(0.6 * s, -1.2, h + 0.1), (0.24, 0.1, 0.18), (tip(6, 2), relic[0], relic[0]))      # ojos
        block(m, rnd, V(1.58 * s, 0, h + 0.1), (0.24, 0.42, 0.5), jade, cut=0.3, jitter=0.02)        # orejas
        gem(m, V(1.64 * s, 0, h - 0.66), (0.22, 0.22, 0.34), relic, tip(6, 2))
        for k in range(3):                                                     # relieves de la espalda
            brick(m, V(0.62 * s, 1.1, h + 0.55 - 0.5 * k), (0.4, 0.1, 0.14), mala)
    brick(m, V(0, 1.1, h + 0.05), (0.14, 0.12, 0.78), relic)
    brick(m, V(0, -1.26, h - 0.04), (0.2, 0.26, 0.4), jade, taper=0.65)         # nariz
    brick(m, V(0, -1.08, h - 0.68), (0.86, 0.14, 0.25), mala)                   # boca con dientes
    for k in (-1.5, -0.5, 0.5, 1.5):
        brick(m, V(k * 0.38, -1.2, h - 0.6), (0.14, 0.1, 0.14), (tip(6, 2), relic[0], relic[1]), taper=1.15)
    # tocado
    block(m, rnd, V(0, 0, h + 1.24), (1.58, 1.24, 0.2), relic, cut=0.3, jitter=0)
    block(m, rnd, V(0, 0, h + 1.56), (1.2, 0.9, 0.2), mala, cut=0.3, jitter=0)
    for k in range(7):
        a = math.radians(90 + (k - 3) * 24)
        tall = (2.0, 1.85, 1.6, 1.35)[abs(k - 3)]
        feather(m, V((k - 3) * -0.2, 0.05, h + 1.6), V(math.cos(a), 0, math.sin(a)), V(0, -1, 0), tall, 0.3, jade if k % 2 else mala, relic if k % 2 else jade, 0.1, 0.66)
    gem(m, V(0, -0.9, h + 1.62), (0.3, 0.2, 0.36), relic, tip(6, 2))


# ---------------------------------------------------------------- Pozo 7: Núcleo de Fisión
def reactor(m, rnd):
    tit, ura, plu = (ore(7, k) for k in range(3))
    base(m, 7)
    z = BASE_H
    lathe(m, [(1.75, z), (1.75, z + 0.4), (1.55, z + 0.58), (1.2, z + 0.58)], [tit, TOP(tit), TOP(tit)])
    lathe(m, [(1.2, z + 0.58), (0.95, z + 0.72), (0.0, z + 0.72)], [(tit[2],) * 3] * 2)
    lathe(m, [(1.3, z + 5.0), (1.7, z + 5.12), (1.7, z + 5.5), (1.4, z + 5.72), (0.8, z + 5.82)], [(tit[2],) * 3, tit, tit, TOP(tit)])
    lathe(m, [(0.0, z + 5.0), (1.3, z + 5.0)], [(tit[2],) * 3])
    for h in (0.2,):                                                      # franja dorada
        lathe(m, [(1.72, z + h - 0.09), (1.8, z + h - 0.06), (1.8, z + h + 0.06), (1.72, z + h + 0.09)], [GOLD] * 3)
    # cápsula de plutonio
    lathe(m, [(0.42, z + 0.7), (0.52, z + 1.2), (0.52, z + 4.5), (0.42, z + 5.02)], [plu, (tip(7, 2), plu[0], plu[0]), plu], 8)
    for h in (1.35, 2.85, 4.35):
        lathe(m, [(0.52, z + h - 0.13), (0.64, z + h - 0.08), (0.64, z + h + 0.08), (0.52, z + h + 0.13)], [tit] * 3, 8)
    for k in range(3):
        a = k * math.tau / 3 - math.pi / 2 + math.pi / 3
        c = polar(a, 1.12)
        # barra de uranio entre dos tapas
        lathe(m, [(0.46, z + 0.58), (0.46, z + 0.95), (0.34, z + 1.02)], [tit, TOP(tit)], 6, a, c)
        lathe(m, [(0.35, z + 0.95), (0.35, z + 2.35)], [ura], 6, a, c)
        lathe(m, [(0.35, z + 2.35), (0.44, z + 2.4), (0.44, z + 2.62), (0.35, z + 2.67)], [tit] * 3, 6, a, c)
        lathe(m, [(0.35, z + 2.67), (0.35, z + 4.65)], [ura], 6, a, c)
        lathe(m, [(0.34, z + 4.58), (0.46, z + 4.65), (0.46, z + 5.02)], [(tit[2],) * 3, tit], 6, a, c)
        # poste y tornillos
        b = a + math.pi / 3
        rod(m, polar(b, 1.45, z + 0.5), polar(b, 1.45, z + 5.1), 0.15, 0.15, tit, 6)
        for h in (0.72, 4.86):
            rod(m, polar(b, 1.45, z + h - 0.12), polar(b, 1.45, z + h + 0.12), 0.24, 0.24, GOLD, 6, 0, (True, True))
    lathe(m, [(0.8, z + 5.78), (0.8, z + 5.98), (0.7, z + 6.06), (0.0, z + 6.06)], [GOLD, TOP(GOLD), (tit[2],) * 3])
    lathe(m, [(0.42, z + 6.04), (0.42, z + 6.2), (0.5, z + 6.5), (0.34, z + 6.85), (0.0, z + 7.0)], [tit, (tip(7, 2), plu[0], plu[0]), plu, (tip(7, 2),) * 3], 8)
    for k in range(4):                                                         # placa dorada con el trébol
        n, u = polar(k * math.tau / 4 - math.pi / 2, 1), polar(k * math.tau / 4, 1)
        o = n * 1.66 + UP * (z + 5.3)
        P = lambda g, r, d: o + u * (math.cos(g) * r) + UP * (math.sin(g) * r) + n * d
        for j in range(8):
            a, b = (math.pi / 8 + i * math.tau / 8 for i in (j, j + 1))
            out = P((a + b) / 2, 1, 0) - o
            m.face([P(a, 0.56, 0), P(b, 0.56, 0), P(b, 0.5, 0.22), P(a, 0.5, 0.22)], shade(GOLD, out), out + n * 0.3)
        m.face([P(math.pi / 8 + j * math.tau / 8, 0.5, 0.22) for j in range(8)], GOLD[0], n)
        for j in range(3):
            g = math.pi / 2 + j * math.tau / 3
            m.face([P(g - 0.5, 0.12, 0.25), P(g + 0.5, 0.12, 0.25), P(g + 0.5, 0.43, 0.25), P(g, 0.45, 0.25), P(g - 0.5, 0.43, 0.25)], STEP[2], n)
    for a in (-1.57 - 0.5, 0.9, 2.7):                                          # cristales verdes que brotan al pie
        for da, h in ((0, 0.9), (0.35, 0.6)):
            crystal(m, polar(a + da, 1.82, z - 0.04), polar(a + da, 0.35, 1), 0.17, h, ura, tip(7, 1), 5, a)


# ---------------------------------------------------------------- Pozo 8: Esfera del Horizonte
def horizon(m, rnd):
    dark, ame, mat = (ore(8, k) for k in range(3))
    base(m, 8)
    z = BASE_H
    boulder(m, rnd, V(0, 0, z + 0.2), (1.3, 1.25, 0.62), dark, 14, 0.06, z)
    for k in range(8):                                                         # cristales que apuntan a la esfera
        a = k * math.tau / 8 + 0.25
        big = k % 2
        crystal(m, polar(a, 1.0 if big else 1.4, z + 0.1), polar(a, 0.3 if big else 0.55, 1), 0.36 if big else 0.24, 1.7 if big else 0.9, ame, tip(8, 1), 6 if big else 5, a)
    c = V(0, 0, z + 3.85)
    # esfera negra, con relámpagos de luz que la recorren
    night = (dark[1], dark[2], dark[2])
    R, rows = 1.2, [math.radians(x) for x in (-90, -54, -18, 18, 54, 90)]
    for i in range(5):
        for s in range(10):
            a, b = (k * math.tau / 10 for k in (s, s + 1))
            lo, hi = rows[i], rows[i + 1]
            q = [c + polar(a, R * math.cos(lo), R * math.sin(lo)), c + polar(b, R * math.cos(lo), R * math.sin(lo)),
                 c + polar(b, R * math.cos(hi), R * math.sin(hi)), c + polar(a, R * math.cos(hi), R * math.sin(hi))]
            out = sum(q, Vector()) / 4 - c
            m.face(q[1:] if i == 0 else q[:3] if i == 4 else q, shade(night, out), out)
    for a0, e0, turn in ((-1.5, 0.75, 0.5), (0.7, 0.2, -0.6), (2.6, 0.9, 0.45), (-2.9, -0.1, -0.5)):
        pts = []
        for k in range(5):
            a, e = a0 + turn * k * 0.42 + (0.17 if k % 2 else -0.17), e0 - k * 0.27
            pts.append((Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))), (0.02, 0.1, 0.13, 0.09, 0.02)[k]))
        for (p, w0), (q, w1) in zip(pts, pts[1:]):
            side = (q - p).cross(p).normalized()
            m.face([c + p * 1.215 - side * w0, c + p * 1.215 + side * w0, c + q * 1.215 + side * w1, c + q * 1.215 - side * w1], mat[0], p + q)
    glow = (tip(8, 2), mat[0], mat[1])
    hoop(m, c, (0.35, -0.5, 1), 1.78, 0.06, 0.2, mat, mat, 18, edge=glow)                # disco de luz
    hoop(m, c, (1, 0.35, 0.25), 2.2, 0.17, 0.1, dark, glow, 18, edge=ame)
    hoop(m, c, (-0.75, 0.6, 0.7), 2.55, 0.17, 0.1, dark, glow, 18, edge=ame)
    for n, r, g in (((1, 0.35, 0.25), 2.2, 0.8), ((1, 0.35, 0.25), 2.2, 3.9), ((-0.75, 0.6, 0.7), 2.55, 2.4), ((-0.75, 0.6, 0.7), 2.55, 5.5)):
        d, e1, e2 = frame(Vector(n))
        gem(m, c + (e1 * math.cos(g) + e2 * math.sin(g)) * r, (0.26, 0.26, 0.36), mat, tip(8, 2))


# ---------------------------------------------------------------- Pozo 10: Corona del Cosmos
def crown(m, rnd):
    met, ast, sing = (ore(10, k) for k in range(3))
    base(m, 10)
    z = BASE_H
    boulder(m, rnd, V(0, 0, z + 0.35), (1.4, 1.35, 0.85), met, 15, 0.06, z)     # meteorito que la sostiene
    for a, h in ((-1.0, 0.75), (0.5, 0.95), (2.0, 0.7), (3.4, 0.9), (4.4, 0.6)):
        crystal(m, polar(a, 1.45, z - 0.04), polar(a, 0.4, 1), 0.22, h, ast, tip(10, 1), 5, a)
    lathe(m, [(0.7, z + 0.9), (0.45, z + 1.2), (0.45, z + 1.35), (1.2, z + 1.75)], [GOLD, met, GOLD])
    # aro de la corona
    N, z0, z1 = 12, z + 1.7, z + 2.65
    lathe(m, [(1.2, z0), (1.78, z0), (1.9, z0 + 0.12), (1.9, z0 + 0.26), (1.8, z0 + 0.32)], [(GOLD[2],) * 3, GOLD, GOLD, TOP(GOLD)], N)
    lathe(m, [(1.8, z0 + 0.3), (1.95, z1)], [met], N)
    lathe(m, [(1.95, z1), (2.07, z1 + 0.06), (2.07, z1 + 0.18), (1.82, z1 + 0.22), (1.7, z1), (1.55, z0 + 0.2), (0.0, z0 + 0.2)],
          [GOLD, GOLD, TOP(GOLD), met, met, (met[2],) * 3], N)
    for k in range(12):
        a = k * math.tau / 12
        n = polar(a, 1)
        if k % 2 == 0:                                                         # puntas de cristal astral
            crystal(m, n * 1.9 + UP * (z1 + 0.1), n * 0.22 + UP, 0.3, 1.55 if k % 4 == 0 else 1.2, ast, tip(10, 1), 5, a)
            gem(m, n * 1.86 + UP * (z0 + 0.64), (0.24, 0.24, 0.26), sing, tip(10, 2))
        else:
            star(m, n * 1.88 + UP * (z0 + 0.64), n, 0.24, (GOLD[0], GOLD[1]))
            gem(m, n * 1.96 + UP * (z1 + 0.34), (0.14, 0.14, 0.2), GOLD, GOLD[0])
    # dos bandas de meteorito que se cruzan arriba, con estrellas
    c = V(0, 0, z1 + 0.1)
    for a in (math.pi / 12 * 3, math.pi / 12 * 9):
        n = polar(a + math.pi / 2, 1)
        hoop(m, c, n, 1.78, 0.17, 0.08, met, (ast[1], ast[1], ast[2]), 12, (0, math.pi), polar(a, 1) if n.cross(polar(a, 1)).z > 0 else -polar(a, 1), GOLD)
        for g in (0.6, 1.05, math.pi - 1.05, math.pi - 0.6):
            d = polar(a, math.cos(g)) + UP * math.sin(g)
            gem(m, c + d * 1.87, (0.12, 0.12, 0.12), (tip(10, 1),) * 3)
    top = c + UP * 1.86
    lathe(m, [(0.34, -0.05), (0.34, 0.1), (0.16, 0.24)], [GOLD, GOLD], 8, at=top)
    for s in (0, math.pi / 2):
        star(m, top + UP * 0.78, polar(s, 1), 0.62, (tip(10, 1), ast[0]), 5, 0.3)
    # singularidad flotando adentro, con su órbita
    s = c + UP * 0.72
    boulder(m, rnd, s, (0.62, 0.62, 0.62), (tip(10, 2), sing[0], sing[1]), 14, 0.0)
    hoop(m, s, (0.3, -0.35, 1), 1.02, 0.05, 0.07, GOLD, GOLD, 14)
    gem(m, s + V(0.95, 0.1, -0.25), (0.15, 0.15, 0.15), ast, tip(10, 1))


STATUES = ((1, pick, 5), (2, obelisk, 2), (3, scales, 8), (4, golem, 9), (5, glacier, 6), (6, idol, 4), (7, reactor, 1), (8, horizon, 12),
           (9, phoenix, 3), (10, crown, 7))


def palette(folder):
    size = GRID * 16
    img = bpy.data.images.new("PaletaMonumentos", size, size, alpha=True)
    px = []
    for y in range(size):
        row = COLORS.get(GRID - 1 - y // 16, COLORS[0])
        for x in range(size):
            c = row[min(x // 16, len(row) - 1)]
            px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw = os.path.join(folder, "PaletaMonumentos.png")
    img.file_format = 'PNG'
    img.save()
    return img


def material(img):
    mat = bpy.data.materials.new("Monumentos_Mat")
    mat.use_nodes = True
    nt = mat.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    t = nt.nodes.new('ShaderNodeTexImage')
    t.image, t.interpolation = img, 'Closest'
    nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = 0.6
    return mat


def build(folder):
    mat, obs, total = material(palette(folder)), {}, 0
    for pit, make, seed in STATUES:
        m = Mesh()
        make(m, random.Random(seed))
        name = "Monument_P%02d_v2" % pit
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        total += tris
        print("ESTATUA", name, "tris", tris, "min", bb[0], "max", bb[1], "radio", round(max(math.hypot(v.co.x, v.co.y) for v in me.vertices), 2),
              "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs[pit] = ob
    print("ESTATUA total", total)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        spec = importlib.util.spec_from_file_location("fuente", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-fuente.py"))
        fu = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(fu)
        print("FBX", fu.export_kit(list(_obs.values()), _args[0], "Estatuas_Kit.fbx"))
