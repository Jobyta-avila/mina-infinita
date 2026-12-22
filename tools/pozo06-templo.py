"""Entrada nueva del Pozo 6 (Ruinas Preciosas): templo abandonado de piedra, oro y jade, como la sala de su parkour.

    blender -b --factory-startup -P tools/pozo06-templo.py -- <carpeta de salida> [render] [tomas=a,b] [guardar] [export] [sinrevisar]

Mismo escenario que las otras entradas (tools/pozo01-cantera.py, pozo02-geoda.py, pozo03-camara.py) y mismas coordenadas:
X a la derecha, Y hacia el castillete, Z arriba, piso de la plataforma en z = 0. Aquí el castillete es el arco del templo.
Los adornos salen de tools/blender-templo-esmeralda.py. Todo usa una sola paleta (Ruinas6): la del parkour y cuatro tonos más.
Ver "Diseño técnico - Entrada del Pozo 6 nueva".
"""
import bpy, builtins, contextlib, importlib.util, json, math, os, random, sys, time, types
from mathutils import Matrix, Vector

TOOLS = os.path.dirname(os.path.abspath(__file__))
MODELS = os.path.normpath(os.path.join(TOOLS, "..", "assets", "models"))
sys.dont_write_bytecode = True

_spec = importlib.util.spec_from_file_location("templo", os.path.join(TOOLS, "blender-templo-esmeralda.py"))
T = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(T)
TAN, TAN_D, SLATE, SLATE_D, TEAL, NIGHT, SEAM, GOLD = T.TAN, T.TAN_D, T.SLATE, T.SLATE_D, T.TEAL, T.NIGHT, T.SEAM, T.GOLD
JADE, JADE_L, EMER, EMER_L, WATER, FOAM, GLOWP, LEAF, LEAF_D, ROPE, FIRE, CLOTH = (T.JADE, T.JADE_L, T.EMER, T.EMER_L, T.WATER, T.FOAM, T.GLOWP, T.LEAF,
                                                                                   T.LEAF_D, T.ROPE, T.FIRE, T.CLOTH)
WOOD = T.mat((176, 118, 78), (142, 92, 64), (104, 66, 52), glow=30, rough=220)
CREAM = T.mat((255, 244, 214), (238, 206, 160), (196, 150, 112), glow=95, rough=200)     # letras
PLUM = T.mat((86, 66, 78), (68, 52, 64), (50, 38, 50), glow=26, rough=230)              # fondo del letrero
DEEPG = T.mat((26, 116, 84), (20, 96, 72), (14, 70, 56), glow=40, rough=200)            # placa y estandartes
bov, strip, rhombus, gems, bush, vine, At = T.bov, T.bov.strip, T.rhombus, T.gems, T.bush, T.vine, T.At
builtins._TEMPLO = T

PALETTE = """PALETTE = '''
import builtins
_T = builtins._TEMPLO
en.CELLS = _T.en.CELLS
en.ROCK, en.RIM, en.PLATE, en.DEEP = _T.SLATE_D, _T.SLATE, _T.TAN_D, [_T.NIGHT, _T.NIGHT, _T.NIGHT]
en.AME = en.AME_D = en.AME_L = en.TURQ = _T.EMER
en.SILVER, en.TEMPLE, en.TEMPLE_D, en.MOSS = _T.JADE, _T.TAN, _T.SLATE_D, _T.LEAF_D
en.BRONZE = en.GOLD = _T.GOLD
en.CLOTH, en.IRON = _T.CLOTH, _T.SLATE_D
en.TIP = en.TIP_T = _T.EMER_L[0]
'''
"""


def loader():
    with open(os.path.join(TOOLS, "pozo03-camara.py"), encoding="utf-8-sig") as f:
        src = f.read()
    a, b = src.index("PALETTE = '''"), src.index("def loader():")
    src = src[:a] + PALETTE + "\n\n" + src[b:]
    for old, new in (('"Camara"\', 0)', '"Ruinas6"\', 0)'), ("'P3_', 0)", "'P6_', 0)"), ("(0.92, 0.88, 0.86)", "(1, 1, 1)"),
                     ("    exec(compile(src, mod.__file__, \"exec\"), mod.__dict__)\n",
                      "    swap('(abs(x) < 17 and 8 < y < 30)', '(abs(x) < 17 and 8 < y)')\n    swap('while len(done) < 46', 'while len(done) < 36')\n"
                      "    exec(compile(src, mod.__file__, \"exec\"), mod.__dict__)\n")):
        assert src.count(old) == 1, old
        src = src.replace(old, new)
    mod = types.ModuleType("ruinas_base")
    mod.__file__ = os.path.join(TOOLS, "pozo03-camara.py")
    exec(compile(src, mod.__file__, "exec"), mod.__dict__)
    return mod


c3 = loader()
g, p1, en, pu, es, va, ca = c3.g, c3.p1, c3.en, c3.pu, c3.es, c3.va, c3.ca
V, UP, polar, Sc = p1.V, p1.UP, p1.polar, p1.Sc
ca.ar = types.SimpleNamespace(crystal=lambda *a, **k: None)                    # los cristales de la roca asomaban sueltos entre los bloques
X, N, S_ = V(1, 0, 0), V(0, 1, 0), V(0, -1, 0)

# las piezas del spawn (plataforma, pozo, túnel, vía, baranda) se repintan celda por celda con la paleta del templo
BASE = {(0, 0): TAN[0], (0, 1): TAN[1], (0, 2): TAN[2], (0, 3): SEAM[1], (0, 4): TAN_D[0], (0, 5): TAN_D[2], (0, 6): FIRE[0], (0, 7): GOLD[1],
        (1, 0): SLATE[0], (1, 1): SLATE[1], (1, 2): SLATE_D[1], (1, 3): GOLD[0], (1, 4): GOLD[2], (1, 5): JADE[0], (1, 6): GOLD[0], (1, 7): EMER[0],
        (2, 0): WOOD[0], (2, 1): WOOD[1], (2, 2): WOOD[2], (2, 3): CLOTH[0], (2, 4): CLOTH[2], (2, 5): ROPE[0], (2, 6): ROPE[1], (2, 7): DEEPG[1],
        (3, 0): EMER_L[0], (3, 1): EMER[0], (3, 2): EMER[1], (3, 3): EMER[2], (3, 4): SLATE_D[1], (3, 5): SLATE_D[2], (3, 6): FIRE[1], (3, 7): DEEPG[0]}
STONE_DECK = {**BASE, (2, 0): TAN[0], (2, 1): TAN[1], (2, 2): TAN_D[2], (3, 4): GOLD[1], (3, 5): GOLD[2]}
STONE_PIT = {**BASE, (2, 0): TAN[0], (2, 1): TAN[1], (2, 2): TAN_D[1], (0, 0): SLATE[0], (0, 1): SLATE[0], (0, 2): SLATE[1], (0, 4): SLATE[1], (0, 5): SLATE[2]}
PATH = {**BASE, (0, 0): TAN_D[0], (0, 1): SLATE[0], (0, 2): TAN_D[1], (0, 3): SEAM[2], (0, 4): TAN[1], (0, 5): TAN[2], (1, 0): TAN[1], (1, 1): TAN[2]}
TUNNEL = {**BASE, (0, 3): SLATE_D[1]}                                          # el arco y el fondo comparten caras: mismo tono
FENCE = {**BASE, (3, 4): JADE[1], (3, 5): JADE[2]}


class Paint:
    """Malla que cambia los tonos de las piezas del spawn por los del templo."""
    def __init__(self, m, cells):
        self.m, self.cells = m, cells

    def face(self, pts, tone, toward):
        return self.m.face(pts, self.cells[tuple(tone)], toward)


def painted(make, cells):
    return lambda m, rnd: make(Paint(m, cells), rnd)


