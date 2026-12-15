"""Bloques rediseñados del Pozo 2 (Caverna Cristalina): Block_Quartz_v2, Block_Amethyst_v2 y Block_Emerald_v2.

Correr sobre una COPIA de modelos.blend (crea objetos nuevos en la colección "Bloques"; no toca los que hay):
    blender -b copia.blend -P tools/blender-caverna.py -- <carpeta de salida> [export]
Escribe PaletaCaverna.png, MascaraCaverna.png y RugosidadCaverna.png en la carpeta; con "export", también los FBX.

Cada cara es una geoda abierta en la pizarra: un marco de trozos irregulares, una pared y un fondo facetado.
- Cuarzo: hueco bajo con dos racimos de puntas cortas y gruesas.
- Amatista: hueco hondo y redondo, con borde claro de ágata y puntas que miran al centro.
- Esmeralda: un cristal hexagonal grande al centro y pequeños alrededor.
Cubo exacto de 4x4x4 con el origen en el centro; nada sale de la caja. Un material por bloque, con los tres mapas
de 128x64 (4 filas de 8 celdas): fila 0 pizarra, filas 1-3 cuarzo, amatista y esmeralda.
Ver "Diseño técnico - Bloques del Pozo 2".
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector

S = 2.0
BEVEL = 0.14
EDGE = S - BEVEL          # medio lado de la cara plana
TOP = S - 0.03            # ningún cristal pasa de aquí

# Celdas: (color, brillo 0-255, rugosidad 0-255)
LIGHT, MID, DARK, EDGE_T, DEEP = 0, 1, 2, 3, 4          # fila 0
BASE, SHINE, SHADE, TIP, GLOW, RIM, RIM_D = range(7)    # filas 1-3
ROWS = [
    [((104, 116, 148), 0, 225), ((82, 92, 122), 0, 230), ((60, 68, 94), 0, 235), ((122, 134, 166), 0, 215),
     ((40, 45, 66), 0, 240)],
    [((186, 226, 252), 0, 90), ((222, 244, 255), 0, 80), ((126, 182, 232), 0, 95), ((252, 255, 255), 0, 70),
     ((170, 208, 236), 0, 60), ((150, 168, 198), 0, 170), ((118, 134, 166), 0, 190)],
    [((150, 78, 224), 0, 60), ((186, 122, 246), 20, 45), ((104, 48, 172), 0, 70), ((228, 190, 255), 70, 35),
     ((132, 44, 226), 150, 90), ((214, 196, 238), 0, 120), ((150, 124, 196), 0, 150)],
    [((34, 176, 98), 20, 55), ((72, 220, 138), 40, 40), ((18, 118, 70), 0, 65), ((176, 255, 212), 110, 30),
     ((60, 240, 150), 200, 50), ((86, 128, 124), 0, 190), ((58, 88, 94), 0, 210)],
]

AXES = [(Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
        (Vector((-1, 0, 0)), Vector((0, -1, 0)), Vector((0, 0, 1))),
        (Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0))),
        (Vector((0, -1, 0)), Vector((0, 0, -1)), Vector((1, 0, 0))),
        (Vector((0, 0, 1)), Vector((1, 0, 0)), Vector((0, 1, 0))),
        (Vector((0, 0, -1)), Vector((-1, 0, 0)), Vector((0, 1, 0)))]  # u x v = normal


class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.tone = {}

    def face(self, points, tone, toward):
        """Cara con esos puntos, mirando hacia `toward`."""
        normal = sum(((points[i] - points[0]).cross(points[i + 1] - points[0]) for i in range(1, len(points) - 1)),
                     Vector())
        if normal.length < 1e-6:
            return None
        if normal.dot(toward) < 0:
            points = points[::-1]
        f = self.bm.faces.new([self.bm.verts.new(p) for p in points])
        self.tone[f] = tone
        return normal.normalized() * (1 if normal.dot(toward) > 0 else -1)

    def finish(self, name):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-4)
        uv = self.bm.loops.layers.uv.new("UVMap")
        for f, (row, col) in self.tone.items():
            if f.is_valid:
                for l in f.loops:
                    l[uv].uv = ((col + 0.5) / 8, 1 - (row + 0.5) / 4)
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        return me


def chamfers(m):
    for axis in range(3):
        a, b = (axis + 1) % 3, (axis + 2) % 3
        for sa in (1, -1):
            for sb in (1, -1):
                pts = []
                for end, (x, y) in ((-1, (S, EDGE)), (1, (S, EDGE)), (1, (EDGE, S)), (-1, (EDGE, S))):
                    p = [0, 0, 0]
                    p[axis], p[a], p[b] = end * EDGE, sa * x, sb * y
                    pts.append(Vector(p))
                out = [0, 0, 0]
                out[a], out[b] = sa, sb
                m.face(pts, (0, EDGE_T), Vector(out))
    for x in (1, -1):
        for y in (1, -1):
            for z in (1, -1):
                m.face([Vector((x * S, y * EDGE, z * EDGE)), Vector((x * EDGE, y * S, z * EDGE)),
                        Vector((x * EDGE, y * EDGE, z * S))], (0, EDGE_T), Vector((x, y, z)))


def square(angle, half):
    c, s = math.cos(angle), math.sin(angle)
    k = half / max(abs(c), abs(s))
    return c * k, s * k


def geode(m, rnd, axes, opening, wobble, depth, floor_scale, wall, floor, lip=None):
    """Marco de pizarra en trozos, pared y fondo. `lip` agrega un anillo claro en el borde. Devuelve el alto del fondo."""
    n, u, v = axes
    at = lambda p, h: u * p[0] + v * p[1] + n * h
    count = 12
    angles = [math.pi / 4 + k * math.tau / count for k in range(count)]  # las esquinas caen en k = 0, 3, 6, 9
    outer = [square(a, EDGE) for a in angles]
    inner = []
    for k, a in enumerate(angles):
        r = (opening(a) if callable(opening) else opening) * (1 + rnd.uniform(-wobble, wobble)) * (1.1 if k % 3 == 0 else 1.0)
        a += rnd.uniform(-0.07, 0.07)
        inner.append((math.cos(a) * r, math.sin(a) * r))
    drop = [rnd.uniform(0.02, 0.13) for _ in range(count)]
    for k in range(count):
        j = (k + 1) % count
        a, b, c, d = at(outer[k], S), at(outer[j], S), at(inner[j], S - drop[j]), at(inner[k], S - drop[k])
        shade = (0, rnd.choice((LIGHT, LIGHT, MID, MID, DARK)))
        if rnd.random() < 0.5:
            m.face([a, b, c], shade, n)
            m.face([a, c, d], (0, rnd.choice((LIGHT, MID))), n)
        else:
            m.face([a, b, d], shade, n)
            m.face([b, c, d], (0, rnd.choice((LIGHT, MID))), n)
    ring, heights = inner, [S - d for d in drop]
    if lip:
        nxt, nh = [(x * 0.87, y * 0.87) for x, y in ring], [h - 0.1 for h in heights]
        for k in range(count):
            j = (k + 1) % count
            m.face([at(ring[k], heights[k]), at(ring[j], heights[j]), at(nxt[j], nh[j]), at(nxt[k], nh[k])],
                   lip[k % 2], n - at(ring[k], 0) * 0.2)
        ring, heights = nxt, nh
    low = S - depth
    base = [(x * floor_scale, y * floor_scale) for x, y in ring]
    for k in range(count):
        j = (k + 1) % count
        m.face([at(ring[k], heights[k]), at(ring[j], heights[j]), at(base[j], low), at(base[k], low)],
               wall[k % len(wall)], n * 0.3 - at(ring[k], 0).normalized())
    mid = at((rnd.uniform(-0.12, 0.12), rnd.uniform(-0.12, 0.12)), low + rnd.uniform(0.03, 0.1))
    for k in range(0, count, 2):  # fondo en seis facetas
        m.face([at(base[k], low), at(base[(k + 1) % count], low), at(base[(k + 2) % count], low), mid],
               floor[(k // 2) % len(floor)], n)
    return low


def crystal(m, axes, at, low, r, tilt, phi, height, row, sides=6, flat=False, taper=0.9, tip=1.2, glow=False):
    """Prisma con punta desde el fondo. `flat` deja la punta cortada (esmeralda)."""
    n, u, v = axes
    side = u * math.cos(phi) + v * math.sin(phi)
    d = (n + side * math.tan(tilt)).normalized()
    e1 = side.cross(d).normalized()
    e2 = d.cross(e1)
    foot = u * at[0] + v * at[1] + n * (low - 0.12)
    reach = (TOP - foot.dot(n) - r * math.sin(tilt)) / d.dot(n)
    length = min(height + 0.12, reach)
    point = r * tip
    body = max(length - point, length * 0.35)
    light = (n * 0.6 + u * 0.45 + v * 0.65).normalized()
    ring = lambda h, rr: [foot + d * h + (e1 * math.cos(k * math.tau / sides) + e2 * math.sin(k * math.tau / sides)) * rr
                          for k in range(sides)]
    bottom, top = ring(0, r * taper), ring(body, r)
    cap = ring(length, r * 0.55) if flat else None
    end = foot + d * length
    for k in range(sides):
        j = (k + 1) % sides
        out = ((top[k] + top[j]) / 2 - (foot + d * body)).normalized()
        t = out.dot(light)
        m.face([bottom[k], bottom[j], top[j], top[k]], (row, SHINE if t > 0.3 else BASE if t > -0.35 else SHADE), out)
        if flat:
            m.face([top[k], top[j], cap[j], cap[k]], (row, TIP if t > 0.1 else SHINE), out + d)
        else:
            m.face([top[k], top[j], end], (row, TIP if t > 0.1 else SHINE), out + d)
    if flat:
        m.face(cap, (row, GLOW if glow else TIP), d)


def quartz(m, rnd, axes):
    low = geode(m, rnd, axes, 1.5, 0.09, 0.42, 0.92, [(0, DARK), (0, MID)], [(0, MID), (0, DARK), (0, DEEP)])
    a = rnd.uniform(0, math.tau)
    for sign, big in ((1, 0.52), (-1, 0.4)):  # dos racimos
        c = (math.cos(a) * 0.6 * sign, math.sin(a) * 0.6 * sign)
        crystal(m, axes, c, low, big, 0.1, a, 0.9, 1, tip=0.8)
        for k in range(3 if big > 0.45 else 2):
            g = a + (0 if sign > 0 else math.pi) + (k - 1) * 1.5 + rnd.uniform(-0.2, 0.2)
            p = (c[0] + math.cos(g) * big * 0.95, c[1] + math.sin(g) * big * 0.95)
            crystal(m, axes, p, low, big * rnd.uniform(0.58, 0.72), rnd.uniform(0.4, 0.6), g, 0.75, 1, tip=0.9)


def amethyst(m, rnd, axes):
    low = geode(m, rnd, axes, 1.5, 0.05, 0.85, 0.72, [(2, SHADE), (2, BASE)], [(2, GLOW), (2, SHADE)],
                lip=[(2, RIM), (2, RIM_D)])
    start = rnd.uniform(0, math.tau)
    for k in range(8):  # puntas en el borde, mirando al centro
        g = start + k * math.tau / 8 + rnd.uniform(-0.1, 0.1)
        rad = rnd.uniform(0.88, 0.98)
        crystal(m, axes, (math.cos(g) * rad, math.sin(g) * rad), low, rnd.uniform(0.2, 0.29), rnd.uniform(0.35, 0.6),
                g + math.pi, rnd.uniform(0.55, 0.8), 2, sides=5, tip=1.5)
    crystal(m, axes, (math.cos(start) * 0.15, math.sin(start) * 0.15), low, 0.3, 0.15, start, 0.5, 2, sides=5, tip=1.1)


def emerald(m, rnd, axes):
    low = geode(m, rnd, axes, 1.45, 0.08, 0.7, 0.86, [(0, DARK), (0, DEEP)], [(0, DEEP), (0, DARK)],
                lip=[(3, RIM), (3, RIM_D)])
    a = rnd.uniform(0, math.tau)
    crystal(m, axes, (0, 0), low, 0.68, 0.12, a, 0.9, 3, flat=True, tip=0.42, taper=0.96, glow=True)
    for k in range(4):
        g = a + k * math.tau / 4 + rnd.uniform(-0.2, 0.2)
        crystal(m, axes, (math.cos(g) * 0.92, math.sin(g) * 0.92), low, rnd.uniform(0.21, 0.3),
                rnd.uniform(0.25, 0.5), g, rnd.uniform(0.45, 0.65), 3, sides=5, tip=1.2)


def image(name, pick, folder, data):
    img = bpy.data.images.get(name) or bpy.data.images.new(name, 128, 64, alpha=True)
    if data:
        img.colorspace_settings.name = 'Non-Color'
    px = []
    for y in range(64):
        row = ROWS[3 - y // 16]
        for x in range(128):
            c = pick(row[min(x // 16, len(row) - 1)])
            px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
    img.pixels[:] = px
    img.filepath_raw = os.path.join(folder, name + ".png")
    img.file_format = 'PNG'
    img.save()
    return img


def material(name, color, mask, rough):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    bsdf, out = nt.nodes.new('ShaderNodeBsdfPrincipled'), nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    tex = []
    for img in (color, mask, rough):
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image, t.interpolation = img, 'Closest'
        tex.append(t)
    nt.links.new(tex[0].outputs['Color'], bsdf.inputs['Base Color'])
    nt.links.new(tex[0].outputs['Color'], bsdf.inputs['Emission Color'])
    nt.links.new(tex[1].outputs['Color'], bsdf.inputs['Emission Strength'])
    nt.links.new(tex[2].outputs['Color'], bsdf.inputs['Roughness'])
    return mat


def export(ob, folder):
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    saved = ob.location.copy()
    ob.location = (0, 0, 0)
    path = os.path.join(folder, ob.name + ".fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='-Z', axis_up='Y', embed_textures=False, path_mode='RELATIVE',
                             mesh_smooth_type='FACE', add_leaf_bones=False)
    ob.location = saved
    return path


def main(folder, do_export, theme="Caverna", blocks=(("Block_Quartz_v2", quartz, 21), ("Block_Amethyst_v2", amethyst, 34),
                                                     ("Block_Emerald_v2", emerald, 55))):
    maps = (image("Paleta" + theme, lambda c: c[0], folder, False),
            image("Mascara" + theme, lambda c: (c[1],) * 3, folder, True),
            image("Rugosidad" + theme, lambda c: (c[2],) * 3, folder, True))
    col = bpy.data.collections["Bloques"]
    for i, (name, fill, seed) in enumerate(blocks):
        rnd, m = random.Random(seed), Mesh()
        chamfers(m)
        for axes in AXES:
            fill(m, rnd, axes)
        me = m.finish(name)
        me.materials.append(material(name + "_Mat", *maps))
        ob = bpy.data.objects.new(name, me)
        col.objects.link(ob)
        ob.location = (68 + i * 6, -10, S)
        top = max(max(abs(c) for c in v.co) for v in me.vertices)
        print("BLOQUE", name, "tris", sum(len(p.vertices) - 2 for p in me.polygons),
              "dims", [round(d, 4) for d in ob.dimensions], "max", round(top, 4))
        if do_export:
            print("FBX", export(ob, folder))


if __name__ == "__main__":  # blender-superficie.py importa este archivo
    _args = sys.argv[sys.argv.index("--") + 1:]
    main(_args[0], "export" in _args)
