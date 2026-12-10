"""Kit de detalles para las paredes del cañón del Spawn, en un solo FBX: assets/models/Canyon_Kit.fbx.

Correr con Blender en segundo plano (no guarda modelos.blend):
    blender.exe -b assets/models/modelos.blend --factory-startup -P tools/blender-canon.py -- [render.png]

Usa el armado de tools/blender-accesorios.py (1 unidad = 1 stud, un objeto por material, sombreado plano). Cada pieza
es un objeto principal con hijos por material; todas van en fila sobre X (cada 24 studs) para importarlas juntas.
Convención para lo que va contra la pared: la pared queda en +Y y el frente mira a -Y (en Studio, el LookVector).
Orígenes:
- Env_RockLedge, Env_Waterfall, Env_HangingRoots, Env_WallBeam: arriba, en el centro de la cara que toca la pared.
- Env_OreVein: en el centro de la cara que toca la pared.
- Env_Scaffold, Env_BoardedTunnel: abajo, en el centro de la cara que toca la pared.
- Env_Pond, Env_Boulder_A, Env_Boulder_B, Env_Bush: abajo, al centro (apoyan en el suelo).
"""
import bpy, os, sys, math, random

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_ns = {"ACCESORIOS_SOLO_FUNCIONES": True, "__name__": "accesorios"}
exec(open(os.path.join(_tools, "blender-accesorios.py"), encoding="utf-8").read(), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__")})

import bmesh
from mathutils import Vector

rng = random.Random(9)
SPACING = 24.0

MATERIALS.update({
    "Can_Rock": ((154, 84, 68), "Slate"),            # terracota de las paredes
    "Can_RockDark": ((104, 56, 50), "Slate"),
    "Can_Grass": ((86, 150, 62), "Grass"),
    "Can_Leaf": ((72, 140, 70), "SmoothPlastic"),
    "Can_LeafDark": ((47, 99, 52), "SmoothPlastic"),
    "Can_VeinCrystal": ((80, 220, 240), "Neon"),     # en Studio: cian, amatista o cobre según la copia
    "Can_Wood": ((150, 104, 62), "Wood"),
    "Can_WoodDark": ((96, 64, 40), "Wood"),
    "Can_Shadow": ((20, 14, 14), "SmoothPlastic"),
    "Can_Water": ((110, 196, 236), "Glass"),
    "Can_Foam": ((236, 248, 255), "SmoothPlastic"),
    "Can_Bark": ((74, 53, 37), "SmoothPlastic"),
})


# ---------- primitivas ----------

def rock(bm, center, r, scale=(1, 1, 1), jitter=0.18, sub=1, flat_bottom=None):
    """Roca facetada: icosfera deformada. `flat_bottom`: aplana todo lo que baje de esa altura."""
    vs = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)['verts']
    for v in vs:
        v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
        v.co += Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * r * jitter
        v.co += Vector(center)
        if flat_bottom is not None and v.co.z < flat_bottom:
            v.co.z = flat_bottom


def slab(bm, verts_top, depth_scale, drop):
    """Losa: un polígono de arriba (lista de (x, y)) en z = 0 y uno más chico abajo en z = -drop."""
    n = len(verts_top)
    top = [bm.verts.new((x, y, 0)) for x, y in verts_top]
    cx = sum(x for x, _ in verts_top) / n
    cy = sum(y for _, y in verts_top) / n
    bot = [bm.verts.new((cx + (x - cx) * depth_scale, cy + (y - cy) * depth_scale + (1 - depth_scale) * 0.8,
                         -drop * rng.uniform(0.85, 1.15))) for x, y in verts_top]
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((top[j], top[i], bot[i], bot[j]))
    return top


def spline(points, steps):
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


def tube(bm, points, r0, r1, sides=5, steps=2):
    path = spline(points, steps)
    n = len(path) - 1
    tangents = [(path[min(i + 1, n)] - path[max(i - 1, 0)]).normalized() for i in range(n + 1)]
    up = Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((1, 0, 0))
    u = tangents[0].cross(up).normalized()
    rings = []
    for i in range(n + 1):
        t = tangents[i]
        u = (u - t * u.dot(t)).normalized()
        v = t.cross(u)
        r = r0 + (r1 - r0) * i / n
        rings.append([bm.verts.new(path[i] + r * (math.cos(2 * math.pi * k / sides) * u + math.sin(2 * math.pi * k / sides) * v))
                      for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])


