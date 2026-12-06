"""Montañas de fondo del spawn en modelos.blend: Env_Mountain_Peak, Env_Mountain_Twin y Env_Mountain_Ridge.

Correr dentro de Blender (Scripting o el MCP de Blender):
    exec(open(r"<ruta>/tools/blender-montanas.py", encoding="utf-8").read())
Para exportar cada pieza a assets/models/<nombre>.fbx, antes definir EXPORT_MONTANAS = True.

Reutiliza el kit de tools/blender-entorno.py (Kit, PaletaEntorno, Entorno_Mat, export): no hay texturas nuevas.
Mismas reglas: 1 unidad = 1 stud, Z arriba, frente a -Y, origen en el centro de la base, escala 1.
Cada montaña es una pila de estratos (prismas de planta irregular que se angostan al subir y dejan un escalón
con el de arriba): pino abajo, roca media y oscura alternadas, roca muy oscura en la cima, y unos pinos al pie
del frente. En el spawn se escalan ×1.6–2.4 (90–130 studs de alto).
"""
import bpy, bmesh, math, os, random
from mathutils import Vector

_TOOLS = os.path.normpath(os.path.join(os.path.dirname(bpy.data.filepath), "..", "..", "tools"))
_src = open(os.path.join(_TOOLS, "blender-entorno.py"), encoding="utf-8").read().replace("RESULT = main()", "")
exec(_src, globals())  # Kit, slab, images, env_material, export, uv_of... sin construir el kit del spawn

EXPORT = globals().get("EXPORT_MONTANAS", False)
SIDES = 7


def stratum(k, pts, z0, h, color, shrink, center):
    """Prisma de planta `pts` entre z0 y z0 + h; la tapa se angosta hacia `center` por `shrink`."""
    bm = k.bm
    before = set(bm.faces)
    cx, cy = center
    vb = [bm.verts.new(Vector((x, y, z0))) for x, y in pts]
    vt = [bm.verts.new(Vector((cx + (x - cx) * shrink, cy + (y - cy) * shrink, z0 + h))) for x, y in pts]
    n = len(pts)
    bm.faces.new(list(reversed(vb)))
    bm.faces.new(vt)
    for i in range(n):
        bm.faces.new((vb[i], vb[(i + 1) % n], vt[(i + 1) % n], vt[i]))
    edges = [e for e in bm.edges if e.verts[0] in vt and e.verts[1] in vt]
    bmesh.ops.bevel(bm, geom=edges, offset=min(0.5, h * 0.12), segments=1, profile=0.5,
                    affect='EDGES', clamp_overlap=True)
    k._paint(before, color)


def band_color(t, layer, rng):
    if t < 0.08:
        return 'rock_d' if layer % 2 == 0 else 'rock_x'
    if t > 0.8:
        return 'rock_x'
    c = ('rock_m', 'rock_d')[layer % 2]
    return c if rng.random() < 0.85 else 'rock_l'


def stack(k, rng, cx, cy, rx, ry, height, peak=(0.0, 0.0), top=0.22):
    """Un macizo: estratos de 4–9 de alto, de planta quebrada (7 lados, radios muy desparejos) y con el centro
    que se mueve de capa en capa hacia `peak`. El perfil es triangular (un poco cóncavo) y termina en una cima de ancho `top`
    (fracción del radio), no en punta."""
    z, layer = 0.0, 0
    phase = rng.uniform(0, math.tau)
    prof = lambda t: top + (1 - top) * (1 - t) ** 1.1
    wob = (0.0, 0.0)
    while z < height - 1.0:
        h = min(rng.uniform(4.0, 9.0), height - z)
        if height - z - h < 3.0:  # que no quede una capa de menos de 3
            h = height - z
        t0, t1 = z / height, (z + h) / height
        f0, f1 = prof(t0), prof(t1)
        wob = (wob[0] * 0.5 + rng.uniform(-0.1, 0.1) * rx, wob[1] * 0.5 + rng.uniform(-0.06, 0.06) * ry)
        lx, ly = cx + peak[0] * t0 + wob[0], cy + peak[1] * t0 + wob[1]
        big = rng.randrange(SIDES)  # un lado que sobresale más: saliente de roca
        pts = []
        for i in range(SIDES):
            a = phase + i * math.tau / SIDES + rng.uniform(-0.18, 0.18)
            j = rng.uniform(0.8, 1.08) * (1.15 if i == big else 1.0)
            pts.append((lx + math.cos(a) * rx * f0 * j, ly + math.sin(a) * ry * f0 * j))
        # la tapa queda más angosta que la capa siguiente: deja un escalón (estrato)
        shrink = (f1 / f0) * rng.uniform(0.9, 0.98)
        stratum(k, pts, z, h, band_color(t0, layer, rng), shrink, (lx, ly))
        z += h
        layer += 1


