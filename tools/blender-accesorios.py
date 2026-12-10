"""Genera los accesorios cosméticos del stand de skins (4 mochilas y 3 cascos) en modelos.blend, colección "Accesorios".

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-accesorios.py", encoding="utf-8").read())

Convenciones (1 unidad = 1 stud):
- El jugador mira hacia -Y en Blender (la vista frontal). Se exporta con axis_forward='Z', axis_up='Y', así -Y de
  Blender queda en -Z de Roblox, que es el frente del personaje (LookVector).
- Mochilas (BackAttachment): el origen es el centro de la cara plana que pega contra la espalda. Esa cara mira a -Y
  (hacia el jugador) y la mochila crece hacia +Y.
- Cascos (HatAttachment): el origen es el punto interior donde la coronilla toca el casco. El casco sube desde ahí y
  su borde baja alrededor de la cabeza. El frente (ala, linterna, gema) mira a -Y.
- Cada accesorio es un objeto principal (el Handle en Roblox, con el material principal) y un hijo por cada material
  de Roblox (Metal, Neon, Glass...). Todos comparten el origen, así que en Studio van soldados al Handle tal cual.
  El material de Roblox va en la propiedad "roblox_material" de cada material de Blender.
- Sin escalas ni rotaciones en los objetos: la geometría se arma ya en su lugar.
Con EXPORT = True escribe assets/models/accesorios/<nombre>.fbx (un archivo por accesorio, con el origen en 0,0,0).
"""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix, Euler

EXPORT = globals().get("EXPORT_ACCESORIOS", True)
COLLECTION = "Accesorios"
ROW_Y = 60.0      # lejos del resto de la escena
SPACING = 2.6

# Material de Blender → (color, material de Roblox).
MATERIALS = {
    "Acc_Tela_Oliva": ((96, 108, 58), "Fabric"),
    "Acc_Cuero_Marron": ((122, 78, 42), "SmoothPlastic"),
    "Acc_Cuero_Oscuro": ((52, 36, 26), "SmoothPlastic"),
    "Acc_Cuerda": ((196, 164, 104), "Fabric"),
    "Acc_Metal_Claro": ((196, 198, 190), "Metal"),
    "Acc_Metal_Oscuro": ((62, 64, 74), "Metal"),
    "Acc_Metal_Dorado": ((226, 176, 58), "Metal"),
    "Acc_Madera": ((148, 102, 58), "Wood"),
    "Acc_Piedra_Gris": ((92, 86, 98), "Slate"),
    "Acc_Piedra_Volcanica": ((48, 38, 38), "Basalt"),
    "Acc_Plastico_Amarillo": ((246, 196, 32), "SmoothPlastic"),
    "Acc_Plastico_Azul": ((26, 36, 82), "SmoothPlastic"),
    "Acc_Cristal_Morado": ((168, 85, 247), "Glass"),
    "Acc_Cristal_Cian": ((34, 211, 238), "Glass"),
    "Acc_Neon_Magma": ((255, 150, 24), "Neon"),
    "Acc_Neon_Astral": ((0, 245, 212), "Neon"),
    "Acc_Neon_Linterna": ((255, 238, 196), "Neon"),
    "Acc_Neon_Morado": ((192, 120, 255), "Neon"),
}


# ---------- primitivas: cada una agrega geometría a un bmesh ya en su lugar ----------

def _edges(verts):
    return list({e for v in verts for e in v.link_edges})


def _place(bm, verts, loc, rot):
    m = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=m, verts=verts)


def _bevel(bm, verts, width):
    if width > 0:
        bmesh.ops.bevel(bm, geom=_edges(verts), offset=width, segments=1, affect='EDGES', profile=0.5,
                        clamp_overlap=True)


def box(bm, loc, size, bevel=0.04, rot=(0, 0, 0)):
    vs = bmesh.ops.create_cube(bm, size=1.0)['verts']
    bmesh.ops.scale(bm, vec=Vector(size), verts=vs)
    _place(bm, vs, loc, rot)
    _bevel(bm, vs, bevel)


