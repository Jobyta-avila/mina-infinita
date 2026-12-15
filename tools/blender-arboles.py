"""Árboles rediseñados: Env_PineTree_v2, Env_OakTree_v2, Env_CrystalTree_v2 y Env_EnchantedTree_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-caverna.py):
    blender -b copia.blend -P tools/blender-arboles.py -- <carpeta de salida> [export]
Escribe PaletaArboles.png, MascaraArboles.png y RugosidadArboles.png; con "export", también los FBX.

1 unidad = 1 stud. Origen en el centro del tronco, a ras del suelo. Una malla y un material por árbol.
Ver "Diseño técnico - Rediseño de los árboles".
"""
import bmesh, bpy, importlib.util, math, os, random, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("caverna", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-caverna.py"))
cv = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cv)

cv.ROWS = [  # (color, brillo, rugosidad)
    # corteza: clara, media, oscura, corte | corteza violeta: clara, media, oscura | metal
    [((150, 104, 66), 0, 220), ((118, 80, 50), 0, 225), ((84, 56, 38), 0, 230), ((206, 164, 112), 0, 210),
     ((124, 92, 120), 0, 215), ((92, 66, 94), 0, 220), ((64, 46, 70), 0, 230), ((58, 54, 68), 0, 110)],
    # pino: borde, claro, medio, oscuro, fondo | hongo: sombrero, pie, lunar
    [((132, 196, 98), 0, 200), ((82, 158, 84), 0, 210), ((52, 126, 74), 0, 215), ((36, 98, 64), 0, 225),
     ((24, 68, 52), 0, 235), ((232, 92, 150), 60, 120), ((244, 226, 206), 0, 180), ((255, 214, 236), 90, 120)],
    # roble: cima, claro, medio, oscuro, fondo | manzana, manzana clara | luz cálida
    [((184, 218, 92), 0, 200), ((128, 188, 74), 0, 210), ((86, 154, 66), 0, 215), ((56, 120, 60), 0, 225),
     ((38, 86, 52), 0, 235), ((214, 52, 48), 0, 90), ((246, 112, 84), 0, 80), ((255, 206, 110), 230, 80)],
    # cristal: punta, claro, base, sombra | copa encantada: cima, clara, media | violeta
    [((246, 208, 255), 200, 40), ((206, 136, 255), 110, 50), ((158, 84, 236), 60, 60), ((108, 50, 186), 25, 70),
     ((118, 232, 178), 0, 200), ((54, 186, 146), 0, 210), ((34, 138, 124), 0, 220), ((98, 62, 170), 15, 225)],
]
BARK, VIOLET = (0, 1, 2), (4, 5, 6)
PINE, OAK, TEAL = [(1, k) for k in range(5)], [(2, k) for k in range(5)], [(3, 4), (3, 5), (3, 6), (3, 7), (3, 7)]
SUN = Vector((0.45, -0.5, 0.75)).normalized()
UP = Vector((0, 0, 1))


def polar(a, r, z=0.0):
    return Vector((math.cos(a) * r, math.sin(a) * r, z))


def spline(points, steps):
    p = [Vector(x) for x in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        for s in range(steps):
            t = s / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[-2]]


def tube(m, points, radii, tones, steps=2, sides=6, star=0.0, ground=False):
    """Tronco, rama o raíz. `star` abre la base en contrafuertes."""
    path = spline(points, steps)
    n = len(path) - 1
    u, rings = None, []
    for i, p in enumerate(path):
        t = (path[min(i + 1, n)] - path[max(i - 1, 0)]).normalized()
        u = (t.cross(UP) if abs(t.z) < 0.9 else t.cross(Vector((1, 0, 0)))) if u is None else u - t * u.dot(t)
        u.normalize()
        v = t.cross(u)
        f = i / n * (len(radii) - 1)
        k = min(int(f), len(radii) - 2)
        r = radii[k] + (radii[k + 1] - radii[k]) * (f - k)
        open_ = star * max(0.0, 1 - i / n * 3.2) ** 2
        ring = []
        for s in range(sides):
            g = s * math.tau / sides
            q = p + (u * math.cos(g) + v * math.sin(g)) * r * (1 + (open_ if s % 2 else open_ * 0.15))
            if ground and (i == 0 or q.z < 0.0):
                q.z = 0.0
            ring.append(q)
        rings.append(ring)
    for i in range(n):
        for s in range(sides):
            j = (s + 1) % sides
            pts = [rings[i][s], rings[i][j], rings[i + 1][j], rings[i + 1][s]]
            out = sum(pts, Vector()) / 4 - (path[i] + path[i + 1]) / 2
            t = out.normalized().dot(SUN)
            tone = (0, tones[0 if t > 0.35 else 1 if t > -0.35 else 2])
            m.face([pts[0], pts[1], pts[2]], tone, out)
            m.face([pts[0], pts[2], pts[3]], tone, out)
    m.face(rings[-1], (0, tones[0]), path[-1] - path[-2])
    return path


