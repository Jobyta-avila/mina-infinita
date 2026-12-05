"""Genera los bloques del Pozo 6 (Ruinas Preciosas) en modelos.blend: Block_Jade, Block_Malachite y
Block_AncientRelic, más PaletaRuinas.png (colores), MascaraRuinas.png (máscara de emisión de la SurfaceAppearance),
RugosidadRuinas.png (RoughnessMap) y MetalRuinas.png (MetalnessMap).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-ruinas.py", encoding="utf-8").read())

Mismo molde y utilidades que tools/blender-glaciar.py: cubo de 4x4x4 con chaflán y marco, panel hundido en cada cara,
origen en el centro y nada fuera de la caja. Nada de tubos ni tiras pegadas encima: todo el relieve es volumen que sale
del fondo del panel.
  Jade: el panel es un muro de losas de piedra oliva tallada (bajas, con musgo verde oscuro en la base); las tres losas
    más grandes son placas gruesas de jade pulido con la tapa tallada en facetas.
  Malaquita: fondo de piedra oscura facetada con cristales escalonados en terrazas (2-3 escalones, cada uno más chico y
    más alto) y vetas facetadas echadas entre ellos; los cristales son casi lisos (RoughnessMap).
  Reliquia Antigua: piedra ceremonial con un marco cuadrado de cuatro barras doradas en relieve (con ingletes en las
    esquinas), cornisas de piedra tallada en cada orilla, tachones dorados en las esquinas y un núcleo octogonal
    engastado en oro en el centro que brilla en verde esmeralda con destellos dorados.
Paleta 128x64 (4 filas de 8 casillas de 16x16): fila 0 marco; filas 1-3 jade, malaquita, reliquia. Jade y malaquita:
casillas 0-3 piedra (de clara a muy oscura) y 4-7 gema (de oscura a clara). Reliquia: 0-2 piedra, 3-5 oro (de oscuro a
claro), 6 esmeralda del núcleo y 7 su destello dorado. Una sola malla y un material por bloque: en Roblox es una sola
MeshPart (Material afectaría al bloque entero), así que las partes se separan con los mapas de la SurfaceAppearance: el
brillo del núcleo con la máscara de emisión, el pulido de las gemas con el RoughnessMap y el oro con el MetalnessMap.
Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, bmesh, random, math, os
from mathutils import Vector

EXPORT = True

S = 2.0  # medio lado
BEVEL, INSET, RECESS = 0.16, 0.30, 0.30
HALF = S - BEVEL - INSET
PLANE = S - RECESS  # altura del fondo del panel
MAX_H = (S - 0.03) - PLANE  # alto máximo sobre el fondo del panel
EMBED = -0.06  # la base de lo que sale del panel queda metida en el fondo

hexc = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
FRAME = [(50, 52, 57), (40, 42, 46), (31, 33, 37), (23, 24, 27)]  # el mismo marco de los Pozos 4
ROWS = {
    'jade': [(92, 104, 96), hexc('#3A443E'), (43, 51, 46), (28, 34, 31),
             (46, 125, 50), hexc('#4CAF50'), hexc('#66BB6A'), (165, 214, 167)],
    'malaquita': [(58, 74, 82), hexc('#263238'), (27, 36, 40), (17, 23, 26),
                  (0, 86, 63), hexc('#00796B'), hexc('#10B981'), (110, 231, 183)],
    'reliquia': [(74, 70, 68), hexc('#2C2A29'), (30, 28, 27), (138, 106, 30),
                 hexc('#D4AF37'), hexc('#F59E0B'), hexc('#34D399'), hexc('#FBBF24')],
}
ROW = {'jade': 1, 'malaquita': 2, 'reliquia': 3}
MASKS = {'jade': [0, 0, 0, 0, 0.04, 0.08, 0.12, 0.16],
         'malaquita': [0, 0, 0, 0, 0.04, 0.08, 0.12, 0.16],
         'reliquia': [0, 0, 0, 0, 0, 0, 0.9, 1.0]}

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
    order = ('jade', 'malaquita', 'reliquia')
    pal = write_png("PaletaRuinas", [to01(FRAME + FRAME)] + [to01(ROWS[m]) for m in order])
    g = lambda vals: [(x, x, x) for x in vals]
    mask = write_png("MascaraRuinas", [g([0] * 8)] + [g(MASKS[m]) for m in order])
    # RoughnessMap: marco y piedra mates; jade pulido; malaquita casi lisa (como vidrio); oro bruñido; núcleo liso.
    write_png("RugosidadRuinas", [g([0.85] * 8), g([0.85] * 4 + [0.3, 0.22, 0.18, 0.15]),
                                  g([0.8] * 4 + [0.12, 0.1, 0.08, 0.05]), g([0.85] * 3 + [0.35, 0.3, 0.25, 0.1, 0.1])])
    # MetalnessMap: solo el oro de la reliquia es metal.
    write_png("MetalRuinas", [g([0] * 8), g([0] * 8), g([0] * 8), g([0, 0, 0, 1, 1, 1, 0, 0])])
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


def face_jade(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 3)
    pieces = sorted([Q for Q in (inset(P, 0.06) for P in partition(rnd, HALF, 8, 0.45)) if Q], key=area, reverse=True)
    for i, Q in enumerate(pieces):
        c = centroid(Q)
        if i < 3:  # placa de jade pulido, engastada en un collar de piedra y con la tapa tallada en facetas
            ang, slope, base = rnd.uniform(0, 2 * math.pi), rnd.uniform(0.04, 0.07), rnd.uniform(0.17, 0.2)
            hs = [min(0.235, max(0.12, base + slope * ((a - c[0]) * math.cos(ang) + (y - c[1]) * math.sin(ang))))
                  for a, y in Q]
            b.slab(Q, hs, min(MAX_H - 0.005, max(hs) + 0.03), 0.05, 2, (6, 5, 4, 4), (7, 6, 5, 5), top_scale=0.72)
        else:  # losa de piedra tallada, baja, con musgo en la base
            h = rnd.uniform(0.06, 0.1)
            b.slab(Q, [h + rnd.uniform(-0.01, 0.01) for _ in Q], h + 0.02, 0.03, 4, (0, 1, 2, 3), (0, 0, 0, 1),
                   top_scale=0.9)


def blob(rnd, ca, cb, r, k):
    """Polígono convexo irregular de k lados alrededor de (ca, cb)."""
    rot = rnd.uniform(0, 2 * math.pi)
    return [(ca + r * rnd.uniform(0.85, 1.0) * math.cos(rot + i * 2 * math.pi / k),
             cb + r * rnd.uniform(0.85, 1.0) * math.sin(rot + i * 2 * math.pi / k)) for i in range(k)]


def face_malachite(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 1, rnd, jitter=True)
    # cada escalón más alto es más claro: el de abajo verde profundo, la cima verde menta
    step_cells = [((5, 4, 4, 4), (5, 5, 4, 4)), ((6, 5, 4, 4), (6, 6, 5, 5)), ((7, 6, 5, 5), (7, 7, 6, 6))]
    placed = []
    # cristales escalonados en terrazas de tamaños muy distintos: uno grande, uno mediano y varios chicos
    for r0 in (0.88, 0.6, 0.42, 0.34, 0.28):
        for _ in range(300):
            r = r0 * rnd.uniform(0.92, 1.05)
            lim = HALF - 0.06 - r
            ca, cb = rnd.uniform(-lim, lim), rnd.uniform(-lim, lim)
            if not any((ca - pa) ** 2 + (cb - pb) ** 2 < (pr + r + 0.08) ** 2 for pa, pb, pr in placed):
                break
        else:
            continue
        P = blob(rnd, ca, cb, r, rnd.choice((5, 6, 7)))
        steps = 3 if r > 0.5 else 2
        top = min(MAX_H - 0.02, 0.13 + 0.13 * r / 0.88 + rnd.uniform(-0.01, 0.01))  # los grandes también más altos
        for k in range(steps):
            h = top * (k + 1) / steps
            T = shrink(P, 1 - 0.27 * k)
            side, tops = step_cells[k + 3 - steps]
            b.slab(T, [h - rnd.uniform(0, 0.015) for _ in T], h + 0.015, 0, 4, side, tops, top_scale=0.9)
        placed.append((ca, cb, r))
    chips, tries = 0, 0
    while chips < 5 and tries < 400:  # fragmentos sueltos entre las terrazas
        tries += 1
        ca, cb = rnd.uniform(-HALF + 0.25, HALF - 0.25), rnd.uniform(-HALF + 0.25, HALF - 0.25)
        r = rnd.uniform(0.14, 0.2)
        if any((ca - pa) ** 2 + (cb - pb) ** 2 < (pr + r + 0.05) ** 2 for pa, pb, pr in placed):
            continue
        b.slab(blob(rnd, ca, cb, r, 5), [rnd.uniform(0.06, 0.1)] * 5, rnd.uniform(0.12, 0.16), 0, 4,
               (6, 5, 4, 4), (7, 6, 6, 5), top_scale=0.8)
        placed.append((ca, cb, r))
        chips += 1


def face_relic(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 2)
    gold_side, gold_top = (4, 3, 3, 3), (5, 4, 4, 3)
    stone_side, stone_top = (0, 1, 2, 2), (0, 0, 1, 1)
    R0, R1 = 0.78, 1.12
    bar = [(-R0, R0), (R0, R0), (R1, R1), (-R1, R1)]  # una barra del marco, con ingletes
    low = [(-0.95, 1.18), (0.95, 1.18), (0.95, HALF - 0.04), (-0.95, HALF - 0.04)]  # cornisa en dos escalones
    high = [(-0.85, 1.3), (0.85, 1.3), (0.85, HALF - 0.04), (-0.85, HALF - 0.04)]
    plinth = [(1.17, 1.17), (HALF - 0.04, 1.17), (HALF - 0.04, HALF - 0.04), (1.17, HALF - 0.04)]
    for k in range(4):
        Q = inset(ccw(turn(bar, k)), 0.025) or shrink(turn(bar, k), 0.96)
        b.slab(Q, [0.13] * len(Q), 0.17, 0.04, 3, gold_side, gold_top, top_scale=0.85)
        b.slab(turn(low, k), [0.05] * 4, 0.055, 0, 2, stone_side, stone_top, top_scale=0.97)
        b.slab(turn(high, k), [0.1] * 4, 0.105, 0, 2, stone_side, stone_top, top_scale=0.97)
        b.slab(turn(plinth, k), [0.07] * 4, 0.075, 0, 2, stone_side, stone_top, top_scale=0.95)
        ca, cb = turn([(1.33, 1.33)], k)[0]
        spike(b, ca, cb, 0.17, 0.24, k * math.pi / 2 + math.pi / 4, gold_top)
    octa = lambda r: [(r * math.cos(math.pi / 8 + k * math.pi / 4), r * math.sin(math.pi / 8 + k * math.pi / 4))
                      for k in range(8)]
    b.slab(octa(0.68), [0.08] * 8, 0.09, 0, 3, gold_side, gold_top, top_scale=0.95)  # engaste de oro
    b.slab(octa(0.56), [0.17] * 8, MAX_H - 0.01, 0.06, 4, (6, 6, 6, 6), (7, 6, 6, 6), top_scale=0.88)  # núcleo


FACE = {'jade': face_jade, 'malaquita': face_malachite, 'reliquia': face_relic}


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
    specs = [("Block_Jade", 'jade', 71, 140),
             ("Block_Malachite", 'malaquita', 72, 146),
             ("Block_AncientRelic", 'reliquia', 73, 152)]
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
