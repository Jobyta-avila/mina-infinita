"""Puestos de Vender y Mejoras, a juego con la fuente y los faroles: Puesto_Vender, Vender_Balanza, Puesto_Mejoras, Mejoras_Brasas.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-jardin.py):
    blender -b copia.blend -P tools/blender-puestos.py -- <carpeta de salida> [export]
Escribe PaletaPuestos.png, MascaraPuestos.png y RugosidadPuestos.png; con "export", también Puestos_Kit.fbx.

1 unidad = 1 stud, frente hacia -Y. Origen de los puestos y de las brasas en el centro de la base, a ras del suelo; el de la
balanza, en el eje de la barra, que va en BALANZA sobre el puesto. Letrero: centro de la cara del panel en LETRERO, de PANEL.
Ver "Diseño técnico - Puestos de Vender y Mejoras nuevos".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Euler, Matrix, Vector

_spec = importlib.util.spec_from_file_location("jardin", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-jardin.py"))
ja = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ja)
fu, cv, ar, polar, UP, lathe, shade = ja.fu, ja.cv, ja.ar, ja.polar, ja.UP, ja.lathe, ja.shade

_f0, _f1, _j3 = ja.PALETTE[0], ja.PALETTE[1], ja.PALETTE[3]
PALETTE = [  # (color, brillo, rugosidad)
    _f0[:6] + [((255, 214, 92), 235, 80), _f0[7]],           # piedra x4 | escalón x2 | llama clara | dorado
    _f1,                                                     # roca x3 | dorado claro y oscuro | cobre, oro, esmeralda
    # madera: clara, media, oscura | verde: claro, oscuro | crema: clara, sombra | pizarra media
    [((186, 128, 78), 0, 210), ((146, 94, 56), 0, 215), ((100, 62, 42), 0, 225), ((52, 168, 96), 0, 200),
     ((32, 118, 74), 0, 215), ((255, 242, 214), 0, 200), ((222, 202, 170), 0, 210), ((66, 92, 142), 0, 200)],
    _j3[:7] + [((98, 130, 182), 0, 190)],                    # cristal x4 | hierro x2 | vidrio encendido | pizarra clara
]
STONE, ROCK, GOLD, STEP, IRON, JOINT = fu.STONE, fu.ROCK, fu.GOLD, fu.STEP, ja.IRON, fu.JOINT
WOOD, GREEN, CREAM = ((2, 0), (2, 1), (2, 2)), ((2, 3), (2, 3), (2, 4)), ((2, 5), (2, 5), (2, 6))
SLATE = ((3, 7), (2, 7), (2, 7))
STEEL = (ROCK[0], ROCK[0], IRON[2])
BRIGHT = (STONE[1], STONE[2], JOINT)          # acero pulido
FLAME, GLASS, EMERALD, EMBER, NUGGET = (0, 6), (3, 6), (1, 7), (1, 5), (1, 6)
COPPER = EMBER
Q = math.sqrt(2)
TOPS = lambda t: (t[0],) * 3
FRONT = Vector((0, -1, 0))

FLOOR = 0.42
BALANZA = Vector((0, -1.62, 4.98))
PANEL = (5.6, 1.3)
LETRERO = Vector((0, -1.62, 7.35))


class At:
    """Dibuja en `m` a través de una matriz (para girar o acostar piezas)."""
    def __init__(self, m, pos=(0, 0, 0), rot=(0, 0, 0)):
        self.m, self.mat = m, Matrix.Translation(Vector(pos)) @ Euler(rot).to_matrix().to_4x4()
        self.turn = self.mat.to_3x3()

    def face(self, points, tone, toward):
        return self.m.face([self.mat @ p for p in points], tone, self.turn @ toward)


def box(m, c, size, tones, bevel=0.0, top=None, bottom=False, rot=None):
    """Caja; `bevel` corta el canto de arriba y `top` es cuánto se encoge arriba en x, y."""
    c = Vector(c)
    turn = Euler(rot).to_matrix() if rot else Matrix.Identity(3)
    w, d, h = (s / 2 for s in size)
    tx, ty = top or (0, 0)
    ring = lambda x, y, z: [c + turn @ Vector(p) for p in ((-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z))]
    rings = [ring(w, d, -h), ring(w - tx, d - ty, h - bevel)]
    if bevel:
        rings.append(ring(w - tx - bevel, d - ty - bevel, h))
    for k in range(len(rings) - 1):
        for s, out in enumerate((FRONT, Vector((1, 0, 0)), -FRONT, Vector((-1, 0, 0)))):
            j = (s + 1) % 4
            o = turn @ (out + UP * (0.9 if k else 0))
            m.face([rings[k][s], rings[k][j], rings[k + 1][j], rings[k + 1][s]], tones[0] if k else shade(tones, o), o)
    m.face(rings[-1], shade(tones, turn @ UP), turn @ UP)
    if bottom:
        m.face(rings[0], tones[2], turn @ -UP)


def bar(m, a, b, r, tones, sides=4):
    """Barra entre dos puntos, sin tapas."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = (d.cross(UP) if abs(d.z) < 0.9 else d.cross(Vector((1, 0, 0)))).normalized()
    v = d.cross(u)
    off = [(u * math.cos(t) + v * math.sin(t)) * r for t in ((k + 0.5) * math.tau / sides for k in range(sides))]
    for k in range(sides):
        j = (k + 1) % sides
        o = off[k] + off[j]
        m.face([a + off[k], a + off[j], b + off[j], b + off[k]], shade(tones, o), o)


