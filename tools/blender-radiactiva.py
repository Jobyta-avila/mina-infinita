"""Genera los bloques del Pozo 7 (Fosa Radiactiva) en modelos.blend: Block_Titanium, Block_Uranium y
Block_Plutonium, más PaletaRadiactiva.png (colores), MascaraRadiactiva.png (máscara de emisión de la SurfaceAppearance),
RugosidadRadiactiva.png (RoughnessMap) y MetalRadiactiva.png (MetalnessMap).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-radiactiva.py", encoding="utf-8").read())

Mismo molde y utilidades que tools/blender-ruinas.py (copiadas aquí tal cual): cubo de 4x4x4 con chaflán y marco,
panel hundido en cada cara, origen en el centro y nada fuera de la caja. Nada de tubos ni cables: todo el relieve es
volumen que sale del fondo del panel.
  Titanio: blindaje industrial. Cuatro placas gruesas de titanio con el canto biselado (dos con un panel en relieve
    encima), escuadras de acero en las esquinas y pernos hexagonales.
  Uranio: carcasa de acero oscura con una abertura hexagonal en el centro, por donde salen cristales hexagonales afilados
    verde tóxico sobre un fondo que brilla; en las esquinas, barras de combustible con collar de acero y tapa brillante.
  Plutonio: núcleo de reactor octogonal en el centro, sobre un collar de grafito, rodeado por una jaula: cuatro barras de
    contención en las orillas, tirantes en diagonal hacia las esquinas y bloques de esquina con franja de alerta ámbar
    y una barra de control. El fondo, a la vista entre la jaula, brilla en verde.
Paleta 128x64 (4 filas de 8 casillas de 16x16): fila 0 marco; filas 1-3 titanio, uranio, plutonio.
  Titanio: 0-3 acero oscuro (de claro a muy oscuro), 4-7 titanio (de oscuro a claro).
  Uranio: 0-3 acero oscuro, 4-7 verde (de oscuro a destello).
  Plutonio: 0-2 grafito, 3-4 ámbar (oscuro, claro), 5-7 verde lima del núcleo (de medio a destello).
Una sola malla y un material por bloque: en Roblox es una sola MeshPart, así que las partes se separan con los mapas de la
SurfaceAppearance: el verde con la máscara de emisión (el efecto Neon), el metal con el MetalnessMap y el pulido con el
RoughnessMap. Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, bmesh, random, math, os
from mathutils import Vector

EXPORT = globals().get("EXPORT_RADIACTIVA", False)

S = 2.0  # medio lado
BEVEL, INSET, RECESS = 0.16, 0.30, 0.30
HALF = S - BEVEL - INSET
PLANE = S - RECESS  # altura del fondo del panel
MAX_H = (S - 0.03) - PLANE  # alto máximo sobre el fondo del panel
EMBED = -0.06  # la base de lo que sale del panel queda metida en el fondo

hexc = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
FRAME = [(50, 52, 57), (40, 42, 46), (31, 33, 37), (23, 24, 27)]  # el mismo marco de los Pozos 4-6
ROWS = {
    'titanio': [(64, 71, 84), hexc('#2B303A'), (32, 36, 44), (22, 25, 31),
                (84, 96, 114), hexc('#718096'), hexc('#94A3B8'), (203, 213, 225)],
    'uranio': [(54, 60, 72), hexc('#1E2229'), (22, 25, 30), (14, 16, 20),
               (52, 92, 12), (52, 200, 22), hexc('#39FF14'), (196, 255, 160)],  # 4: fondo de la abertura, verde oscuro (#65A30D tapaba los cristales)
    'plutonio': [(46, 50, 56), hexc('#141619'), (10, 11, 13), (150, 72, 10),
                 hexc('#D97706'), hexc('#22C55E'), (132, 226, 48), (236, 252, 203)],  # 6: #A3E635 más verde (con brillo se veía amarillo)
}
ROW = {'titanio': 1, 'uranio': 2, 'plutonio': 3}
MASKS = {'titanio': [0] * 8,
         'uranio': [0, 0, 0, 0, 0.3, 0.8, 1.0, 1.0],
         'plutonio': [0, 0, 0, 0, 0, 0.85, 0.75, 1.0]}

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



# ---------- volúmenes propios de las ruinas ----------

def ccw(P):
    return P if area(P) > 0 else P[::-1]


def turn(P, k):
    """Gira el polígono k cuartos de vuelta sobre el centro del panel."""
    c, s = round(math.cos(k * math.pi / 2)), round(math.sin(k * math.pi / 2))
    return [(x * c - y * s, x * s + y * c) for x, y in P]


def spike(b, ca, cb, r, h, rot, cells):
    """Tachón: pirámide de 4 lados, base algo irregular y punta afilada."""
    assert h <= MAX_H, "se sale de la caja"
    base = [(ca + r * s * math.cos(rot + k * math.pi / 2), cb + r * s * math.sin(rot + k * math.pi / 2))
            for k, s in enumerate((1.0, 0.8, 1.0, 0.8))]
    if any(abs(a) > HALF - 0.02 or abs(c) > HALF - 0.02 for a, c in base):
        return False
    bv = b.bm.verts
    lo = [bv.new(b.at(a, c, EMBED)) for a, c in base]
    t = bv.new(b.at(ca, cb, h))
    center = b.at(ca, cb, h / 4)
    for k in range(4):
        b.lit(b.face((lo[k], lo[(k + 1) % 4], t), None, center), cells)
    return True


# ---------- caras de cada mineral ----------

def panel_floor(bm, f, n, b, cell_i, rnd=None, jitter=False):
    """El fondo del panel: liso o subdividido y facetado (piedra de la malaquita)."""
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



# ---------- imágenes del Pozo 7 ----------

def images():
    to01 = lambda cs: [(r / 255, g / 255, b / 255) for r, g, b in cs]
    order = ('titanio', 'uranio', 'plutonio')
    pal = write_png("PaletaRadiactiva", [to01(FRAME + FRAME)] + [to01(ROWS[m]) for m in order])
    g = lambda vals: [(x, x, x) for x in vals]
    mask = write_png("MascaraRadiactiva", [g([0] * 8)] + [g(MASKS[m]) for m in order])
    # RoughnessMap: acero satinado, titanio pulido, verde liso (vidrio), grafito mate, ámbar pintado.
    write_png("RugosidadRadiactiva", [g([0.85] * 8), g([0.55] * 4 + [0.3, 0.25, 0.2, 0.15]),
                                      g([0.55] * 4 + [0.15, 0.12, 0.1, 0.1]),
                                      g([0.7, 0.7, 0.75, 0.6, 0.55, 0.12, 0.1, 0.1])])
    # MetalnessMap: el acero y el titanio son metal; el verde, el grafito y la pintura ámbar no del todo.
    write_png("MetalRadiactiva", [g([0] * 8), g([0.8] * 4 + [1] * 4), g([0.8] * 4 + [0] * 4),
                                  g([0.5, 0.5, 0.5, 0.2, 0.2, 0, 0, 0])])
    return pal, mask


def poly(r, k, rot=0.0, ca=0.0, cb=0.0):
    """Polígono regular de k lados (antihorario)."""
    return [(ca + r * math.cos(rot + i * 2 * math.pi / k), cb + r * math.sin(rot + i * 2 * math.pi / k)) for i in range(k)]


def rect(a0, b0, a1, b1):
    return [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]


def chamfer(a0, b0, a1, b1, c):
    """Rectángulo con las esquinas cortadas (octógono)."""
    return [(a0 + c, b0), (a1 - c, b0), (a1, b0 + c), (a1, b1 - c), (a1 - c, b1), (a0 + c, b1), (a0, b1 - c), (a0, b0 + c)]


# ---------- caras de cada mineral ----------

def face_titanium(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 3)
    steel_side, steel_top = (0, 1, 2, 3), (0, 0, 1, 1)
    ti_side, ti_top = (6, 5, 4, 4), (7, 6, 6, 5)
    g = 0.07  # junta entre placas
    raised = set(rnd.sample(range(4), 2))
    for k, (sa, sb) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        a0, a1 = sorted((sa * g, sa * (HALF - 0.05)))
        b0, b1 = sorted((sb * g, sb * (HALF - 0.05)))
        h = 0.14 + rnd.uniform(-0.01, 0.01)
        b.slab(chamfer(a0, b0, a1, b1, 0.22), [h] * 8, h + 0.004, 0.04, 2, ti_side, ti_top, top_scale=0.86)
        if k in raised:  # panel en relieve encima de la placa
            ca, cb = (a0 + a1) / 2, (b0 + b1) / 2
            w = (a1 - a0) * 0.28
            b.slab(chamfer(ca - w, cb - w, ca + w, cb + w, w * 0.35), [0.205] * 8, 0.209, 0, 5, ti_side, ti_top,
                   top_scale=0.8)
    for k in range(4):  # escuadras de acero en las esquinas, con un perno hexagonal
        tri = turn([(HALF - 0.04, HALF - 0.04), (HALF - 0.62, HALF - 0.04), (HALF - 0.04, HALF - 0.62)], k)
        b.slab(ccw(tri), [0.2] * 3, 0.204, 0.03, 3, steel_side, steel_top, top_scale=0.88)
        ca, cb = turn([(HALF - 0.2, HALF - 0.2)], k)[0]
        b.slab(poly(0.07, 6, 0.3, ca, cb), [0.25] * 6, 0.262, 0, 1, steel_side, (0, 0, 0, 1), top_scale=0.7)
    for ca, cb in ((0, -HALF + 0.22), (0, HALF - 0.22), (-HALF + 0.22, 0), (HALF - 0.22, 0)):  # pernos en las juntas
        b.slab(poly(0.075, 6, 0.0, ca, cb), [0.17] * 6, 0.18, 0, 1, steel_side, (0, 0, 0, 1), top_scale=0.7)


def face_uranium(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 3)
    steel_side, steel_top = (0, 1, 2, 3), (0, 0, 1, 1)
    R0, R1 = 0.7, HALF - 0.04
    bar = [(-R0, R0), (R0, R0), (R1, R1), (-R1, R1)]  # cuatro placas de acero que dejan una abertura en el centro
    for k in range(4):
        Q = inset(ccw(turn(bar, k)), 0.03) or shrink(turn(bar, k), 0.95)
        b.slab(Q, [0.12] * len(Q), 0.125, 0.03, 3, steel_side, steel_top, top_scale=0.9)
    b.slab(rect(-R0 + 0.02, -R0 + 0.02, R0 - 0.02, R0 - 0.02), [0.025] * 4, 0.026, 0, 4, (4, 4, 4, 4), (4, 4, 4, 4),
           top_scale=1.0)  # el fondo de la abertura brilla
    # cristales hexagonales afilados en la abertura: uno grande al centro y varios más chicos alrededor
    b.slab(poly(0.27, 6, rnd.uniform(0, 1)), [0.19] * 6, MAX_H - 0.005, 0.05, 4, (6, 5, 4, 4), (7, 6, 6, 5),
           top_scale=0.75)
    for i in range(5):
        ang = i * 2 * math.pi / 5 + rnd.uniform(-0.2, 0.2)
        r = rnd.uniform(0.11, 0.15)
        d = 0.27 + r + 0.03
        h = rnd.uniform(0.12, 0.18)
        b.slab(poly(r, 6, rnd.uniform(0, 1), d * math.cos(ang), d * math.sin(ang)), [h] * 6, min(MAX_H - 0.01, h + 0.06),
               0.03, 4, (6, 5, 4, 4), (7, 6, 6, 5), top_scale=0.7)
    for k in range(4):  # barras de combustible en las esquinas: collar de acero y tapa que brilla
        ca, cb = turn([(1.12, 1.12)], k)[0]
        b.slab(poly(0.21, 8, math.pi / 8, ca, cb), [0.16] * 8, 0.165, 0.14, 1, (5, 5, 4, 4), (6, 6, 6, 5),
               top_scale=0.9)
        b.slab(poly(0.25, 8, math.pi / 8, ca, cb), [0.15] * 8, 0.152, 0, 1, steel_side, steel_top, top_scale=0.92)


def face_plutonium(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 2)
    gr_side, gr_top = (0, 1, 2, 2), (0, 0, 1, 1)
    amber_side, amber_top = (4, 3, 3, 3), (4, 4, 3, 3)
    core_side, core_top = (5, 5, 5, 5), (6, 6, 6, 6)
    # resplandor alrededor del núcleo: se ve entre los tirantes de la jaula
    b.slab(poly(1.0, 8, math.pi / 8), [0.02] * 8, 0.021, 0, 5, (5, 5, 5, 5), (5, 5, 5, 5), top_scale=1.0)
    # jaula: barras de contención en las orillas
    for k in range(4):
        b.slab(turn(rect(-0.98, HALF - 0.3, 0.98, HALF - 0.06), k), [0.15] * 4, 0.155, 0, 2, gr_side, gr_top,
               top_scale=0.9)
        # tirantes en diagonal del collar a la esquina
        ang = k * math.pi / 2 + math.pi / 4
        ux, uy, px, py = math.cos(ang), math.sin(ang), -math.sin(ang), math.cos(ang)
        r0, r1, w = 0.62, 1.12, 0.1
        strut = [(ux * r0 + px * w, uy * r0 + py * w), (ux * r0 - px * w, uy * r0 - py * w),
                 (ux * r1 - px * w, uy * r1 - py * w), (ux * r1 + px * w, uy * r1 + py * w)]
        b.slab(ccw(strut), [0.11] * 4, 0.115, 0, 2, gr_side, gr_top, top_scale=0.92)
        # bloque de esquina con franja de alerta ámbar y barra de control
        corner = turn(chamfer(1.04, 1.04, HALF - 0.04, HALF - 0.04, 0.1), k)
        b.slab(ccw(corner), [0.2] * len(corner), 0.204, 0.07, 4, gr_side, gr_top, top_scale=0.9)
        ca, cb = turn([(1.25, 1.25)], k)[0]
        b.slab(poly(0.12, 8, math.pi / 8, ca, cb), [0.25] * 8, 0.255, 0, 1, amber_side, amber_top, top_scale=0.8)
    # núcleo del reactor sobre un collar de grafito
    b.slab(poly(0.72, 8, math.pi / 8), [0.08] * 8, 0.085, 0.03, 4, gr_side, gr_top, top_scale=0.95)
    b.slab(poly(0.55, 8, math.pi / 8), [0.21] * 8, MAX_H - 0.005, 0.05, 1, core_side, core_top, top_scale=0.82)


FACE = {'titanio': face_titanium, 'uranio': face_uranium, 'plutonio': face_plutonium}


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
    col = bpy.data.collections["Bloques"]
    specs = [("Block_Titanium", 'titanio', 81, 158),
             ("Block_Uranium", 'uranio', 82, 164),
             ("Block_Plutonium", 'plutonio', 83, 170)]
    out = {}
    for name, mineral, seed, x in specs:
        old = bpy.data.objects.get(name)  # si ya existían se borran y se hacen de cero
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
