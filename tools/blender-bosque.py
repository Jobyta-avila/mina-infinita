"""Bosque encantado del altar de prestigio: Bos_Claro, Bos_Hongos_A/B y Bos_Helecho_A/B.

Correr sobre una COPIA de modelos.blend:
    blender -b copia.blend -P tools/blender-bosque.py -- <carpeta de salida> [export]
Escribe Vista_Bosque_kit.png; con "export", también Bosque_Kit.fbx (sin texturas propias: en Roblox el claro usa las
imágenes de la fuente, como los caminos, y lo demás las de los árboles).

Bos_Claro va como los caminos: puntos (x, z) del lugar, Blender y = -z, alturas reales, origen en el origen del mundo.
Lo demás tiene el origen en el centro del pie. Ver "Diseño técnico - Bosque encantado".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Vector


def _load(name):
    s = importlib.util.spec_from_file_location(name, os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-%s.py" % name))
    v = importlib.util.module_from_spec(s)
    s.loader.exec_module(v)
    return v


cam, arb = _load("caminos"), _load("arboles")
TREE_ROWS = arb.cv.ROWS
V2, UP, polar = cam.V2, arb.UP, arb.polar
ALTAR, R_IN, R_OUT, CURB = V2(29.725, 44.88), 2.6, 8.6, 0.55
BED = cam.BED - 0.015


def clearing(m, rnd):
    """Anillo de losas alrededor del altar, abierto donde entra el camino."""
    _, width, pts, pad = cam.PATHS["altar"]
    tr, half, end = cam.Track(pts), width / 2, V2(*pts[-1])

    def around_path(poly):
        """Partes del polígono que no pisan el camino ni su final redondo."""
        mid = sum(poly, V2(0, 0)) / len(poly)
        a, b = min(zip(tr.p, tr.p[1:]), key=lambda s: (mid - s[0].lerp(s[1], min(max((mid - s[0]).dot(s[1] - s[0]) / (s[1] - s[0]).length_squared, 0), 1))).length)
        d = (b - a).normalized()
        n = V2(-d.y, d.x)
        sides = [cam.clip(poly, n, n.dot(a) + half), cam.clip(poly, -n, -n.dot(a) + half)]
        front = cam.clip(cam.clip(poly, n, n.dot(a) - half), -n, -n.dot(a) - half)
        out = [p for p in sides if len(p) > 2]
        if len(front) > 2:
            c = sum(front, V2(0, 0)) / len(front) - end
            if c.length > 1e-3 and d.dot(c) > 0:
                out.append(cam.clip(front, c.normalized(), c.normalized().dot(end) + pad - 0.05))
        return [p for p in out if len(p) > 2]
    cam.flat(m, [cam.ring_point(ALTAR, R_OUT - 0.1, k * math.tau / 32) for k in range(32)], BED)
    for r0, r1, count in ((R_IN, 4.35, 9), (4.35, 6.2, 15), (6.2, R_OUT - CURB, 20)):
        step, spin = math.tau / count, rnd.uniform(0, 1)
        g = [spin + (k + rnd.uniform(-0.16, 0.16)) * step for k in range(count)]
        for k in range(count):
            a, b = g[k], g[(k + 1) % count] + (math.tau if k == count - 1 else 0)
            top, tone = cam.SLAB + rnd.uniform(-0.015, 0.015), cam.tone(rnd)
            for p in around_path([cam.ring_point(ALTAR, r0, a), cam.ring_point(ALTAR, r1, a), cam.ring_point(ALTAR, r1, b), cam.ring_point(ALTAR, r0, b)]):
                cam.slab(m, p, BED, top, tone)
    for k in range(30):
        a, b = k * math.tau / 30, (k + 1) * math.tau / 30
        for p in around_path([cam.ring_point(ALTAR, R_OUT - CURB, a), cam.ring_point(ALTAR, R_OUT, a), cam.ring_point(ALTAR, R_OUT, b), cam.ring_point(ALTAR, R_OUT - CURB, b)]):
            cam.slab(m, p, BED - 0.1, cam.CURB, cam.DARK, cam.DARKER, gap=0.03, bevel=0.09)


CAPS = {"rosa": ((1, 5), (1, 5), (1, 7)), "lila": ((3, 2), (3, 1), (3, 0)), "menta": ((3, 6), (3, 5), (3, 4))}


def toadstool(m, rnd, p, r, h, cap):
    """Hongo de cuento: pie curvo, sombrero en tres anillos y lunares que brillan."""
    low, mid, top = CAPS[cap]
    lean = polar(rnd.uniform(0, math.tau), h * rnd.uniform(0.04, 0.14))
    head = p + lean + UP * h
    rings = [[c + polar(k * math.tau / 6, q) for k in range(6)] for c, q in ((p, r * 0.36), (p + lean * 0.3 + UP * h * 0.45, r * 0.22), (head, r * 0.27))]
    for a, b in zip(rings, rings[1:]):
        for k in range(6):
            j = (k + 1) % 6
            m.face([a[k], a[j], b[j], b[k]], (1, 6), a[k] + a[j] - p * 2 - UP * (a[k].z + a[j].z - p.z * 2))
    n, spin = 9, rnd.uniform(0, 1)
    ring = lambda q, z, o=0: [head + polar(spin + (k + o) * math.tau / n, r * q, r * z) for k in range(n)]
    under, rim, mid_, hi = ring(0.9, -0.1), ring(1.0, 0.06), ring(0.78, 0.46), ring(0.4, 0.72)
    for k in range(n):
        j = (k + 1) % n
        out = polar(spin + (k + 0.5) * math.tau / n, 1)
        m.face([under[k], under[j], head + UP * r * 0.06], (3, 7), -UP)
        m.face([under[k], under[j], rim[j], rim[k]], low, out - UP * 0.4)
        m.face([rim[k], rim[j], mid_[j], mid_[k]], low, out + UP * 0.5)
        m.face([mid_[k], mid_[j], hi[j], hi[k]], mid, out * 0.6 + UP)
        m.face([hi[k], hi[j], head + UP * r * 0.82], mid, UP)
    for k in range(0, n, 2):                                                      # lunares
        a = spin + (k + 0.5) * math.tau / n
        q, z = (0.86, 0.27) if k % 4 else (0.58, 0.62)
        c, nrm = head + polar(a, r * q * 0.97, r * z), (polar(a, 1) + UP * (0.55 if k % 4 else 1.5)).normalized()
        u = UP.cross(polar(a, 1))
        v, s = nrm.cross(u), r * rnd.uniform(0.12, 0.17)
        c += nrm * 0.03 * r
        m.face([c + (u * math.cos(g * math.tau / 5) + v * math.sin(g * math.tau / 5)) * s for g in range(5)], top, nrm)


def patch(caps):
    def make(m, rnd):
        for x, y, r, h, cap in caps:
            toadstool(m, rnd, Vector((x, y, 0)), r, h, cap)
    return make


def fern(blades, length, light):
    """Helecho: hojas arqueadas con lomo, visibles por los dos lados."""
    def make(m, rnd):
        for k in range(blades + blades // 2):                                     # corona de afuera y, adentro, hojas más paradas
            inner = k >= blades
            a = (k + 0.5 * inner) * math.tau / (blades // 2 if inner else blades) + rnd.uniform(-0.15, 0.15)
            ln, rise = length * rnd.uniform(0.85, 1.1) * (0.6 if inner else 1), rnd.uniform(0.85, 1.05) * (2.1 if inner else 0.9)
            d, side = polar(a, 1), UP.cross(polar(a, 1))
            spine = [d * ln * x + UP * ln * rise * z for x, z in ((0.05, 0.0), (0.26, 0.5), (0.62, 0.8), (1.0, 0.72))]
            wide = [0.06 * length, 0.17 * length, 0.14 * length]
            for i in range(3):
                p, q, w = spine[i], spine[i + 1], wide[i]
                w2 = wide[i + 1] if i < 2 else 0
                tone = ((3, 7), light[1], light[0])[i]
                for s in (1, -1):
                    e, f = p + side * w * s - UP * w * 0.45, q + side * w2 * s - UP * w2 * 0.45
                    quad = [p, e, f, q] if w2 else [p, e, q]
                    up = (q - p).cross(side * s) * s
                    up = up if up.z > 0 else -up
                    m.face(quad, tone, up + side * s * 0.3)
                    m.face([v - up.normalized() * 0.02 for v in quad], (3, 7), -up)
    return make


MODELS = {
    "Bos_Hongos_A": patch([(0, 0, 1.15, 2.5, "rosa"), (1.35, 0.5, 0.72, 1.45, "lila"), (-1.1, 0.75, 0.6, 1.1, "menta"), (0.35, -1.2, 0.42, 0.75, "rosa")]),
    "Bos_Hongos_B": patch([(0, 0, 0.95, 1.7, "menta"), (1.15, -0.45, 0.6, 1.15, "rosa"), (-0.8, -0.75, 0.46, 0.8, "lila")]),
    "Bos_Helecho_A": fern(8, 1.5, ((3, 4), (3, 5))),
    "Bos_Helecho_B": fern(7, 1.25, ((3, 1), (3, 2))),
}


def build(folder):
    arb.cv.ROWS = TREE_ROWS
    maps = (arb.cv.image("PaletaArboles", lambda c: c[0], bpy.app.tempdir, False), arb.cv.image("MascaraArboles", lambda c: (c[1],) * 3, bpy.app.tempdir, True),
            arb.cv.image("RugosidadArboles", lambda c: (c[2],) * 3, bpy.app.tempdir, True))
    leaf, stone, obs = arb.cv.material("Bosque_Mat", *maps), bpy.data.materials.new("Claro_Mat"), []
    for i, (name, make) in enumerate([("Bos_Claro", clearing)] + list(MODELS.items())):
        m = (cam if name == "Bos_Claro" else arb).cv.Mesh()
        make(m, random.Random(20 + i))
        me = m.finish(name)
        me.materials.append(stone if name == "Bos_Claro" else leaf)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        print("BOSQUE", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", bb[0], "max", bb[1], "area0", sum(p.area < 1e-5 for p in me.polygons),
              "boca abajo", sum(p.normal.z < -0.01 for p in me.polygons) if name == "Bos_Claro" else "-")
        obs.append(ob)
    return obs


def picture(obs, folder):
    sc = bpy.context.scene
    for o in bpy.data.objects:
        o.hide_render = o not in obs[1:]
    for k, o in enumerate(obs[1:]):
        o.location = (k * 4.6, 0, 0)
    bpy.ops.mesh.primitive_plane_add(size=80, location=(7, 0, 0))
    g = bpy.data.materials.new("g")
    g.use_nodes = True
    next(n for n in g.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.1, 0.26, 0.09, 1)
    bpy.context.object.data.materials.append(g)
    sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.4, (0.8, 0.2, 0.6)
    eye = bpy.data.objects.new("ojo", bpy.data.cameras.new("ojo"))
    for o in (sun, eye):
        sc.collection.objects.link(o)
    eye.location = (7, -14, 6)
    eye.rotation_euler = (Vector((7, 0, 1)) - eye.location).to_track_quat("-Z", "Y").to_euler()
    eye.data.lens, sc.camera = 32, eye
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1500, 600, 100
    sc.render.filepath = os.path.join(folder, "Vista_Bosque_kit.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", cam.fu.export_kit(_obs, _args[0], "Bosque_Kit.fbx"))
    else:
        picture(_obs, _args[0])
