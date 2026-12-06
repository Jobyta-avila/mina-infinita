"""Kit de decoración del spawn (campamento minero en un cañón) en modelos.blend:
Env_MinecartLoaded, Env_RailStraight, Env_Barrel, Env_SupplyCrate, Env_FencePost, Env_FenceSegment,
Env_CliffWall_Wide, Env_CliffWall_Ledge, Env_CliffWall_Corner y Env_PineTree, más PaletaEntorno.png (colores) y MascaraEntorno.png
(máscara de emisión: cristales y farol).

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-entorno.py", encoding="utf-8").read())
Para exportar cada prop a assets/models/<nombre>.fbx, antes definir EXPORT_ENTORNO = True.

Mismas reglas que tools/blender-props.py (de donde salen Kit, box, cyl y los biseles):
- 1 unidad = 1 stud. Eje Z hacia arriba; el frente de cada prop mira a -Y.
- Cada prop es UN objeto con el origen en el centro de su base (Z = 0 en el suelo) y escala 1.
- Los colores salen de PaletaEntorno.png (128x48, celdas de 16x16); cada pieza tiene su UV en el centro de una celda.
- En Roblox: SurfaceAppearance con ColorMap = PaletaEntorno y EmissiveMaskContent = MascaraEntorno.

Medidas que encajan entre sí:
- Env_RailStraight mide 6 de largo (eje Y), traviesas cada 1.2: se encadenan cada 6 studs. Rieles en x = ±1.0,
  parte de arriba del riel a z = 0.5.
- Env_MinecartLoaded tiene las ruedas en x = ±1.0: sobre la vía va 0.5 más arriba.
- Env_FenceSegment mide 6 entre centros de poste: los Env_FencePost van cada 6 studs a lo largo de X.
"""
import bpy, bmesh, math, os, random
from mathutils import Matrix, Vector

_TOOLS = os.path.normpath(os.path.join(os.path.dirname(bpy.data.filepath), "..", "..", "tools"))
_src = open(os.path.join(_TOOLS, "blender-props.py"), encoding="utf-8").read().replace("RESULT = main()", "")
exec(_src, globals())  # Kit, rot_matrix, rivets, material... sin construir los props del spawn

EXPORT = globals().get("EXPORT_ENTORNO", False)

# --- Paleta: las dos filas de PaletaProps + una fila de entorno ---------------------------------
ENV = [(92, 156, 84), (52, 118, 66), (30, 80, 48),       # pino: claro, medio, oscuro
       (196, 146, 104), (164, 112, 76), (124, 82, 56),   # roca del cañón: clara, media, oscura
       (104, 70, 44), (92, 60, 42)]                       # corteza, roca muy oscura
C.update({'pine_l': ('e', 0), 'pine': ('e', 1), 'pine_d': ('e', 2),
          'rock_l': ('e', 3), 'rock_m': ('e', 4), 'rock_d': ('e', 5),
          'bark': ('e', 6), 'rock_x': ('e', 7)})
GLOW_CELLS = {('b', 0), ('b', 2), ('b', 4), ('b', 6)}     # dorado, morado, verde y luz de farol brillan


def uv_of(color):  # reemplaza la de blender-props: 3 filas
    row, i = C[color]
    return ((i + 0.5) / 8, {'t': 5 / 6, 'b': 0.5, 'e': 1 / 6}[row])


