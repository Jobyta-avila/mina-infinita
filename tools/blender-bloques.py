"""Genera los bloques de la mina en modelos.blend: Block_Stone, Block_Copper y Block_Iron.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-bloques.py", encoding="utf-8").read())

Cada bloque es un cubo de 4x4x4 (1 unidad = 1 stud, como el resto de modelos) con el origen en el centro.
Nada sale de esa caja, así en Roblox Size = 4,4,4 encaja exacto en la cuadrícula.
Los colores salen de PaletaBloques.png (128x32, celdas de 16x16): cada cara tiene su UV en el centro de una celda.
"""
import bpy, bmesh, random, math, os
from mathutils import Vector

S = 2.0  # medio lado
BEVEL, INSET, RECESS = 0.16, 0.30, 0.28  # chaflán de las aristas, marco del panel, hundido del panel
HALF = S - BEVEL - INSET

# Fila de arriba (v = 0.75): piedras. Fila de abajo (v = 0.25): minerales.
TOP = [(128, 128, 136), (106, 106, 114), (86, 86, 94), (68, 68, 76),  # piedra gris: clara, media, oscura, borde
       (82, 86, 100), (64, 68, 82), (50, 53, 66), (38, 40, 50)]       # piedra oscura fría (bloques con mineral)
BOT = [(200, 109, 59), (236, 152, 94), (146, 72, 36),                 # cobre: base #C86D3B, brillo, sombra
       (154, 165, 177), (208, 217, 228), (100, 110, 124),             # hierro: base #9AA5B1, brillo, sombra
       (200, 109, 59), (154, 165, 177)]                               # libres

AXES = [(Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
        (Vector((-1, 0, 0)), Vector((0, -1, 0)), Vector((0, 0, 1))),
        (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))),
        (Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((1, 0, 0))),
        (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0))),
        (Vector((0, 0, -1)), Vector((-1, 0, 0)), Vector((0, 1, 0)))]  # (normal, u, v) con u x v = normal


