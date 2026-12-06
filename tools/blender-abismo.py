"""Genera los bloques del Pozo 8 (Abismo del Vacío) en modelos.blend: Block_Shadowstone (Sombrita), Block_DarkAmethyst
(Amatista Oscura) y Block_DarkMatter (Materia Oscura), más PaletaAbismo.png (colores), MascaraAbismo.png (máscara de
emisión), RugosidadAbismo.png (RoughnessMap) y MetalAbismo.png (MetalnessMap).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-abismo.py", encoding="utf-8").read())

Reutiliza el molde de tools/blender-radiactiva.py (se hace exec sin `RESULT = main()`): cubo de 4x4x4 con chaflán y marco,
panel hundido en cada cara, origen en el centro y nada fuera de la caja. Nada de tubos ni tiras: todo el relieve es volumen
que sale del fondo del panel.
  Sombrita: placas angulares de roca abisal negro mate, biseladas y separadas por grietas hundidas; el fondo del panel,
    a la vista en las grietas, brilla en violeta profundo.
  Amatista Oscura: roca abisal facetada de la que salen prismas hexagonales afilados y esquirlas facetadas de amatista
    sombría (un racimo grande y uno chico por cara), con aristas marcadas por el tono de cada faceta.
  Materia Oscura: núcleo facetado de energía del vacío (pirámide octogonal) sobre un aro magenta, rodeado por cuatro
    fragmentos gruesos de corteza abisal en las esquinas, con picos angulares; entre ellos, aberturas amplias que brillan.
Paleta 128x64 (4 filas de 8 casillas de 16x16): fila 0 marco; filas 1-3 sombrita, amatista oscura, materia oscura.
  Sombrita: 0-3 roca abisal (de iluminada a muy oscura), 4-7 violeta (de profundo a destello).
  Amatista Oscura: 0-3 roca abisal, 4-7 amatista (de sombra a arista clara).
  Materia Oscura: 0-2 corteza carbón, 3 magenta del borde, 4 violeta del fondo, 5-7 núcleo púrpura neón (a destello).
Una sola malla y un material por bloque (en Roblox es una sola MeshPart): las zonas se separan con los mapas de la
SurfaceAppearance. El brillo (efecto Neon) va en la máscara de emisión; el aspecto de vidrio de los cristales, con el
RoughnessMap casi liso; la roca queda mate. Con EXPORT = True escribe assets/models/<nombre>.fbx.
"""
import bpy, os, math, random
from mathutils import Vector

_TOOLS = os.path.normpath(os.path.join(os.path.dirname(bpy.data.filepath), "..", "..", "tools"))
_src = open(os.path.join(_TOOLS, "blender-radiactiva.py"), encoding="utf-8").read().replace("RESULT = main()", "")
exec(_src, globals())  # S, HALF, MAX_H, Builder, slab/shard, partition, inset, poly, chamfer, turn, material, export...

EXPORT = globals().get("EXPORT_ABISMO", False)

ROWS = {
    'sombrita': [(44, 44, 54), (30, 30, 37), hexc('#121216'), (9, 9, 11),
                 (52, 18, 112), hexc('#6D28D9'), hexc('#7C3AED'), (200, 176, 255)],
    'amatista': [(38, 36, 46), (24, 23, 30), hexc('#0F0E13'), (7, 7, 9),
                 (40, 12, 92), hexc('#4C1D95'), (112, 72, 214), hexc('#8B5CF6')],
    'materia': [(36, 34, 42), (20, 19, 24), hexc('#0B0B0E'), hexc('#C026D3'),
                (70, 22, 120), hexc('#A855F7'), hexc('#E879F9'), (252, 226, 255)],
}
ROW = {'sombrita': 1, 'amatista': 2, 'materia': 3}
MASKS = {'sombrita': [0, 0, 0, 0, 0.55, 0.9, 1.0, 1.0],
         'amatista': [0, 0, 0, 0, 0.1, 0.18, 0.28, 0.4],  # el cristal apenas brilla: es vidrio, no neón
         'materia': [0, 0, 0, 0.85, 0.6, 1.0, 1.0, 1.0]}


def images():
    to01 = lambda cs: [(r / 255, g / 255, b / 255) for r, g, b in cs]
    order = ('sombrita', 'amatista', 'materia')
    pal = write_png("PaletaAbismo", [to01(FRAME + FRAME)] + [to01(ROWS[m]) for m in order])
    g = lambda vals: [(x, x, x) for x in vals]
    mask = write_png("MascaraAbismo", [g([0] * 8)] + [g(MASKS[m]) for m in order])
    # RoughnessMap: roca abisal mate, cristal casi liso (vidrio), núcleo y bordes lisos.
    write_png("RugosidadAbismo", [g([0.85] * 8), g([0.9] * 4 + [0.3, 0.2, 0.15, 0.1]),
                                  g([0.9] * 4 + [0.12, 0.08, 0.05, 0.04]),
                                  g([0.9, 0.9, 0.9, 0.2, 0.3, 0.1, 0.08, 0.05])])
    # MetalnessMap: nada es metal en el vacío (el marco sigue igual que en los otros pozos).
    write_png("MetalAbismo", [g([0] * 8), g([0] * 8), g([0] * 8), g([0] * 8)])
    return pal, mask


ROCK_SIDE, ROCK_TOP = (0, 1, 2, 3), (0, 1, 1, 2)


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


def face_shadowstone(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 5)  # el fondo brilla: se ve por las grietas
    pieces = chunky_partition(rnd, rnd.randint(4, 6))
    for P in pieces:
        Q = inset(ccw(P), 0.075) or inset(ccw(P), 0.045) or shrink(ccw(P), 0.9)  # la grieta entre placas
        h = rnd.uniform(0.13, 0.21)
        tilt = [h + rnd.uniform(-0.025, 0.025) for _ in Q]  # placas algo inclinadas, como roca partida
        b.slab(Q, tilt, min(MAX_H - 0.01, max(tilt) + rnd.uniform(0.0, 0.03)), 0.035, 4, ROCK_SIDE, ROCK_TOP,
               top_scale=rnd.uniform(0.82, 0.9))


