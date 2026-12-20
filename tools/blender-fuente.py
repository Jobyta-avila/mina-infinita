"""Fuente rediseñada del spawn (manantial de cristal): Env_Fountain_v2, Fuente_Agua y Fuente_Espuma.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-arboles.py y blender-caverna.py):
    blender -b copia.blend -P tools/blender-fuente.py -- <carpeta de salida> [export]
Escribe PaletaFuente.png, MascaraFuente.png y RugosidadFuente.png; con "export", también Fuente_Kit.fbx.

1 unidad = 1 stud. Origen de las tres mallas en el centro de la base, a ras del suelo.
Ver "Diseño técnico - Rediseño de la fuente".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("arboles", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-arboles.py"))
ar = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ar)
cv, polar, SUN, UP = ar.cv, ar.polar, ar.SUN, ar.UP

cv.ROWS = [  # (color, brillo, rugosidad)
    # piedra: clara, media, sombra, junta | escalón: claro, oscuro | fondo de la pila | dorado
    [((236, 226, 208), 0, 200), ((214, 202, 184), 0, 205), ((178, 166, 156), 0, 215), ((138, 126, 126), 0, 230),
     ((126, 118, 134), 0, 215), ((92, 86, 102), 0, 225), ((70, 108, 138), 0, 200), ((242, 152, 40), 0, 90)],
    # roca: clara, media, oscura | dorado claro, dorado oscuro | cobre, oro, esmeralda
    [((124, 112, 140), 0, 215), ((92, 82, 110), 0, 225), ((64, 56, 82), 0, 235), ((255, 186, 72), 0, 80),
     ((190, 104, 34), 0, 110), ((255, 96, 30), 130, 90), ((255, 176, 20), 150, 70), ((20, 225, 105), 120, 60)],
    [((236, 226, 208), 0, 200)],
    # cristal: punta, claro, base, sombra (las celdas que usa ar.crystal)
    [((246, 208, 255), 200, 40), ((206, 136, 255), 110, 50), ((158, 84, 236), 60, 60), ((108, 50, 186), 25, 70)],
]
STONE, ROCK = ((0, 0), (0, 1), (0, 2)), ((1, 0), (1, 1), (1, 2))
STEP, GOLD = ((0, 4), (0, 4), (0, 5)), ((1, 3), (0, 7), (1, 4))
JOINT, FLOOR = (0, 3), (0, 6)
SIDES = 8
WALL = 4.8            # distancia del centro a la cara de fuera de la pila
INNER = 4.05          # y a la de dentro
BASE, FLOOR_Z, RIM = 0.35, 0.55, 1.6
POOL, LOW, HIGH = 1.4, 3.28, 5.0   # alturas del agua


def shade(tones, n):
    t = n.normalized().dot(SUN)
    return tones[0 if t > 0.35 else 1 if t > -0.3 else 2]


def lathe(m, profile, tones, sides, spin=0.0, at=Vector(), jitter=None):
    """Gira un perfil [(radio, z)] de abajo hacia afuera. `tones`: un trío por tramo (claro, medio, sombra)."""
    rings = []
    for r, z in profile:
        ring = [at + polar(spin + s * math.tau / sides, r * (1 + (jitter.uniform(-0.13, 0.13) if jitter else 0)),
                           z + (jitter.uniform(-0.1, 0.1) if jitter else 0)) for s in range(sides)]
        rings.append(ring)
    for i in range(len(profile) - 1):
        dr, dz = profile[i + 1][0] - profile[i][0], profile[i + 1][1] - profile[i][1]
        for s in range(sides):
            j = (s + 1) % sides
            out = polar(spin + (s + 0.5) * math.tau / sides, dz) - UP * dr
            a, b, c, d = rings[i][s], rings[i][j], rings[i + 1][j], rings[i + 1][s]
            if jitter:
                m.face([a, b, c], shade(tones[i], out), out)
                m.face([a, c, d], shade(tones[i], out + polar(spin + s, 0.4)), out)
            else:
                m.face([a, b, c, d], shade(tones[i], out), out)
    return rings


def octagon(apothem, z):
    return [polar(math.radians(22.5 + 45 * k), apothem / math.cos(math.pi / 8), z) for k in range(SIDES)]


def wall(m, rnd):
    half = WALL * math.tan(math.pi / 8) - 0.3               # el resto lo tapan los pilares
    for k in range(SIDES):
        n = polar(math.radians(45 * k), 1)
        u = UP.cross(n)
        at = lambda x, z, d: n * (WALL - d) + u * x + UP * z
        for z0, z1, cuts in ((BASE, 1.0, (-1, -0.36, 0.3, 1)), (1.0, RIM, (-1, 0.04 * (-1) ** k, 1))):
            for x0, x1 in zip(cuts, cuts[1:]):              # cada bloque: cara resaltada y junta en V
                x0, x1, g, d = x0 * half, x1 * half, 0.07, 0.1
                back = [at(x0, z0, d), at(x1, z0, d), at(x1, z1, d), at(x0, z1, d)]
                front = [at(x0 + g, z0 + g, 0), at(x1 - g, z0 + g, 0), at(x1 - g, z1 - g, 0), at(x0 + g, z1 - g, 0)]
                m.face(front, STONE[rnd.choice((0, 0, 1, 1, 2))], n)
                for a, side in enumerate((-UP, u, UP, -u)):
                    b = (a + 1) % 4
                    m.face([back[a], back[b], front[b], front[a]], JOINT, side + n)
    # borde de arriba, con vuelo y canto
    o, i = WALL + 0.14, INNER - 0.1
    prof = [(WALL - 0.1, RIM), (o, RIM), (o, RIM + 0.16), (o - 0.1, RIM + 0.26), (i + 0.08, RIM + 0.26), (i, RIM + 0.18), (i, RIM),
            (INNER, RIM), (INNER, FLOOR_Z)]
    c = math.cos(math.pi / 8)
    lathe(m, [(r / c, z) for r, z in prof], [STONE[2:] * 3, STONE, (STONE[0],) * 3, (STONE[0], STONE[0], STONE[1]), (STONE[0],) * 3,
                                             STONE, STONE[2:] * 3, STONE[1:] + STONE[2:]], SIDES, math.pi / 8)
    floor = octagon(INNER, FLOOR_Z)
    m.face(floor, FLOOR, UP)


def pillars(m):
    for k in range(SIDES):
        a = math.radians(22.5 + 45 * k)
        at = polar(a, WALL / math.cos(math.pi / 8) - 0.12)
        q = math.sqrt(2)
        prof = [(0.52 * q, BASE), (0.4 * q, 0.72), (0.4 * q, 1.98), (0.52 * q, 2.06), (0.52 * q, 2.26), (0.34 * q, 2.34), (0.0, 2.8)]
        lathe(m, prof, [STONE, STONE, STONE[1:] + STONE[2:], STONE, (STONE[0],) * 3, GOLD], 4, a + math.pi / 4, at)


def center(m, rnd):
    lathe(m, [(1.95, FLOOR_Z - 0.1), (1.6, 1.25), (1.1, 1.95), (0.8, 2.45)], [ROCK] * 3, 9, 0.2, jitter=rnd)
    lathe(m, [(0.8, 2.3), (2.72, 3.02), (2.84, 3.3), (2.66, 3.42), (2.46, 3.36), (2.36, 3.1), (0.6, 2.95)],
          [(STONE[1], STONE[2], STONE[2]), GOLD, (STONE[0],) * 3, (STONE[0],) * 3, STONE[1:] + STONE[2:], (FLOOR,) * 3],
          12, math.pi / 12)
    lathe(m, [(0.8, 2.95), (0.56, 3.5), (0.5, 4.1), (0.6, 4.4)], [STONE] * 3, 8, 0.2)
    lathe(m, [(0.6, 4.2), (1.58, 4.72), (1.66, 4.98), (1.52, 5.1), (1.4, 5.04), (1.3, 4.86)],
          [(STONE[1], STONE[2], STONE[2])] + [GOLD, (STONE[0],) * 3, (STONE[0],) * 3, STONE[1:] + STONE[2:]], 10, math.pi / 10)
    lathe(m, [(1.05, 4.86), (0.8, 5.3), (0.3, 5.6)], [ROCK] * 2, 7, 0.5, jitter=rnd)


def spout(m, a, r, z, w):
    """Canalito dorado por donde sale cada chorro."""
    n, u = polar(a, 1), UP.cross(polar(a, 1))
    at = lambda d, x, h: n * (r + d) + u * x + UP * (z + h)
    a0, b0, c0, d0 = at(-0.35, -w, 0.1), at(-0.35, w, 0.1), at(0.16, w * 1.1, 0.04), at(0.16, -w * 1.1, 0.04)
    e0, f0 = at(0.0, w, -0.28), at(0.0, -w, -0.28)
    m.face([a0, b0, c0, d0], GOLD[0], UP)
    m.face([d0, c0, e0, f0], GOLD[1], n)
    m.face([b0, c0, e0], GOLD[1], u)
    m.face([a0, d0, f0], GOLD[2], -u)


LOWER = [math.radians(90 * k) for k in range(4)]            # chorros del plato grande a la pila
UPPER = [math.radians(45 + 90 * k) for k in range(4)]       # y del chico al grande


def crystals(m, rnd):
    top = Vector((0, 0, 5.2))
    ar.crystal(m, top, (0.03, -0.02, 1), 0.64, 3.0, spin=0.3)
    for k, (lean, r, ln) in enumerate(((0.5, 0.46, 2.1), (0.62, 0.4, 1.65), (0.46, 0.46, 1.95), (0.7, 0.36, 1.5), (0.55, 0.42, 1.8))):
        g = -1.9 + k * math.tau / 5
        ar.crystal(m, top + polar(g, 0.4, -0.05), polar(g, lean, 1), r, ln, sides=5, spin=k)
    for g, r, s in ((-0.75, 2.95, 1.0), (-2.45, 3.1, 0.85), (0.8, 3.05, 0.9), (2.3, 2.95, 1.0)):      # asoman del agua
        ar.crystal(m, polar(g, r, FLOOR_Z), polar(g, 0.18, 1), 0.36 * s, 2.0 * s, sides=5, spin=g)
        ar.crystal(m, polar(g + 0.17, r + 0.12, FLOOR_Z), polar(g + 1.2, 0.45, 1), 0.25 * s, 1.5 * s, sides=5, spin=g + 1)


def nuggets(m, rnd):
    for k in range(12):
        g, r, s = k * math.tau / 12 + rnd.uniform(0.1, 0.35), rnd.uniform(2.6, 3.65), rnd.uniform(0.32, 0.46)
        c, tone = polar(g, r, FLOOR_Z), (1, 5 + k % 3)
        ring = [c + polar(g + s_ * math.tau / 5, s * rnd.uniform(0.85, 1.15), 0.1) for s_ in range(5)]
        for a in range(5):
            b = (a + 1) % 5
            m.face([ring[a], ring[b], c + UP * s * 1.1], tone, ring[a] + ring[b] - c * 2 + UP * s)


def stone(rnd):
    m = cv.Mesh()
    c = math.cos(math.pi / 8)
    lathe(m, [(5.5 / c, 0), (5.5 / c, 0.25), (5.38 / c, BASE), ((WALL - 0.12) / c, BASE)], [STEP, (STEP[0],) * 3, (STEP[0],) * 3], SIDES, math.pi / 8)
    wall(m, rnd)
    pillars(m)
    center(m, rnd)
    for a in LOWER:
        spout(m, a, 2.8, 3.36, 0.42)
    for a in UPPER:
        spout(m, a, 1.62, 5.04, 0.28)
    crystals(m, rnd)
    nuggets(m, rnd)
    return m


def stream(m, a, r0, z0, r1, z1, w0, w1):
    """Chorro curvo de sección triangular (la cresta mira hacia afuera)."""
    n, u, rows, steps = polar(a, 1), UP.cross(polar(a, 1)), [], 4
    for i in range(steps + 1):
        t = i / steps
        c = n * (r0 + (r1 - r0) * math.sin(t * math.pi / 2)) + UP * (z0 + (z1 - z0) * t ** 1.7)
        w = w0 + (w1 - w0) * t
        rows.append((c - u * w, c + n * w * 0.35 + UP * w * 0.3 * (1 - t), c + u * w))
    for p, q in zip(rows, rows[1:]):
        m.face([p[0], p[1], q[1], q[0]], (0, 0), n - u + UP * 0.3)
        m.face([p[1], p[2], q[2], q[1]], (0, 0), n + u + UP * 0.3)
        m.face([p[0], p[2], q[2], q[0]], (0, 0), -n - UP * 0.3)


def water():
    m = cv.Mesh()
    m.face(octagon(INNER - 0.02, POOL), (0, 0), UP)
    for r, z, sides in ((2.44, LOW, 12), (1.38, HIGH, 10)):
        m.face([polar(math.pi / sides + k * math.tau / sides, r, z) for k in range(sides)], (0, 0), UP)
    for a in LOWER:
        stream(m, a, 2.97, 3.38, 3.5, POOL, 0.36, 0.46)
    for a in UPPER:
        stream(m, a, 1.79, 5.06, 2.1, LOW, 0.23, 0.3)
    return m


def foam(rnd):
    m = cv.Mesh()
    for spots, r, z, size in ((LOWER, 3.5, POOL, 0.5), (UPPER, 2.08, LOW, 0.3)):
        for a in spots:
            c = polar(a, r, z + 0.02)
            puff = [c + polar(s * math.tau / 7, size * rnd.uniform(0.8, 1.1)) for s in range(7)]
            for s in range(7):
                m.face([puff[s], puff[(s + 1) % 7], c + UP * size * 0.4], (0, 0), UP + puff[s] - c)
    for a in LOWER:                                          # una onda en arco, abierta hacia la pared
        c = polar(a, 3.45, POOL + 0.02)
        for s in range(6):
            g, h = a + math.pi / 2 + s * math.pi / 6, a + math.pi / 2 + (s + 1) * math.pi / 6
            m.face([c + polar(g, 0.82), c + polar(h, 0.82), c + polar(h, 0.94), c + polar(g, 0.94)], (0, 0), UP)
    return m


def flat_material(name, color, alpha):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    b = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Alpha"].default_value = alpha
    b.inputs["Roughness"].default_value = 0.15
    return mat


def build(folder):
    maps = (cv.image("PaletaFuente", lambda c: c[0], folder, False),
            cv.image("MascaraFuente", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadFuente", lambda c: (c[2],) * 3, folder, True))
    obs = []
    for name, m, mat in (("Env_Fountain_v2", stone(random.Random(31)), cv.material("Env_Fountain_v2_Mat", *maps)),
                         ("Fuente_Agua", water(), flat_material("Fuente_Agua_Mat", (0.07, 0.42, 0.8), 0.6)),
                         ("Fuente_Espuma", foam(random.Random(5)), flat_material("Fuente_Espuma_Mat", (0.85, 0.95, 1), 0.9))):
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        bb = [[f(v.co[k] for v in me.vertices) for k in range(3)] for f in (min, max)]
        print("FUENTE", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", [round(x, 2) for x in bb[0]],
              "max", [round(x, 2) for x in bb[1]], "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs.append(ob)
    return obs


def export_kit(obs, folder, name="Fuente_Kit.fbx"):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    path = os.path.join(folder, name)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL',
                             bake_space_transform=True, axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE',
                             mesh_smooth_type='FACE', add_leaf_bones=False)
    return path


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", export_kit(_obs, _args[0]))
