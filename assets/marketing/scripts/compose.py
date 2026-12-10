import bpy, sys, math
from mathutils import Vector

ROOT = "C:/Users/mirey/OneDrive/Documentos/Obsidian Vault/Juego de minería/juego/assets/marketing/"
FONTS = "C:/Users/mirey/AppData/Local/Roblox/Versions/version-9861e0afdbf343b9/content/fonts/"
which = sys.argv[sys.argv.index("--") + 1]

def srgb(c):
    c = c / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def col(r, g, b, a=1.0):
    return (srgb(r), srgb(g), srgb(b), a)

scene = bpy.data.scenes.new("Mk")
scene.render.engine = "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"
world = bpy.data.worlds.new("MkWorld")
world.color = (0.25, 0.22, 0.3)
scene.world = world

def plane():
    me = bpy.data.meshes.new("P")
    me.from_pydata([(-0.5, -0.5, 0), (0.5, -0.5, 0), (0.5, 0.5, 0), (-0.5, 0.5, 0)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new()
    for i, c in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[i].uv = c
    o = bpy.data.objects.new("P", me)
    scene.collection.objects.link(o)
    return o

def emission_mat(name, rgba):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e = nt.nodes.new("ShaderNodeEmission")
    e.inputs[0].default_value = rgba
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(e.outputs[0], o.inputs[0])
    return m

def put(name, loc, rot=(0, 0, 0), scale=1.0):
    src = bpy.data.objects[name]
    o = src.copy()
    o.parent = None
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    o.scale = (scale, scale, scale)
    scene.collection.objects.link(o)
    for c in src.children:
        k = c.copy()
        k.parent = o
        scene.collection.objects.link(k)
    return o

def sun(rot, energy, color=(1, 1, 1)):
    d = bpy.data.lights.new("Sun", "SUN")
    d.energy = energy
    d.color = color
    o = bpy.data.objects.new("Sun", d)
    o.rotation_euler = [math.radians(a) for a in rot]
    scene.collection.objects.link(o)

def text(body, loc, size, fill, outline, font="LuckiestGuy-Regular.ttf", rot=(90, 0, 0), shadow=True):
    # contorno = 16 copias del texto corridas en círculo (limpio, sin picos de bisel)
    f = bpy.data.fonts.load(FONTS + font)
    r = 0.075 * size
    layers = []
    if shadow:
        for k in range(16):
            a = k * math.pi / 8
            layers.append((col(20, 10, 5), Vector((0.04 * size + r * math.cos(a), 0.4, -0.07 * size + r * math.sin(a)))))
    for k in range(16):
        a = k * math.pi / 8
        layers.append((outline, Vector((r * math.cos(a), 0.2, r * math.sin(a)))))
    layers.append((fill, Vector((0, 0, 0))))
    made = []
    mats = {}
    for c, d in layers:
        cu = bpy.data.curves.new("T", "FONT")
        cu.body = body
        cu.font = f
        cu.size = size
        cu.align_x = "CENTER"
        cu.align_y = "CENTER"
        o = bpy.data.objects.new("T", cu)
        o.location = Vector(loc) + d
        o.rotation_euler = [math.radians(x) for x in rot]
        if c not in mats:
            mats[c] = emission_mat("TM", c)
        o.data.materials.append(mats[c])
        scene.collection.objects.link(o)
        made.append(o)
    return made

def gradient_fill(o, top, bottom):
    # relleno con degradado vertical (arriba claro, abajo dorado)
    m = bpy.data.materials.new("Grad")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = bottom
    ramp.color_ramp.elements[1].color = top
    ramp.color_ramp.elements[0].position = 0.3
    ramp.color_ramp.elements[1].position = 0.75
    e = nt.nodes.new("ShaderNodeEmission")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs[1], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], e.inputs[0])
    nt.links.new(e.outputs[0], out.inputs[0])
    o.data.materials[0] = m

