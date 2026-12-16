"""Puesto de Skins, a juego con los de Vender y Mejoras: Puesto_Skins y Skins_Maniqui (lo que gira).

Correr sobre una COPIA de modelos.blend (usa las piezas de blender-puestos.py):
    blender -b copia.blend -P tools/blender-puesto-skins.py -- <carpeta de salida> [export]
Escribe PaletaSkins.png, MascaraSkins.png y RugosidadSkins.png; con "export", también Skins_Kit.fbx.

1 unidad = 1 stud, frente hacia -Y. Origen del puesto en el centro de la base; el del maniquí, en el eje de la tarima a ras de
EJE. Los accesorios de muestra NO están en el modelo: en Roblox van copias de los reales, con su origen en CABEZA y ESPALDA
(respecto del maniquí), SOMBREROS y MOCHILA (respecto del puesto). Ver "Diseño técnico - Puesto de Skins nuevo".
"""
import bpy, importlib.util, math, os, random, sys
from mathutils import Vector

_spec = importlib.util.spec_from_file_location("puestos", os.path.join(os.path.dirname(os.path.abspath(__file__)), "blender-puestos.py"))
pu = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pu)
cv, fu, ar, box, bar, lathe, shade, polar, UP, TOPS = pu.cv, pu.fu, pu.ar, pu.box, pu.bar, pu.lathe, pu.shade, pu.polar, pu.UP, pu.TOPS
STONE, STEP, ROCK, GOLD, WOOD, CREAM, IRON, FRONT, FLOOR = (pu.STONE, pu.STEP, pu.ROCK, pu.GOLD, pu.WOOD, pu.CREAM, pu.IRON, pu.FRONT,
                                                            pu.FLOOR)
BALANZA, LETRERO, PANEL = pu.BALANZA, pu.LETRERO, pu.PANEL

PALETTE = [list(r) for r in pu.PALETTE]
PALETTE[2][3] = ((156, 92, 218), 0, 200)      # tela morada: clara, oscura, media
PALETTE[2][4] = ((86, 46, 142), 0, 215)
PALETTE[2][7] = ((120, 66, 184), 0, 205)
PALETTE[3][7] = ((178, 214, 240), 40, 60)     # espejo
PALETTE[1][7] = ((240, 249, 255), 120, 60)     # reflejo
PURPLE, MIRROR, SHINE = ((2, 3), (2, 7), (2, 4)), (3, 7), (1, 7)

EJE = Vector((0, -0.85, 0.72))                # donde va Skins_Maniqui
CABEZA, ESPALDA = Vector((0, 0, 3.72)), Vector((0, 0.46, 1.5))
SOMBREROS = (Vector((-3.0, -1.5, 3.02)), Vector((-2.0, -0.85, 3.5)))
MOCHILA = Vector((2.6, -1.55, 2.5))           # centro de la espalda del exhibidor

EAVE, RIDGE, HALF, TIP = 5.78, 7.25, 4.35, 2.3
Y0, Y1 = pu.ROOF_Y
YM = (Y0 + Y1) / 2
pu.roof_z = lambda y: EAVE + min(0.28, min(y - Y0, Y1 - y) * 0.5)


