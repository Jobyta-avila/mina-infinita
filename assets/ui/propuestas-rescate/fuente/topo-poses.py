# Poses del topo real (Promo Mina/Mascotas V2/Mascotas.blend) para las láminas. No guarda el .blend.
# (la pieza c07e4e que cae en 'Pata-1' es el pie: no se mueve con el brazo)
# blender -b Mascotas.blend --python topo-poses.py -- <carpeta de salida>
import bpy, sys, math, os
from mathutils import Matrix, Vector
out = sys.argv[sys.argv.index('--') + 1]
s = bpy.context.scene
root = bpy.data.objects['Pet_Mole']
for o in bpy.data.objects:
    if o.type == 'MESH' and o is not root and o.parent is not root: o.hide_render = True
root.location = (0, 0, 0)
arms = {i: [o for o in root.children if ('Pata%d_' % i) in o.name and not o.name.endswith('c07e4e')] for i in (-1, 1)}
rest = {o: o.matrix_basis.copy() for a in arms.values() for o in a}
s.render.engine = 'CYCLES'; s.cycles.samples = 24; s.cycles.use_denoising = True
s.render.film_transparent = True
s.render.resolution_x = s.render.resolution_y = 640; s.render.resolution_percentage = 100
s.world.node_tree.nodes.get('Background').inputs[0].default_value = (.55, .42, .30, 1)
cam = s.camera; cam.location = (0, -12, 1.6); cam.data.ortho_scale = 2.1
cam.rotation_euler = (Vector((0, 0, .06)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

def arm(i, up, tilt):
    """up 0..1: de la pata en reposo a la mano levantada; tilt: grados hacia afuera al saludar."""
    for o in arms[i]:
        p = Vector((i * .408, -.2, -.15)) + Vector((i * .27, -.10, .20)) * up
        r = Matrix.Rotation(math.radians(i * tilt) * up, 4, 'Y') @ Matrix.Rotation(math.radians(-80) * up, 4, 'X')
        o.matrix_basis = Matrix.Translation(p) @ r

POSES = {
    'reposo': ((0, 0), (0, 0)),
    'medio': ((.5, 10), (.5, 10)),
    'alegre': ((1, 22), (1, 22)),
    'saludo1': ((0, 0), (1, -2)),
    'saludo2': ((0, 0), (1, 20)),
    'saludo3': ((0, 0), (1, 42)),
}
only = os.environ.get('SOLO')
for name, (l, r) in POSES.items():
    if only and name not in only.split(','): continue
    arm(-1, *l); arm(1, *r)
    s.render.filepath = os.path.join(out, 'topo_' + name + '.png')
    bpy.ops.render.render(write_still=True)