@contextlib.contextmanager
def using(mod, **new):
    """Cambia un rato las constantes de un módulo."""
    old = {k: getattr(mod, k) for k in new}
    for k, v in new.items():
        setattr(mod, k, v)
    yield
    for k, v in old.items():
        setattr(mod, k, v)


block = es.block
LIGHTS = []                                                                  # x, y, z, color, alcance, brillo


def light(p, color, rng, br):
    LIGHTS.append((p.x, p.y, p.z, color, rng, br))


AMBER, GREENL, SUNNY = (255, 196, 116), (96, 255, 170), (255, 214, 160)


def fire(m, rnd, x, y, z=0.0, s=1.0, tall=2.0, lit=True):
    p = T.brazier(m, rnd, V(x, y, z), s, tall)
    if lit:
        light(p, AMBER, 15, 1.0)


# ---------------------------------------------------------------- letras
def letters(m, body, width, at, tones, depth, offset=0.0):
    """Texto en relieve que mira a -Y, centrado en `at`."""
    cu = bpy.data.curves.new("Letras", 'FONT')
    cu.body, cu.font = body, bpy.data.fonts.load("C:/Windows/Fonts/ARLRDBD.TTF", check_existing=True)
    cu.align_x, cu.align_y, cu.extrude, cu.offset, cu.resolution_u = 'CENTER', 'CENTER', 0.1, offset, 2
    ob = bpy.data.objects.new("Letras", cu)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = ob.to_mesh()
    xs, ys = [v.co.x for v in me.vertices], [v.co.y for v in me.vertices]
    k = width / (max(xs) - min(xs))
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    for p in me.polygons:
        n = p.normal
        if n.z < -0.5:                                                       # la espalda no se ve
            continue
        pts = [Vector(at) + V((me.vertices[i].co.x - cx) * k, -(me.vertices[i].co.z / 0.1) * depth / 2, (me.vertices[i].co.y - cy) * k) for i in p.vertices]
        out = V(n.x, -n.z, n.y)
        if (pts[1] - pts[0]).cross(pts[2] - pts[0]).length > 1e-6:
            m.face(pts, tones[0] if n.z > 0.5 else tones[1 if n.y > 0 else 2], out)
    ob.to_mesh_clear()
    bpy.data.objects.remove(ob, do_unlink=True)


# ---------------------------------------------------------------- arco del templo (hace de castillete)
GY, SPRING, RIN, ROUT, SQ = 25.0, 9.2, 7.2, 10.4, 0.8


def gate(m, rnd):
    for s in (-1, 1):
        block(m, rnd, V(s * 9.9, GY, 0.55), (3.5, 2.9, 0.65), TAN_D, cut=0.2, jitter=0)
        block(m, rnd, V(s * 9.8, GY, 1.65), (3.15, 2.5, 0.5), GOLD, cut=0.24, jitter=0)
        z, k = 2.15, 0
        for h in (2.3, 2.0, 2.0):                                            # jambas de tres sillares, algo más anchas abajo
            q = 2.72 - 0.13 * k
            block(m, rnd, V(s * (7.25 + q), GY, z + h / 2), (q, 2.05, h / 2 - 0.02), (TAN, TAN_D, TAN)[k], cut=0.11, jitter=0.03)
            z, k = z + h, k + 1
        block(m, rnd, V(s * 9.6, GY, 8.85), (2.95, 2.45, 0.45), GOLD, cut=0.26, jitter=0)
        rhombus(m, V(s * 9.8, GY - 2.12, 5.4), X, S_, 1.15, gem=False)
    n = 9
    at = lambda a, r, y: V(math.cos(a) * r, y, SPRING + math.sin(a) * r * SQ)
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.014, math.pi * (k + 1) / n - 0.014
        d = 1.7 + (0.12 if k % 2 else 0)
        es.hull(m, [at(a, r, GY + e) for a in (a0, a1) for r in (RIN, ROUT) for e in (-d, d)], TAN if k % 2 else TAN_D)


TOP = [(-9.6, 19.4), (-8.0, 21.4), (-4.2, 22.5), (0, 22.9), (4.2, 22.5), (8.0, 21.4), (9.6, 19.4)]


def header(m, rnd):
    """Frontón: fondo ciruela, corona de sillares, marco escalonado de oro, placa verde y el gran rombo."""
    y = GY - 1.15
    es.hull(m, [V(x, e, z) for x, z in [(-9.7, 14.4), (9.7, 14.4)] + TOP for e in (y, GY + 1.2)], PLUM)
    for (x0, z0), (x1, z1) in zip(TOP, TOP[1:]):
        c, d = V((x0 + x1) / 2, 0, (z0 + z1) / 2), V(x1 - x0, 0, z1 - z0).normalized()
        n = V(-d.z, 0, d.x)
        a, b = V(x0, 0, z0) + d * 0.05, V(x1, 0, z1) - d * 0.05
        es.hull(m, [p + n * h + N * (GY + e) for p in (a, b) for h, q in ((-0.55, 0), (1.35, 0.14)) for e in (-2.15 + q, 1.9 - q)], TAN if round(c.x) % 2 else (TAN[0], TAN[1], TAN_D[1]))
    for s in (-1, 1):
        block(m, rnd, V(s * 11.4, GY, 15.9), (2.15, 2.1, 1.85), TAN_D, cut=0.2, jitter=0.05)
        block(m, rnd, V(s * 11.1, GY, 18.95), (1.85, 2.0, 1.2), TAN, cut=0.24, jitter=0.05)
        path = [(9.0, 17.2), (9.0, 18.7), (7.9, 18.7), (7.9, 20.3), (4.2, 21.5), (1.6, 21.8)]
        for (a, b), (c, d) in zip(path, path[1:]):
            strip(m, V(s * a, y, b), V(s * c, y, d), 0.55, GOLD, S_, 0.55)
    # placa con el nombre
    ring = lambda k, h, yy: [V(x, yy, 15.75 + z) for x, z in ((-8.3 - k, 0), (-7.0 - k * 0.6, h), (7.0 + k * 0.6, h), (8.3 + k, 0), (7.0 + k * 0.6, -h), (-7.0 - k * 0.6, -h))]
    f = GY - 2.95
    es.loft(m, [ring(0.55, 1.75, GY - 1.2), ring(0.55, 1.75, f), ring(0.35, 1.55, f - 0.2)], [GOLD, GOLD], cap=(False, False))
    es.loft(m, [ring(0.35, 1.55, f - 0.2), ring(0.0, 1.25, f - 0.2), ring(-0.1, 1.15, f + 0.12)], [GOLD, GOLD], cap=(False, False))
    m.face(ring(-0.1, 1.15, f + 0.12), DEEPG[0], S_)
    for s in (-1, 1):
        rhombus(m, V(s * 6.75, f + 0.08, 15.75), X, S_, 0.85)
    letters(m, "Ruinas Preciosas", 10.9, (0, f - 0.05, 15.72), CREAM, 0.34, 0.008)
    letters(m, "Pozo 6", 10.4, (0, y - 0.3, 19.2), CREAM, 0.75, 0.02)
    # rombo de oro con la esmeralda
    c, r = V(0, GY - 2.5, 23.7), 2.5
    dia = lambda k, yy: [V(c.x + a * r * k * 0.95, yy, c.z + b * r * k) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))]
    es.loft(m, [dia(0.96, GY + 0.6), dia(1.06, c.y + 0.3), dia(0.98, c.y - 0.1), dia(0.68, c.y - 0.1), dia(0.62, c.y + 0.25)], [GOLD] * 4)
    q, tip = dia(0.62, c.y + 0.25), dia(0.26, c.y - 0.55)
    for k in range(4):
        j = (k + 1) % 4
        out = (q[k] + q[j]) / 2 - c
        m.face([q[k], q[j], tip[j], tip[k]], (EMER_L[0], EMER[0], EMER[2], EMER[1])[k], V(out.x, -1.4, out.z))
    m.face(tip, EMER_L[1], S_)