def crown(m, rnd, puffs, tones, rough=0.09, subdiv=2):
    """Copa de nubes facetadas: (centro, radio, aplastado). Se quitan las caras que quedan dentro de otra nube."""
    inside = lambda p, skip: any(k != skip and ((p.x - c.x) ** 2 + (p.y - c.y) ** 2 + ((p.z - c.z) / q) ** 2) < (r * 0.78) ** 2
                                 for k, (c, r, q) in enumerate(puffs))
    for k, (c, r, q) in enumerate(puffs):
        tmp = bmesh.new()
        bmesh.ops.create_icosphere(tmp, subdivisions=subdiv, radius=r)
        for v in tmp.verts:
            v.co *= 1 + rnd.uniform(-rough, rough)
            v.co.z *= q * (0.75 if v.co.z < 0 else 1)
            v.co += c
        tmp.normal_update()
        for f in tmp.faces:
            pts = [v.co.copy() for v in f.verts]
            if all(inside(p, k) for p in pts):
                continue
            t = f.normal.dot(SUN) + rnd.uniform(-0.1, 0.1)
            z = f.normal.z
            tone = 4 if z < -0.75 else 3 if z < -0.3 else 0 if t > 0.86 else 1 if t > 0.45 else 2
            m.face(pts, tones[tone], f.normal)
        tmp.free()


def crystal(m, foot, d, r, length, sides=6, spin=0.0):
    d = Vector(d).normalized()
    e1 = (d.cross(UP) if abs(d.z) < 0.95 else d.cross(Vector((1, 0, 0)))).normalized()
    e2 = d.cross(e1)
    ring = lambda h, k: [foot + d * h + (e1 * math.cos(spin + s * math.tau / sides) + e2 * math.sin(spin + s * math.tau / sides)) * k
                         for s in range(sides)]
    a, b, c = ring(0, r * 0.6), ring(length * 0.42, r), ring(length * 0.7, r * 0.86)
    end = foot + d * length
    m.face(a, (3, 3), -d)
    for s in range(sides):
        j = (s + 1) % sides
        out = (b[s] + b[j]) / 2 - (foot + d * length * 0.42)
        t = out.normalized().dot(SUN)
        m.face([a[s], a[j], b[j], b[s]], (3, 3), out)
        m.face([b[s], b[j], c[j], c[s]], (3, 1 if t > 0.3 else 2 if t > -0.4 else 3), out)
        m.face([c[s], c[j], end], (3, 0 if t > -0.1 else 1), out + d * r)


def fan(m, rnd, foot, d, r, length, around=4, spread=0.55):
    """Racimo: un cristal grande y varios alrededor, abiertos."""
    d = Vector(d).normalized()
    crystal(m, foot - d * 0.1, d, r, length, spin=rnd.uniform(0, 1))
    e1 = d.cross(Vector((0.3, 1, 0.2))).normalized()
    e2 = d.cross(e1)
    g0 = rnd.uniform(0, math.tau)
    for k in range(around):
        g = g0 + k * math.tau / around + rnd.uniform(-0.2, 0.2)
        side = e1 * math.cos(g) + e2 * math.sin(g)
        crystal(m, foot + side * r * 0.55 - d * 0.15, d + side * rnd.uniform(spread * 0.8, spread * 1.2), r * rnd.uniform(0.5, 0.66),
                length * rnd.uniform(0.5, 0.68), sides=5, spin=rnd.uniform(0, 1))