def tent(m):
    """Carpa de cuatro aguas en gajos, con banderines en el borde."""
    n, t = 8, 0.1
    v = lambda x, y, z: Vector((x, y, z))
    for s, y in ((-1, Y0), (1, Y1)):                                          # aguas de adelante y de atrás
        out = v(0, s * (RIDGE - EAVE), abs(YM - Y0))
        for k in range(n):
            a, b = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
            q = [v(a * HALF, y, EAVE), v(b * HALF, y, EAVE), v(b * TIP, YM, RIDGE), v(a * TIP, YM, RIDGE)]
            m.face(q, PURPLE[0] if k % 2 else PURPLE[1], out)
            m.face([p - UP * t for p in q], PURPLE[2], -out)
    for s in (-1, 1):                                                         # costados
        out = v(s * (RIDGE - EAVE), 0, HALF - TIP)
        for k in range(4):
            a, b = Y0 + (Y1 - Y0) * k / 4, Y0 + (Y1 - Y0) * (k + 1) / 4
            q = [v(s * HALF, a, EAVE), v(s * HALF, b, EAVE), v(s * TIP, YM, RIDGE)]
            m.face(q, PURPLE[0] if k % 2 else PURPLE[1], out)
            m.face([p - UP * t for p in q], PURPLE[2], -out)
    def pennants(a, b, out, count):
        for k in range(count):
            p, q = a.lerp(b, k / count), a.lerp(b, (k + 1) / count)
            mid = (p + q) / 2 - UP * 0.72
            tone = CREAM[0] if k % 2 else PURPLE[0]
            m.face([p, q, q - UP * 0.26, mid, p - UP * 0.26], tone, out)
            m.face([x - out * 0.03 for x in (p, q, q - UP * 0.26, mid, p - UP * 0.26)], PURPLE[2], -out)
    c = [v(-HALF, Y0, EAVE), v(HALF, Y0, EAVE), v(HALF, Y1, EAVE), v(-HALF, Y1, EAVE)]
    for k, (out, count) in enumerate(((FRONT, 11), (v(1, 0, 0), 5), (-FRONT, 11), (v(-1, 0, 0), 5))):
        pennants(c[k], c[(k + 1) % 4], out, count)
    for y in (Y0, Y1):                                                        # cordón dorado
        box(m, (0, y, EAVE), (2 * HALF + 0.16, 0.16, 0.16), GOLD, bottom=True)
    for x in (-HALF, HALF):
        box(m, (x, YM, EAVE), (0.16, Y1 - Y0, 0.16), GOLD, bottom=True)
    for p in c:                                                               # aristas
        bar(m, p, v(math.copysign(TIP, p.x), YM, RIDGE), 0.09, GOLD)
    bar(m, (-TIP, YM, RIDGE), (TIP, YM, RIDGE), 0.12, GOLD)
    for s in (-1, 1):
        lathe(m, [(0.14, -0.1), (0.26, 0.16), (0.14, 0.34), (0.0, 0.8)], [GOLD] * 3, 6, 0, v(s * TIP, YM, RIDGE))


def cloth(m, prof, y, folds, tones, deep=0.16):
    """Tela colgada con pliegues. prof: (z, x izquierda, x derecha), de arriba hacia abajo."""
    rows = [[Vector((x0 + (x1 - x0) * k / (2 * folds), y - (deep if k % 2 else 0), z)) for k in range(2 * folds + 1)] for z, x0, x1 in prof]
    for a, b in zip(rows, rows[1:]):
        for k in range(2 * folds):
            m.face([a[k], a[k + 1], b[k + 1], b[k]], tones[0] if k % 2 else tones[1], FRONT)


def curtains(m):
    y = 1.95
    cloth(m, [(5.45, -3.5, 3.5), (FLOOR, -3.5, 3.5)], y, 11, (PURPLE[1], PURPLE[2]), 0.12)
    box(m, (0, y + 0.1, (5.45 + FLOOR) / 2), (7.0, 0.1, 5.45 - FLOOR), (PURPLE[2],) * 3)     # revés
    bar(m, (-3.6, y - 0.22, 5.46), (3.6, y - 0.22, 5.46), 0.1, GOLD, 6)
    for s in (-1, 1):                                                         # cortinas recogidas
        X = lambda a, b: (min(s * a, s * b), max(s * a, s * b))
        cloth(m, [(5.4, *X(1.5, 3.5)), (4.0, *X(2.1, 3.48)), (2.5, *X(2.95, 3.42)), (1.5, *X(2.6, 3.48)), (FLOOR, *X(2.5, 3.5))], y - 0.3, 4,
              (PURPLE[0], PURPLE[1]), 0.2)
        box(m, (s * 3.18, y - 0.38, 2.5), (0.62, 0.34, 0.2), GOLD, bottom=True)


