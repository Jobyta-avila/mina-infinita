"""Imagen del pase Venta Express (512x512): mochila abierta con minerales y monedas. Mismo fondo, cámara y luces que
tools/blender-pases.py. Sale en assets/ui/pases/Pase_VentaExpress.png y no toca ningún .blend:
    blender.exe -b --factory-startup -P tools/blender-pase-venta.py
"""
import bpy, bmesh, math, os, random
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
sc = bpy.context.scene

def mat(name, hexa, rough=.6, metal=0.0, glow=0.0):
    c = [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c] + [1]
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = c; b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = glow
    return m
GREEN, LIGHT = mat('Tela', '5FA04E'), mat('TelaClara', '8CC65F')
ORANGE, CREAM, INSIDE = mat('Cuero', 'E08A3C'), mat('Rollo', 'F0D9A8'), mat('Interior', '2C2140')
GOLD, GOLD2 = mat('Oro', 'F5C45C', .35, .25, .12), mat('OroClaro', 'FFE3A0', .35, .2, .2)
ROCK = mat('Roca', '8A86A0', .9)
GEMS = [mat('Cian', '3FE0E8', .25, 0, .45), mat('Violeta', 'A56BFF', .25, 0, .4), mat('Rojo', 'FF5A6E', .25, 0, .35), mat('Verde', '58E08A', .25, 0, .35)]

def finish(o, m, bevel=0.0):
    o.data.materials.clear(); o.data.materials.append(m)
    if bevel:
        b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = 1
    return o
def box(loc, size, m, bevel=.12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object; o.scale = size; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, m, bevel)
def cyl(loc, r, h, m, rot=(0, 0, 0), n=10, bevel=.04):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=r, depth=h, location=loc, rotation=rot)
    return finish(bpy.context.object, m, bevel)
def gem(loc, r, h, m, rot):
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=r, depth=h, location=loc, rotation=rot)
    o = bpy.context.object; bm = bmesh.new(); bm.from_mesh(o.data)
    top = [f for f in bm.faces if f.normal.z > .9]
    g = bmesh.ops.extrude_face_region(bm, geom=top)
    vs = [v for v in g['geom'] if isinstance(v, bmesh.types.BMVert)]
    bmesh.ops.delete(bm, geom=top, context='FACES')
    for v in vs: v.co.x *= .12; v.co.y *= .12; v.co.z += r * 1.1
    bm.to_mesh(o.data); bm.free()
    return finish(o, m)
def coin(loc, r, rot):
    a = cyl(loc, r, .2, GOLD, rot, 12, .05); b = cyl(loc, r * .68, .25, GOLD2, rot, 12, .03)
    return a, b

# Cuerpo (el frente mira a -Y); los minerales tapan la boca, así que basta una pieza maciza con la tapa oscura.
W, D, H, T = 3.4, 2.1, 3.1, .3
box((0, 0, H / 2), (W, D, H), GREEN, .16)
box((0, 0, H + .02), (W - T, D - T, .1), INSIDE, 0)
# Borde de cuero, bolsillo con hebilla y bolsillos de los lados.
for y in (-D / 2, D / 2): box((0, y, H), (W + .24, .38, .32), ORANGE, .08)
for s in (-1, 1): box((s * W / 2, 0, H), (.38, D + .2, .32), ORANGE, .08)
box((0, -D / 2 - .22, 1.05), (2.2, .5, 1.45), LIGHT, .16); box((0, -D / 2 - .34, 1.65), (2.34, .5, .5), ORANGE, .12)
box((0, -D / 2 - .62, 1.45), (.5, .16, .5), GOLD, .08)
for s in (-1, 1): box((s * (W / 2 + .2), 0, .95), (.5, 1.3, 1.3), LIGHT, .14)
# Tapa abierta hacia atrás y rollo de dormir.
box((0, D / 2 + .5, H + .95), (W - .1, .28, 2.1), GREEN, .12, (math.radians(-28), 0, 0))
box((0, D / 2 + .93, H + 1.8), (W + .06, .36, .34), ORANGE, .08, (math.radians(-28), 0, 0))
for s in (-1, 1): box((s * .95, D / 2 + .34, H + .9), (.34, .22, 2.0), ORANGE, .05, (math.radians(-28), 0, 0))
# Minerales que asoman.
rnd = random.Random(4)
for x, y, z, r in ((-.95, -.25, 3.0, .62), (.1, .1, 3.1, .7), (1.05, -.2, 2.95, .6), (-.4, -.6, 2.95, .45), (.6, -.65, 2.9, .45)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r, location=(x, y, z), rotation=(rnd.random() * 3, rnd.random() * 3, 0)); finish(bpy.context.object, ROCK)
for x, y, z, r, h, k, tx, ty in ((-1.0, .15, 3.75, .42, 1.3, 1, -8, -20), (.0, .25, 4.0, .5, 1.6, 0, -6, 3), (.95, .1, 3.7, .42, 1.25, 2, -6, 22), (-.48, -.5, 3.45, .3, .8, 3, 12, -10), (.55, -.5, 3.45, .32, .85, 1, 14, 12)):
    gem((x, y, z), r, h, GEMS[k], (math.radians(tx), math.radians(ty), 0))
# Monedas: saltando de la mochila y en el suelo.
R = math.radians
for loc, r, rot in (((-1.95, -.7, 4.35), .5, (R(70), R(-20), R(15))), ((2.05, -.6, 4.55), .55, (R(75), R(18), R(20))), ((1.35, -.9, 3.5), .42, (R(55), R(25), 0)), ((-1.35, -.95, 3.4), .42, (R(60), R(-25), 0)),
                    ((1.75, -2.0, .12), .6, (0, 0, 0)), ((1.85, -1.95, .34), .6, (R(4), R(3), 0)), ((1.7, -2.05, .56), .6, (R(-3), 0, 0)), ((-1.35, -2.15, .12), .55, (0, 0, 0)), ((-1.95, -1.75, .52), .55, (R(62), R(-12), R(-20)))):
    coin(loc, r, rot)

bpy.context.view_layer.update()
world = sc.world or bpy.data.worlds.new('World'); sc.world = world; world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND'); bg.inputs[0].default_value = (0.05, 0.035, 0.13, 1); bg.inputs[1].default_value = 1
pts = [o.matrix_world @ Vector(c) for o in sc.objects if o.type == 'MESH' for c in o.bound_box]
d = Vector((-.75, -1.5, .85)).normalized()
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'
cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); q = cam.rotation_euler.to_quaternion(); ax, ay = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
us, vs = [p.dot(ax) for p in pts], [p.dot(ay) for p in pts]
cam.location = ax * (min(us) + max(us)) / 2 + ay * (min(vs) + max(vs)) / 2 + d * 30
cam.data.ortho_scale = max(max(us) - min(us), max(vs) - min(vs)) * 1.12
for name, e, v in (('Sol', 3.5, d + Vector((-.5, 0, .6))), ('Relleno', 1.2, Vector((-d.x, d.y, .3)))):
    l = bpy.data.objects.new(name, bpy.data.lights.new(name, 'SUN')); l.data.energy = e; sc.collection.objects.link(l)
    l.rotation_euler = (-v).to_track_quat('-Z', 'Y').to_euler()
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 48
sc.render.resolution_x = sc.render.resolution_y = 512; sc.render.resolution_percentage = 100
sc.view_settings.view_transform = 'Standard'
sc.render.filepath = os.path.join(ROOT, 'assets', 'ui', 'pases', 'Pase_VentaExpress.png')
bpy.ops.render.render(write_still=True)
print('RENDER OK')
