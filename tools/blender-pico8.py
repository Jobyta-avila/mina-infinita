"""Genera PicoTier8 ("Pico del vacío") en modelos.blend a partir de PicoTier5, más PaletaPico8.png.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-pico8.py", encoding="utf-8").read())

Mismo mango y misma cabeza base que los picos criogénico, ancestral y de fisión (el agarre no cambia). La paleta
cambia la cabeza a roca abisal (casilla 4) y roca abisal clara (casilla 5). Encima van:
- un núcleo violeta facetado (octaedro) en el centro de la cabeza, que sale por delante y por detrás, dentro de un
  marco de roca;
- cristales de amatista hexagonales con punta, incrustados en el frente y la espalda de cada brazo.
Todo crece solo en Y (hasta ±0.48, como los tiers 6 y 7) y queda dentro de la altura de la cabeza, así que la caja en Z
y el agarre quedan iguales.
Fila de arriba de la paleta: casilla 0 amatista, casilla 1 amatista clara, casilla 2 núcleo, casilla 3 roca abisal.
Con EXPORT = True escribe assets/models/PicoTier8.fbx.
"""
import bpy, bmesh, math, os
from mathutils import Vector

EXPORT = globals().get("EXPORT_PICO8", True)
ROCK, ROCK_LIGHT = (18, 18, 22), (44, 40, 54)
AMETHYST, AMETHYST_LIGHT, CORE = (76, 29, 149), (139, 92, 246), (232, 121, 249)
FACE_Y = 0.285   # frente/espalda de la cabeza
MAX_Y = 0.48     # hasta dónde puede salir algo en Y
# Cristales por cara: (x, dz desde el centro, radio, inclinación en X, largo fuera de la cabeza)
CRYSTALS = [(-1.25, 0.10, 0.085, -0.35, 0.15), (-0.72, -0.12, 0.10, -0.15, 0.17),
            (0.72, 0.12, 0.10, 0.15, 0.17), (1.25, -0.10, 0.085, 0.35, 0.15)]


def palette():
    src = bpy.data.images["PaletaPico5"]
    W, H = src.size
    px = list(src.pixels[:])

    def paint(row, col, rgb):  # row 0 = fila de abajo (v = 0.25), row 1 = fila de arriba (v = 0.75)
        for y in range(row * 16, row * 16 + 16):
            for x in range(col * 16, col * 16 + 16):
                i = (y * W + x) * 4
                px[i:i + 4] = [rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0]

    paint(0, 4, ROCK)
    paint(0, 5, ROCK_LIGHT)
    paint(1, 0, AMETHYST)
    paint(1, 1, AMETHYST_LIGHT)
    paint(1, 2, CORE)
    paint(1, 3, ROCK)
    name = "PaletaPico8"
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
    m = bpy.data.materials.get("Pico8_Mat") or bpy.data.materials.new("Pico8_Mat")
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


def outward(bm, faces):
    """Cada pieza es cerrada: recalcula sus normales hacia afuera."""
    bmesh.ops.recalc_face_normals(bm, faces=faces)


def box(bm, uvl, lo, hi, col):
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    v = [bm.verts.new(Vector(p)) for p in (
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))]
    faces = []
    for idx in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        f = bm.faces.new([v[i] for i in idx])
        uv_cell(f, uvl, col)
        faces.append(f)
    outward(bm, faces)


def core(bm, uvl, zc, side):
    """Medio octaedro violeta sobre la cara `side` (±1), con la base dentro de la cabeza."""
    r, y_in, y_out = 0.24, side * 0.05, side * (MAX_Y - 0.02)
    ring = [bm.verts.new(Vector((r * math.cos(k * math.pi / 2), side * (FACE_Y + 0.07), zc + r * math.sin(k * math.pi / 2))))
            for k in range(4)]
    tip = bm.verts.new(Vector((0, y_out, zc)))
    back = bm.verts.new(Vector((0, y_in, zc)))
    faces = []
    for k in range(4):
        a, b = ring[k], ring[(k + 1) % 4]
        f = bm.faces.new((a, b, tip))
        uv_cell(f, uvl, 2 if k % 2 == 0 else 1)
        g = bm.faces.new((b, a, back))
        uv_cell(g, uvl, 2)
        faces += [f, g]
    outward(bm, faces)


