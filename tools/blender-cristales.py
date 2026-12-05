"""Genera los bloques del Pozo 2 (Caverna Cristalina) en modelos.blend: Block_Quartz, Block_Amethyst y Block_Emerald.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-cristales.py", encoding="utf-8").read())

Mismo molde que los bloques del Pozo 1 (tools/blender-bloques.py): cubo de 4x4x4 con chaflán, panel hundido y
facetado en cada cara, origen en el centro y nada fuera de la caja (en Roblox Size = 4,4,4 encaja exacto).
Diferencias: roca de pizarra más oscura y fría, y el panel más hundido (una geoda) para que los racimos de
cristales hexagonales tengan altura sin salirse de la caja.
Una sola malla y un solo material por bloque (el juego clona cada bloque como una MeshPart); los colores salen de
PaletaCristales.png (128x64: 4 filas de 8 celdas de 16x16): fila 0 roca, filas 1-3 cuarzo, amatista, esmeralda.
Con EXPORT = True también escribe assets/models/<nombre>.fbx.
"""
import bpy, bmesh, random, math, os
from mathutils import Vector

EXPORT = True

S = 2.0  # medio lado
BEVEL, INSET, RECESS = 0.16, 0.30, 0.45  # como el Pozo 1, pero con el panel más hondo
HALF = S - BEVEL - INSET
TOP_LIMIT = S - 0.03  # ningún cristal pasa de aquí (la cara del cubo está en S)
EMBED = S - RECESS - 0.25  # la base de los cristales queda metida en la roca

ROCK = [(62, 68, 86), (48, 53, 70), (36, 40, 54), (26, 29, 40)]  # pizarra fría: clara, media, oscura, borde
ORES = {  # base, brillo, sombra, punta
    'cuarzo': [(244, 184, 200), (252, 228, 236), (201, 138, 158), (255, 244, 248)],
    'amatista': [(155, 81, 224), (187, 107, 217), (106, 47, 166), (217, 166, 240)],
    'esmeralda': [(39, 174, 96), (46, 204, 113), (27, 122, 67), (143, 240, 181)],
}
ORE_ROW = {'cuarzo': 1, 'amatista': 2, 'esmeralda': 3}

AXES = [(Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
        (Vector((-1, 0, 0)), Vector((0, -1, 0)), Vector((0, 0, 1))),
        (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))),
        (Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((1, 0, 0))),
        (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0))),
        (Vector((0, 0, -1)), Vector((-1, 0, 0)), Vector((0, 1, 0)))]  # (normal, u, v) con u x v = normal


