"""Decoración de la meta del Pozo 1 como estación de la mina abandonada: Mina_Postes, Mina_Arco, Mina_Aro, Mina_Pedestal, Mina_Borde, Mina_Carga.

Correr sobre una COPIA de modelos.blend (usa blender-via.py y su misma paleta):
    blender -b copia.blend -P tools/blender-meta-mina.py -- <carpeta de salida> [export]
Coordenadas de la meta: X, Z y altura desde el centro de su cara de arriba; se llega por -Z, el portal está en Z = 7, el
cofre en X = -10.3 (sobre el pedestal, a 0.8) y la puerta de reinicio en el borde +X. Nada de esto choca.
Los postes quedan bajo los marcos 7 y 8 de la vía, que son los que sostienen el techo.
"""
import bpy, importlib.util, json, math, os, random, sys
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__))
_s = importlib.util.spec_from_file_location("via", os.path.join(HERE, "blender-via.py"))
v = importlib.util.module_from_spec(_s)
_s.loader.exec_module(v)
es, bar, UP, V2 = v.es, v.bar, v.UP, v.V2
FX, FH, FZ = v.FINISH
L = lambda x, h, z: v.P(FX + x, FZ + z, FH + v.LIFT + h)
XV, ZV = Vector((-1, 0, 0)), Vector((0, 1, 0))          # +X y +Z del juego
F7, F8 = v.FRAMES[6] - FZ, v.FRAMES[7] - FZ


def band(m, x, h, z, w, t=0.36):
    bar(m, L(x, h - t / 2, z), L(x, h + t / 2, z), w, w, v.IRON, up=ZV)


def foot(m, rnd, x, z, s=2.0):
    """Zapata de piedra en dos escalones."""
    for a, h0, h1, tn in ((s, 0, 0.6, v.MAUVE), (s * 0.78, 0.6, 1.1, v.SLAB)):
        bar(m, L(x, h0, z), L(x, h1, z), a, a, tn, up=ZV)


def post(m, rnd, x, z, top, w=1.1, old=False):
    foot(m, rnd, x, z, w + 0.9)
    bar(m, L(x, 1.0, z), L(x, top, z), w, w, v.OLD if old else v.WOOD, up=ZV)
    for h in (1.5, top - 0.5):
        band(m, x, h, z, w + 0.16)


def pick(m, c, d, s=1.0):
    """Pico de minero: mango a lo largo de d y cabeza curva de hierro."""
    d = d.normalized()
    n = d.cross(ZV).normalized()
    a, b = c - d * 1.9 * s, c + d * 1.7 * s
    bar(m, a, b, 0.3 * s, 0.3 * s, v.WOOD, up=ZV)
    bar(m, b - d * 0.28 * s, b + d * 0.28 * s, 0.5 * s, 0.5 * s, v.RUST, up=ZV)
    for k in (-1, 1):
        p, q = b + n * k * 0.95 * s - d * 0.12 * s, b + n * k * 1.75 * s - d * 0.55 * s
        bar(m, b, p, 0.34 * s, 0.4 * s, v.IRON, False, up=ZV)
        es.rod(m, p, q, 0.21 * s, 0.03 * s, v.RAIL, 4, cap=(True, True))


def posts(m, rnd):
    for x in (-10.8, 10.8):
        for z in (F7, F8):
            top = -2.3 - FH - v.LIFT
            post(m, rnd, x, z, top, 1.15, old=x * z > 0)
            k = -1 if x > 0 else 1
            bar(m, L(x, top - 4.2, z), L(x + k * 3.6, top - 0.1, z), 0.65, 0.65, v.OLD)
            if z == F7:                                                            # farol colgado de una ménsula, hacia quien llega
                bar(m, L(x, 8.3, z), L(x, 8.3, z - 2.5), 0.45, 0.45, v.WOOD)
                bar(m, L(x, 6.6, z - 0.4), L(x, 8.2, z - 1.9), 0.32, 0.32, v.OLD)
                v.lantern(m, L(x, 6.1, z - 2.1), 2.1)