def ball(m, c, r, light, dark, round_=False):
    """Gota de luz (bipirámide de 6 lados) o manzana (`round_`: dos anillos, más redonda, con cabito)."""
    if not round_:
        ring = [c + polar(k * math.tau / 6, r) for k in range(6)]
        for k in range(6):
            j = (k + 1) % 6
            out = ring[k] + ring[j] - c * 2
            m.face([ring[k], ring[j], c + UP * r], light, out + UP)
            m.face([ring[k], ring[j], c - UP * r * 1.1], dark, out - UP)
        return
    hi, lo = [c + polar(k * math.tau / 6, r, r * 0.4) for k in range(6)], [c + polar(k * math.tau / 6, r * 0.85, -r * 0.45) for k in range(6)]
    for k in range(6):
        j = (k + 1) % 6
        out = hi[k] + hi[j] - c * 2
        m.face([hi[k], hi[j], lo[j], lo[k]], light if out.normalized().dot(SUN) > 0.4 else dark, Vector((out.x, out.y, 0)))
        m.face([hi[k], hi[j], c + UP * r * 0.8], light, UP)
        m.face([lo[k], lo[j], c - UP * r * 0.85], dark, -UP)


def mushroom(m, p, r, h, lean):
    top = p + Vector((lean[0], lean[1], h))
    foot = [p + polar(k * math.tau / 5, r * 0.4) for k in range(5)]
    neck = [top + polar(k * math.tau / 5, r * 0.28) for k in range(5)]
    for k in range(5):
        j = (k + 1) % 5
        m.face([foot[k], foot[j], neck[j], neck[k]], (1, 6), foot[k] + foot[j] - p * 2)
    rim = [top + polar(k * math.tau / 7, r, -0.04) for k in range(7)]
    mid = [top + polar(k * math.tau / 7, r * 0.62, r * 0.5) for k in range(7)]
    for k in range(7):
        j = (k + 1) % 7
        m.face([rim[k], rim[j], mid[j], mid[k]], (1, 5), rim[k] + rim[j] - top * 2 + UP * r)
        m.face([mid[k], mid[j], top + UP * r * 0.7], (1, 7), UP)
        m.face([rim[k], rim[j], top], (1, 6), -UP)


def lantern(m, p):
    """Farolillo colgado de `p`."""
    def prism(z0, r0, z1, r1, tone, sides=6):
        a, b = ([p + polar(k * math.tau / sides, r, z) for k in range(sides)] for z, r in ((z0, r0), (z1, r1)))
        for k in range(sides):
            j = (k + 1) % sides
            m.face([a[k], a[j], b[j], b[k]], tone, (a[k] + a[j] + b[k] + b[j]) / 4 - p - UP * (z0 + z1) / 2)
        m.face(a, tone, -UP)
        m.face(b, tone, UP)
    prism(-0.5, 0.05, 0.1, 0.05, (0, 7), 4)
    prism(-0.68, 0.34, -0.46, 0.12, (0, 7))
    prism(-1.16, 0.2, -0.68, 0.26, (2, 7))
    prism(-1.28, 0.16, -1.16, 0.28, (0, 7))


def roots(m, rnd, tones, count, r, reach, start):
    for k in range(count):
        a = start + k * math.tau / count + rnd.uniform(-0.25, 0.25)
        ln = reach * rnd.uniform(0.85, 1.15)
        tube(m, [polar(a, r * 0.3, r * 1.1), polar(a, r * 1.1, r * 0.5), polar(a + 0.12, ln, 0.02)], (r * 0.5, r * 0.36, 0.06),
             tones, steps=1, sides=5, ground=True)


