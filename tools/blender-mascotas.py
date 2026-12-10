"""Genera las 5 mascotas del stand de skins en modelos.blend, colección "Mascotas" (ver "Diseño técnico - Mascotas").

Correr dentro de Blender (Scripting o el MCP de Blender), con modelos.blend abierto:
    exec(open(r"<ruta>/tools/blender-mascotas.py", encoding="utf-8").read())

Usa las primitivas y el armado de tools/blender-accesorios.py (mismas convenciones: 1 unidad = 1 stud, el frente
mira a -Y, un objeto por material de Roblox con "roblox_material"). Diferencias:
- El origen es el centro del cuerpo. En Studio cada mascota es un Model cuyo PrimaryPart es "Body" (el primer
  objeto); el cliente la hace flotar junto al jugador.
- Miden alrededor de 1.5 studs.
Con EXPORT = True escribe assets/models/mascotas/<id>.fbx.
"""
import bpy, os

_tools = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(bpy.data.filepath))), "tools")
_ns = {"ACCESORIOS_SOLO_FUNCIONES": True, "__name__": "accesorios"}
exec(open(os.path.join(_tools, "blender-accesorios.py"), encoding="utf-8").read(), _ns)
globals().update({k: v for k, v in _ns.items() if not k.startswith("__")})

import bmesh, math
from mathutils import Vector

EXPORT = globals().get("EXPORT_MASCOTAS", True)
COLLECTION = "Mascotas"
ROW_Y = 66.0
SPACING = 2.6

MATERIALS.update({
    "Pet_Piel_Topo": ((112, 82, 66), "SmoothPlastic"),
    "Pet_Rosa": ((240, 150, 164), "SmoothPlastic"),
    "Pet_Negro": ((22, 22, 28), "SmoothPlastic"),
    "Pet_Morado_Oscuro": ((72, 42, 104), "SmoothPlastic"),
    "Pet_Cuarzo_Rosa": ((244, 170, 222), "Glass"),
    "Pet_Blanco_Hielo": ((226, 242, 255), "SmoothPlastic"),
})


def ball(bm, loc, r, scale=(1, 1, 1), useg=10, vseg=7):
    """Esfera facetada, estirada por `scale`."""
    vs = bmesh.ops.create_uvsphere(bm, u_segments=useg, v_segments=vseg, radius=r)['verts']
    bmesh.ops.scale(bm, vec=Vector(scale), verts=vs)
    bmesh.ops.translate(bm, vec=Vector(loc), verts=vs)


# ---------- las mascotas (el primer material que se pide es el Body) ----------

def pet_mole(part):
    piel, rosa, negro = part("Pet_Piel_Topo"), part("Pet_Rosa"), part("Pet_Negro")
    casco, luz = part("Acc_Plastico_Amarillo"), part("Acc_Neon_Linterna")
    ball(piel, (0, 0.1, -0.05), 0.5, (1, 1.15, 0.9))                 # cuerpo
    ball(piel, (0, -0.42, 0.12), 0.36, (1, 1.05, 0.92))              # cabeza
    ball(rosa, (0, -0.8, 0.06), 0.13, (1.1, 1, 0.85))                # hocico
    for x in (-0.14, 0.14):
        ball(negro, (x, -0.7, 0.24), 0.05)                           # ojos
        box(rosa, (x * 2.4, -0.35, -0.38), (0.24, 0.2, 0.1), 0.04)   # patas delanteras (garras)
        box(rosa, (x * 2.2, 0.45, -0.42), (0.18, 0.18, 0.08), 0.03)  # patas traseras
    cyl(rosa, (0, 0.72, -0.12), 0.05, 0.3, rot=(-1.2, 0, 0), bevel=0.01)   # colita
    dome(casco, (0, -0.42, 0.36), 0.3, 0.75)                         # casquito
    cyl(casco, (0, -0.42, 0.36), 0.36, 0.05, sides=10, bevel=0.01)   # ala del casco
    cyl(luz, (0, -0.68, 0.5), 0.08, 0.1, rot=(math.pi / 2, 0, 0), bevel=0.01)  # linterna


def pet_quartz_bat(part):
    cuerpo, ala, cuarzo, ojo = (part("Pet_Morado_Oscuro"), part("Acc_Cristal_Morado"), part("Pet_Cuarzo_Rosa"),
                                part("Acc_Neon_Morado"))
    ball(cuerpo, (0, 0, -0.05), 0.36, (1, 0.9, 1.1))                 # cuerpo y cabeza en uno
    for s in (-1, 1):
        ball(ojo, (s * 0.13, -0.3, 0.08), 0.06)                      # ojos
        crystal(cuarzo, (s * 0.15, -0.05, 0.28), 0.07, 0.14, 0.12, rot=(0, s * 0.35, 0))  # orejas de cuarzo
        box(ala, (s * 0.55, 0.05, 0.08), (0.55, 0.04, 0.42), 0.02, rot=(0, s * 0.25, 0))   # ala interior
        box(ala, (s * 0.98, 0.08, 0.2), (0.4, 0.04, 0.3), 0.02, rot=(0, s * 0.6, 0))       # punta del ala
        crystal(cuarzo, (s * 0.12, 0.02, -0.4), 0.03, 0.06, 0.06, rot=(math.pi, 0, 0))     # patitas
    crystal(cuarzo, (0, 0.05, 0.33), 0.09, 0.18, 0.14)               # cristal de la coronilla


