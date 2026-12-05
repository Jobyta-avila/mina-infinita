"""Genera los bloques del Pozo 4 (Núcleo Volcánico) en modelos.blend: Block_Basalt, Block_Obsidian y Block_Magma,
más PaletaVolcan.png (colores) y MascaraVolcan.png (máscara de emisión para la SurfaceAppearance de Roblox).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-volcan.py", encoding="utf-8").read())

Mismo molde que los bloques de los Pozos 1-3 (tools/blender-metales.py): cubo de 4x4x4 con chaflán, panel hundido y
facetado en cada cara, origen en el centro y nada fuera de la caja.
Grietas: polilíneas en zigzag (con alguna rama) de tiras planas incrustadas en el panel, apenas por encima del facetado (0.09 de alto):
la tapa usa la casilla de grieta más intensa del mineral y los costados la más tenue.
  Basalto: pocas y finas. Obsidiana: facetas grandes de vidrio y grietas medianas. Magma: muchas y anchas, y un charco.
Paleta 128x64 (4 filas de 8 casillas de 16x16): fila 0 roca del cuerpo; filas 1-3 basalto, obsidiana, magma.
En las filas de mineral, las casillas 0-3 son roca del mineral y las 4-7 grieta, de más tenue a más intensa.
MascaraVolcan.png tiene la misma rejilla: casillas de grieta en gris 0.35, 0.6, 0.85 y 1.0; el resto en negro.
Una sola malla y un material por bloque. Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, bmesh, random, math, os
from mathutils import Vector

EXPORT = True

S = 2.0  # medio lado
BEVEL, INSET, RECESS = 0.16, 0.30, 0.30
HALF = S - BEVEL - INSET
PLANE = S - RECESS  # altura del fondo del panel
TOP_LIMIT = S - 0.03  # nada pasa de aquí
EMBED = -0.06  # la base de lo que va encima del panel queda metida en la roca
CRACK_H = 0.09  # el facetado del panel sube hasta 0.06: más bajo, la grieta queda tapada a trozos

BODY = [(70, 68, 72), (54, 52, 56), (40, 38, 42), (28, 27, 30)]  # clara, media, oscura, borde
MINERALS = {  # roca (clara, media, oscura, brillo) + grieta (de tenue a intensa)
    'basalto': [(88, 86, 92), (70, 68, 74), (54, 52, 58), (104, 102, 108),
                (120, 50, 20), (170, 70, 25), (210, 95, 35), (240, 130, 50)],
    'obsidiana': [(52, 40, 72), (36, 28, 52), (24, 18, 36), (96, 82, 132),
                  (120, 20, 20), (170, 30, 25), (215, 45, 35), (250, 80, 60)],
    'magma': [(60, 30, 24), (44, 22, 18), (30, 16, 14), (78, 40, 30),
              (200, 60, 10), (235, 95, 15), (250, 130, 30), (255, 175, 55)],
}
ROW = {'basalto': 1, 'obsidiana': 2, 'magma': 3}
MASK = [0, 0, 0, 0, 0.35, 0.6, 0.85, 1.0]
STYLE = {  # grietas por cara, segmentos por grieta, ancho, ramas, facetas de vidrio, charcos
    'basalto': dict(cracks=2, segs=3, width=(0.07, 0.09), branches=1, shards=0, pools=0),
    'obsidiana': dict(cracks=2, segs=3, width=(0.11, 0.13), branches=0, shards=3, pools=0),
    'magma': dict(cracks=4, segs=3, width=(0.17, 0.22), branches=0, shards=0, pools=1),
}

AXES = [(Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
        (Vector((-1, 0, 0)), Vector((0, -1, 0)), Vector((0, 0, 1))),
        (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))),
        (Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((1, 0, 0))),
        (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0))),
        (Vector((0, 0, -1)), Vector((-1, 0, 0)), Vector((0, 1, 0)))]  # (normal, u, v) con u x v = normal


def write_png(name, rows_px):
    W, H = 128, 64
    img = bpy.data.images.get(name) or bpy.data.images.new(name, W, H, alpha=True)
    if tuple(img.size) != (W, H):
        img.scale(W, H)
    px = [0.0] * (W * H * 4)
    for y in range(H):
        row = rows_px[3 - y // 16]
        for x in range(W):
            r, g, b = row[x // 16]
            i = (y * W + x) * 4
            px[i:i + 4] = [r, g, b, 1.0]
    img.pixels[:] = px
    img.filepath_raw = os.path.join(os.path.dirname(bpy.data.filepath), name + ".png")
    img.file_format = 'PNG'
    img.save()
    img.filepath = "//" + name + ".png"
    return img


def images():
    to01 = lambda cs: [(r / 255, g / 255, b / 255) for r, g, b in cs]
    pal = write_png("PaletaVolcan", [to01(BODY + BODY)] + [to01(MINERALS[m]) for m in ('basalto', 'obsidiana', 'magma')])
    black = [(0, 0, 0)] * 8
    mask = write_png("MascaraVolcan", [black] + [[(v, v, v) for v in MASK]] * 3)
    return pal, mask


def cell(row, i):
    return ((i + 0.5) / 8, 1 - (row + 0.5) / 4)


def prism(bm, tone, solids, n, u, v, outline, h, top_scale, top_tone, wall_tone, ridge=None):
    """Prisma bajo sobre el panel: `outline` (a, b) en sentido antihorario visto desde n; tapa reducida a `top_scale`.
    Con `ridge` la tapa se parte en dos aguas por la línea entre los vértices 0 y 3 (una cresta)."""
    ca = sum(p[0] for p in outline) / len(outline)
    cb = sum(p[1] for p in outline) / len(outline)
    at = lambda a, b, z: n * (PLANE + z) + u * a + v * b
    base = [bm.verts.new(at(a, b, EMBED)) for a, b in outline]
    top = [bm.verts.new(at(ca + (a - ca) * top_scale, cb + (b - cb) * top_scale, h)) for a, b in outline]
    center = at(ca, cb, h / 2)
    assert h * (1.45 if ridge else 1.0) <= TOP_LIMIT - PLANE, "se sale de la caja"
    k = len(outline)
    faces = []
    for i in range(k):
        j = (i + 1) % k
        f = bm.faces.new((base[i], base[j], top[j], top[i]))
        tone[f] = wall_tone
        faces.append(f)
    if ridge:
        mid = at(ca, cb, h)
        r0 = bm.verts.new(mid + (top[0].co - mid) * 0.56 + n * h * 0.45)
        r1 = bm.verts.new(mid + (top[3].co - mid) * 0.56 + n * h * 0.45)
        t = top
        for i, quad in enumerate(((t[0], t[1], r0), (t[1], t[2], r1, r0), (t[2], t[3], r1),
                                  (t[3], t[4], r1), (t[4], t[5], r0, r1), (t[5], t[0], r0))):
            f = bm.faces.new(quad)
            tone[f] = top_tone if i < 3 else wall_tone  # una cara clara y otra oscura: brillo de vidrio
            faces.append(f)
    else:
        f = bm.faces.new(top)
        tone[f] = top_tone
        faces.append(f)
    for f in faces:
        f.normal_update()
        solids.append((f, center))


def outline_at(pa, pb, L, w, rot, shape):
    cr, sr = math.cos(rot), math.sin(rot)
    tr = lambda x, y: (pa + x * cr - y * sr, pb + x * sr + y * cr)
    if shape == 'rect':
        pts = [(L / 2, -w / 2), (L / 2, w / 2), (-L / 2, w / 2), (-L / 2, -w / 2)]
    elif shape == 'shard':
        pts = [(L / 2, 0), (L / 4, w / 2), (-L / 4, w / 2), (-L / 2, 0), (-L / 4, -w / 2), (L / 4, -w / 2)]
    else:  # charco octogonal irregular
        pts = [(math.cos(k * math.pi / 4) * L * (0.8 + 0.2 * (k % 2)), math.sin(k * math.pi / 4) * w * (0.8 + 0.2 * ((k + 1) % 2)))
               for k in range(8)]
    return [tr(x, y) for x, y in pts]


def polyline(rnd, lim, start, segs, step):
    """Zigzag que no se sale del panel: lista de puntos."""
    pts = [start]
    ang = rnd.uniform(0, 2 * math.pi)
    for _ in range(segs):
        for _ in range(20):
            a2 = ang + rnd.uniform(-0.9, 0.9)
            L = rnd.uniform(*step)
            q = (pts[-1][0] + math.cos(a2) * L, pts[-1][1] + math.sin(a2) * L)
            if abs(q[0]) < lim and abs(q[1]) < lim:
                pts.append(q)
                ang = a2
                break
        else:
            break
    return pts


def crack(bm, tone, solids, n, u, v, pts, w, row, light):
    for (a0, b0), (a1, b1) in zip(pts, pts[1:]):
        L = math.hypot(a1 - a0, b1 - b0) + w * 0.9  # se solapan un poco en las juntas
        rot = math.atan2(b1 - b0, a1 - a0)
        prism(bm, tone, solids, n, u, v, outline_at((a0 + a1) / 2, (b0 + b1) / 2, L, w, rot, 'rect'),
              CRACK_H, 0.9, (row, 7), (row, 5))


def build(name, mineral, seed):
    rnd = random.Random(seed)
    style = STYLE[mineral]
    row = ROW[mineral]
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2 * S)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL, segments=1, profile=0.5,
                    affect='EDGES', clamp_overlap=True)
    tone = {f: (0, 3) for f in bm.faces}
    solids = []
    mains = []
    for n, u, v in AXES:
        for f in bm.faces:
            if f.normal.dot(n) > 0.999 and f.calc_center_median().dot(n) > S - 1e-4:
                mains.append((f, n, u, v))
                break
    lim = HALF - 0.2
    for f, n, u, v in mains:
        res = bmesh.ops.inset_individual(bm, faces=[f], thickness=INSET, depth=-RECESS, use_even_offset=True)
        for w in res['faces']:
            tone[w] = (0, 2)
        sub = bmesh.ops.subdivide_edges(bm, edges=list(f.edges), cuts=2, use_grid_fill=True)
        panel = [g for g in sub['geom'] if isinstance(g, bmesh.types.BMFace)
                 and g.normal.dot(n) > 0.99 and abs(g.calc_center_median().dot(n) - PLANE) < 1e-3]
        for vv in {x for pf in panel for x in pf.verts}:
            a, b = vv.co.dot(u), vv.co.dot(v)
            ea, eb = abs(abs(a) - HALF) < 1e-3, abs(abs(b) - HALF) < 1e-3
            if ea and eb:
                continue
            elif ea:
                vv.co += v * rnd.uniform(-0.18, 0.18) + n * rnd.uniform(0.0, 0.05)
            elif eb:
                vv.co += u * rnd.uniform(-0.18, 0.18) + n * rnd.uniform(0.0, 0.05)
            else:
                vv.co += u * rnd.uniform(-0.2, 0.2) + v * rnd.uniform(-0.2, 0.2) + n * rnd.uniform(0.0, 0.06)
        tri = bmesh.ops.triangulate(bm, faces=panel, quad_method='BEAUTY')
        for t in tri['faces']:
            tone[t] = (row, rnd.choice([0, 1, 1, 2]))
        light = (n * 0.6 + u * 0.45 + v * 0.65).normalized()
        for _ in range(style['shards']):
            ca, cb = rnd.uniform(-lim + 0.5, lim - 0.5), rnd.uniform(-lim + 0.5, lim - 0.5)
            prism(bm, tone, solids, n, u, v, outline_at(ca, cb, rnd.uniform(0.9, 1.1), rnd.uniform(0.42, 0.5),
                                                      rnd.uniform(0, math.pi), 'shard'),
                  0.16, 0.8, (row, 3), (row, 2), ridge=True)
        for _ in range(style['pools']):
            ca, cb = rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5)
            prism(bm, tone, solids, n, u, v, outline_at(ca, cb, 0.42, 0.34, rnd.uniform(0, math.pi), 'pool'),
                  CRACK_H, 0.9, (row, 7), (row, 6))
        for _ in range(style['cracks']):
            start = (rnd.uniform(-lim, lim), rnd.uniform(-lim, lim))
            pts = polyline(rnd, lim, start, style['segs'], (0.55, 0.85))
            w = rnd.uniform(*style['width'])
            crack(bm, tone, solids, n, u, v, pts, w, row, light)
            for _ in range(style['branches']):
                if len(pts) > 2:
                    side = polyline(rnd, lim, pts[1], 2, (0.35, 0.5))
                    crack(bm, tone, solids, n, u, v, side, w * 0.8, row, light)
    bm.normal_update()
    flipped = 0
    for f, c in solids:
        if f.normal.dot(f.calc_center_median() - c) < 0:
            flipped += 1
    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        c = cell(*tone.get(f, (0, 1)))
        for l in f.loops:
            l[uvl].uv = c
    me = bpy.data.meshes.get(name) or bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.update()
    return me, flipped


def material(name, pal, mask):
    """Paleta como color base y la máscara como fuerza de emisión (solo para verlo en Blender: Roblox lo hace con la
    SurfaceAppearance)."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    out.location = (300, 0)
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.location = (-400, 100)
    tex.image = pal
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Emission Color'])
    mtex = nt.nodes.new('ShaderNodeTexImage')
    mtex.location = (-400, -200)
    mtex.image = mask
    mtex.image.colorspace_settings.name = 'Non-Color'
    mtex.interpolation = 'Closest'
    mul = nt.nodes.new('ShaderNodeMath')
    mul.operation = 'MULTIPLY'
    mul.inputs[1].default_value = 3.0
    mul.location = (-150, -200)
    nt.links.new(mtex.outputs['Color'], mul.inputs[0])
    nt.links.new(mul.outputs['Value'], bsdf.inputs['Emission Strength'])
    bsdf.inputs['Roughness'].default_value = 0.6
    return m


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
    pal, mask = images()
    col = bpy.data.collections.get("Bloques")
    if not col:
        col = bpy.data.collections.new("Bloques")
        bpy.data.collections["MinaIncremental"].children.link(col)
    specs = [("Block_Basalt", 'basalto', 41, 104),
             ("Block_Obsidian", 'obsidiana', 42, 110),
             ("Block_Magma", 'magma', 43, 116)]
    out = {}
    for name, mineral, seed, x in specs:
        me, flipped = build(name, mineral, seed)
        me.materials.clear()
        me.materials.append(material(name + "_Mat", pal, mask))
        ob = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
        ob.data = me
        if ob.name not in col.objects:
            col.objects.link(ob)
        ob.location = (x, -2, S)
        ob.rotation_euler = (0, 0, 0)
        ob.scale = (1, 1, 1)
        bpy.context.view_layer.update()
        info = {"tris": sum(len(p.vertices) - 2 for p in me.polygons),
                "dims": [round(d, 3) for d in ob.dimensions], "flipped": flipped,
                "material": me.materials[0].name}
        if EXPORT:
            info["fbx"] = export(ob)
        out[name] = info
    return out


RESULT = main()
