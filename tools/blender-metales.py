"""Genera los bloques del Pozo 3 (Cámara Áurea) en modelos.blend: Block_Silver, Block_Gold y Block_Platinum.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-metales.py", encoding="utf-8").read())

Mismo molde que los bloques del Pozo 1 y 2 (tools/blender-bloques.py, tools/blender-cristales.py): cubo de 4x4x4 con
chaflán, panel hundido y facetado en cada cara, origen en el centro y nada fuera de la caja.
Roca cálida y oscura (marrón y umbra). Mineral: una veta lisa y continua de astillas (como el Hierro, pero más larga)
que cruza el panel, y dos lingotes trapezoidales bajos con la cara de arriba en el tono de brillo.
Una sola malla y un material por bloque; colores de PaletaMetales.png (128x64: 4 filas de 8 celdas de 16x16):
fila 0 roca, filas 1-3 plata, oro, platino. Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, bmesh, random, math, os
from mathutils import Vector

EXPORT = True

S = 2.0  # medio lado
BEVEL, INSET, RECESS = 0.16, 0.30, 0.30
HALF = S - BEVEL - INSET
PLANE = S - RECESS  # altura del fondo del panel
TOP_LIMIT = S - 0.03  # nada pasa de aquí
EMBED = -0.06  # la base de vetas y lingotes queda metida en la roca

ROCK = [(96, 74, 52), (76, 58, 41), (57, 43, 30), (40, 30, 21)]  # clara, media, oscura, borde
METALS = {  # base, brillo, sombra, destello
    'plata': [(146, 152, 162), (204, 209, 217), (88, 94, 106), (236, 239, 243)],
    'oro': [(226, 172, 44), (255, 222, 104), (160, 112, 22), (255, 244, 176)],
    'platino': [(196, 218, 244), (236, 246, 255), (122, 150, 188), (255, 255, 255)],
}
ROW = {'plata': 1, 'oro': 2, 'platino': 3}

AXES = [(Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
        (Vector((-1, 0, 0)), Vector((0, -1, 0)), Vector((0, 0, 1))),
        (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))),
        (Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((1, 0, 0))),
        (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0))),
        (Vector((0, 0, -1)), Vector((-1, 0, 0)), Vector((0, 1, 0)))]  # (normal, u, v) con u x v = normal


def palette():
    W, H = 128, 64
    rows = [ROCK + ROCK, METALS['plata'] * 2, METALS['oro'] * 2, METALS['platino'] * 2]
    img = bpy.data.images.get("PaletaMetales") or bpy.data.images.new("PaletaMetales", W, H, alpha=True)
    if tuple(img.size) != (W, H):
        img.scale(W, H)
    px = [0.0] * (W * H * 4)
    for y in range(H):
        row = rows[3 - y // 16]
        for x in range(W):
            r, g, b = row[x // 16]
            i = (y * W + x) * 4
            px[i:i + 4] = [r / 255, g / 255, b / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw = os.path.join(os.path.dirname(bpy.data.filepath), "PaletaMetales.png")
    img.file_format = 'PNG'
    img.save()
    img.filepath = "//PaletaMetales.png"
    return img


def cell(row, i):
    return ((i + 0.5) / 8, 1 - (row + 0.5) / 4)


def prism(bm, tone, solids, n, u, v, outline, h, top_scale, row, light, ridge=None):
    """Prisma bajo sobre el panel: `outline` (a, b) en sentido antihorario visto desde n; tapa reducida a `top_scale`.
    Con `ridge` = (i, j) la tapa se parte en dos aguas por la línea entre los vértices i y j (una cresta)."""
    ca = sum(p[0] for p in outline) / len(outline)
    cb = sum(p[1] for p in outline) / len(outline)
    at = lambda a, b, z: n * (PLANE + z) + u * a + v * b
    base = [bm.verts.new(at(a, b, EMBED)) for a, b in outline]
    top = [bm.verts.new(at(ca + (a - ca) * top_scale, cb + (b - cb) * top_scale, h)) for a, b in outline]
    center = at(ca, cb, h / 2)
    assert h * (1.45 if ridge else 1.0) <= TOP_LIMIT - PLANE, "el mineral se sale de la caja"
    k = len(outline)
    faces = []
    for i in range(k):
        j = (i + 1) % k
        faces.append(bm.faces.new((base[i], base[j], top[j], top[i])))
    if ridge:  # solo para la astilla hexagonal: cresta entre las puntas 0 y 3, como el Hierro
        mid = at(ca, cb, h)
        r0 = bm.verts.new(mid + (top[0].co - mid) * 0.56 + n * h * 0.45)
        r1 = bm.verts.new(mid + (top[3].co - mid) * 0.56 + n * h * 0.45)
        t = top
        for quad in ((t[0], t[1], r0), (t[1], t[2], r1, r0), (t[2], t[3], r1),
                     (t[3], t[4], r1), (t[4], t[5], r0, r1), (t[5], t[0], r0)):
            faces.append(bm.faces.new(quad))
    else:
        faces.append(bm.faces.new(top))
    for f in faces:
        f.normal_update()
        solids.append((f, center))
        if f.normal.dot(n) > 0.85:
            tone[f] = (row, 3 if f.normal.dot(light) > 0.9 else 1)  # tapa: brillo
        else:
            t = f.normal.dot(light)
            tone[f] = (row, 1 if t > 0.35 else 0 if t > -0.2 else 2)


def shard_outline(pa, pb, L, w, rot):
    cr, sr = math.cos(rot), math.sin(rot)
    tr = lambda x, y: (pa + x * cr - y * sr, pb + x * sr + y * cr)
    return [tr(x, y) for x, y in [(L / 2, 0), (L / 4, w / 2), (-L / 4, w / 2), (-L / 2, 0), (-L / 4, -w / 2), (L / 4, -w / 2)]]


def rect_outline(pa, pb, L, w, rot):
    cr, sr = math.cos(rot), math.sin(rot)
    tr = lambda x, y: (pa + x * cr - y * sr, pb + x * sr + y * cr)
    return [tr(x, y) for x, y in [(L / 2, -w / 2), (L / 2, w / 2), (-L / 2, w / 2), (-L / 2, -w / 2)]]


def face_layout(rnd):
    """Una veta de astillas encadenadas que cruza el panel y hasta dos lingotes lejos de ella."""
    lim = HALF - 0.18
    pts = []
    a, b = -lim + 0.15, rnd.uniform(-0.7, 0.7)
    ang = rnd.uniform(-0.35, 0.35)
    vein = []
    for _ in range(4):
        L = rnd.uniform(0.95, 1.05)
        ca, cb = a + math.cos(ang) * L * 0.45, b + math.sin(ang) * L * 0.45
        if abs(ca) > lim - L * 0.3 or abs(cb) > lim - 0.2:
            break
        vein.append((ca, cb, L, rnd.uniform(0.3, 0.36), ang))
        pts.append((ca, cb))
        a, b = a + math.cos(ang) * L * 0.72, b + math.sin(ang) * L * 0.72
        ang += rnd.uniform(-0.55, 0.55)
    ingots = []
    want = 2
    for _ in range(400):
        if len(ingots) == want:
            break
        p = (rnd.uniform(-lim + 0.4, lim - 0.4), rnd.uniform(-lim + 0.4, lim - 0.4))
        far = all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > 0.78 ** 2 for q in pts)
        apart = all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > 1.1 ** 2 for q in ingots)
        if far and apart:
            ingots.append(p)
    return vein, [(pa, pb, rnd.uniform(0.9, 1.0), rnd.uniform(0.46, 0.52), rnd.uniform(0, math.pi)) for pa, pb in ingots]


def build(name, metal, seed, jitter_seed):
    rnd = random.Random(seed)
    jit = random.Random(jitter_seed)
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
            tone[t] = (0, rnd.choice([0, 1, 1, 2]))
        light = (n * 0.6 + u * 0.45 + v * 0.65).normalized()
        vein, ingots = face_layout(rnd)
        turn = jit.uniform(-0.12, 0.12)
        for ca, cb, L, w, ang in vein:
            prism(bm, tone, solids, n, u, v, shard_outline(ca, cb, L, w, ang + turn), 0.12, 0.85, ROW[metal], light,
                  ridge=True)
        for ca, cb, L, w, ang in ingots:
            prism(bm, tone, solids, n, u, v, rect_outline(ca, cb, L, w, ang + turn), 0.24, 0.72, ROW[metal], light)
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


def material(name, img):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    if m.node_tree is None:
        m.use_nodes = True
    nt = m.node_tree
    bsdf = next((nd for nd in nt.nodes if nd.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        nt.nodes.clear()
        bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        out.location = (300, 0)
        nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tex = next((nd for nd in nt.nodes if nd.type == 'TEX_IMAGE'), None) or nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = 0.45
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
    img = palette()
    col = bpy.data.collections.get("Bloques")
    if not col:
        col = bpy.data.collections.new("Bloques")
        bpy.data.collections["MinaIncremental"].children.link(col)
    specs = [("Block_Silver", 'plata', 93, 1, 86),
             ("Block_Gold", 'oro', 93, 2, 92),
             ("Block_Platinum", 'platino', 93, 3, 98)]
    out = {}
    for name, metal, seed, jseed, x in specs:
        me, flipped = build(name, metal, seed, jseed)
        me.materials.clear()
        me.materials.append(material(name + "_Mat", img))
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
