# Miniatura de las Vetas Sobrecargadas para el short.
# blender -b ../../models/modelos.blend --python veta.py -- v   (9:16, 1080x1920)
# blender -b ../../models/modelos.blend --python veta.py -- h   (16:9, 1920x1080)
import bpy, sys, math, random
from mathutils import Vector

mode = sys.argv[sys.argv.index("--") + 1]
sys.argv[sys.argv.index("--") + 1] = "lib"  # compose.py solo arma la escena y sus funciones
exec(open("C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/marketing/scripts/compose.py", encoding="utf-8").read())

BLOCK = "Block_Emerald"
ORE = col(70, 255, 120)
GOLD = col(255, 205, 60)
random.seed(7)

def additive_mat(name, rgba, strength, radial=False):
    # Transparente + emisión = brillo que se suma al fondo
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e = nt.nodes.new("ShaderNodeEmission")
    e.inputs[0].default_value = rgba
    e.inputs[1].default_value = strength
    if radial:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        sub = nt.nodes.new("ShaderNodeVectorMath"); sub.operation = "SUBTRACT"; sub.inputs[1].default_value = (0.5, 0.5, 0)
        ln = nt.nodes.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs[1].default_value = 0.0; mr.inputs[2].default_value = 0.5
        mr.inputs[3].default_value = 1.0; mr.inputs[4].default_value = 0.0
        pw = nt.nodes.new("ShaderNodeMath"); pw.operation = "POWER"; pw.inputs[1].default_value = 2.2
        mul = nt.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = strength
        nt.links.new(tc.outputs["UV"], sub.inputs[0]); nt.links.new(sub.outputs[0], ln.inputs[0])
        nt.links.new(ln.outputs[1], mr.inputs[0]); nt.links.new(mr.outputs[0], pw.inputs[0])
        nt.links.new(pw.outputs[0], mul.inputs[0]); nt.links.new(mul.outputs[0], e.inputs[1])
    t = nt.nodes.new("ShaderNodeBsdfTransparent")
    add = nt.nodes.new("ShaderNodeAddShader")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(t.outputs[0], add.inputs[0]); nt.links.new(e.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], out.inputs[0])
    m.surface_render_method = "BLENDED"
    return m

def glow(loc, size, rgba, strength):
    p = plane()
    p.scale = (size, size, 1)
    p.rotation_euler = (math.radians(90), 0, 0)
    p.location = loc
    p.data.materials.append(additive_mat("Glow", rgba, strength, radial=True))

def star(loc, size, rgba, spin=0):
    # chispa de 4 puntas
    vs = [(0, 0, 0)]
    for k in range(8):
        a = k * math.pi / 4 + math.radians(spin)
        r = 1.0 if k % 2 == 0 else 0.22
        vs.append((r * math.cos(a), r * math.sin(a), 0))
    me = bpy.data.meshes.new("S")
    me.from_pydata(vs, [], [(0, 1 + k, 1 + (k + 1) % 8) for k in range(8)])
    o = bpy.data.objects.new("S", me)
    o.location = loc
    o.scale = (size, size, size)
    o.rotation_euler = (math.radians(90), 0, 0)
    o.data.materials.append(emission_mat("Sp", rgba))
    scene.collection.objects.link(o)
    glow((loc[0], loc[1] + 0.5, loc[2]), size * 3.2, rgba, 1.2)

def rect(loc, w, h, rgba):
    p = plane()
    p.scale = (w, h, 1)
    p.rotation_euler = (math.radians(90), 0, 0)
    p.location = loc
    p.data.materials.append(emission_mat("R", rgba))
    return p