def disc(m, pos, r, h, tones, sides=8, rot=(0, 0, 0), spin=0.0):
    lathe(At(m, pos, rot), [(r, 0), (r, h), (0, h)], [tones, TOPS(tones)], sides, spin)


def nugget(m, c, s, tone, rnd):
    """Mineral de cinco caras con punta; `tone` es una celda o un trío."""
    c, g = Vector(c), rnd.uniform(0, 6)
    ring = [c + polar(g + k * math.tau / 5, s * rnd.uniform(0.85, 1.15), s * 0.25) for k in range(5)]
    foot = [Vector((p.x * 0.8 + c.x * 0.2, p.y * 0.8 + c.y * 0.2, c.z - s * 0.1)) for p in ring]
    tip = c + Vector((rnd.uniform(-0.2, 0.2) * s, rnd.uniform(-0.2, 0.2) * s, s * 1.25))
    for k in range(5):
        j = (k + 1) % 5
        side = ring[k] + ring[j] - c * 2
        side.z = 0
        for pts, out in (([ring[k], ring[j], tip], side + UP * s * 0.8), ([foot[k], foot[j], ring[j], ring[k]], side - UP * s * 0.2)):
            m.face(pts, tone if isinstance(tone[0], int) else shade(tone, out), out)


def base(m):
    """Plataforma de piedra de dos niveles, con las esquinas cortadas."""
    def stack(levels, tones):
        rings = [[Vector((x, y, z)) for x, y in ((-w + c, -d), (w - c, -d), (w, -d + c), (w, d - c), (w - c, d), (-w + c, d), (-w, d - c),
                                                (-w, -d + c))] for w, d, c, z in levels]
        for a, b, t in zip(rings, rings[1:], tones):
            for k in range(8):
                j = (k + 1) % 8
                e = a[j] - a[k]
                n = Vector((e.y, -e.x, 0)).normalized()
                m.face([a[k], a[j], b[j], b[k]], shade(t, n), n + UP * 0.3)
        m.face(rings[-1], tones[-1][0], UP)
    stack([(4.4, 2.7, 0.6, 0), (4.4, 2.7, 0.6, 0.16), (4.3, 2.6, 0.58, 0.24)], [STEP, TOPS(STEP)])
    stack([(4.12, 2.42, 0.52, 0.24), (4.12, 2.42, 0.52, 0.36), (4.06, 2.36, 0.5, FLOOR)], [STONE, (STONE[1],) * 3])


def post(m, x, y, top):
    """Poste de madera sobre pie de piedra, con anillos dorados."""
    sq = lambda prof, tones: lathe(m, [(r * Q, z) for r, z in prof], tones, 4, math.pi / 4, Vector((x, y, 0)))
    sq([(0.36, FLOOR), (0.3, 1.0), (0.3, 1.06), (0.1, 1.06)], [STONE, STONE, TOPS(STONE)])
    sq([(0.24, 1.06), (0.24, 1.22), (0.17, 1.22)], [GOLD, TOPS(GOLD)])
    sq([(0.17, 1.2), (0.17, top)], [WOOD])
    sq([(0.17, top - 0.62), (0.24, top - 0.56), (0.24, top - 0.4), (0.17, top - 0.34)], [GOLD] * 3)


def lantern(m, x, y, z):
    """Farolito colgado, como los de la plaza; z es de donde cuelga."""
    at = Vector((x, y, z))
    bar(m, at, at - UP * 0.2, 0.035, IRON, 3)
    hexa = lambda prof, tones: lathe(m, prof, tones, 6, 0, at)
    hexa([(0.3, -0.46), (0.06, -0.18)], [IRON])
    hexa([(0.18, -0.46), (0.3, -0.46)], [TOPS(GOLD)])
    hexa([(0.17, -0.94), (0.24, -0.46)], [(GLASS,) * 3])
    hexa([(0.0, -1.08), (0.2, -1.02), (0.2, -0.94), (0.1, -0.94)], [GOLD, GOLD, TOPS(GOLD)])