def palette():
    W, H = 128, 64
    rows = [ROCK + ROCK, ORES['cuarzo'] * 2, ORES['amatista'] * 2, ORES['esmeralda'] * 2]
    img = bpy.data.images.get("PaletaCristales") or bpy.data.images.new("PaletaCristales", W, H, alpha=True)
    if tuple(img.size) != (W, H):
        img.scale(W, H)
    px = [0.0] * (W * H * 4)
    for y in range(H):
        row = rows[3 - y // 16]  # y crece hacia arriba: la fila 0 es la de arriba
        for x in range(W):
            r, g, b = row[x // 16]
            i = (y * W + x) * 4
            px[i:i + 4] = [r / 255, g / 255, b / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw = os.path.join(os.path.dirname(bpy.data.filepath), "PaletaCristales.png")
    img.file_format = 'PNG'
    img.save()
    img.filepath = "//PaletaCristales.png"
    return img


def cell(row, i):
    return ((i + 0.5) / 8, 1 - (row + 0.5) / 4)


def crystal(bm, tone, crystals, n, u, v, pa, pb, r, tilt, phi, row, light):
    """Prisma hexagonal con punta, inclinado `tilt` hacia el ángulo `phi`; lo más largo que quepa en la caja."""
    side = (u * math.cos(phi) + v * math.sin(phi))
    d = (n + side * math.tan(tilt)).normalized()
    dn = d.dot(n)
    base_c = n * EMBED + u * pa + v * pb
    tip_len = r * 1.3
    lim = TOP_LIMIT - EMBED
    L = min(lim / dn, (lim - r * math.sin(tilt)) / dn + tip_len)
    body = L - tip_len
    e1 = side.cross(d).normalized() if side.cross(d).length > 1e-6 else u
    e2 = d.cross(e1)
    rot = phi * 0.5
    ring = lambda h, rr: [base_c + d * h + (e1 * math.cos(rot + k * math.tau / 6) + e2 * math.sin(rot + k * math.tau / 6)) * rr
                          for k in range(6)]
    base = [bm.verts.new(p) for p in ring(0, r * 0.85)]
    top = [bm.verts.new(p) for p in ring(body, r)]
    tip = bm.verts.new(base_c + d * L)
    axis = (base_c, d)
    for k in range(6):
        j = (k + 1) % 6
        f = bm.faces.new((base[k], base[j], top[j], top[k]))
        crystals.append((f, axis))
        f.normal_update()
        t = f.normal.dot(light)
        tone[f] = (row, 1 if t > 0.35 else 0 if t > -0.25 else 2)
        g = bm.faces.new((top[k], top[j], tip))
        g.normal_update()
        crystals.append((g, axis))
        tone[g] = (row, 3 if g.normal.dot(light) > 0.1 else 1)


def add_crystals(bm, tone, crystals, n, u, v, row, layout, jitter):
    light = (n * 0.6 + u * 0.45 + v * 0.65).normalized()
    for pa, pb, r, tilt, phi in layout:
        crystal(bm, tone, crystals, n, u, v, pa, pb, r, tilt, phi + jitter, row, light)


def face_layout(rnd):
    """Un racimo de cinco (uno grande casi derecho y cuatro abiertos hacia afuera, como una flor) y dos sueltos."""
    ca, cb = rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3)
    out = [(ca, cb, rnd.uniform(0.3, 0.34), rnd.uniform(0.05, 0.15), rnd.uniform(0, math.tau))]
    a0 = rnd.uniform(0, math.tau)
    for k in range(4):
        ang = a0 + k * math.tau / 4 + rnd.uniform(-0.4, 0.4)
        off = rnd.uniform(0.42, 0.52)
        out.append((ca + off * math.cos(ang), cb + off * math.sin(ang),
                    rnd.uniform(0.19, 0.25), rnd.uniform(0.55, 0.8), ang))
    placed = 0
    for _ in range(300):
        if placed == 2:
            break
        la, lb = rnd.uniform(-1.05, 1.05), rnd.uniform(-1.05, 1.05)
        far = (la - ca) ** 2 + (lb - cb) ** 2 > 1.05 ** 2
        apart = all((la - q[0]) ** 2 + (lb - q[1]) ** 2 > 0.5 ** 2 for q in out[5:])
        if far and apart:
            out.append((la, lb, rnd.uniform(0.15, 0.19), rnd.uniform(0.25, 0.5), rnd.uniform(0, math.tau)))
            placed += 1
    return out


def build(name, ore, seed, jitter_seed):
    rnd = random.Random(seed)  # la misma disposición en los tres bloques
    jit = random.Random(jitter_seed)  # y un giro sutil distinto en cada uno
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2 * S)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL, segments=1, profile=0.5,
                    affect='EDGES', clamp_overlap=True)
    tone = {f: (0, 3) for f in bm.faces}  # chaflanes: color de borde
    crystals = []
    mains = []
    for n, u, v in AXES:
        for f in bm.faces:
            if f.normal.dot(n) > 0.999 and f.calc_center_median().dot(n) > S - 1e-4:
                mains.append((f, n, u, v))
                break
    for f, n, u, v in mains:
        res = bmesh.ops.inset_individual(bm, faces=[f], thickness=INSET, depth=-RECESS, use_even_offset=True)
        for w in res['faces']:
            tone[w] = (0, 2)  # paredes de la geoda
        sub = bmesh.ops.subdivide_edges(bm, edges=list(f.edges), cuts=2, use_grid_fill=True)
        plane = S - RECESS
        panel = [g for g in sub['geom'] if isinstance(g, bmesh.types.BMFace)
                 and g.normal.dot(n) > 0.99 and abs(g.calc_center_median().dot(n) - plane) < 1e-3]
        for vv in {x for pf in panel for x in pf.verts}:  # facetas bajas: el fondo de la geoda
            a, b = vv.co.dot(u), vv.co.dot(v)
            ea, eb = abs(abs(a) - HALF) < 1e-3, abs(abs(b) - HALF) < 1e-3
            if ea and eb:
                continue
            elif ea:
                vv.co += v * rnd.uniform(-0.2, 0.2) + n * rnd.uniform(0.0, 0.06)
            elif eb:
                vv.co += u * rnd.uniform(-0.2, 0.2) + n * rnd.uniform(0.0, 0.06)
            else:
                vv.co += u * rnd.uniform(-0.22, 0.22) + v * rnd.uniform(-0.22, 0.22) + n * rnd.uniform(0.0, 0.08)
        tri = bmesh.ops.triangulate(bm, faces=panel, quad_method='BEAUTY')
        for t in tri['faces']:
            tone[t] = (0, rnd.choice([0, 1, 1, 2]))
        add_crystals(bm, tone, crystals, n, u, v, ORE_ROW[ore], face_layout(rnd), jit.uniform(-0.35, 0.35))
    bm.normal_update()
    # Cada cara de cristal tiene que mirar hacia afuera de su eje.
    flipped = 0
    for f, (c0, d) in crystals:
        cen = f.calc_center_median()
        radial = (cen - c0) - d * (cen - c0).dot(d)
        if radial.length > 1e-4 and f.normal.dot(radial) < 0:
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
        m.use_nodes = True  # Blender < 5
    nt = m.node_tree
    bsdf = next((nd for nd in nt.nodes if nd.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:  # Blender 5 crea materiales sin nodos
        nt.nodes.clear()
        bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        out.location = (300, 0)
        nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tex = next((nd for nd in nt.nodes if nd.type == 'TEX_IMAGE'), None) or nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = 0.6
    return m


def export(ob):
    path = os.path.join(os.path.dirname(bpy.data.filepath), ob.name + ".fbx")
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    saved = ob.location.copy()
    ob.location = (0, 0, 0)  # el FBX sale centrado en el origen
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
    specs = [("Block_Quartz", 'cuarzo', 71, 1, 68),
             ("Block_Amethyst", 'amatista', 71, 2, 74),
             ("Block_Emerald", 'esmeralda', 71, 3, 80)]
    out = {}
    for name, ore, seed, jseed, x in specs:
        me, flipped = build(name, ore, seed, jseed)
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