def background(path, shift=0.0, top_dark=0.45, vignette=0.55):
    img = bpy.data.images.load(path)
    w, h = img.size
    H = 9.0
    W = H * w / h
    p = plane()
    p.scale = (W, H, 1)
    p.rotation_euler = (math.radians(90), 0, 0)
    p.location = (shift, 30, 0)
    m = bpy.data.materials.new("Bg")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    uv = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(uv.outputs["UV"], sep.inputs[0])
    # oscurece la franja de arriba para que se lea el título
    top = nt.nodes.new("ShaderNodeMapRange")
    top.inputs[1].default_value = 0.55
    top.inputs[2].default_value = 1.0
    top.inputs[3].default_value = 1.0
    top.inputs[4].default_value = 1.0 - top_dark
    nt.links.new(sep.outputs[1], top.inputs[0])
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    nt.links.new(tex.outputs[0], mul.inputs[6])
    comb = nt.nodes.new("ShaderNodeCombineColor")
    for i in range(3):
        nt.links.new(top.outputs[0], comb.inputs[i])
    nt.links.new(comb.outputs[0], mul.inputs[7])
    e = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(mul.outputs[2], e.inputs[0])
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(e.outputs[0], out.inputs[0])
    p.data.materials.append(m)
    return p

def ortho_camera(scale=16.0):
    c = bpy.data.cameras.new("Cam")
    c.type = "ORTHO"
    c.ortho_scale = scale
    c.clip_end = 200
    o = bpy.data.objects.new("Cam", c)
    o.location = (0, -50, 0)
    o.rotation_euler = (math.radians(90), 0, 0)
    scene.collection.objects.link(o)
    scene.camera = o

def render(name, w, h):
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.resolution_percentage = 100
    scene.render.filepath = ROOT + name
    bpy.ops.render.render(write_still=True, scene=scene.name)

GOLD_TOP, GOLD_BOT = col(255, 245, 150), col(255, 180, 30)
OUTLINE = col(70, 30, 10)

def title(body, z=3.25, size=1.45):
    t = text(body, (0, 0, z), size, GOLD_TOP, OUTLINE)
    gradient_fill(t[-1], GOLD_TOP, GOLD_BOT)

if which == "spawn":
    ortho_camera()
    background(ROOT + "raw/spawn.jpg", shift=-1.2)
    title("¡MINA Y HAZTE RICO!")
    sun((50, 0, -35), 5.0)
    put("PicoTier10", (-5.6, 0, -2.4), rot=(0, -25, 0), scale=1.15)
    put("Block_Gold", (5.3, 0, -3.2), rot=(10, 0, 35), scale=0.42)
    put("Block_Amethyst", (6.6, 0.5, -1.8), rot=(15, 10, 20), scale=0.34)
    render("Miniatura_Spawn.png", 1920, 1080)
elif which == "pozo":
    ortho_camera()
    background(ROOT + "raw/pozo.jpg", shift=1.5, top_dark=0.5)
    title("¡10 POZOS INFINITOS!")
    sun((50, 0, -35), 5.0)
    ores = ["Block_Copper", "Block_Amethyst", "Block_Gold", "Block_Magma", "Block_Sapphire", "Block_Jade", "Block_Uranium", "Block_DarkMatter", "Block_SolarRuby", "Block_Singularity"]
    for i, n in enumerate(ores):
        put(n, (-6.75 + i * 1.5, 0, -3.6), rot=(18, 0, 30), scale=0.26)
    render("Miniatura_Pozo.png", 1920, 1080)
elif which == "museo":
    ortho_camera()
    background(ROOT + "raw/museo.jpg", shift=0.0)
    title("¡COMPLETA EL MUSEO!")
    sun((50, 0, -35), 5.0)
    put("Monument_P10", (-6.2, 0, -3.0), rot=(8, 0, 20), scale=0.75)
    put("Monument_P02", (6.4, 0, -3.0), rot=(8, 0, -20), scale=0.7)
    render("Miniatura_Museo.png", 1920, 1080)
