"""Genera PicoTier7 ("Pico de fisión") en modelos.blend a partir de PicoTier5, más PaletaPico7.png.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-pico7.py", encoding="utf-8").read())

Mismo mango y misma cabeza base que los picos criogénico y ancestral (el agarre no cambia). La paleta cambia la
cabeza a acero industrial oscuro (casilla 4) y acero claro (casilla 5). Encima van:
- placas de acero claro atornilladas en el frente y la espalda de cada brazo de la cabeza;
- una barra de uranio hexagonal que atraviesa el centro de la cabeza en Y y sale por delante y por detrás, con
  collarines de acero oscuro donde entra en la cabeza.
Todo crece solo en Y (hasta ±0.48, como la gema del tier 6), así que la caja en Z y el agarre quedan iguales.
Fila de arriba de la paleta: casilla 0 uranio, casilla 1 uranio claro, casilla 2 acero claro, casilla 3 acero oscuro.
Con EXPORT = True escribe assets/models/PicoTier7.fbx.
"""
import bpy, bmesh, math, os
from mathutils import Vector

EXPORT = globals().get("EXPORT_PICO7", True)
DARK, LIGHT = (43, 48, 58), (113, 128, 150)
URANIUM, URANIUM_LIGHT = (57, 255, 20), (196, 255, 160)
BAR_R, BAR_DEPTH = 0.2, 0.48   # radio de la barra y hasta dónde sale en Y (la cabeza llega a ±0.285)
FACE_Y = 0.285                 # frente/espalda de la cabeza
COLLAR = 0.27                  # medio lado de los collarines


def palette():
    src = bpy.data.images["PaletaPico5"]
    W, H = src.size
    px = list(src.pixels[:])

    def paint(row, col, rgb):  # row 0 = fila de abajo (v = 0.25), row 1 = fila de arriba (v = 0.75)
        for y in range(row * 16, row * 16 + 16):
            for x in range(col * 16, col * 16 + 16):
                i = (y * W + x) * 4
                px[i:i + 4] = [rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0]

    paint(0, 4, DARK)
    paint(0, 5, LIGHT)
    paint(1, 0, URANIUM)
    paint(1, 1, URANIUM_LIGHT)
    paint(1, 2, LIGHT)
    paint(1, 3, DARK)
    name = "PaletaPico7"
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
    m = bpy.data.materials.get("Pico7_Mat") or bpy.data.materials.new("Pico7_Mat")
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


def uv_cell(f, uvl, col):
    for l in f.loops:
        l[uvl].uv = ((col + 0.5) / 8, 0.75)


def box(bm, uvl, lo, hi, col):
    """Caja alineada a los ejes entre lo y hi, con las caras hacia afuera y la casilla `col` de la fila de arriba."""
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    v = [bm.verts.new(Vector(p)) for p in (
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))]
    c = Vector(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
    for idx in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        f = bm.faces.new([v[i] for i in idx])
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - c) < 0:
            f.normal_flip()
        uv_cell(f, uvl, col)


def bar(bm, uvl, zc):
    """Prisma hexagonal en Y por el centro de la cabeza, con tapas de uranio claro."""
    rings = []
    for y in (-BAR_DEPTH, BAR_DEPTH):
        rings.append([bm.verts.new(Vector((BAR_R * math.cos(k * math.pi / 3 + math.pi / 6), y,
                                           zc + BAR_R * math.sin(k * math.pi / 3 + math.pi / 6)))) for k in range(6)])
    a, b = rings
    for k in range(6):
        f = bm.faces.new((a[k], a[(k + 1) % 6], b[(k + 1) % 6], b[k]))
        f.normal_update()
        mid = f.calc_center_median()
        if f.normal.dot(Vector((mid.x, 0, mid.z - zc))) < 0:
            f.normal_flip()
        uv_cell(f, uvl, 0)
    for ring, side in ((a, -1), (b, 1)):
        f = bm.faces.new(ring)
        f.normal_update()
        if f.normal.y * side < 0:
            f.normal_flip()
        uv_cell(f, uvl, 1)


def add_parts(me):
    bm = bmesh.new()
    bm.from_mesh(me)
    head = [v.co for v in bm.verts if v.co.z > 1.5]
    zc = (min(c.z for c in head) + max(c.z for c in head)) / 2
    uvl = bm.loops.layers.uv.active
    bar(bm, uvl, zc)
    for side in (-1, 1):
        y0, y1 = sorted((side * FACE_Y, side * (FACE_Y + 0.07)))
        box(bm, uvl, (-COLLAR, y0, zc - COLLAR), (COLLAR, y1, zc + COLLAR), 3)  # collarín
        for sx in (-1, 1):  # placas en los brazos
            x0, x1 = sorted((sx * 0.4, sx * 0.82))
            py0, py1 = sorted((side * FACE_Y, side * (FACE_Y + 0.04)))
            box(bm, uvl, (x0, py0, zc - 0.11), (x1, py1, zc + 0.11), 2)
            for bx in (x0 + 0.08, x1 - 0.08):  # pernos
                by0, by1 = sorted((side * (FACE_Y + 0.04), side * (FACE_Y + 0.07)))
                box(bm, uvl, (bx - 0.035, by0, zc - 0.035), (bx + 0.035, by1, zc + 0.035), 3)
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
    old = bpy.data.objects.get("PicoTier7")
    if old:
        old_me = old.data
        bpy.data.objects.remove(old)
        if old_me.users == 0:
            bpy.data.meshes.remove(old_me)
    me = src.data.copy()
    me.name = "PicoTier7"
    me.materials.clear()
    me.materials.append(material(palette()))
    zc = add_parts(me)
    ob = bpy.data.objects.new("PicoTier7", me)
    for c in src.users_collection:
        c.objects.link(ob)
    ob.location = src.location + Vector((8, 0, 0))
    bpy.context.view_layer.update()
    zs = [v.co.z for v in me.vertices]
    info = {"bar_z": round(zc, 3), "z_range": [round(min(zs), 3), round(max(zs), 3)],
            "grip": round(-(min(zs) + max(zs)) / 2, 3), "dims": [round(d, 3) for d in ob.dimensions],
            "tris": sum(len(p.vertices) - 2 for p in me.polygons)}
    if EXPORT:
        info["fbx"] = export(ob)
    return info


RESULT = main()