def palette():
    W, H = 128, 32
    img = bpy.data.images.get("PaletaBloques") or bpy.data.images.new("PaletaBloques", W, H, alpha=True)
    if tuple(img.size) != (W, H):
        img.scale(W, H)
    px = [0.0] * (W * H * 4)
    for y in range(H):
        row = BOT if y < H // 2 else TOP
        for x in range(W):
            r, g, b = row[x // 16]
            i = (y * W + x) * 4
            px[i:i + 4] = [r / 255, g / 255, b / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw = os.path.join(os.path.dirname(bpy.data.filepath), "PaletaBloques.png")
    img.file_format = 'PNG'
    img.save()
    img.filepath = "//PaletaBloques.png"
    return img


def cell(row, i):
    return ((i + 0.5) / 8, 0.75 if row == 'top' else 0.25)


def ring(c, n, u, v, pts, h):
    return [c + u * a + v * b + n * h for a, b in pts]


def clampc(x, lim):
    return max(-lim, min(lim, x))


def nugget(bm, tone, c, n, u, v, pa, pb, r, rnd, rim=True):
    """Pepita de cobre: prisma bajo con bisel claro y tapa. Sin rim = pepita chica (menos triángulos)."""
    k = 6 if rim else 5
    rot = rnd.uniform(0, math.tau)
    shape = []
    for i in range(k):
        ang = rot + i * math.tau / k
        rr = r * rnd.uniform(0.78, 1.0)
        shape.append((pa + rr * math.cos(ang), pb + rr * math.sin(ang)))
    sc = lambda f: [(pa + (x - pa) * f, pb + (y - pb) * f) for x, y in shape]
    base = [bm.verts.new(p) for p in ring(c, n, u, v, shape, -0.36)]
    if rim:
        top = [bm.verts.new(p) for p in ring(c, n, u, v, sc(0.82), -0.08)]
        cap = [bm.verts.new(p) for p in ring(c, n, u, v, sc(0.5), -0.01)]
    else:
        top = [bm.verts.new(p) for p in ring(c, n, u, v, sc(0.75), -0.04)]
        cap = top
    for i in range(k):
        j = (i + 1) % k
        tone[bm.faces.new((base[i], base[j], top[j], top[i]))] = ('bot', 2)  # costados: sombra
        if rim:
            tone[bm.faces.new((top[i], top[j], cap[j], cap[i]))] = ('bot', 1)  # bisel: brillo
    tone[bm.faces.new(cap)] = ('bot', 0 if rim else 1)


def shard(bm, tone, c, n, u, v, pa, pb, L, w, rot, rnd):
    """Astilla de hierro: hexágono alargado con una cresta; un lado claro y otro base, como metal."""
    cr, sr = math.cos(rot), math.sin(rot)
    tr = lambda x, y: (pa + x * cr - y * sr, pb + x * sr + y * cr)
    shape = [(L / 2, 0), (L / 4, w / 2), (-L / 4, w / 2 * rnd.uniform(0.8, 1.0)),
             (-L / 2, 0), (-L / 4, -w / 2), (L / 4, -w / 2 * rnd.uniform(0.8, 1.0))]
    base = [bm.verts.new(p) for p in ring(c, n, u, v, [tr(x, y) for x, y in shape], -0.36)]
    top = [bm.verts.new(p) for p in ring(c, n, u, v, [tr(x * 0.9, y * 0.9) for x, y in shape], -0.10)]
    r0, r1 = [bm.verts.new(p) for p in ring(c, n, u, v, [tr(L * 0.28, 0), tr(-L * 0.28, 0)], -0.01)]
    for i in range(6):
        j = (i + 1) % 6
        tone[bm.faces.new((base[i], base[j], top[j], top[i]))] = ('bot', 5)
    p = top
    for f, t in [((p[0], p[1], r0), 4), ((p[1], p[2], r1, r0), 4), ((p[2], p[3], r1), 3),
                 ((p[3], p[4], r1), 3), ((p[4], p[5], r0, r1), 3), ((p[5], p[0], r0), 4)]:
        tone[bm.faces.new(f)] = ('bot', t)


def add_ore(bm, tone, n, u, v, kind, rnd):
    c = n * S
    if kind == 'cobre':
        placed = []
        for _ in range(300):
            if len(placed) >= 3:
                break
            p = (rnd.uniform(-0.82, 0.82), rnd.uniform(-0.82, 0.82))
            if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > 1.1 ** 2 for q in placed):
                placed.append(p)
        for pa, pb in placed:
            r = rnd.uniform(0.44, 0.56)
            nugget(bm, tone, c, n, u, v, pa, pb, r, rnd)
            for _ in range(rnd.randint(1, 2)):  # pepitas chicas pegadas: forman la veta
                ang = rnd.uniform(0, math.tau)
                d = r + 0.12
                rs = rnd.uniform(0.18, 0.27)
                sa = clampc(pa + d * math.cos(ang), HALF - rs - 0.05)
                sb = clampc(pb + d * math.sin(ang), HALF - rs - 0.05)
                nugget(bm, tone, c, n, u, v, sa, sb, rs, rnd, rim=False)
    else:
        count = rnd.randint(2, 3)
        placed = []
        for _ in range(300):
            if len(placed) >= count:
                break
            L = rnd.uniform(1.2, 1.6)
            w = rnd.uniform(0.38, 0.5)
            rot = rnd.uniform(0, math.pi)
            ext = L / 2 * max(abs(math.cos(rot)), abs(math.sin(rot))) + w / 2
            lim = HALF - ext - 0.05
            if lim <= 0:
                continue
            p = (rnd.uniform(-lim, lim), rnd.uniform(-lim, lim))
            if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > 1.0 ** 2 for q in [x[:2] for x in placed]):
                placed.append((p[0], p[1], L, w, rot))
        for pa, pb, L, w, rot in placed:
            shard(bm, tone, c, n, u, v, pa, pb, L, w, rot, rnd)
            if rnd.random() < 0.6:  # astilla chica al lado
                L2, w2 = L * 0.5, w * 0.7
                rot2 = rot + rnd.uniform(-0.6, 0.6)
                off = rnd.choice([-1, 1]) * (w / 2 + w2 / 2 + 0.08)
                sa = clampc(pa - math.sin(rot) * off, HALF - L2 / 2 - 0.1)
                sb = clampc(pb + math.cos(rot) * off, HALF - L2 / 2 - 0.1)
                shard(bm, tone, c, n, u, v, sa, sb, L2, w2, rot2, rnd)


