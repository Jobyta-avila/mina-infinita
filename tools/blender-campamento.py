"""Piezas del campamento del spawn en modelos.blend: Env_Fountain, Env_LampPost, Env_Bench, Env_FlowerBed,
Env_RailCurve, Env_GrassTuft, Env_GrassTuftDark, Env_Wildflowers (pasto y flores sueltas del césped),
Env_OakTree y Env_CrystalTree (roble y árbol de cristales).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-campamento.py", encoding="utf-8").read())
Para exportar cada pieza a assets/models/<nombre>.fbx, antes definir EXPORT_CAMPAMENTO = True.

Reutiliza el kit de tools/blender-entorno.py (Kit, PaletaEntorno, Entorno_Mat, export): no hay texturas nuevas.
Mismas reglas: 1 unidad = 1 stud, Z arriba, frente a -Y, origen en el centro de la base, escala 1.

- Env_Fountain: pila octogonal de ~9.4 de diámetro con borde de 1.5 de alto; el fondo de la pila queda a z = 0.9 y
  el agua la pone Roblox (disco a z ~1.25). En el centro, columna con un racimo de cristales morados que brillan.
- Env_RailCurve: tramo de vía de 45° con radio 12 en el eje; mismo ancho que Env_RailStraight (rieles a ±1.0).
  El origen es el INICIO del eje (no el centro de la base): empieza en (0, 0) yendo hacia +Y y gira hacia -X;
  termina en (-12 + 12 cos 45°, 12 sin 45°) = (-3.515, 8.485) mirando 45° hacia -X.
"""
import bpy, math, os, random
from mathutils import Vector

_TOOLS = os.path.normpath(os.path.join(os.path.dirname(bpy.data.filepath), "..", "..", "tools"))
_src = open(os.path.join(_TOOLS, "blender-entorno.py"), encoding="utf-8").read().replace("RESULT = main()", "")
exec(_src, globals())  # Kit, crystal, hang_lantern, images, env_material, export, uv_of...

EXPORT = globals().get("EXPORT_CAMPAMENTO", False)
RAIL_R, RAIL_DEG = 12.0, 45.0


def fountain():
    k = Kit()
    rng = random.Random(23)
    S = 8
    k.cyl((0, 0, 0), 4.9, 0.3, 'stone_d', segs=S, spin=22.5)                       # escalón
    k.cyl((0, 0, 0.3), 4.0, 0.6, 'stone_m', segs=S, spin=22.5)                      # fondo de la pila
    r, t = 4.35, 0.7                                                                # borde: 8 tramos
    side = 2 * (r + t / 2) * math.tan(math.pi / S) + 0.02
    for i in range(S):
        a = math.radians(360 / S * i)
        k.box((math.cos(a) * r, math.sin(a) * r, 0.3 + 0.6), (t, side, 1.2), 'stone_l', bevel=0.1,
              rot=(0, 0, math.degrees(a)))
    k.cyl((0, 0, 0.9), 1.25, 1.7, 'stone_m', r2=0.85, segs=S, spin=22.5)            # columna
    k.cyl((0, 0, 2.6), 1.7, 0.35, 'stone_l', segs=S, spin=22.5)                     # plato de arriba
    k.cyl((0, 0, 2.95), 0.7, 0.6, 'stone_d', r2=0.55, segs=S, spin=22.5)
    for base, rr, h, rot in (((0, 0, 3.5), 0.45, 2.4, (0, 0, 0)),                   # racimo de cristales
                             ((0.45, 0.1, 3.45), 0.3, 1.5, (0, 24, 0)),
                             ((-0.35, 0.35, 3.45), 0.3, 1.4, (-20, -18, 0)),
                             ((-0.1, -0.45, 3.45), 0.26, 1.2, (24, 8, 0))):
        crystal(k, base, rr, h, 'purple', rot=rot, segs=6, spin=rng.uniform(0, 60))
    return k