def cyl(bm, loc, r1, h, r2=None, sides=8, rot=(0, 0, 0), bevel=0.03):
    """Prisma de `sides` lados a lo largo de Z (antes de rotar), con caras planas mirando a ±X y ±Y."""
    vs = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=sides, radius1=r1,
                               radius2=r1 if r2 is None else r2, depth=h)['verts']
    bmesh.ops.rotate(bm, cent=Vector(), matrix=Matrix.Rotation(math.pi / sides, 3, 'Z'), verts=vs)
    _place(bm, vs, loc, rot)
    _bevel(bm, vs, bevel)


def ring(bm, loc, r_out, r_in, h, sides=8, rot=(0, 0, 0), bevel=0.015):
    """Aro facetado con volumen (no un tubo fino): sección rectangular de ancho r_out - r_in y alto h."""
    vs, rows = [], []
    for r, z in ((r_out, -h / 2), (r_out, h / 2), (r_in, h / 2), (r_in, -h / 2)):
        row = []
        for i in range(sides):
            a = 2 * math.pi * i / sides + math.pi / sides
            row.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rows.append(row)
        vs += row
    for k in range(4):
        a, b = rows[k], rows[(k + 1) % 4]
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))
    _place(bm, vs, loc, rot)
    _bevel(bm, vs, bevel)


def crystal(bm, base, r, length, tip, rot=(0, 0, 0), sides=6):
    """Cristal hexagonal con punta, a lo largo de Z desde `base` (antes de rotar)."""
    low = [bm.verts.new((r * math.cos(2 * math.pi * i / sides), r * math.sin(2 * math.pi * i / sides), 0))
           for i in range(sides)]
    high = [bm.verts.new((v.co.x, v.co.y, length)) for v in low]
    top = bm.verts.new((0, 0, length + tip))
    bm.faces.new(list(reversed(low)))
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((low[i], low[j], high[j], high[i]))
        bm.faces.new((high[i], high[j], top))
    _place(bm, low + high + [top], base, rot)


def gem(bm, loc, r, h, sides=8, rot=(0, 0, 0)):
    """Bipirámide (núcleo, gema): `sides` lados, alto total 2h."""
    mid = [bm.verts.new((r * math.cos(2 * math.pi * i / sides), r * math.sin(2 * math.pi * i / sides), 0))
           for i in range(sides)]
    up, down = bm.verts.new((0, 0, h)), bm.verts.new((0, 0, -h))
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((mid[i], mid[j], up))
        bm.faces.new((mid[j], mid[i], down))
    _place(bm, mid + [up, down], loc, rot)


def dome(bm, loc, r, zscale=1.0, useg=10, vseg=6):
    """Media esfera facetada cerrada abajo."""
    vs = bmesh.ops.create_uvsphere(bm, u_segments=useg, v_segments=vseg, radius=r)['verts']
    below = [v for v in vs if v.co.z < -1e-4]
    keep = [v for v in vs if v.co.z >= -1e-4]
    bmesh.ops.delete(bm, geom=below, context='VERTS')
    bmesh.ops.holes_fill(bm, edges=_edges(keep), sides=0)
    bmesh.ops.scale(bm, vec=Vector((1, 1, zscale)), verts=keep)
    _place(bm, keep, loc, (0, 0, 0))


# ---------- los accesorios ----------

def backpack_explorer(part):
    tela, cuero, metal, cuerda = (part("Acc_Tela_Oliva"), part("Acc_Cuero_Marron"), part("Acc_Metal_Claro"),
                                  part("Acc_Cuerda"))
    box(tela, (0, 0.36, -0.08), (1.4, 0.72, 1.44), 0.09)            # cuerpo
    box(tela, (0, 0.80, -0.38), (0.96, 0.2, 0.62), 0.06)            # bolsillo
    box(cuero, (0, 0.38, 0.66), (1.48, 0.8, 0.16), 0.05)            # tapa de la solapa
    box(cuero, (0, 0.77, 0.36), (1.16, 0.1, 0.56), 0.04)            # solapa del frente
    for x in (-0.42, 0.42):
        box(cuero, (x, 0.03, 0.42), (0.22, 0.1, 0.8), 0.03)         # tiras de los hombros (contra la espalda)
        box(metal, (x, 0.84, 0.16), (0.2, 0.06, 0.18), 0.02)        # hebillas de la solapa
        box(cuero, (x, 0.38, 0.98), (0.14, 0.5, 0.5), 0.03)         # correas que sujetan la cuerda
    box(metal, (0, 0.92, -0.3), (0.18, 0.05, 0.16), 0.02)           # hebilla del bolsillo
    cyl(cuerda, (0, 0.38, 0.98), 0.21, 1.3, rot=(0, math.pi / 2, 0), bevel=0.04)   # rollo de cuerda
    for x in (-0.66, 0.66):
        cyl(cuerda, (x, 0.38, 0.98), 0.12, 0.04, rot=(0, math.pi / 2, 0), bevel=0.01)  # vueltas del rollo