def pine(m, rnd):
    tube(m, [(0, 0, 0), (0.05, 0, 1.6), (0, 0.04, 3.4)], (0.72, 0.56, 0.46), BARK, sides=8, star=0.75, ground=True)
    tiers = [(1.75, 3.55, 3.3, 10), (3.95, 2.95, 3.0, 9), (6.05, 2.25, 2.7, 8), (8.0, 1.5, 3.5, 7)]
    for i, (z, r, h, count) in enumerate(tiers):
        spin, lean = rnd.uniform(0, 1), polar(rnd.uniform(0, math.tau), 0.12)
        apex = Vector((0, 0, z + h)) + (lean if i < 3 else Vector())
        core = Vector((0, 0, z + 0.75))
        tips, dips, ups, downs = [], [], [], []
        for k in range(count):
            a = spin + k * math.tau / count
            rr = r * rnd.uniform(0.92, 1.06)
            tips.append(polar(a, rr, z - rnd.uniform(0.05, 0.3)))
            dips.append(polar(a + math.pi / count, r * 0.74, z + 0.42))
            ups.append(polar(a, rr * 0.62, z + h * 0.34))
            downs.append(polar(a + math.pi / count, r * 0.5, z + h * 0.42))
        for k in range(count):
            j = (k + 1) % count
            a = spin + (k + 0.5) * math.tau / count
            out = polar(a, 1, 0.8)
            lit = out.normalized().dot(SUN)
            edge, body = (PINE[0], PINE[1]) if lit > 0.25 else (PINE[1], PINE[2])
            m.face([tips[k], dips[k], ups[k]], edge, polar(a - 0.2, 1, 0.8))         # punta de la rama
            m.face([dips[k], tips[j], ups[j]], edge, polar(a + 0.2, 1, 0.8))
            m.face([dips[k], ups[j], downs[k]], body, out)
            m.face([dips[k], downs[k], ups[k]], body, out)
            m.face([ups[k], downs[k], apex], PINE[2] if lit > 0.25 else PINE[3], out)
            m.face([downs[k], ups[j], apex], PINE[2] if lit > -0.1 else PINE[3], out)
            m.face([tips[k], dips[k], core], PINE[4], -UP)                           # por debajo
            m.face([dips[k], tips[j], core], PINE[4], -UP)


def oak(m, rnd):
    tube(m, [(0, 0, 0), (0.12, 0, 1.4), (-0.12, 0.05, 2.9), (0.05, 0, 4.6)], (0.95, 0.66, 0.56, 0.5), BARK, sides=8, star=0.6, ground=True)
    for points in ([(0, 0, 2.5), (1.1, -0.3, 3.5), (2.0, -0.5, 4.6)], [(-0.1, 0, 2.8), (-1.2, 0.2, 3.6), (-2.1, 0.3, 4.6)],
                   [(0, 0.1, 3.0), (0.2, 1.0, 3.9), (0.3, 1.6, 4.8)]):
        tube(m, points, (0.36, 0.28, 0.2), BARK, sides=5)
    puffs = [((0, 0, 6.4), 2.5, 0.88), ((2.3, -0.5, 5.4), 1.75, 0.82), ((-2.4, 0.2, 5.5), 1.8, 0.82), ((0.3, 1.8, 5.5), 1.75, 0.82),
             ((-0.5, -1.8, 5.6), 1.7, 0.82), ((1.2, 0.8, 7.3), 1.45, 0.82), ((-1.1, -0.4, 7.5), 1.4, 0.82)]
    crown(m, rnd, [(Vector(c), r, q) for c, r, q in puffs], OAK)
    for c in ((2.6, -2.05, 5.2), (-1.2, -3.35, 5.1), (0.6, -3.1, 6.1), (-3.5, -1.2, 5.2), (3.7, 0.6, 5.0), (-2.6, 1.9, 5.3), (1.2, 3.3, 5.2)):
        ball(m, Vector(c), 0.33, (2, 6), (2, 5), round_=True)


def crystals(m, rnd):
    tube(m, [(0, 0, 0), (0.3, 0.05, 1.1), (-0.1, 0.1, 2.3), (0.15, 0, 3.6)], (0.8, 0.52, 0.42, 0.34), VIOLET, steps=3, sides=8, star=0.7, ground=True)
    fan(m, rnd, Vector((0.15, 0, 3.5)), (0.05, 0, 1), 0.62, 3.5, around=5)
    for a, z, reach, rise in ((0.3, 2.3, 1.9, 1.3), (1.75, 2.8, 1.6, 1.5), (3.2, 2.0, 2.0, 1.5), (4.8, 2.6, 1.7, 1.2)):
        tip = polar(a, reach, z + rise)
        path = tube(m, [(0, 0, z), polar(a, reach * 0.6, z + rise * 0.35), tip], (0.28, 0.22, 0.17), VIOLET, sides=5)
        fan(m, rnd, tip, polar(a, 0.55, 1), 0.4, rnd.uniform(1.9, 2.3), around=3)
    for a, r, h in ((0.9, 1.35, 1.1), (1.35, 1.6, 0.7), (4.0, 1.4, 0.95)):                # al pie
        crystal(m, polar(a, r, -0.0), polar(a, 0.35, 1), 0.24, h, sides=5)


