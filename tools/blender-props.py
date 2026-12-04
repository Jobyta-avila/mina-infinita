"""Kit de props del spawn en modelos.blend: Prop_MineEntrance, Prop_SellStation, Prop_UpgradeStand,
Prop_SkinsStand y Prop_LeaderboardFrame; también Prop_Chest, Prop_WallLantern y Prop_MinerLamp.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-props.py", encoding="utf-8").read())

Reglas:
- 1 unidad = 1 stud (un personaje de Roblox mide ~5). Eje Z hacia arriba; el frente de cada prop mira a -Y.
- Cada prop es UN objeto con el origen en el centro de su base (Z = 0 en el suelo) y escala 1.
- Los colores salen de PaletaProps.png (128x32, celdas de 16x16): cada pieza tiene su UV en el centro de una celda.
"""
import bpy, bmesh, math, os
from mathutils import Matrix, Vector

# --- Paleta -------------------------------------------------------------------------------------
# Fila de arriba (v = 0.75): madera, piedra y metal. Fila de abajo (v = 0.25): acentos.
TOP = [(176, 122, 72), (140, 92, 52), (100, 64, 36),     # madera: clara, media, oscura
       (124, 124, 132), (90, 90, 100), (58, 60, 70),     # piedra: clara, media, oscura
       (156, 162, 172), (78, 82, 94)]                     # metal: claro, oscuro
BOT = [(236, 188, 70), (176, 124, 38),                    # dorado, dorado oscuro
       (150, 80, 200), (82, 42, 126),                     # morado, morado oscuro
       (70, 172, 92), (38, 108, 58),                      # verde, verde oscuro
       (255, 214, 120), (204, 172, 122)]                  # luz de farol, saco

C = {
    'wood_l': ('t', 0), 'wood_m': ('t', 1), 'wood_d': ('t', 2),
    'stone_l': ('t', 3), 'stone_m': ('t', 4), 'stone_d': ('t', 5),
    'metal': ('t', 6), 'metal_d': ('t', 7),
    'gold': ('b', 0), 'gold_d': ('b', 1), 'purple': ('b', 2), 'purple_d': ('b', 3),
    'green': ('b', 4), 'green_d': ('b', 5), 'glow': ('b', 6), 'sack': ('b', 7),
}