def radial_bg(center_rgb, edge_rgb, w, h):
    p = plane()
    p.scale = (w, h, 1)
    p.rotation_euler = (math.radians(90), 0, 0)
    p.location = (0, 40, 0)
    m = bpy.data.materials.new("Bg")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sub = nt.nodes.new("ShaderNodeVectorMath"); sub.operation = "SUBTRACT"; sub.inputs[1].default_value = (0.5, 0.5, 0)
    sc = nt.nodes.new("ShaderNodeVectorMath"); sc.operation = "MULTIPLY"; sc.inputs[1].default_value = (w / max(w, h), h / max(w, h), 1)
    ln = nt.nodes.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].color = center_rgb; r.color_ramp.elements[0].position = 0.0
    r.color_ramp.elements[1].color = edge_rgb; r.color_ramp.elements[1].position = 0.5
    e = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(tc.outputs["UV"], sub.inputs[0]); nt.links.new(sub.outputs[0], sc.inputs[0])
    nt.links.new(sc.outputs[0], ln.inputs[0]); nt.links.new(ln.outputs[1], r.inputs[0])
    nt.links.new(r.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], out.inputs[0])
    p.data.materials.append(m)

def veta(c, s):
    # bloque con aura dorada (como el Highlight), brillo, chispas y barrita de tiempo
    rot = (15, 0, 30)
    glow((c[0], 6, c[2]), 15 * s, GOLD, 1.6)
    put(BLOCK, (c[0], 0, c[2]), rot=rot, scale=s)
    shell = put(BLOCK, (c[0], 4, c[2]), rot=rot, scale=s * 1.13)
    shell.material_slots[0].link = "OBJECT"
    for i in range(len(shell.material_slots)):
        shell.material_slots[i].link = "OBJECT"
        shell.material_slots[i].material = emission_mat("Aura", col(255, 225, 90))
    for k in range(14):
        a = random.uniform(0, 2 * math.pi)
        d = random.uniform(3.1, 4.6) * s
        loc = (c[0] + d * math.cos(a), -3 - k * 0.01, c[2] + d * math.sin(a))
        star(loc, random.uniform(0.18, 0.42) * s * 1.4, ORE if k % 3 else GOLD, spin=random.uniform(0, 45))
    # barrita de tiempo encima
    by = c[2] + 4.1 * s
    rect((c[0], -2, by), 3.6 * s, 0.62 * s, col(60, 25, 10))
    rect((c[0], -2.1, by), 3.3 * s, 0.36 * s, col(30, 20, 20))
    rect((c[0] - 3.3 * s * 0.2, -2.2, by), 3.3 * s * 0.6, 0.36 * s, col(255, 200, 50))

bg_c, bg_e = col(120, 60, 170), col(25, 10, 50)
sun((50, 0, -35), 5.0)
sun((80, 0, 10), 2.5, (1.0, 0.92, 0.7))
scene.eevee.taa_render_samples = 64
WHITE = col(255, 255, 255)

if mode == "v":
    ortho_camera(16.0)
    radial_bg(bg_c, bg_e, 20, 30)
    t = text("¡VETAS", (0, 0, 5.9), 2.2, GOLD_TOP, OUTLINE); gradient_fill(t[-1], GOLD_TOP, GOLD_BOT)
    text("SOBRECARGADAS!", (0, 0, 4.5), 0.95, WHITE, OUTLINE)
    veta((0.3, 0, -0.2), 0.66)
    t = text("x2", (2.6, -6, -3.6), 2.6, GOLD_TOP, OUTLINE, rot=(90, 0, -8)); gradient_fill(t[-1], GOLD_TOP, GOLD_BOT)
    put("PicoTier10", (-2.2, -8, -3.4), rot=(0, 35, 180), scale=0.95)
    text("¡RÓMPELA", (0, 0, -5.9), 1.25, WHITE, OUTLINE)
    text("A TIEMPO!", (0, 0, -7.1), 1.25, WHITE, OUTLINE)
    render("../ui/Miniatura_Vetas_Short.png", 1080, 1920)
else:
    ortho_camera(16.0)
    radial_bg(bg_c, bg_e, 30, 20)
    t = text("¡VETAS x2!", (-3.9, 0, 1.7), 2.1, GOLD_TOP, OUTLINE); gradient_fill(t[-1], GOLD_TOP, GOLD_BOT)
    text("¡RÓMPELA A TIEMPO!", (-3.9, 0, -0.6), 0.95, WHITE, OUTLINE)
    veta((4.4, 0, -0.4), 0.74)
    put("PicoTier10", (1.2, -8, -2.4), rot=(0, 35, 180), scale=0.9)
    render("../ui/Miniatura_Vetas.png", 1920, 1080)
