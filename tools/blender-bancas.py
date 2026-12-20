"""Banca curva de la plaza, a juego con la fuente: Env_Bench_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-fuente.py):
    blender -b copia.blend -P tools/blender-bancas.py -- <carpeta de salida> [export]
Escribe PaletaBanca.png, MascaraBanca.png y RugosidadBanca.png; con "export", también Banca_Kit.fbx.

1 unidad = 1 stud. Origen en el centro de la base, a ras del suelo; el respaldo queda hacia +Y y la fuente hacia -Y.
Ver "Diseño técnico - Bancas curvas de la plaza".
"""
import bpy, importlib.util, math, os, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("fuente", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-fuente.py"))
fu = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(fu)
cv, polar, UP, shade = fu.cv, fu.polar, fu.UP, fu.shade

PALETTE = [  # (color, brillo, rugosidad); filas 0 y 1 iguales a las de la fuente
    cv.ROWS[0], cv.ROWS[1],
    # madera miel: canto claro, clara, media, oscura, sombra
    [((222, 152, 88), 0, 190), ((200, 126, 68), 0, 195), ((176, 104, 54), 0, 200), ((136, 78, 44), 0, 210), ((98, 56, 38), 0, 220)],
    cv.ROWS[3],
]
STONE, GOLD, STEP = fu.STONE, fu.GOLD, fu.STEP
WOOD_A, WOOD_B = ((2, 0), (2, 2), (2, 3)), ((2, 1), (2, 2), (2, 3))
R = 9.0          # radio de la curva
END = 0.315      # ángulo del centro a cada costado
SEGS = 4


def at(a, r, z=0.0):
    """Punto a `a` radianes del centro de la banca y `r` del centro de la curva."""
    return polar(math.pi / 2 - a, r, z) - Vector((0, R, 0))


def plank(m, section, tones):
    """Tabla curva: `section` es el contorno [(radio, z)] en orden, barrido de costado a costado."""
    mr, mz = (sum(p[k] for p in section) / len(section) for k in (0, 1))
    for s in range(SEGS):
        a, b = (-END + 2 * END * k / SEGS for k in (s, s + 1))
        out = polar(math.pi / 2 - (a + b) / 2, 1)
        for i, (r0, z0) in enumerate(section):
            r1, z1 = section[(i + 1) % len(section)]
            n = out * (z1 - z0) - UP * (r1 - r0)
            if (n.dot(out) * ((r0 + r1) / 2 - mr) + n.z * ((z0 + z1) / 2 - mz)) < 0:
                n = -n
            tone = tones[0] if n.normalized().z > 0.6 else shade(tones, n)
            m.face([at(a, r0, z0), at(b, r0, z0), at(b, r1, z1), at(a, r1, z1)], tone, n)


def block(m, a, r, profile, tones):
    """Bloque rectangular: perfil [(medio ancho, medio fondo, z)] de abajo hacia arriba."""
    c, n = at(a, r), polar(math.pi / 2 - a, 1)
    u = UP.cross(n)
    rings = [[c + u * (x * w) + n * (y * d) + UP * z for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for w, d, z in profile]
    for i, (lo, hi) in enumerate(zip(rings, rings[1:])):
        grow = (profile[i + 1][0] - profile[i][0] + profile[i + 1][1] - profile[i][1]) / 2
        for s, side in enumerate((-n, u, n, -u)):
            out = side * max(profile[i + 1][2] - profile[i][2], 1e-4) - UP * grow
            t = (s + 1) % 4
            m.face([lo[s], lo[t], hi[t], hi[s]], tones[i][0] if out.normalized().z > 0.6 else shade(tones[i], out), out)


def bench(m):
    for a in (-END, END):
        block(m, a, R - 0.08, [(0.46, 1.06, 0), (0.46, 1.06, 0.14), (0.4, 1.0, 0.2), (0.3, 0.8, 0.2)], [STEP] * 3)           # pie
        block(m, a, R - 0.2, [(0.36, 0.86, 0.2), (0.28, 0.76, 0.42), (0.28, 0.76, 1.62), (0.37, 0.86, 1.7), (0.37, 0.86, 1.88),
                              (0.3, 0.78, 1.96), (0.0, 0.0, 1.96)], [STONE, STONE, STONE[1:] + STONE[2:], STONE, STONE, STONE])  # brazo
        block(m, a, R + 0.62, [(0.33, 0.28, 0.2), (0.3, 0.25, 2.5), (0.39, 0.34, 2.58), (0.39, 0.34, 2.76), (0.29, 0.25, 2.82),
                               (0.0, 0.0, 3.14)], [STONE, STONE[1:] + STONE[2:], STONE, STONE, GOLD])                          # poste
    block(m, 0, R - 0.1, [(0.46, 0.66, 0), (0.46, 0.66, 0.14), (0.28, 0.5, 0.2), (0.24, 0.46, 1.14)], [STEP, STEP, STONE])     # apoyo
    for k, tones in enumerate((WOOD_A, WOOD_B, WOOD_A)):
        r = R - 0.74 + k * 0.42
        plank(m, [(r, 1.14), (r + 0.37, 1.14), (r + 0.37, 1.3), (r, 1.3)], tones)
    for z, h, tones in ((1.58, 0.4, WOOD_B), (2.07, 0.46, WOOD_A)):                                                           # respaldo
        r = R + 0.42 + (z - 1.58) * 0.15
        plank(m, [(r, z), (r + 0.15, z), (r + 0.15 + h * 0.15, z + h), (r + h * 0.15, z + h)], tones)


def build(folder):
    cv.ROWS = PALETTE
    maps = (cv.image("PaletaBanca", lambda c: c[0], folder, False), cv.image("MascaraBanca", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadBanca", lambda c: (c[2],) * 3, folder, True))
    m = cv.Mesh()
    bench(m)
    me = m.finish("Env_Bench_v2")
    me.materials.append(cv.material("Banca_Mat", *maps))
    ob = bpy.data.objects.new("Env_Bench_v2", me)
    bpy.data.collections["Entorno"].objects.link(ob)
    bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
    print("BANCA tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", bb[0], "max", bb[1], "area0", sum(p.area < 1e-5 for p in me.polygons))
    return [ob]


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", fu.export_kit(_obs, _args[0], "Banca_Kit.fbx"))
