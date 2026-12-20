"""Valla de piedra y hierro del spawn, a juego con los faroles: Env_FencePost_Linterna, Env_FencePost_Cristal y Env_FenceSegment_v2.

Correr sobre una COPIA de modelos.blend (usa las herramientas de blender-jardin.py, con su misma paleta):
    blender -b copia.blend -P tools/blender-vallas.py -- <carpeta de salida> [export]
Escribe las imágenes de PaletaJardin en esa carpeta; con "export", también Vallas_Kit.fbx.

1 unidad = 1 stud. Origen a ras del suelo, en el centro de la pieza. La baranda corre a lo largo de X y cubre
SPAN entre centros de pilar; para otra distancia se escala solo en X.
Ver "Diseño técnico - Vallas del spawn".
"""
import bpy, importlib.util, math, os, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("jardin", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-jardin.py"))
ja = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ja)
fu, cv, ar, polar, UP, lathe, shade = ja.fu, ja.cv, ja.ar, ja.polar, ja.UP, ja.lathe, ja.shade
STONE, GOLD, STEP, IRON, GLASS, TOPS, Q = ja.STONE, ja.GOLD, ja.STEP, ja.IRON, ja.GLASS, ja.TOPS, ja.Q

SPAN = 10.5
SHAFT = 0.46          # media anchura del pilar
LOW, HIGH = 0.85, 3.0 # altura de las dos barras
BARS = 9


def pillar(m):
    """Como la base del farol, más alta y con una junta a media altura. Termina en z = 4.05."""
    square = lambda prof, tones: lathe(m, [(r * Q, z) for r, z in prof], tones, 4, math.pi / 4)
    square([(0.78, 0), (0.78, 0.18), (0.72, 0.26), (0.54, 0.26)], [STEP, TOPS(STEP), TOPS(STEP)])
    square([(0.64, 0.26), (SHAFT, 0.58), (SHAFT, 1.86), (SHAFT - 0.06, 1.92), (SHAFT - 0.06, 1.98), (SHAFT, 2.04), (SHAFT, 3.36), (0.6, 3.46)],
           [STONE, STONE, (ja.JOINT,) * 3, (ja.JOINT,) * 3, (ja.JOINT,) * 3, STONE, STONE[1:] + STONE[2:]])
    square([(0.6, 3.46), (0.6, 3.66), (0.46, 3.76), (0.1, 3.76)], [STONE, TOPS(STONE), TOPS(STONE)])
    square([(0.36, 3.76), (0.36, 3.9), (0.24, 4.05), (0.0, 4.05)], [GOLD, GOLD, TOPS(GOLD)])


def post_lantern(m):
    pillar(m)
    hexa = lambda prof, tones: lathe(m, prof, tones, 6)
    hexa([(0.15, 4.0), (0.42, 4.18), (0.42, 4.27), (0.28, 4.27)], [GOLD, GOLD, TOPS(GOLD)])
    lo, hi, z0, z1 = 0.3, 0.42, 4.27, 4.97
    hexa([(lo, z0), (hi, z1)], [(GLASS,) * 3])
    for k in range(6):                                                         # barrotes
        a = k * math.tau / 6
        for s in (-1, 1):
            p = [polar(a, r + 0.04, z) for r, z in ((lo, z0), (hi, z1))]
            q = [polar(a, r - 0.015, z) + polar(a + s * math.pi / 2, 0.06) for r, z in ((lo, z0), (hi, z1))]
            out = polar(a + s * 0.8, 1)
            m.face([p[0], p[1], q[1], q[0]], shade(IRON, out), out)
    hexa([(0.36, 4.94), (0.58, 4.94), (0.58, 5.03), (0.22, 5.36), (0.11, 5.46)], [(IRON[2],) * 3, GOLD, IRON, IRON])
    hexa([(0.1, 5.44), (0.15, 5.54), (0.0, 5.82)], [GOLD, GOLD])


def post_crystal(m):
    pillar(m)
    ar.crystal(m, Vector((0, 0, 3.98)), (0, 0, 1), 0.27, 1.25, sides=6, spin=0.3)
    for a, r, ln in ((0.9, 0.13, 0.62), (3.0, 0.14, 0.7), (5.0, 0.12, 0.55)):
        ar.crystal(m, polar(a, 0.1, 3.98), polar(a, 0.6, 1), r, ln, sides=5, spin=a)


def beam(m, x0, x1, z, hy, hz, tones):
    """Barra a lo largo de X, sin tapas: los extremos quedan dentro de otra pieza."""
    for out, e in ((Vector((0, -1, 0)), UP), (Vector((0, 1, 0)), UP), (UP, Vector((0, 1, 0))), (-UP, Vector((0, 1, 0)))):
        c = Vector((0, out.y * hy, z + out.z * hz))
        w = e * (hz if e is UP else hy)
        X = Vector((1, 0, 0))
        tone = tones[0] if out.z > 0 else tones[2] if out.z < 0 else tones[0 if out.y < 0 else 1]
        m.face([c + X * x0 - w, c + X * x1 - w, c + X * x1 + w, c + X * x0 + w], tone, out)


def cuff(m, x, z, hy, hz, w):
    """Abrazadera dorada sobre una barra, con sus dos tapas."""
    beam(m, x - w, x + w, z, hy, hz, GOLD)
    for s in (-1, 1):
        m.face([Vector((x + s * w, a * hy, z + b * hz)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], GOLD[1], Vector((s, 0, 0)))


def segment(m):
    end = SPAN / 2 - SHAFT + 0.08
    for z in (LOW, HIGH):
        beam(m, -end, end, z, 0.13, 0.12, IRON)
        for s in (-1, 1):
            cuff(m, s * (end - 0.22), z, 0.18, 0.17, 0.11)                      # junto al pilar
    clear = SPAN - 2 * SHAFT
    for k in range(BARS):
        at = Vector((-clear / 2 + clear * (k + 1) / (BARS + 1), 0, 0))
        lathe(m, [(0.1, LOW + 0.08), (0.1, HIGH - 0.08)], [IRON], 4, at=at)
        if k % 2:
            mid = (LOW + HIGH) / 2
            lathe(m, [(0.09, mid - 0.2), (0.21, mid - 0.07), (0.21, mid + 0.07), (0.09, mid + 0.2)], [GOLD] * 3, 4, at=at)


PIECES = (("Env_FencePost_Linterna", post_lantern), ("Env_FencePost_Cristal", post_crystal), ("Env_FenceSegment_v2", segment))


def build(folder):
    cv.ROWS = ja.PALETTE
    maps = (cv.image("PaletaJardin", lambda c: c[0], folder, False), cv.image("MascaraJardin", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadJardin", lambda c: (c[2],) * 3, folder, True))
    mat, obs = cv.material("Vallas_Mat", *maps), []
    for name, make in PIECES:
        m = cv.Mesh()
        make(m)
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        print("VALLA", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", bb[0], "max", bb[1],
              "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs.append(ob)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", fu.export_kit(_obs, _args[0], "Vallas_Kit.fbx"))