def pedestal(m):
    """Grada redonda de la tarima (la parte quieta)."""
    at = Vector((EJE.x, EJE.y, 0))
    lathe(m, [(1.5, FLOOR), (1.5, EJE.z - 0.1), (1.42, EJE.z - 0.02), (0, EJE.z - 0.02)], [STEP, TOPS(STEP), TOPS(STEP)], 14, 0, at)


def hat_counter(m):
    """Mostrador de piedra con dos hormas para sombreros."""
    x, y, w, d, top = -2.55, -1.3, 2.1, 1.5, 1.75
    box(m, (x, y, FLOOR + 0.12), (w, d, 0.24), STEP, 0.06)
    box(m, (x, y, (FLOOR + top) / 2), (w - 0.2, d - 0.2, top - FLOOR), STONE)
    f = y - d / 2 + 0.1
    box(m, (x, f - 0.02, 1.22), (1.3, 0.1, 0.72), PURPLE)
    for s in (-1, 1):
        box(m, (x, f - 0.05, 1.22 + s * 0.4), (1.5, 0.16, 0.1), GOLD, bottom=True)
        box(m, (x + s * 0.7, f - 0.05, 1.22), (0.1, 0.16, 0.72), GOLD)
    box(m, (x, f - 0.09, 1.22), (0.32, 0.06, 0.32), GOLD, rot=(0, math.pi / 4, 0), bottom=True)
    box(m, (x, y, top + 0.05), (w - 0.02, d - 0.02, 0.1), GOLD)
    box(m, (x, y, top + 0.2), (w + 0.14, d + 0.14, 0.2), WOOD, 0.06, bottom=True)
    for p in SOMBREROS:
        z = top + 0.3
        lathe(m, [(0.34, z), (0.3, z + 0.08), (0.09, z + 0.12), (0.09, p.z - 0.62)], [GOLD] * 3, 8, 0, Vector((p.x, p.y, 0)))
        lathe(m, [(0.16, -0.66), (0.42, -0.5), (0.5, -0.22), (0.36, -0.05), (0, 0)], [CREAM] * 4, 8, 0.4, p)


def pack_stand(m):
    """Columna de piedra con un respaldo para la mochila, de cara a la plaza."""
    x, y = MOCHILA.x, MOCHILA.y
    at = Vector((x, y + 0.1, 0))
    lathe(m, [(0.82, FLOOR), (0.82, 0.66), (0.62, 0.74), (0.56, 1.34), (0.74, 1.42), (0.74, 1.6), (0, 1.6)],
          [STEP, TOPS(STEP), STONE, GOLD, GOLD, TOPS(STONE)], 8, math.pi / 8, at)
    box(m, (x, y + 0.14, 2.3), (0.3, 0.2, 1.5), WOOD, bottom=True)
    box(m, (x, y + 0.12, 3.02), (1.3, 0.24, 0.2), WOOD, 0.05, bottom=True)
    for s in (-1, 1):
        box(m, (x + s * 0.65, y + 0.12, 3.02), (0.14, 0.3, 0.28), GOLD, bottom=True)


