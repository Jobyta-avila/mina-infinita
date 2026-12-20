"""Altar de prestigio en dos piezas, a juego con la fuente: Env_Altar_Base (quieta) y Env_Altar_Corona (gira).

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-fuente.py y blender-arboles.py):
    blender -b copia.blend -P tools/blender-altar.py -- <carpeta de salida> [export]
Escribe PaletaPrestigio.png, MascaraPrestigio.png y RugosidadPrestigio.png; con "export", también Altar_Kit.fbx.

1 unidad = 1 stud. Origen de la base en su centro, a ras del suelo; el de la corona, en su eje y centro de giro.
La corona va a CORONA_Z sobre el suelo de la base. Ver "Diseño técnico - Altar de prestigio nuevo".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("fuente", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-fuente.py"))
fu = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(fu)
cv, ar, polar, UP, lathe = fu.cv, fu.ar, fu.polar, fu.UP, fu.lathe

PALETTE = [  # (color, brillo, rugosidad); filas 0, 1 y 3 iguales a las de la fuente
    cv.ROWS[0], cv.ROWS[1],
    [((206, 136, 255), 230, 60), ((112, 58, 190), 110, 80)],    # runa encendida | fondo del plato
    cv.ROWS[3],
]
STONE, ROCK, GOLD, STEP = fu.STONE, fu.ROCK, fu.GOLD, fu.STEP
RUNE, DISH = (2, 0), (2, 1)
TIP, LIGHT, BODY, DARK = (3, 0), (3, 1), (3, 2), (3, 3)
TOPS = lambda t: (t[0],) * 3
CORONA_Z = 5.75
SIDES = 8


def base(m, rnd):
    spin = math.pi / SIDES
    ring = lambda prof, tones: lathe(m, prof, tones, SIDES, spin)
    ring([(3.2, 0), (3.2, 0.34), (3.08, 0.46), (2.4, 0.46)], [STEP, TOPS(STEP), TOPS(STEP)])
    ring([(2.5, 0.46), (2.5, 0.8), (2.38, 0.92), (1.5, 0.92)], [ROCK, TOPS(STEP), TOPS(ROCK)])
    ring([(1.62, 0.92), (1.62, 1.1), (1.5, 1.2), (1.3, 1.2)], [GOLD, TOPS(GOLD), TOPS(GOLD)])
    r0, r1, z0, z1 = 1.28, 1.02, 1.2, 2.96
    ring([(1.42, 1.2), (r0, 1.42), (r1, z1), (1.22, 3.12)], [STONE, STONE, STONE[1:] + STONE[2:]])
    c = math.cos(math.pi / SIDES)
    for k in range(SIDES):                                  # runas: rombo y marca, una por cara
        a = spin + (k + 0.5) * math.tau / SIDES
        n, u = polar(a, 1), UP.cross(polar(a, 1))
        at = lambda x, z: n * ((r0 + (r1 - r0) * (z - 1.42) / (z1 - 1.42)) * c + 0.015) + u * x + UP * z
        big = 0.21 if k % 2 == 0 else 0.15
        m.face([at(0, 2.2 - big * 1.6), at(big, 2.2), at(0, 2.2 + big * 1.6), at(-big, 2.2)], RUNE, n)
        for s in (-1, 1):
            m.face([at(0, 1.72), at(s * 0.24, 1.9), at(s * 0.24, 1.8), at(0, 1.6)], RUNE, n)
    ring([(1.1, 3.08), (1.95, 3.42)], [STONE[1:] + STONE[2:]])
    ring([(1.95, 3.4), (2.12, 3.46), (2.12, 3.72), (1.98, 3.82), (1.7, 3.82), (1.62, 3.7)],
         [GOLD, GOLD, TOPS(GOLD), TOPS(GOLD), GOLD])
    ring([(1.64, 3.74), (1.2, 3.62), (0.0, 3.56)], [TOPS(STEP), (DISH,) * 3])
    for a, r, ln, w, tilt in ((0.75, 2.62, 1.15, 0.22, 0.25), (1.08, 2.64, 0.75, 0.16, 0.4), (2.55, 2.62, 0.95, 0.2, 0.3),
                              (3.95, 2.62, 1.2, 0.22, 0.25), (4.25, 2.66, 0.7, 0.15, 0.45), (5.6, 2.62, 0.9, 0.19, 0.3)):
        ar.crystal(m, polar(a, r, 0.4), polar(a, tilt, 1), w, ln, sides=5, spin=a)


def gem(m, at, sides, prof, spin=0.0):
    """Cristal de dos puntas. La luz va por caras alternas, no por el sol: la pieza gira."""
    rings = [[at + polar(spin + s * math.tau / sides, r, z) for s in range(sides)] for r, z in prof]
    last = len(prof) - 2
    for i in range(len(prof) - 1):
        for s in range(sides):
            t = (s + 1) % sides
            tones = ((BODY, DARK), (LIGHT, BODY), (TIP, LIGHT))[0 if i == 0 else 2 if i == last else 1]
            out = polar(spin + (s + 0.5) * math.tau / sides, 1) * (prof[i + 1][1] - prof[i][1]) - UP * (prof[i + 1][0] - prof[i][0])
            m.face([rings[i][s], rings[i][t], rings[i + 1][t], rings[i + 1][s]], tones[s % 2], out)


def corona(m, rnd):
    gem(m, Vector(), 6, [(0, -1.6), (0.72, -0.5), (0.84, 0.55), (0, 2.0)])
    n, r, w = 12, 1.62, 0.13
    lathe(m, [(r, -0.52), (r + w, -0.42), (r + w, -0.12), (r, -0.02), (r - w, -0.12), (r - w, -0.42), (r, -0.52)],
          [(GOLD[1],) * 3, (GOLD[0], GOLD[0], GOLD[1]), (GOLD[0],) * 3, (GOLD[0],) * 3, (GOLD[1],) * 3, (GOLD[2],) * 3], n)
    for k in range(6):
        a = k * math.tau / 6
        big = k % 2 == 0
        h, half = (0.72, 0.36) if big else (0.46, 0.28)
        nrm, u = polar(a, 1), UP.cross(polar(a, 1))
        c = polar(a, r * math.cos(0) - 0.01)
        tip = c + nrm * 0.12 + UP * (h - 0.1)
        l, q = c - u * half + UP * -0.1, c + u * half + UP * -0.1
        for s in (1, -1):                                  # punta de la corona, con lomo por las dos caras
            mid = c + nrm * (0.11 * s) + UP * -0.1
            m.face([l, mid, tip], GOLD[0] if s > 0 else GOLD[1], nrm * s - u * 0.5)
            m.face([mid, q, tip], GOLD[1] if s > 0 else GOLD[2], nrm * s + u * 0.5)
        g = 1.0 if big else 0.72
        gem(m, polar(a, r + 0.2, h + 0.5 * g), 5, [(0, -0.42 * g), (0.2 * g, -0.06 * g), (0.2 * g, 0.1 * g), (0, 0.52 * g)], a)


def build(folder):
    cv.ROWS = PALETTE
    maps = (cv.image("PaletaPrestigio", lambda c: c[0], folder, False), cv.image("MascaraPrestigio", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadPrestigio", lambda c: (c[2],) * 3, folder, True))
    mat, obs = cv.material("Prestigio_Mat", *maps), []
    for name, make in (("Env_Altar_Base", base), ("Env_Altar_Corona", corona)):
        m = cv.Mesh()
        make(m, random.Random(4))
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        print("ALTAR", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", bb[0], "max", bb[1],
              "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs.append(ob)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", fu.export_kit(_obs, _args[0], "Altar_Kit.fbx"))
