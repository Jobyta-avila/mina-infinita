"""Genera Env_EnchantedTree: árbol encantado low-poly facetado (tronco en S, copas en racimos, cristales y farolillos).

Correr con Blender en segundo plano (no guarda modelos.blend):
    blender.exe -b assets/models/modelos.blend --factory-startup -P tools/blender-arbol.py -- [render.png]

Usa las primitivas y el armado de tools/blender-accesorios.py (1 unidad = 1 stud, un objeto por material de Roblox
con "roblox_material", sombreado plano). Diferencias:
- El origen es el centro del tronco a ras del suelo: nada baja de Z = 0, así que en Studio apoya en el césped.
- Mide unos 12 studs de alto, entre el roble (8.4) y el pino (14.4) del Spawn.
- Escribe assets/models/Env_EnchantedTree.fbx. Con una ruta después de "--" también renderiza una vista previa.
"""
import bpy, os, sys, math, random

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_ns = {"ACCESORIOS_SOLO_FUNCIONES": True, "__name__": "accesorios"}
exec(open(os.path.join(_tools, "blender-accesorios.py"), encoding="utf-8").read(), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__")})

import bmesh
from mathutils import Vector

NAME = "Env_EnchantedTree"
COLLECTION = "Entorno_Arbol"
rng = random.Random(7)

# El primero es el objeto principal (corteza). Colores y materiales de Roblox del pedido.
MATERIALS.update({
    "Mat_TreeBark": ((74, 53, 37), "SmoothPlastic"),        # #4A3525
    "Mat_FoliageGreen": ((46, 125, 79), "SmoothPlastic"),   # #2E7D4F
    "Mat_FoliageViolet": ((76, 29, 149), "SmoothPlastic"),  # #4C1D95
    "Mat_MagicCrystal": ((168, 85, 247), "Neon"),           # #A855F7
    "Mat_MetalDark": ((46, 44, 54), "Metal"),
})


# ---------- primitivas propias ----------

def spline(points, steps):
    """Catmull-Rom por los puntos de control: `steps` tramos entre cada par."""
    p = [Vector(x) for x in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        for s in range(steps):
            t = s / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                              + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(p[-2])
    return out


def tube(bm, path, radii, sides=6, cap=True):
    """Tubo facetado por `path` (lista de Vector) con un radio por punto. Marco por transporte paralelo (sin giros)."""
    n = len(path)
    tangents = [(path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized() for i in range(n)]
    up = Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((1, 0, 0))
    u = tangents[0].cross(up).normalized()
    rings = []
    for i in range(n):
        t = tangents[i]
        u = (u - t * u.dot(t)).normalized()
        v = t.cross(u)
        rings.append([bm.verts.new(path[i] + radii[i] * (math.cos(2 * math.pi * k / sides) * u
                                                          + math.sin(2 * math.pi * k / sides) * v))
                      for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if cap:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    return rings


def limb(bm, points, r0, r1, steps=1, sides=6):
    """Rama o raíz: spline por `points`, de radio r0 a r1."""
    path = spline(points, steps)
    n = len(path) - 1
    tube(bm, path, [r0 + (r1 - r0) * (i / n) ** 0.8 for i in range(n + 1)], sides)
    return path


def blob(green, violet, center, r, squash=0.62):
    """Copa: icosfera achatada y deformada. Las caras que miran hacia abajo van al morado (matiz inferior)."""
    tmp = bmesh.new()
    vs = bmesh.ops.create_icosphere(tmp, subdivisions=2, radius=r)['verts']
    for v in vs:
        v.co.z *= squash
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.6, 0.6))) * r * 0.09
        v.co += Vector(center)
    tmp.normal_update()
    for f in tmp.faces:
        dst = violet if f.normal.z < -0.55 else green
        dst.faces.new([dst.verts.new(v.co) for v in f.verts])
    tmp.free()
    return Vector(center) + Vector((0, 0, r * squash * 0.9))   # la cima, para los cristales


def cluster(bm, base, size=1.0, count=3, tilt=0.45):
    """Grupo de cristales hexagonales afilados que salen de `base`, abiertos en abanico."""
    a0 = rng.uniform(0, 2 * math.pi)
    crystal(bm, base, 0.17 * size, 0.55 * size, 0.32 * size, rot=(0, 0, 0))
    for i in range(count - 1):
        a = a0 + i * 2 * math.pi / (count - 1)
        crystal(bm, Vector(base) + Vector((math.cos(a), math.sin(a), -0.05)) * 0.16 * size,
                0.12 * size, 0.38 * size, 0.24 * size, rot=(-tilt * math.sin(a), tilt * math.cos(a), 0))


def lantern(metal, glow, top):
    """Farolillo colgando de `top` (la cara de abajo de una rama): gancho grueso, tapa, núcleo de cristal y punta."""
    x, y, z = top
    cyl(metal, (x, y, z - 0.14), 0.2, 0.12, sides=6, rot=(math.pi / 2, 0, 0), bevel=0)   # aro del gancho (grueso)
    cyl(metal, (x, y, z - 0.42), 0.06, 0.36, sides=4, bevel=0)                           # barra
    cyl(metal, (x, y, z - 0.62), 0.3, 0.12, r2=0.18, sides=6, bevel=0)                   # tapa
    gem(glow, (x, y, z - 0.98), 0.24, 0.34, sides=6)                                      # núcleo
    cyl(metal, (x, y, z - 1.3), 0.14, 0.08, r2=0.2, sides=6, bevel=0)                    # base
    gem(metal, (x, y, z - 1.42), 0.08, 0.08, sides=6)                                     # punta


# ---------- el árbol ----------

TRUNK = [(0, 0, 0), (0.25, 0.1, 1.6), (0.55, 0.05, 3.2), (0.3, -0.15, 4.8), (-0.2, -0.05, 6.4), (-0.35, 0.1, 7.8)]

# (puntos de control desde dentro del tronco hasta la punta, radio inicial, radio final, copas en la punta)
BRANCHES = [
    ([(0.4, 0, 3.3), (-1.2, 0.2, 3.9), (-2.9, 0.4, 4.3), (-4.0, 0.3, 5.0)], 0.42, 0.16,
     [((-4.3, 0.2, 5.5), 1.55), ((-3.1, 0.7, 5.8), 1.2)]),
    ([(0.5, 0, 3.9), (1.8, -0.3, 4.3), (3.2, -0.5, 4.6), (4.1, -0.3, 5.2)], 0.38, 0.15,
     [((4.3, -0.3, 5.6), 1.4), ((3.4, -1.1, 5.4), 1.0)]),
    ([(0.1, 0, 5.4), (1.3, 0.6, 6.4), (2.6, 1.2, 7.1), (3.4, 1.4, 7.8)], 0.36, 0.14,
     [((3.6, 1.4, 8.2), 1.6), ((2.5, 2.1, 8.0), 1.15)]),
    ([(-0.1, 0, 5.9), (-1.2, -0.7, 6.9), (-2.4, -1.3, 7.6), (-3.0, -1.5, 8.3)], 0.34, 0.13,
     [((-3.1, -1.5, 8.7), 1.5), ((-2.0, -2.2, 8.5), 1.1)]),
    ([(-0.3, 0.05, 7.4), (-0.9, 1.1, 8.4), (-1.4, 1.9, 9.3)], 0.3, 0.13,
     [((-1.6, 2.0, 9.7), 1.45)]),
]
TOP = [((-0.2, 0.1, 10.0), 2.0), ((1.0, -0.6, 9.6), 1.45), ((-1.1, -0.5, 9.4), 1.3)]
ROOT_ANGLES = [0.2, 1.25, 2.3, 3.3, 4.3, 5.35]
CRYSTAL_TOPS = [0, 4, 8, 9]            # índices de copas que llevan cristales encima
LANTERNS = [(0, 0.55), (1, 0.6), (2, 0.4)]  # (rama, fracción del largo)


def enchanted_tree(part):
    bark, green, violet = part("Mat_TreeBark"), part("Mat_FoliageGreen"), part("Mat_FoliageViolet")
    glow, metal = part("Mat_MagicCrystal"), part("Mat_MetalDark")

    trunk = spline(TRUNK, 2)
    n = len(trunk) - 1
    tube(bark, trunk, [1.05 - 0.6 * (i / n) ** 0.7 for i in range(n + 1)], sides=6)

    for a in ROOT_ANGLES:                                  # raíces: salen del tronco y bajan hasta el suelo
        d = Vector((math.cos(a), math.sin(a), 0))
        reach = rng.uniform(2.3, 2.9)
        limb(bark, [d * 0.3 + Vector((0, 0, 1.2)), d * 1.0 + Vector((0, 0, 0.55)),
                    d * (reach * 0.7) + Vector((0, 0, 0.15)), d * reach + Vector((0, 0, 0.0))], 0.5, 0.1, sides=5)

    tops = []
    paths = []
    for points, r0, r1, crowns in BRANCHES:
        paths.append(limb(bark, points, r0, r1))
        for c, r in crowns:
            tops.append(blob(green, violet, c, r))
    for c, r in TOP:
        tops.append(blob(green, violet, c, r))

    for i in CRYSTAL_TOPS:                                 # cristales sobre algunas copas
        cluster(glow, tops[i] - Vector((0, 0, 0.15)), size=rng.uniform(0.9, 1.2))
    cluster(glow, (0.85, -0.35, 3.55), size=1.3, count=4, tilt=0.6)   # en la bifurcación baja

    for b, f in LANTERNS:                                  # farolillos colgando de las ramas bajas
        path = paths[b]
        p = path[int(f * (len(path) - 1))]
        lantern(metal, glow, (p.x, p.y, p.z - 0.2))

    # Nada por debajo del suelo: las raíces quedan planas sobre el césped.
    for v in bark.verts:
        v.co.z = max(v.co.z, 0.0)


def render(objects, path):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 40
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 900
    for o in sc.objects:
        if o not in objects:
            o.hide_render = True
    lin = lambda c: (c / 255 / 12.92) if c <= 10 else ((c / 255 + 0.055) / 1.055) ** 2.4
    for ob in objects:                     # solo para la vista previa: los colores del pedido van en sRGB
        m = ob.data.materials[0]
        rgb = MATERIALS[m.name][0]
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
        if m["roblox_material"] == "Neon":
            bsdf.inputs["Emission Color"].default_value = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
            bsdf.inputs["Emission Strength"].default_value = 1.6
    world = bpy.data.worlds.new("ArbolWorld")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.76, 0.8, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.world = world
    sun = bpy.data.objects.new("ArbolSol", bpy.data.lights.new("ArbolSol", 'SUN'))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.7, 0.2, 0.8)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("ArbolCam", bpy.data.cameras.new("ArbolCam"))
    cam.data.lens = 50
    sc.collection.objects.link(cam)
    target = Vector((0, 0, 5.4))
    cam.location = target + Vector((14, -20, 6.5))
    cam.rotation_euler = (target - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def run():
    col = bpy.data.collections.new(COLLECTION)
    bpy.context.scene.collection.children.link(col)
    handle, objects = build(col, NAME, enchanted_tree, (0, 0, 0))
    bpy.context.view_layer.update()
    tris = {ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in objects}
    coords = [ob.matrix_world @ v.co for ob in objects for v in ob.data.vertices]
    zmin = min(c.z for c in coords)
    report = {"objects": [(ob.name, ob.data.materials[0].name, ob.data.materials[0]["roblox_material"])
                          for ob in objects],
              "tris": tris, "total_tris": sum(tris.values()),
              "dims": [round(max(c[k] for c in coords) - min(c[k] for c in coords), 2) for k in range(3)],
              "zmin": round(zmin, 4), "origin": tuple(handle.location)}
    report["fbx"] = export(handle, objects, os.path.dirname(bpy.data.filepath))
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        render(objects, sys.argv[sys.argv.index("--") + 1])
    print("ARBOL", report)


run()