def mirror(m):
    """Espejo ovalado de pie, atrás a la izquierda."""
    c, turn = Vector((-2.0, 1.15, 3.0)), (0, 0, 0.35)
    t = pu.At(m, c, turn)
    oval = lambda r, y: [Vector((math.cos(a) * r, y, math.sin(a) * r * 1.7)) for a in (k * math.tau / 14 for k in range(14))]
    inn, mid, out, back = oval(0.82, -0.06), oval(0.9, -0.16), oval(1.06, -0.1), oval(1.06, 0.1)
    t.face(inn, MIRROR, FRONT)
    t.face([Vector((x, -0.075, z)) for x, z in ((-0.5, -0.1), (-0.28, -0.1), (0.4, 1.0), (0.18, 1.14))], SHINE, FRONT)      # reflejo
    t.face(back, WOOD[1], -FRONT)
    for a, b, tone, o in ((inn, mid, GOLD[1], -1), (mid, out, GOLD[0], 0.4), (out, back, GOLD[1], 1)):
        for k in range(14):
            j = (k + 1) % 14
            r = a[k] + a[j]
            t.face([a[k], a[j], b[j], b[k]], tone, Vector((r.x * o, -0.6 if a is not out else 0, r.z * o)))
    for s in (-1, 1):
        bar(t, (s * 1.16, 0, -2.5), (s * 1.16, 0, 0.5), 0.1, WOOD)
        box(t, (s * 1.16, 0, -2.5), (0.26, 0.9, 0.16), GOLD, 0.04)
        lathe(t, [(0.12, 0.5), (0.17, 0.62), (0, 0.85)], [GOLD] * 2, 6, 0, Vector((s * 1.16, 0, 0)))
    bar(t, (-1.16, 0, -2.1), (1.16, 0, -2.1), 0.08, WOOD)
    lathe(t, [(0.0, 1.75), (0.2, 2.0), (0.0, 2.35)], [(PURPLE[0],) * 3] * 2, 5, 0)


def helmet(m, p):
    """Emblema del letrero: casco de minero dorado con su lámpara."""
    p = p + Vector((0, 0.06, -0.02))
    lathe(m, [(0.74, 0.0), (0.74, 0.1), (0.54, 0.12), (0.5, 0.4), (0.3, 0.62), (0, 0.68)], [GOLD, TOPS(GOLD), GOLD, GOLD, GOLD], 10, 0, p)
    box(m, p + Vector((0, 0, 0.42)), (0.16, 1.02, 0.58), GOLD, 0.1)
    pu.disc(m, p + Vector((0, -0.44, 0.34)), 0.21, 0.16, IRON, 8, (math.pi / 2, 0, 0))
    t = pu.At(m, p + Vector((0, -0.61, 0.34)), (math.pi / 2, 0, 0))
    t.face([polar(k * math.tau / 8, 0.15, 0.01) for k in range(8)], pu.GLASS, UP)


def puesto(m, rnd):
    pu.base(m)
    pu.frame_posts(m, 3.75)
    curtains(m)
    mirror(m)
    tent(m)
    pu.sign(m, (PURPLE[1], PURPLE[1], PURPLE[2]), helmet)
    pedestal(m)
    hat_counter(m)
    pack_stand(m)
    ar.crystal(m, Vector((2.2, 0.9, FLOOR - 0.05)), (0.1, 0, 1), 0.3, 1.3)
    ar.crystal(m, Vector((2.62, 0.7, FLOOR - 0.05)), (0.5, -0.2, 1), 0.2, 0.85, 5)
    ar.crystal(m, Vector((1.85, 0.7, FLOOR - 0.05)), (-0.5, -0.2, 1), 0.17, 0.7, 5)