def lamp_post():
    k = Kit()
    k.box((0, 0, 0.3), (1.1, 1.1, 0.6), 'stone_m', bevel=0.1)                       # zócalo
    k.box((0, 0, 3.2), (0.42, 0.42, 5.2), 'wood_d', bevel=0.06)                     # poste
    k.box((0, 0, 1.0), (0.55, 0.55, 0.2), 'metal_d', bevel=0.03)                    # abrazaderas
    k.box((0, 0, 5.6), (0.55, 0.55, 0.2), 'metal_d', bevel=0.03)
    k.box((0, 0, 5.85), (0.8, 0.8, 0.12), 'metal_d', bevel=0.02)                    # plato del farol
    hang_lantern(k, 0, 0, 5.9)
    return k


def bench():
    k = Kit()
    for y in (-0.42, 0.0, 0.42):                                                    # asiento (3 tablas)
        k.box((0, y, 1.15), (5.0, 0.38, 0.16), 'wood_l', bevel=0.05)
    for z in (1.75, 2.3):                                                           # respaldo (detrás, +Y)
        k.box((0, 0.78, z), (5.0, 0.14, 0.36), 'wood_l', bevel=0.05, rot=(-12, 0, 0))
    for x in (-2.0, 2.0):                                                           # patas de metal
        k.box((x, -0.35, 0.55), (0.22, 0.2, 1.1), 'metal_d', bevel=0)
        k.box((x, 0.6, 1.2), (0.22, 0.2, 2.4), 'metal_d', bevel=0, rot=(-8, 0, 0))
        k.box((x, 0.1, 1.02), (0.24, 1.2, 0.14), 'metal_d', bevel=0)
    return k


def flower_bed():
    k = Kit()
    rng = random.Random(57)
    k.cyl((0, 0, 0), 2.1, 0.35, 'bark', r2=1.95, segs=8, spin=22.5)                 # tierra
    bushes = [(-1.0, -0.3, 0.95), (0.9, -0.4, 0.85), (0.1, 0.6, 1.0), (-0.3, -0.9, 0.7), (1.2, 0.7, 0.7)]
    for x, y, r in bushes:
        k.cyl((x, y, 0.3), r, r * 0.9, rng.choice(['pine_l', 'pine']), r2=r * 0.45, segs=7,
              spin=rng.uniform(0, 51))
    for i in range(18):                                                             # flores
        a = rng.uniform(0, 2 * math.pi)
        d = rng.uniform(0.3, 1.6)
        x, y = math.cos(a) * d, math.sin(a) * d * 0.85
        z = 0.75 + rng.uniform(0, 0.35)
        k.gem((x, y, z), 0.3, 0.42, rng.choice(['gold', 'purple', 'sack', 'gold', 'purple']), segs=5)
    return k


def rail_curve():
    k = Kit()
    R, th = RAIL_R, math.radians(RAIL_DEG)
    point = lambda rr, t: (-R + rr * math.cos(t), rr * math.sin(t))
    n_sleep = 8
    for i in range(n_sleep):                                                        # traviesas
        t = th * (i + 0.5) / n_sleep
        x, y = point(R, t)
        k.box((x, y, 0.125), (3.0, 0.6, 0.25), 'wood_d', bevel=0.06, rot=(0, 0, math.degrees(t)))
    n = 8
    for off in (-1.0, 1.0):                                                         # rieles en tramos
        rr = R + off
        for i in range(n):
            t0, t1 = th * i / n, th * (i + 1) / n
            tm = (t0 + t1) / 2
            ln = 2 * rr * math.sin((t1 - t0) / 2) + 0.04
            x, y = point(rr, tm)
            k.box((x, y, 0.29), (0.36, ln, 0.08), 'metal_d', bevel=0, rot=(0, 0, math.degrees(tm)))
            k.box((x, y, 0.415), (0.24, ln, 0.17), 'metal', bevel=0, rot=(0, 0, math.degrees(tm)))
    return k