def sign(m, panel_tones, emblem):
    """Letrero enmarcado con remates y emblema. La cara del panel queda en LETRERO."""
    (w, h), (x, y, z) = PANEL, LETRERO
    box(m, (x, y + 0.12, z), (w, 0.24, h), panel_tones)
    for s in (-1, 1):
        box(m, (x, y + 0.08, z + s * (h / 2 + 0.1)), (w + 0.4, 0.44, 0.2), GOLD, 0.05, bottom=True)
        box(m, (x + s * (w / 2 + 0.1), y + 0.08, z), (0.2, 0.44, h), GOLD)
        bar(m, (x + s * 2.2, y + 0.22, z - h / 2 - 0.1), (x + s * 2.2, y + 0.22, z - h / 2 - 0.85), 0.13, WOOD)
        lathe(m, [(0.16, 0), (0.22, 0.12), (0.0, 0.55)], [GOLD, GOLD], 6, 0, Vector((x + s * (w / 2 + 0.1), y + 0.08, z + h / 2 + 0.2)))
    emblem(m, Vector((x, y + 0.05, z + h / 2 + 0.2)))


ROOF_Y, ROOF_Z = (-1.55, 2.5), (5.78, 6.75)   # borde de adelante y de atrás del techo
roof_z = lambda y: ROOF_Z[0] + (y - ROOF_Y[0]) / (ROOF_Y[1] - ROOF_Y[0]) * (ROOF_Z[1] - ROOF_Z[0])


def awning(m):
    n, half, t = 9, 4.35, 0.14
    (y0, y1), (z0, z1) = ROOF_Y, ROOF_Z
    up = Vector((0, -(z1 - z0), y1 - y0))
    v = lambda x, y, z: Vector((x, y, z))
    for k in range(n):
        a, b = -half + k * 2 * half / n, -half + (k + 1) * 2 * half / n
        c = GREEN if k % 2 == 0 else CREAM
        m.face([v(a, y0, z0), v(b, y0, z0), v(b, y1, z1), v(a, y1, z1)], c[0], up)
        m.face([v(a, y0, z0 - t), v(b, y0, z0 - t), v(b, y1, z1 - t), v(a, y1, z1 - t)], c[2], -up)
        for y, z, s in ((y0, z0, -1), (y1, z1, 1)):                          # faldón con ondas, por las dos caras
            for inset, tone, out in ((0.1, c[0] if s < 0 else c[2], s), (0.08, c[2], -s)):
                d = y + s * inset
                m.face([v(b, y, z), v(a, y, z), v(a, d, z - 0.1), v(b, d, z - 0.1)], tone, v(0, out, out * s))
                m.face([v(b, d, z - 0.1), v(a, d, z - 0.1), v(a, d, z - 0.42), v(a + 0.2, d, z - 0.66), v(b - 0.2, d, z - 0.66),
                        v(b, d, z - 0.42)], tone, v(0, out, 0))
    for s in (-1, 1):                                                        # costados
        for x, tone, out in ((s * half, GREEN[0 if s > 0 else 2], s), (s * (half - 0.02), GREEN[2], -s)):
            m.face([v(x, y0, z0), v(x, y1, z1), v(x, y1, z1 - 0.4), v(x, y0, z0 - 0.42)], tone, v(out, 0, 0))


def coin(m, pos, r, h, rot):
    """Moneda grande con el centro hundido y un rombo."""
    disc(m, pos, r, h, GOLD, 10, rot)
    t = At(m, pos, rot)
    t.face([polar(s * math.tau / 10, r * 0.78, h + 0.015) for s in range(10)], GOLD[1], UP)
    t.face([Vector((x * r * 0.4, y * r * 0.55, h + 0.03)) for x, y in ((0, -1), (1, 0), (0, 1), (-1, 0))], GOLD[0], UP)


def coins(m, x, y, z, n, rnd, r=0.17):
    for k in range(n):
        disc(m, (x + rnd.uniform(-0.03, 0.03), y + rnd.uniform(-0.03, 0.03), z + k * 0.085), r, 0.08,
             GOLD if k % 2 else (GOLD[1], GOLD[1], GOLD[2]), 6, spin=k)


def sack(m, x, y, z, s):
    at = Vector((x, y, z))
    lathe(m, [(0.42 * s, 0), (0.56 * s, 0.28 * s), (0.5 * s, 0.68 * s), (0.24 * s, 0.94 * s)], [CREAM] * 3, 7, x, at)
    lathe(m, [(0.24 * s, 0.94 * s), (0.27 * s, 1.0 * s), (0.22 * s, 1.06 * s)], [GOLD] * 2, 7, x, at)
    lathe(m, [(0.2 * s, 1.04 * s), (0.36 * s, 1.26 * s), (0.0, 1.16 * s)], [CREAM, (CREAM[2],) * 3], 7, x, at)


TOP = 2.98            # cara de arriba del mostrador


