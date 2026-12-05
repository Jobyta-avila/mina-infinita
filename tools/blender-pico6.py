"""Genera PicoTier6 ("Pico ancestral") en modelos.blend a partir de PicoTier5, más PaletaPico6.png.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-pico6.py", encoding="utf-8").read())

Mismo mango y misma cabeza que el Pico criogénico (el agarre no cambia): la paleta cambia el hielo por piedra tallada
(casilla 4) y oro antiguo (casilla 5), y en el centro de la cabeza se agrega una gema de jade facetada que sale por
delante y por detrás (bipirámide de 8 lados, solo crece en Y, así que la caja en Z y el agarre quedan iguales).
La gema usa la fila de arriba de la paleta: casilla 0 jade, casilla 1 jade claro.
Con EXPORT = True escribe assets/models/PicoTier6.fbx.
"""
import bpy, bmesh, math, os
from mathutils import Vector

EXPORT = True
STONE, GOLD = (112, 120, 104), (212, 175, 55)
JADE, JADE_LIGHT = (102, 187, 106), (165, 214, 167)
GEM_R, GEM_DEPTH = 0.3, 0.48  # radio de la gema y hasta dónde sale en Y (la cabeza llega a ±0.285)


def palette():
    src = bpy.data.images["PaletaPico5"]
    W, H = src.size
    px = list(src.pixels[:])

    def paint(row, col, rgb):  # row 0 = fila de abajo (v = 0.25), row 1 = fila de arriba (v = 0.75)
        for y in range(row * 16, row * 16 + 16):
            for x in range(col * 16, col * 16 + 16):
                i = (y * W + x) * 4
                px[i:i + 4] = [rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0]

    paint(0, 4, STONE)
    paint(0, 5, GOLD)
    paint(1, 0, JADE)
    paint(1, 1, JADE_LIGHT)
    name = "PaletaPico6"
    img = bpy.data.images.get(name) or bpy.data.images.new(name, W, H, alpha=True)
    if tuple(img.size) != (W, H):
        img.scale(W, H)
    img.pixels[:] = px
    img.filepath_raw = os.path.join(os.path.dirname(bpy.data.filepath), name + ".png")
    img.file_format = 'PNG'
    img.save()
    img.filepath = "//" + name + ".png"
    return img


def material(img):
    m = bpy.data.materials.get("Pico6_Mat") or bpy.data.materials.new("Pico6_Mat")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    out.location = (300, 0)
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.location = (-400, 0)
    tex.image = img
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    return m


def add_gem(me):
    bm = bmesh.new()
    bm.from_mesh(me)
    head = [v.co for v in bm.verts if v.co.z > 1.5]
    zc = (min(c.z for c in head) + max(c.z for c in head)) / 2
    uvl = bm.loops.layers.uv.active
    ring = [bm.verts.new(Vector((GEM_R * math.cos(k * math.pi / 4 + math.pi / 8), 0,
                                 zc + GEM_R * math.sin(k * math.pi / 4 + math.pi / 8)))) for k in range(8)]
    light = Vector((0.4, -0.8, 0.45)).normalized()
    for side in (-1, 1):
        tip = bm.verts.new(Vector((0, side * GEM_DEPTH, zc)))
        for k in range(8):
            a, b = ring[k], ring[(k + 1) % 8]
            f = bm.faces.new((a, b, tip) if side < 0 else (b, a, tip))
            f.normal_update()
            if f.normal.dot(Vector((0, side, 0))) < 0:  # que mire hacia afuera
                f.normal_flip()
            col = 1 if f.normal.dot(light) > 0.3 else 0
            for l in f.loops:
                l[uvl].uv = ((col + 0.5) / 8, 0.75)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    me.update()
    return zc


def export(ob):
    path = os.path.join(os.path.dirname(bpy.data.filepath), ob.name + ".fbx")
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    saved = ob.location.copy()
    ob.location = (0, 0, 0)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE',
                             mesh_smooth_type='FACE', add_leaf_bones=False)
    ob.location = saved
    return path


def main():
    src = bpy.data.objects["PicoTier5"]
    old = bpy.data.objects.get("PicoTier6")
    if old:
        old_me = old.data
        bpy.data.objects.remove(old)
        if old_me.users == 0:
            bpy.data.meshes.remove(old_me)
    me = src.data.copy()
    me.name = "PicoTier6"
    me.materials.clear()
    me.materials.append(material(palette()))
    zc = add_gem(me)
    ob = bpy.data.objects.new("PicoTier6", me)
    for c in src.users_collection:
        c.objects.link(ob)
    ob.location = src.location + Vector((4, 0, 0))
    bpy.context.view_layer.update()
    zs = [v.co.z for v in me.vertices]
    info = {"gem_z": round(zc, 3), "z_range": [round(min(zs), 3), round(max(zs), 3)],
            "grip": round(-(min(zs) + max(zs)) / 2, 3), "dims": [round(d, 3) for d in ob.dimensions]}
    if EXPORT:
        info["fbx"] = export(ob)
    return info


RESULT = main()