def foot_pines(k, rng, x0, x1, y, n):
    """Pinos de cono al pie del frente (-Y)."""
    for _ in range(n):
        x = rng.uniform(x0, x1)
        s = rng.uniform(1.0, 1.8)
        yy = y + rng.uniform(-1.5, 1.5)
        k.cyl((x, yy, 0), 0.35 * s, 1.2 * s, 'bark', segs=5)
        k.cyl((x, yy, 1.0 * s), 2.0 * s, 3.4 * s, 'pine_d', r2=0.6 * s, segs=6, spin=rng.uniform(0, 60))
        k.cyl((x, yy, 3.6 * s), 1.4 * s, 3.0 * s, 'pine', r2=0.001, segs=6, spin=rng.uniform(0, 60))


def mountain_peak():
    """Un pico con hombros: ~40×30 de base, ~55 de alto."""
    k = Kit()
    rng = random.Random(301)
    stack(k, rng, 0, 2, 19, 13, 55, peak=(2.5, 1.5), top=0.1)          # cuerpo principal
    stack(k, rng, -10, 1, 14, 11, 31, peak=(-2.0, 1.0), top=0.15)        # hombro izquierdo
    stack(k, rng, 10, 2, 13, 10, 38, peak=(1.5, 1.0), top=0.12)           # hombro derecho
    stack(k, rng, 2, -6, 14, 8, 17, peak=(0.0, 2.0), top=0.2)           # contrafuerte al frente
    foot_pines(k, rng, -18, 18, -13.0, 12)
    return k


def mountain_twin():
    """Dos picos: ~60×30 de base, 50 y 40 de alto, con un collado entre ellos."""
    k = Kit()
    rng = random.Random(302)
    stack(k, rng, -12, 1.5, 18, 13, 50, peak=(-2.0, 1.0), top=0.1)
    stack(k, rng, 14, 1.5, 16, 12, 40, peak=(2.0, 1.0), top=0.12)
    stack(k, rng, 1, 2, 15, 11, 26, peak=(0.0, 1.0), top=0.2)          # collado
    stack(k, rng, -21, -2, 11, 9, 20, top=0.2)
    stack(k, rng, 22, -2, 11, 9, 16, top=0.2)
    stack(k, rng, -4, -6, 14, 8, 14, peak=(0.0, 2.0), top=0.25)
    foot_pines(k, rng, -28, 28, -12.5, 16)
    return k


def mountain_ridge():
    """Cresta: ~70×25 de base, ~35 de alto, con la cima quebrada (jorobas de altura distinta)."""
    k = Kit()
    rng = random.Random(303)
    for x, h, rx in ((-25, 22, 13), (-14, 33, 15), (-1, 26, 14), (12, 35, 15), (24, 24, 13)):
        stack(k, rng, x, 1.0, rx, 11, h, peak=(rng.uniform(-1.5, 1.5), 1.0), top=rng.uniform(0.2, 0.32))
    for x in (-20, 4, 22):
        stack(k, rng, x, -5, 12, 7, rng.uniform(11, 16), top=0.25)        # estribaciones al frente
    foot_pines(k, rng, -34, 34, -11.0, 18)
    return k


SPECS = [("Env_Mountain_Peak", mountain_peak), ("Env_Mountain_Twin", mountain_twin),
         ("Env_Mountain_Ridge", mountain_ridge)]


def main():
    pal, mask = images()
    mat = env_material(pal, mask)
    col = bpy.data.collections.get("Entorno")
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
        ob.location = (x, 140, 0)
        ob.rotation_euler = (0, 0, 0)
        ob.scale = (1, 1, 1)
        x += hi[0] + 8.0
        info = {"size": [round(hi[i] - lo[i], 2) for i in range(3)],
                "center": [round((hi[i] + lo[i]) / 2, 3) for i in range(3)],
                "minZ": round(lo[2], 2), "tris": sum(len(p.vertices) - 2 for p in me.polygons)}
        if EXPORT:
            info["fbx"] = export(ob)
        out[name] = info
    return out


RESULT = main()