def frame(bm, uvl, zc, side):
    """Marco de roca alrededor del núcleo: cuatro bloques bajos."""
    y0, y1 = sorted((side * FACE_Y, side * (FACE_Y + 0.07)))
    R, T = 0.3, 0.07
    box(bm, uvl, (-R, y0, zc + R - T), (R, y1, zc + R), 3)
    box(bm, uvl, (-R, y0, zc - R), (R, y1, zc - R + T), 3)
    box(bm, uvl, (-R, y0, zc - R + T), (-R + T, y1, zc + R - T), 3)
    box(bm, uvl, (R - T, y0, zc - R + T), (R, y1, zc + R - T), 3)


def crystal(bm, uvl, base, axis, r, length, seed):
    """Prisma hexagonal con punta a lo largo de `axis`, desde `base` (dentro de la cabeza)."""
    axis = axis.normalized()
    u = axis.cross(Vector((0, 0, 1))).normalized()
    w = axis.cross(u).normalized()
    rot = seed * 0.4
    body = length * 0.68

    def ring(t, rr):
        c = base + axis * t
        return [bm.verts.new(c + (u * math.cos(rot + k * math.pi / 3) + w * math.sin(rot + k * math.pi / 3)) * rr)
                for k in range(6)]

    a = ring(0, r)
    b = ring(body, r)
    tip = bm.verts.new(base + axis * length)
    faces = []
    for k in range(6):
        n = (k + 1) % 6
        f = bm.faces.new((a[k], a[n], b[n], b[k]))
        uv_cell(f, uvl, 0 if k % 2 else 1)
        g = bm.faces.new((b[k], b[n], tip))
        uv_cell(g, uvl, 1)
        faces += [f, g]
    cap = bm.faces.new(list(reversed(a)))
    uv_cell(cap, uvl, 0)
    faces.append(cap)
    outward(bm, faces)


def add_parts(me):
    bm = bmesh.new()
    bm.from_mesh(me)
    head = [v.co for v in bm.verts if v.co.z > 1.5]
    zc = (min(c.z for c in head) + max(c.z for c in head)) / 2
    uvl = bm.loops.layers.uv.active

    def arm_z(x):  # los brazos se curvan hacia abajo: centro de la cabeza en Z cerca de esa x
        near = [c.z for c in head if abs(c.x - x) < 0.15]
        return (min(near) + max(near)) / 2

    for side in (-1, 1):
        frame(bm, uvl, zc, side)
        core(bm, uvl, zc, side)
        for i, (x, dz, r, tilt, out_len) in enumerate(CRYSTALS):
            base = Vector((x, side * 0.12, arm_z(x) + dz * 0.6))
            axis = Vector((tilt, side * 1.0, dz * 0.8))
            # largo total para que la punta quede `out_len` fuera de la cara, sin pasar de MAX_Y
            ay = axis.normalized().y * side
            length = min((FACE_Y + out_len - 0.12) / ay, (MAX_Y - 0.12) / ay)
            crystal(bm, uvl, base, axis, r, length, i + (side > 0) * 4)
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
    old = bpy.data.objects.get("PicoTier8")
    if old:
        old_me = old.data
        bpy.data.objects.remove(old)
        if old_me.users == 0:
            bpy.data.meshes.remove(old_me)
    me = src.data.copy()
    me.name = "PicoTier8"
    me.materials.clear()
    me.materials.append(material(palette()))
    zc = add_parts(me)
    ob = bpy.data.objects.new("PicoTier8", me)
    for c in src.users_collection:
        c.objects.link(ob)
    ob.location = src.location + Vector((12, 0, 0))
    bpy.context.view_layer.update()
    zs = [v.co.z for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    info = {"core_z": round(zc, 3), "z_range": [round(min(zs), 3), round(max(zs), 3)],
            "y_range": [round(min(ys), 3), round(max(ys), 3)],
            "grip": round(-(min(zs) + max(zs)) / 2, 3), "dims": [round(d, 3) for d in ob.dimensions],
            "tris": sum(len(p.vertices) - 2 for p in me.polygons)}
    if EXPORT:
        info["fbx"] = export(ob)
    return info


RESULT = main()
