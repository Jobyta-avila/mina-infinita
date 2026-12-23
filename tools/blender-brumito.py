"""Blockout de Brumito (jefe del Pozo 5). Crea un archivo NUEVO: assets/models/Brumito_Blockout.blend, y sus láminas.

    blender.exe --background --factory-startup --python tools/blender-brumito.py

1 unidad = 1 stud; el frente mira a -Y; el origen (0,0,0) es el centro del suelo de la arena. Medidas de la pelea
(src/shared/BossConfig.luau) que no cambian: núcleo a 16 de alto y 9 del centro, cuerpo que choca de radio 8 y alto 28,
techo a 40, plataformas a 17 del centro. Cada pieza lleva su origen en la articulación con la que gira.
"""
import bpy, bmesh, math
from pathlib import Path
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/capturas/brumito"
CORE = Vector((0, -9, 16))
SMOOTH = 0.86  # < 1: elipsoides un poco cuadrados, más regordetes

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def material(name, rgb, rough=0.55, emit=0.0, alpha=1.0):
    lin = [((c / 255 + 0.055) / 1.055) ** 2.4 if c > 10 else c / 255 / 12.92 for c in rgb]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Alpha"].default_value = alpha
    if emit:
        b.inputs["Emission Color"].default_value = (*lin, 1)
        b.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = (*lin, alpha)
    return m


M = {
    "hielo": material("Bru_Hielo", (150, 200, 238)),
    "hielo2": material("Bru_Hielo_Sombra", (112, 168, 222)),
    "claro": material("Bru_Hielo_Claro", (196, 228, 248)),
    "nieve": material("Bru_Nieve", (238, 248, 255), 0.7),
    "cristal": material("Bru_Cristal", (72, 190, 232), 0.25, 0.12),
    "cristal2": material("Bru_Cristal_Claro", (134, 226, 240), 0.25, 0.15),
    "nucleo": material("Bru_Nucleo", (0, 240, 214), 0.3, 1.6),
    "aro": material("Bru_Aro", (64, 122, 190), 0.4),
    "escudo": material("Bru_Escudo", (190, 238, 255), 0.15, 0.0, 0.55),
    "ojo": material("Bru_Ojo", (20, 24, 40), 0.6),
    "brillo": material("Bru_Brillo", (255, 255, 255), 0.4, 0.8),
    "mejilla": material("Bru_Mejilla", (186, 170, 240), 0.7),
}

boss = bpy.data.collections.new("Brumito_Blockout")
scene.collection.children.link(boss)
root = bpy.data.objects.new("Brumito_Root", None)
boss.objects.link(root)