def pet_lava_golem(part):
    roca, lava = part("Acc_Piedra_Volcanica"), part("Acc_Neon_Magma")
    box(roca, (0, 0, -0.05), (0.85, 0.65, 0.75), 0.12)               # torso
    box(roca, (0, -0.08, 0.55), (0.56, 0.5, 0.44), 0.1)              # cabeza
    for s in (-1, 1):
        box(lava, (s * 0.13, -0.34, 0.58), (0.12, 0.04, 0.08), 0.01)        # ojos
        box(roca, (s * 0.6, 0, 0.0), (0.28, 0.34, 0.62), 0.08)               # brazos
        box(roca, (s * 0.62, -0.02, -0.4), (0.36, 0.4, 0.3), 0.08)           # puños
        box(roca, (s * 0.22, 0, -0.55), (0.26, 0.32, 0.3), 0.06)             # piernas
        box(lava, (s * 0.6, -0.18, 0.05), (0.06, 0.02, 0.4), 0.01, rot=(0, s * 0.3, 0))  # grieta del brazo
    gem(lava, (0, -0.34, 0.02), 0.12, 0.16)                          # corazón de magma
    box(lava, (0.18, -0.33, -0.22), (0.05, 0.02, 0.26), 0.01, rot=(0, 0.5, 0))    # grietas del pecho
    box(lava, (-0.2, -0.33, 0.22), (0.05, 0.02, 0.2), 0.01, rot=(0, -0.6, 0))


def pet_ice_fox(part):
    piel, hielo, negro = part("Pet_Blanco_Hielo"), part("Acc_Cristal_Cian"), part("Pet_Negro")
    ball(piel, (0, 0.12, -0.08), 0.42, (0.8, 1.2, 0.8))              # cuerpo
    ball(piel, (0, -0.42, 0.22), 0.3, (1, 1, 0.9))                   # cabeza
    cyl(piel, (0, -0.72, 0.16), 0.14, 0.32, r2=0.04, rot=(math.pi / 2, 0, 0), bevel=0.01)   # hocico
    ball(negro, (0, -0.88, 0.16), 0.045)                             # nariz
    crystal(piel, (0, 0.55, -0.02), 0.13, 0.32, 0.2, rot=(-1.0, 0, 0))          # cola
    crystal(hielo, (0, 0.86, 0.22), 0.06, 0.1, 0.12, rot=(-1.0, 0, 0))          # punta de hielo de la cola
    crystal(hielo, (0, 0.1, 0.2), 0.07, 0.1, 0.12)                   # cristal del lomo
    for s in (-1, 1):
        ball(negro, (s * 0.12, -0.66, 0.3), 0.045)                   # ojos
        crystal(hielo, (s * 0.15, -0.38, 0.44), 0.08, 0.12, 0.14, rot=(0, s * 0.3, 0))   # orejas de hielo
        for y in (-0.18, 0.38):
            box(piel, (s * 0.17, y, -0.42), (0.12, 0.12, 0.22), 0.03)                   # patas


def pet_cosmic_spirit(part):
    cuerpo, ojo, aro = part("Acc_Cristal_Morado"), part("Acc_Neon_Astral"), part("Acc_Neon_Morado")
    ball(cuerpo, (0, 0, 0.05), 0.42, (1, 1, 1.05), useg=12, vseg=8)  # cuerpo
    crystal(cuerpo, (0, 0.2, -0.22), 0.22, 0.15, 0.4, rot=(2.4, 0, 0))   # estela
    for s in (-1, 1):
        ball(ojo, (s * 0.14, -0.37, 0.12), 0.07)                     # ojos
    ring(aro, (0, 0, 0.05), 0.74, 0.66, 0.05, sides=16, rot=(0.35, 0.2, 0))   # anillo
    for a in (0.3, 2.4, 4.4):
        gem(ojo, (0.7 * math.cos(a), 0.7 * math.sin(a) * math.cos(0.35), 0.05 + 0.7 * math.sin(a) * math.sin(0.35)),
            0.06, 0.09)                                              # estrellitas del anillo
    gem(aro, (0, 0.05, 0.62), 0.08, 0.12)                            # chispa de la coronilla


PETS = [
    ("Pet_Mole", pet_mole),
    ("Pet_QuartzBat", pet_quartz_bat),
    ("Pet_LavaGolem", pet_lava_golem),
    ("Pet_IceFox", pet_ice_fox),
    ("Pet_CosmicSpirit", pet_cosmic_spirit),
]


def run_pets():
    col = bpy.data.collections.get(COLLECTION)
    if col is None:
        col = bpy.data.collections.new(COLLECTION)
        bpy.context.scene.collection.children.link(col)
    for ob in list(col.objects):
        mesh = ob.data
        bpy.data.objects.remove(ob)
        if mesh and mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    report = []
    folder = os.path.join(os.path.dirname(bpy.data.filepath), "mascotas")
    for i, (name, fn) in enumerate(PETS):
        body, objects = build(col, name, fn, ((i - 2) * SPACING, ROW_Y, 0))
        body.name = name  # el primero ya se llama así: en Studio se renombra a "Body"
        tris = sum(len(p.vertices) - 2 for ob in objects for p in ob.data.polygons)
        entry = {"name": name, "tris": tris,
                 "dims": [round(d, 2) for d in body.dimensions],
                 "parts": [(ob.name, ob.data.materials[0]["roblox_material"]) for ob in objects]}
        if EXPORT:
            entry["fbx"] = export(body, objects, folder)
        report.append(entry)
    return report


result = run_pets()
