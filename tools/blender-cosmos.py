"""Genera los bloques del Pozo 10 (Dimensión Cósmica) en modelos.blend: Block_Meteorite (Meteorito),
Block_AstralCrystal (Cristal Astral) y Block_Singularity (Singularidad), más PaletaCosmos.png (colores),
MascaraCosmos.png (máscara de emisión), RugosidadCosmos.png (RoughnessMap) y MetalCosmos.png (MetalnessMap).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-cosmos.py", encoding="utf-8").read())

Reutiliza el molde de tools/blender-radiactiva.py (se hace exec sin `RESULT = main()`): cubo de 4x4x4 con chaflán y marco,
panel hundido en cada cara, origen en el centro y nada fuera de la caja. Nada de tubos ni tiras: todo el relieve es volumen
que sale del fondo del panel.
  Meteorito: roca espacial azul marino muy oscura y facetada, en placas; cráteres geométricos biselados (borde de
    ocho segmentos con chaflán y fondo hundido más oscuro) e incrustaciones estelares angulares (estrellas de 4 puntas y
    rombos facetados) en cian pálido y dorado tenue.
  Cristal Astral: roca cósmica profunda facetada con un marco biselado (cuatro barras en chaflán) y, desde el interior,
    cristales prismáticos largos y afilados en varios ángulos, más un prisma central, en cian eléctrico y turquesa.
  Singularidad: poliedro central incandescente (octógono facetado en cúpula) dentro de un anillo orbital biselado e
    inclinado (cian y violeta), con fragmentos angulares de corteza negra en las esquinas y astillas que parecen orbitar,
    dejando aberturas amplias donde brilla el fondo.
Paleta 128x64 (4 filas de 8 casillas de 16x16): fila 0 marco (el mismo de los Pozos 4-9); filas 1-3 meteorito, cristal
astral, singularidad.
  Meteorito: 0-3 roca (#1E293B a casi negro, #0F172A), 4-5 estrellas cian (oscuro, #38BDF8), 6-7 dorado tenue (oscuro,
    #FDE047).
  Cristal Astral: 0-2 roca cósmica (#090D16 y sombras), 3 marco de acero azul, 4-7 cristal (cian oscuro, #06B6D4,
    #22D3EE, destello).
  Singularidad: 0-1 corteza (gris espacial y #05070B), 2 anillo violeta #818CF8, 3 anillo cian #38BDF8, 4 fondo
    turquesa (más bajo que el núcleo), 5-7 núcleo (#00F5D4, #E0F2FE, blanco).
Una sola malla y un material por bloque (en Roblox es una sola MeshPart): las zonas se separan con los mapas de la
SurfaceAppearance, como en los pozos anteriores.
  Roca y corteza (SmoothPlastic): RoughnessMap alto, sin metal, sin brillo.
  Incrustaciones, marco de acero y anillo (Metal): MetalnessMap alto, RoughnessMap medio o bajo.
  Cristales astrales (Glass): RoughnessMap casi liso, brillo medio en la máscara.
  Núcleo y fondo de la Singularidad (Neon): máscara de emisión a tope.
Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, os, math, random
from mathutils import Vector

_TOOLS = os.path.normpath(os.path.join(os.path.dirname(bpy.data.filepath), "..", "..", "tools"))
# blender-fragua.py carga el molde de blender-radiactiva.py (S, HALF, MAX_H, Builder, slab/shard, poly, turn, material,
# export...) y define chunky_partition, prism y star. Sin `RESULT = main()` no genera nada; lo de abajo lo reemplaza.
_src = open(os.path.join(_TOOLS, "blender-fragua.py"), encoding="utf-8").read().replace("RESULT = main()", "")
exec(_src, globals())

EXPORT = globals().get("EXPORT_COSMOS", False)

ROWS = {
    'meteorito': [hexc('#1E293B'), (22, 32, 52), hexc('#0F172A'), (7, 11, 22),
                  (14, 102, 140), hexc('#38BDF8'), (168, 140, 40), hexc('#FDE047')],
    'astral': [(30, 38, 58), hexc('#090D16'), (4, 6, 11), (58, 74, 104),
               (8, 92, 112), hexc('#06B6D4'), hexc('#22D3EE'), (200, 250, 255)],
    'singularidad': [(34, 38, 52), hexc('#05070B'), hexc('#818CF8'), hexc('#38BDF8'),
                     (0, 78, 92), hexc('#00F5D4'), hexc('#E0F2FE'), (250, 255, 255)],
}
ROW = {'meteorito': 1, 'astral': 2, 'singularidad': 3}
MASKS = {'meteorito': [0, 0, 0, 0, 0.25, 0.55, 0.15, 0.4],      # las estrellas apenas brillan
         'astral': [0, 0, 0, 0, 0.3, 0.55, 0.75, 0.9],          # cristal con neón suave, como el rubí
         'singularidad': [0, 0, 0.55, 0.65, 0.35, 0.9, 1.0, 1.0]}  # anillo brillante, núcleo a tope


def images():
    to01 = lambda cs: [(r / 255, g / 255, b / 255) for r, g, b in cs]
    order = ('meteorito', 'astral', 'singularidad')
    pal = write_png("PaletaCosmos", [to01(FRAME + FRAME)] + [to01(ROWS[m]) for m in order])
    g = lambda vals: [(x, x, x) for x in vals]
    mask = write_png("MascaraCosmos", [g([0] * 8)] + [g(MASKS[m]) for m in order])
    # RoughnessMap: roca mate, incrustaciones y acero satinados, cristales casi lisos, anillo y núcleo lisos.
    write_png("RugosidadCosmos", [g([0.85] * 8), g([0.9, 0.9, 0.9, 0.9, 0.3, 0.25, 0.35, 0.3]),
                                  g([0.88, 0.9, 0.9, 0.4, 0.12, 0.1, 0.08, 0.06]),
                                  g([0.8, 0.85, 0.2, 0.2, 0.1, 0.06, 0.05, 0.05])])
    # MetalnessMap: el dorado, las estrellas y el acero son metal; el anillo, un poco; roca y cristales, no.
    write_png("MetalCosmos", [g([0] * 8), g([0, 0, 0, 0, 0.6, 0.6, 1, 1]), g([0, 0, 0, 1, 0, 0, 0, 0]),
                              g([0, 0, 0.35, 0.35, 0, 0, 0, 0])])
    return pal, mask


ROCK_SIDE, ROCK_TOP = (1, 2, 3, 3), (0, 0, 1, 2)


def ring(b, ca, cb, r_in, r_out, k, heights, apex_in, cells_side, cells_top, rot=0.0, gap=0.0):
    """Anillo biselado de k segmentos (cada uno es una placa con su chaflán). heights(i) da la altura del segmento i."""
    for i in range(k):
        a0 = rot + (i + gap) * 2 * math.pi / k
        a1 = rot + (i + 1 - gap) * 2 * math.pi / k
        P = [(ca + r_in * math.cos(a0), cb + r_in * math.sin(a0)), (ca + r_out * math.cos(a0), cb + r_out * math.sin(a0)),
             (ca + r_out * math.cos(a1), cb + r_out * math.sin(a1)), (ca + r_in * math.cos(a1), cb + r_in * math.sin(a1))]
        if any(abs(x) > HALF - 0.03 or abs(y) > HALF - 0.03 for x, y in P):
            continue
        h = heights(i)
        b.slab(ccw(P), [h] * 4, min(MAX_H - 0.004, h + apex_in), 0, 0, cells_side, cells_top, top_scale=0.8)


def crater(b, rnd, ca, cb, r):
    """Cráter geométrico: fondo octogonal hundido y oscuro, borde de ocho segmentos biselados alrededor."""
    b.slab(poly(r, 8, rnd.uniform(0, 1), ca, cb), [0.06] * 8, 0.065, 0, 0, (2, 3, 3, 3), (3, 3, 2, 3), top_scale=0.9)
    w = r * 0.45
    ring(b, ca, cb, r * 0.92, r + w, 8, lambda i: rnd.uniform(0.17, 0.22), 0.03, (0, 0, 1, 2), (0, 0, 0, 1),
         rot=rnd.uniform(0, 1))


def star_inlay(b, rnd, ca, cb, r, gold):
    """Incrustación estelar: estrella de 4 puntas facetada (o rombo) con punta piramidal."""
    cells_side = (6, 6, 7, 6) if gold else (4, 5, 4, 4)
    cells_top = (7, 7, 6, 6) if gold else (5, 5, 4, 4)
    rot = rnd.uniform(0, math.pi / 2)
    P = star(r, r * 0.38, 4, rot) if rnd.random() < 0.7 else poly(r * 0.7, 4, rot)
    P = [(ca + x, cb + y) for x, y in P]
    if any(abs(x) > HALF - 0.04 or abs(y) > HALF - 0.04 for x, y in P):
        return False
    b.slab(ccw(P), [0.14] * len(P), min(MAX_H - 0.004, 0.22), 0.0, 0, cells_side, cells_top, top_scale=0.7)
    return True


def face_meteorite(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 2, rnd, jitter=True)  # roca espacial facetada
    for P in chunky_partition(rnd, rnd.randint(5, 6)):
        Q = inset(ccw(P), 0.06) or inset(ccw(P), 0.04) or shrink(ccw(P), 0.9)
        h = rnd.uniform(0.06, 0.1)
        b.slab(Q, [h + rnd.uniform(-0.015, 0.015) for _ in Q], h + rnd.uniform(0.02, 0.04), 0, 0, ROCK_SIDE, ROCK_TOP,
               top_scale=rnd.uniform(0.86, 0.92))
    # un cráter grande y uno o dos chicos, sin encimarse
    craters = []
    for r in (0.5, 0.32, 0.28):
        for _ in range(40):
            c = (rnd.uniform(-HALF + r * 1.5 + 0.05, HALF - r * 1.5 - 0.05), rnd.uniform(-HALF + r * 1.5 + 0.05, HALF - r * 1.5 - 0.05))
            if all(math.dist(c, d) > (r + q) * 1.5 + 0.05 for d, q in craters):
                craters.append((c, r))
                crater(b, rnd, c[0], c[1], r)
                break
    # incrustaciones estelares donde no hay cráter
    placed, tries = 0, 0
    while placed < 6 and tries < 300:
        tries += 1
        c = (rnd.uniform(-1.3, 1.3), rnd.uniform(-1.3, 1.3))
        r = rnd.uniform(0.17, 0.25)
        if all(math.dist(c, d) > q * 1.5 + r + 0.05 for d, q in craters):
            if star_inlay(b, rnd, c[0], c[1], r, gold=(placed % 3 == 2)):
                craters.append((c, r / 1.5))
                placed += 1


def face_astral_crystal(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 1, rnd, jitter=True)  # roca cósmica facetada
    steel = (3, 3, 3, 3)
    # marco biselado de acero azul: cuatro barras con las puntas en chaflán
    w, e = 0.22, HALF - 0.04
    for k in range(4):
        Q = turn([(-e + w, e - w), (e - w, e - w), (e, e), (-e, e)], k)
        b.slab(ccw(Q), [0.08] * 4, 0.09, 0, 3, steel, steel, top_scale=0.9)
    rock_side, rock_top = (0, 1, 2, 2), (0, 0, 1, 1)
    for k in range(4):
        ca, cb = turn([(1.02, 1.02)], k)[0]
        P = poly(0.25, 5, rnd.uniform(0, 1), ca, cb)
        b.slab(ccw(P), [0.12] * 5, 0.15, 0.03, 2, rock_side, rock_top, top_scale=0.8)
    gem_side, gem_top = (6, 5, 5, 4), (7, 6, 6, 5)
    # cristales largos y afilados que salen del interior en varios ángulos
    rot = rnd.uniform(0, math.pi)
    for i in range(6):
        a = rot + i * math.pi / 3 + rnd.uniform(-0.25, 0.25)
        L = rnd.uniform(1.0, 1.25)
        d = 0.25 + L / 2
        b.shard(d * math.cos(a), d * math.sin(a), L, rnd.uniform(0.24, 0.3), a,
                MAX_H - rnd.uniform(0.005, 0.04), rnd.uniform(0.1, 0.15), rnd.uniform(-0.15, 0.15), gem_side)
    # prisma central y una corona baja
    prism(b, rnd, 0, 0, 0.3, MAX_H - 0.08, gem_side, gem_top)
    for i in range(3):
        a = rot + (2 * i + 1) * math.pi / 3
        prism(b, rnd, 0.5 * math.cos(a), 0.5 * math.sin(a), 0.15, rnd.uniform(0.09, 0.13), gem_side, gem_top)


def face_singularity(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 4)  # aberturas: brilla el fondo turquesa
    crust_side, crust_top = (0, 1, 1, 1), (0, 0, 1, 1)
    # anillo orbital inclinado: la altura cambia con el ángulo, así que se ve ladeado
    tilt = rnd.uniform(0, 2 * math.pi)
    k = 12
    ring(b, 0, 0, 0.72, 1.0, k, lambda i: 0.13 + 0.08 * math.cos(2 * math.pi * (i + 0.5) / k - tilt), 0.03,
         (3, 2, 2, 2), (3, 3, 2, 2), rot=tilt, gap=0.015)
    # poliedro central incandescente
    rot = rnd.uniform(0, math.pi / 4)
    b.slab(poly(0.52, 8, rot), [0.12] * 8, 0.14, 0.04, 4, (5, 5, 4, 4), (5, 5, 5, 4), top_scale=0.95)
    b.slab(poly(0.42, 8, rot + math.pi / 8), [0.17] * 8, MAX_H - 0.004, 0.05, 5, (6, 5, 5, 5), (7, 6, 6, 5),
           top_scale=0.6)
    # fragmentos de corteza negra en las esquinas, angulares y separados del anillo
    for q in range(4):
        P = [(0.95 + rnd.uniform(-0.06, 0.04), HALF - 0.05), (0.5 + rnd.uniform(-0.05, 0.05), HALF - 0.05),
             (0.98 + rnd.uniform(-0.05, 0.03), 0.98 + rnd.uniform(-0.05, 0.03)),
             (HALF - 0.05, 0.5 + rnd.uniform(-0.05, 0.05)), (HALF - 0.05, 0.95 + rnd.uniform(-0.06, 0.04)),
             (HALF - 0.05, HALF - 0.05)]
        Q = ccw(turn(P, q))
        h = rnd.uniform(0.15, 0.19)
        b.slab(Q, [h] * len(Q), min(MAX_H - 0.01, h + 0.04), 0, 0, crust_side, crust_top, top_scale=0.85)
    # astillas de corteza que parecen orbitar entre el anillo y las esquinas
    for q in range(4):
        a = q * math.pi / 2 + math.pi / 4 + rnd.uniform(-0.35, 0.35) + math.pi / 4
        d = rnd.uniform(1.18, 1.3)
        P = poly(rnd.uniform(0.12, 0.16), 4, a, d * math.cos(a), d * math.sin(a))
        if all(abs(x) <= HALF - 0.05 and abs(y) <= HALF - 0.05 for x, y in P):
            b.slab(ccw(P), [0.1] * 4, rnd.uniform(0.17, 0.21), 0, 0, crust_side, crust_top, top_scale=0.7)


FACE = {'meteorito': face_meteorite, 'astral': face_astral_crystal, 'singularidad': face_singularity}


def main():
    pal, mask = images()
    col = bpy.data.collections["Bloques"]
    specs = [("Block_Meteorite", 'meteorito', 111, 212),
             ("Block_AstralCrystal", 'astral', 112, 218),
             ("Block_Singularity", 'singularidad', 113, 224)]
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
