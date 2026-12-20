"""Montañas de fondo del spawn: mesetas de estratos, torres con piedra encima y un arco. Mon_Meseta_A, Mon_Torre_A, Mon_Arco...

Correr sobre una COPIA de modelos.blend (usa blender-canon-v2.py):
    blender -b copia.blend -P tools/blender-montanas.py -- <carpeta de salida> [export]
Escribe PaletaMontanas.png y PaletaMontanasLejos.png (mismas casillas que PaletaCanon); con "export", también Montanas_Kit.fbx y
Montanas_Lugares.json (modelo, lugar, giro, escala y paleta de cada copia).

El origen de cada modelo está en el centro de su base. Ver "Diseño técnico - Montañas del cañón".
"""
import bpy, importlib.util, json, math, os, random, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("canon", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-canon-v2.py"))
ca = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ca)
cv, fu, UP = ca.cv, ca.fu, ca.UP
PLUM, MAUVE, TERRA, ORANGE, SAND, GRASS = ca.PLUM, ca.MAUVE, ca.TERRA, ca.ORANGE, ca.SAND, ca.GRASS
TRUNK = ca.TERRA[2]

HAZE = (176, 170, 214)                     # hacia dónde se aclara lo lejano
VEIL = {"PaletaMontanas": 0.14, "PaletaMontanasLejos": 0.5}

# del pie a la cima: hasta qué parte del alto, radio abajo, radio arriba, tono
BANDS = (
    (0.22, 1.62, 1.34, PLUM), (0.40, 1.34, 1.12, MAUVE), (0.425, 1.17, 1.15, (ca.EDGE_P, MAUVE[0], MAUVE[1])),
    (0.575, 1.04, 0.96, TERRA), (0.655, 1.00, 0.92, ORANGE), (0.685, 1.00, 0.98, SAND),
    (0.82, 0.86, 0.79, TERRA), (0.885, 0.83, 0.76, ORANGE), (0.965, 0.80, 0.77, (SAND[0], SAND[1], ca.EDGE_T)),
)


def ring(rnd, n, a, b, rough):
    """Contorno de la meseta: contrafuertes que salen y cortes que se meten."""
    out = []
    for i in range(n):
        t = (i + rnd.uniform(-0.22, 0.22)) * math.tau / n
        f = 1 + rough * rnd.uniform(0.2, 1.5) * (0.8 if i % 2 else -0.8) + rnd.uniform(-0.05, 0.05)
        if n >= 9 and rnd.random() < 0.2:                       # una barranca que entra en la pared
            f -= rnd.uniform(0.1, 0.2)
        out.append(Vector((math.cos(t) * a * f, math.sin(t) * b * f, 0)))
    return out