def build(name, stone, ore, seed):
    """stone = índices (clara, media, oscura, borde) de la fila de piedras; ore = None, 'cobre' o 'hierro'."""
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2 * S)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL, segments=1, profile=0.5,
                    affect='EDGES', clamp_overlap=True)
    tone = {f: ('top', stone[3]) for f in bm.faces}  # chaflanes: color de borde
    mains = []
    for n, u, v in AXES:
        for f in bm.faces:
            if f.normal.dot(n) > 0.999 and f.calc_center_median().dot(n) > S - 1e-4:
                mains.append((f, n, u, v))
                break
    for f, n, u, v in mains:
        res = bmesh.ops.inset_individual(bm, faces=[f], thickness=INSET, depth=-RECESS, use_even_offset=True)
        for w in res['faces']:
            tone[w] = ('top', stone[2])  # paredes del panel hundido
        sub = bmesh.ops.subdivide_edges(bm, edges=list(f.edges), cuts=2, use_grid_fill=True)
        plane = S - RECESS
        panel = [g for g in sub['geom'] if isinstance(g, bmesh.types.BMFace)
                 and g.normal.dot(n) > 0.99 and abs(g.calc_center_median().dot(n) - plane) < 1e-3]
        for vv in {x for pf in panel for x in pf.verts}:  # facetas: se mueven hacia afuera, nunca pasan la cara
            a, b = vv.co.dot(u), vv.co.dot(v)
            ea, eb = abs(abs(a) - HALF) < 1e-3, abs(abs(b) - HALF) < 1e-3
            if ea and eb:
                vv.co += n * rnd.uniform(0.0, 0.05)
            elif ea:
                vv.co += v * rnd.uniform(-0.22, 0.22) + n * rnd.uniform(0.0, 0.10)
            elif eb:
                vv.co += u * rnd.uniform(-0.22, 0.22) + n * rnd.uniform(0.0, 0.10)
            else:
                vv.co += u * rnd.uniform(-0.25, 0.25) + v * rnd.uniform(-0.25, 0.25) + n * rnd.uniform(0.05, 0.17)
        tri = bmesh.ops.triangulate(bm, faces=panel, quad_method='BEAUTY')
        for t in tri['faces']:
            tone[t] = ('top', rnd.choice([stone[0], stone[1], stone[1], stone[2]]))
        if ore:
            add_ore(bm, tone, n, u, v, ore, rnd)
    bm.normal_update()
    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        c = cell(*tone.get(f, ('top', stone[1])))
        for l in f.loops:
            l[uvl].uv = c
    me = bpy.data.meshes.get(name) or bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.update()
    return me


def material(name, img):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(nd for nd in nt.nodes if nd.type == 'BSDF_PRINCIPLED')
    tex = next((nd for nd in nt.nodes if nd.type == 'TEX_IMAGE'), None) or nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    tex.interpolation = 'Closest'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = 0.9
    return m


def main():
    img = palette()
    col = bpy.data.collections.get("Bloques")
    if not col:
        col = bpy.data.collections.new("Bloques")
        bpy.data.collections["MinaIncremental"].children.link(col)
    specs = [("Block_Stone", (0, 1, 2, 3), None, 11, 50),
             ("Block_Copper", (4, 5, 6, 7), 'cobre', 23, 56),
             ("Block_Iron", (4, 5, 6, 7), 'hierro', 37, 62)]
    out = {}
    for name, stone, ore, seed, x in specs:
        me = build(name, stone, ore, seed)
        me.materials.clear()
        me.materials.append(material(name + "_Mat", img))
        ob = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
        ob.data = me
        if ob.name not in col.objects:
            col.objects.link(ob)
        ob.location = (x, -2, S)
        ob.rotation_euler = (0, 0, 0)
        ob.scale = (1, 1, 1)
        out[name] = {"tris": sum(len(p.vertices) - 2 for p in me.polygons),
                     "dims": [round(d, 3) for d in ob.dimensions]}
    return out


RESULT = main()