def backpack_crystal_basket(part):
    madera, metal, piedra = part("Acc_Madera"), part("Acc_Metal_Oscuro"), part("Acc_Piedra_Gris")
    morado, cian = part("Acc_Cristal_Morado"), part("Acc_Cristal_Cian")
    box(madera, (0, 0.06, -0.1), (1.0, 0.12, 1.36), 0.03)           # tabla plana contra la espalda
    cyl(madera, (0, 0.6, -0.1), 0.5, 1.3, r2=0.6, bevel=0.04)       # canasta (se abre hacia arriba)
    for z, r in ((-0.6, 0.52), (0.36, 0.6)):
        ring(metal, (0, 0.6, z), r + 0.055, r - 0.01, 0.1)          # aros de metal
    cyl(piedra, (0, 0.6, 0.58), 0.56, 0.12, bevel=0.03)             # roca que asoma arriba
    for base, r, ln, rot, mat in (((0, 0.62, 0.6), 0.13, 0.42, (0.0, 0.0, 0), morado),
                                  ((-0.25, 0.5, 0.6), 0.1, 0.3, (0.25, -0.45, 0), cian),
                                  ((0.27, 0.72, 0.6), 0.1, 0.32, (-0.3, 0.4, 0), morado),
                                  ((0.2, 0.42, 0.6), 0.08, 0.22, (0.35, 0.3, 0), cian),
                                  ((-0.18, 0.8, 0.6), 0.085, 0.24, (-0.4, -0.3, 0), morado)):
        crystal(mat, base, r, ln, r * 1.4, rot=rot)


def backpack_magma_tank(part):
    roca, metal, magma = part("Acc_Piedra_Volcanica"), part("Acc_Metal_Oscuro"), part("Acc_Neon_Magma")
    box(metal, (0, 0.06, 0), (0.86, 0.12, 1.2), 0.03)               # placa contra la espalda
    cyl(magma, (0, 0.58, 0), 0.4, 1.2, bevel=0.0)                   # núcleo incandescente
    for k in range(4):                                              # placas de roca en las diagonales
        a = math.pi / 4 + k * math.pi / 2
        box(roca, (0.43 * math.cos(a), 0.58 + 0.43 * math.sin(a), 0), (0.42, 0.17, 1.24), 0.05,
            rot=(0, 0, a + math.pi / 2))
    for z in (-0.7, 0.7):
        cyl(metal, (0, 0.58, z), 0.52, 0.18, bevel=0.04)            # tapas
    cyl(metal, (0, 0.58, 0.88), 0.13, 0.2, bevel=0.02)              # válvula
    box(metal, (0, 0.58, 1.02), (0.34, 0.08, 0.08), 0.02)           # manija de la válvula


