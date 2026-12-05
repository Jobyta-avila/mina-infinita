"""Genera los bloques del Pozo 4 (Núcleo Volcánico) en modelos.blend: Block_Basalt, Block_Obsidian y Block_Magma,
más PaletaVolcan.png (colores) y MascaraVolcan.png (máscara de emisión para la SurfaceAppearance de Roblox).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-volcan.py", encoding="utf-8").read())

Mismo molde que los bloques de los Pozos 1-3: cubo de 4x4x4 con chaflán y marco, panel hundido en cada cara, origen en el
centro y nada fuera de la caja. Nada de tiras pegadas encima: todo el relieve es volumen que sale del fondo del panel.
  Basalto: el panel se parte en placas poligonales gruesas (cortes rectos al azar) separadas por grietas profundas; el
    fondo de las grietas es lava y la base de cada placa brilla un poco, como si la lava la calentara desde abajo.
  Obsidiana: fondo casi negro y facetado del que salen grupos de esquirlas anchas y afiladas (tejado con cresta).
  Magma: trozos de corteza en los bordes y esquinas (sectores alrededor del centro, dos quitados para abrir el panel) y
    un núcleo de magma abultado en el centro; el fondo entre ellos también es magma.
Paleta 128x64 (4 filas de 8 casillas de 16x16): fila 0 marco; filas 1-3 basalto, obsidiana, magma. En cada fila de
mineral las casillas 0-3 son roca (de clara a muy oscura) y las 4-7 el brillo o el vidrio (de tenue a intenso).
MascaraVolcan.png tiene la misma rejilla: brillo del basalto y del magma en gris 0.35, 0.6, 0.85 y 1.0; la obsidiana
no brilla (vidrio). RugosidadVolcan.png (RoughnessMap, misma rejilla): roca mate y esquirlas de obsidiana casi lisas,
para que destellen con la lámpara (en una sola MeshPart, Material y Reflectance afectarían al bloque entero). Una sola malla y un material por bloque: en Roblox es una sola MeshPart y el brillo sale de la
máscara de emisión de la SurfaceAppearance. Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, bmesh, random, math, os
from mathutils import Vector

EXPORT = True

S = 2.0  # medio lado
BEVEL, INSET, RECESS = 0.16, 0.30, 0.30
HALF = S - BEVEL - INSET
PLANE = S - RECESS  # altura del fondo del panel
MAX_H = (S - 0.03) - PLANE  # alto máximo sobre el fondo del panel
EMBED = -0.06  # la base de lo que sale del panel queda metida en la roca

hexc = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
FRAME = [(50, 52, 57), (40, 42, 46), (31, 33, 37), (23, 24, 27)]
ROWS = {
    'basalto': [(62, 65, 71), (46, 48, 54), hexc('#232529'), (24, 25, 28),
                (150, 45, 15), (200, 70, 25), hexc('#E85D24'), (250, 135, 60)],
    'obsidiana': [(42, 40, 52), (31, 30, 40), hexc('#16151D'), (13, 12, 17),
                  (40, 20, 58), hexc('#3B1E54'), hexc('#4A256B'), (124, 92, 168)],
    'magma': [(50, 48, 50), (35, 34, 37), hexc('#18181B'), (14, 14, 16),
              (200, 45, 0), hexc('#FF5500'), (255, 125, 15), hexc('#FF9E1B')],
}
ROW = {'basalto': 1, 'obsidiana': 2, 'magma': 3}
GLOW_MASK = [0, 0, 0, 0, 0.35, 0.6, 0.85, 1.0]

AXES = [(Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
        (Vector((-1, 0, 0)), Vector((0, -1, 0)), Vector((0, 0, 1))),
        (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))),
        (Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((1, 0, 0))),
        (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0))),
        (Vector((0, 0, -1)), Vector((-1, 0, 0)), Vector((0, 1, 0)))]  # (normal, u, v) con u x v = normal


# ---------- imágenes ----------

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
    pal = write_png("PaletaVolcan", [to01(FRAME + FRAME)] + [to01(ROWS[m]) for m in ('basalto', 'obsidiana', 'magma')])
    black = [(0, 0, 0)] * 8
    glow = [(v, v, v) for v in GLOW_MASK]
    mask = write_png("MascaraVolcan", [black, glow, black, glow])
    # RoughnessMap de la SurfaceAppearance: roca mate; las esquirlas de obsidiana casi lisas (destellan con la
    # lámpara); el brillo de lava algo menos mate.
    g = lambda vals: [(x, x, x) for x in vals]
    write_png("RugosidadVolcan", [g([0.85] * 8), g([0.85] * 4 + [0.6] * 4),
                                  g([0.7] * 4 + [0.12, 0.1, 0.08, 0.05]), g([0.85] * 4 + [0.5] * 4)])
    return pal, mask


def cell(row, i):
    return ((i + 0.5) / 8, 1 - (row + 0.5) / 4)


# ---------- polígonos 2D (a, b) sobre el panel ----------

def area(P):
    return 0.5 * sum(P[i][0] * P[(i + 1) % len(P)][1] - P[(i + 1) % len(P)][0] * P[i][1] for i in range(len(P)))


def centroid(P):
    A = area(P)
    cx = cy = 0.0
    for i in range(len(P)):
        (x0, y0), (x1, y1) = P[i], P[(i + 1) % len(P)]
        c = x0 * y1 - x1 * y0
        cx += (x0 + x1) * c
        cy += (y0 + y1) * c
    return (cx / (6 * A), cy / (6 * A))


def split(P, p, d):
    """Corta el polígono convexo P con la recta por p de dirección d; devuelve (izquierda, derecha)."""
    side = lambda q: d[0] * (q[1] - p[1]) - d[1] * (q[0] - p[0])
    L, R = [], []
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]
        sa, sb = side(a), side(b)
        (L if sa >= 0 else R).append(a)
        if (sa >= 0) != (sb >= 0):
            t = sa / (sa - sb)
            x = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            L.append(x)
            R.append(x)
    return L, R


def partition(rnd, H, n, min_area):
    pieces = [[(-H, -H), (H, -H), (H, H), (-H, H)]]
    for _ in range(600):
        if len(pieces) >= n:
            break
        pieces.sort(key=area)
        big = pieces[-1]
        c = centroid(big)
        p = (c[0] + rnd.uniform(-0.25, 0.25), c[1] + rnd.uniform(-0.25, 0.25))
        ang = rnd.uniform(0, math.pi)
        L, R = split(big, p, (math.cos(ang), math.sin(ang)))
        if len(L) >= 3 and len(R) >= 3 and area(L) > min_area and area(R) > min_area:
            pieces[-1:] = [L, R]
    return pieces


def inset(P, g):
    """Encoge el polígono convexo P (antihorario) una distancia g hacia adentro; None si desaparece."""
    k = len(P)
    lines = []
    for i in range(k):
        a, b = Vector(P[i]), Vector(P[(i + 1) % k])
        e = (b - a).normalized()
        nin = Vector((-e.y, e.x))
        lines.append((a + nin * g, e))
    out = []
    for i in range(k):
        (p1, d1), (p2, d2) = lines[i - 1], lines[i]
        den = d1.x * d2.y - d1.y * d2.x
        if abs(den) < 1e-6:
            out.append((p2.x, p2.y))
            continue
        t = ((p2.x - p1.x) * d2.y - (p2.y - p1.y) * d2.x) / den
        q = p1 + d1 * t
        out.append((q.x, q.y))
    for i in range(k):  # si un lado se dio vuelta, el polígono se cruzó: no sirve
        a0, a1 = Vector(P[i]), Vector(P[(i + 1) % k])
        b0, b1 = Vector(out[i]), Vector(out[(i + 1) % k])
        if (b1 - b0).dot(a1 - a0) <= 0:
            return None
    A = area(out)
    perim = sum((Vector(out[i]) - Vector(out[(i + 1) % k])).length for i in range(k))
    if A < 0.12 or A / perim < 0.12:  # muy chica o muy angosta (astilla)
        return None
    return out if all(abs(x) <= HALF and abs(y) <= HALF for x, y in out) else None


def shrink(P, s):
    c = centroid(P)
    return [(c[0] + (x - c[0]) * s, c[1] + (y - c[1]) * s) for x, y in P]


# ---------- volúmenes ----------

class Builder:
    def __init__(self, bm, row):
        self.bm, self.row = bm, row
        self.tone, self.solids = {}, []

    def frame(self, n, u, v):
        self.n, self.u, self.v = n, u, v
        self.light = (n * 0.6 + u * 0.45 + v * 0.65).normalized()

    def at(self, a, b, z):
        return self.n * (PLANE + z) + self.u * a + self.v * b

    def face(self, verts, tone, center):
        f = self.bm.faces.new(verts)
        f.normal_update()
        self.tone[f] = tone
        self.solids.append((f, center))
        return f

    def lit(self, f, cells):
        """cells = (iluminada, media, sombra, muy oscura) según la luz de la cara."""
        t = f.normal.dot(self.light)
        self.tone[f] = (self.row, cells[0] if t > 0.75 else cells[1] if t > 0.3 else cells[2] if t > -0.2 else cells[3])

    def slab(self, P, heights, apex, band_h, band_cell, rock_cells, top_cells, top_scale=0.9):
        """Placa gruesa: costados en dos franjas (abajo brillo, arriba roca) y tapa facetada en abanico."""
        assert max(heights + [apex]) <= MAX_H, "se sale de la caja"
        k = len(P)
        c = centroid(P)
        center = self.at(c[0], c[1], min(heights) / 2)
        bv = self.bm.verts
        base = [bv.new(self.at(a, b, EMBED)) for a, b in P]
        band = [bv.new(self.at(a, b, band_h)) for a, b in P] if band_h else None
        top = [bv.new(self.at(c[0] + (a - c[0]) * top_scale, c[1] + (b - c[1]) * top_scale, h))
               for (a, b), h in zip(P, heights)]
        tip = bv.new(self.at(c[0], c[1], apex))
        for i in range(k):
            j = (i + 1) % k
            if band:
                self.face((base[i], base[j], band[j], band[i]), (self.row, band_cell), center)
                f = self.face((band[i], band[j], top[j], top[i]), None, center)
            else:
                f = self.face((base[i], base[j], top[j], top[i]), None, center)
            self.lit(f, rock_cells)
        for i in range(k):
            f = self.face((tip, top[i], top[(i + 1) % k]), None, center)
            self.lit(f, top_cells)

    def shard(self, ca, cb, L, w, rot, h0, h1, off, cells):
        """Esquirla de vidrio: base hexagonal alargada y tapa en tejado con cresta afilada (alturas h0 y h1)."""
        assert max(h0, h1) <= MAX_H, "se sale de la caja"
        cr, sr = math.cos(rot), math.sin(rot)
        tr = lambda x, y: (ca + x * cr - y * sr, cb + x * sr + y * cr)
        pts = [tr(x, y) for x, y in [(L / 2, 0), (L / 4, w / 2), (-L / 4, w / 2), (-L / 2, 0), (-L / 4, -w / 2), (L / 4, -w / 2)]]
        if any(abs(a) > HALF - 0.04 or abs(b) > HALF - 0.04 for a, b in pts):
            return False
        bv = self.bm.verts
        b = [bv.new(self.at(a, bb, EMBED)) for a, bb in pts]
        r0 = bv.new(self.at(*tr(L * 0.3, w * off), h0))
        r1 = bv.new(self.at(*tr(-L * 0.3, w * off), h1))
        center = self.at(ca, cb, min(h0, h1) / 3)
        for verts in ((b[0], b[1], r0), (b[1], b[2], r1, r0), (b[2], b[3], r1),
                      (b[3], b[4], r1), (b[4], b[5], r0, r1), (b[5], b[0], r0)):
            f = self.face(verts, None, center)
            self.lit(f, cells)
        return True


# ---------- caras de cada mineral ----------

def panel_floor(bm, f, n, b, cell_i, rnd=None, jitter=False):
    """El fondo del panel: liso (brillo) o subdividido y facetado (roca de obsidiana)."""
    if not jitter:
        b.tone[f] = (b.row, cell_i)
        return
    sub = bmesh.ops.subdivide_edges(bm, edges=list(f.edges), cuts=3, use_grid_fill=True)
    panel = [g for g in sub['geom'] if isinstance(g, bmesh.types.BMFace)
             and g.normal.dot(n) > 0.99 and abs(g.calc_center_median().dot(n) - PLANE) < 1e-3]
    for vv in {x for pf in panel for x in pf.verts}:
        a, c = vv.co.dot(b.u), vv.co.dot(b.v)
        ea, ec = abs(abs(a) - HALF) < 1e-3, abs(abs(c) - HALF) < 1e-3
        if ea and ec:
            continue
        elif ea:
            vv.co += b.v * rnd.uniform(-0.12, 0.12) + n * rnd.uniform(0.0, 0.05)
        elif ec:
            vv.co += b.u * rnd.uniform(-0.12, 0.12) + n * rnd.uniform(0.0, 0.05)
        else:
            vv.co += b.u * rnd.uniform(-0.15, 0.15) + b.v * rnd.uniform(-0.15, 0.15) + n * rnd.uniform(0.0, 0.08)
    tri = bmesh.ops.triangulate(bm, faces=panel, quad_method='BEAUTY')
    for t in tri['faces']:
        t.normal_update()
        b.lit(t, (0, 1, 2, 3))


def face_basalt(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 6)
    for P in partition(rnd, HALF, 6, 0.9):
        Q = inset(P, 0.085)
        if not Q:
            continue
        hs = [rnd.uniform(0.16, 0.22) for _ in Q]
        b.slab(Q, hs, rnd.uniform(0.22, 0.25), 0.06, 4, (1, 2, 3, 3), (0, 1, 2, 2), top_scale=0.88)


def face_obsidian(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 2, rnd, jitter=True)
    placed, tries = 0, 0
    clusters = [(-0.6, -0.55), (0.65, -0.35), (-0.1, 0.65)]
    clusters = [(a + rnd.uniform(-0.2, 0.2), c + rnd.uniform(-0.2, 0.2)) for a, c in clusters]
    rnd.shuffle(clusters)
    while placed < 9 and tries < 400:
        tries += 1
        ca0, cb0 = clusters[placed % 3]
        ok = b.shard(ca0 + rnd.uniform(-0.4, 0.4), cb0 + rnd.uniform(-0.4, 0.4),
                     rnd.uniform(1.0, 1.6), rnd.uniform(0.5, 0.75), rnd.uniform(0, math.pi),
                     rnd.uniform(0.22, 0.26), rnd.uniform(0.12, 0.2), rnd.uniform(-0.2, 0.2), (7, 6, 5, 4))
        placed += ok


def face_magma(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 5)
    M = 7
    rot = rnd.uniform(0, 2 * math.pi)
    angs = [rot + 2 * math.pi * k / M + rnd.uniform(-0.18, 0.18) for k in range(M)]
    radii = [rnd.uniform(0.72, 0.98) for _ in range(M)]
    inner = [(math.cos(t) * r, math.sin(t) * r) for t, r in zip(angs, radii)]
    edge = lambda t: (HALF * math.cos(t) / max(abs(math.cos(t)), abs(math.sin(t))),
                      HALF * math.sin(t) / max(abs(math.cos(t)), abs(math.sin(t))))
    corners = [(math.pi / 4 + k * math.pi / 2, (HALF * (1 if k in (0, 3) else -1), HALF * (1 if k in (0, 1) else -1)))
               for k in range(4)]
    skip = set(rnd.sample(range(M), 2))
    if (min(skip) + 1) % M == max(skip) or (max(skip) + 1) % M == min(skip):  # que no queden juntas
        skip = {min(skip), (min(skip) + 3) % M}
    for k in range(M):
        if k in skip:
            continue
        t0, t1 = angs[k], angs[(k + 1) % M] + (2 * math.pi if k == M - 1 else 0)
        P = [inner[k], edge(t0)]
        for ca, pt in sorted(corners, key=lambda c: (c[0] - t0) % (2 * math.pi)):
            if 0 < (ca - t0) % (2 * math.pi) < (t1 - t0):
                P.append(pt)
        P += [edge(t1), inner[(k + 1) % M]]
        P = shrink(P, 0.86)
        hs = [rnd.uniform(0.15, 0.23) for _ in P]
        b.slab(P, hs, rnd.uniform(0.22, 0.25), 0.05, 4, (1, 2, 3, 3), (0, 1, 2, 2), top_scale=0.9)
    core = shrink(inner, 0.78)
    b.slab(core, [rnd.uniform(0.09, 0.14) for _ in core], 0.21, 0, 6, (6, 6, 5, 5), (7, 7, 6, 6), top_scale=0.92)


FACE = {'basalto': face_basalt, 'obsidiana': face_obsidian, 'magma': face_magma}


def build(name, mineral, seed):
    rnd = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2 * S)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=BEVEL, segments=1, profile=0.5,
                    affect='EDGES', clamp_overlap=True)
    b = Builder(bm, ROW[mineral])
    for f in bm.faces:
        b.tone[f] = (0, 3)
    mains = []
    for n, u, v in AXES:
        for f in bm.faces:
            if f.normal.dot(n) > 0.999 and f.calc_center_median().dot(n) > S - 1e-4:
                mains.append((f, n, u, v))
                break
    for f, n, u, v in mains:
        res = bmesh.ops.inset_individual(bm, faces=[f], thickness=INSET, depth=-RECESS, use_even_offset=True)
        for w in res['faces']:
            b.tone[w] = (0, 2)
        b.frame(n, u, v)
        FACE[mineral](bm, f, n, b, rnd)
    bm.normal_update()
    flipped = sum(1 for f, c in b.solids if f.normal.dot(f.calc_center_median() - c) < 0)
    uvl = bm.loops.layers.uv.verify()
    for f in bm.faces:
        c = cell(*(b.tone.get(f) or (0, 1)))
        for l in f.loops:
            l[uvl].uv = c
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.update()
    return me, flipped


def material(name, pal, mask):
    """Paleta como color base y la máscara como fuerza de emisión (para verlo en Blender: en Roblox lo hace la
    SurfaceAppearance con EmissiveMaskContent)."""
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
    bsdf.inputs['Roughness'].default_value = 0.5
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
    specs = [("Block_Basalt", 'basalto', 51, 104),
             ("Block_Obsidian", 'obsidiana', 52, 110),
             ("Block_Magma", 'magma', 53, 116)]
    out = {}
    for name, mineral, seed, x in specs:
        old = bpy.data.objects.get(name)  # los modelos anteriores se borran y se hacen de cero
        if old:
            old_me = old.data
            bpy.data.objects.remove(old)
            if old_me and old_me.users == 0:
                bpy.data.meshes.remove(old_me)
        me, flipped = build(name, mineral, seed)
        me.materials.append(material(name + "_Mat", pal, mask))
        ob = bpy.data.objects.new(name, me)
        col.objects.link(ob)
        ob.location = (x, -2, S)
        bpy.context.view_layer.update()
        info = {"tris": sum(len(p.vertices) - 2 for p in me.polygons),
                "dims": [round(d, 3) for d in ob.dimensions], "flipped": flipped}
        if EXPORT:
            info["fbx"] = export(ob)
        out[name] = info
    return out


RESULT = main()