def arch(m, rnd):
    """Portada de la estación, detrás del portal."""
    z = 11.15
    for x in (-5.9, 5.9):
        post(m, rnd, x, z, 10.0, 1.05, old=x > 0)
        bar(m, L(x * 0.97, 6.7, z), L(x * 0.5, 9.8, z), 0.6, 0.6, v.OLD)
    bar(m, L(-7.6, 10.35, z), L(7.6, 10.2, z), 1.1, 1.2, v.WOOD)
    bar(m, L(-6.6, 11.2, z), L(6.9, 11.25, z), 0.8, 0.55, v.OLD)
    for x in (-5.9, 5.9):
        bar(m, L(x - 0.25, 10.28, z), L(x + 0.25, 10.28, z), 1.28, 1.36, v.IRON)
    front = L(0, 10.3, z - 0.8)
    bar(m, front - XV * 1.75, front + XV * 1.75, 0.35, 2.3, v.WOODS[2])                 # tablero con los dos picos cruzados
    for k in (-1, 1):
        pick(m, front - ZV * (0.35 + 0.16 * k) + UP * 0.05, XV * k + UP * 1.05, 0.72)
    for x in (-3.5, 3.5):
        v.lantern(m, L(x, 7.6, z - 0.1), 2.2)


def ring(m, rnd):
    """Aro de piedra alrededor del portal (8 de diámetro)."""
    n, r0, r1, h = 14, 4.08, 4.93, 0.46
    for k in range(n):
        a, b = (k + 0.035) * math.tau / n, (k + 0.965) * math.tau / n
        pts = [V2(math.cos(t) * r, math.sin(t) * r) for t, r in ((a, r0), (b, r0), (b, r1), (a, r1))]
        v.prism(m, [V2(FX + p.x, FZ + 7 + p.y) for p in pts], FH + v.LIFT + h + rnd.uniform(-0.05, 0.05), h, v.SLAB[k % 3], v.MAUVE[2])
        if k % 2 == 0:
            t = (a + b) / 2
            s = 0.3
            es.boulder(m, rnd, L(math.cos(t) * 4.5, h + 0.06, 7 + math.sin(t) * 4.5), (s, s, s * 0.8), v.COPPER, 9, 0.14)


def pedestal(m, rnd):
    """Tarima del cofre: piedra, tablas encima y cantos de hierro. Arriba queda justo a 0.8."""
    c = V2(FX - 9.25, FZ)
    v.prism(m, v.square(c, 2.72), FH + 0.42, 0.42, v.MAUVE[0], v.MAUVE[2])
    top, k, z = FH + 0.8, 0, -2.45
    while z < 2.4:
        w = 0.98
        poly = [V2(c.x - 2.45, c.y + z + 0.03), V2(c.x + 2.45, c.y + z + 0.03), V2(c.x + 2.45, c.y + z + w - 0.03), V2(c.x - 2.45, c.y + z + w - 0.03)]
        v.prism(m, poly, top, 0.4, (v.WOOD, v.OLD)[k % 2][0], v.WOOD[2])
        z, k = z + w, k + 1
    for x in (-1, 1):
        for q in (-1, 1):
            bar(m, v.P(c.x + x * 2.3 - 0.34, c.y + q * 2.3, top - 0.16), v.P(c.x + x * 2.3 + 0.34, c.y + q * 2.3, top - 0.16), 0.68, 0.42, v.GOLD)