def counter(m):
    y, w, d, top = -1.62, 4.9, 1.3, 2.62
    box(m, (0, y, (FLOOR + top) / 2), (w - 0.3, d - 0.2, top - FLOOR), STONE)
    f = y - (d - 0.2) / 2
    box(m, (0, y, FLOOR + 0.14), (w, d, 0.28), STEP, 0.06)
    for x in (-(w - 0.5) / 2, (w - 0.5) / 2):                                # pilastras
        box(m, (x, y, (FLOOR + top) / 2), (0.56, d - 0.02, top - FLOOR), STONE)
    box(m, (0, f - 0.02, 1.62), (3.3, 0.1, 1.3), GREEN)                      # paño verde con marco
    for s in (-1, 1):
        box(m, (0, f - 0.05, 1.62 + s * 0.69), (3.54, 0.16, 0.12), GOLD, bottom=True)
        box(m, (s * 1.71, f - 0.05, 1.62), (0.12, 0.16, 1.3), GOLD)
        box(m, (s * 1.08, f - 0.1, 1.62), (0.26, 0.06, 0.26), GOLD, rot=(0, math.pi / 4, 0), bottom=True)
    coin(m, (0, f - 0.07, 1.62), 0.5, 0.12, (math.pi / 2, 0, 0))
    box(m, (0, y, top + 0.06), (w + 0.1, d + 0.12, 0.12), GOLD)
    box(m, (0, y, top + 0.24), (w + 0.3, d + 0.3, 0.24), WOOD, 0.07, bottom=True)


def chest(m, rnd):
    w, d = 1.55, 0.95
    t = At(m, (3.3, -1.86, FLOOR), (0, 0, -0.06))
    box(t, (0, 0, 0.45), (w, d, 0.9), WOOD)
    for s in (-1, 1):
        box(t, (s * (w / 2 - 0.12), 0, 0.46), (0.2, d + 0.08, 0.94), GOLD)
    box(t, (0, 0, 0.92), (w + 0.06, d + 0.1, 0.1), GOLD)
    box(t, (0, -d / 2 - 0.05, 0.72), (0.34, 0.12, 0.4), IRON)
    box(t, (0, 0, 1.03), (w - 0.2, d - 0.16, 0.2), GOLD, top=(0.3, 0.25))    # montón de monedas
    for k in range(9):
        a, r = k * 2.4, 0.16 + 0.05 * k
        disc(t, (math.cos(a) * r, math.sin(a) * r * 0.7, 1.08 + 0.1 * (1 - r)), 0.17, 0.07, GOLD if k % 3 else (GOLD[1],) * 3, 6,
             (rnd.uniform(-0.6, 0.6), rnd.uniform(-0.6, 0.6), 0))
    lid = At(t, (0, d / 2 + 0.02, 0.96), (-0.1, 0, 0))                      # tapa abierta, de media caña
    arc = [Vector((0, y, z)) for y, z in ((0, 0), (0.26, 0.14), (0.36, 0.56), (0.26, 0.98), (0, 1.12))]
    X = Vector((w / 2, 0, 0))
    for a, b in zip(arc, arc[1:]):
        o = Vector((0, (a + b).y, (a + b).z - 1.12))
        lid.face([a - X, a + X, b + X, b - X], shade(WOOD, o), o)
        lid.face([a - X, a + X, b + X, b - X], WOOD[2], -o)
    for s in (-1, 1):
        lid.face([p + X * s for p in arc], WOOD[1], X * s)
        lid.face([p + X * s * 0.98 for p in arc], WOOD[2], -X * s)
        box(lid, (s * (w / 2 - 0.12), -0.02, 0.56), (0.2, 0.1, 1.16), GOLD)
    for z in (0.04, 1.08):
        box(lid, (0, -0.02, z), (w, 0.1, 0.12), GOLD)


def shelf(m, rnd):
    """Pared y repisa de atrás, con cajones de minerales."""
    y = 1.75
    box(m, (0, y + 0.42, 2.1), (6.9, 0.16, 3.36), WOOD)
    for k in range(1, 7):
        box(m, (-3.45 + k * 6.9 / 7, y + 0.33, 2.1), (0.06, 0.04, 3.3), (WOOD[2],) * 3)
    box(m, (0, y + 0.42, 3.84), (7.1, 0.3, 0.14), GOLD, bottom=True)
    box(m, (0, y, 2.5), (6.4, 0.75, 0.14), WOOD, bottom=True)
    for x, tone in ((-2.2, COPPER), (0, EMERALD), (2.2, NUGGET)):
        box(m, (x, y - 0.02, 2.77), (1.5, 0.66, 0.4), (WOOD[0], WOOD[0], WOOD[1]))
        for dx, dy, s in ((-0.48, 0.05, 0.27), (0.02, -0.08, 0.34), (0.48, 0.06, 0.28)):
            nugget(m, (x + dx, y + dy, 2.95), s, tone, rnd)