def palette():
    W, H = 128, 32
    img = bpy.data.images.get("PaletaProps") or bpy.data.images.new("PaletaProps", W, H, alpha=True)
    px = [0.0] * (W * H * 4)
    for y in range(H):
        row = BOT if y < H // 2 else TOP
        for x in range(W):
            r, g, b = row[x // 16]
            i = (y * W + x) * 4
            px[i:i + 4] = [r / 255, g / 255, b / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw = os.path.join(os.path.dirname(bpy.data.filepath), "PaletaProps.png")
    img.file_format = 'PNG'
    img.save()
    img.filepath = "//PaletaProps.png"
    return img


def uv_of(color):
    row, i = C[color]
    return ((i + 0.5) / 8, 0.75 if row == 't' else 0.25)


# --- Primitivas ---------------------------------------------------------------------------------
class Kit:
    """Arma un prop pieza por pieza en un solo bmesh; cada pieza recuerda su color."""

    def __init__(self):
        self.bm = bmesh.new()
        self.color = {}

    def _paint(self, before, color):
        for f in self.bm.faces:
            if f not in before:
                self.color[f] = color

    def box(self, center, size, color, bevel=0.08, rot=(0, 0, 0)):
        """Caja de tamaño `size` (x, y, z) centrada en `center`, girada `rot` (grados, XYZ), con aristas biseladas."""
        before = set(self.bm.faces)
        m = (Matrix.Translation(Vector(center)) @ rot_matrix(rot)
             @ Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        b = min(bevel, min(size) * 0.3)
        if b > 0.02:
            edges = list({e for v in res['verts'] for e in v.link_edges})
            bmesh.ops.bevel(self.bm, geom=edges, offset=b, segments=1, profile=0.5,
                            affect='EDGES', clamp_overlap=True)
        self._paint(before, color)

    def cyl(self, base, r1, h, color, r2=None, segs=8, rot=(0, 0, 0), spin=0.0):
        """Cilindro (o tronco de cono si r2 cambia) con la base en `base`, a lo largo de su Z local."""
        before = set(self.bm.faces)
        r2 = r1 if r2 is None else r2
        m = (Matrix.Translation(Vector(base)) @ rot_matrix(rot) @ Matrix.Translation((0, 0, h / 2))
             @ Matrix.Rotation(math.radians(spin), 4, 'Z'))
        bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=segs,
                              radius1=r1, radius2=max(r2, 0.0), depth=h, matrix=m)
        self._paint(before, color)

    def gem(self, center, r, h, color, segs=4):
        """Gema: dos pirámides unidas por la base."""
        cx, cy, cz = center
        self.cyl((cx, cy, cz), 0.001, h * 0.45, color, r2=r, segs=segs, spin=45)
        self.cyl((cx, cy, cz + h * 0.45), r, h * 0.55, color, r2=0.001, segs=segs, spin=45)

    def finish(self, name):
        bm = self.bm
        # Cada pieza es una malla cerrada: recalcular las normales las deja todas hacia afuera.
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        uvl = bm.loops.layers.uv.verify()
        for f in bm.faces:
            c = uv_of(self.color.get(f, 'stone_m'))
            for l in f.loops:
                l[uvl].uv = c
        me = bpy.data.meshes.get(name) or bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.update()
        return me


def rot_matrix(rot):
    rx, ry, rz = (math.radians(a) for a in rot)
    return (Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Rotation(rx, 4, 'X'))


# --- Piezas reutilizables -----------------------------------------------------------------------
def lantern(k, x, y, z, side):
    """Farol colgado de un brazo de metal que sale hacia `side` (+1 derecha, -1 izquierda)."""
    k.box((x - side * 0.45, y, z + 0.95), (0.9, 0.18, 0.18), 'metal_d', bevel=0)
    k.box((x, y, z + 0.75), (0.12, 0.12, 0.4), 'metal_d', bevel=0)
    k.box((x, y, z + 0.08), (0.62, 0.62, 0.16), 'metal_d', bevel=0.03)          # base
    k.box((x, y, z + 0.45), (0.5, 0.5, 0.6), 'glow', bevel=0.03)               # luz
    for dx in (-0.27, 0.27):
        for dy in (-0.27, 0.27):
            k.box((x + dx, y + dy, z + 0.45), (0.08, 0.08, 0.62), 'metal', bevel=0)
    k.cyl((x, y, z + 0.75), 0.48, 0.35, 'metal_d', r2=0.08, segs=4, spin=45)     # techito


def rivets(k, points, color='metal', s=0.22):
    for p in points:
        k.box(p, (s, s * 0.6, s), color, bevel=0.04)


def framed_sign(k, cx, y, z0, w, h, panel, frame, t=0.25):
    """Cartel enmarcado: panel plano y marco de 4 listones."""
    k.box((cx, y, z0 + h / 2), (w - 0.2, t * 0.6, h - 0.2), panel, bevel=0.03)
    f = 0.22
    k.box((cx, y - 0.02, z0 + f / 2), (w, t, f), frame, bevel=0.04)
    k.box((cx, y - 0.02, z0 + h - f / 2), (w, t, f), frame, bevel=0.04)
    k.box((cx - w / 2 + f / 2, y - 0.02, z0 + h / 2), (f, t, h), frame, bevel=0.04)
    k.box((cx + w / 2 - f / 2, y - 0.02, z0 + h / 2), (f, t, h), frame, bevel=0.04)


def pick(k, x, y, z):
    """Pico colgado (mango de madera, cabeza de metal)."""
    k.box((x, y, z), (0.16, 0.16, 1.7), 'wood_l', bevel=0.03)
    k.box((x, y, z + 0.75), (1.1, 0.18, 0.2), 'metal', bevel=0.05)
    k.cyl((x - 0.55, y, z + 0.75), 0.1, 0.25, 'metal', r2=0.01, segs=4, rot=(0, -90, 0))
    k.cyl((x + 0.55, y, z + 0.75), 0.1, 0.25, 'metal', r2=0.01, segs=4, rot=(0, 90, 0))


def hammer(k, x, y, z):
    k.box((x, y, z), (0.16, 0.16, 1.4), 'wood_m', bevel=0.03)
    k.box((x, y, z + 0.6), (0.6, 0.3, 0.32), 'metal_d', bevel=0.05)


def ingot(k, x, y, z, rot=0):
    k.cyl((x, y, z), 0.36, 0.24, 'gold', r2=0.26, segs=4, spin=45 + rot)


def sack(k, x, y, z, s=1.0):
    k.cyl((x, y, z), 0.5 * s, 0.75 * s, 'sack', r2=0.42 * s, segs=8)
    k.cyl((x, y, z + 0.75 * s), 0.42 * s, 0.22 * s, 'sack', r2=0.14 * s, segs=8)
    k.cyl((x, y, z + 0.97 * s), 0.16 * s, 0.1 * s, 'wood_d', segs=6)
    k.cyl((x, y, z + 1.07 * s), 0.16 * s, 0.14 * s, 'sack', r2=0.24 * s, segs=6)


# --- Props --------------------------------------------------------------------------------------
def mine_entrance():
    k = Kit()
    for s in (-1, 1):
        x = s * 4.8
        k.box((x, 0, 0.8), (2.4, 2.8, 1.6), 'stone_m', bevel=0.15)                 # base de piedra
        k.box((x, 0, 1.75), (2.7, 3.1, 0.3), 'stone_l', bevel=0.08)
        k.box((x, 0, 5.7), (1.2, 1.2, 7.6), 'wood_m', bevel=0.1)                  # poste
        k.box((x - s * 1.25, 0, 8.65), (0.5, 0.5, 2.4), 'wood_l', bevel=0.06, rot=(0, s * 45, 0))  # tornapunta
        for zz in (3.2, 7.6):                                                      # abrazaderas de metal
            k.box((x, 0, zz), (1.32, 1.32, 0.22), 'metal_d', bevel=0.03)
        lantern(k, x + s * 1.25, -0.25, 5.4, s)
    k.box((0, 0, 10.15), (12.4, 1.5, 1.3), 'wood_d', bevel=0.12)                  # travesaño
    k.box((0, -0.85, 10.15), (6.6, 0.3, 2.2), 'wood_l', bevel=0.06)               # tabla para el cartel
    rivets(k, [(sx * 3.0, -1.05, 10.15 + sz * 0.8) for sx in (-1, 1) for sz in (-1, 1)])
    for y in (-1.2, 0.0, 1.2):                                                     # durmientes
        k.box((0, y, 0.08), (2.6, 0.45, 0.16), 'wood_d', bevel=0.03)
    for x in (-0.75, 0.75):                                                        # rieles
        k.box((x, 0, 0.24), (0.16, 3.2, 0.16), 'metal', bevel=0)
    return k


def sell_station():
    k = Kit()
    k.box((0, 0, 0.25), (8.4, 5.0, 0.5), 'wood_d', bevel=0.1)                     # tarima
    k.box((0, -1.2, 1.8), (5.2, 1.4, 2.6), 'wood_m', bevel=0.1)                   # mostrador
    k.box((0, -1.2, 3.25), (5.6, 1.8, 0.3), 'wood_l', bevel=0.08)
    k.box((0, -1.92, 2.0), (3.2, 0.12, 1.3), 'green', bevel=0.03)                 # placa verde
    k.box((0, -1.95, 2.85), (5.3, 0.12, 0.22), 'gold', bevel=0.02)               # moldura dorada
    k.box((0, -1.95, 0.85), (5.3, 0.12, 0.22), 'gold', bevel=0.02)
    for s in (-1, 1):                                                              # postes del cartel
        k.box((s * 2.5, -0.35, 3.75), (0.3, 0.3, 6.5), 'wood_m', bevel=0.05)
    framed_sign(k, 0, -0.35, 5.6, 5.6, 1.5, 'green', 'gold')
    # vagoneta con mineral (derecha)
    cx, cy, cz = 3.0, -0.4, 0.5
    for dx in (-0.6, 0.6):
        for dy in (-0.55, 0.55):
            k.cyl((cx + dx, cy + dy + (0.12 if dy > 0 else -0.12), cz + 0.35), 0.35, 0.18, 'metal_d',
                  segs=8, rot=(90, 0, 0))
    k.box((cx, cy, cz + 0.42), (1.5, 1.2, 0.16), 'metal_d', bevel=0)
    k.cyl((cx, cy, cz + 0.5), 0.8, 1.1, 'metal', r2=1.05, segs=4, spin=45)         # tolva
    k.cyl((cx, cy, cz + 1.6), 1.1, 0.12, 'metal_d', segs=4, spin=45)               # borde
    for i, (dx, dy, c) in enumerate([(-0.3, -0.2, 'gold'), (0.3, 0.15, 'stone_l'), (0.0, 0.35, 'gold_d'),
                                      (0.35, -0.3, 'gold'), (-0.35, 0.3, 'stone_m')]):
        k.gem((cx + dx, cy + dy, cz + 1.45), 0.32, 0.6, c)
    # sacos (izquierda, atrás) y lingotes (izquierda, adelante)
    sack(k, -3.3, 0.9, 0.5, s=1.1)
    sack(k, -3.4, -0.3, 0.5, s=0.95)
    sack(k, -2.3, 1.5, 0.5, s=0.85)
    for dx, dy, dz in [(-0.4, 0, 0), (0.4, 0, 0), (-0.4, 0.45, 0), (0.4, 0.45, 0),
                       (0, 0.0, 0.24), (0, 0.45, 0.24), (0, 0.22, 0.48)]:
        ingot(k, -3.3 + dx, -1.85 + dy, 0.5 + dz)
    return k


def upgrade_stand():
    k = Kit()
    k.box((0, 0, 0.2), (8.4, 4.4, 0.4), 'wood_d', bevel=0.1)                      # tarima
    # mesa de trabajo
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.box((-1.0 + sx * 2.2, -0.5 + sy * 0.85, 1.5), (0.35, 0.35, 2.2), 'wood_m', bevel=0.05)
    k.box((-1.0, -0.5, 2.78), (5.0, 2.2, 0.35), 'wood_l', bevel=0.08)
    k.box((-1.0, -0.5, 1.0), (4.6, 1.9, 0.18), 'wood_m', bevel=0.04)              # repisa
    k.box((-1.0, -1.62, 2.55), (4.9, 0.1, 0.18), 'green', bevel=0.02)             # canto verde
    hammer(k, -2.0, -0.6, 3.05)                                                    # herramientas sobre la mesa
    ingot(k, -0.4, -0.7, 2.95)
    ingot(k, 0.2, -0.4, 2.95, rot=20)
    # tocón con yunque (derecha)
    k.cyl((3.0, -0.4, 0.4), 0.75, 1.5, 'wood_m', r2=0.7, segs=8)
    k.cyl((3.0, -0.4, 1.9), 0.7, 0.08, 'wood_l', segs=8)
    k.box((3.0, -0.4, 2.13), (0.9, 0.6, 0.3), 'metal_d', bevel=0.05)
    k.box((3.0, -0.4, 2.45), (0.45, 0.4, 0.35), 'metal_d', bevel=0.04)
    k.box((3.0, -0.4, 2.8), (1.3, 0.6, 0.35), 'metal', bevel=0.06)
    k.cyl((3.65, -0.4, 2.8), 0.22, 0.6, 'metal', r2=0.03, segs=6, rot=(0, 90, 0))   # cuerno
    # soporte de herramientas y cartel (atrás)
    for s in (-1, 1):
        k.box((s * 2.9, 1.6, 3.6), (0.35, 0.35, 6.4), 'wood_m', bevel=0.05)
    k.box((0, 1.6, 4.2), (6.2, 0.3, 0.3), 'wood_d', bevel=0.05)                   # barra
    pick(k, -1.8, 1.4, 3.2)
    hammer(k, -0.6, 1.4, 3.4)
    pick(k, 0.8, 1.4, 3.2)
    framed_sign(k, 0, 1.55, 5.3, 6.2, 1.5, 'green', 'gold')
    return k


def skins_stand():
    k = Kit()
    k.cyl((0, 0, 0), 2.7, 0.5, 'stone_d', r2=2.6, segs=8, spin=22.5)              # zócalo
    k.cyl((0, 0, 0.5), 2.25, 0.12, 'gold', segs=8, spin=22.5)
    k.cyl((0, 0, 0.62), 2.2, 0.4, 'purple_d', r2=2.1, segs=8, spin=22.5)
    k.cyl((0, 0, 1.02), 1.15, 0.15, 'gold', segs=8, spin=22.5)                    # columna
    k.cyl((0, 0, 1.17), 1.0, 2.0, 'stone_d', r2=0.9, segs=8, spin=22.5)
    k.cyl((0, 0, 3.17), 1.05, 0.15, 'gold', segs=8, spin=22.5)
    k.cyl((0, 0, 3.32), 1.4, 0.28, 'purple', r2=1.5, segs=8, spin=22.5)          # plato
    # vitrina: 4 postes dorados, aro y cúpula facetada
    for a in range(4):
        ang = math.radians(45 + 90 * a)
        k.box((1.15 * math.cos(ang), 1.15 * math.sin(ang), 4.9), (0.14, 0.14, 2.9), 'gold', bevel=0.03)
    k.cyl((0, 0, 6.3), 1.45, 0.18, 'gold', segs=8, spin=22.5)
    k.cyl((0, 0, 6.48), 1.4, 0.9, 'purple_d', r2=0.35, segs=8, spin=22.5)
    k.gem((0, 0, 7.3), 0.25, 0.6, 'gold')                                          # remate
    k.gem((0, 0, 4.1), 0.45, 1.3, 'purple')                                        # pieza en exhibición
    k.cyl((0, 0, 3.6), 0.5, 0.12, 'gold', r2=0.35, segs=8)                         # soporte de la pieza
    return k


def leaderboard_frame():
    k = Kit()
    for s in (-1, 1):
        x = s * 4.6
        k.box((x, 0, 0.5), (1.9, 1.9, 1.0), 'stone_d', bevel=0.12)                 # plinto
        k.box((x, 0, 4.6), (1.4, 1.4, 7.2), 'stone_m', bevel=0.12)                 # columna
        k.box((x, 0, 8.4), (1.8, 1.8, 0.4), 'stone_l', bevel=0.08)                 # capitel
        rivets(k, [(x, -0.75, z) for z in (2.0, 4.6, 7.2)])
    k.box((0, 0, 9.1), (11.0, 1.4, 1.0), 'stone_m', bevel=0.12)                   # dintel
    k.box((0, 0, 9.85), (3.0, 1.2, 0.5), 'stone_l', bevel=0.08)                   # remate
    rivets(k, [(x, -0.75, 9.1) for x in (-3.5, -1.2, 1.2, 3.5)])
    k.box((0, 0, 0.6), (7.8, 1.0, 1.2), 'stone_d', bevel=0.1)                     # repisa inferior
    # tablero: marco de madera oscura y panel liso (sin bisel) para el SurfaceGui
    k.box((0, 0.1, 4.95), (7.9, 0.5, 7.3), 'wood_d', bevel=0.06)
    k.box(PANEL_CENTER, PANEL_SIZE, 'stone_d', bevel=0)
    for sx in (-1, 1):                                                             # esquineros de metal
        for sz in (-1, 1):
            cx, cz = sx * 3.55, 4.95 + sz * 3.25
            k.box((cx - sx * 0.25, -0.2, cz), (0.7, 0.14, 0.18), 'metal_d', bevel=0.02)
            k.box((cx, -0.2, cz - sz * 0.25), (0.18, 0.14, 0.7), 'metal_d', bevel=0.02)
            rivets(k, [(cx, -0.3, cz)], s=0.16)
    return k


def chest_base():
    """Base del cofre: caja de madera 3 x 2.4 x 1.4 con herrajes dorados. Origen en el centro de su base."""
    k = Kit()
    k.box((0, 0, 0.7), (2.9, 2.3, 1.4), 'wood_m', bevel=0.08)
    k.box((0, 0, 0.12), (3.0, 2.4, 0.24), 'wood_d', bevel=0.05)                     # zócalo
    for sx in (-1, 1):
        k.box((sx * 0.8, 0, 0.7), (0.26, 2.4, 1.4), 'gold', bevel=0.03)             # flejes
        for sy in (-1, 1):
            k.box((sx * 1.35, sy * 1.05, 0.7), (0.3, 0.3, 1.4), 'gold_d', bevel=0.04)  # esquineros
    return k


def chest_lid():
    """Tapa del cofre en z 1.4..2.0 (en el mismo marco que la base); la cara trasera (+Y) queda al ras."""
    k = Kit()
    k.box((0, 0.0, 1.525), (2.9, 2.3, 0.25), 'wood_l', bevel=0.05)
    k.box((0, 0.2, 1.75), (2.9, 1.9, 0.2), 'wood_l', bevel=0.05)
    k.box((0, 0.45, 1.915), (2.9, 1.4, 0.13), 'wood_l', bevel=0.04)
    for sx in (-1, 1):                                                               # flejes que siguen la curva
        x = sx * 0.8
        k.box((x, 0.0, 1.525), (0.26, 2.4, 0.25), 'gold', bevel=0.03)
        k.box((x, 0.2, 1.75), (0.26, 2.0, 0.2), 'gold', bevel=0.03)
        k.box((x, 0.45, 1.925), (0.26, 1.5, 0.15), 'gold', bevel=0.03)
        k.box((sx * 1.35, -1.05, 1.525), (0.3, 0.3, 0.25), 'gold_d', bevel=0.04)    # esquineros delanteros
        k.box((sx * 1.35, 1.05, 1.525), (0.3, 0.3, 0.25), 'gold_d', bevel=0.04)
    k.box((0, -1.13, 1.58), (0.5, 0.1, 0.34), 'gold', bevel=0.03)                    # placa de la cerradura
    k.box((0, -1.17, 1.58), (0.1, 0.06, 0.14), 'metal_d', bevel=0)
    return k


def wall_lantern():
    """Farol de pared 1.2 x 1.0 x 2.0: placa trasera en +Y, brazo de metal, jaula y vidrio. Se centra al final."""
    k = Kit()
    k.box((0, 0.45, 1.0), (1.2, 0.1, 2.0), 'metal_d', bevel=0.04)                    # placa (se centra luego)
    ly = 0.35 - 0.5                                                                   # centro del farol en y
    z = 0.0
    k.box((0, 0.1, z + 1.75), (0.16, 0.7, 0.16), 'metal', bevel=0.02)                 # brazo
    k.box((0, 0.22, z + 1.5), (0.1, 0.1, 0.5), 'metal', bevel=0, rot=(-45, 0, 0))   # tornapunta
    k.box((0, ly, z + 1.55), (0.1, 0.1, 0.3), 'metal_d', bevel=0)                    # gancho
    k.box((0, ly, z + 0.45), (0.7, 0.7, 0.16), 'metal_d', bevel=0.03)                # base
    k.box((0, ly, z + 0.9), (0.46, 0.46, 0.76), 'glow', bevel=0.03)                  # vidrio
    for dx in (-0.27, 0.27):
        for dy in (-0.27, 0.27):
            k.box((dx, ly + dy, z + 0.9), (0.08, 0.08, 0.8), 'metal', bevel=0)       # jaula
    k.cyl((0, ly, z + 1.3), 0.49, 0.3, 'metal_d', r2=0.08, segs=4, spin=45)           # techito
    for sz in (-1, 1):
        rivets(k, [(sx * 0.4, 0.38, 1.0 + sz * 0.8) for sx in (-1, 1)], s=0.16)
    return k


def miner_lamp():
    """Lámpara de minero de mano ~0.56 x 0.56 x 1.13: base, vidrio con jaula, techito y asa arriba. Se centra al final.
    En Roblox va colgada de la mano izquierda por el asa (ver Kit.attachLamp)."""
    k = Kit()
    k.box((0, 0, 0.06), (0.56, 0.56, 0.12), 'metal_d', bevel=0.03)                     # base
    k.box((0, 0, 0.4), (0.4, 0.4, 0.56), 'glow', bevel=0.03)                          # vidrio
    for dx in (-0.22, 0.22):
        for dy in (-0.22, 0.22):
            k.box((dx, dy, 0.4), (0.06, 0.06, 0.58), 'metal', bevel=0)               # jaula
    k.cyl((0, 0, 0.68), 0.34, 0.18, 'metal_d', r2=0.1, segs=4, spin=45)               # techito
    k.box((0, 0, 0.89), (0.12, 0.12, 0.06), 'metal_d', bevel=0)                       # perilla
    for dx in (-0.2, 0.2):
        k.box((dx, 0, 0.96), (0.05, 0.05, 0.3), 'metal', bevel=0)                     # asa: lados
    k.box((0, 0, 1.105), (0.45, 0.05, 0.05), 'metal', bevel=0)                         # asa: agarre
    return k


# El panel liso del tablero: el frente queda en y = -0.2 (mira a -Y).
PANEL_SIZE = (7.2, 0.2, 6.4)
PANEL_CENTER = (0.0, -0.1, 4.95)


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
    bsdf.inputs['Roughness'].default_value = 0.85
    return m


def main():
    img = palette()
    col = bpy.data.collections.get("Props")
    if not col:
        col = bpy.data.collections.new("Props")
        bpy.data.collections["MinaIncremental"].children.link(col)
    specs = [("Prop_MineEntrance", mine_entrance, 0),
             ("Prop_SellStation", sell_station, 18),
             ("Prop_UpgradeStand", upgrade_stand, 32),
             ("Prop_SkinsStand", skins_stand, 45),
             ("Prop_LeaderboardFrame", leaderboard_frame, 57)]
    out = {}
    for name, fn, x in specs:
        me = fn().finish(name)
        me.materials.clear()
        me.materials.append(material(name + "_Mat", img))
        ob = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
        ob.data = me
        if ob.name not in col.objects:
            col.objects.link(ob)
        ob.location = (x, 30, 0)
        ob.rotation_euler = (0, 0, 0)
        ob.scale = (1, 1, 1)
        co = [v.co for v in me.vertices]
        out[name] = {
            "tris": sum(len(p.vertices) - 2 for p in me.polygons),
            "min": [round(min(c[i] for c in co), 2) for i in range(3)],
            "max": [round(max(c[i] for c in co), 2) for i in range(3)],
        }
    out.update(chest_and_lantern(img, col))
    return out


def _bbox(me):
    co = [v.co for v in me.vertices]
    return [(min(c[i] for c in co), max(c[i] for c in co)) for i in range(3)]


def _place(col, name, me, img, parent=None):
    me.materials.clear()
    me.materials.append(material(name + "_Mat", img))
    ob = bpy.data.objects.get(name) or bpy.data.objects.new(name, me)
    ob.data = me
    if ob.name not in col.objects:
        col.objects.link(ob)
    ob.parent = parent
    ob.matrix_parent_inverse = Matrix.Identity(4)
    ob.rotation_euler = (0, 0, 0)
    ob.scale = (1, 1, 1)
    return ob


def chest_and_lantern(img, col):
    """Prop_Chest (Empty + Prop_Chest_Base + Prop_Chest_Tapa, en Roblox se renombran Base/Tapa) y Prop_WallLantern."""
    out = {}
    root = bpy.data.objects.get("Prop_Chest") or bpy.data.objects.new("Prop_Chest", None)
    root.empty_display_type = 'PLAIN_AXES'
    if root.name not in col.objects:
        col.objects.link(root)
    root.location = (70, 30, 0)
    root.rotation_euler = (0, 0, 0)
    root.scale = (1, 1, 1)
    for name, fn in (("Prop_Chest_Base", chest_base), ("Prop_Chest_Tapa", chest_lid)):
        ob = _place(col, name, fn().finish(name), img, parent=root)
        ob.location = (0, 0, 0)
    # farol: un solo objeto, origen en el centro de su caja
    me = wall_lantern().finish("Prop_WallLantern")
    bb = _bbox(me)
    me.transform(Matrix.Translation(Vector([-(a + b) / 2 for a, b in bb])))
    me.update()
    ob = _place(col, "Prop_WallLantern", me, img)
    ob.location = (76, 30, 1.0)
    # lámpara de mano: igual, un objeto con el origen en el centro de su caja
    me = miner_lamp().finish("Prop_MinerLamp")
    bb = _bbox(me)
    me.transform(Matrix.Translation(Vector([-(a + b) / 2 for a, b in bb])))
    me.update()
    ob = _place(col, "Prop_MinerLamp", me, img)
    ob.location = (80, 30, 0.6)
    bpy.context.view_layer.update()
    for ob in [bpy.data.objects[n] for n in ("Prop_Chest_Base", "Prop_Chest_Tapa", "Prop_WallLantern", "Prop_MinerLamp")]:
        out[ob.name] = {"dims": [round(d, 3) for d in ob.dimensions],
                        "bbox": [[round(a, 3), round(b, 3)] for a, b in _bbox(ob.data)]}
    return out


RESULT = main()
