# Geoda de los eventos de la mina: media piedra abierta con cristales. Cada color es un objeto (Studio le pone el color).
# Uso: blender -b --factory-startup -P tools/blender-geoda-evento.py -- assets/models  (deja Geoda_Evento.fbx, .blend y una foto)
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix
out = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(4)
N, R = 10, 1.3  # lados y radio (studs)

# arriba: superficie abierta que se ve desde arriba; sus caras miran hacia arriba (Studio no dibuja la otra cara).
def obj(name, verts, faces, color, arriba=False):
    me = bpy.data.meshes.new(name); me.from_pydata([Vector(v) for v in verts], [], faces); me.update()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if arriba:
        bm.normal_update(); bmesh.ops.reverse_faces(bm, faces=[f for f in bm.faces if f.normal.z < 0])
    bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    m = bpy.data.materials.new(name); m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*[(int(color[i:i+2], 16) / 255) ** 2.2 for i in (0, 2, 4)], 1)
    me.materials.append(m); return o

def ring(r, z, k=0.0, w=.05): return [((r * (1 + random.uniform(-w, w))) * math.cos(2 * math.pi * (i + k) / N), (r * (1 + random.uniform(-w, w))) * math.sin(2 * math.pi * (i + k) / N), z) for i in range(N)]
def band(a, b): return [(a + i, a + (i + 1) % N, b + (i + 1) % N, b + i) for i in range(N)]

rim = ring(R, .0)
# cáscara: de la orilla hacia abajo, cerrada por el fondo
v = rim + ring(R * .97, -.42, .5) + ring(R * .62, -.95) + [(0, 0, -1.1)]
f = band(0, N) + band(N, 2 * N) + [(2 * N + i, 2 * N + (i + 1) % N, 3 * N) for i in range(N)]
inner = [(x * .8, y * .8, .1) for x, y, z in rim]
obj('Cascara', v + [(x, y, z) for x, y, z in inner], f + band(0, 3 * N + 1), '7A5A48')
# borde claro de ágata y cuenco oscuro
i2 = [(x * .66, y * .66, .02) for x, y, z in rim]
obj('Borde', inner + i2, band(0, N), 'FFF5E3', True)
bowl = [(x * .4, y * .4, -.38) for x, y, z in rim]
obj('Cuenco', i2 + bowl + [(0, 0, -.45)], band(0, N) + [(N + i, N + (i + 1) % N, 2 * N) for i in range(N)], '1F8F8C', True)

def shard(at, d, r, h):
    q = Vector((0, 0, 1)).rotation_difference(Vector(d).normalized()).to_matrix(); a = Vector(at); vs = []
    for z, s in ((0, .8), (h * .68, 1)):
        vs += [a + q @ Vector((r * s * math.cos(math.pi * i / 2.5), r * s * math.sin(math.pi * i / 2.5), z)) for i in range(5)]
    vs.append(a + q @ Vector((0, 0, h)))
    return vs, [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)] + [(5 + i, 5 + (i + 1) % 5, 10) for i in range(5)]
def cluster(name, items, color):
    V, F = [], []
    for it in items:
        vs, fs = shard(*it); b = len(V); V += vs; F += [tuple(b + k for k in q) for q in fs]
    obj(name, V, F, color)
items = []
for k in range(8):
    a = 2 * math.pi * k / 8 + .2; r = .52 * R
    items.append(((r * math.cos(a), r * math.sin(a), -.32), (.55 * math.cos(a), .55 * math.sin(a), 1), .15 + .03 * (k % 2), .72 + .18 * (k % 3)))
cluster('Cristal', items[::2] + [((.1, -.12, -.4), (.1, -.1, 1), .25, 1.35)], '51D4CB')
cluster('CristalClaro', items[1::2] + [((-.2, .16, -.4), (-.25, .2, 1), .19, 1.05)], 'B8FFF6')
for o in bpy.data.objects: o.select_set(True)
print('TRIS', {o.name: len(o.data.polygons) for o in bpy.data.objects})
for o in bpy.data.objects:  # Studio centra cada malla en su caja: estos centros son los que usa EventView
    c = sum((Vector(b) for b in o.bound_box), Vector()) / 8; print('CENTRO', o.name, [round(x, 4) for x in c], [round(x, 4) for x in o.dimensions])
bpy.ops.export_scene.fbx(filepath=os.path.join(out, 'Geoda_Evento.fbx'), use_selection=True, apply_scale_options='FBX_SCALE_ALL', mesh_smooth_type='FACE', bake_anim=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'Geoda_Evento.blend'))
# foto para revisar
sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x = sc.render.resolution_y = 500; sc.render.film_transparent = False
w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.35, .3, .45, 1); sc.world = w
l = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN')); l.data.energy = 4; l.rotation_euler = (.6, .3, .4); sc.collection.objects.link(l)
c = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); c.location = (3.2, -4.2, 4.2); c.rotation_euler = (Vector((0, 0, -.1)) - c.location).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(c); sc.camera = c
sc.render.filepath = os.path.join(out, 'Geoda_Evento.png'); sc.view_settings.view_transform = 'Standard'; bpy.ops.render.render(write_still=True)