def mesa(m, rnd, at, a, b, tall, n, rough=0.1, bands=BANDS, pines=0, cap=True, low=0.0):
    """Meseta de base elíptica a x b. `low`: de qué parte del alto arranca (para lo que nace dentro de otra)."""
    at = Vector(at)
    base = ring(rnd, n, a, b, rough)
    wob = [[rnd.uniform(-1, 1) for _ in range(n)] for _ in bands]
    dip = rnd.uniform(0, math.tau)
    side_r = min(a, b)

    def P(i, r, z):
        p = base[i % n]
        # el radio cambia en la misma cantidad por todos lados, no en proporción: así las mesetas largas no pierden la forma
        jig = 0.035 * math.sin(i % n * 2.7 + round(r * 50) * 1.9)
        return at + p + p.normalized() * side_r * (r - 1 + jig) + Vector((0, 0, z))

    def Z(k, i):
        if k < 0:
            return low * tall - 1.0
        w = 0.012 * wob[k][i % n] + 0.02 * math.sin(i * math.tau / n + dip)
        return tall * (bands[k][0] + (w if k < len(bands) - 1 else w * 1.5))

    first = next(k for k, band in enumerate(bands) if band[0] > low)
    for i in range(n):
        nrm = (base[i] + base[(i + 1) % n]).normalized()
        nrm = Vector((nrm.x / a, nrm.y / b, 0)).normalized()
        side = UP.cross(nrm)
        last = None
        for k in range(first, len(bands)):
            _, r0, r1, tones = bands[k]
            z = [Z(k - 1, i) if k > first else low * tall - 1.0, Z(k - 1, i + 1) if k > first else low * tall - 1.0]
            y = [Z(k, i), Z(k, i + 1)]
            if last and abs(last[0] - r0) > 0.004:
                up = r0 < last[0]
                m.face([P(i, last[0], z[0]), P(i + 1, last[0], z[1]), P(i + 1, r0, z[1]), P(i, r0, z[0])], last[1] if up else tones[2], UP if up else -UP)
            ca.rock(m, rnd, [P(i, r0, z[0]), P(i + 1, r0, z[1]), P(i + 1, r1, y[1]), P(i, r1, y[0])], tones, nrm, side)
            last = (r1, tones[0])
        r, z0, z1 = bands[-1][2], Z(len(bands) - 1, i), Z(len(bands) - 1, i + 1)
        if not cap:
            m.face([P(i, r, z0), P(i + 1, r, z1), at + Vector((0, 0, tall * bands[-1][0] * 1.012))], last[1], UP)
            continue
        g, o = tall * 0.018, 0.03                               # borde de pasto, flecos y lomo
        m.face([P(i, r + o, z0), P(i + 1, r + o, z1), P(i + 1, r + o * 0.6, z1 + g), P(i, r + o * 0.6, z0 + g)], GRASS[1], nrm)
        ca.rock(m, rnd, [P(i, r + o * 0.6, z0 + g), P(i + 1, r + o * 0.6, z1 + g), P(i + 1, r - 0.4, z1 + g * 2.1), P(i, r - 0.4, z0 + g * 2.1)],
                (GRASS[0], GRASS[0], GRASS[1]), UP, side)
        m.face([P(i, r - 0.4, z0 + g * 2.1), P(i + 1, r - 0.4, z1 + g * 2.1), at + Vector((0, 0, tall * bands[-1][0] + g * 2.4))], GRASS[0], UP)
        p0, p1 = P(i, r + o + 0.004, z0 + 0.2), P(i + 1, r + o + 0.004, z1 + 0.2)
        cuts = max(1, round((p1 - p0).length / 7.5))
        for q in range(cuts):
            s, e = p0.lerp(p1, q / cuts), p0.lerp(p1, (q + 1) / cuts)
            m.face([s, e, s.lerp(e, rnd.uniform(0.25, 0.75)) - UP * rnd.uniform(1.2, 4.2)], GRASS[rnd.choice((0, 1, 1, 2))], nrm)
    for _ in range(pines):
        i, f, top = rnd.randrange(n), rnd.uniform(0.45, 0.82), len(bands) - 1       # entre el centro y el borde de la cima
        edge = P(i, bands[-1][2], Z(top, i) + tall * 0.018)
        mid = at + Vector((0, 0, tall * bands[-1][0] + tall * 0.04))
        pine(m, rnd, mid.lerp(edge, f) - UP * 0.8, rnd.uniform(9, 15))


def pine(m, rnd, foot, tall):
    r, spin = tall * 0.3, rnd.uniform(0, 1)
    ring5 = lambda z, rad, off: [foot + Vector((math.cos((k + off) * math.tau / 5) * rad, math.sin((k + off) * math.tau / 5) * rad, z)) for k in range(5)]
    a, b = ring5(-1, r * 0.22, spin), ring5(tall * 0.25, r * 0.2, spin)
    for k in range(5):
        j = (k + 1) % 5
        m.face([a[k], a[j], b[j], b[k]], TRUNK, (a[k] + a[j]) / 2 - foot)
    for q, (z0, z1, w) in enumerate(((0.16, 0.6, 1.0), (0.42, 0.82, 0.76), (0.66, 1.0, 0.5))):
        c, tip = ring5(tall * z0, r * w, spin + q * 0.5), foot + UP * tall * z1
        for k in range(5):
            j = (k + 1) % 5
            m.face([c[k], c[j], tip], ca.LEAVES[2] if k % 2 else ca.GRASS[2], (c[k] + c[j]) / 2 - foot + UP * 2)