def _tuft(k, rng, n, h0, h1, spread, colors):
    """Mata de hojas en punta (conos de 3 lados) que se abren hacia afuera."""
    for i in range(n):
        a = 2 * math.pi * i / n + rng.uniform(-0.3, 0.3)
        d = rng.uniform(0, spread)
        x, y = math.cos(a) * d, math.sin(a) * d
        lean = rng.uniform(12, 32)
        rot = (-math.sin(a) * lean, math.cos(a) * lean, 0)                          # se inclina hacia afuera
        k.cyl((x, y, 0), rng.uniform(0.09, 0.14), rng.uniform(h0, h1), rng.choice(colors), r2=0.001,
              segs=3, rot=rot, spin=rng.uniform(0, 120))


def grass_tuft():
    k = Kit()
    _tuft(k, random.Random(71), 9, 0.8, 1.4, 0.3, ['pine_l', 'pine_l', 'pine'])
    return k


def grass_tuft_dark():
    k = Kit()
    _tuft(k, random.Random(73), 8, 0.7, 1.2, 0.28, ['pine', 'pine', 'pine_d'])
    return k


def wildflowers():
    k = Kit()
    rng = random.Random(79)
    _tuft(k, rng, 5, 0.4, 0.75, 0.3, ['pine_l', 'pine'])
    for i in range(3):                                                              # tallo + flor
        a = 2 * math.pi * i / 3 + rng.uniform(-0.4, 0.4)
        d = rng.uniform(0.15, 0.4)
        x, y = math.cos(a) * d, math.sin(a) * d
        h = rng.uniform(0.6, 0.95)
        k.cyl((x, y, 0), 0.04, h, 'pine', segs=3)
        k.gem((x, y, h + 0.05), 0.24, 0.1, rng.choice(['sack', 'gold_d']), segs=5)          # pétalos
        k.gem((x, y, h + 0.09), 0.08, 0.14, 'wood_m', segs=4)                         # centro
    return k


def _lean(a, deg):
    """Giro que inclina el eje Z `deg` grados hacia la dirección `a` (radianes, en el plano XY)."""
    return (-math.sin(a) * deg, math.cos(a) * deg, 0)


def _tip(base, rot, h):
    return tuple(Vector(base) + rot_matrix(rot).to_3x3() @ Vector((0, 0, h)))


def _roots(k, rng, r):
    for i in range(3):
        a = 2 * math.pi * i / 3 + rng.uniform(-0.3, 0.3)
        k.cyl((math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, 0), r * 0.5, r * 1.6, 'bark', r2=0.05, segs=4,
              rot=_lean(a, 62))


def _blob(k, center, r, h, color, spin):
    """Bulto facetado de copa: dos troncos de cono unidos por su parte más ancha."""
    x, y, z = center
    k.cyl((x, y, z - h / 2), r * 0.55, h * 0.45, color, r2=r, segs=7, spin=spin)
    k.cyl((x, y, z - h / 2 + h * 0.45), r, h * 0.55, color, r2=r * 0.4, segs=7, spin=spin)


def oak_tree():
    k = Kit()
    rng = random.Random(101)
    k.cyl((0, 0, 0), 0.8, 4.4, 'bark', r2=0.5, segs=6)                              # tronco
    _roots(k, rng, 0.75)
    for i in range(3):                                                              # ramas
        a = 2 * math.pi * i / 3 + 0.5
        k.cyl((0, 0, 3.4), 0.3, 2.0, 'bark', r2=0.16, segs=5, rot=_lean(a, 45))
    for c, r, h, col in (((0, 0, 6.3), 2.9, 3.5, 'pine'), ((1.7, 0.7, 5.5), 2.1, 2.7, 'pine_l'),
                         ((-1.6, -0.6, 5.6), 2.2, 2.7, 'pine_d'), ((0.3, -1.5, 7.0), 1.8, 2.4, 'pine_l'),
                         ((-0.5, 1.3, 7.3), 1.7, 2.1, 'pine')):
        _blob(k, c, r, h, col, rng.uniform(0, 51))
    return k


