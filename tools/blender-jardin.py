"""Farol de piedra y jardineras del spawn, a juego con la fuente: Env_LampPost_v2, Env_FlowerBed_Rosa y Env_FlowerBed_Amarilla.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-fuente.py y blender-arboles.py):
    blender -b copia.blend -P tools/blender-jardin.py -- <carpeta de salida> [export]
Escribe PaletaJardin.png, MascaraJardin.png y RugosidadJardin.png; con "export", también Jardin_Kit.fbx.

1 unidad = 1 stud. Origen de cada malla en el centro de la base, a ras del suelo.
Ver "Diseño técnico - Faroles y jardineras del spawn".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("fuente", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-fuente.py"))
fu = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(fu)
cv, ar, polar, UP, SUN, lathe, shade = fu.cv, fu.ar, fu.polar, fu.UP, fu.SUN, fu.lathe, fu.shade

PALETTE = [  # (color, brillo, rugosidad); filas 0 y 1 y los cristales, iguales a los de la fuente
    cv.ROWS[0], cv.ROWS[1],
    # hoja: clara, media, oscura | rosa: claro, oscuro | blanco | amarillo | tierra
    [((136, 206, 92), 0, 200), ((84, 162, 78), 0, 210), ((46, 112, 66), 0, 225), ((255, 146, 190), 25, 170),
     ((244, 92, 152), 15, 180), ((255, 250, 240), 20, 180), ((255, 206, 54), 25, 170), ((92, 64, 52), 0, 235)],
    # cristal (las celdas de ar.crystal) | hierro: claro, oscuro | vidrio encendido | campanilla
    cv.ROWS[3][:4] + [((92, 86, 112), 0, 120), ((54, 50, 70), 0, 130), ((255, 216, 136), 230, 90), ((168, 112, 246), 25, 170)],
]
STONE, GOLD, STEP, JOINT = fu.STONE, fu.GOLD, fu.STEP, fu.JOINT
LEAF, IRON = ((2, 0), (2, 1), (2, 2)), ((3, 4), (3, 4), (3, 5))
PINK, PINK_D, WHITE, YELLOW, SOIL, GLASS, BELL = (2, 3), (2, 4), (2, 5), (2, 6), (2, 7), (3, 6), (3, 7)
TOPS = lambda t: (t[0],) * 3
Q = math.sqrt(2)


def lamp(m, rnd):
    square = lambda prof, tones: lathe(m, [(r * Q, z) for r, z in prof], tones, 4, math.pi / 4)
    square([(0.74, 0), (0.74, 0.16), (0.68, 0.24), (0.5, 0.24)], [STEP, TOPS(STEP), TOPS(STEP)])
    square([(0.6, 0.24), (0.47, 0.52), (0.47, 1.3), (0.6, 1.38), (0.6, 1.56), (0.46, 1.64), (0.1, 1.64)],
           [STONE, STONE, STONE[1:] + STONE[2:], STONE, TOPS(STONE), TOPS(STONE)])
    hexa = lambda prof, tones, spin=0.0: lathe(m, prof, tones, 6, spin)
    hexa([(0.34, 1.64), (0.34, 1.8), (0.17, 1.96)], [GOLD, GOLD])                                   # collar
    hexa([(0.17, 1.9), (0.13, 5.2)], [IRON])                                                        # poste
    hexa([(0.15, 3.3), (0.25, 3.4), (0.25, 3.54), (0.14, 3.64)], [GOLD] * 3)                        # anillo
    hexa([(0.13, 4.75), (0.2, 5.05), (0.56, 5.3), (0.56, 5.42), (0.4, 5.42)], [IRON, GOLD, GOLD, TOPS(GOLD)])
    lo, hi, z0, z1 = 0.4, 0.58, 5.42, 6.34
    hexa([(lo, z0), (hi, z1)], [(GLASS,) * 3])
    for k in range(6):                                                                              # barrotes
        a = k * math.tau / 6
        for s in (-1, 1):
            w = 0.075
            p = [polar(a, r + 0.05, z) for r, z in ((lo, z0), (hi, z1))]
            q = [polar(a, r - 0.02, z) + polar(a + s * math.pi / 2, w) for r, z in ((lo, z0), (hi, z1))]
            out = polar(a + s * 0.8, 1)
            m.face([p[0], p[1], q[1], q[0]], shade(IRON, out), out)
    hexa([(0.5, 6.3), (0.8, 6.3), (0.8, 6.42), (0.3, 6.86), (0.16, 7.0)], [(IRON[2],) * 3, GOLD, IRON, IRON])
    hexa([(0.14, 6.98), (0.2, 7.1), (0.0, 7.45)], [GOLD, GOLD])


def stalk(m, foot, top, r=0.035):
    ring = [polar(k * math.tau / 3, r) for k in range(3)]
    for k in range(3):
        j = (k + 1) % 3
        m.face([foot + ring[k], foot + ring[j], top + ring[j], top + ring[k]], LEAF[1], ring[k] + ring[j])


def blade(m, foot, a, reach, h, w=0.13):
    """Hoja doblada: dos tramos, por las dos caras."""
    side = polar(a + math.pi / 2, w)
    mid, tip = foot + polar(a, reach * 0.45, h), foot + polar(a, reach, h * 0.8)
    for s in (1, -1):
        up = (UP - polar(a, 0.5)) * s
        m.face([foot - side * 0.4, foot + side * 0.4, mid + side, mid - side], LEAF[0 if s > 0 else 2], up)
        m.face([mid - side, mid + side, tip], LEAF[0 if s > 0 else 2], UP * s)


def tulip(m, rnd, foot, top, tones):
    stalk(m, foot, top)
    n, spin, r, h = 5, rnd.uniform(0, 1), 0.21, 0.44
    low = [top + polar(spin + k * math.tau / n, 0.07, -0.02) for k in range(n)]
    mid = [top + polar(spin + k * math.tau / n, r, h * 0.45) for k in range(n)]
    tip = [top + polar(spin + (k + 0.5) * math.tau / n, r * 0.86, h) for k in range(n)]
    cup = top + UP * h * 0.5
    for k in range(n):
        j = (k + 1) % n
        out = mid[k] + mid[j] - top * 2
        out.z = 0
        lit = tones[0] if out.normalized().dot(SUN) > -0.45 else tones[1]
        m.face([low[k], low[j], mid[j], mid[k]], lit, out - UP * 0.1)
        m.face([mid[k], mid[j], tip[k]], lit, out)
        m.face([tip[k - 1], mid[k], tip[k]], tones[k % 2], mid[k] - top)
        m.face([tip[k - 1], tip[k], cup], tones[1], UP)


def daisy(m, rnd, foot, top, lean):
    stalk(m, foot, top)
    n, spin, r = 7, rnd.uniform(0, 1), 0.36
    up = (UP + lean * 1.2).normalized()
    e1 = up.cross(Vector((0.2, 1, 0))).normalized()
    e2 = up.cross(e1)
    ray = lambda g, d, h: top + (e1 * math.cos(g) + e2 * math.sin(g)) * d + up * h
    for k in range(n):
        g, w = spin + k * math.tau / n, math.tau / n * 0.42
        m.face([ray(g, 0.05, 0.02), ray(g - w, r * 0.72, 0.07), ray(g, r, 0.04), ray(g + w, r * 0.72, 0.07)], WHITE, up)
        m.face([ray(g, 0.05, -0.03), ray(g - w, r * 0.72, 0.02), ray(g, r, -0.01), ray(g + w, r * 0.72, 0.02)], STONE[1], -up)
        m.face([ray(g, 0.12, 0.05), ray(g + math.tau / n, 0.12, 0.05), top + up * 0.14], YELLOW, up)


def bells(m, rnd, foot, top):
    """Espiga de campanillas: cuatro faldas apiladas, cada vez más chicas."""
    stalk(m, foot, top)
    spin = rnd.uniform(0, 1)
    for k in range(4):
        c, r, g = top + UP * (0.14 * k - 0.2), 0.19 - 0.04 * k, spin + k * 0.6
        ring = [c + polar(g + s * math.tau / 5, r, -0.06) for s in range(5)]
        for s in range(5):
            out = ring[s] + ring[(s + 1) % 5] - c * 2
            m.face([ring[s], ring[(s + 1) % 5], c + UP * 0.2], BELL if (s + k) % 2 else (3, 1), out + UP * 0.2)


def planter(m, rnd, plan, tulips):
    n, r0, top, d = 10, 1.82, 0.46, 0.07
    lathe(m, [(1.97, 0), (1.97, 0.1), (r0 - 0.1, 0.1)], [STEP, TOPS(STEP)], n)
    for k in range(n):                                                                              # bloques con junta en V
        a, b = (polar(g * math.tau / n, r0) for g in (k, k + 1))
        out, u = (a + b).normalized(), (b - a).normalized()
        g = 0.06
        back = [p - out * d + UP * z for p, z in ((a, 0.1), (b, 0.1), (b, top), (a, top))]
        front = [a + u * g + UP * (0.1 + g), b - u * g + UP * (0.1 + g), b - u * g + UP * (top - g), a + u * g + UP * (top - g)]
        m.face(front, STONE[rnd.choice((0, 0, 1, 1, 2))], out)
        for i, side in enumerate((-UP, u, UP, -u)):
            j = (i + 1) % 4
            m.face([back[i], back[j], front[j], front[i]], JOINT, side + out)
    lathe(m, [(r0 - 0.05, top), (1.94, top), (1.94, top + 0.15), (1.88, top + 0.2), (1.56, top + 0.2), (1.5, top)],
          [TOPS(STEP), STEP, TOPS(STEP), TOPS(STEP), STEP], n)
    lathe(m, [(1.56, 0.5), (1.3, 0.78), (0.75, 1.0), (0.0, 1.08)], [(LEAF[2],) * 3, LEAF[1:] + LEAF[2:], LEAF[1:] + LEAF[2:]], 9, 0.3, jitter=rnd)
    ground = lambda r: 1.0 - 0.28 * (r / 1.3) ** 2
    for k in range(12):                                                                             # hojas que asoman por el borde
        a = k * math.tau / 12 + rnd.uniform(-0.15, 0.15)
        blade(m, polar(a, 1.18, 0.66), a, rnd.uniform(0.5, 0.66), rnd.uniform(0.26, 0.4), 0.16)
    for k in range(9):                                                                              # y matas entre las flores
        a, r = k * 2.39996 + 1.7, 1.05 * math.sqrt((k + 0.5) / 9)
        blade(m, polar(a, r, ground(r) - 0.12), a + rnd.uniform(-0.6, 0.6), rnd.uniform(0.3, 0.42), rnd.uniform(0.36, 0.5), 0.14)
    for k, kind in enumerate(plan):
        a, r = k * 2.39996 + 0.5, 1.22 * math.sqrt((k + 0.6) / len(plan))
        lean = polar(a, 0.16 * r)
        foot = polar(a, r, ground(r) - 0.15)
        h = {"t": 0.66, "d": 0.62, "b": 0.8}[kind] + rnd.uniform(-0.08, 0.1) - 0.16 * r
        head = foot + lean + UP * h
        if kind == "t":
            tulip(m, rnd, foot, head, tulips)
        elif kind == "d":
            daisy(m, rnd, foot, head, lean * 2.2)
        else:
            bells(m, rnd, foot, head)
    for a, r, ln, w in ((-1.15, 0.98, 1.15, 0.22), (-0.8, 1.12, 0.75, 0.15)):                       # cristales
        ar.crystal(m, polar(a, r, 0.6), polar(a, 0.3, 1), w, ln, sides=5, spin=a)


PIECES = (("Env_LampPost_v2", lambda m, rnd: lamp(m, rnd), 3),
          ("Env_FlowerBed_Rosa", lambda m, rnd: planter(m, rnd, "tbdtdtbtdtbdt", (PINK, PINK_D)), 8),
          ("Env_FlowerBed_Amarilla", lambda m, rnd: planter(m, rnd, "dtbdtddbtdbtd", (YELLOW, (1, 3))), 21))


def build(folder):
    cv.ROWS = PALETTE
    maps = (cv.image("PaletaJardin", lambda c: c[0], folder, False), cv.image("MascaraJardin", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadJardin", lambda c: (c[2],) * 3, folder, True))
    mat, obs = cv.material("Jardin_Mat", *maps), []
    for name, make, seed in PIECES:
        m = cv.Mesh()
        make(m, random.Random(seed))
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        print("JARDIN", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", bb[0], "max", bb[1],
              "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs.append(ob)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", fu.export_kit(_obs, _args[0], "Jardin_Kit.fbx"))