def frame_posts(m, x):
    """Cuatro postes y los dos farolitos del frente."""
    for s in (-1, 1):
        post(m, s * x, -0.72, roof_z(-0.72) - 0.08)
        post(m, s * x, 2.0, roof_z(2.0) - 0.08)
        bar(m, (s * x, -0.72, 5.0), (s * x, -1.5, 5.0), 0.07, IRON)
        lantern(m, s * x, -1.42, 5.0)


def vender(m, rnd):
    base(m)
    frame_posts(m, 3.75)
    shelf(m, rnd)
    counter(m)
    awning(m)
    sign(m, GREEN, lambda m, p: coin(m, p + Vector((0, 0.12, 0.34)), 0.46, 0.2, (math.pi / 2, 0, 0)))
    at, top = Vector((BALANZA.x, BALANZA.y, TOP)), BALANZA.z - TOP            # columna de la balanza
    lathe(m, [(0.52, 0), (0.52, 0.12), (0.4, 0.2), (0.15, 0.36), (0.1, 0.5), (0.1, 1.1), (0.17, 1.17), (0.17, 1.27), (0.09, 1.34), (0.08, top)],
          [GOLD, TOPS(GOLD)] + [GOLD] * 7, 8, math.pi / 8, at)
    for x, y, n in ((-2.2, -1.75, 5), (-1.83, -1.95, 3), (-1.87, -1.45, 7)):
        coins(m, x, y, TOP, n, rnd)
    ar.crystal(m, Vector((2.02, -1.5, TOP - 0.05)), (0.1, 0, 1), 0.2, 0.85)
    ar.crystal(m, Vector((2.24, -1.65, TOP - 0.05)), (0.5, -0.2, 1), 0.14, 0.6, 5)
    nugget(m, (1.85, -1.88, TOP), 0.2, EMERALD, rnd)
    chest(m, rnd)
    sack(m, -3.3, -1.75, FLOOR, 1.12)
    sack(m, -3.1, -0.45, FLOOR, 0.95)
    coins(m, -3.75, -1.15, FLOOR, 3, rnd)


def balanza(m, rnd):
    """Barra con los dos platos; el origen es el eje."""
    arm, drop = 1.3, 1.22
    lathe(m, [(0.0, -0.18), (0.17, 0), (0.0, 0.42)], [GOLD, GOLD], 6)
    for s in (-1, 1):
        bar(m, (0, 0, 0.02), (s * arm * 0.55, 0, 0.16), 0.09, GOLD)
        bar(m, (s * arm * 0.55, 0, 0.16), (s * arm, 0, 0.02), 0.075, GOLD)
        lathe(m, [(0.0, -0.1), (0.1, 0), (0.0, 0.12)], [GOLD, GOLD], 5, 0, Vector((s * arm, 0, 0.02)))
        c = Vector((s * arm, 0, -drop))
        for k in range(3):
            bar(m, (s * arm, 0, 0), c + polar(k * math.tau / 3 + math.pi / 6, 0.58, 0.02), 0.022, GOLD, 3)
        lathe(m, [(0.0, -0.22), (0.4, -0.14), (0.64, 0.04), (0.56, 0.04), (0.36, -0.06), (0, -0.08)],
              [GOLD, GOLD, TOPS(GOLD), (GOLD[1],) * 3, (GOLD[1],) * 3], 10, 0, c)
        if s > 0:
            ar.crystal(m, c + Vector((0, 0, -0.12)), (0.1, 0.05, 1), 0.2, 0.72)
            for x, y, r, tone in ((0.28, -0.1, 0.19, EMERALD), (-0.27, -0.13, 0.2, COPPER), (0.02, -0.3, 0.17, NUGGET)):
                nugget(m, c + Vector((x, y, -0.04)), r, tone, rnd)
        else:
            for x, y, n in ((0.0, 0.13, 5), (-0.22, -0.13, 3), (0.2, -0.15, 4)):
                coins(m, c.x + x, c.y + y, c.z - 0.06, n, rnd, 0.16)