def crane(m, rnd):
    """La polea del balde, colgada del frontón (el castillete de las otras entradas)."""
    w = Paint(m, BASE)
    x, sh = p1.SHEAVE.x, p1.SHEAVE
    a, b = V(x, GY - 1.0, 16.0), V(x, 11.1, 16.0)
    p1.timber(w, a, b, 0.8)
    for t, h in ((0.95, 0.5), (0.5, 0.35), (0.1, 0.6)):
        p1.band(w, a, b, t, 1.06, h)
    p1.timber(w, (x, GY - 1.2, 9.1), (x, 15.4, 15.8), 0.6)                 # apoya en el capitel de oro
    es.gem(m, b + V(0, -0.35, 0), (0.42, 0.5, 0.42), EMER, EMER_L[0])
    es.hoop(m, sh - UP * 0.35, X, 0.72, 0.22, 0.2, GOLD, GOLD, 12)
    pu.disc(w, sh - UP * 0.35 - V(0.3, 0, 0), 0.34, 0.6, p1.IRON, 8, (0, math.pi / 2, 0))
    pu.bar(m, sh + V(0, 0, -0.9), V(10, 12, 6.0), 0.12, ROPE, 5)
    pu.bar(m, sh + V(0, 0.5, 0.2), V(x, GY - 1.8, 17.6), 0.12, ROPE, 5)


def gate_green(m, rnd):
    for s in (-1, 1):
        vine(m, rnd, V(s * 11.4, GY - 2.4, 20.2), 13.0, S_, 1.45)
        vine(m, rnd, V(s * 9.7, GY - 2.5, 21.0), 6.0, S_, 1.25)
        bush(m, rnd, V(s * 11.2, GY - 1.2, 20.0), 2.5, S_, 8)
        bush(m, rnd, V(s * 13.0, GY - 2.2, 0.3), 2.0, S_, 7)
    gems(m, rnd, V(-7.2, GY - 0.6, 22.9), 3.0, 5)
    gems(m, rnd, V(7.4, GY + 0.6, 22.6), 2.0, 4)


# ---------------------------------------------------------------- sala de adentro, con la gema flotante
def column(m, rnd, x, y, z, h, w=1.15, broken=False, tone=TAN):
    block(m, rnd, V(x, y, z + 0.35), (w * 1.45, w * 1.45, 0.38), TAN_D, cut=0.2, jitter=0)
    block(m, rnd, V(x, y, z + 0.92), (w * 1.22, w * 1.22, 0.24), GOLD, cut=0.25, jitter=0)
    a, k, top = z + 1.15, 0, z + h - (0 if broken else 1.5)
    while a < top - 0.4:
        d = min(rnd.uniform(2.4, 3.2), top - a)
        block(m, rnd, V(x, y, a + d / 2), (w, w, d / 2 - 0.02), tone if k % 2 == 0 else TAN_D, cut=0.13, jitter=0.03)
        a, k = a + d, k + 1
    if broken:
        block(m, rnd, V(x + 0.15, y, top + 0.35), (w * 0.62, w * 0.7, 0.5), tone, rot=(0.12, 0.2, 0.4), cut=0.3, jitter=0.12)
    else:
        block(m, rnd, V(x, y, z + h - 1.25), (w * 1.18, w * 1.18, 0.26), GOLD, cut=0.25, jitter=0)
        block(m, rnd, V(x, y, z + h - 0.55), (w * 1.5, w * 1.5, 0.5), TAN, cut=0.22, jitter=0)


def ring_arch(m, c, r0, r1, dep, n, keep=None, sq=1.0, turn=None):
    """Arco de dovelas centrado en `c`; `keep`: cuáles quedan en pie."""
    R = turn or Matrix.Identity(3)
    for k in range(n):
        if keep is not None and k not in keep:
            continue
        a0, a1 = math.pi * k / n + 0.02, math.pi * (k + 1) / n - 0.02
        es.hull(m, [Vector(c) + R @ V(math.cos(a) * r, e, math.sin(a) * r * sq) for a in (a0, a1) for r in (r0, r1) for e in (-dep, dep)], TAN if k % 2 else TAN_D)


HX, HY = 11.6, 40.0


def wall_run(m, rnd, p, along, ang, n, w, heights, tones, base=-0.6, jut=0.9):
    """Pared de bloques grandes: `n` columnas de ancho `w` desde `p`; el frente mira a +X girado `ang`."""
    out = V(math.cos(ang), math.sin(ang), 0)
    for i in range(n):
        z, top = base, heights(i) if callable(heights) else heights
        while z < top:
            h = min(rnd.uniform(3.4, 5.6), max(top - z, 1.6))
            d = rnd.uniform(0.0, jut)
            c = Vector(p) + along * (w * (i + 0.5)) + out * (d / 2 - 1.0) + UP * (z + h / 2)
            T.slab(m, rnd, c, (1.0 + d / 2, w / 2 - 0.03, h / 2 - 0.02), rnd.choice(tones), ang, b=0.3, jit=0.07)
            z += h


def hall(m, rnd):
    p1.pave(Paint(m, PATH), rnd, -7.4, 7.4, 25.2, 35.6, row=2.5, piece=3.2)
    for s in (-1, 1):
        wall_run(m, rnd, (s * HX, 27.0, 0), N, 0 if s < 0 else math.pi, 4, 4.7, 17.5, (SLATE_D, NIGHT, TEAL, SLATE_D))
        block(m, rnd, V(s * 9.4, 34.6, 0.7), (2.1, 2.4, 0.95), SLATE, cut=0.16, jitter=0.06)
        gems(m, rnd, V(s * 9.5, 34.4, 1.6), 5.0 if s < 0 else 4.2, 6)
        gems(m, rnd, V(s * 8.6, 29.6, 0), 2.6, 5)
        bush(m, rnd, V(s * 9.6, 28.6, 0), 2.3, None, 7)
        for x, y, h in ((5.7, 34.2, 11.4), (7.3, 41.8, 12.0)):
            column(m, rnd, s * x, y, 0, h, 1.05)
        gems(m, rnd, V(s * 8.9, 40.6, 0), 3.4, 5)
    wall_run(m, rnd, (-HX - 1, 45.6, 0), X, -math.pi / 2, 5, 5.0, 19.0, (NIGHT, TEAL, SLATE_D))
    ring_arch(m, (0, 34.2, 11.4), 4.9, 6.6, 0.85, 7, sq=0.72)
    ring_arch(m, (0, 41.8, 12.0), 6.5, 8.2, 0.85, 9, sq=0.7)
    at, z = V(0, HY, 0), 0.0
    for r in (6.0, 4.8, 3.6):                                               # escalones redondos con filo de oro
        es.lathe(m, [(r, z), (r, z + 0.58), (r - 0.22, z + 0.72), (0.5, z + 0.72)], [TAN_D, GOLD, (TAN[0], TAN[1], TAN[2])], 14, at=at)
        z += 0.72
    es.lathe(m, [(2.0, z), (2.0, z + 0.35), (1.45, z + 0.6), (1.35, z + 2.0), (1.9, z + 2.3), (1.9, z + 2.7), (1.6, z + 2.85), (0, z + 2.85)],
             [GOLD, GOLD, TAN, TAN, GOLD, GOLD, TAN], 10, at=at)
    light(V(0, HY - 2.6, 9), GREENL, 18, 1.4)
    light(V(0, 31, 8), SUNNY, 14, 0.5)


def jewel(m, rnd):
    """La esmeralda que flota sobre el pedestal (en el juego gira)."""
    es.lathe(m, [(0.0, -2.5), (2.25, 0.25), (2.25, 0.45), (1.35, 1.45), (0.0, 1.5)], [(EMER[0], EMER[1], EMER[2]), EMER_L, EMER_L, (EMER_L[0],) * 3], 8)