def crystal(b, rnd, ca, cb, r, h):
    """Prisma hexagonal afilado de amatista: costados facetados y punta en pirámide."""
    h = min(h, MAX_H - 0.07)
    P = poly(r, 6, rnd.uniform(0, 1), ca, cb)
    if any(abs(x) > HALF - 0.04 or abs(y) > HALF - 0.04 for x, y in P):
        return  # se saldría del panel
    b.slab(P, [h] * 6, min(MAX_H - 0.004, h + r * 0.55), 0.03, 4,
           (7, 6, 5, 4), (7, 7, 6, 5), top_scale=0.78)


def face_dark_amethyst(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 1, rnd, jitter=True)  # roca abisal facetada
    # racimo grande, corrido del centro
    ang = rnd.uniform(0, 2 * math.pi)
    ca, cb = 0.38 * math.cos(ang), 0.38 * math.sin(ang)
    crystal(b, rnd, ca, cb, 0.46, 0.17)
    for i in range(6):
        a = ang + math.pi + (i - 2.5) * 0.6 + rnd.uniform(-0.1, 0.1)
        r = rnd.uniform(0.2, 0.27)
        d = 0.46 + r * 0.8
        crystal(b, rnd, ca + d * math.cos(a), cb + d * math.sin(a), r, rnd.uniform(0.1, 0.15))
    # racimo chico en la esquina opuesta
    oa, ob = -math.copysign(0.92, ca), -math.copysign(0.92, cb)
    crystal(b, rnd, oa, ob, 0.3, 0.15)
    for i in range(3):
        a = rnd.uniform(0, 2 * math.pi)
        crystal(b, rnd, oa + 0.42 * math.cos(a), ob + 0.42 * math.sin(a), rnd.uniform(0.15, 0.19), rnd.uniform(0.08, 0.12))
    # cristales sueltos en el resto del panel
    placed, tries = 0, 0
    while placed < 3 and tries < 40:
        tries += 1
        sa, sb = rnd.uniform(-1.25, 1.25), rnd.uniform(-1.25, 1.25)
        if math.hypot(sa - ca, sb - cb) < 1.25 or math.hypot(sa - oa, sb - ob) < 0.8:
            continue
        crystal(b, rnd, sa, sb, rnd.uniform(0.14, 0.2), rnd.uniform(0.08, 0.13))
        placed += 1


def face_dark_matter(bm, f, n, b, rnd):
    panel_floor(bm, f, n, b, 4)  # aberturas: el vacío brilla
    crust_side, crust_top = (0, 1, 2, 2), (0, 1, 1, 2)
    rot = rnd.uniform(0, math.pi / 4)
    # aro magenta (bordes interiores) y núcleo facetado de energía
    b.slab(poly(0.7, 8, rot), [0.06] * 8, 0.062, 0, 3, (3, 3, 3, 3), (3, 3, 3, 3), top_scale=0.94)
    b.slab(poly(0.54, 8, rot), [0.12] * 8, MAX_H - 0.004, 0.06, 5, (5, 6, 5, 6), (6, 7, 6, 6), top_scale=0.62)
    # cuatro fragmentos gruesos de corteza en las esquinas, irregulares, con borde magenta abajo
    for k in range(4):
        P = [(1.02 + rnd.uniform(-0.08, 0.05), HALF - 0.05), (0.62 + rnd.uniform(-0.06, 0.06), HALF - 0.05),
             (0.62 + rnd.uniform(-0.05, 0.08), 1.0 + rnd.uniform(-0.08, 0.04)),
             (1.0 + rnd.uniform(-0.04, 0.08), 0.62 + rnd.uniform(-0.05, 0.08)),
             (HALF - 0.05, 0.62 + rnd.uniform(-0.06, 0.06)), (HALF - 0.05, 1.02 + rnd.uniform(-0.08, 0.05)),
             (HALF - 0.05, HALF - 0.05)]
        Q = ccw(turn(P, k))
        h = rnd.uniform(0.17, 0.21)
        b.slab(Q, [h + rnd.uniform(-0.02, 0.02) for _ in Q], min(MAX_H - 0.01, h + 0.04), 0.045, 3,
               crust_side, crust_top, top_scale=0.85)
        # pico angular sobre el fragmento, apuntando a la esquina
        ca, cb = turn([(1.18, 1.18)], k)[0]
        spike(b, ca, cb, 0.17, MAX_H - 0.005, k * math.pi / 2 + rnd.uniform(-0.3, 0.3), crust_top)
    # astillas de corteza sueltas a mitad de cada orilla, dejando las aberturas amplias
    for k in range(4):
        a0 = rnd.uniform(-0.25, 0.05)
        Q = turn([(a0, HALF - 0.05), (a0 + 0.3, HALF - 0.05), (a0 + 0.22, HALF - 0.3), (a0 + 0.04, HALF - 0.26)], k)
        b.slab(ccw(Q), [0.1] * 4, 0.11, 0.03, 3, crust_side, crust_top, top_scale=0.85)


FACE = {'sombrita': face_shadowstone, 'amatista': face_dark_amethyst, 'materia': face_dark_matter}


def main():
    pal, mask = images()
    col = bpy.data.collections["Bloques"]
    specs = [("Block_Shadowstone", 'sombrita', 91, 176),
             ("Block_DarkAmethyst", 'amatista', 92, 182),
             ("Block_DarkMatter", 'materia', 93, 188)]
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