def roof(m, rnd):
    """Techo de pizarra: hileras de tejas escalonadas."""
    half, rows, n = 4.4, 5, 8
    (y0, y1), (z0, z1) = ROOF_Y, ROOF_Z
    slope = Vector((0, y1 - y0, z1 - z0))
    L = slope.length
    slope.normalize()
    nrm = Vector((0, -slope.z, slope.y))
    P = lambda x, d, h: Vector((x, y0, z0)) + slope * d + nrm * h
    tilt = (math.atan2(z1 - z0, y1 - y0), 0, 0)
    for r in range(rows):
        a, b, shift = r * L / rows - 0.14, (r + 1) * L / rows, 0.5 if r % 2 else 0
        edges = [-half] + [-half + (k + shift) * 2 * half / n for k in range(0 if shift else 1, n)] + [half]
        for x0, x1 in zip(edges, edges[1:]):
            x0, x1 = x0 + 0.03, x1 - 0.03
            m.face([P(x0, a, 0.2), P(x1, a, 0.2), P(x1, b, 0.06), P(x0, b, 0.06)], SLATE[0] if rnd.random() < 0.45 else SLATE[1], nrm)
            m.face([P(x0, a, 0.2), P(x1, a, 0.2), P(x1, a, 0.02), P(x0, a, 0.02)], ROCK[2], -slope)
    m.face([P(-half, 0, 0.04), P(half, 0, 0.04), P(half, L, 0.04), P(-half, L, 0.04)], ROCK[2], nrm)
    m.face([P(-half, 0, 0), P(half, 0, 0), P(half, L, 0), P(-half, L, 0)], WOOD[2], -nrm)
    for s in (-1, 1):                                                       # tablas doradas de los costados
        box(m, P(s * half, L / 2, 0.06), (0.2, L + 0.36, 0.34), GOLD, rot=tilt, bottom=True)
    box(m, P(0, L, 0.1), (2 * half, 0.24, 0.3), GOLD, 0.06, bottom=True)
    box(m, P(0, -0.08, -0.1), (2 * half, 0.16, 0.22), WOOD, bottom=True)


OVEN = Vector((-1.55, 1.05, 0))
OW, OD, OH = 3.5, 2.1, 3.5              # horno: ancho, fondo y alto de la cara
MOUTH, SILL, SPRING = 0.92, 1.3, 2.05   # boca: media anchura, umbral y arranque del arco


def oven(m, rnd):
    x, y, w, top = OVEN.x, OVEN.y, OW / 2, FLOOR + OH
    f, yb, b = y - OD / 2, y + OD / 2, y - OD / 2 + 1.2
    v = lambda px, pz: Vector((px, f, pz))
    box(m, (x, y - 0.12, FLOOR + 0.16), (OW + 0.3, OD + 0.3, 0.32), STEP, 0.07)
    arch = [v(x + math.cos(t) * MOUTH, SPRING + math.sin(t) * MOUTH) for t in (k * math.pi / 6 for k in range(7))]
    # cara del frente, alrededor de la boca
    m.face([v(x - w, FLOOR), v(x + w, FLOOR), v(x + w, SILL), v(x - w, SILL)], STONE[1], FRONT)
    for s, pts in ((1, arch[:4]), (-1, arch[:2:-1])):
        corner = v(x + s * w, top)
        m.face([v(x + s * MOUTH, SILL), v(x + s * w, SILL), v(x + s * w, SPRING), v(x + s * MOUTH, SPRING)], STONE[1], FRONT)
        for p, q in zip([v(x + s * w, SPRING)] + pts, pts + [v(x, top)]):
            m.face([corner, p, q], STONE[1], FRONT)
    # dovelas del arco, con clave dorada
    vs = [(math.cos(k * math.pi / 7), math.sin(k * math.pi / 7)) for k in range(8)]
    for k, (p, q) in enumerate(zip(vs, vs[1:])):
        key = k == 3
        r0, r1, h = MOUTH - 0.04, MOUTH + (0.5 if key else 0.38), 0.2 if key else 0.14
        tone = GOLD if key else (STONE if k % 2 else STEP)
        A = lambda e, r, d: Vector((x + e[0] * r, f - d, SPRING + e[1] * r))
        mid = Vector((p[0] + q[0], 0, p[1] + q[1]))
        m.face([A(p, r0, h), A(q, r0, h), A(q, r1, h), A(p, r1, h)], tone[0], FRONT)
        m.face([A(p, r1, h), A(q, r1, h), A(q, r1, 0), A(p, r1, 0)], shade(tone, mid), mid)
        m.face([A(p, r0, h), A(q, r0, h), A(q, r0, -0.3), A(p, r0, -0.3)], JOINT, -mid)
    for s in (-1, 1):                                                       # jambas
        box(m, (x + s * (MOUTH + 0.17), f + 0.06, (SILL + SPRING) / 2), (0.42, 0.4, SPRING - SILL), STEP)
    box(m, (x, f - 0.12, SILL - 0.1), (2.9, 0.6, 0.24), STEP, 0.06, bottom=True)
    # hueco oscuro
    back = lambda p: Vector((p.x, b, p.z))
    prof = [v(x + MOUTH, SILL)] + arch + [v(x - MOUTH, SILL)]
    heart = Vector((x, f, SPRING - 0.2))
    for p, q in zip(prof, prof[1:] + prof[:1]):
        m.face([p, q, back(q), back(p)], ROCK[2], heart - (p + q) / 2)
    m.face([back(p) for p in prof], ROCK[2], FRONT)
    # costados y atrás
    for s in (-1, 1):
        m.face([Vector((x + s * w, f, FLOOR)), Vector((x + s * w, yb, FLOOR)), Vector((x + s * w, yb, top)), Vector((x + s * w, f, top))],
               STONE[0 if s > 0 else 2], Vector((s, 0, 0)))
    m.face([Vector((x - w, yb, FLOOR)), Vector((x + w, yb, FLOOR)), Vector((x + w, yb, top)), Vector((x - w, yb, top))], STONE[2], -FRONT)
    proud = (STONE[0], STONE[0], STONE[2])
    for dx, z in ((-1.46, 1.05), (1.46, 1.3), (-1.46, 2.0), (1.46, 2.5), (-1.46, 3.0), (1.4, 3.45), (-0.95, 3.6)):    # sillares salientes
        box(m, (x + dx, f - 0.02, z), (0.5, 0.12, 0.3), proud, bottom=True)
    box(m, (x, y, top + 0.08), (OW + 0.2, OD + 0.2, 0.16), GOLD, bottom=True)
    # campana y chimenea
    box(m, (x, y, top + 0.66), (OW, OD, 1.0), STONE, top=(1.0, 0.45))
    box(m, (x, y, 6.6), (1.24, 1.1, 4.2), STONE)
    for dx, z in ((-0.3, 7.35), (0.25, 7.9), (-0.2, 8.35)):
        box(m, (x + dx, y - 0.56, z), (0.5, 0.08, 0.28), proud, bottom=True)
        box(m, (x + 0.63, y + dx, z - 0.2), (0.08, 0.46, 0.28), (STONE[1],) * 3, bottom=True)
    box(m, (x, y, 8.62), (1.6, 1.46, 0.2), GOLD, bottom=True)
    box(m, (x, y, 8.86), (1.46, 1.32, 0.28), STEP, 0.08)
    m.face([Vector((x + a * 0.45, y + c * 0.38, 9.01)) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))], ROCK[2], UP)


