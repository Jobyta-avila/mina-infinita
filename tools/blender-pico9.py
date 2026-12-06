"""Genera PicoTier9 ("Pico solar") en modelos.blend a partir de PicoTier5, más PaletaPico9.png.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-pico9.py", encoding="utf-8").read())

Mismo mango y misma cabeza base que los picos criogénico, ancestral, de fisión y del vacío (el agarre no cambia). La
paleta cambia la cabeza a oro (casilla 4) y oro claro (casilla 5). Encima van:
- una estrella solar de 8 puntas en el centro de la cabeza (pirámide de 16 lados), que sale por delante y por detrás,
  dentro de un marco de piedra marfil;
- cristales de topacio hexagonales con punta, incrustados en el frente y la espalda de cada brazo, cada uno sobre una
  placa de piedra marfil.
Todo crece solo en Y (hasta ±0.48, como los tiers 6–8) y queda dentro de la altura de la cabeza, así que la caja en Z y
el agarre quedan iguales.
Fila de arriba de la paleta: casilla 0 topacio, casilla 1 topacio claro, casilla 2 estrella, casilla 3 marfil,
casilla 4 marfil en sombra.
Con EXPORT = True escribe assets/models/PicoTier9.fbx.
"""
import bpy, bmesh, math, os
from mathutils import Vector

EXPORT = globals().get("EXPORT_PICO9", True)
GOLD, GOLD_LIGHT = (232, 152, 18), (251, 191, 36)  # #D97706 se veía naranja en la cabeza: oro algo más amarillo
TOPAZ, TOPAZ_LIGHT, STAR = (245, 158, 11), (252, 211, 77), (254, 240, 138)
IVORY, IVORY_SHADE = (248, 250, 252), (214, 199, 178)
FACE_Y = 0.285   # frente/espalda de la cabeza
MAX_Y = 0.48     # hasta dónde puede salir algo en Y
# Cristales por cara: (x, dz desde el centro, radio, inclinación en X, largo fuera de la cabeza)
CRYSTALS = [(-1.25, 0.10, 0.08, -0.35, 0.14), (-0.72, -0.12, 0.095, -0.15, 0.16),
            (0.72, 0.12, 0.095, 0.15, 0.16), (1.25, -0.10, 0.08, 0.35, 0.14)]


def palette():
    src = bpy.data.images["PaletaPico5"]
    W, H = src.size
    px = list(src.pixels[:])

    def paint(row, col, rgb):  # row 0 = fila de abajo (v = 0.25), row 1 = fila de arriba (v = 0.75)
        for y in range(row * 16, row * 16 + 16):
            for x in range(col * 16, col * 16 + 16):
                i = (y * W + x) * 4
                px[i:i + 4] = [rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0]

    paint(0, 4, GOLD)
    paint(0, 5, GOLD_LIGHT)
    paint(1, 0, TOPAZ)
    paint(1, 1, TOPAZ_LIGHT)
    paint(1, 2, STAR)
    paint(1, 3, IVORY)
    paint(1, 4, IVORY_SHADE)
    name = "PaletaPico9"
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
    m = bpy.data.materials.get("Pico9_Mat") or bpy.data.materials.new("Pico9_Mat")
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


def box(bm, uvl, lo, hi, col, side_col=None):
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    v = [bm.verts.new(Vector(p)) for p in (
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))]
    faces = []
    for k, idx in enumerate(((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))):
        f = bm.faces.new([v[i] for i in idx])
        # caras que miran en Y (la de afuera) con el color claro; los cantos con el de sombra
        uv_cell(f, uvl, col if (side_col is None or k in (2, 4)) else side_col)
        faces.append(f)
    outward(bm, faces)


def star(bm, uvl, zc, side):
    """Estrella de 8 puntas en relieve sobre la cara `side` (±1): pirámide de 16 lados con la base dentro de la cabeza."""
    r_out, r_in = 0.25, 0.12
    y_base, y_out, y_in = side * (FACE_Y + 0.07), side * (MAX_Y - 0.02), side * 0.05
    ring = []
    for k in range(16):
        a = k * math.pi / 8 + math.pi / 16
        r = r_out if k % 2 == 0 else r_in
        ring.append(bm.verts.new(Vector((r * math.cos(a), y_base, zc + r * math.sin(a)))))
    tip = bm.verts.new(Vector((0, y_out, zc)))
    back = bm.verts.new(Vector((0, y_in, zc)))
    faces = []
    for k in range(16):
        a, b = ring[k], ring[(k + 1) % 16]
        f = bm.faces.new((a, b, tip))
        uv_cell(f, uvl, 2 if k % 2 == 0 else 1)  # facetas alternas: estrella y topacio claro
        g = bm.faces.new((b, a, back))
        uv_cell(g, uvl, 0)
        faces += [f, g]
    outward(bm, faces)


def frame(bm, uvl, zc, side):
    """Marco de piedra marfil alrededor de la estrella: cuatro bloques bajos."""
    y0, y1 = sorted((side * FACE_Y, side * (FACE_Y + 0.07)))
    R, T = 0.31, 0.07
    box(bm, uvl, (-R, y0, zc + R - T), (R, y1, zc + R), 3, 4)
    box(bm, uvl, (-R, y0, zc - R), (R, y1, zc - R + T), 3, 4)
    box(bm, uvl, (-R, y0, zc - R + T), (-R + T, y1, zc + R - T), 3, 4)
    box(bm, uvl, (R - T, y0, zc - R + T), (R, y1, zc + R - T), 3, 4)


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
        star(bm, uvl, zc, side)
        for i, (x, dz, r, tilt, out_len) in enumerate(CRYSTALS):
            z = arm_z(x) + dz * 0.6
            # placa de marfil bajo el cristal
            y0, y1 = sorted((side * FACE_Y, side * (FACE_Y + 0.04)))
            p = r + 0.05
            box(bm, uvl, (x - p, y0, z - p), (x + p, y1, z + p), 3, 4)
            base = Vector((x, side * 0.12, z))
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
    old = bpy.data.objects.get("PicoTier9")
    if old:
        old_me = old.data
        bpy.data.objects.remove(old)
        if old_me.users == 0:
            bpy.data.meshes.remove(old_me)
    me = src.data.copy()
    me.name = "PicoTier9"
    me.materials.clear()
    me.materials.append(material(palette()))
    zc = add_parts(me)
    ob = bpy.data.objects.new("PicoTier9", me)
    for c in src.users_collection:
        c.objects.link(ob)
    ob.location = src.location + Vector((15, 0, 0))
    bpy.context.view_layer.update()
    zs = [v.co.z for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    info = {"star_z": round(zc, 3), "z_range": [round(min(zs), 3), round(max(zs), 3)],
            "y_range": [round(min(ys), 3), round(max(ys), 3)],
            "grip": round(-(min(zs) + max(zs)) / 2, 3), "dims": [round(d, 3) for d in ob.dimensions],
            "tris": sum(len(p.vertices) - 2 for p in me.polygons)}
    if EXPORT:
        info["fbx"] = export(ob)
    return info


RESULT = main()