elif which == "icon":
    cam = bpy.data.cameras.new("Cam")
    cam.lens = 50
    co = bpy.data.objects.new("Cam", cam)
    scene.collection.objects.link(co)
    co.location = (0, -24, 12)
    co.rotation_euler = (Vector((0, 0, 3.2)) - co.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = co
    # fondo radial dorado → morado
    p = plane()
    p.scale = (90, 90, 1)
    p.location = (0, 25, 0)
    p.rotation_euler = co.rotation_euler
    m = bpy.data.materials.new("Rad")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeVectorMath")
    mp.operation = "SUBTRACT"
    mp.inputs[1].default_value = (0.5, 0.45, 0)
    ln = nt.nodes.new("ShaderNodeVectorMath")
    ln.operation = "LENGTH"
    g = nt.nodes.new("ShaderNodeMapRange")
    g.inputs[1].default_value = 0.0
    g.inputs[2].default_value = 0.72
    g.inputs[3].default_value = 1.0
    g.inputs[4].default_value = 0.0
    nt.links.new(tc.outputs["Window"], mp.inputs[0])
    nt.links.new(mp.outputs[0], ln.inputs[0])
    nt.links.new(ln.outputs[1], g.inputs[0])
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].color = col(60, 20, 95)
    r.color_ramp.elements[1].color = col(255, 200, 80)
    r.color_ramp.elements[0].position = 0.05
    r.color_ramp.elements[1].position = 0.9
    e = nt.nodes.new("ShaderNodeEmission")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(g.outputs[0], r.inputs[0])
    nt.links.new(r.outputs[0], e.inputs[0])
    nt.links.new(e.outputs[0], out.inputs[0])
    p.data.materials.append(m)
    sun((45, 0, -40), 5.5)
    sun((60, 0, 140), 1.2, (0.7, 0.6, 1.0))
    put("Block_Amethyst", (-4.3, 1.5, 0), rot=(0, 0, 0))
    put("Block_Gold", (0, 0, 0))
    put("Block_Emerald", (4.3, 1.5, 0))
    put("Block_Magma", (0, 3.5, 4.2))
    put("PicoTier10", (0.6, -5.0, 5.2), rot=(-10, -32, 0), scale=3.0)
    scene.eevee.taa_render_samples = 64
    render("Icono.png", 512, 512)

if which == "final":
    ortho_camera(16.0)
    p = plane()
    p.scale = (40, 40, 1)
    p.rotation_euler = (math.radians(90), 0, 0)
    p.location = (0, 30, 0)
    m = bpy.data.materials.new("Rad")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeVectorMath"); mp.operation = "SUBTRACT"; mp.inputs[1].default_value = (0.5, 0.4, 0)
    sc2 = nt.nodes.new("ShaderNodeVectorMath"); sc2.operation = "MULTIPLY"; sc2.inputs[1].default_value = (1.0, 0.56, 1)
    ln = nt.nodes.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"
    g = nt.nodes.new("ShaderNodeMapRange"); g.inputs[2].default_value = 0.6; g.inputs[3].default_value = 1.0; g.inputs[4].default_value = 0.0
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].color = col(60, 20, 95); r.color_ramp.elements[0].position = 0.05
    r.color_ramp.elements[1].color = col(255, 200, 80); r.color_ramp.elements[1].position = 0.9
    e = nt.nodes.new("ShaderNodeEmission"); out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(tc.outputs["Window"], mp.inputs[0]); nt.links.new(mp.outputs[0], sc2.inputs[0])
    nt.links.new(sc2.outputs[0], ln.inputs[0]); nt.links.new(ln.outputs[1], g.inputs[0])
    nt.links.new(g.outputs[0], r.inputs[0]); nt.links.new(r.outputs[0], e.inputs[0]); nt.links.new(e.outputs[0], out.inputs[0])
    p.data.materials.append(m)
    sun((50, 0, -35), 5.0)
    t = text("POZOS INFINITOS", (0, 0, 3.0), 1.5, GOLD_TOP, OUTLINE); gradient_fill(t[-1], GOLD_TOP, GOLD_BOT)
    text("MINA Y MUSEO", (0, 0, 1.55), 0.75, col(255, 255, 255), OUTLINE)
    t = text("¡JUEGA AHORA!", (0, 0, -3.3), 1.0, GOLD_TOP, OUTLINE); gradient_fill(t[-1], GOLD_TOP, GOLD_BOT)
    put("Block_Amethyst", (-2.2, 2, -0.9), rot=(15, 0, 30), scale=0.38)
    put("Block_Gold", (0, 0, -1.2), rot=(15, 0, 30), scale=0.42)
    put("Block_Emerald", (2.2, 2, -0.9), rot=(15, 0, 30), scale=0.38)
    put("PicoTier10", (-5.4, -2, -0.8), rot=(0, -25, 0), scale=0.95)
    put("PicoTier10", (5.4, -2, -0.8), rot=(0, 25, 180), scale=0.95)
    render("raw/final.png", 1920, 1080)