# ---------- piezas ----------

def rock_ledge(part):
    """Repisa de roca saliendo de la pared, con pasto arriba. Ancho 8, sale 4.5 de la pared."""
    roca, pasto = part("Can_Rock"), part("Can_Grass")
    outline = [(-4.0, 0.0), (-3.6, -2.6), (-2.2, -4.2), (0.2, -4.6), (2.4, -4.0), (3.8, -2.4), (4.1, 0.0)]
    slab(roca, outline, 0.35, 2.8)
    inner = [(x * 0.86, y * 0.86 - 0.05) for x, y in outline]
    for v in slab(pasto, inner, 0.95, 0.12):
        pass
    bmesh.ops.translate(pasto, vec=Vector((0, 0, 0.12)), verts=pasto.verts)
    rock(roca, (2.6, -3.0, -1.6), 0.9, (1, 0.9, 0.8))            # bulto de abajo
    rock(roca, (-2.8, -2.6, -1.2), 0.7, (1, 0.8, 0.8))


def ore_vein(part):
    """Afloramiento de mineral: roca oscura pegada a la pared y fragmentos brillantes que salen en abanico."""
    roca, glow = part("Can_RockDark"), part("Can_VeinCrystal")
    rock(roca, (0, -0.2, 0), 1.3, (1.5, 0.5, 1.1), jitter=0.12)
    rock(roca, (1.4, -0.1, -0.8), 0.7, (1.2, 0.5, 1))
    for i, (x, z, s) in enumerate([(0, 0.1, 1.0), (-0.8, -0.3, 0.75), (0.7, 0.5, 0.7), (1.5, -0.7, 0.55),
                                   (-0.3, 0.7, 0.55), (0.4, -0.6, 0.6)]):
        crystal(glow, (x, -0.35, z), 0.3 * s, 1.4 * s, 0.7 * s,
                rot=(math.pi / 2 + rng.uniform(-0.45, 0.25), rng.uniform(-0.4, 0.4), rng.uniform(-0.5, 0.5)))


def scaffold(part):
    """Andamio de madera abandonado contra la pared: 2 pisos, tablones, cruces y una escalera."""
    wood, dark = part("Can_Wood"), part("Can_WoodDark")
    for x in (-2.8, 2.8):
        for y in (-0.3, -2.6):
            box(dark, (x, y, 4.0), (0.35, 0.35, 8.0), 0.0)                        # postes
    for z in (3.6, 7.4):
        for i in range(6):
            box(wood, (-2.6 + i * 1.04, -1.45, z), (0.95, 2.6, 0.18), 0.0, rot=(0, rng.uniform(-0.04, 0.04), 0))
        box(dark, (0, -2.6, z - 0.25), (6.0, 0.28, 0.28), 0.0)
        box(dark, (0, -0.3, z - 0.25), (6.0, 0.28, 0.28), 0.0)
    for z0 in (0.2, 3.9):                                                          # cruces del frente
        ang = math.atan2(3.4, 5.6)
        box(dark, (0, -2.75, z0 + 1.7), (6.4, 0.16, 0.22), 0.0, rot=(0, -ang, 0))
        box(dark, (0, -2.75, z0 + 1.7), (6.4, 0.16, 0.22), 0.0, rot=(0, ang, 0))
    for x in (-3.4, -4.1):                                                         # escalera al costado
        box(dark, (x, -1.6, 3.8), (0.14, 0.14, 7.6), 0.0, rot=(0.12, 0, 0))
    for k in range(9):
        box(wood, (-3.75, -1.6 - 0.12 * (k * 0.85 - 3.4), 0.6 + k * 0.85), (0.8, 0.12, 0.12), 0.0)
    box(wood, (2.0, -1.4, 7.75), (1.4, 0.4, 0.4), 0.03, rot=(0, 0, 0.5))           # tablón suelto