# ---------------------------------------------------------------- ídolos
def idol_at(m, rnd, x, y, z, s, yaw=0.0):
    old = T.At
    T.At = lambda *_: old(m, V(x, y, z), yaw, s)
    T.idol(m, rnd)
    T.At = old


def idols(m, rnd):
    for s in (-1, 1):
        x, y = s * 16.9, 25.0
        block(m, rnd, V(x, y, 0.45), (4.3, 3.7, 0.55), SLATE, cut=0.2, jitter=0.03)
        block(m, rnd, V(x, y, 1.9), (3.9, 3.3, 1.0), TAN_D, cut=0.14, jitter=0.03)
        T.spiral(m, V(x - 2.0, y - 3.32, 1.9), X, S_, 0.62)
        T.spiral(m, V(x + 2.0, y - 3.32, 1.9), X, S_, 0.62)
        rhombus(m, V(x, y - 3.32, 1.9), X, S_, 0.8)
        idol_at(m, rnd, x, y, 2.75, 0.56, -s * 0.16)
        light(V(x, y - 6.5, 10), SUNNY, 14, 0.55)


# ---------------------------------------------------------------- estandartes y pilastras
def banner(m, c, right, out, w, h):
    """Estandarte verde con filo de oro, rombo y flecha."""
    c = Vector(c)
    p = lambda x, z, e=0.0: c + right * x + UP * z + out * e
    es.rod(m, p(-w - 0.7, 0.1, 0.12), p(w + 0.7, 0.1, 0.12), 0.24, 0.24, GOLD, sides=6, cap=(True, True))
    for s in (-1, 1):
        es.rod(m, p(s * (w + 0.1), 0.1, 0.12), p(s * (w + 0.5), 0.1, 0.12), 0.34, 0.34, GOLD, sides=6, cap=(True, True))
        m.face([p(0, 0), p(s * w, 0), p(s * w, -h), p(0, -h - w * 0.95)], DEEPG[0 if s < 0 else 1], out)
        strip(m, p(s * (w - 0.1), -0.1, 0.02), p(s * (w - 0.1), -h, 0.02), 0.26, GOLD, out, 0.07)
        strip(m, p(s * (w - 0.1), -h, 0.02), p(0, -h - w * 0.86, 0.02), 0.26, GOLD, out, 0.07)
        strip(m, p(s * 0.42, -h * 0.98, 0.02), p(0, -h * 0.98 + 0.42, 0.02), 0.16, GOLD, out, 0.05)
    strip(m, p(0, -h * 0.98 - 0.55, 0.02), p(0, -h * 0.98 + 0.36, 0.02), 0.16, GOLD, out, 0.05)
    rhombus(m, p(0, -h * 0.45, 0.02), right, out, w * 0.72, gem=False)


def pilaster(m, rnd, x, y, yaw, h, flag=True):
    """Pilar cuadrado con greca de oro; la cara mira a -Y girada `yaw`."""
    t = At(m, V(x, y, 0), yaw)
    B = lambda c, hh, tone, **k: block(t, rnd, V(*c), hh, tone, **{"cut": 0.14, "jitter": 0.03, **k})
    B((0, 0, 0.6), (2.8, 2.6, 0.75), SLATE)
    B((0, 0, 1.65), (2.55, 2.35, 0.35), GOLD, cut=0.25, jitter=0)
    z, k, top = 2.0, 0, h - 2.4
    while z < top - 0.4:
        d = min(3.6, top - z)
        B((0, 0, z + d / 2), (2.05, 1.95, d / 2 - 0.02), TAN if k % 2 == 0 else TAN_D)
        z, k = z + d, k + 1
    B((0, 0, h * 0.4), (2.25, 2.15, 0.32), GOLD, cut=0.25, jitter=0)
    B((0, 0, h - 2.1), (2.35, 2.25, 0.32), GOLD, cut=0.25, jitter=0)
    B((0, 0, h - 1.0), (2.9, 2.7, 0.8), TAN, cut=0.2)
    T.spiral(t, V(0, -1.98, h * 0.4 - 2.4), X, S_, 1.0)
    if flag:
        banner(t, (0, -2.3, h - 2.9), X, S_, 1.35, h * 0.32)
    vine(t, rnd, V(-2.2, -2.2, h - 1.0), h * 0.55, S_, 1.2)
    bush(t, rnd, V(1.6, -1.4, h - 0.3), 1.9, S_, 7)


PILASTERS = [(-41.2, 9.2, math.pi / 2, 19), (-41.2, -9.8, math.pi / 2, 18), (41.2, 13.0, -math.pi / 2, 19), (41.2, -8.0, -math.pi / 2, 18), (-15.5, -42.4, math.pi, 18), (15.5, -42.4, math.pi, 18)]


def pilasters(m, rnd):
    for x, y, yaw, h in PILASTERS:
        pilaster(m, rnd, x, y, yaw, h)


# ---------------------------------------------------------------- paredes de bloques alrededor
def towers(walls, green, rnd):
    """Torres de bloques escalonados contra la roca, con plantas y esmeraldas en los escalones."""
    spots = [(-45.5, y, 0.0) for y in (-40, -33.5, -27, -20.5, -3.5, 2.6, 15.6)] + [(45.5, y, math.pi) for y in (-40, -33.5, -27, -20.5, -14.2, -1.6, 4.6, 19.5, 26)]
    spots += [(x, -45.5, math.pi / 2) for x in (-37, -30.5, -24, -9, -2.8, 3.4, 9.2, 24, 30.5, 37)] + [(x, 45.5, -math.pi / 2) for x in (26, 32.4, 38.8, 16.5, -16.5)]
    for x, y, ang in spots:
        out = V(math.cos(ang), math.sin(ang), 0)
        m = walls[0 if x < -40 or (abs(x) < 40 and y < 0 and x < 0) else 1]
        dep, z = rnd.uniform(3.2, 5.2) + (3.4 if y > 40 else 0), -0.6
        top = rnd.uniform(13, 21) + (4 if y > 40 else 0)
        while z < top:
            h = rnd.uniform(3.8, 6.8)
            w = 3.2 + rnd.uniform(-0.2, 0.4)
            c = V(x, y, z + h / 2) + out * (dep / 2 - 1)
            T.slab(m, rnd, c, (dep / 2 + 1, w, h / 2), rnd.choice((SLATE, SLATE, SLATE_D, TAN_D)) if z < 9 else rnd.choice((SLATE, SLATE_D, SLATE_D)), ang)
            z += h
            step = rnd.uniform(0.3, 1.7)
            front = V(x, y, z) + out * (dep - step * 0.45)
            if step > 0.8 and z < top:
                k = rnd.random()
                if k < 0.4:
                    bush(green, rnd, front, rnd.uniform(1.6, 2.3), out)
                elif k < 0.7:
                    gems(green, rnd, front, rnd.uniform(1.8, 3.0), 5)
                if k < 0.55:
                    vine(green, rnd, front + out * step * 0.5 + out.cross(UP) * rnd.uniform(-1.6, 1.6), rnd.uniform(3, 6), out, 1.15)
            dep = max(dep - step, 1.0)


def flank(m, rnd):
    """Muro a los lados del arco, detrás de los ídolos, con sus estandartes; y el de encima del túnel."""
    for s in (-1, 1):
        a = -21.6 if s < 0 else 12.0
        wall_run(m, rnd, (a, 30.0, 0), X, -math.pi / 2, 2, 4.8, lambda i: 21.5 + (i if s < 0 else 1 - i) * 1.2, (SLATE, SLATE_D, SLATE), jut=0.5)
        block(m, rnd, V(s * 16.8, 30.6, 22.9), (5.3, 1.7, 0.6), TAN, cut=0.2, jitter=0.04)
        block(m, rnd, V(s * 16.8, 30.3, 22.1), (5.1, 1.6, 0.28), GOLD, cut=0.25, jitter=0)
        banner(m, (s * 16.8, 28.6, 21.2), X, S_, 1.9, 5.0)
        wall_run(m, rnd, (s * 21.6, 28.8, 0), N, 0 if s > 0 else math.pi, 3, 5.4, 18, (SLATE_D, SLATE))