ANVIL = Vector((1.35, -1.6, 0))


def anvil(m):
    x, y = ANVIL.x, ANVIL.y
    at = Vector((x, y, 0))
    lathe(m, [(0.78, FLOOR), (0.68, 1.55), (0.0, 1.55)], [WOOD, TOPS(WOOD)], 8, 0.2, at)
    lathe(m, [(0.76, 1.2), (0.76, 1.36)], [GOLD], 8, 0.2, at)
    box(m, (x, y, 1.69), (1.15, 0.8, 0.28), IRON, top=(0.12, 0.08))
    box(m, (x, y, 2.0), (0.62, 0.5, 0.36), IRON)
    box(m, (x, y, 2.4), (1.6, 0.72, 0.46), STEEL, 0.05, bottom=True)
    tip, mid = Vector((x - 1.6, y, 2.52)), Vector((x - 1.0, y, 2.42))        # cuerno
    o = [Vector((x - 0.8, y + a * 0.34, z)) for a, z in ((-1, 2.6), (1, 2.6), (0.6, 2.2), (-0.6, 2.2))]
    for p, q in zip(o, o[1:] + o[:1]):
        out = (p + q) / 2 - mid
        m.face([p, q, tip], shade(STEEL, out), out)


def hammer(m, pos, rot, s=1.0, head=STEEL, band=GOLD):
    t = At(m, pos, rot)
    bar(t, (0, 0, -0.75 * s), (0, 0, 0.55 * s), 0.075 * s, WOOD)
    box(t, (0, 0, 0.6 * s), (0.78 * s, 0.34 * s, 0.34 * s), head, 0.05 * s, bottom=True)
    box(t, (0, 0, 0.6 * s), (0.2 * s, 0.38 * s, 0.4 * s), band, bottom=True)


def pick(m, x, y, z, head):
    """Pico colgado de la barra, con la cabeza arriba."""
    bar(m, (x, y, z - 1.75), (x, y, z + 0.1), 0.075, WOOD)
    box(m, (x, y, z - 1.7), (0.2, 0.2, 0.22), GOLD, bottom=True)
    box(m, (x, y, z), (0.3, 0.26, 0.3), GOLD, bottom=True)
    for s in (-1, 1):
        a = [Vector((x + s * 0.12, y + p, z + q)) for p, q in ((-0.14, -0.15), (0.12, -0.15), (0.12, 0.18), (-0.14, 0.18))]
        tip, c = Vector((x + s * 0.82, y - 0.1, z - 0.36)), sum(a, Vector()) / 4
        for p, q in zip(a, a[1:] + a[:1]):
            out = (p + q) / 2 - c
            m.face([p, q, tip], shade(head, out), out)