COLUMN = (
    (0.30, 1.55, 1.25, PLUM), (0.40, 1.22, 1.05, MAUVE), (0.43, 1.2, 1.17, (ca.EDGE_P, MAUVE[0], MAUVE[1])), (0.58, 0.98, 0.9, TERRA),
    (0.66, 1.0, 0.86, ORANGE), (0.69, 1.02, 0.98, SAND), (0.83, 0.78, 0.66, TERRA), (0.905, 0.70, 0.56, ORANGE),
    (0.925, 0.95, 1.38, (SAND[1], SAND[2], SAND[2])), (0.965, 1.38, 1.2, (SAND[0], SAND[1], ca.EDGE_T)),
)


def tower(m, rnd, at, r, tall, n=8, cap=True):
    mesa(m, rnd, at, r, r * 0.8, tall, n, 0.09, COLUMN, 0, cap)


def arch(m, rnd):
    """Arco natural: dos mesetas unidas por un puente de capas."""
    half, deep, top = 40, 11, 112
    mesa(m, rnd, (-half - 14, 0, 0), 25, 19, top, 10, 0.08, pines=2)
    mesa(m, rnd, (half + 10, 2, 0), 20, 17, top * 0.97, 9, 0.08, pines=1)
    n = 9
    xs = [-half + 4 + (2 * half - 8) * i / n for i in range(n + 1)]
    under = [60 + 25 * math.sqrt(max(0, 1 - (x / (half - 2)) ** 2)) + rnd.uniform(-1, 1) for x in xs]
    crest = [top * (0.965 - 0.015 * (i / n)) + 1.6 * math.sin(i * 1.3) for i in range(n + 1)]
    for i in range(n):
        levels = []
        for q in (i, i + 1):
            u, c = under[q], crest[q]
            h = c - u
            levels.append([u, u + h * 0.34, u + h * 0.60, u + h * 0.68, c])
        tones = (TERRA, ORANGE, (SAND[0], SAND[0], SAND[1]), (SAND[0], SAND[1], ca.EDGE_T))
        outs = (0.0, 0.5, 1.8, 0.7)
        for s in (-1, 1):
            nrm = Vector((0, s, 0))
            w = lambda q, o: s * (deep + o + 1.3 * math.sin(q * 1.7 + s))
            P = lambda q, o, z: Vector((xs[q], w(q, o), z))
            for k in range(4):
                o, z0, z1 = outs[k], (levels[0][k], levels[1][k]), (levels[0][k + 1], levels[1][k + 1])
                if k:
                    up = o < outs[k - 1]
                    m.face([P(i, outs[k - 1], z0[0]), P(i + 1, outs[k - 1], z0[1]), P(i + 1, o, z0[1]), P(i, o, z0[0])], tones[k - 1][0] if up else tones[k][2], UP if up else -UP)
                ca.rock(m, rnd, [P(i, o, z0[0]), P(i + 1, o, z0[1]), P(i + 1, o, z1[1]), P(i, o, z1[0])], tones[k], nrm, Vector((1, 0, 0)))
            c = (crest[i], crest[i + 1])
            m.face([P(i, 1.3, c[0]), P(i + 1, 1.3, c[1]), P(i + 1, 1.0, c[1] + 2.2), P(i, 1.0, c[0] + 2.2)], GRASS[1], nrm)
            m.face([P(i, 1.0, c[0] + 2.2), P(i + 1, 1.0, c[1] + 2.2), Vector((xs[i + 1], 0, c[1] + 4.2)), Vector((xs[i], 0, c[0] + 4.2))], GRASS[0], UP)
            a, b = P(i, 1.4, c[0] + 0.2), P(i + 1, 1.4, c[1] + 0.2)
            m.face([a, b, a.lerp(b, rnd.uniform(0.3, 0.7)) - UP * rnd.uniform(1.5, 4)], GRASS[1], nrm)
        wide = [deep + 1.3 * math.sin(q * 1.7 + 1) for q in (i, i + 1)], [-(deep + 1.3 * math.sin(q * 1.7 - 1)) for q in (i, i + 1)]
        m.face([Vector((xs[i], wide[0][0], under[i])), Vector((xs[i + 1], wide[0][1], under[i + 1])), Vector((xs[i + 1], wide[1][1], under[i + 1])),
                Vector((xs[i], wide[1][0], under[i]))], TERRA[2], -UP)
    pine(m, rnd, Vector((-8, 2, crest[4] + 3)), 12)