def boarded_tunnel(part):
    """Boca de túnel tapiada: hueco oscuro con marco de vigas y tablas clavadas en diagonal."""
    hueco, wood, dark, roca = part("Can_Shadow"), part("Can_Wood"), part("Can_WoodDark"), part("Can_Rock")
    pts = [(-2.4, 0), (-2.4, 3.8), (-1.6, 5.0), (0, 5.5), (1.6, 5.0), (2.4, 3.8), (2.4, 0)]
    vs = [hueco.verts.new((x, -0.15, z)) for x, z in pts]
    back = [hueco.verts.new((x, 0.3, z)) for x, z in pts]
    hueco.faces.new(vs)
    hueco.faces.new(list(reversed(back)))
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        hueco.faces.new((vs[j], vs[i], back[i], back[j]))
    for x in (-2.7, 2.7):
        box(dark, (x, -0.6, 2.6), (0.55, 0.55, 5.2), 0.04)                        # postes
    box(dark, (0, -0.6, 5.35), (6.4, 0.6, 0.6), 0.04)                              # dintel
    for z, a in ((1.2, 0.22), (2.5, -0.18), (3.7, 0.12), (4.6, -0.08)):
        box(wood, (0, -1.0, z), (5.0, 0.16, 0.55), 0.02, rot=(0, a, 0))            # tablas
    for x, z, r in ((-3.3, 0.5, 0.8), (3.2, 0.4, 0.7), (-3.0, 5.6, 0.7), (3.1, 5.4, 0.8), (0, 6.2, 0.9)):
        rock(roca, (x, -0.5, z), r, (1.2, 0.8, 1))                                 # piedras del borde


def wall_beam(part):
    """Viga empotrada con dos tornapuntas: sale 3 studs de la pared."""
    dark, wood = part("Can_WoodDark"), part("Can_Wood")
    box(dark, (0, -1.5, -0.25), (0.6, 3.0, 0.5), 0.03)
    for x in (-0.9, 0.9):
        box(wood, (x * 0.4, -0.95, -1.15), (0.3, 0.3, 2.3), 0.02, rot=(-0.65, 0, x * 0.25))
    box(dark, (0, -2.7, -0.75), (0.25, 0.25, 0.6), 0.0)                            # gancho
    ring(dark, (0, -2.7, -1.15), 0.22, 0.12, 0.08, sides=6, rot=(math.pi / 2, 0, 0), bevel=0)


def waterfall(part):
    """Cascada escalonada: 3 caídas de agua con repisas de roca y espuma abajo. Alto 13."""
    agua, espuma, roca = part("Can_Water"), part("Can_Foam"), part("Can_Rock")
    z, y = 0.0, -0.4
    for i, (w, h, out) in enumerate([(2.4, 3.5, 1.2), (2.9, 4.0, 1.4), (3.4, 5.0, 1.6)]):
        box(roca, (0, y - out * 0.5 + 0.2, z - 0.35), (w + 1.6, out + 0.6, 0.7), 0.05)   # repisa
        rock(roca, (-(w / 2 + 0.7), y - out * 0.4, z - 0.2), 0.6, (1, 1, 0.8))
        rock(roca, (w / 2 + 0.7, y - out * 0.4, z - 0.3), 0.55, (1, 1, 0.8))
        box(agua, (0, y - out + 0.1, z - h / 2), (w, 0.18, h), 0.0, rot=(0.06, 0, 0))     # cortina
        box(espuma, (0, y - out + 0.1, z - h + 0.15), (w + 0.3, 0.5, 0.35), 0.03)
        y -= out * 0.6
        z -= h
    for x in (-1.2, 0, 1.3):
        rock(espuma, (x, y - 1.1, z + 0.2), 0.55, (1.2, 1, 0.5), sub=1)              # espuma de abajo


def pond(part):
    """Estanque: anillo de piedras y agua plana. Radio 5."""
    agua, roca, dark = part("Can_Water"), part("Can_Rock"), part("Can_RockDark")
    cyl(agua, (0, 0, 0.18), 4.6, 0.2, sides=10, bevel=0)
    for i in range(11):
        a = 2 * math.pi * i / 11 + rng.uniform(-0.1, 0.1)
        r = 4.9 + rng.uniform(-0.2, 0.3)
        rock(roca if i % 3 else dark, (r * math.cos(a), r * math.sin(a), 0.25), rng.uniform(0.6, 0.9),
             (1.2, 1, 0.75), flat_bottom=0.0)


def boulder_a(part):
    roca, dark = part("Can_Rock"), part("Can_RockDark")
    rock(roca, (0, 0, 1.1), 1.5, (1.2, 1, 0.85), flat_bottom=0.0)
    rock(dark, (1.4, -0.6, 0.5), 0.8, (1, 1, 0.8), flat_bottom=0.0)