def crossed(m, p):
    """Emblema del letrero: dos martillos cruzados."""
    for s in (-1, 1):
        hammer(m, p + Vector((0, 0.1 + 0.1 * s, 0.47)), (0, s * 0.8, 0), 0.95, GOLD, IRON)


def mejoras(m, rnd):
    base(m)
    frame_posts(m, 3.8)
    oven(m, rnd)
    roof(m, rnd)
    sign(m, (SLATE[1],) * 3, crossed)
    anvil(m)
    box(m, (2.05, 2.05, 2.85), (3.4, 0.16, 4.0), WOOD)                        # tablero de herramientas
    for k in range(1, 4):
        box(m, (0.35 + k * 0.85, 1.96, 2.85), (0.06, 0.04, 3.9), (WOOD[2],) * 3)
    box(m, (2.05, 1.92, 4.72), (3.4, 0.2, 0.16), GOLD, bottom=True)
    pick(m, 1.25, 1.8, 4.35, GOLD)
    pick(m, 2.9, 1.8, 4.35, BRIGHT)
    box(m, (2.2, 1.25, 2.1), (2.9, 1.3, 0.22), WOOD, 0.06, bottom=True)        # banco de trabajo
    box(m, (2.2, 0.62, 1.93), (2.7, 0.08, 0.16), GOLD, bottom=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(m, (2.2 + sx * 1.2, 1.25 + sy * 0.48, (FLOOR + 2) / 2), (0.24, 0.24, 2 - FLOOR), WOOD)
    hammer(m, (2.6, 0.95, 2.4), (math.pi / 2, 0, 1.1), 0.9)
    for dy, dz in ((0, 0), (0.36, 0), (0.18, 0.2)):                          # lingotes
        box(m, (1.35, 1.0 + dy, 2.31 + dz), (0.72, 0.3, 0.2), GOLD, top=(0.07, 0.06))
    at = Vector((3.25, -1.85, FLOOR))                                         # balde de agua para templar
    lathe(m, [(0.46, 0), (0.6, 1.1), (0.5, 1.1), (0.48, 0.92)], [WOOD, TOPS(WOOD), (WOOD[2],) * 3], 9, 0, at)
    for z, r in ((0.2, 0.52), (0.78, 0.6)):
        lathe(m, [(r, z), (r + 0.02, z + 0.14)], [GOLD], 9, 0, at)
    m.face([at + polar(k * math.tau / 9, 0.48, 0.92) for k in range(9)], SLATE[0], UP)
    for dx, dy, s, tone in ((0, 0, 0.5, ROCK), (0.62, -0.15, 0.38, ROCK), (0.2, -0.55, 0.32, ROCK), (-0.45, -0.4, 0.34, NUGGET)):   # carbón
        nugget(m, (-2.95 + dx, -1.35 + dy, FLOOR), s, tone, rnd)


def brasas(m, rnd):
    """Lo encendido de la forja: carbones, llamas y el lingote al rojo sobre el yunque."""
    x, f = OVEN.x, OVEN.y - OD / 2
    for k in range(9):
        nugget(m, (x - 0.66 + (k % 5) * 0.33, f + 0.28 + (k // 5) * 0.4, SILL + 0.02), rnd.uniform(0.2, 0.26), FLAME if k % 3 == 1 else EMBER, rnd)
    for dx, dy, h, r, tone in ((0, 0.75, 1.3, 0.34, EMBER), (-0.42, 0.75, 0.95, 0.26, EMBER), (0.44, 0.75, 1.0, 0.26, EMBER),
                               (0.02, 0.5, 0.85, 0.2, FLAME), (-0.3, 0.5, 0.6, 0.15, FLAME), (0.32, 0.5, 0.62, 0.15, FLAME)):
        lathe(m, [(r * 0.6, 0), (r, h * 0.3), (0.0, h)], [(tone,) * 3] * 2, 5, dx * 7, Vector((x + dx, f + dy, SILL + 0.1)))
    box(m, (ANVIL.x + 0.1, ANVIL.y, 2.72), (0.85, 0.28, 0.18), (FLAME, EMBER, EMBER), top=(0.06, 0.05))


PIECES = (("Puesto_Vender", vender, 5), ("Vender_Balanza", balanza, 6), ("Puesto_Mejoras", mejoras, 7), ("Mejoras_Brasas", brasas, 8))


def build(folder):
    cv.ROWS = PALETTE
    maps = (cv.image("PaletaPuestos", lambda c: c[0], folder, False), cv.image("MascaraPuestos", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadPuestos", lambda c: (c[2],) * 3, folder, True))
    mat, obs = cv.material("Puestos_Mat", *maps), []
    for name, make, seed in PIECES:
        m = cv.Mesh()
        make(m, random.Random(seed))
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        print("PUESTOS", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", bb[0], "max", bb[1],
              "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs.append(ob)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", fu.export_kit(_obs, _args[0], "Puestos_Kit.fbx"))