def m_wide_a(m, r):
    mesa(m, r, (0, 0, 0), 60, 29, 86, 18, 0.1, pines=5)
    mesa(m, r, (-50, -6, 0), 22, 18, 62, 10, 0.08, pines=2)


def m_wide_b(m, r):
    mesa(m, r, (10, 0, 0), 50, 31, 94, 16, 0.12, pines=5)
    mesa(m, r, (-42, 4, 0), 26, 20, 74, 11, 0.08, pines=3)
    tower(m, r, (66, 5, 0), 8, 70)


def m_tall_a(m, r):
    mesa(m, r, (0, 0, 0), 36, 30, 122, 14, 0.11, pines=4)
    mesa(m, r, (30, -10, 0), 20, 17, 84, 10, 0.08, pines=2)


def m_tall_b(m, r):
    mesa(m, r, (0, 0, 0), 31, 28, 124, 12, 0.12, pines=3)
    mesa(m, r, (-27, 8, 0), 19, 17, 101, 10, 0.1, pines=2)
    mesa(m, r, (24, 12, 0), 17, 15, 70, 9, 0.08, pines=2)


def m_twin(m, r):
    mesa(m, r, (-27, 0, 0), 26, 22, 96, 12, 0.1, pines=4)
    mesa(m, r, (28, 3, 0), 21, 20, 112, 11, 0.1, pines=3)
    mesa(m, r, (2, -4, 0), 18, 15, 58, 9, 0.08, pines=1)


def m_tower_a(m, r):
    tower(m, r, (0, 0, 0), 9.5, 118, 9)
    tower(m, r, (14, 3, 0), 6, 74, 7)


def m_tower_b(m, r):
    tower(m, r, (0, 0, 0), 8, 104, 8)
    tower(m, r, (-13, -3, 0), 7, 84, 8, False)
    tower(m, r, (9, 8, 0), 5, 62, 7, False)


MODELS = {"Mon_Meseta_A": m_wide_a, "Mon_Meseta_B": m_wide_b, "Mon_Alta_A": m_tall_a, "Mon_Alta_B": m_tall_b, "Mon_Doble": m_twin,
          "Mon_Torre_A": m_tower_a, "Mon_Torre_B": m_tower_b, "Mon_Arco": arch}