# ---------------------------------------------------------------- cascada y estanque
POND = (-32.6, 17.6, 7.2, 6.6)


def falls(m, rnd):
    with using(T, POOL=8.6, BOT=-1.0):
        T.fall(m, rnd, 32.4, 31.6, 0, -1, 18.5, 6.4)
    with using(T, POOL=0.1, BOT=-1.0):
        T.fall(m, rnd, 32.6, 25.4, 0, -1, 9.2, 8.2)
    for x, y, w, d, h in ((-41.4, 27.4, 3.0, 3.4, 11.5), (-24.2, 27.6, 2.4, 2.6, 12.5), (-41.8, 33.6, 3.4, 3.6, 20.5), (-25.0, 34.0, 3.2, 3.4, 20.0), (-43.0, 21.6, 2.4, 3.0, 6.5), (-33, 38.4, 6.4, 3.4, 22.5)):
        z = -0.6
        while z < h:
            q = min(rnd.uniform(3.6, 5.6), max(h - z, 1.5))
            block(m, rnd, V(x + rnd.uniform(-0.25, 0.25), y + rnd.uniform(-0.2, 0.3), z + q / 2), (w, d, q / 2), SLATE if rnd.random() < 0.7 else TAN_D, cut=0.1, jitter=0.1)
            z += q


def pond(m, rnd):
    cx, cy, rx, ry = POND
    n = 18
    ring = lambda k, o=0.0: [V(cx + math.cos((j + o) * math.tau / n) * rx * k, cy + math.sin((j + o) * math.tau / n) * ry * k, 0.12) for j in range(n)]
    a, b, c = ring(1.04), ring(0.66, 0.5), ring(0.3)
    for i, (p, q) in enumerate(((a, b), (b, c))):
        for j in range(n):
            k = (j + 1) % n
            for t in ((p[j], p[k], q[j]), (p[k], q[k], q[j])) if i == 0 else ((p[j], p[k], q[k]), (p[j], q[k], q[j])):
                m.face(list(t), rnd.choice((GLOWP[0], GLOWP[1], GLOWP[2], WATER[1], WATER[2])), UP)
    m.face(c, GLOWP[0], UP)
    for j in range(n):                                                       # brocal de piedra, con una piedra de oro cada tanto
        g0, g1 = j * math.tau / n + 0.02, (j + 1) * math.tau / n - 0.02
        if math.sin((g0 + g1) / 2) > 0.82:
            continue
        es.hull(m, [V(cx + math.cos(t) * rx * k, cy + math.sin(t) * ry * k, h) for t in (g0, g1) for k, h in ((0.98, -0.2), (1.15, -0.2), (0.99, 0.72), (1.13, 0.72))],
                GOLD if j % 6 == 0 else TAN if j % 2 else TAN_D)
    for x, y, r in ((-36.4, 15.4, 1.05), (-30.0, 14.4, 0.85), (-28.9, 18.0, 1.0), (-35.0, 19.6, 0.8), (-31.6, 15.6, 0.6)):     # nenúfares
        u = rnd.uniform(0, 6)
        pts = [V(x, y, 0.24)] + [V(x, y, 0.24) + polar(u + 0.35 + k * (math.tau - 0.7) / 8, r) for k in range(9)]
        m.face(pts, LEAF[0], UP)
        if r > 0.9:
            for k in range(5):
                es.crystal(m, V(x, y, 0.25) + polar(k * math.tau / 5, 0.14), polar(k * math.tau / 5, 0.7, 1), 0.14, 0.7, JADE_L, JADE_L[0], sides=4)
    light(V(cx, cy - 1, 3.5), GREENL, 17, 0.9)
    light(V(cx, 27.5, 14), GREENL, 15, 0.6)


# ---------------------------------------------------------------- rincón del tesoro
def coins(m, rnd, x, y, z, n, spread):
    for k in range(n):
        a, r = rnd.uniform(0, 6.3), spread * math.sqrt(rnd.random())
        pu.coin(Paint(m, BASE), (x + r * math.cos(a), y + r * math.sin(a), z + 0.02 + 0.05 * (k % 3)), rnd.uniform(0.42, 0.6), 0.16, (rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12), a))


def chest(m, rnd, p, yaw, s):
    t = At(m, V(*p), yaw, s)
    B = lambda c, h, tone, **k: block(t, rnd, V(*c), h, tone, **{"cut": 0.12, "jitter": 0, **k})
    B((0, 0, 1.0), (2.3, 1.45, 0.95), WOOD, cut=0.06)
    for x in (-2.2, 2.2):
        for y in (-1.38, 1.38):
            B((x, y, 1.05), (0.26, 0.26, 1.08), GOLD, cut=0.2)
    for z in (0.22, 1.95):
        for y in (-1.45, 1.45):
            B((0, y, z), (2.4, 0.17, 0.2), GOLD, cut=0.25)
        for x in (-2.32, 2.32):
            B((x, 0, z), (0.17, 1.5, 0.2), GOLD, cut=0.25)
    B((0, -1.62, 1.35), (0.55, 0.16, 0.62), GOLD, cut=0.3)
    es.gem(t, V(0, -1.82, 1.35), (0.28, 0.2, 0.36), EMER, EMER_L[0])
    # tapa abierta hacia atrás: media caña con el forro verde
    n, R, hinge = 6, 1.55, V(0, 1.5, 2.15)
    tilt = Matrix.Rotation(-1.92, 3, 'X')
    q = lambda k, r, x: hinge + tilt @ (V(x, -1.5 - math.cos(math.pi * k / n) * r, math.sin(math.pi * k / n) * r * 0.85))
    for k in range(n):
        for x0, x1, trio, r in ((-2.3, 2.3, WOOD, R), (-2.42, -1.95, GOLD, R + 0.12), (1.95, 2.42, GOLD, R + 0.12), (-0.3, 0.3, GOLD, R + 0.12)):
            o = (q(k, r, 0) + q(k + 1, r, 0)) / 2 - (hinge + tilt @ V(0, -1.5, 0))
            t.face([q(k, r, x0), q(k + 1, r, x0), q(k + 1, r, x1), q(k, r, x1)], trio[k % 2], o)
        o = (q(k, 1, 0) + q(k + 1, 1, 0)) / 2 - (hinge + tilt @ V(0, -1.5, 0))
        t.face([q(k, 1.32, -2.1), q(k + 1, 1.32, -2.1), q(k + 1, 1.32, 2.1), q(k, 1.32, 2.1)], DEEPG[k % 2], -o)
    for x in (-1, 1):
        t.face([q(k, R + 0.1, x * 2.36) for k in range(n + 1)], GOLD[1], V(x, 0, 0))
        t.face([q(k, 1.32, x * 2.1) for k in range(n + 1)], DEEPG[2], V(-x, 0, 0))
        for k in range(n):
            o = tilt @ V(0, 0, -1)
            t.face([q(k, 1.32, x * 2.1), q(k + 1, 1.32, x * 2.1), q(k + 1, R + 0.12, x * 2.42), q(k, R + 0.12, x * 2.42)], GOLD[0], o)
    for k in (0, n):
        o = tilt @ V(0, 0, -1)
        t.face([q(k, 1.32, -2.1), q(k, 1.32, 2.1), q(k, R + 0.12, 2.42), q(k, R + 0.12, -2.42)], GOLD[0], o)
    for k in range(17):                                                      # esmeraldas gordas
        a, r = k * 2.39996, 0.26 * math.sqrt(k)
        c = V(math.cos(a) * r * 1.75, math.sin(a) * r * 1.02, 2.35 + 0.75 * (1 - (r / 1.1) ** 2))
        u = rnd.uniform(0.44, 0.6)
        es.lathe(t, [(0.0, -u), (u, -u * 0.1), (u * 0.62, u * 0.62), (0, u * 0.66)], [(EMER[1], EMER[2], EMER[2]), EMER if k % 3 else JADE_L, EMER_L], 6, rnd.random(), at=c)


