"""Genera los bloques del Pozo 9 (Fragua Solar) en modelos.blend: Block_Topaz (Topacio), Block_SolarRuby (Rubí Solar)
y Block_StellarCore (Núcleo Estelar), más PaletaFragua.png (colores), MascaraFragua.png (máscara de emisión),
RugosidadFragua.png (RoughnessMap) y MetalFragua.png (MetalnessMap).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-fragua.py", encoding="utf-8").read())

Reutiliza el molde de tools/blender-radiactiva.py (se hace exec sin `RESULT = main()`): cubo de 4x4x4 con chaflán y marco,
panel hundido en cada cara, origen en el centro y nada fuera de la caja. Nada de tubos ni tiras: todo el relieve es volumen
que sale del fondo del panel.
  Topacio: piedra solar cálida facetada; placas angulares de piedra marfil, biseladas y separadas por juntas oscuras, dos
    racimos de prismas hexagonales de topacio ámbar con punta y esquirlas prismáticas cruzando las juntas.
  Rubí Solar: roca de forja oscura facetada con un marco biselado de bronce (cuatro barras gruesas en chaflán) y, desde
    el centro, un racimo de prismas hexagonales de rubí afilados, de carmesí a naranja fuego.
  Núcleo Estelar: estrella de ocho puntas con un núcleo octogonal incandescente encima, sobre un aro de oro; en las
    esquinas, placas angulares de armadura blanca con borde de oro y un tachón dorado, dejando aberturas amplias donde
    brilla el fondo.
Paleta 128x64 (4 filas de 8 casillas de 16x16): fila 0 marco (el mismo de los Pozos 4-8); filas 1-3 topacio, rubí,
núcleo estelar.
  Topacio: 0-3 piedra (marfil cálido #D6C7B2 a piedra solar oscura #5C4B3B), 4-7 topacio (ámbar oscuro a #FCD34D).
  Rubí Solar: 0-2 roca de forja (#2D1E1B), 3 bronce, 4-7 rubí (carmesí oscuro, #DC2626, #F97316, destello).
  Núcleo Estelar: 0-1 armadura blanca (#F8FAFC y su sombra), 2-3 oro (#D97706 y oscuro), 4 fondo ámbar, 5-7 estrella y
    núcleo (#FBBF24, #FEF08A, blanco incandescente).
Una sola malla y un material por bloque (en Roblox es una sola MeshPart): las zonas se separan con los mapas de la
SurfaceAppearance, como en los pozos anteriores.
  Piedra y roca (SmoothPlastic): RoughnessMap alto, sin metal, sin brillo.
  Bronce, oro y armadura (Metal): MetalnessMap alto, RoughnessMap medio.
  Cristales de topacio y rubí (Glass): RoughnessMap casi liso, un poco de brillo en la máscara.
  Núcleo estelar y fondo del Núcleo (Neon): máscara de emisión a tope.
Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, os, math, random
from mathutils import Vector

_TOOLS = os.path.normpath(os.path.join(os.path.dirname(bpy.data.filepath), "..", "..", "tools"))
_src = open(os.path.join(_TOOLS, "blender-radiactiva.py"), encoding="utf-8").read().replace("RESULT = main()", "")
exec(_src, globals())  # S, HALF, MAX_H, Builder, slab/shard, partition, inset, poly, chamfer, turn, material, export...

EXPORT = globals().get("EXPORT_FRAGUA", False)

ROWS = {
    'topacio': [hexc('#D6C7B2'), (176, 156, 131), (128, 106, 85), hexc('#5C4B3B'),
                (180, 98, 8), hexc('#F59E0B'), (251, 191, 36), hexc('#FCD34D')],
    'rubi': [(74, 52, 46), hexc('#2D1E1B'), (24, 16, 14), (176, 112, 58),
             (122, 14, 14), hexc('#DC2626'), hexc('#F97316'), (254, 205, 160)],
    'estelar': [hexc('#F8FAFC'), (203, 210, 222), hexc('#D97706'), (140, 72, 12),
                (214, 120, 8), hexc('#FBBF24'), hexc('#FEF08A'), (255, 252, 232)],  # 4: fondo ámbar, más bajo que el núcleo
}
ROW = {'topacio': 1, 'rubi': 2, 'estelar': 3}
MASKS = {'topacio': [0, 0, 0, 0, 0.12, 0.22, 0.32, 0.45],  # el topacio es vidrio: apenas brilla
         'rubi': [0, 0, 0, 0, 0.3, 0.55, 0.75, 0.9],       # rubí con neón suave
         'estelar': [0, 0, 0, 0, 0.45, 0.85, 1.0, 1.0]}    # el núcleo es neón; el fondo brilla menos


def images():
    to01 = lambda cs: [(r / 255, g / 255, b / 255) for r, g, b in cs]
    order = ('topacio', 'rubi', 'estelar')
    pal = write_png("PaletaFragua", [to01(FRAME + FRAME)] + [to01(ROWS[m]) for m in order])
    g = lambda vals: [(x, x, x) for x in vals]
    mask = write_png("MascaraFragua", [g([0] * 8)] + [g(MASKS[m]) for m in order])
    # RoughnessMap: piedra mate, bronce y oro satinados, cristales casi lisos (vidrio), núcleo liso.
    write_png("RugosidadFragua", [g([0.85] * 8), g([0.85] * 4 + [0.15, 0.1, 0.08, 0.06]),
                                  g([0.9, 0.9, 0.9, 0.35, 0.12, 0.1, 0.08, 0.06]),
                                  g([0.4, 0.45, 0.3, 0.35, 0.1, 0.06, 0.05, 0.05])])
    # MetalnessMap: el bronce y el oro son metal; la armadura blanca, apenas; la piedra y los cristales, no.
    write_png("MetalFragua", [g([0] * 8), g([0] * 8), g([0, 0, 0, 1, 0, 0, 0, 0]),
                              g([0.2, 0.2, 1, 1, 0, 0, 0, 0])])
    return pal, mask


STONE_SIDE, STONE_TOP = (1, 2, 3, 3), (0, 0, 1, 2)


def chunky_partition(rnd, n):
    """Como partition(), pero solo acepta cortes que dejan piezas compactas (nada de astillas largas)."""
    compact = lambda P: 4 * math.pi * area(P) / sum(
        (Vector(P[i]) - Vector(P[(i + 1) % len(P)])).length for i in range(len(P))) ** 2
    pieces = [[(-HALF, -HALF), (HALF, -HALF), (HALF, HALF), (-HALF, HALF)]]
    for _ in range(800):
        if len(pieces) >= n:
            break
        pieces.sort(key=area)
        big = pieces[-1]
        c = centroid(big)
        p = (c[0] + rnd.uniform(-0.2, 0.2), c[1] + rnd.uniform(-0.2, 0.2))
        ang = rnd.uniform(0, math.pi)
        L, R = split(big, p, (math.cos(ang), math.sin(ang)))
        if len(L) >= 3 and len(R) >= 3 and min(compact(L), compact(R)) > 0.5:
            pieces[-1:] = [L, R]
    return pieces


def prism(b, rnd, ca, cb, r, h, side, top):
    """Prisma hexagonal afilado: costados facetados y punta en pirámide."""
    h = min(h, MAX_H - 0.07)
    P = poly(r, 6, rnd.uniform(0, 1), ca, cb)
    if any(abs(x) > HALF - 0.04 or abs(y) > HALF - 0.04 for x, y in P):
        return False
    b.slab(P, [h] * 6, min(MAX_H - 0.004, h + r * 0.85), 0.03, side[3], side, top, top_scale=0.72)
    return True


def face_topaz(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 3, rnd, jitter=True)  # junta de piedra solar oscura, facetada
    pieces = chunky_partition(rnd, rnd.randint(5, 6))
    pieces.sort(key=area)
    gems = pieces[:2]  # las dos piezas más chicas son nidos de topacio; el resto, placas de piedra
    for P in pieces[2:]:
        Q = inset(ccw(P), 0.07) or inset(ccw(P), 0.04) or shrink(ccw(P), 0.9)
        h = rnd.uniform(0.1, 0.15)
        b.slab(Q, [h + rnd.uniform(-0.02, 0.02) for _ in Q], min(MAX_H - 0.01, h + rnd.uniform(0.02, 0.05)),
               0.03, 3, STONE_SIDE, STONE_TOP, top_scale=rnd.uniform(0.84, 0.9))
    gem_side, gem_top = (6, 5, 5, 4), (7, 6, 6, 5)
    for P in gems:
        # racimo de prismas de topacio: uno grande en la pieza y una corona de prismas más bajos
        c = centroid(P)
        c = (max(-0.95, min(0.95, c[0])), max(-0.95, min(0.95, c[1])))
        prism(b, rnd, c[0], c[1], 0.3, MAX_H - 0.09, gem_side, gem_top)
        rot = rnd.uniform(0, 2 * math.pi)
        for k in range(5):
            a = rot + k * 2 * math.pi / 5 + rnd.uniform(-0.2, 0.2)
            r = rnd.uniform(0.13, 0.18)
            d = 0.3 + r + 0.02
            prism(b, rnd, c[0] + d * math.cos(a), c[1] + d * math.sin(a), r, rnd.uniform(0.08, 0.14), gem_side, gem_top)
    # esquirlas prismáticas sueltas cruzando juntas de las placas
    for _ in range(2):
        a = rnd.uniform(0, math.pi)
        b.shard(rnd.uniform(-0.7, 0.7), rnd.uniform(-0.7, 0.7), 0.7, 0.3, a, MAX_H - 0.03, 0.17, 0.1, gem_side)


def face_solar_ruby(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 1, rnd, jitter=True)  # roca de forja facetada
    rock_side, rock_top = (0, 1, 2, 2), (0, 0, 1, 1)
    bronze = (3, 3, 3, 3)
    # marco biselado de bronce: cuatro barras gruesas con las puntas en chaflán, una por orilla
    w, e = 0.26, HALF - 0.04
    for k in range(4):
        Q = turn([(-e + w, e - w), (e - w, e - w), (e, e), (-e, e)], k)
        b.slab(ccw(Q), [0.09] * 4, 0.1, 0, 3, bronze, bronze, top_scale=0.9)
    # bloques de roca de forja en las esquinas, sobre el marco
    for k in range(4):
        ca, cb = turn([(1.0, 1.0)], k)[0]
        P = poly(0.27, 4, math.pi / 4 + rnd.uniform(-0.2, 0.2), ca, cb)
        b.slab(ccw(P), [0.13] * 4, 0.16, 0.03, 2, rock_side, rock_top, top_scale=0.8)
    # racimo de rubí desde el centro: un prisma grande y una corona de prismas más bajos
    ruby_side, ruby_top = (6, 5, 5, 4), (7, 6, 6, 5)
    prism(b, rnd, rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08), 0.34, MAX_H - 0.08, ruby_side, ruby_top)
    rot = rnd.uniform(0, 2 * math.pi)
    for i in range(6):
        a = rot + i * math.pi / 3 + rnd.uniform(-0.15, 0.15)
        r = rnd.uniform(0.17, 0.23)
        d = 0.34 + r + rnd.uniform(0.02, 0.1)
        prism(b, rnd, d * math.cos(a), d * math.sin(a), r, rnd.uniform(0.1, 0.17), ruby_side, ruby_top)
    for i in range(3):
        a = rot + (i * 2 + 1) * math.pi / 3 + rnd.uniform(-0.2, 0.2)
        prism(b, rnd, 0.95 * math.cos(a), 0.95 * math.sin(a), rnd.uniform(0.11, 0.14), rnd.uniform(0.07, 0.1),
              ruby_side, ruby_top)


def star(r_out, r_in, k, rot):
    return [((r_out if i % 2 == 0 else r_in) * math.cos(rot + i * math.pi / k),
             (r_out if i % 2 == 0 else r_in) * math.sin(rot + i * math.pi / k)) for i in range(2 * k)]


def face_stellar_core(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 4)  # aberturas: el corazón estelar brilla
    armor_side, armor_top = (0, 1, 1, 1), (0, 0, 1, 1)
    gold, gold_dark = (2, 2, 3, 3), (2, 3, 3, 3)
    rot = rnd.uniform(0, math.pi / 4)
    # aro de oro, estrella de ocho puntas y núcleo octogonal incandescente
    b.slab(poly(0.78, 8, rot + math.pi / 8), [0.05] * 8, 0.055, 0, 3, gold_dark, gold, top_scale=0.95)
    b.slab(star(0.98, 0.42, 8, rot), [0.1] * 16, 0.16, 0.04, 4, (5, 5, 4, 4), (6, 5, 5, 4), top_scale=0.92)
    b.slab(poly(0.4, 8, rot), [0.16] * 8, MAX_H - 0.004, 0.05, 5, (6, 7, 6, 6), (7, 7, 6, 6), top_scale=0.55)
    # placas angulares de armadura en las esquinas, con borde de oro abajo y un tachón dorado
    for k in range(4):
        P = [(1.08 + rnd.uniform(-0.06, 0.04), HALF - 0.05), (0.72 + rnd.uniform(-0.05, 0.05), HALF - 0.05),
             (0.92 + rnd.uniform(-0.04, 0.04), 0.92 + rnd.uniform(-0.04, 0.04)),
             (HALF - 0.05, 0.72 + rnd.uniform(-0.05, 0.05)), (HALF - 0.05, 1.08 + rnd.uniform(-0.06, 0.04)),
             (HALF - 0.05, HALF - 0.05)]
        Q = ccw(turn(P, k))
        h = rnd.uniform(0.16, 0.19)
        b.slab(Q, [h] * len(Q), min(MAX_H - 0.01, h + 0.035), 0.06, 2, armor_side, armor_top, top_scale=0.86)
        ca, cb = turn([(1.22, 1.22)], k)[0]
        spike(b, ca, cb, 0.13, MAX_H - 0.005, k * math.pi / 2 + math.pi / 4, gold)
    # placas de oro a mitad de cada orilla, como forja celestial, sin cerrar las aberturas
    for k in range(4):
        Q = turn([(-0.2, HALF - 0.05), (0.2, HALF - 0.05), (0.12, HALF - 0.28), (-0.12, HALF - 0.28)], k)
        b.slab(ccw(Q), [0.09] * 4, 0.12, 0.03, 3, gold, gold, top_scale=0.85)


FACE = {'topacio': face_topaz, 'rubi': face_solar_ruby, 'estelar': face_stellar_core}


def main():
    pal, mask = images()
    col = bpy.data.collections["Bloques"]
    specs = [("Block_Topaz", 'topacio', 101, 194),
             ("Block_SolarRuby", 'rubi', 102, 200),
             ("Block_StellarCore", 'estelar', 103, 206)]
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
