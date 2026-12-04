"""Genera los módulos de pared del pozo en modelos.blend: Wall_Panel, Wall_PanelAlt y Wall_Trim.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-paredes.py", encoding="utf-8").read())

1 unidad = 1 stud. El frente mira a -Y (en Roblox queda como LookVector, hacia el pozo); +Z es arriba.
- Wall_Panel y Wall_PanelAlt: caja exacta 24 x 1 x 4 (una pared del pozo a la altura de una capa).
  Losa trasera plana contra +Y y placas de 4 x 4 adelante, con bisel chico, facetas casi planas
  y juntas hundidas. Los bordes del contorno son planos para apilar sin huecos.
- Wall_Trim: listón de 24 x 0.5 x 0.6 con remaches, para cada tanto o la sala del fondo.
Sin textura: un material gris neutro (Pared_Base) que en Roblox tiñe el color del bioma,
y Pared_Acento para el listón. Así cambiar de bioma es cambiar el Color del MeshPart.
"""
import bpy, bmesh, math

W, H, D = 24.0, 4.0, 1.0      # ancho, alto y grosor del panel
CELL = 4.0                    # una placa por bloque
GAP = 0.16                    # ancho de la junta entre placas
SLAB_FRONT = -0.26            # cara frontal de la losa (fondo de las juntas)
SIDE_FRONT = -0.40            # hasta aquí las placas tienen lados rectos
BEVEL_FRONT = -0.45           # bisel chico (los bloques usan 0.16)
BEVEL = 0.08
APEX = -0.5                   # punto más adelantado de las facetas (borde de la caja)


def box(bm, x0, x1, y0, y1, z0, z1):
    v = [bm.verts.new((x, y, z)) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    # índice = ix*4 + iy*2 + iz
    for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        bm.faces.new([v[i] for i in f])


def plate(bm, x0, x1, z0, z1, facet):
    """Placa entre x0..x1 y z0..z1 sobre la losa. facet: 'punta' (cuatro caras hacia un punto) o 'cresta' (dos caras)."""
    def rect(y, inset):
        return [bm.verts.new(p) for p in ((x0 + inset, y, z0 + inset), (x1 - inset, y, z0 + inset),
                                          (x1 - inset, y, z1 - inset), (x0 + inset, y, z1 - inset))]
    back, mid, front = rect(SLAB_FRONT, 0), rect(SIDE_FRONT, 0), rect(BEVEL_FRONT, BEVEL)
    for a, b in ((back, mid), (mid, front)):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    if facet == "punta":
        apex = bm.verts.new((cx, APEX, cz))
        for i in range(4):
            bm.faces.new((front[i], front[(i + 1) % 4], apex))
    else:  # cresta vertical en el centro
        top, bot = bm.verts.new((cx, APEX, front[2].co.z)), bm.verts.new((cx, APEX, front[0].co.z))
        bm.faces.new((front[0], bot, top, front[3]))
        bm.faces.new((bot, front[1], front[2], top))


def panel(bm, layout):
    """layout: lista de (x0, x1, faceta) en coordenadas del panel (de -12 a 12)."""
    box(bm, -W / 2, W / 2, SLAB_FRONT, D / 2, -H / 2, H / 2)
    for x0, x1, facet in layout:
        plate(bm, x0 + GAP / 2, x1 - GAP / 2, -H / 2 + GAP / 2, H / 2 - GAP / 2, facet)


def cells(split=()):
    out = []
    for i in range(6):
        x0 = -W / 2 + i * CELL
        if i in split:  # placa partida en dos de 2 x 4
            out += [(x0, x0 + 2, "cresta"), (x0 + 2, x0 + 4, "cresta")]
        else:
            out.append((x0, x0 + CELL, "punta" if i % 2 == 0 else "cresta"))
    return out


def trim(bm):
    """Listón 24 x 0.5 x 0.6 con frente biselado y 6 remaches chatos (uno por placa)."""
    hz = 0.3
    box(bm, -W / 2, W / 2, -0.12, 0.25, -hz, hz)
    # frente biselado: de la cara -0.12 a -0.17, metido BEVEL en altura
    f = [bm.verts.new(p) for p in ((-W / 2, -0.17, -hz + 0.06), (W / 2, -0.17, -hz + 0.06),
                                   (W / 2, -0.17, hz - 0.06), (-W / 2, -0.17, hz - 0.06))]
    m = [bm.verts.new(p) for p in ((-W / 2, -0.12, -hz), (W / 2, -0.12, -hz), (W / 2, -0.12, hz), (-W / 2, -0.12, hz))]
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((m[i], m[j], f[j], f[i]))
    bm.faces.new(f)
    for k in range(6):
        cx = -W / 2 + CELL / 2 + k * CELL
        n, r0, r1 = 8, 0.14, 0.09
        base = [bm.verts.new((cx + r0 * math.cos(a), -0.17, r0 * math.sin(a))) for a in (2 * math.pi * i / n for i in range(n))]
        top = [bm.verts.new((cx + r1 * math.cos(a), -0.25, r1 * math.sin(a))) for a in (2 * math.pi * i / n for i in range(n))]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((base[i], base[j], top[j], top[i]))
        bm.faces.new(top[::-1])


def material(name, rgb):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    if mat.node_tree is None:
        mat.use_nodes = True  # Blender < 5
    nodes = mat.node_tree.nodes
    bsdf = next((n for n in nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        nodes.clear()
        bsdf = nodes.new("ShaderNodeBsdfPrincipled")
        out = nodes.new("ShaderNodeOutputMaterial")
        out.location = (300, 0)
        mat.node_tree.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.85
    mat.diffuse_color = (*rgb, 1.0)
    return mat


def finish(name, build, mat, col):
    bm = bmesh.new()
    build(bm)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.get(name) or bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    me.materials.clear()
    me.materials.append(mat)
    obj = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
    obj.data = me
    if obj.name not in col.objects:
        for c in obj.users_collection:
            c.objects.unlink(obj)
        col.objects.link(obj)
    obj.location = (0, 0, 0)
    obj.rotation_euler = (0, 0, 0)
    obj.scale = (1, 1, 1)
    return obj


def main():
    col = bpy.data.collections.get("Paredes")
    if col is None:
        col = bpy.data.collections.new("Paredes")
        bpy.data.collections["MinaIncremental"].children.link(col)
    base = material("Pared_Base", (0.5, 0.5, 0.5))
    accent = material("Pared_Acento", (0.32, 0.27, 0.24))
    objs = [
        finish("Wall_Panel", lambda bm: panel(bm, cells()), base, col),
        finish("Wall_PanelAlt", lambda bm: panel(bm, cells(split=(1, 4))[::-1]), base, col),
        finish("Wall_Trim", trim, accent, col),
    ]
    # Separadas en Y para que no se encimen en la vista; al exportar se llevan al origen.
    for i, o in enumerate(objs):
        o.location = (0, 30 + i * 3, 0)
    bpy.context.view_layer.update()
    return {o.name: {"dims": [round(d, 3) for d in o.dimensions],
                     "tris": sum(len(p.vertices) - 2 for p in o.data.polygons)} for o in objs}


RESULT = main()