# modelo, x, z, giro en grados, alto que debe tener, ancho respecto al alto, lejos
PLACES = [
    ("Mon_Arco", -2, 226, 4, 108, 1.0, 0),
    ("Mon_Alta_A", -112, 226, 205, 112, 1.0, 0), ("Mon_Doble", 122, 222, 12, 88, 1.0, 0), ("Mon_Torre_A", 84, 164, 60, 84, 1.0, 0),
    ("Mon_Torre_B", -88, 160, 150, 80, 1.0, 0), ("Mon_Alta_B", 182, 128, 280, 104, 1.0, 0),
    ("Mon_Torre_A", 118, 70, 200, 86, 1.0, 0), ("Mon_Doble", 176, 22, 96, 98, 1.0, 0),
    ("Mon_Torre_B", 112, -20, 310, 76, 1.0, 0), ("Mon_Meseta_A", 170, -92, 118, 84, 1.0, 0),
    ("Mon_Torre_A", 82, -112, 110, 92, 1.0, 0), ("Mon_Alta_B", 34, -178, 20, 108, 1.0, 0), ("Mon_Torre_B", -36, -122, 250, 74, 1.0, 0),
    ("Mon_Meseta_B", -100, -158, 340, 88, 1.0, 0), ("Mon_Torre_A", -108, -62, 45, 84, 1.0, 0),
    ("Mon_Alta_A", -170, -38, 60, 112, 1.0, 0), ("Mon_Torre_B", -112, 36, 80, 80, 1.0, 0), ("Mon_Doble", -172, 78, 262, 92, 1.0, 0),
    ("Mon_Meseta_A", -176, 160, 52, 84, 1.0, 0),
    # lejos
    ("Mon_Alta_A", 250, 300, 30, 190, 1.0, 1), ("Mon_Meseta_B", -125, 390, 160, 150, 1.0, 1), ("Mon_Alta_B", 310, 60, 90, 170, 1.0, 1),
    ("Mon_Meseta_A", 120, -320, 70, 150, 1.0, 1), ("Mon_Alta_B", -60, -320, 190, 178, 1.0, 1), ("Mon_Doble", -310, -130, 10, 165, 1.0, 1),
    ("Mon_Alta_A", -310, 130, 240, 180, 1.0, 1),
]


def build(folder, collection=None):
    veil = lambda t: [[(tuple(round(c + (h - c) * t) for c, h in zip(cell[0], HAZE)), 0, cell[2]) for cell in row] for row in ca.PALETTE]
    maps = {}
    for name, t in VEIL.items():
        cv.ROWS = veil(t)
        maps[name] = cv.image(name, lambda c: c[0], folder, False)
    black = bpy.data.images.new("SinBrillo", 8, 8)
    mats = {name: cv.material(name + "_Mat", img, black, cv.image("RugosidadCanon", lambda c: (c[2],) * 3, bpy.app.tempdir, True)) for name, img in maps.items()}
    obs, size = {}, {}
    for i, (name, make) in enumerate(MODELS.items()):
        m = cv.Mesh()
        make(m, random.Random(40 + i))
        me = m.finish(name)
        me.materials.append(mats["PaletaMontanas"])
        ob = bpy.data.objects.new(name, me)
        (collection or bpy.context.scene.collection).objects.link(ob)
        bb = [[f(v.co[k] for v in me.vertices) for k in range(3)] for f in (min, max)]
        size[name] = bb
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        print("MONT", name, "tris", tris, "medida", [round(bb[1][k] - bb[0][k], 1) for k in range(3)], "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs[name] = ob
    spots = []
    for name, x, z, turn, tall, wide, far in PLACES:
        k = tall / size[name][1][2]
        spots.append({"modelo": name, "x": x, "z": z, "giro": turn, "escala": round(k, 4), "ancho": wide, "lejos": far})
    print("MONT total", sum(sum(len(p.vertices) - 2 for p in obs[s["modelo"]].data.polygons) for s in spots), "copias", len(spots))
    for s in spots:                                           # que nada entre en la franja de las paredes
        a, hit = math.radians(s["giro"]), []
        for v in obs[s["modelo"]].data.vertices:
            x, y = v.co.x * s["escala"] * s["ancho"], v.co.y * s["escala"] * s["ancho"]
            px, pz = s["x"] - (x * math.cos(a) + y * math.sin(a)), s["z"] + (y * math.cos(a) - x * math.sin(a))  # en el lugar: CFrame.Angles(0, -giro, 0)
            d = max(abs(px) - 76, -77 - pz, pz - 137)
            hit.append(d)
        s["libre"] = round(min(hit), 1)
        if min(hit) < 0:
            print("MONT INVADE", s["modelo"], s["x"], s["z"], "por", round(-min(hit), 1))
    return obs, spots, mats, size


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs, _spots, _, _size = build(_args[0])
    if "export" in _args:
        with open(os.path.join(_args[0], "Montanas_Lugares.json"), "w") as f:
            json.dump({"lugares": _spots, "cajas": _size}, f, indent=1)
        print("FBX", fu.export_kit(list(_obs.values()), _args[0], "Montanas_Kit.fbx"))