def enchanted(m, rnd):
    tube(m, [(0, 0, 0), (0.3, 0.1, 1.6), (0.65, 0.05, 3.2), (0.3, -0.15, 5.0), (-0.3, 0, 7.2), (-0.25, 0.1, 9.9)],
         (1.05, 0.8, 0.66, 0.56, 0.44, 0.32), VIOLET, sides=7, star=0.7, ground=True)
    roots(m, rnd, VIOLET, 4, 0.8, 2.5, 0.4)
    branches = [([(0.5, 0, 3.2), (-1.6, 0.2, 3.9), (-3.6, 0.3, 5.0)], 0.4), ([(0.5, 0, 3.8), (2.2, -0.4, 4.4), (3.8, -0.4, 5.4)], 0.38),
                ([(0.1, 0, 5.4), (1.4, 0.8, 6.4), (2.7, 1.4, 7.6)], 0.32), ([(-0.1, 0, 5.8), (-1.5, -0.9, 6.9), (-2.7, -1.4, 8.0)], 0.32)]
    for points, r in branches:
        tube(m, points, (r, r * 0.75, r * 0.45), VIOLET, sides=5)
    for puffs in ([((-3.9, 0.2, 5.6), 1.75, 0.62), ((-2.7, 1.0, 5.9), 1.25, 0.62), ((-4.7, -0.6, 5.4), 1.05, 0.62)],
                  [((4.0, -0.4, 5.9), 1.65, 0.62), ((3.0, -1.3, 5.7), 1.15, 0.62), ((4.8, 0.4, 5.6), 1.0, 0.62)],
                  [((2.8, 1.4, 8.1), 1.75, 0.62), ((1.8, 2.1, 7.8), 1.15, 0.62)],
                  [((-2.8, -1.4, 8.5), 1.7, 0.62), ((-1.9, -2.1, 8.2), 1.15, 0.62)],
                  [((-0.2, 0.1, 10.2), 2.3, 0.66), ((1.2, -0.8, 9.8), 1.4, 0.62), ((-1.5, 0.9, 9.8), 1.4, 0.62)]):
        crown(m, rnd, [(Vector(c), r, q) for c, r, q in puffs], TEAL)
    for x, y, z in ((-4.6, -0.9, 3.9), (4.6, -1.0, 4.2), (-2.7, -1.9, 6.7), (3.0, 1.0, 6.4), (1.2, -1.1, 8.3)):     # gotas de luz
        top = Vector((x, y, z))
        ball(m, top, 0.2, (3, 0), (3, 1))
        tube(m, [top + UP * 0.15, top + UP * 1.5], (0.035, 0.035), VIOLET, steps=1, sides=3)
    lantern(m, Vector((-2.2, 0.22, 3.95)))
    lantern(m, Vector((2.7, -0.4, 4.4)))
    for a, r, s in ((4.2, 1.5, 0.5), (4.65, 1.75, 0.34), (5.6, 1.6, 0.4)):
        mushroom(m, polar(a, r), s, s * 1.5, polar(a, 0.1))
    fan(m, rnd, polar(2.6, 1.5), polar(2.6, 0.3, 1), 0.3, 1.5, around=3)


TREES = (("Env_PineTree_v2", pine, 11), ("Env_OakTree_v2", oak, 12), ("Env_CrystalTree_v2", crystals, 13),
         ("Env_EnchantedTree_v2", enchanted, 14))

if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    maps = (cv.image("PaletaArboles", lambda c: c[0], _args[0], False),
            cv.image("MascaraArboles", lambda c: (c[1],) * 3, _args[0], True),
            cv.image("RugosidadArboles", lambda c: (c[2],) * 3, _args[0], True))
    for i, (name, grow, seed) in enumerate(TREES):
        m = cv.Mesh()
        grow(m, random.Random(seed))
        for v in m.bm.verts:  # nada por debajo del suelo
            v.co.z = max(v.co.z, 0.0)
        me = m.finish(name)
        me.materials.append(cv.material(name + "_Mat", *maps))
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        ob.location = (i * 14, -120, 0)
        bb = [[f(v.co[k] for v in me.vertices) for k in range(3)] for f in (min, max)]
        small = sum(p.area < 1e-5 for p in me.polygons)
        print("ARBOL", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", [round(x, 2) for x in bb[0]],
              "max", [round(x, 2) for x in bb[1]], "area0", small)
        if "export" in _args:
            print("FBX", cv.export(ob, _args[0]))