def crystal_tree():
    k = Kit()
    rng = random.Random(103)
    k.cyl((0, 0, 0), 0.65, 3.4, 'bark', r2=0.4, segs=6)                             # tronco
    top_rot = (6, -8, 0)
    k.cyl((0, 0, 3.3), 0.4, 1.8, 'bark', r2=0.22, segs=6, rot=top_rot)
    _roots(k, rng, 0.6)
    tips = [(_tip((0, 0, 3.3), top_rot, 1.8), top_rot)]
    for i in range(4):                                                              # ramas secas
        a = 2 * math.pi * i / 4 + rng.uniform(-0.35, 0.35)
        z = rng.uniform(2.2, 3.4)
        lean = rng.uniform(48, 62)
        ln = rng.uniform(2.2, 2.9)
        rot = _lean(a, lean)
        k.cyl((0, 0, z), 0.24, ln, 'bark', r2=0.1, segs=5, rot=rot)
        tips.append((_tip((0, 0, z), rot, ln - 0.1), _lean(a, lean * 0.45)))
    for (x, y, z), rot in tips:                                                     # racimos de cristales
        crystal(k, (x, y, z), 0.34, rng.uniform(1.5, 2.0), 'purple', rot=rot, segs=6, spin=rng.uniform(0, 60))
        for j in range(2):
            b = rng.uniform(0, 2 * math.pi)
            crystal(k, (x + math.cos(b) * 0.22, y + math.sin(b) * 0.22, z - 0.05), 0.2, rng.uniform(0.8, 1.2),
                    rng.choice(['purple', 'purple_d']), rot=(rot[0] - math.sin(b) * 22, rot[1] + math.cos(b) * 22, 0),
                    segs=5, spin=rng.uniform(0, 60))
    return k


CAMP = [("Env_Fountain", fountain), ("Env_LampPost", lamp_post), ("Env_Bench", bench),
        ("Env_FlowerBed", flower_bed), ("Env_RailCurve", rail_curve),
        ("Env_GrassTuft", grass_tuft), ("Env_GrassTuftDark", grass_tuft_dark), ("Env_Wildflowers", wildflowers),
        ("Env_OakTree", oak_tree), ("Env_CrystalTree", crystal_tree)]
# Para construir solo algunas: ONLY_CAMPAMENTO = {"Env_GrassTuft", ...} antes de correr.
ONLY = globals().get("ONLY_CAMPAMENTO")


def build():
    pal, mask = images()
    mat = env_material(pal, mask)
    col = bpy.data.collections["Entorno"]
    out, x = {}, 0.0
    for name, fn in CAMP:
        if ONLY and name not in ONLY:
            continue
        me = fn().finish(name)
        me.materials.clear()
        me.materials.append(mat)
        ob = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
        ob.data = me
        if ob.name not in col.objects:
            col.objects.link(ob)
        co = [v.co for v in me.vertices]
        lo = [min(c[i] for c in co) for i in range(3)]
        hi = [max(c[i] for c in co) for i in range(3)]
        x += -lo[0]
        ob.location = (x, 98 if ONLY else 90, 0)
        ob.rotation_euler = (0, 0, 0)
        ob.scale = (1, 1, 1)
        x += hi[0] + 3.0
        c = [(lo[i] + hi[i]) / 2 for i in range(3)]
        info = {"size": [round(hi[i] - lo[i], 2) for i in range(3)],
                "minZ": round(lo[2], 2), "tris": sum(len(p.vertices) - 2 for p in me.polygons),
                # centro de la caja respecto del origen, en ejes locales de Roblox (X = -x, Y = z, Z = y)
                "offset": [round(-c[0], 3), round(c[2], 3), round(c[1], 3)]}
        if EXPORT:
            info["fbx"] = export(ob)
        out[name] = info
    return out


RESULT = build()