def add(name, bm, mat, pivot=(0, 0, 0), parent=root):
    """La geometría viene en coordenadas de la arena; el origen del objeto queda en `pivot`."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.translate(bm, vec=-Vector(pivot), verts=bm.verts)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(M[mat])
    o = bpy.data.objects.new(name, me)
    boss.objects.link(o)
    o.parent = parent
    base = Vector() if parent is root else Vector(parent["pivote"])
    o["pivote"] = tuple(pivot)
    o.location = Vector(pivot) - base
    return o


def egg(bm, loc, r, sub=2, rot=(0, 0, 0), floor=None, power=SMOOTH):
    vs = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)["verts"]
    m = Euler(rot).to_matrix()
    for v in vs:
        p = Vector([math.copysign(abs(c) ** power, c) * k for c, k in zip(v.co, r)])
        v.co = m @ p + Vector(loc)
        if floor is not None:
            v.co.z = max(v.co.z, floor)
    return vs


def crystal(bm, base, r, length, rot=(0, 0, 0), sides=6):
    """Cristal gordito de punta roma: nada de púas."""
    m = Euler(rot).to_matrix()
    rings = []
    for k, z in ((0.85, 0), (1, length * 0.6), (0.42, length)):
        rings.append([bm.verts.new(m @ Vector((r * k * math.cos(2 * math.pi * i / sides), r * k * math.sin(2 * math.pi * i / sides), z)) + Vector(base)) for i in range(sides)])
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    for a, b in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))


def tube(bm, points, r, sides=6):
    rings = []
    for i, p in enumerate(points):
        d = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        u = d.cross(Vector((0, 1, 0))).normalized()
        w = d.cross(u)
        k = r * (0.7 if i in (0, len(points) - 1) else 1)
        rings.append([bm.verts.new(p + (u * math.cos(2 * math.pi * s / sides) + w * math.sin(2 * math.pi * s / sides)) * k) for s in range(sides)])
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    for a, b in zip(rings, rings[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))


def make(name, mat, build, pivot=(0, 0, 0), parent=root):
    bm = bmesh.new()
    build(bm)
    return add(name, bm, mat, pivot, parent)


# ---------------------------------------------------------------- cuerpo
HIP, NECK = (0, 0, 4), (0, 0, 18)
torso = make("Torso", "hielo", lambda b: egg(b, (0, 0.2, 10.6), (9.3, 7.7, 8.5), 3), HIP)
make("Barriga", "claro", lambda b: egg(b, (0, -3.4, 7.9), (6.9, 5.7, 5.4), 3), HIP, torso)
make("Pecho", "hielo", lambda b: egg(b, (0, -3.2, 15.0), (7.0, 5.0, 4.6), 3), HIP, torso)
for s, tag in ((-1, "D"), (1, "I")):  # derecha e izquierda de Brumito
    hip = (s * 4.4, 0, 4.4)
    leg = make("Pierna_" + tag, "hielo2", lambda b: egg(b, (s * 4.4, -0.2, 3.6), (3.5, 3.5, 3.2), 2), hip)
    make("Pie_" + tag, "claro", lambda b: egg(b, (s * 4.7, -1.8, 1.5), (3.7, 4.4, 2.0), 2, floor=0), (s * 4.5, 0, 1.8), leg)

# ---------------------------------------------------------------- brazos
for s, tag in ((-1, "D"), (1, "I")):
    shoulder, wrist = (s * 8.0, 0, 15.0), (s * 10.6, -0.7, 8.6)

    def sleeve(b):
        egg(b, (s * 9.6, -0.1, 12.0), (3.1, 3.2, 4.6), 2, rot=(0, -s * 0.24, 0))

    def hand(b):
        egg(b, (s * 10.8, -1.0, 6.0), (3.4, 3.4, 3.3), 2)
        for k in (-1, 0, 1):  # dedos cortitos
            egg(b, (s * 10.8 + k * 2.0, -2.5 + abs(k) * 0.4, 4.3), (1.45, 1.6, 1.7), 2, power=1)
        egg(b, (s * 8.1, -2.7, 6.6), (1.5, 1.6, 1.8), 2, power=1)  # pulgar

    arm = make("Brazo_" + tag, "hielo", sleeve, shoulder)
    make("Mano_" + tag, "claro", hand, wrist, arm)
    # hombrera de nieve con dos cristales
    make("Nieve_Hombro_" + tag, "nieve", lambda b: egg(b, (s * 9.0, 0.2, 15.5), (3.0, 3.1, 1.7), 2, rot=(0, s * 0.35, 0)), shoulder, arm)

    def studs(b):
        crystal(b, (s * 9.0, 0.6, 16.0), 1.15, 3.6, rot=(-0.15, s * 0.45, 0.3))
        crystal(b, (s * 10.6, 0.2, 15.4), 0.8, 2.3, rot=(0.1, s * 0.85, 0.1))
    make("Cristales_Hombro_" + tag, "cristal", studs, shoulder, arm)

# ---------------------------------------------------------------- cabeza y cara
HEAD, HEAD_R = Vector((0, -0.4, 26.0)), (9.7, 8.3, 7.9)
head = make("Cabeza", "claro", lambda b: egg(b, HEAD, HEAD_R, 3), NECK)
probe = bmesh.new()
egg(probe, HEAD, HEAD_R, 3)
tree = BVHTree.FromBMesh(probe)
probe.free()


def on_face(x, z, out=0.0):
    hit, normal, _, _ = tree.ray_cast(Vector((x, -30, z)), Vector((0, 1, 0)))
    return hit + normal * out, normal


def patch(b, x, z, r, out=0.0, sub=2):
    """Óvalo casi plano pegado a la curva de la cara."""
    p, _ = on_face(x, z, out)
    n = Vector((p.x / HEAD_R[0] ** 2, (p.y - HEAD.y) / HEAD_R[1] ** 2, (p.z - HEAD.z) / HEAD_R[2] ** 2)).normalized()
    rot = Vector((0, -1, 0)).rotation_difference(n).to_matrix()
    for v in bmesh.ops.create_icosphere(b, subdivisions=sub, radius=1)["verts"]:
        v.co = rot @ Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2])) + p


EYE_X, EYE_Z = 3.9, 25.2
for s, tag in ((-1, "D"), (1, "I")):
    p, _ = on_face(s * EYE_X, EYE_Z)
    eye = make("Ojo_" + tag, "ojo", lambda b: patch(b, s * EYE_X, EYE_Z, (1.95, 0.6, 2.5), 0.05), p, head)

    def shine(b):  # la luz viene del mismo lado en los dos ojos
        patch(b, s * EYE_X - 0.6, EYE_Z + 1.0, (0.72, 0.25, 0.85), 0.62, 1)
        patch(b, s * EYE_X + 0.65, EYE_Z - 1.0, (0.36, 0.2, 0.4), 0.62, 1)
    make("Brillo_" + tag, "brillo", shine, p, eye)
    make("Mejilla_" + tag, "mejilla", lambda b: patch(b, s * 6.1, 22.0, (1.45, 0.35, 0.9), -0.02), p, head)

    def asleep(b):
        tube(b, [on_face(s * EYE_X + 1.6 * t, EYE_Z - 0.9 * (1 - t * t) + 0.2, 0.12)[0] for t in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 0.24)
    shut = make("Ojo_Dormido_" + tag, "ojo", asleep, p, head)
    shut.hide_render = shut.hide_viewport = True

make("Boca", "ojo", lambda b: tube(b, [on_face(0.95 * t, 22.5 - 0.5 * (1 - t * t), 0.1)[0] for t in (-1, -0.5, 0, 0.5, 1)], 0.2), (0, -8, 22.3), head)


def yawn(b):
    patch(b, 0, 22.0, (0.75, 0.35, 0.85), 0.02)
o = make("Boca_Bostezo", "ojo", yawn, (0, -8, 22.0), head)
o.hide_render = o.hide_viewport = True

make("Nieve_Cabeza", "nieve", lambda b: [egg(b, (0, 0.1, 31.0), (7.6, 6.7, 3.6), 3), egg(b, (-2.9, -5.2, 30.6), (2.5, 1.8, 2.0), 2), egg(b, (1.2, -5.6, 30.9), (2.2, 1.6, 2.6), 2), egg(b, (4.6, -4.4, 30.9), (2.0, 1.8, 1.7), 2)], NECK, head)


def crown(b):
    for s in (-1, 1):
        crystal(b, (s * 5.3, 0.3, 31.2), 1.9, 5.3, rot=(0.05, s * 0.42, 0.2))  # como orejitas
    crystal(b, (0.3, 0.8, 33.6), 1.45, 3.2, rot=(-0.1, 0.05, 0))
make("Cristales_Cabeza", "cristal", crown, NECK, head)
make("Cristales_Cabeza_Chicos", "cristal2", lambda b: [crystal(b, (s * 7.0, 0.8, 30.0), 0.95, 2.8, rot=(0.05, s * 0.8, 0)) for s in (-1, 1)], NECK, head)


def spine(b):
    crystal(b, (0, 6.0, 15.5), 1.7, 5.0, rot=(-0.85, 0, 0))
    crystal(b, (0, 7.0, 10.5), 1.4, 3.8, rot=(-1.15, 0, 0))
    for s in (-1, 1):
        crystal(b, (s * 3.6, 5.8, 13.0), 1.2, 3.4, rot=(-0.95, s * 0.35, 0))
make("Cristales_Espalda", "cristal", spine, HIP, torso)

# ---------------------------------------------------------------- núcleo y su protección (independientes)
core = make("Nucleo", "nucleo", lambda b: egg(b, CORE, (2, 2, 2), 2, power=1), CORE, root)


def bezel(b):
    n = 12
    rows = []
    for r, y in ((3.4, -7.0), (3.3, -8.2), (2.6, -8.7), (2.4, -7.0)):
        rows.append([b.verts.new((CORE.x + r * math.cos(2 * math.pi * i / n), y, CORE.z + r * math.sin(2 * math.pi * i / n))) for i in range(n)])
    for k in range(4):
        for i in range(n):
            b.faces.new((rows[k][i], rows[k][(i + 1) % n], rows[(k + 1) % 4][(i + 1) % n], rows[(k + 1) % 4][i]))
make("Aro_Nucleo", "aro", bezel, CORE, torso)

petals = []
for q in range(4):  # cuatro pétalos de hielo: cerrados lo cubren, abiertos lo dejan libre
    a0 = math.pi / 4 + q * math.pi / 2

    def petal(b):
        grid = {}
        for side, r in enumerate((2.6, 2.95)):
            for i in range(5):
                for j in range(4):
                    a = a0 - math.pi / 4 + 0.05 + (math.pi / 2 - 0.1) * i / 4
                    e = math.radians(8 + (84 - 8) * j / 3)  # del borde al frente
                    grid[side, i, j] = b.verts.new(CORE + Vector((r * math.cos(e) * math.cos(a), -0.86 * r * math.sin(e), r * math.cos(e) * math.sin(a))))
        for i in range(4):
            for j in range(3):
                for side in (0, 1):
                    b.faces.new([grid[side, x, y] for x, y in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])
        edge = [(i, 0) for i in range(5)] + [(4, j) for j in range(1, 4)] + [(i, 3) for i in range(3, -1, -1)] + [(0, j) for j in (2, 1)]
        for (a, b2) in zip(edge, edge[1:] + edge[:1]):
            b.faces.new((grid[(0, *a)], grid[(0, *b2)], grid[(1, *b2)], grid[(1, *a)]))
    hinge = CORE + Vector((2.8 * math.cos(a0), 0.2, 2.8 * math.sin(a0)))
    p = make("Proteccion_%d" % (q + 1), "escudo", petal, hinge, root)
    p["eje"] = (-math.sin(a0), 0, math.cos(a0))
    petals.append(p)

O = {o.name: o for o in boss.objects}
rest = {o.name: (o.location.copy(), o.rotation_euler.copy()) for o in boss.objects}


def shield(degrees):
    for p in petals:
        p.rotation_mode = "XYZ"
        p.rotation_euler = Matrix.Rotation(math.radians(degrees), 3, Vector(p["eje"])).to_euler()


def pose(tired):
    for n, (loc, rot) in rest.items():
        O[n].location, O[n].rotation_euler = loc, rot
    for n in ("Ojo_Dormido_D", "Ojo_Dormido_I", "Boca_Bostezo"):
        O[n].hide_render = O[n].hide_viewport = not tired
    for n in ("Ojo_D", "Ojo_I", "Brillo_D", "Brillo_I", "Boca"):
        O[n].hide_render = O[n].hide_viewport = tired
    shield(0)
    if tired:
        shield(OPEN)
        O["Cabeza"].rotation_euler = (math.radians(-4), math.radians(7), 0)  # ladeada, nunca hacia el núcleo
        for s, tag in ((-1, "D"), (1, "I")):  # las manos descansan en la barriga, lejos de las plataformas
            O["Brazo_" + tag].rotation_euler = (math.radians(-38), math.radians(s * 24), 0)
            O["Mano_" + tag].rotation_euler = (math.radians(-10), math.radians(s * 14), 0)
    bpy.context.view_layer.update()


OPEN = 112


def world_verts():
    dg = bpy.context.evaluated_depsgraph_get()
    for o in boss.objects:
        if o.type == "MESH" and not o.hide_render:
            for v in o.data.vertices:
                yield o.name, o.matrix_world @ v.co


# ---------------------------------------------------------------- comprobar contra la pelea
PHASES = ((5, 8, ()), (6, 7, ()), (7, 6, (3, 5)))


def report(label):
    vs = list(world_verts())
    lo = [min(p[i] for _, p in vs) for i in range(3)]
    hi = [max(p[i] for _, p in vs) for i in range(3)]
    print("MEDIDA", label, "min", [round(x, 1) for x in lo], "max", [round(x, 1) for x in hi])
    touch = {}
    for ph, (n, size, moving) in enumerate(PHASES, 1):
        for i in range(1, n + 1):
            # yaw 0 mira a +Z en Roblox = -Y aquí; x cambia de signo para conservar el giro
            a = -math.radians((n - i) * 35)
            top = 13 * i / n
            r = size / 2 + (2 if i in moving else 0)
            c = Vector((-math.sin(a) * 17, -math.cos(a) * 17, 0))
            for name, p in vs:
                if top - 1.2 <= p.z <= top + 5.5 and (p.x - c.x) ** 2 + (p.y - c.y) ** 2 < r * r:
                    touch.setdefault("f%d p%d" % (ph, i), set()).add(name)
    print("PLATAFORMAS", label, touch or "ninguna pieza las toca")


for tired in (False, True):
    pose(tired)
    report("cansado" if tired else "despierto")
tris = sum(len(p.vertices) - 2 for o in boss.objects if o.type == "MESH" for p in o.data.polygons)
print("TRIANGULOS", tris, "PIEZAS", sum(o.type == "MESH" for o in boss.objects))

# ---------------------------------------------------------------- láminas
aux = bpy.data.collections.new("Aux_Presentacion")  # no se exporta
scene.collection.children.link(aux)


def aux_mesh(name, build, mat):
    bm = bmesh.new()
    build(bm)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    aux.objects.link(o)
    return o


ground = aux_mesh("Aux_Suelo", lambda b: bmesh.ops.create_grid(b, x_segments=1, y_segments=1, size=600), material("Aux_Suelo", (214, 230, 244), 0.9))
person_mat = material("Aux_Jugador", (255, 176, 92), 0.8)


def person(b):  # avatar de Roblox: unos 5.5 studs
    for loc, size in (((0, 0, 1), (2, 1, 2)), ((0, 0, 3), (2, 1, 2)), ((-1.5, 0, 3), (1, 1, 2)), ((1.5, 0, 3), (1, 1, 2)), ((0, 0, 4.7), (1.2, 1.2, 1.2))):
        vs = bmesh.ops.create_cube(b, size=1)["verts"]
        for v in vs:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + Vector(loc)
player = aux_mesh("Aux_Jugador", person, person_mat)
plat_mat = material("Aux_Plataforma", (120, 214, 236), 0.4)
plats = []
for i in range(1, 6):
    a = -math.radians((5 - i) * 35)

    def disc(b):
        bmesh.ops.create_cone(b, cap_ends=True, segments=16, radius1=4, radius2=4, depth=1.2)
    d = aux_mesh("Aux_P%d" % i, disc, plat_mat)
    d.location = (-math.sin(a) * 17, -math.cos(a) * 17, 13 * i / 5 - 0.6)
    plats.append(d)

world = bpy.data.worlds.new("Mundo")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.76, 0.92, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.78
for name, energy, angle, rot in (("Aux_Sol", 2.5, 0.35, (48, 0, -32)), ("Aux_Relleno", 0.7, 1.0, (60, 0, 130))):
    l = bpy.data.lights.new(name, "SUN")
    l.energy, l.angle = energy, angle
    o = bpy.data.objects.new(name, l)
    o.rotation_euler = [math.radians(x) for x in rot]
    aux.objects.link(o)
cam = bpy.data.objects.new("Aux_Camara", bpy.data.cameras.new("Aux_Camara"))
aux.objects.link(cam)
scene.camera = cam
scene.render.engine = "BLENDER_EEVEE"
scene.eevee.taa_render_samples = 32
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"


def look(eye, at, lens=50):
    cam.data.type = "PERSP"
    cam.data.lens = lens
    cam.location = eye
    cam.rotation_euler = (Vector(at) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()


def shot(name, w, h):
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.filepath = str(OUT / (name + ".png"))
    bpy.ops.render.render(write_still=True)


def show(objs, on):
    for o in objs:
        o.hide_render = not on


pose(False)
show([player] + plats, False)
# cuatro vistas: instancias giradas, en fila, con cámara recta
copies = []
label_mat = material("Aux_Texto", (44, 72, 116), 0.9)
for i, (text, turn) in enumerate((("Frente", 0), ("Tres cuartos", -40), ("Lado", -90), ("Atrás", 180))):
    x = (i - 1.5) * 37
    e = bpy.data.objects.new("Aux_Vista%d" % i, None)
    e.instance_type, e.instance_collection = "COLLECTION", boss
    e.location, e.rotation_euler = (x, 0, 0), (0, 0, math.radians(turn))
    aux.objects.link(e)
    f = bpy.data.curves.new("Aux_Texto%d" % i, "FONT")
    f.body, f.size, f.align_x = text, 3.2, "CENTER"
    f.materials.append(label_mat)
    t = bpy.data.objects.new("Aux_Texto%d" % i, f)
    t.location, t.rotation_euler = (x, -14, -4.4), (math.pi / 2, 0, 0)
    aux.objects.link(t)
    copies += [e, t]
show([ground], False)
scene.view_layers[0].layer_collection.children["Brumito_Blockout"].exclude = False
root_x = root.location.x
root.location.x = 5000  # el original fuera de cuadro; las instancias se compensan
for c in copies:
    if c.type == "EMPTY":
        m = Matrix.Translation(c.location) @ c.rotation_euler.to_matrix().to_4x4() @ Matrix.Translation((-5000, 0, 0))
        c.matrix_world = m
cam.data.type, cam.data.ortho_scale = "ORTHO", 150
cam.location, cam.rotation_euler = (0, -200, 16.5), (math.pi / 2, 0, 0)
cam.data.clip_end = 2000
shot("blockout-vistas", 2000, 620)
root.location.x = root_x
show(copies, False)
show([ground], True)

show([player], True)
player.location, player.rotation_euler = (17, -9, 0), (0, 0, math.radians(20))
look((38, -68, 21), (2, 0, 16), 44)
shot("blockout-despierto", 1300, 1100)

pose(True)
show(plats, True)
player.location, player.rotation_euler = (0, -17, 13), (0, 0, math.pi)
look((38, -58, 27), (2, -3, 15.5), 46)
shot("blockout-cansado", 1300, 1100)
look((0, -30, 24), (0, -5, 19.5), 32)  # lo que ve quien llega a la última plataforma
shot("blockout-camara-jugador", 1300, 1100)

pose(False)
show(plats + [player], False)
for c in copies:
    bpy.data.objects.remove(c)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "assets/models/Brumito_Blockout.blend"))