def border(m, rnd):
    """Vigas bajas al borde y barandas rotas atrás y a los lados. Por donde se llega queda abierto."""
    def curb(x0, z0, x1, z1, old):
        bar(m, L(x0, 0.26, z0), L(x1, 0.26, z1), 0.62, 0.56, v.OLD if old else v.WOOD)
    for a in (((-11.6, -11.6), (-6.2, -11.6)), ((6.2, -11.6), (11.6, -11.6)), ((-11.6, -11.2), (-11.6, -3.2)), ((-11.6, 3.2), (-11.6, 11.3)),
              ((11.6, -11.2), (11.6, -5)), ((11.6, 5), (11.6, 11.3)), ((-11.6, 11.6), (-5.2, 11.6)), ((5.2, 11.6), (11.6, 11.6))):
        curb(*a[0], *a[1], rnd.random() < 0.5)
    for x in (-11.5, 11.5):                                                        # barandas: estacas, travesaño y cuerda
        stakes = [(-11.3, 2.5), (-6.0, 2.3)], [(5.6, 2.4), (9.0, 2.5)]
        for pair in stakes:
            for z, h in pair:
                lean = rnd.uniform(-0.12, 0.12)
                bar(m, L(x, 0, z), L(x, h, z + lean), 0.46, 0.46, v.OLD)
            (z0, h0), (z1, h1) = pair
            bar(m, L(x, h0 - 0.5, z0 - 0.3), L(x, h1 - 0.45, z1 + 0.3), 0.2, 0.5, v.WOOD)
            pts = [L(x, 1.25 - 0.45 * math.sin(math.pi * k / 5), z0 + (z1 - z0) * k / 5) for k in range(6)]
            for p, q in zip(pts, pts[1:]):
                bar(m, p, q, 0.14, 0.14, v.SAND, False)


def crate(m, rnd, x, z, s, turn, h0=0.0):
    M = Matrix.Translation(L(x, h0, z)) @ Matrix.Rotation(turn, 4, 'Z')
    t = v.Turned(m, M)
    a = s / 2
    for k in range(4):
        n = Vector((round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2)), 0))
        d = UP.cross(n)
        for q in range(3):
            z0, z1 = s * q / 3 + 0.03, s * (q + 1) / 3 - 0.03
            t.face([n * a - d * a + UP * z0, n * a + d * a + UP * z0, n * a + d * a + UP * z1, n * a - d * a + UP * z1], (v.WOOD, v.OLD)[(q + k) % 2][1 if k % 2 else 0], n)
        t.face([n * (a - 0.02) - d * a, n * (a - 0.02) + d * a, n * (a - 0.02) + d * a + UP * s, n * (a - 0.02) - d * a + UP * s], v.WOOD[2], n)
        bar(t, n * a + d * a, n * a + d * a + UP * (s + 0.05), 0.26, 0.26, v.IRON, up=Vector((0, 1, 0)))
    for i in range(3):
        y = -a + s * (i + 0.5) / 3
        bar(t, Vector((-a, y, s)), Vector((a, y, s)), s / 3 - 0.05, 0.12, v.WOOD if i % 2 else v.OLD)


def barrel(m, x, z, s=1.0):
    prof = [(0.75, 0), (0.95, 0.45), (1.0, 0.6), (1.06, 1.05), (1.0, 1.55), (0.95, 1.7), (0.78, 2.2), (0.7, 2.2), (0.0, 2.12)]
    es.lathe(m, [(r * s, h * s) for r, h in prof], [v.WOOD, v.IRON, v.OLD, v.WOOD, v.IRON, v.OLD, v.WOOD, v.WOOD], 10, at=L(x, 0, z))


def heap(m, rnd, x, z, tn, n, r, h0=0.0):
    for k in range(n):
        a, q = k * 2.4 + 0.5, r * math.sqrt(k / n)
        s = rnd.uniform(0.42, 0.75) * (1.15 - 0.4 * k / n)
        es.boulder(m, rnd, L(x + math.cos(a) * q, h0 + s * 0.45 + 0.7 * (1 - q / r) * (k < 4), z + math.sin(a) * q), (s, s, s * 0.85), tn if k % 4 else v.PLUM, 9, 0.16)


