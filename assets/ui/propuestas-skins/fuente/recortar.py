# Recorta las piezas y los avatares fotografiados en Studio (fotos/*n.jpg sobre negro, *b.jpg sobre blanco).
# Uso: blender -b --factory-startup -P recortar.py   (deja ../iconos/pz_*.png y ../iconos/av_*.png)
import bpy, numpy as np, os
D = os.path.dirname(os.path.abspath(__file__)); F = D + "/fotos/"; OUT = D + "/../iconos/"
INK = np.array([36, 29, 48]) / 255.0

def load(p):
    i = bpy.data.images.load(p); w, h = i.size
    return np.array(i.pixels[:]).reshape(h, w, 4)[::-1, :, :3]

def dilate(a, r):
    out = a.copy(); n = int(np.ceil(r))
    for dy in range(-n, n + 1):
        for dx in range(-n, n + 1):
            d = np.hypot(dx, dy)
            if d <= r + .5:
                k = min(1, r + .5 - d)
                out = np.maximum(out, np.roll(np.roll(a, dy, 0), dx, 1) * k)
    return out

def cut(page, x0, x1, y0, y1, name, size, ink):
    n, b = [load(F + str(page) + s + ".jpg")[y0:y1, x0:x1] for s in "nb"]
    a = 1 - np.clip((b - n).mean(2) / .872, 0, 1)
    a = np.where(a < .06, 0, a)
    # Quita motas sueltas del JPG.
    near = sum(np.roll(np.roll(a, i, 0), j, 1) for i in (-1, 0, 1) for j in (-1, 0, 1)) / 9
    a = np.where(near < .2, 0, a)
    solid = np.clip(a / .45, 0, 1)  # los cristales translúcidos quedan opacos
    # Con el fondo blanco se ven más vivos los cristales: mezcla de las dos fotos en lo translúcido.
    col = np.clip(np.where(a[..., None] > .97, n, n + (1 - a[..., None]) * np.array([.42, .30, .62])), 0, 1)
    ys, xs = np.where(solid > .5); p = int(ink) + 5
    t, bt, l, r = ys.min() - p, ys.max() + p, xs.min() - p, xs.max() + p
    H, W = bt - t, r - l; S = max(H, W)
    C = np.zeros((S, S, 3)); A = np.zeros((S, S)); oy, ox = (S - H) // 2, (S - W) // 2
    sy0, sx0 = max(t, 0), max(l, 0); sy1, sx1 = min(bt, solid.shape[0]), min(r, solid.shape[1])
    C[oy + sy0 - t:oy + sy1 - t, ox + sx0 - l:ox + sx1 - l] = col[sy0:sy1, sx0:sx1]
    A[oy + sy0 - t:oy + sy1 - t, ox + sx0 - l:ox + sx1 - l] = solid[sy0:sy1, sx0:sx1]
    # Amplía al tamaño final antes del contorno: así queda limpio.
    im = bpy.data.images.new("t", S, S, alpha=True, float_buffer=True)
    pre = np.dstack([C * A[..., None], A]); im.pixels = pre[::-1].ravel(); im.scale(size, size)
    q = np.array(im.pixels[:]).reshape(size, size, 4)[::-1]
    A = np.clip((q[..., 3] - .25) / .5, 0, 1); C = q[..., :3] / np.maximum(q[..., 3:], .05)
    edge = dilate(A, ink * size / S)
    rgb = C * A[..., None] + INK * (1 - A[..., None]) ; rgb = np.clip(rgb, 0, 1)
    o = bpy.data.images.new("o", size, size, alpha=True); o.pixels = np.dstack([rgb, edge])[::-1].ravel()
    o.filepath_raw = OUT + name + ".png"; o.file_format = "PNG"; o.save()
    bpy.data.images.remove(im); bpy.data.images.remove(o); print(name, S)

ids = ["Hat_ClassicMiner", "Hat_Explorer", "Hat_CrystalCrown", "Backpack_Explorer", "Backpack_CrystalBasket", "Backpack_MagmaTank", "Backpack_CosmicCore",
       "Pet_Mole", "Pet_QuartzBat", "Pet_LavaGolem", "Pet_IceFox", "Pet_CosmicSpirit", "Pet_MiniBrumito"]
X = [85, 445, 785, 1135, 1485, 1850]
for i, n in enumerate(ids):
    k = i % 10
    cut(i // 10 + 1, X[k % 5], X[k % 5 + 1], 0 if k < 5 else 345, 345 if k < 5 else 685, "pz_" + n, 288, 3)
A3 = [250, 620, 960, 1310, 1700]; A4 = [240, 600, 950, 1305, 1700]
for i, n in enumerate(["Base"] + ids[:3]): cut(3, A3[i], A3[i + 1], 0, 685, "av_" + n, 512, 2)
for i, n in enumerate(ids[3:7]): cut(4, A4[i], A4[i + 1], 0, 685, "av_" + n, 512, 2)
