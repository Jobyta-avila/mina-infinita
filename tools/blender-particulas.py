# Hojas 2x2 (256 px) con cuatro trozos por familia de mineral, en gris claro: Roblox las tiñe con el color
# de cada mineral. Uso: blender --background --factory-startup --python tools/blender-particulas.py -- <carpeta>
import bpy, bmesh, math, os, random, sys
import numpy as np
from mathutils import Vector, Euler

OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 256
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W"); scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.45
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.type = "ORTHO"; cam.data.ortho_scale = 4; cam.location = (0, 0, 10)
scene.collection.objects.link(cam); scene.camera = cam
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 2.6; sun.rotation_euler = Euler((math.radians(38), math.radians(-32), 0))
scene.collection.objects.link(sun)

def material(emit):
    m = bpy.data.materials.new("M"); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.9, 0.9, 0.9, 1)
    b.inputs["Roughness"].default_value = 0.8
    b.inputs["Emission Color"].default_value = (1, 1, 1, 1)
    b.inputs["Emission Strength"].default_value = emit
    return m

def hull(points):
    bm = bmesh.new()
    for p in points: bm.verts.new(p)
    r = bmesh.ops.convex_hull(bm, input=bm.verts)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    return bm

def ring(n, r, z, turn=0):
    return [Vector((r * math.cos(turn + i * math.tau / n), r * math.sin(turn + i * math.tau / n), z)) for i in range(n)]

def piedra(r, i):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
    for v in bm.verts: v.co *= r.uniform(0.82, 1.08)
    for v in bm.verts: v.co.y *= 0.8 + 0.1 * i % 0.3
    return bm
def metal(r, i):  # pepita: cubo de esquinas cortadas
    s = Vector((1, r.uniform(0.65, 0.9), r.uniform(0.7, 0.9))); c = 0.45
    pts = []
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                for k in range(3):
                    p = Vector((x, y, z)); p[k] *= 1 - c; pts.append(Vector(a * b for a, b in zip(p, s)) * r.uniform(0.9, 1))
    return hull(pts)
def cristal(r, i):  # punta hexagonal
    w = r.uniform(0.42, 0.55)
    return hull(ring(6, w, -0.5) + ring(6, w * 0.9, 0.45) + [Vector((0, 0, 1.15)), Vector((0, 0, -0.95))])
def hielo(r, i):  # astilla larga y plana
    a = [Vector((-0.3, -1.1, 0)), Vector((0.35, -0.5, 0)), Vector((0.2, 0.5, 0)), Vector((r.uniform(-0.2, 0.1), 1.2, 0)), Vector((-0.4, 0.1, 0))]
    return hull([p + Vector((0, 0, -0.12)) for p in a] + [p * 0.62 + Vector((0, 0, 0.2)) for p in a])
def tallada(r, i):  # lasca pulida: losa con bisel
    n = (4, 5, 4, 6)[i]; t = r.uniform(0, 1)
    return hull(ring(n, 1, -0.2, t) + ring(n, 1, 0.05, t) + ring(n, 0.68, 0.32, t))
def brasa(r, i):  # rombo suave
    return hull(ring(8, 0.72, 0) + ring(6, 0.42, 0.5) + ring(6, 0.42, -0.5) + [Vector((0, r.uniform(1.0, 1.2), 0)), Vector((0, -0.95, 0))])
def gota(r, i):
    pts = [Vector((0, 1.15 - 0.08 * i, 0))]
    for z, q in ((-0.55, 0.4), (-0.2, 0.68), (0.2, 0.68), (0.55, 0.4)): pts += [p + Vector((0, -0.3, 0)) for p in ring(10, q, z)]
    return hull(pts)
def vacio(r, i):  # octaedro estirado y torcido
    return hull([Vector((0, 1.2, 0)), Vector((0.1, -1.2, 0)), Vector((0.5, r.uniform(-0.3, 0.3), 0)), Vector((-0.5, r.uniform(-0.3, 0.3), 0)), Vector((0, 0, 0.5)), Vector((0, 0, -0.5))])

FAMILIES = {  # forma, luz propia, giro libre
    "Piedra": (piedra, 0, True), "Metal": (metal, 0, True), "Cristal": (cristal, 0.1, True), "Hielo": (hielo, 0.15, False),
    "Tallada": (tallada, 0, False), "Incandescente": (brasa, 0.15, False), "Radiactiva": (gota, 0.05, False), "Vacio": (vacio, 0.1, False),
}
COLORS = {"Piedra": (150, 148, 145), "Metal": (242, 192, 58), "Cristal": (168, 96, 224), "Hielo": (40, 240, 226), "Tallada": (104, 196, 120),
          "Incandescente": (255, 112, 32), "Radiactiva": (88, 255, 56), "Vacio": (176, 92, 255)}
sheet = np.zeros((2 * 256, 4 * 256, 4), dtype=np.float32); sheet[:] = (0.09, 0.08, 0.12, 1)

for index, (name, (shape, emit, free)) in enumerate(FAMILIES.items()):
    rnd = random.Random(100 + index); mat = material(emit); made = []
    for i in range(4):
        bm = shape(rnd, i)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new(name); bm.to_mesh(mesh); bm.free(); mesh.materials.append(mat)
        obj = bpy.data.objects.new(name, mesh); scene.collection.objects.link(obj)
        if name == "Cristal": turn = Euler((math.radians(78), 0, 0)).to_matrix(); turn = Euler((0, 0, rnd.uniform(0, 6.28))).to_matrix() @ turn
        elif free: turn = Euler([rnd.uniform(0, 6.28) for _ in range(3)]).to_matrix()
        else: turn = Euler((rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), rnd.uniform(0, 6.28) if name != "Radiactiva" else 0)).to_matrix()
        pts = [turn @ v.co for v in mesh.vertices]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts))); hi = Vector((max(p.x for p in pts), max(p.y for p in pts)))
        mid = (lo + hi) / 2; k = 0.84 / max((Vector((p.x, p.y)) - mid).length for p in pts)
        cx, cy = (-1 if i % 2 == 0 else 1), (1 if i < 2 else -1)
        for v, p in zip(mesh.vertices, pts): v.co = Vector(((p.x - mid.x) * k + cx, (p.y - mid.y) * k + cy, p.z * k))
        made.append(obj)
    path = os.path.join(OUT, f"Particula_{name}.png")
    scene.render.filepath = path; scene.render.image_settings.file_format = "PNG"; scene.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path); px = np.array(img.pixels[:], dtype=np.float32).reshape(256, 256, 4)
    assert px[126:130, :, 3].max() < 0.02 and px[:, 126:130, 3].max() < 0.02, name + ": una forma se sale de su cuadro"
    tint = np.array(COLORS[name]) / 255; y, x = (1 - index // 4) * 256, (index % 4) * 256
    a = px[..., 3:4]; cell = sheet[y:y + 256, x:x + 256]; cell[..., :3] = px[..., :3] * tint * a + cell[..., :3] * (1 - a)
    for o in made: bpy.data.objects.remove(o)

prev = bpy.data.images.new("Previa", 1024, 512); prev.pixels = sheet.ravel(); prev.filepath_raw = os.path.join(OUT, "previa.png"); prev.file_format = "PNG"; prev.save()
print("LISTO", OUT)