def maniqui(m, rnd):
    """Tarima con el maniquí de madera. Medidas del cuerpo de un jugador, para que le queden los accesorios."""
    lathe(m, [(1.3, 0), (1.3, 0.1), (1.18, 0.16), (0, 0.16)], [GOLD, TOPS(GOLD), TOPS(STONE)], 14)
    for k in range(7):
        pu.disc(m, polar(k * math.tau / 7, 1.0, 0.16), 0.08, 0.05, (PURPLE[0],) * 3, 5)
    lathe(m, [(0.42, 0.16), (0.36, 0.28), (0.12, 0.34), (0.12, 0.62)], [GOLD] * 3, 8)
    pale, vest = (CREAM[2],) * 3, (PURPLE[0],) * 3      # gira: un solo tono por pieza, la sombra la pone el juego
    box(m, (0, 0, 0.98), (1.2, 0.76, 0.72), pale, top=(-0.14, -0.05), bottom=True)       # cintura
    box(m, (0, 0, 1.86), (1.5, 0.9, 1.04), pale, 0.14, top=(-0.12, 0))                    # pecho
    for s in (-1, 1):
        box(m, (s * 0.53, -0.02, 1.8), (0.6, 0.98, 0.9), vest, 0.05, top=(-0.07, 0), bottom=True)     # chaleco abierto
        lathe(pu.At(m, (s * 0.86, 0, 2.06), (0, s * math.pi / 2, 0)), [(0.3, 0), (0.3, 0.1), (0.16, 0.2), (0, 0.2)], [GOLD, GOLD, TOPS(GOLD)], 8)
    for z in (1.62, 1.86, 2.1):                                                           # botones
        box(m, (0, -0.47, z), (0.11, 0.06, 0.11), GOLD, bottom=True)
    box(m, (0, 0, 1.36), (1.56, 0.98, 0.16), WOOD, bottom=True)                           # cinturón
    box(m, (0, -0.5, 1.36), (0.32, 0.08, 0.28), GOLD, bottom=True)
    lathe(m, [(0.5, 2.32), (0.54, 2.42), (0.36, 2.54)], [(PURPLE[1],) * 3] * 2, 8)              # pañuelo
    lathe(m, [(0.3, 2.34), (0.3, 2.54)], [GOLD], 8)
    z0, z1, r, c = 2.52, CABEZA.z, 0.6, 0.2                                              # cabeza de cantos cortados
    ring = lambda k, z: [Vector((x * k, y * k, z)) for x, y in ((-r + c, -r), (r - c, -r), (r, -r + c), (r, r - c), (r - c, r), (-r + c, r),
                                                              (-r, r - c), (-r, -r + c))]
    rings = [ring(0.74, z0), ring(0.94, z0 + 0.18), ring(0.94, z1 - 0.46), ring(0.76, z1 - 0.2), ring(0.4, z1 - 0.04)]
    for a, b in zip(rings, rings[1:]):
        for k in range(8):
            j = (k + 1) % 8
            o = a[k] + a[j]
            m.face([a[k], a[j], b[j], b[k]], shade(pale, Vector((o.x, o.y, 0.3))), Vector((o.x, o.y, 0)))
    m.face(rings[-1], pale[0], UP)
    for s in (-1, 1):                                                                    # ojitos
        box(m, (s * 0.2, -0.565, 3.06), (0.12, 0.04, 0.22), (IRON[2],) * 3, bottom=True)


PIECES = (("Puesto_Skins", puesto, 9), ("Skins_Maniqui", maniqui, 10))


def build(folder):
    cv.ROWS = PALETTE
    maps = (cv.image("PaletaSkins", lambda c: c[0], folder, False), cv.image("MascaraSkins", lambda c: (c[1],) * 3, folder, True),
            cv.image("RugosidadSkins", lambda c: (c[2],) * 3, folder, True))
    mat, obs = cv.material("Skins_Mat", *maps), []
    for name, make, seed in PIECES:
        m = cv.Mesh()
        make(m, random.Random(seed))
        me = m.finish(name)
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.data.collections["Entorno"].objects.link(ob)
        bb = [[round(f(v.co[k] for v in me.vertices), 2) for k in range(3)] for f in (min, max)]
        print("SKINS", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons), "min", bb[0], "max", bb[1],
              "area0", sum(p.area < 1e-5 for p in me.polygons))
        obs.append(ob)
    return obs


if __name__ == "__main__":
    _args = sys.argv[sys.argv.index("--") + 1:]
    _obs = build(_args[0])
    if "export" in _args:
        print("FBX", fu.export_kit(_obs, _args[0], "Skins_Kit.fbx"))