def treasure(m, rnd):
    x, y = -32.6, 2.6
    block(m, rnd, V(x, y, 0.35), (4.7, 5.0, 0.42), SLATE, cut=0.2, jitter=0.03)
    block(m, rnd, V(x, y, 1.05), (4.1, 4.4, 0.36), TAN, cut=0.2, jitter=0.03)
    for s in (-1, 1):
        block(m, rnd, V(x + 4.05, y + s * 2.6, 1.05), (0.24, 1.5, 0.42), GOLD, cut=0.2, jitter=0)
    chest(m, rnd, (x - 0.4, y, 1.4), math.pi / 2, 1.25)
    coins(m, rnd, x + 3.0, y - 2.2, 1.42, 9, 1.0)
    coins(m, rnd, x + 2.8, y + 2.7, 1.42, 7, 0.9)
    coins(m, rnd, -27.4, -0.6, 0.1, 6, 1.1)
    gems(m, rnd, V(x - 0.4, y + 4.9, 0.4), 3.6, 6)
    gems(m, rnd, V(x + 0.4, y - 5.1, 0.4), 3.0, 5)
    # columnas rotas y tambores caídos
    column(m, rnd, -37.6, -4.6, 0, 7.4, 1.2, True)
    column(m, rnd, -36.8, -13.2, 0, 4.6, 1.2, True)
    for x0, y0, a in ((-31.4, -8.6, 0.5), (-28.6, -7.4, 0.9)):
        d = V(math.cos(a), math.sin(a), 0)
        es.rod(m, V(x0, y0, 1.05) - d * 1.2, V(x0, y0, 1.05) + d * 1.2, 1.15, 1.15, TAN, sides=8, cap=(True, True))
        es.rod(m, V(x0, y0, 1.05) - d * 0.2, V(x0, y0, 1.05) + d * 0.2, 1.24, 1.24, GOLD, sides=8, cap=(True, True))
    vine(m, rnd, V(-36.6, -5.4, 6.8), 5.0, V(0.6, -0.8, 0), 1.1)
    light(V(-27.5, 2, 6), AMBER, 14, 0.6)


# ---------------------------------------------------------------- piedra del sol, al fondo del camino
def sun_stone(m, rnd):
    c, y = V(0, -42.0, 7.0), -42.0
    block(m, rnd, V(0, y, 0.5), (7.4, 2.7, 0.65), SLATE, cut=0.2, jitter=0.03)
    block(m, rnd, V(0, y + 0.2, 1.4), (5.6, 2.2, 0.45), GOLD, cut=0.25, jitter=0)
    face = (-math.pi / 2, 0, 0)
    disc = lambda yy, r, h, trio, n: pu.disc(m, V(c.x, yy, c.z), r, h, trio, n, face)
    disc(y - 1.0, 5.6, 2.0, TAN, 20)
    es.hoop(m, V(0, y + 1.0, c.z), N, 5.1, 0.22, 0.36, GOLD, GOLD, 20)
    disc(y + 0.9, 3.75, 0.34, JADE, 16)
    es.hoop(m, V(0, y + 1.2, c.z), N, 3.6, 0.2, 0.26, GOLD, GOLD, 16)
    for k in range(12):                                                      # signos tallados alrededor
        a = k * math.tau / 12
        d, u = V(math.cos(a), 0, math.sin(a)), V(-math.sin(a), 0, math.cos(a))
        p = V(0, y + 1.0, c.z) + d * 4.4
        if k % 3 == 0:
            es.gem(m, p + N * 0.1, (0.42, 0.3, 0.42), EMER, EMER_L[0])
        else:
            strip(m, p - d * 0.28 - u * 0.4, p - d * 0.28 + u * 0.4, 0.2, TAN_D, N, 0.12)
            strip(m, p + d * 0.24 - u * 0.4, p + d * 0.24 + u * 0.4, 0.2, TAN_D, N, 0.12)
    for k in range(8):
        a = k * math.tau / 8 + math.pi / 8
        d = V(math.cos(a), 0, math.sin(a))
        strip(m, V(0, y + 1.24, c.z) + d * 2.0, V(0, y + 1.24, c.z) + d * 3.0, 0.28, JADE_L, N, 0.12)
    rhombus(m, V(0, y + 1.26, c.z), X, N, 1.9)
    for s in (-1, 1):
        column(m, rnd, s * 8.6, -41.4, 0, 10.4 if s > 0 else 7.0, 1.2, s < 0)
        fire(m, rnd, s * 7.4, -35.8, 0.05, 1.0, 1.7, lit=s < 0)
        gems(m, rnd, V(s * 5.4, -39.4, 0), 2.8, 5)
        bush(m, rnd, V(s * 8.0, -38.6, 0), 2.1, N, 7)
        vine(m, rnd, V(s * 3.4, y + 1.4, c.z + 4.3), 5.5, N, 1.1)
    bush(m, rnd, V(0.8, y + 0.3, c.z + 5.4), 2.2, N, 8)
    light(V(0, -34, 10), SUNNY, 14, 0.2)


# ---------------------------------------------------------------- ruinas sueltas
def ruins(m, rnd):
    for x, y, yaw, keep in ((33.6, -21.5, -math.pi / 2 + 0.35, (0, 1, 2, 5, 6)), (-33.0, -25.0, math.pi / 2 - 0.4, (0, 1, 4, 5, 6))):
        R = Matrix.Rotation(yaw, 3, 'Z')
        for s in (-1, 1):
            p = V(x, y, 0) + R @ V(s * 4.6, 0, 0)
            column(m, rnd, p.x, p.y, 0, 9.0, 1.15)
            bush(m, rnd, p + V(0, 0, 9.0), 1.9, None, 7)
            vine(m, rnd, p + R @ V(s * 0.4, -1.5, 8.4), 6.0, R @ S_, 1.1)
        ring_arch(m, (x, y, 9.0), 3.6, 5.5, 0.95, 7, keep, 0.85, R)
        for k in range(4):                                                   # dovelas caídas
            q = V(x, y, 0.55) + R @ V(rnd.uniform(-3, 3), rnd.uniform(-4.4, -1.8), 0)
            block(m, rnd, q, (rnd.uniform(0.8, 1.2), 0.8, 0.65), TAN if k % 2 else TAN_D, rot=(rnd.uniform(-0.3, 0.3), rnd.uniform(-0.2, 0.2), rnd.uniform(0, 3)), cut=0.16, jitter=0.05)
        gems(m, rnd, V(x, y, 0) + R @ V(0, 1.6, 0), 4.0, 6)
    column(m, rnd, 37.4, 1.6, 0, 6.2, 1.2, True)
    for x, y in ((38.0, 6.8), (36.4, -11.5)):
        block(m, rnd, V(x, y, 0.8), (1.5, 1.4, 1.0), TAN_D, rot=(0, 0, x), cut=0.14, jitter=0.05)
        gems(m, rnd, V(x, y, 1.7), 2.6, 5)


BUSHES = [(-23.2, 26.4, 2.4), (23.6, 23.2, 1.9), (-27.4, -14.6, 2.6), (28.4, -12.4, 2.6), (27.6, -30.5, 2.8), (-27.0, -31.6, 2.8), (13.2, -30.2, 2.4), (-13.0, -30.6, 2.4), (35.6, 11.4, 2.4), (36.4, 23.2, 2.2),
          (-25.8, 11.6, 2.0), (-39.4, 13.0, 2.4), (-39.0, 22.0, 2.4), (24.4, -5.0, 1.8), (-38.0, -19.4, 2.4), (38.4, -29.5, 2.6), (20.6, -36.8, 2.6), (-21.0, -37.2, 2.6), (33.0, -4.4, 2.2), (-26.2, -24.0, 2.0)]