def write_png(name, rows):
    """rows = [fila de arriba, fila del medio, fila de abajo], 8 colores 0..1 cada una."""
    W, H = 128, 48
    img = bpy.data.images.get(name) or bpy.data.images.new(name, W, H, alpha=True)
    if tuple(img.size) != (W, H):
        img.scale(W, H)
    px = [0.0] * (W * H * 4)
    for y in range(H):
        row = rows[2 - y // 16]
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
    pal = write_png("PaletaEntorno", [to01(TOP), to01(BOT), to01(ENV)])
    m = lambda row: [((1, 1, 1) if (row, i) in GLOW_CELLS else (0, 0, 0)) for i in range(8)]
    mask = write_png("MascaraEntorno", [m('t'), m('b'), m('e')])
    return pal, mask


def env_material(pal, mask):
    m = bpy.data.materials.get("Entorno_Mat") or bpy.data.materials.new("Entorno_Mat")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    out.location = (300, 0)
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image, tex.interpolation, tex.location = pal, 'Closest', (-500, 100)
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    emit = bsdf.inputs.get('Emission Color') or bsdf.inputs.get('Emission')
    nt.links.new(tex.outputs['Color'], emit)
    mtex = nt.nodes.new('ShaderNodeTexImage')
    mtex.image, mtex.interpolation, mtex.location = mask, 'Closest', (-500, -200)
    mul = nt.nodes.new('ShaderNodeMath')
    mul.operation, mul.location = 'MULTIPLY', (-150, -200)
    mul.inputs[1].default_value = 3.0
    nt.links.new(mtex.outputs['Color'], mul.inputs[0])
    nt.links.new(mul.outputs['Value'], bsdf.inputs['Emission Strength'])
    bsdf.inputs['Roughness'].default_value = 0.85
    return m


# --- Piezas -------------------------------------------------------------------------------------
def crystal(k, base, r, h, color, rot=(0, 0, 0), segs=6, spin=0.0):
    """Cristal: prisma con punta, inclinado `rot`."""
    body = h * 0.7
    k.cyl(base, r, body, color, segs=segs, rot=rot, spin=spin)
    tip = Vector(base) + rot_matrix(rot).to_3x3() @ Vector((0, 0, body))
    k.cyl(tuple(tip), r, h - body, color, r2=0.001, segs=segs, rot=rot, spin=spin)


def slab(k, rng, x0, x1, yf, yb, z0, h, color, M, slope=0.0, lean=(0.15, 0.45), bevel=0.14):
    """Estrato de roca: planta irregular (frente quebrado en 2-3 tramos), frente y costados inclinados
    hacia atrás al subir, tapa plana (o en diagonal con `slope`) y aristas de arriba biseladas.
    x0..x1 a lo ancho, yf = frente (-Y), yb = fondo; todo pasa por la matriz M (para girar alas)."""
    bm = k.bm
    before = set(bm.faces)
    nf = rng.randint(1, 2)
    front = [(x0, yf + rng.uniform(-0.25, 0.25))]
    for i in range(nf):
        t = (i + 1) / (nf + 1) + rng.uniform(-0.08, 0.08)
        front.append((x0 + (x1 - x0) * t, yf + rng.uniform(-0.45, 0.35)))
    front.append((x1, yf + rng.uniform(-0.25, 0.25)))
    foot = front + [(x1, yb), (x0, yb)]
    nfront = len(front)
    side_in = rng.uniform(0.1, 0.35)
    xc = (x0 + x1) / 2
    top = []
    for j, (x, y) in enumerate(foot):
        if j < nfront:  # el frente se inclina hacia atrás
            y = y + h * rng.uniform(*lean)
        if j in (0, len(foot) - 1):
            x += side_in
        elif j in (nfront - 1, nfront):
            x -= side_in
        top.append((x, y))
    zt = lambda x: z0 + h + slope * (x - xc)
    vb = [bm.verts.new(M @ Vector((x, y, z0))) for x, y in foot]
    vt = [bm.verts.new(M @ Vector((x, y, zt(x)))) for x, y in top]
    n = len(foot)
    bm.faces.new(list(reversed(vb)))
    bm.faces.new(vt)
    for i in range(n):
        bm.faces.new((vb[i], vb[(i + 1) % n], vt[(i + 1) % n], vt[i]))
    if bevel > 0:
        edges = [e for e in bm.edges if e.verts[0] in vt and e.verts[1] in vt]
        bmesh.ops.bevel(bm, geom=edges, offset=min(bevel, h * 0.25), segments=1, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
    k._paint(before, color)


def hang_lantern(k, x, y, z):
    """Farol colgante con la base en z; luz con núcleo brillante (celda 'glow' en la máscara)."""
    k.box((x, y, z + 0.08), (0.62, 0.62, 0.16), 'metal_d', bevel=0.03)
    k.box((x, y, z + 0.45), (0.5, 0.5, 0.6), 'glow', bevel=0.03)
    for dx in (-0.27, 0.27):
        for dy in (-0.27, 0.27):
            k.box((x + dx, y + dy, z + 0.45), (0.08, 0.08, 0.62), 'metal', bevel=0)
    k.cyl((x, y, z + 0.75), 0.48, 0.35, 'metal_d', r2=0.08, segs=4, spin=45)
    k.box((x, y, z + 1.2), (0.1, 0.1, 0.5), 'metal_d', bevel=0)                  # cadena


# --- Props --------------------------------------------------------------------------------------
def minecart():
    k = Kit()
    rng = random.Random(81)
    for x in (-1.0, 1.0):                                                          # ruedas sobre los rieles
        for y in (-1.15, 1.15):
            k.cyl((x - 0.16, y, 0.45), 0.45, 0.32, 'metal_d', segs=8, rot=(0, 90, 0), spin=22.5)
            k.cyl((x - 0.2, y, 0.45), 0.18, 0.4, 'metal', segs=6, rot=(0, 90, 0))
    for y in (-1.15, 1.15):                                                        # ejes
        k.box((0, y, 0.45), (1.7, 0.16, 0.16), 'metal_d', bevel=0)
    k.box((0, 0, 0.8), (2.2, 3.4, 0.3), 'metal_d', bevel=0.05)                    # chasis
    k.box((0, 0, 1.75), (2.6, 3.8, 1.6), 'wood_m', bevel=0.12)                    # caja
    for z in (1.3, 1.95):                                                          # juntas de tablas
        k.box((0, 0, z), (2.66, 3.86, 0.06), 'wood_d', bevel=0)
    for sx in (-1, 1):                                                             # esquineros de metal
        for sy in (-1, 1):
            k.box((sx * 1.27, sy * 1.87, 1.75), (0.22, 0.22, 1.7), 'metal_d', bevel=0.03)
    for y in (-1.92, 1.92):                                                        # borde de arriba
        k.box((0, y, 2.6), (2.8, 0.24, 0.24), 'metal', bevel=0.04)
    for x in (-1.32, 1.32):
        k.box((x, 0, 2.6), (0.24, 4.0, 0.24), 'metal', bevel=0.04)
    for y in (-1.97, 1.97):                                                        # banda central y remaches
        k.box((0, y, 1.6), (2.2, 0.08, 0.28), 'metal_d', bevel=0)
        rivets(k, [(x, y * 1.01, 1.6) for x in (-0.8, 0, 0.8)], s=0.16)
    for i in range(9):                                                             # carga de rocas
        x, y = rng.uniform(-0.75, 0.75), rng.uniform(-1.3, 1.3)
        s = rng.uniform(0.8, 1.15)
        k.box((x, y, 2.55 + s * 0.25), (s, s * rng.uniform(0.8, 1.1), s * 0.75),
              rng.choice(('stone_m', 'stone_l', 'stone_d')), bevel=0.12,
              rot=(rng.uniform(-20, 20), rng.uniform(-20, 20), rng.uniform(0, 90)))
    gems = [((-0.4, -0.7, 2.9), 0.32, 1.5, 'purple', (-14, -10, 0)),
            ((0.45, -0.95, 2.85), 0.24, 1.1, 'gold', (16, 8, 0)),
            ((0.1, 0.2, 3.0), 0.36, 1.8, 'green', (4, 12, 0)),
            ((-0.55, 0.9, 2.85), 0.26, 1.2, 'gold', (-10, 18, 0)),
            ((0.55, 0.8, 2.9), 0.3, 1.4, 'purple', (14, 6, 0)),
            ((-0.05, -1.35, 2.8), 0.2, 0.9, 'green', (0, -22, 0))]
    for base, r, h, col, rot in gems:
        crystal(k, base, r, h, col, rot=rot, segs=6, spin=rng.uniform(0, 60))
    return k


def rail_straight():
    k = Kit()
    for y in (-2.4, -1.2, 0.0, 1.2, 2.4):                                          # traviesas
        k.box((0, y, 0.125), (3.0, 0.6, 0.25), 'wood_d', bevel=0.06)
        for x in (-1.25, -0.75, 0.75, 1.25):                                       # clavos
            k.box((x, y, 0.28), (0.12, 0.12, 0.08), 'metal_d', bevel=0)
    for x in (-1.0, 1.0):                                                          # rieles: 6 exactos
        k.box((x, 0, 0.29), (0.36, 6.0, 0.08), 'metal_d', bevel=0)
        k.box((x, 0, 0.415), (0.24, 6.0, 0.17), 'metal', bevel=0)
    return k


def barrel():
    k = Kit()
    S = 10
    k.cyl((0, 0, 0), 0.95, 1.5, 'wood_m', r2=1.12, segs=S, spin=18)               # duelas (cada cara es una)
    k.cyl((0, 0, 1.5), 1.12, 1.5, 'wood_m', r2=0.95, segs=S, spin=18)
    k.cyl((0, 0, 2.9), 0.82, 0.16, 'wood_l', segs=S, spin=18)                     # tapa
    for z, r in ((0.45, 1.03), (2.25, 1.06)):                                     # aros con remaches
        k.cyl((0, 0, z), r + 0.06, 0.28, 'metal_d', segs=S, spin=18)
        pts = [(math.cos(a) * (r + 0.1), math.sin(a) * (r + 0.1), z + 0.14)
               for a in (math.radians(18 + 36 * i) for i in range(0, 10, 2))]
        for p in pts:
            k.box(p, (0.15, 0.15, 0.15), 'metal', bevel=0.03)
    return k


def supply_crate():
    k = Kit()
    k.box((0, 0, 1.5), (2.8, 2.8, 2.8), 'wood_m', bevel=0.05)                     # cuerpo
    for z in (1.05, 1.95):                                                         # juntas de tablas
        k.box((0, 0, z), (2.86, 2.86, 0.05), 'wood_d', bevel=0)
    t = 0.38                                                                       # marco biselado (12 aristas)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box((sx * 1.31, sy * 1.31, 1.5), (t, t, 3.0), 'wood_d', bevel=0.08)
    for z in (0.19, 2.81):
        for s in (-1, 1):
            k.box((0, s * 1.31, z), (3.0, t, t), 'wood_d', bevel=0.08)
            k.box((s * 1.31, 0, z), (t, 3.0, t), 'wood_d', bevel=0.08)
    for s in (-1, 1):                                                              # tablas diagonales
        k.box((0, s * 1.47, 1.5), (3.05, 0.14, 0.42), 'wood_l', bevel=0.05, rot=(0, s * 45, 0))
        k.box((s * 1.47, 0, 1.5), (0.14, 3.05, 0.42), 'wood_l', bevel=0.05, rot=(s * 45, 0, 0))
    k.box((0, 0, 3.0), (2.4, 0.42, 0.12), 'wood_l', bevel=0.04, rot=(0, 0, 45))   # tapa en cruz
    k.box((0, 0, 3.0), (2.4, 0.42, 0.12), 'wood_l', bevel=0.04, rot=(0, 0, -45))
    rivets(k, [(sx * 1.31, -1.52, z) for sx in (-1, 1) for z in (0.19, 2.81)], s=0.16)
    return k


def fence_post():
    k = Kit()
    k.box((0, 0, 0.45), (1.3, 1.3, 0.9), 'stone_m', bevel=0.12)                   # zócalo de piedra
    k.box((0, 0, 0.95), (1.45, 1.45, 0.2), 'stone_l', bevel=0.06)
    k.box((0, 0, 3.1), (0.75, 0.75, 4.2), 'wood_m', bevel=0.08)                   # poste
    k.box((0, 0, 3.0), (0.85, 0.85, 0.2), 'metal_d', bevel=0.03)                  # abrazadera
    k.box((0, 0, 5.35), (1.05, 1.05, 0.3), 'wood_d', bevel=0.06)                  # remate
    k.cyl((0, 0, 5.5), 0.55, 0.35, 'wood_d', r2=0.12, segs=4, spin=45)
    k.box((0, -0.65, 4.9), (0.18, 1.3, 0.18), 'metal_d', bevel=0)                 # brazo hacia el frente (-Y)
    k.box((0, -0.1, 4.6), (0.14, 0.14, 0.6), 'metal_d', bevel=0, rot=(-40, 0, 0)) # escuadra
    hang_lantern(k, 0, -1.2, 3.55)
    return k


def fence_segment():
    k = Kit()
    for z in (1.7, 3.2):                                                           # dos barandas de 6
        k.box((0, 0, z), (6.0, 0.3, 0.42), 'wood_m', bevel=0.07)
    k.box((0, 0.05, 2.45), (5.6, 0.22, 0.34), 'wood_d', bevel=0.05, rot=(0, -15.5, 0))  # diagonal
    k.box((0, 0, 2.45), (0.34, 0.26, 1.9), 'wood_l', bevel=0.05)                  # montante central
    rivets(k, [(x, -0.19, z) for x in (-1.6, 1.6) for z in (1.7, 3.2)], s=0.14)
    return k


def cliff_strip(k, rng, xa, xb, depth, height, M=Matrix.Identity(4), cornice_at=None, overhang=0.0):
    """Tramo de acantilado entre x = xa..xb, frente a -Y: base ancha, estratos horizontales que
    avanzan o se hunden, cornisas claras que sobresalen y una cima quebrada (tramos sueltos, en diagonal)."""
    width = xb - xa
    yb = depth / 2
    front0 = -depth / 2
    # base: escalón ancho y bajo
    slab(k, rng, xa - 0.4, xb + 0.4, front0 - 0.8, yb, 0.0, 0.9, 'rock_d', M, lean=(0.3, 0.6))
    z, prev_front, layer = 0.9, front0 - 0.2, 0
    shade = ('rock_m', 'rock_d')
    while z < height - 1.2:
        frac = z / height
        top_band = frac > 0.68
        if cornice_at is not None and abs(z - cornice_at) < 1.2:          # gran cornisa con hueco debajo
            slab(k, rng, xa + 0.3, xb - 0.3, prev_front - overhang, yb, z, 0.9, 'rock_l', M, lean=(0.05, 0.15))
            z += 0.9
            cornice_at = None
            continue
        if layer > 0 and rng.random() < 0.3:                              # cornisa fina
            slab(k, rng, xa + rng.uniform(0, 1.5), xb - rng.uniform(0, 1.5), prev_front - 0.45, yb, z,
                 0.45, 'rock_l', M, lean=(0.05, 0.2), bevel=0.1)
            z += 0.45
        h = rng.uniform(1.5, 2.6)
        recess = frac * depth * 0.42
        last = z + h >= height - 1.2
        # partir la capa en bloques anchos (>= ~3.5), cada uno más adelantado o más hundido
        n = max(1, min(3, int(width / 3.5)))
        n = rng.randint(max(1, n - 1), n)
        edges = [0.0] + [(i + rng.uniform(-0.15, 0.15)) / n for i in range(1, n)] + [1.0]
        inset = width * 0.2 * max(0.0, frac - 0.55) / 0.45                 # arriba se angosta
        lo, hi = xa + inset * rng.uniform(0.3, 1.0), xb - inset * rng.uniform(0.3, 1.0)
        color = shade[layer % 2]                                           # un tono por estrato
        fronts = []
        for i in range(n):
            x0 = lo + (hi - lo) * edges[i] - 0.15
            x1 = lo + (hi - lo) * edges[i + 1] + 0.15
            if last and n > 1 and rng.random() < 0.35:                    # hueco solo en la última capa
                continue
            yf = front0 + recess + rng.uniform(-0.7, 0.7)
            # nunca más bajo que h (la capa de arriba se apoya en z + h); la diagonal solo en la última
            hh = h * (rng.uniform(1.0, 1.35) if top_band else rng.uniform(1.0, 1.1))
            slope = rng.uniform(-0.22, 0.22) if last else 0.0
            if slope:
                hh += abs(slope) * (x1 - x0) / 2
            slab(k, rng, x0, x1, yf, yb, z, hh, color if rng.random() < 0.85 else 'rock_d', M, slope=slope)
            fronts.append(yf)
        prev_front = sum(fronts) / len(fronts) if fronts else prev_front
        z += h
        layer += 1


def cliff_wide():
    """Tramo ancho: 16 de ancho, ~14 de alto."""
    k = Kit()
    cliff_strip(k, random.Random(201), -8.0, 8.0, 7.0, 14.0)
    return k


def cliff_ledge():
    """Tramo con una gran cornisa a media altura que sobresale sobre una capa hundida."""
    k = Kit()
    cliff_strip(k, random.Random(202), -6.0, 6.0, 7.5, 16.0, cornice_at=7.0, overhang=1.6)
    return k


def cliff_corner():
    """Esquina interior en L: un ala mira a -Y (a lo largo de +X) y otra mira a +X (a lo largo de -Y).
    El origen queda en el rincón: va en la esquina del spawn con la plaza hacia +X / -Y."""
    k = Kit()
    rng = random.Random(203)
    cliff_strip(k, rng, -3.0, 11.0, 7.0, 15.0)
    cliff_strip(k, rng, -11.0, 3.0, 7.0, 13.0, M=Matrix.Rotation(math.radians(90), 4, 'Z'))
    return k


def pine_tree():
    k = Kit()
    rng = random.Random(91)
    s = 1.2                                                                        # ~11.5 studs de alto
    k.cyl((0, 0, 0), 0.6 * s, 2.6 * s, 'bark', r2=0.42 * s, segs=6)               # tronco
    k.cyl((0, 0, 0), 0.75 * s, 0.3 * s, 'bark', r2=0.6 * s, segs=6)               # raíz
    for z, r, h, col, top in ((2.0, 3.1, 3.4, 'pine_d', 0.45), (4.3, 2.5, 3.0, 'pine', 0.35),
                              (6.4, 1.8, 3.2, 'pine_l', 0.001)):
        k.cyl((0, 0, z * s), r * s, h * s, col, r2=top * s, segs=7, spin=rng.uniform(0, 51))
    return k


SPECS = [("Env_MinecartLoaded", minecart), ("Env_RailStraight", rail_straight),
         ("Env_Barrel", barrel), ("Env_SupplyCrate", supply_crate),
         ("Env_FencePost", fence_post), ("Env_FenceSegment", fence_segment),
         ("Env_CliffWall_Wide", cliff_wide), ("Env_CliffWall_Ledge", cliff_ledge),
         ("Env_CliffWall_Corner", cliff_corner),
         ("Env_PineTree", pine_tree)]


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
    mat = env_material(pal, mask)
    col = bpy.data.collections.get("Entorno")
    if not col:
        col = bpy.data.collections.new("Entorno")
        bpy.data.collections["MinaIncremental"].children.link(col)
    out, x = {}, 0.0
    for name, fn in SPECS:
        me = fn().finish(name)
        me.materials.clear()
        me.materials.append(mat)
        ob = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
        ob.data = me
        if ob.name not in col.objects:
            col.objects.link(ob)
        co = [v.co for v in me.vertices]
        lo = [min(c[i] for c in co) for i in range(3)]
        hi = [max(c[i] for c in co) for i in range(3)]
        x += -lo[0]
        ob.location = (x, 60, 0)
        ob.rotation_euler = (0, 0, 0)
        ob.scale = (1, 1, 1)
        x += hi[0] + 3.0
        info = {"size": [round(hi[i] - lo[i], 2) for i in range(3)],
                "minZ": round(lo[2], 2), "tris": sum(len(p.vertices) - 2 for p in me.polygons)}
        if EXPORT:
            info["fbx"] = export(ob)
        out[name] = info
    return out


RESULT = main()