def boulder_b(part):
    roca, dark = part("Can_Rock"), part("Can_RockDark")
    rock(roca, (0, 0, 0.7), 1.0, (1.3, 1, 0.75), flat_bottom=0.0)
    rock(roca, (-1.2, 0.5, 0.45), 0.6, (1, 1, 0.8), flat_bottom=0.0)
    rock(dark, (1.0, 0.8, 0.35), 0.5, (1, 1, 0.8), flat_bottom=0.0)


def bush(part):
    hoja, oscura = part("Can_Leaf"), part("Can_LeafDark")
    rock(hoja, (0, 0, 1.0), 1.2, (1.1, 1, 0.85), jitter=0.12, flat_bottom=0.0)
    rock(oscura, (0.9, 0.4, 0.75), 0.85, (1, 1, 0.85), jitter=0.12, flat_bottom=0.0)
    rock(hoja, (-0.9, -0.3, 0.7), 0.8, (1, 1, 0.85), jitter=0.12, flat_bottom=0.0)


def hanging_roots(part):
    """Raíces que salen de una grieta y cuelgan por la roca."""
    bark, roca = part("Can_Bark"), part("Can_RockDark")
    rock(roca, (0, -0.2, -0.2), 1.0, (1.8, 0.5, 0.7))
    for x0, ln, sw in ((-1.2, 4.5, 0.4), (-0.4, 6.0, -0.3), (0.5, 5.2, 0.5), (1.3, 3.6, -0.4)):
        pts = [(x0, -0.3, 0), (x0 + sw * 0.5, -0.7, -ln * 0.3), (x0 - sw * 0.4, -0.6, -ln * 0.65), (x0 + sw, -0.5, -ln)]
        tube(bark, pts, 0.2, 0.05, sides=5, steps=2)


KIT = [
    ("Env_RockLedge", rock_ledge),
    ("Env_OreVein", ore_vein),
    ("Env_Scaffold", scaffold),
    ("Env_BoardedTunnel", boarded_tunnel),
    ("Env_WallBeam", wall_beam),
    ("Env_Waterfall", waterfall),
    ("Env_Pond", pond),
    ("Env_Boulder_A", boulder_a),
    ("Env_Boulder_B", boulder_b),
    ("Env_Bush", bush),
    ("Env_HangingRoots", hanging_roots),
]


def render(objects, path):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 24
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 600
    for o in sc.objects:
        if o not in objects:
            o.hide_render = True
    lin = lambda c: (c / 255 / 12.92) if c <= 10 else ((c / 255 + 0.055) / 1.055) ** 2.4
    for ob in objects:
        m = ob.data.materials[0]
        rgb = MATERIALS[m.name][0]
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
        if m["roblox_material"] == "Neon":
            b.inputs["Emission Color"].default_value = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
            b.inputs["Emission Strength"].default_value = 1.5
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.76, 0.8, 1)
    sc.world = world
    sun = bpy.data.objects.new("Sol", bpy.data.lights.new("Sol", 'SUN'))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.9, 0.2, -0.4)
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = SPACING * 6
    sc.collection.objects.link(cam)
    sc.camera = cam
    for k, first in enumerate((0, 6)):
        mid = Vector((SPACING * (first + 2.5), 0, -2))
        cam.location = mid + Vector((-14, -60, 22))
        cam.rotation_euler = (mid - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = path.replace(".png", "_%d.png" % k)
        bpy.ops.render.render(write_still=True)


def run():
    col = bpy.data.collections.new("CanyonKit")
    bpy.context.scene.collection.children.link(col)
    everything, report = [], []
    for i, (name, fn) in enumerate(KIT):
        handle, objects = build(col, name, fn, (i * SPACING, 0, 0))
        report.append((name, sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons),
                       [round(d, 1) for d in handle.dimensions]))
        everything += objects
    bpy.context.view_layer.update()
    path = os.path.join(os.path.dirname(bpy.data.filepath), "Canyon_Kit.fbx")
    bpy.ops.object.select_all(action='DESELECT')
    for ob in everything:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = everything[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
        render(everything, sys.argv[sys.argv.index("--") + 1])
    print("KIT", report, "total", sum(r[1] for r in report), path)


run()