GEMS = [(31.0, -8.0, 3.8), (-29.2, -17.8, 3.4), (23.4, -33.4, 4.4), (-23.4, -34.0, 4.6), (35.0, 16.2, 3.6), (-25.0, 23.4, 3.2), (12.0, -35.6, 3.0), (-11.8, -36.2, 3.0), (38.0, -36.0, 5.0), (-37.6, -36.0, 5.2), (-39.4, 10.6, 3.0)]


def plants(m, rnd):
    for x, y, s in BUSHES:
        bush(m, rnd, V(x, y, -0.1), s, None, 9)
    for x, y, s in GEMS:
        gems(m, rnd, V(x, y, -0.1), s, 6)
        block(m, rnd, V(x + s * 0.32, y - s * 0.22, 0.2), (0.8, 0.7, 0.5), SLATE, rot=(0, 0, x), cut=0.2, jitter=0.08)
    done = []
    while len(done) < 15:                                                    # lianas del techo
        x, y = rnd.uniform(-38, 38), rnd.uniform(-38, 36)
        if (abs(x) < 15 and y > -36) or (abs(x) < 25 and y > 8) or any((x - a) ** 2 + (y - b) ** 2 < 80 for a, b in done) or (x > 20 and y > 18) or (x < -24 and y > 10):
            continue
        done.append((x, y))
        vine(m, rnd, V(x, y, g.under(x, y) + 0.3), rnd.uniform(6, 11), S_, 1.35)


def inlay(m, rnd):
    """Rombos de oro y jade en el piso, delante y detrás del pozo."""
    for y in (15.25, -15.25):
        w, h, z = 5.2, 2.15, 0.03
        q = [V(w, y, z), V(0, y + h, z), V(-w, y, z), V(0, y - h, z)]
        k = lambda f: [V(p.x * f, y + (p.y - y) * f, z + 0.004) for p in q]
        a, b, c = k(1.0), k(0.62), k(0.34)
        for i in range(4):
            j = (i + 1) % 4
            strip(m, a[i], a[j], 0.42, GOLD, UP, 0.07)
            m.face([a[i], a[j], b[j], b[i]], SLATE[0] if i % 2 else SLATE[1], UP)
            m.face([b[i], b[j], c[j], c[i]], JADE[0] if i % 2 else JADE[1], UP)
            strip(m, b[i], b[j], 0.2, GOLD, UP, 0.06)
        m.face(c, JADE_L[0], UP)


def cargo(m, rnd):
    """Bloques de jade, un ídolo chico de oro y esmeraldas en el vagón."""
    for x, y, z, a in ((-0.7, -1.4, 3.0, 0.2), (0.75, -1.2, 3.0, -0.3), (-0.6, 1.5, 3.0, 0.5), (0.0, -1.3, 4.0, 0.9)):
        block(m, rnd, V(x, y, z), (0.72, 0.72, 0.6), JADE if z < 3.5 else JADE_L, rot=(0, 0, a), cut=0.2, jitter=0.03)
    gems(m, rnd, V(0.6, 0.5, 2.6), 2.8, 6)
    gems(m, rnd, V(0.7, 1.9, 2.6), 1.8, 5)
    block(m, rnd, V(-0.6, 0.2, 3.1), (0.6, 0.6, 0.7), GOLD, cut=0.2, jitter=0)


def bucket(m, rnd):
    p1.bucket(Paint(m, BASE), rnd)


# ---------------------------------------------------------------- armado
g.OUTCROPS = [(-38.5, -30.0, 3.6, 3.6), (38.0, -14.5, 3.2, 3.4)]
g.STONES = [(27.8, -20.5, 1.1), (-28.5, -21.5, 1.2), (28.0, -25.5, 1.2), (-26, -27.5, 1.0), (17.5, -31.5, 1.2), (-18, -32, 1.3), (33.4, 13.8, 1.0)]
g.SPIKES = []
CART = c3.CART
FIRES = [(-12.6, 22.0), (12.6, 22.0), (-22.6, 21.8), (26.3, -22.8), (-26.3, -12.0), (-4.9, -29.5), (4.9, -29.5), (25.2, 9.6)]
CRATES = [(37.2, 20.0, -0.1, 0.3), (-28.0, 9.4, 0.05, 0.2)]
BARRELS = [(34.6, 21.8, -0.1), (-36.6, 9.8, 0.05)]


def ground(m, rnd):
    with using(g, RIM=SLATE_D, MOSS=LEAF_D):
        g.ground(m, rnd)


def vault(m, rnd):
    with using(g, RIM=SLATE_D, ROCK=NIGHT):
        with using(en, TEMPLE_D=NIGHT):
            g.vault(m, rnd)


def hanging(m, rnd):
    with using(g, RIM=SLATE_D, ROCK=NIGHT):
        g.hanging(m, rnd)


def material(folder):
    """Las cuatro imágenes de la paleta, en su cuadrícula de 16 x 8."""
    cells = T.en.CELLS
    assert len(cells) <= 128, len(cells)
    full = [(*c, T.bov.METAL.get(i, 0)) for i, c in enumerate(cells)]
    en.CELLS = full
    imgs = [en.image(n + "Ruinas6", pick, folder, n != "Paleta") for n, pick in (("Paleta", lambda c: c[0]), ("Mascara", lambda c: (c[1],) * 3), ("Rugosidad", lambda c: (c[2],) * 3),
                                                                               ("Metal", lambda c: (c[3],) * 3))]
    mt = T.bov.material(*imgs)
    mt.name = "Ruinas6_Mat"
    for n in mt.node_tree.nodes:
        if n.type == 'MATH':
            n.inputs[1].default_value = 1.2
    return mt


class Scene:
    def __init__(self, folder):
        self.folder = folder
        self.kit, self.ref = (bpy.data.collections.new(n) for n in ("KIT", "REF"))
        for c in (self.kit, self.ref):
            bpy.context.scene.collection.children.link(c)
        self.mat = material(folder)

    def finish(self, m, name):
        me = m.finish(name)
        me.materials.append(self.mat)
        return me

    def mesh(self, name, make, seed=1):
        m = en.Mesh()
        make(m, random.Random(seed))
        return self.finish(m, name)

    put = p1.Scene.put


