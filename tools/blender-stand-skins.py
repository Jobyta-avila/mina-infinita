"""Stand de skins del spawn (StandSkins): tarima, mostrador, busto de exhibición y cartel "Skins".

Usa el kit y la paleta de tools/blender-props.py (mismo estilo que los otros puestos). El casco y la mochila
que se ven sobre el busto NO están en este modelo: en Roblox se ponen copias de los Accessory reales.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-stand-skins.py", encoding="utf-8").read())

Reglas (las de blender-props.py):
- 1 unidad = 1 stud; Z hacia arriba; el frente mira a -Y; origen en el centro de la base; escala 1.
- El busto mira 35° hacia la derecha para que se vean el casco y la mochila a la vez.
"""
import bpy, bmesh, math, os

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else None
ROOT = HERE or os.path.join(os.path.dirname(bpy.data.filepath), "..", "..", "tools")
_src = open(os.path.join(ROOT, "blender-props.py"), encoding="utf-8").read()
exec(_src.replace("RESULT = main()", ""))  # solo las funciones y el kit

# Dónde queda el busto y cuánto gira (lo usa Roblox para poner el casco y la mochila).
BUST_POS = (2.3, -0.3)
BUST_TURN = 35.0
HEAD_TOP = 4.45  # Z de la parte de arriba de la cabeza
BACK_Z = 2.55    # Z del centro de la espalda


def bust(k):
    """Busto de madera sobre un pedestal; se arma mirando a -Y y después se gira BUST_TURN."""
    before = set(k.bm.verts)
    bx, by = BUST_POS
    k.cyl((bx, by, 0.4), 0.9, 0.35, 'stone_d', r2=0.8, segs=8, spin=22.5)          # pedestal
    k.cyl((bx, by, 0.75), 0.45, 0.45, 'stone_m', r2=0.4, segs=8, spin=22.5)
    k.cyl((bx, by, 1.2), 0.75, 0.12, 'gold', segs=8, spin=22.5)
    k.box((bx, by, 2.3), (2.0, 1.0, 2.0), 'wood_l', bevel=0.18)                       # torso
    k.box((bx, by - 0.51, 2.85), (1.6, 0.04, 0.12), 'purple', bevel=0)               # cinta del pecho
    k.cyl((bx, by, 3.3), 0.3, 0.2, 'wood_m', segs=8)                                  # cuello
    k.box((bx, by, 3.85), (1.2, 1.2, 1.2), 'wood_l', bevel=0.28)                      # cabeza
    new = [v for v in k.bm.verts if v not in before]
    bmesh.ops.rotate(k.bm, verts=new, cent=(bx, by, 0),
                     matrix=Matrix.Rotation(math.radians(BUST_TURN), 3, 'Z'))


def stand_skins():
    k = Kit()
    k.box((0, 0, 0.2), (8.4, 4.4, 0.4), 'wood_d', bevel=0.1)                      # tarima
    k.box((0, -2.22, 0.3), (8.2, 0.06, 0.12), 'gold', bevel=0)                     # canto dorado
    # mostrador (izquierda)
    k.box((-1.6, -0.6, 1.55), (4.0, 1.6, 2.3), 'purple_d', bevel=0.1)
    for sx in (-1, 1):
        k.box((-1.6 + sx * 1.95, -0.6, 1.55), (0.3, 1.75, 2.3), 'wood_m', bevel=0.06)  # esquinas
    k.box((-1.6, -1.42, 1.55), (3.0, 0.06, 1.2), 'purple', bevel=0)                 # panel del frente
    k.box((-1.6, -1.45, 1.55), (0.7, 0.06, 0.7), 'gold', bevel=0, rot=(0, 45, 0))   # rombo dorado
    k.box((-1.6, -0.6, 2.85), (4.5, 2.0, 0.3), 'wood_l', bevel=0.08)               # tapa
    k.box((-1.6, -1.62, 2.7), (4.4, 0.1, 0.12), 'gold', bevel=0)                   # canto de la tapa
    # sobre el mostrador: un cofrecito y dos gemas
    k.box((-2.5, -0.5, 3.25), (1.0, 0.7, 0.5), 'wood_m', bevel=0.06)
    k.box((-2.5, -0.5, 3.55), (1.05, 0.75, 0.14), 'gold', bevel=0.03)
    k.gem((-1.2, -0.7, 3.0), 0.25, 0.7, 'purple')
    k.gem((-0.6, -0.4, 3.0), 0.18, 0.5, 'gold')
    bust(k)
    # cartel (atrás): dos postes y el cartel enmarcado; el texto lo pone Roblox
    for s in (-1, 1):
        k.box((s * 3.6, 1.7, 3.6), (0.35, 0.35, 6.4), 'wood_m', bevel=0.05)
        k.gem((s * 3.6, 1.7, 6.8), 0.25, 0.6, 'gold')
    framed_sign(k, 0, 1.65, 5.2, 6.8, 1.5, 'purple_d', 'gold')
    return k


def build():
    img = palette()
    col = bpy.data.collections["Props"]
    me = stand_skins().finish("StandSkins")
    ob = _place(col, "StandSkins", me, img)
    ob.location = (45, 45, 0)
    co = [v.co for v in me.vertices]
    return {"tris": sum(len(p.vertices) - 2 for p in me.polygons),
            "min": [round(min(c[i] for c in co), 2) for i in range(3)],
            "max": [round(max(c[i] for c in co), 2) for i in range(3)]}


def export():
    ob = bpy.data.objects["StandSkins"]
    path = os.path.join(os.path.dirname(bpy.data.filepath), "StandSkins.fbx")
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


RESULT = build()