def load(m, rnd):
    """Mineral y trastos en las cuatro esquinas: cobre a un lado, hierro al otro, sin tapar el cofre ni la puerta."""
    v.cart(m, rnd, Matrix.Translation(L(8.6, 0.08, 8.3)) @ Matrix.Rotation(0.12, 4, 'Z') @ Matrix.Scale(0.86, 4), v.COPPER, 10)
    for k in (-1, 1):                                                              # tramo de vía bajo la vagoneta
        bar(m, L(8.6 + k * 1.38, 0.06, 5.6), L(8.6 + k * 1.38, 0.06, 11.2), 0.26, 0.14, v.RAIL)
    crate(m, rnd, -9.4, 9.0, 2.0, 0.15)
    crate(m, rnd, -7.4, 10.0, 1.5, -0.35)
    crate(m, rnd, -9.3, 8.9, 1.35, 0.6, 2.06)
    barrel(m, -9.6, 6.4, 0.95)
    heap(m, rnd, -8.9, -9.4, v.COPPER, 11, 1.7)
    barrel(m, -7.0, -10.0, 0.85)
    heap(m, rnd, 8.9, -9.5, v.ORE, 7, 1.6)
    for k in range(6):
        a = k * 1.05
        es.crystal(m, L(8.9 + math.cos(a) * 0.5, 0.1, -9.5 + math.sin(a) * 0.5), UP + XV * math.cos(a) * 0.5 + ZV * math.sin(a) * 0.5, 0.32, rnd.uniform(1.5, 2.5), v.ORE, v.ORE[0], sides=5, spin=k)
    pick(m, L(6.5, 1.35, -10.6), UP * 1.0 + XV * 0.42, 0.75)
    crate(m, rnd, 6.9, -10.2, 1.3, 0.3)


JOBS = (("Mina_Postes", posts), ("Mina_Arco", arch), ("Mina_Aro", ring), ("Mina_Pedestal", pedestal), ("Mina_Borde", border), ("Mina_Carga", load))
FAROL = (0, 7.0, 10.2)                                      # una sola luz para los dos faroles de la portada


def build(mat):
    obs, spots, total = [], {}, 0
    for k, (name, fn) in enumerate(JOBS):
        m = v.Mesh()
        fn(m, random.Random(70 + k))
        me = m.finish(name)
        bb = [Vector([f(q.co[i] for q in me.vertices) for i in range(3)]) for f in (min, max)]
        mid, size = (bb[0] + bb[1]) / 2, bb[1] - bb[0]
        for q in me.vertices:
            q.co -= mid
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.location = mid
        n = sum(len(p.vertices) - 2 for p in me.polygons)
        total += n
        spots[name] = {"centro": [round(-mid.x - FX, 4), round(mid.z - FH, 4), round(mid.y - FZ, 4)], "medida": [round(size.x, 3), round(size.z, 3), round(size.y, 3)]}
        print("META", name, n, spots[name])
        obs.append(ob)
    print("META total", total)
    return obs, spots


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    mat = es.cv.material("Via_Mat", *[v.image(n, f, a[0], d) for n, f, d in (("PaletaVia", lambda c: c[0], False), ("MascaraVia", lambda c: (c[1],) * 3, True), ("RugosidadVia", lambda c: (c[2],) * 3, True))])
    obs, spots = build(mat)
    if "export" in a:
        with open(os.path.join(a[0], "Mina_Lugares.json"), "w") as f:
            json.dump({"piezas": spots, "farol": FAROL}, f, indent=1)
        bpy.ops.object.select_all(action='DESELECT')
        for ob in obs:
            ob.location = (0, 0, 0)
            ob.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.export_scene.fbx(filepath=os.path.join(a[0], "Mina_Kit.fbx"), use_selection=True, object_types={'MESH'}, apply_scale_options='FBX_SCALE_ALL',
                                 bake_space_transform=True, axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE', mesh_smooth_type='FACE', add_leaf_bones=False)