def build(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    LIGHTS.clear()
    sc = Scene(folder)
    walls, _, _ = ca.build(folder, sc.kit)
    for ob in walls:
        ob.name = ob.data.name = ob.name.replace("Can_Tramo", "P6_Pared")
        ob.data.materials.clear()
        ob.data.materials.append(sc.mat)
        ob.data.transform(Matrix.Scale(g.WS, 4))
        ob.location *= g.WS
        ob.location.z = -0.3
    for name, make, seed in (("Tablado", painted(p1.deck, STONE_DECK), 3), ("Brocal", painted(p1.shaft, STONE_PIT), 4), ("Losas", painted(g.paths, PATH), 5), ("Rombos", inlay, 6),
                             ("Tunel", painted(p1.tunnel, TUNNEL), 10), ("Via", painted(p1.rails, BASE), 11), ("Balde", bucket, 8), ("Polea", crane, 9),
                             ("Techo", vault, 21), ("Estalactitas", hanging, 22), ("Suelo", ground, 23), ("Rocas", g.boulders, 12),
                             ("Arco", gate, 31), ("Fronton", header, 32), ("ArcoPlantas", gate_green, 33), ("Sala", hall, 34), ("Idolos", idols, 35), ("Muros", flank, 36),
                             ("Pilastras", pilasters, 37), ("Cascada", falls, 38), ("Estanque", pond, 39), ("Tesoro", treasure, 40), ("PiedraSol", sun_stone, 41), ("Ruinas", ruins, 42),
                             ("Plantas", plants, 43)):
        sc.put(sc.mesh("P6_" + name, make, seed))
    parts = [en.Mesh() for _ in range(3)]
    towers(parts[:2], parts[2], random.Random(44))
    for m, name in zip(parts, ("Bloques1", "Bloques2", "BloquesPlantas")):
        sc.put(sc.finish(m, "P6_" + name))
    sc.put(sc.mesh("P6_Gema", jewel, 1), (0, HY, 8.4))
    sc.put(sc.mesh("P6_Vagon", painted(c3.cart, BASE), 1), CART)
    sc.put(sc.mesh("P6_Carga", cargo, 1), CART)
    fr = sc.mesh("P6_Brasero", lambda m, r: T.brazier(m, r, V(0, 0, 0), 1.0, 2.0), 50)
    for x, y in FIRES:
        sc.put(fr, (x, y, 0.0), 0)
        light(V(x, y, 5.4), AMBER, 15, 1.0)
    va.LOW, va.HIGH = 0.75, 2.95
    posts = [sc.mesh("P6_Pilar_Linterna", lambda m, r: va.post_lantern(Paint(m, FENCE))), sc.mesh("P6_Pilar_Esmeralda", lambda m, r: post_gem(m))]
    seg = sc.mesh("P6_Baranda", lambda m, r: va.segment(Paint(m, FENCE)))
    for k in range(4):
        a = -k * math.pi / 2
        turn = Matrix.Rotation(a, 3, 'Z')
        for i in range(4):
            x = -2 * p1.PITCH + i * p1.PITCH
            sc.put(posts[i % 2], turn @ V(x, p1.RAIL, 0.24), a)
            sc.put(seg, turn @ V(x + p1.PITCH / 2, p1.RAIL, 0.24), a, (p1.PITCH / va.SPAN, 1, 1))
    for name, make, places in (("P6_Caja", painted(p1.crate, BASE), CRATES), ("P6_Barril", painted(p1.barrel, BASE), [(*b, b[0] * 1.7) for b in BARRELS])):
        me = sc.mesh(name, make)
        for x, y, z, a in places:
            sc.put(me, (x, y, z), a)
    p1.reference(sc)
    for o in list(sc.ref.objects):
        if not o.name.startswith("REF_Fondo"):
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.update()
    return sc


def post_gem(m):
    va.pillar(Paint(m, FENCE))
    es.crystal(m, V(0, 0, 3.98), UP, 0.36, 1.4, EMER, EMER_L[0], sides=6, spin=0.3)
    for a, r, ln in ((0.9, 0.17, 0.75), (3.0, 0.18, 0.8), (5.0, 0.16, 0.66)):
        es.crystal(m, polar(a, 0.14, 3.98), polar(a, 0.6, 1), r, ln, EMER, EMER_L[0], sides=5, spin=a)


SHOTS = {"frente": ((0, -31, 12.5), (0, 12, 8.6), 58), "atras": ((0, 18, 12), (0, -20, 6), 65), "arco": ((0, -9, 9.5), (0, 26, 11.0), 56), "cascada": ((-8, 2, 9), (-32, 24, 8.5), 62),
         "tesoro": ((-15, -9, 8), (-32, 2.5, 3.2), 52), "tunel": ((6, -4, 9), (29, 24, 8), 60), "piedra": ((5, -17, 8), (-0.5, -40, 5.8), 58), "aerea": ((52, -66, 78), (0, 2, 0), 48),
         "boca": ((25, 12, 7), (29.5, 30, 6), 50), "ruinas": ((-6, 6, 9), (33, -20, 5), 60)}


def shoot(sc, names):
    s = bpy.context.scene
    s.world = bpy.data.worlds.new("Cueva")
    s.world.use_nodes = True
    bg = next(n for n in s.world.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.66, 0.62, 0.7, 1), 0.6

    def lamp(kind, loc, color, power, **k):
        ld = bpy.data.lights.new("L", kind)
        ld.color, ld.energy = [(c / 255) for c in color], power
        for a, v in k.items():
            setattr(ld, a, v)
        lo = bpy.data.objects.new("L", ld)
        lo.location = loc
        s.collection.objects.link(lo)
        return lo
    for x, y, z, col, rng, br in LIGHTS:
        lamp('POINT', (x, y, z), col, br * rng * rng * 4.2, use_custom_distance=True, cutoff_distance=rng * 1.6, shadow_soft_size=0.6, specular_factor=0.15)
    sun = lamp('SUN', (0, 0, 60), (255, 226, 190), 1.8, use_shadow=False, specular_factor=0.3)
    sun.rotation_euler = (math.radians(42), math.radians(-18), 0)
    mk = bpy.data.materials.new("Haz")                                       # haz de luz de la sala (en el juego: Beam)
    mk.use_nodes = True
    nt = mk.node_tree
    nt.nodes.clear()
    o, mix, tr, em = (nt.nodes.new(t) for t in ('ShaderNodeOutputMaterial', 'ShaderNodeMixShader', 'ShaderNodeBsdfTransparent', 'ShaderNodeEmission'))
    em.inputs[0].default_value, mix.inputs[0].default_value = (1, 0.88, 0.6, 1), 0.10
    nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], o.inputs[0])
    mk.surface_render_method = 'BLENDED'
    for r in (1.6, 2.6):
        bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=r * 1.5, radius2=r * 0.6, depth=24, end_fill_type='NOTHING', location=(2.6, HY + 1, 14), rotation=(0.1, 0.3, 0))
        h = bpy.context.active_object
        h.data.materials.append(mk)
        h.visible_shadow = False
    cam = bpy.data.objects.new("Camara", bpy.data.cameras.new("Camara"))
    s.collection.objects.link(cam)
    s.camera = cam
    cam.data.sensor_fit = 'VERTICAL'
    s.render.engine = 'BLENDER_EEVEE'
    s.eevee.taa_render_samples = 24
    s.eevee.shadow_step_count, s.eevee.shadow_pool_size = 6, '512'
    s.render.resolution_x, s.render.resolution_y = 1600, 900
    s.view_settings.view_transform = 'Standard'
    top = [o for o in sc.kit.objects if o.data.name in ("P6_Techo", "P6_Estalactitas")]
    for name in names:
        t0 = time.time()
        pos, look, fov = SHOTS[name]
        for o in top:
            o.hide_render = name == "aerea"
        cam.location, cam.data.angle_y = pos, math.radians(fov)
        cam.rotation_euler = (Vector(look) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
        s.render.filepath = os.path.join(sc.folder, "Entrada6_" + name + ".png")
        bpy.ops.render.render(write_still=True)
        print("IMAGEN", name, round(time.time() - t0))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    out = os.path.abspath(args[0])
    os.makedirs(out, exist_ok=True)
    made = [a[6:] for a in args if a.startswith("abrir=")]                    # vistas de una escena ya guardada, sin construirla otra vez
    if made:
        bpy.ops.wm.open_mainfile(filepath=os.path.abspath(made[0]))
        LIGHTS[:] = [(x, y, z, tuple(c), r, b) for x, y, z, c, r, b in json.loads(bpy.context.scene["luces"])]
        scene = types.SimpleNamespace(folder=out, kit=bpy.data.collections["KIT"], ref=bpy.data.collections["REF"])
    else:
        t0 = time.time()
        scene = build(out)
        bpy.context.scene["luces"] = json.dumps(LIGHTS)
        print("CELDAS", len(T.en.CELLS), "LUCES", len(LIGHTS), "SEGUNDOS", round(time.time() - t0))
    if "sinrevisar" not in args:
        g.check(scene)
    pick = [a.split("=")[1].split(",") for a in args if a.startswith("tomas=")]
    if "render" in args:
        shoot(scene, pick[0] if pick else list(SHOTS))
    if "guardar" in args:
        for img in bpy.data.images:
            if img.source == 'FILE' and not img.packed_file and os.path.exists(bpy.path.abspath(img.filepath)):
                img.pack()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "Pozo06_Entrada.blend"), compress=True)
    if "export" in args:
        p1.export(scene, out, "P6_", "Entrada6")