def backpack_cosmic_core(part):
    azul, oro, astral = part("Acc_Plastico_Azul"), part("Acc_Metal_Dorado"), part("Acc_Neon_Astral")
    box(azul, (0, 0.32, 0), (1.3, 0.64, 1.5), 0.12)                 # cuerpo
    box(azul, (0, 0.7, 0.05), (0.7, 0.14, 0.7), 0.05)               # base del núcleo
    for x, z in ((-0.56, 0.66), (0.56, 0.66), (-0.56, -0.66), (0.56, -0.66)):
        box(oro, (x, 0.5, z), (0.26, 0.34, 0.26), 0.05)             # esquineros dorados
    for x in (-0.55, 0.55):
        box(oro, (x, 0.66, 0), (0.07, 0.06, 0.9), 0.015)            # filos dorados del frente
    gem(astral, (0, 0.92, 0.05), 0.2, 0.26, rot=(math.pi / 2, 0, 0))  # núcleo astral
    ring(oro, (0, 0.92, 0.05), 0.46, 0.36, 0.08, rot=(math.pi / 2, 0, math.radians(0)))  # anillo flotante
    for x, z in ((-0.33, 0.33), (0.33, -0.33)):
        gem(astral, (x, 0.92, 0.05 + z), 0.05, 0.07, sides=4, rot=(math.pi / 2, 0, 0))  # chispas del anillo


def hat_classic_miner(part):
    amarillo, metal, luz = part("Acc_Plastico_Amarillo"), part("Acc_Metal_Oscuro"), part("Acc_Neon_Linterna")
    dome(amarillo, (0, 0, -0.34), 0.68, zscale=0.86)                # casco
    ring(amarillo, (0, 0, -0.33), 0.78, 0.6, 0.07, sides=10)        # ala alrededor
    box(amarillo, (0, -0.7, -0.34), (0.78, 0.34, 0.07), 0.02)       # visera del frente
    box(amarillo, (0, 0, 0.25), (0.16, 0.4, 0.1), 0.03)             # cresta: tres tramos que siguen la cúpula
    for y in (-0.3, 0.3):
        box(amarillo, (0, y, 0.17), (0.16, 0.3, 0.1), 0.03, rot=(-math.copysign(0.55, y), 0, 0))
    cyl(metal, (0, -0.64, -0.1), 0.17, 0.16, rot=(math.pi / 2, 0, 0), bevel=0.02)   # carcasa de la linterna
    cyl(luz, (0, -0.73, -0.1), 0.125, 0.04, rot=(math.pi / 2, 0, 0), bevel=0.0)    # luz


def hat_explorer(part):
    cuero, cinta, metal = part("Acc_Cuero_Marron"), part("Acc_Cuero_Oscuro"), part("Acc_Metal_Dorado")
    cyl(cuero, (0, 0, 0.1), 0.62, 0.5, r2=0.5, sides=10, bevel=0.05)    # copa
    cyl(cuero, (0, 0, -0.15), 1.0, 0.07, r2=0.9, sides=12, bevel=0.02)   # ala ancha, un poco caída hacia el borde
    cyl(cinta, (0, 0, -0.05), 0.635, 0.14, r2=0.61, sides=10, bevel=0.01)  # cinta
    box(metal, (0.625, 0, -0.05), (0.06, 0.16, 0.12), 0.02)              # detalle metálico lateral


def hat_crystal_crown(part):
    base, oro, morado, neon = (part("Acc_Metal_Oscuro"), part("Acc_Metal_Dorado"), part("Acc_Cristal_Morado"),
                               part("Acc_Neon_Morado"))
    ring(base, (0, 0, -0.2), 0.68, 0.58, 0.24, sides=8, bevel=0.02)     # diadema
    cyl(base, (0, 0, 0.0), 0.62, 0.2, r2=0.36, sides=8, bevel=0.03)     # yelmo
    gem(neon, (0, -0.69, -0.2), 0.09, 0.12, sides=4, rot=(math.pi / 2, 0, 0))  # gema del frente
    # Puntas de cristal violeta (frente y lados) y doradas entre ellas, inclinadas hacia afuera.
    for ang, r, ln, mat in ((-90, 0.12, 0.5, morado), (-45, 0.1, 0.36, morado), (-135, 0.1, 0.36, morado),
                            (0, 0.09, 0.28, morado), (180, 0.09, 0.28, morado),
                            (-67, 0.06, 0.22, oro), (-113, 0.06, 0.22, oro), (-20, 0.055, 0.18, oro),
                            (-160, 0.055, 0.18, oro)):
        a = math.radians(ang)
        out = Vector((math.cos(a), math.sin(a), 0))
        tilt = Euler((-out.y * 0.35, out.x * 0.35, 0))
        crystal(mat, (0.62 * out.x, 0.62 * out.y, -0.12), r, ln, r * 1.6, rot=tilt)


ACCESSORIES = [
    ("Acc_Backpack_Explorer", "Back", backpack_explorer),
    ("Acc_Backpack_CrystalBasket", "Back", backpack_crystal_basket),
    ("Acc_Backpack_MagmaTank", "Back", backpack_magma_tank),
    ("Acc_Backpack_CosmicCore", "Back", backpack_cosmic_core),
    ("Acc_Hat_ClassicMiner", "Hat", hat_classic_miner),
    ("Acc_Hat_Explorer", "Hat", hat_explorer),
    ("Acc_Hat_CrystalCrown", "Hat", hat_crystal_crown),
]


# ---------- armado ----------

def material(name):
    rgb, roblox = MATERIALS[name]
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    color = (rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1.0)
    m.diffuse_color = color
    m["roblox_material"] = roblox
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.inputs['Base Color'].default_value = color
    bsdf.inputs['Roughness'].default_value = 0.35 if roblox in ("Metal", "Glass") else 0.8
    bsdf.inputs['Metallic'].default_value = 0.8 if roblox == "Metal" else 0.0
    if roblox == "Neon":
        bsdf.inputs['Emission Color'].default_value = color
        bsdf.inputs['Emission Strength'].default_value = 3.0
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    out.location = (300, 0)
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    return m


def collection():
    col = bpy.data.collections.get(COLLECTION)
    if col is None:
        col = bpy.data.collections.new(COLLECTION)
        bpy.context.scene.collection.children.link(col)
    for ob in list(col.objects):
        mesh = ob.data
        bpy.data.objects.remove(ob)
        if mesh and mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    return col


def build(col, name, build_fn, location):
    groups = {}  # material → bmesh, en orden de aparición (el primero es el Handle)

    def part(mat_name):
        if mat_name not in groups:
            groups[mat_name] = bmesh.new()
        return groups[mat_name]

    build_fn(part)
    objects = []
    for index, (mat_name, bm) in enumerate(groups.items()):
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        suffix = "" if index == 0 else "_" + mat_name.split("_", 1)[1]
        mesh = bpy.data.meshes.get(name + suffix)
        if mesh is None:
            mesh = bpy.data.meshes.new(name + suffix)
        else:
            mesh.clear_geometry()
            mesh.materials.clear()
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.append(material(mat_name))
        for poly in mesh.polygons:
            poly.use_smooth = False
        ob = bpy.data.objects.new(name + suffix, mesh)
        col.objects.link(ob)
        objects.append(ob)
    handle = objects[0]
    handle.location = location
    for child in objects[1:]:
        child.parent = handle  # mismo origen: el hijo queda en (0, 0, 0) relativo al Handle
    return handle, objects


def export(handle, objects, folder):
    os.makedirs(folder, exist_ok=True)
    saved = handle.location.copy()
    handle.location = (0, 0, 0)
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = handle
    path = os.path.join(folder, handle.name + ".fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
                             apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True,
                             axis_forward='Z', axis_up='Y', mesh_smooth_type='FACE', add_leaf_bones=False)
    handle.location = saved
    return path


def run():
    col = collection()
    report = []
    folder = os.path.join(os.path.dirname(bpy.data.filepath), "accesorios")
    for i, (name, kind, fn) in enumerate(ACCESSORIES):
        handle, objects = build(col, name, fn, ((i - 3) * SPACING, ROW_Y, 0))
        tris = sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons)
        dims = [round(d, 2) for d in handle.dimensions]
        entry = {"name": name, "attachment": kind + "Attachment", "tris": tris, "handle_dims": dims,
                 "parts": [(ob.name, ob.data.materials[0].name, ob.data.materials[0]["roblox_material"])
                           for ob in objects]}
        if EXPORT:
            entry["fbx"] = export(handle, objects, folder)
        report.append(entry)
    return report


# El script de mascotas carga este archivo solo por sus funciones: ahí no se rehacen los accesorios.
if not globals().get("ACCESORIOS_SOLO_FUNCIONES"):
    result = run()
